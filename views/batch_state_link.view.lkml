# =====================================================================
# batch_state_link - which States/UTs a batch belongs to (one row per
# batch per State): the batch's own State (where most participants
# belong) plus the own State (person_state) of every participant.
#
# State Dashboard only (explore state_batches): a State sees the batches
# run for it AND the batches its officials attended elsewhere, e.g. a
# Tripura official in a batch run mostly for Madhya Pradesh. The Central
# Dashboard keeps one State per batch (explore batches).
# =====================================================================
view: batch_state_link {
  derived_table: {
    sql:
      SELECT CONCAT(batch_id, '|', state_id) AS link_key, batch_id, state_id,
             LOGICAL_OR(is_batch_state) AS is_batch_state,
             COUNT(DISTINCT person_id) AS people_from_state
      FROM (
        SELECT CAST(batch_id AS STRING) AS batch_id, state_id, TRUE AS is_batch_state,
               CAST(NULL AS STRING) AS person_id
        FROM `@{bq_dataset}.fact_batch`
        WHERE batch_id IS NOT NULL AND state_id IS NOT NULL
        UNION ALL
        SELECT CAST(bp.batch_id AS STRING), COALESCE(ps.state_id, b.state_id), FALSE,
               CAST(bp.person_id AS STRING)
        FROM `@{bq_dataset}.fact_batch_participant` AS bp
        JOIN `@{bq_dataset}.fact_batch` AS b ON CAST(b.batch_id AS STRING) = CAST(bp.batch_id AS STRING)
        LEFT JOIN ${person_state.SQL_TABLE_NAME} AS ps ON ps.person_id = CAST(bp.person_id AS STRING)
        WHERE bp.batch_id IS NOT NULL
      ) AS x
      WHERE state_id IS NOT NULL
      GROUP BY batch_id, state_id ;;
  }

  dimension: link_key {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.link_key ;;
  }
  dimension: batch_id {
    hidden: yes
    type: string
    sql: ${TABLE}.batch_id ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: is_batch_state {
    label: "Batch run for this State"
    type: yesno
    sql: ${TABLE}.is_batch_state ;;
  }
  measure: people_from_state {
    label: "From this State"
    description: "Officials of the chosen State/UT enrolled in the batch (all States when none is chosen)."
    type: sum
    sql: ${TABLE}.people_from_state ;;
    value_format_name: indian_number
  }
}
