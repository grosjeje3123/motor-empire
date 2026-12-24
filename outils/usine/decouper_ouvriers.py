"""Les ouvriers de la chaîne (0.11a7) : découpe la planche de GPT (huit figurines de profil sur fond gris) en une
bande de huit cases de 160 × 176 pixels, les pieds en (56, 170) dans chaque case, à 0,40 fois la planche.
- le fond est un gris exact : on retire ce qui lui est relié depuis le bord, et les jours fermés (entre les jambes,
  dans la pince du soudeur) ; le manteau gris du contrôleur, presque de la couleur du fond, reste plein ;
- le monteur est séparé de son pneu : il serre la roue de la voiture, que le jeu dessine (la clé est gardée).
Ordre des cases : 0 debout, 1 soudeur, 2 peintre, 3 monteur, 4 penché, 5 contrôleur, 6 porteur de tôle, 7 marcheur.
    python3 -I outils/usine/decouper_ouvriers.py outils/usine/Ouvriers_1955.png assets/usine/ouvriers.png /tmp/controle.png"""
import sys
import cv2
import numpy as np

src, sortie, controle = sys.argv[1:4]
ECHELLE = 0.40
CASE = (160, 176)
ANCRE = (56, 170)

im = cv2.imread(src).astype(np.float32)
H, W = im.shape[:2]
fond = np.median(im.reshape(-1, 3), axis=0)
ecart = np.abs(im - fond).max(axis=2)

# le pneu du monteur : tout ce qui est à droite de x = 1404 dans sa zone, sauf la tige claire de la clé
lum = im.mean(axis=2)
zone = np.zeros((H, W), bool)
zone[170:470, 1404:1536] = True
tige = np.zeros((H, W), bool)
tige[345:362, 1404:1442] = True
im[zone & ~(tige & (lum > 122))] = fond
ecart = np.abs(im - fond).max(axis=2)

proche = (ecart < 6).astype(np.uint8)
n, lab, st, _ = cv2.connectedComponentsWithStats(proche, 4)
dehors = np.zeros((H, W), bool)
for i in range(1, n):
    x, y, w, h, aire = st[i]
    bord = x == 0 or y == 0 or x + w == W or y + h == H
    if bord or (aire >= 25 and ecart[lab == i].mean() < 4.5):
        dehors |= lab == i
pres = cv2.dilate(dehors.astype(np.uint8), np.ones((5, 5), np.uint8)) > 0
alpha = np.where(dehors, 0.0, np.where(pres, np.clip((ecart - 3.0) / 14.0, 0.0, 1.0), 1.0)).astype(np.float32)

plein = cv2.morphologyEx((alpha > 0.5).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((21, 21), np.uint8))
n, lab, st, _ = cv2.connectedComponentsWithStats(plein, 8)
boites = sorted([st[i] for i in range(1, n) if st[i, 4] > 3000], key=lambda b: (b[1] > 400, b[0]))
assert len(boites) == 8, len(boites)

bande = np.zeros((CASE[1], CASE[0] * 8, 4), np.float32)
for k, (x, y, w, h, _) in enumerate(boites):
    x0, y0, x1, y1 = max(0, x - 4), max(0, y - 4), min(W, x + w + 4), min(H, y + h + 4)
    c = im[y0:y1, x0:x1].copy()
    a = alpha[y0:y1, x0:x1].copy()
    aa = np.maximum(a, 0.08)[..., None]
    c = np.clip((c - (1.0 - aa) * fond) / aa, 0.0, 255.0)       # le bord, débarrassé du gris du fond
    lignes = np.where((a > 0.5).any(axis=1))[0]
    bas = int(lignes[-1])
    cols = np.where((a[bas - 9:bas + 1] > 0.5).any(axis=0))[0]
    pied = (cols.min() + cols.max()) / 2.0
    M = np.float32([[ECHELLE, 0, k * CASE[0] + ANCRE[0] - pied * ECHELLE], [0, ECHELLE, ANCRE[1] - (bas + 1) * ECHELLE]])
    pm = np.dstack([c * a[..., None], a * 255.0])
    r = cv2.warpAffine(pm, M, (CASE[0] * 8, CASE[1]), flags=cv2.INTER_AREA, borderValue=(0, 0, 0, 0))
    r[:, :k * CASE[0]] = 0
    r[:, (k + 1) * CASE[0]:] = 0
    bande += r
    print("case %d : pieds en x = %.0f, y = %d ; boîte %d à %d" % (k, x0 + pied, y0 + bas, x, x + w))
kk = np.maximum(bande[..., 3:4] / 255.0, 1e-3)
out = np.dstack([np.clip(bande[..., :3] / kk, 0, 255), np.where(bande[..., 3] < 8, 0, bande[..., 3])]).astype(np.uint8)
cv2.imwrite(sortie, out)
f = np.full(out.shape[:2] + (3,), (150, 170, 190), np.float32)
f = f * (1 - out[..., 3:4] / 255.0) + out[..., :3] * (out[..., 3:4] / 255.0)
cv2.imwrite(controle, cv2.resize(f.astype(np.uint8), None, fx=1.5, fy=1.5, interpolation=cv2.INTER_CUBIC))
