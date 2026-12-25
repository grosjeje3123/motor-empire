#!/bin/sh
# 0.15a4 : les cinq séries de 1950 au même format que les suivantes — planche des rues à 62 px/m (la ville n'en montre que
# 44 au plus fort zoom sur la tablette ; 82 pesait 28 Mo par planche en mémoire) et trois grandes vues pour les écrans.
cd "$(dirname "$0")/../.."
for n in $(for s in minerva montclair adler moderne elegance; do for b in berline break citadine coupe utilitaire; do echo ${s}_$b; done; done); do echo $n; done | xargs -P 2 -I{} sh -c '
n={}; src=$n
case $n in montclair*) p="#213f70";; adler*) p="#5a2346"; src=minerva_${n#adler_};; *) p="#1f4f36";; esac
G() { timeout 300 xvfb-run -a -s "-screen 0 1280x720x24" /opt/godot/godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- "$@" 2>&1 | grep -E "SCRIPT ERROR|lecture impossible"; }
G --glb=outils/vehicules3d/modeles/$src.glb --sortie=res://assets/voitures3d/$n.png --px=62 "--peinture=$p"
G --glb=outils/vehicules3d/modeles/$src.glb --sortie=res://assets/voitures_grandes/$n.png --px=112 --case=640 --decalage=50 --vues=4,5,6 "--peinture=$p"
'
echo fini
