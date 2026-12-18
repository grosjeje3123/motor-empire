#!/usr/bin/env python3
"""Cimetière (dessin GPT, îlot entier) : fond blanc retiré, losange de base mesuré puis redressé à la pente du jeu
(K = 0,63 des deux côtés, verticales gardées : x' = x, y' = c·x + b·y), comme les planches de bâtiments.
Écrit assets/plaques/cimetiere.png et affiche l'ancre (pointe avant) et la largeur du losange."""
import sys
import numpy as np
import cv2
from pathlib import Path
ici = Path(__file__).resolve().parent
K = 0.63
im = cv2.imread(str(ici / "source.png"), cv2.IMREAD_COLOR)
h, w = im.shape[:2]
# fond : blanc relié au bord de l'image (les pierres claires de l'intérieur restent)
clair = (im.min(axis=2) > 236).astype(np.uint8)
masque = np.zeros((h + 2, w + 2), np.uint8)
fond = clair.copy()
for x, y in [(0, 0), (w - 1, 0), (0, h - 1), (w - 1, h - 1), (w // 2, 0), (0, h // 4), (w - 1, h // 4), (w // 4, h - 1), (3 * w // 4, h - 1)]:
    if fond[y, x] == 1:
        cv2.floodFill(fond, masque, (x, y), 2)
alpha = np.where(fond == 2, 0, 255).astype(np.uint8)
alpha = cv2.erode(alpha, np.ones((3, 3), np.uint8))            # liseré blanc du détourage
alpha = cv2.GaussianBlur(alpha, (0, 0), 0.8)
# contour bas : pour chaque colonne, le pixel opaque le plus bas ; les deux bases du mur sont deux droites
opaque = alpha > 128
opaque[:, :3] = False
opaque[:, -3:] = False
bas = np.array([np.nonzero(opaque[:, x])[0].max() if opaque[:, x].any() else -1 for x in range(w)])
bas_y = bas.max(); bas_x = int(np.median(np.nonzero(bas >= bas_y - 2)[0]))
def droite(x0, x1):
    xs = np.arange(x0, x1)
    xs = xs[bas[xs] >= 0]
    return np.polyfit(xs, bas[xs], 1)
# chaque droite est ajustée près de la pointe, avant le portail (qui creuse le mur de droite)
pg = droite(int(bas_x * 0.55), int(bas_x * 0.95))
pd = droite(int(bas_x + (w - bas_x) * 0.05), int(bas_x + (w - bas_x) * 0.38))
sa, sb = pg[0], -pd[0]
# coins gauche et droit : les colonnes extrêmes du dessin, sur ces droites
cols = np.nonzero(bas >= 0)[0]
g_x = int(cols.min()); g_y = int(round(np.polyval(pg, g_x)))
d_x = int(cols.max()); d_y = int(round(np.polyval(pd, d_x)))
print("coins : gauche", (g_x, g_y), "bas", (bas_x, bas_y), "droite", (d_x, d_y), "pentes %.3f %.3f" % (sa, sb))
b = 2 * K / (sa + sb)
c = b * (sb - sa) / 2
rgba = np.dstack([im, alpha])
# y' = c·x + b·y + t ; t pour rester dans l'image
coins = np.array([[0, 0], [w, 0], [0, h], [w, h]], np.float32)
yp = c * coins[:, 0] + b * coins[:, 1]
t = -yp.min()
H2 = int(np.ceil(yp.max() + t))
M = np.float32([[1, 0, 0], [c, b, t]])
out = cv2.warpAffine(rgba, M, (w, H2), flags=cv2.INTER_AREA if b < 1 else cv2.INTER_CUBIC, borderValue=(0, 0, 0, 0))
f = lambda x, y: (x, c * x + b * y + t)
G, B, D = f(g_x, g_y), f(bas_x, bas_y), f(d_x, d_y)
print("après : pentes %.3f %.3f" % (b * sa + c, b * sb - c))
# rognage au contenu, puis réduction : le losange fera 640 px de large (un peu moins qu'un îlot de 685)
ys, xs = np.nonzero(out[:, :, 3] > 8)
x0, y0, x1, y1 = xs.min(), ys.min(), xs.max() + 1, ys.max() + 1
out = out[y0:y1, x0:x1]
largeur = D[0] - G[0]
e = 640.0 / largeur
out = cv2.resize(out, (int(round(out.shape[1] * e)), int(round(out.shape[0] * e))), interpolation=cv2.INTER_AREA)
ancre = ((B[0] - x0) * e, (B[1] - y0) * e)
dest = ici.parents[2] / "assets" / "plaques" / "cimetiere.png"
cv2.imwrite(str(dest), out)
print("image", out.shape[1], "x", out.shape[0], "; ancre (pointe avant) %.1f, %.1f ; losange 640 px" % ancre)
