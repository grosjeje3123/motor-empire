#!/bin/sh
# 0.17a1 : planches de la fête foraine. rendre.sh <dossier des .glb>. Le manège et les chaises ont quatorze places : huit vues
# de 22,5° en 22,5° en font huit images de rotation qui se suivent (22,5° = 7/8 d'un quatorzième de tour).
cd "$(dirname "$0")/../.."
R() { nom=$1; shift; glb=$1; shift
  timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- --glb=$glb --sortie=res://assets/foraine/$nom.png --px=36 "$@" 2>&1 | grep -E "SCRIPT ERROR|impossible|véhicule :|planche"; }
D=$1; shift
V() { [ -z "$SEUL" ] || echo " $SEUL " | grep -q " $1 "; }
V roue_arriere && R roue_arriere $D/roue_arriere.glb --vues=12 --case=768 --decalage=160 --sansombre
V roue_avant && R roue_avant $D/roue_avant.glb --vues=12 --case=768 --decalage=160 --sansombre
V nacelle && for c in "rouge #a3332a" "jaune #d9a441" "bleu #2f5c86"; do set -- $c; R nacelle_$1 $D/nacelle.glb --vues=4 --case=128 --decalage=30 --sansombre "--peinture=$2"; done
V manege && R manege $D/manege.glb --vues=0,7,6,5,4,3,2,1 --case=416 --decalage=70
V chaises && R chaises $D/chaises.glb --vues=0,7,6,5,4,3,2,1 --case=480 --decalage=100
V autos && R autos $D/autos.glb --vues=12 --case=672 --decalage=60
for s in tir loterie confiserie; do V stand_$s && R stand_$s $D/stand_$s.glb --vues=12 --case=288 --decalage=40; done
V caravane && for c in "creme #cfc3a2" "vert #7fa08c"; do set -- $c; R caravane_$1 $D/caravane.glb --vues=4 --case=320 --decalage=30 "--peinture=$2"; done
python3 -I outils/foraine/patine.py
