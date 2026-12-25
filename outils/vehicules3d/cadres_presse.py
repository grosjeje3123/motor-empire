#!/usr/bin/env python3
"""Cadrage de la photo de presse (une du journal) : pour chaque planche 16 directions de assets/voitures3d, la boîte
de la vue de trois quarts avant (case 5), avec une marge, élargie au format 1,35 et tenue dans la case. Écrit
jeu/cadres_presse.gd (une constante), pour que le jeu n'ait pas à relire les pixels sur la tablette.

    python3 -I outils/vehicules3d/cadres_presse.py
"""
import glob
import os
from PIL import Image

RACINE = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "..")
VUE, MARGE, FORMAT = 5, 12, 1.35

lignes = []
for f in sorted(glob.glob(os.path.join(RACINE, "assets", "voitures3d", "*.png"))):
    grande = os.path.join(RACINE, "assets", "voitures_grandes", os.path.basename(f))      # 0.15a4 : la vue vient de là
    im = Image.open(grande if os.path.exists(grande) else f).convert("RGBA")
    cote = im.size[0] // 4 if im.size[0] == im.size[1] else im.size[1]
    x0, y0 = ((VUE % 4) * cote, (VUE // 4) * cote) if im.size[0] == im.size[1] else ((VUE - 4) * cote, 0)
    case = im.crop((x0, y0, x0 + cote, y0 + cote)).getchannel("A").point(lambda a: 255 if a > 40 else 0)
    b = case.getbbox()
    if b is None:
        continue
    l, t, r, btm = b[0] - MARGE, b[1] - MARGE, b[2] + MARGE, b[3] + MARGE
    w, h = r - l, btm - t
    if w / h < FORMAT:
        d = (h * FORMAT - w) / 2
        l, r = l - d, r + d
    else:
        d = (w / FORMAT - h) / 2
        t, btm = t - d, btm + d
    l, t = max(0, l), max(0, t)
    r, btm = min(cote, r), min(cote, btm)
    nom = os.path.basename(f)[:-4]
    lignes.append('\t"%s": Rect2(%d, %d, %d, %d),' % (nom, x0 + l, y0 + t, r - l, btm - t))

with open(os.path.join(RACINE, "jeu", "cadres_presse.gd"), "w", encoding="utf-8") as out:
    out.write("# Généré par outils/vehicules3d/cadres_presse.py : ne pas modifier à la main.\n")
    out.write("# Cadre de la vue de trois quarts avant (case 5) de chaque planche 3D, pour la photo de la une.\n")
    out.write("extends RefCounted\n\nconst CADRES := {\n" + "\n".join(lignes) + "\n}\n")
print(len(lignes), "cadres")
