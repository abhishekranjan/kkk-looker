"""Static validator for the LookML project: parses everything and cross-checks references."""
import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[1])
import re, glob, os, sys, yaml, lkml
from urllib.parse import unquote_plus
MODEL = 'karmayogi_kartavya_karyakram'
errors, warnings = [], []
def err(m): errors.append(m)
def warn(m): warnings.append(m)

# ---------------------------------------------------------------- parse
manifest = lkml.load(open(f'{ROOT}/manifest.lkml').read())
CONSTS = {c['name']: c['value'] for c in manifest['constants']}
model = lkml.load(open(f'{ROOT}/{MODEL}.model.lkml').read())
MAP_LAYERS = {m['name'] for m in model.get('map_layers', [])}
NVF = {n['name'] for n in model.get('named_value_formats', [])}
BUILTIN_VF = {'decimal_0', 'decimal_1', 'decimal_2', 'percent_0', 'percent_1', 'percent_2', 'usd', 'id'}

VIEWS = {}       # name -> dict(fields={name: (kind, obj)}, derived=bool, sets={})
def add_view(v, refinement=False):
    name = v['name'].lstrip('+')
    if refinement and name not in VIEWS:
        err(f"refinement of unknown view {name}")
        return
    if not refinement:
        if name in VIEWS: err(f"duplicate view {name}")
        VIEWS[name] = dict(fields={}, derived='derived_table' in v, sets={}, raw=[])
    V = VIEWS[name]
    V['raw'].append(v)
    for kind, key in [('dimension', 'dimensions'), ('measure', 'measures'), ('filter', 'filters'),
                      ('parameter', 'parameters')]:
        for f in v.get(key, []):
            if f['name'] in V['fields']: err(f"duplicate field {name}.{f['name']}")
            V['fields'][f['name']] = (kind, f)
    for g in v.get('dimension_groups', []):
        for tf in g.get('timeframes', []):
            fn = f"{g['name']}_{tf}"
            if fn in V['fields']: err(f"duplicate field {name}.{fn}")
            V['fields'][fn] = ('dimension', dict(g, _group=True))
        if g['name'] in V['fields']: err(f"dimension_group name clashes with field {name}.{g['name']}")
    for s in v.get('sets', []):
        V['sets'][s['name']] = s['fields']

files = sorted(glob.glob(f'{ROOT}/views/*.view.lkml')) + sorted(glob.glob(f'{ROOT}/views/ui/*.view.lkml'))
parsed = {}
for f in files:
    try:
        parsed[f] = lkml.load(open(f).read())
    except Exception as e:
        err(f"PARSE {f}: {e}")
for f in files:   # bases first, then refinements
    for v in parsed.get(f, {}).get('views', []):
        if not v['name'].startswith('+'): add_view(v)
for f in files:
    for v in parsed.get(f, {}).get('views', []):
        if v['name'].startswith('+'): add_view(v, refinement=True)

ALIASES = {}     # join alias (join: x { from: y }) -> view name
def has_field(view, field):
    view = ALIASES.get(view, view)
    return view in VIEWS and field in VIEWS[view]['fields']

# ---------------------------------------------------------------- reference extraction
REF = re.compile(r"\$\{([\w.]+)\}")
LIQ_FIELD = re.compile(r"\b(\w+)\.(\w+)\._(?:value|rendered_value|linked_value|filterable_value|parameter_value|is_selected|in_query|is_filtered)\b")
LIQ_FILTERS = re.compile(r"_filters\[['\"](\w+)\.(\w+)['\"]\]")
LIQ_COND = re.compile(r"\{%\s*condition\s+([\w.]+)\s*%\}")
LIQ_PARAM_SELF = re.compile(r"\b(\w+)\._parameter_value\b")
CONST = re.compile(r"@\{(\w+)\}")

def text_of(obj):
    out = []
    def walk(o):
        if isinstance(o, dict):
            for k, v in o.items(): walk(v)
        elif isinstance(o, list):
            for x in o: walk(x)
        elif isinstance(o, str):
            out.append(o)
    walk(obj); return '\n'.join(out)

def field_deps(view, fobj):
    """Return set of (view, field) referenced by a field (SQL and Liquid), plus checks."""
    deps = set()
    t = text_of({k: v for k, v in fobj.items() if k not in ('name',)})
    for r in REF.findall(t):
        if r == 'TABLE': continue
        if '.' in r:
            a, b = r.split('.', 1)
            if b == 'SQL_TABLE_NAME':
                if a not in VIEWS: err(f"{view}.{fobj['name']}: unknown view in ${{{r}}}")
                elif not VIEWS[a]['derived']: err(f"{view}.{fobj['name']}: {a} is not a derived table")
                continue
            deps.add((a, b))
        else:
            deps.add((view, r))
    for a, b in LIQ_FIELD.findall(t):
        if a in VIEWS: deps.add((a, b, 'liquid'))
    for a, b in LIQ_FILTERS.findall(t): deps.add((a, b, 'liquid'))
    for c in LIQ_COND.findall(t):
        if '.' in c: deps.add(tuple(c.split('.')) + ('liquid',))
        else: deps.add((view, c, 'liquid'))
    for p in re.findall(r"\{%\s*parameter\s+(\w+)\s*%\}", t): deps.add((view, p, 'liquid'))
    return deps

# ---------------------------------------------------------------- per-view checks
FIELD_DEPS = {}
FILTER_CHECKS = []
for vname, V in VIEWS.items():
    raw_text = text_of(V['raw'])
    # derived table SQL references
    for v in V['raw']:
        if 'derived_table' in v:
            sql = v['derived_table'].get('sql', '')
            for r in REF.findall(sql):
                if r.endswith('.SQL_TABLE_NAME'):
                    if r.split('.')[0] not in VIEWS: err(f"{vname}: derived table references unknown {r}")
                elif r != 'TABLE': err(f"{vname}: derived table SQL references field ${{{r}}} (not allowed)")
            for c in LIQ_COND.findall(sql):
                a, b = c.split('.') if '.' in c else (vname, c)
                if not has_field(a, b): err(f"{vname}: templated filter references unknown {a}.{b}")
            for p in LIQ_PARAM_SELF.findall(sql):
                if p != vname and not has_field(vname, p): err(f"{vname}: derived SQL uses unknown parameter {p}")
    for fname, (kind, f) in V['fields'].items():
        deps = field_deps(vname, f)
        FIELD_DEPS[(vname, fname)] = deps
        for d in deps:
            a, b = d[0], d[1]
            if not has_field(a, b):
                err(f"{vname}.{fname}: reference to unknown field {a}.{b}{' (liquid)' if len(d) == 3 else ''}")
        if 'order_by_field' in f and not has_field(vname, f['order_by_field']):
            err(f"{vname}.{fname}: order_by_field {f['order_by_field']} not found")
        for grp in f.get('filters__all', []):
            for flt in grp:
                for k in flt:
                    if not has_field(vname, k): err(f"{vname}.{fname}: measure filter on unknown {k}")
                    else:
                        kk, fo = VIEWS[vname]['fields'][k]
                        if kk == 'dimension' and fo.get('type') == 'yesno' and flt[k] not in ('yes', 'no'):
                            err(f"{vname}.{fname}: yesno filter {k} must be yes/no")
                FILTER_CHECKS.append((vname, fname))
        for dfld in f.get('drill_fields', []):
            if dfld.endswith('*'):
                if dfld[:-1] not in V['sets']: err(f"{vname}.{fname}: unknown set {dfld}")
            elif not has_field(*(dfld.split('.') if '.' in dfld else (vname, dfld))):
                err(f"{vname}.{fname}: unknown drill field {dfld}")
        if 'map_layer_name' in f and f['map_layer_name'] not in MAP_LAYERS:
            err(f"{vname}.{fname}: unknown map layer {f['map_layer_name']}")
        if 'value_format_name' in f and f['value_format_name'] not in NVF | BUILTIN_VF:
            err(f"{vname}.{fname}: unknown value_format_name {f['value_format_name']}")
        if 'list_field' in f and not has_field(vname, f['list_field']): err(f"{vname}.{fname}: unknown list_field")
    for sname, sfields in V['sets'].items():
        for sf in sfields:
            a, b = sf.split('.') if '.' in sf else (vname, sf)
            if not has_field(a, b): err(f"{vname}: set {sname} has unknown field {sf}")

# ---------------------------------------------------------------- explores
EXPLORES = {}
for e in model.get('explores', []):
    base = e.get('view_name', e.get('from', e['name']))
    if base not in VIEWS: err(f"explore {e['name']}: unknown base view {base}")
    views = {base}
    for j in e.get('joins', []):
        jv = j.get('from', j['name'])
        if jv not in VIEWS: err(f"explore {e['name']}: unknown join view {jv}")
        if jv != j['name']:
            if ALIASES.get(j['name'], jv) != jv: err(f"join alias {j['name']} points at two views")
            ALIASES[j['name']] = jv
        views.add(j['name'])
        if j.get('type') == 'cross':
            if 'sql_on' in j: err(f"explore {e['name']}: cross join {j['name']} must not have sql_on")
        elif 'sql_on' not in j and 'foreign_key' not in j:
            err(f"explore {e['name']}: join {j['name']} has no sql_on")
        if 'relationship' not in j: err(f"explore {e['name']}: join {j['name']} has no relationship")
    EXPLORES[e['name']] = views
    for key in ('sql_always_where',):
        for r in REF.findall(e.get(key, '')):
            a, b = r.split('.')
            if a not in views or not has_field(a, b): err(f"explore {e['name']}: {key} references {r}")
    for j in e.get('joins', []):
        for r in REF.findall(j.get('sql_on', '')):
            a, b = r.split('.')
            if a not in views: err(f"explore {e['name']}: join {j['name']} sql_on uses view {a} not in explore")
            elif not has_field(a, b): err(f"explore {e['name']}: join {j['name']} sql_on unknown field {r}")
    # every field of every view in the explore must resolve within the explore (Looker validates all)
    for vname in views:
        for fname in VIEWS.get(vname, {}).get('fields', {}):
            for d in FIELD_DEPS.get((vname, fname), ()):
                if d[0] not in views:
                    (err if len(d) == 2 else warn)(f"explore {e['name']}: {vname}.{fname} references {d[0]}.{d[1]} but {d[0]} is not joined")

# ---------------------------------------------------------------- constants used anywhere
all_files = files + [f'{ROOT}/{MODEL}.model.lkml'] + glob.glob(f'{ROOT}/dashboards/*.lookml')
for f in all_files:
    for c in CONST.findall(open(f).read()):
        if c not in CONSTS: err(f"{os.path.basename(f)}: unknown constant @{{{c}}}")
for k, v in CONSTS.items():
    if ';;' in v: err(f"constant {k} contains ';;'")
    if '@{' in v: err(f"constant {k} references another constant")

# ---------------------------------------------------------------- dashboards
DASH = {}
for f in sorted(glob.glob(f'{ROOT}/dashboards/*.dashboard.lookml')):
    docs = yaml.safe_load(open(f))
    for d in docs: DASH[d['dashboard']] = d

def explore_field(explore, ref):
    a, b = ref.split('.', 1)
    return a in EXPLORES.get(explore, set()) and has_field(a, b)

for dn, d in DASH.items():
    fnames = {flt['name'] for flt in d.get('filters', [])}
    for flt in d.get('filters', []):
        if flt['model'] != MODEL: err(f"{dn}: filter {flt['name']} wrong model")
        if flt['explore'] not in EXPLORES: err(f"{dn}: filter {flt['name']} unknown explore")
        elif not explore_field(flt['explore'], flt['field']): err(f"{dn}: filter {flt['name']} unknown field {flt['field']}")
        for l in flt.get('listens_to_filters', []):
            if l not in fnames: err(f"{dn}: filter {flt['name']} listens to unknown filter {l}")
        a, b = flt['field'].split('.')
        if not has_field(a, b): continue
        kind, fobj = VIEWS[ALIASES.get(a, a)]['fields'][b]
        if kind == 'parameter':
            allowed = [av['value'] for av in fobj.get('allowed_value', fobj.get('allowed_values', []))] if isinstance(fobj.get('allowed_value', fobj.get('allowed_values')), list) else []
            if not allowed:
                allowed = [x['value'] for x in fobj.get('allowed_values', [])]
            if flt['default_value'] not in allowed: err(f"{dn}: filter {flt['name']} default {flt['default_value']!r} not in {allowed}")
    for el in d['elements']:
        en, ex = el['name'], el.get('explore')
        if el.get('model') != MODEL: err(f"{dn}/{en}: wrong model")
        if ex not in EXPLORES: err(f"{dn}/{en}: unknown explore {ex}"); continue
        qfields = list(el.get('fields', []))
        calcs = [x['table_calculation'] for x in el.get('dynamic_fields', []) if 'table_calculation' in x]
        for fld in qfields:
            if not explore_field(ex, fld): err(f"{dn}/{en}: field {fld} not in explore {ex}")
        for s in el.get('sorts', []):
            s0 = s.split(' ')[0]
            if s0 not in qfields and s0 not in calcs: err(f"{dn}/{en}: sort {s0} not in query fields")
        for p in el.get('pivots', []):
            if p not in qfields: err(f"{dn}/{en}: pivot {p} not in fields")
        for k in (el.get('filters') or {}):
            if not explore_field(ex, k): err(f"{dn}/{en}: tile filter on unknown field {k}")
        for fname, fld in (el.get('listen') or {}).items():
            if fname not in fnames: err(f"{dn}/{en}: listens to unknown dashboard filter {fname!r}")
            if not explore_field(ex, fld): err(f"{dn}/{en}: listen field {fld} not in explore {ex}")
        for c in el.get('dynamic_fields', []):
            for r in REF.findall(c.get('expression', '')):
                if r.split(':')[0] not in qfields: err(f"{dn}/{en}: table calc {c['table_calculation']} uses {r} not in query")
        for k in el.get('column_order', []):
            if k not in qfields and k not in calcs: err(f"{dn}/{en}: column_order has {k}")
        for k in el.get('hidden_fields', []):
            if k not in qfields: err(f"{dn}/{en}: hidden field {k} not in query")
        for key in ('series_labels', 'series_colors'):
            for k in (el.get(key) or {}):
                if k not in qfields: warn(f"{dn}/{en}: {key} key {k} not in fields")
        if el['type'] == 'looker_google_map':
            dims = [x for x in qfields if VIEWS[x.split('.')[0]]['fields'][x.split('.')[1]][0] == 'dimension']
            if len(dims) != 1: err(f"{dn}/{en}: map should have exactly one dimension, has {dims}")
            else:
                fo = VIEWS[dims[0].split('.')[0]]['fields'][dims[0].split('.')[1]][1]
                if 'map_layer_name' not in fo: err(f"{dn}/{en}: map dimension {dims[0]} has no map_layer_name")
        if el['type'] == 'single_value' and not qfields: err(f"{dn}/{en}: single_value without fields")
        # every Liquid field read by the first field's html must be in the tile query
        first = qfields[0] if qfields else None
        if first:
            a, b = first.split('.')
            fo = VIEWS[a]['fields'][b][1]
            for la, lb in LIQ_FIELD.findall(fo.get('html', '')):
                if la in VIEWS and f'{la}.{lb}' not in qfields and not (la == a and lb == b):
                    err(f"{dn}/{en}: html of {first} reads {la}.{lb} which is not in the tile fields")
            for la, lb in LIQ_FILTERS.findall(fo.get('html', '')):
                listened = set((el.get('listen') or {}).values())
                if f'{la}.{lb}' not in listened:
                    warn(f"{dn}/{en}: html reads _filters[{la}.{lb}] but the tile does not listen to it")
        # html of dimension fields in grids
        for fld in qfields:
            a, b = fld.split('.')
            fo = VIEWS[a]['fields'][b][1]
            if el['type'] == 'looker_grid':
                for la, lb in LIQ_FIELD.findall(fo.get('html', '')):
                    if la in VIEWS and f'{la}.{lb}' not in qfields and not (la == a and lb == b):
                        err(f"{dn}/{en}: column {fld} html reads {la}.{lb} not in the table")

# ---------------------------------------------------------------- links to dashboards (html + link urls)
LINK = re.compile(r"/dashboards/" + MODEL + r"::(\w+)\?([^'\"\s]*)")
def check_links(where, text):
    for target, qs in LINK.findall(text):
        if target not in DASH: err(f"{where}: link to unknown dashboard {target}"); continue
        names = {f['name'] for f in DASH[target].get('filters', [])}
        for part in qs.split('&'):
            if '=' not in part: continue
            k = unquote_plus(part.split('=', 1)[0])
            if k == 'theme': continue
            if k not in names: err(f"{where}: link to {target} uses unknown filter {k!r}")
for vname, V in VIEWS.items():
    for fname, (kind, f) in V['fields'].items():
        check_links(f"{vname}.{fname}", text_of({k: v for k, v in f.items()}))

print(f"measure filters checked={len(FILTER_CHECKS)}")
print(f"views={len(VIEWS)} fields={sum(len(v['fields']) for v in VIEWS.values())} explores={len(EXPLORES)} dashboards={len(DASH)} "
      f"tiles={sum(len(d['elements']) for d in DASH.values())}")
for w in warnings: print("WARN ", w)
for e in errors: print("ERROR", e)
print(f"\n{len(errors)} errors, {len(warnings)} warnings")
sys.exit(1 if errors else 0)
