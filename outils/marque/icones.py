#!/usr/bin/env python3
"""0.15a4 : l'icône de l'application, à partir de l'écusson de GPT détouré (outils/marque/ecusson.png).
   icone.png (512, fenêtre et ancien Android), icone_avant.png / icone_fond.png (432, icône adaptative : l'écusson tient
   dans le cercle que tous les téléphones montrent).   python3 -I outils/marque/icones.py"""
import os
from PIL import Image
ICI = os.path.dirname(os.path.abspath(__file__))
S = os.path.join(ICI, "..", "..", "assets", "marque")
e = Image.open(os.path.join(ICI, "ecusson.png")).convert("RGBA")
e = e.crop(e.getbbox())
NUIT = (0, 9, 64, 255)
def pose(cote, taille, fond):
    im = Image.new("RGBA", (cote, cote), fond)
    k = taille / max(e.size)
    p = e.resize((round(e.width * k), round(e.height * k)), Image.LANCZOS)
    im.alpha_composite(p, ((cote - p.width) // 2, (cote - p.height) // 2))
    return im
pose(512, 478, NUIT).convert("RGB").save(os.path.join(S, "icone.png"))
pose(432, 252, (0, 9, 64, 0)).save(os.path.join(S, "icone_avant.png"))
Image.new("RGB", (432, 432), NUIT[:3]).save(os.path.join(S, "icone_fond.png"))
