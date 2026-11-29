"""Small DSL for LookML dashboards (newspaper layout)."""
import yaml
from common import MODEL, DASH_FILTERS

NAVY, AMBER, TEAL = '#0B3A75', '#F0961E', '#00897B'
SER_COLORS = {'smt': NAVY, 'slt': AMBER, 'one_day': TEAL}

HTML_FLAGS = dict(title_hidden=True, show_single_value_title=False, show_comparison=False,
                  custom_color_enabled=False, enable_conditional_formatting=False,
                  conditional_formatting_include_totals=False, conditional_formatting_include_nulls=False)
GRID = dict(show_view_names=False, show_row_numbers=False, transpose=False, truncate_text=True,
            hide_totals=False, hide_row_totals=False, size_to_fit=True, table_theme='white',
            limit_displayed_rows=False, enable_conditional_formatting=False,
            header_text_alignment='center', header_font_size='13', rows_font_size='12',
            header_font_color=NAVY, header_background_color='#E3F2FD',
            show_totals=True, show_row_totals=False)
XY = dict(x_axis_gridlines=False, y_axis_gridlines=True, show_view_names=False, show_y_axis_labels=True,
          show_y_axis_ticks=True, show_x_axis_label=False, show_x_axis_ticks=True, y_axis_scale_mode='linear',
          x_axis_reversed=False, y_axis_reversed=False, plot_size_by_field=False, trellis='', stacking='',
          limit_displayed_rows=False, legend_position='center', show_legend=True, label_density=25,
          x_axis_scale='auto', y_axis_combined=True, ordering='none', show_null_labels=False,
          show_totals_labels=False, show_silhouette=False, totals_color='#808080', font_size='12')
MAP = dict(map_plot_mode='points', heatmap_gridlines=False, heatmap_gridlines_empty=False, heatmap_opacity=0.85,
           show_region_field=True, draw_map_labels_above_data=True, map_tile_provider='light',
           map_position='fit_data', map_scale_indicator='off', map_pannable=True, map_zoomable=True,
           map_marker_type='circle', map_marker_icon_name='default', map_marker_radius_mode='proportional_value',
           map_marker_units='meters', map_marker_proportional_scale_type='linear',
           map_marker_color_mode='fixed', show_view_names=False, reverse_map_value_colors=False)


class Dashboard:
    def __init__(self, name, title, description):
        self.name, self.title, self.description = name, title, description
        self.filters, self.elements = [], []

    # ---------- filters
    def filter(self, name, explore, field, default='', multi=False, ui='dropdown_menu', listens=None):
        f = dict(name=name, title=name, type='field_filter', default_value=default,
                 allow_multiple_values=multi, required=False,
                 ui_config=dict(type=ui, display='inline', options=[]),
                 model=MODEL, explore=explore, listens_to_filters=listens or [], field=field)
        self.filters.append(f)

    # ---------- elements
    def _el(self, d, row, col, w, h):
        d.update(row=row, col=col, width=w, height=h)
        self.elements.append(d)

    def ui_listen(self):
        return {n: f'page_ui.{f}' for n, f in DASH_FILTERS[self.name]}

    def html(self, name, field, row, col, w, h, explore='page_ui', extra=None, listen=None, viewer=False):
        fields = [field] + (extra or [])
        if viewer:
            fields += ['viewer.role_label', 'viewer.accessible_states', 'viewer.is_national_flag']
        d = dict(name=name, title=name, model=MODEL, explore=explore, type='single_value', fields=fields)
        d.update(HTML_FLAGS)
        lis = self.ui_listen() if explore == 'page_ui' else (listen or {})
        if lis:
            d['listen'] = lis
        self._el(d, row, col, w, h)

    def grid(self, name, title, explore, fields, row, col, w, h, listen=None, sorts=None, total=False,
             filters=None, labels=None, column_order=None, dynamic_fields=None, limit=500, hidden=None):
        d = dict(name=name, title=title, model=MODEL, explore=explore, type='looker_grid', fields=fields)
        if filters: d['filters'] = filters
        if sorts: d['sorts'] = sorts
        d['limit'] = limit
        if total: d['total'] = True
        if dynamic_fields: d['dynamic_fields'] = dynamic_fields
        d.update(GRID)
        if not total: d['show_totals'] = False
        if labels: d['series_labels'] = labels
        if column_order: d['column_order'] = column_order
        if hidden: d['hidden_fields'] = hidden
        d['title_hidden'] = True
        if listen: d['listen'] = listen
        self._el(d, row, col, w, h)

    def xy(self, name, title, vtype, explore, fields, row, col, w, h, listen=None, sorts=None, pivots=None,
           colors=None, labels=None, limit=500, extra=None, filters=None):
        d = dict(name=name, title=title, model=MODEL, explore=explore, type=vtype, fields=fields)
        if pivots: d['pivots'] = pivots
        if filters: d['filters'] = filters
        if sorts: d['sorts'] = sorts
        d['limit'] = limit
        d.update(XY)
        if colors: d['series_colors'] = colors
        if labels: d['series_labels'] = labels
        if extra: d.update(extra)
        d['title_hidden'] = True
        if listen: d['listen'] = listen
        self._el(d, row, col, w, h)

    def region_map(self, name, title, explore, fields, row, col, w, h, listen, colors, quantize, clamp=None,
                   legend=True, sorts=None):
        d = dict(name=name, title=title, model=MODEL, explore=explore, type='looker_google_map', fields=fields)
        if sorts: d['sorts'] = sorts
        d['limit'] = 5000
        d.update(MAP)
        d.update(show_legend=legend, quantize_map_value_colors=quantize, map_value_colors=colors)
        if clamp:
            d.update(map_value_scale_clamp_min=clamp[0], map_value_scale_clamp_max=clamp[1])
        d['title_hidden'] = True
        d['listen'] = listen
        self._el(d, row, col, w, h)

    # ---------- output
    def check_layout(self):
        cells = {}
        for e in self.elements:
            assert e['col'] + e['width'] <= 24, (self.name, e['name'], 'exceeds 24 columns')
            for r in range(e['row'], e['row'] + e['height']):
                for c in range(e['col'], e['col'] + e['width']):
                    if (r, c) in cells:
                        raise AssertionError(f"{self.name}: {e['name']} overlaps {cells[(r, c)]} at row {r} col {c}")
                    cells[(r, c)] = e['name']
        names = [e['name'] for e in self.elements]
        assert len(names) == len(set(names)), f"duplicate element names in {self.name}"
        return max(r for r, _ in cells) + 1

    def dump(self, path):
        rows = self.check_layout()
        d = dict(dashboard=self.name, title=self.title, layout='newspaper', preferred_viewer='dashboards-next',
                 crossfilter_enabled=False, description=self.description, filters=self.filters,
                 elements=self.elements)
        txt = yaml.dump([d], sort_keys=False, default_flow_style=False, allow_unicode=True, width=10000)
        open(path, 'w').write('---\n' + txt)
        return rows, len(self.elements)
