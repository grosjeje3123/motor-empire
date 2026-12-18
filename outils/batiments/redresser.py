# Redressement par cisaillement (planches 5 et 6), avec corrections à la main et objets ronds non redressés.
import numpy as np, json, cv2, sys
K = 0.63
dossier, noms, corr, ronds = sys.argv[1], json.loads(sys.argv[2]), json.loads(sys.argv[3]), json.loads(sys.argv[4])
bruts = json.loads(sys.argv[5]) if len(sys.argv) > 5 else []   # boîtes laissées telles quelles (étirement trop fort)
lab = np.load(dossier + '/lab.npy'); comps = json.load(open(dossier + '/comps.json')); mes = json.load(open(dossier + '/mesures.json'))
im = cv2.imread(dossier + '/planche.png'); bg = im[5, 5].astype(np.int16)
out = {}
for k, (i, x, y, w, h, a) in enumerate(comps):
    r = mes[k]; r.update(corr.get(str(k + 1), {}))
    m = (lab[y:y+h, x:x+w] == i).astype(np.uint8) * 255
    d = np.abs(im[y:y+h, x:x+w].astype(np.int16) - bg).max(axis=2)
    n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= 5).astype(np.uint8), connectivity=4)
    for j in range(1, n2):
        if st2[j][4] > 40: m[l2 == j] = 0
    m = cv2.erode(m, np.ones((2, 2), np.uint8)); al = cv2.GaussianBlur(m, (3, 3), 0.7)
    rgba = np.dstack([im[y:y+h, x:x+w], al])
    pad = 2
    if (k + 1) in ronds:
        b, sh = 1.0, 0.0
        cols = np.where(m.any(0))[0]; rows = np.where(m.any(1))[0]
        xc = (cols[0] + cols[-1]) / 2; yc = rows[-1] - 0.25 * (cols[-1] - cols[0]) * K / 2
        r.update(gauche=(cols[-1] - cols[0]) / 2, droite=(cols[-1] - cols[0]) / 2)
    elif (k + 1) in bruts:
        b, sh = 1.0, 0.0
        xc, yc = r['coin']
    else:
        sa, sb = r['sa'], r['sb']; b = 2 * K / (sa + sb); sh = b * (sb - sa) / 2
        xc, yc = r['coin']
    pre = rgba.astype(np.float32); pre[..., :3] *= pre[..., 3:4] / 255
    ty = pad - min(0.0, sh * w)
    M = np.float32([[1, 0, pad], [sh, b, ty]])
    H2 = int(np.ceil(abs(sh) * w + b * h)) + 2 * pad
    t = cv2.warpAffine(pre, M, (w + 2 * pad, H2), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
    alpha = t[..., 3:4]; col = np.where(alpha > 0, t[..., :3] * 255 / np.maximum(alpha, 1e-3), 0)
    res = np.dstack([np.clip(col, 0, 255), alpha]).astype(np.uint8)
    cv2.imwrite(f'/home/claude/godot/motor_empire/assets/batiments/{noms[k]}.png', res)
    out[noms[k]] = [round(xc + pad, 1), round(sh * xc + b * yc + ty, 1), round(r['gauche'], 1), round(r['droite'], 1)]
    print(noms[k], out[noms[k]], 'b %.2f sh %.2f' % (b, sh))
json.dump(out, open(dossier + '/batiments.json', 'w'), indent=1)
