"""Where the bandage roll and the three wraps sit on each body, for ace_animation_test.luau.

The roll stays in the palm while the hand carries it, and rests on the forearm's hidden side while the
hand goes round to the other side. Prints every place in its bone's own frame, then checks the roll's path.
"""
import argparse, math
from rig import *
import bandage_left_forearm as B
from carry import into, turn
from tourniquet_left_arm import Arm

SPACING = 0.025                 # between the wraps, as in bandage.py
LEFT = [(p[1], n[1]) for p, n in zip(B.PARTS, B.PARTS[1:]) if p[4] and not n[4]]  # (left behind, picked up)


def lua(name, bone, off, axes):
    rows = ', '.join('{' + ', '.join(f'{v[k]:.4f}' for v in axes) + '}' for k in range(3))
    return f"        {name} = {{bone = \"{bone}\", off = {{{', '.join(f'{v:.4f}' for v in off)}}}, axes = {{{rows}}}}},"


def limb(P, r): return P[r.id('skel_l_forearm')], P[r.id('skel_l_hand')]


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--skeleton', required=True, nargs='+')
    for n, path in enumerate(ap.parse_args().skeleton):
        r = Rig(path); clip = B.build(r); pose = B.Pose(Arm(r, 'l'), B.FIT)
        h, f = r.id('skel_r_hand'), r.id('skel_l_forearm'); palm = Arm(r, 'r').palm
        # The roll lies along the arm on average over one pass.
        z = unit(tuple(sum(v) for v in zip(*(into(r.pose(clip[i][0])[1][h], pose.axis) for i in range(round(3.85*B.FPS), round(5.15*B.FPS)+1)))))
        y = unit(flat((0, 0, 1) if abs(z[2]) < .9 else (0, 1, 0), z)); grip = (palm, (cross(y, z), y, z))
        def held(t):
            P, Q = r.pose(clip[round(t*B.FPS)][0]); return P, Q, add(P[h], rot(Q[h], grip[0])), [rot(Q[h], v) for v in grip[1]]
        out = [lua('roll', 'skel_r_hand', *grip)]; jumps = []
        for i, (a, b) in enumerate(LEFT):
            P, Q, c, ax = held(a); out.append(lua(f'left{i+1}', 'skel_l_forearm', into(Q[f], sub(c, P[f])), [into(Q[f], v) for v in ax]))
            jumps.append(length(sub(held(b)[2], c)))
        P, Q = r.pose(clip[round(5*B.FPS)][0]); E, W = limb(P, r); up = unit(sub(E, W)); face = unit(flat(add(pose.top, pose.front), up))
        for i in range(3):
            c = add(add(E, sub(W, E), (B.FIT['start']+B.FIT['end'])/2), up, (i-1)*SPACING)
            out.append(lua(f'wrap{i+1}', 'skel_l_forearm', into(Q[f], sub(c, P[f])), [into(Q[f], v) for v in (cross(face, up), face, up)]))
        gap, tilt = [], []
        for t in range(round(2.1*B.FPS), round(9.1*B.FPS)+1):
            if not B.winding(B.FIT, t/B.FPS)[1]: continue
            P, Q, c, ax = held(t/B.FPS); E, W = limb(P, r); u = unit(sub(W, E)); k = dot(sub(c, E), u)
            gap.append(length(sub(c, add(E, u, k)))); tilt.append(math.degrees(math.acos(min(1, abs(dot(ax[2], u))))))
        print(f'    -- skeleton {n+1}: the middle of the roll is {min(gap)*100:.1f} to {max(gap)*100:.1f} cm from the middle of the arm, at most {max(tilt):.0f} degrees off it, picked up within {max(jumps)*100:.1f} cm')
        print('\n'.join(out))
