---
- dashboard: cbc_central_dashboard
  title: Karmayogi Kartavya Karyakram – CBC Central Dashboard
  layout: newspaper
  preferred_viewer: dashboards-next
  crossfilter_enabled: false
  description: 'Karmayogi Kartavya Karyakram: one national page for all 36 States/UTs. Every number equals the sum of the State Dashboards beneath it.'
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
  - name: header
    title: header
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 0
    col: 0
    width: 24
    height: 2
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
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 2
    col: 0
    width: 24
    height: 2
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
    row: 4
    col: 0
    width: 6
    height: 3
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
    row: 4
    col: 6
    width: 6
    height: 3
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
    row: 4
    col: 12
    width: 6
    height: 3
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
    row: 4
    col: 18
    width: 6
    height: 3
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 7
    col: 0
    width: 24
    height: 1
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
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 8
    col: 0
    width: 11
    height: 2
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 8
    col: 11
    width: 13
    height: 2
  - name: state_map
    title: India map
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: looker_google_map
    fields:
    - dim_state.state_map_name
    - fact_state_snapshot.state_map_value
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
    show_legend: false
    quantize_map_value_colors: true
    map_value_colors:
    - '#E53935'
    - '#FDD835'
    - '#43A047'
    map_value_scale_clamp_min: 1
    map_value_scale_clamp_max: 3
    title_hidden: true
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      State map shows: fact_state_snapshot.state_map_metric
    row: 10
    col: 0
    width: 11
    height: 10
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
    - dim_state.state_download_link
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
    row: 10
    col: 11
    width: 13
    height: 10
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 20
    col: 0
    width: 24
    height: 1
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
    row: 21
    col: 0
    width: 24
    height: 4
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 25
    col: 0
    width: 24
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 26
    col: 0
    width: 24
    height: 2
  - name: pipeline_table
    title: 'Level 1: State summary'
    model: karmayogi_kartavya_karyakram
    explore: batch_pipeline
    type: looker_grid
    fields: &id002
    - dim_state.state_name
    - dim_state.zone
    - state_batch_pipeline.ongoing_batches
    - state_batch_pipeline.future_batches
    - state_batch_pipeline.enrolled_ongoing_future
    - state_batch_pipeline.trainer_names
    - state_batch_pipeline.co_trainer_names
    - state_batch_pipeline.attended_ongoing
    - state_batch_pipeline.next_batch_starts
    - state_batch_pipeline.last_batch_ended
    - state_batch_pipeline.pipeline_flag
    - state_batch_pipeline.view_batches_link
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
    column_order: *id002
    title_hidden: true
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      Batch tab: state_batch_pipeline.batch_type_label
      Pipeline: state_batch_pipeline.pipeline_flag
    row: 28
    col: 0
    width: 24
    height: 9
  - name: bar_dept_group
    title: bar_dept_group
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_dept_group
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
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 37
    col: 0
    width: 24
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 38
    col: 0
    width: 12
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 38
    col: 12
    width: 12
    height: 1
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
    - people_roster.department_download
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
    - people_roster.department_download
    title_hidden: true
    listen: *id001
    row: 39
    col: 0
    width: 12
    height: 8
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
    row: 39
    col: 12
    width: 12
    height: 8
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 47
    col: 0
    width: 12
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 47
    col: 12
    width: 12
    height: 1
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
    - dim_group.group_download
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
    row: 48
    col: 0
    width: 12
    height: 6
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
    row: 48
    col: 12
    width: 12
    height: 6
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 54
    col: 0
    width: 24
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 55
    col: 0
    width: 24
    height: 2
  - name: trend_chart
    title: Month-wise activity
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_line
    fields: &id003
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
    listen: &id004
      Zone: dim_state.zone
      State: dim_state.state_name
      Trend view: monthly_activity.trend_mode
    row: 57
    col: 0
    width: 24
    height: 7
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 64
    col: 0
    width: 10
    height: 2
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 64
    col: 10
    width: 14
    height: 2
  - name: trend_table
    title: Month-wise table
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_grid
    fields: *id003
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
    listen: *id004
    row: 66
    col: 0
    width: 10
    height: 7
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
    row: 66
    col: 10
    width: 14
    height: 7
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 73
    col: 0
    width: 24
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 74
    col: 0
    width: 24
    height: 2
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
    listen: &id005
      Zone: dim_state.zone
      State: dim_state.state_name
      Target month: target_tracking.target_month
    row: 76
    col: 0
    width: 6
    height: 3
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
    listen: *id005
    row: 76
    col: 6
    width: 6
    height: 3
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
    listen: *id005
    row: 76
    col: 12
    width: 6
    height: 3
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
    listen: *id005
    row: 76
    col: 18
    width: 6
    height: 3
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 79
    col: 0
    width: 11
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 79
    col: 11
    width: 13
    height: 1
  - name: target_map
    title: Target status by State/UT
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: looker_google_map
    fields:
    - dim_state.state_map_name
    - target_tracking.map_value
    - target_tracking.target_total
    - target_tracking.actual_total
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
    show_legend: false
    quantize_map_value_colors: true
    map_value_colors:
    - '#E53935'
    - '#FDD835'
    - '#43A047'
    - '#BDBDBD'
    map_value_scale_clamp_min: 1
    map_value_scale_clamp_max: 4
    title_hidden: true
    listen: *id005
    row: 80
    col: 0
    width: 11
    height: 9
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
    listen: *id005
    row: 80
    col: 11
    width: 13
    height: 9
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 89
    col: 0
    width: 12
    height: 1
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 89
    col: 12
    width: 12
    height: 1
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
    listen: *id005
    row: 90
    col: 0
    width: 12
    height: 4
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
    listen: *id005
    row: 90
    col: 12
    width: 12
    height: 4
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 94
    col: 0
    width: 24
    height: 1
  - name: downloads_panel
    title: downloads_panel
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.downloads_central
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
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 95
    col: 0
    width: 24
    height: 4
  - name: footer
    title: footer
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
    listen:
      Zone: page_ui.f_zone
      State: page_ui.f_state
      State map shows: page_ui.f_state_map
      Batch tab: page_ui.f_batch_tab
      Pipeline: page_ui.f_pipeline
      Trend view: page_ui.f_trend_mode
      State lines show: page_ui.f_trend_metric
      Target month: page_ui.f_target_month
    row: 99
    col: 0
    width: 24
    height: 1
