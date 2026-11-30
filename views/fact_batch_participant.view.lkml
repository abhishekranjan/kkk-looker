# =====================================================================
# fact_batch_participant - one row per person enrolled in a batch, with
# attendance. Base of the "List of Participants" of each batch.
# Repeated rows for the same person and batch are collapsed.
# =====================================================================
view: fact_batch_participant {
  label: "Batch participant"
  derived_table: {
    sql:
      SELECT CAST(batch_id AS STRING)  AS batch_id,
             CAST(person_id AS STRING) AS person_id,
             MIN(enrolled_at)          AS enrolled_at,
             LOGICAL_OR(COALESCE(is_attended, FALSE)) AS is_attended,
             MIN(attendance_date)      AS attendance_date
      FROM `@{bq_dataset}.fact_batch_participant`
      WHERE batch_id IS NOT NULL AND person_id IS NOT NULL
      GROUP BY 1, 2 ;;
  }

  dimension: pk {
    primary_key: yes
    hidden: yes
    type: string
    sql: CONCAT(${TABLE}.batch_id, '|', ${TABLE}.person_id) ;;
  }
  dimension: batch_id {
    hidden: yes
    type: string
    sql: ${TABLE}.batch_id ;;
  }
  dimension: person_id {
    hidden: yes
    type: string
    sql: ${TABLE}.person_id ;;
  }
  dimension_group: enrolled {
    label: "Enrolled"
    type: time
    timeframes: [raw, date]
    datatype: timestamp
    sql: ${TABLE}.enrolled_at ;;
  }
  dimension: attendance {
    label: "Attendance"
    type: string
    sql: CASE WHEN ${TABLE}.is_attended THEN 'Present'
              WHEN ${TABLE}.attendance_date IS NOT NULL THEN 'Absent'
              ELSE 'Not marked' END ;;
  }
  dimension_group: attendance_marked {
    label: "Attendance marked"
    type: time
    timeframes: [raw, date]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.attendance_date ;;
  }

  # In batch tables: click the number to list the people of that batch.
  measure: participants {
    label: "List of participants"
    description: "Officials enrolled in the batch. Click the number to see them."
    type: count_distinct
    sql: ${person_id} ;;
    value_format_name: indian_number
    drill_fields: [dim_person.person_id, dim_person.full_name, dim_person.designation, dim_person.department_label,
                   dim_group.group_name, dim_person.mobile, dim_person.email, attendance, attendance_marked_date]
  }
  measure: present {
    label: "Present"
    type: count_distinct
    sql: ${person_id} ;;
    filters: [attendance: "Present"]
    value_format_name: indian_number
  }
}
