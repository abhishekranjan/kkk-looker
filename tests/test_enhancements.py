"""Tests for the December 2026 enhancements: trainer filters (SMT / NLT), SMT table,
All States/UTs block and course feedback."""
import duckdb, mock_data as mock, harness, datetime as dt
D = dt.date
def q(con, sql): return con.execute(sql).fetchall()
con = duckdb.connect(); mock.build(con); harness.build_all(con)

print("== batch_trainer")
T = {(r[0], r[1]): r for r in q(con, "select batch_id, person_id, trainer_type, is_lead, trainer_name from dt_batch_trainer")}
for k in sorted(T): print(T[k])
assert ('D08', 'P02') not in T, "cancelled batch left out"
assert T[('D02', 'P01')][3] is True and sum(1 for k in T if k == ('D02', 'P01')) == 1, "lead + co merged, lead wins"
assert T[('D01', 'P03')][3] is False and T[('D01', 'P03')][2] == 'SMT', "co-trainer of a One-Day batch is an SMT"
assert T[('B_SMT_MP_1', 'P01X')][2] == 'NLT', "trainer of an SMT batch is an NLT"
# filtering batches by SMT name keeps one row per batch
rows = q(con, """select b.batch_id from dt_batch_register b
                 left join dt_batch_trainer s on s.batch_id = b.batch_id and s.trainer_type = 'SMT'
                 where s.trainer_name = 'Bimal Das' group by 1 order by 1""")
assert [r[0] for r in rows] == ['D06', 'D07', 'D09', 'D10', 'D11'], rows

print("\n== smt_activity")
A = {r[0]: r for r in q(con, """select person_id, batches_total, batches_completed, batches_ongoing, batches_future,
       batches_as_lead, batches_as_co, districts_covered, officials_enrolled, officials_trained,
       first_batch_date, last_batch_date, next_batch_date from dt_smt_activity""")}
for k in sorted(A): print(A[k])
# P01: lead on D01-D05 (all completed; D02 also CO -> merged)
assert A['P01'][1:7] == (5, 5, 0, 0, 5, 0), A['P01']
assert A['P01'][7] == 2, "districts: Cuttack, Khordha (D03/D04 are District not available)"
assert A['P01'][9] == 4, "trained P20, P22, P23, P25 (P21 absent; P20 twice counts once)"
assert A['P01'][8] == 5
# P02: D09, D10, D11 completed; D06 ongoing; D07 future; D08 cancelled
assert A['P02'][1:5] == (5, 3, 1, 1), A['P02']
assert A['P02'][5] == 3 and A['P02'][6] == 2
assert A['P02'][9] == 2, "trained P24 (D09) and P21 (D06 ongoing, present); D07 future not counted"
assert A['P02'][12] == D(2026, 11, 25)
assert 'P01X' not in A, "SMT-batch trainers are not in the SMT table"
# explore smt_trainers: every SMT listed, with zeros for those with no batch
smt = q(con, """select r.person_id, coalesce(a.batches_total, 0) from dt_people_roster r
                left join dt_smt_activity a on a.person_id = r.person_id
                where r.category_code = 'SMT' and r.state_id = 'OD' order by 1""")
print(smt)
assert ('P06', 0) in smt and len(smt) == 8, "all 8 OD SMTs, P06 with no batch"

print("\n== state_summary")
S = {r[0]: r for r in q(con, "select state_id, smt, slt, one_day, one_day_batches_done, smt_rank, one_day_rank, state_total from dt_state_summary")}
for k in sorted(S): print(S[k])
assert len(S) == 5 and S['GA'][1:4] == (0, 0, 0), "every State, zero rows kept"
tiles = dict(q(con, "select state_id, count(distinct case when category_code='SMT' then person_id end) from dt_people_roster group by 1"))
assert all(S[s][1] == tiles.get(s, 0) for s in S), "State row = State header tile"
assert S['OD'][5] == 1 and S['OD'][1] == 8, "OD has most SMTs"
assert sum(v[1] for v in S.values()) == q(con, "select count(distinct person_id) from dt_people_roster where category_code='SMT'")[0][0], \
    "column total = All-India tile"

print("\n== course_feedback")
F = {r[0]: r for r in q(con, "select feedback_id, state_id, batch_type, rating, has_completed, review_text from dt_course_feedback")}
for k in sorted(F): print(F[k])
assert F['F1'][4] is True and F['F2'][4] is False, "completed = attended the batch"
assert F['F3'][4] is True and F['F3'][1] == 'OD' and F['F3'][5] is None, "SMT -> completed, roster State; blank review -> NULL"
assert F['F4'][3] is None, "rating outside 1-5 ignored"
assert F['F5'][4] is True and F['F5'][1] == 'GA', "explicit completion flag; batch-less row: State given in the feedback row first"
assert F['F6'][1] == 'MP' and F['F6'][2] == 'ONE_DAY'
print("\n== State lists without batch records (KKK workbook)")
con2 = duckdb.connect(); mock.build(con2)
con2.execute("UPDATE ds.fact_smt_role SET is_slt_confirmed = TRUE WHERE person_id = 'P06'")
con2.execute("""INSERT INTO ds.fact_one_day_reported VALUES
  ('P40', 'OD', 'OD_PUR', 'Puri', DATE '2026-08-14', 'list'),
  ('P41', 'OD', NULL, 'Unknown', NULL, 'list'),
  ('P20', 'MP', 'MP_BHO', 'Bhopal', DATE '2026-12-01', 'list'),
  ('P42', 'XX', NULL, NULL, NULL, 'list')""")
harness.build_all(con2)
R = {(r[0], r[1]): r for r in q(con2, "select person_id, category_code, state_id, district_id, activity_date from dt_people_roster")}
assert ('P06', 'SLT') in R and R[('P06', 'SLT')][4] is None, "State-confirmed SLT counted (no date)"
assert R[('P40', 'ONE_DAY')][2:4] == ('OD', 'OD_PUR') and R[('P40', 'ONE_DAY')][4] == D(2026, 8, 14)
assert R[('P41', 'ONE_DAY')][3] == 'OD_NA', "reported participant without district -> District not available"
assert R[('P20', 'ONE_DAY')][2:4] == ('MP', 'MP_NA'), \
    "own State (MP One-Day list) wins over the batch's State (OD); the OD batch district is not in MP"
assert ('P42', 'ONE_DAY') not in R, "unknown State left out"
n = q(con2, "select count(*) from dt_people_roster where category_code = 'ONE_DAY'")[0][0]
assert n == 8, n   # 6 from batches + P40 + P41 (P20 already counted)
assert q(con2, "select count(*) from dt_people_roster where category_code='SLT' and person_id='P06'")[0][0] == 1
print("\n== Online (iGOT) courses combined with State records")
con3 = duckdb.connect(); mock.build(con3)
con3.execute("""INSERT INTO ds.fact_online_enrolment (user_id, course_code, course_name, full_name, designation,
                organisation, group_id, state_id, state_source, enrolled_date, status, completed_date, has_certificate, rating)
  VALUES
  ('P01', 'SMT', 'State Master Trainer course', 'Asha Rao', 'x', 'iGOT org', 'A', 'OD', 'KKK list', DATE '2026-05-01', 'Completed', DATE '2026-05-20', TRUE, 4.0),
  ('U90', 'SMT', 'State Master Trainer course', 'Online Smt', 'DS', 'Dept Health', 'B', 'OD', 'iGOT organisation', DATE '2026-06-01', 'Completed', DATE '2026-06-15', TRUE, 5.0),
  ('U91', 'SMT', 'State Master Trainer course', 'Still Learning', 'DS', 'Dept', 'B', 'OD', 'iGOT organisation', DATE '2026-06-01', 'In progress', NULL, FALSE, NULL),
  ('P20', 'ONE_DAY', 'One-Day Participants course', 'x', 'x', 'x', NULL, 'OD', 'KKK list', DATE '2026-08-01', 'Completed', DATE '2026-08-02', TRUE, NULL),
  ('U92', 'ONE_DAY', 'One-Day Participants course', 'Online Only', 'SO', 'Collectorate', NULL, 'MP', 'iGOT organisation', DATE '2026-10-01', 'Completed', DATE '2026-10-05', TRUE, NULL),
  ('U93', 'ONE_DAY', 'One-Day Participants course', 'No State', 'SO', 'Ministry', NULL, NULL, 'Not identified', DATE '2026-10-01', 'Completed', DATE '2026-10-05', TRUE, NULL),
  ('U94', 'MT_PROGRAMME', 'Master Trainers Training Programme', 'Nlt', 'x', 'x', NULL, NULL, 'Not identified', DATE '2026-03-01', 'Completed', DATE '2026-03-05', TRUE, NULL)""")
harness.build_all(con3)
R = {(r[0], r[1]): r for r in q(con3, """select person_id, category_code, state_id, in_state_list, in_igot,
                                         activity_date, full_name, group_id from dt_people_roster""")}
assert R[('P01', 'SMT')][3:5] == (True, True), "listed SMT who also completed online"
assert ('U90', 'SMT') in R and R[('U90', 'SMT')][3:5] == (False, True) and R[('U90', 'SMT')][5] == D(2026, 6, 15), \
    "online-only SMT counted, dated by completion"
assert R[('U90', 'SMT')][6] == 'Online Smt' and R[('U90', 'SMT')][7] == 'B', "iGOT profile used"
assert ('U91', 'SMT') not in R, "in progress does not count"
assert R[('P20', 'ONE_DAY')][3:5] == (False, True), 'batch attendance and course completion are both iGOT'
assert R[('U92', 'ONE_DAY')][2] == 'MP' and R[('U92', 'ONE_DAY')][3:5] == (False, True)
assert ('U93', 'ONE_DAY') not in R, "no State: not in State counts"
assert not any(k[0] == 'U94' for k in R), "Master Trainers Programme does not make an SMT or One-Day participant"
O = {(r[0], r[1]): r for r in q(con3, "select user_id, course_code, in_state_list from dt_online_enrolment")}
assert O[('P01', 'SMT')][2] is True and O[('U90', 'SMT')][2] is False
assert O[('P20', 'ONE_DAY')][2] is False and O[('U94', 'MT_PROGRAMME')][2] is None
src = dict(q(con3, """select case when in_state_list and in_igot then 'both' when in_state_list then 'offline'
                       else 'online' end, count(*) from dt_people_roster where category_code='SMT' group by 1"""))
assert src.get('online') == 1 and src.get('both') == 1, src
smt_before = q(con, "select count(*) from dt_people_roster where category_code='SMT'")[0][0]
smt_after = q(con3, "select count(*) from dt_people_roster where category_code='SMT'")[0][0]
assert smt_after == smt_before + 1, (smt_before, smt_after)
print("\n== person_all: iGOT-only officials and name-only trainers are shown by name")
con4 = duckdb.connect(); mock.build(con4)
con4.execute("INSERT INTO ds.fact_online_enrolment (user_id, course_code, full_name, designation, organisation, state_id, status) VALUES ('U77', 'ONE_DAY', 'Igot Only', 'SO', 'Collectorate', 'OD', 'In progress')")
con4.execute("INSERT INTO ds.fact_batch_participant (batch_id, person_id, is_attended) VALUES ('D01', 'U77', TRUE)")
con4.execute("INSERT INTO ds.fact_batch_trainer (batch_id, person_id, trainer_role, trainer_name) VALUES ('D01', 'TRN-x', 'CO', 'Named Trainer')")
harness.build_all(con4)
PA = dict(q(con4, "select person_id, full_name from dt_person_all"))
assert PA['U77'] == 'Igot Only' and PA['TRN-x'] == 'Named Trainer' and PA['P01'] == 'Asha Rao'
R4 = {(r[0], r[1]): r for r in q(con4, "select person_id, category_code, full_name, in_state_list, in_igot from dt_people_roster")}
assert R4[('U77', 'ONE_DAY')][2:] == ('Igot Only', False, True), R4[('U77', 'ONE_DAY')]
co = q(con4, "select co_trainer_names from dt_batch_register where batch_id = 'D01'")[0][0]
assert 'Named Trainer' in co, co
T4 = {r[0]: r for r in q(con4, "select person_id, trainer_type, trainer_name from dt_batch_trainer where batch_id = 'D01'")}
assert T4['TRN-x'][1:] == ('SMT', 'Named Trainer')
print("\nALL ENHANCEMENT ASSERTIONS PASSED")

print("\n== Own State wins over the batch's State (official from one State in a batch run mostly for another)")
con5 = duckdb.connect(); mock.build(con5)
bid = q(con5, "select batch_id from ds.fact_batch where batch_type='ONE_DAY' and state_id='MP' order by batch_id limit 1")[0][0]
con5.execute(f"INSERT INTO ds.fact_batch_participant (batch_id, person_id, is_attended, attendance_date) VALUES ('{bid}', 'TRP1', TRUE, DATE '2026-09-01'), ('{bid}', 'NOST', TRUE, DATE '2026-09-01')")
con5.execute("""INSERT INTO ds.fact_online_enrolment (user_id, course_code, full_name, state_id, state_source, status, completed_date)
  VALUES ('TRP1', 'ONE_DAY', 'Tripura Official', 'OD', 'iGOT organisation', 'Completed', DATE '2026-11-20'),
         ('NOST', 'ONE_DAY', 'No State', NULL, 'Not identified', 'In progress', NULL)""")
harness.build_all(con5)
R = {r[0]: r for r in q(con5, "select person_id, state_id, district_id from dt_people_roster where category_code='ONE_DAY' and person_id in ('TRP1','NOST')")}
assert R['TRP1'][1:] == ('OD', 'OD_NA'), R['TRP1']
assert R['NOST'][1] == 'MP', "no own State: batch State used"
print("own State: ok")

print("\n== State Dashboard batch tables: batches its officials attended elsewhere")
L = {(r[0], r[1]): r for r in q(con5, "select batch_id, state_id, is_batch_state, people_from_state from dt_batch_state_link")}
assert L[(bid, 'OD')][2:] == (False, 1), L[(bid, 'OD')]
assert L[(bid, 'MP')][2] is True
n_mp_batches = q(con5, "select count(distinct batch_id) from ds.fact_batch where state_id = 'MP'")[0][0]
assert q(con5, "select count(distinct batch_id) from dt_batch_state_link where state_id = 'MP'")[0][0] >= n_mp_batches
# participant list for OD: own State, else batch State
P = q(con5, f"""select bp.person_id from ds.fact_batch_participant bp join ds.fact_batch b on b.batch_id = bp.batch_id
               left join dt_person_state ps on ps.person_id = bp.person_id
               where b.batch_id = '{bid}' and coalesce(ps.state_id, b.state_id) = 'OD'""")
assert [p[0] for p in P] == ['TRP1'], P
print("batch tables by State: ok")
