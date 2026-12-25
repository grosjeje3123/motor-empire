#!/bin/sh
# 0.15a4 : voitures des années soixante et soixante-dix (outils/vehicules3d/epoque/generer.py), mêmes rendus que les
# séries de 1950 : planches 16 directions (rues, à 62 px/m : 82 pesait trop en
# mémoire), trois grandes vues de trois quarts (conception, Salon, une du journal) et la petite (vitrines, fiches).
#   rendre_epoque.sh <dossier des .glb>
cd "$(dirname "$0")/../.."
GLB=${1:-/tmp/glb}
export GLB
ls "$GLB"/*.glb | xargs -P 2 -I{} sh -c '
n=$(basename {} .glb)
case $n in montclair*) p="#213f70";; adler*) p="#5a2346";; *) p="#1f4f36";; esac
G() { timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|lecture impossible"; }
G --glb={} --sortie=res://assets/voitures3d/$n.png --px=62 "--peinture=$p"
G --glb={} --sortie=res://assets/voitures_grandes/$n.png --px=112 --case=640 --decalage=50 --vues=4,5,6 "--peinture=$p"
G --glb={} --sortie=res://assets/voitures_marque/$n.png --px=70 --case=384 --essai "--peinture=$p"
'
echo fini
