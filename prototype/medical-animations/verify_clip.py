"""Reads the finished .zcd back and compares every bone turn with the movement we meant."""
import argparse, importlib, math, sys
ap = argparse.ArgumentParser(); ap.add_argument('--vise', required=True); ap.add_argument('--skeleton', required=True); ap.add_argument('clip')
ap.add_argument('--movement', default='tourniquet_left_arm'); ap.add_argument('--dict')
a = ap.parse_args(); sys.path.insert(0, a.vise+'/scripts/stream-anim')
import zcd_inspect
from rig import *
T = importlib.import_module(a.movement); DICT = a.dict or T.DICT
r = zcd_inspect.inspect_bytes(open(a.clip, 'rb').read()); assert r['valid'], r['errors']
assert r['dict_name'] == DICT and r['dict_hash'] == joaat(DICT), r['dict_name']
clip, = r['clips']; assert clip['hash'] == joaat(T.CLIP) and abs(clip['duration']-T.SECONDS) < 1e-4
anim, = clip['anims']; got = {}; block, = anim['blocks']
for c in block['channels']:
    t, slot = c['item'] >> 2, c['item'] & 3
    for f in range(anim['frames']):
        v = got.setdefault(t, {}).setdefault(f, [0, 0, 0])
        if c['kind'] == 0: v[:] = c['xyz']
        elif c['kind'] == 2: v[slot] = c['value']
        elif c['kind'] == 4: v[slot] = c['values'][f]
rig = Rig(a.skeleton); want = T.build(rig); names = {joaat(n): n for n in want[0][0]}; worst = 0; hand = 0
assert {t['bone'] for t in anim['tracks']} == set(names), 'an extra root track turns a walking player around'
for f, (turns, m) in enumerate(want):
    read = {}
    for i, t in enumerate(anim['tracks']):
        x, y, z = got[i][f]; q = (x, y, z, math.sqrt(max(0, 1-x*x-y*y-z*z)))
        if t['bone'] in names:
            read[names[t['bone']]] = q
            worst = max(worst, 2*math.degrees(math.acos(min(1, abs(sum(p*s for p, s in zip(q, turns[names[t['bone']]])))))))
    A, B = rig.pose(read)[0], rig.pose(turns)[0]; h = rig.id('skel_r_hand'); hand = max(hand, length(sub(A[h], B[h])))
for t in (2.6, 4.5, 5.7) if a.movement == 'tourniquet_left_arm' else ():
    P = rig.pose(want[round(t*T.FPS)][0])[0]; g = lambda n: P[rig.id(n)]
    print(f"expect in the log at {t} s: {100*length(sub(g('skel_r_finger20'), tuple(v/2 for v in add(g('skel_l_upperarm'), g('skel_l_forearm'))))):.1f} cm")
print(f'read back: worst bone turn {worst:.2f} degrees, worst right-hand place {hand*1000:.1f} mm'); assert worst < 1 and hand < .005
