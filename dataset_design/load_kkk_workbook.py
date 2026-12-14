# pip install pandas openpyxl pyarrow google-cloud-bigquery
"""
Fill kkk_dataset (BigQuery) from the client workbook "Karmayogi Kartavya Karyakram (1).xlsx",
so the Looker dashboards can be refreshed.

What it does
  1. Reads the workbook sheets: All SMTs Trained, Detail*-<State> (lists of Master Trainers),
     All SLTs Trained, 1day training participants.
  2. Matches every person to an iGOT user in kb_prod_dataset.user_detail by phone number and
     e-mail, which gives the iGOT user ID, the Group (A/B/C/D...) and the organisation name.
     People who cannot be matched get a stable ID of their own (KKK-xxxxxxxxxx).
  3. Cleans State and district names and matches them to dim_state and to the official
     district list (the same list as the State Dashboard district map).
  4. DELETES the previous programme data in kkk_dataset and loads the workbook:
       replaced  dim_person, fact_smt_role, fact_one_day_reported, dim_district,
                 map_district_alias, fact_batch, fact_batch_trainer, fact_batch_participant
                 (the three batch tables are emptied: the workbook has no batch records)
       extended  dim_state (+annexure), dim_role (+is_cbc_admin),
                 fact_monthly_target (+month_start_date, +smt_target_cumulative)
       kept      dim_state rows, dim_group, dim_role rows, sec_user_state_access,
                 fact_state_snapshot, fact_monthly_target rows, fact_course_feedback
       logged    etl_refresh_log gets a row, which updates "Data as on" and clears Looker's cache
     Every table it replaces is first copied to <table>_bak_<date-time> (BACKUP = True).
  5. Prints a summary and every problem found. Nothing is changed while CHECK_ONLY = True.

Run it once with CHECK_ONLY = True, read the summary, then with CHECK_ONLY = False.
Then in Looker: set bq_dataset in manifest.lkml to "prj-kb-prd-looker-gcp-1014.kkk_dataset",
deploy, and use "Clear cache and refresh" on the dashboards.
"""
import datetime as dt
import difflib
import hashlib
import re
import sys
import unicodedata

import pandas as pd
from google.cloud import bigquery

# ============================== SETTINGS ===================================
key_path = r"C:\Users\AnshuAggarwal\OneDrive - Karmayogi Bharat\Desktop\Private\prj-kb-prd-looker-gcp-1014-fad364fe8646.json"
xlsx_path = r"C:\Users\AnshuAggarwal\Downloads\Karmayogi Kartavya Karyakram (1).xlsx"

PROJECT = "prj-kb-prd-looker-gcp-1014"
KKK_DATASET = f"{PROJECT}.kkk_dataset"          # written to; must match bq_dataset in manifest.lkml
IGOT_DATASET = f"{PROJECT}.kb_prod_dataset"     # read only: user_detail, L_org_hierarchy, user_enrolments

CHECK_ONLY = True        # True = read, match and report; change nothing
BACKUP = True            # copy each table to <table>_bak_<date-time> before replacing it

# Optional: iGOT content_id(s) of the KKK course(s). When given, the first certificate date of
# each matched person is used as the SMT trained date / One-Day training date (Activity trend).
KKK_CONTENT_IDS = []     # e.g. ["do_11412345678901234567"]

# Earliest date accepted as a training date (dates typed in the workbook before this, or after
# today, are ignored as typing errors).
EARLIEST_TRAINING_DATE = dt.date(2025, 1, 1)
# ==========================================================================

SHEETS = {
    # role: (sheet name or regex, {column: [accepted headers]})
    "SMT": (r"^all smts? trained$", {
        "state": ["state"], "name": ["name", "name of mts"], "designation": ["designation"],
        "department": ["department/organisation", "department", "organisation"],
        "district": ["place", "district"], "phone": ["phone number", "phone", "mobile"],
        "email": ["email id", "email"]}),
    "MT_DETAIL": (r"^detail\d*-", {
        "state": ["state"], "name": ["name of mts", "name"], "designation": ["designation"],
        "department": ["department", "department/organisation"], "phone": ["phone", "phone number"],
        "email": ["email id", "email"]}),
    "SLT": (r"^all slts? trained$", {
        "state": ["state"], "name": ["name"], "designation": ["designation"],
        "department": ["department/organisation", "department"],
        "phone": ["phone number as on igot", "phone number", "phone"],
        "email": ["email id as on igot", "email id", "email"]}),
    "ONE_DAY": (r"^1 ?day training participants$", {
        "state": ["state"], "name": ["name"], "designation": ["designation"],
        "department": ["department", "department/organisation"], "district": ["district", "place"],
        "phone": ["igot phone", "phone number", "phone"], "email": ["igot email ids", "igot email", "email id", "email"],
        "date": ["assesment completed y/n day and day 2", "assessment completed y/n day and day 2", "date"]}),
}

STATE_ALIASES = {
    "jammu & kashmir": "Jammu and Kashmir", "j&k": "Jammu and Kashmir", "j & k": "Jammu and Kashmir",
    "uttrakahand": "Uttarakhand", "uttrakhand": "Uttarakhand", "uttaranchal": "Uttarakhand",
    "chattisgarh": "Chhattisgarh", "chhatisgarh": "Chhattisgarh", "orissa": "Odisha",
    "nct of delhi": "Delhi", "new delhi": "Delhi", "pondicherry": "Puducherry", "telengana": "Telangana",
    "andaman & nicobar islands": "Andaman and Nicobar Islands", "andaman & nicobar": "Andaman and Nicobar Islands",
    "dadra & nagar haveli and daman & diu": "Dadra and Nagar Haveli and Daman and Diu",
    "tamilnadu": "Tamil Nadu",
}
DISTRICT_ALIASES = {  # normalised workbook text -> normalised name in the official district list
    "khorda": "khordha", "bhubaneswar": "khordha", "bhubaneshwar": "khordha", "cuttackcity": "cuttack",
    "gurgaon": "gurugram", "bangalore": "bengaluruurban", "bengaluru": "bengaluruurban",
    "bangaloreurban": "bengaluruurban", "bangalorerural": "bengalururural", "tumkur": "tumakuru",
    "mysore": "mysuru", "shimoga": "shivamogga", "gulbarga": "kalaburagi", "belgaum": "belagavi",
    "bellary": "ballari", "bijapur": "vijayapura", "chikmagalur": "chikkamagaluru",
    "thiruvananthapuram": "trivandrum", "ernakulam": "kochi", "cochin": "kochi", "calicut": "kozhikode",
    "allahabad": "prayagraj", "faizabad": "ayodhya", "baroda": "vadodara", "hoshangabad": "narmadapuram",
    "imphal": "imphalwest", "agartala": "westtripura", "guwahati": "kamrupmetropolitan",
    "itanagar": "papumpare", "pauri": "paurigarhwal", "tehri": "tehrigarhwal", "newtehri": "tehrigarhwal",
    # Odisha
    "katak": "cuttack", "kataka": "cuttack", "anagulo": "angul", "anugul": "angul", "keonjhar": "kendujhar",
    "baleshwar": "balasore", "baleswar": "balasore", "bolangir": "balangir", "sonepur": "subarnapur",
    "nabarangpur": "nabarangapur", "jajapur": "jajpur", "deogarh": "deogarh", "debagarh": "deogarh",
    # Chhattisgarh (town -> district; new districts are in EXTRA_DISTRICTS)
    "ramanujganj": "balrampur", "jagdalpur": "bastar", "ambikapur": "surguja", "sarguja": "surguja",
    "dongargarh": "rajnandgaon", "baikunthpur": "koriya", "korea": "koriya", "dantewada": "dakshinbastardantewada",
    "kabirdham": "kabeerdham", "kawardha": "kabeerdham", "janjgir": "janjgirchampa", "champa": "janjgirchampa",
    "balodabazaar": "balodabazar", "bhilai": "durg",
    "mcb": "manendragarhchirmiribharatpur", "manendragarh": "manendragarhchirmiribharatpur",
    "gaurelapendramarwahi": "gaurelapendramarwahi", "gpm": "gaurelapendramarwahi", "pendra": "gaurelapendramarwahi",
    "sarangarh": "sarangarhbilaigarh", "sakti": "sakti", "khairagarh": "khairagarhchhuikhadangandai",
    "mohla": "mohlamanpurambagarhchowki",
    # Tripura: district map labels are the old CMO names
    "agartala": "cmowest", "westtripura": "cmowest", "west": "cmowest", "dhalai": "cmodhalai",
    "khowai": "cmokhowai", "northtripura": "cmonorth", "southtripura": "cmosouth", "unakoti": "cmounakoti",
    "gomati": "gomati", "sepahijala": "sipahijala",
    # Punjab, Nagaland, Karnataka
    "mohali": "sasnagar", "sahibzadaajitsinghnagar": "sasnagar", "chdmohali": "sasnagar", "rupnagar": "ropar",
    "nawanshahr": "shahidbhagatsinghnagar", "pfutsero": "phek", "chiechama": "kohima",
    "hosapete": "vijayanagara", "hospet": "vijayanagara",
}
# Districts created recently that are not on the district map yet: shown in the district table
# (not on the map). state_id|district_id|name
EXTRA_DISTRICTS = """
CG|CG-N001|Manendragarh-Chirmiri-Bharatpur
CG|CG-N002|Gaurela-Pendra-Marwahi
CG|CG-N003|Sarangarh-Bilaigarh
CG|CG-N004|Sakti
CG|CG-N005|Khairagarh-Chhuikhadan-Gandai
CG|CG-N006|Mohla-Manpur-Ambagarh Chowki
AP|AP-N001|Alluri Sitharama Raju
AP|AP-N002|Anakapalli
AP|AP-N003|Annamayya
AP|AP-N004|Bapatla
AP|AP-N005|Eluru
AP|AP-N006|Kakinada
AP|AP-N007|Konaseema
AP|AP-N008|Nandyal
AP|AP-N009|NTR
AP|AP-N010|Palnadu
AP|AP-N011|Parvathipuram Manyam
AP|AP-N012|Sri Sathya Sai
AP|AP-N013|Tirupati
NL|NL-N001|Chumoukedima
NL|NL-N002|Niuland
NL|NL-N003|Noklak
NL|NL-N004|Shamator
NL|NL-N005|Tseminyu
MP|MP-N001|Maihar
MP|MP-N002|Mauganj
MP|MP-N003|Pandhurna
KA|KA-N001|Vijayanagara
MZ|MZ-N001|Saitual
MZ|MZ-N002|Khawzawl
MZ|MZ-N003|Hnahthial
""".strip().splitlines()
BLANK = {"", "nan", "none", "null", "-", "—", "–", "na", "n/a", "ncy", "not created yet", "not created yet."}

# Official districts (same list as the State Dashboard district map): state_id|district_id|name
OFFICIAL_DISTRICTS = """
AN|AN-M001|Nicobars
AN|AN-M002|North and Middle Andaman
AN|AN-M003|South Andaman
AP|AP-D003|Anantapuramu
AP|AP-D006|Chittoor
AP|AP-D008|East Godavari
AP|AP-D010|Guntur
AP|AP-D012|Krishna
AP|AP-D013|Kurnool
AP|AP-D019|Prakasam
AP|AP-D020|SPSR Nellore
AP|AP-D022|Srikakulam
AP|AP-D025|Visakhapatnam
AP|AP-D026|Vizianagaram
AP|AP-D027|West Godavari
AP|AP-D028|YSR Kadapa
AR|AR-M001|Anjaw
AR|AR-M002|Changlang
AR|AR-M003|East Kameng
AR|AR-M004|East Siang
AR|AR-M005|Kamle
AR|AR-M006|Kra Daadi
AR|AR-M007|Kurung Kumey
AR|AR-M008|Lepa Rada
AR|AR-M009|Lohit
AR|AR-M010|Longding
AR|AR-M011|Lower Dibang Valley
AR|AR-M012|Lower Siang
AR|AR-M013|Lower Subansiri
AR|AR-M014|Namsai
AR|AR-M015|Pakke Kessang
AR|AR-M016|Papum Pare
AR|AR-M017|Shi Yomi
AR|AR-M018|Siang
AR|AR-M019|Tawang
AR|AR-M020|Tirap
AR|AR-M021|Upper Dibang Valley
AR|AR-M022|Upper Siang
AR|AR-M023|Upper Subansiri
AR|AR-M024|West Kameng
AR|AR-M025|West Siang
AS|AS-M001|Baksa
AS|AS-M002|Barpeta
AS|AS-M003|Biswanath
AS|AS-M004|Bongaigaon
AS|AS-M005|Cachar
AS|AS-M006|Charaideo
AS|AS-M007|Chirang
AS|AS-M008|Darrang
AS|AS-M009|Dhemaji
AS|AS-M010|Dhubri
AS|AS-M011|Dibrugarh
AS|AS-M012|Dima Hasao
AS|AS-M013|Goalpara
AS|AS-M014|Golaghat
AS|AS-M015|Hailakandi
AS|AS-M016|Hojai
AS|AS-M017|Jorhat
AS|AS-M018|Kamrup
AS|AS-M019|Kamrup Metropolitan
AS|AS-M020|Karbi Anglong
AS|AS-M021|Karimganj
AS|AS-M022|Kokrajhar
AS|AS-M023|Lakhimpur
AS|AS-M024|Majuli
AS|AS-M025|Morigaon
AS|AS-M026|Nagaon
AS|AS-M027|Nalbari
AS|AS-M028|Sivasagar
AS|AS-M029|Sonitpur
AS|AS-M030|South Salmara Mankachar
AS|AS-M031|Tinsukia
AS|AS-M032|Udalguri
AS|AS-M033|West Karbi Anglong
BR|BR-M001|Araria
BR|BR-M002|Arwal
BR|BR-M003|Aurangabad
BR|BR-M004|Banka
BR|BR-M005|Begusarai
BR|BR-M006|Bhagalpur
BR|BR-M007|Bhojpur
BR|BR-M008|Buxar
BR|BR-M009|Darbhanga
BR|BR-M010|East Champaran
BR|BR-M011|Gaya
BR|BR-M012|Gopalganj
BR|BR-M013|Jamui
BR|BR-M014|Jehanabad
BR|BR-M015|Kaimur
BR|BR-M016|Katihar
BR|BR-M017|Khagaria
BR|BR-M018|Kishanganj
BR|BR-M019|Lakhisarai
BR|BR-M020|Madhepura
BR|BR-M021|Madhubani
BR|BR-M022|Munger
BR|BR-M023|Muzaffarpur
BR|BR-M024|Nalanda
BR|BR-M025|Nawada
BR|BR-M026|Patna
BR|BR-M027|Purnia
BR|BR-M028|Rohtas
BR|BR-M029|Saharsa
BR|BR-M030|Samastipur
BR|BR-M031|Saran
BR|BR-M032|Sheikhpura
BR|BR-M033|Sheohar
BR|BR-M034|Sitamarhi
BR|BR-M035|Siwan
BR|BR-M036|Supaul
BR|BR-M037|Vaishali
BR|BR-M038|West Champaran
CG|CG-M001|Balod
CG|CG-M002|Baloda Bazar
CG|CG-M003|Balrampur
CG|CG-M004|Bametara
CG|CG-C04|Bastar
CG|CG-M005|Bijapur
CG|CG-C02|Bilaspur
CG|CG-M006|Dakshin Bastar Dantewada
CG|CG-C09|Dhamtari
CG|CG-C03|Durg
CG|CG-M007|Gariaband
CG|CG-M008|Janjgir Champa
CG|CG-C10|Jashpur
CG|CG-M009|Kabeerdham
CG|CG-C12|Kanker
CG|CG-M010|Kondagaon
CG|CG-C05|Korba
CG|CG-M011|Koriya
CG|CG-C08|Mahasamund
CG|CG-M012|Mungeli
CG|CG-M013|Narayanpur
CG|CG-C06|Raigarh
CG|CG-C01|Raipur
CG|CG-C07|Rajnandgaon
CG|CG-M014|Sukma
CG|CG-M015|Surajpur
CG|CG-C11|Surguja
CH|CH-D001|Chandigarh
DD|DD-M001|Dadra and Nagar Haveli
DD|DD-M002|Daman
DD|DD-M003|Diu
DL|DL-M001|Delhi
GA|GA-M001|North Goa
GA|GA-M002|South Goa
GJ|GJ-M001|Ahmedabad
GJ|GJ-M002|Amreli
GJ|GJ-M003|Anand
GJ|GJ-M004|Aravalli
GJ|GJ-M005|Banaskantha
GJ|GJ-M006|Bharuch
GJ|GJ-M007|Bhavnagar
GJ|GJ-M008|Botad
GJ|GJ-M009|Chhota Udaipur
GJ|GJ-M010|Dahod
GJ|GJ-M011|Dang
GJ|GJ-M012|Devbhumi Dwarka
GJ|GJ-M013|Gandhinagar
GJ|GJ-M014|Gir Somnath
GJ|GJ-M015|Jamnagar
GJ|GJ-M016|Junagadh
GJ|GJ-M017|Kheda
GJ|GJ-M018|Kutch
GJ|GJ-M019|Mahisagar
GJ|GJ-M020|Mehsana
GJ|GJ-M021|Morbi
GJ|GJ-M022|Narmada
GJ|GJ-M023|Navsari
GJ|GJ-M024|Panchmahal
GJ|GJ-M025|Patan
GJ|GJ-M026|Porbandar
GJ|GJ-M027|Rajkot
GJ|GJ-M028|Sabarkantha
GJ|GJ-M029|Surat
GJ|GJ-M030|Surendranagar
GJ|GJ-M031|Tapi
GJ|GJ-M032|Vadodara
GJ|GJ-M033|Valsad
GJ|GJ-M034|Vav-Tharad
HP|HP-M001|Bilaspur
HP|HP-M002|Chamba
HP|HP-M003|Hamirpur
HP|HP-M004|Kangra
HP|HP-M005|Kinnaur
HP|HP-M006|Kullu
HP|HP-M007|Lahaul and Spiti
HP|HP-M008|Mandi
HP|HP-M009|Shimla
HP|HP-M010|Sirmaur
HP|HP-M011|Solan
HP|HP-M012|Una
HR|HR-M001|Ambala
HR|HR-M002|Bhiwani
HR|HR-M003|Charkhi Dadri
HR|HR-M004|Faridabad
HR|HR-M005|Fatehabad
HR|HR-M006|Gurugram
HR|HR-M007|Hisar
HR|HR-M008|Jhajjar
HR|HR-M009|Jind
HR|HR-M010|Kaithal
HR|HR-M011|Karnal
HR|HR-M012|Kurukshetra
HR|HR-M013|Mahendragarh
HR|HR-M014|Nuh
HR|HR-M015|Palwal
HR|HR-M016|Panchkula
HR|HR-M017|Panipat
HR|HR-M018|Rewari
HR|HR-M019|Rohtak
HR|HR-M020|Sirsa
HR|HR-M021|Sonipat
HR|HR-M022|Yamunanagar
JH|JH-M001|Bokaro
JH|JH-M002|Chatra
JH|JH-M003|Deoghar
JH|JH-M004|Dhanbad
JH|JH-M005|Dumka
JH|JH-M006|East Singhbhum
JH|JH-M007|Garhwa
JH|JH-M008|Giridih
JH|JH-M009|Godda
JH|JH-M010|Gumla
JH|JH-M011|Hazaribagh
JH|JH-M012|Jamtara
JH|JH-M013|Khunti
JH|JH-M014|Koderma
JH|JH-M015|Latehar
JH|JH-M016|Lohardaga
JH|JH-M017|Pakur
JH|JH-M018|Palamu
JH|JH-M019|Ramgarh
JH|JH-D001|Ranchi
JH|JH-M020|Sahibganj
JH|JH-M021|Saraikela-Kharsawan
JH|JH-M022|Simdega
JH|JH-M023|West Singhbhum
JK|JK-D001|Anantnag
JK|JK-D002|Bandipora
JK|JK-D003|Baramulla
JK|JK-D004|Budgam
JK|JK-M001|Doda
JK|JK-D005|Ganderbal
JK|JK-D006|Jammu
JK|JK-M002|Kathua
JK|JK-M003|Kishtwar
JK|JK-D007|Kulgam
JK|JK-D008|Kupwara
JK|JK-M004|Mirpur
JK|JK-M005|Muzaffarabad
JK|JK-D009|Pulwama
JK|JK-M006|Punch
JK|JK-M007|Rajouri
JK|JK-D010|Ramban
JK|JK-M008|Reasi
JK|JK-D011|Samba
JK|JK-D012|Shopian
JK|JK-D013|Srinagar
JK|JK-D015|Udhampur
KA|KA-M001|Bagalkote
KA|KA-C06|Ballari
KA|KA-C03|Belagavi
KA|KA-M002|Bengaluru Rural
KA|KA-C01|Bengaluru Urban
KA|KA-C12|Bidar
KA|KA-M003|Chamarajanagara
KA|KA-M004|Chikkaballapura
KA|KA-M005|Chikkamagaluru
KA|KA-M006|Chitradurga
KA|KA-C08|Dakshina Kannada
KA|KA-C10|Davanagere
KA|KA-C05|Dharwad
KA|KA-M007|Gadag
KA|KA-C11|Hassan
KA|KA-M008|Haveri
KA|KA-C04|Kalaburagi
KA|KA-M009|Kodagu
KA|KA-M010|Kolar
KA|KA-M011|Koppal
KA|KA-M012|Mandya
KA|KA-C02|Mysuru
KA|KA-M013|Raichur
KA|KA-M014|Ramanagara
KA|KA-C09|Shivamogga
KA|KA-C07|Tumakuru
KA|KA-M015|Udupi
KA|KA-M016|Uttara Kannada
KA|KA-M017|Vijayapura
KA|KA-M018|Yadgir
KL|KL-M001|Alappuzha
KL|KL-M002|Idukki
KL|KL-M003|Kannur
KL|KL-M004|Kasaragod
KL|KL-D001|Kochi
KL|KL-M005|Kollam
KL|KL-M006|Kottayam
KL|KL-D002|Kozhikode
KL|KL-M007|Malappuram
KL|KL-M008|Palakkad
KL|KL-M009|Pathanamthitta
KL|KL-D003|Thrissur
KL|KL-D004|Trivandrum
KL|KL-M010|Wayanad
LA|LA-M001|Kargil
LA|LA-M002|Leh
LD|LD-M001|Lakshadweep
MH|MH-M001|Ahmednagar
MH|MH-M002|Akola
MH|MH-M003|Amravati
MH|MH-M004|Aurangabad
MH|MH-M005|Beed
MH|MH-M006|Bhandara
MH|MH-M007|Buldhana
MH|MH-M008|Chandrapur
MH|MH-M009|Dhule
MH|MH-M010|Gadchiroli
MH|MH-M011|Gondia
MH|MH-M012|Hingoli
MH|MH-M013|Jalgaon
MH|MH-M014|Jalna
MH|MH-M015|Kolhapur
MH|MH-M016|Latur
MH|MH-M017|Mumbai
MH|MH-M018|Nagpur
MH|MH-M019|Nanded
MH|MH-M020|Nandurbar
MH|MH-M021|Nashik
MH|MH-M022|Osmanabad
MH|MH-M023|Palghar
MH|MH-M024|Parbhani
MH|MH-M025|Pune
MH|MH-M026|Raigad
MH|MH-M027|Ratnagiri
MH|MH-M028|Sangli
MH|MH-M029|Satara
MH|MH-M030|Sindhudurg
MH|MH-M031|Solapur
MH|MH-M032|Thane
MH|MH-M033|Wardha
MH|MH-M034|Washim
MH|MH-M035|Yavatmal
ML|ML-M001|East Garo Hills
ML|ML-M002|East Jaintia Hills
ML|ML-M003|East Khasi Hills
ML|ML-M004|North Garo Hills
ML|ML-M005|Ribhoi
ML|ML-M006|South Garo Hills
ML|ML-M007|South West Garo Hills
ML|ML-M008|South West Khasi Hills
ML|ML-M009|West Garo Hills
ML|ML-M010|West Jaintia Hills
ML|ML-M011|West Khasi Hills
MN|MN-M001|Bishnupur
MN|MN-M002|Chandel
MN|MN-M003|Churachandpur
MN|MN-M004|Imphal East
MN|MN-D002|Imphal West
MN|MN-M005|Jiribam
MN|MN-M006|Kakching
MN|MN-M007|Kamjong
MN|MN-M008|Kangpokpi
MN|MN-M009|Noney
MN|MN-M010|Pherzawl
MN|MN-M011|Senapati
MN|MN-M012|Tamenglong
MN|MN-M013|Tengnoupal
MN|MN-M014|Thoubal
MN|MN-M015|Ukhrul
MP|MP-M001|Agar Malwa
MP|MP-M002|Alirajpur
MP|MP-M003|Anuppur
MP|MP-D001|Ashoknagar
MP|MP-D002|Balaghat
MP|MP-D003|Barwani
MP|MP-D004|Betul
MP|MP-D005|Bhind
MP|MP-D006|Bhopal
MP|MP-M004|Burhanpur
MP|MP-D007|Chhatarpur
MP|MP-D008|Chhindwara
MP|MP-M005|Damoh
MP|MP-M006|Datia
MP|MP-D009|Dewas
MP|MP-D010|Dhar
MP|MP-M007|Dindori
MP|MP-D011|Guna
MP|MP-M008|Gwalior
MP|MP-D012|Harda
MP|MP-M009|Hoshangabad
MP|MP-D013|Indore
MP|MP-D014|Jabalpur
MP|MP-M010|Jhabua
MP|MP-M011|Katni
MP|MP-M012|Khandwa
MP|MP-M013|Khargone
MP|MP-D016|Mandla
MP|MP-M014|Mandsaur
MP|MP-D018|Morena
MP|MP-M015|Narsinghpur
MP|MP-M016|Neemuch
MP|MP-M017|Niwari
MP|MP-M018|Panna
MP|MP-D019|Raisen
MP|MP-M019|Rajgarh
MP|MP-D020|Ratlam
MP|MP-D021|Rewa
MP|MP-D022|Sagar
MP|MP-D023|Satna
MP|MP-M020|Sehore
MP|MP-M021|Seoni
MP|MP-M022|Shahdol
MP|MP-M023|Shajapur
MP|MP-D024|Sheopur
MP|MP-D025|Shivpuri
MP|MP-D026|Sidhi
MP|MP-D027|Singrauli
MP|MP-M024|Tikamgarh
MP|MP-D028|Ujjain
MP|MP-M025|Umaria
MP|MP-D029|Vidisha
MZ|MZ-D001|Aizawl
MZ|MZ-D002|Champhai
MZ|MZ-D003|Hnahthial
MZ|MZ-D004|Khawzawl
MZ|MZ-D005|Kolasib
MZ|MZ-D006|Lawngtlai
MZ|MZ-D007|Lunglei
MZ|MZ-D008|Mamit
MZ|MZ-D010|Serchhip
MZ|MZ-D011|Siaha
NL|NL-D003|Dimapur
NL|NL-M001|Kiphire
NL|NL-D004|Kohima
NL|NL-M002|Longleng
NL|NL-D006|Mokokchung
NL|NL-D007|Mon
NL|NL-M003|Peren
NL|NL-M004|Phek
NL|NL-M005|Tuensang
NL|NL-D009|Wokha
NL|NL-D010|Zunheboto
OD|OD-C12|Angul
OD|OD-M001|Balangir
OD|OD-C06|Balasore
OD|OD-C11|Bargarh
OD|OD-M002|Bhadrak
OD|OD-M003|Boudh
OD|OD-C02|Cuttack
OD|OD-M004|Deogarh
OD|OD-M005|Dhenkanal
OD|OD-M006|Gajapati
OD|OD-C04|Ganjam
OD|OD-M007|Jagatsinghpur
OD|OD-M008|Jajpur
OD|OD-M009|Jharsuguda
OD|OD-C10|Kalahandi
OD|OD-M010|Kandhamal
OD|OD-M011|Kendrapara
OD|OD-M012|Kendujhar
OD|OD-C01|Khordha
OD|OD-C09|Koraput
OD|OD-M013|Malkangiri
OD|OD-C08|Mayurbhanj
OD|OD-M014|Nabarangapur
OD|OD-M015|Nayagarh
OD|OD-M016|Nuapada
OD|OD-C03|Puri
OD|OD-M017|Rayagada
OD|OD-C07|Sambalpur
OD|OD-M018|Subarnapur
OD|OD-C05|Sundargarh
PB|PB-M001|Amritsar
PB|PB-M002|Barnala
PB|PB-M003|Bathinda
PB|PB-M004|Faridkot
PB|PB-D004|Fatehgarh Sahib
PB|PB-M005|Fazilka
PB|PB-M006|Ferozepur
PB|PB-M007|Gurdaspur
PB|PB-M008|Hoshiarpur
PB|PB-M009|Jalandhar
PB|PB-M010|Kapurthala
PB|PB-D005|Ludhiana
PB|PB-M011|Mansa
PB|PB-M012|Moga
PB|PB-M013|Pathankot
PB|PB-D007|Patiala
PB|PB-D008|Ropar
PB|PB-D009|S.A.S Nagar
PB|PB-M014|Sangrur
PB|PB-M015|Shahid Bhagat Singh Nagar
PB|PB-M016|Sri Muktsar Sahib
PB|PB-M017|Tarn Taran
PY|PY-M001|Karaikal
PY|PY-M002|Mahe
PY|PY-M003|Puducherry
PY|PY-M004|Yanam
RJ|RJ-D001|Ajmer
RJ|RJ-D002|Alwar
RJ|RJ-M001|Banswara
RJ|RJ-M002|Baran
RJ|RJ-M003|Barmer
RJ|RJ-M004|Bharatpur
RJ|RJ-M005|Bhilwara
RJ|RJ-D003|Bikaner
RJ|RJ-M006|Bundi
RJ|RJ-M007|Chittorgarh
RJ|RJ-M008|Churu
RJ|RJ-M009|Dausa
RJ|RJ-M010|Dholpur
RJ|RJ-D004|Dungarpur
RJ|RJ-M011|Ganganagar
RJ|RJ-M012|Hanumangarh
RJ|RJ-D005|Jaipur
RJ|RJ-M013|Jaisalmer
RJ|RJ-M014|Jalore
RJ|RJ-M015|Jhalawar
RJ|RJ-M016|Jhunjhunu
RJ|RJ-D006|Jodhpur
RJ|RJ-M017|Karauli
RJ|RJ-D007|Kota
RJ|RJ-M018|Nagaur
RJ|RJ-M019|Pali
RJ|RJ-M020|Pratapgarh
RJ|RJ-D008|Rajsamand
RJ|RJ-M021|Sawai Madhopur
RJ|RJ-M022|Sikar
RJ|RJ-M023|Sirohi
RJ|RJ-M024|Tonk
RJ|RJ-D009|Udaipur
SK|SK-M001|East Sikkim
SK|SK-M002|North Sikkim
SK|SK-M003|South Sikkim
SK|SK-M004|West Sikkim
TN|TN-M001|Ariyalur
TN|TN-M002|Chengalpattu
TN|TN-M003|Chennai
TN|TN-M004|Coimbatore
TN|TN-M005|Cuddalore
TN|TN-M006|Dharmapuri
TN|TN-M007|Dindigul
TN|TN-M008|Erode
TN|TN-M009|Kallakurichi
TN|TN-M010|Kancheepuram
TN|TN-M011|Kanyakumari
TN|TN-M012|Karur
TN|TN-M013|Krishnagiri
TN|TN-M014|Madurai
TN|TN-M015|Nagapattinam
TN|TN-M016|Namakkal
TN|TN-M017|Nilgiris
TN|TN-M018|Perambalur
TN|TN-M019|Pudukkottai
TN|TN-M020|Ramanathapuram
TN|TN-M021|Ranipet
TN|TN-M022|Salem
TN|TN-M023|Sivaganga
TN|TN-M024|Tenkasi
TN|TN-M025|Thanjavur
TN|TN-M026|Theni
TN|TN-M027|Thiruvallur
TN|TN-M028|Thiruvarur
TN|TN-M029|Thoothukkudi
TN|TN-M030|Tiruchirappalli
TN|TN-M031|Tirunelveli
TN|TN-M032|Tirupathur
TN|TN-M033|Tiruppur
TN|TN-M034|Tiruvannamalai
TN|TN-M035|Vellore
TN|TN-M036|Viluppuram
TN|TN-M037|Virudhunagar
TR|TR-D001|CMO (Dhalai)
TR|TR-D002|CMO (Khowai)
TR|TR-D003|CMO (North)
TR|TR-D004|CMO (South)
TR|TR-D005|CMO (Unakoti)
TR|TR-D006|CMO (West)
TR|TR-M001|Gomati
TR|TR-M002|Sipahijala
TS|TS-M001|Adilabad
TS|TS-M002|Bhadradri Kothagudem
TS|TS-M003|Hyderabad
TS|TS-M004|Jagtial
TS|TS-M005|Jangaon
TS|TS-M006|Jayashankar Bhupalapally
TS|TS-M007|Jogulamba Gadwal
TS|TS-M008|Kamareddy
TS|TS-M009|Karimnagar
TS|TS-M010|Khammam
TS|TS-M011|Komaram Bheem
TS|TS-M012|Mahabubabad
TS|TS-M013|Mahabubnagar
TS|TS-M014|Mancherial
TS|TS-M015|Medak
TS|TS-M016|Medchal Malkajgiri
TS|TS-M017|Mulugu
TS|TS-M018|Nagarkurnool
TS|TS-M019|Nalgonda
TS|TS-M020|Narayanpet
TS|TS-M021|Nirmal
TS|TS-M022|Nizamabad
TS|TS-M023|Peddapalli
TS|TS-M024|Rajanna Sircilla
TS|TS-M025|Ranga Reddy
TS|TS-M026|Sangareddy
TS|TS-M027|Siddipet
TS|TS-M028|Suryapet
TS|TS-M029|Vikarabad
TS|TS-M030|Wanaparthy
TS|TS-M031|Warangal Rural
TS|TS-M032|Warangal Urban
TS|TS-M033|Yadadri Bhuvanagiri
UK|UK-M001|Almora
UK|UK-M002|Bageshwar
UK|UK-M003|Chamoli
UK|UK-M004|Champawat
UK|UK-M005|Dehradun
UK|UK-M006|Haridwar
UK|UK-M007|Nainital
UK|UK-M008|Pauri Garhwal
UK|UK-M009|Pithoragarh
UK|UK-M010|Rudraprayag
UK|UK-M011|Tehri Garhwal
UK|UK-M012|Udham Singh Nagar
UK|UK-M013|Uttarkashi
UP|UP-C06|Agra
UP|UP-M001|Aligarh
UP|UP-M002|Ambedkar Nagar
UP|UP-M003|Amethi
UP|UP-M004|Amroha
UP|UP-M005|Auraiya
UP|UP-M006|Ayodhya
UP|UP-M007|Azamgarh
UP|UP-M008|Baghpat
UP|UP-M009|Bahraich
UP|UP-M010|Ballia
UP|UP-M011|Balrampur
UP|UP-M012|Banda
UP|UP-M013|Barabanki
UP|UP-C08|Bareilly
UP|UP-M014|Basti
UP|UP-M015|Bhadohi
UP|UP-M016|Bijnor
UP|UP-M017|Budaun
UP|UP-M018|Bulandshahr
UP|UP-M019|Chandauli
UP|UP-M020|Chitrakoot
UP|UP-M021|Deoria
UP|UP-M022|Etah
UP|UP-M023|Etawah
UP|UP-M024|Farrukhabad
UP|UP-M025|Fatehpur
UP|UP-M026|Firozabad
UP|UP-M027|Gautam Buddha Nagar
UP|UP-M028|Ghaziabad
UP|UP-M029|Ghazipur
UP|UP-C10|Gonda
UP|UP-C05|Gorakhpur
UP|UP-M030|Hamirpur
UP|UP-M031|Hapur
UP|UP-M032|Hardoi
UP|UP-M033|Hathras
UP|UP-M034|Jalaun
UP|UP-M035|Jaunpur
UP|UP-C12|Jhansi
UP|UP-M036|Kannauj
UP|UP-M037|Kanpur Dehat
UP|UP-C02|Kanpur Nagar
UP|UP-M038|Kasganj
UP|UP-M039|Kaushambi
UP|UP-M040|Kushinagar
UP|UP-M041|Lakhimpur Kheri
UP|UP-M042|Lalitpur
UP|UP-C01|Lucknow
UP|UP-M043|Maharajganj
UP|UP-M044|Mahoba
UP|UP-M045|Mainpuri
UP|UP-M046|Mathura
UP|UP-M047|Mau
UP|UP-C07|Meerut
UP|UP-M048|Mirzapur
UP|UP-M049|Moradabad
UP|UP-M050|Muzaffarnagar
UP|UP-M051|Pilibhit
UP|UP-M052|Pratapgarh
UP|UP-C04|Prayagraj
UP|UP-M053|Rae Bareli
UP|UP-M054|Rampur
UP|UP-M055|Saharanpur
UP|UP-M056|Sambhal
UP|UP-M057|Sant Kabir Nagar
UP|UP-C11|Shahjahanpur
UP|UP-M058|Shamli
UP|UP-M059|Shrawasti
UP|UP-M060|Siddharthnagar
UP|UP-C09|Sitapur
UP|UP-M061|Sonbhadra
UP|UP-M062|Sultanpur
UP|UP-M063|Unnao
UP|UP-C03|Varanasi
WB|WB-M001|Alipurduar
WB|WB-M002|Bankura
WB|WB-M003|Birbhum
WB|WB-M004|Cooch Behar
WB|WB-M005|Dakshin Dinajpur
WB|WB-M006|Darjeeling
WB|WB-M007|Hooghly
WB|WB-M008|Howrah
WB|WB-M009|Jalpaiguri
WB|WB-M010|Jhargram
WB|WB-M011|Kalimpong
WB|WB-M012|Kolkata
WB|WB-M013|Malda
WB|WB-M014|Murshidabad
WB|WB-M015|Nadia
WB|WB-M016|North 24 Parganas
WB|WB-M017|Paschim Bardhaman
WB|WB-M018|Paschim Medinipur
WB|WB-M019|Purba Bardhaman
WB|WB-M020|Purba Medinipur
WB|WB-M021|Purulia
WB|WB-M022|South 24 Parganas
WB|WB-M023|Uttar Dinajpur
""".strip().splitlines()

# Table schemas (column, BigQuery type). Same as dataset_design/upload_kkk_new_dataset.py,
# plus fact_smt_role.is_slt_confirmed, fact_one_day_reported and dim_person.igot_match.
SCHEMAS = {
    "dim_person": [
        ("person_id", "STRING"), ("full_name", "STRING"), ("designation", "STRING"),
        ("department_name", "STRING"), ("organisation_name", "STRING"), ("group_id", "STRING"),
        ("profile_state_id", "STRING"), ("profile_district_id", "STRING"), ("profile_district_raw", "STRING"),
        ("mobile", "STRING"), ("email", "STRING"), ("profile_updated_at", "TIMESTAMP"), ("igot_match", "STRING")],
    "fact_smt_role": [
        ("person_id", "STRING"), ("state_id", "STRING"), ("role_assigned_date", "DATE"), ("trained_date", "DATE"),
        ("mt_batch_id", "STRING"), ("mt_batch_date", "DATE"), ("is_active", "BOOL"), ("is_slt_confirmed", "BOOL")],
    "fact_one_day_reported": [
        ("person_id", "STRING"), ("state_id", "STRING"), ("district_id", "STRING"), ("district_raw", "STRING"),
        ("training_date", "DATE"), ("source", "STRING")],
    "dim_district": [
        ("district_id", "STRING"), ("district_name", "STRING"), ("state_id", "STRING"), ("lgd_district_code", "STRING")],
    "map_district_alias": [
        ("source_system", "STRING"), ("state_id", "STRING"), ("raw_district_name", "STRING"),
        ("district_id", "STRING"), ("mapped_by", "STRING"), ("mapped_on", "DATE")],
    "fact_batch": [
        ("batch_id", "STRING"), ("batch_name", "STRING"), ("batch_type", "STRING"), ("programme_id", "STRING"),
        ("state_id", "STRING"), ("district_id", "STRING"), ("geotag_district_raw", "STRING"), ("venue", "STRING"),
        ("geotag_latitude", "FLOAT64"), ("geotag_longitude", "FLOAT64"), ("start_date", "DATE"),
        ("end_date", "DATE"), ("is_cancelled", "BOOL"), ("created_at", "TIMESTAMP")],
    "fact_batch_trainer": [("batch_id", "STRING"), ("person_id", "STRING"), ("trainer_role", "STRING")],
    "fact_batch_participant": [
        ("batch_id", "STRING"), ("person_id", "STRING"), ("enrolled_at", "TIMESTAMP"),
        ("is_attended", "BOOL"), ("attendance_date", "DATE")],
}
EXTRA_DDL = [  # reference tables: add the columns the dashboards read; keep their rows
    "ALTER TABLE `{ds}.dim_state` ADD COLUMN IF NOT EXISTS annexure STRING",
    "ALTER TABLE `{ds}.dim_district` ADD COLUMN IF NOT EXISTS lgd_district_code STRING",
    "ALTER TABLE `{ds}.dim_role` ADD COLUMN IF NOT EXISTS is_cbc_admin BOOL",
    "ALTER TABLE `{ds}.fact_monthly_target` ADD COLUMN IF NOT EXISTS month_start_date DATE",
    "ALTER TABLE `{ds}.fact_monthly_target` ADD COLUMN IF NOT EXISTS smt_target_cumulative INT64",
    "UPDATE `{ds}.fact_monthly_target` SET month_start_date = SAFE.PARSE_DATE('%Y-%m-%d', CONCAT(SUBSTR(CAST(month_id AS STRING), 1, 7), '-01')) WHERE month_start_date IS NULL",
    """CREATE TABLE IF NOT EXISTS `{ds}.etl_refresh_log` (
         run_id STRING, started_at TIMESTAMP, finished_at TIMESTAMP, status STRING, message STRING)""",
    """CREATE TABLE IF NOT EXISTS `{ds}.fact_course_feedback` (
         feedback_id STRING, person_id STRING, batch_id STRING, course_id STRING, course_name STRING,
         state_id STRING, rating INT64, would_recommend BOOL, review_text STRING, recommendation_text STRING,
         is_course_completed BOOL, submitted_at TIMESTAMP)""",
]


# ---------------------------------------------------------------- helpers
def norm(text):
    """lower-case letters and digits only (accents removed)."""
    t = unicodedata.normalize("NFKD", str(text or "")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]", "", t.lower())


def clean(v):
    if v is None or (isinstance(v, float) and pd.isna(v)):
        return None
    s = re.sub(r"\s+", " ", str(v)).strip()
    return None if s.lower() in BLANK else s


def phone10(v):
    d = re.sub(r"\D", "", str(v or ""))
    if d.endswith(".0"):
        d = d[:-2]
    d = d[-10:] if len(d) >= 10 else ""
    return d if re.fullmatch(r"[6-9]\d{9}", d) else None


def email_of(v):
    s = (clean(v) or "").lower()
    return s if re.fullmatch(r"[^@\s]+@[^@\s]+\.[a-z]{2,}", s) else None


TITLES = {"dr", "shri", "smt", "mr", "mrs", "ms", "kumari", "sri", "prof", "er"}


def name_tokens(name):
    return [t for t in re.split(r"[^a-z]+", str(name or "").lower()) if len(t) > 1 and t not in TITLES]


def name_similarity(a, b):
    ta, tb = name_tokens(a), name_tokens(b)
    if not ta or not tb:
        return 0.0
    seq = difflib.SequenceMatcher(None, " ".join(sorted(ta)), " ".join(sorted(tb))).ratio()
    shared = len(set(ta) & set(tb)) / min(len(set(ta)), len(set(tb)))
    return max(seq, shared)


def parse_date(v):
    """Excel date number, 14.08.2026, 14-08-2026, 14/08/2026, 2026-08-14; None if not a plausible date."""
    s = clean(v)
    if s is None:
        return None
    d = None
    if isinstance(v, (dt.date, dt.datetime, pd.Timestamp)):
        d = pd.Timestamp(v).date()
    elif re.fullmatch(r"\d{5}(\.0+)?", s):
        d = (pd.Timestamp("1899-12-30") + pd.Timedelta(days=int(float(s)))).date()
    elif re.match(r"^\d{4}-\d{1,2}-\d{1,2}", s):
        d = pd.to_datetime(s[:10], errors="coerce")
        d = None if pd.isna(d) else d.date()
    elif re.fullmatch(r"\d{1,2}[./-]\d{1,2}[./-]\d{4}", s):
        d = pd.to_datetime(re.sub(r"[./]", "-", s), format="%d-%m-%Y", errors="coerce")
        d = None if pd.isna(d) else d.date()
    if d is None or d < EARLIEST_TRAINING_DATE or d > dt.date.today():
        return None
    return d


def find_col(df, accepted):
    by = {norm(c): c for c in df.columns}
    for a in accepted:
        if norm(a) in by:
            return by[norm(a)]
    return None


# ---------------------------------------------------------------- workbook
def read_workbook(sheets, report):
    """sheets: {sheet name: DataFrame (all text)} -> one row per workbook line."""
    rows = []
    for role, (pattern, cols) in SHEETS.items():
        matched = [n for n in sheets if re.search(pattern, n.strip().lower())]
        if not matched and role in ("SMT", "ONE_DAY"):
            report["problems"].append(f"sheet for {role} not found (looked for /{pattern}/); sheets: {list(sheets)}")
        for sn in matched:
            df = sheets[sn]
            found = {c: find_col(df, acc) for c, acc in cols.items()}
            if found.get("state") is None or found.get("name") is None:
                report["problems"].append(f"sheet '{sn}': State or Name column not found ({list(df.columns)})")
                continue
            n = 0
            for i, r in df.iterrows():
                rec = {c: (r[src] if src is not None else None) for c, src in found.items()}
                name, ph, em = clean(rec.get("name")), phone10(rec.get("phone")), email_of(rec.get("email"))
                if not (name or ph or em):
                    continue
                rows.append(dict(role="SMT" if role == "MT_DETAIL" else role, sheet=sn, excel_row=i + 2,
                                 state_raw=clean(rec.get("state")), name=name,
                                 designation=clean(rec.get("designation")), department=clean(rec.get("department")),
                                 district_raw=clean(rec.get("district")), phone=ph, email=em,
                                 date=parse_date(rec.get("date")) if role == "ONE_DAY" else None))
                n += 1
            report["sheets"].append(f"{sn}: {n:,} people rows as {role}")
    df = pd.DataFrame(rows).astype(object)
    return df.where(df.notna(), None)          # missing values as None, never NaN


def match_states(wb, states, report):
    lookup = {}
    for sid, sname in states:
        lookup[norm(sname)] = sid
        lookup[norm(sid)] = sid
    for alias, canon in STATE_ALIASES.items():
        if norm(canon) in lookup:
            lookup[norm(alias)] = lookup[norm(canon)]

    def one(v):
        if v is None:
            return None
        k = norm(v)
        if k in lookup:
            return lookup[k]
        close = difflib.get_close_matches(k, list(lookup), n=1, cutoff=0.88)
        return lookup[close[0]] if close else None

    wb["state_id"] = wb["state_raw"].map(one)
    bad = wb[wb["state_id"].isna()]
    if len(bad):
        report["warnings"].append(
            f"{len(bad)} row(s) with an unknown State were left out: "
            + ", ".join(f"'{r.state_raw}' ({r.sheet} row {r.excel_row})" for r in bad.head(10).itertuples()))
    return wb[wb["state_id"].notna()].copy()


def build_districts(existing, report):
    """Official list + any other rows of the current dim_district."""
    off = []
    for line in OFFICIAL_DISTRICTS:
        sid, did, name = line.split("|", 2)
        off.append(dict(district_id=did, district_name=name, state_id=sid, lgd_district_code=None))
    for line in EXTRA_DISTRICTS:
        sid, did, name = line.split("|", 2)
        off.append(dict(district_id=did, district_name=name, state_id=sid, lgd_district_code=None))
    d = pd.DataFrame(off)
    if existing is not None and len(existing):
        ex = existing.copy()
        ex["district_id"] = ex["district_id"].astype(str)
        codes = ex.dropna(subset=["lgd_district_code"]).set_index("district_id")["lgd_district_code"].to_dict() \
            if "lgd_district_code" in ex else {}
        d["lgd_district_code"] = d["district_id"].map(codes)
        ex = ex[ex["district_id"].notna() & ex["state_id"].notna() & ex["district_name"].notna()
                & ~ex["district_id"].isin(["nan", "None", ""])]
        extra = ex[~ex["district_id"].isin(d["district_id"]) & ~ex["district_id"].str.endswith("_NA")]
        extra = extra.drop_duplicates("district_id")
        if len(extra):
            report["warnings"].append(f"dim_district: {len(extra)} row(s) of the current table are not official "
                                      "districts; kept as they are")
            d = pd.concat([d, extra[["district_id", "district_name", "state_id"]].assign(
                lgd_district_code=extra.get("lgd_district_code"))], ignore_index=True)
    return d


def match_districts(wb, districts, report):
    by_state = {}
    for r in districts.itertuples():
        key = norm(re.sub(r"\bdistrict\b|\bdist\b", "", str(r.district_name), flags=re.I))
        by_state.setdefault(r.state_id, {}).setdefault(key, r.district_id)
    cache, unmatched = {}, {}

    def one(sid, raw):
        if raw is None or (isinstance(raw, float) and pd.isna(raw)):
            return None
        k0 = norm(re.sub(r"\bdistrict\b|\bdist\.?\b", "", raw, flags=re.I))
        if (sid, k0) in cache:
            return cache[(sid, k0)]
        cand = by_state.get(sid, {})
        k = k0 if k0 in cand else DISTRICT_ALIASES.get(k0, k0)
        res = cand.get(k)
        if res is None and k:      # an official name inside a longer text, e.g. "DIET, Tehri Garhwal, Pin-249001"
            inside = {v for kk, v in cand.items() if len(kk) >= 5 and kk in k}
            inside |= {cand[a2] for a1, a2 in DISTRICT_ALIASES.items() if len(a1) >= 5 and a1 in k and a2 in cand}
            if len(inside) == 1:
                res = inside.pop()
        if res is None and k:
            starts = [v for kk, v in cand.items() if kk.startswith(k) or k.startswith(kk)]
            if len(set(starts)) == 1:
                res = starts[0]
        if res is None and k:
            close = difflib.get_close_matches(k, list(cand), n=1, cutoff=0.85)
            res = cand[close[0]] if close else None
        if res is None:
            unmatched[(sid, raw)] = unmatched.get((sid, raw), 0) + 1
        cache[(sid, k0)] = res
        return res

    wb["district_id"] = [one(s, d) for s, d in zip(wb["state_id"], wb["district_raw"])]
    given = wb["district_raw"].notna()
    report["summary"].append(f"districts: {int(given.sum()):,} rows give a district, "
                             f"{int((given & wb['district_id'].notna()).sum()):,} matched to the district list")
    report["unmatched_districts"] = pd.DataFrame(
        [dict(state_id=s_, district_text=r_, rows=n_) for (s_, r_), n_ in sorted(unmatched.items(), key=lambda kv: -kv[1])],
        columns=["state_id", "district_text", "rows"])
    if unmatched:
        top = sorted(unmatched.items(), key=lambda kv: -kv[1])[:25]
        report["warnings"].append("district names not matched (shown as 'District not available'; full list in "
                                  "kkk_unmatched_districts.csv; add them to DISTRICT_ALIASES): " + "; ".join(f"{s}: {r} ({n})" for (s, r), n in top))
    alias = (wb[given][["state_id", "district_raw", "district_id"]].drop_duplicates(["state_id", "district_raw"])
             .rename(columns={"district_raw": "raw_district_name"}))
    alias.insert(0, "source_system", "KKK_WORKBOOK")
    alias["mapped_by"] = "load_kkk_workbook.py"
    alias["mapped_on"] = dt.date.today()
    return wb, alias


# ---------------------------------------------------------------- people
def resolve_people(wb, igot, groups, report):
    """Give every workbook row a person_id: the iGOT user_id when matched, else a stable KKK- id."""
    igot = igot.copy() if igot is not None else pd.DataFrame(
        columns=["user_id", "full_name", "designation", "email", "phone", "groups", "mdo_name", "status", "updated"])
    by_phone, by_email = {}, {}
    for r in igot.itertuples():
        if r.phone:
            by_phone.setdefault(r.phone, []).append(r)
        if r.email:
            by_email.setdefault(r.email, []).append(r)
    names_per_phone = wb.dropna(subset=["phone"]).groupby("phone")["name"].apply(
        lambda s: len({" ".join(sorted(name_tokens(x))) for x in s if x})).to_dict()

    def rank(c):
        return (str(c.status) == "1", str(c.updated or ""))

    def match(r):
        pc = by_phone.get(r.phone, []) if r.phone else []
        ec = by_email.get(r.email, []) if r.email else []
        both = [c for c in pc if c.email and c.email == r.email]
        if both:
            return max(both, key=rank), "phone+email"
        if ec:
            best = max(ec, key=lambda c: (name_similarity(r.name, c.full_name), rank(c)))
            return best, "email"
        if pc:
            best = max(pc, key=lambda c: (name_similarity(r.name, c.full_name), rank(c)))
            if name_similarity(r.name, best.full_name) >= 0.5 or (len(pc) == 1 and names_per_phone.get(r.phone, 1) <= 1):
                return best, "phone"
        return None, "none"

    ids, how, ig = [], [], []
    for r in wb.itertuples():
        c, h = match(r)
        if c is not None:
            ids.append(str(c.user_id)); how.append(h); ig.append(c)
        else:
            basis = "|".join([" ".join(sorted(name_tokens(r.name))), r.phone or r.email or r.state_id or ""])
            ids.append("KKK-" + hashlib.sha1(basis.encode()).hexdigest()[:10]); how.append("none"); ig.append(None)
    wb = wb.copy()
    wb["person_id"], wb["igot_match"] = ids, how
    wb["igot"] = ig

    # Group from the iGOT 'groups' field -> dim_group.group_id
    gmap = [(norm(n), gid) for gid, n in groups]

    def group_of(c):
        if c is None or not c.groups:
            return None
        t = norm(c.groups)
        hits = [gid for n, gid in sorted(gmap, key=lambda x: -len(x[0])) if n and n in t]
        return hits[0] if hits else None

    wb["group_id"] = [group_of(c) for c in wb["igot"]]
    m = wb.drop_duplicates("person_id")
    report["summary"].append(
        f"people: {m['person_id'].nunique():,} distinct; matched to iGOT user_detail: "
        f"{int((m['igot_match'] != 'none').sum()):,} "
        f"(phone+email {int((m['igot_match'] == 'phone+email').sum()):,}, email {int((m['igot_match'] == 'email').sum()):,}, "
        f"phone {int((m['igot_match'] == 'phone').sum()):,}); not matched: {int((m['igot_match'] == 'none').sum()):,}; "
        f"with a Group: {int(m['group_id'].notna().sum()):,}")
    return wb


def build_tables(sheets, refs):
    """Pure transformation (no BigQuery): returns (tables, report)."""
    report = dict(sheets=[], summary=[], warnings=[], problems=[])
    wb = read_workbook(sheets, report)
    if wb.empty:
        report["problems"].append("no people rows read from the workbook")
        return {}, report
    wb = match_states(wb, refs["states"], report)
    districts = build_districts(refs.get("districts"), report)
    known = {sid for sid, _ in refs["states"]}
    off_states = set(districts["state_id"].dropna()) - {"nan", "None", ""}
    missing = sorted(off_states - known)
    if len(missing) > len(off_states) / 2:
        report["problems"].append(f"dim_state codes do not match the district list's State codes (missing {missing[:10]}...): "
                                  "the district table and map would be empty. Check dim_state.state_id.")
    elif missing:
        report["warnings"].append(f"State codes in the district list but not in dim_state (their districts will not show): {missing}")
    wb, alias = match_districts(wb, districts, report)
    wb = resolve_people(wb, refs.get("igot"), refs.get("groups", []), report)
    cert = refs.get("cert_dates") or {}
    now = pd.Timestamp.now(tz="UTC")

    # dim_person: one row per person; workbook values first, iGOT values to fill the gaps
    order = {"SLT": 0, "SMT": 1, "ONE_DAY": 2}
    wb["_o"] = wb["role"].map(order)
    people = []
    for pid, g in wb.sort_values(["_o", "excel_row"]).groupby("person_id", sort=False):
        first = lambda col: next((v for v in g[col] if v is not None and not (isinstance(v, float) and pd.isna(v))), None)
        c = next((x for x in g["igot"] if x is not None), None)
        people.append(dict(
            person_id=pid,
            full_name=first("name") or (c.full_name if c is not None else None),
            designation=first("designation") or (c.designation if c is not None else None),
            department_name=(c.mdo_name if c is not None else None),
            organisation_name=first("department"),
            group_id=first("group_id"),
            profile_state_id=first("state_id"),
            profile_district_id=first("district_id"),
            profile_district_raw=first("district_raw"),
            mobile=first("phone") or (c.phone if c is not None else None),
            email=first("email") or (c.email if c is not None else None),
            profile_updated_at=now,
            igot_match=g["igot_match"].iloc[0]))
    dim_person = pd.DataFrame(people)

    # fact_smt_role: SMT sheets + SLT sheet (an SLT is an SMT)
    smt_rows = wb[wb["role"].isin(["SMT", "SLT"])].sort_values(["_o", "excel_row"])
    slt_ids = set(wb.loc[wb["role"] == "SLT", "person_id"])
    smt = smt_rows.drop_duplicates("person_id")
    fact_smt_role = pd.DataFrame(dict(
        person_id=smt["person_id"].values, state_id=smt["state_id"].values,
        role_assigned_date=None, trained_date=[cert.get(p) for p in smt["person_id"]],
        mt_batch_id=None, mt_batch_date=None, is_active=True,
        is_slt_confirmed=[p in slt_ids for p in smt["person_id"]]))
    extra_slt = slt_ids - set(wb.loc[wb["role"] == "SMT", "person_id"])
    if extra_slt:
        report["warnings"].append(f"{len(extra_slt)} SLT(s) are not in the SMT lists: added as SMTs too")
    states_multi = smt_rows.groupby("person_id")["state_id"].nunique()
    if (states_multi > 1).any():
        report["warnings"].append(f"{int((states_multi > 1).sum())} SMT(s) are listed under two States: the first is used")

    # fact_one_day_reported: one row per participant; earliest training date; that row's State and district
    od = wb[wb["role"] == "ONE_DAY"].copy()
    od["training_date"] = [cert.get(p) or d for p, d in zip(od["person_id"], od["date"])]
    od = od.sort_values(["training_date", "excel_row"], na_position="last").drop_duplicates("person_id")
    fact_one_day = pd.DataFrame(dict(
        person_id=od["person_id"].values, state_id=od["state_id"].values, district_id=od["district_id"].values,
        district_raw=od["district_raw"].values, training_date=od["training_date"].values,
        source="KKK workbook: 1day training participants"))

    dups = len(wb) - wb.drop_duplicates(["person_id", "role"]).shape[0]
    report["summary"] += [
        f"SMTs: {len(fact_smt_role):,} (confirmed Eligible SLTs among them: {int(fact_smt_role['is_slt_confirmed'].sum())})",
        f"One-Day participants: {len(fact_one_day):,} (with a training date: {int(fact_one_day['training_date'].notna().sum()):,})",
        f"repeated rows of the same person collapsed: {dups:,}",
        f"SMTs with a trained date: {int(fact_smt_role['trained_date'].notna().sum()):,}"
        + ("" if cert else " (set KKK_CONTENT_IDS to take dates from iGOT certificates)"),
    ]
    by_state = (fact_smt_role.groupby("state_id").size().rename("SMTs").to_frame()
                .join(fact_one_day.groupby("state_id").size().rename("One-Day"), how="outer").fillna(0).astype(int))
    report["by_state"] = by_state

    tables = {
        "dim_person": dim_person,
        "fact_smt_role": fact_smt_role,
        "fact_one_day_reported": fact_one_day,
        "dim_district": districts,
        "map_district_alias": alias,
        "fact_batch": pd.DataFrame(columns=[c for c, _ in SCHEMAS["fact_batch"]]),
        "fact_batch_trainer": pd.DataFrame(columns=[c for c, _ in SCHEMAS["fact_batch_trainer"]]),
        "fact_batch_participant": pd.DataFrame(columns=[c for c, _ in SCHEMAS["fact_batch_participant"]]),
    }
    for t, df in tables.items():
        tables[t] = typed(df, SCHEMAS[t])
    return tables, report


def typed(df, schema):
    out = pd.DataFrame(index=range(len(df)))
    df = df.reset_index(drop=True)
    for c, t in schema:
        s = df[c] if c in df else pd.Series([None] * len(df))
        if t == "STRING":
            out[c] = s.astype(object).where(s.notna(), None).map(lambda v: None if v is None else str(v))
        elif t == "DATE":
            out[c] = pd.Series([v if isinstance(v, dt.date) else None for v in s], dtype=object)
        elif t == "TIMESTAMP":
            out[c] = pd.to_datetime(s, utc=True)
        elif t == "BOOL":
            out[c] = s.astype("boolean")
        elif t == "INT64":
            out[c] = pd.to_numeric(s, errors="coerce").astype("Int64")
        elif t == "FLOAT64":
            out[c] = pd.to_numeric(s, errors="coerce").astype("float64")
    return out


# ---------------------------------------------------------------- BigQuery
def read_refs(client, wb_phones, wb_emails):
    q = lambda sql, params=None: client.query(
        sql, job_config=bigquery.QueryJobConfig(query_parameters=params or [])).to_dataframe()
    refs = {}
    refs["states"] = list(q(f"SELECT CAST(state_id AS STRING) AS state_id, state_name FROM `{KKK_DATASET}.dim_state`")
                          .itertuples(index=False, name=None))
    refs["groups"] = list(q(f"SELECT CAST(group_id AS STRING) AS group_id, group_name FROM `{KKK_DATASET}.dim_group`")
                          .itertuples(index=False, name=None))
    try:
        refs["districts"] = q(f"SELECT * FROM `{KKK_DATASET}.dim_district`")
        if "lgd_district_code" not in refs["districts"]:
            refs["districts"]["lgd_district_code"] = None
    except Exception:
        refs["districts"] = None
    refs["igot"] = q(f"""
        SELECT CAST(u.user_id AS STRING) AS user_id, u.full_name, u.designation,
               LOWER(TRIM(u.email)) AS email,
               RIGHT(REGEXP_REPLACE(IFNULL(u.phone_number, ''), r'\\D', ''), 10) AS phone,
               u.groups, o.mdo_name, CAST(u.status AS STRING) AS status,
               u.profile_last_updated_date AS updated
        FROM `{IGOT_DATASET}.user_detail` AS u
        LEFT JOIN `{IGOT_DATASET}.L_org_hierarchy` AS o ON o.mdo_id = u.mdo_id
        WHERE RIGHT(REGEXP_REPLACE(IFNULL(u.phone_number, ''), r'\\D', ''), 10) IN UNNEST(@phones)
           OR LOWER(TRIM(u.email)) IN UNNEST(@emails)""",
        [bigquery.ArrayQueryParameter("phones", "STRING", sorted(wb_phones)),
         bigquery.ArrayQueryParameter("emails", "STRING", sorted(wb_emails))])
    refs["igot"]["phone"] = refs["igot"]["phone"].map(lambda p: p if p and len(p) == 10 else None)
    refs["igot"]["email"] = refs["igot"]["email"].map(lambda e: e or None)
    refs["cert_dates"] = {}
    return refs


def read_cert_dates(client, user_ids):
    if not KKK_CONTENT_IDS or not user_ids:
        return {}
    df = client.query(f"""
        SELECT CAST(user_id AS STRING) AS user_id,
               MIN(COALESCE(SAFE_CAST(SUBSTR(first_certificate_generated_on, 1, 10) AS DATE),
                            SAFE_CAST(SUBSTR(first_completed_on, 1, 10) AS DATE))) AS d
        FROM `{IGOT_DATASET}.user_enrolments`
        WHERE content_id IN UNNEST(@cids) AND CAST(user_id AS STRING) IN UNNEST(@uids)
        GROUP BY 1""", job_config=bigquery.QueryJobConfig(query_parameters=[
            bigquery.ArrayQueryParameter("cids", "STRING", KKK_CONTENT_IDS),
            bigquery.ArrayQueryParameter("uids", "STRING", sorted(user_ids))])).to_dataframe()
    return {r.user_id: r.d for r in df.itertuples() if r.d is not None and pd.notna(r.d)}


def table_exists(client, table_id):
    try:
        client.get_table(table_id)
        return True
    except Exception:
        return False


def load(client, name, df):
    table_id = f"{KKK_DATASET}.{name}"
    cfg = bigquery.LoadJobConfig(schema=[bigquery.SchemaField(c, t) for c, t in SCHEMAS[name]],
                                 write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE)
    job = client.load_table_from_dataframe(df, table_id, job_config=cfg)
    job.result()
    return job.output_rows


def print_report(report, tables):
    print("\nSheets read:")
    for s in report["sheets"]:
        print("  ", s)
    print("\nSummary:")
    for s in report["summary"]:
        print("  ", s)
    if "by_state" in report:
        print("\nBy State/UT:\n" + report["by_state"].to_string())
    for w in report["warnings"]:
        print("\nWARNING:", w)
    if tables:
        print("\nTables to load:")
        for t, df in tables.items():
            print(f"   {KKK_DATASET}.{t:24s} {len(df):>7,} rows")


def main():
    started = pd.Timestamp.now(tz="UTC")
    sheets = pd.read_excel(xlsx_path, sheet_name=None, dtype=str)
    sheets = {n: df.rename(columns=lambda c: str(c).strip()) for n, df in sheets.items()}
    client = bigquery.Client.from_service_account_json(key_path, project=PROJECT)

    pre = read_workbook(sheets, dict(sheets=[], summary=[], warnings=[], problems=[]))
    refs = read_refs(client, set(pre["phone"].dropna()), set(pre["email"].dropna()))
    print(f"iGOT user_detail rows found for the workbook's phones / e-mails: {len(refs['igot']):,}")
    if KKK_CONTENT_IDS:
        refs["cert_dates"] = read_cert_dates(client, set(refs["igot"]["user_id"]))
    tables, report = build_tables(sheets, refs)
    print_report(report, tables)
    if report["problems"]:
        print(f"\n{len(report['problems'])} problem(s) - nothing changed:")
        for p in report["problems"]:
            print("  -", p)
        sys.exit(1)
    um = report.get("unmatched_districts")
    if um is not None and len(um):
        um.to_csv("kkk_unmatched_districts.csv", index=False, encoding="utf-8-sig")
        print(f"\n{len(um)} unmatched district names written to kkk_unmatched_districts.csv "
              f"({int(um['rows'].sum())} rows)")
    if CHECK_ONLY:
        print("\nCHECK_ONLY = True: nothing changed in BigQuery.")
        return

    answer = input(f"\nDelete the previous programme data in {KKK_DATASET} and load the workbook? Type yes: ")
    if answer.strip().lower() != "yes":
        print("Stopped. Nothing changed.")
        return
    stamp = started.strftime("%Y%m%d_%H%M")
    if BACKUP:
        for t in tables:
            tid = f"{KKK_DATASET}.{t}"
            if table_exists(client, tid):
                client.query(f"CREATE TABLE `{tid}_bak_{stamp}` COPY `{tid}`").result()
                print(f"  backup   {t}_bak_{stamp}")
    for sql in EXTRA_DDL:
        client.query(sql.format(ds=KKK_DATASET)).result()
    failed = []
    for t, df in tables.items():
        try:
            print(f"  loaded   {t:24s} {load(client, t, df):>7,} rows")
        except Exception as e:
            failed.append(t)
            print(f"  FAILED   {t}: {e}")
    status = "FAILED" if failed else "SUCCESS"
    msg = (f"Failed: {', '.join(failed)}" if failed else "KKK workbook loaded: " + "; ".join(report["summary"][:3]))
    client.query(f"""INSERT INTO `{KKK_DATASET}.etl_refresh_log` (run_id, started_at, finished_at, status, message)
                     VALUES (@id, @s, CURRENT_TIMESTAMP(), @st, @m)""",
                 job_config=bigquery.QueryJobConfig(query_parameters=[
                     bigquery.ScalarQueryParameter("id", "STRING", f"KKK-WORKBOOK-{stamp}"),
                     bigquery.ScalarQueryParameter("s", "TIMESTAMP", started.to_pydatetime()),
                     bigquery.ScalarQueryParameter("st", "STRING", status),
                     bigquery.ScalarQueryParameter("m", "STRING", msg[:1000])])).result()
    if failed:
        sys.exit(f"\n{len(failed)} table(s) failed: {', '.join(failed)}. Backups are in *_bak_{stamp}.")
    print(f"\nDone ({status}). Next: bq_dataset in manifest.lkml = \"{KKK_DATASET}\", deploy, "
          "then 'Clear cache and refresh' on the dashboards.")


if __name__ == "__main__":
    main()
