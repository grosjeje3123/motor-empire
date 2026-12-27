"""0.16a2 : l'usine modernisée (planche de GPT, 1969) -> assets/batiments/<module>_70.png, aux emprises des modules de 1950.
« calage » : [échelle, dx, dy] qui pose le nouveau dessin sur l'ancien dans sa case (contours superposés, recouvrement
de 0,94 à 0,98). Affiche les marges ajoutées autour de l'image d'origine (ville/ville.gd, USINE_70).
   python3 -I outils/batiments/usine_70/decouper.py"""
import json
from pathlib import Path
import cv2
import numpy as np
from PIL import Image

ICI = Path(__file__).resolve().parent
ASSETS = ICI.parents[2] / "assets/batiments"
CALAGE = {"halle_tete": [0.922, 19.026, 20.623], "halle_travee": [0.917, 22.752, 22.526], "halle_pignon": [0.93, 19.669, 16.747],
          "usine_bureaux": [1.022, -4.009, -11.797], "chaufferie": [0.977, 11.697, 12.372], "cheminee": [0.944, 29.557, 14.004]}
AJOURES = {"halle_travee": 25, "cheminee": 25}          # on voit au travers : charpente, haubans

planche = np.asarray(Image.open(ICI / "planche.png").convert("RGB")).astype(np.float32)
reperes = json.load(open(ICI / "reperes.json"))
for i, (nom, r) in enumerate(reperes.items()):
    x, y = 512 * (i % 3), 512 * (i // 3)
    im = planche[y:y + 512, x:x + 512]
    fond = np.median(np.concatenate([im[:8].reshape(-1, 3), im[-8:].reshape(-1, 3)]), 0)
    ecart = np.abs(im - fond).max(2)
    vide = (cv2.GaussianBlur(ecart, (0, 0), 0.7) < 6).astype(np.uint8)
    n, et, st, _ = cv2.connectedComponentsWithStats(vide, connectivity=4)
    bord = set(np.unique(np.concatenate([et[0], et[-1], et[:, 0], et[:, -1]]))) - {0}
    garde = {k for k in range(1, n) if k in bord or (nom in AJOURES and st[k, 4] > AJOURES[nom])}
    if nom == "halle_travee":                           # seulement sous la poutre du côté ouvert, pas dans les murs clairs
        garde = {k for k in garde if k in bord or st[k, 0] > 170}
    ext = np.isin(et, list(garde)).astype(np.uint8)
    plein = 1 - ext
    n, et, st, _ = cv2.connectedComponentsWithStats(plein)
    plein = (et == 1 + int(np.argmax(st[1:, 4]))).astype(np.uint8)
    ext = 1 - plein
    # bords : opacité d'après l'écart au fond, couleur débarrassée du fond
    pres = cv2.dilate(ext, np.ones((5, 5), np.uint8)) > 0
    a = np.where(ext > 0, 0.0, np.where(pres, np.clip(ecart / 38.0, 0.0, 1.0), 1.0)).astype(np.float32)
    interieur = cv2.erode(plein, np.ones((3, 3), np.uint8)) > 0
    a = np.where(interieur & (ecart < 38) & pres, np.maximum(a, 0.85), a)
    jour = np.zeros((512, 512), np.uint8)               # entre les poteaux, entre les haubans : l'opacité suit le dessin
    if nom == "halle_travee":
        cv2.fillConvexPoly(jour, np.array([(174, 322), (485, 150), (485, 222), (174, 416)]), 1)
    elif nom == "cheminee":
        jour[90:225, :224] = 1
        jour[90:225, 257:] = 1
    a = np.where((jour > 0) & (ecart < 60), np.clip((ecart - 5) / 55.0, 0, 1), a).astype(np.float32)
    c = np.clip((im - (1 - a[..., None]) * fond) / np.maximum(a[..., None], 0.05), 0, 255)
    s, dx, dy = CALAGE[nom]
    e = r["echelle"]
    ox, oy = r["coin"][0] - x, r["coin"][1] - y
    q = s / e
    T = np.array([[q, 0, (dx - ox) / e + r["boite"][0]], [0, q, (dy - oy) / e + r["boite"][1]]], np.float64)
    ancien = Image.open(ASSETS / f"{nom}.png")
    ys, xs = np.nonzero(a > 0.1)
    x0, x1 = T[0, 0] * xs.min() + T[0, 2], T[0, 0] * xs.max() + T[0, 2]
    y0, y1 = T[1, 1] * ys.min() + T[1, 2], T[1, 1] * ys.max() + T[1, 2]
    mg, mh = max(0, int(np.ceil(-x0)) + 2), max(0, int(np.ceil(-y0)) + 2)
    w = max(ancien.width, int(np.ceil(x1)) + 3) + mg
    h = max(ancien.height, int(np.ceil(y1)) + 3) + mh
    T[0, 2] += mg
    T[1, 2] += mh
    pm = np.dstack([c * a[..., None], a * 255]).astype(np.float32)
    k = 2                                               # suréchantillonné puis réduit : pas de crénelage
    z = cv2.warpAffine(pm, T * k, (w * k, h * k), flags=cv2.INTER_CUBIC)
    z = np.clip(cv2.resize(z, (w, h), interpolation=cv2.INTER_AREA), 0, 255)
    al = z[..., 3:] / 255
    rgb = np.where(al > 0.004, z[..., :3] / np.maximum(al, 0.004), 0)
    Image.fromarray(np.dstack([np.clip(rgb, 0, 255), z[..., 3]]).round().astype(np.uint8)).save(ASSETS / f"{nom}_70.png")
    print(f'	"{nom}": Vector2({mg}, {mh}),', (ancien.width, ancien.height), "->", (w, h))
