"""The second half of the list; built the same way: python3 craft_pieces2.py <piece> <outdir> [pixels]"""
import craft_pieces as C
from craft_pieces import *

SAGE = lambda: paint('sage', '#7f9a86', '#7d5733')


def washer_front():
    W, D, H = .72, .66, .96; w = paint('enamel', '#cfc6b0', '#8a7c66', wear=.45, chips=.25, strokes=.5); st = plain('steel', '#8f8a7e', .2, 40, .15, '#3a3630', rub=.6); f = -D / 2
    box((W - .06, D - .06, .06), (0, 0, 0), IRON(), bevel=.008); box((W, D, H - .06), (0, 0, .05), w, bevel=.035, seg=3, grain='z'); box((W + .02, D + .02, .035), (0, 0, H - .035), w, bevel=.014, seg=2)
    lathe([(.262, 0), (.268, .02), (.245, .045), (.205, .05), (.195, .03), (.19, -.01), (.05, -.012)], (0, f + .004, .43), st, (math.pi / 2, 0, 0), 28)
    lathe([(.192, 0), (.188, .022), (.14, .050), (.07, .064), (.01, .068)], (0, f + .006, .43), plain('glass', '#3f6470', .22, 9, .05), (math.pi / 2, 0, 0), 24)
    for a, r, m in ((.6, .075, RED()), (2.4, .085, CREAM()), (4.0, .080, OCHRE()), (5.4, .06, BLUE())): lathe([(r, 0), (r * .92, .016), (r * .6, .028), (.01, .032)], (.085 * math.cos(a), f - .038, .43 + .085 * math.sin(a)), m, (math.pi / 2, 0, 0), 11)      # clothes against the glass
    box((.035, .035, .13), (.245, f - .035, .37), st, bevel=.01, seg=2)
    box((W - .06, .03, .13), (0, f + .002, H - .185), SAGE(), bevel=.01); box((.20, .02, .07), (-.20, f - .018, H - .155), w, bevel=.006); box((.10, .015, .018), (-.20, f - .032, H - .115), IRON(), bevel=.003)
    for x, r in ((.06, .042), (.18, .03), (.27, .03)): lathe([(r, 0), (r * 1.05, .012), (r * .8, .035)], (x, f - .012, H - .12), RED() if x < .1 else st, (math.pi / 2, 0, 0), 16); box((.008, .012, r * 1.3), (x, f - .046, H - .12), PAPER(), bevel=.002)
    box((.15, .09, .20), (-.20, .08, H), RED(), (0, 0, .2), .008, 2); box((.115, .004, .09), (-.209, .034, H + .06), PAPER(), (0, 0, .2), 0); tw = [plain('towel%d' % q, c, .3, 60, .8) for q, c in enumerate(('#cfc4ab', '#7f9fa6', '#a8593f'))]
    for q in range(3): box((.30 - q * .008, .25, .062), (.16 + R.uniform(-.008, .008), .06, H + q * .060), tw[q], (0, 0, R.uniform(-.07, .07)), .026, 3)


def frame_shelf(W, D, H, shelves, wood_m, back=True):
    t = .055; f = -D / 2
    for s in (-1, 1): box((t, D, H), (s * (W / 2 - t / 2), 0, 0), wood_m, bevel=.010, seg=2)
    if back: box((W - .02, .022, H - .06), (0, D / 2 - .015, .04), wood_m, grain='z')
    for z in shelves: box((W - 2 * t + .01, D - .015, .042), (0, 0, z - .042), wood_m, bevel=.007)
    box((W + .07, D + .05, .055), (0, 0, H), wood_m, bevel=.014, seg=2); box((W - 2 * t, .03, .09), (0, f + .03, 0), wood_m)


def tin(x, y, z, r, h, body, band):
    lathe([(r, 0), (r * 1.03, .008), (r, .016), (r, h - .016), (r * 1.03, h - .008), (r * .96, h)], (x, y, z), body, n=14); lathe([(r * 1.02, 0), (r * 1.02, h * .52)], (x, y, z + h * .24), band, n=14)


def bottle(x, y, z, r, h, m):
    lathe([(r * .9, 0), (r, .01), (r, h * .55), (r * .38, h * .74), (r * .36, h * .92), (r * .46, h * .925), (r * .46, h)], (x, y, z), m, n=12); lathe([(r * 1.02, 0), (r * 1.02, h * .24)], (x, y, z + h * .16), PAPER(), n=12)


def shelf_goods_wood():
    W, D, H = 1.30, .42, 1.72; frame_shelf(W, D, H, [.12, .52, .92, 1.32], OAK()); y = -.06; st = plain('tinplate', '#a39d8e', .18, 40, .15, rub=.5)
    glass = [plain('b1', '#4f7355', .2, 12, .05, rub=.4), plain('b2', '#8a5a2c', .2, 12, .05, rub=.4)]; bands = [RED(), OCHRE(), BLUE(), SAGE()]
    for i in range(7): bottle(-.50 + i * .165 + R.uniform(-.01, .01), y + R.uniform(-.02, .03), 1.32, .052, .29, glass[(i * 2) % 3 % 2])
    for i in range(5): tin(-.49 + i * .135, y, .92, .056, .15, st, bands[i % 4])
    for i in range(4): tin(-.42 + i * .135, y + .01, 1.075, .056, .15, st, bands[(i + 2) % 4])
    for i, m in enumerate((RED(), CREAM(), BLUE())): box((.115, .17, .27), (.27 + i * .125, y + .02, .92), m, (0, 0, R.uniform(-.06, .06)), .006); box((.075, .004, .10), (.27 + i * .125, y - .069, 1.01), PAPER(), bevel=0)
    red = plain('apple', '#9c2f24', .3, 14, .1, rub=.2); grn = plain('pear', '#8b9a45', .3, 14, .1)
    for s, m in ((-.30, red), (.30, grn)):       # two crates
        for q in (-1, 1): box((.52, .018, .15), (s, y + q * .135, .54), WALNUT(), bevel=.004); box((.018, .27, .15), (s + q * .25, y, .54), WALNUT(), bevel=.004)
        box((.50, .26, .06), (s, y, .525), WALNUT(), bevel=0)
        for i in range(5):
            for j in range(2): lathe([(.018, 0), (.045, .018), (.056, .05), (.046, .082), (.015, .092)], (s - .19 + i * .095 + (j % 2) * .02, y - .06 + j * .11, .60 + R.uniform(0, .02)), m, (R.uniform(-.3, .3), R.uniform(-.3, .3), 0), 9)
    parcel(.42, .26, .24, -.33, y, .12, .04); sack = plain('sack', '#b39a6c', .4, 80, .9)
    for x, h in ((.10, .27), (.40, .25)): cushion(h, .26, .22, (x, y, .12 + h / 2 - .01), sack, (math.pi / 2, math.pi / 2, 0), 7)
    parcel(.30, .22, .18, .30, .02, H + .055, .15); tin(-.36, 0, H + .055, .08, .17, st, RED())


def shelf_files():
    W, D, H = 1.30, .42, 1.82; wal = WALNUT(); sh = [.10, .53, .96, 1.39]; frame_shelf(W, D, H, sh, wal); cols = [paint('f1', '#5d7486'), paint('f2', '#7a3a30'), paint('f3', '#a08146'), paint('f4', '#556b52'), CREAM()]; y = -.045
    for k, z in enumerate(sh):
        x = -W / 2 + .075; stop = W / 2 - .07 - (.34 if k in (0, 2) else 0)
        while x < stop - .07:
            w = R.uniform(.062, .085); h = R.uniform(.285, .325); lean = .12 if R.random() < .10 else 0
            if x + w > stop: break
            m = R.choice(cols); box((w - .004, .27, h), (x + w / 2 + (.018 if lean else 0), y, z), m, (0, lean, 0), .007, 2, grain='z'); box((w * .62, .004, .085), (x + w / 2 + (.036 if lean else 0), y - .137, z + h * .56), PAPER(), (0, lean, 0), 0)
            lathe([(.013, 0), (.013, .004)], (x + w / 2 + (.022 if lean else 0), y - .135, z + .06), IRON(), (math.pi / 2, 0, 0), 8); x += w + (.035 if lean else .002)
        if k in (0, 2):
            bx = W / 2 - .07 - .155
            for q in range(2): box((.29, .28, .135), (bx + R.uniform(-.01, .01), y, z + q * .145), KRAFT(), (0, 0, R.uniform(-.04, .04)), .007); box((.31, .30, .04), (bx, y, z + .10 + q * .145), KRAFT(), bevel=.006); box((.11, .004, .045), (bx, y - .152, z + .035 + q * .145), PAPER(), bevel=0)
    for q in range(6): box((.30, .22, .018), (-.30 + R.uniform(-.012, .012), 0, H + .055 + q * .018), PAPER() if q % 3 else cols[1], (0, 0, R.uniform(-.12, .12)), .003)
    parcel(.36, .26, .17, .26, 0, H + .055, -.08)


def garment(x, mat, w, h, top, turn, sleeves=True, trim=None):
    """One thing on a hanger, turned so that its front shows: shoulders, a body that widens and folds, sleeves, buttons."""
    ct, st = math.cos(turn), math.sin(turn); at = lambda u, v, z: (x + u * ct - v * st, u * st + v * ct, z)      # u across the shoulders, v out of the front (-y)
    bm = bmesh.new(); rows = [(0, .05, .03), (.02, .22, .045), (.07, .46, .065), (.14, .50, .075), (.5, .44, .080), (.8, .52, .095), (.97, .57, .10), (1.0, .55, .095)]; n = 18; rings = []
    for t, a, b in rows:
        ring = []
        for k in range(n):
            an = 2 * math.pi * k / n; fold = 1 + .13 * math.sin(an * 6 + x * 40) * max(0, t - .3); ring.append(bm.verts.new(at(a * w * math.cos(an), b * fold * math.sin(an), top - t * h)))
        rings.append(ring)
    for p, q in zip(rings, rings[1:]):
        for k in range(n): bm.faces.new((p[k], q[k], q[(k + 1) % n], p[(k + 1) % n]))
    bm.faces.new(rings[0]); bm.faces.new(rings[-1][::-1]); part(bm, mat, bevel=0)
    if sleeves:
        L = min(.56, h * .78)
        for s in (-1, 1): tube([at(s * w * .36, 0, top - .055), at(s * w * .52, -.01, top - .16), at(s * w * .60, -.02, top - .16 - L * .5), at(s * w * .60, -.05, top - .10 - L)], .045, mat, 9)
    trim = trim or CREAM(); tube([at(.055 * w / .4 * math.cos(q), -.045 + .028 * abs(math.cos(q)), top - .01 - .075 * abs(math.sin(q))) for q in [math.pi * k / 8 for k in range(9)]], .012, trim, 6)
    for q in range(4): z = top - .16 - q * h * .19; c = at(0, -(.074 + .012 * q), z); lathe([(.013, -.004), (.013, .004), (.008, .008)], c, OCHRE(), (math.pi / 2, 0, turn), 8)
    tube([at(-.02, 0, top - .01), at(0, 0, top + .05), at(.022, 0, top + .078), at(0, 0, top + .10)], .007, IRON(), 6)


def rack_clothes():
    W, H = 1.40, 1.52; wal = WALNUT(); br = OCHRE()
    for s in (-1, 1):
        lathe([(.024, 0), (.024, H)], (s * W / 2, 0, .07), wal, n=12); box((.07, .56, .055), (s * W / 2, 0, .035), wal, bevel=.012, seg=2)
        lathe([(.02, 0), (.036, .014), (.036, .04), (.014, .064)], (s * W / 2, 0, H + .07), br, n=12)
        for q in (-1, 1): lathe([(.022, -.014), (.030, -.008), (.030, .008), (.022, .014)], (s * W / 2, q * .22, .030), IRON(), (0, math.pi / 2, 0), 12)
    tube([(-W / 2, 0, H - .015), (W / 2, 0, H - .015)], .020, br, 10); box((W, .30, .035), (0, 0, .16), wal, bevel=.008, grain='x')
    wool = lambda n, c: plain(n, c, .34, 70, .8, rub=.15); ms = [wool('g1', '#7c2b24'), wool('g2', '#c4b590'), wool('g3', '#3f5b6b'), wool('g4', '#a8812f'), wool('g5', '#5e7355'), wool('g6', '#6f5140'), wool('g7', '#b9a9a0'), wool('g8', '#8a3f45')]
    for i in range(6): garment(-.535 + i * .214 + R.uniform(-.01, .01), ms[[0, 2, 1, 4, 3, 5][i]], .40, [.62, .98, .70, .90, .66, .94][i], H - .12, .62 + R.uniform(-.06, .06), sleeves=i != 3, trim=ms[[1, 1, 5, 1, 0, 3][i]])
    for i, m in enumerate((ms[5], IRON(), ms[0])):      # shoes in pairs
        for s in (-1, 1):
            x = -.42 + i * .36 + s * .058; box((.082, .22, .065), (x, -.03, .195), m, (0, 0, s * .06), .026, 2); box((.076, .10, .13), (x, .025, .205), m, (0, 0, s * .06), .022, 2)
    parcel(.22, .20, .12, .58, .02, .195, .1)


def barrier_guard():
    """A gatekeeper's arm across the room, on its counterweighted post."""
    rd = RED(); cr = CREAM(); W = 2.30; px = W / 2 - .20; z = .98
    box((.36, .36, .06), (px, 0, 0), IRON(), bevel=.01); box((.24, .26, .92), (px, 0, .06), cr, bevel=.018, seg=2, grain='z'); box((.26, .28, .10), (px, 0, .30), rd, bevel=.012); box((.30, .32, .05), (px, 0, .98), rd, bevel=.014, seg=2)
    n = 8; x0 = -W / 2 + .05; x1 = px + .30; seg = (x1 - x0) / n
    for i in range(n): box((seg + .002, .075, .115), (x0 + seg * (i + .5), -.18, z - .16), rd if i % 2 == 0 else cr, bevel=.006, grain='x')
    lathe([(.05, 0), (.075, .012), (.075, .05), (.04, .065)], (px, -.21, z - .10), OCHRE(), (math.pi / 2, 0, 0), 16); box((.17, .15, .24), (x1 + .02, -.18, z - .23), IRON(), bevel=.014, seg=2)
    box((.05, .05, .80), (x0 + .06, -.14, 0), cr, bevel=.008); box((.20, .20, .045), (x0 + .06, -.14, 0), IRON(), bevel=.008); box((.07, .16, .035), (x0 + .06, -.17, .79), IRON(), bevel=.006)
    lathe([(.16, 0), (.16, .018)], (-.18, -.225, z - .12), rd, (math.pi / 2, 0, 0), 24); box((.20, .008, .045), (-.18, -.247, z - .143), PAPER(), bevel=0)
    lathe([(.05, 0), (.05, .02), (.042, .03), (.042, .08), (.02, .10)], (px, 0, 1.03), plain('lampred', '#b8402c', .15, 12, .05), n=16)


def desk_screens():
    """A watcher's desk: stacked little televisions."""
    W, D, H = 1.50, .66, .76; wal = WALNUT(); f = -D / 2
    box((W, D, .055), (0, 0, H - .055), wal, bevel=.012, seg=2)
    for s in (-1, 1): box((.40, D - .08, H - .11), (s * (W / 2 - .23), 0, .055), wal, grain='z'); box((.36, D - .12, .06), (s * (W / 2 - .23), 0, 0), IRON())
    for s in (-1, 1):
        for q in range(2): box((.34, .03, .27), (s * (W / 2 - .23), f + .030, .085 + q * .295), wal, bevel=.009, seg=2, grain='x'); knob(s * (W / 2 - .23), f + .016, .22 + q * .295, .024, OCHRE())
    box((W - .84, .025, .45), (0, D / 2 - .08, .25), wal, grain='x'); cr = CREAM(); sg = SAGE(); st = plain('steel', '#8f8a7e', .2, 40, .15, '#3a3630', rub=.6)
    def tv(x, z, w, h, m, a, pic):
        box((w, .34, h), (x, .08, z), m, (0, 0, a), .022, 2, grain='x'); c, s = math.cos(a), math.sin(a); at = lambda u, v: (x + u * c - v * s, .08 + u * s + v * c)
        p = at(-.045, -.172); box((w - .15, .016, h - .07), (*p, z + .035), IRON(), (0, 0, a), .010, 2); p = at(-.045, -.180); box((w - .185, .012, h - .105), (*p, z + .0525), plain('scr', '#8fb0a6', .3, 9, .05), (0, 0, a), .012, 2)
        if pic:   # a little figure at a door, seen by a camera
            p = at(-.06, -.189); box((.055, .006, .10), (*p, z + .06), IRON(), (0, 0, a), 0); lathe([(.022, 0), (.022, .005)], (*p, z + .185), IRON(), (math.pi / 2, 0, a), 10)
        else:
            for q in range(3): p = at(-.045, -.188); box((w - .25, .005, .012), (*p, z + .10 + q * .045), IRON(), (0, 0, a), 0)
        for q in range(2): p = at(w / 2 - .055, -.172); lathe([(.018, 0), (.020, .008), (.013, .022)], (*p, z + h - .07 - q * .06), RED() if q else OCHRE(), (math.pi / 2, 0, a), 10)
    tv(-.45, H, .46, .36, cr, .10, True); tv(.02, H, .44, .33, sg, 0, False); tv(.47, H, .44, .35, cr, -.10, True); tv(-.20, H + .36, .42, .32, sg, .05, True); tv(.27, H + .35, .44, .33, cr, -.06, False)
    for a in (-1, 1): tube([(.27, .08, H + .67), (.27 + a * .14, .08, H + .92)], .007, st, 6)
    box((.20, .14, .03), (.02, -.20, H), IRON(), bevel=.006); tube([(.06, -.20, H + .02), (.06, -.20, H + .10), (.04, -.23, H + .15)], .008, st, 6); lathe([(.015, 0), (.026, .012), (.026, .05), (.012, .06)], (.04, -.225, H + .14), IRON(), (.5, 0, 0), 10)
    lathe([(.035, 0), (.042, .01), (.042, .085), (.036, .085), (.034, .07)], (-.48, -.21, H), RED(), n=14)


if __name__ == '__main__':
    name, out = sys.argv[1:3]; reset(sum(map(ord, name))); globals()[name](); o = join(); tris = sum(len(p.vertices) - 2 for p in o.data.polygons)
    if len(sys.argv) > 3 and sys.argv[3] == '0': print('CHECK', name, tris); sys.exit()
    bake(o, name, int(sys.argv[3]) if len(sys.argv) > 3 else 2048); bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_image_format='WEBP', export_image_quality=92); print('BUILT', name, tris, 'tris', [round(x, 2) for x in o.dimensions])
