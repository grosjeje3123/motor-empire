#!/usr/bin/env python3
"""0.15a7 : les huit réclames de la planche « affiches » (GPT), encadrées de bois sur deux pieds et couchées dans la
perspective de la ville, dans les deux sens des rues (_u : descend vers la droite ; _v : monte vers la droite).
    python3 outils/epoque/reclames.py outils/epoque/planches/affiches.png assets/mobilier"""
import sys
import cv2
import numpy as np

NOMS = ["verlune", "blanciel", "chicoree", "velorive", "ondelys", "telenord", "frilene", "vacances"]
K, S = 0.63, 4                      # pente du sol ; suréchantillonnage
src, sortie = sys.argv[1:3]
im = cv2.imread(src)
gris = im[5, 5].astype(int)
pieds = {}
for i, nom in enumerate(NOMS):
    x0, y0 = (i % 4) * im.shape[1] // 4, [0, 368][i // 4]
    c = im[y0:y0 + 368, x0:x0 + im.shape[1] // 4]
    m = (np.abs(c.astype(int) - gris).max(axis=2) > 26).astype(np.uint8)
    n, _, st, _ = cv2.connectedComponentsWithStats(m)
    k = 1 + st[1:, 4].argmax()
    x, y, w, h = st[k][:4]
    a = c[y + 3:y + h - 3, x + 3:x + w - 3]
    # de face : affiche 82 × 126, cadre, corniche, deux pieds ; hauteur totale 188
    W, H, b, jambe = 82 * S, 126 * S, 5 * S, 44 * S
    face = np.zeros((H + 2 * b + jambe, W + 2 * b, 4), np.uint8)
    bois, clair = (52, 66, 84, 255), (74, 92, 116, 255)
    face[:, 2 * S:7 * S] = bois; face[:, -7 * S:-2 * S] = bois
    face[:H + 2 * b] = clair
    face[b:b + H, b:b + W, :3] = cv2.resize(a, (W, H), interpolation=cv2.INTER_AREA)
    face[:2 * S] = bois; face[H + 2 * b - 2 * S:H + 2 * b] = bois
    face[b:b + 2 * S, b:b + W, :3] = (face[b:b + 2 * S, b:b + W, :3] * 0.6).astype(np.uint8)     # l'ombre du cadre
    for sens in "uv":
        p = 1 if sens == "u" else -1
        l, ep = face.shape[1], 5 * S                                    # épaisseur visible du panneau
        dec = int(l * K)
        toile = np.zeros((face.shape[0] + dec + ep, l + ep, 4), np.uint8)
        M = np.float32([[1, 0, 0 if p > 0 else ep], [p * K, 1, (0 if p > 0 else dec)]])
        for e in range(ep, -1, -S):                                    # la tranche, plus sombre, derrière
            Me = M.copy(); Me[0, 2] += e * p; Me[1, 2] -= 0 if p > 0 else 0; Me[1, 2] += -e * K * 0.0
            t = face.copy()
            if e:
                t[..., :3] = np.array([34, 44, 58], np.uint8)
            d = cv2.warpAffine(t, Me, (toile.shape[1], toile.shape[0]), flags=cv2.INTER_LINEAR)
            al = d[..., 3:4] / 255.0
            toile[..., :3] = (toile[..., :3] * (1 - al) + d[..., :3] * al).astype(np.uint8)
            toile[..., 3] = np.maximum(toile[..., 3], d[..., 3])
        if p < 0:
            toile[..., :3] = (toile[..., :3] * 0.86).astype(np.uint8)  # la face tournée vers l'est est moins éclairée
        o = toile.astype(np.float32); o[..., :3] *= o[..., 3:4] / 255
        o = cv2.resize(o, (toile.shape[1] // S, toile.shape[0] // S), interpolation=cv2.INTER_AREA)
        o[..., :3] /= np.maximum(o[..., 3:4], 1) / 255
        cv2.imwrite("%s/reclame_%s_%s.png" % (sortie, nom, sens), np.clip(o, 0, 255).astype(np.uint8))
        pieds[sens] = (o.shape[1] / 2, o.shape[0] - dec / S / 2 - ep / S)
print(pieds)
