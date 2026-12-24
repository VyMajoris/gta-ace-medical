"""Twelve seconds: hold the left forearm across the front, wind a roll around it three times, press it down.

One hand cannot carry the roll all the way round, because its own forearm would have to pass through the
other. So it works as people do: over the top to the hidden side, leave the roll there, come back empty,
reach underneath and bring the roll round again.

Angles round the forearm: 0 is on top, 90 at the front, 180 underneath. FAR and FAR+360 are the same
place on the hidden side, reached over the top and from underneath.
"""
import argparse, json, math, pathlib
from rig import *
from tourniquet_left_arm import Arm, track, fingers, scale, clip_spec, FPS

SECONDS = 12.0
DICT, CLIP = 'ace_medical_bandage', 'wrap_left_forearm'
STEPS = [(0.0, 'reach'), (1.5, 'hold the end'), (2.1, 'wind'), (9.1, 'tuck in'), (9.9, 'press'), (11.0, 'lower')]
# start, end, from, to, whether the hand carries the roll. None is the hidden side.
PARTS = [(2.1, 2.9, 90, 'over', True), (2.9, 3.85, 'over', 'under', False), (3.85, 5.15, 'under', 'over', True), (5.15, 6.1, 'over', 'under', False),
         (6.1, 7.4, 'under', 'over', True), (7.4, 8.35, 'over', 'under', False), (8.35, 9.1, 'under', 60, True)]
# Found by search_bandage.py. hold: the left palm. elbow, poles: which way the elbows point.
# far: the hidden side's angle. facing: where the right palm looks (up, front, towards the wrist) at five angles from over to under.
FIT = {'hold': (-0.048, -0.233, 0.325), 'elbow': (0.9, -0.621, -0.029), 'far': -133.0, 'radius': 0.113, 'start': 0.84, 'end': 0.55,
       'poles': ((-1.091, -0.281, -0.017), (-1.403, -0.021, -0.269), (-0.359, 0.1, -0.151)),
       'facing': ((-0.578, 1.085, 0.111), (-0.279, 1.075, -0.239), (-0.863, -0.158, 0.136), (0.336, -0.848, -0.041), (0.588, -0.686, 0.275))}

FOUND_ON = (0.1861, 0.0380, 0.4514), 0.5583  # the left shoulder and arm length of the male skeleton, which FIT was found on


def soft(k): return k*k*(3-2*k)


def spread(values, k):
    """A smooth path through evenly spaced vectors, k from 0 to 1."""
    n = len(values)-1; i = min(n-1, int(k*n)); s = k*n-i
    v = lambda j: values[max(0, min(n, j))]
    return tuple(.5*((2*b)+(c-a)*s+(2*a-5*b+4*c-d)*s*s+(3*b-a-3*c+d)*s**3) for a, b, c, d in zip(v(i-1), v(i), v(i+1), v(i+2)))


def at_angle(fit, a):
    return {'over': fit['far'], 'under': fit['far']+360}.get(a, a)


def winding(fit, t):
    """(the hand's angle, carrying, turns laid so far, how far through an empty return)"""
    laid = 0; whole = 0
    for a, b, x, y, carry in PARTS:
        if carry: whole += at_angle(fit, x)-at_angle(fit, y)
    for a, b, x, y, carry in PARTS:
        x, y = at_angle(fit, x), at_angle(fit, y)
        if t <= b or (a, b) == PARTS[-1][:2]:
            k = soft(max(0, min(1, (t-a)/(b-a))))
            return x+(y-x)*k, carry, (laid+((x-y)*k if carry else 0))/whole, 0 if carry else math.sin(math.pi*k)
        if carry: laid += x-y


class Pose:
    """The left arm held still, and places round its forearm."""
    def __init__(self, L, fit):
        size = (L.upper+L.fore)/FOUND_ON[1]  # the same pose on a body of another size
        self.hold = add(L.shoulder, sub(fit['hold'], FOUND_ON[0]), size)
        self.turns, m = L.solve(self.hold, (-0.1, 0.45, -0.9), fit['elbow'])
        self.E, self.W = m['elbow'], m['wrist']; self.axis = unit(sub(self.W, self.E))
        self.top = unit(flat((0, 0, 1), self.axis))
        out = cross(self.axis, self.top); self.front = out if out[1] < 0 else scale(out, -1)
    def at(self, k, angle, r):
        a = math.radians(angle)
        return add(add(add(self.E, sub(self.W, self.E), k), self.top, r*math.cos(a)), self.front, r*math.sin(a))
    def way(self, v): return add(add(scale(self.top, v[0]), self.front, v[1]), self.axis, v[2])


def reach(pose, fit, angle, k, out=0.0):
    """Right palm, facing and elbow direction at an angle round the forearm."""
    s = max(0, min(1, (angle-fit['far'])/360))
    return pose.at(k, angle, fit['radius']+out), unit(pose.way(spread(fit['facing'], s))), spread(fit['poles'], s)


def frame(rig, L, R, t, fit=None):
    fit = fit or FIT; pose = Pose(L, fit)
    lp = track([(0, (0.33, -0.17, 0.04)), (1.2, pose.hold), (11.0, pose.hold), (12, (0.33, -0.17, 0.04))], t)
    ln = track([(0, (-1.0, 0.1, 0.0)), (1.2, (-0.1, 0.45, -0.9)), (11.0, (-0.1, 0.45, -0.9)), (12, (-1.0, 0.1, 0.0))], t)
    le = track([(0, (0.55, 0.25, -0.8)), (1.2, fit['elbow']), (11.0, fit['elbow']), (12, (0.55, 0.25, -0.8))], t)
    lt, lm = L.solve(lp, ln, le)
    S, E = fit['start'], fit['end']; angle, carry, laid, empty = winding(fit, t)
    here = lambda a, k, out=0.0: reach(pose, fit, a, k, out)
    rp, rn, pole = here(angle, S+(E-S)*laid, 0.02*empty)
    if t < 2.1:
        p, n, q = here(90, S)
        rp = track([(0, (-0.27, -0.13, 0.02)), (0.45, (-0.25, -0.17, 0.03)), (1.5, p)], t)
        rn = track([(0.45, (1.0, 0.1, 0.0)), (1.5, n)], t); pole = track([(0.45, (-0.35, 0.9, -0.3)), (1.5, q)], t)
    elif t > 9.1:
        p, n, q = here(60, E); _, n0, q0 = here(20, E); on = lambda k, r: pose.at(k, 20, r); mid = (S+E)/2
        rp = track([(9.1, p), (9.5, pose.at(E, 45, 0.105)), (9.9, on(E, 0.088)), (10.25, on(mid, 0.080)), (10.9, on(S, 0.080)),
                    (11.35, (-0.18, -0.34, 0.17)), (12, (-0.29, -0.17, 0.02))], t)
        rn = track([(9.1, n), (9.9, n0), (10.9, n0), (12, (1.0, 0.1, 0.0))], t); pole = track([(9.1, q), (9.9, q0), (10.9, q0), (12, (-0.35, 0.9, -0.3))], t)
    rt, rm = R.solve(rp, unit(rn), pole)
    turns = {f'skel_l_{b}': q for b, q in lt.items()} | {f'skel_r_{b}': q for b, q in rt.items()}
    for s in 'lr': turns[f'skel_{s}_clavicle'] = rig.bones[rig.id(f'skel_{s}_clavicle')][1]
    grip = track([(0, 0.15), (0.3, 0.0), (0.5, 0.62), (9.1, 0.62), (9.5, 0.3), (9.9, 0.12), (10.9, 0.12), (12, 0.15)], t) - 0.4*empty
    turns |= fingers(rig, 'l', track([(0, 0.15), (1.2, 0.35), (11, 0.35), (12, 0.15)], t), 0.4) | fingers(rig, 'r', grip, 0.3+grip*0.7)
    return turns, dict(site=pose.at((S+E)/2, 0, 0), axis=pose.axis, front=pose.front, target=rp, L=lm, R=rm, laid=laid, carry=carry)


def build(rig):
    L, R = Arm(rig, 'l'), Arm(rig, 'r')
    return [frame(rig, L, R, i/FPS) for i in range(round(FPS*SECONDS)+1)]


def spec(frames, body): return clip_spec(f'{DICT}_{body}', CLIP, frames)


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument('--skeleton', required=True, help='ambient_malebody.#ft or ambient_femalebody.#ft extracted from your own game')
    ap.add_argument('--body', required=True, choices=('m', 'f'), help='each body has its own clip, because the hand must meet the arm')
    ap.add_argument('--out', required=True)
    a = ap.parse_args()
    pathlib.Path(a.out).write_text(json.dumps(spec(build(Rig(a.skeleton)), a.body)))
    print(a.out)
