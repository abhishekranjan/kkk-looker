"""maps/india_states_districts.topojson: districts (each with its own arcs, shrunk slightly, so no shared
district borders exist to be drawn), then States (shared arcs: white State borders), then scale anchors."""
import json, sys
from shapely.geometry import Polygon, MultiPolygon
ROOT = sys.argv[1]
GAP = float(sys.argv[2]) if len(sys.argv) > 2 else 0.018      # degrees shrunk on each side of a district
S = json.load(open(f'{ROOT}/maps/india_states.topojson')); D = json.load(open(f'{ROOT}/maps/india_districts.topojson'))

def decode(t):
    sx, sy = t['transform']['scale']; tx, ty = t['transform']['translate']; out = []
    for arc in t['arcs']:
        x = y = 0; pts = []
        for dx, dy in arc:
            x += dx; y += dy; pts.append((x * sx + tx, y * sy + ty))
        out.append(pts)
    return out
da, sa = decode(D), decode(S)

def ring(arcs, idx):
    pts = []
    for i in idx:
        a = arcs[i] if i >= 0 else arcs[~i][::-1]
        pts.extend(a if not pts else a[1:])
    return pts

def shape_of(arcs, g):
    polys = [g['arcs']] if g['type'] == 'Polygon' else g['arcs']
    return MultiPolygon([Polygon(ring(arcs, p[0]), [ring(arcs, h) for h in p[1:]]) for p in polys]).buffer(0)

sx, sy = D['transform']['scale']; tx, ty = D['transform']['translate']
out_arcs = []

def add_arc(pts):
    q = [(round((x - tx) / sx), round((y - ty) / sy)) for x, y in pts]
    enc = []; px = py = 0
    for x, y in q:
        enc.append([x - px, y - py]); px, py = x, y
    out_arcs.append(enc)
    return len(out_arcs) - 1

geoms, shrunk_away = [], 0
for g in D['objects']['districts']['geometries']:
    shp = shape_of(da, g)
    small = shp.buffer(-GAP, join_style='mitre')
    if small.is_empty or small.area < shp.area * 0.25:          # tiny districts: keep as they are
        small = shp; shrunk_away += 1
    small = small.simplify(0.002, preserve_topology=True)
    polys = [small] if small.geom_type == 'Polygon' else list(small.geoms)
    # MultiPolygon arcs: [polygon, ...]; polygon = [ring, ...]; ring = [arc index] (one arc per ring)
    arcs = [[[add_arc(list(p.exterior.coords))]] + [[add_arc(list(h.coords))] for h in p.interiors] for p in polys]
    geoms.append(dict(type='MultiPolygon', arcs=arcs,
                      properties=dict(map_key=g['properties']['map_key'], level='district', state=g['properties']['state'])))
# States and anchors: keep their shared topology (arcs re-indexed after the district arcs)
off = len(out_arcs)
for a in sa:
    add_arc(a)
def shift(a):
    if isinstance(a, int):
        return a + off if a >= 0 else ~((~a) + off)
    return [shift(x) for x in a]
for g in S['objects']['states']['geometries']:
    st = g['properties']['st_nm']
    geoms.append(dict(type=g['type'], arcs=shift(g['arcs']),
                      properties=dict(map_key=st, level='anchor' if st.startswith('__') else 'state')))
topo = dict(type='Topology', transform=D['transform'], arcs=out_arcs,
            objects=dict(regions=dict(type='GeometryCollection', geometries=geoms)))
json.dump(topo, open(f'{ROOT}/maps/india_states_districts.topojson', 'w'), separators=(',', ':'))
import os
print(len(geoms), 'features;', os.path.getsize(f'{ROOT}/maps/india_states_districts.topojson') // 1024, 'KB;',
      shrunk_away, 'tiny districts not shrunk')
# check: no arc is used by two different features among districts
use = {}
def walk(a, k):
    if isinstance(a, int):
        use.setdefault(a if a >= 0 else ~a, set()).add(k)
    else:
        for x in a: walk(x, k)
for g in geoms:
    if g['properties']['level'] == 'district':
        walk(g['arcs'], g['properties']['map_key'])
print('district arcs shared between districts:', sum(1 for v in use.values() if len(v) > 1))
