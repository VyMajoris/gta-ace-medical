"""Where the tourniquet sits in the right palm and on the left arm, for ace_animation_test.luau.

One fixed grip per body carries the loop from the pocket, over the hand and up the arm. It is chosen so the
loop is exactly in its place on the arm at RELEASE, when the hand lets go. Prints both places in the
bones' own frames, then how the loop passes along the arm on each skeleton you give it.
"""
import argparse, math
from rig import *
import tourniquet_left_arm as T

RELEASE = 2.6


def turn(q): return [rot(q, v) for v in ((1, 0, 0), (0, 1, 0), (0, 0, 1))]  # three axes
def into(q, v): return rot(inv(q), v)


def places(rig, turns, front):
    """((offset, axes) in the hand, (offset, axes) on the upper arm)."""
    P, Q = rig.pose(turns)
    a, b, h = (rig.id(f'skel_{n}') for n in ('l_upperarm', 'l_forearm', 'r_hand'))
    z = unit(sub(P[a], P[b]))  # the model's z runs along the limb, its y is the stick side
    y = unit(flat(front, z))
    at, axes = add(P[a], sub(P[b], P[a]), T.SITE), (cross(y, z), y, z)
    return [(into(Q[i], sub(at, P[i])), [into(Q[i], v) for v in axes]) for i in (h, a)]


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--skeleton', required=True, nargs='+', help='the first is the one the clip was built on')
    rigs = [Rig(p) for p in ap.parse_args().skeleton]
    clip = T.build(rigs[0])
    turns, m = clip[round(RELEASE*T.FPS)]
    each = [places(r, turns, m['front']) for r in rigs]
    for n, r in enumerate(rigs):
        print(f'\nskeleton {n+1}')
        for i, name in enumerate(('hand', 'arm')):
            off, axes = each[n][i]
            rows = ', '.join('{' + ', '.join(f'{v[k]:.4f}' for v in axes) + '}' for k in range(3))
            print(f"  {name} = {{off = {{{', '.join(f'{v:.4f}' for v in off)}}}, axes = {{{rows}}}}},")
        (off, axes), palm = each[n][0], T.Arm(r, 'r')
        print(f'  palm {100*length(sub(palm.palm, off)):.1f} cm from the middle of the loop, stick side towards it {dot(unit(sub(palm.palm, off)), axes[1]):.2f}')
        P, Q = r.pose({}); rest = rot(Q[r.id('skel_l_upperarm')], each[n][1][1][1])
        print(f'  arms down, the stick faces {rest[0]:.2f} left, {-rest[1]:.2f} front, {rest[2]:.2f} up')
        for f in range(round(1.0*T.FPS), round(RELEASE*T.FPS)+1, 6):
            P, Q = r.pose(clip[f][0]); h = r.id('skel_r_hand')
            c, z = add(P[h], rot(Q[h], off)), rot(Q[h], axes[2])
            S, E, W = (P[r.id(f'skel_l_{b}')] for b in ('upperarm', 'forearm', 'hand'))
            best = None
            for part, p, q in (('upper arm', S, E), ('forearm', E, W)):
                u = unit(sub(q, p)); k = max(0, min(length(sub(q, p)), dot(sub(c, p), u)))
                d = length(sub(c, add(p, u, k)))
                if best is None or d < best[1]: best = part, d, math.degrees(math.acos(min(1, abs(dot(z, u)))))
            print(f'  {f/T.FPS:.1f} s: {best[1]*100:4.1f} cm from the {best[0]}, {best[2]:.0f} degrees off it')
