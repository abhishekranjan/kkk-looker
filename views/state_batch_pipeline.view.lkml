# =====================================================================
# state_batch_pipeline - Level 1 of the CBC "Batch-wise, State-wise"
# block: one row per State/UT per batch type, so every State shows on
# both tabs, including those with nothing planned.
#   Pipeline flag: No batch planned | Ongoing only | Future only | Both
#   Next batch starts: earliest start among Future batches ("Not scheduled")
#   Last batch ended: end of the most recent Completed batch ("None yet")
# The India Total row of the table is the sum of the State rows.
# =====================================================================
view: state_batch_pipeline {
  label: "Batch pipeline"
  derived_table: {
    sql:
      WITH
      b AS (
        SELECT batch_id, batch_type, state_id, start_date, end_date, status, enrolled, attended
        FROM ${batch_register.SQL_TABLE_NAME}
      ),
      types AS (
        SELECT 'SMT' AS batch_type UNION ALL SELECT 'ONE_DAY'
      ),
      scaffold AS (
        SELECT s.state_id, t.batch_type
        FROM `@{bq_dataset}.dim_state` AS s
        CROSS JOIN types AS t
      ),
      agg AS (
        SELECT state_id, batch_type,
               COUNTIF(status = 'Ongoing') AS ongoing_batches,
               COUNTIF(status = 'Future')  AS future_batches,
               SUM(IF(status IN ('Ongoing', 'Future'), enrolled, 0)) AS enrolled_ongoing_future,
               SUM(IF(status = 'Ongoing', attended, 0))              AS attended_ongoing,
               MIN(IF(status = 'Future', start_date, NULL))          AS next_batch_start,
               MAX(IF(status = 'Completed', end_date, NULL))         AS last_batch_end
        FROM b
        GROUP BY state_id, batch_type
      ),
      names AS (
        SELECT b.state_id, b.batch_type,
               STRING_AGG(DISTINCT IF(UPPER(t.trainer_role) = 'LEAD', p.full_name, NULL), ', ' ORDER BY IF(UPPER(t.trainer_role) = 'LEAD', p.full_name, NULL)) AS trainer_names,
               STRING_AGG(DISTINCT IF(UPPER(t.trainer_role) = 'CO', p.full_name, NULL), ', ' ORDER BY IF(UPPER(t.trainer_role) = 'CO', p.full_name, NULL))   AS co_trainer_names
        FROM b
        JOIN `@{bq_dataset}.fact_batch_trainer` AS t ON CAST(t.batch_id AS STRING) = b.batch_id
        LEFT JOIN (
          SELECT person_id, full_name
          FROM (
            SELECT CAST(person_id AS STRING) AS person_id, full_name,
                   ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY profile_updated_at DESC) AS rn
            FROM ${person_all.SQL_TABLE_NAME}
            WHERE person_id IS NOT NULL
          ) AS x
          WHERE rn = 1
        ) AS p ON p.person_id = CAST(t.person_id AS STRING)
        WHERE b.status IN ('Ongoing', 'Future')
        GROUP BY b.state_id, b.batch_type
      )
      SELECT
        CONCAT(sc.state_id, '|', sc.batch_type) AS pk,
        sc.state_id,
        sc.batch_type,
        COALESCE(a.ongoing_batches, 0)          AS ongoing_batches,
        COALESCE(a.future_batches, 0)           AS future_batches,
        COALESCE(a.enrolled_ongoing_future, 0)  AS enrolled_ongoing_future,
        COALESCE(a.attended_ongoing, 0)         AS attended_ongoing,
        a.next_batch_start,
        a.last_batch_end,
        n.trainer_names,
        n.co_trainer_names,
        CASE
          WHEN COALESCE(a.ongoing_batches, 0) > 0 AND COALESCE(a.future_batches, 0) > 0 THEN 'Both'
          WHEN COALESCE(a.ongoing_batches, 0) > 0 THEN 'Ongoing only'
          WHEN COALESCE(a.future_batches, 0) > 0  THEN 'Future only'
          ELSE 'No batch planned'
        END AS pipeline_flag
      FROM scaffold AS sc
      LEFT JOIN agg AS a   ON a.state_id = sc.state_id AND a.batch_type = sc.batch_type
      LEFT JOIN names AS n ON n.state_id = sc.state_id AND n.batch_type = sc.batch_type ;;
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
  dimension: batch_type {
    label: "Batch type code"
    type: string
    sql: ${TABLE}.batch_type ;;
  }
  dimension: batch_type_label {
    label: "Batch type"
    type: string
    sql: CASE ${TABLE}.batch_type WHEN 'SMT' THEN 'State Master Trainer batch' WHEN 'ONE_DAY' THEN 'One-Day batch' ELSE 'Master Trainers Programme batch' END ;;
  }
  dimension: pipeline_flag {
    label: "Pipeline flag"
    type: string
    sql: ${TABLE}.pipeline_flag ;;
    html: {% if value == 'No batch planned' %}<span style='color:#B71C1C;font-weight:700;'>{{ value }}</span>{% elsif value == 'Both' %}<span style='color:#1B5E20;font-weight:700;'>{{ value }}</span>{% else %}<span style='color:#E65100;font-weight:700;'>{{ value }}</span>{% endif %} ;;
  }
  dimension: next_batch_starts {
    label: "Next batch starts"
    type: string
    sql: COALESCE(FORMAT_DATE('%d %b %Y', ${TABLE}.next_batch_start), 'Not scheduled') ;;
    order_by_field: next_batch_sort
  }
  dimension: next_batch_sort {
    hidden: yes
    type: date
    datatype: date
    convert_tz: no
    sql: COALESCE(${TABLE}.next_batch_start, DATE '9999-12-31') ;;
  }
  dimension: last_batch_ended {
    label: "Last batch ended"
    type: string
    sql: COALESCE(FORMAT_DATE('%d %b %Y', ${TABLE}.last_batch_end), 'None yet') ;;
  }
  dimension: trainer_names {
    label: "Trainer name"
    description: "Lead trainers of the ongoing and future batches."
    type: string
    sql: ${TABLE}.trainer_names ;;
  }
  dimension: co_trainer_names {
    label: "Co-Trainer name"
    description: "Co-trainers of the ongoing and future batches."
    type: string
    sql: ${TABLE}.co_trainer_names ;;
  }

  measure: ongoing_batches {
    label: "Ongoing batches"
    type: sum
    sql: ${TABLE}.ongoing_batches ;;
    value_format_name: indian_number
  }
  measure: future_batches {
    label: "Future batches"
    type: sum
    sql: ${TABLE}.future_batches ;;
    value_format_name: indian_number
  }
  measure: enrolled_ongoing_future {
    label: "Enrolled (ongoing + future)"
    type: sum
    sql: ${TABLE}.enrolled_ongoing_future ;;
    value_format_name: indian_number
  }
  measure: attended_ongoing {
    label: "Attended (ongoing)"
    type: sum
    sql: ${TABLE}.attended_ongoing ;;
    value_format_name: indian_number
  }
  measure: states_no_batch {
    label: "States/UTs with no batch planned"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [pipeline_flag: "No batch planned"]
  }
}
