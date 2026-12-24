"""Searches for an arm position and winding path that are in reach, clear of both arms and the body, and smooth, on every skeleton given."""
import argparse, math, multiprocessing as mp, random, time
from rig import *
import bandage_left_forearm as B
from tourniquet_left_arm import Arm


def seg(p, a, b):
    ab = sub(b, a); k = max(0, min(1, dot(sub(p, a), ab)/dot(ab, ab))); return length(sub(p, add(a, ab, k)))
def between(q, p): return 2*math.degrees(math.acos(min(1, abs(dot(q, p)))))


def cost(rigs, arms, fit, say=False, n=17):
    """One full pass round the arm. Poses come from the first skeleton, as in the game."""
    w = dict(miss=0, bend=0, roll=0, turn=0, hand=9, fore=9, trunk=9, palms=9, ltrunk=9, axis=0, elbow=-9)
    pose = B.Pose(arms[0], fit); prev = None; ends = []; lt = {f'skel_l_{b}': q for b, q in pose.turns.items()}
    for i in range(n):
        s = i/(n-1); k = fit['start']+(fit['end']-fit['start'])*(.15 if i % 2 else .85) if not say else (fit['start']+fit['end'])/2
        rt, m = arms[1].solve(*B.reach(pose, fit, fit['far']+360*s, k))
        w['miss'] = max(w['miss'], m['miss']); w['elbow'] = max(w['elbow'], m['elbow'][2]); w['bend'] = max(w['bend'], m['bend']); w['roll'] = max(w['roll'], abs(m['roll']))
        if prev: w['turn'] = max(w['turn'], max(between(rt[b], prev[b]) for b in rt)*(n-1)/360)  # degrees of joint per degree of path
        prev = rt; turns = lt | {f'skel_r_{b}': q for b, q in rt.items()}
        for r in rigs:
            P, Q = r.pose(turns); p = lambda x: P[r.id(x)]
            E, W, K = p('skel_l_forearm'), p('skel_l_hand'), p('skel_l_finger20')
            hand = [p('skel_r_hand')]+[p(f'skel_r_finger{a}{b}') for a in range(5) for b in (1, 2)]
            e = p('skel_r_forearm'); fore = [add(e, sub(hand[0], e), j/6) for j in range(7)]
            w['hand'] = min(w['hand'], min(seg(q, E, W) for q in hand)); w['fore'] = min(w['fore'], min(seg(q, E, W) for q in fore))
            w['palms'] = min(w['palms'], min(seg(q, W, K) for q in hand+fore))
            trunk = lambda q: math.hypot(q[0]/1.35, q[1]-0.03)
            w['trunk'] = min(w['trunk'], min(trunk(q) for q in hand+fore[1:])); w['ltrunk'] = min(w['ltrunk'], min(trunk(add(E, sub(W, E), j/6)) for j in range(2, 7)))
            if r is rigs[0]: ends.append(rot(inv(Q[r.id('skel_r_hand')]), pose.axis))
    mean = unit(tuple(sum(v[j] for v in (ends[0], ends[-1], ends[n//2])) for j in range(3)))
    w['axis'] = max(math.degrees(math.acos(min(1, abs(dot(v, mean))))) for v in (ends[0], ends[-1], ends[n//2]))  # the roll stays along the arm
    if say: print('left elbow', round(pose.E[2]*100, 1), {k: round(v*(100 if k in ('miss', 'hand', 'fore', 'trunk', 'palms', 'ltrunk', 'elbow') else 1), 1) for k, v in w.items()})
    short = lambda v, want: max(0, want-v)*100
    return (6*w['miss']*100 + .15*max(0, w['bend']-52) + 4*max(0, w['turn']-1.1) + .15*max(0, w['roll']-80) + 2*short(w['hand'], .055) + 2.5*short(w['fore'], .075)
            + 1.5*short(w['trunk'], .15) + short(w['ltrunk'], .2) + short(w['palms'], .05) + .1*max(0, w['axis']-20) + 60*max(0, fit['radius']-.105) + .5*max(0, pose.E[2]-.33)*100 + .3*max(0, w['elbow']-.40)*100)


def near(rnd, f, by):
    g = lambda v, k=1: tuple(x+rnd.gauss(0, by*k) if rnd.random() < .5 else x for x in v)
    n = dict(f); clip = lambda x, a, b: max(a, min(b, x))
    for key in rnd.sample(list(f), rnd.randint(1, 4)):
        v = f[key]
        if key == 'hold': n[key] = g(v, .3)
        elif key == 'elbow': n[key] = g(v)
        elif key in ('poles', 'facing'): n[key] = tuple(g(x, 1.5) for x in v)
        elif key == 'far': n[key] = clip(v+rnd.gauss(0, by*100), -150, -60)
        elif key == 'radius': n[key] = clip(v+rnd.gauss(0, by*.05), .085, .12)
        elif key == 'start': n[key] = clip(v+rnd.gauss(0, by*.3), .62, .84)
    n['end'] = n['start']-.29
    return n


def work(job):
    seed, paths, seconds, start, wide = job; rnd = random.Random(seed); end = time.time()+seconds
    rigs = [Rig(p) for p in paths]; arms = Arm(rigs[0], 'l'), Arm(rigs[0], 'r')
    first = [near(rnd, near(rnd, start, wide), wide) if i else start for i in range(20)]
    f = min(first, key=lambda x: cost(rigs, arms, x, n=9)); best = cost(rigs, arms, f); by = .2
    while time.time() < end:
        x = near(rnd, f, by); c = cost(rigs, arms, x)
        if c < best: best, f, by = c, x, min(.3, by*1.4)
        else: by = by*.98 if by > .01 else .2
    return best, f


if __name__ == '__main__':
    ap = argparse.ArgumentParser(description=__doc__); ap.add_argument('--skeleton', required=True, nargs='+'); ap.add_argument('--seconds', type=float, default=40)
    ap.add_argument('--start', help='a FIT to begin from'); ap.add_argument('--wide', type=float, default=.4, help='how far to stray from it at first'); ap.add_argument('--workers', type=int, default=max(1, min(12, mp.cpu_count()//2)))
    a = ap.parse_args(); n = a.workers
    with mp.Pool(n) as pool: got = sorted(pool.map(work, [(i, a.skeleton, a.seconds, (eval(a.start) if a.start else B.FIT), a.wide) for i in range(n)]), key=lambda x: x[0])
    rigs = [Rig(p) for p in a.skeleton]; arms = Arm(rigs[0], 'l'), Arm(rigs[0], 'r')
    r3 = lambda v: tuple(r3(x) for x in v) if isinstance(v, tuple) else round(v, 3)
    for c, f in got[:4]: print(round(c, 2), {k: r3(v) for k, v in f.items()}); cost(rigs, arms, f, True, 49)
