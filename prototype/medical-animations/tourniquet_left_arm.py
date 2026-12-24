"""Seven seconds: raise the left arm, slide the loop up it, pull the strap, turn the stick, secure it.

The right palm follows a path given relative to the left arm. Both arms are solved
from the bones' real lengths, so the hand meets the arm by construction.
"""
import argparse, json, math, pathlib
from rig import *

FPS, SECONDS = 30, 7.0
DICT, CLIP = 'ace_medical_tourniquet', 'apply_left_arm'
# Where the F11 tourniquet sits: 0 is the shoulder, 1 the elbow.
SITE = 0.50
STEPS = [(0.0, 'reach'), (1.0, 'slide on'), (2.6, 'pull the strap'), (3.8, 'turn the stick'), (5.7, 'secure'), (6.1, 'done')]


def ease(t): return t*t*t*(t*(t*6-15)+10)


def track(keys, t):
    """Keyed value at t: still at every key, smooth between."""
    if t <= keys[0][0]:
        return keys[0][1]
    for (a, p), (b, q) in zip(keys, keys[1:]):
        if t <= b:
            k = ease((t-a)/(b-a))
            return tuple(x+(y-x)*k for x, y in zip(p, q)) if isinstance(p, tuple) else p+(q-p)*k
    return keys[-1][1]


class Arm:
    def __init__(self, rig, side):
        self.s, self.rig = side, rig
        P, Q = rig.pose({})
        n = lambda b: rig.id(f'skel_{side}_{b}')
        self.shoulder, self.frame = P[n('upperarm')], Q[n('clavicle')]
        self.upper = length(rig.bones[n('forearm')][2])
        self.fore = length(rig.bones[n('hand')][2])
        h = n('hand')
        local = lambda b: rot(inv(Q[h]), sub(P[n(b)], P[h]))
        knuckles = [local(f'finger{f}0') for f in (1, 2, 3, 4)]
        self.fingers = unit(add(local('finger21'), knuckles[1], 0))
        curl = sub(local('finger23'), local('finger21'))
        self.normal = unit(flat(curl, self.fingers))  # out of the palm
        self.palm = add(scale(self.fingers, 0.085), self.normal, 0.03)

    def solve(self, palm, facing, pole, bend_limit=55):
        """palm: where its centre goes. facing: where the palm looks. pole: where the elbow goes."""
        facing, wrist = unit(facing), add(palm, facing, -0.03)
        for _ in range(12):
            reach = sub(wrist, self.shoulder)
            d = min(length(reach), (self.upper+self.fore)*0.985)
            along = unit(reach)
            a = (self.upper**2 - self.fore**2 + d*d)/(2*d)
            side = unit(flat(pole, along))
            elbow = add(add(self.shoulder, along, a), side, math.sqrt(max(self.upper**2-a*a, 0)))
            end = add(self.shoulder, along, d)
            u, f = unit(sub(elbow, self.shoulder)), unit(sub(end, elbow))
            # The fingers follow the forearm as far as the palm allows.
            lean = math.degrees(math.asin(max(-1, min(1, dot(f, facing)))))
            n = facing
            if abs(lean) > bend_limit:
                n = rot(axis_quat(cross(f, facing), (abs(lean)-bend_limit)*(1 if lean > 0 else -1)), facing)
            g = unit(flat(f, n))
            want = from_axes(g, n, cross(g, n))
            have = from_axes(self.fingers, self.normal, cross(self.fingers, self.normal))
            hand = mul(want, inv(have))
            wrist = sub(palm, rot(hand, self.palm))
        hinge = unit(cross(u, f))
        upper = from_axes(u, cross(hinge, u), hinge)
        fore = from_axes(f, cross(hinge, f), hinge)
        got = add(end, rot(hand, self.palm))
        local = mul(inv(fore), hand)
        # Share the wrist's roll with the forearm, as a real arm does.
        roll = math.degrees(2*math.atan2(local[0], local[3]))
        roll = (roll+180) % 360 - 180
        fore = mul(fore, axis_quat((1, 0, 0), roll*0.5))
        return {'upperarm': mul(inv(self.frame), upper), 'forearm': mul(inv(upper), fore),
                'hand': mul(inv(fore), hand)}, dict(elbow=elbow, wrist=end, miss=length(sub(got, palm)), roll=roll,
                bend=math.degrees(math.acos(max(-1, min(1, dot(rot(hand, (1, 0, 0)), f))))),
                flex=math.degrees(math.acos(max(-1, min(1, dot(u, f))))))


def scale(v, k): return tuple(p*k for p in v)


def fingers(rig, side, grip, thumb):
    out = {}
    for f in range(5):
        for j in range(3) if f == 0 else (1, 2, 3):
            name = f'skel_{side}_finger{f}{j}'
            turn = (thumb*(6, 16, 22)[j]) if f == 0 else grip*(0, 48, 52, 32)[j]
            out[name] = mul(rig.bones[rig.id(name)][1], axis_quat((0, 0, 1), -turn))
    return out


def frame(rig, L, R, t):
    # Left hand: up in front of the belly, thumb up, held still while it is worked on.
    lp = track([(0, (0.33, -0.17, 0.04)), (1.0, (0.20, -0.42, 0.20)), (6.1, (0.20, -0.42, 0.20)), (7, (0.33, -0.17, 0.04))], t)
    pull = track([(2.6, 0.0), (3.2, 1.0), (3.45, 1.0), (3.8, 0.0)], t)
    lp = add(lp, (0.0, -0.012, 0.012), pull)  # it braces against the pull
    ln = track([(0, (-1.0, 0.1, 0.0)), (1.0, (-0.75, 0.35, -0.25)), (6.1, (-0.75, 0.35, -0.25)), (7, (-1.0, 0.1, 0.0))], t)
    lt, lm = L.solve(lp, ln, (0.55, 0.25, -0.8))
    S, E, W = L.shoulder, lm['elbow'], lm['wrist']
    axis, fa = unit(sub(E, S)), unit(sub(W, E))
    site = add(S, sub(E, S), SITE)
    front = unit(flat((0.25, -1.0, 0.1), axis))  # the side of the arm the right hand can work on
    ffront = unit(flat((-0.25, -1.0, 0.45), fa))
    side = cross(axis, front)
    # Right palm: pocket, left hand, up the forearm, over the elbow, to the site.
    at_site = add(site, front, 0.075)
    path = [(0.0, (-0.27, -0.13, 0.02)), (0.45, (-0.25, -0.17, 0.03)), (1.25, add(add(W, fa, 0.07), ffront, 0.10)),
            (1.8, add(add(E, fa, 0.10), ffront, 0.085)), (2.2, add(add(E, axis, -0.05), front, 0.09)), (2.6, at_site),
            (3.2, add(at_site, unit((-0.75, -0.55, -0.1)), 0.17)), (3.45, add(at_site, unit((-0.75, -0.55, -0.1)), 0.17)),
            (3.8, at_site), (6.05, at_site), (6.55, (-0.20, -0.38, 0.16)), (7.0, (-0.29, -0.17, 0.02))]
    rp = track(path, t)
    # Three turns of the stick, about the line out of the arm.
    turn = track([(3.8, 0.0), (5.7, 3*2*math.pi)], t) if 3.8 < t < 5.7 else 0.0
    wide = 0.028*min(1, max(0, (t-3.8)/0.3), max(0, (5.7-t)/0.3)) if 3.8 < t < 5.7 else 0.0
    rp = add(add(rp, axis, wide*math.cos(turn)), side, wide*math.sin(turn))
    press = track([(5.7, 0.0), (5.85, 1.0), (6.05, 0.0)], t)
    rp = add(rp, front, -0.012*press)
    rn = track([(0.0, (1.0, 0.1, 0.0)), (0.45, (1.0, 0.1, 0.0)), (1.25, scale(ffront, -1)), (1.8, scale(ffront, -1)),
                (2.4, scale(front, -1)), (6.05, scale(front, -1)), (7.0, (1.0, 0.1, 0.0))], t)
    rn = add(add(unit(rn), axis, 6*wide*math.cos(turn)), side, 6*wide*math.sin(turn))
    pole = track([(0.45, (-0.35, 0.9, -0.3)), (1.25, (-0.75, -0.1, -0.65)), (6.05, (-0.75, -0.1, -0.65)), (7.0, (-0.35, 0.9, -0.3))], t)
    rt, rm = R.solve(rp, rn, pole)
    turns = {f'skel_l_{b}': q for b, q in lt.items()} | {f'skel_r_{b}': q for b, q in rt.items()}
    for s in 'lr':
        turns[f'skel_{s}_clavicle'] = rig.bones[rig.id(f'skel_{s}_clavicle')][1]
    grip = track([(0, 0.15), (0.3, 0.0), (0.5, 0.75), (2.5, 0.75), (2.65, 0.9), (3.5, 0.95), (3.8, 0.6), (5.7, 0.6), (5.9, 0.2), (7, 0.15)], t)
    turns |= fingers(rig, 'l', track([(0, 0.15), (1, 0.55), (6.1, 0.55), (7, 0.15)], t), 0.5) | fingers(rig, 'r', grip, 0.3+grip*0.7)
    return turns, dict(site=site, axis=axis, front=front, target=rp, L=lm, R=rm)


def build(rig):
    L, R = Arm(rig, 'l'), Arm(rig, 'r')
    n = round(FPS*SECONDS)+1
    return [frame(rig, L, R, i/FPS) for i in range(n)]


# 'native' stops VISE's writer adding a root track, which turns a walking player around.
def clip_spec(name, clip, frames):
    return {'dict': name, 'fps': FPS, 'clips': [{'name': clip, 'root_space': 'native', 'frames': len(frames), 'tracks': [
        {'bone': b, 'kind': 'boneRotation', 'keyframes': [[round(v, 6) for v in f[0][b]] for f in frames]}
        for b in frames[0][0]]}]}


def spec(frames): return clip_spec(DICT, CLIP, frames)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--skeleton', required=True, help='ambient_malebody.#ft extracted from your own game')
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    pathlib.Path(a.out).write_text(json.dumps(spec(build(Rig(a.skeleton)))))
    print(a.out)
