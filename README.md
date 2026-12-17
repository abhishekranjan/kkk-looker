# Karmayogi Kartavya Karyakram – Looker project

Rebuilt from scratch to the two client specifications (State Dashboard, CBC Central Dashboard).
Conventions carried over from the previous project: design tokens in `manifest.lkml`, HTML that survives Looker's sanitiser (tables, hosted PNGs), white theme links, `maps/india_states.topojson`.

## 1. What is in the project

| Dashboard | File | Purpose |
|---|---|---|
| CBC Central Dashboard | `dashboards/cbc_central_dashboard.dashboard.lookml` | National page, scope All India / Zone / State (CBC spec, 8 blocks) |
| State Dashboard | `dashboards/state_dashboard.dashboard.lookml` | One State/UT, chosen in the State filter (State spec, 8 blocks) |
| Batch list | `dashboards/batch_list.dashboard.lookml` | Level 2 batch list and national batch calendar, with participant lists |
| Download centre | `dashboards/download_centre.dashboard.lookml` | Individual data, batch data and the Summary tables for any scope |

```
manifest.lkml                          constants: dataset, as-on date, SLT rule, design tokens
karmayogi_kartavya_karyakram.model.lkml 9 explores, access control, cache, map layers, number format
views/                                 data views (tables and derived tables)
views/ui/page_ui.view.lkml             GENERATED: header, page bars, section bars, switches, legends
views/ui/cards.view.lkml               GENERATED: KPI cards, Download / Open link columns
dataset_design/                        schema (same format as your CSV), change log, optional DDL, upload script, demo-data generator
maps/                                  india_states.topojson, india_districts.topojson (placeholder)
scripts/                               generators, validator, theme script
tests/                                 SQL logic tests on mock data (DuckDB)
```

## 2. How the numbers are built

**`views/people_roster.view.lkml` is the single source of every count and every individual download.**
It holds one row per person per category, so each person is counted once per category however many batches they attended or conducted.

| Category | Who | State | District |
|---|---|---|---|
| SMT | Holds the SMT role (`fact_smt_role`) | State of the SMT | iGOT profile district, if it lies in that State |
| Eligible SLT | An SMT that meets the SLT rule (below) | Same as the SMT | Same as the SMT |
| One-Day Participant | Attendance recorded in at least one One-Day batch | Geotag State of the first batch attended | Geotag district of that batch |

A missing district, or one that lies outside the State, goes to **District not available**. That row is generated for every State and is always shown. Department, Group, Designation, Name, Mobile and Email come from the iGOT profile. An empty department becomes **Department not available**, and an unknown Group becomes **Group not available**.

Because every row has exactly one State and one district, district rows add up to the State, States add up to Zones and India, and all of them equal the header tiles. The State, district and Group tables are built on full lists (scaffolds), so rows with zero still appear.

**Eligible SLT rule** (constants in `manifest.lkml`, read by both dashboards):

- **Main rule:** at least `slt_min_batches` (5) One-Day batches conducted. A batch counts when it is not cancelled, its end date is before today, and the SMT is the lead trainer (or a co-trainer, when `slt_count_co_trainer` is TRUE).
- **Pre-corrigendum rule (CBC spec):** at least 3 batches before `corrigendum_date`. This is OFF until CBC confirms it.
- **Date eligibility was met:** the end date of the batch that completed the count.

**Batch status** is worked out at query time, as on today in IST (`as_on_date`):

- **Ongoing:** start ≤ today ≤ end.
- **Future:** start > today.
- **Completed:** end < today. These are hidden unless "Show completed" is chosen.

**Trend.** Each State has a row for every month from its first month of activity to the current month. Cumulative values are running totals, so the last month equals the header tile.

**Targets.** The target is `fact_monthly_target.smt_target_cumulative`: the cumulative SMT headcount of spec section 10, `min(smt_trained_till_aug + ceil((smt_batches_required − smt_batches) / M) × 35 × months elapsed, smt_required)`, with M = 4 for Annexure A and 5 for Annexure B. (`smt_target` in the same table is a monthly batch count and is not used.) The actual is the live SMT count; for a month that has ended, it counts SMTs trained by the last day of that month. The status for each State is:

- **Achieved** (green).
- **Not achieved** (red): the month is over and the target was missed.
- **In progress** (yellow): the current month.
- **Upcoming** (grey): a future month, never shown as red.

**Access.** Every explore keeps only the States in `sec_user_state_access` for the signed-in e-mail. `state_id = 'ALL'`, or a role with scope `ALL_STATES` or `NATIONAL`, gives all 36. A State Nodal Officer only ever sees their own State, and the State dropdown lists only that State.

## 3. Dashboard tabs (December 2026)

Each dashboard has three tabs.

| Tab | State Dashboard | CBC Central Dashboard |
|---|---|---|
| Overview | Header tiles of the State; **All States/UTs at a glance** (All-India SMTs and One-Day Participants, the State's share and rank, State-wise table of all 36 with the chosen State marked); District-wise; Department-wise; Group-wise; Activity trend | Header tiles; State-wise and Zone-wise; Department-wise; Group-wise; Activity trend; Target tracking |
| Batches | **Batches and SMTs**: batch table (Batch type column; filters Batch type, Batch status, **SMT name**, **NLT name**), list of participants (with Batch type), **SMT-wise table** (batches completed / ongoing / scheduled, as lead / co-trainer, officials trained and enrolled, districts covered, Eligible SLT status) | **Batches and feedback**: Level 1 State summary, Level 2 batch list, list of participants, **Course feedback** (latest written reviews and recommendations) |
| Download data | Unchanged | Unchanged |

New views: `state_summary` (explore `all_states`), `batch_trainer` (joined as `smt_trainer` / `nlt_trainer` in `batches` and `batch_participants`), `smt_activity` (explore `smt_trainers`), `course_feedback` (explore `feedback`).

- **All States/UTs block.** Explore `all_states` is not limited by `sec_user_state_access` on purpose: it holds counts per State only, with no names, contact details or drill to people, so every State can compare itself with the others. The State filter only marks the chosen State.
- **SMT / NLT.** Trainers of One-Day batches are SMTs; trainers of SMT batches are NLTs (National Lead Trainers).
- **SMT-wise table.** An official trained by two co-trainers counts for each of them, so the table has no total row.
- **Course feedback** reads `fact_course_feedback` and counts only officials who completed the course (`is_course_completed`, else attendance in the batch, else SMT or One-Day Participant).

The generators in `scripts/generator/` (page_ui, cards, dashboards) predate the tabbed dashboards and are out of date: edit `views/ui/page_ui.view.lkml` and the two `.dashboard.lookml` files directly, and do not run `build_all.py` (it would overwrite them). `gen_dataset.py` is current.

## 3b. Loading the client workbook into kkk_dataset (December 2026)

`dataset_design/load_kkk_workbook.py` fills `prj-kb-prd-looker-gcp-1014.kkk_dataset` (now the `bq_dataset` constant) from the client workbook "Karmayogi Kartavya Karyakram (1).xlsx":

- People are matched to iGOT `kb_prod_dataset.user_detail` by phone and e-mail (iGOT user ID, Group, organisation from `L_org_hierarchy`). Unmatched people get a stable `KKK-xxxxxxxxxx` ID.
- It replaces `dim_person`, `fact_smt_role`, `fact_one_day_reported`, `dim_district`, `map_district_alias` and empties `fact_batch`, `fact_batch_trainer`, `fact_batch_participant` (after a `_bak_<date>` copy). It adds the missing columns to `dim_state`, `dim_role` and `fact_monthly_target` and keeps their rows, `sec_user_state_access`, `fact_state_snapshot` and `fact_course_feedback`. It logs the load in `etl_refresh_log`.
- The workbook has no batch records, so: One-Day Participants come from `fact_one_day_reported` (State list, no batch), Eligible SLTs from `fact_smt_role.is_slt_confirmed` (State's SLT list), and the Batches tab stays empty until batch data is loaded.
- `dim_district` is the official district list (the district map's 724 districts; ids `<State>-M<nnn>` for districts that were not in the old master) plus any other rows of the old table.
- SMT trained dates are not in the workbook. Set `KKK_CONTENT_IDS` to take them from iGOT certificates; otherwise SMTs show in the current month of the trend.

## 3c. iGOT batches combined with the State lists (December 2026)

The KKK courses (SMT and the two One-Day courses) are blended programmes on iGOT. The Master Trainers Training Programme (do_114542450702696448111) is no longer loaded or counted. `dataset_design/load_kkk_igot.py` loads their batches and replaces the batch tables; `load_kkk_workbook.py` loads the State lists and no longer touches the batch tables.

| content_id | Programme | Batch type |
|---|---|---|
| do_114703217707188224131 | SMT training | SMT |
| do_1146196573293445121655 | One-Day training | ONE_DAY |
| do_1146933153763164161170 | One-Day training (second 1 Day Participants course) | ONE_DAY |

- **Sources** (kb_prod_dataset): `content` (batches, dates), `bp_enrolments` (venue, session dates, offline attendance, instructors), `user_enrolments` (enrolment and completion per batch), `user_enrolments_custom` (profile, progress, score, rating).
- **Targets** (kkk_dataset): `fact_batch`, `fact_batch_participant`, `fact_batch_trainer` (+`trainer_name`), `fact_online_enrolment`.
- **One count.** SMT = on a State's SMT list OR completed the SMT training on iGOT. One-Day = on a State's One-Day list OR attended an iGOT One-Day batch OR completed the One-Day training. Each person once. `people_roster.source_label` ("Record source": State list / iGOT / State list and iGOT) is in the downloads.
- **Batch State/UT**: where most of its participants belong, else a State named in the batch name or venue. **District**: a district named in the batch name or venue. **Attended**: present in an offline session, or completed. **Trainers**: instructors on iGOT; the most often named is the lead; names are matched to the SMTs of the batch's State (unmatched trainers get an id `TRN-<hash>` and keep their name).
- **One person source**: `views/person_all.view.lkml` merges `dim_person`, iGOT profiles and trainer names; every view reads it.
- **State Dashboard India map** (`views/state_district_map.view.lkml`, layer `india_states_districts` = `maps/india_states_districts.topojson`, all districts then all States then two scale anchors): the chosen State by district, other States whole, red / yellow / green as on the Central map; switch **Map shows**. Shapes without a colour are transparent (`empty_color: transparent`), which lets the chosen State's districts show through. The State-wise table of all 36 States/UTs was removed; the All-India tiles stay.
- **State Dashboard tabs**: Overview, Batches and SMTs (three programme cards, batch table with SMT/NLT filters, participants, SMT-wise table), Download data.

## 3a. Spec coverage (original specification)

| Spec block | State Dashboard | CBC Central Dashboard |
|---|---|---|
| Page bar | State shown; role; data as on; **Download Full State Data** | Scope chips (All India, North, South, East, West) + State filter; role; data as on (IST); **Open State Dashboard**; **Download All-India Data** |
| Header tiles | SMTs, Eligible SLTs, One-Day Participants | Same, each with "from N States/UTs", plus States/UTs covered (SMT and One-Day Completed, out of 36) |
| Department-wise | Table (sorted by One-Day, Total row, Download per department) and a top-10 + Others chart (click Others to expand) | Same, plus share % and No. of States/UTs |
| District-wise | Map with a switch (SMT / SLT / One-Day; zero = grey), table with Download, State Total, admin-only check | – |
| State-wise / Zone | – | India map with switch (Overall status / SMT / One-Day / SLT), 36-row table, Zone summary |
| Group-wise | 6 rows always shown, Total row, Download per Group, chart | Same, for the scope |
| Activity trend | 3 lines with Monthly/Cumulative switch, table below | 2 lines, table, one line per State (for a Zone) |
| Batches | Tabs (SMT / One-Day) and Show completed; all columns including trainer, co-trainer and participant list | Level 1 State summary (tabs, chips: All / Ongoing only / Future only / No batch planned, View batches, India Total), Level 2 and calendar in Batch list |
| Target tracking | – | Month chips (NOV–MAR), 4 KPI tiles, map, State table, Zone view, March 2027 destination |
| Downloads | 3 datasets | 4 datasets (including batch data with participant lists) |

The switches sit in the strip above each block. Each switch is a link that reloads the page with one filter changed and all the others kept. The same switches also appear in the filter bar.

## 4. Setup

1. **Load the data first.** Put the `kkk_new_dataset` folder (18 CSVs) in place. In `upload_kkk_new_dataset.py`, add your Looker e-mail (and those of Looker developers and CBC admins) to `NATIONAL_USERS`, then run it. Run it once with `CHECK_ONLY = True`, then again with `CHECK_ONLY = False`. It checks every file, loads all tables into `prj-kb-prd-looker-gcp-1014.kkk_v2`, and records the upload in `etl_refresh_log`. A copy of the script is in `dataset_design/`.
2. **Constants.** In `manifest.lkml`, `bq_dataset` is `prj-kb-prd-looker-gcp-1014.kkk_v2`, the same as `DATASET_ID` in the upload script; change both together. Also set the following:
   - `corrigendum_date` and the SLT switches, once CBC confirms them.
   - `roadmap_url`.
   - `asset_base`, which points at the previous project's hosted PNGs; the files are also in `assets/png/`.
3. **Access rows.** Any user without a row in `sec_user_state_access` sees empty dashboards. National users get `state_id = 'ALL'`, which is what `NATIONAL_USERS` adds. CBC admins (`dim_role.is_cbc_admin = TRUE`) alone see the State Total check.
4. **District boundaries.** Replace `maps/india_districts.topojson`, which is empty, with the official district boundary file. Each district must carry the property `map_key` = `"<District name> (<State/UT name>)"` (for example `Khordha (Odisha)`). Until then the district map draws no shapes, but the district table works.
5. **Theme.** The existing `cc_plain_white` theme is reused; see `scripts/create_theme.py`.
6. **Deploy.** Validate in the Looker IDE and deploy. Open `/dashboards/karmayogi_kartavya_karyakram::cbc_central_dashboard?theme=cc_plain_white`.

**Demo data.** The supplied dataset rebuilds the previous dataset at person level. Up to October 2026 it matches `fact_state_snapshot` in every State/UT (1,198 SMTs, 1,882 One-Day Participants). It also adds synthetic activity for November 2026 onwards, plus ongoing and future batches. Names, mobiles (`9000xxxxxx`), e-mails (`@example.gov.in`), departments, venues and IDs are synthetic. Statuses (Ongoing, Future, the target month) follow the real date, so they move as days pass. To rebuild it, run `dataset_design/build_kkk_new_dataset.py` with the previous CSVs in `dataset_design/previous_dataset/`.

**Known data issues in `dim_district`.** It covers 19 States only. The Uttarakhand and Tripura entries are office or venue names, Punjab has duplicates (Chd, S.A.S Nagar, SAS Nagar), there is a typo (Srinagr), and `MH-D001` (Maharashtra) is named "Srinagar". These rows appear as they are in the district table. Replace them with the official LGD list and map raw names through `map_district_alias`.

## 5. Data contract (values the LookML relies on)

| Column | Allowed values |
|---|---|
| `fact_batch.batch_type` | `SMT`, `ONE_DAY` |
| `fact_batch_trainer.trainer_role` | `LEAD`, `CO` |
| `dim_state.zone` | `North`, `South`, `East`, `West` |
| `dim_state.annexure` | `A` (8 Priority States), `B` (other 28) |
| `fact_state_snapshot.smt_status`, `one_day_status` | `Completed` drives the map colours; any other text counts as not completed |
| `dim_role.scope` | `ALL_STATES` or `NATIONAL` (all States/UTs), `OWN_STATE` |
| `etl_refresh_log.status` | `SUCCESS`, `FAILED` |
| `fact_monthly_target.month_start_date` | First day of the month; the target block uses `2026-11-01` … `2027-03-01` |
| `fact_monthly_target.smt_target_cumulative` | Cumulative SMT headcount target (spec section 10) |
| `fact_course_feedback.rating` | Whole number 1 to 5 (anything else is ignored) |
| `fact_course_feedback.would_recommend`, `is_course_completed` | TRUE / FALSE / empty |

Canonical `dim_state.state_name` values match the India map: Andaman and Nicobar Islands, Andhra Pradesh, Arunachal Pradesh, Assam, Bihar, Chandigarh, Chhattisgarh, Dadra and Nagar Haveli and Daman and Diu, Delhi, Goa, Gujarat, Haryana, Himachal Pradesh, Jammu and Kashmir, Jharkhand, Karnataka, Kerala, Ladakh, Lakshadweep, Madhya Pradesh, Maharashtra, Manipur, Meghalaya, Mizoram, Nagaland, Odisha, Puducherry, Punjab, Rajasthan, Sikkim, Tamil Nadu, Telangana, Tripura, Uttar Pradesh, Uttarakhand, West Bengal.

## 6. Known limits

- **Excel workbook.** Looker cannot produce one multi-sheet Excel file from a button. "Download Full State Data" and "Download All-India Data" open the Download centre. There, the dashboard menu → Download → CSV gives a zip with one file per table, and any table can be downloaded as Excel on its own. A true single workbook needs a Looker Action or an external job.
- **Large national lists.** National One-Day lists can exceed Excel's 1,048,576 rows; use CSV with "All results".
- **Line chart hover.** Hover shows one series at a time; the table below each trend chart shows all values together.
- **Totals label.** Looker labels the totals row "Totals" (it stands for the State Total and India Total rows).
- **Map colours.** The status maps pin their colour scale with `map_value_scale_clamp_min/max`, and each map has its own legend in the strip above it.
- **Derived tables.** These are not persisted, because PDTs were off in the previous project. To persist them, enable PDTs and uncomment `datagroup_trigger` in `people_roster`.

## 7. To confirm with CBC and the technical team

- **Group field:** the iGOT field that holds the Group.
- **Eligible SLT rule:** whether co-trainer batches count, the pre-corrigendum rule, and `corrigendum_date`.
- **Target formula:** that the `smt_target_cumulative` formula (section 2) reads the Annexure plan correctly, in particular the baseline `smt_trained_till_aug` and balance batches `smt_batches_required − smt_batches`.
- **District master:** the official district list and boundary source.
- **Roadmap link:** the URL of the Roadmap view.
- **Course feedback source:** the iGOT extract that fills `fact_course_feedback` (ratings, reviews, "would recommend", completion flag). Until it is loaded, the upload script loads an empty table and the feedback block shows no results.
- **NLT definition:** that trainers of SMT batches are the National Lead Trainers to filter by.

## 8. Changing the project

```bash
pip install lkml sqlglot pyyaml python-liquid duckdb
python3 scripts/generator/gen_dataset.py   # dataset design (schema CSV, change log, DDL) from the upload script
python3 scripts/validate_lookml.py && python3 scripts/check_liquid.py && python3 scripts/check_sql.py   # static checks
python3 tests/run_all.py       # run the derived-table SQL on mock data and check the business rules
```

Do not run `scripts/build_all.py`: its page_ui, cards and dashboard generators are out of date (section 3) and would overwrite the current files. The checks parse every file, cross-check every field, join, filter, sort and link, render every Liquid template and parse every SQL expression as BigQuery. The tests transpile the shipped BigQuery SQL to DuckDB and assert the rules above, including that district and Group totals equal the header tiles.
