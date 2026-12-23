"""Wallpapers and floors for the rooms: python3 room_finishes.py <outdir> [names]
Drawn in code as a model maker would do it: printed craft paper, painted card, wood veneer. Each one is a colour picture
(evenly lit, no shadows) and a normal map. A paper is one bay, 4 x 4 m, and joins only sideways; a floor is 2 x 2 m and
joins both ways. Sizes are the room's metres, 1.5 times life size. Needs numpy and Pillow."""
import sys, os, math, zlib
import numpy as np
from PIL import Image

PPM = 256          # pixels a metre
SS = 2             # drawn this much larger, then reduced
P = PPM * SS


def rgb(h): return np.array([int(h[i:i + 2], 16) / 255 for i in (1, 3, 5)])


class Sheet:
    def __init__(s, name, metres):
        s.n = int(metres * P); s.r = np.random.default_rng(zlib.crc32(name.encode())); s.m = metres
        a = (np.arange(s.n) + .5) / P; s.x, s.y = np.meshgrid(a, a)      # y runs down; for a paper use s.up
        s.up = metres - s.y; s.col = np.ones((s.n, s.n, 3)); s.h = np.zeros((s.n, s.n))

    def noise(s, fx, fy, detail=4):
        """Noise that joins on every side, 0..1, about fx and fy features a metre."""
        n = s.n; kx = np.fft.fftfreq(n, 1 / n)[None, :] / s.m; ky = np.fft.fftfreq(n, 1 / n)[:, None] / s.m
        k = np.sqrt((kx / fx) ** 2 + (ky / fy) ** 2); amp = 1 / (1 + k ** 2) ** .9 * np.exp(-(k / 2 ** detail) ** 2)
        z = np.fft.ifft2(np.fft.fft2(s.r.standard_normal((n, n))) * amp).real; z = (z - z.mean()) / z.std()
        return np.clip(z * .19 + .5, 0, 1)

    def put(s, mask, colour): m = np.clip(mask, 0, 1)[..., None]; s.col = s.col * (1 - m) + (colour if isinstance(colour, np.ndarray) else rgb(colour)) * m
    def tone(s, v): s.col = s.col * v[..., None]

    def paper(s, strips=1.0):
        """What makes print into paper: fibres, ink not quite even, the joints between strips."""
        fib = s.noise(60, 60, 3); cloud = s.noise(1.2, 1.2, 3); s.tone(.93 + .09 * fib + .05 * cloud); s.h += fib * .0010
        if strips: d = np.abs((s.x / strips + .5) % 1 - .5) * strips; j = np.exp(-(d / .004) ** 2); s.tone(1 - .16 * j); s.h -= j * .0015

    def board(s, top, colour, low=0.0, grain=False):
        """A painted strip of card along the wall from `low` to `top`, rounded at the upper edge."""
        m = edge(s.up, low, top); br = s.noise(2.5, 45, 4); c = rgb(colour) * (.90 + .16 * br)[..., None] * (.985 + .03 * s.noise(2, 2, 2))[..., None]
        s.put(m, c); line = np.exp(-((s.up - top) / .007) ** 2) * (s.up < top + .02); s.tone(1 - .30 * line)
        s.h = s.h * (1 - m) + m * (.030 + .0010 * br - .018 * np.clip((s.up - top + .03) / .03, 0, 1) ** 2)

    def skirting(s, colour='#e2d6ba'):
        s.board(.20, colour); g = np.exp(-((s.up - .15) / .006) ** 2); s.h -= g * .006; s.tone(1 - .14 * g)

    def save(s, out, name, strength=1.0):
        h = s.h; gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * P / 2; gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * P / 2
        n = np.stack([-gx * strength, gy * strength, np.ones_like(h)], -1); n /= np.linalg.norm(n, axis=-1, keepdims=True)
        for a, e, q in ((s.col, '', 90), (n * .5 + .5, '_normal', 88)):
            k = a.reshape(s.n // SS, SS, s.n // SS, SS, 3).mean((1, 3)); Image.fromarray((np.clip(k, 0, 1) * 255 + .5).astype('uint8')).save(f'{out}/{name}{e}.webp', quality=q, method=6)


AA = 1.2 / P
def edge(v, lo, hi): return np.clip((v - lo) / AA + .5, 0, 1) * np.clip((hi - v) / AA + .5, 0, 1)
def disc(d): return np.clip(-d / AA + .5, 0, 1)      # d: distance outside the shape, in metres


def wood(s, ident, along, across, dark, light, spread=.30):
    """Veneer: every board (ident) is cut from another place of one big sheet of grain."""
    n = s.n; fib = s.noise(2.2, 110, 4); arch = s.noise(.55, 9, 3); pore = s.noise(5, 170, 2)
    k = ident.astype(np.int64); a = ((along * P).astype(int) + k * 7919) % n; b = ((across * P).astype(int) + k * 3571) % n
    band = .5 + .5 * np.sin(arch[b, a] * 60 + across * 20); g = np.clip(.40 * fib[b, a] + .22 * band + .38 * arch[b, a], 0, 1); g = np.clip((g - .25) / .5, 0, 1)
    tint = 1 + spread * (((k * 2654435761) % 1000) / 1000 - .5); c = rgb(dark) + (rgb(light) - rgb(dark)) * g[..., None]
    po = np.clip((pore[b, a] - .66) / .06, 0, 1); return c * (tint * (1 - .28 * po))[..., None], g * .0016 - po * .0016


# ------------------------------------------------------------------ papers
def paper_plain(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#ececec'); br = s.noise(26, 5, 4); s.tone(.93 + .10 * br); s.h += br * .0016; s.tone(.97 + .05 * s.noise(1, 1, 3)); s.skirting('#ffffff'); s.save(o, n)

def paper_stripe_wide(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#d9ccab'); u = s.x % .5; s.put(edge(u, .125, .375), '#c9ab8c')
    for v in (.100, .400): s.put(edge(u, v - .006, v + .006), '#c9ab8c')
    s.paper(); s.skirting(); s.save(o, n)

def paper_stripe_thin(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#d8c4a4'); u = s.x % .25; s.put(edge(u, .085, .165), '#b5766a'); s.put(edge(u, .03, .042) + edge(u, .208, .220), '#b5766a'); s.paper(); s.skirting(); s.save(o, n)

def near(s, cx, cy, r):
    """The part of the sheet round one drawing, joined sideways: only that is worked on."""
    i = np.arange(int((cx - r) * P), int((cx + r) * P)); j = np.arange(max(0, int((s.m - cy - r) * P)), min(s.n, int((s.m - cy + r) * P)))
    t = Sheet.__new__(Sheet); t.at = np.ix_(j, i % s.n); t.x = np.broadcast_to((i + .5) / P, (len(j), len(i))); t.up = np.broadcast_to(s.m - (j[:, None] + .5) / P, t.x.shape); t.col = s.col[t.at]; return t

def bloom(s, cx, cy, r, petals, turn, fill, eye, wave=.30, rim=None):
    """One flower."""
    whole = s; s = near(whole, cx, cy, r * 1.4); dx = s.x - cx; dy = s.up - cy; d = np.hypot(dx, dy); a = np.arctan2(dy, dx) + turn
    R = r * (1 - wave + wave * np.abs(np.cos(a * petals / 2)) ** .6)
    if rim: s.put(disc(d - R - r * .07), rim)
    s.put(disc(d - R), fill); crease = np.exp(-(np.abs(np.sin(a * petals / 2)) / .10) ** 2) * (d < R * .85) * (d > r * .25); s.col *= (1 - .10 * crease)[..., None]; s.put(disc(d - r * .27), eye); whole.col[s.at] = s.col

def leaf(s, cx, cy, l, w, a, colour):
    whole = s; s = near(whole, cx, cy, l * 1.1); dx = s.x - cx; dy = s.up - cy; u = dx * math.cos(a) + dy * math.sin(a); v = -dx * math.sin(a) + dy * math.cos(a); t = np.clip(u / l, 0, 1)
    s.put(disc(np.abs(v) - w * np.sin(np.pi * t) ** .8) * (u > 0) * (u < l), colour); s.put(edge(np.abs(v), -1, .004) * (u > .1 * l) * (u < .85 * l) * .35, '#d9ccab'); whole.col[s.at] = s.col

def paper_flowers_small(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#7f97a3'); k = .4
    for i in range(10):
        for j in range(20):
            x = (i + .5 * (j % 2)) * k; y = .1 + j * .2; q = (i * 3 + j) % 3; t = s.r.uniform(0, 6)
            leaf(s, x, y, .085, .018, t, '#5d7566'); leaf(s, x, y, .085, .018, t + 2.3, '#5d7566'); bloom(s, x, y, .058, 5, t, ('#e0d3b4', '#d7b9a2', '#e0d3b4')[q], '#b4883a', .34)
    s.paper(); s.skirting(); s.save(o, n)

def paper_flowers_big(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#44575a')
    for i in range(5):
        for j in range(7):
            x = .8 * i + .4 * (j % 2) + .2; y = .36 + j * .60; t = s.r.uniform(0, 6); c = ('#b58677', '#c9bb98')[j % 2]
            for q, l in ((.5, .29), (2.4, .27), (4.1, .29), (5.4, .25)): leaf(s, x + .07 * math.cos(q + t), y + .07 * math.sin(q + t), l, .044, q + t, '#6f8674')
            bloom(s, x, y, .165, 6, t, c, '#8f5648', .22, '#3b4c4f'); bloom(s, x, y, .105, 6, t + .5, ('#a37062', '#bba97f')[j % 2], '#b4883a', .22); bloom(s, x + .4, y + .03, .052, 5, t, ('#d8c8a4', '#c78f80')[j % 2], '#b4883a', .3)
    s.paper(); s.skirting(); s.save(o, n)

def paper_checks(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#ddd0ad'); W = 1 / 3; a = edge(s.x % W, W / 4, W * 3 / 4); b = edge(s.y % W, W / 4, W * 3 / 4); s.put((a + b) * .26, '#b88a35'); s.put(a * b * .18, '#a8762a'); s.paper(); s.skirting(); s.save(o, n)

def paper_panel(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#b8a985'); br = s.noise(26, 5, 4); s.tone(.92 + .12 * br); s.h += br * .0014
    w = .25; T = 1.50; low = edge(s.up, 0, T); c, h = wood(s, np.floor(s.x / w).astype(int), s.up, s.x % w, '#5d412c', '#93694a', .22); s.put(low, c); d = np.minimum(s.x % w, w - s.x % w); g = np.exp(-(d / .007) ** 2) * low
    s.tone(1 - .45 * g); s.h = s.h * (1 - low) + low * (.012 + h) - g * .010
    for lo, hi in ((0, .22), (T - .02, T + .09)):
        m = edge(s.up, lo, hi); c, h = wood(s, np.full(s.x.shape, 40 + int(hi * 10)), s.x, s.up, '#563b28', '#896145', .1); s.put(m, c); s.h = s.h * (1 - m) + m * (.034 + h)
        for e in (lo, hi): s.tone(1 - .35 * np.exp(-((s.up - e) / .007) ** 2) * (e > 0))
    s.save(o, n)

def paper_tiles(o, n):
    s = Sheet(n, 4); s.put(np.ones_like(s.x), '#d8d0b6'); br = s.noise(26, 5, 4); s.tone(.93 + .10 * br); s.h += br * .0014
    w = .25; T = 2.0; m = edge(s.up, .20, T); i = np.floor(s.x / w).astype(int); j = np.floor((s.up - .20) / .225).astype(int); v = ((i * 7919 + j * 104729) * 2654435761 % 1000) / 1000
    c = rgb('#a3b7be') * (.93 + .12 * v)[..., None] * (.97 + .06 * s.noise(5, 5, 2))[..., None]; s.put(m, c)
    d = np.minimum(np.minimum(s.x % w, w - s.x % w), np.minimum((s.up - .20) % .225, .225 - (s.up - .20) % .225)); g = (1 - np.clip((d - .005) / AA, 0, 1)) * m
    s.put(g, '#8b8d7c'); s.h = s.h * (1 - m) + m * (.014 - .012 * np.exp(-(d / .012) ** 2))
    b = edge(s.up, T, T + .10); s.put(b, rgb('#4a6069') * (.95 + .08 * br)[..., None]); s.h += b * .020; s.tone(1 - .25 * np.exp(-((s.up - T - .10) / .006) ** 2)); s.skirting('#4a6069'); s.save(o, n)


# ------------------------------------------------------------------ floors
def joints(s, d, depth=.006, dark=.55, w=.0055): g = np.exp(-(d / w) ** 2); s.tone(1 - dark * g); s.h -= g * depth

def floor_boards(o, n):
    s = Sheet(n, 2); w = .25; i = np.floor(s.x / w).astype(int); off = np.array([0, .9, .35, 1.3, .6, 1.65, .2, 1.1])[i % 8]; L = 1.0; v = (s.y + off) % 2; j = np.floor(v / L).astype(int)
    c, h = wood(s, i * 2 + j + 3, v, s.x % w, '#a8a8a8', '#e6e6e6', .20); s.col = c; s.h = h; joints(s, np.minimum(np.minimum(s.x % w, w - s.x % w), np.minimum(v % L, L - v % L)))
    for e in (.05, L - .05):       # two pins at every end
        for a in (.06, .19): s.put(disc(np.hypot(v % L - e, s.x % w - a) - .006), '#6a6a6a')
    s.save(o, n)

def floor_herringbone(o, n):
    s = Sheet(n, 2); N = 4; k = 12; w = 2 / (math.sqrt(2) * k); u = (s.x + s.y) / math.sqrt(2) / w; v = (s.x - s.y) / math.sqrt(2) / w + 1000 * N * 2; i = np.floor(u).astype(int); j = np.floor(v).astype(int); d = (i - j) % (2 * N)
    flat = d < N; al = np.where(flat, d + u % 1, (2 * N - 1 - d) + v % 1); ac = np.where(flat, v % 1, u % 1)
    # which block: its first cell, brought back into one repeat so the picture joins
    a = np.where(flat, i - d, i); b = np.where(flat, j, j - (2 * N - 1 - d)); X = np.round((a + b + 0.0)).astype(int); Y = np.round((a - b)).astype(int); ident = ((X % (2 * k)) * 31 + (Y % (2 * k)) * 7) % 97
    c, h = wood(s, ident, al * w, ac * w, '#77563a', '#bd9062', .30); s.col = c; s.h = h; joints(s, np.minimum(np.minimum(ac, 1 - ac), np.minimum(al, N - al)) * w, .005, .5, .0045); s.save(o, n)

def floor_checker(o, n):
    s = Sheet(n, 2); w = .5; i = np.floor(s.x / w).astype(int); j = np.floor(s.y / w).astype(int); v = ((i * 7 + j * 13) % 5) / 5; mar = s.noise(3, 3, 5); odd = (i + j) % 2
    s.put(np.ones_like(s.x), '#d6caac'); s.put(odd.astype(float), '#45423e'); s.tone(.90 + .06 * v + .14 * mar); d = np.minimum(np.minimum(s.x % w, w - s.x % w), np.minimum(s.y % w, w - s.y % w)); joints(s, d, .004, .30); s.h += mar * .0008; s.save(o, n)

def floor_tiles(o, n):
    """Small six-sided tiles with dark flowers, as in every old New York hallway."""
    s = Sheet(n, 2); A = 2 / 14; B = 2 / 8; best = np.full(s.x.shape, 9.); sec = np.full(s.x.shape, 9.); ci = np.zeros(s.x.shape, int); cj = np.zeros(s.x.shape, int)
    for off in (0, 1):
        i = np.round(s.x / A - .5 * off); j = np.round(s.y / B - .5 * off)
        for di in (-1, 0, 1):
            for dj in (-1, 0, 1):
                d = np.hypot(s.x - (i + di + .5 * off) * A, (s.y - (j + dj + .5 * off) * B)); t = d < best; sec = np.where(t, best, np.minimum(sec, d)); ci = np.where(t, ((i + di).astype(int) % 14) * 2 + off, ci); cj = np.where(t, ((j + dj).astype(int) % 8) * 2 + off, cj); best = np.minimum(best, d)
    d = (sec - best) / 2; v = ((ci * 7919 + cj * 104729) % 101) / 101
    dark = np.zeros_like(s.x)                       # one dark flower to every quarter: six tiles round a pale one
    for fx, fy in ((6, 4), (20, 4), (13, 11 + 1), (27, 12)):
        for a, b in ((2, 0), (-2, 0), (1, 1), (-1, 1), (1, -1), (-1, -1)): dark = np.maximum(dark, ((ci == (fx + a) % 28) & (cj == (fy + b) % 16)) * 1.)
    s.put(np.ones_like(s.x), '#d9d1ba'); s.put(dark, '#4b5a5e'); s.tone(.92 + .09 * v); g = 1 - np.clip((d - .004) / AA, 0, 1); s.put(g, '#8f8571'); s.h -= np.exp(-(d / .009) ** 2) * .006; s.save(o, n)

def floor_carpet(o, n):
    s = Sheet(n, 2); pile = s.noise(70, 70, 3); lump = s.noise(6, 6, 3); s.put(np.ones_like(s.x), '#8a3a34'); w = .5; u = s.x % w - w / 2; v = s.y % w - w / 2; q = np.abs(u) + np.abs(v); wob = (pile - .5) * .012
    s.put(edge(q + wob, .205, .228), '#b8894a'); s.put(disc(q + wob - .060), '#c9b284'); u2 = (s.x + w / 2) % w - w / 2; v2 = (s.y + w / 2) % w - w / 2; s.put(disc(np.abs(u2) + np.abs(v2) + wob - .038), '#5f2a2a')
    s.tone(.74 + .34 * pile + .14 * lump); s.h = pile * .0060 + lump * .003; s.save(o, n)

def floor_lino(o, n):
    s = Sheet(n, 2); a = s.noise(2.2, 1.1, 5); b = s.noise(9, 4, 4); s.put(np.ones_like(s.x), '#7f9480'); vein = np.exp(-((a - .5) / .035) ** 2); s.put(vein * .26, '#a3b096'); s.put(np.exp(-((b - .5) / .03) ** 2) * .16, '#657a6b'); s.put(np.clip((s.noise(40, 40, 2) - .74) / .05, 0, 1) * .30, '#c5c3a4')
    s.tone(.95 + .08 * b); s.h = s.noise(12, 12, 3) * .0012; s.save(o, n)


ALL = ['paper_plain', 'paper_stripe_wide', 'paper_stripe_thin', 'paper_flowers_small', 'paper_flowers_big', 'paper_checks', 'paper_panel', 'paper_tiles', 'floor_boards', 'floor_herringbone', 'floor_checker', 'floor_tiles', 'floor_carpet', 'floor_lino']
if __name__ == '__main__':
    os.makedirs(sys.argv[1], exist_ok=True)
    for name in sys.argv[2:] or ALL: globals()[name](sys.argv[1], name); print(name)
