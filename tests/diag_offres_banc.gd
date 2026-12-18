# Diagnostic des offres (règles 0.8) sur le banc d'équilibrage : pour une stratégie du joueur automatique,
# plusieurs graines, ce que chaque famille d'offres rapporte à chacun. « sans » retire une famille pour mesurer
# son effet (même graines).
#   godot --headless --path . --script res://tests/diag_offres_banc.gd -- stratégie graines fin sans coût_joueur
#   stratégie : libre | Populaire | Innovant | Généraliste | Premium ; sans : rien | flotte | pret | outillage | tout
extends SceneTree

const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const E = preload("res://moteur/moteur.gd")

const STRATEGIES := [null, "Populaire", "Innovant", "Généraliste", "Premium"]


func _init() -> void:
	D.charger()
	var args := OS.get_cmdline_user_args()
	var strat = null if args.size() < 1 or args[0] == "libre" else args[0]
	var n := int(args[1]) if args.size() > 1 else 5
	var fin := int(args[2]) if args.size() > 2 else 1960
	var sans: String = args[3] if args.size() > 3 else "rien"
	var cout_j := float(args[4]) if args.size() > 4 else 0.93
	var cumul := {}
	var gagne := 0
	for g in n:
		var graine := 1000 + 37 * g + (0 if strat == null else STRATEGIES.find(strat) * 7)
		var regles := "0.7" if sans == "tout" else "0.8"
		var w := IA.new_world(graine, strat == null, strat, false, fin, true, regles, 1.0, cout_j)
		for c in w.companies:
			for t in ["flotte", "pret", "outillage"]:
				if sans == t:
					c.offres_mem[t] = 1000000
		var marge := {}
		var penal := {}
		var prets := {}
		var vu_prets := {}
		while w.t < w.end_t:
			C.advance(w)
			w.news.clear()
			for c in w.companies:
				marge[c.name] = marge.get(c.name, 0.0) + c.last.get("fleet_rev", 0.0) - c.last.get("fleet_cogs", 0.0) - c.last.get("fleet_warranty", 0.0)
				penal[c.name] = penal.get(c.name, 0.0) + c.last.get("penalty", 0.0)
				for p in c.prets:
					if not vu_prets.has(str(c.name, p["id"])):
						vu_prets[str(c.name, p["id"])] = true
						prets[c.name] = prets.get(c.name, 0) + 1
		var tete := ""
		var best := -INF
		for c in w.companies:
			var k: String = "joueur" if c == w.companies[0] else c.name
			var v: float = 0.0 if c.bankrupt else c.value()
			if v > best:
				best = v
				tete = k
			var s: Dictionary = cumul.get(k, {"valeur": 0.0, "marge": 0.0, "penal": 0.0, "prets": 0, "outil": 0, "faillite": 0,
					"oui": {}, "non": {}})
			s["valeur"] += v / n
			s["marge"] += marge.get(c.name, 0.0) / n
			s["penal"] += penal.get(c.name, 0.0) / n
			s["prets"] += prets.get(c.name, 0)
			s["outil"] += c.outillage_n
			s["faillite"] += 1 if c.bankrupt else 0
			for kk in c.ai_mem:
				var ks := String(kk)
				if ks.begins_with("offres_"):
					var typ := ks.trim_prefix("offres_").trim_suffix("_oui").trim_suffix("_non")
					var cote := "oui" if ks.ends_with("_oui") else "non"
					s[cote][typ] = s[cote].get(typ, 0) + int(c.ai_mem[kk])
			cumul[k] = s
		if tete == "joueur":
			gagne += 1
	print("%s, %d graines, fin %d, sans %s, coût joueur %.2f : joueur 1er %d/%d" % [strat if strat != null else "IA libre", n, fin, sans, cout_j, gagne, n])
	for k in ["joueur", "Montclair", "Adler"]:
		var s: Dictionary = cumul[k]
		print("  %-9s valeur %5.2f M€ | marge flottes %7.0f k€ | pénalités %5.0f k€ | prêts %2d | outillages %2d | oui %s | non %s%s" % [k,
				s["valeur"] / 1e6, s["marge"] / 1e3, s["penal"] / 1e3, s["prets"], s["outil"], s["oui"], s["non"],
				(" | %d faillites" % s["faillite"]) if s["faillite"] else ""])
	quit(0)
