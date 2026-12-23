"""python3 sculpt_pieces.py <piece> <outdir> [pixels]"""
from sculpt_kit import *
from sculpt_kit import _obj


def drop_handle(x, y, z, w=.11, mat='iron'):
    """A cast swing handle on two small roses."""
    for s in (-1, 1): add(turned([(.020, 0), (.022, .004), (.016, .010), (.010, .016), (.012, .024), (.004, .030)], 20), mat, (x + s * w / 2, y, z), (math.pi / 2, 0, 0))
    add(sweep([(x - w / 2, y - .018, z, .0055), (x - w * .46, y - .024, z - .028, .0065), (x - w * .22, y - .028, z - .044, .008), (x, y - .030, z - .046, .011), (x + w * .22, y - .028, z - .044, .008), (x + w * .46, y - .024, z - .028, .0065), (x + w / 2, y - .018, z, .0055)], 12), mat)


def cabriole(x, y, h, mat, sx=1, sy=-1, k=1.0):
    """A leg that bows out at the knee and turns out again in a scrolled foot."""
    p = [(.040, .040, h, 0, 0), (.046, .046, h * .90, .006, .006), (.050, .050, h * .76, .016, .016), (.040, .040, h * .56, .012, .012), (.028, .028, h * .34, .000, .000), (.023, .023, h * .18, .002, .002), (.028, .028, h * .10, .012, .012), (.040, .040, h * .045, .022, .022), (.034, .034, 0, .022, .022)]
    add(squared([(a * k, b * k, z, sx * c * k, sy * d * k) for a, b, z, c, d in p][::-1], 32, 3.2), mat, (x, y, 0), grain='z')
    add(sweep([(q[0], q[1], q[2], q[3]) for q in spiral((x + sx * .028 * k, h * .055), .034 * k, .008 * k, 1.1, math.pi * (.9 if sx > 0 else .1), .012 * k, .005 * k, y=y + sy * .060 * k, flip=-sx)], 10, 2), mat, grain='z')


def apron(x0, x1, y, z, drop, mat, thick=.03, carve=True):
    """A rail with a curved lower edge and scrolls carved on it."""
    n = 60; w = x1 - x0; pts = []
    low = lambda t: z - drop * (.45 + .30 * math.cos(2 * math.pi * t * 2) + .25 * (1 - abs(2 * t - 1)) ** 2 * 1.6)
    bm = bmesh.new(); f, b = [], []
    for k in range(n + 1):
        t = k / n; x = x0 + w * t
        for lst, yy in ((f, y - thick / 2), (b, y + thick / 2)): lst.append((bm.verts.new((x, yy, low(t))), bm.verts.new((x, yy, z))))
    for k in range(n):
        for q in ((f[k][0], f[k + 1][0], f[k + 1][1], f[k][1]), (b[k][0], b[k][1], b[k + 1][1], b[k + 1][0]), (f[k][0], b[k][0], b[k + 1][0], f[k + 1][0]), (f[k][1], f[k + 1][1], b[k + 1][1], b[k][1])): bm.faces.new(q)
    for l in (0, -1): bm.faces.new((f[l][0], f[l][1], b[l][1], b[l][0]) if l else (f[l][0], b[l][0], b[l][1], f[l][1]))
    add(bm, mat)
    yy = y - thick / 2 - .002; add(sweep([(x0 + w * t, yy, low(t) + .010, .007) for t in [i / 24 for i in range(25)]], 10, 3), mat)      # a bead along the curve
    if carve:
        c = (x0 + x1) / 2; s = min(1.0, w / .5); zz = z - drop * .46
        for q in (-1, 1):
            add(sweep(spiral((c + q * .060 * s, zz), .036 * s, .007 * s, 1.25, math.pi * (.0 if q < 0 else 1.0), .0095 * s, .0045 * s, y=yy, flip=-q), 10, 2), mat)
            add(sweep([(c + q * .024 * s, yy, zz + .004, .006 * s), (c + q * .110 * s, yy, zz + .034 * s, .0125 * s), (c + q * .170 * s, yy, zz + .016 * s, .010 * s), (c + q * .215 * s, yy, zz + .022 * s, .004 * s)], 10), mat)
        add(sweep([(c, yy, zz - .034 * s, .004), (c, yy - .004, zz - .006 * s, .016 * s), (c, yy - .004, zz + .020 * s, .012 * s), (c, yy, zz + .044 * s, .004)], 12), mat)


def drawer(x, z, w, h, y, mat, handles=1, drop=-.014):
    """A drawer front: a sunk joint round it, a raised field with a soft moulding."""
    o = rounded(w, h, .010, step=.015); bm = plate(o, [(0, -.02), (0, .010), (.004, .015), (.012, .016), (.020, .012), (.028, .012), (.042, .017), (.10 * h / .2, .019)]); add(bm, mat, (x, y, z), (math.pi / 2, 0, 0))
    for s in ([0] if handles == 1 else [-w * .27, w * .27]): drop_handle(x + s, y - .018, z - drop, min(.11, w * .28))


def desk_oak():
    W, D, H = 1.46, .74, .80; f = -D / 2; bow = lambda x: .026 * math.cos(math.pi * x / W * 2) + .008
    mats = dict(wood=old_wood('wood', '#2f1c13', '#774a2c', '#bd8c5a', .9), cream=old_paint('cream', '#cdbf9d', '#5a3a24', 1.0, .7), iron=metal('iron', '#3a332d', '#9a8c74', .6), green=leather('green', '#33453a', '#50624e', .5), gold=metal('gold', '#a07a34', '#d9b566', .8))
    top = rounded(W, D, .035, bow); add(plate(top, [(.030, H - .062), (.022, H - .056), (.018, H - .048), (.004, H - .040), (0, H - .030), (0, H - .020), (.006, H - .010), (.016, H - .006), (.020, H - .001), (.05, H)]), 'wood')
    inner = rounded(W - .22, D - .20, .03); add(plate(inner, [(0, H - .012), (0, H + .001), (.004, H + .003), (.05, H + .003)]), 'green', (0, .005, 0))
    ring = rounded(W - .235, D - .215, .03, step=.05); add(sweep([(x, y + .005, H + .0035, .0035) for x, y in ring + ring[:1]], 8, 2, close=False), 'gold')
    # the body: a chest of drawers on the right, one shallow drawer over the knees
    x0, x1 = .20, W / 2 - .055; bw = x1 - x0; cx = (x0 + x1) / 2; bz = .17
    add(plate(rounded(bw, D - .10, .022), [(0, bz), (0, H - .05)]), 'wood', (cx, .01, 0), grain='z'); add(plate(rounded(bw + .035, D - .065, .03), [(.018, bz - .015), (.004, bz - .008), (0, bz + .004), (.004, bz + .018), (.014, bz + .024), (.03, bz + .028)]), 'wood', (cx, .01, 0))
    add(plate(rounded(W - .10, D - .10, .022), [(0, H - .20), (0, H - .05)]), 'wood', (0, .01, 0))
    fy = f + .058; hh = [.150, .150, .165]; z = H - .075
    for i, h in enumerate(hh): z -= h; drawer(cx, z + h / 2 + .002, bw - .075, h - .022, fy, 'cream' if i == 2 else 'wood')
    kw = x0 - (-W / 2 + .115); kx = (x0 - W / 2 + .115) / 2; drawer(kx, H - .128, kw - .05, .092, fy, 'cream', handles=2)
    apron(-W / 2 + .11, x0 + .01, fy + .010, H - .185, .085, 'wood'); apron(x0 + .055, x1 - .055, fy + .004, bz + .008, .075, 'wood', carve=False)
    for x, y, sx, sy in ((-W / 2 + .085, f + .095, -1, -1), (-W / 2 + .085, D / 2 - .085, -1, 1)): cabriole(x, y, H - .10, 'wood', sx, sy, 1.15)
    for x, y, sx, sy in ((x1 - .035, f + .105, 1, -1), (x1 - .035, D / 2 - .09, 1, 1), (x0 + .035, f + .105, -1, -1), (x0 + .035, D / 2 - .09, -1, 1)): cabriole(x, y, bz + .02, 'wood', sx, sy, 1.0)
    for s in (x0 + .018, x1 - .018): add(squared([(.018, .018, bz + .03, 0, 0), (.018, .018, H - .22, 0, 0), (.018, .018, H - .07, 0, 0)], 20, 4), 'wood', (s, fy + .004, 0), grain='z')      # corner posts
    highs = fuse(mats, voxel=dict(wood=.0036, cream=.004, iron=.0024, green=.005, gold=.0022), relax=dict(wood=3, cream=2, iron=2, green=1, gold=1), uneven=dict(wood=.0012, cream=.0010, iron=.0008, green=.0010, gold=.0004), dents=dict(wood=26, cream=7)); return highs, 8000, [.60, .04, .06, .15, .15]


def bed_metal():
    W, L = 1.0, 2.04; x = W / 2 - .040; b, f = L / 2 - .04, -L / 2 + .04
    mats = dict(mint=old_paint('mint', '#84a68c', '#3d342e', .55, .45, '#16241d', True, .60, .16), brass=metal('brass', '#7d6032', '#c9a65c', .7), tick=cloth('tick', '#cdbf9f', '#4a3d30', 70, [('#5d7488', 12.0, .30, .62), ('#5d7488', 12.0, .74, .80)]))
    def end(y, post, arch, low, n):
        for s in (-1, 1):
            add(turned([(.038, 0), (.045, .012), (.038, .030), (.026, .048), (.029, .075), (.041, .088), (.041, .100), (.033, .112), (.033, low - .07), (.046, low - .050), (.051, low), (.046, low + .050), (.033, low + .07), (.031, post - .07), (.043, post - .050), (.046, post - .030), (.032, post - .014), (.026, post)], 28), 'mint', (s * x, y, 0))
            add(turned([(.020, 0), (.030, .008), (.016, .020), (.014, .028), (.034, .050), (.040, .072), (.032, .098), (.012, .112), (.013, .120), (.001, .130)], 28), 'brass', (s * x, y, post - .006))
        top = lambda q: post - .055 + (arch - post) * math.cos(q * math.pi / 2) ** 1.4; add(sweep([(q * x, y, top(q), .021 if abs(q) < 1 else .024) for q in [i / 8 for i in range(-8, 9)]], 16, 5), 'mint')
        add(sweep([(-x, y, low, .020), (0, y, low - .004, .020), (x, y, low, .020)], 14), 'mint'); mid = low + (post - low) * .50; add(sweep([(-x, y, mid, .015), (0, y, mid + .004, .015), (x, y, mid, .015)], 14), 'mint')
        for i in range(1, n):      # the bars, each with a collar
            q = -1 + 2 * i / n; add(sweep([(q * x, y, low, .0125), (q * x, y, mid, .0125)], 12), 'mint'); add(turned([(.012, -.022), (.021, -.012), (.024, 0), (.021, .012), (.012, .022)], 18), 'mint', (q * x, y, (low + mid) / 2))
        h = arch - .055 - mid; r = min(.150, h * .42)      # the smith's scrolls between the rails
        for s in (-1, 1):
            c = (s * r * 1.16, mid + r * 1.12); add(sweep(spiral(c, r, r * .20, 1.35, math.pi * .5, .0165, .0060, y=y, flip=-s), 12, 3), 'mint')
            c2 = (s * (r * 2.15 + (x - r * 2.15) * .46), mid + r * .62); add(sweep(spiral(c2, r * .58, r * .14, 1.2, -math.pi / 2, .0145, .0055, y=y, flip=s), 12, 3), 'mint')
            add(sweep([(s * r * 1.16, y, mid + r * 2.10, .012), (s * r * 1.9, y, mid + r * 1.85, .0125), (s * r * 2.5, y, mid + r * 1.25, .012), (c2[0], y, mid + r * .06, .0125)], 12), 'mint')
            for q, zz in ((r * 1.16, mid + r * 2.12), (r * 2.1, mid + r * 1.68)): add(sweep([(s * q, y, zz - .01, .012), (s * q, y, top(q / x), .012)], 12), 'mint'); add(ball(.024, .8), 'mint', (s * q, y, zz))      # held to the arch
            for q, zz in ((r * 1.16, mid + r * .06), (abs(c2[0]), mid)): add(ball(.022, .85), 'mint', (s * q, y, zz))
        add(sweep([(0, y, mid, .012), (0, y, mid + h * .55, .013), (0, y, arch - .05, .012)], 12), 'mint'); add(turned([(.001, -.040), (.020, -.026), (.033, 0), (.020, .026), (.001, .040)], 24), 'brass', (0, y - .012, mid + h * .52))
    end(b, 1.02, 1.20, .33, 6); end(f, .62, .74, .27, 6)
    for s in (-1, 1): add(squared([(.013, .040, -L / 2 + .05, 0, 0), (.013, .040, L / 2 - .05, 0, 0)], 20, 6), 'mint', (s * x, 0, .315), (-math.pi / 2, 0, 0), 'y')
    mw, ml, zb, zt = W - .11, L - .15, .325, .515      # a mattress that has been slept on
    o = rounded(mw, ml, .07, step=.03); add(plate(o, [(.05, zb), (.012, zb + .012), (0, zb + .04), (-.006, zb + .095), (0, zt - .035), (.012, zt - .010), (.05, zt), (.14, zt + .010), (.24, zt + .004)]), 'tick', grain='x')
    for z in (zb + .012, zt - .012): add(sweep([(px * .985, py * .993, z, .0085) for px, py in rounded(mw, ml, .07, step=.12) + rounded(mw, ml, .07, step=.12)[:1]], 8, 2, close=False), 'tick')
    still = solid_copy(); sheetm = cloth('sheet', '#e0d6bd', '#6a5a44', 110); wool = cloth('wool', '#85847d', '#2c2621', 60, [('#8a2f25', .5, .060, .105), ('#8a2f25', .5, .120, .134), ('#8a2f25', .5, .634, .662), ('#8a2f25', .5, .676, .686)], .0025)
    y0, y1 = -L / 2 + .10, .36; bw = W + .46; nx, ny = 88, 80; tilt = .035
    bl = _obj(grid(nx, ny, lambda u, v: ((u - .5) * bw + .055 + .16 * (.5 - v) * .5, y0 + (y1 - y0) * v + .10 * (u - .5), zt + .06 + .030 * math.sin(u * 5 + v * 6) * (1 - v) + .012 * math.sin(u * 17)))); settle(bl, 60, still, bend=.35, mass=.35, shrink=-.085)
    soft(bl, wool, (1, 0, 2), .013, 1, True)
    still = solid_copy(); y2, y3 = .20, .52; sh = _obj(grid(76, 20, lambda u, v: ((u - .5) * (bw - .02), y2 + (y3 - y2) * v + .02 * math.sin(u * 7), zt + .085 + .010 * math.sin(u * 13)))); settle(sh, 50, still, bend=.25, mass=.25, shrink=-.05); soft(sh, sheetm, (0, 1, 2), .010, 1)
    soft(pillow(.72, .44, .19, (.02, L / 2 - .33, zt + .085), (.20, .02, .05)), sheetm, (0, 1, 2), 0, 1)
    highs = list(SOFT) + fuse(mats, voxel=dict(mint=.0032, brass=.0026, tick=.006), relax=dict(mint=3, brass=1, tick=2), uneven=dict(mint=.0012, brass=.0005, tick=.007)); return highs, 9500, [.18, .05, .06, .55, .08, .08]


def chair_barber():
    mats = dict(enamel=old_paint('enamel', '#c6bb9f', '#2f2824', .75, .35, '#2a2018', True, None, .06), steel=metal('steel', '#77736a', '#d2ccbc', .8), leather=leather('leather', '#701a18', '#8f3c2a', .7), black=metal('black', '#2c2825', '#6d655a', .5))
    add(turned([(.33, 0), (.335, .012), (.325, .030), (.300, .040), (.285, .046), (.275, .062), (.22, .088), (.150, .112), (.118, .140), (.108, .175), (.120, .190), (.124, .205), (.108, .220), (.098, .25)], 56), 'enamel')
    for i in range(12): a = 2 * math.pi * i / 12; add(sweep([(.262 * math.cos(a), .262 * math.sin(a), .070, .011), (.22 * math.cos(a), .22 * math.sin(a), .092, .013), (.150 * math.cos(a), .150 * math.sin(a), .118, .012), (.120 * math.cos(a), .120 * math.sin(a), .145, .010)], 12), 'enamel')      # a fluted foot
    add(turned([(.072, .20), (.072, .30), (.060, .305), (.060, .40), (.085, .412), (.09, .43)], 40), 'steel')
    Z = .43; W = .62; D = .58      # the cast body
    add(plate(rounded(W, D, .09, lambda x: .02 * math.cos(math.pi * x / W)), [(.10, Z - .015), (.04, Z), (.010, Z + .018), (0, Z + .040), (.006, Z + .060), (0, Z + .075), (.004, Z + .100), (.03, Z + .110)]), 'enamel')
    bm, spots = tufted(W - .04, D - .02, .150, (3, 3), .42, crown=.18); add(bm, 'leather', (0, -.02, Z + .100), (-math.pi / 2, 0, 0))
    for sx, sz in spots: add(turned([(.017, 0), (.018, .006), (.010, .013), (.001, .015)], 18), 'leather', (sx, -.02 + sz, Z + .100 + .150 * (1 - .42 * .9)))      # the seat
    add(sweep([(-W / 2 + .05, -D / 2 + .005, Z + .135, .042), (-W / 4, -D / 2 - .022, Z + .140, .052), (0, -D / 2 - .030, Z + .140, .054), (W / 4, -D / 2 - .022, Z + .140, .052), (W / 2 - .05, -D / 2 + .005, Z + .135, .042)], 20), 'leather')      # its rolled front
    lean = -.20; By = D / 2 - .035; Bz = Z + .16; Bh = .74; back = Matrix.Translation((0, By, Bz)) @ Matrix.Rotation(lean, 4, 'X')
    def on(x, y, z): return tuple(back @ Vector((x, y, z)))
    shape = [(-.27, 0), (-.29, .16), (-.285, .40), (-.27, .56), (-.215, .665), (-.11, .715), (0, .735)]; shape = shape + [(-a, c) for a, c in shape[-2::-1]]
    add(sweep([(*on(a, .012, c), .031) for a, c in shape], 18), 'enamel')      # a bent frame round the back
    bm = bmesh.new(); L = [np.array(p) for p in smoothline([(a, c) for a, c in shape], 6)]; fr = [bm.verts.new((p[0], 0, p[1])) for p in L]; ba = [bm.verts.new((p[0], .045, p[1])) for p in L]; bm.faces.new(fr); bm.faces.new(ba[::-1])
    for i in range(len(fr)): bm.faces.new((fr[i], ba[i], ba[(i + 1) % len(fr)], fr[(i + 1) % len(fr)]))
    bmesh.ops.triangulate(bm, faces=[g for g in bm.faces if len(g.verts) > 4]); add(bm, 'enamel', (0, By, Bz), (lean, 0, 0))
    bm, spots = tufted(.53, .66, .085, (3, 4), .75, 2.6)
    for v in bm.verts:      # it follows the frame: narrower and round at the top
        t = max(0, (v.co.z - .06) / .27); v.co.x *= 1 - .22 * t ** 2.2
    add(bm, 'leather', on(0, -.012, .355), (lean, 0, 0))
    for sx, sz in spots: t = max(0, (sz - .06) / .27); add(turned([(.017, 0), (.018, .006), (.010, .013), (.001, .015)], 18), 'leather', on(sx * (1 - .22 * t ** 2.2), -.043, .355 + sz), (math.pi / 2 + lean, 0, 0))
    for s in (-.055, .055): add(sweep([(*on(s, .02, .70), .011), (*on(s, .02, .84), .011)], 12), 'steel')
    bm, _ = tufted(.30, .165, .075, None, crown=.5, power=2.2, corner=3.2); add(bm, 'leather', on(0, -.005, .875), (lean, 0, 0)); add(sweep([(*on(-.09, .025, .84), .013), (*on(.09, .025, .84), .013)], 12), 'steel')
    for s in (-1, 1):      # cast arms that sweep up and curl over in front
        X = s * (W / 2 + .010); add(sweep([(X, D / 2 - .10, Z + .06, .026), (X + s * .012, D / 2 - .06, Z + .18, .024), (X + s * .012, D / 2 - .09, Z + .285, .025), (X + s * .010, .05, Z + .315, .027), (X + s * .010, -.16, Z + .305, .029), (X + s * .010, -.262, Z + .255, .028), (X + s * .008, -.262, Z + .185, .023), (X + s * .006, -.205, Z + .165, .018), (X + s * .006, -.185, Z + .205, .020)], 18, 8), 'enamel')
        add(sweep([(X, -.20, Z + .05, .024), (X + s * .008, -.13, Z + .13, .021), (X + s * .010, -.13, Z + .22, .022), (X + s * .010, -.09, Z + .30, .020)], 16), 'enamel')
        add(sweep([(q[0], q[1], q[2], q[3]) for q in spiral((.055, Z + .195), .072, .014, 1.3, math.pi / 2, .015, .009, 'yz', X + s * .010, 1)], 12, 3), 'enamel')
        bm, _ = tufted(.115, .30, .046, None, crown=.35, power=2.0, corner=3.5); add(bm, 'leather', (X + s * .010, .005, Z + .330), (-math.pi / 2, 0, 0), 'y')
        # the footrest: two cast arms that swing forward and curl
        add(sweep([(s * .20, -.21, Z + .045, .026), (s * .215, -.33, Z + .010, .023), (s * .215, -.405, Z - .09, .021), (s * .20, -.415, Z - .19, .021), (s * .19, -.46, Z - .275, .022), (s * .19, -.56, Z - .305, .018)], 16), 'enamel')
        add(sweep(spiral((-.335, Z - .095), .060, .012, 1.25, math.pi * .30, .014, .007, 'yz', s * .212, 1), 12, 3), 'enamel'); add(sweep(spiral((-.505, Z - .215), .044, .010, 1.15, math.pi, .012, .006, 'yz', s * .192, -1), 12, 3), 'enamel')
    fy, fz = -.585, Z - .322; tip = lambda x, y: (x, fy + y, fz + .012 + y * -.18)      # an openwork plate: a frame, scrolls in it, a worn tread
    rim = [(px, py) for px, py in rounded(.48, .23, .05, step=.05)]; add(sweep([(*tip(px, py), .0165) for px, py in rim + rim[:1]], 14, 3, close=False), 'steel')
    for s in (-1, 1):
        for q in (0, 1): c = (s * (.062 + q * .108), 0); add(sweep([(*tip(q_[0], q_[2]), q_[3]) for q_ in spiral(c, .056, .012, 1.25, math.pi / 2 * (1 if q else -1), .0105, .006, flip=s * (1 if q else -1))], 10, 2), 'steel')
    for yy in (-.092, .092): add(sweep([(*tip(-.21, yy), .012), (*tip(0, yy), .012), (*tip(.21, yy), .012)], 12), 'steel')
    add(sweep([(.09, .06, Z - .07, .013), (.24, .10, Z - .075, .012), (.37, .12, Z - .045, .012), (.44, .12, Z + .035, .012)], 12), 'steel'); add(turned([(.012, 0), (.024, .010), (.031, .032), (.026, .055), (.001, .068)], 24), 'leather', (.44, .12, Z + .03))
    highs = fuse(mats, voxel=dict(enamel=.0038, steel=.003, leather=.0038, black=.003), relax=dict(enamel=3, steel=2, leather=1, black=1), uneven=dict(enamel=.0014, steel=.0006, leather=.0035, black=.0004), dents=dict(enamel=8)); return highs, 9500, [.36, .20, .44]


def ball(r, squash=1.0, n=32): return turned([(.001, -r * squash)] + [(r * math.cos(a), r * squash * math.sin(a)) for a in [math.radians(q) for q in (-60, -30, 0, 30, 60)]] + [(.001, r * squash)], n)


def clock_wall():
    """A pendulum clock with a carved hood. It stands at ten past ten, like all of them."""
    mats = dict(wood=old_wood('wood', '#2f1c13', '#774a2c', '#bd8c5a', .9), dial=old_paint('dial', '#d6cbb0', '#5a4a38', .3, .25), iron=metal('iron', '#26221f', '#4a443c', .3), brass=metal('brass', '#7d6032', '#d3ae68', .7))
    W, H = .34, .84; y = -.055
    add(plate(rounded(W, .13, .02), [(.02, .06), (0, .075), (0, H - .19), (.02, H - .175)]), 'wood', grain='z'); add(plate(rounded(W + .07, .165, .03), [(.03, H - .20), (.004, H - .185), (0, H - .170), (.010, H - .158), (.03, H - .150)]), 'wood'); add(plate(rounded(W + .06, .16, .03), [(.03, .05), (.006, .058), (0, .072), (.006, .088), (.03, .098)]), 'wood')
    add(sweep([(-W / 2 - .01, y + .02, H - .15, .020), (-W * .34, y + .02, H - .06, .024), (0, y + .02, H - .010, .030), (W * .34, y + .02, H - .06, .024), (W / 2 + .01, y + .02, H - .15, .020)], 18), 'wood'); add(rings([[(k * W * .47 * math.cos(a), yy, H - .165 + .150 * k * math.sin(a)) for a in [math.pi * i / 24 for i in range(25)]] for yy, k in ((.055, .9), (.050, 1.0), (y + .035, 1.0), (y + .025, .96))]), 'wood')
    for s in (-1, 1): add(sweep(spiral((s * W * .36, H - .085), .040, .009, 1.2, math.pi / 2, .012, .006, y=y - .012, flip=-s), 10, 2), 'wood'); add(turned([(.012, 0), (.026, .012), (.014, .03), (.020, .05), (.004, .085)][::1], 20), 'wood', (s * (W / 2 - .02), -.03, H - .165))
    add(turned([(.010, 0), (.030, .014), (.018, .035), (.028, .058), (.004, .10)], 24), 'wood', (0, y + .02, H - .005)); add(turned([(.004, -.10), (.026, -.06), (.014, -.035), (.034, -.012), (.05, 0)], 24), 'wood', (0, -.01, .06))
    cz = H - .355; add(turned([(.150, 0), (.156, .010), (.146, .024), (.128, .024), (.126, .014)], 48), 'brass', (0, y - .008, cz), (math.pi / 2, 0, 0)); add(turned([(.130, 0), (.130, .013), (.05, .017), (.001, .018)], 48), 'dial', (0, y - .008, cz), (math.pi / 2, 0, 0))
    for i in range(12): a = i * math.pi / 6; add(sweep([(.108 * math.sin(a), y - .025, cz + .108 * math.cos(a), .0045 if i % 3 else .007), (.088 * math.sin(a), y - .025, cz + .088 * math.cos(a), .0045 if i % 3 else .007)], 8, 2), 'iron')
    for a, l, w in ((-math.radians(55), .062, .0085), (math.radians(60), .088, .006)): add(sweep([(0, y - .030, cz, .006), (l * .6 * math.sin(a), y - .030, cz + l * .6 * math.cos(a), w), (l * math.sin(a), y - .030, cz + l * math.cos(a), .002)], 8, 3), 'iron')
    add(ball(.011), 'brass', (0, y - .032, cz)); add(plate(rounded(W * .60, .02, .008), [(0, .125), (0, cz - .185)]), 'iron', (0, y - .004, 0)); tilt = .16      # the window and what swings in it
    add(sweep([(0, y - .020, cz - .16, .0045), (tilt * .13, y - .020, .185, .0045)], 8), 'brass'); add(turned([(.040, 0), (.044, .006), (.030, .014), (.001, .017)], 32), 'brass', (tilt * .13, y - .012, .185), (math.pi / 2, 0, 0))
    for s in (-1, 1): add(squared([(.016, .014, .115, 0, 0), (.016, .014, cz - .165, 0, 0)], 16, 4), 'wood', (s * W * .33, y - .004, 0), grain='z')
    highs = fuse(mats, voxel=dict(wood=.0024, dial=.0024, iron=.0015, brass=.0018), relax=dict(wood=2, dial=1, iron=1, brass=1), uneven=dict(wood=.0014, dial=.0005, iron=.0002, brass=.0003)); return highs, 3500, None


def shelf_kitchen():
    """Two crooked boards with everything a kitchen owns: plates, jars, a jug, and pans on hooks underneath."""
    mats = dict(mint=old_paint('mint', '#8fae96', '#5a3a24', 1.0, .6), wood=old_wood('wood', '#4a2d1c', '#94643e', '#c79a68', .8), china=old_paint('china', '#d8cfb8', '#5f7688', .5, .15), blue=old_paint('blue', '#54748c', '#cfc4ab', .8, .3), red=old_paint('red', '#93372c', '#4a2a20', .7, .4), iron=metal('iron', '#2f2a26', '#7d7264', .6), copper=metal('copper', '#7d4028', '#d08a5c', .7))
    W, D = 1.02, .20; H = .80; yb = D / 2
    for z in (.30, .60): add(plate(rounded(W, D, .02, lambda x: .006 * math.sin(x * 9)), [(.006, z - .032), (0, z - .026), (0, z - .006), (.008, z)]), 'mint')
    for s in (-1, 1):      # bracket sides cut in curves
        side = smoothline([(yb, .16), (yb - .05, .17), (yb - .06, .23), (-yb + .05, .27), (-yb + .012, .33), (-yb + .04, .42), (-.01, .47), (-yb + .05, .56), (-yb + .02, .62), (-yb + .06, .69), (.03, .74), (yb - .03, .79), (yb, .80)], 5); bm = bmesh.new(); a = [bm.verts.new((-.014, *p)) for p in side]; b = [bm.verts.new((.014, *p)) for p in side]; bm.faces.new(a); bm.faces.new(b[::-1])
        for i in range(len(a)): bm.faces.new((a[i], b[i], b[(i + 1) % len(a)], a[(i + 1) % len(a)]))
        bmesh.ops.triangulate(bm, faces=[g for g in bm.faces if len(g.verts) > 4]); add(bm, 'mint', (s * (W / 2 - .02), 0, 0), grain='z')
    add(squared([(W / 2 - .01, .012, .20, 0, 0), (W / 2 - .01, .012, .27, 0, 0)], 24, 8), 'mint', (0, yb - .014, 0)); add(sweep([(-W / 2 + .02, -yb + .035, .37, .007), (0, -yb + .035, .366, .007), (W / 2 - .02, -yb + .035, .37, .007)], 10), 'wood')      # a rail so plates don't fall
    for i, x in enumerate((-.34, -.13, .08)): m = 'china' if i != 1 else 'blue'; add(turned([(.05, 0), (.052, .006), (.085, .014), (.108, .026), (.106, .031), (.078, .021), (.04, .014), (.001, .014)], 40), m, (x, .055, .415), (math.pi / 2 - .16, 0, 0))
    jar = [(.001, 0), (.046, .002), (.052, .02), (.052, .10), (.044, .118), (.036, .122), (.036, .130), (.044, .134), (.044, .146), (.012, .152), (.014, .164), (.001, .172)]
    for x, m, k in ((.27, 'red', 1.0), (.395, 'china', .85)): add(turned([(r * k, z * k) for r, z in jar], 32), m, (x, .01, .30))
    add(turned([(.001, 0), (.052, .003), (.075, .04), (.078, .08), (.055, .125), (.044, .155), (.056, .185), (.050, .186), (.040, .155), (.001, .14)], 36), 'blue', (-.36, .0, .60)); add(sweep([(-.292, 0, .765, .009), (-.245, 0, .755, .010), (-.238, 0, .705, .010), (-.288, 0, .660, .009)], 12), 'blue')
    for i in range(3): add(turned([(.001, 0), (.040, .002), (.062, .03), (.070, .06), (.066, .062), (.05, .03), (.001, .015)], 32), 'china', (-.13, .0, .60 + i * .022))
    add(turned([(.001, 0), (.058, .003), (.066, .03), (.066, .11), (.060, .125), (.064, .13), (.050, .15), (.016, .165), (.018, .18), (.001, .19)], 32), 'copper', (.06, .0, .60))
    for i, (h, t) in enumerate(((.17, .02), (.145, -.05), (.18, .06), (.15, .0))): add(squared([(.018, .058, 0, 0, 0), (.018, .058, h, 0, 0)], 20, 8), ('red', 'china', 'wood', 'blue')[i], (.215 + i * .041, .015, .60), (0, t, 0), 'z')      # cookery books
    for i, (x, r, m) in enumerate(((-.36, .070, 'copper'), (-.17, .088, 'iron'), (.05, .062, 'copper'), (.23, .075, 'iron'))):      # pans
        y = -.005; add(sweep([(x, yb - .02, .235, .006), (x, y, .235, .006), (x, y - .012, .220, .006), (x, y, .205, .006)], 8, 3), 'iron'); add(sweep([(x, y, .215, .008), (x, y + .004, .16, .010), (x, y + .006, .10, .012)], 12), 'iron' if m == 'iron' else 'copper'); add(turned([(.001, 0), (r * .86, .002), (r, .022), (r * 1.04, .046), (r * .96, .046), (r * .82, .014), (.001, .010)], 40), m, (x, y + .040, .10 - r), (math.pi / 2, 0, 0))
    highs = fuse(mats, voxel=.0026, relax=2, uneven=dict(mint=.0022, wood=.0010, china=.0008, blue=.0008, red=.0008, iron=.0006, copper=.0010)); return highs, 6500, None


def stove_iron():
    """A black kitchen stove on bent legs, a kettle on the boil, its pipe going up the wall."""
    mats = dict(iron=metal('iron', '#2b2724', '#7a7063', .7), mint=old_paint('mint', '#8fae96', '#2b2724', .8, .5, '#1c2420', True), steel=metal('steel', '#8a857a', '#d8d2c4', .8), red=old_paint('red', '#93291f', '#2b2724', .9, .4, '#1c0c08', True), brass=metal('brass', '#7d6032', '#d3ae68', .7))
    W, D, H = .74, .52, .84; f = -D / 2
    for sx in (-1, 1):
        for sy in (-1, 1): cabriole(sx * (W / 2 - .075), sy * (D / 2 - .075), .20, 'iron', sx, sy, 1.15)
    add(plate(rounded(W - .06, D - .05, .04), [(.03, .17), (0, .185), (0, H - .07), (.01, H - .06)]), 'iron'); add(plate(rounded(W - .02, D - .01, .05), [(.03, .165), (.004, .178), (0, .195), (.012, .215), (.03, .220)]), 'iron')
    add(plate(rounded(W + .03, D + .04, .05), [(.035, H - .075), (.008, H - .066), (0, H - .045), (0, H - .025), (.010, H - .008), (.03, H)]), 'iron'); apron(-W / 2 + .11, W / 2 - .11, f + .030, .185, .07, 'iron')
    drawer(-.10, .42, .43, .32, f + .028, 'mint', drop=.075); [(add(plate(rounded(.17, h, .012, step=.02), [(0, -.02), (0, .010), (.005, .016), (.014, .012), (.03, .017)]), 'mint', (.235, f + .028, z), (math.pi / 2, 0, 0)), add(turned([(.008, 0), (.009, .014), (.021, .022), (.023, .034), (.001, .044)], 24), 'brass', (.235, f + .014, z), (math.pi / 2, 0, 0))) for z, h in ((.505, .15), (.325, .13))]; add(turned([(.075, 0), (.080, .006), (.060, .014), (.030, .017), (.001, .018)], 36), 'steel', (-.10, f + .012, .505), (math.pi / 2, 0, 0))
    for i in range(9): a = math.radians(-120 + i * 30); add(sweep([(-.10 + .062 * math.sin(a), f - .006, .505 + .062 * math.cos(a), .003), (-.10 + .050 * math.sin(a), f - .006, .505 + .050 * math.cos(a), .003)], 6, 2), 'iron')
    add(sweep([(-.10, f - .008, .505, .005), (-.075, f - .008, .540, .003)], 8), 'red'); add(sweep([(-W / 2 + .02, f - .05, H - .10, .012), (0, f - .054, H - .10, .012), (W / 2 - .02, f - .05, H - .10, .012)], 14), 'brass')
    for s in (-1, 1): add(sweep([(s * (W / 2 - .06), f + .01, H - .09, .012), (s * (W / 2 - .06), f - .052, H - .10, .014)], 12), 'brass')
    for x, y, r in ((-.19, -.05, .115), (.17, -.08, .090)):
        for q in (1.0, .62): add(turned([(r * q - .008, 0), (r * q, .006), (r * q - .010, .009), (r * q - .02, .002)], 40), 'iron', (x, y, H - .002))
    k = (-.19, -.05, H + .006); add(turned([(.001, 0), (.092, .003), (.112, .03), (.108, .075), (.075, .118), (.050, .128), (.052, .136), (.030, .148), (.010, .152), (.016, .168), (.001, .178)], 44), 'red', k); add(sweep([(k[0] + .09, k[1], H + .055, .024), (k[0] + .145, k[1], H + .095, .018), (k[0] + .175, k[1], H + .145, .012)], 14), 'red'); add(sweep([(k[0] - .085, k[1], H + .10, .007), (k[0] - .075, k[1], H + .20, .008), (k[0], k[1], H + .235, .010), (k[0] + .075, k[1], H + .20, .008), (k[0] + .07, k[1], H + .115, .007)], 12), 'iron')
    p = (.20, .13); add(sweep([(p[0], p[1], H - .02, .058), (p[0], p[1], 1.45, .058), (p[0], p[1], 1.66, .058), (p[0], p[1] + .02, 1.74, .058), (p[0], p[1] + .09, 1.78, .058), (p[0], D / 2 + .01, 1.78, .058)], 26), 'iron')
    for z in (H + .02, H + .42, 1.58): add(turned([(.056, -.020), (.068, -.012), (.068, .012), (.056, .020)], 32), 'steel' if z > H + .3 else 'iron', (p[0], p[1], z))
    add(turned([(.058, 0), (.105, .006), (.10, .018), (.062, .026)], 36), 'steel', (p[0], D / 2 + .004, 1.78), (math.pi / 2, 0, 0))
    add(turned([(.001, 0), (.078, .003), (.086, .012), (.088, .080), (.094, .086), (.084, .092), (.05, .104), (.012, .110), (.018, .124), (.001, .132)], 40), 'steel', (.16, -.09, H + .006))
    for s in (-1, 1): add(sweep([(.16 + s * .084, -.09, H + .075, .007), (.16 + s * .118, -.09, H + .075, .008), (.16 + s * .118, -.09, H + .050, .008), (.16 + s * .084, -.09, H + .045, .007)], 10, 4), 'iron')
    highs = fuse(mats, voxel=dict(iron=.004, mint=.0034, steel=.0026, red=.0030, brass=.0026), relax=2, uneven=dict(iron=.0014, mint=.0012, steel=.0006, red=.0008, brass=.0005)); return highs, 8000, None


def tea_set():
    """Breakfast on a wooden tray: a pot, two cups that don't match, half a loaf and its knife."""
    mats = dict(wood=old_wood('wood', '#4a2d1c', '#94643e', '#c79a68', .8), china=old_paint('china', '#d8cfb8', '#5f7688', .5, .15), blue=old_paint('blue', '#4a6f8c', '#cfc4ab', .7, .3), red=old_paint('red', '#93372c', '#d8cfb8', .6, .3), crust=old_wood('crust', '#5a2f14', '#a9692f', '#d9a869', .7), steel=metal('steel', '#8a857a', '#d8d2c4', .8))
    add(plate(rounded(.50, .32, .05), [(.012, 0), (0, .006), (0, .028), (.008, .034), (.018, .030), (.026, .012), (.04, .010)]), 'wood')
    for s in (-1, 1): add(sweep([(s * .245, -.055, .022, .008), (s * .275, -.040, .040, .009), (s * .280, 0, .046, .010), (s * .275, .040, .040, .009), (s * .245, .055, .022, .008)], 12), 'wood')
    c = (-.11, .045, .012); add(turned([(.001, 0), (.045, .002), (.050, .012), (.078, .040), (.084, .068), (.066, .100), (.040, .112), (.043, .118), (.026, .130), (.008, .134), (.015, .148), (.001, .158)], 44), 'blue', c)
    add(sweep([(c[0] + .066, c[1], .060, .019), (c[0] + .105, c[1], .080, .013), (c[0] + .120, c[1], .118, .009), (c[0] + .138, c[1], .128, .008)], 14), 'blue'); add(sweep([(c[0] - .068, c[1], .100, .009), (c[0] - .118, c[1], .108, .010), (c[0] - .124, c[1], .066, .010), (c[0] - .074, c[1], .050, .008)], 12), 'blue')
    for x, y, m in ((-.055, -.090, 'china'), (.055, -.055, 'red')):
        add(turned([(.001, 0), (.028, .001), (.052, .010), (.050, .014), (.026, .008), (.001, .007)], 36), 'china', (x, y, .012)); add(turned([(.001, 0), (.018, .001), (.028, .016), (.034, .044), (.031, .045), (.024, .020), (.001, .010)], 32), m, (x, y, .020)); add(sweep([(x + .030, y, .056, .0045), (x + .052, y, .052, .005), (x + .046, y, .034, .0045), (x + .027, y, .034, .004)], 10), m)
    add(rings([[(.155 + q * 1.0 - .055 * 0, .035 + .052 * k * math.cos(a), .012 + .040 * k + .045 * k * math.sin(a) * (1.15 if math.sin(a) > 0 else .85)) for a in [2 * math.pi * i / 32 for i in range(32)]] for q, k in ((-.075, .92), (-.05, 1.0), (0, 1.04), (.035, .98), (.062, .78), (.074, .35))]), 'crust')
    for q in (-.03, .005, .035): add(sweep([(.155 + q - .014, .0, .092, .005), (.155 + q, .035, .104, .007), (.155 + q + .014, .070, .092, .005)], 8), 'crust')
    add(sweep([(.10, -.100, .020, .007), (.15, -.105, .020, .008)], 10, 2), 'wood'); add(sweep([(.15, -.105, .020, .009), (.21, -.110, .020, .009), (.235, -.105, .020, .003)], 10, 4, .35), 'steel')
    highs = fuse(mats, voxel=.0017, relax=1, uneven=dict(wood=.0008, china=.0004, blue=.0004, red=.0004, crust=.0014, steel=.0002)); return highs, 4200, None


def radio_old():
    """A round-topped wireless with cloth behind its fretwork and two worn knobs."""
    mats = dict(wood=old_wood('wood', '#2f1c13', '#774a2c', '#bd8c5a', .9), web=cloth('web', '#a08a5c', '#3a2c1c', 120), dial=old_paint('dial', '#d6bd7c', '#5a4a38', .3, .2), black=metal('black', '#1d1916', '#4a423a', .6), brass=metal('brass', '#7d6032', '#d3ae68', .7))
    W, H, D = .34, .42, .22; f = -D / 2; arch = lambda k, z0=.03: [(-W / 2 * k, z0), (W / 2 * k, z0)] + [(W / 2 * k * math.cos(a), H - W / 2 + W / 2 * k * math.sin(a)) for a in [math.pi * i / 28 for i in range(29)]]
    add(rings([[(x, y, z) for x, z in arch(k)] for y, k in ((D / 2, .97), (D / 2 - .01, 1.0), (f + .02, 1.0), (f + .008, .97))]), 'wood'); add(plate(rounded(W + .05, D + .04, .02), [(.012, 0), (0, .006), (0, .022), (.010, .032), (.02, .036)]), 'wood')
    add(sweep([(-W / 2 + .010, f + .010, .04, .012), (-W / 2 + .010, f + .010, H - W / 2, .012)] + [(-(W / 2 - .010) * math.cos(a), f + .010, H - W / 2 + (W / 2 - .010) * math.sin(a), .012) for a in [math.pi * i / 10 for i in range(1, 10)]] + [(W / 2 - .010, f + .010, H - W / 2, .012), (W / 2 - .010, f + .010, .04, .012)], 14, 4), 'wood')
    add(rings([[(x, y, z) for x, z in [(-.115, .20), (.115, .20)] + [(.115 * math.cos(a), .27 + .115 * math.sin(a)) for a in [math.pi * i / 24 for i in range(25)]]] for y in (f + .02, f + .001)]), 'web')
    for x in (-.058, 0, .058): add(sweep([(x, f - .003, .195, .0085), (x, f - .003, .27 + math.sqrt(.118 ** 2 - x * x), .0085)], 10, 6), 'wood')
    for s in (-1, 1): add(sweep([(s * .118, f - .003, .23, .007), (s * .07, f - .004, .30, .007), (0, f - .004, .325, .008)], 10), 'wood')
    add(sweep([(-.125, f - .002, .195, .009), (.125, f - .002, .195, .009)], 10, 4), 'wood')
    add(turned([(.046, 0), (.050, .006), (.044, .013), (.036, .012)], 40), 'brass', (0, f + .006, .125), (math.pi / 2, 0, 0)); add(turned([(.040, 0), (.040, .010), (.001, .012)], 40), 'dial', (0, f + .006, .125), (math.pi / 2, 0, 0)); add(sweep([(0, f - .009, .118, .003), (.016, f - .009, .152, .002)], 8), 'black')
    for s in (-1, 1): add(turned([(.024, 0), (.026, .005), (.021, .010), (.022, .026), (.014, .031), (.001, .032)], 32), 'black', (s * .105, f + .004, .105), (math.pi / 2, 0, 0))
    highs = fuse(mats, voxel=.0017, relax=dict(wood=2, web=0, dial=1, black=1, brass=1), uneven=dict(wood=.0010, web=.0004, dial=.0002, black=.0003, brass=.0003), dents=dict(wood=6)); return highs, 3200, None


def suitcases():
    """Two old suitcases, one on the other, and a hat box nobody has opened."""
    mats = dict(tan=leather('tan', '#7d5230', '#b98a58', .7), red=leather('red', '#6b2420', '#9c5240', .7), dark=leather('dark', '#33211a', '#6b4a34', .6), brass=metal('brass', '#7d6032', '#d3ae68', .7), mint=old_paint('mint', '#8fae96', '#cfc4ab', .8, .4))
    def case(w, d, h, z, m, t, x=0):
        r = lambda px, py: (x + px * math.cos(t) - py * math.sin(t), px * math.sin(t) + py * math.cos(t)); v = lambda px, py, pz, q: (*r(px, py), z + pz, q)
        add(plate(rounded(w, d, .035), [(.020, 0), (.006, .004), (0, .016), (-.003, h * .5), (0, h - .016), (.006, h - .004), (.020, h)]), m, (x, 0, z), (0, 0, t)); add(plate(rounded(w + .008, d + .008, .038), [(.03, h * .60 - .008), (0, h * .60 - .006), (0, h * .60 + .006), (.03, h * .60 + .008)]), 'dark', (x, 0, z), (0, 0, t))
        for s in (-1, 1):
            q = s * w * .27; e = d / 2 + .004; add(sweep([v(q, -e + .02, h + .004, .010), v(q, -e, h - .012, .010), v(q, -e - .001, h * .5, .010), v(q, -e, .012, .010)], 10, 5, 1.0), 'dark'); add(sweep([v(q, -e + .02, h + .003, .011), v(q, e - .02, h + .003, .011)], 10, 6), 'dark')
            for ww in (-1, 1): add(sweep([v(q - .018, -e - .008, h * .60 + ww * .018, .004), v(q + .018, -e - .008, h * .60 + ww * .018, .004)], 8, 2), 'brass')
            add(sweep([v(q - .018, -e - .008, h * .60 - .018, .004), v(q - .018, -e - .008, h * .60 + .018, .004)], 8, 2), 'brass'); add(sweep([v(q + .018, -e - .008, h * .60 - .018, .004), v(q + .018, -e - .008, h * .60 + .018, .004)], 8, 2), 'brass')
            for sy in (-1, 1): add(ball(.030, 1.0), 'dark', (*r(s * (w / 2 - .026), sy * (d / 2 - .026)), z + h - .022)); add(ball(.030, 1.0), 'dark', (*r(s * (w / 2 - .026), sy * (d / 2 - .026)), z + .022))
        e = d / 2; add(sweep([v(-.055, -e - .004, h * .60, .007), v(-.050, -e - .030, h * .60, .010), v(0, -e - .038, h * .60 - .004, .012), v(.050, -e - .030, h * .60, .010), v(.055, -e - .004, h * .60, .007)], 12), 'dark')
    case(.66, .40, .20, 0, 'tan', .03); case(.54, .34, .16, .206, 'red', -.10, .03)
    b = (-.02, .01, .372); add(turned([(.001, 0), (.132, .002), (.136, .010), (.134, .100), (.142, .102), (.144, .108), (.142, .138), (.132, .146), (.001, .150)], 52), 'mint', b); add(sweep([(b[0] - .137, b[1], b[2] + .02, .007), (b[0] - .142, b[1], b[2] + .13, .007), (b[0] - .11, b[1], b[2] + .153, .008), (b[0], b[1], b[2] + .156, .009), (b[0] + .11, b[1], b[2] + .153, .008), (b[0] + .142, b[1], b[2] + .13, .007), (b[0] + .137, b[1], b[2] + .02, .007)], 10), 'dark')
    highs = fuse(mats, voxel=.0026, relax=1, uneven=dict(tan=.0016, red=.0016, dark=.0006, brass=.0002, mint=.0012), dents=dict(tan=8, red=6, mint=4)); return highs, 5200, None


def rug_rag():
    """An oval rug plaited from old clothes, never quite flat."""
    names = ('red', 'cream', 'blue', 'ochre', 'grey', 'wine'); col = dict(red='#93372c', cream='#cbbd9c', blue='#4f6e85', ochre='#b0803a', grey='#6f6a62', wine='#5a2523')
    mats = {k: cloth(k, v, '#3a2f26', 70) for k, v in col.items()}; order = ('wine', 'red', 'red', 'cream', 'blue', 'blue', 'cream', 'ochre', 'red', 'wine', 'cream', 'blue', 'grey', 'cream', 'red', 'wine', 'wine'); step = .030
    for i, m in enumerate(order):      # each round of plait is two strands that cross
        a, b = .235 + (i + .5) * step - .02, (i + .5) * step; per = 2 * math.pi * math.sqrt((a * a + b * b) / 2); n = max(10, int(per / .052))
        for ph in (0, math.pi):
            pts = []
            for j in range(n * 6 + 1):
                t = 2 * math.pi * j / (n * 6); w = math.pi * j / 3 * 1.0 + ph; q = .0075 * math.sin(w); z = .013 + .006 * math.cos(w) + .006 * max(0, math.sin(t * 3 + i * .3)) * (i / len(order)) ** 2
                pts.append(((a + q) * math.cos(t), (b + q) * math.sin(t), z, .0098))
            add(sweep(pts, 7, 1, close=False), m)
    highs = fuse(mats, voxel=.0034, relax=0, uneven=.0006); return highs, 3600, None


def lamp_table():
    """A table lamp with a fringed shade and a turned foot."""
    mats = dict(wood=old_wood('wood', '#2f1c13', '#774a2c', '#bd8c5a', .9), shade=cloth('shade', '#c9a25c', '#5a3a20', 110), red=cloth('red', '#8a2f25', '#3a1612', 90), brass=metal('brass', '#7d6032', '#d3ae68', .7))
    add(turned([(.001, 0), (.092, .002), (.098, .012), (.090, .024), (.060, .032), (.030, .046), (.022, .062), (.034, .078), (.052, .105), (.056, .135), (.040, .170), (.020, .195), (.026, .206), (.018, .220), (.015, .255), (.001, .262)], 44), 'wood'); add(sweep([(0, 0, .25, .008), (0, 0, .30, .008)], 12), 'brass')
    n = 72; prof = [(.070, .455), (.076, .440), (.092, .405), (.120, .355), (.158, .300), (.178, .275), (.172, .273), (.150, .300), (.112, .352), (.066, .440)]
    add(rings([[((r * (1 + .035 * abs(math.sin(4 * a)) - .02)) * math.cos(a), (r * (1 + .035 * abs(math.sin(4 * a)) - .02)) * math.sin(a), z) for a in [2 * math.pi * i / n for i in range(n)]] for r, z in prof], cap=False), 'shade'); add(rings([[(q * math.cos(a), q * math.sin(a), z) for a in [2 * math.pi * i / n for i in range(n)]] for q, z in ((.074, .436), (.074, .452))]), 'shade')
    for r, z, w in ((.174, .276, .0065), (.071, .455, .0065)): add(sweep([(r * math.cos(a), r * math.sin(a), z, w) for a in [2 * math.pi * i / 40 for i in range(41)]], 10, 2, close=False), 'red')
    for i in range(44): a = 2 * math.pi * i / 44; add(sweep([(.174 * math.cos(a), .174 * math.sin(a), .275, .0062), (.176 * math.cos(a), .176 * math.sin(a), .250, .0070), (.176 * math.cos(a), .176 * math.sin(a), .234, .0040)], 7, 2), 'red')
    add(turned([(.012, 0), (.018, .008), (.008, .016), (.014, .030), (.001, .042)], 24), 'brass', (0, 0, .452))
    highs = fuse(mats, voxel=.0020, relax=1, uneven=dict(wood=.0008, shade=.0010, red=.0004, brass=.0002)); return highs, 3400, None


def stairs_flight():
    """One flight from floor to floor, corner to corner of its place, so that flights turned about make one staircase.
    True size 3.2 by 2.56; the game shows it 1.25 times larger, a place 4.0 wide and 3.2 high."""
    RUN, RISE, STEPS, D = 3.2, 2.56, 13, .84; f = -D / 2; s, h = RUN / STEPS, RISE / STEPS; x0 = -RUN / 2; under = .26
    mats = dict(cream=old_paint('cream', '#cbbb98', '#5a3a24', 1.0, .5), wood=old_wood('wood', '#4a2d1c', '#8a5a38', '#c39560', .9), dark=old_wood('dark', '#2f1c13', '#6b4228', '#b08255', .8), red=cloth('red', '#8a2f25', '#2c1512', 70, [('#c9a96a', 1, .27, .285), ('#c9a96a', 1, .57, .585)], .004), brass=metal('brass', '#7d6032', '#d3ae68', .8))
    saw = [(0, 0)]
    for k in range(STEPS): saw += [(k * s, (k + 1) * h - .030), ((k + 1) * s, (k + 1) * h - .030)]
    saw += [(RUN, RISE - under), (under * RUN / RISE, 0)]
    for y0, y1 in ((f, f + .05), (D / 2 - .06, D / 2 - .01)):
        bm = bmesh.new(); a = [bm.verts.new((x0 + x, y0, z)) for x, z in saw]; b = [bm.verts.new((x0 + x, y1, z)) for x, z in saw]; bm.faces.new(a); bm.faces.new(b[::-1])
        for i in range(len(a)): bm.faces.new((a[i], b[i], b[(i + 1) % len(a)], a[(i + 1) % len(a)]))
        bmesh.ops.triangulate(bm, faces=[g for g in bm.faces if len(g.verts) > 4]); bmesh.ops.recalc_face_normals(bm, faces=bm.faces); add(bm, 'cream', grain='x')
    a = math.atan2(RISE, RUN); L = math.hypot(RUN - under * RUN / RISE, RISE - under); c = (under * RUN / RISE / 2, 0, (RISE - under) / 2)
    add(plate([(-L / 2 + .02, -D / 2 + .03), (L / 2, -D / 2 + .03), (L / 2, D / 2 - .03), (-L / 2 + .02, D / 2 - .03)], [(0, .004), (0, .030)]), 'cream', c, (0, -a, 0))
    add(sweep([(x0 + under * RUN / RISE + .03, f - .004, .035, .020), (x0 + RUN - .02, f - .004, RISE - under + .010, .020)], 14, 3), 'cream')      # a bead along the lower edge
    for k in range(STEPS):
        x = x0 + (k + .5) * s; z = (k + 1) * h; w = s + .045
        add(plate(rounded(w, D + .06, .012, step=.03), [(.012, z - .040), (.002, z - .034), (0, z - .020), (.004, z - .006), (.012, z)]), 'wood', (x - .018, 0, 0), grain='y'); add(plate(rounded(.022, D - .05, .003, step=.06), [(0, k * h), (0, z - .030)]), 'cream', (x0 + k * s + .014, 0, 0), grain='y')
        if k > 0: add(sweep(spiral((x0 + (k + .56) * s, z - .105), .040, .008, 1.15, math.pi * .5, .012, .006, y=f - .006, flip=-1), 9, 2), 'cream'); add(sweep([(x0 + (k + .56) * s, f - .006, z - .062, .012), (x0 + (k + .25) * s, f - .006, z - .070, .010), (x0 + (k + .10) * s, f - .006, z - .110, .005)], 9), 'cream')      # a scroll carved under each tread's end
        add(plate(rounded(s + .020, .40, .01, step=.03), [(.004, z - .004), (0, z + .002), (0, z + .008), (.006, z + .014)]), 'red', (x - .026, 0, 0)); add(plate(rounded(.018, .40, .004, step=.05), [(0, k * h), (0, z + .006)]), 'red', (x0 + k * s - .022, 0, 0)); add(sweep([(x0 + k * s - .012, -.235, k * h + .014, .008), (x0 + k * s - .012, .235, k * h + .014, .008)], 10, 3), 'brass')
        for q in ((.22, .72) if k < STEPS - 1 else (.22,)):
            if k == 0 and q < .5: continue
            t = .70 + q * h; add(turned([(.020, 0), (.022, .012), (.014, .030), (.015, .060), (.026, .13), (.030, .19), (.020, .28), (.012, .36), (.018, .375), (.012, .39), (.014, .52), (.019, t - .05), (.016, t)], 18), 'cream', (x0 + (k + q) * s, f + .045, z - .004), grain='z')
    r = .75; P = lambda t, dz=0: (x0 + t * RUN, f + .045, h + t * RISE + r + dz - .10)
    add(sweep([(*P(.03, .035), .034), (*P(.06), .036), (*P(.5, -.012), .036), (*P(1.0), .036), (*P(1.02), .036)], 20, 14, .82), 'dark')
    n = (x0 + .085, f + .045); add(squared([(.060, .060, 0, 0, 0), (.066, .066, .02, 0, 0), (.066, .066, .22, 0, 0), (.058, .058, .24, 0, 0), (.036, .036, .27, 0, 0), (.050, .050, .36, 0, 0), (.052, .052, .44, 0, 0), (.034, .034, .60, 0, 0), (.040, .040, .66, 0, 0), (.060, .060, .69, 0, 0), (.062, .062, .92, 0, 0), (.078, .078, .945, 0, 0), (.080, .080, .965, 0, 0), (.050, .050, .985, 0, 0)], 36, 5), 'dark', (*n, 0), grain='z')
    add(turned([(.030, 0), (.028, .02), (.050, .035), (.072, .075), (.074, .110), (.050, .150), (.018, .175), (.022, .188), (.001, .205)], 32), 'dark', (*n, .980))
    highs = fuse(mats, voxel=dict(cream=.0052, wood=.0050, dark=.0046, red=.0050, brass=.0036), relax=dict(cream=1, wood=1, dark=2, red=1, brass=1), uneven=dict(cream=.0012, wood=.0024, dark=.0014, red=.0022, brass=.0003), dents=dict(wood=22, cream=8, dark=6)); return highs, 10500, [.56, .14, .14, .10, .06]


if __name__ == '__main__':
    name, out = sys.argv[1:3]; reset(sum(map(ord, name))); highs, tris, share = globals()[name](); finish(name, out, highs, tris, int(sys.argv[3]) if len(sys.argv) > 3 else 1024, share)
