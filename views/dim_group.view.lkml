# =====================================================================
# dim_group - Group A, B, C, D, Contractual Staff, plus a guaranteed
# "Group not available" row (group_id NA). Group is read from the iGOT
# profile (dim_person.group_id); anything that does not match a row here
# is counted under "Group not available".
# =====================================================================
view: dim_group {
  label: "Group"
  derived_table: {
    sql:
      SELECT CAST(group_id AS STRING)                    AS group_id,
             ANY_VALUE(group_name)                       AS group_name,
             MIN(SAFE_CAST(group_sort_order AS INT64))   AS group_sort_order
      FROM `@{bq_dataset}.dim_group`
      WHERE group_id IS NOT NULL AND UPPER(CAST(group_id AS STRING)) <> 'NA'
      GROUP BY 1
      UNION ALL
      SELECT 'NA', 'Group not available', 99 ;;
  }

  dimension: group_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.group_id ;;
  }

  dimension: group_name {
    label: "Group"
    type: string
    sql: ${TABLE}.group_name ;;
    order_by_field: group_sort
  }

  dimension: group_sort {
    hidden: yes
    type: number
    sql: COALESCE(${TABLE}.group_sort_order, 98) ;;
  }
}
