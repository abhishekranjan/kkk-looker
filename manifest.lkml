# =====================================================================
# manifest.lkml - Karmayogi Kartavya Karyakram dashboards
#
# Three kinds of constant live here:
#   1. Where the data is (BigQuery dataset) and what "today" means.
#   2. Business rules that CBC may still change (Eligible SLT rule).
#   3. Design tokens referenced from html: blocks with the at-brace syntax.
#
# Rules carried over from the previous project (they are Looker limits):
#   - Constants never reference other constants.
#   - Values are wrapped in "...", so use single quotes inside a value.
#   - Never put two semicolons in a row inside a value: LookML would read
#     them as the end of the sql/html block the value is pasted into.
# =====================================================================


# ---- 1. Data location and the as-on date -----------------------------

# BigQuery project.dataset that holds the tables listed in
# dataset_design/kkk_dataset_v2.csv. Filled by load_kkk_workbook.py
# (KKK_DATASET) from the client workbook; upload_kkk_new_dataset.py
# (DATASET_ID) is the older CSV route. Keep them the same.
constant: bq_dataset {
  value: "prj-kb-prd-looker-gcp-1014.kkk_dataset"
}

# "Today" for every status rule (Ongoing / Future / Completed batches,
# conducted batches, target month in progress). IST, as the spec asks.
# For a UAT walk-through that must match the spec's sample date, replace
# with DATE '2026-11-17' and revert before go-live.
constant: as_on_date {
  value: "CURRENT_DATE('Asia/Kolkata')"
}


# ---- Access control ---------------------------------------------------
# FALSE: everyone who can open the dashboards sees all 36 States/UTs.
# TRUE : each user sees only the States/UTs given to their Looker e-mail in
#        sec_user_state_access (a State Nodal Officer sees only their State;
#        state_id 'ALL' or role scope ALL_STATES gives all 36).
constant: restrict_by_email {
  value: "TRUE"
}


# Who a signed-in user is, for sec_user_state_access: their iGOT user ID
# (Looker user attribute "user_id", already set for iGOT users, matched to
# sa.igot_user_id) OR their Looker e-mail (matched to sa.user_email).
# Users with no user_id value are matched by e-mail only.
constant: access_match {
  value: "(LOWER(TRIM(sa.user_email)) = LOWER(TRIM('{{ _user_attributes['email'] }}')) OR (TRIM('{{ _user_attributes['user_id'] }}') != '' AND TRIM(sa.igot_user_id) = TRIM('{{ _user_attributes['user_id'] }}')))"
}


# ---- Contact details --------------------------------------------------
# TRUE : mobile and e-mail of participants are masked everywhere (tables,
#        click-through lists, downloads, Explores): 9876543210 -> XXXXXX3210,
#        asha.rao@example.gov.in -> as****@example.gov.in
# FALSE: shown in full.
constant: mask_contact_details {
  value: "TRUE"
}


# ---- 2. Eligible State Lead Trainer (SLT) rule -----------------------
# An SMT becomes an Eligible SLT after conducting slt_min_batches one-day
# batches (Roadmap as amended by the corrigendum). "Conducted" = a one-day
# batch that is not cancelled and whose end date is before today, with the
# SMT recorded as lead trainer (and as co-trainer when
# slt_count_co_trainer is TRUE). The date eligibility was met is the end
# date of the batch that completed the count.

constant: slt_min_batches {
  value: "5"
}
constant: slt_count_co_trainer {
  value: "TRUE"
}

# CBC Central spec adds: "SMTs who had 3 or more batches before the
# corrigendum treated as SLTs. To be confirmed by CBC." Kept OFF until
# CBC confirms; set to TRUE and set corrigendum_date to switch it on.
# Both dashboards read the same rule, so the central page always equals
# the sum of the State pages.
constant: slt_precorrigendum_rule {
  value: "FALSE"
}
constant: slt_precorrigendum_min_batches {
  value: "3"
}
# CONFIRM with CBC (only used when slt_precorrigendum_rule is TRUE).
constant: corrigendum_date {
  value: "2026-10-01"
}

# Target-tracking plan window (Annexure A and B): first and last plan month.
constant: plan_first_month {
  value: "2026-11-01"
}
constant: plan_last_month {
  value: "2027-03-01"
}

# Destination card "linked to the Roadmap view". REPLACE with the URL of
# the Roadmap view once CBC shares it.
constant: roadmap_url {
  value: "https://cbc.gov.in/"
}


# ---- 3. Hosted artwork and theme --------------------------------------
# Looker's HTML sanitiser removes inline <svg> and data: URIs, so every
# image is an https PNG fetched anonymously by the viewer's browser
# (see the previous project's notes). Same host and files as before:
# assets/png/ in this repo. No trailing slash.
constant: asset_base {
  value: "https://raw.githubusercontent.com/abhishekranjan/citizen-centricity-looker/refs/heads/dev-abhishek-ranjan-bvwv/assets/png"
}

# Looker Theme that gives a white canvas and no tile shadows
# (scripts/create_theme.py). Every inter-dashboard link appends it.
constant: ui_theme {
  value: "cc_plain_white"
}


# ---- 4. Design tokens --------------------------------------------------
# Every px size has a vw twin (vw = px / 14.4) so tiles keep their
# proportions when the browser is zoomed. Change both when you change one.
# Looker strips box-sizing, so padding goes on table cells, never on a
# width:100% div.

constant: font {
  value: "font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}
constant: font_head {
  value: "font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: page_white {
  value: "width:100%;background:#ffffff;white-space:normal;"
}

# ---- Orange header band + tab buttons ---------------------------------
constant: hdr_table {
  value: "width:100%;border-collapse:collapse;background:#F0961E;font-family:Calibri,Arial,Aptos Narrow,sans-serif;table-layout:auto;"
}
constant: hdr_logo_td {
  value: "width:150px;width:10.417vw;padding:4px 0 4px 8px;padding:0.278vw 0 0.278vw 0.556vw;vertical-align:middle;"
}
constant: hdr_logo {
  value: "height:42px;height:2.917vw;background:#ffffff;padding:2px 4px;padding:0.139vw 0.278vw;display:block;"
}
constant: hdr_title_td {
  value: "width:1%;padding:0 36px 0 12px;padding:0 2.5vw 0 0.833vw;vertical-align:middle;color:#ffffff;font-size:20px;font-size:1.389vw;font-weight:700;white-space:nowrap;text-align:left;line-height:1.2;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: hdr_sub {
  value: "display:block;font-size:14px;font-size:0.972vw;font-weight:400;color:#FFF3E0;"
}
constant: hdr_tabs_td {
  value: "vertical-align:middle;padding:4px 8px 4px 0;padding:0.278vw 0.556vw 0.278vw 0;"
}
constant: hdr_tabs_table {
  value: "width:100%;border-collapse:separate;border-spacing:8px 0;border-spacing:0.556vw 0;table-layout:fixed;"
}
constant: hdr_tab_cell {
  value: "padding:0;vertical-align:middle;"
}
constant: tab {
  value: "display:block;text-align:center;background:#0B3A75;color:#ffffff;padding:7px 4px;padding:0.486vw 0.278vw;border-radius:4px;border-radius:0.278vw;font-size:14px;font-size:0.972vw;font-weight:400;white-space:nowrap;text-decoration:none;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: tab_on {
  value: "display:block;text-align:center;background:#E0E0E0;color:#212121;padding:7px 4px;padding:0.486vw 0.278vw;border-radius:4px;border-radius:0.278vw;font-size:14px;font-size:0.972vw;font-weight:400;white-space:nowrap;text-decoration:none;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}

# ---- Page bar (scope, role, data-as-on, download buttons) -------------
constant: pbar_table {
  value: "width:100%;border-collapse:separate;border-spacing:6px 0;border-spacing:0.417vw 0;background:#ffffff;font-family:Calibri,Arial,Aptos Narrow,sans-serif;table-layout:auto;"
}
constant: pbar_cell {
  value: "background:#F5F8FC;border:1px solid #D6E4F5;border-radius:6px;border-radius:0.417vw;padding:5px 10px;padding:0.347vw 0.694vw;vertical-align:middle;text-align:left;white-space:normal;"
}
constant: pbar_label {
  value: "display:block;font-size:12px;font-size:0.833vw;font-weight:700;color:#546E7A;letter-spacing:.3px;text-transform:uppercase;"
}
constant: pbar_value {
  value: "display:block;font-size:17px;font-size:1.181vw;font-weight:700;color:#0B3A75;line-height:1.3;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: pbar_small {
  value: "display:block;font-size:13px;font-size:0.903vw;font-weight:400;color:#37474F;line-height:1.3;"
}
constant: btn {
  value: "display:inline-block;background:#00897B;color:#ffffff;padding:7px 14px;padding:0.486vw 0.972vw;border-radius:16px;border-radius:1.111vw;font-size:14px;font-size:0.972vw;font-weight:700;text-decoration:none;white-space:nowrap;margin:2px 0;margin:0.139vw 0;"
}
constant: btn_navy {
  value: "display:inline-block;background:#0B3A75;color:#ffffff;padding:7px 14px;padding:0.486vw 0.972vw;border-radius:16px;border-radius:1.111vw;font-size:14px;font-size:0.972vw;font-weight:700;text-decoration:none;white-space:nowrap;margin:2px 0;margin:0.139vw 0;"
}
constant: btn_light {
  value: "display:inline-block;background:#E3F2FD;color:#0B3A75;border:1px solid #90CAF9;padding:6px 14px;padding:0.417vw 0.972vw;border-radius:16px;border-radius:1.111vw;font-size:14px;font-size:0.972vw;font-weight:700;text-decoration:none;white-space:nowrap;margin:2px 0;margin:0.139vw 0;"
}

# ---- Navy section bar (one per block, data-as-on stamp on the right) --
constant: qbar_table {
  value: "width:100%;border-collapse:collapse;background:#0B3A75;border-radius:4px;border-radius:0.278vw;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: qbar_td {
  value: "text-align:left;vertical-align:middle;color:#ffffff;font-size:18px;font-size:1.25vw;font-weight:700;letter-spacing:.2px;padding:7px 12px;padding:0.486vw 0.833vw;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: qbar_stamp {
  value: "text-align:right;vertical-align:middle;color:#BBDEFB;font-size:13px;font-size:0.903vw;font-weight:400;padding:7px 12px;padding:0.486vw 0.833vw;white-space:nowrap;font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}

# ---- Card header strip (sits directly above a native chart/table) ------
constant: strip_table {
  value: "width:100%;border-collapse:collapse;background:#E3F2FD;border-radius:4px;border-radius:0.278vw;border-bottom:2px solid #90CAF9;font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}
constant: strip_title {
  value: "color:#0B3A75;font-size:16px;font-size:1.111vw;font-weight:700;padding:6px 10px;padding:0.417vw 0.694vw;text-align:left;vertical-align:middle;white-space:normal;line-height:1.25;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: strip_note {
  value: "display:block;color:#455A64;font-size:13px;font-size:0.903vw;font-weight:400;line-height:1.3;font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}
constant: strip_right {
  value: "text-align:right;vertical-align:middle;padding:4px 10px;padding:0.278vw 0.694vw;white-space:nowrap;width:1%;"
}
constant: strip_row2 {
  value: "text-align:left;vertical-align:middle;padding:2px 10px 6px;padding:0.139vw 0.694vw 0.417vw;white-space:normal;line-height:1.9;"
}

# ---- Toggle chips (the in-block "switches") ---------------------------
constant: chip_on {
  value: "display:inline-block;background:#0B3A75;color:#ffffff;border:1px solid #0B3A75;padding:3px 12px;padding:0.208vw 0.833vw;border-radius:13px;border-radius:0.903vw;font-size:13px;font-size:0.903vw;font-weight:700;text-decoration:none;margin:1px 3px;margin:0.069vw 0.208vw;white-space:nowrap;"
}
constant: chip_off {
  value: "display:inline-block;background:#ffffff;color:#0B3A75;border:1px solid #90CAF9;padding:3px 12px;padding:0.208vw 0.833vw;border-radius:13px;border-radius:0.903vw;font-size:13px;font-size:0.903vw;font-weight:600;text-decoration:none;margin:1px 3px;margin:0.069vw 0.208vw;white-space:nowrap;"
}
constant: chip_label {
  value: "display:inline-block;color:#37474F;font-size:13px;font-size:0.903vw;font-weight:700;margin-right:4px;margin-right:0.278vw;"
}

# ---- Map legend swatches ----------------------------------------------
constant: swatch {
  value: "display:inline-block;width:12px;width:0.833vw;height:12px;height:0.833vw;border-radius:2px;border-radius:0.139vw;vertical-align:middle;margin:0 4px 0 10px;margin:0 0.278vw 0 0.694vw;border:1px solid #9E9E9E;"
}
constant: legend_text {
  value: "font-size:13px;font-size:0.903vw;color:#37474F;vertical-align:middle;"
}

# ---- KPI cards (header tiles) -----------------------------------------
constant: kpi_band {
  value: "width:100%;border-collapse:collapse;background:#E3F2FD;border-radius:26px 0 0 26px;border-radius:1.806vw 0 0 1.806vw;"
}
constant: kpi_band_icon_td {
  value: "width:46px;width:3.194vw;padding:2px 0 2px 2px;padding:0.139vw 0 0.139vw 0.139vw;vertical-align:middle;line-height:0;"
}
constant: kpi_band_icon {
  value: "display:block;width:40px;width:2.778vw;height:40px;height:2.778vw;border-radius:50%;background:#ffffff;padding:3px;padding:0.208vw;"
}
constant: kpi_band_title {
  value: "text-align:center;vertical-align:middle;color:#0B3A75;font-size:16px;font-size:1.111vw;font-weight:700;padding:6px 8px;padding:0.417vw 0.556vw;line-height:1.2;font-family:Aptos Display,Calibri,Arial,sans-serif;white-space:normal;"
}
constant: kpi_big {
  value: "text-align:center;font-size:34px;font-size:2.361vw;font-weight:400;color:#0B3A75;padding:4px 0 0;padding:0.278vw 0 0;line-height:1.15;"
}
constant: kpi_sub {
  value: "text-align:center;font-size:14px;font-size:0.972vw;font-weight:600;color:#455A64;line-height:1.3;"
}
constant: kpi_link {
  value: "display:inline-block;margin-top:3px;margin-top:0.208vw;color:#1E88E5;font-size:13px;font-size:0.903vw;font-weight:700;text-decoration:none;"
}

# ---- Links inside table cells -----------------------------------------
constant: cell_link {
  value: "display:inline-block;background:#E3F2FD;color:#0B3A75;border:1px solid #90CAF9;border-radius:10px;border-radius:0.694vw;padding:1px 9px;padding:0.069vw 0.625vw;font-size:13px;font-size:0.903vw;font-weight:700;text-decoration:none;white-space:nowrap;"
}

# ---- Data-quality notes (shown to CBC admins only) --------------------
constant: dq_ok {
  value: "width:100%;border-collapse:collapse;background:#E8F5E9;border:1px solid #A5D6A7;border-radius:4px;border-radius:0.278vw;color:#1B5E20;font-size:13px;font-size:0.903vw;font-weight:600;font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}
constant: dq_warn {
  value: "width:100%;border-collapse:collapse;background:#FFEBEE;border:1px solid #EF9A9A;border-radius:4px;border-radius:0.278vw;color:#B71C1C;font-size:13px;font-size:0.903vw;font-weight:700;font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}
constant: dq_td {
  value: "padding:4px 10px;padding:0.278vw 0.694vw;text-align:left;vertical-align:middle;white-space:normal;"
}

# ---- Text --------------------------------------------------------------
constant: page_title {
  value: "width:100%;text-align:left;color:#0B3A75;font-size:22px;font-size:1.528vw;font-weight:700;letter-spacing:.2px;padding:2px 0;padding:0.139vw 0;background:#ffffff;font-family:Aptos Display,Calibri,Arial,sans-serif;"
}
constant: body_copy {
  value: "font-size:14px;font-size:0.972vw;line-height:1.5;color:#263238;text-align:left;white-space:normal;margin:2px 0;margin:0.139vw 0;"
}
constant: footer {
  value: "text-align:left;font-size:14px;font-size:0.972vw;font-weight:600;color:#455A64;padding:4px 0;padding:0.278vw 0;width:100%;background:#ffffff;font-family:Calibri,Arial,Aptos Narrow,sans-serif;"
}
