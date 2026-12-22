#!/bin/sh
# 0.11a5 : le tracteur en 3D (tracteur.gd), gris Ferguson et rouge McCormick, avec charrue ou moissonneuse-lieuse.
cd "$(dirname "$0")/../.."
timeout 100 /opt/godot/godot --headless --path . -s res://outils/vehicules3d/tracteur.gd 2>&1 | grep "tracteur_\|ERROR"
for o in charrue moisson; do
  for t in "gris #8b8e8b" "rouge #7e3329"; do
    set -- $t
    timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- --glb=outils/vehicules3d/modeles/tracteur_$o.glb --sortie=res://assets/voitures3d/tracteur_${o}_$1.png --px=62 --case=320 --decalage=20 "--peinture=$2" 2>&1 | grep -E "SCRIPT ERROR|impossible|véhicule :"
  done
done
