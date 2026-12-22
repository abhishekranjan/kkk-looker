"""Run the shipped derived-table SQL (BigQuery dialect) on DuckDB mock data."""
import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[1])
import re, glob, os, lkml, sqlglot, duckdb
from liquid import Environment
import mock_data as mock

PROJECT = ROOT
ENV = Environment()

def load_views():
    views = {}
    for f in glob.glob(f'{PROJECT}/views/*.view.lkml'):
        parsed = lkml.load(open(f).read())
        for v in parsed.get('views', []):
            views[v['name']] = v
    return views

def manifest_constants(overrides=None):
    m = lkml.load(open(f'{PROJECT}/manifest.lkml').read())
    consts = {c['name']: c['value'] for c in m['constants']}
    consts['bq_dataset'] = 'ds'
    consts['as_on_date'] = "DATE '2026-11-17'"
    if overrides:
        consts.update(overrides)
    return consts

def prepare(sql, consts, liquid_ctx):
    sql = re.sub(r"\{%\s*condition\s+[\w.]+\s*%\}.*?\{%\s*endcondition\s*%\}", "1=1", sql, flags=re.S)
    sql = re.sub(r"@\{(\w+)\}", lambda m: consts[m.group(1)], sql)   # Looker: constants first, then Liquid
    sql = ENV.parse(sql).render(liquid_ctx)
    sql = re.sub(r"\$\{(\w+)\.SQL_TABLE_NAME\}", lambda m: f"dt_{m.group(1)}", sql)
    assert '${' not in sql, sql[:200]
    return sql

def to_duck(sql):
    out = sqlglot.transpile(sql, read='bigquery', write='duckdb', pretty=False)
    assert len(out) == 1
    return out[0]

ORDER = ['person_all', 'person_state', 'access_scope', 'viewer', 'dim_district', 'dim_group', 'dim_person', 'fact_batch_participant',
         'fact_state_snapshot', 'people_roster', 'department_rank', 'monthly_activity', 'batch_register',
         'state_batch_pipeline', 'target_tracking', 'batch_trainer', 'smt_activity', 'state_summary',
         'course_feedback', 'online_enrolment', 'district_region', 'state_district_map', 'batch_state_link']

def build_all(con, email='cbc.admin@gov.in', overrides=None, target_month='current', verbose=False, igot_user_id=''):
    views = load_views()
    consts = manifest_constants(overrides)
    ctx = {'_user_attributes': {'email': email, 'user_id': igot_user_id}, 'target_month': {'_parameter_value': target_month}}
    for name in ORDER:
        sql = views[name]['derived_table']['sql']
        bq = prepare(sql, consts, ctx)
        duck = to_duck(bq)
        try:
            con.execute(f"CREATE OR REPLACE TABLE dt_{name} AS {duck}")
        except Exception as e:
            print(f"\n==== FAILED: {name}\n{e}\n---- duckdb sql:\n{duck[:3000]}")
            raise
        if verbose:
            print(f"built dt_{name}: {con.execute(f'select count(*) from dt_{name}').fetchone()[0]} rows")
    return views

if __name__ == '__main__':
    con = duckdb.connect()
    mock.build(con)
    build_all(con, verbose=True)
