"""Les planches de l'évolution temporelle (0.14a3) : le mobilier urbain par époque et les deux-roues.
Planches de GPT dans outils/epoque/planches (fond gris uni, objets en grille).
- mobilier.png : 16 objets (4 × 4) -> assets/mobilier/<nom>.png, au double de la taille d'affichage comme le reste
  du mobilier (jeu/mobilier.gd, ECHELLE 0,5), le pied au milieu du bas ;
- deux_roues.png : 8 sujets, chacun vu de trois quarts avant (il roule vers le bas à gauche) puis de trois quarts
  arrière (vers le haut à droite) -> assets/deux_roues/<nom>.png, les deux vues côte à côte dans des cases égales.
Le fond vu à travers les roues et les vitres est retiré. Affiche les entrées à recopier dans le jeu.
    python3 -I outils/epoque/decouper.py /tmp/controle
"""
import os
import sys
import cv2
import numpy as np

ICI = os.path.dirname(os.path.abspath(__file__))
RACINE = os.path.join(ICI, "..", "..")
controle = sys.argv[1] if len(sys.argv) > 1 else "/tmp"

# nom, hauteur affichée à l'écran (pixels au zoom 1 ; un passant en fait 73)
MOBILIER = [("reverbere_ancien", 128), ("reverbere_moderne", 142), ("feu_tricolore", 112), ("panneau_ancien", 100),
            ("sens_interdit", 92), ("abribus", 100), ("cabine", 104), ("pompe_ancienne", 88),
            ("pompe_moderne", 74), ("vespasienne", 98), ("kiosque", 118), ("horloge", 128),
            ("poteau_bois", 170), ("poteau_beton", 170), ("poubelle", 38), ("panneau_affichage", 112)]
# nom, hauteur affichée
DEUX_ROUES = [("cycliste", 84), ("cycliste_femme", 84), ("cycliste_ouvrier", 84), ("facteur", 84),
              ("velomoteur", 84), ("scooter", 80), ("triporteur", 82), ("charrette", 96)]


# 0.15a1 : les planches de 1960–1975 (mobilier_70.png, deux_roues_70.png), au même format
MOBILIER_70 = [("reverbere_crosse", 156), ("reverbere_boule", 112), ("feu_potence", 128), ("panneau_limitation", 96),
               ("panneau_cedez", 92), ("parcmetre", 60), ("cabine_alu", 104), ("abribus_70", 100),
               ("boite_jaune", 62), ("corbeille", 44), ("banc_beton", 42), ("panneau_4x3", 112),
               ("pompe_70", 76), ("borne_incendie", 36), ("jardiniere", 36), ("transformateur", 66)]
DEUX_ROUES_70 = [("solex", 84), ("mobylette", 84), ("scooter_60", 80), ("moto", 82),
                 ("velo_course", 80), ("mini_velo", 80), ("facteur_mobylette", 84), ("triporteur_moteur", 84)]


def masque(cell, tol=13, trous=9, mini_trou=45):
    """L'objet d'une case : tout ce qui n'est pas le fond relié au bord, moins le fond enfermé (roues, vitres)."""
    c = cell.astype(np.int16)
    bg = np.median(np.concatenate([c[0], c[-1], c[:, 0], c[:, -1]]), axis=0)
    d = np.abs(c - bg).max(axis=2)
    n, lab = cv2.connectedComponents((d <= tol).astype(np.uint8), connectivity=4)
    bord = set(np.unique(np.concatenate([lab[0], lab[-1], lab[:, 0], lab[:, -1]]))) - {0}
    obj = (~np.isin(lab, list(bord))).astype(np.uint8)
    obj = cv2.morphologyEx(obj, cv2.MORPH_OPEN, np.ones((3, 3), np.uint8))
    if trous > 0:
        n2, l2, st2, _ = cv2.connectedComponentsWithStats((d <= trous).astype(np.uint8), connectivity=4)
        for j in range(1, n2):
            if st2[j][4] >= mini_trou:
                obj[l2 == j] = 0
    # ne garder que les morceaux qui comptent (un béret détaché de sa tête compte ; une poussière non)
    n3, l3, st3, _ = cv2.connectedComponentsWithStats(obj, connectivity=8)
    for j in range(1, n3):
        if st3[j][4] < 120:
            obj[l3 == j] = 0
    return obj, bg


def detoure(cell, obj, bg):
    """RGBA : bord adouci, et la couleur du bord débarrassée du gris du fond."""
    al = cv2.GaussianBlur(cv2.erode(obj * 255, np.ones((2, 2), np.uint8)), (3, 3), 0.7).astype(np.float32) / 255.0
    col = cell.astype(np.float32)
    bord = (al > 0.02) & (al < 0.98)
    a = np.clip(al, 0.25, 1.0)[..., None]
    col = np.where(bord[..., None], (col - bg.astype(np.float32) * (1.0 - a)) / a, col)
    return np.dstack([np.clip(col, 0, 255), al * 255.0]).astype(np.uint8)


def reduire(rgba, f):
    pre = rgba.astype(np.float32)
    pre[..., :3] *= pre[..., 3:4] / 255.0
    w, h = max(1, int(round(rgba.shape[1] * f))), max(1, int(round(rgba.shape[0] * f)))
    r = cv2.resize(pre, (w, h), interpolation=cv2.INTER_AREA)
    a = r[..., 3:4]
    return np.dstack([np.clip(np.where(a > 0, r[..., :3] * 255.0 / np.maximum(a, 1e-3), 0), 0, 255), a]).astype(np.uint8)


def cases(im, cols, rangs, **reglages):
    """Les objets de la planche, rangés par case : chaque morceau va à la case où tombe son centre (les rangées de
    GPT ne tombent pas juste sur le quadrillage, et un béret peut être détaché de sa tête)."""
    h, w = im.shape[:2]
    obj, bg = masque(im, **reglages)
    n, lab, st, cen = cv2.connectedComponentsWithStats(obj, connectivity=8)
    par_case = {}
    for j in range(1, n):
        k = min(int(cen[j][1] * rangs / h), rangs - 1) * cols + min(int(cen[j][0] * cols / w), cols - 1)
        par_case.setdefault(k, []).append(j)
    for k in sorted(par_case):
        m = np.isin(lab, par_case[k]).astype(np.uint8)
        ys, xs = np.where(m > 0)
        y0, y1, x0, x1 = max(ys.min() - 3, 0), min(ys.max() + 4, h), max(xs.min() - 3, 0), min(xs.max() + 4, w)
        yield k, im[y0:y1, x0:x1], m[y0:y1, x0:x1], bg


def sur_fond(images, larg=1600):
    """Planche de contrôle : tous les objets sur un fond vert, pour voir les bords."""
    x = y = hmax = 0
    out = np.zeros((3000, larg, 3), np.uint8)
    out[:] = (96, 140, 110)
    for r in images:
        h, w = r.shape[:2]
        if x + w + 8 > larg:
            x, y, hmax = 0, y + hmax + 8, 0
        a = r[..., 3:4].astype(np.float32) / 255.0
        out[y:y + h, x:x + w] = (out[y:y + h, x:x + w] * (1 - a) + r[..., :3] * a).astype(np.uint8)
        x += w + 8
        hmax = max(hmax, h)
    return out[:y + hmax + 8]


def mobilier(planche="mobilier", liste=MOBILIER):
    im = cv2.imread(os.path.join(ICI, "planches", planche + ".png"))
    os.makedirs(os.path.join(RACINE, "assets", "mobilier"), exist_ok=True)
    vus = []
    print("# jeu/mobilier.gd, PIEDS :")
    for k, cell, obj, bg in cases(im, 4, 4, trous=7, mini_trou=45):
        nom, haut = liste[k]
        ys, xs = np.where(obj > 0)
        rgba = detoure(cell, obj, bg)[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
        r = reduire(rgba, 2.0 * haut / rgba.shape[0])
        r = cv2.copyMakeBorder(r, 2, 2, 2, 2, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
        # le pied : le milieu de ce qui touche le sol (le dixième du bas)
        bas = r[int(r.shape[0] * 0.9):, :, 3] > 80
        cx = np.where(bas.any(0))[0]
        pied = ((cx.min() + cx.max()) / 2.0, r.shape[0] - 2 - 0.035 * r.shape[0])
        cv2.imwrite(os.path.join(RACINE, "assets", "mobilier", nom + ".png"), r)
        print('\t"%s": Vector2(%.1f, %.1f),' % (nom, pied[0], pied[1]))
        vus.append(r)
    cv2.imwrite(os.path.join(controle, planche + ".png"), sur_fond(vus))


def deux_roues(fichier="deux_roues", liste=DEUX_ROUES):
    im = cv2.imread(os.path.join(ICI, "planches", fichier + ".png"))
    os.makedirs(os.path.join(RACINE, "assets", "deux_roues"), exist_ok=True)
    vues = {}
    for k, cell, obj, bg in cases(im, 4, 4, tol=12, trous=8, mini_trou=30):
        ys, xs = np.where(obj > 0)
        vues[k] = detoure(cell, obj, bg)[ys.min():ys.max() + 1, xs.min():xs.max() + 1]
    vus = []
    print("# jeu/carte.gd, DEUX_ROUES : nom -> [largeur d'une vue, pied]")
    for s, (nom, haut) in enumerate(liste):
        a, b = vues[2 * s], vues[2 * s + 1]
        f = 2.0 * haut / max(a.shape[0], b.shape[0])
        a, b = reduire(a, f), reduire(b, f)
        w = max(a.shape[1], b.shape[1]) + 4
        h = max(a.shape[0], b.shape[0]) + 4
        planche = np.zeros((h, 2 * w, 4), np.uint8)
        for i, v in enumerate((a, b)):
            x0 = i * w + (w - v.shape[1]) // 2
            planche[h - 2 - v.shape[0]:h - 2, x0:x0 + v.shape[1]] = v      # posés sur le bas, centrés
        cv2.imwrite(os.path.join(RACINE, "assets", "deux_roues", nom + ".png"), planche)
        print('\t"%s": [%d, Vector2(%.1f, %.1f)],' % (nom, w, w / 2.0, h - 2 - 0.10 * h))
        vus.append(planche)
    cv2.imwrite(os.path.join(controle, fichier + ".png"), sur_fond(vus))


os.makedirs(controle, exist_ok=True)
if "70" in sys.argv[2:]:
    mobilier("mobilier_70", MOBILIER_70)
    deux_roues("deux_roues_70", DEUX_ROUES_70)
else:
    mobilier()
    deux_roues()
