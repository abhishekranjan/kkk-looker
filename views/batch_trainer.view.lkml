# =====================================================================
# batch_trainer - one row per batch per trainer (cancelled batches left
# out). Lead and co-trainer records of the same person on the same batch
# are merged into one row.
#
# Trainer type follows the programme design:
#   One-Day batch -> trainers are SMTs (State Master Trainers)
#   SMT batch and Master Trainers Programme batch -> NLTs (National Lead
#   Trainers)
#
# Joined twice into the batches and batch_participants explores, as
# smt_trainer and nlt_trainer, so the State Dashboard can filter batches
# by SMT name and by NLT name independently. The joins are only made when
# one of those filters is used, so batch rows are not repeated otherwise.
# =====================================================================
view: batch_trainer {
  label: "Batch trainer"
  derived_table: {
    sql:
      WITH
      person AS (
        SELECT person_id, full_name, designation
        FROM (
          SELECT CAST(person_id AS STRING) AS person_id, full_name, designation,
                 ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY profile_updated_at DESC) AS rn
          FROM ${person_all.SQL_TABLE_NAME}
          WHERE person_id IS NOT NULL
        ) AS x
        WHERE rn = 1
      ),
      b AS (
        SELECT CAST(batch_id AS STRING) AS batch_id, batch_type, state_id
        FROM `@{bq_dataset}.fact_batch`
        WHERE batch_id IS NOT NULL AND NOT COALESCE(is_cancelled, FALSE)
      )
      SELECT
        CONCAT(b.batch_id, '|', CAST(t.person_id AS STRING)) AS pk,
        b.batch_id,
        CAST(t.person_id AS STRING) AS person_id,
        b.state_id,
        b.batch_type,
        CASE WHEN b.batch_type = 'ONE_DAY' THEN 'SMT' ELSE 'NLT' END AS trainer_type,
        LOGICAL_OR(UPPER(t.trainer_role) = 'LEAD') AS is_lead,
        COALESCE(ANY_VALUE(p.full_name), CONCAT('iGOT ID ', CAST(t.person_id AS STRING))) AS trainer_name,
        ANY_VALUE(p.designation) AS designation
      FROM `@{bq_dataset}.fact_batch_trainer` AS t
      JOIN b ON b.batch_id = CAST(t.batch_id AS STRING)
      LEFT JOIN person AS p ON p.person_id = CAST(t.person_id AS STRING)
      WHERE t.person_id IS NOT NULL
      GROUP BY b.batch_id, CAST(t.person_id AS STRING), b.state_id, b.batch_type ;;
  }

  dimension: pk {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.pk ;;
  }
  dimension: batch_id {
    hidden: yes
    type: string
    sql: ${TABLE}.batch_id ;;
  }
  # Raw code used in the join conditions (SMT / NLT).
  dimension: trainer_type_code {
    hidden: yes
    type: string
    sql: ${TABLE}.trainer_type ;;
  }
  dimension: trainer_type {
    label: "Trainer type"
    type: string
    sql: CASE ${TABLE}.trainer_type
           WHEN 'SMT' THEN 'SMT (State Master Trainer)'
           WHEN 'NLT' THEN 'NLT (National Lead Trainer)' END ;;
  }
  dimension: trainer_name {
    label: "Trainer name"
    type: string
    sql: ${TABLE}.trainer_name ;;
  }
  dimension: person_id {
    label: "Trainer iGOT user ID"
    type: string
    sql: ${TABLE}.person_id ;;
  }
  dimension: designation {
    label: "Trainer designation"
    type: string
    sql: ${TABLE}.designation ;;
  }
  dimension: trainer_role {
    label: "Role in the batch"
    type: string
    sql: IF(${TABLE}.is_lead, 'Lead trainer', 'Co-trainer') ;;
  }

  measure: trainer_count {
    label: "Trainers"
    type: count_distinct
    sql: ${person_id} ;;
    value_format_name: indian_number
  }
}
