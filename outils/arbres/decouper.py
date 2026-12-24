"""Les arbres (0.11a6, patine) : découpe la planche de GPT (huit sujets sur fond gris : six arbres, un massif
d'arbustes, une haie) et les pose dans le gabarit des arbres du jeu — 200 × 260 pixels, le pied en (100, 248) —
pour que ville/ville.gd et le shader des saisons (jeu/saisons.gd) les prennent tels quels.
- détourage par l'écart au gris du fond, bord adouci, couleur du bord débarrassée du gris ;
- l'ombre portée du dessin est retirée : le jeu pose la sienne (ville/ville.gd, _ombre_ronde) ;
- le feuillage est ramené à la clarté des anciens arbres (0,265), que le shader des saisons suppose.
    python3 -I outils/arbres/decouper.py outils/arbres/Arbres_1955.png assets/campagne outils/arbres /tmp/controle.png"""
import sys
import cv2
import numpy as np

src, sortie, reserve, controle = sys.argv[1:5]
ECHELLE = 0.40
CLARTE = 0.265
L, H, PIED = 200, 260, (100, 248)
# dans l'ordre de lecture de la planche ; la haie n'est pas encore posée en ville : elle attend dans outils/arbres
NOMS = ["arbre_1", "arbre_2", "arbre_3", "arbre_4", "arbre_5", "arbre_6", "arbre_buisson", "haie"]

im = cv2.imread(src).astype(np.float32)
fond = np.median(im.reshape(-1, 3), axis=0)
ecart = np.abs(im - fond).max(axis=2)
chroma = im.max(axis=2) - im.min(axis=2)
alpha = np.clip((ecart - 7.0) / 20.0, 0.0, 1.0)
# l'ombre au sol : un gris sans couleur, plus sombre que le fond
ombre = (chroma < 9.0) & (im.mean(axis=2) < fond.mean() + 2.0) & (im.mean(axis=2) > 70.0)
plein = (alpha > 0.5).astype(np.uint8)
plein = cv2.morphologyEx(plein, cv2.MORPH_CLOSE, np.ones((15, 15), np.uint8))
n, lab, st, _ = cv2.connectedComponentsWithStats(plein, 8)
boites = sorted([st[i] for i in range(1, n) if st[i, 4] > 2000], key=lambda b: (b[1] > 500, b[0]))
assert len(boites) == len(NOMS), len(boites)

vues = []
for nom, (x, y, w, h, _) in zip(NOMS, boites):
    x0, y0, x1, y1 = max(0, x - 6), max(0, y - 6), min(im.shape[1], x + w + 6), min(im.shape[0], y + h + 6)
    c = im[y0:y1, x0:x1].copy()
    a = alpha[y0:y1, x0:x1].copy()
    o = ombre[y0:y1, x0:x1]
    bas = np.zeros_like(o)
    bas[int(o.shape[0] * (0.90 if nom != "haie" else 0.55)):] = True
    a[o & bas] = 0.0
    # petits trous dans l'écorce claire (un gris proche du fond) : rebouchés ; les jours du feuillage restent
    trous = cv2.morphologyEx((a > 0.5).astype(np.uint8), cv2.MORPH_CLOSE, np.ones((3, 3), np.uint8))
    a = np.maximum(a, trous * 0.999 * (a < 0.5) * (cv2.blur((a > 0.5).astype(np.float32), (5, 5)) > 0.7))
    a = cv2.GaussianBlur(a, (0, 0), 0.6)
    # le bord garde un peu du gris du fond : on le retire
    aa = np.maximum(a, 0.05)[..., None]
    c = np.clip((c - (1.0 - aa) * fond) / aa, 0.0, 255.0)
    # clarté du feuillage
    rgb = c[..., ::-1] / 255.0
    feuille = (a > 0.6) & ((rgb[..., 1] - np.maximum(rgb[..., 0], rgb[..., 2])) > 0.04)
    lum = float((rgb[feuille] @ np.array([0.3, 0.59, 0.11])).mean())
    c *= CLARTE / lum
    # un peu moins de jaune : les anciens arbres étaient d'un vert plus sourd, que les saisons recolorent
    c[..., 0] *= 1.10                                     # bleu
    # le pied : le milieu de ce qui touche le bas (hors haie, posée par son milieu)
    lignes = np.where((a > 0.5).any(axis=1))[0]
    bas_y = int(lignes[-1])
    cols = np.where((a[max(0, bas_y - 8):bas_y + 1] > 0.5).any(axis=0))[0]
    pied_x = float(cols.mean()) if nom != "haie" else float(np.where((a > 0.5).any(axis=0))[0].mean())
    M = np.float32([[ECHELLE, 0, PIED[0] - pied_x * ECHELLE], [0, ECHELLE, PIED[1] - (bas_y - 3) * ECHELLE]])
    taille = (L, H) if nom != "haie" else (L, H)
    rgba = np.dstack([c, a * 255.0])
    # réduction : l'alpha pèse la couleur, pour ne pas ramener du gris au bord
    pm = rgba.copy()
    pm[..., :3] *= rgba[..., 3:4] / 255.0
    r = cv2.warpAffine(pm, M, taille, flags=cv2.INTER_AREA, borderValue=(0, 0, 0, 0))
    k = np.maximum(r[..., 3:4] / 255.0, 1e-3)
    r[..., :3] = np.clip(r[..., :3] / k, 0, 255)
    r[..., 3] = np.where(r[..., 3] < 10, 0, r[..., 3])
    r = r.astype(np.uint8)
    cv2.imwrite("%s/%s.png" % (reserve if nom == "haie" else sortie, nom), r)
    ys, xs = np.where(r[..., 3] > 128)
    print(nom, "clarté d'origine %.3f" % lum, "boîte", xs.min(), ys.min(), xs.max(), ys.max(), "opaque", len(xs))
    f = np.full((H, L, 3), (120, 150, 138), np.float32)
    f = f * (1 - r[..., 3:4] / 255.0) + r[..., :3] * (r[..., 3:4] / 255.0)
    vues.append(f.astype(np.uint8))
cv2.imwrite(controle, np.vstack([np.hstack(vues[:4]), np.hstack(vues[4:])]))

# ----------------------------------------------------------------------------- les bosquets
# Les trois bosquets de la campagne (971 × 873, la pointe basse de la case en (485,5 ; 834)) étaient des arbres
# provisoires dessinés par le code : ils sont recomposés avec les nouveaux arbres, du fond vers l'avant.
BL, BH, BAS = 971, 873, (485.5, 834.0)
ESSENCES = ["arbre_1", "arbre_2", "arbre_3", "arbre_3", "arbre_1", "arbre_6"]
for k in range(3):
    r = np.random.RandomState(1955 + k)
    pts = []
    essais = 0
    while len(pts) < 19 and essais < 4000:
        essais += 1
        dx, dy = r.uniform(-1, 1), r.uniform(-1, 1)
        if abs(dx) + abs(dy) > 1.0:
            continue
        p = (BAS[0] + dx * 330.0, BAS[1] - 225.0 + dy * 165.0)
        if all((p[0] - q[0]) ** 2 + ((p[1] - q[1]) * 2.0) ** 2 > 92.0 ** 2 for q in pts):
            pts.append(p)
    toile = np.zeros((BH, BL, 4), np.float32)             # couleur prémultipliée
    ombres = np.zeros((BH, BL), np.float32)
    for (px, py) in pts:
        cv2.ellipse(ombres, (int(px + 14), int(py + 2)), (46, 15), 0, 0, 360, 1.0, -1, cv2.LINE_AA)
    ombres = cv2.GaussianBlur(ombres, (0, 0), 7) * 0.30
    toile[..., 3] = ombres
    for (px, py) in sorted(pts, key=lambda q: q[1]):
        a = cv2.imread("%s/%s.png" % (sortie, ESSENCES[r.randint(len(ESSENCES))]), cv2.IMREAD_UNCHANGED).astype(np.float32)
        if r.rand() < 0.5:
            a = a[:, ::-1]
            pied_x = L - 1 - PIED[0]
        else:
            pied_x = PIED[0]
        e = r.uniform(0.9, 1.12)
        a[..., :3] *= r.uniform(0.9, 1.08)
        M = np.float32([[e, 0, px - pied_x * e], [0, e, py - PIED[1] * e]])
        pm = a.copy()
        pm[..., :3] *= a[..., 3:4] / 255.0
        w_ = cv2.warpAffine(pm, M, (BL, BH), flags=cv2.INTER_LINEAR, borderValue=(0, 0, 0, 0))
        al = w_[..., 3:4] / 255.0
        toile[..., :3] = toile[..., :3] * (1 - al) + w_[..., :3]
        toile[..., 3:4] = toile[..., 3:4] * (1 - al) + al
    kk = np.maximum(toile[..., 3:4], 1e-3)
    out = np.dstack([np.clip(toile[..., :3] / kk, 0, 255), np.clip(toile[..., 3] * 255.0, 0, 255)]).astype(np.uint8)
    cv2.imwrite("%s/bosquet_%d.png" % (sortie, k + 1), out)
    ys, xs = np.where(out[..., 3] > 128)
    print("bosquet_%d" % (k + 1), len(pts), "arbres, boîte", xs.min(), ys.min(), xs.max(), ys.max())
