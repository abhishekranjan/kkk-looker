# =====================================================================
# fact_state_snapshot - the State status table ("Table 1" of the CBC
# spec): SMT training status and One-Day training status per State/UT,
# plus the requirement figures used by the target block.
# Joined only into the geo explore (it reads people_roster measures).
# =====================================================================
view: fact_state_snapshot {
  label: "State status"
  derived_table: {
    sql:
      SELECT state_id,
             ANY_VALUE(smt_status)        AS smt_status,
             ANY_VALUE(one_day_status)    AS one_day_status,
             MAX(smt_required)            AS smt_required,
             MAX(slt_required)            AS slt_required,
             MAX(frontline_target)        AS frontline_target,
             MAX(SAFE_CAST(target_snapshot_date AS DATE)) AS target_snapshot_date,
             MAX(SAFE_CAST(snapshot_date AS DATE))        AS snapshot_date
      FROM `@{bq_dataset}.fact_state_snapshot`
      WHERE state_id IS NOT NULL
      GROUP BY state_id ;;
  }

  dimension: state_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: smt_status {
    label: "SMT training status"
    type: string
    sql: COALESCE(${TABLE}.smt_status, 'Not started') ;;
  }
  dimension: one_day_status {
    label: "One-Day training status"
    type: string
    sql: COALESCE(${TABLE}.one_day_status, 'Not started') ;;
  }
  dimension: is_smt_completed {
    label: "SMT training Completed"
    type: yesno
    sql: UPPER(TRIM(${TABLE}.smt_status)) = 'COMPLETED' ;;
  }
  dimension: is_one_day_completed {
    label: "One-Day training Completed"
    type: yesno
    sql: UPPER(TRIM(${TABLE}.one_day_status)) = 'COMPLETED' ;;
  }
  dimension: overall_status {
    label: "Overall status"
    type: string
    sql: CASE WHEN UPPER(TRIM(${TABLE}.one_day_status)) = 'COMPLETED' THEN 'One-Day training Completed'
              WHEN UPPER(TRIM(${TABLE}.smt_status)) = 'COMPLETED'     THEN 'SMT training Completed'
              ELSE 'Neither completed' END ;;
    html: {% if value == 'One-Day training Completed' %}<span style='background:#C8E6C9;color:#1B5E20;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% elsif value == 'SMT training Completed' %}<span style='background:#FFF59D;color:#5D4037;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% else %}<span style='background:#FFCDD2;color:#B71C1C;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% endif %} ;;
  }
  dimension_group: status_as_on {
    label: "Status as on"
    type: time
    timeframes: [raw, date]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.snapshot_date ;;
  }

  # "States/UTs covered" tile
  measure: states_smt_completed {
    label: "States/UTs with SMT training Completed"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [is_smt_completed: "yes"]
  }
  measure: states_one_day_completed {
    label: "States/UTs with One-Day training Completed"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [is_one_day_completed: "yes"]
  }

  # ---------------- State map switch (CBC Central) ----------------
  parameter: state_map_metric {
    label: "State map shows"
    type: unquoted
    default_value: "overall"
    allowed_value: { label: "Overall status" value: "overall" }
    allowed_value: { label: "State Master Trainers" value: "smt" }
    allowed_value: { label: "One-Day Participants" value: "one_day" }
    allowed_value: { label: "Eligible SLTs" value: "slt" }
  }

  # Colour code read by the map: 1 = red, 2 = yellow, 3 = green;
  # empty = grey. The tile pins its scale to 1..3 with three colours.
  #   Overall status : green One-Day Completed, yellow SMT Completed, red neither
  #   SMTs           : yellow if SMT Completed, otherwise grey
  #   One-Day        : green if One-Day Completed, otherwise grey
  #   Eligible SLTs  : yellow where the State has Eligible SLTs, otherwise grey
  measure: state_map_value {
    label: "Map colour code"
    type: number
    sql: {% if state_map_metric._parameter_value == 'smt' %}
           CASE WHEN MAX(IF(UPPER(TRIM(${TABLE}.smt_status)) = 'COMPLETED', 1, 0)) = 1 THEN 2 END
         {% elsif state_map_metric._parameter_value == 'one_day' %}
           CASE WHEN MAX(IF(UPPER(TRIM(${TABLE}.one_day_status)) = 'COMPLETED', 1, 0)) = 1 THEN 3 END
         {% elsif state_map_metric._parameter_value == 'slt' %}
           CASE WHEN ${people_roster.slt_count} > 0 THEN 2 END
         {% else %}
           CASE WHEN MAX(IF(UPPER(TRIM(${TABLE}.one_day_status)) = 'COMPLETED', 1, 0)) = 1 THEN 3
                WHEN MAX(IF(UPPER(TRIM(${TABLE}.smt_status)) = 'COMPLETED', 1, 0)) = 1 THEN 2
                ELSE 1 END
         {% endif %} ;;
  }
}
