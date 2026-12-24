"""Shaded picture of OBJ files: python preview.py OUT.png a.obj b.obj ... Colours approximate the game's chart."""
import sys, numpy as np
from PIL import Image
COL = dict(strap=(62, 66, 70), hard=(24, 25, 28), grip=(232, 150, 40), label=(238, 238, 234), cloth=(226, 224, 214), edge=(176, 176, 172), tape=(246, 246, 246))
def load(path):
    v, n, tri, mat, cur = [], [], [], [], None
    for l in open(path):
        p = l.split()
        if p[0] == 'v': v.append([float(x) for x in p[1:]])
        elif p[0] == 'vn': n.append([float(x) for x in p[1:]])
        elif p[0] == 'usemtl': cur = p[1]
        elif p[0] == 'f':
            i = [int(c.split('/')[0]) - 1 for c in p[1:]]
            for k in range(1, len(i) - 1): tri.append((i[0], i[k], i[k+1])); mat.append(cur)
    return np.array(v), np.array(n), tri, mat
def render(path, yaw, pitch, scale, W=760, H=640, ss=2):
    v, n, tri, mat = load(path); W *= ss; H *= ss; scale *= ss
    y, p = np.radians([yaw, pitch])
    # Camera looks along -depth; screen x right, z up.
    right = np.array([np.cos(y), np.sin(y), 0]); fwd = np.array([-np.sin(y)*np.cos(p), np.cos(y)*np.cos(p), np.sin(p)]); up = np.cross(fwd, right)
    if up[2] < 0: right = -right
    up = np.cross(right, -fwd); up = up if up[2] > 0 else -up
    mid = (v.max(0) + v.min(0)) / 2; q = v - mid
    sx, sy, d = W/2 + q @ right * scale, H/2 - q @ up * scale, q @ fwd
    img = np.full((H, W, 3), 226.); zb = np.full((H, W), -1e9)
    L = [(fwd + up*.9 - right*.6, .75), (fwd*.5 + right, .3)]; L = [(a/np.linalg.norm(a), w) for a, w in L]
    for (a, b, c), m in zip(tri, mat):
        x, yy = sx[[a,b,c]], sy[[a,b,c]]
        area = (x[1]-x[0])*(yy[2]-yy[0]) - (x[2]-x[0])*(yy[1]-yy[0])
        if abs(area) < 1e-6: continue
        x0, x1, y0, y1 = max(0,int(x.min())), min(W-1,int(x.max())+1), max(0,int(yy.min())), min(H-1,int(yy.max())+1)
        X, Y = np.meshgrid(np.arange(x0,x1+1), np.arange(y0,y1+1))
        w1 = ((X-x[0])*(yy[2]-yy[0]) - (x[2]-x[0])*(Y-yy[0]))/area; w2 = ((x[1]-x[0])*(Y-yy[0]) - (X-x[0])*(yy[1]-yy[0]))/area; w0 = 1-w1-w2
        depth = w0*d[a]+w1*d[b]+w2*d[c]; z = zb[y0:y1+1, x0:x1+1]
        hit = (w0 >= -1e-4) & (w1 >= -1e-4) & (w2 >= -1e-4) & (depth > z)
        if not hit.any(): continue
        N = w0[...,None]*n[a]+w1[...,None]*n[b]+w2[...,None]*n[c]; N /= np.linalg.norm(N, axis=-1, keepdims=True) + 1e-9
        # A face seen from behind shows red, so a flipped triangle cannot hide.
        if (N[hit] @ fwd).mean() < -.05: col = np.full(N.shape, (255, 0, 80.))
        else:
            s = .38 + sum(w*np.clip(N @ l, 0, 1) for l, w in L); col = np.clip(np.array(COL[m])*s[...,None] + 12, 0, 255)
        z[hit] = depth[hit]; img[y0:y1+1, x0:x1+1][hit] = col[hit]
    return Image.fromarray(img.astype('uint8')).resize((W//ss, H//ss), Image.LANCZOS)
if __name__ == '__main__':
    files = sys.argv[2:]; views = [(-28, 32), (0, 0), (150, 25)]
    sheet = Image.new('RGB', (760*len(views), 640*len(files)))
    for r, f in enumerate(files):
        v = load(f)[0]; s = 560/np.linalg.norm(v.max(0)-v.min(0))
        for c, (yw, pt) in enumerate(views): sheet.paste(render(f, yw, pt, s), (760*c, 640*r))
    sheet.resize((sheet.width*2//3, sheet.height*2//3), Image.LANCZOS).save(sys.argv[1])
