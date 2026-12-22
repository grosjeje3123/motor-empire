"""La patine des bâtiments (0.11a5) : les images de GPT sortaient comme neuves. Chaque façade reçoit, à partir de son
original (outils/patine/originaux) : salissures au pied des murs, coulures sous les toits et les fenêtres, suie en haut,
tuiles inégales, grandes nuances et grain. Tirage fixe par image. Les quartiers d'usines sont plus noirs que les villas.
    python3 -I outils/patine/salir.py [force]      puis : python3 -I outils/atlas/generer.py"""
import glob
import os
import sys
import zlib
import cv2
import numpy as np

RACINE = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
FORCE = float(sys.argv[1]) if len(sys.argv) > 1 else 1.55
NOIRS = ("usine", "depot", "entrepot", "coron", "cheminee", "chaufferie", "gare", "chevalement", "chateau_eau_usine", "industriel", "ouvrier", "pont", "terril")
PROPRES = ("villa", "casino", "grand_hotel", "chalet", "mairie", "banque", "hotel", "pavillons")


def bruit(rng, h, w, sy, sx):
    b = cv2.GaussianBlur(rng.standard_normal((h + 80, w + 80)).astype(np.float32), (0, 0), sx, sigmaY=sy)[40:h + 40, 40:w + 40]
    return (b - b.mean()) / (b.std() + 1e-6)


for f in sorted(glob.glob(RACINE + "/outils/patine/originaux/*/*.png")):
    nom = os.path.basename(f)[:-4]
    im = cv2.imread(f, cv2.IMREAD_UNCHANGED)
    if im.shape[2] == 3:
        im = np.dstack([im, np.full(im.shape[:2], 255, np.uint8)])
    h, w = im.shape[:2]
    rng = np.random.default_rng(zlib.crc32(nom.encode()))
    q = FORCE * (1.3 if nom.startswith(NOIRS) else 0.72 if nom.startswith(PROPRES) else 1.0)
    rgb = im[..., :3].astype(np.float32) / 255.0
    plein = im[..., 3] > 128
    # le liseré clair du découpage : au bord, une couleur nettement plus claire que l'intérieur voisin est remplacée
    dedans = cv2.erode(plein.astype(np.uint8), np.ones((5, 5), np.uint8)).astype(np.float32)
    poids = cv2.GaussianBlur(dedans, (0, 0), 2.2)
    voisin = cv2.GaussianBlur(rgb * dedans[..., None], (0, 0), 2.2) / np.maximum(poids, 1e-3)[..., None]
    ecart = (rgb - voisin) @ np.array([0.11, 0.59, 0.3], np.float32)
    bord = (im[..., 3] > 0) & (dedans < 0.5) & (poids > 0.02)
    m = (np.clip((ecart - 0.03) / 0.09, 0, 1) * bord)[..., None]
    rgb = rgb * (1 - m) + voisin * 0.86 * m
    y = np.arange(h, dtype=np.float32)[:, None]
    # hauteur au-dessus du pied, et profondeur sous le faîte, colonne par colonne
    bas = np.where(plein.any(0), h - 1 - np.argmax(plein[::-1], 0), 0).astype(np.float32)[None, :]
    haut = np.where(plein.any(0), np.argmax(plein, 0), h).astype(np.float32)[None, :]
    pied, faite = bas - y, y - haut
    grand, moyen = bruit(rng, h, w, 26, 26), bruit(rng, h, w, 7, 7)
    coul = bruit(rng, h, w, 17, 1.3)
    grain = bruit(rng, h, w, 0.7, 0.7)
    lum = rgb @ np.array([0.11, 0.59, 0.3], np.float32)
    # 1. salissures au pied : brun sombre, sur une hauteur irrégulière
    hp = 15 + 7 * np.clip(moyen, -1.5, 1.5)
    sale = np.clip(1 - pied / np.maximum(hp, 4), 0, 1) ** 1.3 * 0.42
    # 2. coulures verticales, surtout sur les parois claires
    sale += np.clip(coul - 0.35, 0, 2) * 0.13 * np.clip(lum * 1.5, 0.35, 1.0) * np.clip(faite / np.maximum(bas - haut, 1) * 2.2 - 0.25, 0.25, 1)   # peu sur les toits
    # 3. suie près du faîte
    sale += np.clip(1 - faite / 26, 0, 1) * (0.13 + 0.07 * moyen)
    # 4. plaques
    sale += np.clip(grand * 0.6 + moyen * 0.5 - 0.55, 0, 2) * 0.15
    sale = np.clip(sale * q, 0, 0.62)[..., None]
    crasse = np.array([0.17, 0.205, 0.235], np.float32)              # BGR : brun de suie
    out = rgb * (1 - sale) + (rgb * crasse * 1.5 + crasse * 0.16) * sale
    # tuiles et briques : le rouge varie, tire au brun par endroits
    rouge = np.clip((rgb[..., 2] - rgb[..., 0] * 1.35) * 3.0, 0, 1)
    out *= (1 + (moyen * 0.045 + grain * 0.03) * rouge * q)[..., None]
    brun = np.clip(grand * 0.5 + 0.35, 0, 1) * rouge * 0.20 * min(q, 1.2)
    out = out * (1 - brun[..., None]) + (lum[..., None] * np.array([0.62, 0.78, 1.05], np.float32)) * brun[..., None]
    # nuances d'ensemble, un peu moins de couleur, du grain
    out *= (1 + grand * 0.03 * q + grain * 0.022 * q)[..., None]
    g = (out @ np.array([0.11, 0.59, 0.3], np.float32))[..., None]
    out = g + (out - g) * (1 - 0.09 * min(q, 1.3))
    res = np.dstack([np.clip(out * 255, 0, 255), im[..., 3]]).round().astype(np.uint8)
    res[im[..., 3] == 0] = im[im[..., 3] == 0]
    cv2.imwrite(RACINE + "/assets/%s/%s.png" % (os.path.basename(os.path.dirname(f)), nom), res)
