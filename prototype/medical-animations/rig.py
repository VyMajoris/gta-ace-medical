"""Reads the bones from a ped skeleton you extracted yourself. Never commit that file."""
import math, struct


def joaat(s):
    h = 0
    for c in s.lower().encode():
        h = (h + c) & 0xffffffff
        h = (h + (h << 10)) & 0xffffffff
        h ^= h >> 6
    h = (h + (h << 3)) & 0xffffffff
    h ^= h >> 11
    return (h + (h << 15)) & 0xffffffff


def mul(a, b):
    x, y, z, w = a
    X, Y, Z, W = b
    return (w*X+x*W+y*Z-z*Y, w*Y-x*Z+y*W+z*X, w*Z+x*Y-y*X+z*W, w*W-x*X-y*Y-z*Z)


def inv(q): return (-q[0], -q[1], -q[2], q[3])
def rot(q, v): return mul(mul(q, (*v, 0)), inv(q))[:3]
def add(a, b, k=1): return tuple(p + q*k for p, q in zip(a, b))
def sub(a, b): return add(a, b, -1)
def dot(a, b): return sum(p*q for p, q in zip(a, b))
def cross(a, b): return (a[1]*b[2]-a[2]*b[1], a[2]*b[0]-a[0]*b[2], a[0]*b[1]-a[1]*b[0])
def length(a): return math.sqrt(dot(a, a))
def unit(a): return tuple(p/length(a) for p in a)
def flat(v, n): return add(v, n, -dot(v, n))  # the part of v square to n


def axis_quat(axis, degrees):
    s = math.sin(math.radians(degrees)/2)
    return (*(p*s for p in unit(axis)), math.cos(math.radians(degrees)/2))


def from_axes(x, y, z):
    m = [[x[i], y[i], z[i]] for i in range(3)]
    t = m[0][0] + m[1][1] + m[2][2]
    if t > 0:
        s = math.sqrt(t+1)*2
        q = ((m[2][1]-m[1][2])/s, (m[0][2]-m[2][0])/s, (m[1][0]-m[0][1])/s, s/4)
    else:
        i = max(range(3), key=lambda k: m[k][k])
        j, k = (i+1) % 3, (i+2) % 3
        s = math.sqrt(1+m[i][i]-m[j][j]-m[k][k])*2
        v = [0, 0, 0]
        v[i], v[j], v[k] = s/4, (m[j][i]+m[i][j])/s, (m[k][i]+m[i][k])/s
        q = (*v, (m[k][j]-m[j][k])/s)
    n = math.sqrt(sum(p*p for p in q))
    return tuple(p/n for p in q)


class Rig:
    """Character's left is +x, front is -y, up is +z. Bones point along their own +x."""

    def __init__(self, path):
        d = open(path, 'rb').read()
        root = struct.pack('<I', joaat('skel_root'))
        base = d.find(root) - 28
        self.bones, self.index = [], {}
        while True:
            o = base + len(self.bones)*0x50
            q = struct.unpack_from('<4f', d, o)
            t = struct.unpack_from('<3f', d, o+16)
            h = struct.unpack_from('<I', d, o+28)[0]
            parent, index = struct.unpack_from('<HH', d, o+0x46)
            if index != len(self.bones) or abs(sum(p*p for p in q)-1) > 1e-3:
                break
            self.index[h] = index
            self.bones.append((None if parent == 0xffff else parent, q, t))
        assert len(self.bones) > 100, 'not a ped skeleton'

    def id(self, name): return self.index[joaat(name)]

    def pose(self, turns):
        """World places and turns. `turns` maps a bone name to its local turn."""
        own = {self.id(n): q for n, q in turns.items()}
        P, Q = [], []
        for i, (parent, q, t) in enumerate(self.bones):
            q = own.get(i, q)
            P.append(t if parent is None else add(P[parent], rot(Q[parent], t)))
            Q.append(q if parent is None else mul(Q[parent], q))
        return P, Q
