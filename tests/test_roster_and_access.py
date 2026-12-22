import duckdb, mock_data as mock, harness

def q(con, sql):
    return con.execute(sql).fetchall()

con = duckdb.connect(); mock.build(con); harness.build_all(con)

print("== people_roster")
for r in q(con, """select category_code, person_id, state_id, district_id, group_id, department_label,
                   full_name, activity_date, batches_conducted, batch_ids_conducted, eligibility_met_date,
                   one_day_batch_ids, one_day_batches_attended, one_day_trainer_names, mt_batch_id
                   from dt_people_roster order by category_code, person_id"""):
    print(r)

R = {(r[0], r[1]): r for r in q(con, "select category_code, person_id, state_id, district_id, group_id, department_label, full_name, activity_date, batches_conducted, eligibility_met_date, one_day_batch_ids, one_day_trainer_names from dt_people_roster")}
import datetime as dt
D = dt.date
# --- SMTs
smts = sorted(p for c, p in R if c == 'SMT')
assert smts == ['P01','P02','P03','P04','P05','P06','P07','P08','P09','P10','P11'], smts
assert R[('SMT','P01')][3] == 'OD_KHO' and R[('SMT','P01')][6] == 'Asha Rao', "latest profile must win"
assert R[('SMT','P05')][3] == 'OD_NA', "profile district in another State -> NA"
assert R[('SMT','P05')][5] == 'Odisha Secretariat', "organisation fallback"
assert R[('SMT','P05')][7] == D(2026,9,5), "SMT with no trained date uses role date"
assert R[('SMT','P06')][3] == 'OD_NA' and R[('SMT','P06')][4] == 'NA' and R[('SMT','P06')][5] == 'Department not available'
assert R[('SMT','P07')][4] == 'NA', "unknown group code -> NA"
assert R[('SMT','P04')][5] == 'Department not available', "blank department -> not available"
assert R[('SMT','P02')][7] == D(2026,8,20), "dedupe SMT role rows: latest trained wins"
# --- Eligibility
assert R[('SMT','P01')][8] == 5 and R[('SLT','P01')][9] == D(2026,11,10), "P01: 5 lead batches, eligible on 5th"
assert R[('SMT','P03')][8] == 5 and ('SLT','P03') in R, "co-trainer batches count"
assert R[('SMT','P02')][8] == 3 and ('SLT','P02') not in R, "cancelled/ongoing/future batches don't count"
assert R[('SMT','P04')][8] == 3 and ('SLT','P04') not in R, "pre-corrigendum rule is OFF by default"
assert R[('SLT','P01')][3] == 'OD_KHO', "SLT district = profile district"
assert sorted(p for c, p in R if c == 'SLT') == ['P01','P03']
# --- One-day participants
od = sorted(p for c, p in R if c == 'ONE_DAY')
assert od == ['P20','P21','P22','P23','P24','P25'], od
assert R[('ONE_DAY','P20')][3] == 'OD_CUT' and R[('ONE_DAY','P20')][10] == 'D01, D02', "first batch decides district; all IDs listed"
assert R[('ONE_DAY','P22')][3] == 'OD_NA', "batch with no geotag district -> NA"
assert R[('ONE_DAY','P23')][3] == 'OD_NA', "geotag district outside the State -> NA"
assert R[('ONE_DAY','P23')][7] == D(2026,10,3), "no attendance date -> batch start date"
assert R[('ONE_DAY','P24')][2] == 'MP'
assert R[('ONE_DAY','P20')][11] == 'Asha Rao, Chitra Sen', R[('ONE_DAY','P20')][11]
assert q(con, "select count(*) - count(distinct roster_key) from dt_people_roster")[0][0] == 0

print("\n== with pre-corrigendum rule ON")
con2 = duckdb.connect(); mock.build(con2)
harness.build_all(con2, overrides={'slt_precorrigendum_rule': 'TRUE'})
slt2 = sorted(r[0] for r in q(con2, "select person_id from dt_people_roster where category_code='SLT'"))
print(slt2, q(con2, "select person_id, eligibility_met_date from dt_people_roster where category_code='SLT' order by 1"))
assert slt2 == ['P01','P03','P04'] and q(con2, "select eligibility_met_date from dt_people_roster where category_code='SLT' and person_id='P04'")[0][0] == D(2026,9,26)

print("\n== co-trainer counting OFF")
con3 = duckdb.connect(); mock.build(con3)
harness.build_all(con3, overrides={'slt_count_co_trainer': 'FALSE'})
slt3 = sorted(r[0] for r in q(con3, "select person_id from dt_people_roster where category_code='SLT'"))
print(slt3); assert slt3 == ['P01']

print("\n== access scope")
for email, expected in [('cbc.admin@gov.in', 5), ('sno.od@gov.in', 1), ('old.user@gov.in', 0), ('nobody@x', 0), ('cbc.viewer@gov.in', 5)]:
    c = duckdb.connect(); mock.build(c); harness.build_all(c, email=email)
    n = q(c, "select count(*) from dt_access_scope")[0][0]
    v = q(c, "select role_names, is_cbc_admin, is_national, accessible_states, accessible_state_count from dt_viewer")[0]
    print(email, n, v); assert n == expected
print("\n== access by iGOT user ID (Looker attribute user_id)")
for email, uid, expected in [('new.login@gov.in', 'igot-uid-pb', 1),   # e-mail differs, ID matches -> Punjab
                             ('new.login@gov.in', '', 0),              # no ID, e-mail unknown -> nothing
                             ('new.login@gov.in', 'other-uid', 0),     # wrong ID -> nothing
                             ('sno.od@gov.in', 'other-uid', 1),        # e-mail still works
                             ('', 'igot-uid-pb', 1)]:                  # Looker e-mail blank, ID matches
    c = duckdb.connect(); mock.build(c); harness.build_all(c, email=email, igot_user_id=uid)
    got = sorted(r[0] for r in q(c, "select state_id from dt_access_scope"))
    print(email, repr(uid), got); assert len(got) == expected
    if uid == 'igot-uid-pb': assert got == ['PB']
print("ALL ROSTER / ACCESS ASSERTIONS PASSED")
