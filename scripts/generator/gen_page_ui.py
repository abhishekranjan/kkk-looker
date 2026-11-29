import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[2])
from common import *

OUT = ROOT + '/views/ui/page_ui.view.lkml'
M = []   # measure blocks

def measure(name, html, kind='stamp', comment=None):
    """kind 'stamp': value = data-as-on text; 'one': value = 1."""
    sql = "MAX(${TABLE}.data_as_on)" if kind == 'stamp' else "${TABLE}.one"
    typ = "string" if kind == 'stamp' else "max"
    c = f"  # {comment}\n" if comment else ""
    M.append(f"{c}  measure: {name} {{\n    type: {typ}\n    sql: {sql} ;;\n    html: {html.strip()} ;;\n  }}\n")

def section(title):
    M.append(f"  # {'=' * 66}\n  # {title}\n  # {'=' * 66}\n")

ASSIGN_SCOPE = ("{% assign zone = _filters['page_ui.f_zone'] | default: '' %}"
                "{% assign st = _filters['page_ui.f_state'] | default: '' %}"
                "{% assign dist = _filters['page_ui.f_district'] | default: '' %}")

# ------------------------------------------------------------------ headers
section("HEADER BAND: CBC logo | programme name | tabs (active tab greyed)")
TABS = [('cbc_central_dashboard', 'CBC Central Dashboard'), ('state_dashboard', 'State Dashboard'),
        ('batch_list', 'Batch list'), ('download_centre', 'Download centre')]
def tab_url(t):
    if t == 'state_dashboard':
        return url(t, [('State', ui('f_state'))])
    return url(t, [('Zone', ui('f_zone')), ('State', ui('f_state'))])
for dash, sub in [('cbc_central_dashboard', 'CBC Central Dashboard'), ('state_dashboard', 'State Dashboard'),
                  ('batch_list', 'Batch list: ongoing and future batches'), ('download_centre', 'Download centre')]:
    cells = ''.join(
        f"<td style='@{{hdr_tab_cell}}'><a href='{tab_url(t)}' target='_self' style='@{{{'tab_on' if t == dash else 'tab'}}}'>{lbl}</a></td>"
        for t, lbl in TABS)
    measure(f"header_{dash}", f"""
      <table style='@{{hdr_table}}'><tr>
      <td style='@{{hdr_logo_td}}'><img src='@{{asset_base}}/cbc_logo.png' style='@{{hdr_logo}}' alt='CBC'></td>
      <td style='@{{hdr_title_td}}'>Karmayogi Kartavya Karyakram<span style='@{{hdr_sub}}'>{sub}</span></td>
      <td style='@{{hdr_tabs_td}}'><table style='@{{hdr_tabs_table}}'><tr>{cells}</tr></table></td>
      </tr></table>""", kind='one')

# ------------------------------------------------------------------ page bars
section("PAGE BARS: scope | logged-in role | data as on | download buttons\n  # Tile fields: [page_ui.pagebar_*, viewer.role_label, viewer.accessible_states, viewer.is_national_flag]")

def cell(label, value_html, extra=''):
    return f"<td style='@{{pbar_cell}}{extra}'><span style='@{{pbar_label}}'>{label}</span>{value_html}</td>"

ROLE = cell('Logged-in role', "<span style='@{pbar_value}'>{{ viewer.role_label._value }}</span>")
ASON = cell('Data as on', "<span style='@{pbar_value}'>{{ value | default: 'not available' }}</span><span style='@{pbar_small}'>Last successful refresh (IST)</span>")

# State dashboard page bar
clear_district = self_url('state_dashboard', {'District': ''})
state_value = ("{% if st != '' %}<span style='@{pbar_value}'>{{ st }}</span>"
               "{% elsif viewer.is_national_flag._value == 0 %}<span style='@{pbar_value}'>{{ viewer.accessible_states._value | default: 'No State assigned' }}</span>"
               "{% else %}<span style='@{pbar_value}'>All States/UTs</span><span style='@{pbar_small}'>Choose a State/UT in the State filter above.</span>{% endif %}"
               f"{{% if dist != '' %}}<span style='@{{pbar_small}}'>District: <b>{{{{ dist }}}}</b> &middot; <a href='{clear_district}' target='_self'>show all districts</a></span>{{% endif %}}")
measure("pagebar_state", ASSIGN_SCOPE + f"""
      <table style='@{{pbar_table}}'><tr>
      {cell('State/UT', state_value, 'width:34%;')}
      {ROLE}
      {ASON}
      <td style='@{{pbar_cell}}text-align:center;width:1%;white-space:nowrap;'>
        <a href='{url('download_centre', [('State', ui('f_state'))])}' target='_self' style='@{{btn}}'>Download Full State Data (Excel)</a></td>
      </tr></table>""")

# CBC Central page bar with the scope selector (All India / Zone chips) and Open State Dashboard
zone_chips = ''.join(chip(self_url('cbc_central_dashboard', {'Zone': z, 'State': ''}), lbl, f"zone == '{z}'")
                     for z, lbl in [('', 'All India'), ('North', 'North'), ('South', 'South'), ('East', 'East'), ('West', 'West')])
scope_value = ("<span style='@{pbar_value}'>{% if st != '' %}State/UT: {{ st }}{% elsif zone != '' %}Zone: {{ zone }}{% else %}All India{% endif %}</span>"
               f"<span style='@{{pbar_small}}'>{zone_chips}</span>")
open_state = (f"{{% if st != '' %}}<a href='{url('state_dashboard', [('State', ui('f_state'))])}' target='_self' style='@{{btn_navy}}'>Open {{{{ st }}}} State Dashboard &#8594;</a><br>{{% endif %}}")
measure("pagebar_central", ASSIGN_SCOPE + f"""
      <table style='@{{pbar_table}}'><tr>
      {cell('Scope', scope_value, 'width:40%;')}
      {ROLE}
      {ASON}
      <td style='@{{pbar_cell}}text-align:center;width:1%;white-space:nowrap;'>{open_state}
        <a href='{url('download_centre', [('Zone', ui('f_zone')), ('State', ui('f_state'))])}' target='_self' style='@{{btn}}'>Download All-India Data (Excel)</a></td>
      </tr></table>""")

# Batch list page bar
back_central = url('cbc_central_dashboard', [('Zone', ui('f_zone')), ('State', ui('f_state'))])
back_state = url('state_dashboard', [('State', ui('f_state'))])
scope_b = ("<span style='@{pbar_value}'>{% if st != '' %}{{ st }}{% elsif zone != '' %}Zone: {{ zone }}{% else %}All States/UTs (batch calendar){% endif %}</span>"
           "<span style='@{pbar_small}'>{% if dist != '' %}District: {{ dist }} &middot; {% endif %}"
           "Batch type: {{ _filters['page_ui.f_batch_type'] | default: 'both' }} &middot; Status: {{ _filters['page_ui.f_batch_status'] | default: 'all' }}"
           "{% assign bid = _filters['page_ui.f_batch_id'] | default: '' %}{% if bid != '' %} &middot; Batch ID: {{ bid }}{% endif %}</span>")
measure("pagebar_batch_list", ASSIGN_SCOPE + f"""
      <table style='@{{pbar_table}}'><tr>
      {cell('Batches for', scope_b, 'width:42%;')}
      {ROLE}
      {ASON}
      <td style='@{{pbar_cell}}text-align:center;width:1%;white-space:nowrap;'>
        <a href='{back_central}' target='_self' style='@{{btn_light}}'>&#8592; CBC Central Dashboard</a><br>
        <a href='{back_state}' target='_self' style='@{{btn_light}}'>&#8592; State Dashboard</a></td>
      </tr></table>""")

# Download centre page bar
scope_d = ("<span style='@{pbar_value}'>{% if st != '' %}{{ st }}{% elsif zone != '' %}Zone: {{ zone }}{% else %}All India{% endif %}</span>"
           "<span style='@{pbar_small}'>"
           "{% if dist != '' %}District: {{ dist }} &middot; {% endif %}"
           "{% assign dep = _filters['page_ui.f_department'] | default: '' %}{% if dep != '' %}Department: {{ dep }} &middot; {% endif %}"
           "{% assign grp = _filters['page_ui.f_group'] | default: '' %}{% if grp != '' %}Group: {{ grp }} &middot; {% endif %}"
           "Type: {{ _filters['page_ui.f_participant_type'] | default: 'all' }}</span>")
howto = ("<span style='@{pbar_small}'><b>One table:</b> &#8942; menu on the table &#8594; Download &#8594; Excel or CSV "
         "(choose <i>All results</i>).<br><b>Everything (all sheets):</b> &#8942; menu at the top right of this page &#8594; Download &#8594; CSV (zip, one file per table).</span>")
measure("pagebar_download_centre", ASSIGN_SCOPE + f"""
      <table style='@{{pbar_table}}'><tr>
      {cell('Data for', scope_d, 'width:30%;')}
      {cell('How to download', howto, 'width:34%;')}
      {ROLE}
      {ASON}
      </tr></table>""")

# ------------------------------------------------------------------ section bars
section("SECTION BARS (navy, one per block, data-as-on stamp on the right)")
QBARS = {
    'qbar_department': 'Department-wise data', 'qbar_district': 'District-wise data',
    'qbar_group': 'Group-wise data', 'qbar_trend': 'Activity trend (month-wise)',
    'qbar_batches': 'Batch-wise data (ongoing and future)', 'qbar_downloads': 'Downloads',
    'qbar_statewise': 'State-wise and Zone-wise data',
    'qbar_batch_statewise': 'Batch-wise, State-wise data (ongoing and future batches)',
    'qbar_dept_group': 'Department-wise and Group-wise data',
    'qbar_target': 'Target tracking against the Annexure plan',
    'qbar_batch_list': 'Batches (Level 2)', 'qbar_batch_people': 'Participants of the batches',
    'qbar_individual': 'Individual data', 'qbar_batch_data': 'Batch data',
    'qbar_summary': 'Summary (tiles, State, Zone, District, Department, Group, month, batch and target tables)',
}
for name, title in QBARS.items():
    measure(name, f"<table style='@{{qbar_table}}'><tr><td style='@{{qbar_td}}'>{title}</td><td style='@{{qbar_stamp}}'>Data as on {{{{ value | default: 'not available' }}}}</td></tr></table>")

# ------------------------------------------------------------------ strips
section("CARD HEADER STRIPS (sit directly above a native chart or table)")
def strip(name, title, note=None, right=None, row2=None, prefix=''):
    n = f"<span style='@{{strip_note}}'>{note}</span>" if note else ''
    r = f"<td style='@{{strip_right}}'>{right}</td>" if right else ''
    r2 = f"<tr><td style='@{{strip_row2}}'{' colspan=2' if right else ''}>{row2}</td></tr>" if row2 else ''
    measure(name, prefix + f"<table style='@{{strip_table}}'><tr><td style='@{{strip_title}}'>{title}{n}</td>{r}</tr>{r2}</table>", kind='one')

def sw(color, text):
    return f"<span style='@{{swatch}}background:{color};'></span><span style='@{{legend_text}}'>{text}</span>"

LEG_COUNT = (sw('#DEEBF7', 'Fewer') + sw('#6BAED6', '') + sw('#08519C', 'More') + sw('#E0E0E0', 'None yet'))

# ---- State Dashboard
strip('strip_dept_table', 'Department-wise: SMTs, Eligible SLTs and One-Day Participants',
      'Department or organisation on the iGOT profile. Sorted by One-Day Participants; click a column header to re-sort. The Total row equals the header tiles.')
strip('strip_dept_chart', 'Top 10 departments',
      'The remaining departments are grouped under Others. Click the Others bar to expand it into a list.')

dm = "{% assign dm = _filters['page_ui.f_district_map'] | default: 'smt' %}"
dm_chips = ''.join(chip(self_url('state_dashboard', {'District map shows': v}), lbl, f"dm == '{v}'")
                   for v, lbl in [('smt', 'State Master Trainers'), ('slt', 'Eligible SLTs'), ('one_day', 'One-Day Participants')])
strip('strip_district_map', 'District map',
      'SMT and Eligible SLT districts are taken from the iGOT profile; One-Day Participant districts from the batch geotag. Click a district to show it in the table or open its individual data.',
      row2="<span style='@{chip_label}'>Colour by:</span>" + dm_chips + "<br>" + LEG_COUNT, prefix=dm)

clear_d = self_url('state_dashboard', {'District': ''})
strip('strip_district_table', 'District-wise table',
      'Download gives the individual data of a district: name, type of participant, designation, mobile, email and more.',
      right=f"{{% assign dist = _filters['page_ui.f_district'] | default: '' %}}{{% if dist != '' %}}<span style='@{{chip_label}}'>Showing {{{{ dist }}}}</span><a href='{clear_d}' target='_self' style='@{{chip_off}}'>Show all districts</a>{{% endif %}}")
strip('strip_group_table', 'Group-wise table',
      'Group as recorded on the iGOT profile. Download gives the individual data of a Group. The Total row equals the header tiles.')
strip('strip_group_chart', 'Group-wise chart', 'One cluster per Group.')

tm = "{% assign tm = _filters['page_ui.f_trend_mode'] | default: 'monthly' %}"
for dash, nm, note in [('state_dashboard', 'strip_trend_state', 'SMTs by trained date, Eligible SLTs by the date eligibility was met, One-Day Participants by attendance date; from the first month of activity to the current month.'),
                       ('cbc_central_dashboard', 'strip_trend_central', 'SMTs by trained date and One-Day Participants by attendance date, for the selected scope; from the first month of activity to the current month.')]:
    tchips = ''.join(chip(self_url(dash, {'Trend view': v}), lbl, f"tm == '{v}'")
                     for v, lbl in [('monthly', 'Monthly'), ('cumulative', 'Cumulative')])
    strip(nm, 'Month-wise activity', note, row2="<span style='@{chip_label}'>View:</span>" + tchips, prefix=tm)
strip('strip_trend_table', 'Month-wise table', 'Follows the Monthly / Cumulative switch. In Cumulative view the last row equals the header tiles.')

bt = ("{% assign bt = _filters['page_ui.f_batch_tab'] | default: '' %}"
      "{% assign bs = _filters['page_ui.f_batch_status'] | default: '' %}")
tab_chips = ''.join(chip(self_url('state_dashboard', {'Batch tab': v}), lbl, f"bt == '{v}'")
                    for v, lbl in [('State Master Trainer batch', 'State Master Trainer batches'), ('One-Day batch', 'One-Day batches')])
comp_chips = (chip(self_url('state_dashboard', {'Batch status': 'Ongoing,Future'}), 'Hide completed', "bs == 'Ongoing,Future'")
              + chip(self_url('state_dashboard', {'Batch status': 'Ongoing,Future,Completed'}), 'Show completed', "bs contains 'Completed'"))
strip('strip_batches_state', 'Ongoing and future batches (iGOT Karmayogi blended programme)',
      'Ongoing: started on or before today and ending on or after today. Future: starting after today. For One-Day batches the district is the geotag district.',
      row2="<span style='@{chip_label}'>Tab:</span>" + tab_chips + "<span style='@{chip_label}'>&nbsp;&nbsp;Completed batches:</span>" + comp_chips,
      prefix=bt)

# ---- CBC Central
sm = "{% assign sm = _filters['page_ui.f_state_map'] | default: 'overall' %}"
sm_chips = ''.join(chip(self_url('cbc_central_dashboard', {'State map shows': v}), lbl, f"sm == '{v}'")
                   for v, lbl in [('overall', 'Overall status'), ('smt', 'State Master Trainers'),
                                  ('one_day', 'One-Day Participants'), ('slt', 'Eligible SLTs')])
sm_legend = ("{% if sm == 'smt' %}" + sw('#FDD835', 'SMT training Completed') + sw('#E0E0E0', 'Other States/UTs')
             + "{% elsif sm == 'one_day' %}" + sw('#43A047', 'One-Day training Completed') + sw('#E0E0E0', 'Other States/UTs')
             + "{% elsif sm == 'slt' %}" + sw('#FDD835', 'Has Eligible SLTs') + sw('#E0E0E0', 'None yet')
             + "{% else %}" + sw('#FDD835', 'SMT training Completed') + sw('#43A047', 'One-Day training Completed') + sw('#E53935', 'Neither') + "{% endif %}")
strip('strip_state_map', 'India map',
      'Status colours are read only from the State status table. Click a State/UT to open its State Dashboard.',
      row2="<span style='@{chip_label}'>Colour by:</span>" + sm_chips + "<br>" + sm_legend, prefix=sm)
strip('strip_state_table', 'State-wise table (36 States/UTs)',
      'Click a State/UT name to open its State Dashboard. The India Total row equals the header tiles.')
strip('strip_zone_summary', 'Zone summary', 'Official CBC zone mapping: North 12, South 10, East 9, West 5 States/UTs.')

pl = ("{% assign bt = _filters['page_ui.f_batch_tab'] | default: '' %}"
      "{% assign pl = _filters['page_ui.f_pipeline'] | default: '' %}")
ptab_chips = ''.join(chip(self_url('cbc_central_dashboard', {'Batch tab': v}), lbl, f"bt == '{v}'")
                     for v, lbl in [('State Master Trainer batch', 'State Master Trainer batches'), ('One-Day batch', 'One-Day batches')])
pipe_chips = ''.join(chip(self_url('cbc_central_dashboard', {'Pipeline': v}), lbl, f"pl == '{v}'")
                     for v, lbl in [('', 'All'), ('Ongoing only', 'Ongoing only'), ('Future only', 'Future only'),
                                    ('No batch planned', 'No batch planned')])
calendar = url('batch_list', [('Zone', ui('f_zone')), ('State', ui('f_state')), ('Batch type', ui('f_batch_tab')),
                              ('Batch status', lit('Ongoing,Future'))])
strip('strip_pipeline', 'Level 1: State summary',
      'Where is the pipeline thin? View batches opens the batch list of a State (Level 2).',
      right=f"<a href='{calendar}' target='_self' style='@{{btn_navy}}'>Batch calendar (all States in scope) &#8594;</a>",
      row2="<span style='@{chip_label}'>Tab:</span>" + ptab_chips + "<span style='@{chip_label}'>&nbsp;&nbsp;Show:</span>" + pipe_chips,
      prefix=pl)

strip('strip_dept_table_central', 'Department-wise: SMTs, Eligible SLTs and One-Day Participants',
      'Share = department count / scope total. No. of States/UTs = where the department has people trained. The Total row equals the header tiles.')
tmet = ("{% assign tmet = _filters['page_ui.f_trend_metric'] | default: 'smt' %}"
        "{% assign tm = _filters['page_ui.f_trend_mode'] | default: 'monthly' %}")
met_chips = ''.join(chip(self_url('cbc_central_dashboard', {'State lines show': v}), lbl, f"tmet == '{v}'")
                    for v, lbl in [('smt', 'SMTs'), ('one_day', 'One-Day Participants')])
strip('strip_state_lines', 'One line per State/UT',
      'Pick a Zone in the page bar to compare the States/UTs of that Zone. Follows the Monthly / Cumulative switch above.',
      row2="<span style='@{chip_label}'>Lines show:</span>" + met_chips, prefix=tmet)

tg = "{% assign tg = _filters['page_ui.f_target_month'] | default: 'current' %}"
tg_chips = ''.join(chip(self_url('cbc_central_dashboard', {'Target month': v}), lbl, f"tg == '{v}'")
                   for v, lbl in [('current', 'Current month'), ('m2026_11', 'NOV'), ('m2026_12', 'DEC'),
                                  ('m2027_01', 'JAN'), ('m2027_02', 'FEB'), ('m2027_03', 'MAR')])
TG_LEG = (sw('#43A047', 'Target achieved') + sw('#E53935', 'Month over, target missed')
          + sw('#FDD835', 'Current month, in progress') + sw('#BDBDBD', 'Upcoming'))
strip('strip_target', 'Monthly SMT target against actual SMTs',
      'Annexure A (8 Priority States): SMT training Nov 2026 to Feb 2027. Annexure B (28 States/UTs): SMT training by Mar 2027. Actual is the live SMT count, the same figure as the header tile.',
      row2="<span style='@{chip_label}'>Month:</span>" + tg_chips + "<br>" + TG_LEG, prefix=tg)
strip('strip_target_map', 'Target status by State/UT', 'Click a State/UT to open its State Dashboard.')
strip('strip_target_table', 'State-wise target table', 'Target is cumulative for the month; Gap = target minus actual.')
strip('strip_zone_view', 'Zone view', 'Number of States/UTs per status, for the selected month.')
strip('strip_destination', 'Destination: March 2027', 'Requirement figures from the latest target sheet.')

# ---- Batch list
strip('strip_batch_table', 'Batch list',
      'Sorted by start date, soonest first, with State/UT and Zone first. Tick Completed in the Batch status filter to include completed batches. List of participants opens the participants of a batch.')
strip('strip_batch_people', 'List of participants',
      'Officials enrolled in the batches above (one batch when a Batch ID is chosen), with attendance. Download from the &#8942; menu of the table.')

# ---- Download centre
for nm, title, note in [
    ('strip_all_individuals', 'All individuals in the selected scope', 'Type of participant, name, designation, department, group, State, Zone, district, mobile, email and training details. Narrow it with the Participant type, District, Department or Group filters.'),
    ('strip_smt_data', 'SMT data', 'All State Master Trainers in the scope.'),
    ('strip_slt_data', 'Eligible SLT data', 'All Eligible State Lead Trainers in the scope, with the date eligibility was met.'),
    ('strip_one_day_data', 'One-Day Participant data', 'All One-Day Participants in the scope, with the one-day batch attended and the training date.'),
    ('strip_batch_data', 'Batch data', 'Batches in the scope with the Level 2 columns (ongoing and future unless Completed is ticked in Batch status).'),
    ('strip_batch_data_people', 'Participant list of each batch', 'Enrolled officials of the batches above, with attendance.'),
    ('strip_sum_tiles', 'Header tiles', None), ('strip_sum_state', 'State-wise table', None),
    ('strip_sum_zone', 'Zone-wise table', None), ('strip_sum_district', 'District-wise table', None),
    ('strip_sum_department', 'Department-wise table', None), ('strip_sum_group', 'Group-wise table', None),
    ('strip_sum_month', 'Month-wise table (monthly)', None),
    ('strip_sum_pipeline', 'Batch summary by State (Level 1, both batch types)', None),
    ('strip_sum_target', 'Target table (current month)', None)]:
    strip(nm, title, note)

# ------------------------------------------------------------------ download panels
section("DOWNLOADS PANELS")
def dl_row(title, who, href, btn_label):
    return (f"<tr><td style='padding:6px 10px;padding:0.417vw 0.694vw;border-bottom:1px solid #E3F2FD;text-align:left;vertical-align:middle;'>"
            f"<span style='@{{pbar_value}}'>{title}</span><span style='@{{pbar_small}}'>{who}</span></td>"
            f"<td style='padding:6px 10px;padding:0.417vw 0.694vw;border-bottom:1px solid #E3F2FD;text-align:right;vertical-align:middle;width:1%;white-space:nowrap;'>"
            f"<a href='{href}' target='_self' style='@{{btn_light}}'>{btn_label}</a></td></tr>")
def people_href(scope, ptype):
    return url('download_centre', scope + [('Participant type', lit(ptype))])

st_scope = [('State', ui('f_state')), ('District', ui('f_district'))]
rows = (dl_row('SMT data', 'All SMTs of the State (or the selected district). Excel and CSV.', people_href(st_scope, 'SMT'), 'Open SMT data')
        + dl_row('Eligible SLT data', 'All Eligible SLTs of the State (or the selected district). Excel and CSV.', people_href(st_scope, 'Eligible SLT'), 'Open Eligible SLT data')
        + dl_row('One-Day Participant data', 'All One-Day Participants of the State (or the selected district). Excel and CSV.', people_href(st_scope, 'One-Day Participant'), 'Open One-Day Participant data'))
measure("downloads_state", f"""
      <table style='width:100%;border-collapse:collapse;background:#ffffff;@{{font}}'><tr>
      <td style='width:68%;vertical-align:top;'><table style='width:100%;border-collapse:collapse;'>{rows}</table></td>
      <td style='vertical-align:top;padding:6px 14px;padding:0.417vw 0.972vw;text-align:left;'>
        <span style='@{{pbar_value}}'>Download Full State Data</span>
        <span style='@{{pbar_small}}'>The three datasets plus a Summary (tiles, department, district, group and month-wise tables) for the selected State.</span><br>
        <a href='{url('download_centre', [('State', ui('f_state'))])}' target='_self' style='@{{btn}}'>Download Full State Data (Excel)</a>
        <span style='@{{pbar_small}}'>Single district, department or Group: use the Download links in those tables.</span></td>
      </tr></table>""", kind='one')

c_scope = [('Zone', ui('f_zone')), ('State', ui('f_state'))]
batch_href = url('batch_list', c_scope + [('Batch status', lit('Ongoing,Future'))])
rows_c = (dl_row('SMT data', 'All SMTs in the scope. Excel and CSV.', people_href(c_scope, 'SMT'), 'Open SMT data')
          + dl_row('Eligible SLT data', 'All Eligible SLTs in the scope. Excel and CSV.', people_href(c_scope, 'Eligible SLT'), 'Open Eligible SLT data')
          + dl_row('One-Day Participant data', 'All One-Day Participants in the scope. Excel and CSV.', people_href(c_scope, 'One-Day Participant'), 'Open One-Day Participant data')
          + dl_row('Batch data', 'All ongoing and future batches in the scope, with the Level 2 columns and the participant list of each batch.', batch_href, 'Open Batch data'))
measure("downloads_central", f"""
      <table style='width:100%;border-collapse:collapse;background:#ffffff;@{{font}}'><tr>
      <td style='width:68%;vertical-align:top;'><table style='width:100%;border-collapse:collapse;'>{rows_c}</table></td>
      <td style='vertical-align:top;padding:6px 14px;padding:0.417vw 0.972vw;text-align:left;'>
        <span style='@{{pbar_value}}'>Download All-India Data</span>
        <span style='@{{pbar_small}}'>The four datasets plus a Summary (tiles, State-wise, Zone-wise, batch summary, department, group, month-wise and target tables) for the current scope.</span><br>
        <a href='{url('download_centre', c_scope)}' target='_self' style='@{{btn}}'>Download All-India Data (Excel)</a>
        <span style='@{{pbar_small}}'>Click a State/UT on the map for the same downloads for that State/UT.</span></td>
      </tr></table>""", kind='one')

# ------------------------------------------------------------------ footer
section("FOOTER")
measure("footer", "<div style='@{footer}'>Data as on {{ value | default: 'not available' }} (IST). Source: iGOT Karmayogi user and role data, blended programme batches, attendance and geotags. Karmayogi Kartavya Karyakram.</div>")

filters = ''.join(f"  filter: {f} {{\n    hidden: yes\n    type: string\n  }}\n" for f in ALL_UI_FILTERS)

header = '''# =====================================================================
# page_ui - GENERATED by scripts/generator/gen_page_ui.py. One-row helper view that
# draws the static HTML of the dashboards: header band, page bars, navy
# section bars, card strips with the in-block switches, map legends,
# download panels and the footer. Edit the generator, not this file.
#
# Switches: each switch is a link that reloads the dashboard with one
# filter changed and every other filter kept. The tile listens to every
# dashboard filter through the hidden filter-only fields below (they
# never reach the SQL) so Liquid can read the current values.
#
# Tables, not flexbox: Looker centres single-value output in a
# shrink-to-fit wrapper, so only tables lay out reliably side by side.
# =====================================================================

view: page_ui {
  derived_table: {
    sql:
      SELECT
        1 AS one,
        (SELECT FORMAT_TIMESTAMP('%d %b %Y, %I:%M %p', MAX(finished_at), 'Asia/Kolkata')
           FROM `@{bq_dataset}.etl_refresh_log`
          WHERE UPPER(status) = 'SUCCESS') AS data_as_on ;;
  }

  dimension: one {
    primary_key: yes
    hidden: yes
    type: number
    sql: ${TABLE}.one ;;
  }

  # Filter-only fields: carry dashboard filter values into Liquid.
'''
with open(OUT, 'w') as f:
    f.write(header + filters + '\n' + '\n'.join(M) + '}\n')
print(f"wrote {OUT}: {len(M)} blocks")
