# =====================================================================
# state_district_map - the India map of the State Dashboard: the chosen
# State/UT drawn district by district, every other State/UT drawn whole,
# in the same red / yellow / green as the CBC Central Dashboard map.
#
# Shapes: maps/india_states_districts.topojson (layer
# india_states_districts): all districts first, then all States, then two
# invisible scale anchors. Looker draws borders as one layer over all the
# colours, so district shapes share no borders and are shrunk by a hair:
# no district lines are drawn anywhere, and the chosen State's districts
# are separated by thin white gaps. Only shapes given a colour are
# painted; the rest are transparent (empty_color on the tile). So:
#   no State chosen  -> States only (districts get no colour)
#   State chosen     -> its district rows + the other States' rows; the
#                       chosen State's own outline is left transparent, so
#                       its districts show through.
#
# Colour code (0 red, 1 yellow, 2 green, 3 grey; anchors fix the scale):
#   Map shows        State/UT (as on the Central map)      District
#   Overall status   2 One-Day training Completed,         2 One-Day Participants
#                    1 SMT training Completed, 0 neither   1 SMTs only, 0 none
#   SMTs             1 SMT training Completed, else 3      1 has SMTs, else 3
#   One-Day          2 One-Day training Completed, else 3  2 has One-Day, else 3
#   Eligible SLTs    1 has Eligible SLTs, else 3           1 has SLTs, else 3
#
# Explore state_district_map holds counts only (no names, no drill to
# people), so it is not limited by sec_user_state_access: every State sees
# where the others stand, as on the All-India tiles.
# =====================================================================
view: state_district_map {
  derived_table: {
    sql:
      WITH
      by_district AS (
        SELECT state_id, district_id,
               COUNT(DISTINCT IF(category_code = 'SMT', person_id, NULL))     AS smt,
               COUNT(DISTINCT IF(category_code = 'SLT', person_id, NULL))     AS slt,
               COUNT(DISTINCT IF(category_code = 'ONE_DAY', person_id, NULL)) AS one_day
        FROM ${people_roster.SQL_TABLE_NAME}
        GROUP BY 1, 2
      ),
      by_state AS (
        SELECT state_id, SUM(smt) AS smt, SUM(slt) AS slt, SUM(one_day) AS one_day
        FROM by_district
        GROUP BY 1
      ),
      snap AS (
        SELECT state_id,
               UPPER(TRIM(smt_status)) = 'COMPLETED'     AS smt_done,
               UPPER(TRIM(one_day_status)) = 'COMPLETED' AS one_day_done
        FROM ${fact_state_snapshot.SQL_TABLE_NAME}
      )
      SELECT CONCAT('S|', s.state_id) AS pk, 'state' AS level, s.state_id,
             CAST(NULL AS STRING) AS map_key, CAST(NULL AS STRING) AS district_name,
             COALESCE(b.smt, 0) AS smt, COALESCE(b.slt, 0) AS slt, COALESCE(b.one_day, 0) AS one_day,
             COALESCE(n.smt_done, FALSE) AS smt_done, COALESCE(n.one_day_done, FALSE) AS one_day_done,
             CAST(NULL AS INT64) AS anchor_value
      FROM (SELECT DISTINCT state_id FROM `@{bq_dataset}.dim_state` WHERE state_id IS NOT NULL) AS s
      LEFT JOIN by_state AS b ON b.state_id = s.state_id
      LEFT JOIN snap AS n ON n.state_id = s.state_id
      UNION ALL
      SELECT CONCAT('D|', r.map_key), 'district', r.state_id, r.map_key, r.district_label,
             COALESCE(b.smt, 0), COALESCE(b.slt, 0), COALESCE(b.one_day, 0), FALSE, FALSE, NULL
      FROM ${district_region.SQL_TABLE_NAME} AS r
      LEFT JOIN by_district AS b ON b.district_id = r.district_id AND b.state_id = r.state_id
      UNION ALL SELECT 'A|low', 'anchor', NULL, '__scale_low', NULL, 0, 0, 0, FALSE, FALSE, 0
      UNION ALL SELECT 'A|high', 'anchor', NULL, '__scale_high', NULL, 0, 0, 0, FALSE, FALSE, 3 ;;
  }

  dimension: pk {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.pk ;;
  }
  dimension: level {
    hidden: yes
    type: string
    sql: ${TABLE}.level ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }

  # Shape key in maps/india_states_districts.topojson (property map_key):
  # State name for States, "District (State)" for districts.
  dimension: region {
    label: "State/UT or district"
    type: string
    map_layer_name: india_states_districts
    sql: CASE ${TABLE}.level WHEN 'state' THEN ${dim_state.state_map_name} ELSE ${TABLE}.map_key END ;;
  }

  # The State Dashboard's State filter: that State is shown by district,
  # every other State whole.
  filter: focus_state {
    label: "State/UT shown by district"
    type: string
    suggest_explore: geo
    suggest_dimension: dim_state.state_name
    sql: (${TABLE}.level = 'anchor'
          OR (${TABLE}.level = 'state' AND NOT ({% condition focus_state %} ${dim_state.state_name} {% endcondition %}))
          OR (${TABLE}.level = 'district' AND ({% condition focus_state %} ${dim_state.state_name} {% endcondition %}))) ;;
  }
  parameter: map_metric {
    label: "Map shows"
    type: unquoted
    default_value: "overall"
    allowed_value: { label: "Overall status" value: "overall" }
    allowed_value: { label: "State Master Trainers" value: "smt" }
    allowed_value: { label: "One-Day Participants" value: "one_day" }
    allowed_value: { label: "Eligible SLTs" value: "slt" }
  }

  measure: status_colour {
    label: "Status"
    type: number
    sql: CASE
           WHEN LOGICAL_OR(${TABLE}.level = 'anchor') THEN MAX(${TABLE}.anchor_value)
           -- no State chosen: districts get no colour (transparent), States only
           WHEN LOGICAL_OR(${TABLE}.level = 'district') AND {% if focus_state._is_filtered %}FALSE{% else %}TRUE{% endif %} THEN NULL
         {% if map_metric._parameter_value == 'smt' %}
           WHEN LOGICAL_OR(${TABLE}.level = 'state') THEN IF(LOGICAL_OR(${TABLE}.smt_done), 1, 3)
           ELSE IF(SUM(${TABLE}.smt) > 0, 1, 3)
         {% elsif map_metric._parameter_value == 'one_day' %}
           WHEN LOGICAL_OR(${TABLE}.level = 'state') THEN IF(LOGICAL_OR(${TABLE}.one_day_done), 2, 3)
           ELSE IF(SUM(${TABLE}.one_day) > 0, 2, 3)
         {% elsif map_metric._parameter_value == 'slt' %}
           ELSE IF(SUM(${TABLE}.slt) > 0, 1, 3)
         {% else %}
           WHEN LOGICAL_OR(${TABLE}.level = 'state')
             THEN CASE WHEN LOGICAL_OR(${TABLE}.one_day_done) THEN 2 WHEN LOGICAL_OR(${TABLE}.smt_done) THEN 1 ELSE 0 END
           ELSE CASE WHEN SUM(${TABLE}.one_day) > 0 THEN 2 WHEN SUM(${TABLE}.smt) > 0 THEN 1 ELSE 0 END
         {% endif %}
         END ;;
    value_format_name: decimal_0
  }
  measure: smt_total {
    label: "SMTs"
    type: sum
    sql: ${TABLE}.smt ;;
    value_format_name: indian_number
  }
  measure: one_day_total {
    label: "One-Day Participants"
    type: sum
    sql: ${TABLE}.one_day ;;
    value_format_name: indian_number
  }
  measure: slt_total {
    label: "Eligible SLTs"
    type: sum
    sql: ${TABLE}.slt ;;
    value_format_name: indian_number
  }
}
