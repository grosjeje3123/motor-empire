# Reprojection en deux pièces : à gauche de l'arête verticale du coin, l'affine du plan de la face gauche ;
# à droite, celle de la face droite. Les deux coïncident sur l'arête : pas de couture. Retrouve les vraies
# proportions (la profondeur n'est plus écrasée quand GPT dessine presque de face) ; les toits suivent la
# face au-dessus de laquelle ils se trouvent.
import numpy as np, json, cv2, math, sys
K = 0.63; c45 = math.sqrt(0.5); ce_t = math.sqrt(1 - K * K)
dossier, noms, corr, garder = sys.argv[1], json.loads(sys.argv[2]), json.loads(sys.argv[3]), json.loads(sys.argv[4])
lab = np.load(dossier + '/lab.npy'); comps = json.load(open(dossier + '/comps.json')); mes = json.load(open(dossier + '/mesures.json'))
im = cv2.imread(dossier + '/planche.png'); bg = im[5, 5].astype(np.int16)
out = json.load(open(dossier + '/batiments.json')) if False else {}
def affine(b1s, b2s, b1t, b2t):
    return np.column_stack([b1t, b2t]) @ np.linalg.inv(np.column_stack([b1s, b2s]))
for k, (i, x, y, w, h, a) in enumerate(comps):
    if (k + 1) not in garder: continue
    r = mes[k]; r.update(corr.get(str(k + 1), {})); sa, sb = r['sa'], r['sb']
    phi = math.atan(math.sqrt(sa / sb)); se = math.sqrt(sa * sb); ce = math.sqrt(1 - se * se)
    us = np.array([-math.cos(phi), -sa * math.cos(phi)]); vs = np.array([math.sin(phi), -sb * math.sin(phi)]); zs = np.array([0, -ce])
    ut = np.array([-c45, -K * c45]); vt = np.array([c45, -K * c45]); zt = np.array([0, -ce_t])
    m = (lab[y:y+h, x:x+w] == i).astype(np.uint8) * 255
    d = np.abs(im[y:y+h, x:x+w].astype(np.int16) - bg).max(axis=2)
    n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= 5).astype(np.uint8), connectivity=4)
    for j in range(1, n2):
        if st2[j][4] > 40: m[l2 == j] = 0
    m = cv2.erode(m, np.ones((2, 2), np.uint8)); al = cv2.GaussianBlur(m, (3, 3), 0.7)
    rgba = np.dstack([im[y:y+h, x:x+w], al]).astype(np.float32); rgba[..., :3] *= rgba[..., 3:4] / 255
    C = np.array(r['coin'], float)
    A_g = affine(us, zs, ut, zt); A_d = affine(vs, zs, vt, zt)
    pts = np.array([[0, 0], [w, 0], [0, h], [w, h]], float)
    allp = np.vstack([(A @ (pts - C).T).T for A in (A_g, A_d)])
    mn = allp.min(0) - 4; mx = allp.max(0) + 4
    Wt, Ht = int(mx[0] - mn[0]), int(mx[1] - mn[1]); Ct = -mn
    couches = [cv2.warpAffine(rgba, np.hstack([A, (Ct - A @ C).reshape(2, 1)]).astype(np.float32), (Wt, Ht),
               flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)) for A in (A_g, A_d)]
    X = np.arange(Wt)[None, :].repeat(Ht, 0)
    res = np.where((X > Ct[0])[..., None], couches[1], couches[0])
    alpha = res[..., 3:4]; col = np.where(alpha > 0, res[..., :3] * 255 / np.maximum(alpha, 1e-3), 0)
    res = np.dstack([np.clip(col, 0, 255), alpha]).astype(np.uint8)
    n3, l3, st3, _ = cv2.connectedComponentsWithStats((res[..., 3] > 8).astype(np.uint8), connectivity=8)
    grand = st3[1:, 4].max()
    for j in range(1, n3):
        if st3[j][4] < 0.3 * grand: res[l3 == j] = 0
    ys_, xs_ = np.where(res[..., 3] > 8); x0, y0 = xs_.min(), ys_.min()
    res = res[y0:ys_.max() + 2, x0:xs_.max() + 2]; anc = Ct - [x0, y0]
    W = r['gauche'] / math.cos(phi); D = r['droite'] / math.sin(phi)
    cv2.imwrite(f'/home/claude/godot/motor_empire/assets/batiments/{noms[k]}.png', res)
    out[noms[k]] = [round(float(anc[0]), 1), round(float(anc[1]), 1), round(W * c45, 1), round(D * c45, 1)]
    print(noms[k], out[noms[k]], 'phi %.0f°  W/D %.2f' % (math.degrees(phi), W / D))
json.dump(out, open(dossier + '/batiments_reproj.json', 'w'), indent=1)
