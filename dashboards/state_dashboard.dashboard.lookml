---
- dashboard: state_dashboard
  title: Karmayogi Kartavya Karyakram – State Dashboard
  layout: newspaper
  preferred_viewer: dashboards-next
  crossfilter_enabled: false
  description: 'Karmayogi Kartavya Karyakram: State Master Trainers, Eligible State Lead Trainers and One-Day Participants of one State/UT (State records and iGOT online courses combined), every State/UT and All-India totals for comparison, and the three KKK online courses on iGOT.'
  tabs:
  - name: overview
    label: Overview
  - name: online
    label: Online courses (iGOT)
  - name: downloads
    label: Download data
  filters:
  - name: State
    title: State
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: dropdown_menu
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: geo
    listens_to_filters: []
    field: dim_state.state_name
  - name: District
    title: District
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: dropdown_menu
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: geo
    listens_to_filters:
    - State
    field: dim_district.district_name
  - name: Department
    title: Department
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: dropdown_menu
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: participants
    listens_to_filters:
    - State
    field: people_roster.department_label
  - name: Group
    title: Group
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: dropdown_menu
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: participants
    listens_to_filters: []
    field: dim_group.group_name
  - name: Online course
    title: Online course
    type: field_filter
    default_value: ''
    allow_multiple_values: true
    required: false
    ui_config:
      type: checkboxes
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    listens_to_filters: []
    field: online_enrolment.course_name
  - name: Course status
    title: Course status
    type: field_filter
    default_value: ''
    allow_multiple_values: true
    required: false
    ui_config:
      type: checkboxes
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    listens_to_filters: []
    field: online_enrolment.status
  - name: District map shows
    title: District map shows
    type: field_filter
    default_value: smt
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: geo
    listens_to_filters: []
    field: people_roster.district_map_metric
  - name: Trend view
    title: Trend view
    type: field_filter
    default_value: monthly
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    listens_to_filters: []
    field: monthly_activity.trend_mode
  elements:
  - name: header_overview
    title: header_overview
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_state_dashboard
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 0
    col: 0
    width: 24
    height: 2
    tab_name: overview
  - name: page_bar
    title: page_bar
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.pagebar_state
    - viewer.role_label
    - viewer.accessible_states
    - viewer.is_national_flag
    - viewer.signed_in_email
    - viewer.accessible_state_count
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
    row: 2
    col: 0
    width: 24
    height: 3
    tab_name: overview
  - name: tile_smt
    title: tile_smt
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - people_roster.smt_card
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: &id001
      State: dim_state.state_name
    row: 5
    col: 0
    width: 8
    height: 3
    tab_name: overview
  - name: tile_slt
    title: tile_slt
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - people_roster.slt_card
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id001
    row: 5
    col: 8
    width: 8
    height: 3
    tab_name: overview
  - name: tile_one_day
    title: tile_one_day
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - people_roster.one_day_card
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id001
    row: 5
    col: 16
    width: 8
    height: 3
    tab_name: overview
  - name: bar_all_states
    title: bar_all_states
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_all_states
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 8
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: tile_india_smt
    title: tile_india_smt
    model: karmayogi_kartavya_karyakram
    explore: all_states
    type: single_value
    fields:
    - state_summary.india_smt_card
    - state_summary.states_with_smt
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: &id002
      State: state_summary.selected_state
    row: 9
    col: 0
    width: 8
    height: 3
    tab_name: overview
  - name: tile_india_one_day
    title: tile_india_one_day
    model: karmayogi_kartavya_karyakram
    explore: all_states
    type: single_value
    fields:
    - state_summary.india_one_day_card
    - state_summary.states_with_one_day
    - state_summary.one_day_batches_total
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id002
    row: 9
    col: 8
    width: 8
    height: 3
    tab_name: overview
  - name: tile_state_share
    title: tile_state_share
    model: karmayogi_kartavya_karyakram
    explore: all_states
    type: single_value
    fields:
    - state_summary.share_card
    - state_summary.selected_name
    - state_summary.selected_smt_share
    - state_summary.selected_one_day_share
    - state_summary.selected_smt_rank
    - state_summary.selected_one_day_rank
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id002
    row: 9
    col: 16
    width: 8
    height: 3
    tab_name: overview
  - name: strip_all_states_table
    title: strip_all_states_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_all_states_table
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 12
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: all_states_table
    title: All States/UTs
    model: karmayogi_kartavya_karyakram
    explore: all_states
    type: looker_grid
    fields: &id003
    - state_summary.state_label
    - dim_state.zone
    - state_summary.smt_total
    - state_summary.smt_rank
    - state_summary.slt_total
    - state_summary.one_day_total
    - state_summary.one_day_rank
    - state_summary.one_day_batches_total
    - state_summary.smt_batches_total
    sorts:
    - state_summary.smt_total desc
    - state_summary.state_label
    limit: 500
    total: true
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: true
    show_row_totals: false
    column_order: *id003
    title_hidden: true
    listen: *id002
    row: 13
    col: 0
    width: 24
    height: 9
    tab_name: overview
  - name: bar_district
    title: bar_district
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_district
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 22
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: strip_district_map
    title: strip_district_map
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_district_map
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 23
    col: 0
    width: 12
    height: 2
    tab_name: overview
  - name: strip_district_table
    title: strip_district_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_district_table
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 23
    col: 12
    width: 12
    height: 2
    tab_name: overview
  - name: district_map
    title: District map
    model: karmayogi_kartavya_karyakram
    explore: district_map
    type: looker_google_map
    fields:
    - district_region.map_key
    - people_roster.district_map_count
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    limit: 5000
    map_plot_mode: points
    heatmap_gridlines: false
    heatmap_gridlines_empty: false
    heatmap_opacity: 0.85
    show_region_field: true
    draw_map_labels_above_data: true
    map_tile_provider: light
    map_position: fit_data
    map_scale_indicator: 'off'
    map_pannable: true
    map_zoomable: true
    map_marker_type: circle
    map_marker_icon_name: default
    map_marker_radius_mode: proportional_value
    map_marker_units: meters
    map_marker_proportional_scale_type: linear
    map_marker_color_mode: fixed
    show_view_names: false
    reverse_map_value_colors: false
    show_legend: true
    quantize_map_value_colors: false
    map_value_colors:
    - '#EEEEEE'
    - '#C6DBEF'
    - '#6BAED6'
    - '#08519C'
    map_value_scale_clamp_min: 0
    title_hidden: true
    listen:
      State: dim_state.state_name
      District map shows: people_roster.district_map_metric
    row: 25
    col: 0
    width: 12
    height: 10
    tab_name: overview
  - name: district_table
    title: District-wise table
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: looker_grid
    fields:
    - dim_district.district_name
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    sorts:
    - dim_district.district_name
    limit: 500
    total: true
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: true
    show_row_totals: false
    series_labels:
      dim_district.district_name: District
    title_hidden: true
    listen:
      State: dim_state.state_name
      District: dim_district.district_name
    row: 25
    col: 12
    width: 12
    height: 9
    tab_name: overview
  - name: district_check
    title: district_check
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: single_value
    fields:
    - people_roster.dq_note
    - viewer.is_cbc_admin_flag
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id001
    row: 34
    col: 12
    width: 12
    height: 1
    tab_name: overview
  - name: bar_department
    title: bar_department
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_department
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 35
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: strip_department_table
    title: strip_department_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_dept_table
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 36
    col: 0
    width: 12
    height: 1
    tab_name: overview
  - name: strip_department_chart
    title: strip_department_chart
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_dept_chart
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 36
    col: 12
    width: 12
    height: 1
    tab_name: overview
  - name: department_table
    title: Department-wise table
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_grid
    fields:
    - people_roster.department_label
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    sorts:
    - people_roster.one_day_count desc
    limit: 500
    total: true
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: true
    show_row_totals: false
    title_hidden: true
    listen: *id001
    row: 37
    col: 0
    width: 12
    height: 8
    tab_name: overview
  - name: department_chart
    title: Top 10 departments
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_bar
    fields:
    - department_rank.department_bucket
    - people_roster.smt_by_department
    - people_roster.slt_by_department
    - people_roster.one_day_by_department
    sorts:
    - department_rank.department_bucket
    limit: 500
    x_axis_gridlines: false
    y_axis_gridlines: false
    show_view_names: false
    show_y_axis_labels: true
    show_y_axis_ticks: true
    show_x_axis_label: false
    show_x_axis_ticks: true
    y_axis_scale_mode: linear
    x_axis_reversed: false
    y_axis_reversed: false
    plot_size_by_field: false
    trellis: ''
    stacking: ''
    limit_displayed_rows: false
    legend_position: center
    show_legend: true
    label_density: 25
    x_axis_scale: auto
    y_axis_combined: true
    ordering: none
    show_null_labels: false
    show_totals_labels: false
    show_silhouette: false
    totals_color: '#808080'
    font_size: '12'
    series_colors:
      people_roster.smt_by_department: '#0B3A75'
      people_roster.slt_by_department: '#F0961E'
      people_roster.one_day_by_department: '#00897B'
    show_value_labels: true
    column_spacing_ratio: 0.3
    title_hidden: true
    listen:
      State: department_rank.scope_state
    row: 37
    col: 12
    width: 12
    height: 8
    tab_name: overview
  - name: bar_group
    title: bar_group
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_group
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 45
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: strip_group_table
    title: strip_group_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_group_table
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 46
    col: 0
    width: 12
    height: 1
    tab_name: overview
  - name: strip_group_chart
    title: strip_group_chart
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_group_chart
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 46
    col: 12
    width: 12
    height: 1
    tab_name: overview
  - name: group_table
    title: Group-wise table
    model: karmayogi_kartavya_karyakram
    explore: groups
    type: looker_grid
    fields:
    - dim_group.group_name
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    sorts:
    - dim_group.group_name
    limit: 500
    total: true
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: true
    show_row_totals: false
    title_hidden: true
    listen: *id001
    row: 47
    col: 0
    width: 12
    height: 6
    tab_name: overview
  - name: group_chart
    title: Group-wise chart
    model: karmayogi_kartavya_karyakram
    explore: groups
    type: looker_column
    fields:
    - dim_group.group_name
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    sorts:
    - dim_group.group_name
    limit: 500
    x_axis_gridlines: false
    y_axis_gridlines: false
    show_view_names: false
    show_y_axis_labels: true
    show_y_axis_ticks: true
    show_x_axis_label: false
    show_x_axis_ticks: true
    y_axis_scale_mode: linear
    x_axis_reversed: false
    y_axis_reversed: false
    plot_size_by_field: false
    trellis: ''
    stacking: ''
    limit_displayed_rows: false
    legend_position: center
    show_legend: true
    label_density: 25
    x_axis_scale: auto
    y_axis_combined: true
    ordering: none
    show_null_labels: false
    show_totals_labels: false
    show_silhouette: false
    totals_color: '#808080'
    font_size: '12'
    series_colors:
      people_roster.smt_count: '#0B3A75'
      people_roster.slt_count: '#F0961E'
      people_roster.one_day_count: '#00897B'
    series_labels:
      people_roster.smt_count: SMTs
      people_roster.slt_count: Eligible SLTs
      people_roster.one_day_count: One-Day Participants
    show_value_labels: true
    column_spacing_ratio: 0.3
    title_hidden: true
    listen: *id001
    row: 47
    col: 12
    width: 12
    height: 6
    tab_name: overview
  - name: bar_trend
    title: bar_trend
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_trend
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 53
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: strip_trend
    title: strip_trend
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_trend_state
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 54
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: trend_chart
    title: Month-wise activity
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_line
    fields: &id004
    - monthly_activity.month_month
    - monthly_activity.smt_trend
    - monthly_activity.slt_trend
    - monthly_activity.one_day_trend
    sorts:
    - monthly_activity.month_month
    limit: 500
    x_axis_gridlines: false
    y_axis_gridlines: true
    show_view_names: false
    show_y_axis_labels: true
    show_y_axis_ticks: true
    show_x_axis_label: false
    show_x_axis_ticks: true
    y_axis_scale_mode: linear
    x_axis_reversed: false
    y_axis_reversed: false
    plot_size_by_field: false
    trellis: ''
    stacking: ''
    limit_displayed_rows: false
    legend_position: center
    show_legend: true
    label_density: 25
    x_axis_scale: ordinal
    y_axis_combined: true
    ordering: none
    show_null_labels: false
    show_totals_labels: false
    show_silhouette: false
    totals_color: '#808080'
    font_size: '12'
    series_colors:
      monthly_activity.smt_trend: '#0B3A75'
      monthly_activity.slt_trend: '#F0961E'
      monthly_activity.one_day_trend: '#00897B'
    point_style: circle
    show_value_labels: false
    interpolation: linear
    show_null_points: true
    title_hidden: true
    listen: &id005
      State: dim_state.state_name
      Trend view: monthly_activity.trend_mode
    row: 55
    col: 0
    width: 24
    height: 7
    tab_name: overview
  - name: strip_trend_table
    title: strip_trend_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_trend_table
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 62
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: trend_table
    title: Month-wise table
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_grid
    fields: *id004
    sorts:
    - monthly_activity.month_month
    limit: 500
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: false
    show_row_totals: false
    series_labels:
      monthly_activity.month_month: Month
    title_hidden: true
    listen: *id005
    row: 63
    col: 0
    width: 24
    height: 6
    tab_name: overview
  - name: footer_overview
    title: footer_overview
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.footer
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 69
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: header_downloads
    title: header_downloads
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_state_dashboard
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 0
    col: 0
    width: 24
    height: 2
    tab_name: downloads
  - name: bar_downloads
    title: bar_downloads
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_downloads
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 2
    col: 0
    width: 24
    height: 1
    tab_name: downloads
  - name: strip_downloads
    title: strip_downloads
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_downloads_state
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen:
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
    row: 3
    col: 0
    width: 24
    height: 2
    tab_name: downloads
  - name: strip_smt_data
    title: strip_smt_data
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_smt_data
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 5
    col: 0
    width: 24
    height: 1
    tab_name: downloads
  - name: smt_data
    title: smt data
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_grid
    fields:
    - people_roster.person_id
    - people_roster.full_name
    - people_roster.designation
    - people_roster.department_label
    - dim_group.group_name
    - people_roster.source_label
    - dim_state.state_name
    - dim_state.zone
    - dim_district.district_name
    - people_roster.mobile
    - people_roster.email
    - people_roster.mt_batch_id
    - people_roster.mt_batch_date
    - people_roster.batches_conducted
    - people_roster.batch_ids_conducted
    - people_roster.activity_date
    filters:
      people_roster.category_code: SMT
    sorts:
    - dim_state.state_name
    - dim_district.district_name
    - people_roster.full_name
    limit: 5000
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: false
    show_row_totals: false
    series_labels: &id007
      people_roster.activity_date: Training date
    title_hidden: true
    listen: &id006
      State: dim_state.state_name
      District: dim_district.district_name
      Department: people_roster.department_label
      Group: dim_group.group_name
    row: 6
    col: 0
    width: 24
    height: 6
    tab_name: downloads
  - name: strip_slt_data
    title: strip_slt_data
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_slt_data
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 12
    col: 0
    width: 24
    height: 1
    tab_name: downloads
  - name: slt_data
    title: slt data
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_grid
    fields:
    - people_roster.person_id
    - people_roster.full_name
    - people_roster.designation
    - people_roster.department_label
    - dim_group.group_name
    - people_roster.source_label
    - dim_state.state_name
    - dim_state.zone
    - dim_district.district_name
    - people_roster.mobile
    - people_roster.email
    - people_roster.mt_batch_id
    - people_roster.mt_batch_date
    - people_roster.batches_conducted
    - people_roster.batch_ids_conducted
    - people_roster.eligibility_met_date
    filters:
      people_roster.category_code: SLT
    sorts:
    - dim_state.state_name
    - dim_district.district_name
    - people_roster.full_name
    limit: 5000
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: false
    show_row_totals: false
    title_hidden: true
    listen: *id006
    row: 13
    col: 0
    width: 24
    height: 6
    tab_name: downloads
  - name: strip_one_day_data
    title: strip_one_day_data
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_one_day_data
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 19
    col: 0
    width: 24
    height: 1
    tab_name: downloads
  - name: one_day_data
    title: one day data
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_grid
    fields:
    - people_roster.person_id
    - people_roster.full_name
    - people_roster.designation
    - people_roster.department_label
    - dim_group.group_name
    - people_roster.source_label
    - dim_state.state_name
    - dim_state.zone
    - dim_district.district_name
    - people_roster.mobile
    - people_roster.email
    - people_roster.one_day_batch_ids
    - people_roster.one_day_trainer_names
    - people_roster.activity_date
    filters:
      people_roster.category_code: ONE_DAY
    sorts:
    - dim_state.state_name
    - dim_district.district_name
    - people_roster.full_name
    limit: 5000
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: false
    show_row_totals: false
    series_labels: *id007
    title_hidden: true
    listen: *id006
    row: 20
    col: 0
    width: 24
    height: 6
    tab_name: downloads
  - name: footer_downloads
    title: footer_downloads
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.footer
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 26
    col: 0
    width: 24
    height: 1
    tab_name: downloads
  - name: header_batches
    title: header_batches
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_state_dashboard
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 0
    col: 0
    width: 24
    height: 2
    tab_name: online
  - name: bar_online
    title: bar_online
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_online
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 2
    col: 0
    width: 24
    height: 1
    tab_name: online
  - name: strip_online
    title: strip_online
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_online
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 3
    col: 0
    width: 24
    height: 2
    tab_name: online
  - name: card_smt_course
    title: card_smt_course
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    type: single_value
    fields:
    - online_enrolment.course_card
    - online_enrolment.course_title
    - online_enrolment.in_progress_count
    - online_enrolment.completed_count
    - online_enrolment.certified_count
    - online_enrolment.completion_rate
    - online_enrolment.passed_share
    - online_enrolment.avg_rating
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: &id008
      State: dim_state.state_name
      Group: dim_group.group_name
      Course status: online_enrolment.status
    row: 5
    col: 0
    width: 8
    height: 4
    tab_name: online
    filters:
      online_enrolment.course_code: SMT
  - name: card_one_day_course
    title: card_one_day_course
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    type: single_value
    fields:
    - online_enrolment.course_card
    - online_enrolment.course_title
    - online_enrolment.in_progress_count
    - online_enrolment.completed_count
    - online_enrolment.certified_count
    - online_enrolment.completion_rate
    - online_enrolment.passed_share
    - online_enrolment.avg_rating
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id008
    row: 5
    col: 8
    width: 8
    height: 4
    tab_name: online
    filters:
      online_enrolment.course_code: ONE_DAY
  - name: card_mt_course
    title: card_mt_course
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    type: single_value
    fields:
    - online_enrolment.course_card
    - online_enrolment.course_title
    - online_enrolment.in_progress_count
    - online_enrolment.completed_count
    - online_enrolment.certified_count
    - online_enrolment.completion_rate
    - online_enrolment.passed_share
    - online_enrolment.avg_rating
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id008
    row: 5
    col: 16
    width: 8
    height: 4
    tab_name: online
    filters:
      online_enrolment.course_code: MT_PROGRAMME
  - name: strip_online_coverage
    title: strip_online_coverage
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_online_coverage
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 9
    col: 0
    width: 11
    height: 1
    tab_name: online
  - name: strip_online_trend
    title: strip_online_trend
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_online_trend
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 9
    col: 11
    width: 13
    height: 1
    tab_name: online
  - name: online_coverage
    title: Counted from
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_grid
    fields:
    - people_roster.category
    - people_roster.source_label
    - people_roster.individual_count
    filters:
      people_roster.category_code: SMT,ONE_DAY
    sorts:
    - people_roster.category
    - people_roster.source_label
    limit: 500
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: false
    show_row_totals: true
    title_hidden: true
    listen:
      State: dim_state.state_name
      Group: dim_group.group_name
    pivots:
    - people_roster.source_label
    series_labels:
      people_roster.category: Counted as
      people_roster.individual_count: Officials
    row: 10
    col: 0
    width: 11
    height: 6
    tab_name: online
  - name: online_trend
    title: Online completions by month
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    type: looker_column
    fields:
    - online_enrolment.completed_month
    - online_enrolment.course_name
    - online_enrolment.completed_count
    pivots:
    - online_enrolment.course_name
    filters:
      online_enrolment.completed_month: NOT NULL
    sorts:
    - online_enrolment.completed_month
    - online_enrolment.course_name
    limit: 500
    x_axis_gridlines: false
    y_axis_gridlines: false
    show_view_names: false
    show_y_axis_labels: true
    show_y_axis_ticks: true
    show_x_axis_label: false
    show_x_axis_ticks: true
    y_axis_scale_mode: linear
    x_axis_reversed: false
    y_axis_reversed: false
    plot_size_by_field: false
    trellis: ''
    stacking: normal
    limit_displayed_rows: false
    legend_position: center
    show_legend: true
    label_density: 25
    x_axis_scale: auto
    y_axis_combined: true
    ordering: none
    show_null_labels: false
    show_totals_labels: false
    show_silhouette: false
    totals_color: '#808080'
    font_size: '12'
    show_value_labels: false
    x_axis_label: Month
    title_hidden: true
    listen: &id010
      State: dim_state.state_name
      Group: dim_group.group_name
      Online course: online_enrolment.course_name
      Course status: online_enrolment.status
    series_colors:
      State Master Trainer course - online_enrolment.completed_count: '#0B3A75'
      One-Day Participants course - online_enrolment.completed_count: '#F0961E'
      Master Trainers Training Programme - online_enrolment.completed_count: '#00897B'
    row: 10
    col: 11
    width: 13
    height: 6
    tab_name: online
  - name: strip_online_people
    title: strip_online_people
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_online_people
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 16
    col: 0
    width: 24
    height: 1
    tab_name: online
  - name: online_people
    title: Officials on the online courses
    model: karmayogi_kartavya_karyakram
    explore: online_courses
    type: looker_grid
    fields: &id009
    - online_enrolment.full_name
    - online_enrolment.user_id
    - online_enrolment.designation
    - online_enrolment.organisation
    - dim_group.group_name
    - online_enrolment.course_name
    - online_enrolment.status
    - online_enrolment.progress_pct
    - online_enrolment.enrolled_date
    - online_enrolment.completed_date
    - online_enrolment.has_certificate
    - online_enrolment.assessment_result
    - online_enrolment.score_pct
    - online_enrolment.rating
    - online_enrolment.in_state_list
    - online_enrolment.state_source
    sorts:
    - online_enrolment.completed_date desc
    - online_enrolment.full_name
    limit: 5000
    show_view_names: false
    show_row_numbers: false
    transpose: false
    truncate_text: true
    hide_totals: false
    hide_row_totals: false
    size_to_fit: true
    table_theme: white
    limit_displayed_rows: false
    enable_conditional_formatting: false
    header_text_alignment: center
    header_font_size: '13'
    rows_font_size: '12'
    header_font_color: '#0B3A75'
    header_background_color: '#E3F2FD'
    show_totals: false
    show_row_totals: false
    series_labels:
      dim_group.group_name: Group
    column_order: *id009
    title_hidden: true
    listen: *id010
    row: 17
    col: 0
    width: 24
    height: 10
    tab_name: online
  - name: footer_batches
    title: footer_batches
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.footer
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 27
    col: 0
    width: 24
    height: 1
    tab_name: online
