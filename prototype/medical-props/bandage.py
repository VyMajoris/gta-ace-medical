"""Original bandage models, built from measurements. Throwaway prototype.

python bandage.py OUTDIR   writes bandage_{roll,wrap1,wrap2,wrap3}.obj and a _far version of each.

Metres. The limb runs along z towards the elbow, the origin is on its middle line. The three wraps sit
side by side from the wrist up, one for each time the hand comes round. +y is the roll's top.
"""
import math, os, sys
from tourniquet import Obj, box, unit, add, sub

WIDTH = 45                     # of the bandage and the roll, mm
SPACING = 25                   # between the middles of the wraps, mm
WRIST, ELBOW = (47, 43), (54, 50)  # half width and half depth over a sleeve, at the two ends of the bandage
CLOTH = 1.3


def sleeve(o, n, far):
    """One wrap: three turns of cloth, each a little further up, tilted and lying on the last."""
    turns, segs = 3, 20 if far else 56
    centre = (n-1)*SPACING     # from the middle wrap
    size = lambda z: [w+(e-w)*max(0, min(1, (centre+z)/110+.5)) for w, e in zip(WRIST, ELBOW)]
    def point(a, z, lift):
        s = size(z); r = 1/math.hypot(math.cos(a)/(s[0]+lift), math.sin(a)/(s[1]+lift))
        return (r*math.cos(a), r*math.sin(a), z)
    for i in range(turns):
        mid = (i-(turns-1)/2)*8.5; lift = (n*turns+i)*.7
        half = WIDTH/2-6
        tilt = lambda a: 4.5*math.sin(a+i*2.1+n*1.1)
        # round the cloth's cross-section: the arm side, one end, its darker border, the middle, and the other end
        across = [(half, 0, 'inside'), (-half, 0, 'end'), (-half, CLOTH, 'edge'), (-half+1.6, CLOTH+.5, 'cloth'), (half-1.6, CLOTH+.5, 'edge'), (half, CLOTH, 'end'), (half, 0, None)]
        for k in range(segs):
            a, b = 2*math.pi*k/segs, 2*math.pi*(k+1)/segs
            for (z0, l0, mat), (z1, l1, _) in zip(across, across[1:]):
                p = [point(a, mid+z0+tilt(a), lift+l0), point(b, mid+z0+tilt(b), lift+l0), point(b, mid+z1+tilt(b), lift+l1), point(a, mid+z1+tilt(a), lift+l1)]
                if mat == 'end': way = [(0, 0, -1 if z0 < 0 else 1)]*4
                else: way = [(q*math.cos(x), q*math.sin(x), 0) for x in (a, b, b, a) for q in (-1 if mat == 'inside' else 1,)]
                o.face('cloth' if mat == 'cloth' else 'edge', p, way)
    if n == 2:                 # the tucked end, held by two strips of tape
        top = size(0)[1]+(n*turns+turns)*.7+CLOTH+1.2
        for z in (-9, 9): box(o, 'tape', (0, top, z), ((1, 0, 0), (0, 1, 0), (0, 0, 1)), (30, 1.6, 9))


def roll(o, far):
    """A part-used roll with its layers showing at both ends."""
    segs, r, core, w = (14, 27, 6, WIDTH/2) if far else (36, 27, 6, WIDTH/2)
    c = lambda a, x, z: (x*math.cos(a), x*math.sin(a), z)
    layers = 2 if far else 7
    for k in range(segs):
        a, b = 2*math.pi*k/segs, 2*math.pi*(k+1)/segs
        n = [c(x, 1, 0) for x in (a, b, b, a)]
        o.face('cloth', [c(a, r, -w), c(b, r, -w), c(b, r, w), c(a, r, w)], n)
        o.face('edge', [c(a, core, -w), c(b, core, -w), c(b, core, w), c(a, core, w)], [tuple(-x for x in v) for v in n])
        for side in (-1, 1):
            for i in range(1, layers):  # the small step between two layers
                x = core+(r-core)*i/layers; out = 1 if i % 2 == 0 else -1
                o.face('edge', [c(a, x, side*w), c(b, x, side*w), c(b, x, side*(w-.9)), c(a, x, side*(w-.9))], [c(q, -out, 0) for q in (a, b, b, a)])
            for i in range(layers):
                x0, x1 = core+(r-core)*i/layers, core+(r-core)*(i+1)/layers; dip = .9 if i % 2 else 0
                o.face('edge' if i % 2 else 'cloth', [c(a, x0, side*(w-dip)), c(b, x0, side*(w-dip)), c(b, x1, side*(w-dip)), c(a, x1, side*(w-dip))], [(0, 0, side)]*4)
    box(o, 'cloth', (14, r+.2, 0), (unit((1, -.35, 0)), unit((.35, 1, 0)), (0, 0, 1)), (34, 1.5, WIDTH-1))  # the loose end


def make(name, far=False):
    o = Obj()
    roll(o, far) if name == 'roll' else sleeve(o, int(name[-1])-1, far)
    return o


NAMES = ('roll', 'wrap1', 'wrap2', 'wrap3')


def write(out):
    os.makedirs(out, exist_ok=True)
    for name in NAMES:
        for far in (False, True):
            o = make(name, far); path = os.path.join(out, f'bandage_{name}{"_far" if far else ""}.obj'); o.save(path)
            size = [max(p[k] for p in o.v)-min(p[k] for p in o.v) for k in range(3)]
            print(f'{os.path.basename(path):24} {sum(len(f)-2 for fs in o.f.values() for f in fs):5} triangles  {size[0]:.0f} x {size[1]:.0f} x {size[2]:.0f} mm')


if __name__ == '__main__': write(sys.argv[1] if len(sys.argv) > 1 else 'build')
