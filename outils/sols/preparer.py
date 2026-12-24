"""Les sols végétaux (0.11a6, patine) : découpe la planche de GPT (2 × 2 : gazon, pré, herbe rase sur gravier, terre
nue) en quatre textures raccordables de 512 pixels, ramenées à une moyenne de 0,5 par canal comme les sols de rue
(outils/rues/preparer.py) : le shader du sol (ville/sol.gd) les multiplie par la couleur de la surface, qui garde donc
sa teinte de la palette et ses saisons ; la texture n'apporte que le brin d'herbe, la motte, le caillou.
    python3 -I outils/sols/preparer.py outils/sols/Sols_vegetaux_1955.png assets/sols /tmp/controle.png"""
import sys
import cv2
import numpy as np

NOMS = ["gazon", "pre", "herbe_rase", "terre_nue"]
CONTRASTE = {"gazon": 0.8, "pre": 0.8, "herbe_rase": 0.75, "terre_nue": 0.8}
T = 512

src, sortie, controle = sys.argv[1:4]
im = cv2.imread(src)
h, w = im.shape[:2]


def raccorder(c):
    """Fond les bords d'une matière sans motif : mélange avec l'image décalée d'une demi-taille."""
    n = c.shape[0]
    d = np.roll(c, (n // 2, n // 2), axis=(0, 1)).astype(np.float32)
    x = np.abs(np.linspace(-1, 1, n, dtype=np.float32))
    poids = np.clip((np.maximum(x[None, :], x[:, None]) - 0.72) / 0.22, 0, 1)   # 1 au bord, 0 au centre
    poids = cv2.GaussianBlur(poids, (0, 0), 6)[..., None]
    return c.astype(np.float32) * (1 - poids) + d * poids


planche = []
for k, nom in enumerate(NOMS):
    y0, x0 = (k // 2) * (h // 2), (k % 2) * (w // 2)
    c = im[y0 + 8:y0 + h // 2 - 8, x0 + 8:x0 + w // 2 - 8]
    n = min(c.shape[:2])
    c = raccorder(c[:n, :n])
    # les grandes plages plus claires ou plus sombres se verraient à chaque répétition : on les retire
    c = c - cv2.GaussianBlur(c, (0, 0), n / 7.0) + c.reshape(-1, 3).mean(axis=0)
    c = cv2.resize(c, (T, T), interpolation=cv2.INTER_AREA)
    moy = c.reshape(-1, 3).mean(axis=0)
    c = 0.5 + (c / moy - 1.0) * 0.5 * CONTRASTE[nom]      # moyenne 0,5 ; le relief et les nuances autour
    c = np.clip(c * 255.0, 0, 255).astype(np.uint8)
    cv2.imwrite("%s/%s.png" % (sortie, nom), c)
    planche.append(np.tile(c, (2, 2, 1)))
    print(nom, "moyenne", c.reshape(-1, 3).mean(axis=0).round(1), "écart-type", c.std().round(1))
cv2.imwrite(controle, np.vstack([np.hstack(planche[:2]), np.hstack(planche[2:])]))
