#!/bin/sh
# 0.15a4 : les voitures de la chaîne de l'usine des années soixante et soixante-dix.   rendre_chaine_epoque.sh <dossier des .glb>
cd "$(dirname "$0")/../.."
GLB=${1:-/tmp/glb}
rm -rf /tmp/chaine
timeout 900 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 \
    -s res://outils/vehicules3d/rendre_chaine.gd -- --sortie=/tmp/chaine --px=88 "$GLB"/moderne[67]0_*.glb "$GLB"/elegance[67]0_*.glb 2>&1 \
    | grep -E "SCRIPT ERROR|lecture impossible| m$"
python3 -I outils/vehicules3d/planches_chaine.py /tmp/chaine assets/usine
