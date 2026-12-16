# pip install pandas pyarrow google-cloud-bigquery
"""
Copy the KKK online (iGOT) course data into kkk_dataset, for the Looker dashboards.

Source : kb_prod_dataset.user_enrolments_custom, the three KKK courses (COURSES below)
Target : kkk_dataset.fact_online_enrolment, one row per official per course
         (replaced on every run; the offline data loaded by load_kkk_workbook.py is not touched)

For each official and course it keeps: enrolment date, status (Completed / In progress /
Not started), progress %, completion / certificate date, certificate, assessment result and
score, rating, name, designation, organisation, Group, and the State/UT:
  1. the State on the KKK lists (offline data already in kkk_dataset), else
  2. for State Government organisations (Centre_State), the State named in the official's iGOT
     ministry / department / MDO name, else
  3. empty: counted in All-India totals only, under "State not identified".

How the dashboards use it
  SMT            = on the State's SMT list OR completed the State Master Trainer course
  One-Day        = on the State's One-Day list OR completed the One-Day Participants course
  Trend dates    = online completion date where the lists have no date
  Online courses = State Dashboard tab with enrolment, completion and certificates per course

Run with CHECK_ONLY = True first, then False. Re-run whenever you want fresh online numbers
(it takes about a minute), then "Clear cache and refresh" on the dashboards.
"""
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

# iGOT content_id -> (course code used by the dashboards, short name shown on the dashboards)
COURSES = {
    "do_1146196573293445121655": ("ONE_DAY", "One-Day Participants course"),
    "do_114703217707188224131": ("SMT", "State Master Trainer course"),
    "do_114542450702696448111": ("MT_PROGRAMME", "Master Trainers Training Programme"),
}

CHECK_ONLY = True        # True = read and report; change nothing
# ==========================================================================

TABLE = f"{KKK_DATASET}.fact_online_enrolment"
SCHEMA = [
    ("user_id", "STRING"), ("content_id", "STRING"), ("course_code", "STRING"), ("course_name", "STRING"),
    ("igot_course_name", "STRING"),
    ("full_name", "STRING"), ("designation", "STRING"), ("organisation", "STRING"), ("group_id", "STRING"),
    ("mobile", "STRING"), ("email", "STRING"),
    ("state_id", "STRING"), ("state_source", "STRING"),
    ("enrolled_date", "DATE"), ("status", "STRING"), ("status_raw", "STRING"), ("progress_pct", "FLOAT64"),
    ("completed_date", "DATE"), ("has_certificate", "BOOL"), ("certificate_date", "DATE"),
    ("assessment_result", "STRING"), ("score_pct", "FLOAT64"), ("rating", "FLOAT64"),
]

STATE_ALIASES = {
    "jammu & kashmir": "Jammu and Kashmir", "j&k": "Jammu and Kashmir", "uttrakhand": "Uttarakhand",
    "uttaranchal": "Uttarakhand", "chattisgarh": "Chhattisgarh", "orissa": "Odisha", "nct of delhi": "Delhi",
    "gnctd": "Delhi", "pondicherry": "Puducherry", "telengana": "Telangana",
    "andaman & nicobar": "Andaman and Nicobar Islands",
    "dadra & nagar haveli": "Dadra and Nagar Haveli and Daman and Diu", "daman & diu": "Dadra and Nagar Haveli and Daman and Diu",
    "daman and diu": "Dadra and Nagar Haveli and Daman and Diu", "dadra and nagar haveli": "Dadra and Nagar Haveli and Daman and Diu",
}


def norm(text):
    t = unicodedata.normalize("NFKD", str(text or "")).encode("ascii", "ignore").decode()
    return re.sub(r"[^a-z0-9]", "", t.lower())


def date_sql(col):
    """String date in any common format -> DATE (NULL if not a date)."""
    s = f"SUBSTR(TRIM(CAST({col} AS STRING)), 1, 10)"
    return (f"COALESCE(SAFE.PARSE_DATE('%Y-%m-%d', {s}), SAFE.PARSE_DATE('%d-%m-%Y', {s}), "
            f"SAFE.PARSE_DATE('%d/%m/%Y', {s}), SAFE.PARSE_DATE('%Y/%m/%d', {s}))")


ONLINE_SQL = f"""
SELECT
  CAST(user_id AS STRING)                                   AS user_id,
  content_or_event_id                                       AS content_id,
  ANY_VALUE(content_or_event_name)                          AS igot_course_name,
  ANY_VALUE(full_name)                                      AS full_name,
  ANY_VALUE(designation)                                    AS designation,
  LOWER(TRIM(ANY_VALUE(email)))                             AS email,
  RIGHT(REGEXP_REPLACE(IFNULL(ANY_VALUE(phone_number), ''), r'\\D', ''), 10) AS mobile,
  ANY_VALUE(groups)                                         AS groups,
  ANY_VALUE(mdo_name)                                       AS mdo_name,
  ANY_VALUE(ministry)                                       AS ministry,
  ANY_VALUE(department)                                     AS department,
  ANY_VALUE(Centre_State)                                   AS centre_state,
  STRING_AGG(DISTINCT LOWER(TRIM(CAST(user_consumption_status AS STRING))), '|') AS status_raw,
  MAX(content_progress_percentage)                          AS progress_pct,
  MIN({date_sql('enrolled_on')})                            AS enrolled_date,
  MIN({date_sql('first_certificate_generated_on')})         AS certificate_date,
  MIN({date_sql('completion_date')})                        AS assessment_date,
  LOGICAL_OR(NULLIF(TRIM(CAST(certificate_id AS STRING)), '') IS NOT NULL) AS has_certificate,
  MAX(IF(user_rating > 0, user_rating, NULL))               AS rating,
  STRING_AGG(DISTINCT LOWER(TRIM(CAST(pass AS STRING))), '|') AS pass_raw,
  MAX(SAFE_DIVIDE(score_achieved, NULLIF(overall_score, 0))) AS score_ratio
FROM `{IGOT_DATASET}.user_enrolments_custom`
WHERE content_or_event_id IN UNNEST(@ids) AND user_id IS NOT NULL
GROUP BY 1, 2
"""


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


def build(df, states, groups, listed_state):
    """Pure transformation: user_enrolments_custom aggregate -> fact_online_enrolment rows."""
    report = []
    df = df.astype(object)
    df = df.where(df.notna(), None)            # missing values as None, never NaN
    df["course_code"] = df["content_id"].map(lambda c: COURSES.get(c, (None, None))[0])
    df["course_name"] = df["content_id"].map(lambda c: COURSES.get(c, (None, None))[1])
    df["status"] = [status_of(r, p, c) for r, p, c in zip(df["status_raw"], df["progress_pct"], df["has_certificate"])]
    # completion date: certificate date, else the assessment date for completed rows
    df["completed_date"] = [c if c is not None else (a if s == "Completed" else None)
                            for c, a, s in zip(df["certificate_date"], df["assessment_date"], df["status"])]
    df["assessment_result"] = df["pass_raw"].map(result_of)
    df["score_pct"] = (pd.to_numeric(df["score_ratio"], errors="coerce") * 100).round(1)
    df["organisation"] = df["mdo_name"].where(df["mdo_name"].notna(), df["department"])
    df["mobile"] = df["mobile"].map(lambda m: m if isinstance(m, str) and re.fullmatch(r"[6-9]\d{9}", m) else None)

    # Group
    gmap = sorted([(norm(n), gid) for gid, n in groups if n], key=lambda x: -len(x[0]))

    def group_of(g):
        t = norm(g)
        return next((gid for n, gid in gmap if n and n in t), None) if t else None
    df["group_id"] = df["groups"].map(group_of)

    # State: KKK lists first, then iGOT organisation (State Government organisations only; whole words)
    words = lambda t: " " + re.sub(r"[^a-z0-9]+", " ", unicodedata.normalize("NFKD", str(t or ""))
                                   .encode("ascii", "ignore").decode().lower()).strip() + " "
    names = {words(n): sid for sid, n in states}
    for a, c in STATE_ALIASES.items():
        if words(c) in names:
            names[words(a)] = names[words(c)]

    def org_state(row):
        if "state" not in str(row.get("centre_state") or "").lower():
            return None
        text = "|".join(words(row.get(c)) for c in ("ministry", "department", "mdo_name"))
        hits = {sid for n, sid in names.items() if n.strip() and n in text}
        return hits.pop() if len(hits) == 1 else None

    src, sid = [], []
    for row in df.to_dict("records"):
        s = listed_state.get(row["user_id"])
        if s:
            sid.append(s); src.append("KKK list")
            continue
        s = org_state(row)
        sid.append(s); src.append("iGOT organisation" if s else "Not identified")
    df["state_id"], df["state_source"] = sid, src

    for code, name in [v for v in COURSES.values()]:
        c = df[df["course_code"] == code]
        report.append(f"{name}: enrolled {len(c):,} | in progress {int((c.status == 'In progress').sum()):,} | "
                      f"completed {int((c.status == 'Completed').sum()):,} | certificates {int(c.has_certificate.sum()):,} | "
                      f"State from KKK list {int((c.state_source == 'KKK list').sum()):,}, from iGOT organisation "
                      f"{int((c.state_source == 'iGOT organisation').sum()):,}, not identified {int((c.state_source == 'Not identified').sum()):,}")
    report.append("status values seen in iGOT: " + ", ".join(sorted({t for r in df["status_raw"].dropna() for t in r.split("|")})))
    report.append("assessment values seen in iGOT: " + ", ".join(sorted({t for r in df["pass_raw"].dropna() for t in r.split("|")})))

    out = pd.DataFrame(index=range(len(df)))
    df = df.reset_index(drop=True)
    for c, t in SCHEMA:
        s = df[c] if c in df else pd.Series([None] * len(df))
        if t == "STRING":
            out[c] = s.astype(object).where(s.notna(), None).map(lambda v: None if v is None else str(v))
        elif t == "DATE":
            out[c] = pd.Series([v.date() if isinstance(v, pd.Timestamp) else (v if pd.notna(v) else None) for v in s],
                               dtype=object)
        elif t == "BOOL":
            out[c] = s.astype("boolean")
        else:
            out[c] = pd.to_numeric(s, errors="coerce").astype("float64")
    return out, report


def main():
    client = bigquery.Client.from_service_account_json(key_path, project=PROJECT)
    q = lambda sql, params=None: client.query(
        sql, job_config=bigquery.QueryJobConfig(query_parameters=params or [])).to_dataframe()

    df = q(ONLINE_SQL, [bigquery.ArrayQueryParameter("ids", "STRING", list(COURSES))])
    print(f"Rows from user_enrolments_custom (one per official per course): {len(df):,}")
    missing = [cid for cid in COURSES if cid not in set(df["content_id"])]
    if missing:
        print("WARNING: no enrolments found for", missing)
    states = list(q(f"SELECT CAST(state_id AS STRING), state_name FROM `{KKK_DATASET}.dim_state`").itertuples(index=False, name=None))
    groups = list(q(f"SELECT CAST(group_id AS STRING), group_name FROM `{KKK_DATASET}.dim_group`").itertuples(index=False, name=None))
    listed = q(f"""
        SELECT person_id, ARRAY_AGG(state_id ORDER BY pr LIMIT 1)[OFFSET(0)] AS state_id FROM (
          SELECT CAST(person_id AS STRING) AS person_id, state_id, 1 AS pr FROM `{KKK_DATASET}.fact_smt_role`
          UNION ALL SELECT CAST(person_id AS STRING), state_id, 2 FROM `{KKK_DATASET}.fact_one_day_reported`
          UNION ALL SELECT CAST(person_id AS STRING), profile_state_id, 3 FROM `{KKK_DATASET}.dim_person`)
        WHERE state_id IS NOT NULL GROUP BY 1""")
    listed_state = dict(zip(listed["person_id"], listed["state_id"]))

    out, report = build(df, states, groups, listed_state)
    print("\nSummary:")
    for r in report:
        print("  ", r)
    comp = out[out["status"] == "Completed"]
    by_state = pd.crosstab(comp["state_id"].fillna("(not identified)"), comp["course_code"])
    print("\nCompleted, by State/UT and course:\n" + by_state.to_string())

    if CHECK_ONLY:
        print(f"\nCHECK_ONLY = True: nothing changed. Would load {len(out):,} rows into {TABLE}.")
        return
    cfg = bigquery.LoadJobConfig(schema=[bigquery.SchemaField(c, t) for c, t in SCHEMA],
                                 write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE)
    job = client.load_table_from_dataframe(out, TABLE, job_config=cfg)
    job.result()
    client.query(f"""INSERT INTO `{KKK_DATASET}.etl_refresh_log` (run_id, started_at, finished_at, status, message)
                     VALUES (CONCAT('KKK-ONLINE-', FORMAT_TIMESTAMP('%Y%m%d_%H%M', CURRENT_TIMESTAMP())),
                             CURRENT_TIMESTAMP(), CURRENT_TIMESTAMP(), 'SUCCESS', @m)""",
                 job_config=bigquery.QueryJobConfig(query_parameters=[
                     bigquery.ScalarQueryParameter("m", "STRING", f"KKK online courses: {job.output_rows} rows")])).result()
    print(f"\nLoaded {job.output_rows:,} rows into {TABLE}. Done (SUCCESS). "
          "Now 'Clear cache and refresh' on the dashboards.")


if __name__ == "__main__":
    main()
