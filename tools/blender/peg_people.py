"""The people of the planner: painted dolly pegs, photographed one by one into a sheet of pictures.
python3 peg_people.py <outdir> [height_px] [which]   ->  pegs.webp: a column a person and one for somebody missing;
rows: level 1, level 2 (the hat), the old tenants (white hair)"""
import sys; sys.argv = [sys.argv[0]] + sys.argv[1:]
from craft_pieces import *
from PIL import Image

H = 1.60                       # a peg's height; everything else follows it
SKIN = ('#e0b184', '#94582f', '#c68d5e', '#6a3a20')
# shirt, stripe or None, trousers, skin, hair, what is painted on
FOLK = [('#8b3a30', None, '#33302f', 0, '#4a2f20', 'buttons'), ('#4d7490', '#e2d8be', '#5b4632', 1, '#1f1a18', ''), ('#6f8a4c', None, '#4a382a', 2, '#8f8a80', 'apron'),
        ('#c08a35', None, '#3c4a55', 3, '#241c19', 'buttons'), ('#dccfb0', '#93291f', '#2f3d4a', 0, '#a5582a', ''), ('#5f7f78', None, '#6b4a34', 1, '#2a201c', 'apron'),
        ('#a65c4a', '#e2d8be', '#3a3532', 2, '#d9cfb8', ''), ('#4a5468', None, '#26262b', 3, '#1d1917', 'buttons')]


def peg_paint(i, old=False):
    """One stick of beech, painted by zones; a brush does not end in a straight line."""
    shirt, stripe, legs, skin, hair, extra = FOLK[i]; hair = '#ece6da' if old else hair; m = K._make('peg%d' % i); n = N(m)
    p = n.new('ShaderNodeTexCoord').outputs['Object']; s = n.new('ShaderNodeSeparateXYZ'); n.put(s.inputs[0], p); x, y, z = s.outputs
    wob = n.math('MULTIPLY_ADD', n.noise((14, 14, 3), 1.0, 3), .030, -.015); zz = n.math('ADD', z, wob); xx = n.math('ADD', x, n.math('MULTIPLY_ADD', n.noise((3, 14, 14), 1.0, 3), .020, -.010))
    above = lambda v, h: n.math('GREATER_THAN', v, h); AND = lambda a, b: n.math('MULTIPLY', a, b); NOT = lambda a: n.math('SUBTRACT', 1.0, a)
    between = lambda v, a, b: AND(above(v, a), NOT(above(v, b)))
    g, pore = K._grain(n); beech = n.mix(g, rgb(SKIN[skin]), n.mix(.30 if skin in (0, 2) else .10, rgb(SKIN[skin]), (1, .72, .42, 1)))
    ax = n.math('ABSOLUTE', xx); front = NOT(above(y, .02)); col = beech
    col = n.mix(between(zz, 0, .74), col, rgb(legs)); col = n.mix(between(zz, 0, .10), col, rgb('#231d1a'))
    top = rgb(shirt)
    if stripe: top = n.mix(above(n.math('FRACT', n.math('MULTIPLY', zz, 8.2)), .52), top, rgb(stripe))
    col = n.mix(between(zz, .72, 1.19), col, top); col = n.mix(between(zz, .705, .745), col, rgb('#231d1a'))
    arm = AND(between(zz, .80, 1.13), above(ax, .158)); col = n.mix(arm, col, n.mix(.42, rgb(shirt), (.02, .015, .01, 1))); col = n.mix(AND(between(zz, .74, .82), above(ax, .158)), col, beech)
    if extra == 'apron':
        k = AND(front, AND(NOT(above(ax, .105)), between(zz, .52, .98))); col = n.mix(k, col, rgb('#e6dcc4'))
    # the hair is a painted cap: low at the back, a fringe in front
    hz = n.math('ADD', n.math('MULTIPLY', y, -.62), 1.455 if i % 2 else 1.475); col = n.mix(AND(above(zz, hz), above(z, 1.28)), col, rgb(hair))
    br = n.noise((60, 60, 6), 1.0, 4); hs = n.new('ShaderNodeHueSaturation'); n.put(hs.inputs['Color'], col); n.put(hs.inputs['Value'], n.math('MULTIPLY_ADD', br, .34, .83)); col = hs.outputs[0]
    return finish(m, n, col, br, .25, .004)


def peg(i, look):
    hat = look == 1; old = look == 2; m = peg_paint(i, old); r = .185
    prof = [(.150, 0), (.165, .02), (.172, .30), (.180, .70), (r, .95), (.180, 1.08), (.150, 1.16), (.088, 1.205), (.080, 1.245), (.120, 1.285), (.166, 1.35), (.178, 1.42), (.166, 1.50), (.120, 1.565), (.05, 1.597), (.01, H)]
    body = lathe(prof, (0, 0, 0), m, n=32)
    cut = bpy.data.meshes.new('cut'); bm = bmesh.new()       # the slot that makes it a clothes peg
    pts = [(-.052, -.1), (.052, -.1), (.040, .50), (.028, .58), (0, .61), (-.028, .58), (-.040, .50)]; a = [bm.verts.new((x, -.5, z)) for x, z in pts]; b = [bm.verts.new((x, .5, z)) for x, z in pts]
    bm.faces.new(a); bm.faces.new(b[::-1])
    for k in range(len(a)): bm.faces.new((a[k], b[k], b[(k + 1) % len(a)], a[(k + 1) % len(a)]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces); bm.to_mesh(cut); c = bpy.data.objects.new('cut', cut); bpy.context.collection.objects.link(c); c.hide_render = True
    q = body.modifiers.new('slot', 'BOOLEAN'); q.object = c; q.operation = 'DIFFERENCE'
    dark = plain('ink', '#1d1816', .05, 40, .05); face = lambda x, z, rr, mat, d=.012: lathe([(rr, 0), (rr * .9, d), (rr * .5, d * 1.5)], (x, -math.sqrt(max(0, .176 ** 2 - x * x)) + .006, z), mat, (math.pi / 2, 0, math.asin(max(-1, min(1, x / .18)))), 12)
    for s in (-1, 1): face(s * .066, 1.425, .0215, dark); face(s * .108, 1.365, .027, plain('blush', '#c9584a', .1, 30, .1), .005)
    tube([(-.036, -.166, 1.352), (0, -.170, 1.338), (.036, -.166, 1.352)], .0085, plain('lip', '#8a2a24', .05, 40, .05), 6)
    if FOLK[i][5] == 'buttons':
        for k in range(3): lathe([(.020, 0), (.018, .010), (.010, .014)], (0, -.181, .84 + k * .105), CREAM(), (math.pi / 2, 0, 0), 12)
    if old:                     # the ones who were here first: white wool, every second one in a bun, and glasses
        wool = plain('wool', '#ece6da', .25, 60, .6)
        if i % 2 == 0: lathe([(.02, 0), (.070, .02), (.088, .065), (.070, .115), (.01, .135)], (0, .02, 1.575), wool, n=20)
        for s in (-1, 1):
            lathe([(.02, 0), (.052, .02), (.062, .055), (.048, .09), (.01, .105)], (s * .168, .0, 1.405), wool, n=16); tube([(s * .066 + .040 * math.cos(q), -.180 + abs(s * .066 + .040 * math.cos(q)) * .22, 1.425 + .040 * math.sin(q)) for q in [2 * math.pi * k / 16 for k in range(17)]], .0060, dark, 6)
        tube([(-.026, -.184, 1.428), (.026, -.184, 1.428)], .0060, dark, 6)
    if hat:                     # a bowler: a coat button and a wooden bead, with a ribbon
        felt = plain('felt', '#2b2523', .3, 90, .5); lathe([(.262, 0), (.275, .010), (.268, .024), (.155, .034), (.160, .14), (.140, .205), (.09, .240), (.01, .25)], (0, .005, 1.495), felt, (-.05, 0, 0), 32); lathe([(.163, 0), (.165, .045)], (0, .005, 1.528), RED(), (-.05, 0, 0), 32)


def missing(shot):
    """A dashed outline round a paper shadow: somebody belongs here."""
    import numpy as np, cv2
    a = np.array(shot)[:, :, 3]; h, w = a.shape; k = 4; m = cv2.resize(a, (w * k, h * k), interpolation=cv2.INTER_CUBIC)
    m = cv2.dilate((cv2.GaussianBlur(m, (0, 0), h * k / 220) > 128).astype(np.uint8), np.ones((3, 3), np.uint8), iterations=2); u = h * k / 480      # u: one pixel of a 480 px picture
    c = max(cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)[0], key=len)[:, 0, :].astype(float)
    ink = np.zeros_like(m); d = np.r_[0, np.cumsum(np.hypot(*np.diff(np.r_[c, c[:1]], axis=0).T))]; total = d[-1]; n = max(8, round(total / (56 * u))); on = (d[:-1] / total * n) % 1 < .62
    for (x, y), o in zip(c.astype(int), on):
        if o: cv2.circle(ink, (x, y), max(1, round(7.5 * u)), 255, -1)
    out = np.zeros((h * k, w * k, 4), np.float32); out[..., :3] = (244, 236, 214); out[..., 3] = m * 175.0; q = ink > 0; out[q] = (52, 42, 36, 235)
    return Image.fromarray(cv2.resize(out, (w, h), interpolation=cv2.INTER_AREA).clip(0, 255).astype('uint8'), 'RGBA')


def shoot(path, px, i, hat):
    reset(40 + i); peg(i, hat); sc = bpy.context.scene; sc.render.engine = 'CYCLES'; sc.cycles.device = 'CPU'; sc.cycles.samples = 48; sc.view_settings.view_transform = 'Standard'
    for m in list(K._mats.values()): t = m.node_tree; t.links.new(t.nodes['PR'].outputs[0], t.nodes['OUT'].inputs[0])
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; b = w.node_tree.nodes['Background']; b.inputs[0].default_value = (1, .94, .86, 1); b.inputs[1].default_value = .62
    l = bpy.data.lights.new('s', 'SUN'); l.energy = 2.6; l.color = (1, .93, .80); l.angle = .12; o = bpy.data.objects.new('s', l); sc.collection.objects.link(o); o.rotation_euler = (math.radians(46), 0, math.radians(-34))
    c = bpy.data.cameras.new('c'); c.type = 'ORTHO'; c.ortho_scale = 1.90; o = bpy.data.objects.new('c', c); sc.collection.objects.link(o); e = math.radians(9); mid = Vector((0, 0, .885)); o.location = mid + Vector((0, -6 * math.cos(e), 6 * math.sin(e))); o.rotation_euler = (math.pi / 2 - e, 0, 0); sc.camera = o
    sc.render.resolution_y = px; sc.render.resolution_x = px * 2 // 5; sc.render.film_transparent = True; sc.render.filepath = path; bpy.ops.render.render(write_still=True)


if __name__ == '__main__':
    out = sys.argv[1]; px = int(sys.argv[2]) if len(sys.argv) > 2 else 240; which = [int(c) for c in sys.argv[3]] if len(sys.argv) > 3 else range(len(FOLK)); w = px * 2 // 5; os.makedirs(out, exist_ok=True)
    sheet = Image.new('RGBA', (w * (len(which) + 1), px * 3))
    for c, i in enumerate(which):
        for hat in (0, 1, 2): f = f'{out}/_p.png'; shoot(f, px, i, hat); p = Image.open(f).convert('RGBA'); sheet.paste(p, (c * w, hat * px)); c or sheet.paste(missing(p), (len(which) * w, hat * px))
    sheet.save(f'{out}/pegs.webp', quality=92, exact=True); os.remove(f'{out}/_p.png'); print('PEGS', sheet.size)
