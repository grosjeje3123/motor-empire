#!/bin/sh
# Exécute toutes les vérifications de Motor Empire, chacune avec un délai maximal, dans un dossier de données
# isolé (aucune sauvegarde personnelle n'est lue ni écrite). Code de sortie : nombre de tests en échec.
#   GODOT=/chemin/vers/godot tests/lancer_tests.sh
# Un test GDScript qui rencontre une erreur de script ne s'arrête pas tout seul : le délai le coupe et il
# compte comme un échec.
cd "$(dirname "$0")/.." || exit 99
GODOT="${GODOT:-godot}"
DONNEES="$(mktemp -d)"
export XDG_DATA_HOME="$DONNEES"
echecs=0

lancer() {   # nom, délai en secondes, puis la commande
	nom="$1"; delai="$2"; shift 2
	journal="$DONNEES/$nom.log"
	if timeout "$delai" "$@" > "$journal" 2>&1; then
		if grep -q "SCRIPT ERROR" "$journal"; then      # une erreur de script qui n'a pas arrêté le test
			echecs=$((echecs + 1))
			echo "ÉCHEC    $nom (erreur de script)"
			grep -A2 "SCRIPT ERROR" "$journal" | head -6 | sed 's/^/           /'
		else
			echo "réussi   $nom"
		fi
	else
		code=$?
		echecs=$((echecs + 1))
		if [ "$code" = 124 ]; then echo "ÉCHEC    $nom (délai de ${delai} s dépassé)"; else echo "ÉCHEC    $nom (code $code)"; fi
		grep -E "ÉCHEC|ÉCART|SCRIPT ERROR|non conforme" "$journal" | head -8 | sed 's/^/           /'
	fi
}

"$GODOT" --headless --path . --import > /dev/null 2>&1
lancer verifier           1800 "$GODOT" --headless --path . --script res://tests/verifier.gd
lancer test_sauvegarde     600 "$GODOT" --headless --path . --script res://tests/test_sauvegarde.gd
lancer test_migration_07   300 "$GODOT" --headless --path . --script res://tests/test_migration_07.gd
lancer test_reparation_07  300 "$GODOT" --headless --path . --script res://tests/test_reparation_07.gd
lancer test_etude          900 "$GODOT" --headless --path . --script res://tests/test_etude.gd
lancer test_repli          300 "$GODOT" --headless --path . --script res://tests/test_repli.gd
lancer test_offres         300 "$GODOT" --headless --path . --script res://tests/test_offres.gd
lancer test_corrections    400 "$GODOT" --headless --path . --script res://tests/test_corrections_08a8.gd
lancer test_decisions      300 "$GODOT" --headless --path . --script res://tests/test_decisions.gd
lancer test_coups          300 "$GODOT" --headless --path . --script res://tests/test_coups.gd
lancer test_reseau         300 "$GODOT" --headless --path . --script res://tests/test_reseau.gd
lancer test_apres_vente    300 "$GODOT" --headless --path . --script res://tests/test_apres_vente.gd
lancer test_variete        300 "$GODOT" --headless --path . --script res://tests/test_variete.gd
lancer test_suiveurs       300 "$GODOT" --headless --path . --script res://tests/test_suiveurs.gd
lancer test_bourse         300 "$GODOT" --headless --path . --script res://tests/test_bourse.gd
lancer test_complet        400 "$GODOT" --headless --path . --script res://tests/test_complet.gd
lancer test_ouvertures     300 "$GODOT" --headless --path . --script res://tests/test_ouvertures.gd
lancer test_usine          300 "$GODOT" --headless --path . --script res://tests/test_usine.gd
lancer test_carrefours     300 "$GODOT" --headless --path . --script res://tests/test_carrefours.gd
lancer test_exterieur      300 "$GODOT" --headless --path . --script res://tests/test_exterieur.gd
lancer test_suite          300 "$GODOT" --headless --path . --script res://tests/test_suite.gd
lancer test_villes         300 "$GODOT" --headless --path . --script res://tests/test_villes.gd
lancer test_avenir         600 "$GODOT" --headless --path . --script res://tests/test_avenir.gd
lancer test_reprise       2400 "$GODOT" --headless --path . --script res://tests/test_reprise.gd
lancer test_crises         900 "$GODOT" --headless --path . --script res://tests/test_crises.gd
lancer test_chronique      300 "$GODOT" --headless --path . --script res://tests/test_chronique.gd
lancer test_foncier        300 "$GODOT" --headless --path . --script res://tests/test_foncier.gd
lancer test_annexes        300 "$GODOT" --headless --path . --script res://tests/test_annexes.gd
lancer test_lignes         300 "$GODOT" --headless --path . --script res://tests/test_lignes.gd
lancer test_campagnes      600 "$GODOT" --headless --path . --script res://tests/test_campagnes.gd
lancer test_labos          300 "$GODOT" --headless --path . --script res://tests/test_labos.gd
lancer test_pot_de_vin     300 "$GODOT" --headless --path . --script res://tests/test_pot_de_vin.gd
lancer test_audit_a7       300 "$GODOT" --headless --path . --script res://tests/test_audit_a7.gd
# tests avec interface : sous xvfb s'il n'y a pas d'écran, sur l'écran s'il y en a un, sinon sans affichage
if command -v xvfb-run > /dev/null 2>&1 && [ -z "$DISPLAY" ] && [ -z "$WAYLAND_DISPLAY" ]; then
	AVANT='xvfb-run -a -s "-screen 0 1920x1080x24"'
	MODE="--rendering-driver opengl3"
elif [ -n "$DISPLAY" ] || [ -n "$WAYLAND_DISPLAY" ]; then
	AVANT=""
	MODE=""
else
	AVANT=""
	MODE="--headless"
fi
for essai in "test_evenements 400" "test_tour 580" "test_interface_18a4 900" "test_interface_18a3 900" "test_interface_18a2 900" "test_interface_18a1 900" "test_interface_17a1 580" "test_interface_16a5 500" "test_interface_16a4 400" "test_interface_16a3 400" "test_interface_16a2 400" "test_interface_16a1 400" "test_interface_15a7 400" "test_interface_15a6 400" "test_interface_15a5 400" "test_interface_15a4 400" "test_interface_15a3 400" "test_pincer 300" "test_offres_ui 300" "test_ville_ui 300" "test_interface_13 400" "test_interface_15 400" "test_interface_09 400" "test_interface_092 400" "test_interface_093 400" "test_interface_094 400" "test_temps 400" "test_partie_ui 900" "test_partie_1975 1800"; do
	set -- $essai
	eval lancer "$1" "$2" $AVANT '"$GODOT"' --path . $MODE --resolution 1920x1080 --script "res://tests/$1.gd"
done
echo "$echecs test(s) en échec ; journaux dans $DONNEES"
exit "$echecs"
