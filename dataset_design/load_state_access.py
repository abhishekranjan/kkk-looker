"""
load_state_access.py - who may see which State/UT on the KKK dashboards.

Reads the State MDO Admins and Leaders list (CSV) with the columns
    user_id, state, department, mdo_name, officer_name, designation, email, phone_number,
    roles, master, mdo_admin, mdo_leader     (master / mdo_admin / mdo_leader: Yes / No)
and writes the access rows the dashboards read.

Who is who: the iGOT user_id. Looker only knows the e-mail a person signs in with, so
for every user_id the script takes the e-mail registered on iGOT (kb_prod_dataset.user_detail)
and gives access to BOTH that e-mail and the e-mail in the list. A person whose list
e-mail is out of date still gets in with their iGOT e-mail.


  kkk_dataset.sec_user_state_access   one row per e-mail per State (with the iGOT user_id)
        master = Yes                    -> state_id 'ALL' (every State/UT), role KKK_MASTER
        mdo_admin = Yes                 -> their own State only,            role KKK_MDO_ADMIN
        mdo_leader = Yes (admin = No)   -> their own State only,            role KKK_MDO_LEADER
        all three No                    -> no access (listed in the report)
     Only rows this script made (access_id starting 'MDO-') are replaced.
     Rows added by hand (for example CBC staff, Looker developers) stay.
  kkk_dataset.dim_role                the three roles above are added or updated (other roles stay)
  kkk_dataset.ref_state_access_list   the list as uploaded, with the result for each row (for audit)

The State is matched to dim_state by name (spelling variants handled: '&' / 'and',
'NCT of Delhi', 'Orissa', 'Pondicherry', ...). Unmatched States are reported and
those rows get no access until the name is fixed in the CSV.

Run with CHECK_ONLY = True first (report only), then CHECK_ONLY = False.
Access only applies when restrict_by_email is "TRUE" in manifest.lkml.
"""
import re
import sys
import pandas as pd

# ============================== SETTINGS ===================================
key_path = r"C:\Users\AnshuAggarwal\OneDrive - Karmayogi Bharat\Desktop\Private\prj-kb-prd-looker-gcp-1014-fad364fe8646.json"
csv_path = r"C:\Users\AnshuAggarwal\Downloads\State MDO Admins and Leaders List 22'Dec csv.csv"   # the new list with user_id

PROJECT = "prj-kb-prd-looker-gcp-1014"
KKK_DATASET = f"{PROJECT}.kkk_dataset"
IGOT_DATASET = f"{PROJECT}.kb_prod_dataset"     # read only: user_detail (iGOT e-mail of each user_id)

CHECK_ONLY = True     # True: only report. False: write to BigQuery.
BACKUP = True         # copy sec_user_state_access to sec_user_state_access_bak_<time> before changing it

# People who must always see every State (CBC team, dashboard developers). Added as master
# if they are not already in the list, so they do not lose access when restriction is on.
ALWAYS_MASTER = [
    "abhishek.ranjan@karmayogi.in",
]
# ===========================================================================

ROLES = [  # role_id, role_name, scope, can_export, can_see_assessment, is_cbc_admin
    ("KKK_MASTER", "Master (all States/UTs)", "ALL_STATES", "Y", "Y", False),
    ("KKK_MDO_ADMIN", "MDO Admin", "OWN_STATE", "Y", "N", False),
    ("KKK_MDO_LEADER", "MDO Leader", "OWN_STATE", "Y", "N", False),
]
ACCESS_PREFIX = "MDO-"

ACCESS_SCHEMA = [("access_id", "STRING"), ("user_email", "STRING"), ("state_id", "STRING"), ("state_name", "STRING"),
                 ("role_id", "STRING"), ("valid_from", "STRING"), ("valid_to", "STRING"), ("igot_user_id", "STRING")]
LIST_SCHEMA = [("row_no", "INT64"), ("user_id", "STRING"), ("state", "STRING"), ("department", "STRING"),
               ("mdo_name", "STRING"), ("officer_name", "STRING"), ("designation", "STRING"), ("email", "STRING"),
               ("igot_email", "STRING"), ("phone_number", "STRING"), ("roles", "STRING"), ("master", "BOOL"),
               ("mdo_admin", "BOOL"), ("mdo_leader", "BOOL"), ("state_id", "STRING"), ("access_given", "STRING"),
               ("access_emails", "STRING"), ("note", "STRING"), ("uploaded_at", "TIMESTAMP")]

# Column names in the CSV (any upper / lower case). roles is optional.
EXPECTED = ["user_id", "State", "Department", "MDO_Name", "Officer_Name", "Designation", "Email", "Phone_Number",
            "master", "mdo_admin", "mdo_leader"]
OPTIONAL = ["roles"]

# Spelling variants of State/UT names -> the name as it is in dim_state (compared after normalising).
ALIASES = {
    "nct of delhi": "delhi", "new delhi": "delhi", "delhi nct": "delhi", "national capital territory of delhi": "delhi",
    "orissa": "odisha", "pondicherry": "puducherry", "uttaranchal": "uttarakhand",
    "j and k": "jammu and kashmir", "jk": "jammu and kashmir",
    "andaman and nicobar": "andaman and nicobar islands", "andaman nicobar islands": "andaman and nicobar islands",
    "dadra and nagar haveli": "dadra and nagar haveli and daman and diu",
    "daman and diu": "dadra and nagar haveli and daman and diu", "dnh and dd": "dadra and nagar haveli and daman and diu",
    "dnhdd": "dadra and nagar haveli and daman and diu",
    "tamilnadu": "tamil nadu", "chattisgarh": "chhattisgarh", "chhatisgarh": "chhattisgarh",
}
EMAIL_RE = re.compile(r"^[^@\s]+@[^@\s]+\.[^@\s]+$")


def norm(s):
    s = str(s or "").lower().replace("&", " and ")
    s = re.sub(r"[^a-z0-9 ]+", " ", s)
    s = re.sub(r"\b(state of|government of|govt of|ut of|the)\b", " ", s)
    s = re.sub(r"\s+", " ", s).strip()
    return ALIASES.get(s, s)


def yes(v):
    return str(v).strip().lower() in ("yes", "y", "true", "1")


def read_list(path):
    """Reads the list as a UTF-8 CSV (Excel: File > Save As > "CSV UTF-8 (Comma delimited)")."""
    try:
        df = pd.read_csv(path, dtype=str, encoding="utf-8-sig", keep_default_na=False)
    except UnicodeDecodeError as e:
        sys.exit(f"The file is not UTF-8: {e}\nIn Excel open it and use File > Save As > 'CSV UTF-8 (Comma delimited) (*.csv)', then run again.")
    print(f"read {path} as CSV (UTF-8): {len(df):,} rows")
    df.columns = [c.strip() for c in df.columns]
    lower = {c.lower(): c for c in df.columns}
    missing = [c for c in EXPECTED if c.lower() not in lower]
    if missing:
        sys.exit(f"Columns not found in the CSV: {missing}. Columns found: {list(df.columns)}")
    for c in OPTIONAL:
        if c.lower() not in lower:
            df[c] = ""
            lower[c.lower()] = c
    cols = EXPECTED + OPTIONAL
    df = df.rename(columns={lower[c.lower()]: c for c in cols})[cols]
    df["user_id"] = df["user_id"].map(lambda v: str(v).strip())
    df = df[df.apply(lambda r: any(str(v).strip() for v in r), axis=1)].reset_index(drop=True)
    return df


def flags(r):
    """master / mdo_admin / mdo_leader from their Yes/No columns; the roles column can also say them."""
    roles = norm(r.get("roles", "")).replace(" ", "_")
    return (yes(r["master"]) or "master" in roles,
            yes(r["mdo_admin"]) or "mdo_admin" in roles or "admin" in roles.split("_"),
            yes(r["mdo_leader"]) or "mdo_leader" in roles or "leader" in roles.split("_"))


def build(df, states, today, igot_email=None, always_master=()):
    """df: the list; states: DataFrame(state_id, state_name); igot_email: {iGOT user_id: e-mail on iGOT}.
    Returns access rows, audit rows, report (no BigQuery)."""
    igot_email = igot_email or {}
    by_name = {norm(n): (sid, n) for sid, n in zip(states.state_id, states.state_name)}
    report = dict(unmatched_states={}, bad_emails=[], no_flag=0, master=set(), state_users=set(),
                  id_found=0, id_not_found=[], no_id=0, igot_differs=0, master_ids=set())
    access, audit = {}, []          # (e-mail, state_id) -> (state_id, state_name, role, user_id)
    for i, r in df.iterrows():
        uid = r["user_id"] if r["user_id"] and r["user_id"].lower() not in ("nan", "none", "null") else ""
        listed = [e.strip().lower() for e in re.split(r"[,;/\s]+", str(r["Email"])) if e.strip()]
        good = [e for e in listed if EMAIL_RE.match(e)]
        ig = (igot_email.get(uid) or "").strip().lower() if uid else ""
        note = []
        if not uid:
            report["no_id"] += 1
            note.append("no user_id")
        elif not ig:
            report["id_not_found"].append((i + 2, uid))
            note.append("user_id not found on iGOT")
        else:
            report["id_found"] += 1
        if ig and EMAIL_RE.match(ig):
            if ig not in good:
                report["igot_differs"] += 1 if good else 0
                good.append(ig)
        if listed and len([e for e in listed if EMAIL_RE.match(e)]) < len(listed):
            report["bad_emails"].append((i + 2, r["Email"]))
            note.append("e-mail not valid: " + ", ".join(e for e in listed if not EMAIL_RE.match(e)))
        if not good:
            note.append("no valid e-mail (list or iGOT)")
        m, a, l = flags(r)
        st = by_name.get(norm(r["State"]))
        given = ""
        if not (m or a or l):
            report["no_flag"] += 1
            note.append("master, mdo_admin and mdo_leader all No")
        if (a or l) and not m and st is None:
            key = str(r["State"]).strip()
            report["unmatched_states"][key] = report["unmatched_states"].get(key, 0) + 1
            note.append(f"State not recognised: {r['State']}")
        for e in good:
            if m:
                access[(e, "ALL")] = ("ALL", "All States/UTs", "KKK_MASTER", uid)
                report["master"].add(e)
                if uid: report["master_ids"].add(uid)
                given = "All States/UTs (master)"
            elif (a or l) and st is not None:
                role = "KKK_MDO_ADMIN" if a else "KKK_MDO_LEADER"
                prev = access.get((e, st[0]))
                if prev is None or prev[2] == "KKK_MDO_LEADER":          # admin wins over leader
                    access[(e, st[0])] = (st[0], st[1], role, uid)
                report["state_users"].add(e)
                given = f"{st[1]} ({'MDO admin' if a else 'MDO leader'})"
        audit.append(dict(row_no=i + 2, user_id=uid or None, state=r["State"], department=r["Department"],
                          mdo_name=r["MDO_Name"], officer_name=r["Officer_Name"], designation=r["Designation"],
                          email=r["Email"], igot_email=ig or None, phone_number=r["Phone_Number"], roles=r.get("roles") or None,
                          master=m, mdo_admin=a, mdo_leader=l, state_id=st[0] if st else None,
                          access_given=given or "none", access_emails=", ".join(good) if given else None,
                          note="; ".join(note) or None))
    for e in always_master:
        e = e.strip().lower()
        if e and (e, "ALL") not in access:
            access[(e, "ALL")] = ("ALL", "All States/UTs", "KKK_MASTER", None)
            report["master"].add(e)
    # a master needs no State rows
    access = {k: v for k, v in access.items() if k[1] == "ALL" or (k[0], "ALL") not in access}
    for row in audit:
        if row["user_id"] in report["master_ids"] and not row["master"]:
            row["access_given"] = "All States/UTs (master in another row)"
    rows = [dict(access_id=f"{ACCESS_PREFIX}{n:05d}", user_email=e, state_id=v[0], state_name=v[1], role_id=v[2],
                 valid_from=today, valid_to=None, igot_user_id=v[3] or None)
            for n, ((e, _), v) in enumerate(sorted(access.items()), start=1)]
    report["state_users"] -= report["master"]
    return pd.DataFrame(rows, columns=[c for c, _ in ACCESS_SCHEMA]), pd.DataFrame(audit), report


def print_report(df, acc, audit, report):
    print(f"\nRows in the list:            {len(df):,}")
    print(f"  user_id found on iGOT:      {report['id_found']:,}")
    print(f"  user_id not found on iGOT:  {len(report['id_not_found']):,}")
    print(f"  rows without user_id:       {report['no_id']:,}")
    print(f"  iGOT e-mail differs from the list e-mail (both get access): {report['igot_differs']:,}")
    print(f"Access rows to write:         {len(acc):,}")
    print(f"  people with all States:     {len(report['master']):,}")
    print(f"  people with own State only: {len(report['state_users']):,}")
    if len(acc):
        print("\nPeople per State/UT:\n" + acc.groupby("state_name").user_email.nunique().sort_index().to_string())
        print("\nRoles:\n" + acc.role_id.value_counts().to_string())
    if report["unmatched_states"]:
        print("\nWARNING - State names not recognised (these rows get NO access; fix the name in the CSV):")
        for s, n in sorted(report["unmatched_states"].items()):
            print(f"   '{s}'  ({n} rows)")
    if report["bad_emails"]:
        print("\nWARNING - e-mails that are not valid (row number in the CSV, value):")
        for r, e in report["bad_emails"][:30]:
            print(f"   row {r}: {e}")
    if report["id_not_found"]:
        print("\nWARNING - user_id not found on iGOT (row number in the CSV, user_id); these get access by the list e-mail only:")
        for r, u in report["id_not_found"][:30]:
            print(f"   row {r}: {u}")
    if report["no_flag"]:
        print(f"\nNote: {report['no_flag']} rows have master, mdo_admin and mdo_leader all 'No' (no access).")
    multi = acc[acc.state_id != "ALL"].groupby("user_email").state_id.nunique()
    if (multi > 1).any():
        print(f"\nNote: {(multi > 1).sum()} e-mails are listed for more than one State and will see each of them.")


def main():
    from google.cloud import bigquery
    client = bigquery.Client.from_service_account_json(key_path, project=PROJECT)
    df = read_list(csv_path)
    states = client.query(f"SELECT state_id, state_name FROM `{KKK_DATASET}.dim_state`").to_dataframe()
    ids = sorted({u for u in df["user_id"] if u})
    ig = client.query(f"""
        SELECT CAST(user_id AS STRING) AS user_id, LOWER(TRIM(email)) AS email
        FROM `{IGOT_DATASET}.user_detail`
        WHERE CAST(user_id AS STRING) IN UNNEST(@ids) AND email IS NOT NULL AND TRIM(email) != ''""",
        job_config=bigquery.QueryJobConfig(query_parameters=[bigquery.ArrayQueryParameter("ids", "STRING", ids)])).to_dataframe()
    igot_email = dict(zip(ig.user_id, ig.email))
    print(f"iGOT e-mails found for {len(igot_email):,} of {len(ids):,} user_ids")
    today = pd.Timestamp.now(tz="Asia/Kolkata").strftime("%Y-%m-%d")
    acc, audit, report = build(df, states, today, igot_email, ALWAYS_MASTER)
    print_report(df, acc, audit, report)

    if CHECK_ONLY:
        print("\nCHECK_ONLY = True: nothing changed in BigQuery.")
        return
    if input(f"\nReplace the uploaded access rows in {KKK_DATASET}.sec_user_state_access? Type yes: ").strip().lower() != "yes":
        print("Stopped. Nothing changed.")
        return

    tid = f"{KKK_DATASET}.sec_user_state_access"
    if BACKUP:
        stamp = pd.Timestamp.now(tz="UTC").strftime("%Y%m%d_%H%M")
        client.query(f"CREATE TABLE `{tid}_bak_{stamp}` COPY `{tid}`").result()
        print(f"  backup   sec_user_state_access_bak_{stamp}")

    # roles: add or update the three roles, leave the others
    roles = pd.DataFrame(ROLES, columns=["role_id", "role_name", "scope", "can_export", "can_see_assessment", "is_cbc_admin"])
    tmp = f"{KKK_DATASET}._tmp_roles"
    client.load_table_from_dataframe(roles, tmp, job_config=bigquery.LoadJobConfig(
        write_disposition="WRITE_TRUNCATE", schema=[bigquery.SchemaField(c, "BOOL" if c == "is_cbc_admin" else "STRING")
                                                    for c in roles.columns])).result()
    client.query(f"""
        MERGE `{KKK_DATASET}.dim_role` AS t USING `{tmp}` AS s ON t.role_id = s.role_id
        WHEN MATCHED THEN UPDATE SET role_name = s.role_name, scope = s.scope, can_export = s.can_export,
                                     can_see_assessment = s.can_see_assessment, is_cbc_admin = s.is_cbc_admin
        WHEN NOT MATCHED THEN INSERT (role_id, role_name, scope, can_export, can_see_assessment, is_cbc_admin)
                              VALUES (s.role_id, s.role_name, s.scope, s.can_export, s.can_see_assessment, s.is_cbc_admin)
    """).result()
    client.delete_table(tmp, not_found_ok=True)
    print(f"  roles    {len(roles)} roles added or updated in dim_role")

    # access: the igot_user_id column (added once), remove the rows this script wrote last time, add the new ones
    client.query(f"ALTER TABLE `{tid}` ADD COLUMN IF NOT EXISTS igot_user_id STRING").result()
    deleted = client.query(f"DELETE FROM `{tid}` WHERE STARTS_WITH(access_id, '{ACCESS_PREFIX}')").result()
    job = client.load_table_from_dataframe(acc, tid, job_config=bigquery.LoadJobConfig(
        write_disposition="WRITE_APPEND", schema=[bigquery.SchemaField(c, t) for c, t in ACCESS_SCHEMA]))
    job.result()
    print(f"  loaded   sec_user_state_access: {job.output_rows:,} rows (earlier uploaded rows replaced; other rows kept)")

    audit["uploaded_at"] = pd.Timestamp.now(tz="UTC")
    audit["row_no"] = audit["row_no"].astype("int64")
    job = client.load_table_from_dataframe(audit, f"{KKK_DATASET}.ref_state_access_list", job_config=bigquery.LoadJobConfig(
        write_disposition="WRITE_TRUNCATE", schema=[bigquery.SchemaField(c, t) for c, t in LIST_SCHEMA]))
    job.result()
    print(f"  loaded   ref_state_access_list: {job.output_rows:,} rows")
    print("\nDone. Access applies once restrict_by_email is \"TRUE\" in manifest.lkml (then Clear cache and refresh).")


if __name__ == "__main__":
    main()
