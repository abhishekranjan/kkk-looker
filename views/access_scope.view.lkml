# =====================================================================
# access_scope - the State/UT ids the signed-in Looker user may see,
# from sec_user_state_access, matched on the user's iGOT user ID (Looker
# user attribute user_id) or their e-mail (manifest: access_match), valid today.
#   state_id = 'ALL', or a role whose scope is NATIONAL or ALL_STATES -> all 36
#   state_id = a State code                             -> that State
# No matching row -> no States: the user sees empty dashboards. Looker
# developers and admins need a row too (README, section 4).
#
# Not an explore. Referenced through ${access_scope.SQL_TABLE_NAME} by
# dim_state.is_accessible (every explore) and by department_rank.
# =====================================================================
view: access_scope {
  derived_table: {
    sql:
      SELECT DISTINCT s.state_id
      FROM `@{bq_dataset}.sec_user_state_access` AS sa
      LEFT JOIN `@{bq_dataset}.dim_role` AS r ON r.role_id = sa.role_id
      CROSS JOIN `@{bq_dataset}.dim_state` AS s
      WHERE @{access_match}
        AND @{as_on_date} BETWEEN COALESCE(SAFE_CAST(sa.valid_from AS DATE), DATE '1900-01-01')
                              AND COALESCE(SAFE_CAST(sa.valid_to AS DATE), DATE '9999-12-31')
        AND (sa.state_id = s.state_id
             OR UPPER(sa.state_id) = 'ALL'
             OR UPPER(COALESCE(r.scope, '')) IN ('NATIONAL', 'ALL_STATES')) ;;
  }

  dimension: state_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
}
