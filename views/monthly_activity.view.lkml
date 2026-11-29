# =====================================================================
# monthly_activity - State x month, from each State's first month of
# activity to the current month, with no gaps. Counts come from
# people_roster, so a person counts once, in the month of their training
# (SMT: trained date; Eligible SLT: date eligibility was met;
# One-Day Participant: first attendance date).
#
# Cumulative values are running totals within each State; summed over the
# States in scope they give the cumulative for the scope, and the last
# month equals the header tile.
# =====================================================================
view: monthly_activity {
  label: "Activity trend"
  derived_table: {
    sql:
      WITH r AS (
        SELECT state_id, category_code,
               DATE_TRUNC(LEAST(COALESCE(activity_date, @{as_on_date}), @{as_on_date}), MONTH) AS month_start
        FROM ${people_roster.SQL_TABLE_NAME}
      ),
      bounds AS (
        SELECT state_id, MIN(month_start) AS first_month
        FROM r
        GROUP BY state_id
      ),
      scaffold AS (
        SELECT b.state_id, m AS month_start
        FROM bounds AS b,
             UNNEST(GENERATE_DATE_ARRAY(b.first_month, DATE_TRUNC(@{as_on_date}, MONTH), INTERVAL 1 MONTH)) AS m
      ),
      agg AS (
        SELECT state_id, month_start,
               COUNTIF(category_code = 'SMT')     AS smt_trained,
               COUNTIF(category_code = 'SLT')     AS slt_eligible,
               COUNTIF(category_code = 'ONE_DAY') AS one_day_trained
        FROM r
        GROUP BY state_id, month_start
      )
      SELECT
        CONCAT(s.state_id, '|', CAST(s.month_start AS STRING)) AS pk,
        s.state_id,
        s.month_start,
        COALESCE(a.smt_trained, 0)     AS smt_trained,
        COALESCE(a.slt_eligible, 0)    AS slt_eligible,
        COALESCE(a.one_day_trained, 0) AS one_day_trained,
        SUM(COALESCE(a.smt_trained, 0))     OVER (PARTITION BY s.state_id ORDER BY s.month_start) AS smt_cumulative,
        SUM(COALESCE(a.slt_eligible, 0))    OVER (PARTITION BY s.state_id ORDER BY s.month_start) AS slt_cumulative,
        SUM(COALESCE(a.one_day_trained, 0)) OVER (PARTITION BY s.state_id ORDER BY s.month_start) AS one_day_cumulative
      FROM scaffold AS s
      LEFT JOIN agg AS a ON a.state_id = s.state_id AND a.month_start = s.month_start ;;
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
  dimension_group: month {
    label: "Activity"
    type: time
    timeframes: [raw, month, year]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.month_start ;;
  }

  # ---------------- Switches ----------------
  parameter: trend_mode {
    label: "Trend view"
    type: unquoted
    default_value: "monthly"
    allowed_value: { label: "Monthly" value: "monthly" }
    allowed_value: { label: "Cumulative" value: "cumulative" }
  }
  # CBC Central, State-lines chart: which count to draw per State.
  parameter: trend_metric {
    label: "State lines show"
    type: unquoted
    default_value: "smt"
    allowed_value: { label: "SMTs" value: "smt" }
    allowed_value: { label: "One-Day Participants" value: "one_day" }
  }

  # ---------------- Plain measures ----------------
  measure: smt_monthly {
    label: "SMTs trained in month"
    type: sum
    sql: ${TABLE}.smt_trained ;;
    value_format_name: indian_number
  }
  measure: slt_monthly {
    label: "Eligible SLTs in month"
    type: sum
    sql: ${TABLE}.slt_eligible ;;
    value_format_name: indian_number
  }
  measure: one_day_monthly {
    label: "One-Day Participants trained in month"
    type: sum
    sql: ${TABLE}.one_day_trained ;;
    value_format_name: indian_number
  }
  measure: smt_cumulative {
    label: "SMTs (cumulative)"
    type: sum
    sql: ${TABLE}.smt_cumulative ;;
    value_format_name: indian_number
  }
  measure: slt_cumulative {
    label: "Eligible SLTs (cumulative)"
    type: sum
    sql: ${TABLE}.slt_cumulative ;;
    value_format_name: indian_number
  }
  measure: one_day_cumulative {
    label: "One-Day Participants (cumulative)"
    type: sum
    sql: ${TABLE}.one_day_cumulative ;;
    value_format_name: indian_number
  }

  # ---------------- Switch-driven measures (chart and table) ----------------
  # Use these only with the month dimension in the query: in Cumulative
  # mode a grand total would add up running totals.
  measure: smt_trend {
    label: "SMTs"
    type: number
    sql: {% if trend_mode._parameter_value == 'cumulative' %}${smt_cumulative}{% else %}${smt_monthly}{% endif %} ;;
    value_format_name: indian_number
  }
  measure: slt_trend {
    label: "Eligible SLTs"
    type: number
    sql: {% if trend_mode._parameter_value == 'cumulative' %}${slt_cumulative}{% else %}${slt_monthly}{% endif %} ;;
    value_format_name: indian_number
  }
  measure: one_day_trend {
    label: "One-Day Participants"
    type: number
    sql: {% if trend_mode._parameter_value == 'cumulative' %}${one_day_cumulative}{% else %}${one_day_monthly}{% endif %} ;;
    value_format_name: indian_number
  }
  measure: state_line_value {
    label: "Selected count"
    type: number
    sql: {% if trend_metric._parameter_value == 'one_day' %}{% if trend_mode._parameter_value == 'cumulative' %}${one_day_cumulative}{% else %}${one_day_monthly}{% endif %}{% else %}{% if trend_mode._parameter_value == 'cumulative' %}${smt_cumulative}{% else %}${smt_monthly}{% endif %}{% endif %} ;;
    value_format_name: indian_number
  }
}
