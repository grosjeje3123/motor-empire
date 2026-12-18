# Diagnostic de cadence des personnages (audit 0.7a5, P2) : une partie passive de 44 trimestres (fondation,
# première voiture conseillée, puis plus aucune décision), en facile, comme dans l'audit. On compte qui parle
# dans les rapports et combien de rapports restent sans voix. Outil, pas test : il affiche, il ne juge pas.
#   godot --headless --path . --script res://tests/diag_voix.gd -- [graine] [difficulté]
extends SceneTree

const D = preload("res://moteur/D.gd")
const P = preload("res://jeu/personnages.gd")


func _initialize() -> void:
	D.charger()
	var args := OS.get_cmdline_user_args()
	var graine := int(args[0]) if args.size() > 0 else 7
	var diff: String = args[1] if args.size() > 1 else "facile"
	var jeu = load("res://jeu/jeu.gd").new()
	jeu.difficulte = diff
	jeu.nouvelle_partie("Minerva", graine)
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ["residentiel", "centre"]}, false)
	jeu.commande({"cmd": "market_study", "free": true}, false)
	var best = null
	for r in jeu.etude:
		if r["gain_here"] != null and (best == null or r["gain_here"] > best["gain_here"]):
			best = r
	var r0: Dictionary = jeu.commande({"cmd": "design_model", "name": "Junior", "body": best["body"], "engine": best["engine"],
			"finish": best["finish"], "options": best["options"], "price": best["price"], "immediate": true}, false)
	print("première voiture : %s" % r0["message"])
	var compte := {}
	var n := {"rapports": 0, "muets": 0}
	jeu.trimestre_joue.connect(func(r):
		n["rapports"] += 1
		var v: Array = P.paroles(r, jeu)
		if v.is_empty():
			n["muets"] += 1
		for x in v:
			compte[x[0]] = compte.get(x[0], 0) + 1
			print("  %s  %-16s %s" % [r["date"], x[0], x[1].substr(0, 110)]))
	while not jeu.finie():
		jeu.trimestre_suivant()
	print("%d rapports, %d sans voix ; voix : %s ; fin : %s, valeur %.0f" % [n["rapports"], n["muets"], str(compte), jeu.world.date(), jeu.joueur.value()])
	jeu.free()
	quit(0)
