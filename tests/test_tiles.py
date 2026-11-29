"""Mini Looker query composer: builds SQL from the model's explores + LookML field SQL, runs on DuckDB."""
import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[1])
import re, sys, glob, lkml, sqlglot, duckdb
import mock_data as mock, harness
from liquid import Environment
ROOT = harness.PROJECT; env = Environment()
model = lkml.load(open(f'{ROOT}/karmayogi_kartavya_karyakram.model.lkml').read())
EXPL = {e['name']: e for e in model['explores']}
VIEWS, FIELDS = {}, {}
for f in glob.glob(f'{ROOT}/views/*.view.lkml') + glob.glob(f'{ROOT}/views/ui/*.view.lkml'):
    for v in lkml.load(open(f).read()).get('views', []):
        vn = v['name'].lstrip('+'); VIEWS.setdefault(vn, v)
        for key in ('dimensions', 'measures', 'parameters', 'filters'):
            for fl in v.get(key, []): FIELDS[(vn, fl['name'])] = (key, fl)
        for g in v.get('dimension_groups', []):
            for tf in g['timeframes']:
                sql = g['sql'] if tf in ('raw', 'date') else (f"DATE_TRUNC({g['sql']}, MONTH)" if tf == 'month' else g['sql'])
                FIELDS[(vn, f"{g['name']}_{tf}")] = ('dimensions', dict(name=f"{g['name']}_{tf}", sql=sql))
AGG = {'sum': 'SUM({})', 'count_distinct': 'COUNT(DISTINCT {})', 'max': 'MAX({})', 'min': 'MIN({})', 'count': 'COUNT(*)'}
consts = harness.manifest_constants()

def table_of(vn):
    v = VIEWS[vn]
    return f"dt_{vn}" if 'derived_table' in v else v['sql_table_name'].replace('@{bq_dataset}', 'ds').replace('`', '')

def fsql(vn, name, ctx, as_measure_ref=True):
    kind, fl = FIELDS[(vn, name)]
    sql = env.parse(re.sub(r"@\{(\w+)\}", lambda m: consts[m.group(1)], fl['sql'])).render(ctx)
    def rep(m):
        r = m.group(1)
        if r == 'TABLE': return vn
        if r.endswith('.SQL_TABLE_NAME'): return 'dt_' + r.split('.')[0]
        a, b = r.split('.') if '.' in r else (vn, r)
        return '(' + fsql(a, b, ctx) + ')'
    body = re.sub(r"\$\{([\w.]+)\}", rep, sql)
    if kind == 'measures' and fl.get('type') in AGG and as_measure_ref:
        filt = [d for grp in fl.get('filters__all', []) for d in grp]
        if filt:
            conds = []
            for fdict in filt:
                for k, val in fdict.items():
                    conds.append(f"({fsql(vn, k, ctx)}) = '{val}'" if val not in ('yes', 'no') else (f"({fsql(vn, k, ctx)})" if val == 'yes' else f"NOT ({fsql(vn, k, ctx)})"))
            body = f"CASE WHEN {' AND '.join(conds)} THEN {body} END"
        return AGG[fl['type']].format(body)
    return body

def run(con, explore, dims, measures, params=None, where=None, order=None):
    e = EXPL[explore]; base = e.get('view_name', e['name']); ctx = {'_user_attributes': {'email': 'cbc.admin@gov.in'}}
    for p, val in (params or {}).items(): ctx[p] = {'_parameter_value': val}
    sel = [f"{fsql(*d.split('.'), ctx)} AS \"{d}\"" for d in dims] + [f"{fsql(*m.split('.'), ctx)} AS \"{m}\"" for m in measures]
    frm = f"{table_of(base)} AS {base}"
    for j in e.get('joins', []):
        t = {'left_outer': 'LEFT JOIN', 'inner': 'JOIN', 'cross': 'CROSS JOIN'}[j.get('type', 'left_outer')]
        on = '' if j.get('type') == 'cross' else ' ON ' + re.sub(r"\$\{([\w.]+)\}", lambda m: '(' + fsql(*m.group(1).split('.'), ctx) + ')', j['sql_on'])
        frm += f" {t} {table_of(j['name'])} AS {j['name']}{on}"
    w = ["(" + re.sub(r"\$\{([\w.]+)\}", lambda m: '(' + fsql(*m.group(1).split('.'), ctx) + ')', e['sql_always_where']) + ")"]
    for k, val in (where or {}).items(): w.append(f"({fsql(*k.split('.'), ctx)}) = '{val}'")
    q = f"SELECT {', '.join(sel)} FROM {frm} WHERE {' AND '.join(w)}"
    if dims: q += " GROUP BY " + ', '.join(str(i + 1) for i in range(len(dims)))
    if order: q += f" ORDER BY {order}"
    duck = sqlglot.transpile(q, read='bigquery', write='duckdb')[0]
    return con.execute(duck).fetchall()

con = duckdb.connect(); mock.build(con); harness.build_all(con)

print("== Central India map: colour code by switch position (1 red, 2 yellow, 3 green, NULL grey)")
expect = {'overall': {'Odisha': 2, 'Punjab': 3, 'Madhya Pradesh': 1, 'Tripura': 1, 'Goa': 1},
          'smt': {'Odisha': 2, 'Punjab': 2, 'Madhya Pradesh': None, 'Tripura': None, 'Goa': None},
          'one_day': {'Odisha': None, 'Punjab': 3, 'Madhya Pradesh': None, 'Tripura': None, 'Goa': None},
          'slt': {'Odisha': 2, 'Punjab': None, 'Madhya Pradesh': None, 'Tripura': None, 'Goa': None}}
for mode, exp in expect.items():
    rows = dict((r[0], r[1]) for r in run(con, 'geo', ['dim_state.state_map_name'], ['fact_state_snapshot.state_map_value'],
                                          params={'state_map_metric': mode}))
    print(f"  {mode:8s}", rows); assert rows == exp, (mode, rows, exp)

print("== State Dashboard district map (Odisha): zero -> NULL (grey); switch picks the count")
for mode, exp in [('smt', {'Balasore (Odisha)': None, 'Khordha (Odisha)': 3, 'District not available (Odisha)': 3}),
                  ('one_day', {'Balasore (Odisha)': None, 'Puri (Odisha)': None, 'Cuttack (Odisha)': 1})]:
    rows = dict(run(con, 'geo', ['dim_district.district_map_key'], ['people_roster.district_map_value'],
                    params={'district_map_metric': mode}, where={'dim_state.state_name': 'Odisha'}))
    print(f"  {mode:8s}", rows); assert all(rows[k] == v for k, v in exp.items())

print("== Header tiles (central): national counts + contributing States/UTs + States covered")
r = run(con, 'geo', [], ['people_roster.smt_count', 'people_roster.states_with_smt', 'people_roster.slt_count',
                         'people_roster.one_day_count', 'people_roster.states_with_one_day',
                         'fact_state_snapshot.states_smt_completed', 'fact_state_snapshot.states_one_day_completed', 'dim_state.state_count'])[0]
print("  ", r); assert r == (11, 3, 2, 6, 2, 2, 1, 5)

print("== Department chart: top-10 buckets, 'Others', 'Department not available' last")
con.execute("CREATE OR REPLACE TABLE dt_department_rank AS SELECT 'Dept ' || i AS department_label, i AS dept_rank FROM range(1, 13) t(i)")
con.execute("CREATE OR REPLACE TABLE dt_people_roster AS SELECT * REPLACE (CASE WHEN person_id='P20' THEN 'Dept 12' WHEN person_id='P21' THEN 'Dept 2' ELSE department_label END AS department_label) FROM dt_people_roster")
rows = run(con, 'participants', ['department_rank.department_bucket', 'department_rank.department_bucket_sort'],
           ['people_roster.one_day_by_department'], order='2')
print("  ", rows)
assert [x[0] for x in rows] == ['Dept 2', 'Others', 'Department not available'] or rows[-1][0] == 'Department not available'
assert rows == [('Dept 2', 2, 1), ('Others', 11, 5), ('Department not available', 12, 0)]

con = duckdb.connect(); mock.build(con); harness.build_all(con)
print("== Trend (Odisha): Monthly vs Cumulative measures; last cumulative = header tile")
for mode in ('monthly', 'cumulative'):
    rows = run(con, 'activity_trend', ['monthly_activity.month_month'],
               ['monthly_activity.smt_trend', 'monthly_activity.slt_trend', 'monthly_activity.one_day_trend'],
               params={'trend_mode': mode}, where={'dim_state.state_name': 'Odisha'}, order='1')
    print(f"  {mode:10s}", [(str(m)[:7], a, b, c) for m, a, b, c in rows])
assert rows[-1][1:] == (8, 2, 5)

print("== Target cards (current month = Nov 2026): totals, achievement, status counts")
r = run(con, 'targets', [], ['target_tracking.target_total', 'target_tracking.actual_total', 'target_tracking.achievement_pct',
                             'target_tracking.states_achieved', 'target_tracking.states_in_progress', 'target_tracking.selected_month'],
        params={'target_month': 'current'})[0]
print("  ", r); assert r[0] == 12 and r[1] == 11 and r[3] == 2 and r[4] == 1 and r[5] == 'Nov 2026'

print("== Access: a State Nodal Officer only sees Odisha")
def run_as(email):
    c = duckdb.connect(); mock.build(c); harness.build_all(c, email=email); return c
c = run_as('sno.od@gov.in')
rows = run(c, 'geo', ['dim_state.state_name'], ['people_roster.smt_count'])
print("  ", rows); assert rows == [('Odisha', 8)]
print("ALL TILE SIMULATIONS PASSED")
