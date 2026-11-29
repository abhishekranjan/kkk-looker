---
- dashboard: batch_list
  title: Karmayogi Kartavya Karyakram – Batch list
  layout: newspaper
  preferred_viewer: dashboards-next
  crossfilter_enabled: false
  description: 'Karmayogi Kartavya Karyakram: ongoing and future batches of the blended programme with trainers and participant lists (Level 2). With no State chosen it is the national batch calendar.'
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
    explore: batches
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
    explore: batches
    listens_to_filters:
    - Zone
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
    explore: batches
    listens_to_filters:
    - State
    field: dim_district.district_name
  - name: Batch type
    title: Batch type
    type: field_filter
    default_value: ''
    allow_multiple_values: true
    required: false
    ui_config:
      type: checkboxes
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
    allow_multiple_values: true
    required: false
    ui_config:
      type: tag_list
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: batches
    listens_to_filters: []
    field: batch_register.batch_id
  elements:
  - name: header
    title: header
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_batch_list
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
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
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
    - page_ui.pagebar_batch_list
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
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 2
    col: 0
    width: 24
    height: 2
  - name: bar_batch_list
    title: bar_batch_list
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_batch_list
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
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 4
    col: 0
    width: 24
    height: 1
  - name: batch_kpis
    title: batch_kpis
    model: karmayogi_kartavya_karyakram
    explore: batches
    type: single_value
    fields:
    - batch_register.batch_kpi_card
    - batch_register.future_batches
    - batch_register.completed_batches
    - batch_register.enrolled_total
    - batch_register.attended_total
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
      District: dim_district.district_name
      Batch type: batch_register.batch_type_label
      Batch status: batch_register.status
      Batch ID: batch_register.batch_id
    row: 5
    col: 0
    width: 24
    height: 2
  - name: strip_batch_table
    title: strip_batch_table
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_batch_table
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
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 7
    col: 0
    width: 24
    height: 1
  - name: batch_table
    title: Batch list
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
    - batch_register.participants_link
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
    listen: *id001
    row: 8
    col: 0
    width: 24
    height: 10
  - name: bar_batch_people
    title: bar_batch_people
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_batch_people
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
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 18
    col: 0
    width: 24
    height: 1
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
      Zone: page_ui.f_zone
      State: page_ui.f_state
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 19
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
    listen: *id001
    row: 20
    col: 0
    width: 24
    height: 9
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
      District: page_ui.f_district
      Batch type: page_ui.f_batch_type
      Batch status: page_ui.f_batch_status
      Batch ID: page_ui.f_batch_id
    row: 29
    col: 0
    width: 24
    height: 1
