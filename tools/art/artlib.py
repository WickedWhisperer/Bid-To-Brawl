"""Tiny 2D drawing helpers (Pillow + numpy) for the Bid to Brawl characters.

Everything is drawn on a 100 x 100 unit canvas (y points down) at 1024 px, then
scaled down to 512 px for smooth edges.
"""
import math

import numpy as np
from PIL import Image, ImageDraw, ImageFilter

S = 1024            # working canvas in pixels
OUT = 512           # exported size in pixels
K = S / 100.0       # pixels per unit

INK = (28, 20, 48, 255)
WHITE = (255, 255, 255)


def hexc(h):
    h = h.lstrip('#')
    return tuple(int(h[i:i + 2], 16) for i in (0, 2, 4))


def mixc(a, b, t):
    return tuple(int(a[i] * (1 - t) + b[i] * t) for i in range(3))


def lighten(c, t=0.3):
    return mixc(c, (255, 255, 255), t)


def darken(c, t=0.3):
    return mixc(c, (0, 0, 0), t)


# ---------------------------------------------------------------- geometry
def ell(cx, cy, rx, ry, rot=0.0, n=72):
    pts = []
    cr, sr = math.cos(math.radians(rot)), math.sin(math.radians(rot))
    for i in range(n):
        a = 2 * math.pi * i / n
        x, y = rx * math.cos(a), ry * math.sin(a)
        pts.append((cx + x * cr - y * sr, cy + x * sr + y * cr))
    return pts


def _cr(p0, p1, p2, p3, t):
    out = []
    for k in range(2):
        out.append(0.5 * ((2 * p1[k]) + (-p0[k] + p2[k]) * t
                          + (2 * p0[k] - 5 * p1[k] + 4 * p2[k] - p3[k]) * t * t
                          + (-p0[k] + 3 * p1[k] - 3 * p2[k] + p3[k]) * t ** 3))
    return (out[0], out[1])


def smooth(pts, n=10, closed=True):
    """Catmull-Rom spline through the control points."""
    P = list(pts)
    m = len(P)
    out = []
    count = m if closed else m - 1
    for i in range(count):
        if closed:
            p0, p1, p2, p3 = P[(i - 1) % m], P[i], P[(i + 1) % m], P[(i + 2) % m]
        else:
            p0 = P[i - 1] if i > 0 else P[0]
            p1, p2 = P[i], P[i + 1]
            p3 = P[i + 2] if i + 2 < m else P[-1]
        for t in range(n):
            out.append(_cr(p0, p1, p2, p3, t / n))
    if not closed:
        out.append(P[-1])
    return out


def rrect(x0, y0, x1, y1, r, n=8):
    r = min(r, (x1 - x0) / 2, (y1 - y0) / 2)
    pts = []
    for cx, cy, a0 in ((x1 - r, y0 + r, -90), (x1 - r, y1 - r, 0),
                       (x0 + r, y1 - r, 90), (x0 + r, y0 + r, 180)):
        for i in range(n + 1):
            a = math.radians(a0 + 90 * i / n)
            pts.append((cx + r * math.cos(a), cy + r * math.sin(a)))
    return pts


def flame_pts(cx, by, w, h, lean=0.0):
    pts = [(cx - w / 2, by), (cx - w * 0.55, by - h * 0.35),
           (cx - w * 0.2, by - h * 0.62), (cx + lean, by - h),
           (cx + w * 0.15 + lean * 0.3, by - h * 0.6),
           (cx + w * 0.5, by - h * 0.3), (cx + w / 2, by), (cx, by + h * 0.06)]
    return smooth(pts, 8)


def star_pts(cx, cy, r, squash=0.35):
    q = r * squash
    return [(cx, cy - r), (cx + q, cy - q), (cx + r, cy), (cx + q, cy + q),
            (cx, cy + r), (cx - q, cy + q), (cx - r, cy), (cx - q, cy - q)]


def hexagon(cx, cy, r, rot=0.0):
    return [(cx + r * math.cos(math.radians(60 * i + rot)),
             cy + r * math.sin(math.radians(60 * i + rot))) for i in range(6)]


def mirror(pts, axis=50.0):
    return [(2 * axis - x, y) for x, y in pts]


# ------------------------------------------------------------------ canvas
class Art:
    def __init__(self):
        self.img = Image.new('RGBA', (S, S), (0, 0, 0, 0))

    def _px(self, pts):
        return [(x * K, y * K) for x, y in pts]

    def _region(self, px, pad):
        xs = [p[0] for p in px]
        ys = [p[1] for p in px]
        x0 = max(0, int(min(xs) - pad))
        y0 = max(0, int(min(ys) - pad))
        x1 = min(S, int(max(xs) + pad) + 1)
        y1 = min(S, int(max(ys) + pad) + 1)
        return x0, y0, x1, y1

    # -- filled shapes ------------------------------------------------
    def shape(self, pts, fill=None, grad=None, stroke=INK, sw=1.4, alpha=255):
        px = self._px(pts)
        x0, y0, x1, y1 = self._region(px, sw * K + 2)
        if x1 <= x0 or y1 <= y0:
            return
        w, h = x1 - x0, y1 - y0
        local = [(x - x0, y - y0) for x, y in px]
        layer = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        if fill is not None or grad is not None:
            mask = Image.new('L', (w, h), 0)
            ImageDraw.Draw(mask).polygon(local, fill=alpha)
            if grad is not None:
                top, bot = grad
                ymin = min(p[1] for p in px)
                ymax = max(p[1] for p in px)
                rows = np.clip((np.arange(h) + y0 - ymin) / max(1.0, ymax - ymin), 0, 1)
                arr = np.zeros((h, w, 3), dtype=np.float32)
                for c in range(3):
                    arr[:, :, c] = (top[c] * (1 - rows) + bot[c] * rows)[:, None]
                col = Image.fromarray(arr.astype(np.uint8), 'RGB').convert('RGBA')
            else:
                col = Image.new('RGBA', (w, h), tuple(fill[:3]) + (255,))
            col.putalpha(mask)
            layer = col
        if stroke is not None:
            ImageDraw.Draw(layer).line(local + [local[0]], fill=stroke,
                                       width=max(1, int(sw * K)), joint='curve')
        self.img.alpha_composite(layer, dest=(x0, y0))

    def oval(self, cx, cy, rx, ry, rot=0.0, **kw):
        self.shape(ell(cx, cy, rx, ry, rot), **kw)

    def gloss(self, pts, alpha=90):
        self.shape(pts, fill=WHITE, stroke=None, alpha=alpha)

    # -- strokes ------------------------------------------------------
    def line(self, pts, width, color, alpha=255, ink=False, ink_w=0.9):
        px = self._px(pts)
        pad = (width + (ink_w * 2 if ink else 0)) * K + 4
        x0, y0, x1, y1 = self._region(px, pad)
        w, h = x1 - x0, y1 - y0
        local = [(x - x0, y - y0) for x, y in px]
        layer = Image.new('RGBA', (w, h), (0, 0, 0, 0))
        d = ImageDraw.Draw(layer)

        def draw(wd, col):
            wd_px = max(1, int(wd * K))
            d.line(local, fill=col, width=wd_px, joint='curve')
            for p in (local[0], local[-1]):
                r = wd_px / 2
                d.ellipse((p[0] - r, p[1] - r, p[0] + r, p[1] + r), fill=col)

        if ink:
            draw(width + ink_w * 2, INK)
        draw(width, tuple(color[:3]) + (alpha,))
        self.img.alpha_composite(layer, dest=(x0, y0))

    # -- effects ------------------------------------------------------
    def glow(self, cx, cy, r, color, strength=0.55):
        yy, xx = np.mgrid[0:S, 0:S]
        d = np.sqrt(((xx - cx * K) / (r * K)) ** 2 + ((yy - cy * K) / (r * K)) ** 2)
        a = (np.clip(1 - d, 0, 1) ** 2 * strength * 255).astype(np.uint8)
        arr = np.zeros((S, S, 4), dtype=np.uint8)
        arr[..., 0], arr[..., 1], arr[..., 2], arr[..., 3] = color[0], color[1], color[2], a
        self.img.alpha_composite(Image.fromarray(arr))

    def shadow(self, cx=50, cy=91, rx=28, ry=4.2, alpha=80):
        layer = Image.new('RGBA', (S, S), (0, 0, 0, 0))
        ImageDraw.Draw(layer).polygon(self._px(ell(cx, cy, rx, ry)), fill=(10, 6, 24, alpha))
        layer = layer.filter(ImageFilter.GaussianBlur(10))
        self.img.alpha_composite(layer)

    def eye(self, cx, cy, rx, ry, iris, look=(0.25, 0.0), pupil=INK, sw=0.9):
        self.oval(cx, cy, rx, ry, fill=WHITE, sw=sw)
        ir = min(rx, ry) * 0.78
        ix, iy = cx + look[0] * rx * 0.35, cy + look[1] * ry * 0.35
        self.oval(ix, iy, ir * 0.85, ir, fill=iris, stroke=None)
        self.oval(ix, iy, ir * 0.45, ir * 0.55, fill=pupil[:3], stroke=None)
        self.oval(ix - ir * 0.28, iy - ir * 0.32, ir * 0.22, ir * 0.22, fill=WHITE, stroke=None)

    def sparkle(self, cx, cy, r, color=WHITE, alpha=255):
        self.shape(star_pts(cx, cy, r), fill=color, stroke=None, alpha=alpha)

    # -- output -------------------------------------------------------
    def save(self, path):
        out = self.img.resize((OUT, OUT), Image.LANCZOS)
        out.save(path, optimize=True)
        return out
