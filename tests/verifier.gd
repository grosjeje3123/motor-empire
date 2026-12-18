# Rejoue les sept scénarios de référence et compare au moteur Python.
#   godot --headless --path . --script res://tests/verifier.gd [-- nom_du_scenario ...]
extends SceneTree

const S = preload("res://moteur/scenarios.gd")


func _init() -> void:
	var only := OS.get_cmdline_user_args()
	var all_good := true
	var t_all := Time.get_ticks_msec()
	for defn in S.load_scenarios():
		if not only.is_empty() and not only.has(defn["nom"]):
			continue
		var t0 := Time.get_ticks_msec()
		var trace := S.run_scenario(defn)
		var ms := Time.get_ticks_msec() - t0
		var ref := S.load_reference(defn["nom"])
		var diffs := S.differences({"reponses": ref["reponses"], "trimestres": ref["trimestres"]},
				{"reponses": trace["reponses"], "trimestres": trace["trimestres"]})
		var q: int = trace["trimestres"].size()
		if defn.get("regles", "0.6") != "0.6":
			var fautes := _terrains_incoherents(trace)
			if not fautes.is_empty():
				all_good = false
				print("     TERRAINS : " + "; ".join(fautes.slice(0, 5)))
		print(" %-28s %3d trimestres  %6d ms  %s" % [defn["nom"], q, ms, "conforme" if diffs.is_empty() else "ÉCART"])
		if not diffs.is_empty():
			all_good = false
			var i := S.first_divergence(ref, trace)
			print("     premier trimestre divergent : %d" % i)
			for line in diffs:
				print("     " + line)
	print("Total : %d ms — %s" % [Time.get_ticks_msec() - t_all, "TOUT CONFORME" if all_good else "ÉCARTS"])
	quit(0 if all_good else 1)


## Règles 0.7 : à chaque fin de trimestre, une concession = un terrain, et un terrain = une concession.
func _terrains_incoherents(trace: Dictionary) -> Array:
	var fautes := []
	for qt in trace["trimestres"]:
		var pris := {}
		for c in qt["companies"]:
			if c["bankrupt"]:
				continue
			var lots: Array = c.get("lots", [])
			for i in c["dealers"].size():
				var id: String = lots[i] if i < lots.size() else ""
				if id == "":
					fautes.append("%s : %s sans terrain (t=%d)" % [c["name"], c["dealers"][i], qt["t"]])
				elif pris.has(id):
					fautes.append("%s : terrain %s déjà pris par %s (t=%d)" % [c["name"], id, pris[id], qt["t"]])
				else:
					pris[id] = c["name"]
	return fautes
