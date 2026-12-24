#!/bin/sh
# Les voitures de la chaîne de l'usine (0.11a6) : rendu de profil des dix modèles du joueur, puis planches du jeu.
cd "$(dirname "$0")/../.."
rm -rf /tmp/chaine
timeout 600 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 \
    -s res://outils/vehicules3d/rendre_chaine.gd -- --sortie=/tmp/chaine \
    $(for s in moderne elegance; do for b in berline break citadine coupe utilitaire; do echo outils/vehicules3d/modeles/${s}_$b.glb; done; done) 2>&1 \
    | grep -E "SCRIPT ERROR|lecture impossible| m$"
python3 -I outils/vehicules3d/planches_chaine.py /tmp/chaine assets/usine
