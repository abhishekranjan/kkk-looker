# =====================================================================
# dim_state - the 36 States/UTs with Zone and Annexure (plan) group.
# Joined into every explore; is_accessible is the row-level-security
# predicate used by every explore's sql_always_where.
# =====================================================================
view: dim_state {
  sql_table_name: `@{bq_dataset}.dim_state` ;;
  label: "State/UT"

  dimension: state_id {
    primary_key: yes
    label: "State/UT code"
    type: string
    sql: ${TABLE}.state_id ;;
  }

  dimension: state_name {
    label: "State/UT"
    type: string
    sql: ${TABLE}.state_name ;;
    link: {
      label: "Open the State Dashboard"
      url: "/dashboards/karmayogi_kartavya_karyakram::state_dashboard?State={{ value | url_encode }}&theme=@{ui_theme}"
    }
    link: {
      label: "Individual data for this State/UT"
      url: "/dashboards/karmayogi_kartavya_karyakram::download_centre?State={{ value | url_encode }}&theme=@{ui_theme}"
    }
  }

  # Region key for the India map: the st_nm property in
  # maps/india_states.topojson. Common spelling variants are normalised;
  # keep dim_state.state_name on the canonical names (README, section 6)
  # so the map click opens the right State Dashboard.
  dimension: state_map_name {
    label: "State/UT (map)"
    type: string
    map_layer_name: india_states
    sql: CASE UPPER(TRIM(${TABLE}.state_name))
           WHEN 'NCT OF DELHI'                         THEN 'Delhi'
           WHEN 'DELHI NCT'                            THEN 'Delhi'
           WHEN 'NEW DELHI'                            THEN 'Delhi'
           WHEN 'ORISSA'                               THEN 'Odisha'
           WHEN 'PONDICHERRY'                          THEN 'Puducherry'
           WHEN 'UTTARANCHAL'                          THEN 'Uttarakhand'
           WHEN 'TELENGANA'                            THEN 'Telangana'
           WHEN 'ANDAMAN & NICOBAR ISLANDS'            THEN 'Andaman and Nicobar Islands'
           WHEN 'ANDAMAN AND NICOBAR'                  THEN 'Andaman and Nicobar Islands'
           WHEN 'JAMMU & KASHMIR'                      THEN 'Jammu and Kashmir'
           WHEN 'DADRA & NAGAR HAVELI AND DAMAN & DIU' THEN 'Dadra and Nagar Haveli and Daman and Diu'
           WHEN 'DADRA AND NAGAR HAVELI'               THEN 'Dadra and Nagar Haveli and Daman and Diu'
           WHEN 'DAMAN AND DIU'                        THEN 'Dadra and Nagar Haveli and Daman and Diu'
           ELSE REGEXP_REPLACE(
                  REGEXP_REPLACE(INITCAP(LOWER(TRIM(${TABLE}.state_name))), r'\bAnd\b', 'and'),
                  r'\bOf\b', 'of')
         END ;;
    link: {
      label: "Open the State Dashboard"
      url: "/dashboards/karmayogi_kartavya_karyakram::state_dashboard?State={{ value | url_encode }}&theme=@{ui_theme}"
    }
    link: {
      label: "Individual data for this State/UT"
      url: "/dashboards/karmayogi_kartavya_karyakram::download_centre?State={{ value | url_encode }}&theme=@{ui_theme}"
    }
  }

  dimension: state_type {
    label: "State or UT"
    type: string
    sql: ${TABLE}.state_type ;;
  }

  # Official CBC zone mapping: North 12, South 10, East 9, West 5.
  dimension: zone {
    label: "Zone"
    type: string
    sql: ${TABLE}.zone ;;
    order_by_field: zone_sort
  }
  dimension: zone_sort {
    hidden: yes
    type: number
    sql: CASE ${TABLE}.zone WHEN 'North' THEN 1 WHEN 'South' THEN 2
                             WHEN 'East' THEN 3 WHEN 'West' THEN 4 ELSE 9 END ;;
  }

  # Annexure A = 8 Priority States, Annexure B = the other 28 States/UTs.
  dimension: annexure {
    label: "Annexure"
    type: string
    sql: UPPER(TRIM(${TABLE}.annexure)) ;;
  }
  dimension: annexure_label {
    label: "Plan group"
    type: string
    sql: CASE UPPER(TRIM(${TABLE}.annexure))
           WHEN 'A' THEN 'Annexure A: Priority States'
           WHEN 'B' THEN 'Annexure B: Other States/UTs'
           ELSE 'Annexure not set' END ;;
  }

  dimension: programme_coordinator {
    label: "Programme coordinator"
    type: string
    sql: ${TABLE}.programme_coordinator ;;
  }

  # Row-level security: TRUE for the States the signed-in user may see
  # (access_scope reads sec_user_state_access for the user's e-mail).
  dimension: is_accessible {
    hidden: yes
    type: yesno
    sql: ${TABLE}.state_id IN (SELECT state_id FROM ${access_scope.SQL_TABLE_NAME}) ;;
  }

  measure: state_count {
    label: "States/UTs"
    type: count_distinct
    sql: ${state_id} ;;
    value_format_name: indian_number
  }
}
