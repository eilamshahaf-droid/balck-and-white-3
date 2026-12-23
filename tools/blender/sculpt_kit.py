"""Furniture modelled the way a prop artist does it: every part is a curved, high-detail mesh, the parts of one material are
fused into one continuous skin (joints melt together like glued wood or cast iron), cloth and cushions are simulated, the
hands' unevenness is pressed in, and only then is it cut down to a light game mesh that carries the detail in its pictures.
Front is -Y, metres, true size."""
import bpy, bmesh, math, random, sys, os
import numpy as np
from mathutils import Vector, Matrix, Euler, noise as mnoise
from mathutils.bvhtree import BVHTree
import craft_kit as K
from craft_kit import N, rgb

SOLID = []        # (object, material name, grain axis order, offset, tint)
SOFT = []         # finished high meshes that are not fused (cloth, cushions)
R = random.Random(1)


def reset(seed):
    bpy.ops.wm.read_factory_settings(use_empty=True); K._mats.clear(); SOLID.clear(); SOFT.clear(); R.seed(seed)


def _obj(bm, smooth=True):
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    me = bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = smooth
    o = bpy.data.objects.new('p', me); bpy.context.collection.objects.link(o); return o


def add(bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), grain='x'):
    """A part of the fused skin; grain says which way its wood runs."""
    o = _obj(bm); o.data.transform(Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()); g = 'xyz'.index(grain)
    SOLID.append((o, mat, (g, (g + 1) % 3, (g + 2) % 3), np.array([R.uniform(-20, 20) for _ in range(3)]), R.random())); return o


# ---------------------------------------------------------------- shapes
def rings(rs, cap=True):
    bm = bmesh.new(); vs = [[bm.verts.new(p) for p in r] for r in rs]; n = len(vs[0])
    for a, b in zip(vs, vs[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    if cap:
        for r, f in ((vs[0], -1), (vs[-1], 1)): bm.faces.new(r[::f])
        bmesh.ops.triangulate(bm, faces=[f for f in bm.faces if len(f.verts) > 4])
    return bm


def smoothline(pts, per=8):
    """A smooth line through points of any size (Catmull-Rom)."""
    P = [np.array(p, float) for p in pts]; P = [2 * P[0] - P[1]] + P + [2 * P[-1] - P[-2]]; out = []
    for i in range(1, len(P) - 2):
        for k in range(per):
            t = k / per; a, b, c, d = P[i - 1:i + 3]; out.append(.5 * (2 * b + (c - a) * t + (2 * a - 5 * b + 4 * c - d) * t * t + (3 * b - a - 3 * c + d) * t ** 3))
    return out + [P[-2]]


def sweep(pts, n=16, per=8, flat=1.0, close=True):
    """A bar along points (x, y, z, radius), its ends rounded; flat squeezes it along y."""
    L = smoothline(pts, per); rs = []; up = None
    for i, p in enumerate(L):
        d = Vector((L[min(i + 1, len(L) - 1)] - L[max(i - 1, 0)])[:3]).normalized()
        if up is None: up = d.orthogonal().normalized()
        up = (up - d * up.dot(d)).normalized(); s = d.cross(up); c = Vector(p[:3]); r = max(float(p[3]), .0005); ring = []
        for k in range(n):
            a = 2 * math.pi * k / n; v = (up * math.cos(a) + s * math.sin(a)) * r; v.y *= flat; ring.append(c + v)
        rs.append(ring)
    if close:      # rounded ends
        for q, i in ((0, 1), (-1, -2)):
            c = sum(rs[q], Vector()) / n; d = (c - sum(rs[i], Vector()) / n).normalized(); r = float(L[q][3]); e = [[c + (v - c) * .72 + d * r * .5 for v in rs[q]], [c + (v - c) * .25 + d * r * .8 for v in rs[q]]]
            rs = e[::-1] + rs if q == 0 else rs + e
    return rings(rs)


def turned(prof, n=40, per=5, smooth=True):
    """Turned on a lathe: (radius, height) from the bottom; repeat a point for a crisp step."""
    L = smoothline(prof, per) if smooth else prof
    return rings([[(max(r, .0004) * math.cos(2 * math.pi * i / n), max(r, .0004) * math.sin(2 * math.pi * i / n), z) for i in range(n)] for r, z in L])


def squared(prof, n=40, power=5.0, per=5):
    """Like turned but squarish: (half width, half depth, height, shift x, shift y)."""
    rs = []
    for w, d, z, sx, sy in smoothline(prof, per):
        ring = []
        for i in range(n):
            a = 2 * math.pi * i / n; c, s = math.cos(a), math.sin(a); k = (abs(c) ** power + abs(s) ** power) ** (-1 / power); ring.append((sx + w * c * k, sy + d * s * k, z))
        rs.append(ring)
    return rings(rs)


def plate(outline, levels, swell=None):
    """A slab whose rim is a moulding: outline is a closed list of (x, y), levels are (how far in, height)."""
    P = np.array(outline, float); d = np.roll(P, -1, 0) - np.roll(P, 1, 0); nrm = np.stack([d[:, 1], -d[:, 0]], 1); nrm /= np.linalg.norm(nrm, axis=1)[:, None]
    if np.sum(P[:, 0] * np.roll(P[:, 1], -1) - np.roll(P[:, 0], -1) * P[:, 1]) < 0: nrm = -nrm
    return rings([[(*(p - m * q), z) for p, m in zip(P, nrm)] for q, z in levels])


def rounded(w, d, r=.03, front=None, seg=6, step=.02):
    """Outline of a rounded board; front(x) pushes the front edge forward (minus y)."""
    pts = []
    for cx, cy, a0 in ((w / 2 - r, d / 2 - r, 0), (-w / 2 + r, d / 2 - r, 90), (-w / 2 + r, -d / 2 + r, 180), (w / 2 - r, -d / 2 + r, 270)):
        for k in range(seg + 1): a = math.radians(a0 + 90 * k / seg); pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    out = []
    for i, p in enumerate(pts):
        q = pts[(i + 1) % len(pts)]; m = max(1, int(math.dist(p, q) / step))
        for k in range(m): t = k / m; out.append((p[0] + (q[0] - p[0]) * t, p[1] + (q[1] - p[1]) * t))
    if front: out = [(x, y - front(x) * max(0, min(1, (-y + d / 2) / d)) ** 6) for x, y in out]
    return out


def spiral(c, r0, r1, turns, start, w0, w1, plane='xz', y=0.0, flip=1, n=22):
    """Points of a scroll that curls inwards, thinning as it goes."""
    out = []
    for k in range(n + 1):
        t = k / n; a = start + flip * turns * 2 * math.pi * t; r = r0 + (r1 - r0) * t ** .8; w = w0 + (w1 - w0) * t; u, v = c[0] + r * math.cos(a), c[1] + r * math.sin(a); out.append((u, y, v, w) if plane == 'xz' else (y, u, v, w))
    out[-1] = (*out[-1][:3], w1 * 1.9); return out


# ---------------------------------------------------------------- cloth
def grid(nx, ny, f):
    bm = bmesh.new(); g = [[bm.verts.new(f(i / nx, j / ny)) for j in range(ny + 1)] for i in range(nx + 1)]
    for i in range(nx):
        for j in range(ny): bm.faces.new((g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]))
    return bm


def pillow(w, d, thick, loc, rot=(0, 0, 0), seams=.10):
    """Two sheets sewn together and blown up, so the wrinkles at the seam are real ones."""
    nx, ny = int(w / .022), int(d / .022); bm = bmesh.new(); up, dn = [], []
    for s, g in ((1, up), (-1, dn)):
        for i in range(nx + 1):
            g.append([bm.verts.new(((i / nx - .5) * w * 1.12, (j / ny - .5) * d * 1.12, s * .004)) if s > 0 or 0 < i < nx and 0 < j < ny else up[i][j] for j in range(ny + 1)])
        for i in range(nx):
            for j in range(ny): q = (g[i][j], g[i + 1][j], g[i + 1][j + 1], g[i][j + 1]); bm.faces.new(q if s > 0 else q[::-1])
    o = _obj(bm); gr = bpy.context.scene.gravity[:]; bpy.context.scene.gravity = (0, 0, 0); settle(o, 40, None, bend=.15, mass=.2, pressure=9.0, self_hit=False); bpy.context.scene.gravity = gr
    co = np.empty(len(o.data.vertices) * 3); o.data.vertices.foreach_get('co', co); co = co.reshape(-1, 3); co -= (co.max(0) + co.min(0)) / 2; e = co.max(0) - co.min(0); co *= (w / e[0], d / e[1], thick / e[2]); o.data.vertices.foreach_set('co', co.ravel())
    o.data.transform(Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()); o.data.update(); return o


def tufted(w, h, thick, tufts=None, groove=.55, power=3.2, crown=.35, corner=5):
    """A sprung cushion lying in x and z, its face toward -y. tufts: (across, up) diamonds drawn in by buttons."""
    nx, nz = int(w / .006), int(h / .006); bm = bmesh.new()
    def edge(u, v): return max(0.0, 1 - (abs(u) ** (power * 2.2) + abs(v) ** (power * 2.2))) ** (1 / 2.2)
    def face(u, v):
        e = edge(u, v); y = thick * e * (1 + crown * (1 - u * u) * (1 - v * v))
        if tufts:
            a, b = (u + 1) / 2 * tufts[0], (v + 1) / 2 * tufts[1]; p, q = a + b, a - b; dp, dq = abs(p - round(p)), abs(q - round(q)); m = min(1, max(0, (1 - max(abs(u), abs(v))) / .16))
            y -= thick * groove * m * (math.exp(-min(dp, dq) / .085) * .55 + math.exp(-math.hypot(dp, dq) / .13) * .75)
        return y
    f = [[bm.verts.new(((u := 2 * i / nx - 1) * w / 2, -face(u, v := 2 * j / nz - 1), v * h / 2)) for j in range(nz + 1)] for i in range(nx + 1)]
    b = [[f[i][j] if i in (0, nx) or j in (0, nz) else bm.verts.new((f[i][j].co.x, thick * .25 * edge(2 * i / nx - 1, 2 * j / nz - 1), f[i][j].co.z)) for j in range(nz + 1)] for i in range(nx + 1)]
    for i in range(nx):
        for j in range(nz): bm.faces.new((f[i][j], f[i + 1][j], f[i + 1][j + 1], f[i][j + 1])); bm.faces.new((b[i][j], b[i][j + 1], b[i + 1][j + 1], b[i + 1][j]))
    # the corners of a cushion are round
    for v in bm.verts:
        x, z = v.co.x / (w / 2), v.co.z / (h / 2); k = max(abs(x), abs(z)); l = (abs(x) ** corner + abs(z) ** corner) ** (1 / corner)
        if l > 0: v.co.x *= k / l; v.co.z *= k / l
    spots = [((2 * a / tufts[0] - 1) * w / 2, (2 * c / tufts[1] - 1) * h / 2) for i in range(-9, 20) for j in range(-9, 20) for a, c in [((i + j) / 2, (i - j) / 2)] if .3 < a < tufts[0] - .3 and .3 < c < tufts[1] - .3] if tufts else []
    return bm, spots


def solid_copy(names=None):
    """Everything fused so far as one still body for cloth to lie on."""
    bm = bmesh.new()
    for o, *_ in SOLID: bm.from_mesh(o.data)
    for o in SOFT: bm.from_mesh(o.data)
    me = bpy.data.meshes.new('still'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('still', me); bpy.context.collection.objects.link(o); return o


def settle(o, frames=45, still=None, thickness=.012, bend=.6, mass=.25, pressure=0.0, shrink=0.0, self_hit=True, pins=None, friction=12, dist=.006, scale=None):
    """Lets cloth fall and come to rest; pressure blows a closed one up like a cushion."""
    sc = bpy.context.scene; sc.frame_start = 1; sc.frame_end = frames
    if still:
        c = still.modifiers.new('c', 'COLLISION'); still.collision.thickness_outer = dist; still.collision.cloth_friction = friction
    m = o.modifiers.new('cloth', 'CLOTH'); s = m.settings; s.quality = 8; s.mass = mass; s.tension_stiffness = 18; s.compression_stiffness = 14; s.shear_stiffness = 8; s.bending_stiffness = bend; s.shrink_min = shrink; s.air_damping = 3
    if pressure: s.use_pressure = True; s.uniform_pressure_force = pressure
    if pins:
        g = o.vertex_groups.new(name='pin'); g.add(pins, 1.0, 'REPLACE'); s.vertex_group_mass = 'pin'
    m.collision_settings.collision_quality = 4; m.collision_settings.distance_min = dist; m.collision_settings.use_self_collision = self_hit; m.collision_settings.self_distance_min = .004
    m.point_cache.frame_end = frames
    for f in range(1, frames + 1): sc.frame_set(f)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me; o.vertex_groups.clear()
    if still: still.modifiers.clear(); bpy.data.objects.remove(still)
    sc.frame_set(1); return o


def soft(o, mat, grain=(0, 1, 2), thick=0.0, sub=1, keep=False):
    """Finish a cloth or cushion: a thickness, a rounder surface, its material."""
    if thick: m = o.modifiers.new('t', 'SOLIDIFY'); m.thickness = thick; m.offset = 1; m.use_rim = True
    if sub: m = o.modifiers.new('s', 'SUBSURF'); m.levels = m.render_levels = sub
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me; me.materials.clear(); me.materials.append(mat)
    co = np.empty(len(me.vertices) * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); _coords(me, co[:, list(grain)] + (0 if keep else R.uniform(-9, 9)), np.full(len(co), R.random()))
    for p in me.polygons: p.use_smooth = True
    SOFT.append(o); return o


def _coords(me, w, t):
    a = me.attributes.new('wpos', 'FLOAT_VECTOR', 'POINT'); a.data.foreach_set('vector', w.astype('f').ravel()); a = me.attributes.new('tint', 'FLOAT', 'POINT'); a.data.foreach_set('value', t.astype('f'))


# ---------------------------------------------------------------- one skin
def fuse(mats, voxel=.004, relax=3, uneven=.0016, reach=9.0, dents={}):
    """All parts of a material become one skin. relax melts the joints, uneven is the hand that cut it."""
    out = []
    for name in dict.fromkeys(m for _, m, *_ in SOLID):
        parts = [p for p in SOLID if p[1] == name]; bm = bmesh.new(); owner = []
        for i, (o, *_r) in enumerate(parts): bm.from_mesh(o.data); owner += [i] * len(o.data.polygons)
        bm.faces.ensure_lookup_table(); tree = BVHTree.FromBMesh(bm); me = bpy.data.meshes.new('skin'); bm.to_mesh(me); bm.free(); o = bpy.data.objects.new('skin', me); bpy.context.collection.objects.link(o)
        v = voxel.get(name, .004) if isinstance(voxel, dict) else voxel; q = o.modifiers.new('r', 'REMESH'); q.mode = 'VOXEL'; q.voxel_size = v; q.use_smooth_shade = True
        s = o.modifiers.new('s', 'CORRECTIVE_SMOOTH' if False else 'SMOOTH'); s.factor = .5; s.iterations = relax.get(name, 3) if isinstance(relax, dict) else relax
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me
        n = len(me.vertices); co = np.empty(n * 3); me.vertices.foreach_get('co', co); co = co.reshape(-1, 3); nr = np.empty(n * 3); me.vertices.foreach_get('normal', nr); nr = nr.reshape(-1, 3)
        w = np.empty((n, 3)); t = np.empty(n); amp = uneven.get(name, .0016) if isinstance(uneven, dict) else uneven; push = np.empty(n)
        for i in range(n):
            hit = tree.find_nearest(Vector(co[i])); k = owner[hit[2]] if hit[2] is not None else 0; _, _, order, off, tint = parts[k]; c = co[i] + off; w[i] = c[order[0]], c[order[1]], c[order[2]]; t[i] = tint
            p = Vector(co[i] * reach); push[i] = mnoise.noise(p) + .5 * mnoise.noise(p * 2.7)
        for _ in range(dents.get(name, 0)):      # knocks of a long life, on the outside where things hit it
            i = R.randrange(n); r = R.uniform(.010, .026); d = np.linalg.norm((co - co[i]) * (1, 1, 1.4), axis=1); push -= np.where(nr @ nr[i] > .3, R.uniform(.0018, .0038) / max(amp, 1e-5) * np.exp(-(d / r) ** 2 * 2), 0)
        me.vertices.foreach_set('co', (co + nr * (push * amp)[:, None]).ravel()); _coords(me, w, t); me.materials.clear(); me.materials.append(mats[name])
        for p in me.polygons: p.use_smooth = True
        me.update(); out.append(o); print('SKIN', name, n, flush=True)
    for o, *_ in SOLID: bpy.data.objects.remove(o)
    SOLID.clear(); return out


def finish(name, out, highs, tris=7000, res=1024, share=None, cage=.012, back=.5):
    """The light mesh, its unwrap, and the pictures baked from the heavy one."""
    lows = []; total = sum(len(h.data.vertices) for h in highs)
    for h in highs:
        o = h.copy(); o.data = h.data.copy(); bpy.context.collection.objects.link(o); area = sum(p.area for p in o.data.polygons); lows.append((o, area))
    asum = sum(a ** .7 for _, a in lows)
    for i, (o, a) in enumerate(lows):
        want = tris * (share[i] if share else a ** .7 / asum); have = sum(len(p.vertices) - 2 for p in o.data.polygons); d = o.modifiers.new('d', 'DECIMATE'); d.ratio = min(1, want / have); d.use_collapse_triangulate = True
        me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); o.modifiers.clear(); o.data = me
    bpy.ops.object.select_all(action='DESELECT')
    for o, _ in lows: o.select_set(True)
    low = lows[0][0]; bpy.context.view_layer.objects.active = low
    if len(lows) > 1: bpy.ops.object.join()
    low.name = name; me = low.data
    for a in ('wpos', 'tint'):
        if a in me.attributes: me.attributes.remove(me.attributes[a])
    # nobody sees underneath, nor what lies buried
    bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.delete(bm, geom=[f for f in bm.faces if f.normal.z < -.9 and f.calc_center_median().z < .012], context='FACES'); hid = BVHTree.FromBMesh(bm); dirs = []
    for i in range(40):
        z = 1 - (i + .5) / 20; a = i * 2.39996; r = math.sqrt(max(0, 1 - z * z)); dirs.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    gone = []
    for f in bm.faces:
        c = f.calc_center_median(); vs = [v.co for v in f.verts]; pts = [c] + [v.lerp(c, .15) for v in vs] + [vs[k - 1].lerp(v, .5).lerp(c, q) for k, v in enumerate(vs) for q in (.1, .5)]
        if not any(d.dot(f.normal) > .05 and p.z + d.z > -.2 and hid.ray_cast(p + f.normal * .001, d)[0] is None for p in pts for d in dirs): gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context='FACES'); bm.to_mesh(me); bm.free()
    for p in me.polygons: p.use_smooth = True
    bpy.ops.object.select_all(action='DESELECT'); low.select_set(True); bpy.context.view_layer.objects.active = low
    while me.uv_layers: me.uv_layers.remove(me.uv_layers[0])
    me.uv_layers.new(name='UVMap'); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=.002, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    bm = bmesh.new(); bm.from_mesh(me); L = bm.loops.layers.uv.active
    for f in bm.faces:
        if f.normal.y > .8 or f.normal.z < -.7:
            for l in f.loops: l[L].uv *= back
    bm.to_mesh(me); bm.free(); bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=.003, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 16; sc.cycles.use_denoising = False; sc.view_settings.view_transform = 'Standard'
    if not sc.world: sc.world = bpy.data.worlds.new('w')
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; me.materials.clear(); me.materials.append(m); ims = {}
    for p in me.polygons: p.material_index = 0
    for kind in ('col', 'nrm'):
        im = bpy.data.images.new(name + '_' + kind, res, res); im.colorspace_settings.name = 'sRGB' if kind == 'col' else 'Non-Color'; ims[kind] = im; i = t.nodes.new('ShaderNodeTexImage'); i.image = im; i.name = kind
        for h in highs:
            for hm in h.data.materials: ht = hm.node_tree; ht.links.new(ht.nodes['EM' if kind == 'col' else 'PR'].outputs[0], ht.nodes['OUT'].inputs[0])
        t.nodes.active = i; bpy.ops.object.select_all(action='DESELECT')
        for h in highs: h.select_set(True)
        low.select_set(True); bpy.context.view_layer.objects.active = low; bpy.ops.object.bake(type='EMIT' if kind == 'col' else 'NORMAL', use_selected_to_active=True, cage_extrusion=cage, max_ray_distance=cage * 2.5, margin=8)
        print('BAKED', kind, flush=True)
    t.links.new(t.nodes['col'].outputs[0], b.inputs['Base Color']); nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(t.nodes['nrm'].outputs[0], nm.inputs[1]); t.links.new(nm.outputs[0], b.inputs['Normal']); b.inputs['Roughness'].default_value = .75; b.inputs['Metallic'].default_value = 0
    for i in ims.values(): i.pack()
    bpy.ops.object.select_all(action='DESELECT'); low.select_set(True); bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_image_format='WEBP', export_image_quality=92)
    print('BUILT', name, sum(len(p.vertices) - 2 for p in me.polygons), 'tris', [round(x, 2) for x in low.dimensions], flush=True); return low


# ---------------------------------------------------------------- materials with a past
def _aged(m, n, col, height, wearcol, dirt, wear, bump=.35, patch=None, broad=.02):
    """Dirt gathers in the hollows, hands and feet rub the rims, a cloudy unevenness everywhere."""
    hollow = n.ao(.05, .30, .92); col = n.mix(n.math('SUBTRACT', 1.0, hollow), col, n.mix(.80, col, rgb(dirt)))
    deep = n.ao(.30, .15, .85); col = n.mix(n.math('MULTIPLY', n.math('SUBTRACT', 1.0, deep), .50), col, (.02, .012, .008, 1))
    cloud = n.noise((2.2, 3.2, 3.2), 1, 5, .62); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', cloud, .75, .62)); col = hs.outputs[0]
    rub = n.math('MULTIPLY', n.edge(broad), n.ramp(n.noise((9, 26, 26), 1, 5, .7), .62 - .30 * wear, .74 - .26 * wear)); col = n.mix(n.math('MULTIPLY', rub, .85), col, wearcol)
    g = n.new('ShaderNodeSeparateXYZ'); n.put(g.inputs[0], n.new('ShaderNodeNewGeometry').outputs['Normal']); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', g.outputs[2], .07, .97)); col = hs.outputs[0]
    em = n.new('ShaderNodeEmission', name='EM'); n.put(em.inputs[0], col); bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = bump; bp.inputs['Distance'].default_value = .004; n.put(bp.inputs['Height'], n.math('SUBTRACT', height, n.math('MULTIPLY', rub, .4)))
    pr = n.new('ShaderNodeBsdfPrincipled', name='PR'); n.put(pr.inputs['Base Color'], col); n.put(pr.inputs['Normal'], bp.outputs[0]); n.new('ShaderNodeOutputMaterial', name='OUT'); return m


def old_wood(name, dark='#33211a', light='#7a5237', rubbed='#b08255', wear=.6):
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); g, pore = K._grain(n, 1.3); col = n.mix(g, rgb(dark), rgb(light)); col = n.mix(n.math('MULTIPLY', pore, .55), col, (.012, .007, .004, 1)); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', n.tint(), .30, .85))
    crack = n.ramp(n.noise((1.1, 60, 60), 1, 3, .6), .66, .70); col = n.mix(n.math('MULTIPLY', crack, .7), hs.outputs[0], (.01, .006, .004, 1))
    return _aged(m, n, col, n.math('SUBTRACT', n.math('MULTIPLY', g, .7), n.math('ADD', n.math('MULTIPLY', pore, .6), n.math('MULTIPLY', crack, .9))), rgb(rubbed), '#140c08', wear, .5)


def old_paint(name, colour, under='#4a3020', wear=.7, chips=.6, dirt='#2a1c12', metal=False, hands=None, rust=0.0):
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); br = n.noise((3, 60, 60) if not metal else (22, 22, 22), 1, 4, .6); c = rgb(colour); hs = n.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value = c; n.put(hs.inputs['Value'], n.math('ADD', n.math('MULTIPLY', br, .30), .82)); col = hs.outputs[0]
    stain = n.ramp(n.noise((3, 8, 8), 1, 6, .7), .46, .78); col = n.mix(n.math('MULTIPLY', stain, .42), col, n.mix(.55, c, (.13, .08, .045, 1)))
    if metal: u = n.mix(n.noise((30, 30, 30), 1, 4), rgb(under), rgb('#6a3f26'))
    else: g, pore = K._grain(n); u = n.mix(g, n.mix(.5, rgb(under), (.02, .012, .008, 1)), rgb(under))
    e = n.math('MULTIPLY', n.ramp(n.edge(.030), .10, .45), n.ramp(n.noise((8, 24, 24), 1, 5, .7), .62 - .26 * wear, .68 - .24 * wear)); ch = n.math('MULTIPLY', n.ramp(n.noise((5, 15, 15), 1.6, 6, .75), .665, .685), chips); k = n.math('MAXIMUM', e, ch)
    g = n.new('ShaderNodeNewGeometry'); ps = n.new('ShaderNodeSeparateXYZ'); n.put(ps.inputs[0], g.outputs['Position']); ns = n.new('ShaderNodeSeparateXYZ'); n.put(ns.inputs[0], g.outputs['Normal'])
    if hands: k = n.math('MAXIMUM', k, n.math('MULTIPLY', n.math('MULTIPLY', n.ramp(ps.outputs[2], hands, hands + .06), n.ramp(ns.outputs[2], .35, .75)), n.ramp(n.noise((9, 9, 9), 1, 5, .7), .40, .52)))      # rubbed bare where hands go
    halo = n.ramp(k, .02, .5); col = n.mix(n.math('MULTIPLY', halo, .8), col, rgb('#5f3218') if metal else n.mix(.5, c, rgb(under))); col = n.mix(k, col, u)
    if rust: low = n.math('MULTIPLY', n.ramp(ps.outputs[2], rust, 0.0), n.ramp(n.noise((12, 12, 12), 1, 6, .75), .38, .60)); col = n.mix(n.math('MULTIPLY', low, .9), col, n.mix(n.noise((40, 40, 40), 1, 4), rgb('#3f2416'), rgb('#7a4122')))
    return _aged(m, n, col, n.math('SUBTRACT', n.math('MULTIPLY', br, .5), n.math('MULTIPLY', k, 1.1)), n.mix(.5, c, u), dirt, 0.0, .45)


def leather(name, colour, rubbed, wear=.6):
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); v = n.new('ShaderNodeTexVoronoi', feature='DISTANCE_TO_EDGE'); n.put(v.inputs['Vector'], n.pos((1, 1, 1))); v.inputs['Scale'].default_value = 95; cr = n.ramp(v.outputs[0], .0, .16); big = n.ramp(n.noise((14, 14, 14), 1, 6, .75, 1.2), .60, .66); hs = n.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value = rgb(colour); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', cr, .25, .78)); col = n.mix(n.math('MULTIPLY', big, .35), hs.outputs[0], n.mix(.6, rgb(colour), (.03, .015, .01, 1)))
    fold = n.math('SUBTRACT', 1.0, n.ao(.035, .45, .95)); col = n.mix(n.math('MULTIPLY', fold, .85), col, rgb('#120605')); ridge = n.math('MULTIPLY', n.ao(.09, .72, 1.0), n.ramp(n.noise((6, 6, 6), 1, 5, .65), .44, .66)); col = n.mix(n.math('MULTIPLY', ridge, .42 * wear), col, rgb(rubbed))
    return _aged(m, n, col, n.math('SUBTRACT', n.math('MULTIPLY', cr, .35), n.math('MULTIPLY', big, .4)), rgb(rubbed), '#120605', wear * .5, .3, broad=.05)


def cloth(name, colour, dirt='#4a3d30', weave=90, second=None, soft=.03):
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); a = n.noise((1, 1, 1), weave, 4, .7); hs = n.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value = rgb(colour); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', a, .30, .84)); col = hs.outputs[0]
    if second:      # woven stripes: (colour, per metre, from, to)
        s = n.new('ShaderNodeSeparateXYZ'); n.put(s.inputs[0], n.pos((1, 1, 1)))
        for c2, per, lo, hi in second: k = n.math('FRACT', n.math('MULTIPLY', s.outputs[0], per)); band = n.math('MULTIPLY', n.ramp(k, lo, lo + soft), n.ramp(k, hi + soft, hi)); col = n.mix(band, col, n.mix(a, n.mix(.3, rgb(c2), (.02, .02, .02, 1)), rgb(c2)))
    return _aged(m, n, col, a, n.mix(.4, rgb(colour), (1, .95, .85, 1)), dirt, .1, .30)


def metal(name, colour='#4a433c', rubbed='#a39a8a', wear=.7):
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); a = n.noise((1, 1, 1), 24, 5, .65); hs = n.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value = rgb(colour); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', a, .5, .74)); return _aged(m, n, hs.outputs[0], n.math('MULTIPLY', a, .5), rgb(rubbed), '#120e0b', wear, .25)
