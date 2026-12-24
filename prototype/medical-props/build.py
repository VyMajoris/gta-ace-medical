"""Convert the tourniquets or the bandage with VISE 0.9.8's stream-prop. Writes to OUT only, never to the game.

python build.py --vise VISE_SOURCE --donor DONOR_FOLDER --out OUT [--item bandage]

The converter copies the donor's small bounds into the archetype, so a larger model could be
culled while still in view. This rewrites those bounds from our mesh and checks the result.
"""
import argparse, math, os, struct, subprocess, sys
import bandage, tourniquet

ap = argparse.ArgumentParser()
for x in ('vise', 'donor', 'out'): ap.add_argument('--' + x, required=True)
ap.add_argument('--item', choices=('tourniquet', 'bandage'), default='tourniquet')
a = ap.parse_args()
tool = os.path.join(a.vise, 'scripts', 'stream-prop')
sys.path.insert(0, tool)
import map_types, mesh, rsc8, stream_prop, zdr
from rhash import joaat

ITEMS = {  # charcoal, near black, amber, white / near white, light grey, white
    'tourniquet': (tourniquet, tourniquet.VARIANTS, dict(strap='0,3', hard='4,1', grip='1,4', label='2,4')),
    'bandage': (bandage, bandage.NAMES, dict(cloth='0,1', edge='0,0', tape='2,4')),
}
shape, names, colours = ITEMS[a.item]
src = os.path.join(a.out, 'obj')
shape.write(src)
donor = os.path.join(a.donor, 'Prop_Am_Camera_Action_01a.#dr')
typ = os.path.join(a.donor, 'am_electronics.#typ')
for v in names:
    name = f'ace_{a.item}_{v}'
    near, far = (os.path.join(src, f'{a.item}_{v}{x}.obj') for x in ('', '_far'))
    used = {l.split()[1] for p in (near, far) for l in open(p) if l.startswith('usemtl')}
    subprocess.run([sys.executable, '-I', os.path.join(tool, 'stream_prop.py'), '--obj', near, '--lod-obj', far,
                    '--name', name, '--out', a.out, '--donor-dr', donor, '--donor-typ', typ, '--palette', *(f'{m}={c}' for m, c in colours.items() if m in used)], check=True, stdout=subprocess.DEVNULL)
    m = mesh.read_obj(near)
    lo, hi = m.bounds()
    mid = [(x + y) / 2 for x, y in zip(lo, hi)]
    radius = max(math.dist(p, mid) for p in m.pos)

    meta = map_types.Meta(map_types.make(open(typ, 'rb').read(), stream_prop.DEFAULT_MODEL, name))
    _, ptrs = map_types._archetypes(meta)
    at = meta.where(ptrs[0])
    field = lambda f: at + meta.field('CBaseArchetypeDef', f)
    old = struct.unpack_from('<3f', meta.s, field('bbMin')) + struct.unpack_from('<3f', meta.s, field('bbMax'))
    assert all(-.2 < x < .2 for x in old) and all(old[i] < old[i + 3] for i in range(3)), f'unexpected donor bounds {old}'
    for f, value in (('bbMin', lo), ('bbMax', hi), ('bsCentre', mid)): struct.pack_into('<3f', meta.s, field(f), *value)
    struct.pack_into('<f', meta.s, field('bsRadius'), radius)
    path = os.path.join(a.out, 'addon', name + '.ztyp')
    with open(path, 'wb') as h: h.write(map_types.resource(bytes(meta.s), *stream_prop.DEFAULT_TYP_FLAGS))

    # Read both files back.
    back = map_types.Meta(open(path, 'rb').read()[16:])  # after the 16-byte RSC8 header
    _, p = map_types._archetypes(back)
    b = back.where(p[0])
    assert len(p) == 1 and back.u32(b + back.field('CBaseArchetypeDef', 'name')) == joaat(name)
    got = struct.unpack_from('<3f', back.s, b + back.field('CBaseArchetypeDef', 'bbMax'))
    assert all(abs(x - y) < 1e-5 for x, y in zip(got, hi))
    raw = open(os.path.join(a.out, 'addon', name + '.zdr'), 'rb').read()
    res = zdr.Resource(raw[16:], struct.unpack_from('<I', raw, 8)[0] & rsc8.SYSTEM_SIZE_MASK)
    dr = zdr.Drawable(res)
    # the index header counts the triangles of each geometry
    tris = sum(zdr.clusters(res, g)[0][2] for model in dr.lods[0] for g in model.geometries)
    assert tris >= len(m.tris), f'{tris} of {len(m.tris)} triangles in the model'
    assert all(abs(x - y) < 1e-3 for x, y in zip(tuple(dr.bmin) + tuple(dr.bmax), lo + hi)), 'model bounds differ from the mesh'
    print(f'{name}: {len(m.tris)} triangles, radius {radius * 100:.1f} cm, donor bounds were {[round(x * 100, 1) for x in old]} cm, '
          f'{os.path.getsize(os.path.join(a.out, "addon", name + ".zdr"))} byte model')
