# =====================================================================
# online_enrolment - one row per official per KKK blended programme on
# iGOT (table fact_online_enrolment, copied from kb_prod_dataset.
# user_enrolments_custom by dataset_design/load_kkk_igot.py).
#
#   Courses   SMT           State Master Trainer course
#             ONE_DAY       One-Day Participants course
#             MT_PROGRAMME  Master Trainers Training Programme
#   Status    Completed (certificate or completed on iGOT) / In progress /
#             Not started
#   State/UT  from the KKK lists, else the official's iGOT State Government
#             organisation; empty = State not identified (All India only)
#   On State records  SMT course: on a State's SMT list; One-Day course:
#             on a State's One-Day list or batch attendance (same rule as
#             people_roster; not applicable to the MT programme)
#
# Completing the SMT or One-Day course also counts the official as an SMT /
# One-Day Participant in people_roster (combined with the State records).
# Used by the programme cards on the Batches and SMTs tab of the State
# Dashboard.
# =====================================================================
view: online_enrolment {
  label: "KKK programme on iGOT"
  derived_table: {
    sql:
      SELECT
        CONCAT(CAST(e.user_id AS STRING), '|', e.course_code) AS pk,
        e.*,
        CASE WHEN e.course_code IN ('SMT', 'ONE_DAY') THEN COALESCE(r.in_state_list, FALSE) END AS in_state_list
      FROM `@{bq_dataset}.fact_online_enrolment` AS e
      LEFT JOIN (SELECT person_id, category_code, in_state_list FROM ${people_roster.SQL_TABLE_NAME}) AS r
        ON r.person_id = CAST(e.user_id AS STRING) AND r.category_code = e.course_code
      WHERE e.user_id IS NOT NULL ;;
  }

  dimension: pk {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.pk ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: group_id {
    hidden: yes
    type: string
    sql: ${TABLE}.group_id ;;
  }

  # ---- Course -----------------------------------------------------------
  dimension: course_code {
    hidden: yes
    type: string
    sql: ${TABLE}.course_code ;;
  }
  dimension: course_name {
    label: "Programme"
    type: string
    sql: ${TABLE}.course_name ;;
    order_by_field: course_sort
  }
  dimension: course_sort {
    hidden: yes
    type: number
    sql: CASE ${TABLE}.course_code WHEN 'SMT' THEN 1 WHEN 'ONE_DAY' THEN 2 ELSE 3 END ;;
  }
  dimension: igot_course_name {
    label: "Course name on iGOT"
    type: string
    sql: ${TABLE}.igot_course_name ;;
  }

  # ---- Official ---------------------------------------------------------
  dimension: user_id {
    label: "iGOT user ID"
    type: string
    sql: CAST(${TABLE}.user_id AS STRING) ;;
  }
  dimension: full_name {
    label: "Name"
    type: string
    sql: ${TABLE}.full_name ;;
  }
  dimension: designation {
    label: "Designation"
    type: string
    sql: ${TABLE}.designation ;;
  }
  dimension: organisation {
    label: "Organisation (iGOT)"
    type: string
    sql: COALESCE(${TABLE}.organisation, 'Not available') ;;
  }
  dimension: state_source {
    label: "State/UT taken from"
    type: string
    sql: ${TABLE}.state_source ;;
  }
  dimension: in_state_list {
    label: "On State records"
    description: "SMT course: on a State's SMT list. One-Day course: on a State's One-Day list. Blank for the Master Trainers Programme."
    type: string
    sql: CASE WHEN ${TABLE}.in_state_list THEN 'Yes' WHEN NOT ${TABLE}.in_state_list THEN 'No' END ;;
  }

  # ---- Progress ---------------------------------------------------------
  dimension: status {
    label: "Course status"
    type: string
    sql: ${TABLE}.status ;;
    order_by_field: status_sort
  }
  dimension: status_sort {
    hidden: yes
    type: number
    sql: CASE ${TABLE}.status WHEN 'Completed' THEN 1 WHEN 'In progress' THEN 2 ELSE 3 END ;;
  }
  dimension: progress_pct {
    label: "Progress %"
    type: number
    sql: ${TABLE}.progress_pct ;;
    value_format_name: decimal_0
  }
  dimension_group: enrolled {
    label: "Enrolled"
    type: time
    timeframes: [date, month]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.enrolled_date ;;
  }
  dimension_group: completed {
    label: "Completed"
    type: time
    timeframes: [date, month]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.completed_date ;;
  }
  dimension: has_certificate {
    label: "Certificate"
    type: yesno
    sql: COALESCE(${TABLE}.has_certificate, FALSE) ;;
  }
  dimension: assessment_result {
    label: "Assessment"
    type: string
    sql: COALESCE(${TABLE}.assessment_result, 'Not taken') ;;
  }
  dimension: score_pct {
    label: "Best score %"
    type: number
    sql: ${TABLE}.score_pct ;;
    value_format_name: decimal_0
  }
  dimension: rating {
    label: "Rating given (1-5)"
    type: number
    sql: ${TABLE}.rating ;;
    value_format_name: decimal_1
  }

  # ---- Measures ---------------------------------------------------------
  measure: enrolled_count {
    label: "Enrolled"
    type: count_distinct
    sql: ${pk} ;;
    value_format_name: indian_number
    drill_fields: [online_detail*]
  }
  measure: officials {
    label: "Officials"
    type: count_distinct
    sql: ${user_id} ;;
    value_format_name: indian_number
  }
  measure: in_progress_count {
    label: "In progress"
    type: count_distinct
    sql: IF(${TABLE}.status = 'In progress', ${pk}, NULL) ;;
    value_format_name: indian_number
    drill_fields: [online_detail*]
  }
  measure: not_started_count {
    label: "Not started"
    type: count_distinct
    sql: IF(${TABLE}.status = 'Not started', ${pk}, NULL) ;;
    value_format_name: indian_number
    drill_fields: [online_detail*]
  }
  measure: completed_count {
    label: "Completed"
    type: count_distinct
    sql: IF(${TABLE}.status = 'Completed', ${pk}, NULL) ;;
    value_format_name: indian_number
    drill_fields: [online_detail*]
  }
  measure: certified_count {
    label: "Certificates"
    type: count_distinct
    sql: IF(${TABLE}.has_certificate, ${pk}, NULL) ;;
    value_format_name: indian_number
    drill_fields: [online_detail*]
  }
  measure: completion_rate {
    label: "Completion rate"
    type: number
    sql: SAFE_DIVIDE(COUNT(DISTINCT IF(${TABLE}.status = 'Completed', ${pk}, NULL)), NULLIF(COUNT(DISTINCT ${pk}), 0)) ;;
    value_format_name: percent_0
  }
  measure: passed_share {
    label: "Passed the assessment"
    description: "Share of officials who took the assessment and passed."
    type: number
    sql: SAFE_DIVIDE(COUNT(DISTINCT IF(${TABLE}.assessment_result = 'Passed', ${pk}, NULL)),
                     NULLIF(COUNT(DISTINCT IF(${TABLE}.assessment_result IS NOT NULL, ${pk}, NULL)), 0)) ;;
    value_format_name: percent_0
  }
  measure: avg_rating {
    label: "Average rating"
    type: average_distinct
    sql_distinct_key: ${pk} ;;
    sql: ${TABLE}.rating ;;
    value_format_name: decimal_1
  }
  measure: course_title {
    hidden: yes
    type: string
    sql: MAX(${TABLE}.course_name) ;;
  }

  # Course card. Tile fields: [online_enrolment.course_card, online_enrolment.course_title,
  #   online_enrolment.in_progress_count, online_enrolment.completed_count, online_enrolment.certified_count,
  #   online_enrolment.completion_rate, online_enrolment.passed_share, online_enrolment.avg_rating]
  measure: course_card {
    hidden: yes
    type: count_distinct
    sql: ${pk} ;;
    value_format_name: indian_number
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/courses.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>{{ online_enrolment.course_title._value | default: 'Online course' }}</td>
      </tr></table>
      <table style='width:100%;border-collapse:collapse;text-align:center;margin-top:6px;'><tr>
        <td><div style='@{kpi_sub}'>Enrolled</div><div style='@{kpi_big}'>{{ rendered_value }}</div></td>
        <td><div style='@{kpi_sub}'>Completed</div><div style='@{kpi_big}'>{{ online_enrolment.completed_count._rendered_value }}</div></td>
        <td><div style='@{kpi_sub}'>In progress</div><div style='@{kpi_big}'>{{ online_enrolment.in_progress_count._rendered_value }}</div></td>
      </tr></table>
      <div style='@{kpi_sub}'>Completion {{ online_enrolment.completion_rate._rendered_value | default: '-' }} &middot; Certificates {{ online_enrolment.certified_count._rendered_value }} &middot; Passed assessment {{ online_enrolment.passed_share._rendered_value | default: '-' }} &middot; Rating {{ online_enrolment.avg_rating._rendered_value | default: '-' }}/5</div>
      </div> ;;
  }

  set: online_detail {
    fields: [full_name, user_id, designation, organisation, dim_state.state_name, course_name, status, progress_pct,
             enrolled_date, completed_date, has_certificate, assessment_result, score_pct, rating, in_state_list]
  }
}
