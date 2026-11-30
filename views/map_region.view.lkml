# =====================================================================
# map_region - the 36 States/UTs plus two "scale anchor" rows, for the
# static India maps of the CBC Central Dashboard (India map, target map).
#
# Why anchors: a static region map has no fixed colour range; it spreads
# its colours between the lowest and highest value it is given. The
# anchors (two invisible ~1 km shapes in maps/india_states.topojson) always
# carry the lowest (0) and highest (2) colour codes, so 0 is always red,
# 1 yellow and 2 green, whatever the Zone/State filter or switch leaves
# on the map. States with no colour (empty) are drawn grey.
#
# The map tiles listen to the Zone and State filters through zone_scope and
# state_scope, which never remove the anchors.
# =====================================================================
view: map_region {
  derived_table: {
    sql:
      SELECT state_id, state_name, zone, FALSE AS is_anchor, CAST(NULL AS INT64) AS anchor_value
      FROM `@{bq_dataset}.dim_state`
      UNION ALL SELECT '__scale_low', '__scale_low', CAST(NULL AS STRING), TRUE, 0
      UNION ALL SELECT '__scale_high', '__scale_high', CAST(NULL AS STRING), TRUE, 2 ;;
  }

  dimension: state_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: is_anchor {
    hidden: yes
    type: yesno
    sql: ${TABLE}.is_anchor ;;
  }

  # Region key: st_nm of maps/india_states.topojson (anchors keep their own key).
  dimension: region {
    label: "State/UT"
    type: string
    map_layer_name: india_states
    sql: IF(${TABLE}.is_anchor, ${TABLE}.state_name, ${dim_state.state_map_name}) ;;
    link: {
      label: "Open the State Dashboard"
      url: "/dashboards/karmayogi_kartavya_karyakram::state_dashboard?State={{ value | url_encode }}&theme=@{ui_theme}"
    }
  }

  # Scope filters (the dashboard's Zone and State filters map to these).
  filter: zone_scope {
    label: "Zone (map)"
    type: string
    suggest_explore: geo
    suggest_dimension: dim_state.zone
    sql: ({% condition zone_scope %} ${TABLE}.zone {% endcondition %} OR ${TABLE}.is_anchor) ;;
  }
  filter: state_scope {
    label: "State/UT (map)"
    type: string
    suggest_explore: geo
    suggest_dimension: dim_state.state_name
    sql: ({% condition state_scope %} ${TABLE}.state_name {% endcondition %} OR ${TABLE}.is_anchor) ;;
  }

  # India map: colour code by the State map shows switch (0 red, 1 yellow, 2 green, empty grey).
  #   Overall status : 2 One-Day training Completed, 1 SMT training Completed, 0 neither
  #   SMTs           : 1 if SMT training Completed, otherwise empty
  #   One-Day        : 2 if One-Day training Completed, otherwise empty
  #   Eligible SLTs  : 1 where the State has Eligible SLTs, otherwise empty
  measure: status_colour {
    label: "Status colour"
    description: "Colour code for the India map (see the legend above the map)."
    type: number
    sql: CASE
           WHEN LOGICAL_OR(${TABLE}.is_anchor) THEN MAX(${TABLE}.anchor_value)
         {% if fact_state_snapshot.state_map_metric._parameter_value == 'smt' %}
           WHEN MAX(IF(${fact_state_snapshot.is_smt_completed}, 1, 0)) = 1 THEN 1
         {% elsif fact_state_snapshot.state_map_metric._parameter_value == 'one_day' %}
           WHEN MAX(IF(${fact_state_snapshot.is_one_day_completed}, 1, 0)) = 1 THEN 2
         {% elsif fact_state_snapshot.state_map_metric._parameter_value == 'slt' %}
           WHEN ${people_roster.slt_count} > 0 THEN 1
         {% else %}
           WHEN MAX(IF(${fact_state_snapshot.is_one_day_completed}, 1, 0)) = 1 THEN 2
           WHEN MAX(IF(${fact_state_snapshot.is_smt_completed}, 1, 0)) = 1 THEN 1
           ELSE 0
         {% endif %}
         END ;;
    value_format: "[=0]\"Red\";[=1]\"Yellow\";\"Green\""
  }

  # Target map: 0 Not achieved (red), 1 In progress (yellow), 2 Achieved (green); Upcoming empty (grey).
  measure: target_colour {
    label: "Target status"
    type: number
    sql: CASE
           WHEN LOGICAL_OR(${TABLE}.is_anchor) THEN MAX(${TABLE}.anchor_value)
           ELSE MAX(CASE ${target_tracking.target_status}
                      WHEN 'Not achieved' THEN 0 WHEN 'In progress' THEN 1 WHEN 'Achieved' THEN 2 END)
         END ;;
    value_format: "[=0]\"Not achieved\";[=1]\"In progress\";\"Achieved\""
  }
}
