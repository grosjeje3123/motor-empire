import cv2, numpy as np, json, sys
from PIL import Image, ImageDraw
def robuste(xs, ys):
    p = np.polyfit(xs, ys, 1)
    for _ in range(8):
        r = np.abs(np.polyval(p, xs) - ys); ok = r < max(1.2, np.median(r) * 2)
        p = np.polyfit(xs[ok], ys[ok], 1)
    return p
def mur(rgba, ouv=5):
    a = rgba[..., 3] > 128
    hsv = cv2.cvtColor(rgba[..., :3], cv2.COLOR_RGB2HSV)
    bois = (hsv[..., 0] >= 9) & (hsv[..., 0] <= 26) & (hsv[..., 2] > 120) & (hsv[..., 1] > 40)
    m = (a & ~bois).astype(np.uint8)
    m = cv2.morphologyEx(m, cv2.MORPH_OPEN, np.ones((ouv, ouv), np.uint8))
    n, lab, st, _ = cv2.connectedComponentsWithStats(m, 8)
    i = 1 + int(np.argmax(st[1:, 4]))
    return lab == i
def mesurer(m):
    cols = np.where(m.any(0))[0]
    bot = np.array([np.where(m[:, c])[0].max() for c in cols], float)
    W = cols[-1] - cols[0]
    cb = cols[bot.argmax()]
    gl = cb - cols[0]; dr = cols[-1] - cb
    L = (cols > cols[0] + 0.05 * W) & (cols < cb - 0.12 * gl); R = (cols < cols[-1] - 0.05 * W) & (cols > cb + 0.12 * dr)
    pl = robuste(cols[L].astype(float), bot[L]); pr = robuste(cols[R].astype(float), bot[R])
    xc = (pr[1] - pl[1]) / (pl[0] - pr[0]); yc = np.polyval(pl, xc)
    return dict(sa=float(-pl[0]), sb=float(pr[0]), coin=[float(xc), float(yc)], gauche=float(xc - cols[0]), droite=float(cols[-1] - xc), pl=pl.tolist(), pr=pr.tolist(), x0=int(cols[0]), x1=int(cols[-1]))
if __name__ == '__main__':
    noms = sys.argv[2:]
    res = {}
    canvas = Image.new('RGB', (1200, 2400), (120, 140, 100)); dr = ImageDraw.Draw(canvas)
    for n in noms:
        t = Image.open('/home/claude/godot/motor_empire/assets/chantier/%s.png' % n).convert('RGBA')
        m = mur(np.array(t))
        r = mesurer(m); res[n] = r
        c = int(n.split('_')[1]) - 1; rr = int(n.split('_')[2]) - 1
        bg = Image.new('RGBA', t.size, (150, 170, 130, 255)); bg.alpha_composite(t)
        ov = Image.fromarray((m * 120).astype(np.uint8)); bg.paste((0, 0, 255), (0, 0), ov)
        canvas.paste(bg.convert('RGB'), (c * 400, rr * 600))
        ox, oy = c * 400, rr * 600
        dr.line([ox + r['x0'], oy + np.polyval(r['pl'], r['x0']), ox + r['coin'][0], oy + r['coin'][1]], fill=(255, 0, 0), width=3)
        dr.line([ox + r['x1'], oy + np.polyval(r['pr'], r['x1']), ox + r['coin'][0], oy + r['coin'][1]], fill=(255, 255, 0), width=3)
        print(n, {k: (round(v, 3) if isinstance(v, float) else v) for k, v in r.items() if k in ('sa', 'sb', 'coin', 'gauche', 'droite')})
    canvas.resize((600, 1200)).save(sys.argv[1])
    json.dump(res, open('/tmp/mesures_mur.json', 'w'))
