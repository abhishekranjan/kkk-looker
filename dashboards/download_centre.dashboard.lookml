---
- dashboard: download_centre
  title: Karmayogi Kartavya Karyakram – Download centre
  layout: newspaper
  preferred_viewer: dashboards-next
  crossfilter_enabled: false
  description: 'Karmayogi Kartavya Karyakram: individual data (SMT, Eligible SLT, One-Day Participant), batch data and the summary tables for the selected scope.'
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
    explore: participants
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
    explore: participants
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
    explore: participants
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
  - name: Participant type
    title: Participant type
    type: field_filter
    default_value: ''
    allow_multiple_values: true
    required: false
    ui_config:
      type: checkboxes
      display: inline
      options: []
    model: karmayogi_kartavya_karyakram
    explore: participants
    listens_to_filters: []
    field: people_roster.category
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
  elements:
  - name: header
    title: header
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.header_download_centre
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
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
    - page_ui.pagebar_download_centre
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 2
    col: 0
    width: 24
    height: 3
  - name: bar_individual
    title: bar_individual
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_individual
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 5
    col: 0
    width: 24
    height: 1
  - name: strip_all_individuals
    title: strip_all_individuals
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_all_individuals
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 6
    col: 0
    width: 24
    height: 1
  - name: all_individuals
    title: All individuals
    model: karmayogi_kartavya_karyakram
    explore: participants
    type: looker_grid
    fields:
    - people_roster.category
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
    - people_roster.one_day_batch_ids
    - people_roster.activity_date
    sorts:
    - people_roster.category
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
    series_labels: &id001
      people_roster.activity_date: Training date
    title_hidden: true
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      District: dim_district.district_name
      Department: people_roster.department_label
      Group: dim_group.group_name
      Participant type: people_roster.category
    row: 7
    col: 0
    width: 24
    height: 8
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
      Zone: page_ui.f_zone
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 15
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
    series_labels: *id001
    title_hidden: true
    listen: &id002
      Zone: dim_state.zone
      State: dim_state.state_name
      District: dim_district.district_name
      Department: people_roster.department_label
      Group: dim_group.group_name
    row: 16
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
      Zone: page_ui.f_zone
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 22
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
    listen: *id002
    row: 23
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
      Zone: page_ui.f_zone
      State: page_ui.f_state
      District: page_ui.f_district
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 29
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
    series_labels: *id001
    title_hidden: true
    listen: *id002
    row: 30
    col: 0
    width: 24
    height: 6
  - name: bar_batch_data
    title: bar_batch_data
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_batch_data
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 36
    col: 0
    width: 24
    height: 1
  - name: strip_batch_data
    title: strip_batch_data
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_batch_data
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 37
    col: 0
    width: 24
    height: 1
  - name: batch_data
    title: Batch data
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
    listen: &id003
      Zone: dim_state.zone
      State: dim_state.state_name
      District: dim_district.district_name
      Batch status: batch_register.status
    row: 38
    col: 0
    width: 24
    height: 6
  - name: strip_batch_data_people
    title: strip_batch_data_people
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_batch_data_people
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 44
    col: 0
    width: 24
    height: 1
  - name: batch_data_participants
    title: Participant list of each batch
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
    listen: *id003
    row: 45
    col: 0
    width: 24
    height: 6
  - name: bar_summary
    title: bar_summary
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.qbar_summary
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 51
    col: 0
    width: 24
    height: 1
  - name: strip_sum_tiles
    title: strip_sum_tiles
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_tiles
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 52
    col: 0
    width: 24
    height: 1
  - name: summary_tiles
    title: summary_tiles
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: single_value
    fields:
    - people_roster.summary_counts_card
    - people_roster.slt_count
    - people_roster.one_day_count
    - people_roster.individual_count
    title_hidden: true
    show_single_value_title: false
    show_comparison: false
    custom_color_enabled: false
    enable_conditional_formatting: false
    conditional_formatting_include_totals: false
    conditional_formatting_include_nulls: false
    listen: *id002
    row: 53
    col: 0
    width: 24
    height: 2
  - name: strip_sum_state
    title: strip_sum_state
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_state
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 55
    col: 0
    width: 12
    height: 1
  - name: strip_sum_zone
    title: strip_sum_zone
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_zone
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 55
    col: 12
    width: 12
    height: 1
  - name: sum_state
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
    listen: *id002
    row: 56
    col: 0
    width: 12
    height: 6
  - name: sum_zone
    title: Zone-wise table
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
    listen: *id002
    row: 56
    col: 12
    width: 12
    height: 6
  - name: strip_sum_district
    title: strip_sum_district
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_district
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 62
    col: 0
    width: 12
    height: 1
  - name: strip_sum_department
    title: strip_sum_department
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_department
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 62
    col: 12
    width: 12
    height: 1
  - name: sum_district
    title: District-wise table
    model: karmayogi_kartavya_karyakram
    explore: geo
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_district.district_name
    - people_roster.smt_count
    - people_roster.slt_count
    - people_roster.one_day_count
    sorts:
    - dim_state.state_name
    - dim_district.district_name
    limit: 5000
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
    listen: *id002
    row: 63
    col: 0
    width: 12
    height: 7
  - name: sum_department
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
    limit: 5000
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
    listen: *id002
    row: 63
    col: 12
    width: 12
    height: 7
  - name: strip_sum_group
    title: strip_sum_group
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_group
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 70
    col: 0
    width: 12
    height: 1
  - name: strip_sum_month
    title: strip_sum_month
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_month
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 70
    col: 12
    width: 12
    height: 1
  - name: sum_group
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
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
      Department: people_roster.department_label
      Group: dim_group.group_name
    row: 71
    col: 0
    width: 12
    height: 6
  - name: sum_month
    title: Month-wise table
    model: karmayogi_kartavya_karyakram
    explore: activity_trend
    type: looker_grid
    fields:
    - monthly_activity.month_month
    - monthly_activity.smt_monthly
    - monthly_activity.slt_monthly
    - monthly_activity.one_day_monthly
    sorts:
    - monthly_activity.month_month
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
      monthly_activity.month_month: Month
    title_hidden: true
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
    row: 71
    col: 12
    width: 12
    height: 6
  - name: strip_sum_pipeline
    title: strip_sum_pipeline
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_pipeline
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 77
    col: 0
    width: 12
    height: 1
  - name: strip_sum_target
    title: strip_sum_target
    model: karmayogi_kartavya_karyakram
    explore: page_ui
    type: single_value
    fields:
    - page_ui.strip_sum_target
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 77
    col: 12
    width: 12
    height: 1
  - name: sum_pipeline
    title: Batch summary
    model: karmayogi_kartavya_karyakram
    explore: batch_pipeline
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_state.zone
    - state_batch_pipeline.batch_type_label
    - state_batch_pipeline.ongoing_batches
    - state_batch_pipeline.future_batches
    - state_batch_pipeline.enrolled_ongoing_future
    - state_batch_pipeline.attended_ongoing
    - state_batch_pipeline.next_batch_starts
    - state_batch_pipeline.last_batch_ended
    - state_batch_pipeline.pipeline_flag
    sorts:
    - dim_state.zone
    - dim_state.state_name
    - state_batch_pipeline.batch_type_label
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
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
    row: 78
    col: 0
    width: 12
    height: 7
  - name: sum_target
    title: Target table
    model: karmayogi_kartavya_karyakram
    explore: targets
    type: looker_grid
    fields:
    - dim_state.state_name
    - dim_state.zone
    - dim_state.annexure_label
    - target_tracking.month_label
    - target_tracking.target_status
    - target_tracking.target_total
    - target_tracking.actual_total
    - target_tracking.gap_total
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
    listen:
      Zone: dim_state.zone
      State: dim_state.state_name
    row: 78
    col: 12
    width: 12
    height: 7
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
      Department: page_ui.f_department
      Group: page_ui.f_group
      Participant type: page_ui.f_participant_type
      Batch status: page_ui.f_batch_status
    row: 85
    col: 0
    width: 24
    height: 1
