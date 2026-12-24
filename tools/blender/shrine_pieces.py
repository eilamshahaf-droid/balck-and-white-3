"""The Shrine of the second district: a god put together at home by neighbours who have never seen one.
python3 shrine_pieces.py <piece> <outdir> [pixels]"""
from sculpt_kit import *
from sculpt_kit import _obj
from sculpt_pieces import ball
import craft_kit as K

PI = math.pi
def T(*p): return Matrix.Translation(Vector(p))
def RX(a): return Matrix.Rotation(a, 4, 'X')
def RY(a): return Matrix.Rotation(a, 4, 'Y')
def RZ(a): return Matrix.Rotation(a, 4, 'Z')
def put(bm, mat, m, grain='z'): o = add(bm, mat, grain=grain); o.data.transform(m); return o


def glow(name, colour):
    """Shines by itself: a bulb or a flame, no dirt and no shadow on it."""
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); em = n.new('ShaderNodeEmission', name='EM'); em.inputs[0].default_value = rgb(colour); pr = n.new('ShaderNodeBsdfPrincipled', name='PR'); n.new('ShaderNodeOutputMaterial', name='OUT'); return m


def tin(m, r, h, mat, label=None, band=(.12, .55), ribs=True):
    """A food tin standing on the frame m: a rim at both ends, ribs in its side, and what is left of its paper label."""
    p = [(.001, .004), (r * .86, .004), (r * .92, 0), (r * 1.04, 0), (r * 1.05, .006), (r, .012)]
    if ribs: p += [(r * (1 - .022 * (k % 2)), h * (.60 + .055 * k)) for k in range(6)]
    p += [(r, h - .012), (r * 1.05, h - .006), (r * 1.04, h), (r * .92, h), (r * .86, h - .004), (.001, h - .004)]
    put(turned(p, 40, smooth=False), mat, m)
    if label: put(turned([(r * .97, h * band[0]), (r + .0035, h * band[0]), (r + .0035, h * band[1]), (r * .97, h * band[1])], 40, smooth=False), label, m)


CURL = (1.0, .66, .30, 0.0)      # how far each of the four pictures of the hand is shut


def hand(state, z0, k=1.0):
    """A right hand of tins, its palm to the front. The gold paint ran out before the little finger."""
    c = CURL[state]; W = T(0, 0, z0)
    # the arm: two paint tins, not quite on top of each other, and a jelly mould for a cuff
    tin(W @ T(.012, .02, 0) @ RY(.03), .150, .20, 'gold', 'blue', (.18, .50)); tin(W @ T(-.012, .015, .195) @ RY(-.05), .132, .17, 'gold', None)
    put(turned([(.13, 0), (.215, .008), (.222, .022), (.175, .050), (.150, .085), (.13, .09)], 48), 'gold', W @ T(-.008, .02, .345))
    # the palm: a biscuit tin with its lid off
    P = W @ T(0, .01, .43) @ RX(-.16)
    o = [(x, z) for x, z in rounded(.56, .50, .13, step=.03)]
    put(rings([[(x * q, y, z * q + .25) for x, z in o] for y, q in ((.10, .90), (.095, .97), (.06, 1.0), (-.075, 1.0), (-.092, 1.02), (-.100, 1.0), (-.092, .94), (-.02, .90), (.025, .86), (.030, .5))]), 'gold', P)
    F = [(-.212, .050, (.120, .092, .080), -.27), (-.075, .062, (.165, .125, .095), -.09), (.075, .064, (.185, .140, .100), .07), (.215, .060, (.150, .120, .090), .23)]      # little finger first: across, thickness, joints, spread
    for i, (x, r, L, fan) in enumerate(F):
        lab = (None, None, 'green', None)[i]; gold = 'red' if i == 0 else 'gold'
        M = P @ T(x, -.005, .475 - .035 * (i == 0)) @ RY(fan * (1 - c)) @ RX(1.45 * c - .04 * (1 - c))
        for j, l in enumerate(L):
            q = r * (1 - .07 * j); put(ball(q * .80, 1, 24), 'steel', M); M = M @ T(0, 0, .018)
            tin(M, q, l, gold, ('cream' if i == 0 and j < 2 else lab if j == 1 else 'red' if i == 3 and j == 0 else None), (.30, .62) if i == 0 else (.10, .52))
            M = M @ T(0, 0, l + .012)
            if j < 2: M = M @ RX((1.62, 1.15)[j] * c + (.10, .12)[j] * (1 - c)) @ RY((-.05, .06, -.04, .05)[i] * (1 - c))
        put(turned([(r * .80, -.016), (r * .86, 0), (r * .80, r * .40), (r * .50, r * .74), (.001, r * .84)], 32), 'steel' if i == 0 else 'gold', M)      # a doorknob for a fingertip
    # the thumb: out to the side, or over the shut fingers
    a = Vector((.285, -.02, .16)); b = Vector((.455, -.05, .34)).lerp(Vector((.250, -.235, .215)), c); d = Vector((.545, -.07, .52)).lerp(Vector((.030, -.355, .265)), c)
    for j, (u, v, r) in enumerate(((a, b, .074), (b, d, .066))):
        w = v - u; m = P @ T(*u) @ w.to_track_quat('Z', 'Y').to_matrix().to_4x4(); put(ball(r * .86, 1, 24), 'steel', m); tin(m @ T(0, 0, .026), r, w.length - .040, 'gold', 'blue' if j else None, (.12, .50))
    m = P @ T(*d) @ (d - b).to_track_quat('Z', 'Y').to_matrix().to_4x4(); put(turned([(.052, -.022), (.057, -.008), (.053, .020), (.034, .044), (.001, .052)], 32), 'gold', m)
    return P


def yawn(m, r, wide=False):
    """A yawn: a ball of cotton wool that can't keep its mouth shut. Its face is to the front."""
    q = random.Random(4); put(ball(r * .86, .94, 32), 'wool', m)
    for i in range(46):
        z = 1 - (i + .5) / 23; a = i * 2.39996; k = math.sqrt(max(0, 1 - z * z)); d = Vector((k * math.cos(a), k * math.sin(a), z)); face = d.y < -.55 and abs(d.x) < .62
        put(ball(r * (q.uniform(.20, .27) if not face else .17), 1, 18), 'wool', m @ T(*(d * r * (.80 if not face else .74))))
    f = lambda x, z: -r * .93 * math.sqrt(max(.05, 1 - (x / r) ** 2 - (z / r) ** 2))
    for s in (-1, 1): put(sweep([(s * r * (.34 + .20 * t), f(r * .44, r * .30) - r * .02, r * (.30 - .10 * (1 - (2 * t - 1) ** 2) * 1.0), r * .040) for t in (0, .25, .5, .75, 1)], 10, 4), 'ink', m)
    w, h, z = (r * .46, r * .58, -r * .24) if wide else (r * .24, r * .31, -r * .20); y = f(0, z)
    lip = [(w * 1.12 * math.cos(a), y - r * .02, z + h * 1.12 * math.sin(a), r * .055) for a in [2 * PI * i / 24 for i in range(25)]]; put(sweep(lip, 10, 2, close=False), 'ink', m)
    b = ball(1, 1, 28); bmesh.ops.transform(b, matrix=Matrix.Diagonal((w * 1.08, r * .10, h * 1.08, 1)), verts=b.verts); put(b, 'mouth', m @ T(0, y + r * .02, z))
    b = ball(1, 1, 24); bmesh.ops.transform(b, matrix=Matrix.Diagonal((w * .66, r * .10, h * .40, 1)), verts=b.verts); put(b, 'tongue', m @ T(0, y - r * .030, z - h * .58))


WOOL = lambda: dict(wool=cloth('wool', '#cfc6f2', '#5a5290', 26), ink=glow('ink', '#352c5e'), mouth=glow('mouth', '#6b2232'), tongue=glow('tongue', '#e0788a'))


def bulbs(at, R, tilt):
    """Where the tips of the ribs are."""
    M = T(*at) @ RX(PI / 2 + tilt); return [M @ T(R * 1.05 * math.cos(a), R * 1.05 * math.sin(a), .30 * R * 1.05 + .01) for a in [2 * PI * i / 8 + PI / 8 for i in range(8)]]


def umbrella(at, R, tilt):
    """Open, its inside to the front: a halo that keeps the rain off."""
    M = T(*at) @ RX(PI / 2 + tilt); n = 8; per = 10; rings_ = []; deep = .30 * R
    def rim(i, t):      # the cloth hangs in between two ribs
        a = 2 * PI * i / (n * per) + PI / 8; u = abs((i % per) / per * 2 - 1); return a, t * R * (1 - .085 * (1 - u * u) * t ** 2), -deep * t * t + .035 * (1 - u * u) * t * R
    bm = bmesh.new(); prev = None
    for j in range(15):
        t = .03 + .97 * j / 14; cur = []
        for i in range(n * per): a, r, z = rim(i, t); cur.append(bm.verts.new((r * math.cos(a), r * math.sin(a), -z)))
        if prev:
            for i in range(n * per): bm.faces.new((prev[i], prev[(i + 1) % (n * per)], cur[(i + 1) % (n * per)], cur[i]))
        prev = cur
    # local -z is the front once it is turned: the dome points away
    o = _obj(bm); o.data.transform(M)
    for i in range(n):
        a = 2 * PI * i / n + PI / 8; put(sweep([(t * R * 1.02 * math.cos(a), t * R * 1.02 * math.sin(a), deep * t * t + .016, .0085) for t in (.02, .25, .5, .75, 1.0)], 8, 4), 'steel', M)
        p = bulbs(at, R, tilt)[i]
        put(ball(.056, 1, 24), 'bulb', p); put(turned([(.024, 0), (.026, .012), (.022, .03)], 20), 'steel', M @ T(R * math.cos(a), R * math.sin(a), deep))
    return o


HALO = ((0, .37, 1.12), .92, .10)
CANDLES = ((-.56, -.36, .20, 1.0), (-.34, -.56, .14, .9), (-.10, -.62, .24, 1.0), (.17, -.60, .16, 1.1), (.40, -.52, .22, .9), (.60, -.33, .13, 1.0))
STEEL = lambda: metal('steel', '#7f8486', '#cfd2cf', .8)


def statue_hand(state):
    """Four pictures of the hand, from a fist to an open one with room for a yawn."""
    mats = dict(gold=old_paint('gold', '#e8aa22', '#9a9a92', 1.0, .85, dirt='#4a2c10', metal=True), steel=STEEL(), red=old_paint('red', '#c4392b', '#a9aba6', .8, .4, metal=True), blue=old_paint('blue', '#3f7596', '#d8cba8', .9, .5), green=old_paint('green', '#5f8f46', '#d8cba8', .9, .5), cream=old_paint('cream', '#e6d9b8', '#a9aba6', .7, .3), bulb=glow('bulb', '#ffe58a'), flame=glow('flame', '#ffb52e'))
    had = set(bpy.data.objects); hand(state, .325)
    for o in set(bpy.data.objects) - had: o.data.transform(T(0, -.10, .325) @ Matrix.Scale(1.2, 4) @ T(0, 0, -.325))
    for i in {0: (), 1: (2, 4), 2: (0, 2, 3, 4), 3: range(6)}[state]:      # more faith, more candles alight
        x, y, h, q = CANDLES[i]; add(turned([(.004, 0), (.022, .026), (.018, .055), (.001, .104)], 16), 'flame', (x, y, h - .008))
    return fuse(mats, voxel=dict(gold=.0046, bulb=.005, flame=.003), relax=1, uneven=dict(gold=.0018, red=.0012, bulb=0), dents=dict(gold=26, red=4)), 4600, None


def statue_bulbs(out):
    """The halo's bulbs alight: a cap of plain colour over each dull one, so that it costs next to nothing."""
    bm = bmesh.new()
    for p in bulbs(*HALO): bmesh.ops.create_icosphere(bm, subdivisions=2, radius=.070, matrix=p)
    for f in bm.faces: f.smooth = True
    o = _obj(bm); m = bpy.data.materials.new('statue_bulbs'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (1, .80, .30, 1); b.inputs['Emission Color'].default_value = (1, .74, .22, 1); b.inputs['Emission Strength'].default_value = .5; b.inputs['Roughness'].default_value = .4
    o.data.materials.clear(); o.data.materials.append(m); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.export_scene.gltf(filepath=f'{out}/statue_bulbs.glb', use_selection=True)


def statue_stand():
    """An upturned washtub, an open umbrella for a halo, and birthday candles in jar lids."""
    mats = dict(steel=STEEL(), zinc=metal('zinc', '#6f7c84', '#b9c3c6', .9), red=old_paint('red', '#c4392b', '#a9aba6', .8, .4, metal=True), wax=old_paint('wax', '#f3ecdc', '#d8c49a', .3, .1), stripe=old_paint('stripe', '#7d6cc4', '#d8c49a', .2, .1), bulb=old_paint('bulb', '#7d745f', '#5a5246', .2, .1), flame=glow('flame', '#ffb52e'))
    web = cloth('web', '#6657a8', '#231a4a', 60)
    add(turned([(.001, 0), (.47, 0), (.485, .010), (.485, .030), (.468, .040), (.455, .050), (.435, .150), (.442, .158), (.430, .170), (.405, .300), (.385, .325), (.355, .335), (.33, .322), (.001, .318)], 64, smooth=False), 'zinc')
    for s in (-1, 1): add(sweep([(s * .425, -.10, .20, .013), (s * .50, -.085, .215, .014), (s * .52, 0, .222, .014), (s * .50, .085, .215, .014), (s * .425, .10, .20, .013)], 12), 'zinc')
    for x, y, h, q in CANDLES:
        add(turned([(.001, 0), (.070 * q, 0), (.074 * q, .006), (.074 * q, .022), (.066 * q, .024), (.064 * q, .010), (.001, .009)], 28, smooth=False), 'red' if q == 1.0 else 'zinc', (x, y, 0))
        add(turned([(.048 * q, .008), (.036 * q, .016), (.031 * q, .03), (.030, h - .012), (.030, h - .002), (.022, h - .004), (.001, h - .012)], 24), 'wax', (x, y, 0), grain='z')
        add(sweep([(x, y, h - .02, .005), (x + .004, y, h + .022, .004)], 8), 'bulb')
        n = int(h / .030); add(sweep([(x + .030 * math.cos(k * .9), y + .030 * math.sin(k * .9), .035 + (h - .06) * k / (n * 5), .0065) for k in range(n * 5 + 1)], 8, 3), 'stripe')
    u = umbrella(*HALO); soft(u, web, thick=.009, sub=0, keep=True)
    return fuse(mats, voxel=dict(steel=.0034, zinc=.0050, bulb=.005, stripe=.003), relax=1, uneven=dict(zinc=.0022, wax=.0016, stripe=.0004), dents=dict(zinc=16)) + SOFT, 5200, None


def yawn_alone(wide=False):
    yawn(T(0, 0, .5) @ RX(0), .5, wide); return fuse(WOOL(), voxel=dict(wool=.011, ink=.008, mouth=.01, tongue=.01), relax=dict(wool=2), uneven=dict(wool=.010, ink=0, mouth=0, tongue=0)), 1500, None


def tag(m, word='NO', mat='card'):
    """A cardboard tag with a word cut from red paper."""
    put(plate(rounded(.17, .10, .008), [(0, 0), (0, .006)]), mat, m); c = bpy.data.curves.new('t', 'FONT'); c.body = word; c.size = .085; c.extrude = .002; c.align_x = c.align_y = 'CENTER'; o = bpy.data.objects.new('t', c); bpy.context.collection.objects.link(o)
    me = bpy.data.meshes.new_from_object(o.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(o); me.transform(m @ T(0, 0, .007)); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); q = add(bm, 'red')


def crate(x, y, w, d, h, mat='wood', slats=3):
    """A fruit crate upside down."""
    for s in (-1, 1):
        for t in (-1, 1): add(plate(rounded(.04, .04, .004), [(0, 0), (0, h - .01)]), mat, (x + s * (w / 2 - .02), y + t * (d / 2 - .02), 0), grain='z')
        for k in range(slats):
            z = h * (k + .5) / slats; b = h / slats * .78
            add(plate(rounded(w, b, .006), [(0, 0), (.002, .014)]), mat, (x, y + s * (d / 2) - (0 if s > 0 else 0), z), (s * PI / 2 * -1, 0, 0)); add(plate(rounded(d, b, .006), [(0, 0), (.002, .014)]), mat, (x + s * w / 2, y, z), (PI / 2, 0, s * PI / 2))
    n = max(2, round(d / .11))
    for k in range(n): add(plate(rounded(w + .03, d / n * .9, .006), [(.002, h - .012), (0, h - .008), (0, h), (.003, h + .004)]), mat, (x, y - d / 2 + d * (k + .5) / n, 0))


def gods_tried():
    """What they prayed to before: a mop, a teapot and a boot. Each has had its answer."""
    mats = dict(wood=old_wood('wood', '#5a3a20', '#a87a48', '#d2a870', .7), mop=cloth('mop', '#e2d5b4', '#6a5230', 50), pole=old_wood('pole', '#7a5026', '#c79a5c', '#e0bd86', .6), blue=old_paint('blue', '#3a86a8', '#e8e0cc', .7, .35), ink=glow('ink', '#251d18'), gold=old_paint('gold', '#eab42c', '#cda04a', .4, .2), boot=leather('boot', '#6a3a1e', '#b07a48', .8), sole=leather('sole', '#241a14', '#4a3a2c', .4), card=old_wood('card', '#b48a54', '#d0a870', '#e4c490', .3), red=glow('red', '#b3261c'), steel=STEEL(), zinc=metal('zinc', '#6f7c84', '#b9c3c6', .9), white=glow('white', '#f6f0e2'))
    # the mop stands in its bucket with a face of two buttons
    x = -.72; add(turned([(.001, .0), (.15, 0), (.155, .01), (.205, .27), (.222, .275), (.222, .295), (.200, .295), (.150, .03), (.001, .03)], 44, smooth=False), 'zinc', (x, 0, 0)); add(sweep([(x, .02, .02, .020), (x + .02, .02, .8, .020), (x + .01, .02, 1.62, .019)], 14, 4), 'pole', grain='z')
    q = random.Random(2); add(ball(.10, .8, 28), 'mop', (x + .01, .01, 1.46))
    for i in range(34):
        a = i * 2.39996; r0 = .05 + .04 * (i % 3) / 2; l = q.uniform(.46, .62); w = q.uniform(.17, .24); add(sweep([(x + .01 + r0 * .3 * math.cos(a), r0 * .3 * math.sin(a), 1.52, .020), (x + .01 + w * .75 * math.cos(a), w * .75 * math.sin(a), 1.47, .024), (x + .01 + w * math.cos(a), w * math.sin(a), 1.52 - l * .55, .024), (x + .01 + w * 1.05 * math.cos(a + .1), w * 1.05 * math.sin(a + .1), 1.52 - l, .017)], 9, 5), 'mop', grain='z')
    for s in (-1, 1): add(turned([(.001, 0), (.044, 0), (.050, .006), (.044, .014), (.001, .012)], 28), 'white', (x + .01 + s * .075, -.225, 1.30), (PI / 2, 0, 0)); add(ball(.017, .6, 14), 'ink', (x + .01 + s * .075, -.243, 1.30), (PI / 2, 0, 0))
    add(sweep([(x - .045, -.245, 1.18, .010), (x + .01, -.250, 1.195, .011), (x + .065, -.245, 1.18, .010)], 10), 'ink')
    # a teapot with a paper crown on a crate
    crate(.02, .02, .52, .40, .46); c = (.02, 0, .465); k = 1.75
    add(turned([(a * k, b * k) for a, b in ((.001, 0), (.045, .002), (.050, .012), (.082, .040), (.090, .070), (.072, .104), (.044, .118), (.047, .124), (.030, .136), (.001, .140))], 48), 'blue', c)
    add(sweep([(c[0] + a * k, c[1], c[2] + b * k, r * k) for a, b, r in ((.070, .060, .019), (.110, .080, .013), (.124, .118, .010), (.142, .130, .009))], 14), 'blue'); add(sweep([(c[0] - a * k, c[1], c[2] + b * k, r * k) for a, b, r in ((.074, .100, .009), (.122, .108, .010), (.128, .066, .010), (.080, .050, .008))], 12), 'blue')
    n = 60; w = lambda i: .055 + .075 * abs((i % 10) / 5 - 1); put(rings([[(r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n), z if z == 0 else w(i)) for i in range(n)] for r, z in ((.092, 0), (.108, 1), (.101, 1), (.086, 0))]), 'gold', T(c[0], c[1], c[2] + .215) @ RY(.10))
    for s in (-1, 1): add(ball(.017, .7, 16), 'ink', (c[0] + s * .055, -.148, c[2] + .145), (PI / 2, 0, 0))
    # a boot with a wire halo on a taller crate
    crate(.72, .02, .48, .38, .74, slats=4); B = T(.66, .02, .748) @ RZ(1.25)
    put(squared([(.085, .14, .0, .0, 0), (.090, .15, .012, 0, 0), (.090, .15, .030, 0, 0)], 40, 2.6), 'sole', B); put(squared([(.086, .145, .028, 0, 0), (.090, .148, .06, 0, 0), (.080, .130, .10, 0, .010), (.068, .092, .15, 0, .045), (.066, .076, .22, 0, .058), (.074, .080, .32, 0, .058), (.080, .086, .345, 0, .058), (.068, .074, .345, 0, .058), (.060, .066, .28, 0, .058)], 44, 2.3), 'boot', B)
    for i in range(4): put(sweep([(-.045, -.055 + .028 * i, .105 + .036 * i, .007), (0, -.075 + .028 * i, .118 + .036 * i, .008), (.045, -.055 + .028 * i, .105 + .036 * i, .007)], 8), 'white', B)
    put(sweep([(0, .14, .30, .006), (0, .16, .46, .006), (0, .08, .50, .006)], 8), 'steel', B); put(sweep([(.115 * math.cos(a), .06 + .115 * math.sin(a), .50, .011) for a in [2 * PI * i / 16 for i in range(17)]], 10, 3, close=False), 'gold', B)
    for x, z, a in ((-.70, .16, .10), (.02, .26, -.08), (.72, .42, .07)): tag(T(x, -.236 if x < -.1 else -.212, z) @ RY(a) @ RX(PI / 2) @ Matrix.Scale(1.35, 4))
    return fuse(mats, voxel=dict(wood=.0044, mop=.0046, zinc=.0040, card=.0028, red=.0022, boot=.0036, ink=.0026, steel=.0026), relax=1, uneven=dict(wood=.0014, mop=.0016, zinc=.0016, blue=.0006, boot=.0012, red=0, card=.0003, gold=.0008, ink=0, white=0), dents=dict(zinc=8, wood=8)), 6500, None


def bench_gold():
    """Where the hand was made: tins, gold paint, and a finger that was one too many."""
    mats = dict(wood=old_wood('wood', '#5a3a20', '#a87a48', '#d2a870', .8), gold=old_paint('gold', '#e8aa22', '#9a9a92', .8, .4, dirt='#4a2c10', metal=True), wet=glow('wet', '#ffc53a'), steel=STEEL(), red=old_paint('red', '#c4392b', '#a9aba6', .8, .4, metal=True), blue=old_paint('blue', '#3f7596', '#d8cba8', .9, .5), green=old_paint('green', '#5f8f46', '#d8cba8', .9, .5), cream=old_paint('cream', '#e6d9b8', '#a9aba6', .7, .3), paper=old_paint('paper', '#e8dfc6', '#cbb98f', .2, .1))
    W, D, H = 1.60, .62, .84
    for k in range(3): add(plate(rounded(W + .01 * (k % 2), D / 3 - .008, .008), [(.004, H - .045), (0, H - .040), (0, H - .006), (.005, H)]), 'wood', (0, -D / 2 + D * (k + .5) / 3, 0))
    for x in (-.56, .56):
        for s in (-1, 1): add(sweep([(x, s * .25, .0, .030), (x, s * .10, H - .05, .030)], 14, 6), 'wood', grain='z')
        add(sweep([(x, -.20, .26, .022), (x, .20, .26, .022)], 12, 6), 'wood', grain='y')
    add(sweep([(-.56, .0, .26, .020), (.56, .0, .26, .020)], 12, 8), 'wood')
    # the paint, and where it went
    tin(T(-.30, -.06, H), .115, .20, 'steel', 'blue', (.15, .62)); add(turned([(.001, 0), (.106, 0), (.108, .006), (.001, .010)], 36), 'wet', (-.30, -.06, H + .193))
    for a, l in ((-1.9, .13), (-1.3, .07), (-.8, .10)): add(sweep([(-.30 + .118 * math.cos(a), -.06 + .118 * math.sin(a), H + .20, .013), (-.30 + .123 * math.cos(a), -.06 + .123 * math.sin(a), H + .20 - l * .6, .010), (-.30 + .123 * math.cos(a), -.06 + .123 * math.sin(a), H + .20 - l, .015)], 10), 'wet')
    add(turned([(.001, 0), (.15, .001), (.17, .003), (.001, .006)], 30), 'wet', (-.24, -.14, H - .001)); add(sweep([(-.30, -.05, H + .10, .020), (-.20, -.04, H + .34, .015), (-.13, -.03, H + .50, .010)], 12), 'wood', grain='z')
    # a finger lying about
    M = T(.02, -.16, H + .066) @ RZ(-.22) @ RY(PI / 2)
    for l, r, m, lab in ((.19, .064, 'gold', None), (.15, .060, 'gold', 'green'), (.11, .055, 'steel', None)): put(ball(r * .8, 1, 22), 'steel', M); tin(M @ T(0, 0, .018), r, l, m, lab, (.12, .5)); M = M @ T(0, 0, l + .03)
    put(turned([(.045, -.016), (.048, 0), (.044, .024), (.026, .042), (.001, .048)], 28), 'gold', M)
    # tins still to be used
    for x, y, z, r, h, l in ((.60, .10, 0, .095, .17, 'red'), (.60, .10, .17, .090, .16, 'green'), (.62, .10, .33, .075, .13, 'cream'), (.40, .13, 0, .080, .15, 'cream'), (-.62, .06, 0, .10, .13, 'red'), (-.62, .05, .13, .085, .15, 'blue')): tin(T(x, y, H + z), r, h, 'steel', l, (.14, .80))
    return fuse(mats, voxel=dict(wood=.0046, steel=.0038, wet=.0034), relax=1, uneven=dict(wood=.0014, steel=.0006, gold=.0014, wet=.0005), dents=dict(wood=10, gold=6, steel=5)), 6500, None


HAND = [(-.17, -.30), (-.19, -.05), (-.25, .10), (-.33, .22), (-.33, .30), (-.27, .32), (-.19, .20), (-.16, .24), (-.18, .46), (-.15, .52), (-.10, .50), (-.08, .28), (-.05, .30), (-.05, .56), (-.01, .61), (.04, .57), (.04, .30), (.07, .29), (.11, .50), (.15, .54), (.19, .49), (.16, .24), (.20, .14), (.33, .16), (.40, .12), (.38, .05), (.24, -.02), (.17, -.12), (.15, -.30)]


def picture_plan():
    """How it ought to look: somebody drew round a hand."""
    mats = dict(paper=old_paint('paper', '#efe6cd', '#d8c79c', .2, .05), line=glow('line', '#d98f14'), fill=glow('fill', '#f6cf58'), tape=glow('tape', '#d9c08a'), ink=glow('ink', '#2f4f8f'))
    W, H = .86, 1.06; bm = grid(20, 24, lambda u, v: ((u - .5) * W, -.012 - .020 * max(0, abs(u - .5) * 2 - .75) - .035 * max(0, .18 - v) * abs(u - .3), v * H)); o = _obj(bm); soft(o, mats['paper'], thick=.004, sub=0)
    P = [(x * .92, z * .92 + .44) for x, z in HAND]; L = [tuple(p[:2]) for p in smoothline([(x, z, 0) for x, z in P + P[:1]], 5)][:-1]
    add(rings([[(x, y, z) for x, z in L] for y in (-.014, -.020)]), 'fill'); add(sweep([(x, -.022, z, .0085) for x, z in P + P[:1]], 8, 5, close=False), 'line')
    for x, z, a in ((-.36, 1.01, .7), (.36, 1.01, -.7), (.37, .05, .8)): add(plate(rounded(.17, .06, .003), [(0, 0), (0, .003)]), 'tape', (x, -.022, z), (PI / 2, a, 0))
    for i in range(9):
        a = PI * (.10 + .80 * i / 8); add(sweep([(.52 * r * math.cos(a) * .72, -.020, .58 + .52 * r * math.sin(a) * .80, .008) for r in (.98, 1.14)], 8, 3), 'line')
    c = bpy.data.curves.new('t', 'FONT'); c.body = 'LIKE THIS'; c.size = .105; c.extrude = .002; c.align_x = 'CENTER'; t = bpy.data.objects.new('t', c); bpy.context.collection.objects.link(t); me = bpy.data.meshes.new_from_object(t.evaluated_get(bpy.context.evaluated_depsgraph_get())); bpy.data.objects.remove(t); me.transform(T(-.02, -.020, .035) @ RY(-.03) @ RX(PI / 2)); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5); add(bm, 'ink')
    return fuse(mats, voxel=.0024, relax=0, uneven=0) + SOFT, 1600, None


def table_offerings():
    """What a god might like: a cake, apples, a jar of pickles, a letter."""
    mats = dict(wood=old_wood('wood', '#5a3a20', '#a87a48', '#d2a870', .7), icing=old_paint('icing', '#f4c6cf', '#d99aa8', .1, .0), cake=old_wood('cake', '#8a5426', '#cf9650', '#e3b472', .2), plate=old_paint('plate', '#dfe4ea', '#9aa6b4', .3, .1), red=old_paint('red', '#c22f28', '#7a1a14', .1, .0), green=old_paint('green', '#6f9e3c', '#3f5f20', .1, .0), glass=old_paint('glass', '#8fae5a', '#5a7a34', .1, .0), lid=old_paint('lid', '#d9a62c', '#9a9a92', .5, .3, metal=True), wax=old_paint('wax', '#f3ecdc', '#d8c49a', .3, .1), stripe=old_paint('stripe', '#7d6cc4', '#d8c49a', .2, .1), flame=glow('flame', '#ffb52e'), paper=old_paint('paper', '#f2ecdc', '#cbb98f', .2, .05))
    W, D, H = 1.36, .62, .78; add(plate(rounded(W, D, .03), [(.004, H - .035), (0, H - .03), (0, H - .004), (.004, H)]), 'wood')
    for x in (-1, 1):
        for y in (-1, 1): add(sweep([(x * (W / 2 - .07), y * (D / 2 - .07), 0, .026), (x * (W / 2 - .07), y * (D / 2 - .07), H - .03, .032)], 12, 5), 'wood', grain='z')
    st = solid_copy(); nx, ny = 74, 46; w, d = W + .62, D + .62; o = _obj(grid(nx, ny, lambda u, v: ((u - .5) * w, (v - .5) * d, H + .035))); settle(o, 55, st, bend=.35, mass=.35, friction=25, dist=.008); soft(o, cloth('linen', '#f0e8d4', '#7a6248', 80, second=[('#c8473a', 6.0, .0, .42)]), thick=.006, sub=1, keep=True)
    z = H + .012
    add(turned([(.001, 0), (.10, 0), (.20, .012), (.205, .020), (.001, .016)], 44), 'plate', (-.34, -.02, z))
    add(turned([(.001, .014), (.155, .014), (.158, .020), (.158, .090), (.150, .095), (.001, .095)], 44, smooth=False), 'cake', (-.34, -.02, z)); add(turned([(.001, .088), (.160, .086), (.166, .098), (.160, .116), (.001, .120)], 44), 'icing', (-.34, -.02, z))
    add(turned([(.001, .115), (.108, .115), (.110, .120), (.110, .185), (.001, .190)], 40, smooth=False), 'cake', (-.34, -.02, z)); add(turned([(.001, .180), (.112, .178), (.118, .190), (.110, .208), (.001, .212)], 40), 'icing', (-.34, -.02, z))
    for r, zz, n in ((.162, .104, 13), (.114, .196, 9)):
        for i in range(n): a = 2 * PI * i / n; l = .018 + .022 * ((i * 7) % 3); add(sweep([(-.34 + r * math.cos(a), -.02 + r * math.sin(a), z + zz, .017), (-.34 + r * 1.03 * math.cos(a), -.02 + r * 1.03 * math.sin(a), z + zz - l, .014)], 10), 'icing')
    add(sweep([(-.34, -.02, z + .20, .014), (-.34, -.02, z + .31, .014)], 12), 'wax'); add(sweep([(-.34 + .0135 * math.cos(k * .9), -.02 + .0135 * math.sin(k * .9), z + .215 + .0065 * k, .004) for k in range(15)], 8, 3), 'stripe'); add(turned([(.003, 0), (.013, .016), (.011, .034), (.001, .062)], 14), 'flame', (-.34, -.02, z + .306))
    for x, y, q, m in ((.02, -.12, 0, 'red'), (.15, -.06, 0, 'green'), (.04, .02, 0, 'red'), (.075, -.055, .098, 'red')): add(turned([(.001, .006), (.028, .0), (.058, .030), (.064, .064), (.046, .098), (.018, .100), (.001, .088)], 28), m, (x, y, z + q)); add(sweep([(x, y, z + q + .088, .005), (x + .010, y, z + q + .122, .005)], 8), 'wood')
    add(turned([(.001, 0), (.068, 0), (.074, .012), (.074, .150), (.056, .172), (.056, .180), (.001, .180)], 36), 'glass', (.42, .04, z)); add(turned([(.001, .176), (.064, .176), (.066, .182), (.066, .208), (.060, .214), (.001, .214)], 36), 'lid', (.42, .04, z))
    add(plate(rounded(.20, .13, .004), [(0, 0), (0, .006)]), 'paper', (.42, -.17, z + .001), (0, 0, .25)); add(turned([(.001, 0), (.020, 0), (.021, .004), (.001, .007)], 20), 'stripe', (.42, -.17, z + .007))
    return fuse(mats, voxel=dict(wood=.0046, paper=.0024, flame=.0022, stripe=.0022, wax=.0026), relax=1, uneven=dict(cake=.0014, icing=.0014, wood=.0010, plate=.0002, red=.0008, green=.0008, glass=.0002)) + SOFT, 6500, None


for _i in range(4): globals()[f'statue_hand_{_i}'] = (lambda i: lambda: statue_hand(i))(_i)
yawn_wide = lambda: yawn_alone(True)
PIECES = dict(yawn=yawn_alone, yawn_wide=yawn_wide)

if __name__ == '__main__':
    name, out = sys.argv[1:3]; reset(sum(map(ord, name[:11])))
    if name == 'statue_bulbs': statue_bulbs(out); sys.exit()
    highs, tris, share = (PIECES.get(name) or globals()[name])(); res = int(sys.argv[3]) if len(sys.argv) > 3 else 1024
    finish(name, out, highs, tris, res, share, cage=.02 if name.startswith('yawn') else .012)
