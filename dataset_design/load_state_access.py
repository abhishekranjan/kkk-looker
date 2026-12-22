"""
load_state_access.py - who may see which State/UT on the KKK dashboards.

Reads the State MDO Admins and Leaders list (CSV) with the columns
    State, Department, MDO_Name, Officer_Name, Designation, Email, Phone_Number,
    master, mdo_admin, mdo_leader          (the last three: Yes / No)
and writes the access rows the dashboards read:

  kkk_dataset.sec_user_state_access   one row per e-mail per State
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
csv_path = r"C:\Users\AnshuAggarwal\Downloads\State MDO Admins and Leaders List 22'Dec csv.csv"

PROJECT = "prj-kb-prd-looker-gcp-1014"
KKK_DATASET = f"{PROJECT}.kkk_dataset"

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
                 ("role_id", "STRING"), ("valid_from", "STRING"), ("valid_to", "STRING")]
LIST_SCHEMA = [("row_no", "INT64"), ("state", "STRING"), ("department", "STRING"), ("mdo_name", "STRING"),
               ("officer_name", "STRING"), ("designation", "STRING"), ("email", "STRING"), ("phone_number", "STRING"),
               ("master", "BOOL"), ("mdo_admin", "BOOL"), ("mdo_leader", "BOOL"), ("state_id", "STRING"),
               ("access_given", "STRING"), ("note", "STRING"), ("uploaded_at", "TIMESTAMP")]

EXPECTED = ["State", "Department", "MDO_Name", "Officer_Name", "Designation", "Email", "Phone_Number",
            "master", "mdo_admin", "mdo_leader"]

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
    """Reads the list whatever Excel saved it as: CSV (UTF-8, UTF-16, Windows), tab-separated, or a real .xlsx."""
    with open(path, "rb") as f:
        head = f.read(4)
    if head.startswith(b"PK"):                                   # an Excel workbook, even if named .csv
        df = pd.read_excel(path, dtype=str, keep_default_na=False, engine="openpyxl")
        print("read as an Excel workbook")
    else:
        if head.startswith((b"\xff\xfe", b"\xfe\xff")):
            encs = ["utf-16"]
        else:
            encs = ["utf-8-sig", "cp1252", "latin-1"]            # latin-1 always reads
        df, last = None, None
        for enc in encs:
            try:
                df = pd.read_csv(path, dtype=str, encoding=enc, keep_default_na=False, sep=None, engine="python")
                print(f"read as CSV ({enc})")
                break
            except (UnicodeDecodeError, UnicodeError) as e:
                last = e
        if df is None:
            sys.exit(f"Could not read {path}: {last}")
    df.columns = [c.strip() for c in df.columns]
    lower = {c.lower(): c for c in df.columns}
    missing = [c for c in EXPECTED if c.lower() not in lower]
    if missing:
        sys.exit(f"Columns not found in the CSV: {missing}. Columns found: {list(df.columns)}")
    df = df.rename(columns={lower[c.lower()]: c for c in EXPECTED})[EXPECTED]
    df = df[df.apply(lambda r: any(str(v).strip() for v in r), axis=1)].reset_index(drop=True)
    return df


def build(df, states, today, always_master=()):
    """df: the list; states: DataFrame(state_id, state_name). Returns access rows, audit rows, report."""
    by_name = {norm(n): (sid, n) for sid, n in zip(states.state_id, states.state_name)}
    report = dict(unmatched_states={}, bad_emails=[], no_flag=0, master=set(), state_users=set())
    access, audit = {}, []
    for i, r in df.iterrows():
        emails = [e.strip().lower() for e in re.split(r"[,;/\s]+", str(r["Email"])) if e.strip()]
        good = [e for e in emails if EMAIL_RE.match(e)]
        m, a, l = yes(r["master"]), yes(r["mdo_admin"]), yes(r["mdo_leader"])
        st = by_name.get(norm(r["State"]))
        note, given = [], ""
        if emails and len(good) < len(emails):
            report["bad_emails"].append((i + 2, r["Email"]))
            note.append("e-mail not valid: " + ", ".join(e for e in emails if e not in good))
        if not good:
            note.append("no valid e-mail")
        if not (m or a or l):
            report["no_flag"] += 1
            note.append("master, mdo_admin and mdo_leader all No")
        if (a or l) and not m and st is None:
            report["unmatched_states"][str(r["State"]).strip()] = report["unmatched_states"].get(str(r["State"]).strip(), 0) + 1
            note.append(f"State not recognised: {r['State']}")
        for e in good:
            if m:
                access[(e, "ALL")] = ("ALL", "All States/UTs", "KKK_MASTER")
                report["master"].add(e)
                given = "All States/UTs (master)"
            elif (a or l) and st is not None:
                role = "KKK_MDO_ADMIN" if a else "KKK_MDO_LEADER"
                prev = access.get((e, st[0]))
                if prev is None or prev[2] == "KKK_MDO_LEADER":          # admin wins over leader
                    access[(e, st[0])] = (st[0], st[1], role)
                report["state_users"].add(e)
                given = f"{st[1]} ({'MDO admin' if a else 'MDO leader'})"
        audit.append(dict(row_no=i + 2, state=r["State"], department=r["Department"], mdo_name=r["MDO_Name"],
                          officer_name=r["Officer_Name"], designation=r["Designation"], email=r["Email"],
                          phone_number=r["Phone_Number"], master=m, mdo_admin=a, mdo_leader=l,
                          state_id=st[0] if st else None, access_given=given or "none", note="; ".join(note) or None))
    for e in always_master:
        e = e.strip().lower()
        if e and (e, "ALL") not in access:
            access[(e, "ALL")] = ("ALL", "All States/UTs", "KKK_MASTER")
            report["master"].add(e)
    # a master needs no State rows
    access = {k: v for k, v in access.items() if k[1] == "ALL" or (k[0], "ALL") not in access}
    for row in audit:
        mails = {e.strip().lower() for e in re.split(r"[,;/\s]+", str(row["email"])) if e.strip()}
        if mails & report["master"] and not row["master"]:
            row["access_given"] = "All States/UTs (master in another row)"
    rows = [dict(access_id=f"{ACCESS_PREFIX}{n:05d}", user_email=e, state_id=v[0], state_name=v[1], role_id=v[2],
                 valid_from=today, valid_to=None)
            for n, ((e, _), v) in enumerate(sorted(access.items()), start=1)]
    report["state_users"] -= report["master"]
    return pd.DataFrame(rows, columns=[c for c, _ in ACCESS_SCHEMA]), pd.DataFrame(audit), report


def print_report(df, acc, audit, report):
    print(f"\nRows in the list:            {len(df):,}")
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
    today = pd.Timestamp.now(tz="Asia/Kolkata").strftime("%Y-%m-%d")
    acc, audit, report = build(df, states, today, ALWAYS_MASTER)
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

    # access: remove the rows this script wrote last time, then add the new ones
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
