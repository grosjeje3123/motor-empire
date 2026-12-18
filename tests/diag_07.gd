# Diagnostic d'équilibrage des règles 0.7 : joue des parties et résume chaque entreprise par année.
#   godot --headless --path . --script res://tests/diag_07.gd [-- nom_du_scenario ...]
extends SceneTree

const S = preload("res://moteur/scenarios.gd")
const D = preload("res://moteur/D.gd")


func _init() -> void:
	D.charger()
	var only := OS.get_cmdline_user_args()
	print("Terrains :")
	for k in D.LOTS_IN:
		for id in D.LOTS_IN[k]:
			var l = D.LOTS[id]
			var r := []
			for q in l.reach:
				if q != l.district and l.reach[q] > 0.0:
					r.append("%s %d%%" % [q.substr(0, 4), roundi(100 * l.reach[q])])
			print("  %-4s %-11s val %.2f  %6.0f €  propre %d%%  %s %s" % [id, k, l.valeur, l.cost, roundi(100 * l.reach[k]),
					"VITRINE" if l.vitrine else "       ", ", ".join(r)])
	for defn in S.load_scenarios():
		if not only.is_empty() and not only.has(defn["nom"]):
			continue
		var tr := S.run_scenario(defn)
		print("\n== %s (règles %s)" % [defn["nom"], defn.get("regles", "0.6")])
		for rep in tr["reponses"]:
			if not rep["ok"] or rep["cmd"] in ["dealer_open", "found"]:
				print("   t%d %s : %s" % [rep["t"], rep["cmd"], rep["message"]])
		var qs: Array = tr["trimestres"]
		var noms := []
		for c in qs[0]["companies"]:
			noms.append(c["name"])
		for n in noms:
			var ligne := "  %-12s" % n
			var units := 0
			for i in qs.size():
				var c: Dictionary = {}
				for x in qs[i]["companies"]:
					if x["name"] == n:
						c = x
				units += int(c["units"])
				if i % 8 == 7 or i == qs.size() - 1:
					ligne += " | %s %4dv %5.1fM%s" % [qs[i]["date"].substr(3), units, c["value"] / 1e6, " FAILLITE" if c["bankrupt"] else ""]
					units = 0
			print(ligne)
			var last: Dictionary = {}
			for x in qs[-1]["companies"]:
				if x["name"] == n:
					last = x
			print("               concessions %s %s" % [str(last["dealers"]), str(last.get("lots", ""))])
			var gamme := []
			for m in last["models"]:
				if m[2] != "retire":
					gamme.append("%s %s %d€ (%d)" % [m[1], m[2], m[3], m[4]])
			print("               gamme : " + ", ".join(gamme))
	quit(0)
