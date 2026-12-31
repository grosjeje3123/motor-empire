#!/bin/sh
# 0.18a2 : planches des péniches. rendre.sh <dossier des .glb>. Deux vues : l'avant vers +u, puis vers -u (la rivière suit u).
cd "$(dirname "$0")/../.."
mkdir -p assets/riviere
D=$1
for c in "charbon #7d2f26" "ecoutilles #2c5a7a"; do set -- $c
  timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- --glb=$D/peniche_$1.glb --sortie=res://assets/riviere/peniche_$1.png --px=26 --vues=0,8 --case=1120 --decalage=60 "--peinture=$2" 2>&1 | grep -E "SCRIPT ERROR|impossible|véhicule :|planche"
done
