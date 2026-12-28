#!/bin/sh
# 0.16a3 : les avions du meeting (avion.gd), en 16 directions, sans ombre au sol.
cd "$(dirname "$0")/../.."
timeout 100 /opt/godot/godot --headless --path . -s res://outils/vehicules3d/avion.gd 2>&1 | grep "avion_\|ERROR"
for m in helice fleche delta; do
  timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- --glb=outils/vehicules3d/modeles/avion_$m.glb --sortie=res://assets/vehicules/avion_$m.png --px=20 --case=320 --decalage=0 --sansombre=1 2>&1 | grep -E "SCRIPT ERROR|impossible|véhicule :"
done
python3 -I outils/vehicules3d/patine_avions.py
