"""Eight more chalk drawings for the street of a free block, the painted door and the footprints: python3 chalk_drawings.py <outdir>
chalk_2.png has the cells of the game's own sheet (tools/chalk/chalk.js): square, four across, two down. Children draw with
one stroke and don't rub out, so every line wobbles and overshoots a little."""
import sys, math, random
import numpy as np
from PIL import Image

SIZE = 1536; PI = math.pi; R = random.Random(4); N = np.random.default_rng(4)
W, Y, P, B, G, O = '#fbf8ee', '#ffd84a', '#ff74a6', '#58aef5', '#74cf6c', '#ff9648'      # a step stronger than looks right: the sun bleaches them
CELL = 384; NAMES = ('inspector', 'pigeon', 'fish', 'boat', 'snail', 'cone', 'heart', 'glove')
CELLS = {n: (i % 4 * CELL, i // 4 * CELL, CELL, CELL) for i, n in enumerate(NAMES)}; CELLS['door'] = (0, 896, 256, 512); CELLS['feet'] = (512, 896, 128, 128)
img = np.zeros((SIZE, SIZE, 4), np.float32); img[..., :3] = np.array([.93, .90, .85]); cell = (0, 0, 1, 1)


def noise(n):
    a = np.asarray(Image.fromarray(N.random((n, n)).astype(np.float32)).resize((SIZE, SIZE), Image.BICUBIC)); return a
GRAIN = .5 * noise(700) + .3 * noise(1300) + .2 * noise(120)


def colour(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)], np.float32)


def stroke(P0, c, w=5.0, press=.75, wobble=1.0, shut=False):
    """A line of chalk through points given in 0..1 of the cell, y down."""
    x0, y0, cw, ch = cell; w *= cw / 256; wobble *= cw / 256; pts = [(x0 + x * cw, y0 + y * ch) for x, y in P0]
    if shut: pts.append((pts[0][0] + 2, pts[0][1] - 2))
    L = []
    for a, b in zip(pts, pts[1:]):
        n = max(2, int(math.dist(a, b) / 7)); L += [(a[0] + (b[0] - a[0]) * i / n, a[1] + (b[1] - a[1]) * i / n) for i in range(n)]
    L.append(pts[-1]); ph = [R.uniform(0, 6) for _ in range(4)]
    L = [(x + wobble * (1.3 * math.sin(i * .31 + ph[0]) + .7 * math.sin(i * .83 + ph[1])), y + wobble * (1.3 * math.sin(i * .27 + ph[2]) + .7 * math.sin(i * .71 + ph[3]))) for i, (x, y) in enumerate(L)]
    m = np.zeros((SIZE, SIZE), np.float32)
    for (ax, ay), (bx, by) in zip(L, L[1:]):
        r = w / 2 * R.uniform(.88, 1.12); X0, X1, Y0, Y1 = (int(max(0, min(ax, bx) - r - 3)), int(min(SIZE, max(ax, bx) + r + 4)), int(max(0, min(ay, by) - r - 3)), int(min(SIZE, max(ay, by) + r + 4)))
        X0, X1, Y0, Y1 = max(X0, x0), min(X1, x0 + cw), max(Y0, y0), min(Y1, y0 + ch)
        if X1 <= X0 or Y1 <= Y0: continue
        yy, xx = np.mgrid[Y0:Y1, X0:X1]; dx, dy = bx - ax, by - ay; t = np.clip(((xx - ax) * dx + (yy - ay) * dy) / (dx * dx + dy * dy + 1e-6), 0, 1); d = np.hypot(xx - ax - t * dx, yy - ay - t * dy); m[Y0:Y1, X0:X1] = np.maximum(m[Y0:Y1, X0:X1], np.clip(r + .7 - d, 0, 1))
    a = m * np.clip((press + .02 - GRAIN) * 7 + .5, 0, 1)
    img[..., :3] = img[..., :3] * (1 - a[..., None]) + colour(c) * a[..., None]; img[..., 3] = np.maximum(img[..., 3], a)


def arc(cx, cy, r, a=0, b=2 * PI, ry=None, n=26): return [(cx + r * math.cos(a + (b - a) * i / n), cy + (ry or r) * math.sin(a + (b - a) * i / n)) for i in range(n + 1)]
def inside(p, Q):
    x, y = p; r = False
    for (ax, ay), (bx, by) in zip(Q, Q[1:] + Q[:1]):
        if (ay > y) != (by > y) and x < (bx - ax) * (y - ay) / (by - ay) + ax: r = not r
    return r
def scribble(Q, c, gap=.035, a=.8, w=6.5, press=.52):
    """Fills an outline the way a child does: to and fro, not up to the edge."""
    ca, sa = math.cos(a), math.sin(a); open_ = []      # zigzags still going on: their points, the last line's middle
    for i in range(-60, 61):
        o = i * gap; row = []; last = False
        for t in range(-60, 61):
            q = (.5 + t / 60 * ca - o * sa, .5 + t / 60 * sa + o * ca); now = inside(q, Q)
            if now and not last: row.append([q, q])
            if now: row[-1][1] = q
            last = now
        still = []
        for e in row:
            near = [z for z in open_ if min(math.dist(z[-1], p) for p in e) < gap * 2.6]
            if near: z = near[0]; open_.remove(z); z += e if math.dist(z[-1], e[0]) < math.dist(z[-1], e[1]) else e[::-1]; still.append(z)
            else: still.append(list(e))
        for z in open_: stroke(z, c, w, press)
        open_ = still
    for z in open_: stroke(z, c, w, press)


def draw(name):
    global cell; cell = CELLS[name]; globals()['d_' + name]()


def d_inspector():
    """The best joke of the street: the glove carries off a man with a briefcase."""
    S = [(.30, .035), (.29, .13), (.25, .20), (.26, .27), (.34, .35), (.44, .415), (.485, .405), (.475, .37), (.40, .30), (.43, .25), (.515, .255), (.57, .30), (.515, .37), (.515, .405), (.56, .415), (.66, .35), (.71, .31), (.78, .315), (.83, .28), (.82, .22), (.77, .16), (.75, .035)]
    scribble(S, W, .045, 1.0, 9, .45); stroke(S, W, 8, .9); stroke([(.22, .025), (.82, .02)], P, 12, .88); stroke([(.66, .34), (.63, .27)], W, 6, .85); stroke([(.75, .31), (.73, .25)], W, 6, .85)
    for x in (.43, .52, .61): stroke([(x, .08), (x + .005, .15)], B, 6, .8)
    stroke([(.50, .42), (.50, .47), (.49, .51)], Y, 5, .9)      # by the hat
    stroke(arc(.50, .575, .070, ry=.060), O, 7, .92); stroke([(.38, .528), (.62, .520)], B, 8, .95); stroke([(.43, .522), (.435, .47), (.565, .465), (.57, .515)], B, 7, .9)
    for x in (.472, .53): stroke(arc(x, .562, .007, n=5), W, 5, 1)
    stroke(arc(.50, .605, .017, n=8), W, 4, .95)
    coat = [(.44, .65), (.56, .645), (.62, .82), (.39, .83)]; scribble(coat, B, .04, .4, 8, .62); stroke(coat, B, 7, .9, shut=True); stroke([(.50, .655), (.485, .70), (.505, .75), (.52, .70), (.50, .655)], P, 5, .95)
    stroke([(.44, .665), (.32, .72), (.25, .65)], B, 7, .9); stroke([(.56, .66), (.68, .71), (.74, .735)], B, 7, .9); case = [(.68, .745), (.85, .74), (.86, .84), (.69, .845)]; scribble(case, O, .035, .2, 8, .75); stroke(case, O, 7, .95, shut=True)
    stroke([(.44, .83), (.36, .89), (.43, .95), (.33, .965)], W, 7, .9); stroke([(.57, .82), (.66, .875), (.60, .945), (.70, .945)], W, 7, .9)
def d_fish():
    b = arc(.45, .5, .32, ry=.21); scribble(b, B, .05, .7, 10, .6); stroke(b, B, 10, .92); t = [(.76, .50), (.95, .30), (.91, .50), (.96, .72)]; scribble(t, B, .05, .3, 9, .6); stroke(t, B, 9, .92, shut=True)
    stroke(arc(.27, .45, .035, n=8), W, 8, 1); stroke([(.13, .55), (.20, .58), (.26, .56)], W, 7, .95)
    for x in (.42, .53, .64): stroke(arc(x - .06, .5, .09, -1.1, 1.1, ry=.12, n=10), Y, 7, .9)
    for x, y, r in ((.10, .32, .03), (.16, .20, .04), (.08, .10, .025)): stroke(arc(x, y, r, n=9), W, 5, .85)
def d_pigeon():
    b = [(.18, .34), (.20, .54), (.32, .72), (.52, .76), (.70, .66), (.95, .62), (.80, .52), (.60, .50), (.42, .44), (.38, .30), (.30, .20), (.20, .22)]; scribble(b, B, .05, .5, 9, .5); stroke(b, W, 9, .9, shut=True); stroke([(.18, .30), (.05, .33), (.17, .38)], O, 9, .95); stroke(arc(.27, .29, .012, n=5), Y, 8, 1); stroke([(.42, .52), (.58, .64), (.74, .58)], W, 7, .85)
    stroke([(.18, .17), (.15, .02), (.23, .10), (.28, .0), (.32, .10), (.40, .03), (.38, .17)], Y, 8, .95, shut=True)      # a crown
    for x in (.42, .53): stroke([(x, .76), (x, .90), (x - .08, .94)], O, 7, .9); stroke([(x, .90), (x + .07, .94)], O, 7, .9)
def d_boat():
    h = [(.10, .62), (.90, .60), (.76, .82), (.26, .83)]; scribble(h, O, .045, .15, 9, .62); stroke(h, O, 10, .95, shut=True); stroke([(.50, .61), (.49, .08)], W, 9, .92)
    s = [(.54, .10), (.55, .53), (.86, .53)]; scribble(s, P, .045, 1.1, 9, .6); stroke(s, P, 9, .92, shut=True); s = [(.44, .16), (.45, .53), (.18, .53)]; scribble(s, Y, .045, .4, 9, .6); stroke(s, Y, 9, .92, shut=True)
    stroke([(.04 + .046 * i, .90 + .028 * math.sin(i * 1.5)) for i in range(21)], B, 11, .9)
def d_cone():
    k = [(.32, .50), (.68, .49), (.50, .97)]; stroke(k, O, 10, .95, shut=True)
    for i in range(3): stroke([(.40 + .10 * i, .50), (.55 + .035 * i, .82 - .13 * i)], O, 6, .85); stroke([(.60 - .10 * i, .50), (.45 - .035 * i, .82 - .13 * i)], O, 6, .85)
    for x, y, r, m in ((.37, .37, .135, P), (.63, .37, .135, G), (.50, .19, .14, Y)): c = arc(x, y, r, n=16); scribble(c, m, .045, x * 3, 10, .68); stroke(c, m, 9, .95)
def d_heart():
    h = [(.5, .92), (.12, .52), (.08, .28), (.22, .12), (.40, .16), (.5, .32), (.60, .15), (.80, .12), (.92, .30), (.86, .54)]; scribble(h, P, .055, .8, 10, .7); stroke(h, P, 10, .95, shut=True)
def d_glove():
    """You. The thumb goes far out to the side and the finger stands at the edge of the fist, or it is another gesture."""
    g = [(.40, .93), (.39, .74), (.30, .66), (.17, .60), (.05, .50), (.09, .41), (.21, .44), (.35, .50), (.36, .30), (.37, .10), (.45, .04), (.53, .10), (.53, .42), (.60, .37), (.67, .42), (.74, .39), (.80, .45), (.87, .44), (.91, .54), (.88, .70), (.79, .78), (.78, .93)]
    scribble(g, W, .045, 1.0, 9, .5); stroke(g, W, 11, .95, shut=True)
    for x in (.66, .78): stroke([(x, .45), (x + .005, .62)], B, 7, .9)
    stroke([(.37, .87), (.81, .86)], P, 13, .92)
    for a in (-.62, -.25, .25, .62): c, d = math.sin(a), -math.cos(a); stroke([(.45 + c * .27, .24 + d * .20), (.45 + c * .36, .24 + d * .27)], Y, 9, .95)
def d_snail():
    stroke([(.06, .84), (.80, .86), (.88, .60), (.86, .36)], G, 13, .85); stroke([(.86, .38), (.80, .18)], G, 7, .9); stroke([(.86, .38), (.95, .20)], G, 7, .9); stroke([(.44 + (.30 - .28 * t / 40) * math.cos(t / 40 * 5 * PI + 1.2), .50 + (.36 - .34 * t / 40) * math.sin(t / 40 * 5 * PI + 1.2)) for t in range(41)], P, 10, .92)


def d_door():
    """Paint, not chalk: somebody took it seriously. It lies on the pavement, its foot at the bottom."""
    x0, y0, w, h = cell; q = np.zeros((h, w, 4), np.float32); q[..., 3] = 0
    def r(a, b, c, d, col): q[int(b * h):int(d * h), int(a * w):int(c * w)] = (*colour(col), 1)
    r(.03, .02, .97, .99, '#b3aa95'); r(.12, .065, .88, .99, '#8f2a20'); r(.12, .065, .16, .99, '#54130e'); r(.12, .065, .88, .085, '#54130e')
    for a, b, c, d in ((.24, .13, .47, .42), (.55, .13, .78, .42), (.24, .56, .47, .90), (.55, .56, .78, .90)): r(a, b, c, d, '#54130e'); r(a + .04, b + .02, c, d, '#a8402f'); r(a + .04, b + .02, c - .03, d - .015, '#96301f')
    r(.30, .455, .70, .515, '#b07f14'); r(.33, .478, .67, .492, '#5a3a10')      # a slot for letters
    yy, xx = np.mgrid[0:h, 0:w]
    d = np.hypot(xx - .80 * w, yy - .53 * h); q[d < 16] = (*colour('#54130e'), 1); q[np.hypot(xx - .79 * w, yy - .525 * h) < 14] = (*colour('#b07f14'), 1)
    g = GRAIN[y0:y0 + h, x0:x0 + w]; q[..., :3] *= (.90 + .2 * g)[..., None]; q[..., 3] *= np.clip((.80 - g) * 9 + .5, 0, 1); img[y0:y0 + h, x0:x0 + w] = q


def d_feet():
    """Two soles in ink: stand here."""
    x0, y0, w, h = cell; yy, xx = np.mgrid[0:h, 0:w]; m = np.zeros((h, w), np.float32)
    for s in (-1, 1):
        for cx, cy, rx, ry in ((64 + s * 28, 46, 19, 34), (64 + s * 25, 100, 14, 16)): m = np.maximum(m, np.clip((1 - np.hypot((xx - cx) / rx, (yy - cy) / ry)) * 8 + .5, 0, 1) * (np.abs(yy - 82) > 3))
    img[y0:y0 + h, x0:x0 + w, :3] = colour('#33305c'); img[y0:y0 + h, x0:x0 + w, 3] = m * np.clip((.78 - GRAIN[y0:y0 + h, x0:x0 + w]) * 8 + .5, 0, 1)


if __name__ == '__main__':
    for n in CELLS: draw(n)
    a = Image.fromarray((np.clip(img, 0, 1) * 255).astype(np.uint8), 'RGBA')
    for f, box in (('chalk_2', (0, 0, 4 * CELL, 2 * CELL)), ('door', (0, 896, 256, 1408)), ('feet', (512, 896, 640, 1024))): a.crop(box).save(f'{sys.argv[1]}/{f}.png')
