#!/usr/bin/env python3
"""Équipements de quartier (0.10a11) : planche GPT de six cases de 512 px. Même redressement que les bâtiments des
interlocuteurs (outils/batiments/interlocuteurs/redresser.py) : chaque face ramenée à la pente de la ville, la face
de droite élargie au plus 2,2 fois. Le kiosque, octogonal et vu de face, est seulement détouré. Mesures à l'œil sur
la planche quadrillée (coin avant au sol, pentes des bases). Écrit assets/batiments/equip_<nom>.png et affiche les
entrées de ville.gd (EQUIPEMENTS : ancre, largeur gauche, largeur droite).

    python3 -I outils/batiments/equipements/redresser.py
"""
import json, os
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..", "..")
K = 0.63
NOMS = ["station_service", "cinema", "ecole", "garage", "kiosque", "caserne"]
MES = {
    "station_service": dict(coin=[150, 372], sa=0.38, sb=0.2),
    "cinema": dict(coin=[88, 397], sa=0.3, sb=0.04),
    "ecole": dict(coin=[241, 452], sa=0.38, sb=0.43),
    "garage": dict(coin=[195, 442], sa=0.42, sb=0.16),
    "caserne": dict(coin=[276, 440], sa=0.18, sb=0.40),
}


def detourer(cell, tol=12):
    c = cell.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab = cv2.connectedComponents((d <= tol).astype(np.uint8), connectivity=4)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    obj = (~np.isin(lab, list(bord))).astype(np.uint8)
    obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= 6).astype(np.uint8), connectivity=4)
    for j in range(1, n2):
        if st2[j][4] > 60:
            obj[l2 == j] = 0
    return obj


def main():
    im = cv2.imread(os.path.join(ICI, "planche.png"))
    sortie = {}
    for k, nom in enumerate(NOMS):
        x0, y0 = (k % 3) * 512, (k // 3) * 512
        cell = im[y0:y0 + 512, x0:x0 + 512]
        m = detourer(cell)
        cols = np.where(m.any(0))[0]
        rows = np.where(m.any(1))[0]
        al = cv2.GaussianBlur(cv2.erode(m * 255, np.ones((2, 2), np.uint8)), (3, 3), 0.7)
        rgba = np.dstack([cell, al]).astype(np.float32)
        rgba[..., :3] *= rgba[..., 3:4] / 255.0
        if nom not in MES:
            # vu de face : détouré, ancre au milieu du pied
            res = np.dstack([cell, al])[rows[0]:rows[-1] + 3, cols[0]:cols[-1] + 3]
            w = cols[-1] - cols[0]
            anc = np.array([w / 2.0, rows[-1] - rows[0] - 4.0])
            gauche = droite = w / 2.0
        else:
            r = MES[nom]
            xc, yc = r["coin"]
            gauche, droite = xc - cols[0], cols[-1] - xc
            fd = float(np.clip(gauche / (1.6 * droite), 1.0, 2.2))
            C = np.array([xc, yc], float)
            A_g = np.array([[1.0, 0.0], [K - r["sa"], 1.0]])
            A_d = np.array([[fd, 0.0], [r["sb"] - fd * K, 1.0]])
            pts = np.array([[0, 0], [512, 0], [0, 512], [512, 512]], float)
            allp = np.vstack([(A @ (pts - C).T).T for A in (A_g, A_d)])
            mn = allp.min(0) - 4
            mx = allp.max(0) + 4
            W, H = int(mx[0] - mn[0]), int(mx[1] - mn[1])
            Ct = -mn
            couches = [cv2.warpAffine(rgba, np.hstack([A, (Ct - A @ C).reshape(2, 1)]).astype(np.float32), (W, H),
                                      flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0)) for A in (A_g, A_d)]
            X = np.arange(W)[None, :].repeat(H, 0)
            res = np.where((X > Ct[0])[..., None], couches[1], couches[0])
            a = res[..., 3:4]
            col = np.where(a > 0, res[..., :3] * 255.0 / np.maximum(a, 1e-3), 0)
            res = np.dstack([np.clip(col, 0, 255), a]).astype(np.uint8)
            ys, xs = np.where(res[..., 3] > 8)
            bx0, by0 = max(xs.min() - 2, 0), max(ys.min() - 2, 0)
            res = res[by0:ys.max() + 3, bx0:xs.max() + 3]
            anc = Ct - [bx0, by0]
            droite = droite * fd
        cv2.imwrite(os.path.join(RACINE, "assets", "batiments", "equip_%s.png" % nom), res)
        sortie[nom] = [round(float(anc[0]), 1), round(float(anc[1]), 1), round(float(gauche), 1), round(float(droite), 1)]
        print('\t"%s": [Vector2(%.1f, %.1f), %.1f, %.1f],' % (nom, anc[0], anc[1], gauche, droite))
    json.dump(sortie, open(os.path.join(ICI, "ancres.json"), "w"), indent=1)


main()
