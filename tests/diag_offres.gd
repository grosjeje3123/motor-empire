# Diagnostic des offres (règles 0.8) : une partie 1950-1960 du joueur scripté des scénarios, qui accepte (ou
# décline) toutes ses offres, face à Montclair et Adler. Affiche chaque offre faite, la réponse, les contrats,
# prêts et modernisations, et la valeur finale de chacun. Outil, pas test.
#   godot --headless --path . --script res://tests/diag_offres.gd -- [accepter|refuser] [graine] [fin]
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const S = preload("res://moteur/scenarios.gd")


func _initialize() -> void:
	D.charger()
	var args := OS.get_cmdline_user_args()
	var politique: String = args[0] if args.size() > 0 else "accepter"
	var graine := int(args[1]) if args.size() > 1 else 0
	var fin := int(args[2]) if args.size() > 2 else 1960
	var ordres: Array = []
	for defn in S.load_scenarios():
		if defn["nom"] == "trio_1950_1960":
			ordres = defn["ordres"]
	var w := IA.new_world(graine, false, null, graine == 0, fin, true, "0.8")
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	var vues := {}
	var compte := {}
	while w.t < w.end_t:
		for order in ordres:
			if int(order["t"]) == w.t:
				var a: Dictionary = order.duplicate(true)
				a.erase("t")
				C.execute(w, j, a)
		for o in w.offres:
			if not vues.has(o["id"]):
				vues[o["id"]] = true
				var c = null
				for x in w.companies:
					if x.name == o["company"]:
						c = x
				var ch := O.chiffres(w, c, o)
				var info := ""
				match o["type"]:
					"flotte": info = "marge %.0f €/voiture (au détail %.0f), usine %d %%" % [ch.get("marge", 0.0), ch.get("marge_detail", 0.0), int(100 * ch.get("util", 0.0))]
					"pret": info = "intérêts totaux %.0f €" % ch.get("interets", 0.0)
					"outillage": info = "économie %.0f €/trim., retour %.1f trimestres" % [ch.get("economie", 0.0), ch.get("retour", 0.0)]
				print("  %s  %-9s %-10s %s — %s" % [w.date(), o["company"], o["type"], O.resume(o), info])
				var k: String = o["company"] + "/" + o["type"]
				compte[k] = compte.get(k, 0) + 1
		for o in w.offres.filter(func(x): return x["company"] == j.name):
			var r := C.execute(w, j, {"cmd": "offer_accept" if politique == "accepter" else "offer_decline", "offer": o["id"]})
			print("           → %s" % r["message"])
		C.advance(w)
		for n in w.news:
			if n.begins_with("Commande de flotte") or n.begins_with("La commune confie") or n.begins_with("Votre prêt") or n.begins_with("Sans réponse"):
				print("           ~ %s : %s" % [w.date(), n])
		w.news.clear()
	print("offres faites : %s" % str(compte))
	for c in w.companies:
		var rep := {}
		for k in c.ai_mem:
			if String(k).begins_with("offres_"):
				rep[k.substr(7)] = c.ai_mem[k]
		print("  %-10s valeur %5.2f M€  outillage %.3f (%d)  prêts %s  contrats en cours %d%s  %s" % [c.name, c.value() / 1e6, c.outillage, c.outillage_n,
				str(c.prets.map(func(p): return int(p["restant"]))), c.contrats.size(), "  FAILLITE" if c.bankrupt else "", str(rep) if not rep.is_empty() else ""])
	quit(0)
