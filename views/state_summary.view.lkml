# =====================================================================
# state_summary - one row per State/UT with its headline counts, for the
# "All States/UTs" block of the State Dashboard: every State sees where it
# stands among all 36, plus the All-India totals.
#
# Counts come from people_roster (same rules as every other number), so a
# State's row equals that State's header tiles and the column totals equal
# the CBC Central Dashboard header tiles.
#
# Explore all_states is deliberately NOT limited by sec_user_state_access:
# it holds counts per State only (no names, no contact details, no drill
# to people), so a State Nodal Officer can compare with the other States.
#
# The State filter of the State Dashboard does not narrow this block; it
# only marks the chosen State (selected_state) in the table and the share
# card.
# =====================================================================
view: state_summary {
  label: "All States/UTs summary"
  derived_table: {
    sql:
      WITH
      r AS (
        SELECT state_id,
               COUNT(DISTINCT IF(category_code = 'SMT', person_id, NULL))     AS smt,
               COUNT(DISTINCT IF(category_code = 'SLT', person_id, NULL))     AS slt,
               COUNT(DISTINCT IF(category_code = 'ONE_DAY', person_id, NULL)) AS one_day
        FROM ${people_roster.SQL_TABLE_NAME}
        GROUP BY state_id
      ),
      bt AS (
        SELECT state_id,
               COUNTIF(batch_type = 'ONE_DAY' AND status = 'Completed') AS one_day_batches_done,
               COUNTIF(batch_type = 'SMT' AND status = 'Completed')     AS smt_batches_done
        FROM ${batch_register.SQL_TABLE_NAME}
        GROUP BY state_id
      ),
      s AS (
        SELECT d.state_id,
               COALESCE(r.smt, 0) AS smt, COALESCE(r.slt, 0) AS slt, COALESCE(r.one_day, 0) AS one_day,
               COALESCE(bt.one_day_batches_done, 0) AS one_day_batches_done,
               COALESCE(bt.smt_batches_done, 0) AS smt_batches_done
        FROM (SELECT DISTINCT state_id FROM `@{bq_dataset}.dim_state` WHERE state_id IS NOT NULL) AS d
        LEFT JOIN r  ON r.state_id = d.state_id
        LEFT JOIN bt ON bt.state_id = d.state_id
      )
      SELECT s.*,
             RANK() OVER (ORDER BY s.smt DESC)     AS smt_rank,
             RANK() OVER (ORDER BY s.one_day DESC) AS one_day_rank,
             COUNT(*) OVER ()                      AS state_total
      FROM s ;;
  }

  dimension: state_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }

  # ---- Marking the State chosen on the State Dashboard -----------------
  filter: selected_state {
    label: "Mark State/UT"
    description: "Marks a State/UT in the table without hiding the others."
    type: string
    suggest_explore: all_states
    suggest_dimension: dim_state.state_name
  }
  dimension: is_selected {
    label: "Chosen State/UT"
    type: yesno
    sql: {% if selected_state._is_filtered %}({% condition selected_state %} ${dim_state.state_name} {% endcondition %}){% else %}FALSE{% endif %} ;;
  }
  dimension: state_label {
    label: "State/UT"
    type: string
    sql: IF(${is_selected}, CONCAT('▶ ', ${dim_state.state_name}, ' (selected)'), ${dim_state.state_name}) ;;
  }

  # ---- Per State --------------------------------------------------------
  dimension: smt_rank {
    label: "Rank by SMTs"
    description: "1 = most SMTs among all 36 States/UTs (ties share a rank)."
    type: number
    sql: ${TABLE}.smt_rank ;;
  }
  dimension: one_day_rank {
    label: "Rank by One-Day Participants"
    description: "1 = most One-Day Participants among all 36 States/UTs (ties share a rank)."
    type: number
    sql: ${TABLE}.one_day_rank ;;
  }

  measure: smt_total {
    label: "SMTs trained"
    type: sum
    sql: ${TABLE}.smt ;;
    value_format_name: indian_number
  }
  measure: slt_total {
    label: "Eligible SLTs"
    type: sum
    sql: ${TABLE}.slt ;;
    value_format_name: indian_number
  }
  measure: one_day_total {
    label: "One-Day Participants"
    type: sum
    sql: ${TABLE}.one_day ;;
    value_format_name: indian_number
  }
  measure: one_day_batches_total {
    label: "One-Day batches completed"
    type: sum
    sql: ${TABLE}.one_day_batches_done ;;
    value_format_name: indian_number
  }
  measure: smt_batches_total {
    label: "SMT batches completed"
    type: sum
    sql: ${TABLE}.smt_batches_done ;;
    value_format_name: indian_number
  }
  measure: states_with_smt {
    label: "States/UTs with SMTs"
    type: count_distinct
    sql: IF(${TABLE}.smt > 0, ${state_id}, NULL) ;;
  }
  measure: states_with_one_day {
    label: "States/UTs with One-Day Participants"
    type: count_distinct
    sql: IF(${TABLE}.one_day > 0, ${state_id}, NULL) ;;
  }
  measure: state_count {
    label: "States/UTs"
    type: count_distinct
    sql: ${state_id} ;;
  }

  # ---- Chosen State, for the share card ---------------------------------
  measure: selected_name {
    hidden: yes
    type: string
    sql: MAX(IF(${is_selected}, ${dim_state.state_name}, NULL)) ;;
  }
  measure: selected_smt_share {
    label: "Chosen State/UT: share of All-India SMTs"
    type: number
    sql: SAFE_DIVIDE(SUM(IF(${is_selected}, ${TABLE}.smt, 0)), NULLIF(SUM(${TABLE}.smt), 0)) ;;
    value_format_name: percent_1
  }
  measure: selected_one_day_share {
    label: "Chosen State/UT: share of All-India One-Day Participants"
    type: number
    sql: SAFE_DIVIDE(SUM(IF(${is_selected}, ${TABLE}.one_day, 0)), NULLIF(SUM(${TABLE}.one_day), 0)) ;;
    value_format_name: percent_1
  }
  measure: selected_smt_rank {
    hidden: yes
    type: max
    sql: IF(${is_selected}, ${TABLE}.smt_rank, NULL) ;;
  }
  measure: selected_one_day_rank {
    hidden: yes
    type: max
    sql: IF(${is_selected}, ${TABLE}.one_day_rank, NULL) ;;
  }

  # ---- KPI cards (State Dashboard, All States/UTs block) ----------------
  # Tile fields: [state_summary.india_smt_card, state_summary.states_with_smt]
  measure: india_smt_card {
    hidden: yes
    type: sum
    sql: ${TABLE}.smt ;;
    value_format_name: indian_number
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/officials_solid.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>All India: State Master Trainers trained</td>
      </tr></table>
      <div style='@{kpi_big}'>{{ rendered_value }}</div>
      <div style='@{kpi_sub}'>from {{ state_summary.states_with_smt._rendered_value }} States/UTs</div>
      </div> ;;
  }
  # Tile fields: [state_summary.india_one_day_card, state_summary.states_with_one_day, state_summary.one_day_batches_total]
  measure: india_one_day_card {
    hidden: yes
    type: sum
    sql: ${TABLE}.one_day ;;
    value_format_name: indian_number
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/composite.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>All India: One-Day Participants covered</td>
      </tr></table>
      <div style='@{kpi_big}'>{{ rendered_value }}</div>
      <div style='@{kpi_sub}'>from {{ state_summary.states_with_one_day._rendered_value }} States/UTs, in {{ state_summary.one_day_batches_total._rendered_value }} completed One-Day batches</div>
      </div> ;;
  }
  # Tile fields: [state_summary.share_card, state_summary.selected_name, state_summary.selected_smt_share,
  #   state_summary.selected_one_day_share, state_summary.selected_smt_rank, state_summary.selected_one_day_rank]
  measure: share_card {
    hidden: yes
    type: count_distinct
    sql: ${state_id} ;;
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/participation.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>{% if state_summary.selected_name._value != blank %}{{ state_summary.selected_name._value }}: share of All India{% else %}Share of All India{% endif %}</td>
      </tr></table>
      {% if state_summary.selected_name._value != blank %}<div style='@{kpi_big}'>{{ state_summary.selected_smt_share._rendered_value }} <span style='@{kpi_sub}'>of SMTs</span></div>
      <div style='@{kpi_sub}'>{{ state_summary.selected_one_day_share._rendered_value }} of One-Day Participants. Rank {{ state_summary.selected_smt_rank._value }} of {{ value }} by SMTs, {{ state_summary.selected_one_day_rank._value }} by One-Day Participants.</div>{% else %}<div style='@{kpi_sub}'>Choose a State/UT in the State filter above to see its share and rank.</div>{% endif %}
      </div> ;;
  }
}
