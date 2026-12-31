"""0.17a1 : photos « vues d'avion » tirées de la ville du jeu, pour les unes de 1961 à 1975 qui n'ont pas encore de photo de
presse -> assets/presse/<clé>_avion.jpg (noir et blanc, grain). Une photo <clé>.jpg passe toujours devant.
   captures : outils/vues_017.gd -- <dossier> photos ; puis python3 -I outils/presse/ville.py <dossier>"""
from pathlib import Path
import sys
import numpy as np
from PIL import Image, ImageFilter
S = Path(__file__).resolve().parents[2] / "assets/presse"
# clé -> centre du cadre et largeur, en fractions de la capture ; clarté
CADRES = {"foraine": (.52, .52, .82, 1.0), "grand_hiver": (.40, .42, .72, .84), "rallye": (.42, .52, .74, .84), "flamme": (.50, .42, .72, .84),
          "lune": (.52, .52, .86, 1.9), "pietonne": (.52, .46, .62, 1.05), "jubile": (.55, .42, .74, 1.0),
          "vice": (.52, .47, .44, 1.05), "scandale": (.49, .45, .40, .80)}          # 0.18a3 : captures d'outils/vues_crises.gd
PAYSAGE = sys.argv[2] if len(sys.argv) > 2 else "avion"         # 0.18a2 : « riviere » ou « interieur » -> <clé>_<paysage>.jpg
for cle, (x, y, l, clair) in CADRES.items():
    if not (Path(sys.argv[1]) / f"photo_{cle}.png").exists():
        continue
    im = Image.open(Path(sys.argv[1]) / f"photo_{cle}.png").convert("RGB")
    w, h = im.size
    lw = l * w
    lh = lw / 1.51
    x0 = min(max(0, x * w - lw / 2), w - lw)
    y0 = min(max(0, y * h - lh / 2), h - lh)
    im = im.crop((int(x0), int(y0), int(x0 + lw), int(y0 + lh))).resize((757, 501), Image.LANCZOS)
    a = np.asarray(im).astype(float) @ np.array([.34, .54, .12])
    a = np.clip(a * clair, 0, 255)
    lo, hi = np.percentile(a, [1.5, 98.5])
    a = np.clip((a - lo) / (hi - lo), 0, 1)
    a = a * a * (3 - 2 * a) * .55 + a * .45                         # contraste de tirage
    r = np.random.default_rng(len(cle))
    g = np.asarray(Image.fromarray((r.random((501, 757)) * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(.6))).astype(float) / 255 - .5
    v, u = np.mgrid[-1:1:501j, -1:1:757j]
    a = (a * 218 + 18 + g * 26) * (1 - .16 * (u * u + v * v))
    Image.fromarray(np.clip(a, 0, 255).astype("uint8")).save(S / f"{cle}_{PAYSAGE}.jpg", quality=86)
    print(cle)
