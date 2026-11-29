import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[1])
import re, glob, lkml, html.parser
from urllib.parse import urlparse, parse_qsl
from liquid import Environment
env = Environment()
consts = {c['name']: c['value'] for c in lkml.load(open(f'{ROOT}/manifest.lkml').read())['constants']}

class FieldObj(dict):
    pass
def fobj(v, r=None, p=None):
    return {'_value': v, '_rendered_value': r if r is not None else v, '_parameter_value': p if p is not None else v}

FILTERS = {'page_ui.f_state': 'Odisha', 'page_ui.f_zone': 'South', 'page_ui.f_district': 'Khordha',
           'page_ui.f_district_map': 'one_day', 'page_ui.f_trend_mode': 'cumulative', 'page_ui.f_batch_tab': 'One-Day batch',
           'page_ui.f_batch_status': 'Ongoing,Future', 'page_ui.f_state_map': 'slt', 'page_ui.f_pipeline': 'Future only',
           'page_ui.f_trend_metric': 'one_day', 'page_ui.f_target_month': 'm2026_12', 'page_ui.f_batch_type': '',
           'page_ui.f_batch_id': '', 'page_ui.f_department': 'Revenue Department', 'page_ui.f_group': '',
           'page_ui.f_participant_type': 'SMT', 'dim_state.state_name': 'Odisha', 'dim_state.zone': 'South'}
CTX = {
    '_filters': FILTERS, '_user_attributes': {'email': 'a@b.in'},
    'viewer': {'role_label': fobj('CBC Admin'), 'accessible_states': fobj('Odisha'), 'is_national_flag': fobj(1),
               'is_cbc_admin_flag': fobj(1)},
    'people_roster': {'states_with_smt': fobj(23), 'states_with_slt': fobj(4), 'states_with_one_day': fobj(12),
                      'slt_count': fobj(2, '2'), 'one_day_count': fobj(14165, '14,165'), 'individual_count': fobj(9, '9'),
                      'district_map_metric': fobj('smt', p='smt')},
    'fact_state_snapshot': {'states_one_day_completed': fobj(12), 'state_map_metric': fobj('overall', p='overall')},
    'dim_state': {'state_count': fobj(36), 'state_name': fobj('Jammu and Kashmir')},
    'state_batch_pipeline': {'batch_type_label': fobj('One-Day batch')},
    'batch_register': {k: fobj(3, '3') for k in ['future_batches', 'completed_batches', 'enrolled_total', 'attended_total']},
    'target_tracking': {'selected_month': fobj('Dec 2026'), 'gap_total': fobj(-5, '-5'), 'states_not_achieved': fobj(1),
                        'states_in_progress': fobj(2), 'states_upcoming': fobj(30), 'slt_required_total': fobj(10, '10'),
                        'frontline_total': fobj(1, '1'), 'target_changed_on': fobj('28 Oct 2026'),
                        'target_month': fobj('m2026_12', p='m2026_12')},
    'monthly_activity': {'trend_mode': fobj('cumulative', p='cumulative'), 'trend_metric': fobj('one_day', p='one_day')},
}
VALUE_FOR = {'district_download': 'Puri, Sadar|Odisha', 'district_map_key': 'Khordha (Odisha)',
             'department_download': 'Health, Medical Education and FW_Dept', 'participants_link': 'KKK_OD_001',
             'group_download': 'Group A', 'view_batches_link': 'One-Day batch'}

class Balance(html.parser.HTMLParser):
    VOID = {'br', 'img', 'hr'}
    def __init__(self):
        super().__init__(); self.stack = []; self.problems = []; self.hrefs = []
    def handle_starttag(self, tag, attrs):
        if tag not in self.VOID: self.stack.append(tag)
        for k, v in attrs:
            if k == 'href': self.hrefs.append(v)
    def handle_endtag(self, tag):
        if not self.stack or self.stack[-1] != tag: self.problems.append(f'unexpected </{tag}> stack={self.stack[-3:]}')
        else: self.stack.pop()

def prep(t):
    t = re.sub(r"@\{(\w+)\}", lambda m: consts[m.group(1)], t)
    t = re.sub(r"\{%\s*condition\s+[\w.]+\s*%\}(.*?)\{%\s*endcondition\s*%\}", "1=1", t, flags=re.S)
    t = re.sub(r"\{%\s*parameter\s+(\w+)\s*%\}", r"\1", t)
    return t

n = bad = 0
all_hrefs = []
for f in sorted(glob.glob(f'{ROOT}/views/*.view.lkml') + glob.glob(f'{ROOT}/views/ui/*.view.lkml')):
    for v in lkml.load(open(f).read()).get('views', []):
        vname = v['name'].lstrip('+')
        items = []
        if 'derived_table' in v: items.append(('derived_sql', 'sql', v['derived_table']['sql']))
        for key in ('dimensions', 'measures', 'dimension_groups'):
            for fld in v.get(key, []):
                for attr in ('sql', 'html', 'label'):
                    if attr in fld: items.append((fld['name'], attr, fld[attr]))
                for lk in fld.get('links', []):
                    items.append((fld['name'], 'link', lk['url']))
        for name, attr, text in items:
            n += 1
            ctx = dict(CTX)
            for vn in ('people_roster', 'fact_state_snapshot', 'monthly_activity', 'target_tracking'):
                ctx[vn] = dict(CTX.get(vn, {}))
            val = VALUE_FOR.get(name, 'Sample')
            ctx.update(value=val, rendered_value='3,425')
            # self-parameter references inside a view (e.g. trend_mode._parameter_value)
            for p in ['district_map_metric', 'trend_mode', 'trend_metric', 'state_map_metric', 'target_month']:
                ctx.setdefault(p, {'_parameter_value': {'district_map_metric': 'slt', 'trend_mode': 'cumulative', 'trend_metric': 'smt',
                                                        'state_map_metric': 'one_day', 'target_month': 'current'}[p]})
            try:
                out = env.parse(prep(text)).render(ctx)
            except Exception as e:
                bad += 1; print(f"LIQUID ERROR {vname}.{name}.{attr}: {e}"); continue
            if '{{' in out or '{%' in out:
                bad += 1; print(f"UNRENDERED {vname}.{name}.{attr}: {out[:150]}")
            if attr == 'html':
                b = Balance(); b.feed(out); b.close()
                if b.stack or b.problems:
                    bad += 1; print(f"HTML {vname}.{name}: open={b.stack} {b.problems[:2]}")
                all_hrefs += [(f'{vname}.{name}', h) for h in b.hrefs]
            if attr == 'link':
                all_hrefs.append((f'{vname}.{name}', out))
print(f"{n} templates rendered, {bad} problems, {len(all_hrefs)} links produced")

# Spot-check what some links decode to
def show(label_contains, n=3):
    for where, h in all_hrefs:
        if label_contains in where:
            u = urlparse(h); print(' ', where, u.path.split('::')[-1], dict(parse_qsl(u.query, keep_blank_values=True))); n -= 1
            if n == 0: break
show('dim_district.district_download', 1)
show('dim_district.district_map_key', 2)
show('people_roster.department_download', 1)
show('batch_register.participants_link', 1)
show('state_batch_pipeline.view_batches_link', 1)
show('page_ui.strip_district_map', 1)
show('page_ui.pagebar_central', 2)
