# Reprojection par faces. Chaque maison est modélisée comme une boîte (façade W, profondeur D, mur H) coiffée
# d'un toit à deux pans parallèle à la façade (pente p mesurée sur le faîtage). La caméra de GPT (azimut phi,
# élévation e) se déduit des pentes de base sa et sb ; chaque face plane (façade, pignon, pan avant) est renvoyée
# dans notre caméra (45°, sin e = K) par l'affine exacte de son plan. Les affines coïncident sur les arêtes communes.
import numpy as np, json, cv2, math, sys
K = 0.63; c45 = math.sqrt(0.5); ce_t = math.sqrt(1 - K * K)
lab = np.load('lab.npy'); comps = json.load(open('comps.json')); mes = json.load(open('mesures.json'))
im = cv2.imread('planche.png')
noms = ['coron_a1','coron_a2','coron_a3','coron_b1','coron_b2','coron_b3','coron_a4','coron_a5','coron_a6','coron_b4','coron_b5','coron_b6']
out = {}
def affine(b1s, b2s, b1t, b2t):
    return np.column_stack([b1t, b2t]) @ np.linalg.inv(np.column_stack([b1s, b2s]))
for k, (i, x, y, w, h, a) in enumerate(comps):
    r = mes[k]; sa, sb = r['sa'], r['sb']
    phi = math.atan(math.sqrt(sa / sb)); se = math.sqrt(sa * sb); ce = math.sqrt(1 - se * se)
    us = np.array([-math.cos(phi), -sa * math.cos(phi)]); vs = np.array([math.sin(phi), -sb * math.sin(phi)]); zs = np.array([0, -ce])
    ut = np.array([-c45, -K * c45]); vt = np.array([c45, -K * c45]); zt = np.array([0, -ce_t])
    m = (lab[y:y+h, x:x+w] == i)
    cols = np.where(m.any(0))[0]
    C = np.array(r['coin']); W = r['gauche'] / math.cos(phi); D = r['droite'] / math.sin(phi)
    top = lambda c: np.where(m[:, int(np.clip(round(c), cols[0], cols[-1]))])[0].min()
    H = (C[1] + D * vs[1] - top(cols[-1] - 2)) / ce
    # pente du toit : haut du contour au bout gauche du faîtage (on évite les cheminées en prenant la médiane alentour)
    xr = (C + W * us + D / 2 * vs)[0]
    tops = [top(xr + d) for d in range(4, 16)]
    p = ((C[1] + W * us[1] + D / 2 * vs[1] - np.median(tops)) / ce - H) / (D / 2)
    p = float(np.clip(p, 0.4, 1.6))
    S = lambda X, Y, Z: C + X * us + Y * vs + Z * zs
    A_f = affine(us, zs, ut, zt); A_p = affine(vs, zs, vt, zt)
    gs = (D / 2) * vs + (p * D / 2) * zs; gt = (D / 2) * vt + (p * D / 2) * zt
    A_t = affine(us, gs, ut, gt)
    T = lambda X, Y, Z: X * ut + Y * vt + Z * zt          # relatif au coin, dans notre caméra
    m8 = (m.astype(np.uint8) * 255); m8 = cv2.erode(m8, np.ones((2, 2), np.uint8)); al = cv2.GaussianBlur(m8, (3, 3), 0.7)
    rgba = np.dstack([im[y:y+h, x:x+w], al]).astype(np.float32); rgba[..., :3] *= rgba[..., 3:4] / 255
    pts = np.array([[0, 0], [w, 0], [0, h], [w, h]], float)
    allp = np.vstack([(A @ (pts - C).T).T for A in (A_f, A_p, A_t)])
    mn = allp.min(0) - 4; mx = allp.max(0) + 4
    Wt, Ht = int(mx[0] - mn[0]), int(mx[1] - mn[1]); Ct = -mn
    couches = []
    E = C + H * zs; Et = Ct + H * zt       # le pan de toit passe par l'égout, pas par le coin au sol
    for A, P, Pt in ((A_f, C, Ct), (A_p, C, Ct), (A_t, E, Et)):
        M = np.hstack([A, (Pt - A @ P).reshape(2, 1)]).astype(np.float32)
        couches.append(cv2.warpAffine(rgba, M, (Wt, Ht), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)))
    poly = lambda pts: np.array([Ct + q for q in pts], np.int32)
    toit = np.zeros((Ht, Wt), np.uint8); pignon = np.zeros((Ht, Wt), np.uint8)
    cv2.fillPoly(toit, [poly([T(0, 0, H), T(W, 0, H), T(W, D / 2, H + p * D / 2), T(0, D / 2, H + p * D / 2)])], 1)
    # au-dessus du pan (cheminées, crêtes) : le pan prolongé vers le haut
    cv2.fillPoly(toit, [poly([T(W, D / 2, H + p * D / 2), T(0, D / 2, H + p * D / 2), T(0, D / 2, H + p * D / 2) + [0, -400], T(W, D / 2, H + p * D / 2) + [0, -400]])], 1)
    cv2.fillPoly(pignon, [poly([T(0, 0, 0), T(0, D, 0), T(0, D, H), T(0, D / 2, H + p * D / 2), T(0, 0, H)])], 1)
    X, Y = np.meshgrid(np.arange(Wt), np.arange(Ht))
    droite = X > Ct[0]
    # à droite du coin : pignon, sauf le pan de toit (qui passe derrière le faîtage) ; au-dessus du pignon : cheminées
    choix_p = droite & ((pignon == 1) | (toit == 0))
    choix_t = (toit == 1) & ~((pignon == 1) & droite)
    res = np.where(choix_p[..., None], couches[1], np.where(choix_t[..., None], couches[2], couches[0]))
    alpha = res[..., 3:4]; col = np.where(alpha > 0, res[..., :3] * 255 / np.maximum(alpha, 1e-3), 0)
    res = np.dstack([np.clip(col, 0, 255), alpha]).astype(np.uint8)
    # garder la plus grande composante (débris de cheminées voisines du coin de la case)
    n2, l2, st2, _ = cv2.connectedComponentsWithStats((res[..., 3] > 8).astype(np.uint8), connectivity=8)
    garde = 1 + int(np.argmax(st2[1:, 4]))
    res[(l2 != garde) & (l2 != 0)] = 0
    ys_, xs_ = np.where(res[..., 3] > 8); x0, y0 = xs_.min(), ys_.min()
    res = res[y0:ys_.max() + 2, x0:xs_.max() + 2]
    anc = Ct - [x0, y0]
    cv2.imwrite(f'/home/claude/godot/motor_empire/assets/batiments/{noms[k]}.png', res)
    out[noms[k]] = [round(float(anc[0]), 1), round(float(anc[1]), 1), round(float(W * c45), 1), round(float(D * c45), 1)]
    print(noms[k], out[noms[k]], 'phi %.0f° e %.0f°  W %.0f D %.0f H %.0f pente %.2f' % (math.degrees(phi), math.degrees(math.asin(se)), W, D, H, p))
json.dump(out, open('batiments.json', 'w'), indent=1)
