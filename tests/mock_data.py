"""Mock BigQuery dataset 'ds' in DuckDB, built to exercise edge cases."""
import duckdb

def build(con):
    con.execute("CREATE SCHEMA IF NOT EXISTS ds")
    con.execute("""CREATE OR REPLACE TABLE ds.dim_state AS SELECT * FROM (VALUES
      ('OD','Odisha','State','South','A'),
      ('MP','Madhya Pradesh','State','West','A'),
      ('PB','Punjab','State','North','B'),
      ('TR','Tripura','State','East','A'),
      ('GA','Goa','State','West','B')) t(state_id,state_name,state_type,zone,annexure)""")
    con.execute("ALTER TABLE ds.dim_state ADD COLUMN programme_coordinator VARCHAR")
    con.execute("""CREATE OR REPLACE TABLE ds.dim_district AS SELECT * FROM (VALUES
      ('OD_KHO','Khordha','OD'),('OD_KHO','Khordha','OD'),
      ('OD_CUT','Cuttack','OD'),('OD_PUR','Puri','OD'),('OD_BAL','Balasore','OD'),('OD_NA','District not available','OD'),
      ('MP_BHO','Bhopal','MP'),('MP_IND','Indore','MP'),
      ('PB_LDH','Ludhiana','PB'),('TR_WTR','West Tripura','TR')) t(district_id,district_name,state_id)""")
    con.execute("""CREATE OR REPLACE TABLE ds.dim_group AS SELECT * FROM (VALUES
      ('A','Group A','1'),('B','Group B','2'),('C','Group C','3'),('D','Group D','4'),
      ('CONTRACT','Contractual Staff','5'),('NA','Group not available','6')) t(group_id,group_name,group_sort_order)""")
    con.execute("""CREATE OR REPLACE TABLE ds.dim_role AS SELECT * FROM (VALUES
      ('R_CBC','CBC Admin','NATIONAL',TRUE),('R_SNO','State Nodal Officer','OWN_STATE',FALSE),('R_ALL','CBC Viewer','ALL_STATES',FALSE))
      t(role_id,role_name,scope,is_cbc_admin)""")
    con.execute("""CREATE OR REPLACE TABLE ds.sec_user_state_access AS SELECT * FROM (VALUES
      ('1','cbc.admin@gov.in','ALL','All','R_CBC','2026-01-01',NULL, NULL),
      ('2','SNO.OD@gov.in ','OD','Odisha','R_SNO','2026-01-01','2027-12-31', NULL),
      ('3','old.user@gov.in','PB','Punjab','R_SNO','2025-01-01','2025-12-31', NULL),
      ('4','cbc.viewer@gov.in','OD','Odisha','R_ALL','2026-01-01','nan', NULL),
      ('5','old.mail@yahoo.com','PB','Punjab','R_SNO','2026-01-01',NULL,'igot-uid-pb'))
      t(access_id,user_email,state_id,state_name,role_id,valid_from,valid_to,igot_user_id)""")
    # persons: P01 has two profile versions (newer must win)
    con.execute("""CREATE OR REPLACE TABLE ds.dim_person AS SELECT * FROM (VALUES
      ('P01','Asha Old','Dy Secy','Old Dept',NULL,'A','OD_CUT','9000000001','p01@x.in',TIMESTAMP '2026-01-01'),
      ('P01','Asha Rao','Dy Secy','Revenue Department',NULL,'A','OD_KHO','9000000001','p01@x.in',TIMESTAMP '2026-06-01'),
      ('P02','Bimal Das','Section Officer','Revenue Department',NULL,'B','OD_KHO','9000000002','p02@x.in',TIMESTAMP '2026-06-01'),
      ('P03','Chitra Sen','Asst Director','Health, Medical Education and FW Department',NULL,'B','OD_CUT','9000000003','p03@x.in',TIMESTAMP '2026-06-01'),
      ('P04','Deepak Jena','Under Secy','',NULL,'C','OD_PUR','9000000004','p04@x.in',TIMESTAMP '2026-06-01'),
      ('P05','Esha Patel','Officer','',  'Odisha Secretariat','A','MP_BHO','9000000005','p05@x.in',TIMESTAMP '2026-06-01'),
      ('P06','Farid Khan','Officer',NULL,NULL,NULL,NULL,'9000000006','p06@x.in',TIMESTAMP '2026-06-01'),
      ('P07','Gita Nayak','Officer','Revenue Department',NULL,'Z','OD_KHO','9000000007','p07@x.in',TIMESTAMP '2026-06-01'),
      ('P09','Indu MP','Officer','Panchayat Dept',NULL,'A','MP_BHO','9000000009','p09@x.in',TIMESTAMP '2026-06-01'),
      ('P10','Jai MP','Officer','Panchayat Dept',NULL,'B','MP_IND','9000000010','p10@x.in',TIMESTAMP '2026-06-01'),
      ('P11','Kiran PB','Officer','Revenue Department',NULL,'C','PB_LDH','9000000011','p11@x.in',TIMESTAMP '2026-06-01'),
      ('P20','Lata','Clerk','Revenue Department',NULL,'C','OD_PUR','9000000020','p20@x.in',TIMESTAMP '2026-06-01'),
      ('P21','Mohan','Clerk','Revenue Department',NULL,'C','OD_PUR','9000000021','p21@x.in',TIMESTAMP '2026-06-01'),
      ('P22','Nina','Clerk','Health, Medical Education and FW Department',NULL,'D','OD_PUR','9000000022','p22@x.in',TIMESTAMP '2026-06-01'),
      ('P23','Om','Clerk','Health, Medical Education and FW Department',NULL,'CONTRACT','OD_PUR','9000000023','p23@x.in',TIMESTAMP '2026-06-01'),
      ('P24','Pia','Clerk','Panchayat Dept',NULL,'C','MP_BHO','9000000024','p24@x.in',TIMESTAMP '2026-06-01'),
      ('P25','Ravi','Clerk','Revenue Department',NULL,'D','OD_KHO','9000000025','p25@x.in',TIMESTAMP '2026-06-01'),
      ('P01X','Lead Trainer X','Trainer','Revenue Department',NULL,'A','OD_KHO','9','x@x.in',TIMESTAMP '2026-06-01'))
      t(person_id,full_name,designation,department_name,organisation_name,group_id,profile_district_id,mobile,email,profile_updated_at)""")
    con.execute("""CREATE OR REPLACE TABLE ds.fact_smt_role AS SELECT * FROM (VALUES
      ('P01','OD',DATE '2026-08-20',DATE '2026-08-01','B_SMT_OD_1',DATE '2026-08-20',TRUE),
      ('P02','OD',DATE '2026-08-20',DATE '2026-08-01','B_SMT_OD_1',DATE '2026-08-20',TRUE),
      ('P03','OD',DATE '2026-09-10',DATE '2026-09-01','B_SMT_OD_2',DATE '2026-09-10',TRUE),
      ('P04','OD',DATE '2026-08-20',DATE '2026-08-01','B_SMT_OD_1',DATE '2026-08-20',TRUE),
      ('P05','OD',NULL,DATE '2026-09-05',NULL,NULL,TRUE),
      ('P06','OD',DATE '2026-10-15',DATE '2026-10-01','B_SMT_OD_3',DATE '2026-10-15',TRUE),
      ('P07','OD',DATE '2026-10-15',DATE '2026-10-01','B_SMT_OD_3',DATE '2026-10-15',TRUE),
      ('P08','OD',DATE '2026-11-05',DATE '2026-11-01','B_SMT_OD_4',DATE '2026-11-05',TRUE),
      ('P09','MP',DATE '2026-10-01',DATE '2026-09-20','B_SMT_MP_0',DATE '2026-10-01',TRUE),
      ('P10','MP',DATE '2026-11-10',DATE '2026-11-01','B_SMT_MP_0',DATE '2026-11-10',TRUE),
      ('P11','PB',DATE '2026-07-15',DATE '2026-07-01','B_SMT_PB_0',DATE '2026-07-15',TRUE),
      ('P12','OD',DATE '2026-08-20',DATE '2026-08-01','B_SMT_OD_1',DATE '2026-08-20',FALSE),
      ('P13','XX',DATE '2026-08-20',DATE '2026-08-01','B_SMT_XX',DATE '2026-08-20',TRUE),
      ('P02','OD',DATE '2026-07-01',DATE '2026-07-01','B_OLD',DATE '2026-07-01',TRUE))
      t(person_id,state_id,trained_date,role_assigned_date,mt_batch_id,mt_batch_date,is_active)""")
    # batches (as-on date for tests = 2026-11-17)
    con.execute("""CREATE OR REPLACE TABLE ds.fact_batch AS SELECT * FROM (VALUES
      ('B_SMT_MP_1','MP SMT batch 1','SMT','MP','MP_BHO','RCVP Academy',DATE '2026-11-15',DATE '2026-11-20',FALSE),
      ('B_SMT_PB_1','PB SMT batch 1','SMT','PB','PB_LDH','MGSIPA',DATE '2026-12-01',DATE '2026-12-05',FALSE),
      ('B_SMT_OD_1','OD SMT batch 1','SMT','OD','OD_KHO','Gopabandhu Academy',DATE '2026-08-16',DATE '2026-08-20',FALSE),
      ('D01','OD 1-day 01','ONE_DAY','OD','OD_CUT','Cuttack Collectorate',DATE '2026-09-05',DATE '2026-09-05',FALSE),
      ('D02','OD 1-day 02','ONE_DAY','OD','OD_KHO','Khordha Hall',DATE '2026-09-12',DATE '2026-09-12',FALSE),
      ('D03','OD 1-day 03','ONE_DAY','OD',NULL,'Unknown hall',DATE '2026-09-20',DATE '2026-09-20',FALSE),
      ('D04','OD 1-day 04','ONE_DAY','OD','MP_BHO','Mis-tagged hall',DATE '2026-10-03',DATE '2026-10-03',FALSE),
      ('D05','OD 1-day 05','ONE_DAY','OD','OD_KHO','Khordha Hall',DATE '2026-11-10',CAST(NULL AS DATE),FALSE),
      ('D06','OD 1-day 06','ONE_DAY','OD','OD_KHO','Khordha Hall',DATE '2026-11-17',DATE '2026-11-17',FALSE),
      ('D07','OD 1-day 07','ONE_DAY','OD','OD_PUR','Puri Hall',DATE '2026-11-25',DATE '2026-11-25',FALSE),
      ('D08','OD 1-day 08 (cancelled)','ONE_DAY','OD','OD_PUR','Puri Hall',DATE '2026-10-25',DATE '2026-10-25',TRUE),
      ('D09','MP 1-day 01','ONE_DAY','MP','MP_BHO','Bhopal',DATE '2026-10-10',DATE '2026-10-10',FALSE),
      ('D10','OD 1-day 10','ONE_DAY','OD','OD_CUT','Cuttack',DATE '2026-09-25',DATE '2026-09-25',FALSE),
      ('D11','OD 1-day 11','ONE_DAY','OD','OD_CUT','Cuttack',DATE '2026-09-26',DATE '2026-09-26',FALSE))
      t(batch_id,batch_name,batch_type,state_id,district_id,venue,start_date,end_date,is_cancelled)""")
    # trainers: P01 lead on D01,D02,D03,D04,D05 (5 completed); also CO on D02 (dedupe)
    #           P02 lead on D10,D11,D09? (MP) + D06 (ongoing, not conducted) + D08 cancelled -> 3 conducted
    #           P03 CO on D01,D02,D03,D04,D05 -> 5 (counts only if co-trainer rule TRUE)
    #           P04 lead on D10,D11,D01 (all before 2026-10-01) -> 3 pre-corrigendum
    con.execute("""CREATE OR REPLACE TABLE ds.fact_batch_trainer AS SELECT * FROM (VALUES
      ('D01','P01','LEAD'),('D02','P01','LEAD'),('D03','P01','LEAD'),('D04','P01','LEAD'),('D05','P01','LEAD'),
      ('D02','P01','CO'),
      ('D01','P03','CO'),('D02','P03','CO'),('D03','P03','CO'),('D04','P03','CO'),('D05','P03','CO'),
      ('D09','P02','LEAD'),('D10','P02','CO'),('D11','P02','CO'),('D06','P02','LEAD'),('D08','P02','LEAD'),('D07','P02','LEAD'),
      ('D10','P04','LEAD'),('D11','P04','LEAD'),('D03','P04','CO'),
      ('B_SMT_MP_1','P01X','LEAD'),('B_SMT_PB_1','P11','LEAD'))
      t(batch_id,person_id,trainer_role)""")
    con.execute("""CREATE OR REPLACE TABLE ds.fact_batch_participant AS SELECT * FROM (VALUES
      ('D01','P20',TIMESTAMP '2026-09-01',TRUE,DATE '2026-09-05'),
      ('D02','P20',TIMESTAMP '2026-09-10',TRUE,DATE '2026-09-12'),
      ('D02','P21',TIMESTAMP '2026-09-10',FALSE,DATE '2026-09-12'),
      ('D03','P22',TIMESTAMP '2026-09-15',TRUE,DATE '2026-09-20'),
      ('D04','P23',TIMESTAMP '2026-09-30',TRUE,NULL),
      ('D09','P24',TIMESTAMP '2026-10-05',TRUE,DATE '2026-10-10'),
      ('D05','P25',TIMESTAMP '2026-11-01',TRUE,DATE '2026-11-10'),
      ('D05','P25',TIMESTAMP '2026-11-02',TRUE,DATE '2026-11-10'),
      ('D06','P21',TIMESTAMP '2026-11-12',TRUE,DATE '2026-11-17'),
      ('D07','P22',TIMESTAMP '2026-11-14',NULL,NULL),
      ('D07','P20',TIMESTAMP '2026-11-14',NULL,NULL),
      ('D08','P23',TIMESTAMP '2026-10-20',TRUE,DATE '2026-10-25'),
      ('B_SMT_MP_1','P09',TIMESTAMP '2026-11-10',TRUE,DATE '2026-11-15'),
      ('B_SMT_MP_1','P10',TIMESTAMP '2026-11-10',FALSE,NULL),
      ('B_SMT_PB_1','P11',TIMESTAMP '2026-11-10',NULL,NULL))
      t(batch_id,person_id,enrolled_at,is_attended,attendance_date)""")
    con.execute("""CREATE OR REPLACE TABLE ds.fact_state_snapshot AS SELECT * FROM (VALUES
      ('OD','Completed','Ongoing',  900, 30, 50000,'2026-11-01','2026-10-28'),
      ('MP','Ongoing','Not started',1200, 40, 80000,'2026-11-01','2026-10-28'),
      ('PB','Completed','Completed', 600, 20, 30000,'2026-11-01','2026-10-28'),
      ('TR','Not started','Not started',300,10,10000,'2026-11-01','2026-10-28'))
      t(state_id,smt_status,one_day_status,smt_required,slt_required,frontline_target,snapshot_date,target_snapshot_date)""")
    con.execute("""CREATE OR REPLACE TABLE ds.fact_monthly_target AS SELECT * FROM (VALUES
      ('OD','2026-11','Nov 2026',DATE '2026-11-01', 9),('OD','2026-12','Dec 2026',DATE '2026-12-01',12),
      ('OD','2027-01','Jan 2027',DATE '2027-01-01',15),('OD','2027-02','Feb 2027',DATE '2027-02-01',18),
      ('OD','2027-03','Mar 2027',DATE '2027-03-01',18),
      ('MP','2026-11','Nov 2026',DATE '2026-11-01', 2),('MP','2026-12','Dec 2026',DATE '2026-12-01', 4),
      ('PB','2026-11','Nov 2026',DATE '2026-11-01', 1),('PB','2026-12','Dec 2026',DATE '2026-12-01', 3))
      t(state_id,month_id,month_label,month_start_date,smt_target_cumulative)""")
    con.execute("""CREATE OR REPLACE TABLE ds.etl_refresh_log AS SELECT * FROM (VALUES
      ('r1',TIMESTAMP '2026-11-16 20:00:00',TIMESTAMP '2026-11-16 20:30:00','SUCCESS'),
      ('r2',TIMESTAMP '2026-11-17 20:00:00',TIMESTAMP '2026-11-17 20:10:00','FAILED'))
      t(run_id,started_at,finished_at,status)""")
    con.execute("ALTER TABLE ds.dim_person ADD COLUMN IF NOT EXISTS profile_state_id VARCHAR")
    # State-confirmed SLTs and State-reported One-Day lists (empty here; test_enhancements fills them)
    con.execute("ALTER TABLE ds.fact_smt_role ADD COLUMN IF NOT EXISTS is_slt_confirmed BOOLEAN")
    con.execute("ALTER TABLE ds.fact_batch_trainer ADD COLUMN IF NOT EXISTS trainer_name VARCHAR")
    con.execute("""CREATE OR REPLACE TABLE ds.fact_one_day_reported (person_id VARCHAR, state_id VARCHAR,
                   district_id VARCHAR, district_raw VARCHAR, training_date DATE, source VARCHAR)""")
    # Online iGOT courses (empty here; test_enhancements fills it)
    con.execute("""CREATE OR REPLACE TABLE ds.fact_online_enrolment (user_id VARCHAR, content_id VARCHAR,
                   course_code VARCHAR, course_name VARCHAR, igot_course_name VARCHAR, full_name VARCHAR,
                   designation VARCHAR, organisation VARCHAR, group_id VARCHAR, mobile VARCHAR, email VARCHAR,
                   state_id VARCHAR, state_source VARCHAR, enrolled_date DATE, status VARCHAR, status_raw VARCHAR,
                   progress_pct DOUBLE, completed_date DATE, has_certificate BOOLEAN, certificate_date DATE,
                   assessment_result VARCHAR, score_pct DOUBLE, rating DOUBLE)""")
    # course feedback: F1 attended D02 (completed), F2 enrolled in D02 but absent (not completed),
    # F3 online course by an SMT (completed via roster), F4 rating out of range, F5 explicit flag wins,
    # F6 MP batch
    con.execute("""CREATE OR REPLACE TABLE ds.fact_course_feedback AS SELECT * FROM (VALUES
      ('F1','P20','D02','C1','Karmayogi Kartavya',CAST(NULL AS VARCHAR),5,TRUE,'Very useful','More examples',CAST(NULL AS BOOLEAN),TIMESTAMP '2026-09-13 10:00:00'),
      ('F2','P21','D02','C1','Karmayogi Kartavya',NULL,2,FALSE,'Could not attend',NULL,NULL,TIMESTAMP '2026-09-13 11:00:00'),
      ('F3','P01',NULL,'C2','Trainer toolkit',NULL,4,TRUE,'  ',NULL,NULL,TIMESTAMP '2026-09-01 09:00:00'),
      ('F4','P22','D03','C1','Karmayogi Kartavya',NULL,9,NULL,NULL,'Shorter sessions',NULL,TIMESTAMP '2026-09-21 09:00:00'),
      ('F5','P23',NULL,'C1','Karmayogi Kartavya','GA',3,TRUE,'ok',NULL,TRUE,TIMESTAMP '2026-10-01 09:00:00'),
      ('F6','P24','D09','C1','Karmayogi Kartavya',NULL,4,FALSE,'Good',NULL,NULL,TIMESTAMP '2026-10-11 09:00:00'))
      t(feedback_id,person_id,batch_id,course_id,course_name,state_id,rating,would_recommend,review_text,recommendation_text,is_course_completed,submitted_at)""")
