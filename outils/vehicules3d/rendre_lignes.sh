#!/bin/sh
# 0.10a2 : les deux lignes de carrosserie du joueur, modèles 3D de GPT (série « moderne » = ligne a, série « elegance »
# = ligne b), à la peinture verte de base que le jeu repeint à la couleur de la marque : planches 16 directions (rues,
# conception, une du journal) et vue de trois quarts (vitrines, fiches, boutons de ligne).
cd "$(dirname "$0")/../.."
mkdir -p assets/voitures_marque
G() { timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|lecture impossible|véhicule :"; }
p="#1f4f36"
for serie in ${SERIES:-moderne elegance}; do
  for corps in ${CORPS:-berline break citadine coupe utilitaire}; do
    glb=outils/vehicules3d/modeles/${serie}_${corps}.glb
    G --glb=$glb --sortie=res://assets/voitures3d/${serie}_${corps}.png --px=82 "--peinture=$p"
    G --glb=$glb --sortie=res://assets/voitures_marque/${serie}_${corps}.png --px=75 --case=384 --essai "--peinture=$p"
    cp assets/voitures_marque/${serie}_${corps}.png assets/voitures/${serie}_${corps}.png
    echo "$serie $corps"
  done
done
echo fini
