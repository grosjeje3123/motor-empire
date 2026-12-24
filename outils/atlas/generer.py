"""L'atlas de la vue lointaine (0.11a4) : tous les dessins fixes de la ville (bâtiments, campagne, îlots), réduits de
moitié et réunis dans une seule image, pour que la carte graphique les dessine par paquets (ville/echelles.gd).
Les feuillages (arbre_*, bosquet_*) occupent le haut, les passants et le mobilier le bas : le shader des saisons
reconnaît chaque zone à sa hauteur dans l'atlas (feuillage teinté, toits enneigés, ou image telle quelle).
À relancer quand une image de ces dossiers change (tests/test_echelles.gd le vérifie).
    python3 -I outils/atlas/generer.py"""
import glob
import json
import os
import cv2
import numpy as np

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
LARGEUR, MARGE = 4096, 42      # marge vide : la neige lit jusqu'à 40 pixels au-dessus, les réductions débordent un peu


def reduire(im):
    """Réduction de moitié, couleurs pondérées par l'opacité (pas de liseré sombre)."""
    if im.shape[2] == 3:
        im = np.dstack([im, np.full(im.shape[:2], 255, np.uint8)])
    a = im[..., 3:].astype(np.float32) / 255.0
    pm = np.dstack([im[..., :3].astype(np.float32) * a, im[..., 3].astype(np.float32)])
    pm = cv2.copyMakeBorder(pm, 0, im.shape[0] % 2, 0, im.shape[1] % 2, cv2.BORDER_CONSTANT, value=(0, 0, 0, 0))
    r = cv2.resize(pm, (pm.shape[1] // 2, pm.shape[0] // 2), interpolation=cv2.INTER_AREA)
    rgb = r[..., :3] / np.maximum(r[..., 3:] / 255.0, 1e-3)
    return np.dstack([np.clip(rgb, 0, 255), r[..., 3]]).round().astype(np.uint8)


groupes = {True: [], False: [], "nu": []}
for d in ("pietons", "mobilier"):        # 0.11a6 : passants et mobilier, en bas de l'atlas, zone sans neige ni teinte
    for f in sorted(glob.glob("%s/assets/%s/*.png" % (RACINE, d))):
        im = cv2.imread(f, cv2.IMREAD_UNCHANGED)
        groupes["nu"].append(("res://" + os.path.relpath(f, RACINE), im.shape[1], im.shape[0], reduire(im)))
for d in ("batiments", "campagne", "ilots"):
    for f in sorted(glob.glob("%s/assets/%s/*.png" % (RACINE, d))):
        im = cv2.imread(f, cv2.IMREAD_UNCHANGED)
        nom = os.path.basename(f)
        groupes[nom.startswith(("arbre_", "bosquet_"))].append(("res://" + os.path.relpath(f, RACINE), im.shape[1], im.shape[0], reduire(im)))

toile = np.zeros((8192, LARGEUR, 4), np.uint8)
places, y, limite, limite_nu = {}, MARGE, 0, 0
for feuillage in (True, False, "nu"):
    if feuillage == "nu":
        limite_nu = y - MARGE // 2
    x, rang = MARGE // 2, 0
    for chemin, w, h, r in sorted(groupes[feuillage], key=lambda t: -t[3].shape[0]):
        rh, rw = r.shape[:2]
        if x + rw + MARGE // 2 > LARGEUR:
            x, y, rang = MARGE // 2, y + rang + MARGE, 0
        toile[y:y + rh, x:x + rw] = r
        places[chemin] = [x, y, w, h]          # coin dans l'atlas, taille de l'image d'origine
        x += rw + MARGE // 2
        rang = max(rang, rh)
    y += rang + MARGE
    if feuillage is True:
        limite = y - MARGE + 1
haut = (y + 3) // 4 * 4
cv2.imwrite(RACINE + "/assets/atlas/loin.png", toile[:haut])
json.dump({"echelle": 0.5, "hauteur": haut, "limite": limite, "limite_nu": limite_nu, "places": places}, open(RACINE + "/assets/atlas/loin.json", "w"), indent=0)
print(len(places), "images,", LARGEUR, "x", haut, ", feuillages jusqu'à", limite)
