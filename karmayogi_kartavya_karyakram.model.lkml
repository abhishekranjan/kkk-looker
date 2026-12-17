# =====================================================================
# karmayogi_kartavya_karyakram.model.lkml
#
# Two dashboards built from one set of data, as the spec requires, each at
# its own link and each organised in three native dashboard tabs (Looker
# 26.4+): Overview, Batches (with SMTs / feedback) and Download data:
#   - CBC Central Dashboard  /dashboards/karmayogi_kartavya_karyakram::cbc_central_dashboard
#   - State Dashboard        /dashboards/karmayogi_kartavya_karyakram::state_dashboard
# Lists behind a number open by clicking it (drill); full lists are on
# each dashboard's Download data tab.
#
# Every count is a DISTINCT person from the people_roster derived table
# (one row per person per category), so a person is counted once however
# many batches they attended or conducted, and every district, State and
# Zone total adds up to the header tiles.
#
# Access: every explore applies sql_always_where on dim_state.is_accessible.
# With the manifest constant restrict_by_email = FALSE (current setting)
# everyone sees all 36 States/UTs. Set it to TRUE to show each user only the
# States given to their e-mail in sec_user_state_access (a State Nodal
# Officer then sees only their own State, and the dropdown lists only it).
# =====================================================================
connection: "prj-kb-prd-looker-gcp-1014"

include: "/views/*.view.lkml"
include: "/views/ui/*.view.lkml"
include: "/dashboards/*.dashboard.lookml"

label: "Karmayogi Kartavya Karyakram"

# Cache is reset after each successful data refresh, at midnight IST
# (batch statuses roll over at midnight even when no data has changed) and
# whenever sec_user_state_access changes (new access shows within minutes).
datagroup: daily_refresh {
  sql_trigger: SELECT CONCAT(
                 IFNULL(CAST((SELECT MAX(finished_at)
                                FROM `@{bq_dataset}.etl_refresh_log`
                               WHERE UPPER(status) = 'SUCCESS') AS STRING), ''),
                 '|', CAST(CURRENT_DATE('Asia/Kolkata') AS STRING),
                 '|', IFNULL(CAST((SELECT FARM_FINGERPRINT(STRING_AGG(
                        CONCAT(IFNULL(user_email, ''), ':', IFNULL(state_id, ''), ':', IFNULL(role_id, ''), ':',
                               IFNULL(CAST(valid_from AS STRING), ''), ':', IFNULL(CAST(valid_to AS STRING), '')),
                        ',' ORDER BY user_email, state_id, role_id))
                      FROM `@{bq_dataset}.sec_user_state_access`) AS STRING), '')) ;;
  max_cache_age: "24 hours"
}
persist_with: daily_refresh

# Indian digit grouping: 87 / 3,425 / 31,74,677 / 1,00,57,523.
named_value_format: indian_number {
  value_format: "[>=10000000]##\",\"##\",\"##\",\"##0;[>=100000]##\",\"##\",\"##0;#,##0"
}

# India State/UT boundaries (36 regions; property st_nm). Same file as the
# previous project. dim_state.state_map_name produces the st_nm values.
map_layer: india_states {
  file: "/maps/india_states.topojson"
  property_key: "st_nm"
  format: topojson
}

# District boundaries for the State Dashboard map (726 districts). Built by
# scripts/build_maps.py from maps/source/india_districts_source.geojson,
# whose State/UT outlines match india_states.topojson (official depiction of
# Jammu and Kashmir and Ladakh). Property map_key = "<District> (<State/UT>)",
# using the dim_district name where the district is in the master.
map_layer: india_districts {
  file: "/maps/india_districts.topojson"
  property_key: "map_key"
  format: topojson
}

# All districts, then all States on top, then the two scale anchors: the
# State Dashboard India map (chosen State by district, others whole).
map_layer: india_states_districts {
  file: "/maps/india_states_districts.topojson"
  property_key: "map_key"
  format: topojson
}


# ---------------------------------------------------------------------
# geo - States -> Districts -> People.
# Base is the State list and the district scaffold, so every State and
# every district (with zero) appears, and the "District not available"
# row of each State always shows. Header tiles, State-wise table and map,
# Zone summary, District-wise table and map.
# ---------------------------------------------------------------------
explore: geo {
  view_name: dim_state
  label: "States, Districts and Participants"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_district {
    type: left_outer
    relationship: one_to_many
    sql_on: ${dim_district.state_id} = ${dim_state.state_id} ;;
  }
  join: people_roster {
    type: left_outer
    relationship: one_to_many
    sql_on: ${people_roster.district_id} = ${dim_district.district_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${people_roster.group_id} ;;
  }
  join: fact_state_snapshot {
    type: left_outer
    relationship: one_to_one
    sql_on: ${fact_state_snapshot.state_id} = ${dim_state.state_id} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# participants - one row per person per category. Department-wise table
# and chart, individual data downloads, data-quality check.
# ---------------------------------------------------------------------
explore: participants {
  view_name: people_roster
  label: "Participants (SMT, Eligible SLT, One-Day)"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${people_roster.state_id} ;;
  }
  join: dim_district {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_district.district_id} = ${people_roster.district_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${people_roster.group_id} ;;
  }
  join: department_rank {
    type: left_outer
    relationship: many_to_one
    sql_on: ${department_rank.department_label} = ${people_roster.department_label} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# groups - every State x every Group, so all six Group rows (Group A-D,
# Contractual Staff, Group not available) always show, even at zero.
# ---------------------------------------------------------------------
explore: groups {
  view_name: dim_state
  label: "Group-wise Participants"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_group {
    type: cross
    relationship: many_to_many
  }
  join: people_roster {
    type: left_outer
    relationship: one_to_many
    sql_on: ${people_roster.state_id} = ${dim_state.state_id}
        AND ${people_roster.group_id} = ${dim_group.group_id} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# activity_trend - State x month, from each State's first month of
# activity to the current month (no gaps).
# ---------------------------------------------------------------------
explore: activity_trend {
  view_name: monthly_activity
  label: "Activity Trend (month-wise)"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${monthly_activity.state_id} ;;
  }
}

# ---------------------------------------------------------------------
# batches - one row per batch on the blended programme (Level 2 list).
# Participants are joined so a click on a batch's participant count
# lists the people enrolled in it (drill).
# ---------------------------------------------------------------------
explore: batches {
  view_name: batch_register
  label: "Batches (blended programme)"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${batch_register.state_id} ;;
  }
  join: dim_district {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_district.district_id} = ${batch_register.district_id} ;;
  }
  join: fact_batch_participant {
    type: left_outer
    relationship: one_to_many
    sql_on: ${fact_batch_participant.batch_id} = ${batch_register.batch_id} ;;
  }
  join: dim_person {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_person.person_id} = ${fact_batch_participant.person_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${dim_person.group_id} ;;
  }
  # Batches filtered by trainer name (State Dashboard: SMT name, NLT name).
  # Two copies of batch_trainer, one per trainer type, so both filters can
  # be used together. Joined only when a trainer field or filter is used.
  join: smt_trainer {
    from: batch_trainer
    view_label: "Trainer: SMT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${smt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${smt_trainer.trainer_type_code} = 'SMT' ;;
  }
  join: nlt_trainer {
    from: batch_trainer
    view_label: "Trainer: NLT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${nlt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${nlt_trainer.trainer_type_code} = 'NLT' ;;
  }
}

# ---------------------------------------------------------------------
# batch_participants - one row per person enrolled in a batch
# ("List of Participants" of each batch, downloadable).
# ---------------------------------------------------------------------
explore: batch_participants {
  view_name: fact_batch_participant
  label: "Batch Participant Lists"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: batch_register {
    type: inner
    relationship: many_to_one
    sql_on: ${batch_register.batch_id} = ${fact_batch_participant.batch_id} ;;
  }
  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${batch_register.state_id} ;;
  }
  join: dim_district {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_district.district_id} = ${batch_register.district_id} ;;
  }
  join: dim_person {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_person.person_id} = ${fact_batch_participant.person_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${dim_person.group_id} ;;
  }
  # Batches filtered by trainer name (State Dashboard: SMT name, NLT name).
  # Two copies of batch_trainer, one per trainer type, so both filters can
  # be used together. Joined only when a trainer field or filter is used.
  join: smt_trainer {
    from: batch_trainer
    view_label: "Trainer: SMT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${smt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${smt_trainer.trainer_type_code} = 'SMT' ;;
  }
  join: nlt_trainer {
    from: batch_trainer
    view_label: "Trainer: NLT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${nlt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${nlt_trainer.trainer_type_code} = 'NLT' ;;
  }
}

# ---------------------------------------------------------------------
# State Dashboard batch tables. Same as batches / batch_participants, but
# a State also sees batches held elsewhere that its officials attended,
# and the participant list shows the officials of the chosen State
# (their own State, else the batch's State). The Central Dashboard keeps
# one State per batch.
# ---------------------------------------------------------------------
explore: state_batches {
  view_name: batch_register
  label: "Batches by State (State Dashboard)"
  hidden: yes
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  # A State sees the batches run for it and the batches its officials
  # attended elsewhere (batch_state_link).
  join: batch_state_link {
    type: inner
    relationship: one_to_many
    sql_on: ${batch_state_link.batch_id} = ${batch_register.batch_id} ;;
  }
  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${batch_state_link.state_id} ;;
  }
  join: dim_district {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_district.district_id} = ${batch_register.district_id} ;;
  }
  join: fact_batch_participant {
    type: left_outer
    relationship: one_to_many
    sql_on: ${fact_batch_participant.batch_id} = ${batch_register.batch_id} ;;
  }
  join: dim_person {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_person.person_id} = ${fact_batch_participant.person_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${dim_person.group_id} ;;
  }
  # Batches filtered by trainer name (State Dashboard: SMT name, NLT name).
  # Two copies of batch_trainer, one per trainer type, so both filters can
  # be used together. Joined only when a trainer field or filter is used.
  join: smt_trainer {
    from: batch_trainer
    view_label: "Trainer: SMT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${smt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${smt_trainer.trainer_type_code} = 'SMT' ;;
  }
  join: nlt_trainer {
    from: batch_trainer
    view_label: "Trainer: NLT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${nlt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${nlt_trainer.trainer_type_code} = 'NLT' ;;
  }
}

explore: state_batch_participants {
  view_name: fact_batch_participant
  label: "Batch Participant Lists by State (State Dashboard)"
  hidden: yes
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: batch_register {
    type: inner
    relationship: many_to_one
    sql_on: ${batch_register.batch_id} = ${fact_batch_participant.batch_id} ;;
  }
  # State of a participant = their own State (person_state), else the
  # batch's State: a State lists its own officials, wherever they trained.
  join: person_state {
    type: left_outer
    relationship: many_to_one
    sql_on: ${person_state.person_id} = CAST(${fact_batch_participant.person_id} AS STRING) ;;
  }
  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = COALESCE(${person_state.state_id}, ${batch_register.state_id}) ;;
  }
  join: dim_district {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_district.district_id} = ${batch_register.district_id} ;;
  }
  join: dim_person {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_person.person_id} = ${fact_batch_participant.person_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${dim_person.group_id} ;;
  }
  # Batches filtered by trainer name (State Dashboard: SMT name, NLT name).
  # Two copies of batch_trainer, one per trainer type, so both filters can
  # be used together. Joined only when a trainer field or filter is used.
  join: smt_trainer {
    from: batch_trainer
    view_label: "Trainer: SMT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${smt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${smt_trainer.trainer_type_code} = 'SMT' ;;
  }
  join: nlt_trainer {
    from: batch_trainer
    view_label: "Trainer: NLT"
    type: left_outer
    relationship: one_to_many
    sql_on: ${nlt_trainer.batch_id} = ${batch_register.batch_id}
        AND ${nlt_trainer.trainer_type_code} = 'NLT' ;;
  }
}

# ---------------------------------------------------------------------
# batch_pipeline - every State x batch type (Level 1 State summary), so
# States with no batch show as "No batch planned". The batches of each
# State and type are joined so a click on an Ongoing or Future count lists
# those batches (drill).
# ---------------------------------------------------------------------
explore: batch_pipeline {
  view_name: state_batch_pipeline
  label: "Batch Pipeline by State"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${state_batch_pipeline.state_id} ;;
  }
  join: batch_register {
    type: left_outer
    relationship: one_to_many
    sql_on: ${batch_register.state_id} = ${state_batch_pipeline.state_id}
        AND ${batch_register.batch_type} = ${state_batch_pipeline.batch_type} ;;
  }
}

# ---------------------------------------------------------------------
# targets - monthly SMT target against actual, by State, for the month
# chosen in the Target month switch.
# ---------------------------------------------------------------------
explore: targets {
  view_name: target_tracking
  label: "Target Tracking (Annexure plan)"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: inner
    relationship: one_to_one
    sql_on: ${dim_state.state_id} = ${target_tracking.state_id} ;;
  }
}

# ---------------------------------------------------------------------
# india_map - the static India maps of the CBC Central Dashboard: 36
# States/UTs plus two scale anchors that keep the status colours fixed.
# ---------------------------------------------------------------------
explore: india_map {
  view_name: map_region
  label: "India map (status colours)"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: (${map_region.is_anchor} OR ${dim_state.is_accessible}) ;;

  join: dim_state {
    type: left_outer
    relationship: one_to_one
    sql_on: ${dim_state.state_id} = ${map_region.state_id} ;;
  }
  join: fact_state_snapshot {
    type: left_outer
    relationship: one_to_one
    sql_on: ${fact_state_snapshot.state_id} = ${map_region.state_id} ;;
  }
  join: people_roster {
    type: left_outer
    relationship: one_to_many
    sql_on: ${people_roster.state_id} = ${map_region.state_id} ;;
  }
  join: target_tracking {
    type: left_outer
    relationship: one_to_one
    sql_on: ${target_tracking.state_id} = ${map_region.state_id} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# district_map - every official district of a State (from the boundary
# file), so the State Dashboard map fills the whole State; districts with
# nobody yet, or not in dim_district, are drawn in the lightest shade.
# ---------------------------------------------------------------------
explore: district_map {
  view_name: district_region
  label: "District map"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${district_region.state_id} ;;
  }
  join: people_roster {
    type: left_outer
    relationship: one_to_many
    sql_on: ${people_roster.district_id} = ${district_region.district_id} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# all_states - one row per State/UT with its headline counts: the "All
# States/UTs" block of the State Dashboard (All-India totals, State-wise
# table with ranks, share of the chosen State).
# NOT limited by sec_user_state_access on purpose: counts per State only,
# no names, no contact details, no drill to people, so every State can
# compare itself with the others.
# ---------------------------------------------------------------------
explore: all_states {
  view_name: dim_state
  label: "All States/UTs summary (counts only)"
  group_label: "Karmayogi Kartavya Karyakram"

  join: state_summary {
    type: inner
    relationship: one_to_one
    sql_on: ${state_summary.state_id} = ${dim_state.state_id} ;;
  }
}

# ---------------------------------------------------------------------
# smt_trainers - one row per SMT (people_roster SMT rows) with what each
# has done: One-Day batches completed / ongoing / scheduled, as lead or
# co-trainer, officials trained, districts covered, Eligible SLT status.
# SMT table on the Batches and SMTs tab of the State Dashboard.
# ---------------------------------------------------------------------
explore: smt_trainers {
  view_name: people_roster
  label: "SMT performance"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} AND ${people_roster.category_code} = 'SMT' ;;

  join: dim_state {
    type: inner
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${people_roster.state_id} ;;
  }
  join: dim_district {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_district.district_id} = ${people_roster.district_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${people_roster.group_id} ;;
  }
  join: smt_activity {
    type: left_outer
    relationship: one_to_one
    sql_on: ${smt_activity.person_id} = ${people_roster.person_id} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# feedback - reviews and recommendations from officials who completed a
# course (fact_course_feedback). Course feedback block on the Batches and
# feedback tab of the CBC Central Dashboard.
# ---------------------------------------------------------------------
explore: feedback {
  view_name: course_feedback
  label: "Course feedback (reviews and recommendations)"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${course_feedback.state_id} ;;
  }
}

# ---------------------------------------------------------------------
# online_courses - one row per official per KKK blended programme on
# iGOT (fact_online_enrolment, loaded by load_kkk_igot.py). Programme
# cards on the Batches and SMTs tab of the State Dashboard.
# ---------------------------------------------------------------------
explore: online_courses {
  view_name: online_enrolment
  label: "KKK programmes on iGOT"
  group_label: "Karmayogi Kartavya Karyakram"
  sql_always_where: ${dim_state.is_accessible} ;;

  join: dim_state {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${online_enrolment.state_id} ;;
  }
  join: dim_group {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_group.group_id} = ${online_enrolment.group_id} ;;
  }
  join: viewer {
    type: cross
    relationship: many_to_one
  }
}

# ---------------------------------------------------------------------
# state_district_map - India map of the State Dashboard: chosen State by
# district, other States whole. Counts and status colours only (no names,
# no drill to people), so not limited by sec_user_state_access.
# Without a State chosen, the districts are drawn under the States.
# ---------------------------------------------------------------------
explore: state_district_map {
  view_name: state_district_map
  label: "India map (State Dashboard)"
  group_label: "Karmayogi Kartavya Karyakram"
  hidden: yes

  join: dim_state {
    type: left_outer
    relationship: many_to_one
    sql_on: ${dim_state.state_id} = ${state_district_map.state_id} ;;
  }
}

# ---------------------------------------------------------------------
# page_ui - static HTML (header band, page bars, section bars, switches,
# legends, download panels, footer). Hidden; used only by dashboard tiles.
# ---------------------------------------------------------------------
explore: page_ui {
  hidden: yes
  label: "Page UI helper"

  join: viewer {
    type: cross
    relationship: many_to_one
  }
}
