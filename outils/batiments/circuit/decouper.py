#!/usr/bin/env python3
"""Circuit d'essai (0.10a12) : planche GPT d'un circuit sur un îlot (planche.png). On n'en garde que les
constructions — la tribune, la tour de chronométrage, le portail — car le terrain, la piste et le grillage sont
redessinés par le jeu à la taille de six îlots (ville/sol.gd, ville/circuit.gd).

Chaque construction est détourée par un polygone tracé à la main (le pied des murs), le fond gris uni étant
retiré par sa couleur. La tribune et la tour sont redressées à l'angle de la ville en deux pièces, de part et
d'autre de l'arête du coin avant (comme outils/batiments/interlocuteurs/redresser.py) : la base de la face
gauche passe de sa pente « sa » à K, celle de la face droite de « sb » à K, les verticales restent verticales.
Le portail, vu de face, est seulement détouré ; entre ses barreaux, le béton du dessin devient transparent.

Écrit assets/batiments/circuit_<nom>.png et affiche les entrées de ville/circuit.gd (ancre, largeurs au sol).

    python3 -I outils/batiments/circuit/decouper.py
"""
import os
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..", "..")
K = 0.63

# coin avant au sol, pentes des bases (gauche, droite), polygone du pied et du contour (pixels de la planche)
PIECES = {
    "tribune": dict(coin=(305.0, 381.0), sa=0.62, sb=0.56, poly=[
        (231, 337), (305, 382), (318, 372), (318, 364), (385, 327), (400, 323), (412, 331), (466, 302), (468, 292),
        (540, 251), (544, 246), (546, 130), (492, 62), (262, 192), (212, 229), (220, 242), (227, 292)]),
    "tour": dict(coin=(1322.0, 449.0), sa=0.61, sb=0.48, poly=[
        (1225, 125), (1404, 125), (1404, 228), (1388, 236), (1387, 418), (1322, 451), (1305, 447), (1295, 452),
        (1258, 430), (1252, 412), (1240, 400), (1240, 300), (1225, 232)]),
}
PORTAIL = dict(cadre=(660, 782, 872, 917), piliers=[(663, 704), (829, 870)], pied=(766.0, 910.0))


def masque_poly(shape, poly):
    m = np.zeros(shape[:2], np.uint8)
    cv2.fillPoly(m, [np.array(poly, np.int32)], 1)
    return m


def sans_fond(im, m, tol=10):
    """Retire du masque les pixels du fond gris uni qui touchent le bord du polygone (ciel entre les poteaux)."""
    bg = np.array([231, 231, 231], np.int16)
    d = np.abs(im.astype(np.int16) - bg).max(axis=2)
    fond = ((d <= tol) & (m > 0)).astype(np.uint8)
    n, lab, st, _ = cv2.connectedComponentsWithStats(fond, connectivity=4)
    for j in range(1, n):
        if st[j][4] > 12:
            m[lab == j] = 0
    return m


def redresser(im, m, coin, sa, sb):
    al = cv2.GaussianBlur((m * 255).astype(np.uint8), (3, 3), 0.7)
    rgba = np.dstack([im, al]).astype(np.float32)
    rgba[..., :3] *= rgba[..., 3:4] / 255.0
    C = np.array(coin)
    A_g = np.array([[1.0, 0.0], [K - sa, 1.0]])
    A_d = np.array([[1.0, 0.0], [sb - K, 1.0]])
    h, w = im.shape[:2]
    pts = np.array([[0, 0], [w, 0], [0, h], [w, h]], float)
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
    return res, Ct


def rogner(res, anc):
    ys, xs = np.where(res[..., 3] > 8)
    x0, y0 = max(xs.min() - 2, 0), max(ys.min() - 2, 0)
    return res[y0:ys.max() + 3, x0:xs.max() + 3], (anc[0] - x0, anc[1] - y0)


def main():
    im = cv2.imread(os.path.join(ICI, "planche.png"))
    for nom, p in PIECES.items():
        m = sans_fond(im, masque_poly(im.shape, p["poly"]))
        res, anc = redresser(im, m, p["coin"], p["sa"], p["sb"])
        res, anc = rogner(res, anc)
        xs = [q[0] for q in p["poly"]]
        gauche, droite = p["coin"][0] - min(xs), max(xs) - p["coin"][0]
        cv2.imwrite(os.path.join(RACINE, "assets", "batiments", "circuit_%s.png" % nom), res)
        print('\t"%s": [Vector2(%.1f, %.1f), %.1f, %.1f],' % (nom, anc[0], anc[1], gauche, droite))
    # portail : piliers pleins ; entre eux, le fer forgé (vert sombre) gardé, le béton clair rendu transparent
    x0, y0, x1, y1 = PORTAIL["cadre"]
    c = im[y0:y1, x0:x1].astype(np.float32)
    beton = np.array([176, 190, 203], np.float32)          # BGR du béton derrière la grille
    d = np.abs(c - beton).max(axis=2)
    a = np.clip((d - 30.0) / 30.0, 0.0, 1.0)
    xx = np.arange(x1 - x0)[None, :] + x0
    yy = np.arange(y1 - y0)[:, None] + y0
    # au-dessus de l'arc de la grille : rien (le béton et les bordures de la piste du dessin)
    arc = 792.0 + (np.abs(xx - 766.5) / 63.0) ** 2 * 30.0
    a = np.where(yy < arc, 0.0, a)
    # la grille : panneaux pleins en bas, rien dessous (l'ombre sur le béton)
    entre = (xx > 704) & (xx < 829)
    a = np.where(entre & (yy >= 878) & (yy <= 906), 1.0, a)
    a = np.where(entre & (yy > 906), 0.0, a)
    a = np.where(~entre & ~((xx > 663) & (xx < 870)), 0.0, a)
    # piliers : boule, chapeau, fût, socle (polygones de la planche)
    pil = np.zeros(a.shape, np.uint8)
    for cx in (685.0, 849.3):
        dx = cx - 685.0
        pts = [(-18.3, 806), (18.3, 806), (18.3, 825), (15, 825), (15, 893), (18.3, 893), (18.3, 915), (-20, 915),
               (-20, 893), (-15, 893), (-15, 825), (-18.3, 825)]
        cv2.fillPoly(pil, [np.array([(cx + px - x0, py - y0) for px, py in pts], np.int32)], 1)
        cv2.circle(pil, (int(round(cx - x0)), int(round(797.7 - y0))), 10, 1, -1)
        cv2.rectangle(pil, (int(cx - 5 - x0), int(803 - y0)), (int(cx + 5 - x0), int(808 - y0)), 1, -1)
    a = np.where(~entre, 0.0, a)
    b, g, r = c[..., 0], c[..., 1], c[..., 2]
    a = np.where((g > r + 4) & (r > b + 12) & (yy < 878), 0.0, a)       # buissons vus entre les barreaux
    a = np.where(yy < arc + 4, a * 0.4, a)                               # traînées au-dessus de l'arc
    a = np.maximum(a, pil.astype(np.float32))
    res = np.dstack([c, a * 255.0]).astype(np.uint8)
    res, anc = rogner(res, (PORTAIL["pied"][0] - x0, PORTAIL["pied"][1] - y0))
    cv2.imwrite(os.path.join(RACINE, "assets", "batiments", "circuit_portail.png"), res)
    print('\t"portail": [Vector2(%.1f, %.1f), %.1f, %.1f],' % (anc[0], anc[1], 207.0, 0.0))


main()
