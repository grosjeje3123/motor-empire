"""Textures de champs (GPT, décembre 2026) : 1024 -> 512 px, teintes rapprochées de celles de la ville.
   python3 -I outils/champs/preparer.py <dossier des quatre PNG>"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image
CIBLES = {"Labour": ("labour", (120, 97, 76)), "Ble_printemps": ("ble_printemps", (138, 145, 88)),
          "Ble_ete": ("ble_ete", (190, 165, 110)), "Chaume": ("chaume", (190, 166, 120))}
sortie = Path(__file__).resolve().parents[2] / "assets" / "champs"
for nom, (cle, cible) in CIBLES.items():
    im = Image.open(Path(sys.argv[1]) / (nom + ".png")).convert("RGB")
    # réduction raccordable : 2 px exactement pour 1
    a = np.asarray(im.reduce(2)).astype(np.float32)
    a *= np.asarray(cible, np.float32) / a.mean((0, 1))
    a = np.clip(a, 0, 255)
    Image.fromarray(a.astype(np.uint8)).save(sortie / (cle + ".png"))
    print(cle, a.mean((0, 1)).round(1))
