# =====================================================================
# department_rank - rank of each department inside the current scope,
# by One-Day Participants (then all people), for the department chart:
# top 10 departments get their own bar, the rest go under "Others"
# (click the Others bar to expand it into the full list).
#
# The chart tile maps the dashboard's State and Zone filters to the two
# filter fields below. Each one both ranks the departments inside that
# scope (templated filter in the derived table) and filters the chart
# itself (its sql: clause), so bars and ranking always share one scope.
# When e-mail access control is on (restrict_by_email), the viewer's access
# is applied too, so a State Nodal Officer gets the ranking of their own State.
# =====================================================================
view: department_rank {
  derived_table: {
    sql:
      SELECT department_label,
             ROW_NUMBER() OVER (ORDER BY one_day DESC, people DESC, department_label) AS dept_rank
      FROM (
        SELECT r.department_label,
               COUNT(DISTINCT IF(r.category_code = 'ONE_DAY', r.person_id, NULL)) AS one_day,
               COUNT(DISTINCT r.roster_key) AS people
        FROM ${people_roster.SQL_TABLE_NAME} AS r
        JOIN `@{bq_dataset}.dim_state` AS s ON s.state_id = r.state_id
        WHERE r.department_label <> 'Department not available'
          AND (NOT @{restrict_by_email} OR s.state_id IN (SELECT state_id FROM ${access_scope.SQL_TABLE_NAME}))
          AND {% condition scope_state %} s.state_name {% endcondition %}
          AND {% condition scope_zone %} s.zone {% endcondition %}
        GROUP BY 1
      ) AS d ;;
  }

  filter: scope_state {
    label: "State/UT (department chart)"
    type: string
    suggest_explore: participants
    suggest_dimension: dim_state.state_name
    sql: {% condition scope_state %} ${dim_state.state_name} {% endcondition %} ;;
  }
  filter: scope_zone {
    label: "Zone (department chart)"
    type: string
    suggest_explore: participants
    suggest_dimension: dim_state.zone
    sql: {% condition scope_zone %} ${dim_state.zone} {% endcondition %} ;;
  }

  dimension: department_label {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.department_label ;;
  }

  dimension: dept_rank {
    label: "Department rank (in scope)"
    type: number
    sql: ${TABLE}.dept_rank ;;
  }

  # Chart axis: top 10 by name, then "Others", then "Department not available".
  dimension: department_bucket {
    label: "Department (top 10)"
    type: string
    sql: CASE
           WHEN ${people_roster.department_label} = 'Department not available' THEN 'Department not available'
           WHEN ${TABLE}.dept_rank <= 10 THEN ${people_roster.department_label}
           ELSE 'Others' END ;;
    order_by_field: department_bucket_sort
  }
  dimension: department_bucket_sort {
    hidden: yes
    type: number
    sql: CASE
           WHEN ${people_roster.department_label} = 'Department not available' THEN 12
           WHEN ${TABLE}.dept_rank <= 10 THEN ${TABLE}.dept_rank
           ELSE 11 END ;;
  }
}
