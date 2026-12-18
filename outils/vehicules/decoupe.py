import cv2, numpy as np, json
im = cv2.imread('planche.png')
xs = [(2, 509), (515, 1022)]; ys = [(2, 381), (387, 765), (771, 1149), (1155, 1534)]
noms = ['camionnette', 'fourgonnette', 'camion_plateau', 'camion_brasserie', 'autobus', 'camion_laitier', 'triporteur', 'camion_citerne']
longueurs = [4.0, 4.0, 6.5, 6.5, 9.5, 6.0, 1.9, 6.5]     # mètres
out = {}
k = 0
for (y0, y1) in ys:
    for (x0, x1) in xs:
        c = im[y0:y1, x0:x1]
        bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0).astype(np.int16)
        d = np.abs(c.astype(np.int16) - bg).max(axis=2)
        cand = (d <= 10).astype(np.uint8)
        n, lab = cv2.connectedComponents(cand, connectivity=4)
        bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
        obj = (~np.isin(lab, list(bord))).astype(np.uint8)
        obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
        n, lab, st, _ = cv2.connectedComponentsWithStats(obj, connectivity=8)
        i = 1 + int(np.argmax(st[1:, 4]))
        m = (lab == i).astype(np.uint8) * 255
        # trous de fond enfermés (entre tonneaux, bidons, rambardes)
        n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= 6).astype(np.uint8), connectivity=4)
        for j in range(1, n2):
            if st2[j][4] > 25: m[l2 == j] = 0
        m = cv2.erode(m, np.ones((2, 2), np.uint8))
        al = cv2.GaussianBlur(m, (3, 3), 0.7)
        x, y, w, h = cv2.boundingRect(m)
        rgba = np.dstack([c, al])[y:y + h, x:x + w]
        # échelle commune : une voiture de 4 m s'étend sur ~300 px de large dans son image (largeur ≈ 1,7 m comprise)
        cible = 300.0 * (longueurs[k] + 1.7) / (4.0 + 1.7)
        f = cible / w
        rgba = cv2.resize(rgba, (max(1, round(w * f)), max(1, round(h * f))), interpolation=cv2.INTER_AREA if f < 1 else cv2.INTER_CUBIC)
        H, W = rgba.shape[:2]
        S = max(384, int(np.ceil(max(H, W) / 2) * 2) + 8)
        toile = np.zeros((S, S, 4), np.uint8)
        oy, ox = (S - H) // 2, (S - W) // 2
        toile[oy:oy + H, ox:ox + W] = rgba
        cv2.imwrite(f'/home/claude/godot/motor_empire/assets/vehicules/{noms[k]}.png', toile)
        out[noms[k]] = [S, round(f, 2)]
        print(noms[k], 'largeur source', w, 'facteur', round(f, 2), 'toile', S)
        k += 1
json.dump(out, open('vehicules.json', 'w'))
