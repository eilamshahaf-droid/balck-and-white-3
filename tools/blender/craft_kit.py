"""Hand-built furniture in the look of Eilam's set: simple solid parts with cut edges, and real-looking materials (wood
grain, brushed paint, paper, leather, cork) made in Blender and baked into one colour and one normal picture.
Each piece is a function in craft_pieces.py. Front is -Y, units are metres, true size."""
import bpy, bmesh, math, random
from mathutils import Vector, Matrix, Euler
from mathutils.bvhtree import BVHTree

R = random.Random(1)
PARTS = []


def reset(seed):
    bpy.ops.wm.read_factory_settings(use_empty=True)
    R.seed(seed); PARTS.clear(); _mats.clear()


def part(bm, mat, loc=(0, 0, 0), rot=(0, 0, 0), grain=None, bevel=0.008, seg=1, angle=30, smooth=True):
    """Finishes one solid part: cut edges, its place, and where its grain runs (the longest side unless told)."""
    if bevel:
        es = [e for e in bm.edges if len(e.link_faces) == 2 and e.calc_face_angle(0) > math.radians(angle)]
        bmesh.ops.bevel(bm, geom=es, offset=bevel, segments=seg, profile=0.6, affect='EDGES', clamp_overlap=True)
    big = [f for f in bm.faces if len(f.verts) > 6]      # an outline with hollows in it must be cut up here, not by the exporter
    if big: bmesh.ops.triangulate(bm, faces=big, quad_method='BEAUTY', ngon_method='EAR_CLIP')
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    if bm.calc_volume(signed=True) < 0: bmesh.ops.reverse_faces(bm, faces=bm.faces)
    co = [v.co for v in bm.verts]
    dim = [max(c[i] for c in co) - min(c[i] for c in co) for i in range(3)]
    g = 'xyz'.index(grain) if grain else dim.index(max(dim))
    order = [g, (g + 1) % 3, (g + 2) % 3]
    off = Vector((R.uniform(-20, 20), R.uniform(-20, 20), R.uniform(-20, 20))); tint = R.uniform(0, 1)
    wp = bm.verts.layers.float_vector.new('wpos'); tl = bm.verts.layers.float.new('tint')
    for v in bm.verts:
        v[wp] = Vector((v.co[order[0]], v.co[order[1]], v.co[order[2]])) + off; v[tl] = tint
    me = bpy.data.meshes.new('p'); bm.to_mesh(me); bm.free()
    me.transform(Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4())
    me.materials.append(mat)
    for p in me.polygons: p.use_smooth = smooth
    o = bpy.data.objects.new('p', me); bpy.context.collection.objects.link(o); PARTS.append(o)
    return o


def box(size, loc, mat, rot=(0, 0, 0), bevel=0.008, seg=1, grain=None, taper=None):
    """loc is the middle of the bottom. taper: how much of the bottom's size the top keeps."""
    bm = bmesh.new(); bmesh.ops.create_cube(bm, size=1)
    for v in bm.verts:
        k = taper if taper and v.co.z > 0 else 1
        v.co = Vector((v.co.x * size[0] * k, v.co.y * size[1] * k, (v.co.z + 0.5) * size[2]))
    return part(bm, mat, loc, rot, grain, bevel, seg)


def lathe(profile, loc, mat, rot=(0, 0, 0), n=16, bevel=0, grain=None):
    """profile: (radius, height) from the bottom up; closed at both ends."""
    bm = bmesh.new(); rings = []
    for r, z in profile:
        rings.append([bm.verts.new((r * math.cos(a), r * math.sin(a), z)) for a in [2 * math.pi * i / n for i in range(n)]])
    for a, b in zip(rings, rings[1:]):
        for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return part(bm, mat, loc, rot, grain, bevel)


def prism(points, depth, loc, mat, rot=(0, 0, 0), bevel=0.008, seg=1, grain=None):
    """An outline in x and z, pushed back along y; loc is where its own zero stands, front face at y = 0."""
    bm = bmesh.new()
    f = [bm.verts.new((x, 0, z)) for x, z in points]; b = [bm.verts.new((x, depth, z)) for x, z in points]
    bm.faces.new(f); bm.faces.new(b[::-1])
    for i in range(len(f)): bm.faces.new((f[i], b[i], b[(i + 1) % len(f)], f[(i + 1) % len(f)]))
    return part(bm, mat, loc, rot, grain, bevel, seg)


def tube(path, r, mat, n=8, grain=None):
    """A round bar or string along a list of points."""
    bm = bmesh.new(); P = [Vector(p) for p in path]; rings = []; up = None
    for i, p in enumerate(P):
        d = ((P[min(i + 1, len(P) - 1)] - P[max(i - 1, 0)])).normalized()
        if up is None: up = d.orthogonal()
        up = (up - d * up.dot(d)).normalized(); s = d.cross(up)
        rings.append([bm.verts.new(p + (up * math.cos(a) + s * math.sin(a)) * r) for a in [2 * math.pi * k / n for k in range(n)]])
    for a, b in zip(rings, rings[1:]):
        for k in range(n): bm.faces.new((a[k], a[(k + 1) % n], b[(k + 1) % n], b[k]))
    bm.faces.new(rings[0][::-1]); bm.faces.new(rings[-1])
    return part(bm, mat, grain=grain, bevel=0)


# ---------------------------------------------------------------- materials
_mats = {}


class N:
    """Small helper to write shader nodes as expressions."""
    def __init__(s, m): s.t = m.node_tree; s.t.nodes.clear()
    def new(s, kind, **kw):
        n = s.t.nodes.new(kind)
        for k, v in kw.items(): setattr(n, k, v)
        return n
    def put(s, sock, v):
        if hasattr(v, 'links'): s.t.links.new(v, sock)
        else: sock.default_value = v
    def math(s, op, a, b=0.0, c=None, clamp=False):
        n = s.new('ShaderNodeMath', operation=op, use_clamp=clamp); s.put(n.inputs[0], a); s.put(n.inputs[1], b)
        if c is not None: s.put(n.inputs[2], c)
        return n.outputs[0]
    def ramp(s, v, lo, hi, a=0.0, b=1.0):
        n = s.new('ShaderNodeMapRange', interpolation_type='SMOOTHSTEP'); s.put(n.inputs[0], v)
        for i, x in enumerate((lo, hi, a, b)): n.inputs[1 + i].default_value = x
        return n.outputs[0]
    def mix(s, f, a, b, blend='MIX'):
        n = s.new('ShaderNodeMix', data_type='RGBA', blend_type=blend); s.put(n.inputs[0], f); s.put(n.inputs[6], a); s.put(n.inputs[7], b)
        return n.outputs[2]
    def pos(s, scale=(1, 1, 1)):
        a = s.new('ShaderNodeAttribute', attribute_name='wpos'); m = s.new('ShaderNodeVectorMath', operation='MULTIPLY')
        s.put(m.inputs[0], a.outputs['Vector']); m.inputs[1].default_value = scale; return m.outputs[0]
    def tint(s): return s.new('ShaderNodeAttribute', attribute_name='tint').outputs['Fac']
    def noise(s, scale, freq=1.0, detail=4, rough=0.55, dist=0.0):
        n = s.new('ShaderNodeTexNoise'); s.put(n.inputs['Vector'], s.pos(scale)); n.inputs['Scale'].default_value = freq
        n.inputs['Detail'].default_value = detail; n.inputs['Roughness'].default_value = rough; n.inputs['Distortion'].default_value = dist
        return n.outputs[0]
    def edge(s, r=0.012):
        """1 on outer edges, 0 on flats."""
        b = s.new('ShaderNodeBevel', samples=8); b.inputs[0].default_value = r; g = s.new('ShaderNodeNewGeometry')
        d = s.new('ShaderNodeVectorMath', operation='DOT_PRODUCT'); s.put(d.inputs[0], b.outputs[0]); s.put(d.inputs[1], g.outputs['Normal'])
        return s.ramp(d.outputs['Value'], 0.995, 0.86)
    def ao(s, dist, lo, hi):
        n = s.new('ShaderNodeAmbientOcclusion', samples=12); n.inputs['Distance'].default_value = dist
        return s.ramp(n.outputs['AO'], lo, hi)


def rgb(h): return tuple(((int(h[i:i + 2], 16) / 255) ** 2.2) for i in (1, 3, 5)) + (1,)


def finish(m, n, col, height, strength, bump_dist, crevice='#2a1a10', soft=0.72):
    """Crevice dark, a little light from above, and both outputs the bake needs."""
    k = n.ao(0.10, 0.25, 0.95); col = n.mix(k, n.mix(0.72, col, rgb(crevice)), col)
    k2 = n.ao(0.45, 0.1, 0.9); col = n.mix(n.math('MULTIPLY_ADD', k2, 1 - soft, soft), (0.05, 0.03, 0.02, 1), col)
    g = n.new('ShaderNodeSeparateXYZ'); n.put(g.inputs[0], n.new('ShaderNodeNewGeometry').outputs['Normal'])
    up = n.math('MULTIPLY_ADD', g.outputs[2], 0.05, 0.97); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], up); col = hs.outputs[0]
    em = n.new('ShaderNodeEmission', name='EM'); n.put(em.inputs[0], col)
    bp = n.new('ShaderNodeBump'); bp.inputs['Strength'].default_value = strength; bp.inputs['Distance'].default_value = bump_dist; n.put(bp.inputs['Height'], height)
    bv = n.new('ShaderNodeBevel', samples=8); bv.inputs[0].default_value = 0.006; n.put(bp.inputs['Normal'], bv.outputs[0])
    pr = n.new('ShaderNodeBsdfPrincipled', name='PR'); n.put(pr.inputs['Base Color'], col); pr.inputs['Roughness'].default_value = 0.6; n.put(pr.inputs['Normal'], bp.outputs[0])
    n.new('ShaderNodeOutputMaterial', name='OUT'); return m


def _make(key):
    if key in _mats: return None
    m = bpy.data.materials.new(key); m.use_nodes = True; _mats[key] = m; return m


def _grain(n, big=1.0):
    """Wood at a model maker's scale, quiet: fine fibres first, a hint of the arches, pores. (light 0..1, pores 0..1)"""
    warp = n.noise((0.7, 3.0, 3.0), 1.0 / big, 3, 0.5); p = n.pos((0.22, 1, 1)); s = n.new('ShaderNodeSeparateXYZ'); n.put(s.inputs[0], p)
    a = n.math('ADD', n.math('ADD', s.outputs[1], n.math('MULTIPLY', s.outputs[2], 0.45)), n.math('ADD', n.math('MULTIPLY', s.outputs[0], 0.12), n.math('MULTIPLY', warp, 0.30)))
    band = n.math('MULTIPLY_ADD', n.math('SINE', n.math('MULTIPLY', a, 150 / big)), 0.5, 0.5); band = n.math('POWER', band, 1.4)
    band = n.math('MULTIPLY', band, n.ramp(n.noise((0.8, 5, 5), 1.3, 2), 0.35, 0.65, 0.25, 1.0))      # the arches fade in and out
    fib = n.noise((4, 170, 170), 1 / big, 5, 0.7); streak = n.noise((1.2, 34, 34), 1 / big, 4, 0.6); cloud = n.noise((1.6, 6, 6), 1.0, 3)
    light = n.math('ADD', n.math('ADD', n.math('MULTIPLY', band, 0.16), n.math('MULTIPLY', fib, 0.34)), n.math('ADD', n.math('MULTIPLY', cloud, 0.42), n.math('MULTIPLY', streak, 0.40)))
    pore = n.ramp(n.noise((7, 260, 260), 1 / big, 2, 0.5), 0.64, 0.72)
    return n.ramp(light, 0.36, 0.92), pore


def wood(name, dark, light, wear=0.35, big=1.0):
    m = _make(name)
    if not m: return _mats[name]
    n = N(m); g, pore = _grain(n, big)
    col = n.mix(g, rgb(dark), rgb(light)); col = n.mix(n.math('MULTIPLY', pore, 0.5), col, n.mix(0.6, rgb(dark), (0.01, 0.006, 0.004, 1)))
    hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', n.tint(), 0.36, 0.82)); col = hs.outputs[0]
    grime = n.ramp(n.noise((3, 9, 9), 1, 5, 0.65), 0.52, 0.78); col = n.mix(n.math('MULTIPLY', grime, 0.45), col, n.mix(0.55, rgb(dark), (0.02, 0.012, 0.008, 1)))
    e = n.math('MULTIPLY', n.edge(0.012), n.ramp(n.noise((14, 40, 40)), 0.35, 0.65)); col = n.mix(n.math('MULTIPLY', e, wear), col, n.mix(0.45, rgb(light), (0.9, 0.75, 0.55, 1)))
    h = n.math('SUBTRACT', n.math('MULTIPLY', g, 0.6), n.math('MULTIPLY', pore, 0.7)); return finish(m, n, col, h, 0.4, 0.004)


def paint(name, colour, under='#6b4a2e', wear=0.8, chips=0.5, strokes=1.0):
    """Matte paint by brush, over wood that shows where hands and feet have rubbed it."""
    m = _make(name)
    if not m: return _mats[name]
    n = N(m); br = n.noise((3, 75, 75), 1, 4, 0.6); cl = n.noise((3, 5, 5), 1, 4); c = rgb(colour)
    v = n.math('ADD', n.math('MULTIPLY', br, 0.26 * strokes), n.math('MULTIPLY', cl, 0.24)); hs = n.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value = c
    n.put(hs.inputs['Value'], n.math('ADD', n.math('ADD', v, 0.70), n.math('MULTIPLY', n.tint(), 0.09))); col = hs.outputs[0]
    g, pore = _grain(n); dirt = n.ramp(n.noise((4, 12, 12), 1, 6, 0.7), 0.50, 0.78); col = n.mix(n.math('MULTIPLY', dirt, 0.45), col, n.mix(0.62, c, (0.10, 0.065, 0.04, 1)))
    w = n.mix(g, n.mix(0.5, rgb(under), (0.02, 0.012, 0.008, 1)), rgb(under))
    rub = n.ramp(n.noise((10, 34, 34), 1, 5, 0.7), 0.60 - 0.26 * wear, 0.70 - 0.24 * wear); e = n.math('MULTIPLY', n.edge(0.014), rub)
    chip = n.math('MULTIPLY', n.ramp(n.noise((7, 26, 26), 1.7, 6, 0.75), 0.69, 0.71), chips); k = n.math('MAXIMUM', e, chip); col = n.mix(k, col, w)
    h = n.math('SUBTRACT', n.math('MULTIPLY', br, 0.6), n.math('MULTIPLY', k, 0.9)); return finish(m, n, col, h, 0.4, 0.004)


def plain(name, colour, fibre=0.18, scale=60, strength=0.25, crevice='#2a1a10', rub=0.0):
    """Paper, wool, painted metal: one colour with a fine surface of its own."""
    m = _make(name)
    if not m: return _mats[name]
    n = N(m); a = n.noise((1, 1.4, 1.4), scale, 5, 0.65); b = n.noise((1, 1, 1), 5, 3)
    hs = n.new('ShaderNodeHueSaturation'); hs.inputs['Color'].default_value = rgb(colour)
    n.put(hs.inputs['Value'], n.math('ADD', n.math('ADD', n.math('MULTIPLY', a, fibre), n.math('MULTIPLY', b, fibre * 1.3)), n.math('MULTIPLY_ADD', n.tint(), 0.12, 0.94 - fibre * 1.15))); col = hs.outputs[0]
    if rub: col = n.mix(n.math('MULTIPLY', n.edge(0.012), rub), col, n.mix(0.55, col, (1, 0.93, 0.78, 1)))
    return finish(m, n, col, a, strength, 0.003, crevice)


# ---------------------------------------------------------------- joining, hidden faces, unwrap, bake
def join(back=0.45, keep=False):
    ctx = bpy.context; bpy.ops.object.select_all(action='DESELECT')
    for o in PARTS: o.select_set(True)
    ctx.view_layer.objects.active = PARTS[0]; bpy.ops.object.join(); o = ctx.active_object
    bm = bmesh.new(); bm.from_mesh(o.data); bm.faces.ensure_lookup_table(); tree = BVHTree.FromBMesh(bm); dirs = []
    for i in range(48):
        z = 1 - (i + 0.5) / 24; a = i * 2.39996; r = math.sqrt(max(0, 1 - z * z)); dirs.append(Vector((r * math.cos(a), r * math.sin(a), z)))
    gone = []
    for f in bm.faces:
        c = f.calc_center_median(); pts = [c] + [v.co.lerp(c, 0.12) for v in f.verts]
        for k in range(1, len(f.verts) - 1):      # a big face may only show through a narrow gap
            A, B, C = f.verts[0].co, f.verts[k].co, f.verts[k + 1].co
            for _ in range(min(400, int((B - A).cross(C - A).length * 700))):
                u, v = sorted((R.random(), R.random())); pts.append(A * u + B * (v - u) + C * (1 - v))
        if f.normal.z < -0.9 and c.z < 0.004: gone.append(f); continue
        if not any(d.dot(f.normal) > 0.05 and p.z + d.z > -0.2 and tree.ray_cast(p + f.normal * 0.0008, d)[0] is None for p in pts for d in dirs): gone.append(f)
    bmesh.ops.delete(bm, geom=gone, context='FACES'); bm.to_mesh(o.data); bm.free()
    w = o.modifiers.new('w', 'WEIGHTED_NORMAL'); w.keep_sharp = keep; w.weight = 60; bpy.ops.object.modifier_apply(modifier='w')
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.smart_project(angle_limit=math.radians(60), island_margin=0.002, scale_to_bounds=False); bpy.ops.object.mode_set(mode='OBJECT')
    uv = o.data.uv_layers.active.data      # what stands against a wall gets fewer pixels
    for p in o.data.polygons:
        if p.normal.y > 0.8 or p.normal.z < -0.8: p.select = True
        else: p.select = False
    bm = bmesh.new(); bm.from_mesh(o.data); L = bm.loops.layers.uv.active
    for f in bm.faces:
        if f.normal.y > 0.85 or f.normal.z < -0.85:
            for l in f.loops: l[L].uv *= back
    bm.to_mesh(o.data); bm.free()
    bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.uv.select_all(action='SELECT'); bpy.ops.uv.pack_islands(margin=0.003, rotate=True); bpy.ops.object.mode_set(mode='OBJECT')
    return o


def bake(o, name, res=2048, samples=20):
    sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = samples; sc.cycles.use_denoising = False
    sc.view_settings.view_transform = 'Standard'
    if not sc.world: sc.world = bpy.data.worlds.new('w')
    ims = {}
    for kind in ('col', 'nrm'):
        im = bpy.data.images.new(name + '_' + kind, res, res); im.colorspace_settings.name = 'sRGB' if kind == 'col' else 'Non-Color'; ims[kind] = im
        for m in o.data.materials:
            t = m.node_tree; out = t.nodes['OUT']; src = t.nodes['EM' if kind == 'col' else 'PR']; t.links.new(src.outputs[0], out.inputs[0])
            i = t.nodes.get('IMG') or t.nodes.new('ShaderNodeTexImage'); i.name = 'IMG'; i.image = im; t.nodes.active = i
        bpy.ops.object.bake(type='EMIT' if kind == 'col' else 'NORMAL', margin=6)
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = 0.75; b.inputs['Metallic'].default_value = 0
    c = t.nodes.new('ShaderNodeTexImage'); c.image = ims['col']; t.links.new(c.outputs[0], b.inputs['Base Color'])
    q = t.nodes.new('ShaderNodeTexImage'); q.image = ims['nrm']; nm = t.nodes.new('ShaderNodeNormalMap'); t.links.new(q.outputs[0], nm.inputs[1]); t.links.new(nm.outputs[0], b.inputs['Normal'])
    o.data.materials.clear(); o.data.materials.append(m)
    for p in o.data.polygons: p.material_index = 0
    for i in ims.values(): i.pack()
    for a in ('wpos', 'tint'):
        if a in o.data.attributes: o.data.attributes.remove(o.data.attributes[a])
