"""Measures the movement on a skeleton and draws it from the front and the character's left."""
import argparse, math
from PIL import Image, ImageDraw
from rig import *
import importlib, tourniquet_left_arm

ap = argparse.ArgumentParser(); ap.add_argument('--skeleton', required=True); ap.add_argument('--second'); ap.add_argument('--sheet'); ap.add_argument('--gif')
ap.add_argument('--movement', default='tourniquet_left_arm')
a = ap.parse_args(); T = importlib.import_module(a.movement); WRAP = a.movement.startswith('bandage')
rig = Rig(a.skeleton); frames = T.build(rig)
AB = [(s, b) for s in 'lr' for b in ('upperarm', 'forearm', 'hand')]


def palm(P, Q, arm): i = arm.rig.id(f'skel_{arm.s}_hand'); return add(P[i], rot(Q[i], arm.palm))
def seg(p, a, b):
    ab = sub(b, a); k = max(0, min(1, dot(sub(p, a), ab)/dot(ab, ab))); return length(sub(p, add(a, ab, k)))


def measure(rig, frames, label):
    L, R = tourniquet_left_arm.Arm(rig, 'l'), tourniquet_left_arm.Arm(rig, 'r'); worst = {}
    def note(k, v, t, big=True):
        if k not in worst or (v > worst[k][0]) == big: worst[k] = (v, t)
    prev = None
    for i, (turns, m) in enumerate(frames):
        t = i/T.FPS; P, Q = rig.pose(turns); p = lambda n: P[rig.id(n)]
        pr = palm(P, Q, R); up = (p('skel_l_upperarm'), p('skel_l_forearm'))
        if WRAP:
            hand = [P[i] for n, i in ((n, rig.id(n)) for n in turns) if n.startswith(('skel_r_hand', 'skel_r_finger'))]
            if 1.5 <= t <= 11:
                note('right hand bones to left forearm, cm, closest', 100*min(seg(q, up[1], p('skel_l_hand')) for q in hand), t, False)
                note('right hand bones to trunk centre, cm, closest', 100*min(math.hypot(q[0]/1.35, q[1]-0.03) for q in hand), t, False)
                note('right forearm to left forearm, cm, closest', 100*min(seg(add(p('skel_r_forearm'), sub(p('skel_r_hand'), p('skel_r_forearm')), k/12), up[1], p('skel_l_hand')) for k in range(13)), t, False)
        else: site = add(up[0], sub(up[1], up[0]), T.SITE)
        if not WRAP and 3.8 <= t <= 6.0: note('palm to tourniquet, cm, furthest', length(sub(pr, site))*100, t)
        if 1.3 <= t <= 6.0 and not WRAP: note('palm to left arm, cm, closest', 100*min(seg(pr, *up), seg(pr, up[1], p('skel_l_hand'))), t, False)
        for s in 'lr':
            e, w, h = p(f'skel_{s}_forearm'), p(f'skel_{s}_hand'), palm(P, Q, L if s == 'l' else R)
            for k in range(13):
                q = add(e, sub(w, e), k/12)
                if -0.05 < q[2] < 0.5: note(f'{s} forearm to trunk centre, cm, closest', 100*math.hypot(q[0]/1.35, q[1]-0.03), t, False)
            if i: note(f'{s} palm speed, m/s, fastest', length(sub(h, prev[s]))*T.FPS, t)
            for k in ('miss', 'bend', 'roll', 'flex'): note(f'{s} {k}', abs(m[s.upper()][k])*(100 if k == 'miss' else 1), t)
        prev = {'l': palm(P, Q, L), 'r': pr}
        if i:
            for n, q in turns.items(): note('turn per frame, degrees, largest', 2*math.degrees(math.acos(min(1, abs(sum(x*y for x, y in zip(q, frames[i-1][0][n])))))), t)
    print(label)
    for k, (v, t) in worst.items(): print(f'  {k}: {v:.1f} at {t:.1f} s')


measure(rig, frames, 'first skeleton')
if a.second: measure(Rig(a.second), frames, 'second skeleton, same clip')

BODY = [('skel_pelvis', 'skel_spine3', 15), ('skel_spine3', 'skel_spine6', 15), ('skel_neck0', 'skel_head', 6)]
def draw(turns, m, W=230, H=300, title=''):
    im = Image.new('RGB', (W*2, H), '#f4f3ef'); d = ImageDraw.Draw(im); P, Q = rig.pose(turns)
    for v in (0, 1):
        # 0: from the front, their left on our right. 1: from their left, front toward our left.
        eye = (lambda p: (p[0], -p[1], p[2])) if v == 0 else (lambda p: (p[1], p[0], p[2]))
        pt = lambda p: (W*v+W/2+(eye(p)[0]+(0 if v == 0 else 0.13))*270, 215-p[2]*270)
        items = []
        def cap(p, q, w, c): items.append(((eye(p)[1]+eye(q)[1])/2, p, q, w*2.7, c))
        for x, y, w in BODY: cap(P[rig.id(x)], P[rig.id(y)], w*1.6 if v == 0 and w > 10 else w*1.3, '#c9c4b8')
        cap(P[rig.id('skel_l_clavicle')], P[rig.id('skel_l_upperarm')], 9, '#c9c4b8'); cap(P[rig.id('skel_r_clavicle')], P[rig.id('skel_r_upperarm')], 9, '#c9c4b8')
        for s, c, k in (('l', '#6d8fb0', '#4d6f90'), ('r', '#d08a5a', '#a8622f')):
            b = [P[rig.id(f'skel_{s}_{n}')] for n in ('upperarm', 'forearm', 'hand')]
            cap(b[0], b[1], 9, c); cap(b[1], b[2], 7, c)
            for f in range(5):
                pts = [b[2]]+[P[rig.id(f'skel_{s}_finger{f}{j}')] for j in range(3 if f == 0 else 4)]
                for x, y in zip(pts, pts[1:]): cap(x, y, 1.8, k)
        cap(add(m['site'], m['axis'], -.04 if WRAP else -.02), add(m['site'], m['axis'], .04 if WRAP else .02), 11.5, '#e9e6dc' if WRAP else '#30343a')
        for _, p, q, w, c in sorted(items, key=lambda i: i[0]):
            x, y = pt(p), pt(q); d.line([x, y], fill=c, width=max(1, int(w)))
            for z in (x, y): d.ellipse([z[0]-w/2, z[1]-w/2, z[0]+w/2, z[1]+w/2], fill=c)
    d.text((8, 6), title, fill='#222'); return im


name = lambda t: [n for s, n in T.STEPS if s <= t+1e-6][-1]
if a.sheet:
    ts = [0.45, 1.6, 2.9, 3.4, 3.85, 4.5, 9.9, 10.6] if WRAP else [0.45, 1.25, 1.8, 2.6, 3.3, 4.3, 5.8, 6.6]
    out = Image.new('RGB', (460*2, 300*4))
    for i, t in enumerate(ts): out.paste(draw(*frames[round(t*T.FPS)], title=f'{t:.1f} s  {name(t)}'), (460*(i % 2), 300*(i//2)))
    out.save(a.sheet)
if a.gif:
    g = [draw(*f, title=f'{i/T.FPS:.1f} s  {name(i/T.FPS)}') for i, f in enumerate(frames)][::2]
    g[0].save(a.gif, save_all=True, append_images=g[1:], duration=67, loop=0)
