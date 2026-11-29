"""
Build the Karmayogi Kartavya Karyakram v2 dataset (one CSV per table) from the
previous dataset, adding demo person-level and batch-level data.

  Existing tables  : carried over unchanged (text 'nan' cleaned to empty), with
                     the new v2 columns added.
  Person level     : expanded from fact_batch_activity, so every State has exactly
                     the SMTs and One-Day Participants of fact_state_snapshot
                     (1,198 SMTs, 1,882 One-Day Participants) with the activity
                     rows' district, designation, group and date.
  Demo additions   : November 2026 batches, ongoing and future batches, trainers,
                     absentees, a few withdrawn SMT roles and cancelled batches.
                     Names, mobiles (9000xxxxxx), e-mails (@example.gov.in),
                     departments, venues and IDs are synthetic.

Deterministic (fixed seed): re-running gives identical files.
Usage: python build_kkk_new_dataset.py   (paths below)
"""
import datetime as dt
import importlib.util
import math
import os
import random
import uuid

import pandas as pd

HERE = os.path.dirname(os.path.abspath(__file__))
OLD_DIR = os.environ.get("KKK_OLD_DIR", os.path.join(HERE, "previous_dataset"))   # previous dataset CSVs
OUT_DIR = os.environ.get("KKK_OUT_DIR", os.path.join(HERE, "kkk_new_dataset"))
AS_OF = dt.date(2026, 11, 29)          # demo "today" the data was built for
SEED = 20261129
rng = random.Random(SEED)

spec = importlib.util.spec_from_file_location("upload", os.path.join(HERE, "upload_kkk_new_dataset.py"))
upload = importlib.util.module_from_spec(spec)
spec.loader.exec_module(upload)
SCHEMA = upload.SCHEMA


def old(name):
    df = pd.read_csv(os.path.join(OLD_DIR, f"{name}.csv"), dtype=str, keep_default_na=False, encoding="utf-8-sig")
    return df.replace({"nan": "", "NaN": "", "None": ""})


def d(s):
    return dt.date.fromisoformat(s)


# ============================================================ existing tables
state = old("dim_state")
PRIORITY = {"MP", "AP", "RJ", "JK", "HR", "TR", "CG", "OD"}            # Annexure A
state["annexure"] = state.state_id.map(lambda s: "A" if s in PRIORITY else "B")
SNAME = dict(zip(state.state_id, state.state_name))
SLATLON = {r.state_id: (float(r.latitude), float(r.longitude)) for r in state.itertuples()}

district = old("dim_district")
district = district[district.state_id.isin(state.state_id)].copy()     # drops the 2 note rows
district["lgd_district_code"] = ""
DNAME = dict(zip(district.district_id, district.district_name))
DSTATE = dict(zip(district.district_id, district.state_id))

role = old("dim_role")
role["is_cbc_admin"] = role.role_id.map(lambda r: "true" if r == "CBC_ADMIN" else "false")
sec = old("sec_user_state_access")
group = old("dim_group")
snap = old("fact_state_snapshot")
SNAP = snap.set_index("state_id")
ddate, desig, assess, act = old("dim_date"), old("dim_designation"), old("fact_assessment"), old("fact_batch_activity")
DESIG = dict(zip(desig.designation_id, desig.designation_name))
DESIG_GROUP = dict(zip(desig.designation_id, desig.group_id))

# fact_monthly_target: month_start_date + spec section 10 cumulative SMT headcount target
target = old("fact_monthly_target")
target["month_start_date"] = target.month_id + "-01"
PLAN = ["2026-11", "2026-12", "2027-01", "2027-02", "2027-03"]
ANNEX = dict(zip(state.state_id, state.annexure))


def cumulative_target(st, month):
    if month not in PLAN:
        return ""
    s = SNAP.loc[st]
    base, req = int(s.smt_trained_till_aug or 0), int(s.smt_required or 0)
    balance = max(int(s.smt_batches_required or 0) - int(s.smt_batches or 0), 0)
    months = 4 if ANNEX[st] == "A" else 5                            # A: Nov-Feb, B: Nov-Mar
    per_month = math.ceil(balance / months) * 35
    return str(min(base + per_month * (PLAN.index(month) + 1), req))


target["smt_target_cumulative"] = [cumulative_target(r.state_id, r.month_id) for r in target.itertuples()]

# ============================================================ synthetic people
REGION = {"OD": "od", "JK": "jk", "LA": "jk", "PB": "pb", "CH": "pb", "HR": "hr", "UP": "hindi", "BR": "hindi",
          "DL": "hindi", "JH": "hindi", "MP": "hindi", "AN": "hindi", "UK": "uk", "RJ": "rj", "CG": "cg",
          "MH": "mh", "GA": "mh", "GJ": "gj", "DD": "gj", "KA": "ka", "KL": "kl", "LD": "kl", "AP": "ap",
          "TS": "ap", "TN": "tn", "PY": "tn", "WB": "bn", "TR": "bn", "AS": "as", "MN": "mn", "MZ": "mz",
          "NL": "nl", "SK": "sk", "AR": "ne", "ML": "ml"}
FIRST = {
    "hindi": "Aarti Abhishek Anjali Ankit Anupam Archana Ashish Deepika Gaurav Garima Hemant Jyoti Kavita Lalit Mamta Manish Nidhi Pankaj Pooja Pradeep Preeti Rakesh Rashmi Ritu Rohit Sangeeta Saurabh Shweta Sunil Swati Tarun Varsha Vikas Vinita",
    "uk": "Anita Bhupendra Deepa Dinesh Geeta Harish Kamla Mahesh Meena Naveen Pushpa Rajendra Sarita Suresh Uma Yogesh",
    "rj": "Anil Bhavna Dharmendra Gayatri Hemlata Jitendra Kailash Kusum Mahendra Manju Narendra Pushpendra Rekha Sushila Vandana Vijay",
    "cg": "Anamika Bhupesh Chandrika Dhaneshwar Durga Ishwar Kiran Leela Mohan Neelam Prabha Ramesh Sabita Tikeshwar Usha Yamini",
    "od": "Ananya Bijay Chinmayee Debasish Gitanjali Itishree Jagannath Lipika Manas Nirupama Prasanta Rashmita Sasmita Soumya Subrat Swagatika Tapas Truptimayee",
    "jk": "Aadil Afshana Bilal Farooq Ifra Imran Insha Javed Mehvish Nazia Rafiq Rubina Sajad Shazia Tariq Uzma",
    "pb": "Amandeep Baljit Charanjit Gurpreet Harjinder Harpreet Jaspreet Kamaljit Manpreet Navdeep Parminder Rajwinder Simranjit Sukhwinder",
    "hr": "Ajay Babita Dinesh Kavita Mukesh Neelam Pawan Poonam Rajbir Santosh Sunita Vikram",
    "mh": "Aditya Amruta Ganesh Kalpana Madhuri Mangesh Nilesh Pallavi Prachi Rahul Sachin Shubhangi Snehal Tushar Vaishali",
    "gj": "Alpesh Bhavika Chirag Dhruv Hetal Jignesh Kinjal Mehul Nirali Parth Rinku Urvashi",
    "ka": "Anitha Basavaraj Chaitra Girish Kavya Lokesh Manjunath Nagaraj Pavithra Prakash Raghavendra Shilpa Shivakumar Vidya",
    "kl": "Anoop Aswathy Biju Deepthi Jiji Lekha Midhun Neethu Praveen Remya Sajith Sreeja Sunil Vineetha",
    "ap": "Anusha Bhaskar Chandra Durga Haritha Kiran Lakshmi Mahesh Prasad Ramya Sailaja Srinivas Swapna Venkatesh",
    "tn": "Anbu Bharathi Dhanalakshmi Gowri Karthik Kavitha Murugan Priya Ramesh Sangeetha Senthil Suganya Vignesh",
    "bn": "Abhijit Arpita Debjani Indranil Jayanta Mousumi Partha Rituparna Sanjoy Sharmistha Subhrajit Tanushree",
    "as": "Bhaskar Bidisha Chandan Dipankar Jahnabi Mridul Nilakshi Pranjal Rupjyoti Trishna",
    "mn": "Bembem Ibomcha Ibeyaima Kiranmala Nanao Premila Sanatombi Somorendro Thoiba Tomba",
    "mz": "Lalremruata Lalthanzuala Malsawmtluanga Vanlalhruaia Zothanpuii Lalnunmawii Lalrinpuii Zosangliana",
    "nl": "Atoka Imna Kevi Lanu Sentila Temsu Thejao Vikuo Akum Neikhrielie",
    "sk": "Dawa Karma Pema Sonam Tshering Pasang Diki Ongmu",
    "ne": "Tage Nabam Yame Oter Tadar Yalam Mepung Kaling",
    "ml": "Banteilang Ibakordor Phrangki Daphisha Wanshan Iohbor Badap Lamphrang",
}
LAST = {
    "hindi": "Agarwal Chaudhary Dubey Gupta Jain Kushwaha Mishra Pandey Rai Saxena Sharma Shukla Singh Srivastava Tiwari Tripathi Verma Yadav",
    "uk": "Bisht Joshi Negi Pant Rawat Bhatt Kandpal Bora Chauhan",
    "rj": "Choudhary Meena Rathore Shekhawat Sharma Jat Bishnoi Purohit Vyas",
    "cg": "Sahu Verma Dewangan Sinha Patel Tandon Kurre Netam Dhruw",
    "od": "Behera Biswal Das Jena Mishra Mohanty Mohapatra Nayak Panda Pradhan Rout Sahoo Swain Tripathy",
    "jk": "Bhat Dar Lone Malik Mir Raina Rather Sheikh Wani Kaul",
    "pb": "Bajwa Brar Dhillon Gill Grewal Kaur Sandhu Sidhu Singh Arora",
    "hr": "Dahiya Hooda Malik Sangwan Yadav Sheoran Kadian Saini",
    "mh": "Deshmukh Gaikwad Jadhav Joshi Kulkarni More Patil Pawar Shinde",
    "gj": "Desai Mehta Parmar Patel Solanki Trivedi Vaghela Rathod",
    "ka": "Gowda Hegde Kulkarni Murthy Naik Rao Shetty Patil",
    "kl": "Joseph Kurian Menon Nair Pillai Thomas Varghese Warrier",
    "ap": "Chowdary Naidu Rao Reddy Raju Sastry Varma Prasad",
    "tn": "Krishnan Murugan Natarajan Pandian Rajan Selvam Subramanian Sundaram",
    "bn": "Banerjee Bhattacharya Chakraborty Das Debbarma Dutta Ghosh Roy Saha Sarkar",
    "as": "Baruah Bora Das Gogoi Hazarika Kalita Saikia",
    "mn": "Khumukcham Laishram Ningthoujam Thokchom Wahengbam Yumnam",
    "mz": "Chhangte Hmar Khiangte Pachuau Ralte Sailo",
    "nl": "Ao Jamir Kire Longkumer Sakhrie Sumi Yepthomi",
    "sk": "Bhutia Gurung Lepcha Rai Tamang Sherpa",
    "ne": "Pertin Tayeng Riba Doji Ering Taki",
    "ml": "Kharkongor Lyngdoh Marak Sangma Syiem Nongrum",
}
FIRST = {k: v.split() for k, v in FIRST.items()}
LAST = {k: v.split() for k, v in LAST.items()}
AVOID = {("naveen", "patnaik"), ("mamata", "banerjee"), ("amit", "shah"), ("rahul", "gandhi")}

DEPT_RULES = [
    (("professor", "lecturer", "faculty", "college"), "Higher Education Department"),
    (("teacher", "tgt", "pgt", "head master", "headmaster", "school", "scert", "diet", "beo"), "School Education Department"),
    (("medical", "nurse", "doctor", "health", "pharmac", "specialist", "resident", "ayurved", "anm", "lab tech", "hospital"), "Health and Family Welfare Department"),
    (("engineer", " je ", " je(", "civil", " ee ", " sdo ", "overseer"), "Public Works Department"),
    (("tehsildar", "patwari", "revenue", "collector", " sdm", "kanungo", "survey", "settlement"), "Revenue and Disaster Management Department"),
    (("agricultur", "horticult", "krishi", "seed", "soil", "atma"), "Agriculture and Farmers Welfare Department"),
    (("police", "constable", "sub-inspector", "havildar", " hav", "nb/sub", "sepoy", " dsp"), "Home Department (Police)"),
    (("forest", "ranger", "acf", "dfo", "wildlife"), "Forest and Environment Department"),
    (("panchayat", "bdo", "block", "gram", "rural"), "Panchayati Raj and Rural Development Department"),
    (("cdpo", "anganwadi", "wcd", "child", "women", "icds"), "Women and Child Development Department"),
    (("labour",), "Labour and Employment Department"),
    (("excise",), "Excise Department"),
    (("statistic", "economic", "planning"), "Planning and Convergence Department"),
    (("finance", "account", "treasury", "audit", "cashier"), "Finance Department"),
    (("computer", "programmer", "data entry", "operator", " it ", "system"), "Electronics and Information Technology Department"),
    (("training", "trainer", "research"), "General Administration Department (Training)"),
    (("mining", "geolog", "mines"), "Mines and Geology Department"),
    (("veterinar", "animal", "livestock", "fisher"), "Animal Husbandry and Fisheries Department"),
]
GENERIC_DEPTS = ["General Administration Department", "Revenue and Disaster Management Department",
                 "Panchayati Raj and Rural Development Department", "Health and Family Welfare Department",
                 "School Education Department", "Home Department (Police)", "Housing and Urban Development Department",
                 "Food Supplies and Consumer Welfare Department", "Social Justice and Empowerment Department",
                 "Water Resources Department"]

# Clean districts for new demo batches and people (the master has office names and duplicates)
CLEAN_DISTRICTS = {st: [x for x in district[district.state_id == st].district_id] for st in district.state_id.unique()}
for st, drop in {"AP": ["AP-D023"], "JK": ["JK-D014"], "PB": ["PB-D001", "PB-D002", "PB-D003", "PB-D009"],
                 "NL": ["NL-D001", "NL-D005", "NL-D008", "NL-D011"], "MN": ["MN-D003"], "MH": ["MH-D001"],
                 "TR": ["TR-D007", "TR-D008", "TR-D009", "TR-D010", "TR-D011"]}.items():
    CLEAN_DISTRICTS[st] = [x for x in CLEAN_DISTRICTS[st] if x not in drop]
CLEAN_DISTRICTS["UK"] = []        # Uttarakhand entries are office names, not districts
VENUE_DISTRICT = {"OD": "OD-C01", "MP": "MP-D006", "UP": "UP-C01", "RJ": "RJ-D005", "JK": "JK-D013", "PB": "PB-D010",
                  "KA": "KA-C02", "KL": "KL-D004", "AP": "AP-D005", "MZ": "MZ-D001", "NL": "NL-D004", "MN": "MN-D002",
                  "CG": "CG-C01", "DL": "DL-D001", "CH": "CH-D001", "JH": "JH-D001", "TR": "TR-D006"}
ATI = {"OD": "Gopabandhu Academy of Administration, Bhubaneswar",
       "MP": "R.C.V.P. Noronha Academy of Administration, Bhopal",
       "UP": "Uttar Pradesh Academy of Administration and Management, Lucknow",
       "RJ": "HCM Rajasthan State Institute of Public Administration, Jaipur",
       "JK": "J&K Institute of Management, Public Administration and Rural Development, Srinagar",
       "PB": "Mahatma Gandhi State Institute of Public Administration, Chandigarh",
       "HR": "Haryana Institute of Public Administration, Gurugram",
       "UK": "Dr. R.S. Tolia Uttarakhand Academy of Administration, Nainital",
       "KA": "Administrative Training Institute, Mysuru", "KL": "Institute of Management in Government, Thiruvananthapuram",
       "AP": "Andhra Pradesh Human Resource Development Institute, Bapatla", "MH": "YASHADA, Pune",
       "GJ": "Sardar Patel Institute of Public Administration, Ahmedabad", "WB": "Administrative Training Institute, Kolkata",
       "BR": "Bihar Institute of Public Administration and Rural Development, Gaya",
       "JH": "Shri Krishna Institute of Public Administration, Ranchi", "MZ": "Administrative Training Institute, Aizawl",
       "NL": "Administrative Training Institute, Kohima", "TR": "State Institute of Public Administration and Rural Development, Agartala"}

people, smt_roles, batches, trainers, participants = [], [], [], [], []
PERSON = {}
seq = {"person": 0, "batch": {}}


def department(designation):
    x = f" {designation.lower()} "
    r = rng.random()
    if r < 0.07:
        return "", ""                                              # Department not available
    if r < 0.10:
        return "", "Collectorate"                                  # only organisation on profile
    for keys, dept in DEPT_RULES:
        if any(k in x for k in keys):
            return dept, ""
    return rng.choice(GENERIC_DEPTS), ""


def make_name(st):
    reg = REGION.get(st, "hindi")
    while True:
        f, l = rng.choice(FIRST[reg]), rng.choice(LAST[reg])
        if (f.lower(), l.lower()) not in AVOID:
            return f, l


def new_person(st, district_id="", designation_id="", group_id="", kind="", designation_text=None, dept=None):
    seq["person"] += 1
    n = seq["person"]
    pid = str(uuid.UUID(int=rng.getrandbits(128), version=4))
    f, l = make_name(st)
    if designation_text is None:
        designation_text = DESIG.get(designation_id, "")
    dept_name, org = dept if dept else department(designation_text)
    if org:
        org = f"Collectorate, {DNAME[district_id]}" if district_id else f"{SNAME[st]} Secretariat"
    raw = DNAME.get(district_id, "")
    if raw and rng.random() < 0.15:
        raw = raw.upper()
    p = dict(person_id=pid, full_name=f"{f} {l}", designation=designation_text, department_name=dept_name,
             organisation_name=org, group_id=group_id, profile_state_id=st, profile_district_id=district_id,
             profile_district_raw=raw, mobile=f"9000{n:06d}",
             email=f"{f.lower()}.{l.lower()}.{n}@example.gov.in",
             profile_updated_at=(dt.datetime(2026, 4, 1, 4, 0) + dt.timedelta(minutes=rng.randint(0, 342 * 24 * 60))).strftime("%Y-%m-%d %H:%M:%S"),
             _kind=kind)
    people.append(p)
    PERSON[pid] = p
    return pid


def template_person(st, kind, district_hint=None):
    """New person whose district / designation / group follow the State's activity rows."""
    rows = ACT_BY_STATE.get(st)
    if rows is not None and len(rows):
        t = rows.iloc[rng.randrange(len(rows))]
        dist = t.district_id if t.district_id in DSTATE and DSTATE[t.district_id] == st else ""
        desig_id, grp = t.designation_id, t.group_id
    else:
        desig_id = rng.choice(list(DESIG))
        grp, dist = DESIG_GROUP.get(desig_id, ""), ""
    if district_hint is not None and rng.random() < 0.85:
        dist = district_hint
    if rng.random() < 0.03:
        grp = ""                                                   # Group not available
    if dist and dist not in CLEAN_DISTRICTS.get(st, []) and district_hint is None:
        dist = rng.choice(CLEAN_DISTRICTS[st]) if CLEAN_DISTRICTS.get(st) else ""
    return new_person(st, dist, desig_id, grp, kind)


def new_batch(st, btype, start, end, district_id="", venue=None, cancelled=False, geotag_raw=None, n_label=None):
    key = (st, btype)
    seq["batch"][key] = seq["batch"].get(key, 0) + 1
    n = seq["batch"][key]
    code = "SMT" if btype == "SMT" else "1D"
    bid = f"BT-{st}-{code}-{n:03d}"
    if btype == "SMT":
        name = f"{SNAME[st]} State Master Trainer Batch {n:02d}"
        venue = venue or ATI.get(st, f"State Administrative Training Institute, {SNAME[st]}")
    else:
        place = DNAME.get(district_id, SNAME[st])
        name = f"{place} One-Day Batch {n:02d}"
        venue = venue or (rng.choice(["Collectorate Conference Hall, ", "District Panchayat Resource Centre, ",
                                      "Block Development Office Hall, "]) + place if district_id
                          else f"Venue not geotagged ({SNAME[st]})")
    lat, lon = SLATLON[st]
    jitter = 0.35 if btype == "ONE_DAY" else 0.05
    batches.append(dict(
        batch_id=bid, batch_name=name, batch_type=btype,
        programme_id="BP-SMT-2026" if btype == "SMT" else "BP-ONE-DAY-2026",
        state_id=st, district_id=district_id,
        geotag_district_raw=geotag_raw if geotag_raw is not None else DNAME.get(district_id, ""),
        venue=venue, geotag_latitude=f"{lat + rng.gauss(0, jitter):.5f}", geotag_longitude=f"{lon + rng.gauss(0, jitter):.5f}",
        start_date=start.isoformat(), end_date=end.isoformat(), is_cancelled="true" if cancelled else "false",
        created_at=(dt.datetime.combine(start - dt.timedelta(days=21), dt.time(5, 0)) + dt.timedelta(minutes=rng.randint(0, 600))).strftime("%Y-%m-%d %H:%M:%S")))
    return bid


def enrol(bid, pid, start, attended, attendance_date):
    enrolled = dt.datetime.combine(start - dt.timedelta(days=rng.randint(3, 20)), dt.time(4, 0)) + dt.timedelta(minutes=rng.randint(0, 720))
    participants.append(dict(batch_id=bid, person_id=pid, enrolled_at=enrolled.strftime("%Y-%m-%d %H:%M:%S"),
                             is_attended="" if attended is None else ("true" if attended else "false"),
                             attendance_date=attendance_date.isoformat() if attendance_date else ""))


def add_trainer(bid, pid, role):
    trainers.append(dict(batch_id=bid, person_id=pid, trainer_role=role))


act["participants_trained"] = act.participants_trained.astype(int)
act["batch_count"] = act.batch_count.astype(int)
act["date"] = act.batch_date.map(d)
ACT_BY_STATE = {st: g for st, g in act[act.participants_trained > 0].groupby("state_id")}

# National Master Trainers (they train the SMTs; they are not SMTs themselves)
NMT = [new_person("DL", "", "", "G1", "national_trainer", designation_text="National Master Trainer",
                  dept=("Capacity Building Commission", "")) for _ in range(10)]

# ============================================================ base: SMTs (snapshot)
STATE_SMTS = {}
smt_batch_i = 0
for st, g in act[act.batch_type == "SMT"].groupby("state_id"):
    g = g.sort_values(["date", "activity_id"])
    expected = int(SNAP.loc[st].smt_trained or 0)
    if expected == 0:
        continue
    slots = []
    for r in g[g.batch_count > 0].itertuples():
        slots += [(r.date, r.district_id)] * r.batch_count
    assert len(slots) == int(SNAP.loc[st].smt_batches), st
    blist = []
    for date, dist in sorted(slots):
        dist = dist if dist in DSTATE and DSTATE[dist] == st else VENUE_DISTRICT.get(st, "")
        bid = new_batch(st, "SMT", date, date + dt.timedelta(days=4), dist)
        add_trainer(bid, NMT[smt_batch_i % 10], "LEAD")
        add_trainer(bid, NMT[(smt_batch_i + 3) % 10], "CO")
        smt_batch_i += 1
        blist.append((date, date + dt.timedelta(days=4), bid))
    STATE_SMTS[st] = []
    for r in g[g.participants_trained > 0].itertuples():
        before = [b for b in blist if b[0] <= r.date]
        start, end, bid = before[-1] if before else blist[0]
        for _ in range(r.participants_trained):
            dist = r.district_id if r.district_id in DSTATE and DSTATE[r.district_id] == st else ""
            pid = new_person(st, dist, r.designation_id, r.group_id, "smt")
            trained = max(r.date, end)
            smt_roles.append(dict(person_id=pid, state_id=st, role_assigned_date=(trained + dt.timedelta(days=rng.randint(0, 3))).isoformat(),
                                  trained_date=trained.isoformat(), mt_batch_id=bid, mt_batch_date=start.isoformat(), is_active="true"))
            enrol(bid, pid, start, True, end)
            STATE_SMTS[st].append((trained, pid))
    for start, end, bid in blist:                                   # a few trainees did not complete
        for _ in range(rng.randint(1, 3)):
            enrol(bid, template_person(st, "smt_absent"), start, False, end)
    assert len(STATE_SMTS[st]) == expected, (st, len(STATE_SMTS[st]), expected)

# Core trainer rotation per State: 2 lead trainers and 2 co-trainers (earliest-trained SMTs)
CORE = {}
for st, lst in STATE_SMTS.items():
    lst.sort()
    ids = [p for _, p in lst]
    CORE[st] = (ids[0], ids[1 % len(ids)], ids[2 % len(ids)], ids[3 % len(ids)])
rot = {}


def one_day_trainers(st, bid, lead_co=None):
    if lead_co:
        lead, co = lead_co
    else:
        i = rot.get(st, 0)
        rot[st] = i + 1
        c = CORE[st]
        lead, co = c[i % 2], c[2 + i % 2]
    add_trainer(bid, lead, "LEAD")
    add_trainer(bid, co, "CO")


# ============================================================ base: One-Day Participants (snapshot)
OD_BASE = {}
for st, g in act[act.batch_type == "One-Day"].groupby("state_id"):
    expected = int(SNAP.loc[st].one_day_trained or 0)
    if expected == 0:
        continue
    g = g.sort_values(["date", "activity_id"])
    slots = []
    for r in g[g.batch_count > 0].itertuples():
        slots += [(r.date, r.district_id)] * r.batch_count
    assert len(slots) == int(SNAP.loc[st].one_day_batches), st
    blist = []
    for date, dist in sorted(slots):
        dist = dist if dist in DSTATE and DSTATE[dist] == st else ""
        bid = new_batch(st, "ONE_DAY", date, date, dist)
        x = CORE[st]
        if st == "OD":
            one_day_trainers(st, bid, (x[0], x[2]))          # Odisha: X lead, Y co (Eligible SLT design below)
        else:
            one_day_trainers(st, bid)
        blist.append((date, dist, bid))
    count = 0
    for r in g[g.participants_trained > 0].itertuples():
        same = [b for b in blist if b[1] == r.district_id] or blist
        date, bdist, bid = min(same, key=lambda b: (abs((b[0] - r.date).days), b[2]))
        for _ in range(r.participants_trained):
            dist = r.district_id if r.district_id in DSTATE and DSTATE[r.district_id] == st else ""
            pid = new_person(st, dist, r.designation_id, r.group_id, "one_day")
            enrol(bid, pid, date, True, date)
            count += 1
    for date, bdist, bid in blist:                                   # absentees
        for _ in range(rng.randint(0, 3)):
            enrol(bid, template_person(st, "one_day_absent", bdist), date, False, date)
    assert count == expected, (st, count, expected)
    OD_BASE[st] = len(blist)

# A few withdrawn SMT roles (not counted on the dashboards)
for st in ("OD", "MP", "UP"):
    first_batch = next(b for b in batches if b["state_id"] == st and b["batch_type"] == "SMT")
    pid = template_person(st, "smt_withdrawn")
    s = d(first_batch["start_date"])
    smt_roles.append(dict(person_id=pid, state_id=st, role_assigned_date=(s + dt.timedelta(days=6)).isoformat(),
                          trained_date=(s + dt.timedelta(days=4)).isoformat(), mt_batch_id=first_batch["batch_id"],
                          mt_batch_date=s.isoformat(), is_active="false"))
    enrol(first_batch["batch_id"], pid, s, True, s + dt.timedelta(days=4))

# ============================================================ demo: November 2026 onwards
NOV_SMT = [("MP", "2026-11-03", 35), ("MP", "2026-11-17", 35), ("CG", "2026-11-10", 35), ("RJ", "2026-11-16", 35),
           ("JK", "2026-11-09", 35), ("AP", "2026-11-04", 35), ("TR", "2026-11-18", 35), ("CH", "2026-11-12", 35),
           ("MZ", "2026-11-02", 35), ("MZ", "2026-11-16", 35), ("NL", "2026-11-03", 35), ("NL", "2026-11-10", 35),
           ("NL", "2026-11-17", 35)]
for st, start, n in NOV_SMT:
    s = d(start)
    e = s + dt.timedelta(days=4)
    bid = new_batch(st, "SMT", s, e, VENUE_DISTRICT.get(st, ""))
    add_trainer(bid, NMT[smt_batch_i % 10], "LEAD"); add_trainer(bid, NMT[(smt_batch_i + 3) % 10], "CO"); smt_batch_i += 1
    for _ in range(n):
        pid = template_person(st, "smt_nov")
        smt_roles.append(dict(person_id=pid, state_id=st, role_assigned_date=(e + dt.timedelta(days=rng.randint(1, 3))).isoformat(),
                              trained_date=e.isoformat(), mt_batch_id=bid, mt_batch_date=s.isoformat(), is_active="true"))
        enrol(bid, pid, s, True, e)
    for _ in range(rng.randint(1, 3)):
        enrol(bid, template_person(st, "smt_absent"), s, False, e)

ONGOING_SMT = [("UP", "2026-11-24", "2026-12-12", 36, 20), ("KA", "2026-11-26", "2026-12-05", 35, 24),
               ("MP", "2026-11-27", "2026-12-11", 37, 18), ("PB", "2026-11-25", "2026-12-09", 36, 22)]
for st, start, end, enrolled, present in ONGOING_SMT:
    s, e = d(start), d(end)
    bid = new_batch(st, "SMT", s, e, VENUE_DISTRICT.get(st, ""))
    add_trainer(bid, NMT[smt_batch_i % 10], "LEAD"); add_trainer(bid, NMT[(smt_batch_i + 3) % 10], "CO"); smt_batch_i += 1
    for i in range(enrolled):
        enrol(bid, template_person(st, "smt_ongoing"), s, True if i < present else None, AS_OF if i < present else None)

FUTURE_SMT = [("HR", "2026-12-07"), ("OD", "2026-12-08"), ("JK", "2026-12-14"), ("AP", "2026-12-15"), ("GJ", "2026-12-15"),
              ("TN", "2027-01-05"), ("RJ", "2027-01-06"), ("CG", "2027-01-11"), ("TR", "2027-01-12"), ("MP", "2027-01-18"),
              ("BR", "2027-01-19"), ("WB", "2027-02-02"), ("HR", "2027-02-08")]
for st, start in FUTURE_SMT:
    s = d(start)
    bid = new_batch(st, "SMT", s, s + dt.timedelta(days=4), VENUE_DISTRICT.get(st, ""))
    add_trainer(bid, NMT[smt_batch_i % 10], "LEAD"); add_trainer(bid, NMT[(smt_batch_i + 3) % 10], "CO"); smt_batch_i += 1
    for _ in range(rng.randint(30, 38)):
        enrol(bid, template_person(st, "smt_future"), s, None, None)

# One-Day batches. Odisha trainers are chosen so that exactly 2 SMTs reach 5 conducted batches:
# X leads the base batch + Nov 1-4 (5), Y co-trains them (5); Z and W take the rest (< 5).
NOV_1D = {"OD": ["2026-11-03", "2026-11-06", "2026-11-10", "2026-11-13", "2026-11-17", "2026-11-20"],
          "CG": ["2026-11-05", "2026-11-12", "2026-11-19", "2026-11-26"], "UP": ["2026-11-04", "2026-11-11", "2026-11-18", "2026-11-25"],
          "JK": ["2026-11-06", "2026-11-13", "2026-11-20"], "MN": ["2026-11-07", "2026-11-21"], "NL": ["2026-11-12", "2026-11-24"],
          "KA": ["2026-11-14", "2026-11-27"], "PB": ["2026-11-18", "2026-11-26"], "RJ": ["2026-11-19", "2026-11-25"], "AP": ["2026-11-21"]}
ONGOING_1D = {"OD": ["2026-11-29"], "CG": ["2026-11-29"]}
FUTURE_1D = {"OD": ["2026-12-02", "2026-12-09", "2026-12-16", "2027-01-06"], "CG": ["2026-12-03", "2026-12-10", "2027-01-07"],
             "UP": ["2026-12-02", "2026-12-16", "2027-01-13"], "JK": ["2026-12-04", "2026-12-18"], "MP": ["2026-12-05", "2026-12-19"],
             "KA": ["2026-12-11", "2027-01-08"], "PB": ["2026-12-10", "2027-01-14"], "RJ": ["2026-12-12", "2027-01-09"],
             "MN": ["2026-12-17"], "NL": ["2026-12-18"], "KL": ["2027-01-15"], "TR": ["2027-01-16"], "AP": ["2026-12-21"]}
dist_rot = {}


def next_district(st):
    lst = CLEAN_DISTRICTS.get(st) or [""]
    i = dist_rot.get(st, 0)
    dist_rot[st] = i + 1
    return lst[i % len(lst)]


def od_lead_co(i_nov):
    x = CORE["OD"]
    return (x[0], x[2]) if i_nov < 4 else (x[1], x[3])


for st, dates in NOV_1D.items():
    for i, ds in enumerate(dates):
        s = d(ds)
        dist, raw = next_district(st), None
        if st == "OD" and i == 0:
            dist, raw = "OD-C01", "Khurda"                         # geotag spelling mapped through map_district_alias
        if st == "RJ" and i == 1:
            dist, raw = "", "Location not resolved"                # geotag outside any district
        bid = new_batch(st, "ONE_DAY", s, s, dist, geotag_raw=raw)
        one_day_trainers(st, bid, od_lead_co(i) if st == "OD" else None)
        for _ in range(rng.randint(24, 32)):
            enrol(bid, template_person(st, "one_day_nov", dist), s, True, s)
        for _ in range(rng.randint(1, 3)):
            enrol(bid, template_person(st, "one_day_absent", dist), s, False, s)

for st, dates in ONGOING_1D.items():
    for ds in dates:
        s = d(ds)
        dist = next_district(st)
        bid = new_batch(st, "ONE_DAY", s, s, dist)
        one_day_trainers(st, bid, (CORE["OD"][1], CORE["OD"][3]) if st == "OD" else None)
        for i in range(30):
            enrol(bid, template_person(st, "one_day_ongoing", dist), s, True if i < 18 else None, s if i < 18 else None)

for st, dates in FUTURE_1D.items():
    for ds in dates:
        s = d(ds)
        dist = next_district(st)
        bid = new_batch(st, "ONE_DAY", s, s, dist)
        one_day_trainers(st, bid, (CORE["OD"][1], CORE["OD"][3]) if st == "OD" else None)
        for _ in range(rng.randint(25, 35)):
            enrol(bid, template_person(st, "one_day_future", dist), s, None, None)

# Cancelled batches (left out everywhere on the dashboards)
bid = new_batch("UP", "ONE_DAY", d("2026-12-09"), d("2026-12-09"), "UP-C03", cancelled=True)
one_day_trainers("UP", bid)
bid = new_batch("JH", "SMT", d("2026-12-01"), d("2026-12-05"), "JH-D001", cancelled=True)
add_trainer(bid, NMT[0], "LEAD")

# ============================================================ map_district_alias, etl_refresh_log
alias = []
for r in district.itertuples():
    alias.append(dict(source_system="IGOT_PROFILE", state_id=r.state_id, raw_district_name=r.district_name, district_id=r.district_id))
    alias.append(dict(source_system="IGOT_PROFILE", state_id=r.state_id, raw_district_name=r.district_name.upper(), district_id=r.district_id))
    alias.append(dict(source_system="GEOTAG", state_id=r.state_id, raw_district_name=f"{r.district_name} District", district_id=r.district_id))
for st, raw, did in [("OD", "Khurda", "OD-C01"), ("OD", "Baleshwar", "OD-C06"), ("OD", "Baragarh", "OD-C11"),
                     ("OD", "Anugul", "OD-C12"), ("OD", "Mayurbhanja", "OD-C08"), ("JK", "Srinagr", "JK-D013"),
                     ("PB", "S.A.S Nagar", "PB-D010"), ("PB", "Mohali", "PB-D010"), ("UP", "Allahabad", "UP-C04"),
                     ("KA", "Bangalore Urban", "KA-C01"), ("KA", "Mysore", "KA-C02"),
                     ("OD", "Bhubaneswar", ""), ("RJ", "Location not resolved", ""), ("PB", "Chd", "")]:
    alias.append(dict(source_system="GEOTAG" if st != "PB" else "IGOT_PROFILE", state_id=st, raw_district_name=raw, district_id=did))
alias = pd.DataFrame(alias).drop_duplicates(subset=["source_system", "state_id", "raw_district_name"])
alias["mapped_by"] = alias.district_id.map(lambda x: "demo" if x else "")
alias["mapped_on"] = alias.district_id.map(lambda x: "2026-11-20" if x else "")

etl = pd.DataFrame([
    dict(run_id="DEMO-20261126", started_at="2026-11-26 20:00:00", finished_at="2026-11-26 20:18:00", status="SUCCESS", message="Demo refresh"),
    dict(run_id="DEMO-20261127", started_at="2026-11-27 20:00:00", finished_at="2026-11-27 20:04:00", status="FAILED", message="Demo failed refresh (ignored by Data as on)"),
    dict(run_id="DEMO-20261128", started_at="2026-11-28 20:00:00", finished_at="2026-11-28 20:16:00", status="SUCCESS", message="Demo refresh"),
])

# ============================================================ write
TABLES = {
    "dim_state": state, "dim_district": district, "dim_role": role, "sec_user_state_access": sec,
    "fact_monthly_target": target, "dim_group": group, "fact_state_snapshot": snap, "dim_date": ddate,
    "dim_designation": desig, "fact_assessment": assess, "fact_batch_activity": act.drop(columns=["date"]),
    "dim_person": pd.DataFrame(people).drop(columns=["_kind"]), "fact_smt_role": pd.DataFrame(smt_roles),
    "fact_batch": pd.DataFrame(batches), "fact_batch_trainer": pd.DataFrame(trainers).drop_duplicates(),
    "fact_batch_participant": pd.DataFrame(participants), "map_district_alias": alias, "etl_refresh_log": etl,
}
os.makedirs(OUT_DIR, exist_ok=True)
for name, df in TABLES.items():
    cols = [c for c, _, _ in SCHEMA[name]]
    missing = set(cols) - set(df.columns)
    assert not missing, (name, missing)
    df[cols].astype(str).replace({"nan": "", "None": ""}).to_csv(
        os.path.join(OUT_DIR, f"{name}.csv"), index=False, encoding="utf-8-sig", lineterminator="\r\n")
    print(f"  {name:24s} {len(df):>6,} rows")
KINDS = pd.Series([p["_kind"] for p in people]).value_counts()
print("people by kind:", KINDS.to_dict())
