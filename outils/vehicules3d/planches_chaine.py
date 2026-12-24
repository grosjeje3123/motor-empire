"""Les planches des voitures de la chaîne (0.11a6), à partir des rendus de outils/vehicules3d/rendre_chaine.gd.
Par modèle, cinq cases de 448 × 208 l'une sous l'autre :
  0 caisse en blanc   1 caisse peinte, noire, sans roues   2 sa laque   3 voiture finie, noire   4 sa laque
La « laque » est la différence entre le rendu clair et le rendu noir : jeu/chaine.gd la dessine en addition par-dessus
le noir, multipliée par la peinture de la marque — huit teintes au choix du joueur, une seule planche.
    python3 -I outils/vehicules3d/planches_chaine.py /tmp/chaine assets/usine"""
import glob
import os
import sys
import cv2
import numpy as np

src, sortie = sys.argv[1:3]
H = 208
for f in sorted(glob.glob(src + "/*.png")):
    im = cv2.imread(f, cv2.IMREAD_UNCHANGED).astype(np.int16)
    cases = [im[k * H:(k + 1) * H] for k in range(5)]
    out = [cases[0]]
    for noir, clair in ((cases[1], cases[2]), (cases[3], cases[4])):
        laque = noir.copy()
        laque[..., :3] = np.clip(clair[..., :3] - noir[..., :3], 0, 255)
        # là où la peinture ne change rien (chromes, vitres, pneus), rien à ajouter
        laque[..., 3] = np.where(laque[..., :3].max(axis=2) < 6, 0, noir[..., 3])
        out += [noir, laque]
    nom = "%s/chaine_%s.png" % (sortie, os.path.basename(f)[:-4])
    cv2.imwrite(nom, np.vstack(out).astype(np.uint8))
    print(nom)
