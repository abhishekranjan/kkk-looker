# =====================================================================
# viewer - one row describing the signed-in user: role name(s) for the
# "Logged-in role" stamp, whether they are a CBC admin (who alone see the
# data-quality warnings), and which States/UTs they can see.
# Cross-joined (1 row) into page_ui, geo and participants.
# =====================================================================
view: viewer {
  derived_table: {
    sql:
      WITH me AS (
        SELECT sa.state_id, r.role_name, r.scope, r.is_cbc_admin
        FROM `@{bq_dataset}.sec_user_state_access` AS sa
        LEFT JOIN `@{bq_dataset}.dim_role` AS r ON r.role_id = sa.role_id
        WHERE LOWER(TRIM(sa.user_email)) = LOWER(TRIM('{{ _user_attributes['email'] }}'))
          AND @{as_on_date} BETWEEN COALESCE(SAFE_CAST(sa.valid_from AS DATE), DATE '1900-01-01')
                                AND COALESCE(SAFE_CAST(sa.valid_to AS DATE), DATE '9999-12-31')
      )
      SELECT
        1 AS viewer_key,
        LOWER(TRIM('{{ _user_attributes['email'] }}')) AS signed_in_email,
        COALESCE((SELECT STRING_AGG(DISTINCT role_name, ', ') FROM me),
                 IF(@{restrict_by_email}, 'No role assigned', 'All users (open access)')) AS role_names,
        COALESCE((SELECT LOGICAL_OR(COALESCE(is_cbc_admin, FALSE)) FROM me), FALSE)         AS is_cbc_admin,
        (NOT @{restrict_by_email})
          OR COALESCE((SELECT LOGICAL_OR(UPPER(state_id) = 'ALL' OR UPPER(COALESCE(scope, '')) IN ('NATIONAL', 'ALL_STATES')) FROM me), FALSE) AS is_national,
        (SELECT STRING_AGG(st.state_name, ', ' ORDER BY st.state_name)
           FROM `@{bq_dataset}.dim_state` AS st
           JOIN ${access_scope.SQL_TABLE_NAME} AS acc ON acc.state_id = st.state_id) AS accessible_states,
        IF(@{restrict_by_email},
           (SELECT COUNT(*) FROM ${access_scope.SQL_TABLE_NAME}),
           (SELECT COUNT(*) FROM `@{bq_dataset}.dim_state`)) AS accessible_state_count ;;
  }

  dimension: viewer_key {
    primary_key: yes
    hidden: yes
    type: number
    sql: ${TABLE}.viewer_key ;;
  }

  measure: signed_in_email {
    label: "Signed in as"
    type: string
    sql: MAX(${TABLE}.signed_in_email) ;;
  }
  measure: role_label {
    label: "Logged-in role"
    type: string
    sql: MAX(${TABLE}.role_names) ;;
  }
  measure: accessible_states {
    label: "States/UTs you can see"
    type: string
    sql: MAX(${TABLE}.accessible_states) ;;
  }
  measure: accessible_state_count {
    label: "No. of States/UTs you can see"
    type: max
    sql: ${TABLE}.accessible_state_count ;;
  }
  measure: is_cbc_admin_flag {
    hidden: yes
    type: max
    sql: IF(${TABLE}.is_cbc_admin, 1, 0) ;;
  }
  measure: is_national_flag {
    hidden: yes
    type: max
    sql: IF(${TABLE}.is_national, 1, 0) ;;
  }
}
