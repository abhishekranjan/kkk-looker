# =====================================================================
# smt_activity - one row per trainer of One-Day batches: what each SMT has
# done since becoming an SMT. Used by the SMT table on the State
# Dashboard (explore smt_trainers, base = people_roster SMT rows, so every
# SMT is listed, including those who have not conducted a batch yet).
#
#   One-Day batches      not cancelled; the SMT is lead or co-trainer
#     completed / ongoing / future   same status rule as batch_register
#     as lead / as co-trainer
#   Officials trained    distinct officials marked present in the SMT's
#                        completed and ongoing One-Day batches
#   Officials enrolled   distinct officials enrolled in any of them
#   Districts covered    distinct geotag districts of those batches
#                        (District not available is not counted)
#
# An official trained by two co-trainers counts once for EACH of them, so
# these per-SMT numbers do not add up to the State's One-Day Participants
# tile; the SMT table therefore has no total row.
# =====================================================================
view: smt_activity {
  label: "SMT activity"
  derived_table: {
    sql:
      WITH
      b AS (
        SELECT batch_id, state_id, district_id, start_date, end_date, status
        FROM ${batch_register.SQL_TABLE_NAME}
        WHERE batch_type = 'ONE_DAY'
      ),
      tb AS (
        SELECT CAST(t.person_id AS STRING) AS person_id, b.batch_id, b.status, b.start_date, b.end_date,
               b.district_id, LOGICAL_OR(UPPER(t.trainer_role) = 'LEAD') AS is_lead
        FROM `@{bq_dataset}.fact_batch_trainer` AS t
        JOIN b ON b.batch_id = CAST(t.batch_id AS STRING)
        WHERE t.person_id IS NOT NULL
        GROUP BY 1, 2, 3, 4, 5, 6
      ),
      batch_agg AS (
        SELECT person_id,
               COUNT(*)                                         AS batches_total,
               COUNTIF(status = 'Completed')                    AS batches_completed,
               COUNTIF(status = 'Ongoing')                      AS batches_ongoing,
               COUNTIF(status = 'Future')                       AS batches_future,
               COUNTIF(is_lead)                                 AS batches_as_lead,
               COUNTIF(NOT is_lead)                             AS batches_as_co,
               COUNT(DISTINCT IF(status <> 'Future' AND NOT ENDS_WITH(district_id, '_NA'),
                                 district_id, NULL))            AS districts_covered,
               MIN(IF(status <> 'Future', start_date, NULL))    AS first_batch_date,
               MAX(IF(status = 'Completed', end_date, NULL))    AS last_batch_date,
               MIN(IF(status = 'Future', start_date, NULL))     AS next_batch_date
        FROM tb
        GROUP BY person_id
      ),
      people AS (
        SELECT tb.person_id,
               COUNT(DISTINCT CAST(bp.person_id AS STRING)) AS officials_enrolled,
               COUNT(DISTINCT IF(COALESCE(bp.is_attended, FALSE) AND tb.status <> 'Future',
                                 CAST(bp.person_id AS STRING), NULL)) AS officials_trained
        FROM tb
        JOIN `@{bq_dataset}.fact_batch_participant` AS bp ON CAST(bp.batch_id AS STRING) = tb.batch_id
        WHERE bp.person_id IS NOT NULL
        GROUP BY tb.person_id
      )
      SELECT a.person_id, a.batches_total, a.batches_completed, a.batches_ongoing, a.batches_future,
             a.batches_as_lead, a.batches_as_co, a.districts_covered,
             a.first_batch_date, a.last_batch_date, a.next_batch_date,
             COALESCE(p.officials_enrolled, 0) AS officials_enrolled,
             COALESCE(p.officials_trained, 0)  AS officials_trained
      FROM batch_agg AS a
      LEFT JOIN people AS p ON p.person_id = a.person_id ;;
  }

  dimension: person_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.person_id ;;
  }

  # Every number is 0 (not empty) for an SMT with no One-Day batch yet.
  dimension: batches_completed {
    label: "One-Day batches completed"
    type: number
    sql: COALESCE(${TABLE}.batches_completed, 0) ;;
    value_format_name: indian_number
  }
  dimension: batches_ongoing {
    label: "Ongoing"
    type: number
    sql: COALESCE(${TABLE}.batches_ongoing, 0) ;;
    value_format_name: indian_number
  }
  dimension: batches_future {
    label: "Scheduled (future)"
    type: number
    sql: COALESCE(${TABLE}.batches_future, 0) ;;
    value_format_name: indian_number
  }
  dimension: batches_total {
    label: "All One-Day batches"
    type: number
    sql: COALESCE(${TABLE}.batches_total, 0) ;;
    value_format_name: indian_number
  }
  dimension: batches_as_lead {
    label: "As lead trainer"
    type: number
    sql: COALESCE(${TABLE}.batches_as_lead, 0) ;;
    value_format_name: indian_number
  }
  dimension: batches_as_co {
    label: "As co-trainer"
    type: number
    sql: COALESCE(${TABLE}.batches_as_co, 0) ;;
    value_format_name: indian_number
  }
  dimension: officials_trained {
    label: "Officials trained"
    description: "Distinct officials marked present in this SMT's completed and ongoing One-Day batches."
    type: number
    sql: COALESCE(${TABLE}.officials_trained, 0) ;;
    value_format_name: indian_number
  }
  dimension: officials_enrolled {
    label: "Officials enrolled"
    description: "Distinct officials enrolled in any of this SMT's One-Day batches (including future ones)."
    type: number
    sql: COALESCE(${TABLE}.officials_enrolled, 0) ;;
    value_format_name: indian_number
  }
  dimension: districts_covered {
    label: "Districts covered"
    type: number
    sql: COALESCE(${TABLE}.districts_covered, 0) ;;
    value_format_name: indian_number
  }
  dimension: first_batch_date {
    label: "First One-Day batch"
    type: date
    datatype: date
    convert_tz: no
    sql: ${TABLE}.first_batch_date ;;
  }
  dimension: last_batch_date {
    label: "Last batch completed"
    type: date
    datatype: date
    convert_tz: no
    sql: ${TABLE}.last_batch_date ;;
  }
  dimension: next_batch_date {
    label: "Next batch starts"
    type: date
    datatype: date
    convert_tz: no
    sql: ${TABLE}.next_batch_date ;;
  }
  dimension: activity_status {
    label: "Activity"
    type: string
    sql: CASE WHEN COALESCE(${TABLE}.batches_completed, 0) + COALESCE(${TABLE}.batches_ongoing, 0) > 0 THEN 'Training officials'
              WHEN COALESCE(${TABLE}.batches_future, 0) > 0 THEN 'First batch scheduled'
              ELSE 'No batch yet' END ;;
  }

  # ---- Summary card above the SMT table (explore smt_trainers) ---------
  # Tile fields: [smt_activity.smt_summary_card, smt_activity.smts_active,
  #   smt_activity.smts_scheduled_only, smt_activity.smts_no_batch,
  #   people_roster.slt_progress_eligible, smt_activity.officials_trained_avg]
  measure: smts_active {
    label: "SMTs training officials"
    description: "SMTs with at least one completed or ongoing One-Day batch."
    type: count_distinct
    sql: IF(${batches_completed} + ${batches_ongoing} > 0, ${people_roster.person_id}, NULL) ;;
    value_format_name: indian_number
  }
  measure: smts_scheduled_only {
    label: "SMTs with only a future batch"
    type: count_distinct
    sql: IF(${batches_completed} + ${batches_ongoing} = 0 AND ${batches_future} > 0, ${people_roster.person_id}, NULL) ;;
    value_format_name: indian_number
  }
  measure: smts_no_batch {
    label: "SMTs with no batch yet"
    type: count_distinct
    sql: IF(${batches_total} = 0, ${people_roster.person_id}, NULL) ;;
    value_format_name: indian_number
  }
  measure: officials_trained_avg {
    label: "Officials trained per active SMT"
    type: average
    sql: IF(${batches_completed} + ${batches_ongoing} > 0, ${officials_trained}, NULL) ;;
    value_format_name: decimal_1
  }
  measure: smt_summary_card {
    hidden: yes
    type: count_distinct
    sql: ${people_roster.person_id} ;;
    value_format_name: indian_number
    html: <table style='@{pbar_table}'><tr>
      <td style='@{pbar_cell}'><span style='@{pbar_label}'>SMTs</span><span style='@{pbar_value}'>{{ rendered_value }}</span><span style='@{pbar_small}'>State Master Trainers in scope</span></td>
      <td style='@{pbar_cell}'><span style='@{pbar_label}'>Training officials</span><span style='@{pbar_value}'>{{ smt_activity.smts_active._rendered_value }}</span><span style='@{pbar_small}'>Completed or ongoing One-Day batch</span></td>
      <td style='@{pbar_cell}'><span style='@{pbar_label}'>First batch scheduled</span><span style='@{pbar_value}'>{{ smt_activity.smts_scheduled_only._rendered_value }}</span><span style='@{pbar_small}'>Only a future batch so far</span></td>
      <td style='@{pbar_cell}'><span style='@{pbar_label}'>No batch yet</span><span style='@{pbar_value}'>{{ smt_activity.smts_no_batch._rendered_value }}</span><span style='@{pbar_small}'>No One-Day batch recorded</span></td>
      <td style='@{pbar_cell}'><span style='@{pbar_label}'>Eligible SLTs</span><span style='@{pbar_value}'>{{ people_roster.slt_progress_eligible._rendered_value }}</span><span style='@{pbar_small}'>Met the SLT rule (@{slt_min_batches} batches)</span></td>
      <td style='@{pbar_cell}'><span style='@{pbar_label}'>Officials trained per active SMT</span><span style='@{pbar_value}'>{{ smt_activity.officials_trained_avg._rendered_value | default: '0' }}</span><span style='@{pbar_small}'>Average, active SMTs only</span></td>
      </tr></table> ;;
  }
}
