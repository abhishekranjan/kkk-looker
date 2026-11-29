import duckdb, mock_data as mock, harness, datetime as dt
D = dt.date
def q(con, sql): return con.execute(sql).fetchall()
con = duckdb.connect(); mock.build(con); harness.build_all(con)

print("== batch_register")
B = {}
for r in q(con, "select batch_id, batch_type, state_id, district_id, district_name, status, enrolled, attended, main_department, trainer_names, co_trainer_names, end_date from dt_batch_register order by batch_id"):
    print(r); B[r[0]] = r
assert 'D08' not in B, "cancelled batch excluded"
assert B['D06'][5] == 'Ongoing' and B['B_SMT_MP_1'][5] == 'Ongoing', "start<=today<=end -> Ongoing"
assert B['D07'][5] == 'Future' and B['B_SMT_PB_1'][5] == 'Future'
assert B['D05'][5] == 'Completed' and B['D05'][11] == D(2026,11,10), "missing end date -> start date"
assert B['D03'][3] == 'OD_NA' and B['D04'][3] == 'OD_NA', "no/other-State district -> NA"
assert B['D02'][6] == 2 and B['D02'][7] == 1, "enrolled 2, attended 1"
assert B['D05'][6] == 1, "duplicate participant rows collapse"
assert B['D02'][9] == 'Asha Rao' and B['D02'][10] == 'Asha Rao, Chitra Sen', "lead & co trainers"
assert B['D03'][8] == 'Health, Medical Education and FW Department', "main department by enrolment"

print("\n== state_batch_pipeline")
for r in q(con, "select state_id, batch_type, ongoing_batches, future_batches, enrolled_ongoing_future, attended_ongoing, next_batch_start, last_batch_end, trainer_names, co_trainer_names, pipeline_flag from dt_state_batch_pipeline order by 1,2"):
    print(r)
P = {(r[0], r[1]): r for r in q(con, "select state_id, batch_type, ongoing_batches, future_batches, enrolled_ongoing_future, attended_ongoing, next_batch_start, last_batch_end, trainer_names, pipeline_flag from dt_state_batch_pipeline")}
assert len(P) == 10, "every State x both batch types"
assert P[('OD','ONE_DAY')][9] == 'Both' and P[('OD','ONE_DAY')][6] == D(2026,11,25) and P[('OD','ONE_DAY')][7] == D(2026,11,10)
assert P[('MP','SMT')][9] == 'Ongoing only' and P[('PB','SMT')][9] == 'Future only'
assert P[('GA','SMT')][9] == 'No batch planned' and P[('GA','SMT')][7] is None
assert P[('OD','ONE_DAY')][4] == 3 and P[('OD','ONE_DAY')][5] == 1, "enrolled ongoing+future = D06(1)+D07(2); attended ongoing = 1"
assert P[('OD','ONE_DAY')][8] == 'Bimal Das'

print("\n== monthly_activity")
for r in q(con, "select state_id, month_start, smt_trained, slt_eligible, one_day_trained, smt_cumulative, slt_cumulative, one_day_cumulative from dt_monthly_activity order by 1,2"):
    print(r)
od = q(con, "select month_start, smt_cumulative, one_day_cumulative from dt_monthly_activity where state_id='OD' order by 1")
assert [m for m,_,_ in od] == [D(2026,8,1), D(2026,9,1), D(2026,10,1), D(2026,11,1)], "Aug..Nov with no gaps"
assert od[-1][1] == 8 and od[-1][2] == 5, "last cumulative = header tile (OD: 8 SMT, 5 one-day)"
pb = q(con, "select month_start, smt_trained from dt_monthly_activity where state_id='PB' order by 1")
assert pb[0][0] == D(2026,7,1) and len(pb) == 5, "PB starts in its own first month, runs to current month"
# scope = All India: sum of state cumulative per month == running total of the monthly sums
allm = q(con, "select month_start, sum(smt_trained), sum(smt_cumulative) from dt_monthly_activity group by 1 order by 1")
run = 0
for m, mon, cum in allm:
    run += mon; assert run == cum, (m, run, cum)
assert allm[-1][2] == 11, "national cumulative last month = 11 SMTs"

print("\n== department_rank")
for r in q(con, "select * from dt_department_rank order by dept_rank"): print(r)
assert q(con, "select department_label from dt_department_rank where dept_rank=1")[0][0] == 'Revenue Department'

print("\n== target_tracking per month")
for tm, expect_od in [('current', 'In progress'), ('m2026_11', 'In progress'), ('m2026_12', 'Upcoming')]:
    c = duckdb.connect(); mock.build(c); harness.build_all(c, target_month=tm)
    rows = q(c, "select state_id, month_start, smt_target, smt_actual, target_status, smt_required, frontline_target from dt_target_tracking order by 1")
    print(tm, rows)
    T = {r[0]: r for r in rows}
    assert T['OD'][4] == expect_od, (tm, T['OD'])
    assert T['GA'][4] == 'No target'
    assert T['PB'][4] in ('Achieved', 'Upcoming')
# concluded month: move "today" to 2026-12-15 and look at NOV
c = duckdb.connect(); mock.build(c)
harness.build_all(c, overrides={'as_on_date': "DATE '2026-12-15'"}, target_month='m2026_11')
T = {r[0]: r for r in q(c, "select state_id, smt_target, smt_actual, target_status from dt_target_tracking")}
print("NOV seen from 15-Dec:", T)
assert T['OD'][3] == 'Not achieved' and T['OD'][2] == 8, "concluded month missed -> red; actual counted to month end"
assert T['MP'][3] == 'Achieved' and T['PB'][3] == 'Achieved'
print("ALL BATCH / TREND / TARGET ASSERTIONS PASSED")

print("\n== explore simulation: district table (geo) for Odisha")
rows = q(con, """
  select d.district_name,
         count(distinct case when r.category_code='SMT' then r.person_id end) smt,
         count(distinct case when r.category_code='SLT' then r.person_id end) slt,
         count(distinct case when r.category_code='ONE_DAY' then r.person_id end) od
  from ds.dim_state s
  left join dt_dim_district d on d.state_id = s.state_id
  left join dt_people_roster r on r.district_id = d.district_id
  where s.state_name = 'Odisha' and s.state_id in (select state_id from dt_access_scope)
  group by 1 order by 1""")
for r in rows: print("  ", r)
tot = [sum(r[i] for r in rows) for i in (1,2,3)]
tile = q(con, """select count(distinct case when category_code='SMT' then person_id end),
                        count(distinct case when category_code='SLT' then person_id end),
                        count(distinct case when category_code='ONE_DAY' then person_id end)
                 from dt_people_roster where state_id='OD'""")[0]
print("   State Total", tot, "header tiles", tile)
assert tuple(tot) == tuple(tile) and any(r[0] == 'District not available' for r in rows) and any(r[1:] == (0,0,0) for r in rows)

print("== explore simulation: group table (groups) for Odisha")
rows = q(con, """
  select g.group_name, count(distinct case when r.category_code='SMT' then r.person_id end) smt,
         count(distinct case when r.category_code='ONE_DAY' then r.person_id end) od
  from ds.dim_state s cross join dt_dim_group g
  left join dt_people_roster r on r.state_id = s.state_id and r.group_id = g.group_id
  where s.state_name = 'Odisha' group by g.group_name, g.group_sort_order order by g.group_sort_order""")
for r in rows: print("  ", r)
assert len(rows) == 6 and sum(r[1] for r in rows) == tile[0] and sum(r[2] for r in rows) == tile[2]

print("== explore simulation: state table (geo), all India")
rows = q(con, """
  select s.state_name, count(distinct case when r.category_code='SMT' then r.person_id end) smt
  from ds.dim_state s left join dt_dim_district d on d.state_id=s.state_id
  left join dt_people_roster r on r.district_id=d.district_id group by 1 order by 1""")
print("  ", rows); assert len(rows) == 5 and sum(r[1] for r in rows) == 11
print("ALL RECONCILIATION CHECKS PASSED")
