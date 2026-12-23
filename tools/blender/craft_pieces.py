"""python3 craft_pieces.py <piece> <outdir>: builds one piece, bakes it and saves <outdir>/<piece>.glb"""
import sys, math, os
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from craft_kit import *
import craft_kit as K, bpy

WALNUT = lambda: wood('walnut', '#3a2a1f', '#76573f', .55)
OAK = lambda: wood('oak', '#86603a', '#bb8d5a', .5)
CREAM = lambda: paint('cream', '#cdbf9d')
BLUE = lambda: paint('blue', '#86a5ad')
OCHRE = lambda: plain('ochre', '#a87c30', 0.2, 40, 0.15, rub=0.6)
IRON = lambda: plain('iron', '#3b3632', 0.16, 40, 0.2, rub=0.5)
PAPER = lambda: plain('paper', '#ddd1b5', 0.16, 45, 0.12, '#7a6248')
KRAFT = lambda: plain('kraft', '#a0713f', 0.3, 55, 0.3)
STRING = lambda: plain('string', '#e6d3a8', 0.3, 160, 0.6)
RED = lambda: paint('red', '#93291f')


def knob(x, y, z, r, mat):
    lathe([(r * .45, 0), (r * .42, r * .7), (r * .95, r * 1.0), (r, r * 1.45), (r * .62, r * 1.95)], (x, y, z), mat, (math.pi / 2, 0, 0), 12)


def letter(x, y, z, w=0.13, rot=(0, 0, 0)):
    box((w, 0.09, 0.009), (x, y, z), PAPER(), rot, 0.002)


def parcel(w, d, h, x, y, z, turn=0.0):
    box((w, d, h), (x, y, z), KRAFT(), (0, 0, turn), 0.012, 2); c, s = math.cos(turn), math.sin(turn); t = 0.016; o = 0.005
    at = lambda a, b: (x + a * c - b * s, y + a * s + b * c)
    kx = -w * .12
    box((t, d + 2 * o, h + 2 * o), (*at(kx, 0), z - o), STRING(), (0, 0, turn), 0.004); box((w + 2 * o, t, h + 2 * o), (*at(0, 0), z - o), STRING(), (0, 0, turn), 0.004)
    box((w + 2 * o, d + 2 * o, t), (x, y, z + h * .5), STRING(), (0, 0, turn), 0.004)


def mail_cabinet():
    W, D, H = 1.36, 0.36, 1.56; t = 0.055; wal = WALNUT(); f = -D / 2
    box((W + .05, D + .03, .10), (0, 0, 0), wal, bevel=.014, seg=2)
    box((W, D, .03), (0, 0, .10), wal)
    for s in (-1, 1): box((t, D, H - .24), (s * (W / 2 - t / 2), 0, .13), wal)
    box((W - .02, .025, H - .24), (0, D / 2 - .02, .13), wal, grain='x')
    box((W - 2 * t + .02, D - .02, .045), (0, .005, .455), wal)                       # over the parcels
    box((W - 2 * t + .02, .03, .985), (0, f + .06, .49), wal, grain='x')              # behind the doors
    box((W + .02, D + .015, .05), (0, 0, H - .115), wal); box((W + .10, D + .07, .065), (0, 0, H - .065), wal, bevel=.018, seg=2)
    n, rows = 5, 4; x0 = -W / 2 + t; pw = (W - 2 * t) / n; ph = (H - .115 - .50) / rows; blue = {(1, 2), (3, 0), (4, 3)}
    full = {(0, 3): 1, (2, 1): 3, (3, 2): 1, (1, 0): 1, (4, 1): 1, (2, 3): 1}
    for i in range(n):
        for j in range(rows):
            x = x0 + pw * (i + .5); z = .50 + ph * j; m = BLUE() if (i, j) in blue else CREAM(); a = K.R.uniform(-.012, .012)
            box((pw - .016, .034, ph - .016), (x, f + .022, z + .008), m, (0, a, 0), .007, 2, grain='x')
            box((pw * .60, .012, .024), (x, f + .003, z + ph * .71), IRON(), bevel=.003)     # the slot
            box((.085, .008, .038), (x, f + .002, z + ph * .46), PAPER(), (0, a * 3, 0), .002)    # the name
            knob(x, f + .008, z + ph * .24, .021, OCHRE())
            for q in range(full.get((i, j), 0)):
                letter(x + K.R.uniform(-.012, .012), f - .022 - .007 * q, z + ph * .71 + .004 + .011 * q, .125, (K.R.uniform(-.10, .06), 0, K.R.uniform(-.12, .12)))
    parcel(.34, .24, .22, -.44, -.03, .13, .05);
    parcel(.26, .22, .29, -.10, -.02, .13, -.07); parcel(.40, .24, .15, .27, -.03, .13, .03); parcel(.27, .19, .13, .25, -.02, .285, -.10); parcel(.13, .2, .26, .54, -.03, .13, .06)
    parcel(.36, .22, .15, -.36, .01, H, .12)                                       # what did not fit
    for q in range(5): letter(.33 + K.R.uniform(-.01, .01), -.03, H + .0095 * q, .17, (0, 0, K.R.uniform(-.25, .25)))


def desk_oak():
    W, D, H = 1.45, 0.70, 0.76; oak = OAK(); f = -D / 2
    box((W, D, .055), (0, 0, H - .055), oak, bevel=.012, seg=2)
    box((W - .08, D - .08, .03), (0, 0, H - .085), oak)
    lx = -W / 2 + .075
    for s in (-1, 1): box((.085, .085, H - .085), (lx, s * (D / 2 - .085), 0), oak, bevel=.012, seg=2)
    box((.035, D - .24, .42), (lx, 0, .22), oak, grain='y')
    px = W / 2 - .275; pw = .46
    box((pw, D - .09, H - .16), (px, 0, .075), oak, grain='z'); box((pw - .03, D - .13, .075), (px, 0, 0), WALNUT())
    hs = [.235, .175, .135]; z = .095
    for h in hs:
        a = K.R.uniform(-.006, .006); box((pw - .05, .035, h - .014), (px, f + .036, z), oak, (0, a, 0), .009, 2, grain='x'); knob(px, f + .020, z + h / 2 - .007, .026, OCHRE()); z += h
    box((W - .66, .03, .10), (-.215, f + .075, H - .185), oak); box((W - .60, .03, .40), (-.215, D / 2 - .06, H - .485), oak, grain='x')


def counter_shop():
    W, D, H = 1.70, 0.62, 0.98; g = paint('green', '#355a45', '#7d5733'); wal = WALNUT(); f = -D / 2
    box((W - .02, D - .02, .10), (0, 0, 0), wal, bevel=.01); box((W, D, H - .16), (0, 0, .10), g, grain='x')
    box((W + .10, D + .10, .06), (0, 0, H - .06), wal, bevel=.016, seg=2); box((W + .04, D + .04, .03), (0, 0, H - .09), g)
    n = 3; pw = W / n
    for i in range(n):
        x = -W / 2 + pw * (i + .5); zz = .17; hh = H - .33; w = pw - .09
        for s in (-1, 1): box((.05, .028, hh), (x + s * (w / 2 - .025), f - .008, zz), g, bevel=.008)
        for q in (0, hh - .05): box((w - .1, .026, .05), (x, f - .007, zz + q), g, bevel=.008)
        box((w - .19, .024, hh - .19), (x, f - .006, zz + .095), g, bevel=.014, grain='z')
    x, z = .50, H                                                                  # the cash register
    cr = paint('reg', '#c4ae7c', '#8a5a34'); rd = RED()
    box((.44, .40, .10), (x, .02, z), wal, bevel=.012, seg=2); box((.36, .02, .055), (x, -.185, z + .022), cr, bevel=.006); knob(x, -.193, z + .05, .017, OCHRE())
    prism([(-.17, 0), (.19, 0), (.19, .34), (.02, .34), (-.02, .30), (-.13, .09), (-.17, .07)], .40, (x + .20, .03, z + .10), cr, (0, 0, math.pi / 2), .016, 2) 
    for r in range(3):
        for c in range(5):
            yy = -.105 + r * .042; zz = z + .10 + .115 + r * .078
            lathe([(.006, 0), (.006, .016), (.019, .018), (.020, .028), (.015, .032)], (x - .13 + c * .065, yy, zz), rd if (r == 2 and c == 4) else (PAPER() if (r + c) % 4 else BLUE()), (math.radians(62), 0, 0), 10)
    box((.34, .10, .15), (x, .115, z + .43), cr, bevel=.02, seg=2); box((.26, .012, .085), (x, .062, z + .463), IRON(), bevel=.004)
    for q, m in ((-.075, PAPER()), (0, PAPER()), (.075, PAPER())): box((.056, .008, .062), (x + q, .056, z + .474), m, bevel=.002)
    tube([(x + .21, .06, z + .24), (x + .27, .06, z + .24), (x + .275, .02, z + .30), (x + .275, -.02, z + .36)], .013, IRON()); lathe([(.012, 0), (.028, .012), (.028, .045), (.012, .058)], (x + .275, -.02, z + .355), rd, n=12)
    box((.24, .18, .012), (-.02, -.10, z), KRAFT(), (0, 0, .15), .003); box((.20, .15, .014), (-.02, -.10, z + .012), PAPER(), (0, 0, .02), .003)
    jar = plain('jar', '#86a89b', .08, 20, .05, rub=.5)
    lathe([(.075, 0), (.092, .02), (.092, .17), (.070, .20), (.070, .215)], (-.52, .02, z), jar, n=18); lathe([(.080, 0), (.084, .01), (.084, .04), (.07, .052), (.02, .056), (.026, .085), (.012, .095)], (-.52, .02, z + .213), rd, n=18)


def bed_metal():
    W, L = .98, 2.02; g = plain('tube', '#86a58d', .22, 26, .18, '#33463a', rub=.7); r = .030; f = -L / 2 + r; b = L / 2 - r; x = W / 2 - r
    def end(y, h, low):
        c = .11; arc = [(x - c + c * math.sin(a), y, h - c + c * math.cos(a)) for a in [math.pi / 2 * q / 4 for q in range(5)]]
        tube([(-x, y, .02)] + [(-p[0], y, p[2]) for p in arc[::-1]] + arc + [(x, y, .02)], r, g, 10)
        for q in (-.25, 0, .25): tube([(q, y, low), (q, y, h - .01)], .019, g, 8)
        tube([(-x, y, low), (x, y, low)], .023, g, 8)
        for s in (-1, 1): lathe([(.036, 0), (.040, .012), (.040, .04), (.03, .055)], (s * x, y, 0), IRON(), n=12); lathe([(.036, 0), (.041, .01), (.041, .05), (.036, .06)], (s * x, y, low - .03), g, n=12)
    end(f, .62, .30); end(b, 1.02, .30)
    for s in (-1, 1): box((.035, L - .08, .07), (s * x, 0, .27), g, bevel=.006)
    st = stripes('ticking', '#c9bc9c', '#5f7690'); box((W - .10, L - .14, .19), (0, 0, .31), st, bevel=.045, seg=3, grain='y')
    pil = plain('pillow', '#cfc4ab', .2, 30, .5, '#7a6a55'); cushion(.66, .40, .17, (0, L / 2 - .30, .555), pil, (.16, 0, .04))
    bl = plain('blanket', '#8b8a85', .34, 90, .9, '#35332f'); hem = plain('hem', '#a5463c', .3, 90, .8)
    drape(W - .055, -L / 2 + .11, L / 2 - .74, .20, .522, .030, bl); drape(W - .015, L / 2 - .90, L / 2 - .765, .195, .526, .031, hem); drape(W - .05, L / 2 - .78, L / 2 - .60, .17, .531, .034, pil)


def stripes(name, a, b):
    m = K._make(name)
    if not m: return K._mats[name]
    n = N(m); g = n.new('ShaderNodeNewGeometry'); s = n.new('ShaderNodeSeparateXYZ'); n.put(s.inputs[0], g.outputs['Position'])
    w = n.math('ADD', n.math('ADD', s.outputs[0], s.outputs[2]), n.math('MULTIPLY', n.noise((9, 9, 9)), .004)); k = n.math('FRACT', n.math('MULTIPLY', w, 13.0))
    band = n.math('MULTIPLY', n.ramp(k, .30, .34), n.ramp(k, .70, .66)); v = n.noise((1, 1, 1), 70, 4)
    col = n.mix(band, rgb(a), rgb(b)); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', v, .3, .85))
    return finish(m, n, hs.outputs[0], v, .5, .003, '#4a3c30')


def cushion(w, d, h, loc, mat, rot, n=9):
    """A stuffed pillow: full in the middle, pinched at the corners."""
    bm = bmesh.new(); g = {}
    for side in (1, -1):
        for i in range(n):
            for j in range(n):
                u, v = i / (n - 1) * 2 - 1, j / (n - 1) * 2 - 1; edge = i in (0, n - 1) or j in (0, n - 1)
                if side < 0 and edge: g[side, i, j] = g[1, i, j]; continue
                z = side * h / 2 * ((1 - u ** 4) * (1 - v ** 4)) ** .55; pinch = 1 - .07 * (1 - abs(u) ** 2) * abs(v) ** 6; pinch2 = 1 - .09 * (1 - abs(v) ** 2) * abs(u) ** 6
                z += K.R.uniform(-.004, .004) if not edge else 0; g[side, i, j] = bm.verts.new((u * w / 2 * pinch2, v * d / 2 * pinch, z))
        for i in range(n - 1):
            for j in range(n - 1): bm.faces.new((g[side, i, j], g[side, i + 1, j], g[side, i + 1, j + 1], g[side, i, j + 1])[::side])
    return part(bm, mat, loc, rot, bevel=0)


def drape(w, y0, y1, drop, top, thick, mat, nx=11, ny=9):
    """Cloth over the mattress: flat on top, hanging down both sides, with a few soft folds."""
    bm = bmesh.new(); half = w / 2; total = w + 2 * drop; rows = []
    for j in range(ny):
        y = y0 + (y1 - y0) * j / (ny - 1); row = []
        for i in range(2 * nx + 1):
            s = -total / 2 + total * i / (2 * nx); a = abs(s); sg = 1 if s > 0 else -1; r = .05
            if a < half - r: p = (s, top)
            elif a < half - r + r * math.pi / 2: q = (a - half + r) / r; p = (sg * (half - r + r * math.sin(q)), top - r + r * math.cos(q))
            else: d = a - (half - r + r * math.pi / 2); p = (sg * (half + .012 * math.sin(y * 21 + sg) * min(1, d * 9)), top - r - d)
            row.append((p[0], y, p[1] + (.007 * math.sin(y * 9 + s * 7) if a < half - r else 0)))
        rows.append(row)
    def inward(p): k = 1 if abs(p[0]) > half - .03 else 0; return (p[0] * (1 - k * thick / half), p[1], p[2] - (0 if p[2] < top - .05 else thick))
    O = [[bm.verts.new(p) for p in r] for r in rows]; I = [[bm.verts.new(inward(p)) for p in r] for r in rows]; m = 2 * nx
    for j in range(ny - 1):
        for i in range(m): bm.faces.new((O[j][i], O[j][i + 1], O[j + 1][i + 1], O[j + 1][i])); bm.faces.new((I[j][i + 1], I[j][i], I[j + 1][i], I[j + 1][i + 1]))
        bm.faces.new((O[j][0], O[j + 1][0], I[j + 1][0], I[j][0])); bm.faces.new((O[j][m], I[j][m], I[j + 1][m], O[j + 1][m]))
    for i in range(m): bm.faces.new((O[0][i + 1], O[0][i], I[0][i], I[0][i + 1])); bm.faces.new((O[-1][i], O[-1][i + 1], I[-1][i + 1], I[-1][i]))
    return part(bm, mat, bevel=0)


def chair_barber():
    red = plain('leather', '#86241c', .34, 34, .55, '#2c0d0a', rub=.45); cr = paint('body', '#c4b48c', '#6f5f4a', wear=.6); ir = IRON(); st = plain('steel', '#8f8a7e', .2, 40, .15, '#3a3630', rub=.6)
    lathe([(.30, 0), (.315, .012), (.315, .045), (.28, .07), (.12, .095), (.085, .13), (.085, .40), (.14, .43), (.14, .46)], (0, .03, 0), st, n=24)
    lathe([(.105, 0), (.112, .01), (.112, .07), (.105, .08)], (0, .03, .20), ir, n=20)
    box((.56, .56, .09), (0, .02, .45), cr, bevel=.025, seg=2); box((.52, .56, .13), (0, -.01, .53), red, bevel=.045, seg=3)
    for s in (-1, 1):
        prism([(-.27, .50), (-.27, .70), (-.22, .75), (.24, .78), (.28, .74), (.28, .50)], .055, (s * .305 + (.0275), 0, 0), cr, (0, 0, math.pi / 2), .014, 2)
        box((.085, .46, .055), (s * .305, -.01, .765), red, (.05, 0, 0), .022, 2)
        lathe([(.028, 0), (.030, .006), (.022, .016)], (s * .333, -.02, .62), st, (0, s * math.pi / 2, 0), 10)
    t = -.20
    box((.50, .10, .66), (0, .27, .60), cr, (t, 0, 0), .03, 2)
    for q in range(3): box((.46, .10, .20), (0, .205 + .043 * q, .635 + .205 * q), red, (t, 0, 0), .040, 3)
    box((.10, .035, .14), (0, .395, 1.23), st, (t, 0, 0), .006); box((.30, .10, .15), (0, .355, 1.33), red, (t, 0, 0), .040, 3)
    for s in (-1, 1): tube([(s * .20, -.24, .49), (s * .20, -.40, .36), (s * .20, -.52, .20)], .019, st)
    box((.50, .20, .035), (0, -.55, .165), st, (.35, 0, 0), .01, 2); box((.42, .15, .02), (0, -.556, .20), ir, (.35, 0, 0), .006); tube([(.30, .12, .40), (.40, .12, .42), (.47, .10, .52)], .014, st); lathe([(.012, 0), (.026, .012), (.026, .04), (.012, .055)], (.47, .10, .51), red, n=12)


def door_practice():
    cr = CREAM(); rd = paint('door', '#8a2b20', '#7d5733'); W, H = 1.14, 2.12; f = .11
    for s in (-1, 1):
        box((f, .13, H - .10), (s * (W / 2 - f / 2), 0, .0), cr, bevel=.012, seg=2); box((.10, .56, .09), (s * (W / 2 - f / 2), 0, 0), WALNUT(), bevel=.014, seg=2)
        for q in (-1, 1): prism([(0, 0), (.17, 0), (0, .22)], .05, (s * (W / 2 - f / 2) - q * .025, q * .06, .085), WALNUT(), (0, 0, q * math.pi / 2), .006)
    box((W + .10, .17, .12), (0, 0, H - .12), cr, bevel=.016, seg=2); box((W - 2 * f, .12, .035), (0, 0, .0), WALNUT())
    w = W - 2 * f - .02; h = H - .18; z = .045; box((w, .045, h), (0, .02, z), rd, bevel=.006, grain='z')
    st = .115; fy = -.012
    for x in (-w / 2 + st / 2, w / 2 - st / 2, 0): box((st if x else .10, .03, h - .004), (x, fy, z), rd, bevel=.007)
    for q, t in ((0, .20), (.80, .15), (h - .13, .125)): box((w - .01, .034, t), (0, fy, z + q), rd, bevel=.007)
    pw = (w - 2 * st - .10) / 2
    for s in (-1, 1):
        px = s * (.05 + pw / 2)
        for a, b in ((.20, .80), (.95, h - .13)): box((pw - .05, .03, b - a - .05), (px, fy + .004, z + a + .025), rd, bevel=.013)
    br = OCHRE(); kx = w / 2 - st / 2; box((.06, .012, .17), (kx, fy - .02, .92), br, bevel=.004, seg=2); knob(kx, fy - .024, 1.03, .036, br); box((.014, .006, .032), (kx, fy - .028, .945), IRON(), bevel=0)
    lathe([(.022, 0), (.022, .012), (.012, .014)], (0, fy - .016, 1.60), br, (math.pi / 2, 0, 0), 12)
    for q in (.28, 1.02, 1.74): lathe([(.016, 0), (.016, .10)], (-w / 2 - .004, -.035, q), br, n=10)
    box((.30, .008, .065), (0, fy - .02, z + .235 + .60), br, bevel=.003); box((.23, .006, .022), (0, fy - .024, z + .255 + .60), IRON(), bevel=0)
    # a doormat, worn by practice
    box((.74, .40, .022), (0, -.36, 0), plain('mat', '#9a6b3c', .42, 120, 1.0), bevel=.006)


def board_secret():
    wal = WALNUT(); W, H, z0 = 1.42, .98, .78; t = .07
    for s in (-1, 1):
        box((.065, .065, z0 + H + .02), (s * (W / 2 + .02), .03, 0), wal, bevel=.010, seg=2); box((.08, .56, .07), (s * (W / 2 + .02), .03, 0), wal, bevel=.012, seg=2)
        lathe([(.02, 0), (.034, .012), (.034, .035), (.015, .055)], (s * (W / 2 + .02), .03, z0 + H + .02), OCHRE(), n=12)
    box((W, .05, .06), (0, .03, .24), wal)
    box((W - .06, .03, H - .06), (0, .01, z0 + .03), plain('cork', '#a27443', .6, 75, .9), bevel=0)
    for q in (0, H - t): box((W, .06, t), (0, 0, z0 + q), wal, bevel=.012, seg=2)
    for s in (-1, 1): box((t, .058, H - 2 * t + .01), (s * (W / 2 - t / 2), 0, z0 + t), wal, bevel=.012, seg=2)
    y = -.010; pins = []; cols = [plain('n1', '#e2cf7a', .1, 40, .12), plain('n2', '#a9c4bd', .1, 40, .12), PAPER(), plain('n3', '#d9a08a', .1, 40, .12)]; ph = [plain('p%d' % i, c, .35, 14, .1) for i, c in enumerate(('#4c5a63', '#6e5a48', '#53614c'))]; face = plain('face', '#d8b48e', .1, 30, .1); rd = plain('wool', '#a8221a', .3, 200, .8)
    def pin(x, z): lathe([(.007, 0), (.007, .012), (.016, .020), (.018, .032), (.010, .040)], (x, y - .004, z), rd, (math.pi / 2, 0, 0), 9); pins.append((x, z))
    def photo(x, z, a, i, w=.19, h=.22):
        c, s = math.cos(a), math.sin(a); at = lambda u, v: (x + u * c + v * s, z - u * s + v * c)
        box((w, .008, h), (x, y, z), PAPER(), (0, a, 0), .002); u = at(0, .042); box((w - .035, .006, h - .06), (u[0], y - .005, u[1]), ph[i % 3], (0, a, 0), 0)
        u = at(0, .044); prism([(-.052, 0), (.052, 0), (.044, .042), (.018, .056), (-.018, .056), (-.044, .042)], .004, (u[0], y - .011, u[1]), IRON() if i % 2 else cols[1], (0, a, 0), 0)
        u = at(0, .118); lathe([(.029, 0), (.029, .004)], (u[0], y - .008, u[1]), face, (math.pi / 2, 0, 0), 12); u = at(0, h - .012); pin(*u)
    photo(-.45, z0 + .60, .05, 0); photo(.02, z0 + .63, -.07, 1, .23, .26); photo(.47, z0 + .56, .06, 2); photo(-.42, z0 + .15, -.05, 3); photo(.44, z0 + .13, .08, 4)
    for x, z, w, h, a, m in ((-.20, .47, .13, .13, .10, 0), (.25, .42, .15, .11, -.12, 1), (.02, .16, .26, .30, .03, 2), (-.20, .17, .12, .12, -.10, 3), (-.21, .72, .12, .10, -.06, 0)):
        box((w, .007, h), (x, y, z0 + z), cols[m], (0, a, 0), .002); pin(x, z0 + z + h - .015)
        for q in range(2 if h < .2 else 6): box((w * (.62 - .12 * (q % 2)), .003, .008), (x, y - .005, z0 + z + h - .045 - q * .032), IRON(), (0, a, 0), 0)
    def yarn(a, b): (x0, za), (x1, zb) = pins[a], pins[b]; tube([(x0 + (x1 - x0) * q / 6, y - .026, za + (zb - za) * q / 6 - .035 * math.sin(math.pi * q / 6)) for q in range(7)], .0065, rd, 6)
    for a, b in ((0, 1), (1, 2), (1, 7), (3, 7), (7, 4), (0, 5), (5, 7), (2, 6), (6, 4)): yarn(a, b)


if __name__ == '__main__':
    name, out = sys.argv[1:3]; reset(sum(map(ord, name)))
    globals()[name](); o = join(); tris = sum(len(p.vertices) - 2 for p in o.data.polygons); bake(o, name, int(sys.argv[3]) if len(sys.argv) > 3 else 2048)
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True)
    bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_image_format='WEBP', export_image_quality=92); print('BUILT', name, tris, 'tris', [round(x, 2) for x in o.dimensions])
