"""Write dataset_design/ (schema CSV, change log, BigQuery DDL) from the SCHEMA in
dataset_design/upload_kkk_new_dataset.py, so the design always matches what is loaded."""
import csv, importlib.util, pathlib, sys, types
ROOT = pathlib.Path(__file__).resolve().parents[2]
OUT = ROOT / 'dataset_design'
DS = 'prj-kb-prd-looker-gcp-1014.kkk_v2'

# Load SCHEMA without needing the google-cloud packages installed.
for mod in ['google', 'google.cloud', 'google.cloud.bigquery', 'google.api_core', 'google.api_core.exceptions']:
    sys.modules.setdefault(mod, types.ModuleType(mod))
sys.modules['google.api_core.exceptions'].NotFound = Exception
sys.modules['google.cloud'].bigquery = sys.modules['google.cloud.bigquery']
spec = importlib.util.spec_from_file_location('upload', OUT / 'upload_kkk_new_dataset.py')
upload = importlib.util.module_from_spec(spec); spec.loader.exec_module(upload)
SCHEMA = upload.SCHEMA

TABLES = {  # table: (status, purpose)
    'dim_state': ('MODIFIED', 'The 36 States/UTs (names and codes match maps/india_states.topojson). Zone North/South/East/West.'),
    'dim_district': ('MODIFIED', 'District master. LookML adds a "District not available" row per State itself. NOTE: the current list is incomplete (19 States) and holds office/venue names for Uttarakhand and Tripura, duplicates for Punjab, a typo (Srinagr) and MH-D001 = Srinagar; replace it with the official LGD list when available.'),
    'dim_role': ('MODIFIED', 'Dashboard roles. scope ALL_STATES (or NATIONAL) = all 36 States/UTs; OWN_STATE = States in sec_user_state_access.'),
    'sec_user_state_access': ('UNCHANGED', "Row-level security, matched on the Looker user e-mail (case-insensitive). state_id 'ALL' = national. Every Looker user (developers too) needs a row; the upload script adds NATIONAL_USERS."),
    'fact_monthly_target': ('MODIFIED', 'One row per State/UT per month (Apr 2026 - Mar 2027). The dashboard target block reads smt_target_cumulative for Nov 2026 - Mar 2027.'),
    'dim_group': ('UNCHANGED', 'G1-G5 = Group A, B, C, D, Contractual Staff. LookML adds "Group not available" itself.'),
    'fact_state_snapshot': ('UNCHANGED', 'State status table ("Table 1"): smt_status / one_day_status drive the map colours and the States covered tile; smt_required, slt_required, frontline_target, target_snapshot_date feed the March 2027 destination; smt_trained_till_aug, smt_batches, smt_batches_required feed smt_target_cumulative.'),
    'dim_date': ('NOT USED', 'Months are generated in SQL; kept for other uses.'),
    'dim_designation': ('NOT USED', 'Designation now comes from the iGOT profile (dim_person); kept for other uses.'),
    'fact_assessment': ('NOT USED', 'Not part of the new specifications; kept for other uses.'),
    'fact_batch_activity': ('NOT USED', 'Aggregated counts, replaced by the person-level tables (the demo person data was expanded from it).'),
    'dim_person': ('NEW', 'iGOT Karmayogi profile of every SMT, trainer and enrolled official. One row per person.'),
    'fact_smt_role': ('NEW', 'One row per person holding the State Master Trainer role.'),
    'fact_batch': ('NEW', 'One row per blended-programme batch: SMT = State Master Trainer batch, ONE_DAY = One-Day batch.'),
    'fact_batch_trainer': ('NEW', 'Batch-conduct records (LEAD / CO): trainer names and the Eligible SLT rule.'),
    'fact_batch_participant': ('NEW', 'One row per person enrolled in a batch, with attendance. One-Day Participants = attendance recorded in a One-Day batch.'),
    'map_district_alias': ('NEW', 'Name matching: iGOT profile and geotag district names -> master district (used upstream when filling district_id).'),
    'fact_online_enrolment': ('NEW', 'KKK online courses on iGOT: one row per official per course (SMT, ONE_DAY, MT_PROGRAMME), copied from kb_prod_dataset.user_enrolments_custom by load_kkk_igot.py. Completing the SMT / One-Day course counts the official as SMT / One-Day Participant. Optional: empty table if the CSV is missing.'),
    'fact_one_day_reported': ('NEW', 'One-Day participants on a State list that has no batch records (client workbook). Counted as One-Day Participants with this State and district; training_date feeds the trend. Optional: an empty table is loaded if the CSV is missing. Filled by load_kkk_workbook.py.'),
    'fact_course_feedback': ('NEW', 'Course reviews and recommendations from officials (iGOT course ratings and reviews). One row per feedback. Optional: if the CSV is missing the upload script loads an empty table. Read by the Course feedback block of the CBC Central Dashboard.'),
    'etl_refresh_log': ('NEW', '"Data as on" = latest finished_at with status SUCCESS; also resets the Looker cache. The upload script adds a row per upload.'),
}
NOTES = {  # (table, column): (change, note)
    ('dim_state', 'annexure'): ('NEW', 'A = 8 Priority States (Annexure A), B = other 28 States/UTs.'),
    ('dim_state', 'implementation_status'): ('NOT USED', 'Status comes from fact_state_snapshot.'),
    ('dim_state', 'implementation_status_rank'): ('NOT USED', ''), ('dim_state', 'has_started'): ('NOT USED', ''),
    ('dim_district', 'lgd_district_code'): ('NEW', 'Optional official LGD code (empty in the demo data).'),
    ('dim_role', 'scope'): ('', 'ALL_STATES or NATIONAL = all States/UTs; OWN_STATE = own State.'),
    ('dim_role', 'is_cbc_admin'): ('NEW', 'TRUE: sees the data-quality note (State Total vs header tiles).'),
    ('dim_role', 'can_export'): ('NOT USED', 'Downloads follow Looker permissions.'), ('dim_role', 'can_see_assessment'): ('NOT USED', ''),
    ('sec_user_state_access', 'state_id'): ('', "State code, or 'ALL' for national access."),
    ('sec_user_state_access', 'valid_from'): ('', 'YYYY-MM-DD text; empty = no start limit.'),
    ('sec_user_state_access', 'valid_to'): ('', "YYYY-MM-DD text; empty = no end limit (the old file had the text 'nan', now cleaned)."),
    ('fact_monthly_target', 'smt_target'): ('NOT USED', 'Monthly target in SMT BATCHES (sums to smt_batches_required); not the dashboard target.'),
    ('fact_monthly_target', 'smt_target_headcount'): ('NOT USED', 'smt_target x 35, monthly (not cumulative).'),
    ('fact_monthly_target', 'month_start_date'): ('NEW', 'First day of the month (month_id + "-01").'),
    ('fact_monthly_target', 'smt_target_cumulative'): ('NEW', 'Spec section 10, cumulative SMT headcount for Nov 2026 - Mar 2027: min(smt_trained_till_aug + ceil((smt_batches_required - smt_batches) / M) x 35 x months elapsed, smt_required); M = 4 (Annexure A) or 5 (B). Empty for other months.'),
    ('fact_batch', 'batch_type'): ('NEW', "'SMT' | 'ONE_DAY'"),
    ('fact_batch', 'district_id'): ('NEW', 'One-Day: geotag district; SMT: venue district. Empty or other State -> District not available.'),
    ('fact_batch_trainer', 'trainer_role'): ('NEW', "'LEAD' | 'CO'"),
    ('fact_smt_role', 'trained_date'): ('NEW', 'Trained date on iGOT (month-wise trend).'),
    ('fact_smt_role', 'is_active'): ('NEW', 'FALSE = role withdrawn (not counted).'),
    ('fact_batch_participant', 'is_attended'): ('NEW', 'TRUE present, FALSE absent, empty = not marked yet.'),
    ('etl_refresh_log', 'status'): ('NEW', "'SUCCESS' | 'FAILED'"),
    ('fact_batch_trainer', 'trainer_name'): ('NEW', 'Instructor name as on iGOT (bp_enrolments.instructors_name). person_id is the matched SMT, or TRN-<hash> when the name matched nobody.'),
    ('fact_batch_participant', 'attendance_raw'): ('NEW', 'iGOT offline attendance value(s) for the official in the batch.'),
    ('fact_batch', 'state_source'): ('NEW', 'participants / batch name / venue / Not identified: how the batch State/UT was decided.'),
    ('fact_smt_role', 'is_slt_confirmed'): ('NEW', 'TRUE = Eligible SLT as confirmed by the State (client SLT list), whatever the batch count.'),
    ('fact_course_feedback', 'batch_id'): ('NEW', 'Batch the course was taken in (SMT or One-Day batch); empty for an online course. Decides the State/UT shown.'),
    ('fact_course_feedback', 'state_id'): ('NEW', 'Optional State/UT code, used when there is no batch_id.'),
    ('fact_course_feedback', 'rating'): ('NEW', 'Star rating 1-5; other values are rejected by the upload script.'),
    ('fact_course_feedback', 'would_recommend'): ('NEW', 'TRUE / FALSE: would recommend the course; empty = not asked or not answered.'),
    ('fact_course_feedback', 'review_text'): ('NEW', 'Free-text review.'),
    ('fact_course_feedback', 'recommendation_text'): ('NEW', 'Free-text recommendation / suggestion to improve the course.'),
    ('fact_course_feedback', 'is_course_completed'): ('NEW', 'TRUE when the official completed the course (from iGOT). Empty: attendance in batch_id is used instead, else whether the official is an SMT or One-Day Participant.'),
}
for k in NOTES:
    assert k[1] in [c for c, _, _ in SCHEMA[k[0]]], k
assert set(TABLES) == set(SCHEMA), set(TABLES) ^ set(SCHEMA)

with open(OUT / 'kkk_dataset_v2.csv', 'w', newline='') as f:
    w = csv.writer(f, quoting=csv.QUOTE_NONNUMERIC, lineterminator='\r\n')
    w.writerow(['table_name', 'ordinal_position', 'column_name', 'data_type', 'is_nullable'])
    for t in sorted(SCHEMA):
        for i, (c, typ, req) in enumerate(SCHEMA[t], 1):
            w.writerow([t, i, c, typ, 'NO' if req else 'YES'])
with open(OUT / 'dataset_changes.csv', 'w', newline='') as f:
    w = csv.writer(f)
    w.writerow(['table_name', 'table_status', 'column_name', 'data_type', 'change', 'notes'])
    for t, (status, purpose) in TABLES.items():
        w.writerow([t, status, '(table)', '', '', purpose])
        for c, typ, req in SCHEMA[t]:
            ch, note = NOTES.get((t, c), ('NEW' if status == 'NEW' else ('NOT USED' if status == 'NOT USED' else ''), ''))
            w.writerow([t, status, c, typ, ch or 'unchanged', note])
lines = [f"-- Optional BigQuery DDL for {DS}. The upload script creates every table itself;",
         "-- use this only if tables are created or extended by another process.", ""]
for t, (status, purpose) in TABLES.items():
    if status == 'NEW':
        cols = ',\n'.join(f"  {c} {typ}{' NOT NULL' if req else ''}" for c, typ, req in SCHEMA[t])
        lines.append(f"-- {purpose}\nCREATE TABLE IF NOT EXISTS `{DS}.{t}` (\n{cols}\n);\n")
    else:
        for c, typ, req in SCHEMA[t]:
            if NOTES.get((t, c), ('',))[0] == 'NEW':
                lines.append(f"ALTER TABLE `{DS}.{t}` ADD COLUMN IF NOT EXISTS {c} {typ};")
(OUT / 'bigquery_ddl.sql').write_text('\n'.join(lines) + '\n')
print(f"tables: {len(SCHEMA)}; columns: {sum(len(v) for v in SCHEMA.values())}")
