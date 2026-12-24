# Audit de la 0.13a1 (0.14a1) : les ouvertures, visage de ville par visage de ville. Pour chaque paire de quartiers :
# le projet que le jeu met en tête (jeu/projets.gd, comme l'écran de conception), son usine conseillée, puis huit
# trimestres sans rien toucher ; et, s'il y a un second projet, le même essai avec lui. Une ligne JSON par départ.
#   godot --headless --path . --script res://tests/diag_ouvertures.gd -- <graines> [visage,visage…|tous] [projets]
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const Projets = preload("res://jeu/projets.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _fonder(jeu, graine: int, visage: String, paire: Array) -> Array:
	jeu.nouvelle_partie("Minerva", graine, visage)
	var w = jeu.world
	var j = jeu.joueur
	var lots := {}
	for q in paire:
		lots[q] = E.free_lots(w, q)[0]
	if not C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": paire, "lots": lots})["ok"]:
		return []
	var rows: Array = C.execute(w, j, {"cmd": "market_study", "free": true})["rows"]
	return Projets.projets_depart(w, j, rows, "a")


func _jouer(jeu, pr: Dictionary) -> Dictionary:
	var w = jeu.world
	var j = jeu.joueur
	var r: Dictionary = pr["ligne"]
	C.execute(w, j, {"cmd": "resize_foundation", "capacity": int(pr["plan"]["cap"])})
	C.execute(w, j, {"cmd": "design_model", "name": "Première", "body": r["body"], "engine": r["engine"], "finish": r["finish"],
			"options": r["options"], "price": r["price"], "immediate": true})
	var profits := []
	for t in 8:
		C.advance(w)
		profits.append(int(j.profit_hist[-1]))
	return {"body": r["body"], "cap": int(pr["plan"]["cap"]), "rode": int(pr["plan"]["net_rode"]), "profits": profits, "faillite": j.bankrupt}


func _essai() -> void:
	var a := OS.get_cmdline_user_args()
	var jeu = root.get_node("Jeu")
	var cles := []
	for d in D.DISTRICTS:
		cles.append(d.key)
	var visages := [""]
	for x in D.REGLES_010["visages"]["liste"]:
		visages.append(x["cle"])
	if a.size() > 1 and a[1] != "tous":
		visages = Array(a[1].split(",")).map(func(x): return "" if x == "-" else x)
	for g in a[0].split(","):
		for vis in visages:
			for i in cles.size():
				for k in range(i + 1, cles.size()):
					var paire := [cles[i], cles[k]]
					var projets := _fonder(jeu, int(g), vis, paire)
					if projets.is_empty():
						continue
					if a.size() > 2 and a[2] == "projets":       # seulement ce que le jeu propose, sans jouer les deux ans
						print("JSON ", JSON.stringify({"graine": int(g), "visage": vis, "paire": paire, "projets": projets.map(func(x): return [x["ligne"]["body"],
								int(x["plan"]["net_rode"]), int(x["plan"]["cap"])])}))
						continue
					var ligne := {"graine": int(g), "visage": vis, "paire": paire, "premier": _jouer(jeu, projets[0])}
					if projets.size() > 1:
						var encore := _fonder(jeu, int(g), vis, paire)
						ligne["second"] = _jouer(jeu, encore[1])
					print("JSON ", JSON.stringify(ligne))
	print("FINI")
	quit()
