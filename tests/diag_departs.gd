# Audit 0.10a22 : (1) « departs » : pour chaque paire de quartiers, la voiture que l'étude offerte conseille, puis
# huit trimestres sans rien toucher ; (2) « carriere » : une partie entière, passive ou jouée par l'IA, avec la raison
# d'arrêt de chaque trimestre. Une ligne JSON par partie.
#   godot --headless --path . --script res://tests/diag_departs.gd -- departs 7,23   |   -- carriere 7 passif|ia
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
static var CAPACITE := 200
static var VISAGE := ""          # 0.11a3 : « visages <graine> » compare les départs d'un visage de ville à l'autre


func _initialize() -> void:
	_essai.call_deferred()


func _fonder(jeu, graine: int, paire: Array) -> Dictionary:
	jeu.nouvelle_partie("Minerva", graine, VISAGE)
	var w = jeu.world
	var j = jeu.joueur
	var lots := {}
	for q in paire:
		lots[q] = E.free_lots(w, q)[0]
	var r: Dictionary = C.execute(w, j, {"cmd": "found", "capacity": CAPACITE, "dealers": paire, "lots": lots})
	if not r["ok"]:
		return {}
	var rows: Array = C.execute(w, j, {"cmd": "market_study", "free": true})["rows"]
	var tri := rows.duplicate()
	tri.sort_custom(func(a, b): return a["gain_here"] > b["gain_here"])
	var b: Dictionary = tri[0]
	C.execute(w, j, {"cmd": "design_model", "name": "Première", "body": b["body"], "engine": b["engine"], "finish": b["finish"],
			"options": b["options"], "price": b["price"], "immediate": true})
	return {"graine": graine, "paire": paire, "body": b["body"], "engine": b["engine"], "finish": b["finish"], "prix": b["price"],
			"gain": int(b["gain_here"]), "suivants": tri.slice(1).map(func(x): return [x["body"], int(x["gain_here"])]), "caisse0": int(j.cash)}


func _essai() -> void:
	var a := OS.get_cmdline_user_args()
	var jeu = root.get_node("Jeu")
	if a.size() > 3 or (a[0] == "departs" and a.size() > 2):
		CAPACITE = int(a[-1])
	var cles := []
	for d in D.DISTRICTS:
		cles.append(d.key)
	if a[0] == "visages":
		var liste := [""]
		for x in D.REGLES_010["visages"]["liste"]:
			liste.append(x["cle"])
		for vis in liste:
			VISAGE = vis
			var tous := []
			for i in cles.size():
				for k in range(i + 1, cles.size()):
					var f := _fonder(jeu, int(a[1]), [cles[i], cles[k]])
					if not f.is_empty():
						tous.append([f["gain"], f["paire"], f["body"], f["engine"], f["finish"], f["prix"]])
			tous.sort_custom(func(x, y): return x[0] > y[0])
			var riv := []
			for r in jeu.rivaux():
				riv.append([r.name, r.dealers, r.models.map(func(m): return m.spec.body), r.capacity])
			print("JSON ", JSON.stringify({"visage": vis, "clienteles": jeu.world.clienteles, "meilleurs": tous.slice(0, 4), "rivaux": riv}))
	elif a[0] == "departs":
		for g in a[1].split(","):
			for i in cles.size():
				for k in range(i + 1, cles.size()):
					var f := _fonder(jeu, int(g), [cles[i], cles[k]])
					if f.is_empty():
						continue
					var profits := []
					var ventes := []
					for t in 8:
						C.advance(jeu.world)
						profits.append(int(jeu.joueur.profit_hist[-1]))
						ventes.append(int(jeu.joueur.models[0].last.get("sold", 0)))
					f["profits"] = profits
					f["ventes"] = ventes
					f["caisse8"] = int(jeu.joueur.cash)
					print("JSON ", JSON.stringify(f))
	else:
		var passif: bool = a[2] == "passif"
		var f := _fonder(jeu, int(a[1]), ["residentiel", "ouvrier"])
		var w = jeu.world
		var j = jeu.joueur
		if not passif:
			j.is_ai = true            # l'IA des concurrents prend les commandes de la marque du joueur
			IA.setup_ai(w, j)
		var raisons := []
		var valeurs := []
		while not jeu.finie():
			jeu.trimestre_suivant()
			raisons.append(jeu.raison(jeu.dernier_rapport))
			valeurs.append([int(j.value()), int(j.profit_hist[-1])])
		f["mode"] = a[2]
		f["raisons"] = raisons
		f["valeurs"] = valeurs
		f["faillite"] = j.bankrupt
		f["trimestres"] = raisons.size()
		f["modeles"] = j.models.size()
		f["capacite"] = j.capacity
		f["rivaux"] = jeu.rivaux().map(func(r): return [r.name, int(r.value()), r.bankrupt, r.capacity])
		print("JSON ", JSON.stringify(f))
	quit()
