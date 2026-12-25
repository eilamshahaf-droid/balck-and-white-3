"""What a block becomes once it is taken or free: python3 street_things.py <file> <outdir> [pixels]
One unit is four metres of the city (a person stands .45), front is -Y (+Z in Godot), everything stands on z = 0.
Needs art/hand_point.obj, the game's own glove with its finger up (tests: HandVisual, pose POINT, written as .obj)."""
from shrine_house import *
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__)); FONTS = os.environ.get('FONTS', HERE + '/../../assets/fonts')
GOLD = lambda: plain('gold', '#e8a92a', .12, 20, .1, '#6a4408', .5); PLASTER = lambda: plain('plaster', '#f2e8d9', .10, 30, .2, '#7d6a58', .25)
LAV = lambda: plain('lavender', '#a493e6', .10, 24, .1, '#4a4080', .3); VELVET = lambda: plain('velvet', '#b3223c', .12, 40, .1, '#3a0a14')


def picture(name, im):
    """A material that shows a picture on a card facing the street; fit() says where."""
    m = K._make(name)
    if not m: return K._mats[name]
    im.save(f'/tmp/{name}.png'); n = N(m); a = n.new('ShaderNodeAttribute', attribute_name='lpos'); t = n.new('ShaderNodeTexImage', extension='EXTEND'); t.image = bpy.data.images.load(f'/tmp/{name}.png', check_existing=False); n.put(t.inputs[0], a.outputs['Vector'])
    return finish(m, n, t.outputs[0], n.noise((1, 1, 1), 40), .1, .002)
def fit(o, x0, x1, z0, z1, back=False):
    at = o.data.attributes.new('lpos', 'FLOAT_VECTOR', 'POINT'); at.data.foreach_set('vector', [c for v in o.data.vertices for c in (((v.co.x - x0) / (x1 - x0)) if not back else 1 - (v.co.x - x0) / (x1 - x0), (v.co.z - z0) / (z1 - z0), 0)]); return o
def card(w, h, bg, lines, font='SpecialElite-Regular.woff2', ink='#2c2433', border=None):
    im = Image.new('RGB', (w, h), bg); d = ImageDraw.Draw(im)
    if border: d.rectangle((8, 8, w - 9, h - 9), outline=border, width=7)
    for t, y, s, c in lines: f = ImageFont.truetype(f'{FONTS}/{font}', s); d.text((w / 2, y), t, fill=c or ink, font=f, anchor='mm')
    return im
def moved(objs, M):
    for o in objs: o.data.transform(M)
def T(x, y, z, rx=0, ry=0, rz=0, s=1): return Matrix.Translation(Vector((x, y, z))) @ Euler((rx, ry, rz)).to_matrix().to_4x4() @ Matrix.Scale(s, 4)


# ---------------------------------------------------------------- free: a cafe without a permit
def stool(x, y, m, h=.115): lathe([(.050, 0), (.058, h)], (x, y, 0), CORK(), n=6); gores([(.088, h), (.078, h + .035), (.055, h + .045)], (x, y, 0), m(), None, 10, 1, .08)
def cup(x, y, z, k=1.0, m=None, turn=0):
    n = len(K.PARTS); lathe([(.05, 0), (.105, .09), (.115, .16), (.10, .16), (.095, .125)], (0, 0, 0), (m or WHITE)(), n=12 if k > 1 else 7); lathe([(.097, .13), (.001, .131)], (0, 0, 0), plain('coffee', '#6b3f22', .1, 20, .1), n=12 if k > 1 else 7); tube([(.095, 0, .135), (.165, 0, .125), (.165, 0, .07), (.085, 0, .055)], .014, (m or WHITE)(), 5 if k > 1 else 3); moved(K.PARTS[n:], T(x, y, z, rz=turn, s=k))


def cafe():
    """Cotton reels for tables, bottle caps on corks to sit on, a cocktail umbrella; the cup says what it is from the end of the street."""
    node('table_reel'); lathe([(.13, 0), (.13, .025), (.075, .05), (.075, .16), (.17, .185), (.17, .205)], (0, 0, 0), OAK(), n=12); cup(.08, -.08, .205, .42, YELLOW, .5); cup(-.09, .03, .205, .42, TEAL, 2.4)
    node('table_button', (.6, 0, 0)); lathe([(.09, 0), (.09, .02), (.05, .045), (.05, .15), (.09, .17)], (0, 0, 0), OAK(), n=9)      # a button on a reel
    lathe([(.155, 0), (.175, .02), (.16, .045), (.125, .042), (.115, .028)], (0, 0, .165), TEAL(), n=12); [box((.035, .035, .003), (a * .038, b * .038, .192), DARK(), bevel=0) for a in (-1, 1) for b in (-1, 1)]; cup(.03, -.09, .2, .42, RED, .2); cup(-.06, .08, .2, .42, YELLOW, 3)
    for i, m in enumerate((BLUE, YELLOW, RED, GREEN)): node(f'stool_{i}', (1.2 + i * .3, 0, 0)); stool(0, 0, m)
    node('pole', (2.6, 0, 0)); lathe([(.016, .10), (.016, .74)], (0, 0, 0), PLY(), n=6); lathe([(.10, 0), (.10, .07), (.03, .10)], (0, 0, 0), CORK(), n=9)      # stands in a cork
    node('shade', (3.6, 0, 0)); r = .43; gores([(r, .62), (r * 1.01, .632), (r * .52, .75), (.015, .80)], (0, 0, 0), RED(), WHITE(), 12, 2); ball(0, 0, .812, .024, YELLOW(), 6, 4)
    node('cup', (4.8, 0, 0)); lathe([(.23, 0), (.26, .012), (.25, .03), (.11, .022)], (0, 0, 0), WHITE(), n=14); cup(0, 0, .02, 2.0, WHITE, -.5); lathe([(.222, .215), (.232, .250)], (0, 0, .02), RED(), n=12)
    # the board: two halves of a matchbox, leaning on each other
    im = card(300, 380, '#2d3a36', (('COFFEE', 90, 62, '#fff4dc'), ('no permit', 190, 50, '#ffd94a'), ('needed', 245, 50, '#ffd94a'), ('we think', 325, 40, '#ff8fb0')), 'Caveat-Bold.woff2', border='#c99a62')
    node('board', (5.6, 0, 0)); n = len(K.PARTS); fit(prism([(-.13, 0), (.13, 0), (.13, .33), (-.13, .33)], .02, (0, 0, 0), picture('menu', im), bevel=0), -.13, .13, 0, .33); moved(K.PARTS[n:], T(0, -.075, 0, rx=-.22)); n = len(K.PARTS); box((.26, .02, .33), (0, 0, 0), CARD(), bevel=0); moved(K.PARTS[n:], T(0, .075, 0, rx=.22))


# ---------------------------------------------------------------- free: across the street
def sheet(P, mats, y=0.0):
    """A cloth: its outline seen from both sides, a hair apart."""
    for k, (s, m) in enumerate(((-1, mats[0]), (1, mats[-1]))):
        bm = bmesh.new(); v = [bm.verts.new((x, y + s * .003, z)) for x, z in P]; f = bm.faces.new(v); f.normal_update()
        if (f.normal.y > 0) != (s > 0): f.normal_flip()
        bmesh.ops.triangulate(bm, faces=[f]); o = K.part(bm, m(), bevel=0)
        if (sum(p.normal.y * p.area for p in o.data.polygons) > 0) != (s > 0): o.data.flip_normals()
def pegs(*xs):
    for x in xs: box((.020, .030, .075), (x, 0, -.045), PLY(), bevel=0)
def washing():
    """Hung by the game on a line at z = 0, each round its own middle; flags the same."""
    node('shirt', (0, 0, 0)); sheet([(-.12, 0), (-.05, 0), (0, -.035), (.05, 0), (.12, 0), (.24, -.10), (.19, -.17), (.125, -.12), (.13, -.36), (-.13, -.36), (-.125, -.12), (-.19, -.17), (-.24, -.10)], (YELLOW,)); pegs(-.10, .10)
    node('trousers', (.8, 0, 0)); sheet([(-.11, 0), (.11, 0), (.15, -.44), (.03, -.44), (0, -.15), (-.03, -.44), (-.15, -.44)], (BLUE,)); pegs(-.09, .09)
    node('dress', (1.6, 0, 0)); sheet([(-.09, 0), (-.04, -.05), (.04, -.05), (.09, 0), (.07, -.15), (.20, -.42), (-.20, -.42), (-.07, -.15)], (RED,)); [lathe([(.022, 0), (.001, .002)], (x, q * .006, z), WHITE(), (PI / 2 * -q, 0, 0), 5) for q in (-1, 1) for x, z in ((-.10, -.36), (.02, -.33), (.11, -.38), (-.02, -.20))]; pegs(-.08, .08)
    node('towel', (2.4, 0, 0)); sheet([(-.15, 0), (.15, 0), (.15, -.38), (-.15, -.38)], (WHITE,)); [box((.302, .012, .045), (0, 0, z), TEAL(), bevel=0) for z in (-.33, -.25, -.12)]; pegs(-.13, .13)
    node('socks', (3.2, 0, 0)); [sheet([(x - .035, 0), (x + .035, 0), (x + .035, -.15), (x + .11, -.19), (x + .09, -.235), (x, -.23), (x - .035, -.18)], (m,)) for x, m in ((-.09, PINK), (.07, GREEN))]; pegs(-.09, .07)
    node('long_johns', (4.0, 0, 0)); sheet([(-.13, 0), (.13, 0), (.24, -.16), (.19, -.20), (.12, -.13), (.14, -.55), (.03, -.55), (0, -.30), (-.03, -.55), (-.14, -.55), (-.12, -.13), (-.19, -.20), (-.24, -.16)], (PINK,)); [lathe([(.012, 0), (.001, .003)], (0, -.004, z), WHITE(), (PI / 2, 0, 0), 5) for z in (-.05, -.12, -.19)]; pegs(-.11, .11)
    for i, m in enumerate((RED, YELLOW, TEAL, PINK, WHITE)): node(f'flag_{i}', (i * .5, 0, -1)); sheet([(-.075, 0), (.075, 0), (.065, -.16), (.0, -.12), (-.065, -.16)] if i % 2 else [(-.085, 0), (.085, 0), (0, -.20)], (m,))


# ---------------------------------------------------------------- free: a band on a roof
def person(m, skin=None): return lathe([(.001, 0), (.05, .008), (.0875, .055), (.0875, .3625), (.076, .41), (.05, .44), (.001, .45)], (0, 0, 0), m(), n=10)
def band():
    """A gramophone record for a stage; from above it says music before anybody is seen."""
    vinyl = lambda: plain('vinyl', '#2a2830', .1, 40, .1, '#0a0a10', .2)
    node('stage'); lathe([(.78, 0), (.78, .035)], (0, 0, 0), vinyl(), n=28); [ring(0, 0, .036, r, .007, plain('groove', '#4d4a58', .05, 30, 0), 28, 3) for r in (.68, .55, .42)]; lathe([(.27, .035), (.27, .042)], (0, 0, 0), RED(), n=18); lathe([(.035, .042), (.035, .046)], (0, 0, 0), WHITE(), n=8)
    node('drummer', (0, 2, 0)); person(BLUE); n = len(K.PARTS); lathe([(.13, 0), (.15, .24)], (0, 0, 0), STEEL(), n=12); [ring(0, 0, z, r, .008, STEEL(), 12, 3) for z, r in ((.07, .137), (.17, .146), (.24, .15))]
    lathe([(.165, .245), (.16, .262), (.03, .285), (.001, .287)], (0, 0, 0), plain('lid', '#8f99a3', .16, 30, .1, '#3a3f4a', .4), n=12); [tube([(s * .10, .10, .30), (s * .02, -.02, .31 + .06 * (s > 0))], .010, PLY(), 4) for s in (-1, 1)]; moved(K.PARTS[n:], T(0, -.27, 0))
    node('guitarist', (1, 2, 0)); person(ORANGE); n = len(K.PARTS); box((.20, .05, .14), (0, 0, -.07), YELLOW(), bevel=0); box((.21, .04, .05), (0, 0, -.025), RED(), bevel=0); lathe([(.035, 0), (.001, .002)], (.02, -.027, 0), DARK(), (PI / 2, 0, 0), 8); box((.26, .022, .035), (.22, -.012, -.0175), PLY(), bevel=0); box((.06, .03, .06), (.37, -.012, -.03), DARK(), bevel=0); moved(K.PARTS[n:], T(-.02, -.125, .22, ry=-.45))
    node('trumpeter', (2, 2, 0)); person(PINK); n = len(K.PARTS); lathe([(.012, 0), (.014, .20), (.03, .27), (.085, .33)], (0, 0, 0), BRASS(), n=9); ring(0, 0, 0, .05, .012, BRASS(), 8, 4).data.transform(T(0, .035, .13, ry=PI / 2)); lathe([(.074, .322), (.001, .29)], (0, 0, 0), DARK(), n=9); moved(K.PARTS[n:], T(0, 0, .33, rz=-.95) @ T(0, -.08, 0, rx=PI / 2 - .35))


# ---------------------------------------------------------------- taken: the likeness of the glove
def hand():
    """The player's own glove, finger up, its wrist round (0, 0, 0), one unit from there to the fingertip; the curled fingers look to the street."""
    P, F, on = [], [], False
    for l in open(HERE + '/art/hand_point.obj'):
        a = l.split()
        if a[0] == 'o': on = a[1].startswith('Hand')
        elif a[0] == 'v': P.append((float(a[1]), float(a[2]), float(a[3])))
        elif on: F.append(tuple(int(i) - 1 for i in a[1:]))
    use = sorted({i for f in F for i in f}); ix = {i: k for k, i in enumerate(use)}; V = [Vector((P[i][0], P[i][1], -P[i][2])) for i in use]      # fingers up, back of the hand to +Y
    z0, z1 = min(v.z for v in V), max(v.z for v in V); k = 1 / (z1 - z0); low = [v for v in V if v.z < z0 + .06 * (z1 - z0)]; c = [(min(v[i] for v in low) + max(v[i] for v in low)) / 2 for i in (0, 1)]; V = [Vector(((v.x - c[0]) * k, (v.y - c[1]) * k, (v.z - z0) * k)) for v in V]
    return V, [tuple(ix[i] for i in f) for f in F]
def glove(tris, rings=0):
    V, F = hand(); me = bpy.data.meshes.new('g'); me.from_pydata(V, [], F); o = bpy.data.objects.new('g', me); bpy.context.collection.objects.link(o); bm = bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=.0008); bm.to_mesh(me); bm.free()
    bpy.context.view_layer.objects.active = o; m = o.modifiers.new('d', 'DECIMATE'); m.ratio = tris / sum(len(p.vertices) - 2 for p in me.polygons); bpy.ops.object.modifier_apply(modifier='d')
    bm = bmesh.new(); bm.from_mesh(o.data); bpy.data.objects.remove(o); n = len(K.PARTS); K.part(bm, PLASTER(), bevel=0)
    def around(z, pick=lambda v: True): q = [v for v in V if abs(v.z - z) < .015 and pick(v)]; x, y = ([min(v[i] for v in q), max(v[i] for v in q)] for i in (0, 1)); return (x[0] + x[1]) / 2, (y[0] + y[1]) / 2, (x[1] - x[0]) / 2, (y[1] - y[0]) / 2
    x, y, rx, ry = around(.03); q = lathe([(.98, 0), (1.10, .012), (1.14, .035), (1.10, .058), (.98, .07)], (0, 0, 0), PLASTER(), n=12); q.data.transform(Matrix.Translation((x, y, 0)) @ Matrix.Diagonal((rx, ry, 1, 1)))      # the hem
    for k in (-1, 0, 1):      # the three seams that make a hand a glove
        P = []
        for z in (.24, .33, .42):
            bx, by, bw, bd = around(z); hit = [v for v in V if abs(v.x - (bx + k * bw * .42)) < .015 and abs(v.z - z) < .02]; P.append((bx + k * bw * .42, max(v.y for v in hit) + .002, z))
        tube(P, .009, plain('seam', '#8d7f74', .05, 30, 0), 4)
    for i in range(rings): x, y, rx, ry = around(.74 + .075 * i, lambda v: v.z > .70); lathe([(rx * 1.02, -.018), (rx * 1.22, -.012), (rx * 1.22, .012), (rx * 1.02, .018)], (x, y, .74 + .075 * i), GOLD(), n=10); ball(x, y - rx * 1.25, .74 + .075 * i, .026, LAV(), 6, 4)
    return K.PARTS[n:]


def statues():
    """Foot and hand of each are two nodes with the same origin, so that the hand turns on its foot."""
    node('small_foot')      # a cotton reel of lavender thread
    lathe([(.15, 0), (.15, .03), (.105, .06)], (0, 0, 0), OAK(), n=14); lathe([(.10, .055), (.10, .20)], (0, 0, 0), LAV(), n=12); lathe([(.105, .195), (.145, .225), (.145, .255)], (0, 0, 0), OAK(), n=14); moved(K.PARTS[:], Matrix.Scale(1.35, 4))
    node('small_hand', (1, 0, 0)); moved(glove(420), T(0, 0, .335, s=.90))
    node('large_foot', (2.2, 0, 0)); k = .80      # an egg cup
    lathe([(a * k, b * k) for a, b in ((.26, 0), (.27, .03), (.16, .08), (.085, .15), (.085, .22), (.16, .28), (.25, .40), (.275, .52), (.24, .52), (.20, .44))], (0, 0, 0), LAV(), n=16)
    for z, r in ((.52, .258), (.018, .268)): ring(0, 0, z * k, r * k, .018 * k, GOLD(), 16, 4)
    lathe([(.092 * k, .165 * k), (.092 * k, .205 * k)], (0, 0, 0), GOLD(), n=12)
    node('large_hand', (3.4, 0, 0)); moved(glove(600, 1), T(0, 0, .37, s=1.10))
    node('large_hand_at_you', (5, 0, 0)); moved(glove(600, 1), T(0, .08, .37, rx=.50, s=1.10))
    node('huge_foot', (6.5, 0, 0)); z = 0      # a wedding cake, no wider than the pavement lets it be
    for r, h in ((.50, .36), (.40, .32), (.31, .28)):
        lathe([(r, z), (r, z + h - .03), (r - .03, z + h)], (0, 0, 0), PLASTER(), n=20); lathe([(r + .008, z + .05), (r + .008, z + .14)], (0, 0, 0), LAV(), n=20)
        for i in range(round(r * 26)): a = 2 * PI * i / round(r * 26); ball(r * math.cos(a), r * math.sin(a), z + h - .02, .046, GOLD() if i % 2 else WHITE(), 5, 3)
        z += h
    ring(0, 0, z, .36, .060, GOLD(), 16, 5)
    node('huge_hand', (9, 0, 0)); moved(glove(1100, 3), T(0, 0, z - .01, s=3.25))


# ---------------------------------------------------------------- taken: the gold stamp
def seal_picture(size=512):
    """A notary's gold star with the glove pressed into it."""
    V, F = hand(); V = np.array(V); F = np.array(F); k = size * .66; im = np.zeros((size, size), np.float32); deep = np.full((size, size), 1e9, np.float32); q = np.stack([size * .50 + (V[:, 0] - (V[:, 0].min() + V[:, 0].max()) / 2) * k, size * .845 - V[:, 2] * k, V[:, 1] * k], 1)
    nr = np.cross(V[F[:, 1]] - V[F[:, 0]], V[F[:, 2]] - V[F[:, 0]]); nr /= np.linalg.norm(nr, axis=1, keepdims=True) + 1e-9; nr *= np.where(nr[:, 1:2] > 0, -1, 1); sh = nr @ np.array([-.45, -.62, .64])
    for f, s in zip(F, sh):
        a, b, c = q[f]; X0, X1, Y0, Y1 = int(min(a[0], b[0], c[0])), int(max(a[0], b[0], c[0])) + 1, int(min(a[1], b[1], c[1])), int(max(a[1], b[1], c[1])) + 1; yy, xx = np.mgrid[Y0:Y1 + 1, X0:X1 + 1]; d = (b[1] - c[1]) * (a[0] - c[0]) + (c[0] - b[0]) * (a[1] - c[1])
        if abs(d) < 1e-9: continue
        u = ((b[1] - c[1]) * (xx - c[0]) + (c[0] - b[0]) * (yy - c[1])) / d; v = ((c[1] - a[1]) * (xx - c[0]) + (a[0] - c[0]) * (yy - c[1])) / d; w = 1 - u - v; z = u * a[2] + v * b[2] + w * c[2]; ok = (u >= -.01) & (v >= -.01) & (w >= -.01) & (z < deep[Y0:Y1 + 1, X0:X1 + 1])
        deep[Y0:Y1 + 1, X0:X1 + 1][ok] = z[ok]; im[Y0:Y1 + 1, X0:X1 + 1][ok] = s
    on = deep < 1e8; far = np.where(on, deep, deep[on].max() + 60); gy, gx = np.gradient(far); line = np.clip(np.hypot(gx, gy) / 9 - .35, 0, 1); from PIL import ImageFilter
    line = np.asarray(Image.fromarray((line * 255).astype(np.uint8)).filter(ImageFilter.MaxFilter(7)).filter(ImageFilter.GaussianBlur(1.2)), np.float32) / 255
    yy, xx = np.mgrid[0:size, 0:size]; r = np.hypot(xx - size / 2, yy - size / 2) / size; base = np.ones((size, size, 3), np.float32) * np.array([.93, .66, .14]); base *= (1 + .10 * np.cos(np.arctan2(yy - size / 2, xx - size / 2) * 16) * (r > .40))[..., None]
    dark = np.array([.46, .27, .03]); lite = np.array([1.0, .90, .52]); base[on] = (np.array([.86, .58, .10]) * (1 - np.clip(im, 0, 1)[..., None]) + lite * np.clip(im, 0, 1)[..., None])[on]; base = base * (1 - line[..., None]) + dark * line[..., None]
    for a, b in ((.385, .400), (.365, .371)): m = np.clip(np.minimum(r - a, b - r) * size + .5, 0, 1); base = base * (1 - m[..., None]) + dark * m[..., None]
    return Image.fromarray((np.clip(base, 0, 1) * 255).astype(np.uint8))


def stamp():
    """3.8 metres across and round its own middle."""
    r = .125; P = [((r if i % 2 == 0 else r * .88) * math.sin(PI * i / 16), (r if i % 2 == 0 else r * .88) * math.cos(PI * i / 16)) for i in range(32)]
    node('stamp'); bm = bmesh.new(); c = bm.verts.new((0, -.014, 0)); a = [bm.verts.new((x, -.012, z)) for x, z in P]; b = [bm.verts.new((x, 0, z)) for x, z in P]
    for i in range(32): bm.faces.new((c, a[i - 1], a[i])); bm.faces.new((a[i - 1], b[i - 1], b[i], a[i]))
    o = K.part(bm, picture('seal', seal_picture()), bevel=0, smooth=False); fit(o, -r, r, -r, r)
    if sum(p.normal.y * p.area for p in o.data.polygons) > 0: o.data.flip_normals()
    node('tails', (1.4, 0, 0))
    for s in (-1, 1): sheet([(s * .015, -.04), (s * .085, -.07), (s * .135, -.235), (s * .095, -.215), (s * .055, -.25)], (LAV,), .004)
    moved(K.PARTS, Matrix.Diagonal((3.8, 2, 3.8, 1)))


# ---------------------------------------------------------------- taken: queue here
def queue():
    """Pawns to hold the rope, a peg to hold the sign."""
    node('post'); lathe([(.075, 0), (.075, .025), (.045, .05), (.022, .12), (.020, .17), (.045, .19), (.022, .205)], (0, 0, 0), BRASS(), n=8); ball(0, 0, .245, .045, BRASS(), 8, 5)
    node('rope', (.8, 0, 0)); tube([(x * .6, 0, .185 - .075 * (1 - (2 * x - 1) ** 2)) for x in (0, .17, .34, .5, .66, .83, 1)], .024, VELVET(), 5)
    node('sign', (2.4, 0, 0)); n = len(K.PARTS)
    for s in (-1, 1): prism([(s * .012, .0), (s * .075, 0), (s * .062, .38), (s * .030, .46), (s * .010, .46)], .07, (0, -.035, 0), PLY(), bevel=0)
    ring(0, 0, 0, .062, .012, STEEL(), 10, 4).data.transform(T(0, 0, .30, rx=PI / 2, s=1))
    im = card(256, 180, '#fbf4e2', (), border='#8f7fe0'); w, h = .235, .33; fit(box((w * 2, .014, h), (0, 0, .42), picture('queue', im), bevel=0), -w, w, .42, .42 + h)
    fit(box((w * 2, .014, h), (0, .0145, .42), picture('queue', im), bevel=0), -w, w, .42, .42 + h, True); moved(K.PARTS[n:], Matrix.Scale(1.4, 4))


FILES = dict(cafe=(cafe, 512, .70), washing=(washing, 256, .70), band=(band, 256, .72), statues=(statues, 512, .62), stamp=(stamp, 256, .66), queue=(queue, 256, .68))      # pictures and how bright: the city's sun burns pale things to white
if __name__ == '__main__':
    n = sys.argv[1]; build(n, FILES[n][0], sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else FILES[n][1], 1, False, 2, FILES[n][2])
