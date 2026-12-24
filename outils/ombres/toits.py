"""Le profil du toit de chaque bâtiment (0.14a2), pour la longueur de son ombre portée.
Pour chaque image de assets/batiments : sa taille et, sur 24 colonnes régulièrement espacées, la ligne du premier
pixel opaque en partant du haut (-1 : colonne vide). ville/ville.gd en tire la hauteur du bâtiment au-dessus de son
emprise au sol (_hauteur_batiment), sans lire une seule image au chargement.
    python3 -I outils/ombres/toits.py        (depuis la racine du projet)
"""
import json
from pathlib import Path
from PIL import Image
import numpy as np

N = 24
racine = Path(__file__).resolve().parents[2]
out = {}
for p in sorted((racine / "assets" / "batiments").glob("*.png")):
    a = np.asarray(Image.open(p).convert("RGBA"))[:, :, 3]
    h, w = a.shape
    prof = []
    for i in range(N):
        x0 = int(i * w / N)
        x1 = max(x0 + 1, int((i + 1) * w / N))
        col = (a[:, x0:x1] > 60).any(axis=1)
        ys = np.nonzero(col)[0]
        prof.append(int(ys[0]) if len(ys) else -1)
    out[p.stem] = [w, h, prof]
(racine / "assets" / "batiments" / "toits.json").write_text(json.dumps(out, separators=(",", ":")))
print(len(out), "bâtiments")
