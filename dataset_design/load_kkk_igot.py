# pip install pandas pyarrow google-cloud-bigquery
"""
Load the KKK batches from iGOT (blended programmes) into kkk_dataset, for the Looker dashboards.
Replaces load_kkk_online.py (delete that one).

Source (kb_prod_dataset, read only), for the KKK blended programmes in COURSES (SMT and One-Day;
two iGOT courses are both One-Day):
  content                 batches: batch_id, batch_name, start and end dates
  bp_enrolments           per user, batch and session: venue (batch_location), session date,
                          offline attendance, instructors
  user_enrolments         per user and batch: enrolment, status, completion, certificate
  user_enrolments_custom  per user and course: profile (name, designation, organisation, Group,
                          State), progress, assessment score, rating

Target (kkk_dataset, replaced on every run):
  fact_batch              one row per batch: type (SMT / One-Day),
                          State/UT (where most participants belong, else a State named in the batch
                          name or venue), district (named in the batch name or venue), venue, dates
  fact_batch_participant  one row per official per batch: enrolled, attended (present in an offline
                          session, or completed), attendance date
  fact_batch_trainer      one row per trainer per batch: instructors on iGOT, matched by name to the
                          SMTs of the batch's State where possible; lead = most frequently named
  fact_online_enrolment   one row per official per programme (an official in both One-Day courses
                          is kept once, with the furthest status): status, completion, certificate,
                          score, rating, profile (used for names of people not on the State lists)

The State lists loaded by load_kkk_workbook.py are not touched. The dashboards count each official
once: on a State list OR in an iGOT batch / completed on iGOT.

Run with CHECK_ONLY = True, read the summary, then CHECK_ONLY = False. Re-run whenever you want
fresh numbers, then "Clear cache and refresh" on the dashboards.
"""
import collections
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

PROJECT = "prj-kb-prd-looker-gcp-1014"
KKK_DATASET = f"{PROJECT}.kkk_dataset"          # written to (same as bq_dataset in manifest.lkml)
IGOT_DATASET = f"{PROJECT}.kb_prod_dataset"     # read only

# iGOT content_id -> (batch type used by the dashboards, programme name shown on the dashboards)
# Only these courses are loaded and counted. Both "1 Day Participants" courses count as One-Day.
COURSES = {
    "do_114703217707188224131": ("SMT", "SMT training"),                 # Karmayogi Kartavya Karykram - State Master Trainer
    "do_1146196573293445121655": ("ONE_DAY", "One-Day training"),        # Karmayogi Kartavya Karyakram - 1 Day Participants
    "do_1146933153763164161170": ("ONE_DAY", "One-Day training"),        # Karamyogi Kartavya Karyakram- 1 day Participants
}

# Batches whose name or venue matches this are left out (test / demo batches).
EXCLUDE_BATCHES = r"\btest(ing)?\b|\bdemo\b|\bdummy\b"

CHECK_ONLY = True        # True = read and report; change nothing
BACKUP = True            # copy each table to <table>_bak_<date-time> before replacing it
# ==========================================================================

SCHEMAS = {
    "fact_batch": [
        ("batch_id", "STRING"), ("batch_name", "STRING"), ("batch_type", "STRING"), ("programme_id", "STRING"),
        ("state_id", "STRING"), ("district_id", "STRING"), ("geotag_district_raw", "STRING"), ("venue", "STRING"),
        ("geotag_latitude", "FLOAT64"), ("geotag_longitude", "FLOAT64"), ("start_date", "DATE"),
        ("end_date", "DATE"), ("is_cancelled", "BOOL"), ("created_at", "TIMESTAMP"), ("state_source", "STRING")],
    "fact_batch_participant": [
        ("batch_id", "STRING"), ("person_id", "STRING"), ("enrolled_at", "TIMESTAMP"),
        ("is_attended", "BOOL"), ("attendance_date", "DATE"), ("attendance_raw", "STRING")],
    "fact_batch_trainer": [
        ("batch_id", "STRING"), ("person_id", "STRING"), ("trainer_role", "STRING"), ("trainer_name", "STRING")],
    "fact_online_enrolment": [
        ("user_id", "STRING"), ("content_id", "STRING"), ("course_code", "STRING"), ("course_name", "STRING"),
        ("igot_course_name", "STRING"), ("full_name", "STRING"), ("designation", "STRING"),
        ("organisation", "STRING"), ("group_id", "STRING"), ("mobile", "STRING"), ("email", "STRING"),
        ("state_id", "STRING"), ("state_source", "STRING"), ("enrolled_date", "DATE"), ("status", "STRING"),
        ("status_raw", "STRING"), ("progress_pct", "FLOAT64"), ("completed_date", "DATE"),
        ("has_certificate", "BOOL"), ("certificate_date", "DATE"), ("assessment_result", "STRING"),
        ("score_pct", "FLOAT64"), ("rating", "FLOAT64")],
}

STATE_ALIASES = {
    "jammu & kashmir": "Jammu and Kashmir", "j&k": "Jammu and Kashmir", "uttrakhand": "Uttarakhand",
    "uttaranchal": "Uttarakhand", "chattisgarh": "Chhattisgarh", "orissa": "Odisha", "nct of delhi": "Delhi",
    "gnctd": "Delhi", "pondicherry": "Puducherry", "telengana": "Telangana", "andaman & nicobar": "Andaman and Nicobar Islands",
    "dadra & nagar haveli": "Dadra and Nagar Haveli and Daman and Diu", "daman & diu": "Dadra and Nagar Haveli and Daman and Diu",
    "daman and diu": "Dadra and Nagar Haveli and Daman and Diu", "dadra and nagar haveli": "Dadra and Nagar Haveli and Daman and Diu",
    "mp": "Madhya Pradesh", "up": "Uttar Pradesh", "j k": "Jammu and Kashmir",
}
# Cities in venue names that are not district names -> State/UT
CITY_STATE = {
    "bhubaneswar": "Odisha", "bhubaneshwar": "Odisha", "cuttack": "Odisha", "guwahati": "Assam",
    "dispur": "Assam", "itanagar": "Arunachal Pradesh", "shillong": "Meghalaya", "imphal": "Manipur",
    "agartala": "Tripura", "aizawl": "Mizoram", "kohima": "Nagaland", "gangtok": "Sikkim", "raipur": "Chhattisgarh",
    "ranchi": "Jharkhand", "patna": "Bihar", "lucknow": "Uttar Pradesh", "bhopal": "Madhya Pradesh",
    "jaipur": "Rajasthan", "gandhinagar": "Gujarat", "mumbai": "Maharashtra", "pune": "Maharashtra",
    "bengaluru": "Karnataka", "bangalore": "Karnataka", "mysuru": "Karnataka", "mysore": "Karnataka",
    "chennai": "Tamil Nadu", "hyderabad": "Telangana", "thiruvananthapuram": "Kerala", "trivandrum": "Kerala",
    "dehradun": "Uttarakhand", "nainital": "Uttarakhand", "shimla": "Himachal Pradesh", "chandigarh": "Chandigarh",
    "srinagar": "Jammu and Kashmir", "jammu": "Jammu and Kashmir", "leh": "Ladakh", "panaji": "Goa",
    "amaravati": "Andhra Pradesh", "vijayawada": "Andhra Pradesh", "kolkata": "West Bengal",
    "yashada": "Maharashtra", "yashwantrao chavan": "Maharashtra", "yashawantrao chavan": "Maharashtra",
    "noronha": "Madhya Pradesh", "mcr hrd": "Telangana", "anna institute": "Tamil Nadu", "uaoa": "Uttarakhand",
}
PRESENT = {"present", "attended", "p", "yes", "y", "true", "1", "completed", "complete"}
TITLES = {"dr", "shri", "smt", "mr", "mrs", "ms", "kumari", "sri", "prof", "er", "km"}


# ---------------------------------------------------------------- helpers
def words(t):
    """' lower case words separated by single spaces '"""
    t = unicodedata.normalize("NFKD", str(t or "")).encode("ascii", "ignore").decode().lower()
    return " " + re.sub(r"[^a-z0-9]+", " ", t).strip() + " "


def date_sql(col):
    """String (or DATE / TIMESTAMP) in any common format -> DATE; NULL if not a date.
    Handles 2026-08-14[ 10:00 | T10:00], 14-08-2026, 14/08/2026, 14-Aug-2026, 14 Aug 2026,
    and epoch seconds / milliseconds."""
    x = f"TRIM(CAST({col} AS STRING))"
    s10, s11 = f"SUBSTR({x}, 1, 10)", f"SUBSTR({x}, 1, 11)"
    return (f"COALESCE(SAFE.PARSE_DATE('%Y-%m-%d', {s10}), SAFE.PARSE_DATE('%d-%m-%Y', {s10}), "
            f"SAFE.PARSE_DATE('%d/%m/%Y', {s10}), SAFE.PARSE_DATE('%Y/%m/%d', {s10}), "
            f"SAFE.PARSE_DATE('%d-%b-%Y', {s11}), SAFE.PARSE_DATE('%d %b %Y', {s11}), "
            f"IF(REGEXP_CONTAINS({x}, r'^\\d{{13}}$'), DATE(TIMESTAMP_MILLIS(SAFE_CAST({x} AS INT64))), NULL), "
            f"IF(REGEXP_CONTAINS({x}, r'^\\d{{10}}$'), DATE(TIMESTAMP_SECONDS(SAFE_CAST({x} AS INT64))), NULL))")


def none_if_na(df):
    df = df.astype(object)
    return df.where(df.notna(), None)


def status_of(raw, progress, cert):
    tokens = set((raw or "").split("|"))
    if cert or tokens & {"2", "completed", "complete"}:
        return "Completed"
    if tokens & {"1", "in-progress", "in progress", "inprogress", "started", "in_progress"} or (progress or 0) > 0:
        return "In progress"
    return "Not started"


def result_of(raw):
    tokens = set((raw or "").split("|")) - {"", "none", "nan"}
    if tokens & {"pass", "passed", "true", "yes", "1"}:
        return "Passed"
    if tokens & {"fail", "failed", "false", "no", "0"}:
        return "Not passed"
    return None


def name_tokens(name):
    return [t for t in re.split(r"[^a-z]+", str(name or "").lower()) if len(t) > 1 and t not in TITLES]


def name_key(name):
    return " ".join(sorted(name_tokens(name)))


def split_instructors(text):
    """'Dr. A Kumar, B Singh & C Rao' -> ['A Kumar', 'B Singh', 'C Rao']"""
    out = []
    for part in re.split(r"[,;|/&\n]+|\band\b|\[|\]", str(text or ""), flags=re.I):
        p = re.sub(r"[\"'(){}]", " ", part).strip(" .-:")
        if len(name_tokens(p)) >= 1 and len(re.sub(r"[^A-Za-z]", "", p)) >= 3:
            out.append(re.sub(r"\s+", " ", p))
    return out


# ---------------------------------------------------------------- SQL
def q_profiles():
    return f"""
SELECT CAST(user_id AS STRING) AS user_id, content_or_event_id AS content_id,
  ANY_VALUE(content_or_event_name) AS igot_course_name, ANY_VALUE(full_name) AS full_name,
  ANY_VALUE(designation) AS designation, LOWER(TRIM(ANY_VALUE(email))) AS email,
  RIGHT(REGEXP_REPLACE(IFNULL(ANY_VALUE(phone_number), ''), r'\\D', ''), 10) AS mobile,
  ANY_VALUE(`groups`) AS group_text, ANY_VALUE(mdo_name) AS mdo_name, ANY_VALUE(ministry) AS ministry,
  ANY_VALUE(department) AS department, ANY_VALUE(Centre_State) AS centre_state,
  STRING_AGG(DISTINCT LOWER(TRIM(CAST(user_consumption_status AS STRING))), '|') AS status_raw,
  MAX(SAFE_CAST(content_progress_percentage AS FLOAT64)) AS progress_pct,
  MIN({date_sql('enrolled_on')}) AS enrolled_date,
  MIN({date_sql('first_certificate_generated_on')}) AS certificate_date,
  MIN({date_sql('completion_date')}) AS assessment_date,
  LOGICAL_OR(NULLIF(TRIM(CAST(certificate_id AS STRING)), '') IS NOT NULL) AS has_certificate,
  MAX(IF(SAFE_CAST(user_rating AS FLOAT64) > 0, SAFE_CAST(user_rating AS FLOAT64), NULL)) AS rating,
  STRING_AGG(DISTINCT LOWER(TRIM(CAST(pass AS STRING))), '|') AS pass_raw,
  MAX(SAFE_DIVIDE(SAFE_CAST(score_achieved AS FLOAT64), NULLIF(SAFE_CAST(overall_score AS FLOAT64), 0))) AS score_ratio
FROM `{IGOT_DATASET}.user_enrolments_custom`
WHERE content_or_event_id IN UNNEST(@ids) AND user_id IS NOT NULL
GROUP BY 1, 2"""


def q_batches():
    return f"""
SELECT content_id, CAST(batch_id AS STRING) AS batch_id, ANY_VALUE(batch_name) AS batch_name,
       MIN(batch_start_date) AS start_date, MAX(batch_end_date) AS end_date,
       ANY_VALUE(content_status) AS content_status
FROM `{IGOT_DATASET}.content`
WHERE content_id IN UNNEST(@ids) AND batch_id IS NOT NULL
GROUP BY 1, 2"""


def q_bp():
    return f"""
SELECT content_id, CAST(batch_id AS STRING) AS batch_id, CAST(user_id AS STRING) AS user_id,
       ANY_VALUE(NULLIF(TRIM(batch_location), '')) AS location,
       STRING_AGG(DISTINCT NULLIF(TRIM(instructors_name), ''), ' | ') AS instructors,
       MIN({date_sql('offline_session_date')}) AS first_session,
       MAX({date_sql('offline_session_date')}) AS last_session,
       MIN(IF(LOWER(TRIM(offline_attendance_status)) IN ('present', 'attended', 'p', 'yes', 'y', 'true', '1'),
              {date_sql('offline_session_date')}, NULL)) AS first_present_date,
       STRING_AGG(DISTINCT LOWER(TRIM(CAST(offline_attendance_status AS STRING))), '|') AS attendance_raw
FROM `{IGOT_DATASET}.bp_enrolments`
WHERE content_id IN UNNEST(@ids) AND user_id IS NOT NULL AND batch_id IS NOT NULL
GROUP BY 1, 2, 3"""


def q_ue():
    return f"""
SELECT content_id, CAST(batch_id AS STRING) AS batch_id, CAST(user_id AS STRING) AS user_id,
       MIN({date_sql('enrolled_on')}) AS enrolled_date,
       STRING_AGG(DISTINCT LOWER(TRIM(CAST(user_consumption_status AS STRING))), '|') AS ue_status_raw,
       MIN(COALESCE({date_sql('first_completed_on')}, {date_sql('first_certificate_generated_on')})) AS ue_completed_date,
       LOGICAL_OR(NULLIF(TRIM(CAST(certificate_id AS STRING)), '') IS NOT NULL) AS ue_certificate
FROM `{IGOT_DATASET}.user_enrolments`
WHERE content_id IN UNNEST(@ids) AND user_id IS NOT NULL AND batch_id IS NOT NULL
GROUP BY 1, 2, 3"""


# ---------------------------------------------------------------- transformation
def build(frames, refs):
    """frames: profiles, batches, bp, ue (DataFrames from the SQL above).
    refs: states [(id, name)], groups [(id, name)], districts DataFrame(district_id, district_name, state_id),
          listed_state {person_id: state_id}, people DataFrame(person_id, full_name, state_id, is_smt).
    Returns (tables, report)."""
    report = collections.OrderedDict(summary=[], warnings=[])
    prof = none_if_na(frames["profiles"])
    batches = none_if_na(frames["batches"])
    bp = none_if_na(frames["bp"])
    ue = none_if_na(frames["ue"])

    names = {words(n): sid for sid, n in refs["states"]}
    for a, c in STATE_ALIASES.items():
        if words(c) in names:
            names[words(a)] = names[words(c)]

    for city, st_name in CITY_STATE.items():
        if words(st_name) in names:
            names.setdefault(words(city), names[words(st_name)])
    dnames = collections.defaultdict(set)                 # district name -> States having it
    for r in refs["districts"].itertuples():
        n = words(re.sub(r"(?i)\bdistrict\b", "", str(r.district_name)))
        if len(n.strip()) >= 5:
            dnames[n].add(r.state_id)

    def state_in_text(text):
        t = words(text)
        hits = {sid for n, sid in names.items() if n.strip() and n in t}
        if len(hits) == 1:
            return hits.pop()
        if hits:
            return None
        dh = set().union(*[v for n, v in dnames.items() if n in t]) if any(n in t for n in dnames) else set()
        return dh.pop() if len(dh) == 1 else None

    # ---- 1. one row per official per programme (profile, status) ----
    prof["course_code"] = prof["content_id"].map(lambda c: COURSES.get(c, (None, None))[0])
    prof["course_name"] = prof["content_id"].map(lambda c: COURSES.get(c, (None, None))[1])
    prof["status"] = [status_of(r, p, c) for r, p, c in zip(prof["status_raw"], prof["progress_pct"], prof["has_certificate"])]
    prof["completed_date"] = [c if c is not None else (a if s == "Completed" else None)
                              for c, a, s in zip(prof["certificate_date"], prof["assessment_date"], prof["status"])]
    prof["assessment_result"] = prof["pass_raw"].map(result_of)
    prof["score_pct"] = [round(float(x) * 100, 1) if x is not None else None for x in prof["score_ratio"]]
    prof["organisation"] = [m if m else d for m, d in zip(prof["mdo_name"], prof["department"])]
    prof["mobile"] = prof["mobile"].map(lambda m: m if isinstance(m, str) and re.fullmatch(r"[6-9]\d{9}", m) else None)
    gmap = sorted([(words(n), gid) for gid, n in refs["groups"] if n], key=lambda x: -len(x[0]))
    prof["group_id"] = prof["group_text"].map(lambda g: next((gid for n, gid in gmap if n.strip() and n in words(g)), None) if g else None)

    def org_state(row):
        m = words(row.get("ministry"))
        if m in names:
            return names[m]
        m2 = words(re.sub(r"(?i)\b(government|govt\.?|of|state|ut)\b", " ", str(row.get("ministry") or "")))
        if m2 in names:
            return names[m2]
        if "state" not in str(row.get("centre_state") or "").lower():
            return None
        return state_in_text(" | ".join(str(row.get(c) or "") for c in ("ministry", "department", "mdo_name")))

    listed = refs["listed_state"]
    sid, src = [], []
    for row in prof.to_dict("records"):
        s = listed.get(row["user_id"])
        if s:
            sid.append(s); src.append("KKK list"); continue
        s = org_state(row)
        sid.append(s); src.append("iGOT organisation" if s else "Not identified")
    prof["state_id"], prof["state_source"] = sid, src
    user_state = {}
    for u, s in zip(prof["user_id"], prof["state_id"]):
        if s and u not in user_state:
            user_state[u] = s
    for u, s in listed.items():
        user_state.setdefault(u, s)
    completed_by = {(u, c): d for u, c, s, d in zip(prof["user_id"], prof["content_id"], prof["status"], prof["completed_date"])
                    if s == "Completed"}

    # ---- 2. participants: one row per official per batch ----
    key = ["content_id", "batch_id", "user_id"]
    part = pd.merge(bp, ue, on=key, how="outer") if len(bp) or len(ue) else pd.DataFrame(columns=key)
    part = none_if_na(part)
    for c in ["location", "instructors", "first_session", "last_session", "first_present_date", "attendance_raw",
              "enrolled_date", "ue_status_raw", "ue_completed_date", "ue_certificate"]:
        if c not in part:
            part[c] = None
    att, att_date = [], []
    for r in part.to_dict("records"):
        tokens = set((r["attendance_raw"] or "").split("|"))
        done = bool(r["ue_certificate"]) or bool(set((r["ue_status_raw"] or "").split("|")) & {"2", "completed"}) \
            or (r["user_id"], r["content_id"]) in completed_by
        present = bool(tokens & PRESENT)
        att.append(present or done)
        att_date.append(r["first_present_date"] or r["first_session"] or r["ue_completed_date"]
                        or completed_by.get((r["user_id"], r["content_id"])) if (present or done) else None)
    part["is_attended"], part["attendance_date"] = att, att_date

    # ---- 3. batches ----
    ids = set(zip(batches["content_id"], batches["batch_id"])) | set(zip(part["content_id"], part["batch_id"]))
    meta = {(r["content_id"], r["batch_id"]): r for r in batches.to_dict("records")}
    loc = part.groupby("batch_id")["location"].agg(lambda s: collections.Counter([x for x in s if x]).most_common(1)[0][0]
                                                   if any(s) else None).to_dict() if len(part) else {}
    def _min(s_):
        return min([x for x in s_ if x is not None], default=None)

    def _max(s_):
        return max([x for x in s_ if x is not None], default=None)
    sess = part.groupby("batch_id").agg(first=("first_session", _min), last=("last_session", _max),
                                        present=("first_present_date", _min), done=("ue_completed_date", _min),
                                        enrol=("enrolled_date", _min)).to_dict("index") if len(part) else {}
    # pandas turns "nothing" into NaN: keep only real values
    loc = {k: (v if isinstance(v, str) else None) for k, v in loc.items()}
    sess = {k: {c: (v if isinstance(v, dt.date) else None) for c, v in d.items()} for k, d in sess.items()}
    members = part.groupby("batch_id")["user_id"].apply(list).to_dict() if len(part) else {}

    dist = refs["districts"]
    dist_by_state = collections.defaultdict(list)
    for r in dist.itertuples():
        n = words(re.sub(r"(?i)\bdistrict\b", "", str(r.district_name)))
        if n.strip():
            dist_by_state[r.state_id].append((n, r.district_id))

    def district_in(sid_, text):
        t = words(text)
        hits = [(len(n), did) for n, did in dist_by_state.get(sid_, []) if n in t]
        if not hits:
            return None
        hits.sort(reverse=True)
        best = [d for l_, d in hits if l_ == hits[0][0]]
        return best[0] if len(set(best)) == 1 else None

    rows, src_count, excluded, date_src = [], collections.Counter(), [], collections.Counter()
    for (cid, bid) in sorted(ids, key=lambda x: (str(x[0]), str(x[1]))):
        m = meta.get((cid, bid), {})
        name, venue = m.get("batch_name"), loc.get(bid)
        if re.search(EXCLUDE_BATCHES, f"{name or ''} {venue or ''}", flags=re.I):
            excluded.append(name or bid)
            continue
        # State: where most participants belong (an SMT batch held in New Delhi is still that State's
        # batch); else a State named in the batch name or venue
        st, how = None, None
        counts = collections.Counter(user_state[u] for u in members.get(bid, []) if u in user_state)
        if counts:
            (top, n1), *rest = counts.most_common(2)
            if not (rest and rest[0][1] == n1):
                st, how = top, "participants"
        if not st:
            st = state_in_text(f"{name or ''} {venue or ''}")
            how = "batch name / venue" if st else None
        src_count[how or "not identified"] += 1
        s_ = sess.get(bid, {})
        # dates: batch dates on iGOT, else offline session dates, else the first attendance /
        # completion / enrolment of its participants
        start = m.get("start_date") or s_.get("first") or s_.get("present") or s_.get("done")
        end = m.get("end_date") or s_.get("last") or start
        date_src["batch dates" if m.get("start_date") else "session dates" if s_.get("first") or s_.get("present")
                 else "completion dates" if s_.get("done") else "none"] += 1
        if start is None and s_.get("enrol") is not None:
            start = end = s_.get("enrol")
            date_src["none"] -= 1; date_src["enrolment dates"] += 1
        label = COURSES.get(cid, ("", ""))[1]
        if not name or re.fullmatch(r"(?i)batch[\s_-]*\d+|\d+", str(name).strip()):
            name = " - ".join(x for x in [label, (venue or "")[:60].strip(),
                                          start.strftime("%d %b %Y") if start else None] if x)
        rows.append(dict(batch_id=bid, batch_name=name, batch_type=COURSES.get(cid, ("", ""))[0],
                         programme_id=cid, state_id=st, district_id=district_in(st, f"{name or ''} {venue or ''}") if st else None,
                         geotag_district_raw=venue, venue=venue,
                         start_date=start, end_date=end,
                         is_cancelled=False, created_at=pd.Timestamp.now(tz="UTC"), state_source=how or "Not identified"))
    fact_batch = pd.DataFrame(rows, columns=[c for c, _ in SCHEMAS["fact_batch"]])
    part = part[part["batch_id"].isin(set(fact_batch["batch_id"]))]

    # ---- 4. trainers ----
    people = refs["people"]
    by_state = collections.defaultdict(list)
    for r in people.itertuples():
        by_state[r.state_id].append((name_key(r.full_name), r.person_id, bool(r.is_smt)))
    allp = [x for v in by_state.values() for x in v]
    btype = dict(zip(fact_batch["batch_id"], fact_batch["batch_type"]))
    bstate = dict(zip(fact_batch["batch_id"], fact_batch["state_id"]))
    trows, matched, unmatched_names = [], 0, collections.Counter()
    instr = part.groupby("batch_id")["instructors"].apply(list).to_dict() if len(part) else {}
    for bid, texts in instr.items():
        cnt = collections.Counter()
        order = []
        for t in texts:
            for nm in split_instructors(t):
                k = name_key(nm)
                if k and k not in cnt:
                    order.append((k, nm))
                cnt[k] += 1
        if not cnt:
            continue
        ranked = sorted(order, key=lambda kn: (-cnt[kn[0]], order.index(kn)))
        for i, (k, nm) in enumerate(ranked):
            pool = by_state.get(bstate.get(bid), []) or allp
            if btype.get(bid) == "ONE_DAY":
                pool = [p for p in pool if p[2]] or pool          # One-Day trainers are SMTs
            def find(pool_):
                ex = {pid for pk, pid, _ in pool_ if pk == k}
                if len(ex) != 1:
                    close = difflib.get_close_matches(k, [pk for pk, _, _ in pool_], n=2, cutoff=0.88)
                    ex = {pid for pk, pid, _ in pool_ if close and pk == close[0]} if len(close) == 1 else set()
                return ex
            exact = find(pool)
            if len(exact) != 1:                               # trainer from another State: exact name only
                ex = {pid for pk, pid, smt in allp if pk == k and (smt or btype.get(bid) != "ONE_DAY")}
                exact = ex if len(ex) == 1 else set()
            if len(exact) == 1:
                pid = exact.pop(); matched += 1
            else:
                pid = "TRN-" + hashlib.sha1(f"{k}|{bstate.get(bid) or ''}".encode()).hexdigest()[:10]
                unmatched_names[nm] += 1
            trows.append(dict(batch_id=bid, person_id=pid, trainer_role="LEAD" if i == 0 else "CO", trainer_name=nm))
    fact_trainer = pd.DataFrame(trows, columns=[c for c, _ in SCHEMAS["fact_batch_trainer"]]).drop_duplicates(["batch_id", "person_id"])

    fact_part = pd.DataFrame(dict(
        batch_id=part["batch_id"], person_id=part["user_id"],
        enrolled_at=[pd.Timestamp(d) if d is not None else None for d in part["enrolled_date"]],
        is_attended=part["is_attended"], attendance_date=part["attendance_date"],
        attendance_raw=part["attendance_raw"]))
    fact_part = fact_part.sort_values("is_attended", ascending=False).drop_duplicates(["batch_id", "person_id"])

    # ---- one row per official per programme: an official enrolled in both One-Day courses is kept
    #      once, with the furthest status (Completed > In progress > Not started) ----
    raw_rows = len(prof)
    prof["_rank"] = prof["status"].map({"Completed": 0, "In progress": 1}).fillna(2)
    prof["_cert"] = [0 if c is True else 1 for c in prof["has_certificate"]]
    prof = (prof.sort_values(["_rank", "_cert"], kind="stable")
                .drop_duplicates(["user_id", "course_code"]).drop(columns=["_rank", "_cert"]))

    # ---- report ----
    lab = {v[0]: v[1] for v in COURSES.values()}
    for code, label in lab.items():
        b = fact_batch[fact_batch["batch_type"] == code]
        p = fact_part[fact_part["batch_id"].isin(b["batch_id"])]
        pr = prof[prof["course_code"] == code]
        report["summary"].append(
            f"{label}: {len(b):,} batches | {p['person_id'].nunique():,} officials in batches, {int(p['is_attended'].sum()):,} attended | "
            f"enrolled {len(pr):,}, completed {int((pr.status == 'Completed').sum()):,}, certificates {sum(1 for x in pr.has_certificate if x is True):,}")
    if raw_rows > len(prof):
        report["summary"].append(f"officials in more than one course of the same programme, counted once: {raw_rows - len(prof):,}")
    report["summary"].append("batch State/UT taken from: " + ", ".join(f"{k} {v:,}" for k, v in src_count.items()))
    report["summary"].append(f"batches with a district: {int(fact_batch['district_id'].notna().sum()):,} of {len(fact_batch):,}")
    report["summary"].append("batch dates taken from: " + ", ".join(f"{k} {v:,}" for k, v in date_src.items() if v))
    if excluded:
        report["summary"].append(f"test / demo batches left out: {len(excluded)} ({'; '.join(map(str, excluded[:5]))})")
    report["summary"].append(f"trainers: {len(fact_trainer):,} batch-trainer rows; matched to a person on the KKK lists / iGOT: {matched:,}")
    report["summary"].append("attendance values seen: " + ", ".join(sorted({t for r in part["attendance_raw"].dropna() for t in r.split("|")})[:15]))
    report["summary"].append("status values seen: " + ", ".join(sorted({t for r in prof["status_raw"].dropna() for t in r.split("|")})))
    if unmatched_names:
        report["warnings"].append("trainer names not matched to a person (kept as names): " +
                                  "; ".join(f"{n} ({c})" for n, c in unmatched_names.most_common(15)))
    nob = int((fact_batch["state_id"].isna()).sum())
    if nob:
        report["warnings"].append(f"{nob} batch(es) with no State/UT: counted in All-India totals only. Examples: " +
                                  "; ".join(fact_batch.loc[fact_batch.state_id.isna(), "batch_name"].astype(str).head(8)))
    if not len(batches):
        report["warnings"].append("no batches found in content for these programmes; batches taken from bp_enrolments / user_enrolments only")

    tables = {
        "fact_batch": fact_batch,
        "fact_batch_participant": fact_part,
        "fact_batch_trainer": fact_trainer,
        "fact_online_enrolment": prof,
    }
    for t in tables:
        tables[t] = typed(tables[t], SCHEMAS[t])
    return tables, report


def typed(df, schema):
    df = df.reset_index(drop=True)
    out = pd.DataFrame(index=range(len(df)))
    for c, t in schema:
        s = df[c] if c in df else pd.Series([None] * len(df))
        if t == "STRING":
            out[c] = s.astype(object).where(s.notna(), None).map(lambda v: None if v is None else str(v))
        elif t == "DATE":
            out[c] = pd.Series([v.date() if isinstance(v, (pd.Timestamp, dt.datetime)) else (v if isinstance(v, dt.date) else None)
                                for v in s], dtype=object)
        elif t == "TIMESTAMP":
            out[c] = pd.to_datetime(s, utc=True, errors="coerce")
        elif t == "BOOL":
            out[c] = s.astype("boolean")
        else:
            out[c] = pd.to_numeric(s, errors="coerce").astype("float64")
    return out


# ---------------------------------------------------------------- BigQuery
def main():
    client = bigquery.Client.from_service_account_json(key_path, project=PROJECT)
    ids = [bigquery.ArrayQueryParameter("ids", "STRING", list(COURSES))]
    q = lambda sql, params=None: client.query(
        sql, job_config=bigquery.QueryJobConfig(query_parameters=params or [])).to_dataframe()

    frames = {"profiles": q(q_profiles(), ids), "batches": q(q_batches(), ids), "bp": q(q_bp(), ids), "ue": q(q_ue(), ids)}
    for k, v in frames.items():
        print(f"read {k:9s} {len(v):>8,} rows")
    raw = q(f"""
        SELECT 'bp_enrolments.offline_session_date' AS col, CAST(offline_session_date AS STRING) AS v, COUNT(*) AS n
        FROM `{IGOT_DATASET}.bp_enrolments` WHERE content_id IN UNNEST(@ids) GROUP BY 1, 2
        UNION ALL
        SELECT 'user_enrolments.first_completed_on', CAST(first_completed_on AS STRING), COUNT(*)
        FROM `{IGOT_DATASET}.user_enrolments` WHERE content_id IN UNNEST(@ids) GROUP BY 1, 2
        UNION ALL
        SELECT 'user_enrolments.enrolled_on', CAST(enrolled_on AS STRING), COUNT(*)
        FROM `{IGOT_DATASET}.user_enrolments` WHERE content_id IN UNNEST(@ids) GROUP BY 1, 2""", ids)
    print("\nRaw date values on iGOT (most common 4 per column):")
    for col, g in raw.groupby("col"):
        top = g.sort_values("n", ascending=False).head(4)
        print(f"   {col:40s} " + " | ".join(f"{v!s} ({n:,})" for v, n in zip(top["v"], top["n"])))
    refs = {
        "states": list(q(f"SELECT CAST(state_id AS STRING), state_name FROM `{KKK_DATASET}.dim_state`").itertuples(index=False, name=None)),
        "groups": list(q(f"SELECT CAST(group_id AS STRING), group_name FROM `{KKK_DATASET}.dim_group`").itertuples(index=False, name=None)),
        "districts": q(f"SELECT CAST(district_id AS STRING) AS district_id, district_name, state_id FROM `{KKK_DATASET}.dim_district` "
                       "WHERE district_id IS NOT NULL AND NOT ENDS_WITH(CAST(district_id AS STRING), '_NA')"),
    }
    listed = q(f"""
        SELECT person_id, ARRAY_AGG(state_id ORDER BY pr LIMIT 1)[OFFSET(0)] AS state_id FROM (
          SELECT CAST(person_id AS STRING) AS person_id, state_id, 1 AS pr FROM `{KKK_DATASET}.fact_smt_role`
          UNION ALL SELECT CAST(person_id AS STRING), state_id, 2 FROM `{KKK_DATASET}.fact_one_day_reported`
          UNION ALL SELECT CAST(person_id AS STRING), profile_state_id, 3 FROM `{KKK_DATASET}.dim_person`)
        WHERE state_id IS NOT NULL GROUP BY 1""")
    refs["listed_state"] = dict(zip(listed["person_id"], listed["state_id"]))
    refs["people"] = q(f"""
        SELECT CAST(p.person_id AS STRING) AS person_id, p.full_name, p.profile_state_id AS state_id,
               s.person_id IS NOT NULL AS is_smt
        FROM `{KKK_DATASET}.dim_person` AS p
        LEFT JOIN (SELECT DISTINCT CAST(person_id AS STRING) AS person_id FROM `{KKK_DATASET}.fact_smt_role`) AS s
          ON s.person_id = CAST(p.person_id AS STRING)""")

    tables, report = build(frames, refs)
    print("\nSummary:")
    for s in report["summary"]:
        print("  ", s)
    for w in report["warnings"]:
        print("\nWARNING:", w)
    fb = tables["fact_batch"]
    if len(fb):
        print("\nBatches by State/UT and type:\n" + pd.crosstab(fb["state_id"].fillna("(none)"), fb["batch_type"]).to_string())
        print("\nExample batches:\n" + fb[["batch_name", "batch_type", "state_id", "district_id", "venue", "start_date"]].head(12).to_string())
    print("\nTables to load:")
    for t, df in tables.items():
        print(f"   {KKK_DATASET}.{t:24s} {len(df):>8,} rows")
    if CHECK_ONLY:
        print("\nCHECK_ONLY = True: nothing changed in BigQuery.")
        return
    if input(f"\nReplace the batch tables in {KKK_DATASET} with the iGOT batches? Type yes: ").strip().lower() != "yes":
        print("Stopped. Nothing changed.")
        return
    stamp = pd.Timestamp.now(tz="UTC").strftime("%Y%m%d_%H%M")
    for t, df in tables.items():
        tid = f"{KKK_DATASET}.{t}"
        if BACKUP:
            try:
                client.get_table(tid)
                client.query(f"CREATE TABLE `{tid}_bak_{stamp}` COPY `{tid}`").result()
                print(f"  backup   {t}_bak_{stamp}")
            except Exception:
                pass
        cfg = bigquery.LoadJobConfig(schema=[bigquery.SchemaField(c, ty) for c, ty in SCHEMAS[t]],
                                     write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE)
        job = client.load_table_from_dataframe(df, tid, job_config=cfg)
        job.result()
        print(f"  loaded   {t:24s} {job.output_rows:>8,} rows")
    client.query(f"""INSERT INTO `{KKK_DATASET}.etl_refresh_log` (run_id, started_at, finished_at, status, message)
                     VALUES (CONCAT('KKK-IGOT-', FORMAT_TIMESTAMP('%Y%m%d_%H%M', CURRENT_TIMESTAMP())),
                             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'SUCCESS', @m)""",
                 job_config=bigquery.QueryJobConfig(query_parameters=[
                     bigquery.ScalarQueryParameter("m", "STRING", "; ".join(report["summary"][:3])[:1000])])).result()
    print("\nDone (SUCCESS). Now 'Clear cache and refresh' on the dashboards.")


if __name__ == "__main__":
    main()
