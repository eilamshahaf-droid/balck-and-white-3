"""The sixteen things of the special plot, built out of household objects as large as houses: python3 plot_pieces.py <piece> <outdir> [pixels]
One unit here is four metres of the city (somebody stands .45 tall), so that the materials keep the grain of small things.
Front is -Y; the file is turned so that it is -Z in Godot."""
import sys, os
import numpy as np
import craft_kit as K
from craft_kit import *

PI = math.pi; TONE, SAT = .72, .92
def col(name, c, fibre=.10, scale=22, rub=.35, strength=.15): return plain(name, c, fibre, scale, strength, '#3a2a30', rub)
RED = lambda: col('red', '#d8402f'); WHITE = lambda: col('white', '#f4ecd8'); BLUE = lambda: col('blue', '#3f7fc4'); TEAL = lambda: col('teal', '#2fa39a'); YELLOW = lambda: col('yellow', '#f2bd35')
GREEN = lambda: col('green', '#4f9e4a'); PINK = lambda: col('pink', '#ee8fa4'); ORANGE = lambda: col('orange', '#ee7d32'); PURPLE = lambda: col('purple', '#7a5bb0'); DARK = lambda: col('dark', '#3a3440'); SKY = lambda: col('sky', '#8fd0ea')
WATER = lambda: plain('water', '#3fb4e0', .16, 5, .05, '#17608f'); STEEL = lambda: plain('steel', '#b9c2c9', .16, 30, .1, '#3a3f4a', .5); BRASS = lambda: plain('brass', '#d9a63c', .16, 24, .1, '#4a3210', .6)
CARD = lambda: plain('card', '#c99a62', .22, 50, .2, '#4a3018', .3); CORK = lambda: plain('cork', '#b98350', .5, 45, .5, '#4a2c14'); SKIN = lambda: plain('skin', '#e6ae84', .14, 60, .2, '#7a4a30', .2); PAD = lambda: plain('pad', '#f3dcc4', .2, 70, .3, '#8a5a40')
OAK = lambda: wood('oak', '#a86f3a', '#e0ad6c', .3); PLY = lambda: wood('ply', '#c79a5c', '#efcf98', .25); SPONGE = lambda: plain('sponge', '#5fb04a', .55, 40, .8, '#1f4a20'); SOIL = lambda: plain('soil', '#6b4630', .6, 40, .8, '#2a1810')


def turned(o, mat, f):
    """Paints the faces of a part that f picks (by the middle of the face) with a second material."""
    o.data.materials.append(mat)
    for p in o.data.polygons:
        if f(p.center): p.material_index = 1
    return o
def gores(prof, loc, a, b, n=16, k=2, flute=0.0, rot=(0, 0, 0)):
    """A turned shape in stripes, k faces to a stripe; flute pushes every second edge in, as a paper case has."""
    bm = bmesh.new(); rs = [[bm.verts.new((r * (1 - flute * (i % 2)) * math.cos(2 * PI * i / n), r * (1 - flute * (i % 2)) * math.sin(2 * PI * i / n), z)) for i in range(n)] for r, z in prof]
    for p, q in zip(rs, rs[1:]):
        for i in range(n): bm.faces.new((p[i], p[(i + 1) % n], q[(i + 1) % n], q[i]))
    bm.faces.new(rs[0][::-1]); bm.faces.new(rs[-1]); o = part(bm, a, (0, 0, 0), (0, 0, 0), None, 0, smooth=not flute)
    if b: turned(o, b, lambda c: int((math.atan2(c.y, c.x) % (2 * PI)) / (2 * PI) * n / k + 1e-4) % 2)
    o.data.transform(Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4()); return o
def pencil(loc, l, mat, rot=(0, 0, 0), r=.028, tip=True):
    M = Matrix.Translation(Vector(loc)) @ Euler(rot).to_matrix().to_4x4(); a = [K.lathe([(r, 0), (r, l)], (0, 0, 0), mat, n=6)]
    if tip: a += [K.lathe([(r, l), (r * .36, l + r * 2.2)], (0, 0, 0), PLY(), n=6), K.lathe([(r * .36, l + r * 2.2), (.002, l + r * 3.2)], (0, 0, 0), DARK(), n=6)]
    for o in a: o.data.transform(M)
def match(p, l, rot=(0, 0, 0), head=RED):
    M = Matrix.Translation(Vector(p)) @ Euler(rot).to_matrix().to_4x4()
    for o in (box((.028, .028, l), (0, 0, 0), PLY(), bevel=0), lathe([(.012, 0), (.026, .02), (.026, .045), (.008, .065)], (0, 0, l - .01), head(), n=8)): o.data.transform(M)
def button(x, y, z, r, mat, rot=(0, 0, 0), holes=True):
    M = Matrix.Translation(Vector((x, y, z))) @ Euler(rot).to_matrix().to_4x4(); a = [lathe([(r * .9, 0), (r, r * .1), (r * .95, r * .26), (r * .76, r * .26), (r * .68, r * .16)], (0, 0, 0), mat, n=14)]
    if holes: a += [lathe([(r * .11, r * .1), (r * .11, r * .175)], (sx * r * .24, sy * r * .24, 0), DARK(), n=6) for sx in (-1, 1) for sy in (-1, 1)]
    for o in a: o.data.transform(M)
def pin(x, y, z, r, mat, up=.0): lathe([(r * .35, 0), (r * .35, up + r * .4)], (x, y, z), STEEL(), n=6); ball(x, y, z + up + r, r, mat)
def ball(x, y, z, r, mat, n=12, m=7, sq=1.0): return lathe([(max(.004, r * math.sin(PI * i / m)), -r * sq * math.cos(PI * i / m)) for i in range(m + 1)], (x, y, z), mat, n=n)
def plaster(x, y, z, l, w, a=0, tilt=(0, 0), mat=None):
    """A sticking plaster lying along its own y."""
    M = Matrix.Translation(Vector((x, y, z))) @ Euler((tilt[0], tilt[1], a)).to_matrix().to_4x4(); r = w / 2; pts = [(r * math.cos(t), l / 2 - r + r * math.sin(t)) for t in [PI * i / 5 for i in range(6)]]; pts += [(-px, -py) for px, py in pts]
    bm = bmesh.new(); lo = [bm.verts.new((px, py, 0)) for px, py in pts]; hi = [bm.verts.new((px, py, .016)) for px, py in pts]; bm.faces.new(lo[::-1]); bm.faces.new(hi)
    for i in range(len(pts)): j = (i + 1) % len(pts); bm.faces.new((lo[i], lo[j], hi[j], hi[i]))
    a = [part(bm, mat or SKIN(), bevel=0), box((w * .84, l * .34, .014), (0, 0, .014), PAD(), bevel=.004)]
    for o in a: o.data.transform(M)
def door(x, y, z, w=.20, h=.46, mat=None, frame=None): box((w + .05, .03, h + .03), (x, y, z), (frame or WHITE)(), bevel=.006); box((w, .03, h), (x, y - .012, z), (mat or RED)(), bevel=.008); ball(x + w * .3, y - .035, z + h * .45, .016, BRASS(), 6, 4)
def window(x, y, z, w, h, frame=None, rot=0):
    M = Matrix.Translation(Vector((x, y, z))) @ Euler((0, 0, rot)).to_matrix().to_4x4()
    for o in (box((w + .045, .026, h + .045), (0, 0, -.022), (frame or WHITE)(), bevel=.006), box((w, .026, h), (0, -.008, 0), SKY(), bevel=0), box((.016, .03, h), (0, -.012, 0), (frame or WHITE)(), bevel=0)): o.data.transform(M)
def awning(x, y, z, w, d, drop, a, b, k=6):
    """Stripes that hang from a wall forward."""
    for i in range(k):
        x0 = x - w / 2 + w * i / k; m = (a, b)[i % 2]()
        bm = bmesh.new(); s = [(y, z), (y - d, z - drop), (y - d, z - drop - .05), (y - d + .018, z - drop - .05), (y - d + .018, z - drop - .012), (y, z - .02)]
        f = [bm.verts.new((x0, p, q)) for p, q in s]; g = [bm.verts.new((x0 + w / k, p, q)) for p, q in s]; bm.faces.new(f); bm.faces.new(g[::-1])
        for j in range(6): bm.faces.new((f[j], g[j], g[(j + 1) % 6], f[(j + 1) % 6]))
        part(bm, m, bevel=0, smooth=False)
def ring(cx, cy, z, r, t, mat, n=16, m=6, rot=None, sx=1.0):
    o = tube([(cx + sx * r * math.cos(2 * PI * i / n), cy + r * math.sin(2 * PI * i / n), z) for i in range(n + 1)], t, mat, m); return o
def oval(prof, loc, mat, sx, n=24):
    """A dish: (radius, height), stretched along x."""
    o = lathe(prof, (0, 0, 0), mat, n=n); o.data.transform(Matrix.Translation(Vector(loc)) @ Matrix.Diagonal((sx, 1, 1, 1))); return o


# ---------------------------------------------------------------- park
def pond():
    """An enamel pie dish of water with a rubber duck, a button for a lily pad and a paper boat."""
    k = 1.34; oval([(.33, 0), (.36, .02), (.40, .20), (.425, .20), (.425, .225), (.385, .225), (.362, .17)], (0, 0, 0), WHITE(), k); ring(0, 0, .222, .412, .022, BLUE(), 24, 6, sx=k); oval([(.36, .12), (.366, .178)], (0, 0, 0), WATER(), k)
    y = YELLOW(); D = lambda o: o.data.transform(Matrix.Translation((.10, .04, .165)) @ Euler((0, 0, .35)).to_matrix().to_4x4())
    b = ball(0, 0, .10, .20, y, 14, 8, .68); b.data.transform(Matrix.Diagonal((1.22, .92, 1, 1))); D(b); D(ball(-.17, 0, .30, .135, y, 14, 8)); D(box((.11, .10, .035), (-.315, 0, .265), ORANGE(), bevel=.014))
    for q in (-1, 1): D(ball(-.255, q * .078, .345, .022, DARK(), 6, 4)); w = ball(0, 0, 0, .11, y, 10, 6, .8); w.data.transform(Matrix.Translation((.04, q * .15, .13)) @ Matrix.Diagonal((1.2, .45, 1, 1))); D(w)
    D(prism([(0, 0), (.13, .13), (-.05, .17)], .09, (.15, -.045, .10), y, bevel=.015))
    button(-.36, .13, .174, .125, GREEN(), (0, 0, .4)); lathe([(.030, 0), (.075, .035), (.08, .07), (.03, .075)], (-.36, .13, .20), PINK(), n=8)
    bm = bmesh.new(); P = [bm.verts.new((a * 1.35, b * 1.5, c * 1.5)) for a, b, c in ((-.13, 0, .10), (.13, 0, .10), (0, -.05, .085), (0, .05, .085), (-.06, 0, 0), (.06, 0, 0), (0, 0, .17))]
    for f in ((0, 2, 4), (2, 5, 4), (2, 1, 5), (0, 4, 3), (3, 4, 5), (3, 5, 1), (0, 6, 2), (2, 6, 1), (0, 3, 6), (3, 1, 6)): bm.faces.new([P[i] for i in f])
    part(bm, WHITE(), (-.22, -.19, .165), (0, 0, .35), bevel=0, smooth=False)


def bandstand():
    """A cotton reel's end for a floor, pencils for columns, a paper cake case for a roof."""
    lathe([(.41, 0), (.42, .02), (.42, .07), (.39, .10)], (0, 0, 0), OAK(), n=20, bevel=.0); lathe([(.35, .10), (.35, .125)], (0, 0, 0), PLY(), n=20); box((.26, .16, .05), (0, -.45, 0), PLY(), bevel=.008)
    for i in range(6): a = PI / 6 + i * PI / 3; pencil((.32 * math.cos(a), .32 * math.sin(a), .11), .58, (RED, YELLOW, BLUE)[i % 3](), r=.027, tip=False)
    gores([(.46, .64), (.47, .66), (.27, .90), (.10, .94), (.03, .95)], (0, 0, 0), TEAL(), None, 32, 2, .09); pin(0, 0, .95, .055, RED(), .05)
    lathe([(.10, 0), (.10, .13), (.092, .14)], (.03, .06, .125), RED(), n=12); lathe([(.105, .13), (.105, .15)], (.03, .06, .125), WHITE(), n=12)      # a drum
    lathe([(.02, 0), (.022, .16), (.04, .20), (.075, .24)], (-.13, -.05, .20), BRASS(), (-.9, -.4, 0), 10)


def playground():
    """A ruler bent into a slide, a matchbox on pencils, paper clips for swings."""
    x = -.30
    for sx in (-1, 1):
        for sy in (-1, 1): pencil((x + sx * .13, .12 + sy * .13, 0), .74 if 0 else .36, BLUE(), r=.024, tip=False)
    box((.34, .34, .04), (x, .12, .36), PLY(), bevel=.008)
    for sx in (-1, 1): box((.03, .34, .30), (x + sx * .155, .12, .40), RED(), bevel=.008)
    box((.34, .03, .13), (x, .275, .40), WHITE(), bevel=.008)
    for s in (-1, 1): bm_roof(x, .12, .70, .42, .42, .20, s, YELLOW())
    L = K_curve([(-.05, .38), (-.25, .24), (-.41, .06), (-.52, .035)], 9); bm = bmesh.new(); W = .115      # the slide: a yellow ruler with turned-up edges
    rs = [[bm.verts.new((x + px, y, z + pz)) for px, pz in ((-W, .05), (-W, 0), (W, 0), (W, .05), (W - .02, .05), (W - .02, .022), (-W + .02, .022), (-W + .02, .05))] for y, z in L]
    for a, b in zip(rs, rs[1:]):
        for i in range(8): bm.faces.new((a[i], a[(i + 1) % 8], b[(i + 1) % 8], b[i]))
    bm.faces.new(rs[0][::-1]); bm.faces.new(rs[-1]); part(bm, YELLOW(), bevel=0)
    for k in range(5): match((x - .20, .02 + 0 * k, .05 + k * .07), .0 + .20, (0, PI / 2, PI / 2)) if 0 else None
    r = RED(); y0 = -.02
    for sx in (.02, .54):
        for s in (-1, 1): tube([(sx, y0 + s * .17, 0), (sx, y0 + s * .012, .56)], .021, WHITE(), 8)
        ball(sx, y0, .565, .034, r, 8, 5)
    tube([(.0, y0, .56), (.56, y0, .56)], .023, r, 8)
    for i, (sx, a) in enumerate(((.16, .42), (.40, -.30))):
        c, s = math.cos(a), math.sin(a); f = lambda px, pz: (sx + px, y0 + (-pz) * s, .555 - (-pz) * c)
        tube([f(-.055, 0), f(-.055, -.36), f(-.04, -.385), f(.04, -.385), f(.055, -.36), f(.055, 0)], .010, STEEL(), 5); q = f(0, -.375); box((.13, .085, .022), (q[0], q[1], q[2] - .005), (BLUE, TEAL)[i](), (-a, 0, 0), .006)
    lathe([(.10, 0), (.115, .015), (.115, .05), (.095, .06)], (.28, -.34, 0), ORANGE(), n=16); lathe([(.09, .05), (.03, .075), (.008, .08)], (.28, -.34, 0), PLY(), n=12)      # a bottle cap of sand


def bm_roof(x, y, z, w, d, h, s, mat):
    """One half of a folded card roof, ridge along y."""
    t = .022; bm = bmesh.new(); q = [(0, h), (s * w / 2, 0), (s * w / 2, -t), (0, h - t * 1.6)]; f = [bm.verts.new((px, -d / 2, pz)) for px, pz in q]; b = [bm.verts.new((px, d / 2, pz)) for px, pz in q]; bm.faces.new(f); bm.faces.new(b[::-1])
    for i in range(4): bm.faces.new((f[i], b[i], b[(i + 1) % 4], f[(i + 1) % 4]))
    part(bm, mat, (x, y, z), bevel=0, smooth=False)
def K_curve(P, n):
    P = [Vector(p) for p in P]; out = []
    for i in range(n + 1):
        t = i / n; Q = P
        while len(Q) > 1: Q = [a.lerp(b, t) for a, b in zip(Q, Q[1:])]
        out.append(tuple(Q[0]))
    return out


def umbrella(x, y, z, r, h, a, b, n=12):
    """A cocktail umbrella: folded paper on a stick."""
    lathe([(.012, 0), (.012, h)], (x, y, z), PLY(), n=6); gores([(r, h - r * .42), (r * 1.01, h - r * .39), (r * .52, h - r * .12), (.015, h)], (x, y, z), a(), b(), n, 2 if n > 8 else 1); ball(x, y, z + h + .012, .022, RED() if a is not RED else YELLOW(), 8, 5)


def kiosk():
    """A paper cup that sells drinks, under a cocktail umbrella; bottle caps for tables."""
    gores([(.215, 0), (.22, .012), (.27, .52), (.285, .525), (.285, .55), (.25, .55)], (0, .10, 0), RED(), WHITE(), 24, 2)
    lathe([(.30, .0), (.30, .02), (.27, .035), (.265, .06), (.05, .06)], (0, .10, .545), WHITE(), n=20)
    box((.30, .10, .20), (0, -.115, .24), DARK(), bevel=.01); box((.40, .15, .03), (0, -.18, .21), PLY(), bevel=.008)
    for bx, m in ((-.12, GREEN), (-.05, ORANGE), (.10, YELLOW)): lathe([(.022, 0), (.022, .05), (.009, .07), (.009, .09)], (bx, -.17, .24), m(), n=8)
    umbrella(0, .10, .58, .40, .42, YELLOW, RED, 16)
    for tx, ty, a, b in ((-.40, -.22, BLUE, WHITE), (.40, -.24, TEAL, WHITE)):
        gores([(.105, .13), (.115, .135), (.10, .17), (.085, .175)], (tx, ty, 0), STEEL(), None, 20, 1, .09); lathe([(.06, 0), (.02, .02), (.02, .14)], (tx, ty, 0), CORK(), n=8); umbrella(tx, ty, .16, .17, .30, a, b, 12)


# ---------------------------------------------------------------- mall
def corner_store():
    """A milk carton with a door and an awning."""
    w, d, h = .62, .62, .72; y = .08; box((w, d, h), (0, y, 0), WHITE(), bevel=.012); box((w + .006, d + .006, .15), (0, y, .57), BLUE(), bevel=.012); box((w + .006, d + .006, .05), (0, y, 0), BLUE(), bevel=.01)
    bm = bmesh.new(); q = [(-w / 2, 0), (w / 2, 0), (.012, .26), (.012, .36), (-.012, .36), (-.012, .26)]; f = [bm.verts.new((-w / 2 + .004, y + a, h + b)) for a, b in q]; g = [bm.verts.new((w / 2 - .004, y + a, h + b)) for a, b in q]; bm.faces.new(f); bm.faces.new(g[::-1])
    for i in range(6): bm.faces.new((f[i], g[i], g[(i + 1) % 6], f[(i + 1) % 6]))
    o = part(bm, WHITE(), bevel=.006, smooth=False); turned(o, BLUE(), lambda c: c.z > h + .25)
    fy = y - d / 2; door(-.16, fy - .004, 0, .18, .40, RED); window(.12, fy - .006, .13, .26, .24)
    for i, m in enumerate((ORANGE, GREEN, RED)): ball(.03 + i * .09, fy - .05, .13, .034, m(), 8, 5)
    box((.32, .08, .09), (.12, fy - .05, 0), OAK(), bevel=.008); awning(0, fy, .55, .68, .20, .10, RED, WHITE, 8)
    lathe([(.10, 0), (.10, .012)], (.0, y - .16, h + .165), RED(), (.695, 0, 0), 16); ball(.0, y - .175, h + .185, .035, YELLOW(), 8, 5, .6)
    window(w / 2 + .006, y + .02, .20, .24, .24, rot=PI / 2); lathe([(.09, 0), (.10, .20), (.085, .20)], (.46, -.20, 0), STEEL(), n=12); ball(.46, -.20, .25, .10, SPONGE(), 10, 6)


def fountain():
    """A china cake stand, its water falling from plate to plate."""
    w = WHITE(); wa = WATER(); lathe([(.36, 0), (.40, .02), (.42, .15), (.40, .16), (.37, .12)], (0, 0, 0), w, n=24); ring(0, 0, .155, .408, .018, RED(), 24, 6); lathe([(.375, .08), (.374, .122)], (0, 0, 0), wa, n=24)
    lathe([(.15, .10), (.10, .16), (.055, .22), (.05, .34), (.09, .40), (.25, .44), (.27, .475), (.245, .48), (.20, .455)], (0, 0, 0), w, n=20); ring(0, 0, .476, .258, .014, RED(), 20, 5); lathe([(.235, .44), (.233, .468)], (0, 0, 0), wa, n=20)
    lathe([(.07, .45), (.04, .50), (.04, .60), (.07, .64), (.14, .66), (.155, .685), (.135, .69)], (0, 0, 0), w, n=16); lathe([(.13, .66), (.128, .684)], (0, 0, 0), wa, n=14)
    for i in range(9): ball(0 if i > 7 else .075 * math.cos(i * PI / 4), 0 if i > 7 else .075 * math.sin(i * PI / 4), .80 if i > 7 else .725, .075 if i > 7 else .045, SKY(), 8, 5)      # it bubbles up
    for r0, z0, r1, z1, n, t in ((.265, .47, .335, .125, 10, .017), (.145, .68, .19, .465, 6, .014)):
        for i in range(n):
            a = i * 2 * PI / n + .3; c, q = math.cos(a), math.sin(a); d = r1 - r0
            tube([(x * c, x * q, z) for x, z in ((r0 - .03, z0), (r0 + d * .25, z0 + .02), (r0 + d * .65, z0 - .05), (r0 + d * .92, (z0 + z1) / 2), (r1, z1))], t, SKY(), 5); ball(r1 * c, r1 * q, z1, t * 1.9, WHITE(), 6, 3, .5)


def bow(x, y, z, r, mat, a=0):
    for s in (-1, 1):
        o = tube([(0, 0, .02), (s * r * .5, -.02, r * .52), (s * r, 0, r * .34), (s * r * .9, .02, .03), (0, 0, .015)], r * .17, mat, 6); o.data.transform(Matrix.Translation(Vector((x, y, z))) @ Euler((0, 0, a)).to_matrix().to_4x4())
    ball(x, y, z + .03, r * .26, mat, 8, 5)


def department_store():
    """Presents piled into a shop of three floors."""
    y = .06; T = [(1.02, .66, .42, 0, BLUE, YELLOW), (.76, .52, .34, .47, PINK, WHITE), (.48, .38, .24, .86, YELLOW, RED)]
    for w, d, h, z, m, r in T:
        box((w, d, h), (0, y, z), m(), bevel=.01); box((w + .035, d + .035, .07), (0, y, z + h - .02), m(), bevel=.012)
        for s in (-1, 1): box((.075, d + .075, h + .070), (s * w * .34, y, z), r(), bevel=0)
        n = 3 if w > .9 else 1 if w > .6 else 0
        for i in range(n):
            x = (i - (n - 1) / 2) * w * .22
            if z or i != 1: window(x, y - d / 2 - .004, z + .09, w * .15 if n > 1 else .30, h * .5)
        for s in (-1, 1): window(s * (w / 2 + .004), y, z + .09, d * .42, h * .46, rot=s * PI / 2)
    door(0, y - .334, 0, .19, .30, RED); awning(0, y - .33, .385, .50, .15, .06, RED, WHITE, 6); bow(0, y, 1.12, .20, RED())


def ice_cream_stand():
    """A paper tub with a hatch and three scoops on top."""
    gores([(.27, 0), (.275, .012), (.345, .46), (.36, .465), (.36, .50), (.32, .50)], (0, .06, 0), PINK(), WHITE(), 24, 2)
    for x, y, z, r, m in ((-.15, -.03, .60, .20, lambda: col('vanilla', '#fbe6ad', .2, 30)), (.16, -.02, .60, .20, lambda: col('straw', '#f07f93', .2, 30)), (0, .20, .62, .20, lambda: col('mint', '#8fdcc0', .2, 30)), (0, .04, .82, .185, lambda: col('choc', '#8a5236', .2, 30))): ball(x, y, z, r, m(), 14, 8, .92); 
    ball(0, .04, 1.03, .06, RED(), 10, 6); tube([(0, .04, 1.07), (.03, .04, 1.13), (.075, .03, 1.16)], .008, GREEN(), 5)
    o = lathe([(.05, 0), (.05, .42)], (.15, .20, .62), PLY(), (-.25, .5, 0), 10); turned(o, OAK(), lambda c: int(c.z * 40) % 2 == 0)
    box((.32, .10, .20), (0, -.255, .20), DARK(), bevel=.01); box((.42, .15, .03), (0, -.31, .17), PLY(), bevel=.008); awning(0, -.27, .47, .44, .16, .07, TEAL, WHITE, 6)
    for x, m in ((-.10, PINK), (0, YELLOW), (.10, WHITE)): lathe([(.006, 0), (.028, .07)], (x, -.32, .20), OAK(), n=8); ball(x, -.32, .285, .034, m(), 8, 5)
    for x, y in ((-.44, -.22), (.45, -.18)): lathe([(.07, 0), (.078, .03), (.078, .10), (.06, .12)], (x, y, 0), CORK(), n=12)      # cork stools


# ---------------------------------------------------------------- health centre
def pool():
    """A sardine tin of water, its lid rolled back, a lolly stick to dive from."""
    W, D = 1.02, .62
    def rr(w, d, r, z, k=5): return [(sx * (w / 2 - r) + r * math.cos(a), sy * (d / 2 - r) + r * math.sin(a), z) for sx, sy, a0 in ((1, 1, 0), (-1, 1, PI / 2), (-1, -1, PI), (1, -1, 1.5 * PI)) for a in [a0 + PI / 2 * i / k for i in range(k + 1)]]
    def shell(L, mat, cap=True):
        bm = bmesh.new(); vs = [[bm.verts.new(p) for p in r] for r in L]; n = len(vs[0])
        for a, b in zip(vs, vs[1:]):
            for i in range(n): bm.faces.new((a[i], a[(i + 1) % n], b[(i + 1) % n], b[i]))
        bm.faces.new(vs[0][::-1]); bm.faces.new(vs[-1]); return part(bm, mat, bevel=0)
    shell([rr(W - .04, D - .04, .13, 0), rr(W, D, .15, .02), rr(W, D, .15, .15), rr(W + .035, D + .035, .165, .16), rr(W + .035, D + .035, .165, .185), rr(W - .03, D - .03, .135, .185), rr(W - .035, D - .035, .13, .13)], STEEL()); shell([rr(W - .034, D - .034, .13, .11), rr(W - .036, D - .036, .13, .148)], WATER())
    box((W * .93, .10, .0), (0, 0, 0), RED(), bevel=0) if 0 else None
    for y in (-.10, .10):
        for i in range(11): ball(-.36 + i * .072, y, .152, .019, (RED, WHITE)[i % 2](), 6, 4)
    lid = STEEL(); P = [(W / 2 - .02 - .0, .185)]; R0 = .085; cx, cz = W / 2 + .01, .285; path = [(W / 2 - .06, .19)] + [(cx + (R0 - i * .0035) * math.cos(a), cz + (R0 - i * .0035) * math.sin(a)) for i, a in enumerate([-PI / 2 + i * PI / 6 for i in range(17)])]      # the rolled lid
    bm = bmesh.new(); t = .012; hw = D / 2 - .06; f = []
    for i, (x, z) in enumerate(path):
        q = path[min(i + 1, len(path) - 1)]; p = path[max(i - 1, 0)]; dx, dz = q[0] - p[0], q[1] - p[1]; l = math.hypot(dx, dz); nx, nz = -dz / l * t, dx / l * t; f.append([bm.verts.new(v) for v in ((x, -hw, z), (x, hw, z), (x + nx, hw, z + nz), (x + nx, -hw, z + nz))])
    for a, b in zip(f, f[1:]):
        for i in range(4): bm.faces.new((a[i], a[(i + 1) % 4], b[(i + 1) % 4], b[i]))
    bm.faces.new(f[0][::-1]); bm.faces.new(f[-1]); o = part(bm, ORANGE(), bevel=0); tube([(cx, -hw - .05, cz), (cx, -hw - .10, cz), (cx, -hw - .115, cz + .10), (cx, -hw - .115, cz + .14)], .014, STEEL(), 6); ring(cx, 0, 0, .05, .013, STEEL(), 10, 5).data.transform(Matrix.Translation((cx, -hw - .115, cz + .17)) @ Euler((PI / 2, 0, 0)).to_matrix().to_4x4() @ Matrix.Translation((-cx, 0, 0)))
    box((.36, .10, .022), (-.46, 0, .27), PLY(), bevel=.006); box((.07, .14, .28), (-.565, 0, 0), RED(), bevel=.01); 
    o = ring(.17, .19, .165, .075, .032, WHITE(), 16, 8); turned(o, RED(), lambda c: int((math.atan2(c.y - .19, c.x - .17) % (2 * PI)) / (2 * PI) * 8) % 2 == 0); button(-.15, -.20, .15, .06, YELLOW())
    [match((-.30 + .03 * 0, -D / 2 - .035, .02 + k * 0), .24, (0, 0, 0), lambda: BLUE()) for k in range(1)] if 0 else None
    for s in (-1, 1): tube([(.05 + s * .045, -.24, .13), (.05 + s * .045, -.26, .26), (.05 + s * .045, -.33, .27), (.05 + s * .045, -.37, .16), (.05 + s * .045, -.37, 0)], .011, WHITE(), 5)
    for z in (.06, .12): box((.09, .02, .016), (.05, -.37, z), WHITE(), bevel=0)


def clinic():
    """A first-aid tin with its lid as a roof, two crossed plasters for a sign, a thermometer beside the door."""
    y = .08; w, d, h = .86, .56, .56; box((w, d, h), (0, y, 0), WHITE(), bevel=.05, seg=3); box((w + .03, d + .03, .17), (0, y, h - .03), TEAL(), bevel=.045, seg=3); box((w + .012, d + .012, .06), (0, y, 0), TEAL(), bevel=.02)
    z = h + .14; plaster(0, y, z, .50, .15, PI / 4); plaster(0, y, z + .016, .50, .15, -PI / 4); f = y - d / 2
    door(0, f - .004, 0, .22, .36, TEAL); [window(s * .27, f - .006, .20, .17, .17) for s in (-1, 1)]
    for s in (-1, 1): plaster(s * .27, f - .012, .455, .15, .045, PI / 2 if 0 else 0, (PI / 2, 0)) if 0 else None
    for s in (-1, 1): box((.055, .03, .055), (s * (w / 2 - .20), f - .02, h - .02), BRASS(), bevel=.008)
    lathe([(.035, 0), (.06, .03), (.06, .08), (.032, .12), (.032, .86), (.012, .90)], (.50, -.16, 0), SKY(), n=12); lathe([(.045, .03), (.063, .055), (.045, .09)], (.50, -.16, 0), RED(), n=12); box((.022, .02, .42), (.50, -.187, .10), RED(), bevel=0); [box((.026, .012, .010), (.512, -.194, .20 + i * .10), DARK(), bevel=0) for i in range(6)]
    for x, m, a in ((-.47, RED, .3), (-.37, YELLOW, -.5)):      # two capsules to sit on
        o = tube([(-.09, 0, 0), (-.075, 0, 0), (.0, 0, 0), (.075, 0, 0), (.09, 0, 0)], .05, m(), 10); turned(o, WHITE(), lambda c: c.x > 0); o.data.transform(Matrix.Translation((x, -.30 + (x + .47) * .8, .05)) @ Euler((0, 0, a)).to_matrix().to_4x4())


def mat_plaster(x, y, mat, a):
    """A thick plaster to lie on, its far end curled up."""
    w, l, t = .225, .56, .030; L = [(-l / 2, .55, 0), (-l / 2 + .03, .82, 0), (-l / 2 + .08, 1, 0), (l / 2 - .16, 1, 0), (l / 2 - .08, 1, .012), (l / 2 - .02, .84, .05), (l / 2 + .005, .55, .085)]; bm = bmesh.new()
    R4 = [[bm.verts.new((q * w / 2 * k, py, z + h)) for q, h in ((-1, 0), (1, 0), (1, t), (-1, t))] for py, k, z in L]
    for p, q in zip(R4, R4[1:]):
        for i in range(4): bm.faces.new((p[i], p[(i + 1) % 4], q[(i + 1) % 4], q[i]))
    bm.faces.new(R4[0][::-1]); bm.faces.new(R4[-1]); o = [part(bm, mat, bevel=0), box((w * .86, l * .36, .018), (0, -.02, t - .002), PAD(), bevel=.006)]
    for b in o: b.data.transform(Matrix.Translation((x, y, 0)) @ Euler((0, 0, a)).to_matrix().to_4x4())
def yoga_lawn():
    """Sticking plasters for mats, a pom-pom to roll on, a coin for a gong."""
    for i in range(4): mat_plaster((i - 1.5) * .275, -.13 + .05 * (i % 2), (SKIN(), BLUE(), PINK(), YELLOW())[i], .06 * (i % 3 - 1))
    x, y = .12, .33; [box((.045, .045, .72), (x + q * .25, y, 0), RED(), bevel=.005) for q in (-1, 1)]; box((.68, .06, .045), (x, y, .72), RED(), bevel=.006); box((.58, .045, .035), (x, y, .62), RED(), bevel=.005)
    lathe([(.19, 0), (.20, .008), (.20, .032), (.18, .040), (.03, .034)], (x, y + .018, .36), BRASS(), (PI / 2, 0, 0), 20); [tube([(x + q * .10, y, .63), (x + q * .10, y, .52)], .009, WHITE(), 4) for q in (-1, 1)]
    ball(-.36, .30, .14, .14, PURPLE(), 14, 8); ball(.48, .22, .075, .075, ORANGE(), 10, 6)


def cup(x, y, r, h, mat, a, saucer, tea=WATER):
    lathe([(r * 1.15, 0), (r * 1.5, .035), (r * 1.52, .05), (r * 1.1, .03), (r * .4, .025)], (x, y, 0), saucer, n=18); lathe([(r * .55, .02), (r * .62, .05), (r * .92, h * .5), (r, h), (r * .92, h), (r * .88, h * .86)], (x, y, 0), mat, n=18); lathe([(r * .85, h * .7), (r * .90, h * .9)], (x, y, 0), tea(), n=18)
    c, s = math.cos(a), math.sin(a); tube([(x + c * q * r, y + s * q * r, z * h) for q, z in ((.90, .86), (1.22, .90), (1.42, .68), (1.22, .42), (.82, .36))], .022, mat, 6)


def hot_tubs():
    """Teacups to sit in, sugar lumps to climb by, cotton wool for steam."""
    cup(-.27, .06, .215, .30, RED(), 2.6, WHITE()); cup(.29, .13, .195, .27, TEAL(), .5, WHITE()); cup(.13, -.25, .15, .20, YELLOW(), -.5, WHITE())
    s = plain('sugar', '#fffaf0', .1, 90, .6, '#a89a88'); [box((.085, .085, .075), p, s, (0, 0, a), .008) for *p, a in ((-.20, -.23, .03, .1), (-.18, -.32, 0, .4), (-.10, -.36, 0, -.2), (-.21, -.23, 0, .1))]
    w = plain('wool', '#ffffff', .1, 30, .6, '#b9c6d2')
    for x, y, z, r in ((-.30, .10, .36, .085), (-.21, .05, .42, .06), (-.29, .04, .47, .045), (.30, .15, .36, .075), (.23, .11, .44, .055), (.14, -.24, .28, .055)): ball(x, y, z, r, w, 9, 6, .85)
    tube([(.40, .02, .27), (.44, -.02, .28), (.46, -.05, .18), (.47, -.07, .10)], .007, WHITE(), 4); box((.075, .010, .085), (.475, -.08, .03), YELLOW(), (0, 0, .5), .002)      # a tea bag's label


# ---------------------------------------------------------------- school
def classroom():
    """An exercise book, face down, for a roof; pencils hold up the porch."""
    y = .08; w, d, h = .96, .50, .50; box((w, d, h), (0, y, 0), YELLOW(), bevel=.01); box((w + .02, d + .02, .06), (0, y, 0), RED(), bevel=.01); bl = BLUE(); pg = WHITE()
    bm = bmesh.new(); q = [(-d / 2, h), (d / 2, h), (0, h + .27)]; f = [bm.verts.new((-w / 2, y + a, b)) for a, b in q]; g = [bm.verts.new((w / 2, y + a, b)) for a, b in q]; bm.faces.new(f); bm.faces.new(g[::-1])
    for i in range(3): bm.faces.new((f[i], g[i], g[(i + 1) % 3], f[(i + 1) % 3]))
    part(bm, YELLOW(), bevel=0, smooth=False); a = math.atan2(.27, d / 2); L = .375
    for s in (-1, 1):
        for t, off, m, k in ((.085, .010, pg, .035), (.028, .093, bl, 0)):
            o = box((w + .20 - k * 2, L + .045 - k, t), (0, -(L + .045) / 2 + k / 2, off), m, bevel=.005); o.data.transform(Matrix.Translation((0, y, h + .27)) @ Euler((0, 0, 0 if s < 0 else PI)).to_matrix().to_4x4() @ Euler((a, 0, 0)).to_matrix().to_4x4())
    tube([(-w / 2 - .103, y, h + .372), (w / 2 + .103, y, h + .372)], .062, RED(), 10)
    for ww, dd, q, m in ((.42, .20, .008, WHITE), (.32, .018, .011, RED), (.32, .018, .0111, BLUE)):
        o = box((ww, dd, q), (0, -.20 - (.03 if m is RED else -.03 if m is BLUE else 0), .1205), m(), bevel=0); o.data.transform(Matrix.Translation((.22, y, h + .27)) @ Euler((a, 0, 0)).to_matrix().to_4x4())
    f = y - d / 2; door(0, f - .004, 0, .22, .36, RED); [window(s * .345, f - .006, .13, .20, .24) for s in (-1, 1)]; [pencil((s * .185, f - .045, 0), .40, (RED, GREEN)[s > 0](), r=.040) for s in (-1, 1)]
    lathe([(.09, 0), (.085, .02), (.06, .07), (.045, .10), (.012, .11)], (-.30, y, h + .42), BRASS(), n=12); lathe([(.02, .10), (.026, .16), (.02, .21)], (-.30, y, h + .42), DARK(), n=8)


def ball_court():
    """A clipboard with the lines of a court on its paper."""
    W, D = 1.04, .74; box((W + .10, D + .11, .06), (0, 0, -.028), col('board', '#8a4f2c', .3, 40), bevel=.016, seg=2); box((W - .02, D - .02, .012), (0, 0, .026), ORANGE(), bevel=0); w = plain('chalk', '#fffdf5', .1, 60, .2); z = .036; t = .018
    for s in (-1, 1): box((W - .10, t, .004), (0, s * (D / 2 - .05), z), w, bevel=0); box((t, D - .10, .004), (s * (W / 2 - .05), 0, z), w, bevel=0); box((t, .24, .0042), (s * .28, 0, z), w, bevel=0); [box((.20, t, .0042), (s * .38, q * .12, z), w, bevel=0) for q in (-1, 1)]
    box((t, D - .10, .004), (0, 0, z), w, bevel=0)
    bm = bmesh.new(); r0, r1 = .10, .10 + t; A = [2 * PI * i / 20 for i in range(20)]; a = [bm.verts.new((r0 * math.cos(q), r0 * math.sin(q), z + .005)) for q in A]; b = [bm.verts.new((r1 * math.cos(q), r1 * math.sin(q), z + .005)) for q in A]; [bm.faces.new((a[i], b[i], b[(i + 1) % 20], a[(i + 1) % 20])) for i in range(20)]
    [bm.faces.new((a[i], a[(i + 1) % 20], b[(i + 1) % 20], b[i])) for i in range(0)]; part(bm, w, bevel=0)
    for s in (-1, 1):
        x = s * (W / 2 - .02); pencil((x, 0, .03), .60, YELLOW(), r=.032, tip=False); box((.035, .36, .26), (x - s * .045, 0, .50), WHITE(), bevel=.010); box((.040, .16, .12), (x - s * .047, 0, .53), RED(), bevel=0); ring(x - s * .165, 0, .52, .092, .016, RED(), 14, 6)
        gores([(.060, .38), (.088, .515)], (x - s * .165, 0, 0), WHITE(), None, 14, 1, .1)
    st = STEEL(); y = D / 2 - .01; prism([(-.30, 0), (.30, 0), (.27, .07), (.15, .10), (-.15, .10), (-.27, .07)], .10, (0, y - .035, .032), st, bevel=.012, seg=2); box((.60, .05, .018), (0, y - .07, .034), st, bevel=.006); tube([(-.10, y + .02, .12), (-.10, y + .02, .22), (-.05, y + .02, .25), (.05, y + .02, .25), (.10, y + .02, .22), (.10, y + .02, .12)], .018, st, 6)
    ball(.13, -.18, .115, .080, col('bb', '#c8602c', .2, 40), 14, 8)


def library():
    """Books on their feet between two bookends; one has a door in it."""
    y = .10; T = [(-.44, .17, .70, .54, RED, YELLOW), (-.285, .13, .84, .58, GREEN, WHITE), (-.02, .38, .76, .60, BLUE, WHITE), (.245, .14, .90, .56, PURPLE, YELLOW), (.40, .15, .66, .52, ORANGE, WHITE)]; pg = plain('pages', '#f6ead0', .3, 90, .5, '#8a7450')
    for x, w, h, d, m, b in T:
        c = m(); box((w - .035, d - .05, h - .04), (x, y + .02, .015), pg, bevel=.004); [box((.018, d, h), (x + s * (w / 2 - .009), y, 0), c, bevel=.005) for s in (-1, 1)]; box((w, .035, h), (x, y - d / 2 + .010, 0), c, bevel=.012, seg=2)
        for q in (.12, .86): box((w + .004, .040, .028), (x, y - d / 2 + .009, h * q), b(), bevel=0)
    f = y - .30; door(-.02, f - .012, .05, .20, .36, YELLOW); [box((.34 - i * .06, .16 - i * .05, .028), (-.02, f - .08 + i * .02, i * .025), WHITE(), bevel=.005) for i in range(2)]; [lathe([(.026, 0), (.026, .40)], (-.02 + s * .145, f - .035, .05), WHITE(), n=8) for s in (-1, 1)]
    box((.36, .10, .035), (-.02, f - .025, .45), WHITE(), bevel=.006); prism([(-.18, 0), (.18, 0), (0, .10)], .07, (-.02, f - .07, .485), WHITE(), bevel=.006)
    [window(x, y - d / 2 - .010, z, .075, .19) for x, d, zs in ((-.44, .54, (.27,)), (-.285, .58, (.33,)), (.245, .56, (.20,)), (.40, .52, (.25,))) for z in zs]
    for s in (-1, 1): bx = s * .54 - (.02 if s > 0 else 0); box((.025, .44, .42), (bx, y, 0), STEEL(), bevel=.008)
    [box((.05, .012, .34), (.245, y - .30, .60), RED(), bevel=0), box((.05, .16, .012), (.245, y - .22, .935), RED(), bevel=0)]      # a bookmark


def vegetable_beds():
    """Egg boxes of soil, and a clothes peg for a scarecrow."""
    c = plain('egg', '#a9a6b4', .3, 60, .6, '#3a3844')
    for by in (-.22, .22):
        box((.98, .32, .10), (-.02, by, 0), c, bevel=.02, taper=1.04)
        for i in range(4): lathe([(.110, .085), (.118, .10), (.116, .14), (.092, .14)], (-.39 + i * .25, by, 0), c, n=10); lathe([(.095, .11), (.06, .15), (.01, .155)], (-.39 + i * .25, by, 0), SOIL(), n=8)
    for i in range(4):
        x = -.39 + i * .25
        if i < 2: ball(x, -.22, .215, .105, SPONGE(), 9, 6, .82); [ball(x + .062 * math.cos(a), -.22 + .062 * math.sin(a), .19, .062, GREEN(), 6, 4, .9) for a in (.5, 2.6, 4.7)]
        else: lathe([(.02, 0), (.072, .11), (.055, .145)], (x, -.22, .13), ORANGE(), n=9); [lathe([(.008, 0), (.028, .08), (.006, .17)], (x, -.22, .26), GREEN(), (.45 * math.sin(a), .45 * math.cos(a), 0), 5) for a in (.3, 2.4, 4.5)]
        if i > 1: tube([(x, .22, .12), (x, .22, .52)], .014, PLY(), 5); ball(x, .22, .30, .105, GREEN(), 9, 6); [ball(x + a, .22 + b, q, .045, RED(), 7, 5) for a, b, q in ((.06, -.09, .32), (-.07, -.08, .25), (.02, -.05, .40), (.09, .05, .26))]
        else: ball(x, .22, .20, .100, PURPLE(), 9, 6, .9); lathe([(.01, 0), (.045, .06), (.01, .09)], (x, .22, .28), GREEN(), n=6)
    w = PLY(); [box((.040, .055, .50), (-.10 + s * .026, .0, .0 + 0), w, (0, s * .03, 0), .008) for s in (-1, 1)]; ball(-.10, 0, .54, .058, w, 10, 6); box((.42, .030, .035), (-.10, 0, .34), w, bevel=.006); lathe([(.10, 0), (.10, .012), (.052, .016), (.045, .08), (.01, .085)], (-.10, 0, .575), YELLOW(), n=12)
    bm = bmesh.new(); P = [bm.verts.new(p) for p in ((-.25, -.034, .375), (.05, -.034, .375), (.02, -.034, .17), (-.22, -.034, .17), (-.25, .034, .375), (.05, .034, .375), (.02, .034, .17), (-.22, .034, .17))]; [bm.faces.new([P[i] for i in f]) for f in ((0, 1, 2, 3), (7, 6, 5, 4), (0, 4, 5, 1), (1, 5, 6, 2), (2, 6, 7, 3), (3, 7, 4, 0))]; part(bm, RED(), bevel=.006)
    gores([(.055, 0), (.075, .0), (.062, .12), (.05, .13)], (.40, 0, 0), STEEL(), None, 14, 1); tube([(.46, 0, .03), (.53, 0, .13)], .012, STEEL(), 5)      # a thimble to water with


ALL = 'pond bandstand playground kiosk corner_store fountain department_store ice_cream_stand pool clinic yoga_lawn hot_tubs classroom ball_court library vegetable_beds'.split()
if __name__ == '__main__':
    n, out = sys.argv[1:3]; res = int(sys.argv[3]) if len(sys.argv) > 3 else 512; reset(ALL.index(n) + 5); globals()[n](); o = join(1.0, True); bpy.context.view_layer.objects.active = o
    t = sum(len(p.vertices) - 2 for p in o.data.polygons); lo = [min(v.co[i] for v in o.data.vertices) * 4 for i in range(3)]; hi = [max(v.co[i] for v in o.data.vertices) * 4 for i in range(3)]
    K.bake(o, n, res, 16)
    im = bpy.data.images[n + '_col']; px = np.array(im.pixels[:], np.float32).reshape(-1, 4); g = px[:, :3].mean(1, keepdims=True); px[:, :3] = np.clip((g + (px[:, :3] - g) * SAT) * TONE, 0, 1); im.pixels[:] = px.ravel(); im.update(); im.pack()      # the city's sun is strong: what is white here burns out there
    m = o.data.materials[0]; nt = m.node_tree; b = nt.nodes['Principled BSDF']; [nt.links.remove(l) for l in b.inputs['Normal'].links]; o.name = n; o.data.name = n
    o.data.transform(Euler((0, 0, PI)).to_matrix().to_4x4() @ Matrix.Scale(4, 4)); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); os.makedirs(out, exist_ok=True)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{n}.glb', use_selection=True, export_format='GLB', export_image_format='WEBP', export_image_quality=88, export_yup=True)
    print('BUILT', n, t, 'tris', [round(b - a, 2) for a, b in zip(lo, hi)], [round(v, 2) for v in lo], os.path.getsize(f'{out}/{n}.glb') // 1024, 'KB')
