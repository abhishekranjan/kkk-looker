# =====================================================================
# person_all - one profile per person, from every source, with the same
# columns as the dim_person table. Every view that looks up a person's
# name, designation, department or Group reads this instead of the
# dim_person table, so officials known only from iGOT batches and
# trainers known only by name are shown by name everywhere.
#
#   1. dim_person            State lists (load_kkk_workbook.py), matched
#                            to iGOT user_detail
#   2. fact_online_enrolment iGOT profile of officials in the KKK blended
#                            programmes (load_kkk_igot.py)
#   3. fact_batch_trainer    instructors named on iGOT batches who could
#                            not be matched to a person (name only)
#
# The first source that has the person wins.
# =====================================================================
view: person_all {
  derived_table: {
    sql:
      SELECT person_id, full_name, designation, department_name, organisation_name, group_id,
             profile_state_id, profile_district_id, mobile, email, profile_updated_at
      FROM (
        SELECT u.*, ROW_NUMBER() OVER (PARTITION BY u.person_id ORDER BY u.src, u.profile_updated_at DESC) AS rn
        FROM (
          SELECT CAST(p.person_id AS STRING) AS person_id, p.full_name, p.designation,
                 p.department_name, p.organisation_name, CAST(p.group_id AS STRING) AS group_id,
                 CAST(p.profile_state_id AS STRING) AS profile_state_id,
                 CAST(p.profile_district_id AS STRING) AS profile_district_id,
                 p.mobile, p.email, p.profile_updated_at, 1 AS src
          FROM `@{bq_dataset}.dim_person` AS p
          WHERE p.person_id IS NOT NULL
          UNION ALL
          SELECT CAST(o.user_id AS STRING), o.full_name, o.designation,
                 o.organisation, CAST(NULL AS STRING), CAST(o.group_id AS STRING),
                 CAST(o.state_id AS STRING), CAST(NULL AS STRING),
                 o.mobile, o.email, TIMESTAMP '2000-01-01 00:00:00', 2
          FROM `@{bq_dataset}.fact_online_enrolment` AS o
          WHERE o.user_id IS NOT NULL
          UNION ALL
          SELECT CAST(t.person_id AS STRING), t.trainer_name, CAST(NULL AS STRING),
                 CAST(NULL AS STRING), CAST(NULL AS STRING), CAST(NULL AS STRING),
                 CAST(NULL AS STRING), CAST(NULL AS STRING),
                 CAST(NULL AS STRING), CAST(NULL AS STRING), TIMESTAMP '1990-01-01 00:00:00', 3
          FROM `@{bq_dataset}.fact_batch_trainer` AS t
          WHERE t.person_id IS NOT NULL AND t.trainer_name IS NOT NULL
        ) AS u
      ) AS x
      WHERE rn = 1 ;;
  }

  dimension: person_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.person_id ;;
  }
}
