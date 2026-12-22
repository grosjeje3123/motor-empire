"""Découpe la planche des trophées de GPT (8 objets sur fond gris #808080, 4 colonnes × 2 rangées) en 8 images
détourées, une par étape de carrière (jeu/carriere.gd, même ordre), et une planche de contrôle.
Le fond gris devient transparent ; l'ombre de contact (gris plus sombre, neutre) devient un noir translucide.
    python3 -I outils/trophees/preparer.py outils/trophees/Trophees_1955.png assets/trophees /tmp/controle.png"""
import sys
import cv2
import numpy as np

NOMS = ["debuts", "reconnaissance", "decollage", "expansion", "innovation", "consecration", "puissance", "empire"]
HAUT = 320  # hauteur de l'image livrée au jeu : l'objet le plus grand y tient, les autres gardent leur échelle

src, sortie, controle = sys.argv[1:4]
im = cv2.imread(src)
h, w = im.shape[:2]
i16 = im.astype(np.int16)
val = i16.max(axis=2)
neutre = (i16.max(axis=2) - i16.min(axis=2)) <= 7
# le fond et son ombre : neutre, entre le gris du fond et un gris sombre, et relié au bord de la planche
cand = (neutre & (val <= 133) & (val >= 52)).astype(np.uint8)
n, lab = cv2.connectedComponents(cand, connectivity=4)
bords = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
fond = np.isin(lab, list(bords))
objet = (~fond).astype(np.uint8)
objet = cv2.morphologyEx(objet, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
# ne garder que les gros morceaux (les huit objets), puis boucher leurs trous
n, lab, st, _ = cv2.connectedComponentsWithStats(objet, connectivity=8)
gros = [i for i in range(1, n) if st[i][4] > 20000]
assert len(gros) == 8, "attendu huit objets, trouvé %d" % len(gros)
plein = np.zeros((h, w), np.uint8)
for i in gros:
    m = (lab == i).astype(np.uint8)
    cnt, _ = cv2.findContours(m, cv2.RETR_EXTERNAL, cv2.CHAIN_APPROX_NONE)
    cv2.drawContours(plein, cnt, -1, 255, cv2.FILLED)
# les anses de la coupe : le fond s'y voit, enfermé. Seuls des trous larges et du gris exact du fond sont rouverts
# (une photo en noir et blanc a aussi des gris neutres, mais jamais un aplat de cette taille à cette valeur).
nc, labc, stc, _ = cv2.connectedComponentsWithStats(cand, connectivity=4)
for i in range(1, nc):
    if i in bords or stc[i][4] < 900:
        continue
    zone = labc == i
    if plein[zone].min() == 255 and np.abs(val[zone] - 128).mean() < 2.5 and (np.abs(val[zone] - 128) <= 4).mean() > 0.97:
        plein[zone] = 0
        print("trou rouvert :", stc[i][:5])
plein = cv2.erode(plein, np.ones((3, 3), np.uint8))  # rogne le liseré gris de l'anticrénelage
alpha_objet = cv2.GaussianBlur(plein, (0, 0), 0.8)
# l'ombre : ce que le fond a de plus sombre que 128, en noir translucide, seulement près d'un objet
ombre = np.clip((128 - val) * 2.4, 0, 150).astype(np.uint8)
ombre[plein > 0] = 0
pres = cv2.dilate(plein, cv2.getStructuringElement(cv2.MORPH_ELLIPSE, (71, 71)))
ombre[pres == 0] = 0
ombre = cv2.GaussianBlur(ombre, (0, 0), 1.2)
a = np.maximum(alpha_objet, ombre)
rgb = np.where(alpha_objet[..., None] > 0, im, 0).astype(np.uint8)  # sous l'ombre : noir
rgba = np.dstack([rgb, a])
# une case par objet, dans l'ordre de lecture
boites = sorted([st[i][:4] for i in gros], key=lambda b: (b[1] + b[3] // 2 > h // 2, b[0]))
M = 26
echelle = (HAUT - 4) / max(b[3] + 2 * M for b in boites)
planche = []
for nom, (x, y, bw, bh) in zip(NOMS, boites):
    x0, y0, x1, y1 = max(0, x - M), max(0, y - M), min(w, x + bw + M + 14), min(h, y + bh + M)
    c = rgba[y0:y1, x0:x1]
    c = cv2.resize(c, None, fx=echelle, fy=echelle, interpolation=cv2.INTER_AREA)
    ch, cw = c.shape[:2]
    cote_l = max(cw + 8, HAUT)
    toile = np.zeros((HAUT, cote_l, 4), np.uint8)
    oy, ox = HAUT - ch - 2, (cote_l - cw) // 2  # posé en bas : les objets partagent la même ligne de sol
    toile[oy:oy + ch, ox:ox + cw] = c
    cv2.imwrite("%s/%s.png" % (sortie, nom), toile)
    print(nom, toile.shape[1], toile.shape[0])
    planche.append(toile)
# contrôle : les huit sur un fond de bois clair puis de papier
lw = sum(p.shape[1] for p in planche) + 20 * 9
ctrl = np.zeros((HAUT * 2 + 60, lw, 3), np.uint8)
ctrl[:HAUT + 30] = (150, 196, 222)
ctrl[HAUT + 30:] = (60, 80, 104)
for rang in range(2):
    x = 20
    for p in planche:
        y = 15 + rang * (HAUT + 30)
        al = p[..., 3:4].astype(np.float32) / 255.0
        zone = ctrl[y:y + HAUT, x:x + p.shape[1]]
        zone[:] = (p[..., :3].astype(np.float32) * al + zone.astype(np.float32) * (1 - al)).astype(np.uint8)
        x += p.shape[1] + 20
cv2.imwrite(controle, cv2.resize(ctrl, None, fx=0.6, fy=0.6, interpolation=cv2.INTER_AREA))
