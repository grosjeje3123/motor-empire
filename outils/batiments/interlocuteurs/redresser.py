#!/usr/bin/env python3
"""Bâtiments des interlocuteurs (0.10a3) : planche GPT de six cases de 512 px, dessinée presque de face. Chaque
bâtiment est détouré puis redressé à l'angle de la ville en deux pièces, de part et d'autre de l'arête du coin :
la base de la face gauche passe de sa pente « sa » à K, celle de la face droite de « sb » à K ; les verticales
restent verticales. La face gauche garde sa largeur, la face droite est élargie (au plus 2,2 fois) pour que le
bâtiment ait de la profondeur. Écrit assets/batiments/interloc_<nom>.png et affiche les entrées de
ville.gd (INTERLOCUTEURS : ancre, largeur gauche, largeur droite).

    python3 -I outils/batiments/interlocuteurs/redresser.py
"""
import json, os
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..", "..")
K = 0.63
NOMS = ["agence_reclame", "avocat", "detective", "journal", "syndicats"]
# mesures dans la case (coin avant au sol, pentes des bases, étendues à gauche et à droite du coin)
MES = {
    "agence_reclame": dict(coin=[327.7, 483.5], sa=0.185, sb=0.896),
    "avocat": dict(coin=[368.5, 485.3], sa=0.142, sb=1.131),
    "detective": dict(coin=[318.1, 483.4], sa=0.09, sb=0.891),
    "journal": dict(coin=[370.6, 465.3], sa=0.07, sb=0.905),
    "syndicats": dict(coin=[396.3, 474.4], sa=0.132, sb=1.257),
}


def detourer(cell, tol=12):
    c = cell.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab = cv2.connectedComponents((d <= tol).astype(np.uint8), connectivity=4)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    obj = (~np.isin(lab, list(bord))).astype(np.uint8)
    obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    # trous de fond enfermés (entre les barreaux, sous les chaises) : retirés s'ils sont assez grands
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
        r = MES[nom]
        xc, yc = r["coin"]
        gauche, droite = xc - cols[0], cols[-1] - xc
        fd = float(np.clip(gauche / (1.6 * droite), 1.0, 2.2))
        al = cv2.GaussianBlur(cv2.erode(m * 255, np.ones((2, 2), np.uint8)), (3, 3), 0.7)
        rgba = np.dstack([cell, al]).astype(np.float32)
        rgba[..., :3] *= rgba[..., 3:4] / 255.0
        C = np.array([xc, yc])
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
        cv2.imwrite(os.path.join(RACINE, "assets", "batiments", "interloc_%s.png" % nom), res)
        sortie[nom] = [round(float(anc[0]), 1), round(float(anc[1]), 1), round(float(gauche), 1), round(float(droite * fd), 1)]
        print('\t"%s": [Vector2(%.1f, %.1f), %.1f, %.1f],' % (nom, anc[0], anc[1], gauche, droite * fd))
    json.dump(sortie, open(os.path.join(ICI, "ancres.json"), "w"), indent=1)


main()
