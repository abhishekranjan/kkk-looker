# =====================================================================
# dim_district - master district list + one "District not available"
# row per State/UT, generated here so it always exists (the spec says the
# row is always shown). People with no profile district, and one-day
# batches whose geotag falls outside any district, are attributed to it.
# Duplicated district_ids in the source are collapsed to one row.
# =====================================================================
view: dim_district {
  label: "District"
  derived_table: {
    sql:
      SELECT d.district_id, d.district_name, d.state_id, s.state_name, FALSE AS is_unmapped
      FROM (
        SELECT CAST(district_id AS STRING) AS district_id,
               ANY_VALUE(district_name)    AS district_name,
               ANY_VALUE(state_id)         AS state_id
        FROM `@{bq_dataset}.dim_district`
        WHERE district_id IS NOT NULL
          AND NOT ENDS_WITH(CAST(district_id AS STRING), '_NA')
        GROUP BY 1
      ) AS d
      JOIN `@{bq_dataset}.dim_state` AS s ON s.state_id = d.state_id
      UNION ALL
      SELECT CONCAT(s.state_id, '_NA'), 'District not available', s.state_id, s.state_name, TRUE
      FROM `@{bq_dataset}.dim_state` AS s ;;
  }

  dimension: district_id {
    primary_key: yes
    hidden: yes
    type: string
    sql: ${TABLE}.district_id ;;
  }
  dimension: state_id {
    hidden: yes
    type: string
    sql: ${TABLE}.state_id ;;
  }

  dimension: district_name {
    label: "District"
    type: string
    sql: ${TABLE}.district_name ;;
    order_by_field: district_sort
  }

  # Real districts A-Z, "District not available" last.
  dimension: district_sort {
    hidden: yes
    type: string
    sql: CONCAT(IF(${TABLE}.is_unmapped, '2', '1'), LOWER(${TABLE}.district_name)) ;;
  }

  dimension: is_unmapped {
    label: "Is District not available"
    type: yesno
    sql: ${TABLE}.is_unmapped ;;
  }

  # Region key for the district map: "<District> (<State/UT>)", unique
  # across India (district names repeat between States). The boundary
  # file's map_key property must hold exactly this text.
  # A click on a district offers: show only that district on the State
  # Dashboard (filters the district table), or open its individual data.
  dimension: district_map_key {
    label: "District (map)"
    type: string
    map_layer_name: india_districts
    sql: CONCAT(${TABLE}.district_name, ' (', ${TABLE}.state_name, ')') ;;
    link: {
      label: "Show only this district in the table"
      url: "{% assign st = value | split: ' (' | last | remove: ')' %}{% assign dn = value | split: ' (' | first %}/dashboards/karmayogi_kartavya_karyakram::state_dashboard?State={{ st | url_encode }}&District={{ dn | replace: '^', '^^' | replace: ',', '^,' | replace: '_', '^_' | url_encode }}&theme=@{ui_theme}"
    }
    link: {
      label: "Individual data for this district"
      url: "{% assign st = value | split: ' (' | last | remove: ')' %}{% assign dn = value | split: ' (' | first %}/dashboards/karmayogi_kartavya_karyakram::download_centre?State={{ st | url_encode }}&District={{ dn | replace: '^', '^^' | replace: ',', '^,' | replace: '_', '^_' | url_encode }}&theme=@{ui_theme}"
    }
  }

  # District and State/UT in one value ("Khordha|Odisha") so a table row
  # can build links that carry both. Used by the Download column.
  dimension: district_and_state {
    hidden: yes
    type: string
    sql: CONCAT(${TABLE}.district_name, '|', ${TABLE}.state_name) ;;
  }

  measure: district_count {
    label: "Districts"
    type: count_distinct
    sql: ${district_id} ;;
    filters: [is_unmapped: "no"]
  }
}
