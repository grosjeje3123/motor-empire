"""0.16a3 : les seize photos de presse (quatre planches de GPT) -> assets/presse/<clé>.jpg, sans la bande blanche.
   python3 -I outils/presse/decouper.py"""
from pathlib import Path
import numpy as np
from PIL import Image
ICI = Path(__file__).resolve().parent
S = ICI.parents[1] / "assets/presse"
S.mkdir(exist_ok=True)
CLES = {1: ["acier", "greves", "froid", "drame"], 2: ["suez", "rationnement", "conges", "ralentissement"],
        3: ["marche_commun", "croissance", "mai68", "petrole"], 4: ["securite", "essence", "tour", "meeting"]}
for k, cles in CLES.items():
    im = Image.open(ICI / f"planche_{k}.png").convert("L")
    a = np.asarray(im).astype(float)
    h, l = a.shape
    blanc = lambda v, m: [i for i in range(m - 30, m + 30) if v[i] > 249]
    c, r = blanc(a.mean(0), l // 2), blanc(a.mean(1), h // 2)
    x0, x1, y0, y1 = min(c) - 3, max(c) + 4, min(r) - 3, max(r) + 4
    for i, cle in enumerate(cles):
        b = (0 if i % 2 == 0 else x1, 0 if i < 2 else y1, x0 if i % 2 == 0 else l, y0 if i < 2 else h)
        p = im.crop((b[0] + 2, b[1] + 2, b[2] - 2, b[3] - 2))
        p.save(S / f"{cle}.jpg", quality=86)
        print(cle, p.size)
