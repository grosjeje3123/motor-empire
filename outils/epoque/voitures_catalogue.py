#!/usr/bin/env python3
"""0.15a4 : les voitures de l'écran de conception en 1965 et 1974 (deux planches de GPT sur fond gris).
Le fond devient transparent, l'ombre au sol un noir translucide ; chaque voiture est posée dans une image de 900 × 600,
à l'échelle de sa planche.   python3 -I outils/epoque/voitures_catalogue.py"""
import os
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
SORTIE = os.path.join(ICI, "..", "..", "assets", "catalogue")
CORPS = [["citadine", "berline", "break"], ["coupe", "utilitaire"]]

for an, nom in ((60, "voitures_1965"), (70, "voitures_1974")):
    im = cv2.imread(os.path.join(ICI, "planches", nom + ".png"))[:, :, :3]
    h, w = im.shape[:2]
    # le fond, presque uni : un plan ajusté sur les bords
    yy, xx = np.mgrid[0:h, 0:w].astype(np.float32)
    bord = np.zeros((h, w), bool)
    bord[:120] = bord[-90:] = True
    bord[:, :12] = bord[:, -12:] = True
    A = np.stack([xx[bord] / w, yy[bord] / h, (xx[bord] / w) ** 2, (yy[bord] / h) ** 2, np.ones(bord.sum())], 1)
    B = np.stack([xx / w, yy / h, (xx / w) ** 2, (yy / h) ** 2, np.ones((h, w), np.float32)], 2)
    fond = np.stack([B @ np.linalg.lstsq(A, im[..., c][bord].astype(np.float32), rcond=None)[0] for c in range(3)], 2)
    lisse = cv2.bilateralFilter(im, 7, 14, 5).astype(np.float32)
    rap = lisse.mean(2) / fond.mean(2)
    teinte = (lisse / fond).max(2) - (lisse / fond).min(2)
    n, lab, st, _ = cv2.connectedComponentsWithStats((~((rap > .93) & (rap < 1.05) & (teinte < .05))).astype(np.uint8), connectivity=8)
    boites = sorted([st[i][:4] for i in range(1, n) if st[i][4] > 9000], key=lambda b: (b[1] > h * .45, b[0]))
    assert len(boites) == 5, boites
    for (x, y, bw, bh), corps in zip(boites, sum(CORPS, [])):
        m = 14
        x0, y0, x1, y1 = max(0, x - m), max(0, y - m), min(w, x + bw + m), min(h, y + bh + m)
        r = rap[y0:y1, x0:x1]
        t = teinte[y0:y1, x0:x1]
        # l'ombre n'est crue que sous les voitures : ailleurs, un pixel plus sombre que le fond est de la carrosserie
        bas = np.arange(y1 - y0)[:, None] > (y1 - y0) * .62
        passe = (((r > .955) & (r < 1.05) & (t < .05)) | ((r > .42) & (r <= .955) & (t < .055) & bas)).astype(np.uint8)
        grad = cv2.morphologyEx(r, cv2.MORPH_GRADIENT, np.ones((3, 3)))
        passe[(grad > .10)] = 0
        n2, l2 = cv2.connectedComponents(passe, connectivity=4)
        bords = set(np.unique(np.concatenate([l2[0], l2[-1], l2[:, 0], l2[:, -1]]))) - {0}
        dehors = np.isin(l2, list(bords))
        voiture = (~dehors).astype(np.uint8)
        voiture = cv2.morphologyEx(voiture, cv2.MORPH_OPEN, np.ones((3, 3)))
        n3, l3, s3, _ = cv2.connectedComponentsWithStats(voiture)
        voiture = (l3 == 1 + int(np.argmax(s3[1:, 4]))).astype(np.float32)
        voiture = (cv2.GaussianBlur(voiture, (0, 0), 2.2) > .5).astype(np.float32)          # un contour lisse
        doux = np.clip(cv2.GaussianBlur(cv2.erode(voiture, np.ones((3, 3))), (0, 0), .8), 0, 1)
        ombre = np.where(bas, np.clip(1 - r, 0, .8), 0) * (r < .985)
        ombre = cv2.GaussianBlur(ombre.astype(np.float32), (0, 0), 1.5)
        a = doux + (1 - doux) * ombre
        coul = im[y0:y1, x0:x1].astype(np.float32) * (doux / np.maximum(a, 1e-4))[..., None]
        rgba = np.dstack([np.clip(coul, 0, 255), a * 255]).astype(np.uint8)
        # même échelle pour les cinq (la berline fait environ 510 px sur la planche, 850 dans l'image)
        k = 1.52
        petit = cv2.resize(rgba, None, fx=k, fy=k, interpolation=cv2.INTER_CUBIC)
        out = np.zeros((600, 900, 4), np.uint8)
        ph, pw = petit.shape[:2]
        if pw > 900 or ph > 600:
            f = min(900 / pw, 600 / ph)
            petit = cv2.resize(rgba, None, fx=k * f, fy=k * f, interpolation=cv2.INTER_CUBIC)
            ph, pw = petit.shape[:2]
        ox, oy = (900 - pw) // 2, max(0, min(600 - ph, 560 - ph))
        out[oy:oy + ph, ox:ox + pw] = petit
        cv2.imwrite(os.path.join(SORTIE, "%s%d.png" % (corps, an)), out)
        print(an, corps, bw, bh)
