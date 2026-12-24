"""What hangs under the windows of the second district: python3 window_things.py <outdir> [pixels]
Four files with the same picture. Written in metres of the city; the origin is the middle of the window's lower edge,
on the wall, and the front is -Y (+Z in Godot). They hang by the hundred, so every part has as few sides as it can."""
from shrine_house import *

SUN = lambda: col('sun', '#ffc93a'); IRON = lambda: plain('iron', '#2f3440', .1, 30, .1)


def street(o):
    """An open sheet shows its face to the street."""
    if sum(p.normal.y * p.area for p in o.data.polygons) > 0: o.data.flip_normals()


def flower(x, y, z, r, m, up=.45):
    """A paper case for a small cake, open to the street."""
    bm = bmesh.new(); n = 8; back = bm.verts.new((0, 0, 0))
    P = [bm.verts.new((q * r * math.sin(PI * i / n), -.55 * r, q * r * math.cos(PI * i / n))) for i in range(2 * n) for q in (1.0 if i % 2 == 0 else .76,)]
    for i in range(2 * n): bm.faces.new((back, P[i - 1], P[i]))
    street(K.part(bm, m(), (x, y, z), (-up, 0, 0), None, 0, 1))
    lathe([(.001, 0), (r * .30, 0), (r * .26, .06), (.001, .08)], (x, y - .22 * r * math.cos(up), z + .22 * r * math.sin(up)), YELLOW() if m is not SUN else ORANGE(), (PI / 2 - up, 0, 0), n=6)


def flower_box(q=1, colours=None):
    """Half an egg carton, and paper cake cases for flowers."""
    egg = lambda: col('carton', '#2f9a86'); leaf = lambda: col('leaf', '#3f8f3a')
    box((1.80, .62, .07), (0, -.31, -.15), egg(), bevel=0); box((1.66, .50, .16), (0, -.29, -.31), egg(), bevel=0)
    for i in range(4): lathe([(.001, -.62), (.12, -.62), (.215, -.30)], ((i - 1.5) * .43, -.30, 0), egg(), n=6)
    for x, y, z, r, m in zip((-.62, -.18, .24, .66), (-.38, -.54, -.36, -.46), (.18, .06, .27, .12), (.36, .31, .36, .33), colours or (RED, SUN, RED, PINK)): flower(q * x, y, z, r, m)
    for x, a in ((-.86, -.7), (-.40, .2), (.02, -.3), (.44, .3), (.86, .7)):
        bm = bmesh.new(); v = [bm.verts.new(p) for p in ((0, 0, 0), (.13, -.03, .20), (0, -.10, .42), (-.13, -.03, .20))]; bm.faces.new(v)
        street(K.part(bm, leaf(), (x, -.30, -.10), (0, a, 0), None, 0, 1))


def flower_box_2():
    """The neighbour's: the other way round and in other colours, so that a front doesn't look printed."""
    flower_box(-1, (SUN, RED, WHITE, RED))


def air():
    """A white matchbox with a sink strainer for a fan and a comb for slats, on two clothes pegs."""
    n0 = len(K.PARTS); f = -.92; tin = lambda: col('tin', '#e4e2da')
    box((1.56, .86, .92), (0, -.49, -1.02), tin(), bevel=0); box((1.64, .94, .07), (0, -.49, -.13), col('lid', '#b4bcc2'), bevel=0)
    x, z = .36, -.58; lathe([(.001, .015), (.31, .015)], (x, f, z), IRON(), (PI / 2, 0, 0), n=10); lathe([(.31, 0), (.31, .07), (.39, .07), (.39, 0)], (x, f, z), STEEL(), (PI / 2, 0, 0), n=10)
    for a in (0, PI / 3, 2 * PI / 3): box((.62, .02, .05), (x, f - .035, z - .025), STEEL(), rot=(0, a, 0), bevel=0) if a == 0 else prism([(math.cos(a) * u - math.sin(a) * v, math.sin(a) * u + math.cos(a) * v) for u, v in ((-.31, -.025), (.31, -.025), (.31, .025), (-.31, .025))], .02, (x, f - .045, z), STEEL(), bevel=0)
    box((.56, .02, .62), (-.41, f - .01, -.89), IRON(), bevel=0)
    for i in range(4): box((.62, .07, .055), (-.41, f - .035, -.85 + .15 * i), STEEL(), rot=(.5, 0, 0), bevel=0)
    for s in (-1, 1): prism([(0, 0), (0, -.55), (.12, -.55), (.80, -.06), (.80, 0)], .12, (s * .55 + .06, 0, -1.02), OAK(), rot=(0, 0, -PI / 2), bevel=0)
    for q in (-1, 1): box((.02, .62, .50), (q * .785, -.47, -.82), CARD(), bevel=0)      # a matchbox has its striking strips
    for o in K.PARTS[n0:]: o.data.transform(Matrix.Scale(.85, 4))


def camera():
    """A film tin with a doll's eye in it, under a lolly stick, on a domino."""
    n1 = len(K.PARTS); box((.46, .10, .80), (0, -.05, -.98), WHITE(), bevel=0); box((.40, .02, .03), (0, -.105, -.595), DARK(), bevel=0)
    for x, z in ((-.10, -.44), (.10, -.30), (-.10, -.72), (.10, -.86)): lathe([(.001, .01), (.045, .01)], (x, -.10, z), DARK(), (PI / 2, 0, 0), n=6)
    tube([(0, -.10, -.80), (0, -.42, -.80), (0, -.56, -.62)], .055, STEEL(), 5)
    M = Matrix.Translation((0, -.62, -.40)) @ Matrix.Rotation(PI / 2 + .12, 4, 'X'); n0 = len(K.PARTS)      # local z looks out and down
    lathe([(.001, -.46), (.33, -.46), (.33, -.32), (.29, -.32), (.29, .40), (.001, .40)], (0, 0, 0), IRON(), n=10)
    lathe([(.335, -.45), (.345, -.33)], (0, 0, 0), STEEL(), n=10); lathe([(.298, -.24), (.298, .06)], (0, 0, 0), col('label', '#93a6bb'), n=10)
    prism([(-.24, -.20), (.24, -.20), (.38, -.10), (.40, 0), (.38, .10), (.24, .20), (-.24, .20), (-.38, .10), (-.40, 0), (-.38, -.10)], .04, (0, .32, .28), PLY(), bevel=0)      # half a lolly stick
    # the eye stands out of the tin, so that it is seen from above too
    lathe([(.27, .36), (.265, .46), (.19, .58), (.001, .64)], (0, 0, 0), WHITE(), n=10)
    E = Matrix.Translation((0, 0, .36)) @ Matrix.Rotation(-.42, 4, 'X'); n2 = len(K.PARTS)
    lathe([(.15, .20), (.135, .285), (.001, .30)], (0, 0, 0), DARK(), n=8); lathe([(.05, .28), (.045, .315), (.001, .32)], (-.05, .06, 0), WHITE(), n=5)
    for o in K.PARTS[n2:]: o.data.transform(E)
    for o in K.PARTS[n0:]: o.data.transform(M)
    dot = ball(0, -.30, .07, .095, RED(), 6, 4)
    for o in K.PARTS[n1:]: o.data.transform(Matrix.Scale(1.15, 4))
    dot.data.transform(Matrix.Scale(.25, 4)); own('dot', 'camera', '#c22a20', [dot])      # the game lights it at night


def things():
    for i, (f, up) in enumerate(((flower_box, .08), (flower_box_2, .08), (air, .05), (camera, .0))):
        node(f.__name__, (i * .8, 0, 1)); n = len(K.PARTS); f()
        for o in K.PARTS[n:]: o.data.transform(Matrix.Scale(.25, 4) @ Matrix.Translation((0, 0, up)))


if __name__ == '__main__':
    build('window_things', things, sys.argv[1], int(sys.argv[2]) if len(sys.argv) > 2 else 256, 1, True)
