---
- dashboard: cbc_central_dashboard
  title: Karmayogi Kartavya Karyakram – CBC Central Dashboard
  layout: newspaper
  preferred_viewer: dashboards-next
  crossfilter_enabled: false
  description: 'Karmayogi Kartavya Karyakram: one national page for all 36 States/UTs. Every number equals the sum of the State Dashboards beneath it.'
  tabs:
  - name: overview
    label: Overview
  - name: batches
    label: Batches and feedback
  - name: downloads
    label: Download data
  filters:
  - name: Zone
    title: Zone
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: geo
    listens_to_filters: []
    field: dim_state.zone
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
    listens_to_filters:
    - Zone
    field: dim_state.state_name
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
    - Zone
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
  - name: State map shows
    title: State map shows
    type: field_filter
    default_value: overall
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: geo
    listens_to_filters: []
    field: fact_state_snapshot.state_map_metric
  - name: Batch tab
    title: Batch tab
    type: field_filter
    default_value: State Master Trainer batch
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: batch_pipeline
    listens_to_filters: []
    field: state_batch_pipeline.batch_type_label
  - name: Pipeline
    title: Pipeline
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: batch_pipeline
    listens_to_filters: []
    field: state_batch_pipeline.pipeline_flag
  - name: Batch status
    title: Batch status
    type: field_filter
    default_value: Ongoing,Future
    allow_multiple_values: true
    required: false
    ui_config:
      type: checkboxes
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: batches
    listens_to_filters: []
    field: batch_register.status
  - name: Batch ID
    title: Batch ID
    type: field_filter
    default_value: ''
    allow_multiple_values: false
    required: false
    ui_config:
      type: dropdown_menu
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: batches
    listens_to_filters:
    - Zone
    - State
    field: batch_register.batch_id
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
  - name: State lines show
    title: State lines show
    type: field_filter
    default_value: smt
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    listens_to_filters: []
    field: monthly_activity.trend_metric
  - name: Target month
    title: Target month
    type: field_filter
    default_value: current
    allow_multiple_values: false
    required: false
    ui_config:
      type: button_toggles
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: targets
    listens_to_filters: []
    field: target_tracking.target_month
  elements:
  - name: header_overview
    title: header_overview
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_cbc_central_dashboard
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
    - page_ui.pagebar_central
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
      Zone: page_ui.f_zone
      State: page_ui.f_state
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
    - people_roster.smt_card_national
    - people_roster.states_with_smt
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: &id001
      Zone: dim_state.zone
      State: dim_state.state_name
    row: 5
    col: 0
    width: 6
    height: 3
    tab_name: overview
  - name: tile_slt
    title: tile_slt
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - people_roster.slt_card_national
    - people_roster.states_with_slt
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id001
    row: 5
    col: 6
    width: 6
    height: 3
    tab_name: overview
  - name: tile_one_day
    title: tile_one_day
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - people_roster.one_day_card_national
    - people_roster.states_with_one_day
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id001
    row: 5
    col: 12
    width: 6
    height: 3
    tab_name: overview
  - name: tile_states_covered
    title: tile_states_covered
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - fact_state_snapshot.states_covered_card
    - fact_state_snapshot.states_one_day_completed
    - dim_state.state_count
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id001
    row: 5
    col: 18
    width: 6
    height: 3
    tab_name: overview
  - name: bar_statewise
    title: bar_statewise
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_statewise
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
  - name: strip_state_map
    title: strip_state_map
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_state_map
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen:
      State map shows: page_ui.f_state_map
    row: 9
    col: 0
    width: 11
    height: 2
    tab_name: overview
  - name: strip_state_table
    title: strip_state_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_state_table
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
    height: 2
    tab_name: overview
  - name: state_map
    title: India map
    model: karmayogi_kartavya_karyakram
    explore: india_map
    type: looker_geo_choropleth
    fields:
    - map_region.region
    - map_region.status_colour
    limit: 5000
    map: auto
    map_projection: mercator
    show_view_names: false
    quantize_colors: true
    colors:
    - '#E53935'
    - '#FDD835'
    - '#43A047'
    empty_color: '#E0E0E0'
    outer_border_color: '#FFFFFF'
    inner_border_color: '#FFFFFF'
    outer_border_width: 0
    inner_border_width: 0.8
    title_hidden: true
    listen:
      Zone: map_region.zone_scope
      State: map_region.state_scope
      State map shows: fact_state_snapshot.state_map_metric
    row: 11
    col: 0
    width: 11
    height: 10
    tab_name: overview
  - name: state_table
    title: State-wise table
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_state.zone
    - fact_state_snapshot.smt_status
    - fact_state_snapshot.one_day_status
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    - dim_state.state_dashboard_link
    sorts:
    - dim_state.zone
    - dim_state.state_name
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
    row: 11
    col: 11
    width: 13
    height: 10
    tab_name: overview
  - name: strip_zone_summary
    title: strip_zone_summary
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_zone_summary
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 21
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: zone_table
    title: Zone summary
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: looker_grid
    fields:
    - dim_state.zone
    - dim_state.state_count
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    - fact_state_snapshot.states_smt_completed
    - fact_state_snapshot.states_one_day_completed
    sorts:
    - dim_state.zone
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
    row: 22
    col: 0
    width: 24
    height: 4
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
    row: 26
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
    - page_ui.strip_dept_table_central
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 27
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
    row: 27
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
    - people_roster.states_count
    sorts:
    - people_roster.one_day_count desc
    limit: 500
    total: true
    dynamic_fields:
    - table_calculation: smt_share
      label: SMT share
      expression: ${people_roster.smt_count} / ${people_roster.smt_count:total}
      value_format_name: percent_1
      _kind_hint: measure
      _type_hint: number
    - table_calculation: slt_share
      label: Eligible SLT share
      expression: ${people_roster.slt_count} / ${people_roster.slt_count:total}
      value_format_name: percent_1
      _kind_hint: measure
      _type_hint: number
    - table_calculation: one_day_share
      label: One-Day share
      expression: ${people_roster.one_day_count} / ${people_roster.one_day_count:total}
      value_format_name: percent_1
      _kind_hint: measure
      _type_hint: number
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
    column_order:
    - people_roster.department_label
    - people_roster.smt_count
    - smt_share
    - people_roster.slt_count
    - slt_share
    - people_roster.one_day_count
    - one_day_share
    - people_roster.states_count
    title_hidden: true
    listen: *id001
    row: 28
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
      Zone: department_rank.scope_zone
      State: department_rank.scope_state
    row: 28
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
    row: 36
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
    row: 37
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
    row: 37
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
    row: 38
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
    row: 38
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
    row: 44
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
    - page_ui.strip_trend_central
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
  - name: trend_chart
    title: Month-wise activity
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_line
    fields: &id002
    - monthly_activity.month_month
    - monthly_activity.smt_trend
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
      monthly_activity.one_day_trend: '#00897B'
    point_style: circle
    show_value_labels: false
    interpolation: linear
    show_null_points: true
    title_hidden: true
    listen: &id003
      Zone: dim_state.zone
      State: dim_state.state_name
      Trend view: monthly_activity.trend_mode
    row: 46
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
    row: 53
    col: 0
    width: 10
    height: 1
    tab_name: overview
  - name: strip_state_lines
    title: strip_state_lines
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_state_lines
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 53
    col: 10
    width: 14
    height: 1
    tab_name: overview
  - name: trend_table
    title: Month-wise table
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_grid
    fields: *id002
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
    listen: *id003
    row: 54
    col: 0
    width: 10
    height: 7
    tab_name: overview
  - name: state_lines_chart
    title: One line per State/UT
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_line
    fields:
    - monthly_activity.month_month
    - dim_state.state_name
    - monthly_activity.state_line_value
    pivots:
    - dim_state.state_name
    sorts:
    - monthly_activity.month_month
    - dim_state.state_name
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
    legend_position: right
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
    point_style: circle
    show_value_labels: false
    interpolation: linear
    show_null_points: true
    title_hidden: true
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      Trend view: monthly_activity.trend_mode
      State lines show: monthly_activity.trend_metric
    row: 54
    col: 10
    width: 14
    height: 7
    tab_name: overview
  - name: bar_target
    title: bar_target
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_target
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 61
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: strip_target
    title: strip_target
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_target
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
    height: 2
    tab_name: overview
  - name: tile_target
    title: tile_target
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: single_value
    fields:
    - target_tracking.target_card
    - target_tracking.selected_month
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: &id004
      Zone: dim_state.zone
      State: dim_state.state_name
      Target month: target_tracking.target_month
    row: 64
    col: 0
    width: 6
    height: 3
    tab_name: overview
  - name: tile_actual
    title: tile_actual
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: single_value
    fields:
    - target_tracking.actual_card
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id004
    row: 64
    col: 6
    width: 6
    height: 3
    tab_name: overview
  - name: tile_achievement
    title: tile_achievement
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: single_value
    fields:
    - target_tracking.achievement_card
    - target_tracking.gap_total
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id004
    row: 64
    col: 12
    width: 6
    height: 3
    tab_name: overview
  - name: tile_target_status
    title: tile_target_status
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: single_value
    fields:
    - target_tracking.status_counts_card
    - target_tracking.states_not_achieved
    - target_tracking.states_in_progress
    - target_tracking.states_upcoming
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id004
    row: 64
    col: 18
    width: 6
    height: 3
    tab_name: overview
  - name: strip_target_map
    title: strip_target_map
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_target_map
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 67
    col: 0
    width: 11
    height: 1
    tab_name: overview
  - name: strip_target_table
    title: strip_target_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_target_table
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 67
    col: 11
    width: 13
    height: 1
    tab_name: overview
  - name: target_map
    title: Target status by State/UT
    model: karmayogi_kartavya_karyakram
    explore: india_map
    type: looker_geo_choropleth
    fields:
    - map_region.region
    - map_region.target_colour
    limit: 5000
    map: auto
    map_projection: mercator
    show_view_names: false
    quantize_colors: true
    colors:
    - '#E53935'
    - '#FDD835'
    - '#43A047'
    empty_color: '#E0E0E0'
    outer_border_color: '#FFFFFF'
    inner_border_color: '#FFFFFF'
    outer_border_width: 0
    inner_border_width: 0.8
    title_hidden: true
    listen:
      Zone: map_region.zone_scope
      State: map_region.state_scope
      Target month: target_tracking.target_month
    row: 68
    col: 0
    width: 11
    height: 9
    tab_name: overview
  - name: target_table
    title: State-wise target table
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_state.zone
    - dim_state.annexure_label
    - target_tracking.target_status
    - target_tracking.target_total
    - target_tracking.actual_total
    - target_tracking.gap_total
    sorts:
    - target_tracking.target_status
    - dim_state.state_name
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
    listen: *id004
    row: 68
    col: 11
    width: 13
    height: 9
    tab_name: overview
  - name: strip_zone_view
    title: strip_zone_view
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_zone_view
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 77
    col: 0
    width: 12
    height: 1
    tab_name: overview
  - name: strip_destination
    title: strip_destination
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_destination
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 77
    col: 12
    width: 12
    height: 1
    tab_name: overview
  - name: zone_view
    title: Zone view
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: looker_grid
    fields:
    - dim_state.zone
    - target_tracking.states_achieved
    - target_tracking.states_not_achieved
    - target_tracking.states_in_progress
    - target_tracking.states_upcoming
    sorts:
    - dim_state.zone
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
    listen: *id004
    row: 78
    col: 0
    width: 12
    height: 4
    tab_name: overview
  - name: tile_destination
    title: tile_destination
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: single_value
    fields:
    - target_tracking.destination_card
    - target_tracking.slt_required_total
    - target_tracking.frontline_total
    - target_tracking.target_changed_on
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id004
    row: 78
    col: 12
    width: 12
    height: 4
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
    row: 82
    col: 0
    width: 24
    height: 1
    tab_name: overview
  - name: header_batches
    title: header_batches
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_cbc_central_dashboard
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
    tab_name: batches
  - name: bar_batch_statewise
    title: bar_batch_statewise
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_batch_statewise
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
    tab_name: batches
  - name: strip_pipeline
    title: strip_pipeline
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_pipeline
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
    height: 1
    tab_name: batches
  - name: pipeline_table
    title: 'Level 1: State summary'
    model: karmayogi_kartavya_karyakram
    explore: batch_pipeline
    type: looker_grid
    fields: &id005
    - dim_state.state_name
    - dim_state.zone
    - batch_register.ongoing_batches
    - batch_register.future_batches
    - state_batch_pipeline.enrolled_ongoing_future
    - state_batch_pipeline.trainer_names
    - state_batch_pipeline.co_trainer_names
    - state_batch_pipeline.attended_ongoing
    - state_batch_pipeline.next_batch_starts
    - state_batch_pipeline.last_batch_ended
    - state_batch_pipeline.pipeline_flag
    sorts:
    - dim_state.zone
    - dim_state.state_name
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
    column_order: *id005
    title_hidden: true
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      Batch tab: state_batch_pipeline.batch_type_label
      Pipeline: state_batch_pipeline.pipeline_flag
    row: 4
    col: 0
    width: 24
    height: 9
    tab_name: batches
  - name: strip_level2
    title: strip_level2
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_level2
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen:
      State: page_ui.f_state
    row: 13
    col: 0
    width: 24
    height: 1
    tab_name: batches
  - name: batch_table
    title: 'Level 2: batch list'
    model: karmayogi_kartavya_karyakram
    explore: batches
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_state.zone
    - batch_register.batch_id_and_name
    - batch_register.batch_type_label
    - batch_register.status
    - batch_register.start_date
    - batch_register.end_date
    - batch_register.district_and_venue
    - batch_register.enrolled_count
    - batch_register.attended_count
    - batch_register.main_department
    - batch_register.trainer_names
    - batch_register.co_trainer_names
    - fact_batch_participant.participants
    sorts:
    - batch_register.start_date
    - dim_state.state_name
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
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      Batch tab: batch_register.batch_type_label
      Batch status: batch_register.status
    row: 14
    col: 0
    width: 24
    height: 9
    tab_name: batches
  - name: strip_batch_people
    title: strip_batch_people
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_batch_people
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen:
      Batch ID: page_ui.f_batch_id
    row: 23
    col: 0
    width: 24
    height: 1
    tab_name: batches
  - name: batch_participants
    title: List of participants
    model: karmayogi_kartavya_karyakram
    explore: batch_participants
    type: looker_grid
    fields:
    - dim_state.state_name
    - batch_register.batch_id
    - batch_register.batch_name
    - batch_register.status
    - dim_person.person_id
    - dim_person.full_name
    - dim_person.designation
    - dim_person.department_label
    - dim_group.group_name
    - dim_person.mobile
    - dim_person.email
    - fact_batch_participant.attendance
    - fact_batch_participant.attendance_marked_date
    - fact_batch_participant.enrolled_date
    sorts:
    - batch_register.batch_id
    - dim_person.full_name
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
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      Batch tab: batch_register.batch_type_label
      Batch status: batch_register.status
      Batch ID: batch_register.batch_id
    row: 24
    col: 0
    width: 24
    height: 8
    tab_name: batches
  - name: bar_feedback
    title: bar_feedback
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_feedback
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 32
    col: 0
    width: 24
    height: 1
    tab_name: batches
  - name: strip_feedback
    title: strip_feedback
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_feedback
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 33
    col: 0
    width: 24
    height: 1
    tab_name: batches
  - name: tile_feedback
    title: tile_feedback
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: single_value
    fields:
    - course_feedback.feedback_card
    - course_feedback.reviewer_count
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: &id006
      Zone: dim_state.zone
      State: dim_state.state_name
    row: 34
    col: 0
    width: 6
    height: 3
    tab_name: batches
    filters: &id007
      course_feedback.has_completed: 'Yes'
  - name: tile_rating
    title: tile_rating
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: single_value
    fields:
    - course_feedback.rating_card
    - course_feedback.rated_count
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id006
    row: 34
    col: 6
    width: 6
    height: 3
    tab_name: batches
    filters: *id007
  - name: tile_recommend
    title: tile_recommend
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: single_value
    fields:
    - course_feedback.recommend_card
    - course_feedback.recommend_answered
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id006
    row: 34
    col: 12
    width: 6
    height: 3
    tab_name: batches
    filters: *id007
  - name: tile_high_rating
    title: tile_high_rating
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: single_value
    fields:
    - course_feedback.high_rating_card
    - course_feedback.written_count
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id006
    row: 34
    col: 18
    width: 6
    height: 3
    tab_name: batches
    filters: *id007
  - name: strip_rating_chart
    title: strip_rating_chart
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_rating_chart
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 37
    col: 0
    width: 9
    height: 1
    tab_name: batches
  - name: strip_feedback_states
    title: strip_feedback_states
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_feedback_states
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    row: 37
    col: 9
    width: 15
    height: 1
    tab_name: batches
  - name: rating_chart
    title: Ratings received
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: looker_bar
    fields:
    - course_feedback.rating_label
    - course_feedback.feedback_count
    filters:
      course_feedback.has_completed: 'Yes'
      course_feedback.rating: NOT NULL
    sorts:
    - course_feedback.rating_label desc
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
    show_legend: false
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
      course_feedback.feedback_count: '#F0961E'
    series_labels:
      course_feedback.feedback_count: Reviews
    show_value_labels: true
    column_spacing_ratio: 0.3
    title_hidden: true
    listen: *id006
    row: 38
    col: 0
    width: 9
    height: 7
    tab_name: batches
  - name: feedback_state_table
    title: Feedback by State/UT
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_state.zone
    - course_feedback.feedback_count
    - course_feedback.reviewer_count
    - course_feedback.avg_rating
    - course_feedback.high_rating_share
    - course_feedback.recommend_share
    - course_feedback.written_count
    filters: *id007
    sorts:
    - course_feedback.feedback_count desc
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
    listen: *id006
    row: 38
    col: 9
    width: 15
    height: 7
    tab_name: batches
  - name: strip_feedback_reviews
    title: strip_feedback_reviews
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_feedback_reviews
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
    tab_name: batches
  - name: reviews_table
    title: Latest reviews and recommendations
    model: karmayogi_kartavya_karyakram
    explore: feedback
    type: looker_grid
    fields:
    - course_feedback.submitted_date
    - dim_state.state_name
    - course_feedback.course_name
    - course_feedback.programme
    - course_feedback.batch_id
    - course_feedback.reviewer_name
    - course_feedback.designation
    - course_feedback.department_label
    - course_feedback.rating
    - course_feedback.would_recommend
    - course_feedback.review_text
    - course_feedback.recommendation_text
    filters:
      course_feedback.has_completed: 'Yes'
      course_feedback.has_text: 'Yes'
    sorts:
    - course_feedback.submitted_date desc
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
    row: 46
    col: 0
    width: 24
    height: 9
    tab_name: batches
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
    row: 55
    col: 0
    width: 24
    height: 1
    tab_name: batches
  - name: header_downloads
    title: header_downloads
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_cbc_central_dashboard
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
    - page_ui.strip_downloads_central
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen:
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
    series_labels: &id009
      people_roster.activity_date: Training date
    title_hidden: true
    listen: &id008
      Zone: dim_state.zone
      State: dim_state.state_name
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
    listen: *id008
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
    series_labels: *id009
    title_hidden: true
    listen: *id008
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
