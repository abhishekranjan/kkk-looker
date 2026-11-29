import pathlib
ROOT = str(pathlib.Path(__file__).resolve().parents[2])
from dash_lib import *

OUTDIR = ROOT + '/dashboards'
P = 'people_roster.'
COUNTS = [P + 'smt_count', P + 'slt_count', P + 'one_day_count']
COLORS = {P + 'smt_count': NAVY, P + 'slt_count': AMBER, P + 'one_day_count': TEAL}
DEPT_COLORS = {P + 'smt_by_department': NAVY, P + 'slt_by_department': AMBER, P + 'one_day_by_department': TEAL}
LBL = {P + 'smt_count': 'SMTs', P + 'slt_count': 'Eligible SLTs', P + 'one_day_count': 'One-Day Participants'}
BATCH_COLS = ['batch_register.batch_id_and_name', 'batch_register.batch_type_label', 'batch_register.status',
              'batch_register.start_date', 'batch_register.end_date', 'batch_register.district_and_venue',
              'batch_register.enrolled_count', 'batch_register.attended_count', 'batch_register.main_department',
              'batch_register.trainer_names', 'batch_register.co_trainer_names', 'batch_register.participants_link']
BAR_EXTRA = dict(show_value_labels=True, x_axis_gridlines=False, y_axis_gridlines=False, column_spacing_ratio=0.3)

def dept_section(d, row, listen, national):
    fields = [P + 'department_label'] + COUNTS + ([P + 'states_count'] if national else []) + [P + 'department_download']
    dyn, order = None, None
    if national:
        dyn = [dict(table_calculation=f'{k}_share', label=f'{lbl} share',
                    expression=f'${{{P}{k}_count}} / ${{{P}{k}_count:total}}',
                    value_format_name='percent_1', _kind_hint='measure', _type_hint='number')
               for k, lbl in [('smt', 'SMT'), ('slt', 'Eligible SLT'), ('one_day', 'One-Day')]]
        order = [P + 'department_label', P + 'smt_count', 'smt_share', P + 'slt_count', 'slt_share',
                 P + 'one_day_count', 'one_day_share', P + 'states_count', P + 'department_download']
    d.grid('department_table', 'Department-wise table', 'participants', fields, row, 0, 12, 8, listen=listen,
           sorts=[P + 'one_day_count desc'], total=True, dynamic_fields=dyn, column_order=order)
    chart_listen = {k: {'State': 'department_rank.scope_state', 'Zone': 'department_rank.scope_zone'}[k] for k in listen}
    d.xy('department_chart', 'Top 10 departments', 'looker_bar', 'participants',
         ['department_rank.department_bucket', P + 'smt_by_department', P + 'slt_by_department', P + 'one_day_by_department'],
         row, 12, 12, 8, listen=chart_listen, sorts=['department_rank.department_bucket'], colors=DEPT_COLORS, extra=BAR_EXTRA)

def group_section(d, row, listen):
    d.grid('group_table', 'Group-wise table', 'groups', ['dim_group.group_name'] + COUNTS + ['dim_group.group_download'],
           row, 0, 12, 6, listen=listen, sorts=['dim_group.group_name'], total=True)
    d.xy('group_chart', 'Group-wise chart', 'looker_column', 'groups', ['dim_group.group_name'] + COUNTS,
         row, 12, 12, 6, listen=listen, sorts=['dim_group.group_name'], colors=COLORS, labels=LBL, extra=BAR_EXTRA)

# =====================================================================
# STATE DASHBOARD
# =====================================================================
s = Dashboard('state_dashboard', 'Karmayogi Kartavya Karyakram – State Dashboard',
              'Karmayogi Kartavya Karyakram: State Master Trainers, Eligible State Lead Trainers and One-Day Participants of one State/UT (choose it in the State filter).')
s.filter('State', 'geo', 'dim_state.state_name')
s.filter('District', 'geo', 'dim_district.district_name', listens=['State'])
s.filter('District map shows', 'geo', 'people_roster.district_map_metric', default='smt', ui='button_toggles')
s.filter('Trend view', 'activity_trend', 'monthly_activity.trend_mode', default='monthly', ui='button_toggles')
s.filter('Batch tab', 'batches', 'batch_register.batch_type_label', default='State Master Trainer batch', ui='button_toggles')
s.filter('Batch status', 'batches', 'batch_register.status', default='Ongoing,Future', multi=True, ui='checkboxes')
ST = {'State': 'dim_state.state_name'}

s.html('header', 'page_ui.header_state_dashboard', 0, 0, 24, 2)
s.html('page_bar', 'page_ui.pagebar_state', 2, 0, 24, 2, viewer=True)
s.html('tile_smt', P + 'smt_card', 4, 0, 8, 3, explore='geo', listen=ST)
s.html('tile_slt', P + 'slt_card', 4, 8, 8, 3, explore='geo', listen=ST)
s.html('tile_one_day', P + 'one_day_card', 4, 16, 8, 3, explore='geo', listen=ST)
# Department-wise
s.html('bar_department', 'page_ui.qbar_department', 7, 0, 24, 1)
s.html('strip_department_table', 'page_ui.strip_dept_table', 8, 0, 12, 1)
s.html('strip_department_chart', 'page_ui.strip_dept_chart', 8, 12, 12, 1)
dept_section(s, 9, ST, national=False)
# District-wise
s.html('bar_district', 'page_ui.qbar_district', 17, 0, 24, 1)
s.html('strip_district_map', 'page_ui.strip_district_map', 18, 0, 12, 2)
s.html('strip_district_table', 'page_ui.strip_district_table', 18, 12, 12, 2)
s.region_map('district_map', 'District map', 'geo',
             ['dim_district.district_map_key', P + 'district_map_value'] + COUNTS, 20, 0, 12, 10,
             listen={'State': 'dim_state.state_name', 'District map shows': P + 'district_map_metric'},
             colors=['#DEEBF7', '#6BAED6', '#08519C'], quantize=False, legend=True)
s.grid('district_table', 'District-wise table', 'geo',
       ['dim_district.district_name'] + COUNTS + ['dim_district.district_download'], 20, 12, 12, 9,
       listen={'State': 'dim_state.state_name', 'District': 'dim_district.district_name'},
       sorts=['dim_district.district_name'], total=True, labels={'dim_district.district_name': 'District'})
s.html('district_check', P + 'dq_note', 29, 12, 12, 1, explore='participants', extra=['viewer.is_cbc_admin_flag'], listen=ST)
# Group-wise
s.html('bar_group', 'page_ui.qbar_group', 30, 0, 24, 1)
s.html('strip_group_table', 'page_ui.strip_group_table', 31, 0, 12, 1)
s.html('strip_group_chart', 'page_ui.strip_group_chart', 31, 12, 12, 1)
group_section(s, 32, ST)
# Activity trend
TR_S = {'State': 'dim_state.state_name', 'Trend view': 'monthly_activity.trend_mode'}
TREND3 = ['monthly_activity.month_month', 'monthly_activity.smt_trend', 'monthly_activity.slt_trend', 'monthly_activity.one_day_trend']
TCOL = {'monthly_activity.smt_trend': NAVY, 'monthly_activity.slt_trend': AMBER, 'monthly_activity.one_day_trend': TEAL}
TCOL2 = {'monthly_activity.smt_trend': NAVY, 'monthly_activity.one_day_trend': TEAL}
LINE_EXTRA = dict(point_style='circle', show_value_labels=False, interpolation='linear', show_null_points=True,
                  x_axis_scale='ordinal')
s.html('bar_trend', 'page_ui.qbar_trend', 38, 0, 24, 1)
s.html('strip_trend', 'page_ui.strip_trend_state', 39, 0, 24, 2)
s.xy('trend_chart', 'Month-wise activity', 'looker_line', 'activity_trend', TREND3, 41, 0, 24, 7,
     listen=TR_S, sorts=['monthly_activity.month_month'], colors=TCOL, extra=LINE_EXTRA)
s.html('strip_trend_table', 'page_ui.strip_trend_table', 48, 0, 24, 1)
s.grid('trend_table', 'Month-wise table', 'activity_trend', TREND3, 49, 0, 24, 5, listen=TR_S,
       sorts=['monthly_activity.month_month'], labels={'monthly_activity.month_month': 'Month'})
# Batch-wise
s.html('bar_batches', 'page_ui.qbar_batches', 54, 0, 24, 1)
s.html('strip_batches', 'page_ui.strip_batches_state', 55, 0, 24, 2)
s.grid('batch_table', 'Ongoing and future batches', 'batches', BATCH_COLS, 57, 0, 24, 8,
       listen={'State': 'dim_state.state_name', 'Batch tab': 'batch_register.batch_type_label',
               'Batch status': 'batch_register.status'},
       sorts=['batch_register.start_date'], limit=1000)
# Downloads
s.html('bar_downloads', 'page_ui.qbar_downloads', 65, 0, 24, 1)
s.html('downloads_panel', 'page_ui.downloads_state', 66, 0, 24, 3)
s.html('footer', 'page_ui.footer', 69, 0, 24, 1)

# =====================================================================
# CBC CENTRAL DASHBOARD
# =====================================================================
c = Dashboard('cbc_central_dashboard', 'Karmayogi Kartavya Karyakram – CBC Central Dashboard',
              'Karmayogi Kartavya Karyakram: one national page for all 36 States/UTs. Every number equals the sum of the State Dashboards beneath it.')
c.filter('Zone', 'geo', 'dim_state.zone', ui='button_toggles')
c.filter('State', 'geo', 'dim_state.state_name', listens=['Zone'])
c.filter('State map shows', 'geo', 'fact_state_snapshot.state_map_metric', default='overall', ui='button_toggles')
c.filter('Batch tab', 'batch_pipeline', 'state_batch_pipeline.batch_type_label', default='State Master Trainer batch', ui='button_toggles')
c.filter('Pipeline', 'batch_pipeline', 'state_batch_pipeline.pipeline_flag', ui='button_toggles')
c.filter('Trend view', 'activity_trend', 'monthly_activity.trend_mode', default='monthly', ui='button_toggles')
c.filter('State lines show', 'activity_trend', 'monthly_activity.trend_metric', default='smt', ui='button_toggles')
c.filter('Target month', 'targets', 'target_tracking.target_month', default='current', ui='button_toggles')
SC = {'Zone': 'dim_state.zone', 'State': 'dim_state.state_name'}

c.html('header', 'page_ui.header_cbc_central_dashboard', 0, 0, 24, 2)
c.html('page_bar', 'page_ui.pagebar_central', 2, 0, 24, 2, viewer=True)
c.html('tile_smt', P + 'smt_card_national', 4, 0, 6, 3, explore='geo', extra=[P + 'states_with_smt'], listen=SC)
c.html('tile_slt', P + 'slt_card_national', 4, 6, 6, 3, explore='geo', extra=[P + 'states_with_slt'], listen=SC)
c.html('tile_one_day', P + 'one_day_card_national', 4, 12, 6, 3, explore='geo', extra=[P + 'states_with_one_day'], listen=SC)
c.html('tile_states_covered', 'fact_state_snapshot.states_covered_card', 4, 18, 6, 3, explore='geo',
       extra=['fact_state_snapshot.states_one_day_completed', 'dim_state.state_count'], listen=SC)
# State-wise and Zone-wise
c.html('bar_statewise', 'page_ui.qbar_statewise', 7, 0, 24, 1)
c.html('strip_state_map', 'page_ui.strip_state_map', 8, 0, 11, 2)
c.html('strip_state_table', 'page_ui.strip_state_table', 8, 11, 13, 2)
c.region_map('state_map', 'India map', 'geo',
             ['dim_state.state_map_name', 'fact_state_snapshot.state_map_value'] + COUNTS, 10, 0, 11, 10,
             listen={'Zone': 'dim_state.zone', 'State': 'dim_state.state_name',
                     'State map shows': 'fact_state_snapshot.state_map_metric'},
             colors=['#E53935', '#FDD835', '#43A047'], quantize=True, clamp=(1, 3), legend=False)
c.grid('state_table', 'State-wise table', 'geo',
       ['dim_state.state_name', 'dim_state.zone', 'fact_state_snapshot.smt_status', 'fact_state_snapshot.one_day_status']
       + COUNTS + ['dim_state.state_dashboard_link', 'dim_state.state_download_link'],
       10, 11, 13, 10, listen=SC, sorts=['dim_state.zone', 'dim_state.state_name'], total=True)
c.html('strip_zone_summary', 'page_ui.strip_zone_summary', 20, 0, 24, 1)
c.grid('zone_table', 'Zone summary', 'geo',
       ['dim_state.zone', 'dim_state.state_count'] + COUNTS
       + ['fact_state_snapshot.states_smt_completed', 'fact_state_snapshot.states_one_day_completed'],
       21, 0, 24, 4, listen=SC, sorts=['dim_state.zone'], total=True)
# Batch-wise, State-wise (Level 1)
c.html('bar_batch_statewise', 'page_ui.qbar_batch_statewise', 25, 0, 24, 1)
c.html('strip_pipeline', 'page_ui.strip_pipeline', 26, 0, 24, 2)
SBP = 'state_batch_pipeline.'
pipe_fields = ['dim_state.state_name', 'dim_state.zone', SBP + 'ongoing_batches', SBP + 'future_batches',
               SBP + 'enrolled_ongoing_future', SBP + 'trainer_names', SBP + 'co_trainer_names',
               SBP + 'attended_ongoing', SBP + 'next_batch_starts', SBP + 'last_batch_ended',
               SBP + 'pipeline_flag', SBP + 'view_batches_link']
c.grid('pipeline_table', 'Level 1: State summary', 'batch_pipeline', pipe_fields, 28, 0, 24, 9,
       listen={'Zone': 'dim_state.zone', 'State': 'dim_state.state_name',
               'Batch tab': SBP + 'batch_type_label', 'Pipeline': SBP + 'pipeline_flag'},
       sorts=['dim_state.zone', 'dim_state.state_name'], total=True, column_order=pipe_fields)
# Department-wise and Group-wise
c.html('bar_dept_group', 'page_ui.qbar_dept_group', 37, 0, 24, 1)
c.html('strip_department_table', 'page_ui.strip_dept_table_central', 38, 0, 12, 1)
c.html('strip_department_chart', 'page_ui.strip_dept_chart', 38, 12, 12, 1)
dept_section(c, 39, SC, national=True)
c.html('strip_group_table', 'page_ui.strip_group_table', 47, 0, 12, 1)
c.html('strip_group_chart', 'page_ui.strip_group_chart', 47, 12, 12, 1)
group_section(c, 48, SC)
# Activity trend
TR_C = dict(SC, **{'Trend view': 'monthly_activity.trend_mode'})
TREND2 = ['monthly_activity.month_month', 'monthly_activity.smt_trend', 'monthly_activity.one_day_trend']
c.html('bar_trend', 'page_ui.qbar_trend', 54, 0, 24, 1)
c.html('strip_trend', 'page_ui.strip_trend_central', 55, 0, 24, 2)
c.xy('trend_chart', 'Month-wise activity', 'looker_line', 'activity_trend', TREND2, 57, 0, 24, 7,
     listen=TR_C, sorts=['monthly_activity.month_month'], colors=TCOL2, extra=LINE_EXTRA)
c.html('strip_trend_table', 'page_ui.strip_trend_table', 64, 0, 10, 2)
c.html('strip_state_lines', 'page_ui.strip_state_lines', 64, 10, 14, 2)
c.grid('trend_table', 'Month-wise table', 'activity_trend', TREND2, 66, 0, 10, 7, listen=TR_C,
       sorts=['monthly_activity.month_month'], labels={'monthly_activity.month_month': 'Month'})
c.xy('state_lines_chart', 'One line per State/UT', 'looker_line', 'activity_trend',
     ['monthly_activity.month_month', 'dim_state.state_name', 'monthly_activity.state_line_value'],
     66, 10, 14, 7, listen=dict(TR_C, **{'State lines show': 'monthly_activity.trend_metric'}),
     pivots=['dim_state.state_name'], sorts=['monthly_activity.month_month', 'dim_state.state_name'],
     extra=dict(LINE_EXTRA, legend_position='right'))
# Target tracking
TG = dict(SC, **{'Target month': 'target_tracking.target_month'})
TT = 'target_tracking.'
c.html('bar_target', 'page_ui.qbar_target', 73, 0, 24, 1)
c.html('strip_target', 'page_ui.strip_target', 74, 0, 24, 2)
c.html('tile_target', TT + 'target_card', 76, 0, 6, 3, explore='targets', extra=[TT + 'selected_month'], listen=TG)
c.html('tile_actual', TT + 'actual_card', 76, 6, 6, 3, explore='targets', listen=TG)
c.html('tile_achievement', TT + 'achievement_card', 76, 12, 6, 3, explore='targets', extra=[TT + 'gap_total'], listen=TG)
c.html('tile_target_status', TT + 'status_counts_card', 76, 18, 6, 3, explore='targets',
       extra=[TT + 'states_not_achieved', TT + 'states_in_progress', TT + 'states_upcoming'], listen=TG)
c.html('strip_target_map', 'page_ui.strip_target_map', 79, 0, 11, 1)
c.html('strip_target_table', 'page_ui.strip_target_table', 79, 11, 13, 1)
c.region_map('target_map', 'Target status by State/UT', 'targets',
             ['dim_state.state_map_name', TT + 'map_value', TT + 'target_total', TT + 'actual_total'], 80, 0, 11, 9,
             listen=TG, colors=['#E53935', '#FDD835', '#43A047', '#BDBDBD'], quantize=True, clamp=(1, 4), legend=False)
c.grid('target_table', 'State-wise target table', 'targets',
       ['dim_state.state_name', 'dim_state.zone', 'dim_state.annexure_label', TT + 'target_status',
        TT + 'target_total', TT + 'actual_total', TT + 'gap_total'], 80, 11, 13, 9, listen=TG,
       sorts=[TT + 'target_status', 'dim_state.state_name'], total=True)
c.html('strip_zone_view', 'page_ui.strip_zone_view', 89, 0, 12, 1)
c.html('strip_destination', 'page_ui.strip_destination', 89, 12, 12, 1)
c.grid('zone_view', 'Zone view', 'targets',
       ['dim_state.zone', TT + 'states_achieved', TT + 'states_not_achieved', TT + 'states_in_progress', TT + 'states_upcoming'],
       90, 0, 12, 4, listen=TG, sorts=['dim_state.zone'], total=True)
c.html('tile_destination', TT + 'destination_card', 90, 12, 12, 4, explore='targets',
       extra=[TT + 'slt_required_total', TT + 'frontline_total', TT + 'target_changed_on'], listen=TG)
# Downloads
c.html('bar_downloads', 'page_ui.qbar_downloads', 94, 0, 24, 1)
c.html('downloads_panel', 'page_ui.downloads_central', 95, 0, 24, 4)
c.html('footer', 'page_ui.footer', 99, 0, 24, 1)

# =====================================================================
# BATCH LIST (Level 2 / batch calendar)
# =====================================================================
b = Dashboard('batch_list', 'Karmayogi Kartavya Karyakram – Batch list',
              'Karmayogi Kartavya Karyakram: ongoing and future batches of the blended programme with trainers and participant lists (Level 2). With no State chosen it is the national batch calendar.')
b.filter('Zone', 'batches', 'dim_state.zone', ui='button_toggles')
b.filter('State', 'batches', 'dim_state.state_name', listens=['Zone'])
b.filter('District', 'batches', 'dim_district.district_name', listens=['State'])
b.filter('Batch type', 'batches', 'batch_register.batch_type_label', multi=True, ui='checkboxes')
b.filter('Batch status', 'batches', 'batch_register.status', default='Ongoing,Future', multi=True, ui='checkboxes')
b.filter('Batch ID', 'batches', 'batch_register.batch_id', multi=True, ui='tag_list')
BL = {'Zone': 'dim_state.zone', 'State': 'dim_state.state_name', 'District': 'dim_district.district_name',
      'Batch type': 'batch_register.batch_type_label', 'Batch status': 'batch_register.status',
      'Batch ID': 'batch_register.batch_id'}
b.html('header', 'page_ui.header_batch_list', 0, 0, 24, 2)
b.html('page_bar', 'page_ui.pagebar_batch_list', 2, 0, 24, 2, viewer=True)
b.html('bar_batch_list', 'page_ui.qbar_batch_list', 4, 0, 24, 1)
b.html('batch_kpis', 'batch_register.batch_kpi_card', 5, 0, 24, 2, explore='batches',
       extra=['batch_register.future_batches', 'batch_register.completed_batches', 'batch_register.enrolled_total',
              'batch_register.attended_total'], listen=BL)
b.html('strip_batch_table', 'page_ui.strip_batch_table', 7, 0, 24, 1)
b.grid('batch_table', 'Batch list', 'batches', ['dim_state.state_name', 'dim_state.zone'] + BATCH_COLS,
       8, 0, 24, 10, listen=BL, sorts=['batch_register.start_date', 'dim_state.state_name'], limit=5000)
b.html('bar_batch_people', 'page_ui.qbar_batch_people', 18, 0, 24, 1)
b.html('strip_batch_people', 'page_ui.strip_batch_people', 19, 0, 24, 1)
PEOPLE_OF_BATCH = ['dim_state.state_name', 'batch_register.batch_id', 'batch_register.batch_name', 'batch_register.status',
                   'dim_person.person_id', 'dim_person.full_name', 'dim_person.designation', 'dim_person.department_label',
                   'dim_group.group_name', 'dim_person.mobile', 'dim_person.email', 'fact_batch_participant.attendance',
                   'fact_batch_participant.attendance_marked_date', 'fact_batch_participant.enrolled_date']
b.grid('batch_participants', 'List of participants', 'batch_participants', PEOPLE_OF_BATCH, 20, 0, 24, 9,
       listen=BL, sorts=['batch_register.batch_id', 'dim_person.full_name'], limit=5000)
b.html('footer', 'page_ui.footer', 29, 0, 24, 1)

# =====================================================================
# DOWNLOAD CENTRE
# =====================================================================
d = Dashboard('download_centre', 'Karmayogi Kartavya Karyakram – Download centre',
              'Karmayogi Kartavya Karyakram: individual data (SMT, Eligible SLT, One-Day Participant), batch data and the summary tables for the selected scope.')
d.filter('Zone', 'participants', 'dim_state.zone', ui='button_toggles')
d.filter('State', 'participants', 'dim_state.state_name', listens=['Zone'])
d.filter('District', 'participants', 'dim_district.district_name', listens=['State'])
d.filter('Department', 'participants', P + 'department_label', listens=['Zone', 'State'])
d.filter('Group', 'participants', 'dim_group.group_name')
d.filter('Participant type', 'participants', P + 'category', multi=True, ui='checkboxes')
d.filter('Batch status', 'batches', 'batch_register.status', default='Ongoing,Future', multi=True, ui='checkboxes')
PEOPLE_SCOPE = {'Zone': 'dim_state.zone', 'State': 'dim_state.state_name', 'District': 'dim_district.district_name',
                'Department': P + 'department_label', 'Group': 'dim_group.group_name'}
BASE_COLS = [P + 'person_id', P + 'full_name', P + 'designation', P + 'department_label', 'dim_group.group_name',
             'dim_state.state_name', 'dim_state.zone', 'dim_district.district_name', P + 'mobile', P + 'email']
TRAIN = {P + 'activity_date': 'Training date'}
d.html('header', 'page_ui.header_download_centre', 0, 0, 24, 2)
d.html('page_bar', 'page_ui.pagebar_download_centre', 2, 0, 24, 3, viewer=True)
d.html('bar_individual', 'page_ui.qbar_individual', 5, 0, 24, 1)
d.html('strip_all_individuals', 'page_ui.strip_all_individuals', 6, 0, 24, 1)
d.grid('all_individuals', 'All individuals', 'participants',
       [P + 'category'] + BASE_COLS + [P + 'mt_batch_id', P + 'mt_batch_date', P + 'batches_conducted',
                                       P + 'batch_ids_conducted', P + 'eligibility_met_date', P + 'one_day_batch_ids',
                                       P + 'activity_date'],
       7, 0, 24, 8, listen=dict(PEOPLE_SCOPE, **{'Participant type': P + 'category'}),
       sorts=[P + 'category', 'dim_state.state_name', 'dim_district.district_name', P + 'full_name'], limit=5000,
       labels=TRAIN)
for name, strip_field, code, extra_cols, r in [
        ('smt_data', 'strip_smt_data', 'SMT',
         [P + 'mt_batch_id', P + 'mt_batch_date', P + 'batches_conducted', P + 'batch_ids_conducted', P + 'activity_date'], 15),
        ('slt_data', 'strip_slt_data', 'SLT',
         [P + 'mt_batch_id', P + 'mt_batch_date', P + 'batches_conducted', P + 'batch_ids_conducted', P + 'eligibility_met_date'], 22),
        ('one_day_data', 'strip_one_day_data', 'ONE_DAY',
         [P + 'one_day_batch_ids', P + 'one_day_trainer_names', P + 'activity_date'], 29)]:
    d.html(f'strip_{name}', f'page_ui.{strip_field}', r, 0, 24, 1)
    d.grid(name, name.replace('_', ' '), 'participants', BASE_COLS + extra_cols, r + 1, 0, 24, 6,
           listen=PEOPLE_SCOPE, filters={P + 'category_code': code},
           sorts=['dim_state.state_name', 'dim_district.district_name', P + 'full_name'], limit=5000,
           labels=TRAIN if P + 'activity_date' in extra_cols else None)
BD = {'Zone': 'dim_state.zone', 'State': 'dim_state.state_name', 'District': 'dim_district.district_name',
      'Batch status': 'batch_register.status'}
d.html('bar_batch_data', 'page_ui.qbar_batch_data', 36, 0, 24, 1)
d.html('strip_batch_data', 'page_ui.strip_batch_data', 37, 0, 24, 1)
d.grid('batch_data', 'Batch data', 'batches', ['dim_state.state_name', 'dim_state.zone'] + BATCH_COLS, 38, 0, 24, 6,
       listen=BD, sorts=['batch_register.start_date', 'dim_state.state_name'], limit=5000)
d.html('strip_batch_data_people', 'page_ui.strip_batch_data_people', 44, 0, 24, 1)
d.grid('batch_data_participants', 'Participant list of each batch', 'batch_participants', PEOPLE_OF_BATCH,
       45, 0, 24, 6, listen=BD, sorts=['batch_register.batch_id', 'dim_person.full_name'], limit=5000)
# Summary
d.html('bar_summary', 'page_ui.qbar_summary', 51, 0, 24, 1)
d.html('strip_sum_tiles', 'page_ui.strip_sum_tiles', 52, 0, 24, 1)
d.html('summary_tiles', P + 'summary_counts_card', 53, 0, 24, 2, explore='geo',
       extra=[P + 'slt_count', P + 'one_day_count', P + 'individual_count'], listen=PEOPLE_SCOPE)
d.html('strip_sum_state', 'page_ui.strip_sum_state', 55, 0, 12, 1)
d.html('strip_sum_zone', 'page_ui.strip_sum_zone', 55, 12, 12, 1)
d.grid('sum_state', 'State-wise table', 'geo', ['dim_state.state_name', 'dim_state.zone', 'fact_state_snapshot.smt_status',
       'fact_state_snapshot.one_day_status'] + COUNTS, 56, 0, 12, 6, listen=PEOPLE_SCOPE,
       sorts=['dim_state.zone', 'dim_state.state_name'], total=True)
d.grid('sum_zone', 'Zone-wise table', 'geo', ['dim_state.zone', 'dim_state.state_count'] + COUNTS
       + ['fact_state_snapshot.states_smt_completed', 'fact_state_snapshot.states_one_day_completed'],
       56, 12, 12, 6, listen=PEOPLE_SCOPE, sorts=['dim_state.zone'], total=True)
d.html('strip_sum_district', 'page_ui.strip_sum_district', 62, 0, 12, 1)
d.html('strip_sum_department', 'page_ui.strip_sum_department', 62, 12, 12, 1)
d.grid('sum_district', 'District-wise table', 'geo', ['dim_state.state_name', 'dim_district.district_name'] + COUNTS,
       63, 0, 12, 7, listen=PEOPLE_SCOPE, sorts=['dim_state.state_name', 'dim_district.district_name'], total=True,
       limit=5000)
d.grid('sum_department', 'Department-wise table', 'participants', [P + 'department_label'] + COUNTS + [P + 'states_count'],
       63, 12, 12, 7, listen=PEOPLE_SCOPE, sorts=[P + 'one_day_count desc'], total=True, limit=5000)
d.html('strip_sum_group', 'page_ui.strip_sum_group', 70, 0, 12, 1)
d.html('strip_sum_month', 'page_ui.strip_sum_month', 70, 12, 12, 1)
d.grid('sum_group', 'Group-wise table', 'groups', ['dim_group.group_name'] + COUNTS, 71, 0, 12, 6,
       listen={'Zone': 'dim_state.zone', 'State': 'dim_state.state_name', 'Department': P + 'department_label',
               'Group': 'dim_group.group_name'}, sorts=['dim_group.group_name'], total=True)
d.grid('sum_month', 'Month-wise table', 'activity_trend',
       ['monthly_activity.month_month', 'monthly_activity.smt_monthly', 'monthly_activity.slt_monthly',
        'monthly_activity.one_day_monthly'], 71, 12, 12, 6,
       listen={'Zone': 'dim_state.zone', 'State': 'dim_state.state_name'},
       sorts=['monthly_activity.month_month'], total=True, labels={'monthly_activity.month_month': 'Month'})
d.html('strip_sum_pipeline', 'page_ui.strip_sum_pipeline', 77, 0, 12, 1)
d.html('strip_sum_target', 'page_ui.strip_sum_target', 77, 12, 12, 1)
d.grid('sum_pipeline', 'Batch summary', 'batch_pipeline',
       ['dim_state.state_name', 'dim_state.zone', SBP + 'batch_type_label', SBP + 'ongoing_batches', SBP + 'future_batches',
        SBP + 'enrolled_ongoing_future', SBP + 'attended_ongoing', SBP + 'next_batch_starts', SBP + 'last_batch_ended',
        SBP + 'pipeline_flag'], 78, 0, 12, 7, listen={'Zone': 'dim_state.zone', 'State': 'dim_state.state_name'},
       sorts=['dim_state.zone', 'dim_state.state_name', SBP + 'batch_type_label'], total=True)
d.grid('sum_target', 'Target table', 'targets',
       ['dim_state.state_name', 'dim_state.zone', 'dim_state.annexure_label', TT + 'month_label', TT + 'target_status',
        TT + 'target_total', TT + 'actual_total', TT + 'gap_total'], 78, 12, 12, 7,
       listen={'Zone': 'dim_state.zone', 'State': 'dim_state.state_name'},
       sorts=['dim_state.zone', 'dim_state.state_name'], total=True)
d.html('footer', 'page_ui.footer', 85, 0, 24, 1)

for dash in (c, s, b, d):
    rows, n = dash.dump(f'{OUTDIR}/{dash.name}.dashboard.lookml')
    print(f'{dash.name}: {n} tiles, {len(dash.filters)} filters, {rows} grid rows')
