# =====================================================================
# course_feedback - one row per review / recommendation submitted by an
# official for a course of the programme (table fact_course_feedback,
# see dataset_design/). Used by the "Course feedback" block of the CBC
# Central Dashboard.
#
#   State/UT     State of the batch the feedback is about; else the
#                State given in the feedback row; else the official's
#                SMT / One-Day State (people_roster); else iGOT profile
#   Completed    is_course_completed when the source sends it; else
#                attendance marked present in that batch; else the
#                official is an SMT or One-Day Participant. The dashboard
#                shows feedback from officials who completed only.
#   Rating       1 to 5; any other value is treated as not given.
#
# Reviewer name, designation and department are shown; mobile and e-mail
# are not.
# =====================================================================
view: course_feedback {
  label: "Course feedback"
  derived_table: {
    sql:
      WITH
      f AS (
        SELECT CAST(feedback_id AS STRING) AS feedback_id,
               CAST(person_id AS STRING)   AS person_id,
               CAST(batch_id AS STRING)    AS batch_id,
               CAST(course_id AS STRING)   AS course_id,
               course_name, state_id, rating, would_recommend,
               review_text, recommendation_text, is_course_completed, submitted_at
        FROM `@{bq_dataset}.fact_course_feedback`
        WHERE feedback_id IS NOT NULL
      ),
      person AS (
        SELECT person_id, full_name, designation, department_label, profile_state_id
        FROM (
          SELECT CAST(person_id AS STRING) AS person_id, full_name, designation, profile_state_id,
                 COALESCE(NULLIF(TRIM(department_name), ''), NULLIF(TRIM(organisation_name), ''),
                          'Department not available') AS department_label,
                 ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY profile_updated_at DESC) AS rn
          FROM `@{bq_dataset}.dim_person`
          WHERE person_id IS NOT NULL
        ) AS x
        WHERE rn = 1
      ),
      batch AS (
        SELECT CAST(batch_id AS STRING) AS batch_id, batch_type, state_id
        FROM `@{bq_dataset}.fact_batch`
        WHERE batch_id IS NOT NULL
      ),
      attended AS (
        SELECT CAST(batch_id AS STRING) AS batch_id, CAST(person_id AS STRING) AS person_id,
               LOGICAL_OR(COALESCE(is_attended, FALSE)) AS attended
        FROM `@{bq_dataset}.fact_batch_participant`
        GROUP BY 1, 2
      ),
      roster AS (
        SELECT person_id, state_id
        FROM (
          SELECT person_id, state_id,
                 ROW_NUMBER() OVER (PARTITION BY person_id
                                    ORDER BY CASE category_code WHEN 'SMT' THEN 1 WHEN 'ONE_DAY' THEN 2 ELSE 3 END) AS rn
          FROM ${people_roster.SQL_TABLE_NAME}
        ) AS x
        WHERE rn = 1
      )
      SELECT
        f.feedback_id,
        f.person_id,
        f.batch_id,
        f.course_id,
        f.course_name,
        COALESCE(b.state_id, f.state_id, ro.state_id, p.profile_state_id) AS state_id,
        b.batch_type,
        IF(f.rating BETWEEN 1 AND 5, f.rating, NULL) AS rating,
        f.would_recommend,
        NULLIF(TRIM(f.review_text), '')         AS review_text,
        NULLIF(TRIM(f.recommendation_text), '') AS recommendation_text,
        COALESCE(f.is_course_completed, a.attended, ro.person_id IS NOT NULL) AS has_completed,
        f.submitted_at,
        p.full_name,
        p.designation,
        p.department_label
      FROM f
      LEFT JOIN batch AS b    ON b.batch_id = f.batch_id
      LEFT JOIN attended AS a ON a.batch_id = f.batch_id AND a.person_id = f.person_id
      LEFT JOIN roster AS ro  ON ro.person_id = f.person_id
      LEFT JOIN person AS p   ON p.person_id = f.person_id ;;
  }

  dimension: feedback_id {
    primary_key: yes
    label: "Feedback ID"
    type: string
    sql: ${TABLE}.feedback_id ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: person_id {
    label: "iGOT user ID"
    type: string
    sql: ${TABLE}.person_id ;;
  }
  dimension: reviewer_name {
    label: "Official"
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
  dimension: course_name {
    label: "Course"
    type: string
    sql: COALESCE(${TABLE}.course_name, ${TABLE}.course_id, 'Course not given') ;;
  }
  dimension: batch_id {
    label: "Batch ID"
    type: string
    sql: ${TABLE}.batch_id ;;
  }
  dimension: programme {
    label: "Programme"
    type: string
    sql: CASE ${TABLE}.batch_type
           WHEN 'SMT' THEN 'State Master Trainer batch'
           WHEN 'ONE_DAY' THEN 'One-Day batch'
           ELSE 'Online course (no batch)' END ;;
  }
  dimension_group: submitted {
    label: "Submitted"
    type: time
    timeframes: [raw, date, month]
    datatype: timestamp
    sql: ${TABLE}.submitted_at ;;
  }
  dimension: rating {
    label: "Rating (1-5)"
    type: number
    sql: ${TABLE}.rating ;;
  }
  dimension: rating_label {
    label: "Rating"
    type: string
    sql: CASE ${TABLE}.rating WHEN 5 THEN '5 stars' WHEN 4 THEN '4 stars' WHEN 3 THEN '3 stars'
                              WHEN 2 THEN '2 stars' WHEN 1 THEN '1 star' ELSE 'Not rated' END ;;
    order_by_field: rating_sort
  }
  dimension: rating_sort {
    hidden: yes
    type: number
    sql: COALESCE(${TABLE}.rating, 0) ;;
  }
  dimension: would_recommend {
    label: "Would recommend"
    type: string
    sql: CASE WHEN ${TABLE}.would_recommend THEN 'Yes'
              WHEN NOT ${TABLE}.would_recommend THEN 'No'
              ELSE 'Not answered' END ;;
  }
  dimension: review_text {
    label: "Review"
    type: string
    sql: ${TABLE}.review_text ;;
  }
  dimension: recommendation_text {
    label: "Recommendation / suggestion"
    type: string
    sql: ${TABLE}.recommendation_text ;;
  }
  dimension: has_completed {
    label: "Completed the course"
    type: yesno
    sql: COALESCE(${TABLE}.has_completed, FALSE) ;;
  }
  dimension: has_text {
    label: "Has written review or recommendation"
    type: yesno
    sql: ${TABLE}.review_text IS NOT NULL OR ${TABLE}.recommendation_text IS NOT NULL ;;
  }

  # ---------------- Measures ----------------
  measure: feedback_count {
    label: "Feedback received"
    type: count_distinct
    sql: ${feedback_id} ;;
    value_format_name: indian_number
    drill_fields: [feedback_detail*]
  }
  measure: reviewer_count {
    label: "Officials who gave feedback"
    type: count_distinct
    sql: ${person_id} ;;
    value_format_name: indian_number
  }
  measure: rated_count {
    label: "Ratings given"
    type: count_distinct
    sql: IF(${TABLE}.rating IS NOT NULL, ${feedback_id}, NULL) ;;
    value_format_name: indian_number
  }
  measure: avg_rating {
    label: "Average rating (out of 5)"
    type: average_distinct
    sql_distinct_key: ${feedback_id} ;;
    sql: ${TABLE}.rating ;;
    value_format_name: decimal_1
  }
  measure: high_rating_share {
    label: "Rated 4 or 5"
    type: number
    sql: SAFE_DIVIDE(COUNT(DISTINCT IF(${TABLE}.rating >= 4, ${feedback_id}, NULL)),
                     NULLIF(COUNT(DISTINCT IF(${TABLE}.rating IS NOT NULL, ${feedback_id}, NULL)), 0)) ;;
    value_format_name: percent_0
  }
  measure: recommend_answered {
    label: "Answered 'would recommend'"
    type: count_distinct
    sql: IF(${TABLE}.would_recommend IS NOT NULL, ${feedback_id}, NULL) ;;
    value_format_name: indian_number
  }
  measure: recommend_share {
    label: "Would recommend"
    description: "Share of officials answering Yes, among those who answered."
    type: number
    sql: SAFE_DIVIDE(COUNT(DISTINCT IF(${TABLE}.would_recommend, ${feedback_id}, NULL)),
                     NULLIF(COUNT(DISTINCT IF(${TABLE}.would_recommend IS NOT NULL, ${feedback_id}, NULL)), 0)) ;;
    value_format_name: percent_0
  }
  measure: written_count {
    label: "Written reviews / recommendations"
    type: count_distinct
    sql: IF(${TABLE}.review_text IS NOT NULL OR ${TABLE}.recommendation_text IS NOT NULL, ${feedback_id}, NULL) ;;
    value_format_name: indian_number
  }

  # ---------------- KPI cards (CBC Central, Course feedback block) ----------------
  # Tile fields: [course_feedback.feedback_card, course_feedback.reviewer_count]
  measure: feedback_card {
    hidden: yes
    type: count_distinct
    sql: ${feedback_id} ;;
    value_format_name: indian_number
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/courses.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>Feedback received</td>
      </tr></table>
      <div style='@{kpi_big}'>{{ rendered_value }}</div>
      <div style='@{kpi_sub}'>from {{ course_feedback.reviewer_count._rendered_value }} officials who completed a course</div>
      </div> ;;
  }
  # Tile fields: [course_feedback.rating_card, course_feedback.rated_count]
  measure: rating_card {
    hidden: yes
    type: average_distinct
    sql_distinct_key: ${feedback_id} ;;
    sql: ${TABLE}.rating ;;
    value_format_name: decimal_1
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/service_knowledge.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>Average rating</td>
      </tr></table>
      <div style='@{kpi_big}'>{{ rendered_value | default: '-' }} <span style='@{kpi_sub}'>out of 5</span></div>
      <div style='@{kpi_sub}'>from {{ course_feedback.rated_count._rendered_value }} ratings</div>
      </div> ;;
  }
  # Tile fields: [course_feedback.recommend_card, course_feedback.recommend_answered]
  measure: recommend_card {
    hidden: yes
    type: number
    sql: SAFE_DIVIDE(COUNT(DISTINCT IF(${TABLE}.would_recommend, ${feedback_id}, NULL)),
                     NULLIF(COUNT(DISTINCT IF(${TABLE}.would_recommend IS NOT NULL, ${feedback_id}, NULL)), 0)) ;;
    value_format_name: percent_0
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/responsiveness.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>Would recommend the course</td>
      </tr></table>
      <div style='@{kpi_big}'>{{ rendered_value | default: '-' }}</div>
      <div style='@{kpi_sub}'>of {{ course_feedback.recommend_answered._rendered_value }} officials who answered</div>
      </div> ;;
  }
  # Tile fields: [course_feedback.high_rating_card, course_feedback.written_count]
  measure: high_rating_card {
    hidden: yes
    type: number
    sql: SAFE_DIVIDE(COUNT(DISTINCT IF(${TABLE}.rating >= 4, ${feedback_id}, NULL)),
                     NULLIF(COUNT(DISTINCT IF(${TABLE}.rating IS NOT NULL, ${feedback_id}, NULL)), 0)) ;;
    value_format_name: percent_0
    html: <div style='@{page_white}@{font}'>
      <table style='@{kpi_band}'><tr>
        <td style='@{kpi_band_icon_td}'><span style='@{kpi_band_icon}'><img src='@{asset_base}/completions.png' style='width:100%;height:100%;display:block;' alt=''></span></td>
        <td style='@{kpi_band_title}'>Rated 4 or 5 stars</td>
      </tr></table>
      <div style='@{kpi_big}'>{{ rendered_value | default: '-' }}</div>
      <div style='@{kpi_sub}'>{{ course_feedback.written_count._rendered_value }} written reviews or recommendations</div>
      </div> ;;
  }

  set: feedback_detail {
    fields: [submitted_date, dim_state.state_name, course_name, programme, batch_id, reviewer_name, designation,
             department_label, rating, would_recommend, review_text, recommendation_text]
  }
}
