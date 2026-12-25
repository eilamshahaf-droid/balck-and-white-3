"""The Shrine's house and what belongs to its miracle: python3 shrine_house.py <file> <outdir> [pixels]
Files of several nodes that share one picture. One unit is four metres of the city, front is -Y (-Z in Godot)."""
import sys, os
import numpy as np
import craft_kit as K
from craft_kit import *
from plot_pieces import *
from plot_pieces import SAT

NODES = {}      # name -> (index, how far it stands apart while the picture is made)
OWN = []        # (object, node it hangs on, name, colour): one plain colour, to be switched by the game
TONE = .80


def node(name, apart=(0, 0, 0)):
    """Everything built from here on belongs to this node."""
    NODES[name] = (len(NODES), Vector(apart), len(K.PARTS))


def close():
    names = list(NODES)
    for a, b in zip(names, names[1:] + [None]):
        i, off, n0 = NODES[a]; n1 = NODES[b][2] if b else len(K.PARTS)
        for o in K.PARTS[n0:n1]:
            o.data.transform(Matrix.Translation(off)); at = o.data.attributes.new('node', 'INT', 'FACE'); at.data.foreach_set('value', [i] * len(o.data.polygons))


def own(name, on, colour, objs):
    """Parts with a colour of their own instead of the picture."""
    for o in objs: K.PARTS.remove(o)
    bpy.ops.object.select_all(action='DESELECT')
    for o in objs: o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    if len(objs) > 1: bpy.ops.object.join()
    o = bpy.context.active_object; o.hide_render = True; OWN.append((o, on, name, colour))


# ---------------------------------------------------------------- the chest of drawers
W, D, H, LEG, TOP = 3.45, 2.0, 3.80, .42, .13
def shrine_house():
    """An old chest of drawers, left on the pavement overnight: four drawers for four floors. One of them comes from another chest."""
    dark = lambda: wood('dark', '#4a2817', '#8a5230', .7); honey = lambda: wood('honey', '#a8642c', '#dc9a52', .6); pale = lambda: wood('pale', '#b98a55', '#e2bd86', .3); mint = lambda: paint('mint', '#74b39d', '#7a5230', .9, .7); night = lambda: plain('night', '#2a1c18', .1, 30, .1)
    f = -D / 2; h0, h1 = LEG, H - TOP; step = (h1 - h0) / 4; iw = W - .30
    node('body')
    for s in (-1, 1):
        box((.13, D - .10, h1 - h0), (s * (W / 2 - .085), .03, h0), dark(), bevel=.012)
        for a, b in ((.10, D * .5), ): box((.03, D - .44, h1 - h0 - .34), (s * (W / 2 - .012), .03, h0 + .17), honey(), bevel=.014)
        for y in (f + .17, -f - .15): lathe([(.07, 0), (.11, .03), (.12, .09), (.075, .15), (.07, .19), (.13, .27), (.16, .33), (.16, LEG + .01)], (s * (W / 2 - .18), y, 0), dark(), n=12)
    box((W - .2, .05, h1 - h0), (0, -f - .06, h0), pale(), bevel=0); box((W + .10, D + .10, TOP * .62), (0, 0, H - TOP * .62), dark(), bevel=.022, seg=2); box((W + .01, D + .01, TOP * .5), (0, 0, H - TOP), honey(), bevel=.014)
    box((W - .06, D - .06, .10), (0, .02, h0 - .02), dark(), bevel=.014)
    for i in range(1, 4): box((iw + .06, .12, .055), (0, f + .10, h0 + i * step - .0275), dark(), bevel=.008)
    for i in range(4): box((iw, .02, step - .04), (0, f + .74, h0 + i * step + .02), night(), bevel=0)
    # three books to climb up to the door
    for k, (w, d, m) in enumerate(((.90, .72, RED), (.82, .57, BLUE), (.76, .43, GREEN), (.68, .30, YELLOW), (.62, .17, TEAL))):
        z = .085 * k; y = f - d / 2 + .02; box((w, d, .018), (-.585 + .02 * (k % 2), y, z), m(), bevel=.004); box((w - .03, d - .02, .052), (-.585 + .02 * (k % 2), y + .008, z + .017), WHITE(), bevel=0); box((w, d, .018), (-.585 + .02 * (k % 2), y, z + .068), m(), bevel=.004)
    glass = []
    for i in range(4):
        node(f'drawer_{i}', (0, -.62, 0)); z = h0 + i * step + .035; h = step - .07; m = mint if i == 2 else honey; y = f + .045
        tilt = (0, .008, -.006, .012)[i]
        box((iw - .03, .09, h), (0, y, z), m(), rot=(0, tilt, 0), bevel=.018, seg=2)
        for q, zz in ((-1, z + .035), (1, z + h - .075)): box((iw - .14, .03, .035), (0, y - .052, zz), m(), rot=(0, tilt, 0), bevel=.010)
        for q in (-1, 1): box((.035, .03, h - .10), (q * (iw / 2 - .085), y - .052, z + .05), m(), bevel=.010)
        for q in (-1, 1): box((.03, .60, h * .62), (q * (iw / 2 - .06), y + .33, z + .03), pale(), bevel=0)
        box((iw - .10, .62, .025), (0, y + .33, z + .02), pale(), bevel=0); box((iw - .10, .03, h * .62), (0, y + .63, z + .03), pale(), bevel=0)
        panes = []
        for k in range(5):
            x = (k - 2) * .585
            if i == 0 and k == 1:
                door(x, y - .055, z + .012, .34, .57, TEAL); box((.12, .012, .12), (x, y - .084, z + .39), YELLOW(), bevel=0); continue
            if i == 0 and k == 2: continue      # the note hangs here
            w, hh, zz = .32, .38, z + .205; box((w + .075, .034, hh + .075), (x, y - .055, zz - .037), WHITE(), bevel=.008); box((w + .11, .06, .03), (x, y - .066, zz - .062), WHITE(), bevel=.006)
            for q in (-1, 1): panes.append(box((w / 2 - .012, .012, hh), (x + q * (w / 4 + .003), y - .069, zz), SKY(), bevel=0))
        own(f'glass_{i}', f'drawer_{i}', '#2b3550', panes)
        for q in (-1, 1): lathe([(.040, 0), (.032, .03), (.075, .075), (.080, .110), (.045, .145)], (q * .2925 * 3, y - .05, z + .11), BRASS(), (PI / 2, 0, 0), n=10)
    # bulbs round the middle window at the top: they shine when a yawn is ready
    z = h0 + 3 * step + .235; y = f - .055; P = [(-.29, z - .02), (-.295, z + .15), (-.29, z + .32), (-.19, z + .455), (0, z + .485), (.19, z + .455), (.29, z + .32), (.295, z + .15), (.29, z - .02)]
    tube([(x, y - .005, q) for x, q in P], .010, DARK(), 5); own('bulbs', 'drawer_3', '#6d6658', [ball(x, y - .035, q - .045, .058, WHITE(), 7, 4) for x, q in P])
    node('note'); z = h0 + .50; tube([(-.13, f - .075, z + .02), (0, f - .070, z + .20), (.13, f - .075, z + .02)], .007, WHITE(), 5); box((.62, .018, .375), (0, f - .075, z - .345), plain('cardboard', '#c8a063', .25, 40, .3, '#5a3a1a', .4), rot=(0, .06, 0), bevel=.005); lathe([(.024, 0), (.024, .02)], (0, f - .06, z + .20), BRASS(), (PI / 2, 0, 0), n=8)


# ---------------------------------------------------------------- the post
def letter(m, seal=True, k=1.0, front=None):
    """Lying flat, its address up: 1.9 by 1.25 metres."""
    w, d = .475 * k, .31 * k; L = [box((w, d, .016), (0, 0, 0), WHITE(), bevel=.004)]
    L.append(box((.075 * k, .085 * k, .006), (w / 2 - .06 * k, d / 2 - .065 * k, .0145), PURPLE(), bevel=0))
    for i, l in enumerate((.20, .15)): L.append(box((l * k, .016 * k, .004), (-.02 * k, -.01 * k - .045 * k * i, .0145), DARK(), bevel=0))
    for o in L: o.data.transform(m)
def at(x, y, z, a=0.0, rx=0.0, ry=0.0): return Matrix.Translation(Vector((x, y, z))) @ Euler((rx, ry, a)).to_matrix().to_4x4()


def shrine_post():
    """Years of letters, all to the same address."""
    q = random.Random(7)
    node('letter'); letter(at(0, 0, 0))
    node('heap', (0, -3, 0))      # what lies before the door for good
    for n, r, z, tip in ((7, .40, .055, .30), (5, .23, .125, .22), (3, .09, .185, .10)):      # a hill, not a spill
        for i in range(n):
            a = 2 * PI * i / n + r * 5; letter(at(r * math.cos(a) * 1.15, r * math.sin(a) * .85, z, a - PI / 2 + q.uniform(-.35, .35), 0, 0) @ Euler((-tip, q.uniform(-.06, .06), 0)).to_matrix().to_4x4())
    node('drawerful', (0, -6, 0))      # stands in an open drawer, its foot on the drawer's bottom
    for i in range(9): letter(at((i - 4) * .325 + q.uniform(-.03, .03), q.uniform(-.10, .10), .16 + q.uniform(0, .10), 0, PI / 2 + q.uniform(-.25, .25), q.uniform(-.22, .22)) @ Matrix.Translation((0, .10, 0)))
    node('bundle', (3, 0, 0))
    for i in range(7): letter(at(q.uniform(-.02, .02), q.uniform(-.02, .02), .019 * i, q.uniform(-.06, .06)), k=1.1)
    for p in ([(-.27, 0, .0), (-.275, 0, .15), (.275, 0, .15), (.27, 0, .0)], [(0, -.18, .0), (0, -.185, .15), (0, .185, .15), (0, .18, .0)]): tube(p, .010, RED(), 5)
    node('city_hall_note', (3, -3, 0)); box((.40, .30, .008), (0, 0, 0), col('pinkform', '#f3b6bd', .12, 40, .1), bevel=.002); box((.05, .10, .022), (-.12, .13, -.004), STEEL(), bevel=.005)


# ---------------------------------------------------------------- the sign on the roof
def shrine_sign():
    """The neighbours' own drawing of the hand, cut out of cardboard and as large as a roof: it is read from the far end of the city."""
    card = lambda: plain('gold', '#f7b81e', .10, 14, .2, '#8a5a10', .3); edge = lambda: plain('line', '#b56a10', .1, 30, .1); disc = lambda: plain('disc', '#8f82d6', .10, 14, .2, '#5a5290', .3); rim = lambda: plain('rim', '#5a5290', .1, 30, .1)
    R1 = 1.05; C = (0, R1 + .16)
    def round_(r, n=36): return [(r * math.cos(2 * PI * i / n), r * math.sin(2 * PI * i / n)) for i in range(n)]
    def finger(x, z, a, l, r, n=6):
        P = [(-r, 0), (r, 0)] + [(r * math.cos(PI * i / n), l + r * math.sin(PI * i / n)) for i in range(n + 1)]; return [(x + u * math.cos(a) + v * math.sin(a), z - u * math.sin(a) + v * math.cos(a)) for u, v in P]
    def cut(P, y0, y1, m): prism([(C[0] + x, C[1] + z) for x, z in P], y1 - y0, (0, y0, 0), m, bevel=0)
    node('stand'); cut(round_(R1), 0, .07, rim())
    for y in (-.012, .07): cut(round_(R1 * .93), y, y + .012, disc())
    for s in (-1, 1): tube([(s * .55, .035, .0), (s * .42, .035, .55)], .045, WHITE(), 6); box((.10, .80, .07), (s * .55, .035, 0), WHITE(), bevel=0)
    for name, off, F in (('hand_open', 3, [(-.27, .05, -.42, .38, .085), (-.115, .13, -.12, .47, .092), (.075, .13, .10, .45, .092), (.245, .06, .34, .36, .085), (.27, -.22, 1.05, .30, .095)]), ('hand_shut', 6, [(-.24, .10, 0, .05, .098), (-.08, .12, 0, .06, .098), (.08, .12, 0, .06, .098), (.24, .10, 0, .04, .094), (.33, -.14, -1.05, .30, .092)])):
        node(name, (off, 0, 0)); palm = [(-.33, -.30), (-.20, -.46), (.20, -.46), (.33, -.30), (.34, .10), (.20, .20), (-.20, .20), (-.34, .10)]; wrist = [(-.17, -.80), (.17, -.80), (.19, -.40), (-.19, -.40)]
        for front in (True, False):
            sgn = lambda a, b: (-b, -a) if front else (.07 + a, .07 + b)
            grow = lambda P, g: [((x - cx) * g + cx, (z - cz) * g + cz) for x, z in P for cx, cz in [(sum(p[0] for p in P) / len(P), sum(p[1] for p in P) / len(P))]]
            for P, up in ((wrist, 0), (palm, .004)): cut(grow(P, 1.12), *sgn(.012, .034 + up), edge())
            for x, z, a, l, r in F: cut(finger(x, z, a, l, r + .035), *sgn(.012, .040 if name == 'hand_open' else .052), edge())
            for P, up in ((wrist, 0), (palm, .004)): cut(P, *sgn(.030, .045 + up), card())
            for x, z, a, l, r in F: cut(finger(x, z - (0 if name == 'hand_open' else .16), a, l + (0 if name == 'hand_open' else .16 if a == 0 else 0), r), *sgn(.040 if name == 'hand_open' else .052, .052 if name == 'hand_open' else .062), card())
    node('bulbs_on', (0, 3, 0)); own('bulbs', 'stand', '#6d6658', [ball(C[0] + R1 * math.cos(2 * PI * (i + .5) / 10), .035, C[1] + R1 * math.sin(2 * PI * (i + .5) / 10) - .07, .085, WHITE(), 7, 4) for i in range(10)])
    NODES.pop('bulbs_on')


# ---------------------------------------------------------------- the night over one block
def moon_shape(t, n=26):
    """Outline of a moon of radius 1 (x, z): t = 1 is full, 0 is nothing. It always looks to the left."""
    if t >= 1: return [(math.cos(2 * PI * i / (2 * n)), math.sin(2 * PI * i / (2 * n))) for i in range(2 * n)]
    out = [(math.cos(PI / 2 + PI * i / n), math.sin(PI / 2 + PI * i / n)) for i in range(n + 1)]; k = 2 * t - 1
    return out + [(k * math.cos(-PI / 2 + PI * i / n), math.sin(-PI / 2 + PI * i / n)) for i in range(1, n)]


def shrine_night():
    """A cardboard moon in five shapes and a star, to come down on threads. The moon is 12 metres across."""
    card = lambda: plain('moon', '#f6dc86', .16, 14, .3, '#8a6420', .5); edge = lambda: plain('edge', '#c79a5c', .3, 40, .2, '#5a3a1a'); ink = lambda: plain('ink', '#5a5290', .05, 30, 0)
    R0 = 1.5
    for i, t in enumerate((1.0, .74, .52, .32, .15)):
        node(f'moon_{i}', (i * 4, 0, 3)); S = moon_shape(t); prism([(x * R0, z * R0) for x, z in S], .10, (0, 0, 0), edge(), bevel=0); c = -.5 * (1 - t) if t < 1 else 0
        for y, sg in ((-.012, 1), (.10, 1)): prism([((x - c * .0) * R0 * .985, z * R0 * .985) for x, z in S], .012, (0, y, 0), card(), bevel=0)
        # asleep, on both sides
        for y in (-.024, .124):
            if t > .3:
                w = min(1.0, t * 1.15); ex = (-.62 if t < 1 else -.45) ; E = [(ex, .18)] + ([(ex + .80, .18)] if t > .7 else [])
                for x, z in E: tube([(R0 * (x + .15 * w * math.cos(a)), y, R0 * (z + .09 + .12 * math.sin(a))) for a in [PI + PI * j / 6 for j in range(7)]], .030, ink(), 5)
                mx = ex + (.40 if t > .7 else .10); tube([(R0 * (mx + .09 * math.cos(a)), y, R0 * (-.30 + .10 * math.sin(a))) for a in [2 * PI * j / 10 for j in range(11)]], .028, ink(), 5)
    node('star', (20, 0, 3)); S = [(r * math.cos(PI / 2 + PI * i / 5), r * math.sin(PI / 2 + PI * i / 5)) for i, r in enumerate((.42, .185) * 5)]; prism(S, .07, (0, 0, 0), edge(), bevel=0)
    for y in (-.012, .07): prism([(x * .97, z * .97) for x, z in S], .012, (0, y, 0), plain('gold', '#f2bd35', .16, 20, .3, '#8a5a10', .5), bevel=0)


def build(n, make, out, res, front=-1, apart=False, fine=1, tone=None):
    """Make the nodes of a file, paint them on one picture, and write them; apart: a file for each, front 1: they look to +Z;
    fine 2: painted at twice the size and made smaller, for clean edges between colours; tone: how bright."""
    reset(11); make(); close(); K.PARTS[:] = [o for o in K.PARTS]; o = join(1.0, True); bpy.context.view_layer.objects.active = o
    K.bake(o, n, res * fine, 16)
    im = bpy.data.images[n + '_col']; fine > 1 and im.scale(res, res); px = np.array(im.pixels[:], np.float32).reshape(-1, 4); g = px[:, :3].mean(1, keepdims=True); px[:, :3] = np.clip((g + (px[:, :3] - g) * SAT) * (tone or TONE), 0, 1); im.pixels[:] = px.ravel(); im.update(); im.pack()
    m = o.data.materials[0]; nt = m.node_tree; b = nt.nodes['Principled BSDF']; [nt.links.remove(l) for l in b.inputs['Normal'].links]
    turn = Euler((0, 0, PI if front < 0 else 0)).to_matrix().to_4x4() @ Matrix.Scale(4, 4); made = {}; ids = np.empty(len(o.data.polygons), int); o.data.attributes['node'].data.foreach_get('value', ids); total = 0
    for name, (i, off, _) in NODES.items():
        q = o.copy(); q.data = o.data.copy(); bpy.context.collection.objects.link(q); bm = bmesh.new(); bm.from_mesh(q.data); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[f for f in bm.faces if ids[f.index] != i], context='FACES'); bm.to_mesh(q.data); bm.free()
        q.data.attributes.remove(q.data.attributes['node']); q.data.transform(turn @ Matrix.Translation(-off)); q.name = q.data.name = name; made[name] = q; t = sum(len(p.vertices) - 2 for p in q.data.polygons); total += t
        co = [v.co for v in q.data.vertices]; print(' ', name, t, [round(max(c[k] for c in co) - min(c[k] for c in co), 2) for k in range(3)])
    for p, on, name, colour in OWN:
        p.hide_render = False; p.data.transform(turn); p.name = p.data.name = name; mt = bpy.data.materials.new(name.split('_')[0]) if name.split('_')[0] not in bpy.data.materials else bpy.data.materials[name.split('_')[0]]
        mt.use_nodes = True; mt.node_tree.nodes['Principled BSDF'].inputs['Base Color'].default_value = rgb(colour); mt.node_tree.nodes['Principled BSDF'].inputs['Roughness'].default_value = .4; p.data.materials.clear(); p.data.materials.append(mt); p.parent = made[on]; total += sum(len(f.vertices) - 2 for f in p.data.polygons); made[name] = p
        for a in ('wpos', 'tint'):
            if a in p.data.attributes: p.data.attributes.remove(p.data.attributes[a])
    os.makedirs(out, exist_ok=True)
    for f, group in ([(k, [k] + [q[2] for q in OWN if q[1] == k]) for k in NODES] if apart else [(n, list(made))]):
        bpy.ops.object.select_all(action='DESELECT')
        for k in group: made[k].select_set(True)
        bpy.ops.export_scene.gltf(filepath=f'{out}/{f}.glb', use_selection=True, export_format='GLB', export_image_format='WEBP', export_image_quality=88, export_yup=True); print('BUILT', f, os.path.getsize(f'{out}/{f}.glb') // 1024, 'KB')
    print('IN ALL', total, 'tris')


FILES = dict(shrine_house=(shrine_house, 1024), shrine_post=(shrine_post, 512), shrine_night=(shrine_night, 512), shrine_sign=(shrine_sign, 512))
if __name__ == '__main__':
    n = sys.argv[1]; build(n, FILES[n][0], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else FILES[n][1])
