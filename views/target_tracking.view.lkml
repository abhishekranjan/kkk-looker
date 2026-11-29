# =====================================================================
# target_tracking - "Are we meeting the monthly plan?" One row per
# State/UT for the month picked in the Target month switch.
#
#   Target  fact_monthly_target.smt_target_cumulative: the CUMULATIVE SMT
#           headcount target for the month (spec section 10): SMTs trained
#           till now (fact_state_snapshot.smt_trained_till_aug) + average per
#           month x months elapsed, never above smt_required; average per
#           month = balance batches (smt_batches_required - smt_batches) /
#           plan months (A: 4, Nov-Feb; B: 5, Nov-Mar), rounded up, x 35.
#           (smt_target in the same table is a monthly BATCH count and is
#           not used here.)
#   Actual  live SMT count from people_roster - the same figure as the
#           header tile for the current and future months; for a month
#           that has ended, SMTs trained by the last day of that month.
#   Status  Achieved (green) | Not achieved (red: month over, target
#           missed) | In progress (yellow: current month) |
#           Upcoming (grey: future month, never red)
# =====================================================================
view: target_tracking {
  label: "Target tracking"
  derived_table: {
    sql:
      WITH
      sel AS (
        SELECT
          {% if target_month._parameter_value == 'm2026_11' %} DATE '2026-11-01'
          {% elsif target_month._parameter_value == 'm2026_12' %} DATE '2026-12-01'
          {% elsif target_month._parameter_value == 'm2027_01' %} DATE '2027-01-01'
          {% elsif target_month._parameter_value == 'm2027_02' %} DATE '2027-02-01'
          {% elsif target_month._parameter_value == 'm2027_03' %} DATE '2027-03-01'
          {% else %} LEAST(GREATEST(DATE_TRUNC(@{as_on_date}, MONTH), DATE '@{plan_first_month}'), DATE '@{plan_last_month}')
          {% endif %} AS month_start
      ),
      target AS (
        SELECT t.state_id, MAX(t.smt_target_cumulative) AS smt_target
        FROM `@{bq_dataset}.fact_monthly_target` AS t
        CROSS JOIN sel
        WHERE DATE_TRUNC(SAFE_CAST(t.month_start_date AS DATE), MONTH) = sel.month_start
        GROUP BY t.state_id
      ),
      actual AS (
        SELECT r.state_id, COUNT(DISTINCT r.person_id) AS smt_actual
        FROM ${people_roster.SQL_TABLE_NAME} AS r
        CROSS JOIN sel
        WHERE r.category_code = 'SMT'
          AND (sel.month_start >= DATE_TRUNC(@{as_on_date}, MONTH)
               OR r.activity_date <= LAST_DAY(sel.month_start))
        GROUP BY r.state_id
      ),
      snap AS (
        SELECT state_id,
               MAX(smt_required)     AS smt_required,
               MAX(slt_required)     AS slt_required,
               MAX(frontline_target) AS frontline_target,
               MAX(SAFE_CAST(target_snapshot_date AS DATE)) AS target_changed_date
        FROM `@{bq_dataset}.fact_state_snapshot`
        GROUP BY state_id
      )
      SELECT
        s.state_id,
        sel.month_start,
        t.smt_target,
        COALESCE(a.smt_actual, 0) AS smt_actual,
        CASE
          WHEN t.smt_target IS NULL THEN 'No target'
          WHEN sel.month_start > DATE_TRUNC(@{as_on_date}, MONTH) THEN 'Upcoming'
          WHEN COALESCE(a.smt_actual, 0) >= t.smt_target THEN 'Achieved'
          WHEN sel.month_start = DATE_TRUNC(@{as_on_date}, MONTH) THEN 'In progress'
          ELSE 'Not achieved'
        END AS target_status,
        sn.smt_required,
        sn.slt_required,
        sn.frontline_target,
        sn.target_changed_date
      FROM `@{bq_dataset}.dim_state` AS s
      CROSS JOIN sel
      LEFT JOIN target AS t ON t.state_id = s.state_id
      LEFT JOIN actual AS a ON a.state_id = s.state_id
      LEFT JOIN snap AS sn  ON sn.state_id = s.state_id ;;
  }

  parameter: target_month {
    label: "Target month"
    type: unquoted
    default_value: "current"
    allowed_value: { label: "Current month" value: "current" }
    allowed_value: { label: "NOV" value: "m2026_11" }
    allowed_value: { label: "DEC" value: "m2026_12" }
    allowed_value: { label: "JAN" value: "m2027_01" }
    allowed_value: { label: "FEB" value: "m2027_02" }
    allowed_value: { label: "MAR" value: "m2027_03" }
  }

  dimension: state_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: month_label {
    label: "Target month"
    type: string
    sql: FORMAT_DATE('%b %Y', ${TABLE}.month_start) ;;
  }
  dimension: target_status {
    label: "Target status"
    type: string
    sql: ${TABLE}.target_status ;;
    order_by_field: status_code
    html: {% if value == 'Achieved' %}<span style='background:#C8E6C9;color:#1B5E20;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% elsif value == 'Not achieved' %}<span style='background:#FFCDD2;color:#B71C1C;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% elsif value == 'In progress' %}<span style='background:#FFF59D;color:#5D4037;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% else %}<span style='background:#E0E0E0;color:#424242;padding:1px 8px;border-radius:8px;font-weight:700;'>{{ value }}</span>{% endif %} ;;
  }
  # 1 red, 2 yellow, 3 green, 4 grey (scale pinned to 1..4 on the map tile)
  dimension: status_code {
    hidden: yes
    type: number
    sql: CASE ${TABLE}.target_status WHEN 'Not achieved' THEN 1 WHEN 'In progress' THEN 2
                                     WHEN 'Achieved' THEN 3 ELSE 4 END ;;
  }
  dimension: smt_target_value {
    label: "SMT target (cumulative)"
    type: number
    sql: ${TABLE}.smt_target ;;
    value_format_name: indian_number
  }
  dimension: smt_actual_value {
    label: "SMTs trained (actual)"
    type: number
    sql: ${TABLE}.smt_actual ;;
    value_format_name: indian_number
  }

  measure: target_total {
    label: "SMT target (cumulative)"
    type: sum
    sql: ${TABLE}.smt_target ;;
    value_format_name: indian_number
  }
  measure: actual_total {
    label: "SMTs trained (actual)"
    type: sum
    sql: ${TABLE}.smt_actual ;;
    value_format_name: indian_number
  }
  measure: gap_total {
    label: "Gap to target"
    description: "Target minus actual (negative = ahead of target)."
    type: number
    sql: ${target_total} - ${actual_total} ;;
    value_format_name: indian_number
  }
  measure: achievement_pct {
    label: "Achievement"
    type: number
    sql: SAFE_DIVIDE(${actual_total}, NULLIF(${target_total}, 0)) ;;
    value_format_name: percent_0
  }
  measure: map_value {
    label: "Map colour code"
    type: max
    sql: ${status_code} ;;
  }
  measure: states_achieved {
    label: "Achieved"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [target_status: "Achieved"]
  }
  measure: states_not_achieved {
    label: "Not achieved"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [target_status: "Not achieved"]
  }
  measure: states_in_progress {
    label: "In progress"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [target_status: "In progress"]
  }
  measure: states_upcoming {
    label: "Upcoming"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [target_status: "Upcoming"]
  }
  measure: selected_month {
    label: "Selected month"
    type: string
    sql: FORMAT_DATE('%b %Y', MAX(${TABLE}.month_start)) ;;
  }

  # March 2027 destination (latest figures in the target sheet)
  measure: smt_required_total {
    label: "Total SMT requirement"
    type: sum
    sql: ${TABLE}.smt_required ;;
    value_format_name: indian_number
  }
  measure: slt_required_total {
    label: "State Lead Trainer requirement"
    type: sum
    sql: ${TABLE}.slt_required ;;
    value_format_name: indian_number
  }
  measure: frontline_total {
    label: "Frontline requirement (indicative)"
    type: sum
    sql: ${TABLE}.frontline_target ;;
    value_format_name: indian_number
  }
  measure: target_changed_on {
    label: "Target sheet last changed"
    type: string
    sql: FORMAT_DATE('%d %b %Y', MAX(${TABLE}.target_changed_date)) ;;
  }
}
