"""Les sols de rue (0.11a4, patine) : découpe la planche de GPT (2 × 2 : macadam, pavés, dalles de trottoir, terre
battue) en quatre textures raccordables de 512 pixels, ramenées à une moyenne de 0,5 par canal : le shader du sol
(ville/sol.gd) les multiplie par deux et par la couleur de la surface, qui garde donc sa teinte de la palette.
- pavés et dalles : recadrés sur un nombre entier de périodes du motif (trouvées par autocorrélation) ;
- macadam et terre : bords fondus avec l'image décalée d'une demi-période.
    python3 -I outils/rues/preparer.py outils/rues/Sols_rue_1955.png assets/rues /tmp/controle.png"""
import sys
import cv2
import numpy as np

NOMS = ["macadam", "paves", "dalles", "terre"]
MOTIF = {"paves": True, "dalles": True, "macadam": False, "terre": False}
CONTRASTE = {"macadam": 0.55, "paves": 0.85, "dalles": 0.7, "terre": 0.7}
T = 512

src, sortie, controle = sys.argv[1:4]
im = cv2.imread(src)
h, w = im.shape[:2]


def periode(g, axe, mini, maxi):
    """Période du motif le long d'un axe : le premier grand pic de l'autocorrélation du profil moyen."""
    p = g.mean(axis=1 - axe)
    p = p - p.mean()
    ac = np.correlate(p, p, "full")[len(p) - 1:]
    ac /= ac[0]
    return mini + int(np.argmax(ac[mini:maxi]))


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
    c = im[y0 + 6:y0 + h // 2 - 6, x0 + 6:x0 + w // 2 - 6]
    if MOTIF[nom]:
        g = cv2.cvtColor(c, cv2.COLOR_BGR2GRAY).astype(np.float32)
        py = periode(g, 0, 12, 140)                       # hauteur d'un rang
        # les rangs sont décalés d'un demi-motif : la période horizontale se lit sur un seul rang
        px = periode(g[:max(4, py - 6)], 1, 12, 200)
        ny = (c.shape[0] // py) // 2 * 2                  # nombre pair de rangs : le décalage se referme
        nx = c.shape[1] // px
        print(nom, "périodes", px, py, "→", nx, "×", ny)
        c = c[:ny * py, :nx * px].astype(np.float32)
    else:
        n = min(c.shape[:2])
        c = raccorder(c[:n, :n])
    c = cv2.resize(c, (T, T), interpolation=cv2.INTER_AREA)
    moy = c.reshape(-1, 3).mean(axis=0)
    c = 0.5 + (c / moy - 1.0) * 0.5 * CONTRASTE[nom]      # moyenne 0,5 ; le relief et les nuances autour
    c = np.clip(c * 255.0, 0, 255).astype(np.uint8)
    cv2.imwrite("%s/%s.png" % (sortie, nom), c)
    planche.append(np.tile(c, (2, 2, 1))[:768, :768])
cv2.imwrite(controle, np.hstack(planche))
