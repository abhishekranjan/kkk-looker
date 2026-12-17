-- Optional BigQuery DDL for prj-kb-prd-looker-gcp-1014.kkk_v2. The upload script creates every table itself;
-- use this only if tables are created or extended by another process.

ALTER TABLE `prj-kb-prd-looker-gcp-1014.kkk_v2.dim_state` ADD COLUMN IF NOT EXISTS annexure STRING;
ALTER TABLE `prj-kb-prd-looker-gcp-1014.kkk_v2.dim_district` ADD COLUMN IF NOT EXISTS lgd_district_code STRING;
ALTER TABLE `prj-kb-prd-looker-gcp-1014.kkk_v2.dim_role` ADD COLUMN IF NOT EXISTS is_cbc_admin BOOL;
ALTER TABLE `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_monthly_target` ADD COLUMN IF NOT EXISTS month_start_date DATE;
ALTER TABLE `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_monthly_target` ADD COLUMN IF NOT EXISTS smt_target_cumulative INT64;
-- iGOT Karmayogi profile of every SMT, trainer and enrolled official. One row per person.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.dim_person` (
  person_id STRING NOT NULL,
  full_name STRING,
  designation STRING,
  department_name STRING,
  organisation_name STRING,
  group_id STRING,
  profile_state_id STRING,
  profile_district_id STRING,
  profile_district_raw STRING,
  mobile STRING,
  email STRING,
  profile_updated_at TIMESTAMP
);

-- One row per person holding the State Master Trainer role.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_smt_role` (
  person_id STRING NOT NULL,
  state_id STRING NOT NULL,
  role_assigned_date DATE,
  trained_date DATE,
  mt_batch_id STRING,
  mt_batch_date DATE,
  is_active BOOL,
  is_slt_confirmed BOOL
);

-- One row per blended-programme batch: SMT = State Master Trainer batch, ONE_DAY = One-Day batch.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_batch` (
  batch_id STRING NOT NULL,
  batch_name STRING,
  batch_type STRING NOT NULL,
  programme_id STRING,
  state_id STRING NOT NULL,
  district_id STRING,
  geotag_district_raw STRING,
  venue STRING,
  geotag_latitude FLOAT64,
  geotag_longitude FLOAT64,
  start_date DATE NOT NULL,
  end_date DATE,
  is_cancelled BOOL,
  created_at TIMESTAMP,
  state_source STRING
);

-- Batch-conduct records (LEAD / CO): trainer names and the Eligible SLT rule.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_batch_trainer` (
  batch_id STRING NOT NULL,
  person_id STRING NOT NULL,
  trainer_role STRING NOT NULL,
  trainer_name STRING
);

-- One row per person enrolled in a batch, with attendance. One-Day Participants = attendance recorded in a One-Day batch.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_batch_participant` (
  batch_id STRING NOT NULL,
  person_id STRING NOT NULL,
  enrolled_at TIMESTAMP,
  is_attended BOOL,
  attendance_date DATE,
  attendance_raw STRING
);

-- Name matching: iGOT profile and geotag district names -> master district (used upstream when filling district_id).
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.map_district_alias` (
  source_system STRING NOT NULL,
  state_id STRING NOT NULL,
  raw_district_name STRING NOT NULL,
  district_id STRING,
  mapped_by STRING,
  mapped_on DATE
);

-- KKK online courses on iGOT: one row per official per course (SMT, ONE_DAY, MT_PROGRAMME), copied from kb_prod_dataset.user_enrolments_custom by load_kkk_igot.py. Completing the SMT / One-Day course counts the official as SMT / One-Day Participant. Optional: empty table if the CSV is missing.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_online_enrolment` (
  user_id STRING NOT NULL,
  content_id STRING NOT NULL,
  course_code STRING NOT NULL,
  course_name STRING,
  igot_course_name STRING,
  full_name STRING,
  designation STRING,
  organisation STRING,
  group_id STRING,
  mobile STRING,
  email STRING,
  state_id STRING,
  state_source STRING,
  enrolled_date DATE,
  status STRING,
  status_raw STRING,
  progress_pct FLOAT64,
  completed_date DATE,
  has_certificate BOOL,
  certificate_date DATE,
  assessment_result STRING,
  score_pct FLOAT64,
  rating FLOAT64
);

-- One-Day participants on a State list that has no batch records (client workbook). Counted as One-Day Participants with this State and district; training_date feeds the trend. Optional: an empty table is loaded if the CSV is missing. Filled by load_kkk_workbook.py.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_one_day_reported` (
  person_id STRING NOT NULL,
  state_id STRING NOT NULL,
  district_id STRING,
  district_raw STRING,
  training_date DATE,
  source STRING
);

-- Course reviews and recommendations from officials (iGOT course ratings and reviews). One row per feedback. Optional: if the CSV is missing the upload script loads an empty table. Read by the Course feedback block of the CBC Central Dashboard.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.fact_course_feedback` (
  feedback_id STRING NOT NULL,
  person_id STRING NOT NULL,
  batch_id STRING,
  course_id STRING,
  course_name STRING,
  state_id STRING,
  rating INT64,
  would_recommend BOOL,
  review_text STRING,
  recommendation_text STRING,
  is_course_completed BOOL,
  submitted_at TIMESTAMP
);

-- "Data as on" = latest finished_at with status SUCCESS; also resets the Looker cache. The upload script adds a row per upload.
CREATE TABLE IF NOT EXISTS `prj-kb-prd-looker-gcp-1014.kkk_v2.etl_refresh_log` (
  run_id STRING NOT NULL,
  started_at TIMESTAMP,
  finished_at TIMESTAMP,
  status STRING NOT NULL,
  message STRING
);

