# pip install pandas pyarrow google-cloud-bigquery
"""
Upload the Karmayogi Kartavya Karyakram dataset (v2 schema) to BigQuery.

1. Reads one CSV per table from DATA_DIR (the kkk_new_dataset folder).
2. Checks every file against SCHEMA below: columns, data types, required values,
   unique keys, allowed values and the links between tables. If anything fails,
   nothing is loaded and the problems are listed.
3. Loads each table with its typed schema (WRITE_TRUNCATE replaces data AND schema).
4. Adds a row to etl_refresh_log, which drives the dashboards' "Data as on" stamp
   and resets the Looker cache.

Run it once with CHECK_ONLY = True to see the checks, then with CHECK_ONLY = False.
"""
import datetime as dt
import os
import sys

import pandas as pd
from google.api_core.exceptions import NotFound
from google.cloud import bigquery

# ============================== SETTINGS ===================================
KEY_PATH = r"C:\Users\AnshuAggarwal\OneDrive - Karmayogi Bharat\Desktop\Private\prj-kb-prd-looker-gcp-1014-fad364fe8646.json"
DATA_DIR = r"C:\Users\AnshuAggarwal\OneDrive - Karmayogi Bharat\Desktop\CBC\KKK Dashboard Nov v2\kkk_new_dataset"

PROJECT_ID = "prj-kb-prd-looker-gcp-1014"
# Must be the same as the bq_dataset constant in manifest.lkml ("<project>.<dataset>").
# A new dataset name keeps the current tables untouched while you test.
DATASET_ID = "kkk_v2"
DATASET_LOCATION = "asia-south1"   # only used if the dataset does not exist yet

# Looker e-mails that must see all 36 States/UTs (yours, Looker developers, CBC admins).
# Rows are added to sec_user_state_access at upload time with role CBC_ADMIN.
# Anyone without a row in that table sees empty dashboards.
NATIONAL_USERS = [
    # "first.last@karmayogibharat.in",
]

ONLY_TABLES = []            # e.g. ["dim_person", "fact_batch"]; empty = every table
CHECK_ONLY = False          # True = run the checks, load nothing
ASK_BEFORE_LOADING = True   # asks you to type "yes" before replacing tables
# ==========================================================================


# (column, BigQuery type, required). Existing columns keep the types they have
# today; new tables and new columns are typed properly.
SCHEMA = {
    # ---------------- changed tables ----------------
    "dim_state": [
        ("state_id", "STRING", True), ("state_name", "STRING", True), ("state_type", "STRING", False),
        ("zone", "STRING", True), ("programme_coordinator", "STRING", False),
        ("implementation_status", "STRING", False), ("implementation_status_rank", "INT64", False),
        ("has_started", "STRING", False), ("latitude", "FLOAT64", False), ("longitude", "FLOAT64", False),
        ("annexure", "STRING", True),                                   # NEW: A / B
    ],
    "dim_district": [
        ("district_id", "STRING", True), ("district_name", "STRING", True), ("state_id", "STRING", True),
        ("lgd_district_code", "STRING", False),                         # NEW (optional)
    ],
    "dim_role": [
        ("role_id", "STRING", True), ("role_name", "STRING", True), ("scope", "STRING", True),
        ("can_export", "STRING", False), ("can_see_assessment", "STRING", False),
        ("is_cbc_admin", "BOOL", False),                                # NEW
    ],
    "sec_user_state_access": [
        ("access_id", "STRING", True), ("user_email", "STRING", True), ("state_id", "STRING", True),
        ("state_name", "STRING", False), ("role_id", "STRING", True),
        ("valid_from", "STRING", False), ("valid_to", "STRING", False),  # YYYY-MM-DD text
    ],
    "fact_monthly_target": [
        ("state_id", "STRING", True), ("month_id", "STRING", True), ("month_label", "STRING", False),
        ("smt_target", "INT64", False), ("smt_actual", "INT64", False), ("smt_required", "INT64", False),
        ("slt_required", "INT64", False), ("slt_trained", "FLOAT64", False), ("frontline_target", "INT64", False),
        ("smt_batches_required", "INT64", False), ("slt_batches_required", "INT64", False),
        ("target_basis", "STRING", False), ("smt_target_headcount", "INT64", False),
        ("headcount_basis", "STRING", False),
        ("month_start_date", "DATE", True),                             # NEW
        ("smt_target_cumulative", "INT64", False),                      # NEW: spec section 10 target
    ],
    # ---------------- unchanged tables (re-loaded as they are) ----------------
    "dim_group": [
        ("group_id", "STRING", True), ("group_name", "STRING", True),
        ("group_sort_order", "STRING", False), ("description", "STRING", False),
    ],
    "fact_state_snapshot": [
        ("state_id", "STRING", True), ("state_name", "STRING", False), ("state_type", "STRING", False),
        ("zone", "STRING", False), ("smt_status", "STRING", False), ("one_day_status", "STRING", False),
        ("smt_trained", "INT64", False), ("smt_batches", "INT64", False), ("one_day_trained", "INT64", False),
        ("one_day_batches", "INT64", False), ("frontline_target", "INT64", False), ("slt_required", "INT64", False),
        ("smt_required", "INT64", False), ("smt_batches_required", "INT64", False),
        ("slt_batches_required", "INT64", False), ("smt_trained_till_aug", "INT64", False),
        ("snapshot_date", "STRING", False), ("target_snapshot_date", "STRING", False), ("source_note", "STRING", False),
    ],
    "dim_date": [
        ("date_day", "STRING", False), ("month_id", "STRING", False), ("month_label", "STRING", False),
        ("month_name", "STRING", False), ("fiscal_phase", "STRING", False), ("financial_year", "STRING", False),
        ("quarter", "STRING", False),
    ],
    "dim_designation": [
        ("designation_id", "STRING", False), ("designation_name", "STRING", False),
        ("group_id", "STRING", False), ("trainee_count", "STRING", False),
    ],
    "fact_assessment": [
        ("assessment_id", "STRING", False), ("state_id", "STRING", False), ("programme_type", "STRING", False),
        ("assessment_date", "STRING", False), ("month_id", "STRING", False), ("participants_assessed", "STRING", False),
        ("avg_baseline_score", "STRING", False), ("avg_day1_score", "STRING", False),
        ("certified_count", "STRING", False), ("not_certified_count", "STRING", False), ("data_source", "STRING", False),
    ],
    "fact_batch_activity": [
        ("activity_id", "STRING", False), ("state_id", "STRING", False), ("batch_type", "STRING", False),
        ("batch_date", "STRING", False), ("month_id", "STRING", False), ("district_id", "STRING", False),
        ("designation_id", "STRING", False), ("group_id", "STRING", False), ("participants_trained", "INT64", False),
        ("batch_count", "INT64", False), ("implementation_status", "STRING", False),
        ("implementation_status_rank", "INT64", False), ("data_source", "STRING", False),
    ],
    # ---------------- new tables ----------------
    "dim_person": [
        ("person_id", "STRING", True), ("full_name", "STRING", False), ("designation", "STRING", False),
        ("department_name", "STRING", False), ("organisation_name", "STRING", False), ("group_id", "STRING", False),
        ("profile_state_id", "STRING", False), ("profile_district_id", "STRING", False),
        ("profile_district_raw", "STRING", False), ("mobile", "STRING", False), ("email", "STRING", False),
        ("profile_updated_at", "TIMESTAMP", False),
    ],
    "fact_smt_role": [
        ("person_id", "STRING", True), ("state_id", "STRING", True), ("role_assigned_date", "DATE", False),
        ("trained_date", "DATE", False), ("mt_batch_id", "STRING", False), ("mt_batch_date", "DATE", False),
        ("is_active", "BOOL", False),
        ("is_slt_confirmed", "BOOL", False),                            # NEW (Dec 2026): SLT confirmed by the State
    ],
    "fact_batch": [
        ("batch_id", "STRING", True), ("batch_name", "STRING", False), ("batch_type", "STRING", True),
        ("programme_id", "STRING", False), ("state_id", "STRING", True), ("district_id", "STRING", False),
        ("geotag_district_raw", "STRING", False), ("venue", "STRING", False),
        ("geotag_latitude", "FLOAT64", False), ("geotag_longitude", "FLOAT64", False),
        ("start_date", "DATE", True), ("end_date", "DATE", False), ("is_cancelled", "BOOL", False),
        ("created_at", "TIMESTAMP", False),
        ("state_source", "STRING", False),                              # NEW: how the batch State was found
    ],
    "fact_batch_trainer": [
        ("batch_id", "STRING", True), ("person_id", "STRING", True), ("trainer_role", "STRING", True),
        ("trainer_name", "STRING", False),                              # NEW: instructor name as on iGOT
    ],
    "fact_batch_participant": [
        ("batch_id", "STRING", True), ("person_id", "STRING", True), ("enrolled_at", "TIMESTAMP", False),
        ("is_attended", "BOOL", False), ("attendance_date", "DATE", False),
        ("attendance_raw", "STRING", False),                            # NEW: iGOT offline attendance value(s)
    ],
    "map_district_alias": [
        ("source_system", "STRING", True), ("state_id", "STRING", True), ("raw_district_name", "STRING", True),
        ("district_id", "STRING", False), ("mapped_by", "STRING", False), ("mapped_on", "DATE", False),
    ],
    "fact_online_enrolment": [
        ("user_id", "STRING", True),
        ("content_id", "STRING", True),
        ("course_code", "STRING", True),
        ("course_name", "STRING", False),
        ("igot_course_name", "STRING", False),
        ("full_name", "STRING", False),
        ("designation", "STRING", False),
        ("organisation", "STRING", False),
        ("group_id", "STRING", False),
        ("mobile", "STRING", False),
        ("email", "STRING", False),
        ("state_id", "STRING", False),
        ("state_source", "STRING", False),
        ("enrolled_date", "DATE", False),
        ("status", "STRING", False),
        ("status_raw", "STRING", False),
        ("progress_pct", "FLOAT64", False),
        ("completed_date", "DATE", False),
        ("has_certificate", "BOOL", False),
        ("certificate_date", "DATE", False),
        ("assessment_result", "STRING", False),
        ("score_pct", "FLOAT64", False),
        ("rating", "FLOAT64", False),
    ],
    "fact_one_day_reported": [
        ("person_id", "STRING", True), ("state_id", "STRING", True), ("district_id", "STRING", False),
        ("district_raw", "STRING", False), ("training_date", "DATE", False), ("source", "STRING", False),
    ],
    "fact_course_feedback": [
        ("feedback_id", "STRING", True), ("person_id", "STRING", True), ("batch_id", "STRING", False),
        ("course_id", "STRING", False), ("course_name", "STRING", False), ("state_id", "STRING", False),
        ("rating", "INT64", False), ("would_recommend", "BOOL", False), ("review_text", "STRING", False),
        ("recommendation_text", "STRING", False), ("is_course_completed", "BOOL", False),
        ("submitted_at", "TIMESTAMP", False),
    ],
    "etl_refresh_log": [
        ("run_id", "STRING", True), ("started_at", "TIMESTAMP", False), ("finished_at", "TIMESTAMP", False),
        ("status", "STRING", True), ("message", "STRING", False),
    ],
}

UNIQUE_KEYS = {
    "dim_state": ["state_id"], "dim_district": ["district_id"], "dim_group": ["group_id"],
    "dim_role": ["role_id"], "sec_user_state_access": ["access_id"],
    "fact_monthly_target": ["state_id", "month_id"], "fact_state_snapshot": ["state_id"],
    "dim_person": ["person_id"], "fact_smt_role": ["person_id"], "fact_batch": ["batch_id"],
    "fact_batch_trainer": ["batch_id", "person_id", "trainer_role"],
    "fact_batch_participant": ["batch_id", "person_id"], "etl_refresh_log": ["run_id"],
    "fact_course_feedback": ["feedback_id"],
    "fact_one_day_reported": ["person_id"],
    "fact_online_enrolment": ["user_id", "course_code"],
}
# Tables whose CSV may be missing: an empty table is loaded instead, so the
# dashboard blocks that read them show "No results" rather than an error.
OPTIONAL_TABLES = {"fact_course_feedback", "fact_one_day_reported", "fact_online_enrolment"}
ALLOWED = {
    ("dim_state", "zone"): {"North", "South", "East", "West"},
    ("dim_state", "annexure"): {"A", "B"},
    ("fact_batch", "batch_type"): {"SMT", "ONE_DAY"},
    ("fact_batch_trainer", "trainer_role"): {"LEAD", "CO"},
    ("etl_refresh_log", "status"): {"SUCCESS", "FAILED"},
    ("map_district_alias", "source_system"): {"IGOT_PROFILE", "GEOTAG"},
}
# (table, column) -> (lowest, highest) for whole numbers; empty values are allowed.
RANGES = {
    ("fact_course_feedback", "rating"): (1, 5),
}
# (table, column) -> (parent table, parent column); empty values are allowed.
REFERENCES = {
    ("dim_district", "state_id"): ("dim_state", "state_id"),
    ("fact_smt_role", "person_id"): ("dim_person", "person_id"),
    ("fact_smt_role", "state_id"): ("dim_state", "state_id"),
    ("fact_smt_role", "mt_batch_id"): ("fact_batch", "batch_id"),
    ("fact_batch", "state_id"): ("dim_state", "state_id"),
    ("fact_batch", "district_id"): ("dim_district", "district_id"),
    ("fact_batch_trainer", "batch_id"): ("fact_batch", "batch_id"),
    ("fact_batch_trainer", "person_id"): ("dim_person", "person_id"),
    ("fact_batch_participant", "batch_id"): ("fact_batch", "batch_id"),
    ("fact_batch_participant", "person_id"): ("dim_person", "person_id"),
    ("dim_person", "group_id"): ("dim_group", "group_id"),
    ("dim_person", "profile_district_id"): ("dim_district", "district_id"),
    ("fact_monthly_target", "state_id"): ("dim_state", "state_id"),
    ("fact_state_snapshot", "state_id"): ("dim_state", "state_id"),
    ("sec_user_state_access", "role_id"): ("dim_role", "role_id"),
    ("map_district_alias", "district_id"): ("dim_district", "district_id"),
    ("fact_course_feedback", "person_id"): ("dim_person", "person_id"),
    ("fact_one_day_reported", "person_id"): ("dim_person", "person_id"),
    ("fact_one_day_reported", "state_id"): ("dim_state", "state_id"),
    ("fact_course_feedback", "batch_id"): ("fact_batch", "batch_id"),
    ("fact_course_feedback", "state_id"): ("dim_state", "state_id"),
}
TRUE_TEXT = {"true", "t", "1", "y", "yes"}
FALSE_TEXT = {"false", "f", "0", "n", "no"}


def read_csv(table):
    path = os.path.join(DATA_DIR, f"{table}.csv")
    df = pd.read_csv(path, dtype=str, keep_default_na=False, encoding="utf-8-sig")
    for c in df.columns:
        df[c] = df[c].str.strip()
        df.loc[df[c].isin(["", "nan", "NaN", "None", "NULL"]), c] = None
    return df


def convert(df, table, problems):
    """Return a dataframe with BigQuery-ready dtypes; record bad values in problems."""
    out = pd.DataFrame(index=df.index)
    for col, typ, required in SCHEMA[table]:
        s = df[col]
        bad = pd.Series(False, index=s.index)
        if typ == "STRING":
            v = s.astype(object).where(s.notna(), None)
        elif typ in ("INT64", "FLOAT64"):
            num = pd.to_numeric(s, errors="coerce")
            bad = s.notna() & num.isna()
            if typ == "INT64":
                bad |= num.notna() & (num != num.round())
                v = num.round().astype("Int64")
            else:
                v = num.astype("float64")
        elif typ == "BOOL":
            low = s.str.lower()
            bad = s.notna() & ~low.isin(TRUE_TEXT | FALSE_TEXT)
            v = low.map(lambda x: True if x in TRUE_TEXT else (False if x in FALSE_TEXT else None)).astype("boolean")
        elif typ == "DATE":
            parsed = pd.to_datetime(s, format="%Y-%m-%d", errors="coerce")
            bad = s.notna() & parsed.isna()
            v = pd.Series([d.date() if pd.notna(d) else None for d in parsed], index=s.index, dtype=object)
        elif typ == "TIMESTAMP":
            parsed = pd.to_datetime(s, errors="coerce", utc=True)
            bad = s.notna() & parsed.isna()
            v = parsed
        else:
            raise ValueError(typ)
        if bad.any():
            ex = ", ".join(f"row {i + 2}: {s[i]!r}" for i in s[bad].index[:5])
            problems.append(f"{table}.{col}: {int(bad.sum())} value(s) are not {typ} ({ex})")
        if required:
            miss = s.isna()
            if miss.any():
                problems.append(f"{table}.{col}: {int(miss.sum())} empty value(s) in a required column "
                                f"(first at row {miss.idxmax() + 2})")
        out[col] = v
    return out


def add_national_users(df):
    if not NATIONAL_USERS:
        return df
    today = dt.date.today().isoformat()
    existing = set(df["user_email"].str.lower().dropna())
    rows = [{"access_id": f"N{i:03d}", "user_email": e.strip(), "state_id": "ALL", "state_name": "ALL",
             "role_id": "CBC_ADMIN", "valid_from": today, "valid_to": None}
            for i, e in enumerate(NATIONAL_USERS, 1) if e.strip().lower() not in existing]
    return pd.concat([df, pd.DataFrame(rows)], ignore_index=True)


def check_all():
    raw, typed, problems, warnings = {}, {}, [], []
    for table in SCHEMA:
        path = os.path.join(DATA_DIR, f"{table}.csv")
        if not os.path.exists(path):
            if table in OPTIONAL_TABLES:
                warnings.append(f"{table}: file not found ({path}); an empty table will be loaded.")
                df = pd.DataFrame({c: pd.Series(dtype=object) for c, _, _ in SCHEMA[table]})
            else:
                problems.append(f"{table}: file not found ({path})")
                continue
        else:
            df = read_csv(table)
        if table == "sec_user_state_access":
            df = add_national_users(df)
        expected = [c for c, _, _ in SCHEMA[table]]
        for c, _, req in SCHEMA[table]:      # optional columns may be absent: filled with empty values
            if c not in df.columns and not req:
                df[c] = None
        missing = [c for c in expected if c not in df.columns]
        extra = [c for c in df.columns if c not in expected]
        if missing or extra:
            problems.append(f"{table}: missing columns {missing}, unexpected columns {extra}")
            continue
        raw[table] = df[expected]
        typed[table] = convert(df[expected], table, problems)

    for table, key in UNIQUE_KEYS.items():
        if table in raw:
            dup = raw[table].duplicated(subset=key, keep=False)
            if dup.any():
                problems.append(f"{table}: {int(dup.sum())} rows share the same {key} "
                                f"(e.g. {raw[table].loc[dup, key].iloc[0].tolist()})")
    for (table, col), allowed in ALLOWED.items():
        if table in raw:
            vals = set(raw[table][col].dropna()) - allowed
            if vals:
                problems.append(f"{table}.{col}: values {sorted(vals)[:5]} not in {sorted(allowed)}")
    for (table, col), (lo, hi) in RANGES.items():
        if table in typed:
            v = typed[table][col]
            out = v.notna() & ((v < lo) | (v > hi))
            if out.any():
                problems.append(f"{table}.{col}: {int(out.sum())} value(s) outside {lo}-{hi}")
    for (table, col), (ptable, pcol) in REFERENCES.items():
        if table in raw and ptable in raw:
            orphan = set(raw[table][col].dropna()) - set(raw[ptable][pcol].dropna())
            if orphan:
                problems.append(f"{table}.{col}: {len(orphan)} value(s) not found in {ptable}.{pcol} "
                                f"(e.g. {sorted(orphan)[:3]})")

    if "sec_user_state_access" in raw:
        emails = raw["sec_user_state_access"]["user_email"].dropna().str.lower()
        if not NATIONAL_USERS and emails.str.endswith("@example.gov.in").all():
            warnings.append("sec_user_state_access only has @example.gov.in addresses: add your Looker "
                            "e-mail to NATIONAL_USERS, otherwise the dashboards will look empty to you.")
    if "fact_batch" in raw and "dim_district" in raw:
        b = raw["fact_batch"].merge(raw["dim_district"], on="district_id", how="left", suffixes=("", "_d"))
        wrong = b["district_id"].notna() & (b["state_id"] != b["state_id_d"])
        if wrong.any():
            warnings.append(f"fact_batch: {int(wrong.sum())} batch(es) have a district of another State "
                            "(shown under 'District not available').")
    return typed, problems, warnings


def ensure_dataset(client):
    ref = f"{PROJECT_ID}.{DATASET_ID}"
    try:
        client.get_dataset(ref)
        return False
    except NotFound:
        ds = bigquery.Dataset(ref)
        ds.location = DATASET_LOCATION
        client.create_dataset(ds)
        print(f"Created dataset {ref} in {DATASET_LOCATION}")
        return True


def load(client, table, df):
    table_id = f"{PROJECT_ID}.{DATASET_ID}.{table}"
    job_config = bigquery.LoadJobConfig(
        schema=[bigquery.SchemaField(c, t, mode="NULLABLE") for c, t, _ in SCHEMA[table]],
        write_disposition=bigquery.WriteDisposition.WRITE_TRUNCATE,
    )
    job = client.load_table_from_dataframe(df, table_id, job_config=job_config)
    job.result()
    return job.output_rows


def main():
    started = pd.Timestamp.now(tz="UTC")
    print(f"Reading {DATA_DIR}")
    typed, problems, warnings = check_all()
    for w in warnings:
        print("WARNING:", w)
    if problems:
        print(f"\n{len(problems)} problem(s) found - nothing was loaded:")
        for p in problems:
            print("  -", p)
        sys.exit(1)
    print(f"All checks passed for {len(typed)} tables:")
    for t, df in typed.items():
        print(f"  {t:24s} {len(df):>7,} rows")
    if CHECK_ONLY:
        print("\nCHECK_ONLY = True: nothing loaded.")
        return

    tables = [t for t in SCHEMA if t != "etl_refresh_log" and (not ONLY_TABLES or t in ONLY_TABLES)]
    target = f"{PROJECT_ID}.{DATASET_ID}"
    if ASK_BEFORE_LOADING:
        answer = input(f"\nReplace {len(tables) + 1} tables in {target}? Type yes to continue: ")
        if answer.strip().lower() != "yes":
            print("Stopped. Nothing loaded.")
            return

    client = bigquery.Client.from_service_account_json(key_path=KEY_PATH, project=PROJECT_ID)
    ensure_dataset(client)
    failed = []
    for t in tables:
        try:
            n = load(client, t, typed[t])
            print(f"  loaded {t:24s} {n:>7,} rows")
        except Exception as e:  # keep going so one bad table does not hide the others
            failed.append(t)
            print(f"  FAILED {t}: {e}")

    # Record this upload; the dashboards read the latest SUCCESS row ("Data as on").
    log = typed["etl_refresh_log"]
    status = "FAILED" if failed else "SUCCESS"
    run = pd.DataFrame([{
        "run_id": f"UPLOAD-{started:%Y%m%d-%H%M%S}",
        "started_at": started,
        "finished_at": pd.Timestamp.now(tz="UTC"),
        "status": status,
        "message": (f"Failed: {', '.join(failed)}" if failed
                    else f"Uploaded {len(tables)} tables from kkk_new_dataset"),
    }])
    log = pd.concat([log, run], ignore_index=True)
    log["started_at"] = pd.to_datetime(log["started_at"], utc=True)
    log["finished_at"] = pd.to_datetime(log["finished_at"], utc=True)
    n = load(client, "etl_refresh_log", log)
    print(f"  loaded {'etl_refresh_log':24s} {n:>7,} rows (this run: {status})")
    if failed:
        sys.exit(f"\n{len(failed)} table(s) failed: {', '.join(failed)}")
    print(f"\nDone. Set bq_dataset in manifest.lkml to \"{target}\" if it is not already.")


if __name__ == "__main__":
    main()
