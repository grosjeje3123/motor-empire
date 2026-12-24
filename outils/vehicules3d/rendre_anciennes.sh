#!/bin/sh
# 0.13a1 : les voitures d'avant-guerre (ancienne.gd), rendues comme les autres en 16 directions, à la peinture verte
# de base que le jeu repeint aux teintes d'époque (jeu/carte.gd, _teinte_epoque). Rendues à 56 px/m (82 pour les voitures
# des constructeurs) : des planches deux fois moins lourdes pour des voitures qu'on regarde moins.
cd "$(dirname "$0")/../.."
timeout 100 /opt/godot/godot --headless --path . -s res://outils/vehicules3d/ancienne.gd 2>&1 | grep "ancienne_\|ERROR"
for m in berline populaire; do
  timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- --glb=outils/vehicules3d/modeles/ancienne_$m.glb --sortie=res://assets/voitures3d/ancienne_$m.png --px=56 "--peinture=#1f4f36" 2>&1 | grep -E "SCRIPT ERROR|impossible|véhicule :"
done
