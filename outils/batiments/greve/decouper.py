#!/usr/bin/env python3
"""La grève devant l'usine (0.10a10) : la planche GPT de huit éléments (4 × 2), détourés un par un dans
assets/greve/<nom>.png ; affiche pour chacun l'ancre (milieu du pied, en pixels de l'image) et la hauteur.

    python3 -I outils/batiments/greve/decouper.py
"""
import os
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..", "..")
NOMS = ["greviste_pancarte", "greviste_bras_croises", "greviste_drapeau", "grevistes_mains",
        "brasero", "banderole", "palette", "pancarte"]
BX = [0, 444, 887, 1331, 1774]
BY = [0, 444, 887]

im = cv2.imread(os.path.join(ICI, "planche.png"))
for k, nom in enumerate(NOMS):
    x0, x1 = BX[k % 4], BX[k % 4 + 1]
    y0, y1 = BY[k // 4], BY[k // 4 + 1]
    cell = im[y0:y1, x0:x1]
    c = cell.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab = cv2.connectedComponents((d <= 12).astype(np.uint8), connectivity=4)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    obj = (~np.isin(lab, list(bord))).astype(np.uint8)
    obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= 6).astype(np.uint8), connectivity=4)
    for j in range(1, n2):
        if st2[j][4] > 40:
            obj[l2 == j] = 0
    # fumée du brasero : trop proche du fond pour le détourage, on la laisse au jeu
    al = cv2.GaussianBlur(cv2.erode(obj * 255, np.ones((2, 2), np.uint8)), (3, 3), 0.7)
    rgba = np.dstack([cell, al])
    ys, xs = np.where(al > 8)
    rgba = rgba[max(ys.min() - 2, 0):ys.max() + 3, max(xs.min() - 2, 0):xs.max() + 3]
    cv2.imwrite(os.path.join(RACINE, "assets", "greve", nom + ".png"), rgba)
    h, w = rgba.shape[:2]
    print('\t"%s": [Vector2(%d, %d), %d],' % (nom, w // 2, h - 3, h))
