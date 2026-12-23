"""Small pieces that tell what a room is: python3 craft_pieces3.py <piece> <outdir> [pixels]"""
from craft_pieces2 import *


def parcel_pile():
    """A mail sack with letters on top, and parcels nobody has come for."""
    sack = plain('mailsack', '#a08d66', .4, 80, .9)
    lathe([(.15, 0), (.225, .03), (.25, .16), (.235, .34), (.17, .46), (.135, .50), (.165, .56), (.15, .565)], (-.20, .04, 0), sack, (0, .06, 0), 18)
    tube([(-.175 + .142 * math.cos(a), .04 + .142 * math.sin(a), .497) for a in [2 * math.pi * k / 14 for k in range(15)]], .013, RED(), 6)
    for i, (x, y, a) in enumerate(((-.24, .02, -.5), (-.16, .06, .3), (-.10, .00, .75), (-.20, -.03, .1))): box((.15, .010, .13), (x, y, .52), PAPER() if i != 2 else BLUE(), (0, a, i * .2), .002)
    box((.27, .014, .19), (-.20, -.214, .13), PAPER(), (.04, 0, 0), .003)      # an envelope sewn on: this is mail, not money
    for s in (-1, 1): tube([(-.20 + s * .13, -.224, .312), (-.20, -.226, .215)], .008, IRON(), 6)
    lathe([(.030, 0), (.030, .010), (.020, .014)], (-.20, -.222, .212), RED(), (math.pi / 2, 0, 0), 14)
    parcel(.42, .34, .26, .20, .06, 0, .10); parcel(.30, .26, .20, .24, .05, .26, -.16); parcel(.20, .18, .13, .20, .04, .46, .25); parcel(.24, .18, .14, .16, -.24, 0, -.12)


def mirror_barber():
    """The barber's wall: a mirror in a wooden frame over a low cupboard with bottles, and the striped pole."""
    W = 1.16; D = .36; f = -D / 2; g = paint('green', '#3f6a60', '#7d5733'); cr = CREAM(); wal = WALNUT()
    box((W - .06, D - .05, .07), (0, 0, 0), wal, bevel=.008); box((W, D, .66), (0, 0, .07), g, bevel=.012, seg=2, grain='x'); box((W + .06, D + .05, .05), (0, 0, .73), wal, bevel=.014, seg=2)
    for s in (-1, 0, 1): box((W / 3 - .05, .028, .54), (s * W / 3, f - .006, .13), cr, bevel=.010, seg=2, grain='x'); knob(s * W / 3, f - .018, .56, .022, OCHRE())
    z = .78; H = .92; w = .96; y = .10
    box((w, .035, H), (0, y + .03, z), wal, grain='z')
    for s in (-1, 1): box((.075, .075, H), (s * (w / 2 - .0375), y, z), wal, bevel=.012, seg=2)
    for q in (0, H - .075): box((w, .07, .075), (0, y, z + q), wal, bevel=.012, seg=2)
    box((w + .10, .10, .05), (0, y, z + H), wal, bevel=.014, seg=2); glass = plain('mirror', '#9db8bb', .16, 3.0, .02, '#50625f'); box((w - .14, .012, H - .14), (0, y + .006, z + .07), glass, bevel=0)
    shine = plain('shine', '#c9d8d4', .08, 3.0, .02)
    for x, ww in ((-.10, .085), (.03, .030)): prism([(x - .18, .14), (x - .18 + ww, .14), (x + .14 + ww, H - .14), (x + .14, H - .14)], .004, (0, y - .001, z), shine, bevel=0)
    for x, h, m in ((-.42, .20, plain('t1', '#7b2f26', .2, 12, .05, rub=.4)), (-.33, .15, plain('t2', '#5d8a80', .2, 12, .05, rub=.4)), (-.25, .22, plain('t3', '#a87c30', .2, 12, .05, rub=.4))): bottle(x, -.07, .78, .040, h, m)
    lathe([(.042, 0), (.046, .01), (.046, .085), (.040, .085)], (.28, -.07, .78), cr, n=14)      # the brush in its mug
    lathe([(.014, 0), (.018, .05), (.014, .06), (.030, .10), (.034, .13), (.012, .155)], (.285, -.07, .83), PAPER(), (.15, .2, 0), 10); cushion(.24, .16, .07, (.02, -.06, .80), plain('towel', '#cfc4ab', .3, 60, .8), (0, 0, .1), 6)
    px = W / 2 + .125; bz = .95                               # the pole
    box((.10, .05, .06), (px - .06, y, 1.22), OCHRE(), bevel=.006)
    lathe([(.030, 0), (.075, .02), (.080, .06), (.066, .075)], (px, y - .02, bz - .07), OCHRE(), n=16); lathe([(.066, 0), (.080, .015), (.075, .05), (.045, .085), (.026, .115), (.01, .12)], (px, y - .02, bz + .52), OCHRE(), n=16)
    lathe([(.062, 0), (.062, .53)], (px, y - .02, bz), swirl(), n=20)


def swirl():
    m = K._make('swirl')
    if not m: return K._mats['swirl']
    n = N(m); p = n.new('ShaderNodeNewGeometry'); t = n.new('ShaderNodeSeparateXYZ'); n.put(t.inputs[0], p.outputs['Normal']); q = n.new('ShaderNodeSeparateXYZ'); n.put(q.inputs[0], p.outputs['Position'])
    a = n.math('DIVIDE', n.math('ARCTAN2', t.outputs[1], t.outputs[0]), 2 * math.pi); k = n.math('FRACT', n.math('ADD', n.math('ADD', a, n.math('MULTIPLY', q.outputs[2], 3.6)), 5.0))
    red = n.math('MULTIPLY', n.ramp(k, .02, .04), n.ramp(k, .36, .34)); blu = n.math('MULTIPLY', n.ramp(k, .52, .54), n.ramp(k, .80, .78)); v = n.noise((1, 1, 1), 30, 4)
    col = n.mix(blu, n.mix(red, rgb('#d6cab0'), rgb('#93291f')), rgb('#3f5f78')); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', v, .2, .9)); return finish(m, n, hs.outputs[0], v, .1, .002)


def typewriter():
    """Chunky, green, with a sheet half written."""
    g = paint('typegreen', '#3c5a50', '#2a2a28', wear=.6, chips=.2, strokes=.5); ir = IRON(); st = plain('steel', '#8f8a7e', .2, 40, .15, '#3a3630', rub=.6)
    box((.42, .40, .05), (0, 0, 0), g, bevel=.014, seg=2)
    prism([(-.19, .04), (-.19, .07), (-.02, .13), (.02, .20), (.18, .22), (.18, .04)], .40, (.20, 0, 0), g, (0, 0, math.pi / 2), .014, 2)
    for r in range(3):
        for c in range(7): lathe([(.006, 0), (.006, .014), (.020, .016), (.020, .026), (.014, .029)], (-.156 + c * .052, -.155 + r * .050, .075 + r * .020), CREAM() if (r, c) != (1, 6) else RED(), (.32, 0, 0), 8)
    lathe([(.028, 0), (.028, .02), (.038, .022), (.038, .46), (.028, .462), (.028, .482)], (-.241, .09, .255), ir, (0, math.pi / 2, 0), 14)
    for s in (-1, 1): lathe([(.030, -.014), (.034, -.008), (.034, .008), (.030, .014)], (s * .258, .09, .255), st, (0, math.pi / 2, 0), 12)
    box((.29, .012, .31), (0, .120, .24), PAPER(), (-.16, 0, 0), .002)
    for q in range(5): box((.21 - .05 * (q % 2), .014, .010), (-.02 * (q % 2), .118 + .0265 + (q - 5.3) * .0062, .47 - q * .035), ir, (-.16, 0, 0), 0)
    tube([(-.25, .06, .27), (-.30, .02, .30), (-.33, -.02, .33)], .008, st, 6); box((.10, .008, .035), (0, -.012, .165), OCHRE(), (-.7, 0, 0), .002)


def paper_stack():
    """The Committee's product: a leaning pile, a spike of forms and a stamp."""
    cols = [PAPER(), PAPER(), KRAFT(), PAPER(), plain('pinkform', '#c98f86', .12, 40, .12), PAPER()]; z = 0
    for q in range(13): t = R.uniform(.016, .034); box((.25, .32, t - .002), (-.10 + .02 * math.sin(q * .9) + R.uniform(-.008, .008), .02 + R.uniform(-.008, .008), z), cols[(q * 5 + q // 4) % 6], (0, 0, R.uniform(-.13, .13)), .003); z += t
    box((.13, .13, .03), (.17, .08, 0), WALNUT(), bevel=.006); tube([(.17, .08, .02), (.17, .08, .30)], .006, IRON(), 6)
    for q in range(4): box((.13, .15, .010), (.17 + R.uniform(-.01, .01), .08, .05 + q * .035), cols[(q * 4) % 6], (R.uniform(-.08, .08), R.uniform(-.1, .1), R.uniform(-.5, .5)), 0)
    lathe([(.045, 0), (.045, .025), (.018, .04), (.016, .075), (.032, .10), (.030, .13), (.01, .145)], (.15, -.11, 0), RED(), n=14); box((.13, .09, .025), (.17, -.12, -.001), IRON(), bevel=.005)


def mannequin():
    """The tailor's dummy in the window, in the coat of the season."""
    wal = WALNUT(); coat = plain('coat', '#8a2f27', .34, 70, .8, rub=.15); top = 1.47
    lathe([(.19, 0), (.20, .012), (.19, .035), (.05, .05), (.03, .09), (.028, .60)], (0, .02, 0), wal, n=18)
    lathe([(.052, 0), (.058, .02), (.055, .085), (.062, .10), (.055, .115), (.02, .125)], (0, .02, top - .02), plain('linen', '#cdbf9d', .3, 60, .6), n=14)
    lathe([(.022, 0), (.030, .02), (.012, .045)], (0, .02, top + .10), wal, n=10); garment(0, coat, .46, .95, top, 0, True, CREAM())
    tube([(.075 * math.cos(a), .02 + .085 * math.sin(a) - .005, top - .015 + .012 * math.sin(3 * a)) for a in [2 * math.pi * k / 14 for k in range(15)]], .030, OCHRE_WOOL(), 8); tube([(.05, -.075, top - .02), (.075, -.105, top - .14), (.065, -.115, top - .32)], .028, OCHRE_WOOL(), 8)
    tube([(-.225, .0, top - .42), (-.12, -.098, top - .435), (.12, -.098, top - .435), (.225, 0, top - .42)], .014, IRON(), 6); box((.06, .02, .05), (0, -.105, top - .458), OCHRE(), bevel=.005)


def board_lesson():
    """Lesson one for new Reps: how to knock on a door."""
    wal = WALNUT(); W, H, z0 = 1.50, .98, .74; t = .07; green = plain('chalkboard', '#2f4a40', .30, 7, .1); ch = plain('chalk', '#d9d3c2', .35, 90, .5); chr_ = plain('chalkred', '#c9796a', .35, 90, .5); chy = plain('chalkyellow', '#d2b25c', .35, 90, .5)
    for s in (-1, 1):
        box((.065, .065, z0 + H + .02), (s * (W / 2 + .02), .03, 0), wal, bevel=.010, seg=2); box((.08, .56, .07), (s * (W / 2 + .02), .03, 0), wal, bevel=.012, seg=2)
    box((W, .05, .06), (0, .03, .24), wal); box((W - .06, .03, H - .06), (0, .01, z0 + .03), green, bevel=0)
    for q in (0, H - t): box((W, .06, t), (0, 0, z0 + q), wal, bevel=.012, seg=2)
    for s in (-1, 1): box((t, .058, H - 2 * t + .01), (s * (W / 2 - t / 2), 0, z0 + t), wal, bevel=.012, seg=2)
    box((W - .2, .10, .03), (0, -.06, z0 - .005), wal, bevel=.006); y = -.008
    def line(pts, m=ch, r=.012): tube([(x, y, z0 + z) for x, z in pts], r, m, 6)
    line([(-.55, .16), (-.55, .80), (-.17, .80), (-.17, .16)]); line([(-.61, .16), (-.11, .16)]); line([(-.48, .52), (-.48, .73), (-.24, .73), (-.24, .52), (-.48, .52)], r=.008); line([(-.48, .23), (-.48, .44), (-.24, .44), (-.24, .23), (-.48, .23)], r=.008); lathe([(.022, 0), (.022, .012)], (-.215, y, z0 + .48), chy, (math.pi / 2, 0, 0), 10)
    cx, cz, r = .36, .66, .135; line([(cx + r * math.cos(a), cz + r * math.sin(a)) for a in [2 * math.pi * k / 20 for k in range(21)]], r=.014)       # a visitor, smiling hard
    line([(cx + .08 * math.cos(a), cz - .01 + .085 * math.sin(a)) for a in [math.pi + math.pi * k / 8 for k in range(9)]], chr_, .013)
    for s in (-1, 1): lathe([(.016, 0), (.016, .010)], (cx + s * .05, y, z0 + cz + .045), ch, (math.pi / 2, 0, 0), 8)
    line([(cx, cz - r), (cx, .22)]); line([(cx, .22), (cx - .10, .11)]); line([(cx, .22), (cx + .10, .11)]); line([(cx, .42), (cx - .20, .50), (cx - .36, .56)]); line([(cx, .42), (cx + .17, .30)])
    for a in (.5, 1.1, 1.7): line([(-.06 + .045 * math.cos(a + .9), .58 + .045 * math.sin(a + .9)), (-.06 + .105 * math.cos(a + .9), .58 + .105 * math.sin(a + .9))], chy, .011)      # knock, knock
    for x, m in ((-.40, ch), (-.30, chr_), (-.21, chy)): lathe([(.014, 0), (.014, .07)], (x, -.07, z0 + .038), m, (0, math.pi / 2, 0), 8)
    box((.15, .06, .05), (.35, -.065, z0 + .025), OCHRE(), bevel=.008, seg=2); box((.15, .06, .02), (.35, -.065, z0 + .075), plain('felt', '#4a4642', .3, 70, .6), bevel=.006)


def big_pencil(cx, y, z, L, r, turn=0.0):
    """Lying along x, far too big: the shop's sign."""
    x = cx - L / 2; rot = (0, math.pi / 2, 0)
    lathe([(r * .98, 0), (r, .01), (r, .07)], (x, y, z), plain('rubber', '#c07a72', .2, 30, .2), rot, 6); lathe([(r * 1.05, 0), (r * 1.05, .06)], (x + .07, y, z), plain('ferrule', '#8f8a7e', .2, 40, .2, rub=.6), rot, 12)
    lathe([(r, 0), (r, L - .13 - .24)], (x + .13, y, z), paint('pencil', '#c08a26', '#a5794a'), rot, 6); lathe([(r * .99, 0), (r * .30, .17)], (x + L - .24, y, z), plain('cutwood', '#c9a274', .3, 40, .3), rot, 6); lathe([(r * .31, 0), (.006, .07)], (x + L - .07, y, z), IRON(), rot, 6)


def shelf_paper():
    """The stationer's shelf: notebooks, ink, jars of pencils, rolls, and a giant pencil for a sign."""
    W, D, H = 1.36, .42, 1.42; g = paint('shelfblue', '#4f6f80', '#7d5733'); frame_shelf(W, D, H, [.10, .53, .97], g); y = -.05; cols = [RED(), OCHRE(), BLUE(), SAGE(), CREAM()]
    big_pencil(0, -.02, H + .055 + .105, 1.42, .105)
    for s in (-1, 1): box((.07, .20, .06), (s * .40, -.02, H + .05), WALNUT(), bevel=.01)
    # top shelf: jars full of pencils, and ink
    for i in range(3):
        jx = -.47 + i * .235; lathe([(.066, 0), (.072, .01), (.072, .15), (.066, .155)], (jx, y, .97), cols[(i * 2 + 4) % 5], n=14)
        for q in range(7): a = q * .9; tube([(jx + .030 * math.cos(a), y + .030 * math.sin(a), 1.08), (jx + .066 * math.cos(a), y + .055 * math.sin(a), 1.235 + .03 * (q % 3))], .0125, cols[(q + i) % 5], 6)
    for i in range(3): ix = .24 + i * .13; box((.10, .10, .09), (ix, y, .97), plain('ink%d' % i, ('#27364a', '#5a211d', '#2c4435')[i], .15, 14, .05, rub=.4), bevel=.018, seg=2); lathe([(.028, 0), (.028, .02), (.036, .022), (.036, .05)], (ix, y, 1.06), CREAM(), n=10); box((.07, .003, .04), (ix, y - .051, .995), PAPER(), bevel=0)
    for i in range(3):                               # middle: piles of notebooks with a label
        for q in range(6): box((.33, .27, .046), (-.42 + i * .40 + R.uniform(-.008, .008), y, .53 + q * .048), cols[(q * 2 + i) % 5], (0, 0, R.uniform(-.05, .05)), .008, 2)
    for r_ in range(3):                              # bottom: rolls, then reams
        for c in range(4 - r_): lathe([(.052, 0), (.052, .28)], (-.50 + c * .108 + r_ * .054, y + .14, .152 + r_ * .093), [PAPER(), CREAM(), BLUE(), PAPER()][(c + r_) % 4], (math.pi / 2, 0, 0), 14); lathe([(.020, 0), (.020, .006)], (-.50 + c * .108 + r_ * .054, y - .138, .152 + r_ * .093), IRON(), (math.pi / 2, 0, 0), 10)
    for i in range(2):
        for q in range(4): box((.25, .30, .072), (.10 + i * .30, y, .10 + q * .075), KRAFT() if q % 2 == i else PAPER(), (0, 0, R.uniform(-.04, .04)), .006); box((.10, .004, .035), (.10 + i * .30, y - .156, .118 + q * .075), RED() if q % 2 == i else IRON(), bevel=0)


def clothesline():
    """Washing on a line, held by pegs of a size you can see."""
    W = 1.62; H = 1.52; wal = OAK(); wool = lambda n, c: plain(n, c, .3, 70, .8, rub=.1)
    for s in (-1, 1): box((.065, .065, H), (s * W / 2, 0, 0), wal, bevel=.010, seg=2); box((.08, .50, .06), (s * W / 2, 0, 0), wal, bevel=.012, seg=2); box((.05, .30, .05), (s * W / 2, 0, H - .06), wal, bevel=.008)
    sag = lambda x: H - .035 - .045 * (1 - (2 * x / W) ** 2); tube([(x, -.02, sag(x)) for x in [-W / 2 + W * k / 10 for k in range(11)]], .010, STRING(), 6)
    def cloth(x, w, h, mat, pts=None, slant=0):
        """A flat, slightly rippled outline hanging from the line."""
        pts = pts or [(-w / 2, 0), (w / 2, 0), (w / 2 + .01, -h), (-w / 2 - .01, -h)]; z = sag(x) + .012; prism([(px, pz) for px, pz in pts], .024, (x, -.034, z), mat, (.03, slant, 0), .006)
        for s in (-1, 1): peg(x + s * (w / 2 - .035), sag(x + s * (w / 2 - .035)))
    def peg(x, z): box((.030, .060, .125), (x, -.024, z - .070), OAK(), (0, R.uniform(-.1, .1), 0), .005); box((.036, .066, .012), (x, -.024, z - .012), IRON(), bevel=0)
    def shirt(x, w, h, mat):
        """Body and sleeves apart, each a plain board of cloth."""
        z = sag(x) + .012
        for s in (-1, 1): prism([(s * w * .30, 0), (s * w * .52, -.03), (s * w * .66, -.28), (s * w * .36, -.33)][::s], .022, (x, -.026, z), mat, (.03, 0, 0), .005)
        prism([(-w * .40, 0), (w * .40, 0), (w * .38, -h), (-w * .38, -h)], .026, (x, -.038, z), mat, (.03, 0, 0), .006); tube([(x + w * .13 * math.cos(a), -.040, z + .055 * math.sin(a)) for a in [math.pi + math.pi * k / 8 for k in range(9)]], .010, CREAM(), 6)
        for s in (-1, 1): peg(x + s * w * .33, sag(x + s * w * .33))
    shirt(-.52, .42, .62, wool('w1', '#b9ab8c')); z = sag(-.11) + .012; red = wool('w2', '#9a3a2f'); prism([(-.15, 0), (.15, 0), (.155, -.27), (-.155, -.27)], .026, (-.11, -.036, z), red, (.03, 0, 0), .006)
    for s in (-1, 1): prism([(s * .155, -.24), (s * .004, -.24), (s * .035, -.80), (s * .17, -.80)][::-s], .026, (-.11, -.0355, z), red, (.03, 0, 0), .006); peg(-.11 + s * .115, sag(-.11))
    shirt(.27, .37, .52, wool('w3', '#4f7f92'))
    for i, c in enumerate(('#c79a3c', '#c79a3c')): x = .575 + i * .13; z = sag(x) + .01; prism([(-.042, 0), (.042, 0), (.042, -.23), (.095, -.27), (.085, -.33), (-.01, -.33), (-.042, -.27)], .030, (x, -.036, z), wool('sock', c), (.03, 0, 0), .010, 2); peg(x, sag(x))
    lathe([(.20, 0), (.24, .02), (.29, .25), (.31, .26), (.31, .29), (.28, .29)], (.10, -.02, 0), plain('wicker', '#a0713f', .5, 60, 1.0), n=18)      # the basket
    for i, (dx, dy, c) in enumerate(((-.10, 0, '#cfc4ab'), (.10, .03, '#4f7f92'), (.0, -.09, '#9a3a2f'))): lathe([(.10, 0), (.14, .05), (.10, .11), (.02, .13)], (.10 + dx, -.02 + dy, .22), wool('b%d' % i, c), (R.uniform(-.2, .2), R.uniform(-.2, .2), 0), 10)


def can_giant():
    """The grocer's sign: a tin of tomatoes as high as your waist."""
    st = plain('tinplate', '#a39d8e', .18, 40, .15, rub=.5); red = plain('label', '#9c2c20', .16, 30, .12, rub=.3); cr = plain('band', '#d6c8a4', .12, 30, .12); r = .30; H = .92
    lathe([(r * .97, 0), (r * 1.03, .012), (r * 1.03, .030), (r * .985, .045), (r * .985, H - .045), (r * 1.03, H - .030), (r * 1.03, H - .012), (r * .96, H), (r * .94, H - .022), (r * .5, H - .018), (r * .48, H - .012), (.02, H - .012)], (0, 0, 0), st, n=28)
    lathe([(r * 1.0, 0), (r * 1.0, H - .17)], (0, 0, .085), red, n=28); lathe([(r * 1.008, 0), (r * 1.008, .20)], (0, 0, .13), cr, n=28)
    tom = plain('tomato', '#c2452f', .2, 12, .08, rub=.3); y = -r * 1.0
    lathe([(.152, 0), (.152, .012)], (0, y + .025, .585), cr, (math.pi / 2, 0, 0), 24)
    lathe([(.112, 0), (.118, .012), (.10, .034), (.05, .048), (.01, .050)], (0, y + .010, .575), tom, (math.pi / 2, 0, 0), 18); leaf = plain('leaf', '#4f6b3a', .3, 30, .3)
    for k in range(5): a = math.pi / 2 + (k - 2) * .62; prism([(-.014, 0), (.014, 0), (0, .075)], .014, (.0, y - .050, .665), leaf, (0, -(a - math.pi / 2), 0), .003)
    for w, z in ((.26, .275), (.18, .205)): box((w, .012, .030), (0, y - .008, z), red, bevel=.003)


OCHRE_WOOL = lambda: plain('scarf', '#a8812f', .34, 70, .9)


def booth_guard():
    """A sentry box with a sliding window, and the cap that makes a guard of anybody."""
    W, D, H = .98, .78, 1.98; f = -D / 2; cr = CREAM(); rd = RED(); wal = WALNUT(); nav = paint('navy', '#44606f'); blue = plain('capblue', '#2c4358', .3, 90, .5)
    box((W + .06, D + .06, .06), (0, 0, 0), wal, bevel=.01); box((W, .04, H), (0, D / 2 - .02, .06), cr, bevel=.008, grain='z')
    for s in (-1, 1): box((.04, D, H), (s * (W / 2 - .02), 0, .06), cr, bevel=.008, grain='z'); box((.09, .05, H), (s * (W / 2 - .045), f, .06), nav, bevel=.01, grain='z')
    box((W - .18, .035, .92), (0, f + .01, .06), nav, bevel=.006, grain='x'); box((W - .34, .02, .66), (0, f - .016, .19), cr, bevel=.012, seg=2, grain='x')
    lathe([(.24, 0), (.24, .018)], (0, f - .026, .52), rd, (math.pi / 2, 0, 0), 28); box((.33, .010, .085), (0, f - .049, .478), PAPER(), bevel=.002)      # no entry
    box((W + .10, .26, .045), (0, f - .05, .98), wal, bevel=.012, seg=2, grain='x')
    box((W - .16, .05, .16), (0, f, 1.86), nav, bevel=.01, grain='x'); box((.44, .012, .09), (0, f - .034, 1.895), PAPER(), bevel=.003)
    for i, x in enumerate((-.15, -.09, -.03, .03, .09, .15)): box((.034, .008, .012 if i % 2 else .040), (x, f - .042, 1.92), IRON(), bevel=0)
    box((W + .20, D + .20, .06), (0, -.02, H + .06), wal, bevel=.016, seg=2); box((W + .02, D + .02, .07), (0, -.02, H + .12), nav, bevel=.02, seg=2)
    box((W - .20, .02, .72), (0, D / 2 - .06, 1.04), plain('dusk', '#4b5a55', .3, 14, .2), bevel=0)
    # the cap, on the sill where a face would be
    z = 1.025; y = f - .02; gold = OCHRE(); body = lathe([(.128, 0), (.132, .07), (.150, .085), (.196, .150), (.192, .168), (.12, .185), (.02, .188)], (0, y, z), blue, (-.10, 0, 0), 24)
    lathe([(.136, 0), (.138, .045)], (0, y, z + .012), plain('band', '#1c2024', .2, 40, .3), (-.10, 0, 0), 24)
    prism([(.135 * math.cos(a), .10 + .115 * math.sin(a)) for a in [math.pi + math.pi * k / 10 for k in range(11)]], .016, (0, y - .02, z + .010), plain('peak', '#15181b', .1, 20, .1, rub=.4), (math.pi / 2 + .25, 0, 0), .004)
    lathe([(.034, 0), (.034, .010), (.018, .018)], (0, y - .150, z + .100), gold, (math.pi / 2 - .5, 0, 0), 12)


def press_stamp():
    """The medium office's pride: one stamp for everything."""
    W, D, T = 1.10, .62, .62; oak = OAK(); wal = WALNUT(); st = plain('steel', '#8f8a7e', .2, 40, .15, '#3a3630', rub=.6); rd = RED(); f = -D / 2
    box((W, D, .08), (0, 0, T - .08), wal, bevel=.014, seg=2, grain='x'); box((W - .10, D - .08, T - .16), (0, 0, .08), paint('presses', '#3f6a60', '#7d5733'), bevel=.012, seg=2, grain='x'); box((W - .04, D - .04, .08), (0, 0, 0), IRON(), bevel=.01)
    for s in (-1, 1): box((.36, .03, .26), (s * .23, f + .030, .18), CREAM(), bevel=.01, seg=2, grain='x'); knob(s * .23, f + .014, .31, .026, OCHRE())
    for s in (-1, 1): lathe([(.055, 0), (.055, .03), (.030, .045), (.030, 1.03), (.05, 1.045), (.05, 1.08)], (s * .44, .10, T), st, n=14)
    box((1.06, .18, .12), (0, .10, T + 1.04), IRON(), bevel=.02, seg=2)
    # the stamp itself: a turned handle on a block, its rubber red
    z = T + .30; box((.62, .40, .055), (0, -.02, z), plain('rubber', '#a5301f', .15, 30, .2), bevel=.006); box((.68, .46, .15), (0, -.02, z + .055), wal, bevel=.022, seg=2, grain='x')
    lathe([(.12, 0), (.125, .03), (.07, .08), (.055, .16), (.075, .24), (.125, .32), (.150, .41), (.135, .50), (.08, .56), (.02, .575)], (0, -.02, z + .205), oak, n=22)
    lathe([(.028, 0), (.028, .14)], (0, .04, T + 1.12), st, n=12); lathe([(.05, 0), (.085, .05), (.085, .11), (.05, .15), (.02, .155)], (0, .04, T + 1.24), rd, n=16)
    for i in range(6): box((.50, .36, .016), (R.uniform(-.012, .012), -.04 + R.uniform(-.01, .01), T + i * .017), PAPER(), (0, 0, R.uniform(-.05, .05)), .002)
    tube([(.47, .02, T + .86), (.60, -.10, T + .80), (.66, -.20, T + .62)], .022, st, 8); lathe([(.02, 0), (.048, .03), (.048, .07), (.02, .10)], (.66, -.20, T + .53), rd, n=14)
    # what it does: a form with its red mark, pinned on the front
    box((.40, .010, .30), (-.02, f - .004, .235), PAPER(), (0, .07, 0), .002); lathe([(.092, 0), (.092, .006)], (.0, f - .010, .375), rd, (math.pi / 2, 0, 0), 24); lathe([(.074, 0), (.074, .006)], (.0, f - .015, .375), PAPER(), (math.pi / 2, 0, 0), 24)
    prism([(-.045, .005), (-.030, .020), (-.010, -.005), (.040, .050), (.055, .035), (-.010, -.035)], .006, (.0, f - .024, .372), rd, bevel=.001)


def table_disguise():
    """The Fixer's wardrobe: moustaches on a board, two wooden heads to try them on."""
    W, D, T = 1.50, .48, .78; f = -D / 2; wal = WALNUT(); black = plain('hairblack', '#231d1a', .4, 90, .6); ginger = plain('hairginger', '#a5582a', .4, 90, .6); grey = plain('hairgrey', '#8d877c', .4, 90, .6)
    box((W, D, .05), (0, 0, T - .05), wal, bevel=.014, seg=2, grain='x'); box((W - .08, D - .06, T - .15), (0, 0, .10), wal, bevel=.01, seg=2, grain='x')
    for s in (-1, 1):
        for q in (-1, 1): box((.07, .07, .10), (s * (W / 2 - .09), q * (D / 2 - .07), 0), IRON(), bevel=.008)
        for q in range(2): box((.62, .03, .25), (s * .33, f + .020, .13 + q * .275), paint('drawer', '#7a2f2a', '#6b4a2e'), bevel=.01, seg=2, grain='x'); knob(s * .33, f + .004, .255 + q * .275, .024, OCHRE())
    y = D / 2 - .06; box((W - .04, .05, 1.10), (0, y, T), wal, bevel=.014, seg=2, grain='x'); box((W - .16, .02, .98), (0, y - .026, T + .06), plain('feltboard', '#d3c6a4', .25, 60, .4), bevel=.004)
    half = [(0, .030), (.05, .075), (.12, .072), (.19, .030), (.25, .028), (.30, .075), (.325, .070), (.310, .010), (.25, -.040), (.16, -.052), (.06, -.040), (0, -.012)]
    def tache(x, z, k, m, a=0.0): prism([(px * k, pz * k) for px, pz in half] + [(-px * k, pz * k) for px, pz in half[-2:0:-1]], .045, (x, y - .080, z), m, (0, a, 0), .010, 2)
    tache(0, T + .83, 1.35, black); tache(-.36, T + .56, .82, ginger, .06); tache(.36, T + .56, .82, grey, -.05)
    for s, hat in ((-1, 0), (1, 1)):   # the heads
        x = s * .46; lathe([(.085, 0), (.085, .02), (.035, .04), (.035, .10), (.07, .13), (.105, .20), (.115, .28), (.095, .36), (.04, .405), (.01, .41)], (x, -.06, T), OAK(), n=18)
        if hat: tub = plain('felt', '#4a4038', .3, 90, .5); lathe([(.21, 0), (.215, .012), (.12, .026), (.118, .10), (.105, .135), (.03, .140)], (x, -.06, T + .315), tub, (-.08, 0, 0), 24); lathe([(.124, 0), (.122, .035)], (x, -.06, T + .345), RED(), (-.08, 0, 0), 24); prism([(px * .36, pz * .42) for px, pz in half] + [(-px * .36, pz * .42) for px, pz in half[-2:0:-1]], .03, (x, -.195, T + .215), black, bevel=.004)
        else:
            for k in (-1, 1): tube([(x + k * .050 + .036 * math.cos(a), -.175, T + .275 + .036 * math.sin(a)) for a in [2 * math.pi * j / 12 for j in range(13)]], .008, IRON(), 6)
            lathe([(.02, 0), (.034, .03), (.028, .06), (.01, .07)], (x, -.150, T + .235), plain('nose', '#d79a78', .15, 20, .1), (math.pi / 2, 0, 0), 12); prism([(px * .36, pz * .42) for px, pz in half] + [(-px * .36, pz * .42) for px, pz in half[-2:0:-1]], .03, (x, -.195, T + .190), black, bevel=.004)
            lathe([(.120, 0), (.128, .05), (.10, .10), (.04, .125), (.01, .127)], (x, -.045, T + .315), ginger, n=16)


if __name__ == '__main__':
    name, out = sys.argv[1:3]; reset(sum(map(ord, name))); globals()[name](); o = join(); tris = sum(len(p.vertices) - 2 for p in o.data.polygons); bake(o, name, int(sys.argv[3]))
    bpy.ops.object.select_all(action='DESELECT'); o.select_set(True); bpy.ops.export_scene.gltf(filepath=f'{out}/{name}.glb', use_selection=True, export_image_format='WEBP', export_image_quality=92); print('BUILT', name, tris, 'tris', [round(x, 2) for x in o.dimensions])
