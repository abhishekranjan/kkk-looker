# =====================================================================
# people_roster - ONE ROW PER PERSON PER CATEGORY. Every count on both
# dashboards and every individual download comes from here.
#
#   SMT       person holding the SMT role on iGOT (fact_smt_role)
#   SLT       SMT meeting the Eligible SLT rule (constants in manifest):
#             >= slt_min_batches one-day batches conducted; optionally
#             >= slt_precorrigendum_min_batches before the corrigendum;
#             or confirmed as SLT by the State (fact_smt_role.is_slt_confirmed)
#   ONE_DAY   official whose attendance is recorded in >= 1 one-day batch,
#             or who is on a State's One-Day participant list
#             (fact_one_day_reported: lists without batch records),
#             or who completed the One-Day training on iGOT
#   (SMT also counts officials who completed the SMT training on iGOT;
#   One-Day batches and completions come from iGOT via load_kkk_igot.py)
#
# Attribution (as defined in both specs):
#   SMT / SLT  State   = State of the SMT (fact_smt_role.state_id)
#              District = district on the iGOT profile, if it lies in that
#                         State; otherwise "District not available"
#   ONE_DAY    State = the official's own State (on a State's One-Day
#              list, else the State on iGOT), else the State of the batch.
#              District = district of the FIRST one-day batch the person
#              attended, if it lies in that State; otherwise "District not
#              available"
#   Department, Group, Designation, Name, Mobile, Email = iGOT profile
#
# Because each person appears once per category with exactly one State
# and one district, district rows add up to the State, States add up to
# Zones and India, and all of them equal the header tiles.
# =====================================================================
view: people_roster {
  label: "Participant"
  derived_table: {
    # Persist once PDTs are enabled on the connection:
    # datagroup_trigger: daily_refresh
    sql:
      WITH
      -- Profiles: one per person from every source (person_all)
      person AS (
        SELECT person_id, full_name, designation, department_name, organisation_name,
               group_id, profile_district_id, mobile, email
        FROM ${person_all.SQL_TABLE_NAME}
      ),
      -- Completed the KKK blended programme on iGOT (counts towards SMT / One-Day)
      online_done AS (
        SELECT CAST(user_id AS STRING) AS person_id, course_code, state_id,
               MIN(completed_date) AS completed_date
        FROM `@{bq_dataset}.fact_online_enrolment`
        WHERE status = 'Completed' AND course_code IN ('SMT', 'ONE_DAY') AND user_id IS NOT NULL
        GROUP BY 1, 2, 3
      ),
      valid_state AS (
        SELECT DISTINCT state_id FROM `@{bq_dataset}.dim_state` WHERE state_id IS NOT NULL
      ),
      valid_district AS (
        SELECT CAST(district_id AS STRING) AS district_id, ANY_VALUE(state_id) AS state_id
        FROM `@{bq_dataset}.dim_district`
        WHERE district_id IS NOT NULL AND NOT ENDS_WITH(CAST(district_id AS STRING), '_NA')
        GROUP BY 1
      ),
      valid_group AS (
        SELECT DISTINCT CAST(group_id AS STRING) AS group_id
        FROM `@{bq_dataset}.dim_group`
        WHERE group_id IS NOT NULL AND UPPER(CAST(group_id AS STRING)) <> 'NA'
      ),
      batch AS (
        SELECT CAST(batch_id AS STRING) AS batch_id, batch_type, state_id,
               CAST(district_id AS STRING) AS district_id,
               start_date, COALESCE(end_date, start_date) AS end_date
        FROM `@{bq_dataset}.fact_batch`
        WHERE batch_id IS NOT NULL AND NOT COALESCE(is_cancelled, FALSE)
      ),

      -- SMTs: on a State's SMT list (latest record wins) OR completed the
      -- SMT training on iGOT. The iGOT completion date fills a missing
      -- trained date.
      smt_list AS (
        SELECT person_id, state_id, trained_date, role_assigned_date, mt_batch_id, mt_batch_date, is_slt_confirmed
        FROM (
          SELECT CAST(r.person_id AS STRING) AS person_id, r.state_id, r.trained_date,
                 r.role_assigned_date, CAST(r.mt_batch_id AS STRING) AS mt_batch_id, r.mt_batch_date,
                 COALESCE(r.is_slt_confirmed, FALSE) AS is_slt_confirmed,
                 ROW_NUMBER() OVER (PARTITION BY r.person_id
                                    ORDER BY r.trained_date DESC, r.role_assigned_date DESC) AS rn
          FROM `@{bq_dataset}.fact_smt_role` AS r
          WHERE r.person_id IS NOT NULL AND COALESCE(r.is_active, TRUE)
        ) AS x
        WHERE rn = 1 AND state_id IN (SELECT state_id FROM valid_state)
      ),
      smt AS (
        SELECT COALESCE(l.person_id, o.person_id) AS person_id,
               COALESCE(l.state_id, o.state_id) AS state_id,
               COALESCE(l.trained_date, o.completed_date) AS trained_date,
               l.role_assigned_date, l.mt_batch_id, l.mt_batch_date,
               COALESCE(l.is_slt_confirmed, FALSE) AS is_slt_confirmed,
               l.person_id IS NOT NULL AS in_state_list,
               o.person_id IS NOT NULL AS in_igot,
               o.completed_date AS igot_date
        FROM smt_list AS l
        FULL OUTER JOIN (SELECT * FROM online_done WHERE course_code = 'SMT') AS o ON o.person_id = l.person_id
        WHERE COALESCE(l.state_id, o.state_id) IN (SELECT state_id FROM valid_state)
      ),

      -- One-day batches conducted (batch over, not cancelled), per trainer
      conducted AS (
        SELECT DISTINCT CAST(t.person_id AS STRING) AS person_id, b.batch_id, b.end_date AS conducted_date
        FROM `@{bq_dataset}.fact_batch_trainer` AS t
        JOIN batch AS b ON b.batch_id = CAST(t.batch_id AS STRING)
        WHERE b.batch_type = 'ONE_DAY'
          AND b.end_date < @{as_on_date}
          AND (UPPER(t.trainer_role) = 'LEAD' OR @{slt_count_co_trainer})
      ),
      conducted_ranked AS (
        SELECT person_id, batch_id, conducted_date,
               conducted_date < DATE '@{corrigendum_date}' AS is_pre_corrigendum,
               ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY conducted_date, batch_id) AS n_all,
               ROW_NUMBER() OVER (PARTITION BY person_id, conducted_date < DATE '@{corrigendum_date}'
                                  ORDER BY conducted_date, batch_id) AS n_part
        FROM conducted
      ),
      conducted_agg AS (
        SELECT person_id,
               COUNT(*) AS batches_conducted,
               STRING_AGG(batch_id, ', ' ORDER BY conducted_date, batch_id) AS batch_ids_conducted,
               MAX(IF(n_all = @{slt_min_batches}, conducted_date, NULL)) AS nth_batch_date,
               MAX(IF(is_pre_corrigendum AND n_part = @{slt_precorrigendum_min_batches},
                      conducted_date, NULL)) AS nth_pre_batch_date
        FROM conducted_ranked
        GROUP BY person_id
      ),
      smt_final AS (
        SELECT s.person_id, s.state_id, s.trained_date, s.role_assigned_date, s.mt_batch_id, s.mt_batch_date,
               s.is_slt_confirmed, s.in_state_list, s.in_igot, s.igot_date,
               COALESCE(c.batches_conducted, 0) AS batches_conducted,
               c.batch_ids_conducted,
               CASE
                 WHEN @{slt_precorrigendum_rule} AND c.nth_pre_batch_date IS NOT NULL
                   THEN LEAST(c.nth_pre_batch_date, COALESCE(c.nth_batch_date, c.nth_pre_batch_date))
                 ELSE c.nth_batch_date
               END AS eligibility_met_date
        FROM smt AS s
        LEFT JOIN conducted_agg AS c ON c.person_id = s.person_id
      ),

      -- The official's own State: on a State's One-Day list first, else the
      -- State on iGOT (KKK list, else the iGOT organisation). It decides the
      -- State of a One-Day participant, so an official from one State who
      -- attended a batch run mostly for another State stays in their own.
      own_state AS (
        SELECT person_id, state_id
        FROM (
          SELECT person_id, state_id,
                 ROW_NUMBER() OVER (PARTITION BY person_id ORDER BY prio, state_id) AS rn
          FROM (
            SELECT CAST(person_id AS STRING) AS person_id, state_id, 1 AS prio
            FROM `@{bq_dataset}.fact_one_day_reported`
            WHERE person_id IS NOT NULL AND state_id IS NOT NULL
            UNION ALL
            SELECT CAST(user_id AS STRING), state_id, 2
            FROM `@{bq_dataset}.fact_online_enrolment`
            WHERE user_id IS NOT NULL AND state_id IS NOT NULL
          ) AS x
          WHERE state_id IN (SELECT state_id FROM valid_state)
        ) AS y
        WHERE rn = 1
      ),

      -- One-day participants: attendance recorded in a batch, or on a State's
      -- reported list (no batch), or completed on iGOT. State = the
      -- official's own State (own_state), else the batch's State. The
      -- earliest record (batch first on equal dates) decides the District
      -- (a batch's district only when it is in the official's State).
      attended_all AS (
        SELECT CAST(bp.person_id AS STRING) AS person_id, b.batch_id,
               COALESCE(os.state_id, b.state_id) AS state_id,
               IF(os.state_id IS NULL OR os.state_id = b.state_id, b.district_id, NULL) AS district_id,
               COALESCE(bp.attendance_date, b.start_date) AS attended_date, 0 AS src
        FROM `@{bq_dataset}.fact_batch_participant` AS bp
        JOIN batch AS b ON b.batch_id = CAST(bp.batch_id AS STRING)
        LEFT JOIN own_state AS os ON os.person_id = CAST(bp.person_id AS STRING)
        WHERE b.batch_type = 'ONE_DAY'
          AND COALESCE(bp.is_attended, FALSE)
          AND bp.person_id IS NOT NULL
        UNION ALL
        SELECT CAST(person_id AS STRING), CAST(NULL AS STRING), state_id, CAST(district_id AS STRING),
               training_date, 1
        FROM `@{bq_dataset}.fact_one_day_reported`
        WHERE person_id IS NOT NULL
        UNION ALL
        -- completed the One-Day training on iGOT
        SELECT person_id, CAST(NULL AS STRING), state_id, CAST(NULL AS STRING), completed_date, 2
        FROM online_done
        WHERE course_code = 'ONE_DAY'
      ),
      attended AS (
        SELECT a.person_id, a.batch_id, COALESCE(os.state_id, a.state_id) AS state_id,
               IF(os.state_id IS NULL OR os.state_id = a.state_id, a.district_id, NULL) AS district_id,
               a.attended_date, a.src,
               ROW_NUMBER() OVER (PARTITION BY a.person_id
                                  ORDER BY a.attended_date IS NULL, a.attended_date, a.src, a.batch_id) AS rn
        FROM attended_all AS a
        LEFT JOIN own_state AS os ON os.person_id = a.person_id
        WHERE COALESCE(os.state_id, a.state_id) IN (SELECT state_id FROM valid_state)
      ),
      attended_agg AS (
        SELECT person_id,
               COUNT(DISTINCT batch_id) AS one_day_batches_attended,
               STRING_AGG(DISTINCT batch_id, ', ' ORDER BY batch_id) AS one_day_batch_ids,
               LOGICAL_OR(src = 1) AS in_state_list,
               LOGICAL_OR(src IN (0, 2)) AS in_igot,
               MIN(IF(src IN (0, 2), attended_date, NULL)) AS igot_date
        FROM attended
        GROUP BY person_id
      ),
      one_day AS (
        SELECT a.person_id, a.state_id, a.district_id AS geo_district_id, a.attended_date,
               a.batch_id AS first_batch_id, g.one_day_batches_attended, g.one_day_batch_ids,
               g.in_state_list, g.in_igot, g.igot_date
        FROM attended AS a
        JOIN attended_agg AS g ON g.person_id = a.person_id
        WHERE a.rn = 1
      ),
      batch_trainers AS (
        SELECT CAST(t.batch_id AS STRING) AS batch_id,
               STRING_AGG(DISTINCT p.full_name, ', ' ORDER BY p.full_name) AS trainer_names
        FROM `@{bq_dataset}.fact_batch_trainer` AS t
        JOIN person AS p ON p.person_id = CAST(t.person_id AS STRING)
        GROUP BY 1
      ),

      roster AS (
        SELECT person_id, 'SMT' AS category_code, state_id, CAST(NULL AS STRING) AS geo_district_id,
               COALESCE(trained_date, mt_batch_date, role_assigned_date) AS activity_date,
               trained_date, mt_batch_id, mt_batch_date, batches_conducted, batch_ids_conducted,
               eligibility_met_date, is_slt_confirmed,
               CAST(NULL AS INT64) AS one_day_batches_attended, CAST(NULL AS STRING) AS one_day_batch_ids,
               CAST(NULL AS STRING) AS one_day_first_batch_id, CAST(NULL AS DATE) AS one_day_training_date,
               in_state_list, in_igot, igot_date
        FROM smt_final
        UNION ALL
        SELECT person_id, 'SLT', state_id, NULL, eligibility_met_date,
               trained_date, mt_batch_id, mt_batch_date, batches_conducted, batch_ids_conducted,
               eligibility_met_date, is_slt_confirmed, NULL, NULL, NULL, NULL,
               in_state_list, in_igot, igot_date
        FROM smt_final
        WHERE eligibility_met_date IS NOT NULL OR is_slt_confirmed
        UNION ALL
        SELECT person_id, 'ONE_DAY', state_id, geo_district_id, attended_date,
               NULL, NULL, NULL, NULL, NULL, NULL, FALSE,
               one_day_batches_attended, one_day_batch_ids, first_batch_id, attended_date,
               in_state_list, in_igot, igot_date
        FROM one_day
      )

      SELECT
        CONCAT(r.person_id, '|', r.category_code) AS roster_key,
        r.person_id,
        r.category_code,
        r.state_id,
        CASE WHEN r.category_code = 'ONE_DAY' THEN COALESCE(gd.district_id, CONCAT(r.state_id, '_NA'))
             ELSE COALESCE(pd.district_id, CONCAT(r.state_id, '_NA')) END AS district_id,
        COALESCE(vg.group_id, 'NA') AS group_id,
        COALESCE(NULLIF(TRIM(p.department_name), ''), NULLIF(TRIM(p.organisation_name), ''),
                 'Department not available') AS department_label,
        p.full_name,
        p.designation,
        p.mobile,
        p.email,
        r.activity_date,
        r.trained_date,
        r.mt_batch_id,
        r.mt_batch_date,
        r.batches_conducted,
        r.batch_ids_conducted,
        r.eligibility_met_date,
        r.is_slt_confirmed,
        r.one_day_batches_attended,
        r.one_day_batch_ids,
        r.one_day_training_date,
        bt.trainer_names AS one_day_trainer_names,
        r.in_state_list,
        r.in_igot,
        r.igot_date
      FROM roster AS r
      LEFT JOIN person AS p          ON p.person_id = r.person_id
      LEFT JOIN valid_district AS pd ON pd.district_id = p.profile_district_id AND pd.state_id = r.state_id
      LEFT JOIN valid_district AS gd ON gd.district_id = r.geo_district_id AND gd.state_id = r.state_id
      LEFT JOIN valid_group AS vg    ON vg.group_id = p.group_id
      LEFT JOIN batch_trainers AS bt ON bt.batch_id = r.one_day_first_batch_id ;;
  }

  # ---------------- Keys ----------------
  dimension: roster_key {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.roster_key ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }
  dimension: district_id {
    hidden: yes
    type: string
    sql: ${TABLE}.district_id ;;
  }
  dimension: group_id {
    hidden: yes
    type: string
    sql: ${TABLE}.group_id ;;
  }

  # ---------------- Category ----------------
  dimension: category_code {
    label: "Category code"
    type: string
    sql: ${TABLE}.category_code ;;
  }
  dimension: category {
    label: "Type of participant"
    type: string
    sql: CASE ${TABLE}.category_code
           WHEN 'SMT' THEN 'SMT'
           WHEN 'SLT' THEN 'Eligible SLT'
           WHEN 'ONE_DAY' THEN 'One-Day Participant' END ;;
    order_by_field: category_sort
  }
  dimension: category_sort {
    hidden: yes
    type: number
    sql: CASE ${TABLE}.category_code WHEN 'SMT' THEN 1 WHEN 'SLT' THEN 2 ELSE 3 END ;;
  }

  # ---------------- Profile (download columns) ----------------
  dimension: person_id {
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
  dimension: mobile {
    label: "Mobile"
    description: "Masked (last 4 digits shown) while mask_contact_details is TRUE in manifest.lkml."
    type: string
    sql: IF(@{mask_contact_details},
            CASE WHEN ${TABLE}.mobile IS NULL OR TRIM(${TABLE}.mobile) = '' THEN NULL
                 WHEN LENGTH(TRIM(${TABLE}.mobile)) <= 4 THEN REPEAT('X', LENGTH(TRIM(${TABLE}.mobile)))
                 ELSE CONCAT(REPEAT('X', LENGTH(TRIM(${TABLE}.mobile)) - 4), SUBSTR(TRIM(${TABLE}.mobile), -4)) END,
            ${TABLE}.mobile) ;;
  }
  dimension: email {
    label: "Email"
    description: "Masked (first 2 characters and the domain shown) while mask_contact_details is TRUE in manifest.lkml."
    type: string
    sql: IF(@{mask_contact_details},
            CASE WHEN ${TABLE}.email IS NULL OR TRIM(${TABLE}.email) = '' THEN NULL
                 WHEN STRPOS(${TABLE}.email, '@') = 0 THEN '****'
                 ELSE CONCAT(SUBSTR(${TABLE}.email, 1, GREATEST(0, LEAST(2, STRPOS(${TABLE}.email, '@') - 2))),
                             '****', SUBSTR(${TABLE}.email, STRPOS(${TABLE}.email, '@'))) END,
            ${TABLE}.email) ;;
  }

  # ---------------- Training record (download columns) ----------------
  dimension_group: activity {
    label: "Training"
    description: "SMT: trained date on iGOT. Eligible SLT: date eligibility was met. One-Day Participant: attendance date of the first one-day batch."
    type: time
    timeframes: [raw, date, month, year]
    datatype: date
    convert_tz: no
    sql: ${TABLE}.activity_date ;;
  }
  dimension: mt_batch_id {
    label: "Master Trainer batch ID"
    type: string
    sql: ${TABLE}.mt_batch_id ;;
  }
  dimension: mt_batch_date {
    label: "Master Trainer batch date"
    type: date
    datatype: date
    convert_tz: no
    sql: ${TABLE}.mt_batch_date ;;
  }
  dimension: batches_conducted {
    label: "No. of one-day batches conducted"
    type: number
    sql: ${TABLE}.batches_conducted ;;
  }
  dimension: batch_ids_conducted {
    label: "One-day batch IDs conducted"
    type: string
    sql: ${TABLE}.batch_ids_conducted ;;
  }
  dimension: eligibility_met_date {
    label: "Date eligibility was met"
    type: date
    datatype: date
    convert_tz: no
    sql: ${TABLE}.eligibility_met_date ;;
  }
  # ---- Where the person is recorded: State list and/or iGOT --------------
  dimension: in_state_list {
    label: "On State list"
    description: "On the State's SMT / SLT / One-Day list (client workbook)."
    type: yesno
    sql: COALESCE(${TABLE}.in_state_list, FALSE) ;;
  }
  dimension: in_igot {
    label: "On iGOT"
    description: "SMT: completed the SMT training on iGOT. One-Day: attended an iGOT One-Day batch or completed the One-Day training on iGOT."
    type: yesno
    sql: COALESCE(${TABLE}.in_igot, FALSE) ;;
  }
  dimension: igot_date {
    label: "iGOT training date"
    type: date
    datatype: date
    convert_tz: no
    sql: ${TABLE}.igot_date ;;
  }
  dimension: source_label {
    label: "Record source"
    description: "Where this person's training is recorded. Each person is counted once."
    type: string
    sql: CASE WHEN ${in_state_list} AND ${in_igot} THEN 'State list and iGOT'
              WHEN ${in_state_list} THEN 'State list'
              WHEN ${in_igot} THEN 'iGOT' END ;;
    order_by_field: source_sort
  }
  dimension: source_sort {
    hidden: yes
    type: number
    sql: CASE WHEN ${in_state_list} AND ${in_igot} THEN 1 WHEN ${in_igot} THEN 2 ELSE 3 END ;;
  }

  # SMT table (State Dashboard): where the SMT stands against the Eligible
  # SLT rule. Meaningful on SMT and SLT rows only.
  dimension: slt_progress {
    label: "Eligible SLT status"
    type: string
    sql: CASE WHEN ${TABLE}.category_code NOT IN ('SMT', 'SLT') THEN NULL
              WHEN ${TABLE}.eligibility_met_date IS NOT NULL THEN 'Eligible SLT'
              WHEN ${TABLE}.is_slt_confirmed THEN 'Eligible SLT (confirmed by State)'
              ELSE CONCAT(CAST(GREATEST(@{slt_min_batches} - COALESCE(${TABLE}.batches_conducted, 0), 0) AS STRING),
                          ' more batch(es) needed') END ;;
  }
  measure: slt_progress_eligible {
    label: "Eligible SLTs (among SMTs listed)"
    type: count_distinct
    sql: IF(${TABLE}.eligibility_met_date IS NOT NULL OR ${TABLE}.is_slt_confirmed, ${person_id}, NULL) ;;
    value_format_name: indian_number
  }
  dimension: one_day_batch_ids {
    label: "One-day batch ID attended"
    type: string
    sql: ${TABLE}.one_day_batch_ids ;;
  }
  dimension: one_day_batches_attended {
    label: "No. of one-day batches attended"
    type: number
    sql: ${TABLE}.one_day_batches_attended ;;
  }
  dimension: one_day_trainer_names {
    label: "Trainers of the one-day batch"
    type: string
    sql: ${TABLE}.one_day_trainer_names ;;
  }

  # ---------------- Counts (distinct people) ----------------
  measure: smt_count {
    label: "SMTs"
    description: "Distinct State Master Trainers."
    type: count_distinct
    sql: ${person_id} ;;
    filters: [category_code: "SMT"]
    value_format_name: indian_number
    drill_fields: [person_detail*]
  }
  measure: slt_count {
    label: "Eligible SLTs"
    description: "Distinct SMTs meeting the Eligible State Lead Trainer rule."
    type: count_distinct
    sql: ${person_id} ;;
    filters: [category_code: "SLT"]
    value_format_name: indian_number
    drill_fields: [person_detail*]
  }
  measure: one_day_count {
    label: "One-Day Participants"
    description: "Distinct officials with attendance recorded in a one-day batch."
    type: count_distinct
    sql: ${person_id} ;;
    filters: [category_code: "ONE_DAY"]
    value_format_name: indian_number
    drill_fields: [person_detail*]
  }
  measure: individual_count {
    label: "Individuals"
    description: "Distinct people across all three categories."
    type: count_distinct
    sql: ${person_id} ;;
    value_format_name: indian_number
  }

  # States/UTs that contribute to each header tile (CBC Central).
  measure: states_with_smt {
    label: "States/UTs with SMTs"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [category_code: "SMT"]
  }
  measure: states_with_slt {
    label: "States/UTs with Eligible SLTs"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [category_code: "SLT"]
  }
  measure: states_with_one_day {
    label: "States/UTs with One-Day Participants"
    type: count_distinct
    sql: ${state_id} ;;
    filters: [category_code: "ONE_DAY"]
  }
  # Department table, national: States/UTs where the department has people trained.
  measure: states_count {
    label: "No. of States/UTs"
    type: count_distinct
    sql: ${state_id} ;;
  }

  # Data-quality check: each person must appear once per category, which
  # is what makes district / State totals equal the header tiles.
  measure: duplicate_rows {
    label: "Duplicate person-category rows"
    type: number
    sql: COUNT(*) - COUNT(DISTINCT ${roster_key}) ;;
  }

  # ---------------- District map switch (State Dashboard) ----------------
  parameter: district_map_metric {
    label: "District map shows"
    type: unquoted
    default_value: "smt"
    allowed_value: { label: "State Master Trainers" value: "smt" }
    allowed_value: { label: "Eligible SLTs" value: "slt" }
    allowed_value: { label: "One-Day Participants" value: "one_day" }
  }
  # Zero -> NULL, so districts with no one are drawn grey (no data).
  measure: district_map_value {
    label: "Shown on map"
    description: "The count picked in the District map shows switch; zero is returned as empty so the district is drawn grey."
    type: number
    sql: NULLIF({% if district_map_metric._parameter_value == 'slt' %}${slt_count}{% elsif district_map_metric._parameter_value == 'one_day' %}${one_day_count}{% else %}${smt_count}{% endif %}, 0) ;;
    value_format_name: indian_number
  }

  # State Dashboard district map: the selected count with 0 kept, so every
  # district is drawn (0 = lightest shade).
  measure: district_map_count {
    label: "Shown on map"
    description: "The count picked in the District map shows filter (0 = nobody yet)."
    type: number
    sql: {% if district_map_metric._parameter_value == 'slt' %}${slt_count}{% elsif district_map_metric._parameter_value == 'one_day' %}${one_day_count}{% else %}${smt_count}{% endif %} ;;
    value_format_name: indian_number
  }

  set: person_detail {
    fields: [category, person_id, full_name, designation, department_label, mobile, email]
  }
}
