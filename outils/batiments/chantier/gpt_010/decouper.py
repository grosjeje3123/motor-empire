#!/usr/bin/env python3
"""Chantiers des villas et du grand hôtel, accessoires de voirie (0.10a11) : planches GPT détourées dans
assets/chantier/ (villa_1..3, hotel_1..3, voirie_*) ; affiche les boîtes [x0, x1, bas] à mettre dans jeu/croissance.gd
(BOITES), y compris celles des dessins finis qu'elles remplacent pendant le chantier.

    python3 -I outils/batiments/chantier/gpt_010/decouper.py
"""
import os
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..", "..", "..")
SORTIE = os.path.join(RACINE, "assets", "chantier")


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
    # garder le plus grand morceau et ce qui le touche presque (pas de miettes)
    n3, l3, st3, _ = cv2.connectedComponentsWithStats(obj, connectivity=8)
    if n3 > 2:
        grand = 1 + int(np.argmax(st3[1:, 4]))
        for j in range(1, n3):
            if j != grand and st3[j][4] < 0.02 * st3[grand][4]:
                obj[l3 == j] = 0
    return obj


def ecrire(cell, nom, coin=None, murs=None):
    m = detourer(cell)
    al = cv2.GaussianBlur(cv2.erode(m * 255, np.ones((2, 2), np.uint8)), (3, 3), 0.7)
    rgba = np.dstack([cell, al])
    ys, xs = np.where(al > 8)
    x0, y0 = max(xs.min() - 2, 0), max(ys.min() - 2, 0)
    rgba = rgba[y0:ys.max() + 3, x0:xs.max() + 3]
    cv2.imwrite(os.path.join(SORTIE, nom + ".png"), rgba)
    boite(rgba[..., 3], nom)
    if coin is not None:
        # coin avant de la maçonnerie et largeur des murs (Ancrages.json de GPT), dans l'image détourée
        ANCRES.append('\t"%s": [Vector2(%.1f, %.1f), %.1f],' % (nom, coin[0] - x0, coin[1] - y0, murs))


def boite(alpha, nom):
    ys, xs = np.where(alpha > 128)
    print('\t"%s": [%d, %d, %d],' % (nom, xs.min(), xs.max(), ys.max()))


import json
ANCRES = []
AN = json.load(open(os.path.join(ICI, "Ancrages.json")))
for planche, base in [("02_villa.png", "villa"), ("03_hotel.png", "hotel")]:
    im = cv2.imread(os.path.join(ICI, planche))
    for k in range(3):
        ecrire(im[:, k * 724:(k + 1) * 724], "%s_%d" % (base, k + 1), AN[planche]["coin_avant"][k], AN[planche]["largeur_murs"][k])
im = cv2.imread(os.path.join(ICI, "04_voirie.png"))
for k, nom in enumerate(["rouleau", "barriere", "paves", "cabane", "betonniere", "brasero"]):
    ecrire(im[(k // 3) * 512:(k // 3 + 1) * 512, (k % 3) * 512:(k % 3 + 1) * 512], "voirie_" + nom)
# les dessins finis remplacés pendant le chantier
for nom in ["villa_maitre", "villa_flamande", "hotel_particulier", "villa_normande", "villa_balneaire", "chalet", "villa_artdeco", "grand_hotel"]:
    im = cv2.imread(os.path.join(RACINE, "assets", "batiments", nom + ".png"), cv2.IMREAD_UNCHANGED)
    boite(im[..., 3], nom)
print("ANCRES_ETAPES := {")
print("\n".join(ANCRES))
print("}")
