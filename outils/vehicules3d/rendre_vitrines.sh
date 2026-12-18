#!/bin/sh
cd "$(dirname "$0")/../.."
G() { timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|lecture impossible"; }
for marque in minerva montclair adler; do
  case $marque in minerva) p="#1f4f36"; src=minerva;; montclair) p="#213f70"; src=montclair;; adler) p="#5a2346"; src=minerva;; esac
  for corps in berline break citadine coupe utilitaire; do
    G --glb=outils/vehicules3d/modeles/${src}_${corps}.glb --sortie=res://assets/voitures_marque/${marque}_${corps}.png --px=75 --case=384 --essai "--peinture=$p"
  done
done
for b in berline break citadine coupe utilitaire; do cp assets/voitures_marque/adler_$b.png assets/voitures/adler_$b.png; done
echo fini
