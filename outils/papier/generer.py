"""Le papier des fenêtres (0.11a3, patine) : un carton crème légèrement marbré et grenu, avec son filet doré et ses
coins arrondis, à poser en neuf morceaux (StyleBoxTexture, marges de 12, centre et bords répétés).
Le motif est périodique (256 pixels) : le centre et les bords se répètent sans raccord visible.
    python3 -I outils/papier/generer.py assets/interface/papier.png"""
import sys
import cv2
import numpy as np

PERIODE, MARGE, RAYON, FILET = 256, 12, 8, 2
PAPIER = np.array([0xd8, 0xe9, 0xf1], np.float32)   # f1e9d8 en BGR
OR = np.array([0x3e, 0x8a, 0xb0], np.float32)        # b08a3e en BGR

rng = np.random.default_rng(1955)


def bruit(sigma):
    """Bruit périodique lissé, ramené à un écart-type de 1."""
    b = rng.standard_normal((PERIODE, PERIODE)).astype(np.float32)
    b = cv2.GaussianBlur(np.tile(b, (3, 3)), (0, 0), sigma)[PERIODE:2 * PERIODE, PERIODE:2 * PERIODE]
    return (b - b.mean()) / b.std()


marbre = bruit(38.0) * 0.011 + bruit(11.0) * 0.007     # grandes nuances, à peine visibles
grain = bruit(0.7) * 0.012                              # le grain du papier
fibres = np.zeros((PERIODE, PERIODE), np.float32)       # quelques fibres plus sombres
for _ in range(70):
    x, y = rng.integers(0, PERIODE, 2)
    a = rng.uniform(0, np.pi)
    l = rng.uniform(4, 11)
    for dx in (-PERIODE, 0, PERIODE):
        for dy in (-PERIODE, 0, PERIODE):
            cv2.line(fibres, (int(x + dx), int(y + dy)), (int(x + dx + l * np.cos(a)), int(y + dy + l * np.sin(a))), 1.0, 1, cv2.LINE_AA)
fibres = cv2.GaussianBlur(fibres, (0, 0), 0.6) * -0.03
motif = 1.0 + marbre + grain + fibres

cote = PERIODE + 2 * MARGE
ys, xs = np.mgrid[0:cote, 0:cote]
m = motif[(ys - MARGE) % PERIODE, (xs - MARGE) % PERIODE]
fond = np.clip(PAPIER[None, None, :] * m[..., None], 0, 255)

# le contour arrondi et le filet, dessinés quatre fois plus grand puis réduits (bords lisses)
G = 4
masque = np.zeros((cote * G, cote * G), np.uint8)
dedans = np.zeros((cote * G, cote * G), np.uint8)


def arrondi(img, retrait, rayon):
    a, b, r = retrait * G, (cote - retrait) * G - 1, rayon * G
    cv2.rectangle(img, (a + r, a), (b - r, b), 255, -1)
    cv2.rectangle(img, (a, a + r), (b, b - r), 255, -1)
    for cx, cy in ((a + r, a + r), (b - r, a + r), (a + r, b - r), (b - r, b - r)):
        cv2.circle(img, (cx, cy), r, 255, -1, cv2.LINE_AA)


arrondi(masque, 0, RAYON)
arrondi(dedans, FILET, RAYON - FILET)
masque = cv2.resize(masque, (cote, cote), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
dedans = cv2.resize(dedans, (cote, cote), interpolation=cv2.INTER_AREA).astype(np.float32) / 255.0
rgb = fond * dedans[..., None] + OR[None, None, :] * (1.0 - dedans[..., None])
cv2.imwrite(sys.argv[1], np.dstack([rgb, masque * 255.0]).astype(np.uint8))
print(cote)
