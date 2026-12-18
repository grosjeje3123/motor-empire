#!/bin/sh
# Voitures des trois marques repeintes à la couleur de la marque : planches 16 directions (rues, parkings)
# et vue de trois quarts (vitrines, fiches).
cd "$(dirname "$0")/../.."
mkdir -p assets/voitures_marque
G() { timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|lecture impossible"; }
for marque in minerva montclair adler; do
  case $marque in minerva) p="#1f4f36"; src=minerva;; montclair) p="#213f70"; src=montclair;; adler) p="#5a2346"; src=minerva;; esac
  for corps in berline break citadine coupe utilitaire; do
    glb=outils/vehicules3d/modeles/${src}_${corps}.glb
    G --glb=$glb --sortie=res://assets/voitures3d/${marque}_${corps}.png --px=82 "--peinture=$p"
    G --glb=$glb --sortie=res://assets/voitures_marque/${marque}_${corps}.png --px=75 --essai "--peinture=$p"
    echo "$marque $corps"
  done
done
echo fini
