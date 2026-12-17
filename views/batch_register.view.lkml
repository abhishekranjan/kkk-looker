# =====================================================================
# batch_register - one row per batch on the iGOT Karmayogi blended
# programme (State Master Trainer batches and One-Day batches), with:
#   status            Ongoing  : start <= today <= end
#                     Future   : start > today
#                     Completed: end < today (hidden unless "Show completed")
#   enrolled          participants enrolled so far
#   attended          participants marked present
#   main_department   department with the largest enrolment
#   trainer / co-trainer names (fact_batch_trainer, LEAD / CO)
# Cancelled batches are left out. Status is worked out at query time
# against the as_on_date constant, so it is always as on the day of viewing.
# =====================================================================
view: batch_register {
  label: "Batch"
  derived_table: {
    sql:
      WITH
      person AS (
        SELECT person_id, full_name, department_label
        FROM (
          SELECT CAST(person_id AS STRING) AS person_id, full_name,
                 COALESCE(NULLIF(TRIM(department_name), ''), NULLIF(TRIM(organisation_name), ''),
                          'Department not available') AS department_label,
                 ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY profile_updated_at DESC) AS rn
          FROM ${person_all.SQL_TABLE_NAME}
          WHERE person_id IS NOT NULL
        ) AS x
        WHERE rn = 1
      ),
      b AS (
        SELECT CAST(fb.batch_id AS STRING) AS batch_id, fb.batch_name, fb.batch_type, fb.state_id,
               CAST(fb.district_id AS STRING) AS raw_district_id, fb.venue,
               fb.start_date, COALESCE(fb.end_date, fb.start_date) AS end_date
        FROM `@{bq_dataset}.fact_batch` AS fb
        WHERE fb.batch_id IS NOT NULL AND NOT COALESCE(fb.is_cancelled, FALSE)
      ),
      district AS (
        SELECT CAST(district_id AS STRING) AS district_id, ANY_VALUE(state_id) AS state_id,
               ANY_VALUE(district_name) AS district_name
        FROM `@{bq_dataset}.dim_district`
        WHERE district_id IS NOT NULL AND NOT ENDS_WITH(CAST(district_id AS STRING), '_NA')
        GROUP BY 1
      ),
      enrol AS (
        SELECT CAST(batch_id AS STRING) AS batch_id,
               COUNT(DISTINCT person_id) AS enrolled,
               COUNT(DISTINCT IF(COALESCE(is_attended, FALSE), person_id, NULL)) AS attended
        FROM `@{bq_dataset}.fact_batch_participant`
        GROUP BY 1
      ),
      dept_counts AS (
        SELECT CAST(bp.batch_id AS STRING) AS batch_id,
               COALESCE(p.department_label, 'Department not available') AS department_label,
               COUNT(DISTINCT bp.person_id) AS n
        FROM `@{bq_dataset}.fact_batch_participant` AS bp
        LEFT JOIN person AS p ON p.person_id = CAST(bp.person_id AS STRING)
        GROUP BY 1, 2
      ),
      main_dept AS (
        SELECT batch_id, department_label AS main_department
        FROM (
          SELECT batch_id, department_label,
                 ROW_NUMBER() OVER (PARTITION BY batch_id ORDER BY n DESC, department_label) AS rn
          FROM dept_counts
        ) AS x
        WHERE rn = 1
      ),
      trainers AS (
        SELECT CAST(t.batch_id AS STRING) AS batch_id,
               STRING_AGG(DISTINCT IF(UPPER(t.trainer_role) = 'LEAD', p.full_name, NULL), ', ' ORDER BY IF(UPPER(t.trainer_role) = 'LEAD', p.full_name, NULL)) AS trainer_names,
               STRING_AGG(DISTINCT IF(UPPER(t.trainer_role) = 'CO', p.full_name, NULL), ', ' ORDER BY IF(UPPER(t.trainer_role) = 'CO', p.full_name, NULL)) AS co_trainer_names
        FROM `@{bq_dataset}.fact_batch_trainer` AS t
        LEFT JOIN person AS p ON p.person_id = CAST(t.person_id AS STRING)
        GROUP BY 1
      )
      SELECT
        b.batch_id,
        b.batch_name,
        b.batch_type,
        b.state_id,
        COALESCE(d.district_id, CONCAT(b.state_id, '_NA')) AS district_id,
        COALESCE(d.district_name, 'District not available') AS district_name,
        b.venue,
        b.start_date,
        b.end_date,
        CASE
          WHEN b.start_date IS NULL OR b.start_date > @{as_on_date} THEN 'Future'
          WHEN b.end_date < @{as_on_date} THEN 'Completed'
          ELSE 'Ongoing'
        END AS status,
        COALESCE(e.enrolled, 0) AS enrolled,
        COALESCE(e.attended, 0) AS attended,
        md.main_department,
        tr.trainer_names,
        tr.co_trainer_names
      FROM b
      LEFT JOIN district AS d   ON d.district_id = b.raw_district_id AND d.state_id = b.state_id
      LEFT JOIN enrol AS e      ON e.batch_id = b.batch_id
      LEFT JOIN main_dept AS md ON md.batch_id = b.batch_id
      LEFT JOIN trainers AS tr  ON tr.batch_id = b.batch_id ;;
  }

  dimension: batch_id {
    primary_key: yes
    label: "Batch ID"
    type: string
    sql: ${TABLE}.batch_id ;;
  }
  dimension: batch_name {
    label: "Batch name"
    type: string
    sql: ${TABLE}.batch_name ;;
  }
  dimension: batch_id_and_name {
    label: "Batch ID and name"
    type: string
    sql: CONCAT(${TABLE}.batch_id, ' - ', COALESCE(${TABLE}.batch_name, '')) ;;
  }
  dimension: batch_type {
    label: "Batch type code"
    type: string
    sql: ${TABLE}.batch_type ;;
  }
  dimension: batch_type_label {
    label: "Batch type"
    type: string
    sql: CASE ${TABLE}.batch_type
           WHEN 'SMT' THEN 'State Master Trainer batch'
           WHEN 'ONE_DAY' THEN 'One-Day batch'
           WHEN 'MT_PROGRAMME' THEN 'Master Trainers Programme batch'
           ELSE ${TABLE}.batch_type END ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: district_id {
    hidden: yes
    type: string
    sql: ${TABLE}.district_id ;;
  }
  dimension: venue {
    label: "Venue"
    type: string
    sql: ${TABLE}.venue ;;
  }
  # For One-Day batches the district is the geotag district.
  dimension: district_and_venue {
    label: "District and venue"
    type: string
    sql: CONCAT(${TABLE}.district_name, IF(${TABLE}.venue IS NULL OR TRIM(${TABLE}.venue) = '', '', CONCAT(' - ', ${TABLE}.venue))) ;;
  }
  dimension: status {
    label: "Status"
    type: string
    sql: ${TABLE}.status ;;
    order_by_field: status_sort
  }
  dimension: status_sort {
    hidden: yes
    type: number
    sql: CASE ${TABLE}.status WHEN 'Ongoing' THEN 1 WHEN 'Future' THEN 2 ELSE 3 END ;;
  }
  dimension_group: start {
    label: "Start"
    type: time
    timeframes: [raw, date, week, month]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.start_date ;;
  }
  dimension_group: end {
    label: "End"
    type: time
    timeframes: [raw, date, month]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.end_date ;;
  }
  dimension: enrolled_count {
    label: "Enrolled"
    type: number
    sql: ${TABLE}.enrolled ;;
    value_format_name: indian_number
  }
  # Attendance is shown for Ongoing (and, when shown, Completed) batches;
  # a Future batch has no attendance yet.
  dimension: attended_count {
    label: "Attended"
    type: number
    sql: IF(${TABLE}.status = 'Future', NULL, ${TABLE}.attended) ;;
    value_format_name: indian_number
  }
  dimension: main_department {
    label: "Department (main)"
    description: "Department with the largest enrolment in the batch."
    type: string
    sql: ${TABLE}.main_department ;;
  }
  dimension: trainer_names {
    label: "Name of Trainer"
    type: string
    sql: ${TABLE}.trainer_names ;;
  }
  dimension: co_trainer_names {
    label: "Name of Co-Trainer"
    type: string
    sql: ${TABLE}.co_trainer_names ;;
  }

  measure: batch_count {
    label: "Batches"
    type: count_distinct
    sql: ${batch_id} ;;
    value_format_name: indian_number
  }
  measure: ongoing_batches {
    label: "Ongoing batches"
    type: count_distinct
    sql: ${batch_id} ;;
    filters: [status: "Ongoing"]
    value_format_name: indian_number
    drill_fields: [batch_detail*]
  }
  measure: future_batches {
    label: "Future batches"
    type: count_distinct
    sql: ${batch_id} ;;
    filters: [status: "Future"]
    value_format_name: indian_number
    drill_fields: [batch_detail*]
  }
  measure: completed_batches {
    label: "Completed batches"
    type: count_distinct
    sql: ${batch_id} ;;
    filters: [status: "Completed"]
    value_format_name: indian_number
    drill_fields: [batch_detail*]
  }
  measure: enrolled_total {
    label: "Enrolled"
    type: sum
    sql: ${TABLE}.enrolled ;;
    value_format_name: indian_number
  }
  measure: attended_total {
    label: "Attended"
    type: sum
    sql: IF(${TABLE}.status = 'Future', 0, ${TABLE}.attended) ;;
    value_format_name: indian_number
  }

  # Level 2 columns: what a click on an Ongoing / Future count lists.
  set: batch_detail {
    fields: [dim_state.state_name, batch_id_and_name, batch_type_label, status, start_date, end_date,
             district_and_venue, enrolled_count, attended_count, main_department, trainer_names, co_trainer_names]
  }
}
