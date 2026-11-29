---
- dashboard: state_dashboard
  title: Karmayogi Kartavya Karyakram – State Dashboard
  layout: newspaper
  preferred_viewer: dashboards-next
  crossfilter_enabled: false
  description: 'Karmayogi Kartavya Karyakram: State Master Trainers, Eligible State Lead Trainers and One-Day Participants of one State/UT (choose it in the State filter).'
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
    explore: batches
    listens_to_filters: []
    field: batch_register.batch_type_label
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
    - State
    field: batch_register.batch_id
  elements:
  - name: header
    title: header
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 2
    col: 0
    width: 24
    height: 3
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 8
    col: 0
    width: 24
    height: 1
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 9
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 9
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
    - people_roster.department_download_state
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
    row: 10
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
      State: department_rank.scope_state
    row: 10
    col: 12
    width: 12
    height: 8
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 18
    col: 0
    width: 24
    height: 1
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 19
    col: 0
    width: 12
    height: 2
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 19
    col: 12
    width: 12
    height: 2
  - name: district_map
    title: District map
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: looker_google_map
    fields:
    - dim_district.district_map_key
    - people_roster.district_map_value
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
    - '#DEEBF7'
    - '#6BAED6'
    - '#08519C'
    title_hidden: true
    listen:
      State: dim_state.state_name
      District map shows: people_roster.district_map_metric
    row: 21
    col: 0
    width: 12
    height: 10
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
    - dim_district.district_download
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
    row: 21
    col: 12
    width: 12
    height: 9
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
    row: 30
    col: 12
    width: 12
    height: 1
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 31
    col: 0
    width: 24
    height: 1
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 32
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 32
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
    - dim_group.group_download_state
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
    row: 33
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
    row: 33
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 39
    col: 0
    width: 24
    height: 1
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 40
    col: 0
    width: 24
    height: 2
  - name: trend_chart
    title: Month-wise activity
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_line
    fields: &id002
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
    listen: &id003
      State: dim_state.state_name
      Trend view: monthly_activity.trend_mode
    row: 42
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 49
    col: 0
    width: 24
    height: 1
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
    row: 50
    col: 0
    width: 24
    height: 5
  - name: bar_batches
    title: bar_batches
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_batches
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 55
    col: 0
    width: 24
    height: 1
  - name: strip_batches
    title: strip_batches
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_batches_state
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 56
    col: 0
    width: 24
    height: 2
  - name: batch_table
    title: Ongoing and future batches
    model: karmayogi_kartavya_karyakram
    explore: batches
    type: looker_grid
    fields:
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
    - batch_register.participants_link_state
    sorts:
    - batch_register.start_date
    limit: 1000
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
      State: dim_state.state_name
      Batch tab: batch_register.batch_type_label
      Batch status: batch_register.status
    row: 58
    col: 0
    width: 24
    height: 8
  - name: strip_batch_people
    title: strip_batch_people
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_batch_people_state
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 66
    col: 0
    width: 24
    height: 1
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
      State: dim_state.state_name
      Batch tab: batch_register.batch_type_label
      Batch status: batch_register.status
      Batch ID: batch_register.batch_id
    row: 67
    col: 0
    width: 24
    height: 7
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 74
    col: 0
    width: 24
    height: 1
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 75
    col: 0
    width: 24
    height: 2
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 77
    col: 0
    width: 24
    height: 1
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
    series_labels: &id005
      people_roster.activity_date: Training date
    title_hidden: true
    listen: &id004
      State: dim_state.state_name
      District: dim_district.district_name
      Department: people_roster.department_label
      Group: dim_group.group_name
    row: 78
    col: 0
    width: 24
    height: 6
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 84
    col: 0
    width: 24
    height: 1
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
    listen: *id004
    row: 85
    col: 0
    width: 24
    height: 6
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
    listen:
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 91
    col: 0
    width: 24
    height: 1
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
    series_labels: *id005
    title_hidden: true
    listen: *id004
    row: 92
    col: 0
    width: 24
    height: 6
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
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      District map shows: page_ui.f_district_map
      Trend view: page_ui.f_trend_mode
      Batch tab: page_ui.f_batch_tab
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 98
    col: 0
    width: 24
    height: 1
