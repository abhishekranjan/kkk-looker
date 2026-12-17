# =====================================================================
# person_state - the official's own State/UT (one row per person).
#
#   1. on a State's One-Day participant list (fact_one_day_reported)
#   2. on a State's SMT list (fact_smt_role, latest record)
#   3. the State on iGOT (fact_online_enrolment: KKK list, else the iGOT
#      organisation)
#
# Used so that an official who attended a batch run mostly for another
# State still counts, and is listed, in their own State:
#   people_roster (One-Day State), batch_state_link and the
#   state_batch_participants explore (State Dashboard batch tables).
# =====================================================================
view: person_state {
  derived_table: {
    sql:
      SELECT person_id, state_id
      FROM (
        SELECT person_id, state_id,
               ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY prio, d DESC, state_id) AS rn
        FROM (
          SELECT CAST(person_id AS STRING) AS person_id, state_id, 1 AS prio, training_date AS d
          FROM `@{bq_dataset}.fact_one_day_reported`
          WHERE person_id IS NOT NULL AND state_id IS NOT NULL
          UNION ALL
          SELECT CAST(person_id AS STRING), state_id, 2, trained_date
          FROM `@{bq_dataset}.fact_smt_role`
          WHERE person_id IS NOT NULL AND state_id IS NOT NULL AND COALESCE(is_active, TRUE)
          UNION ALL
          SELECT CAST(user_id AS STRING), state_id, 3, completed_date
          FROM `@{bq_dataset}.fact_online_enrolment`
          WHERE user_id IS NOT NULL AND state_id IS NOT NULL
        ) AS x
        WHERE state_id IN (SELECT DISTINCT state_id FROM `@{bq_dataset}.dim_state` WHERE state_id IS NOT NULL)
      ) AS y
      WHERE rn = 1 ;;
  }

  dimension: person_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.person_id ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
}
