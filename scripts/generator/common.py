"""Shared helpers for generating the page_ui view, card refinements and dashboards."""
from urllib.parse import quote_plus

MODEL = 'karmayogi_kartavya_karyakram'

# Dashboard filter name -> page_ui filter-only field, per dashboard (order = URL order)
DASH_FILTERS = {
    'state_dashboard': [('State', 'f_state'), ('District', 'f_district'),
                        ('District map shows', 'f_district_map'), ('Trend view', 'f_trend_mode'),
                        ('Batch tab', 'f_batch_tab'), ('Batch status', 'f_batch_status')],
    'cbc_central_dashboard': [('Zone', 'f_zone'), ('State', 'f_state'), ('State map shows', 'f_state_map'),
                              ('Batch tab', 'f_batch_tab'), ('Pipeline', 'f_pipeline'),
                              ('Trend view', 'f_trend_mode'), ('State lines show', 'f_trend_metric'),
                              ('Target month', 'f_target_month')],
    'batch_list': [('Zone', 'f_zone'), ('State', 'f_state'), ('District', 'f_district'),
                   ('Batch type', 'f_batch_type'), ('Batch status', 'f_batch_status'), ('Batch ID', 'f_batch_id')],
    'download_centre': [('Zone', 'f_zone'), ('State', 'f_state'), ('District', 'f_district'),
                        ('Department', 'f_department'), ('Group', 'f_group'),
                        ('Participant type', 'f_participant_type'), ('Batch status', 'f_batch_status')],
}
ALL_UI_FILTERS = sorted({f for v in DASH_FILTERS.values() for _, f in v})

# Escape a value for use as a Looker filter expression, then URL-encode it.
LIQ_ESC = "| replace: '^', '^^' | replace: ',', '^,' | replace: '_', '^_' | replace: '%', '^%' | url_encode"

def pname(name):
    return name.replace(' ', '+')

def lit(v):
    return quote_plus(v)

def ui(field):
    """Liquid expression for the current value of a page_ui filter-only field (already a filter expression)."""
    return "{{ _filters['page_ui.%s'] | url_encode }}" % field

def url(dash, params):
    """params: list of (filter name, already-encoded value text)."""
    q = '&'.join(f"{pname(n)}={v}" for n, v in params)
    sep = '&' if q else ''
    return f"/dashboards/{MODEL}::{dash}?{q}{sep}theme=@{{ui_theme}}"

def self_url(dash, overrides):
    """Reload `dash` keeping every current filter value except the overridden ones (literal values)."""
    params = []
    for name, field in DASH_FILTERS[dash]:
        if name in overrides:
            params.append((name, lit(overrides[name])))
        else:
            params.append((name, ui(field)))
    return url(dash, params)

def chip(href, label, cond):
    """cond: Liquid condition that makes the chip active."""
    return (f"<a href='{href}' target='_self' style='{{% if {cond} %}}@{{chip_on}}{{% else %}}@{{chip_off}}{{% endif %}}'>"
            f"{label}</a>")
