# Écrit les résultats attendus des scénarios aux règles 0.7 et suivantes, dont le moteur Godot est la référence.
# Les scénarios historiques (règles 0.6, issus du moteur Python) ne sont jamais réécrits.
#   godot --headless --path . --script res://tests/generer_attendus.gd [-- nom_du_scenario ...]
extends SceneTree

const S = preload("res://moteur/scenarios.gd")
const D = preload("res://moteur/D.gd")


func _init() -> void:
	D.charger()
	var only := OS.get_cmdline_user_args()
	for defn in S.load_scenarios():
		if defn.get("regles", "0.6") == "0.6" or (not only.is_empty() and not only.has(defn["nom"])):
			continue
		var tr := S.run_scenario(defn)
		var doc := {"scenario": defn["nom"], "moteur": "godot-" + String(defn.get("regles", "0.7")), "donnees": D.RAW["version_donnees"],
				"reponses": tr["reponses"], "trimestres": tr["trimestres"]}
		var f := FileAccess.open(ProjectSettings.globalize_path("res://reference/attendus/%s.json" % defn["nom"]), FileAccess.WRITE)
		f.store_string(JSON.stringify(doc, "", false, true))
		f.close()
		print("écrit : %s (%d trimestres)" % [defn["nom"], tr["trimestres"].size()])
	quit(0)
