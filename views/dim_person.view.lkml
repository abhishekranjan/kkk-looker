# =====================================================================
# dim_person - iGOT Karmayogi profile of everyone in the programme
# (SMTs, trainers, enrolled officials). One row per person: if the load
# ever holds two versions of a profile, the latest one is kept, so joins
# never double-count. Used by the batch participant lists; people_roster
# applies the same rules for the counts.
# =====================================================================
view: dim_person {
  label: "Participant profile"
  derived_table: {
    sql:
      SELECT person_id, full_name, designation, department_label, group_id, mobile, email
      FROM (
        SELECT
          CAST(p.person_id AS STRING) AS person_id,
          p.full_name,
          p.designation,
          COALESCE(NULLIF(TRIM(p.department_name), ''), NULLIF(TRIM(p.organisation_name), ''),
                   'Department not available') AS department_label,
          COALESCE(g.group_id, 'NA') AS group_id,
          p.mobile,
          p.email,
          ROW_NUMBER() OVER (PARTITION BY p.person_id ORDER BY p.profile_updated_at DESC) AS rn
        FROM `@{bq_dataset}.dim_person` AS p
        LEFT JOIN (
          SELECT DISTINCT CAST(group_id AS STRING) AS group_id
          FROM `@{bq_dataset}.dim_group`
          WHERE group_id IS NOT NULL AND UPPER(CAST(group_id AS STRING)) <> 'NA'
        ) AS g ON g.group_id = CAST(p.group_id AS STRING)
        WHERE p.person_id IS NOT NULL
      ) AS x
      WHERE rn = 1 ;;
  }

  dimension: person_id {
    primary_key: yes
    label: "iGOT user ID"
    type: string
    sql: ${TABLE}.person_id ;;
  }
  dimension: full_name {
    label: "Name"
    type: string
    sql: ${TABLE}.full_name ;;
  }
  dimension: designation {
    label: "Designation"
    type: string
    sql: ${TABLE}.designation ;;
  }
  dimension: department_label {
    label: "Department or organisation"
    type: string
    sql: ${TABLE}.department_label ;;
  }
  dimension: group_id {
    hidden: yes
    type: string
    sql: ${TABLE}.group_id ;;
  }
  dimension: mobile {
    label: "Mobile"
    type: string
    sql: ${TABLE}.mobile ;;
  }
  dimension: email {
    label: "Email"
    type: string
    sql: ${TABLE}.email ;;
  }
}
