import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[1])
import re, glob, lkml, sqlglot, itertools
from liquid import Environment
env = Environment()
consts = {c['name']: c['value'] for c in lkml.load(open(f'{ROOT}/manifest.lkml').read())['constants']}
model = lkml.load(open(f'{ROOT}/karmayogi_kartavya_karyakram.model.lkml').read())

FIELDS = {}
for f in glob.glob(f'{ROOT}/views/*.view.lkml') + glob.glob(f'{ROOT}/views/ui/*.view.lkml'):
    for v in lkml.load(open(f).read()).get('views', []):
        vn = v['name'].lstrip('+')
        for key, kind in [('dimensions', 'dim'), ('measures', 'measure'), ('dimension_groups', 'dim')]:
            for fld in v.get(key, []):
                FIELDS[(vn, fld['name'])] = (kind, fld)

AGG = {'sum': 'SUM({})', 'count_distinct': 'COUNT(DISTINCT {})', 'max': 'MAX({})', 'min': 'MIN({})',
       'average': 'AVG({})', 'count': 'COUNT(*)'}
def expand(vn, sql, depth=0, ctx=None):
    """Replace ${...} refs with realistic SQL so the whole expression can be parsed.
    Liquid inside a referenced field is rendered with the same context."""
    def rep(m):
        r = m.group(1)
        if r == 'TABLE': return vn
        if r.endswith('.SQL_TABLE_NAME'): return 'some_table'
        a, b = r.split('.') if '.' in r else (vn, r)
        kind, fld = FIELDS.get((a, b), ('dim', {'sql': f'{a}.{b}'}))
        raw = fld.get('sql', f'{a}.{b}')
        if ctx is not None and '{%' in raw:
            raw = env.parse(prep(raw)).render(ctx)
        inner = expand(a, raw, depth + 1, ctx) if depth < 6 else f'{a}.{b}'
        if kind == 'measure' and fld.get('type') in AGG:
            return '(' + AGG[fld['type']].format(inner) + ')'
        return '(' + inner + ')'
    return re.sub(r"\$\{([\w.]+)\}", rep, sql)

PARAM_VALUES = {'district_map_metric': ['smt', 'slt', 'one_day'], 'trend_mode': ['monthly', 'cumulative'],
                'trend_metric': ['smt', 'one_day'], 'state_map_metric': ['overall', 'smt', 'one_day', 'slt'],
                'target_month': ['current', 'm2026_11', 'm2027_03']}
def contexts(text):
    used = [p for p in PARAM_VALUES if p in text]
    for combo in itertools.product(*[PARAM_VALUES[p] for p in used]) if used else [()]:
        ctx = {'_user_attributes': {'email': 'a@b.in'}}
        for p, val in zip(used, combo):
            ctx[p] = {'_parameter_value': val}
        yield ctx

def prep(t):
    t = re.sub(r"@\{(\w+)\}", lambda m: consts[m.group(1)], t)
    return re.sub(r"\{%\s*condition\s+[\w.]+\s*%\}(.*?)\{%\s*endcondition\s*%\}", "TRUE", t, flags=re.S)

checked = bad = 0
for (vn, name), (kind, fld) in sorted(FIELDS.items()):
    if 'sql' not in fld: continue
    for ctx in contexts(fld['sql']):
        body = expand(vn, env.parse(prep(fld['sql'])).render(ctx), ctx=ctx)
        typ = fld.get('type', 'string')
        if kind == 'measure' and typ in AGG:
            q = f"SELECT {AGG[typ].format(body)} FROM t AS {vn}"
        else:
            q = f"SELECT {body} AS x FROM t AS {vn}"
        try:
            sqlglot.parse_one(q, read='bigquery'); checked += 1
        except Exception as e:
            bad += 1; print(f"SQL ERROR {vn}.{name} {ctx}: {str(e)[:300]}\n   {q[:400]}")

# explore-level SQL
for e in model['explores']:
    if 'sql_always_where' in e:
        q = "SELECT 1 FROM t WHERE " + expand('dim_state', e['sql_always_where'].replace('${dim_state.is_accessible}', '(dim_state.state_id IN (SELECT state_id FROM x))'))
        sqlglot.parse_one(q, read='bigquery'); checked += 1
    for j in e.get('joins', []):
        if 'sql_on' in j:
            q = "SELECT 1 FROM a JOIN b ON " + re.sub(r"\$\{([\w.]+)\}", r"\1", j['sql_on'])
            sqlglot.parse_one(q, read='bigquery'); checked += 1
dg = model['datagroups'][0]['sql_trigger']
sqlglot.parse_one(prep(dg), read='bigquery'); checked += 1
print(f"{checked} SQL expressions parsed as BigQuery, {bad} errors")
