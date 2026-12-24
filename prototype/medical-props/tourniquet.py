"""Original windlass tourniquet, built from measurements. Throwaway prototype.

python tourniquet.py OUTDIR   writes tourniquet_{packed,arm,leg}.obj and a _far version of each.

Metres. The limb runs along z, +y is the windlass side, the origin is the middle of the loop.
"""
import math, os, sys

MM = .001
# a, b: half width and half depth inside the strap. n: 2 is an ellipse, higher is boxier.
# windlass, buckle: x of each on the front. None puts the buckle at the side of the loop.
VARIANTS = {
    'packed': dict(a=80, b=9, n=5, windlass=16, buckle=-58),
    'arm': dict(a=58, b=54, n=2.4, windlass=0, buckle=None),
    'leg': dict(a=88, b=84, n=2.4, windlass=0, buckle=None),
}


def add(a, b, k=1): return tuple(x + k * y for x, y in zip(a, b))
def sub(a, b): return tuple(x - y for x, y in zip(a, b))
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def dot(a, b): return sum(x * y for x, y in zip(a, b))
def unit(a):
    l = math.sqrt(dot(a, a)) or 1
    return tuple(x / l for x in a)


class Obj:
    def __init__(self): self.v, self.n, self.f = [], [], {}
    def face(self, mat, pts, normals):
        f = cross(sub(pts[1], pts[0]), sub(pts[2], pts[0]))
        if dot(f, normals[0]) < 0: pts, normals = pts[::-1], normals[::-1]
        i = len(self.v) + 1
        self.v += pts; self.n += [unit(x) for x in normals]
        self.f.setdefault(mat, []).append(range(i, i + len(pts)))
    def save(self, path):
        with open(path, 'w', newline='\n') as h:
            for p in self.v: h.write('v %.6f %.6f %.6f\n' % tuple(x * MM for x in p))
            for p in self.n: h.write('vn %.4f %.4f %.4f\n' % p)
            for mat, faces in self.f.items():
                h.write(f'usemtl {mat}\n')
                for f in faces: h.write('f ' + ' '.join(f'{i}//{i}' for i in f) + '\n')


class Loop:
    """The strap's path, measured by distance from the front middle towards +x."""
    def __init__(self, a, b, n, count=1440):
        pts = []
        for i in range(count):
            t = math.pi / 2 - 2 * math.pi * i / count
            c, s = math.cos(t), math.sin(t)
            r = (abs(c / a) ** n + abs(s / b) ** n) ** (-1 / n)
            pts.append((r * c, r * s, 0))
        self.p, self.s = pts + pts[:1], [0]
        for p, q in zip(self.p, self.p[1:]): self.s.append(self.s[-1] + math.dist(p, q))
        self.len = self.s[-1]
    def at(self, s):
        """(point, tangent, outward) at distance s."""
        import bisect
        def point(x):
            x %= self.len
            i = max(1, bisect.bisect_right(self.s, x)); i = min(i, len(self.s) - 1)
            k = (x - self.s[i-1]) / (self.s[i] - self.s[i-1])
            return add(self.p[i-1], sub(self.p[i], self.p[i-1]), k)
        t = unit(sub(point(s + 1), point(s - 1)))
        return point(s), t, (-t[1], t[0], 0)
    def front(self, x):
        """Distance of the front point at this x."""
        best = min((abs(p[0] - x), s) for p, s in zip(self.p, self.s) if p[1] > 0)
        return best[1]


def band(o, mat, loop, s0, s1, lift, thick, width, segs, closed=False):
    """Flat webbing along the loop, `lift` above its inner face."""
    w = width / 2
    rows = []
    for i in range(segs + 1):
        p, t, n = loop.at(s0 + (s1 - s0) * i / segs)
        rows.append((add(p, n, lift), add(p, n, lift + thick), t, n))
    z = lambda p, k: (p[0], p[1], k)
    for (a, b, _, n), (c, d, _, m) in zip(rows, rows[1:]):
        o.face(mat, [z(b, -w), z(b, w), z(d, w), z(d, -w)], [n, n, m, m])
        o.face(mat, [z(a, -w), z(a, w), z(c, w), z(c, -w)], [sub((0,0,0), n)] * 2 + [sub((0,0,0), m)] * 2)
        for k in (-1, 1): o.face(mat, [z(a, k*w), z(b, k*w), z(d, k*w), z(c, k*w)], [(0, 0, k)] * 4)
    way = 1 if s1 > s0 else -1
    if not closed:
        for (a, b, t, _), k in ((rows[0], -way), (rows[-1], way)):
            o.face(mat, [z(a, -w), z(b, -w), z(b, w), z(a, w)], [tuple(k * x for x in t)] * 4)


def box(o, mat, centre, axes, size):
    """A block. axes: three unit directions. size: full length along each."""
    h = [tuple(x * s / 2 for x in ax) for ax, s in zip(axes, size)]
    for i in range(3):
        u, v = h[(i+1) % 3], h[(i+2) % 3]
        for k in (-1, 1):
            c = add(centre, h[i], k)
            o.face(mat, [add(add(c, u, p), v, q) for p, q in ((-1,-1), (1,-1), (1,1), (-1,1))], [tuple(k*x for x in axes[i])] * 4)


def rod(o, mat, y, x0, x1, profile, segs):
    """A turned bar along x. profile: (distance 0..1, radius)."""
    ring = lambda x, r: [(x, y + r * math.cos(a), r * math.sin(a)) for a in (2 * math.pi * i / segs for i in range(segs))]
    out = [(0, math.cos(2 * math.pi * i / segs), math.sin(2 * math.pi * i / segs)) for i in range(segs)]
    rows = [(x0 + (x1 - x0) * k, r) for k, r in profile]
    for (xa, ra), (xb, rb) in zip(rows, rows[1:]):
        A, B, lean = ring(xa, ra), ring(xb, rb), (ra - rb) / ((xb - xa) or 1)
        nn = [unit((lean, n[1], n[2])) for n in out]
        for i in range(segs):
            j = (i + 1) % segs
            o.face(mat, [A[i], A[j], B[j], B[i]], [nn[i], nn[j], nn[j], nn[i]])
    for (x, r), k in ((rows[0], -1), (rows[-1], 1)): o.face(mat, ring(x, r), [(k, 0, 0)] * segs)


def tourniquet(a, b, n, windlass, buckle, far=False):
    o, loop, Z = Obj(), Loop(a, b, n), (0, 0, 1)
    q = .35 if far else 1
    step = 3.5 if b < 20 else 7  # the packed strap has tight ends
    segs = lambda length: max(3, round(length / step * q))
    L = loop.len
    band(o, 'strap', loop, 0, L, 0, 2.2, 38, segs(L), closed=True)

    # The free end comes out of the buckle and lies over the back of the loop.
    s_buckle = loop.front(buckle) if buckle is not None else loop.len * .75
    if buckle is None:
        tail0, tail1 = s_buckle - 6, s_buckle - L * .36
    else:
        tail0, tail1 = s_buckle - 6, s_buckle - L * .42
    tip = tail1 + 24
    band(o, 'strap', loop, tail0, tip, 2.4, 1.8, 36, segs(tail0 - tip))
    band(o, 'grip', loop, tip, tail1, 2.4, 2.4, 36, 3)

    # Buckle: a frame with a middle bar.
    p, t, m = loop.at(s_buckle)
    c = add(p, m, 5)
    for k in (-1, 0, 1): box(o, 'hard', add(c, t, k * 11), (t, m, Z), (4, 5, 48))
    for k in (-1, 1): box(o, 'hard', add(c, Z, k * 22), (t, m, Z), (26, 5, 4))

    # Stiff plate, windlass and the clip that locks it.
    sw = loop.front(windlass)
    half = 44
    band(o, 'hard', loop, sw - half, sw + half, 2.3, 2.6, 42, max(4, segs(2 * half)))
    y = loop.at(sw)[0][1] + 4.9 + 6.2
    X, Y = (1, 0, 0), (0, 1, 0)
    r = 4.6
    grips = [(0, r - 1.4), (.02, r), (.10, r)]
    if not far:
        for g in (.13, .18, .23): grips += [(g, r), (g + .012, r - 1), (g + .028, r - 1), (g + .04, r)]
    grips += [(.38, r), (.42, r + .9)]
    grips += [(1 - k, x) for k, x in grips[::-1]]
    rod(o, 'grip', y, windlass - 52, windlass + 52, grips, 8 if far else 16)
    # The inner ribbon passes through the middle of the rod.
    box(o, 'strap', (windlass, y - 1.5, 0), (X, Y, Z), (13, 12.5, 15))
    for k in (-1, 1):
        x = windlass + 33
        base = loop.at(loop.front(x))[0][1] + 3.5
        box(o, 'hard', (x, (base + y + 5) / 2, k * 8.2), (X, Y, Z), (15, y + 5 - base, 5))
        if not far: box(o, 'hard', (x, y + 5.6, k * 7), (X, Y, Z), (15, 2.2, 7.4))
    box(o, 'label', (windlass + 33, y + 7.3, 0), (X, Y, Z), (11, 1.4, 22))
    return o


def write(out):
    os.makedirs(out, exist_ok=True)
    for name, v in VARIANTS.items():
        for far in (False, True):
            o = tourniquet(**v, far=far)
            path = os.path.join(out, f'tourniquet_{name}{"_far" if far else ""}.obj')
            o.save(path)
            size = [max(p[k] for p in o.v) - min(p[k] for p in o.v) for k in range(3)]
            tris = sum(len(f) - 2 for fs in o.f.values() for f in fs)
            print(f'{os.path.basename(path):28} {tris:5} triangles  {size[0]:.0f} x {size[1]:.0f} x {size[2]:.0f} mm')


if __name__ == '__main__':
    write(sys.argv[1] if len(sys.argv) > 1 else 'build')
