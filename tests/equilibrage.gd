# Banc d'équilibrage des règles 0.7 : joue chaque stratégie type (et l'IA libre, « Minerva ») face à
# Montclair et Adler, sur plusieurs graines aléatoires, de 1950 à FIN, et résume valeurs et rangs.
#   godot --headless --path . --script res://tests/equilibrage.gd -- [graines] [fin] [règles]
extends SceneTree

const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")

const STRATEGIES := [null, "Populaire", "Innovant", "Généraliste", "Premium"]


func _init() -> void:
	D.charger()
	var args := OS.get_cmdline_user_args()
	var n := int(args[0]) if args.size() > 0 else 3
	var fin := int(args[1]) if args.size() > 1 else 1960
	var regles: String = args[2] if args.size() > 2 else "0.7"
	var cout := float(args[3]) if args.size() > 3 else 1.0
	var cout_j := float(args[4]) if args.size() > 4 else 1.0
	var t0 := Time.get_ticks_msec()
	var somme := {}        # nom -> [valeur cumulée, victoires, faillites, ventes]
	var bilan := []
	for strat in STRATEGIES:
		var lignes := []
		var moy := {}
		var gagne := 0
		for g in n:
			var graine := 1000 + 37 * g + (0 if strat == null else STRATEGIES.find(strat) * 7)
			var w := IA.new_world(graine, strat == null, strat, false, fin, true, regles, cout, cout_j)
			var ventes := {}
			while w.t < w.end_t:
				C.advance(w)
				w.news.clear()
				for c in w.companies:
					ventes[c.name] = ventes.get(c.name, 0) + int(c.last.get("units", 0))
			var vals := {}
			var tete := ""
			for c in w.companies:
				var v: float = 0.0 if c.bankrupt else c.value()
				vals[c.name] = v
				if tete == "" or v > vals[tete]:
					tete = c.name
				var s: Array = somme.get(c.name if c != w.companies[0] else "joueur", [0.0, 0, 0, 0])
				s[0] += v; s[1] += 1 if false else 0; s[2] += 1 if c.bankrupt else 0; s[3] += ventes.get(c.name, 0)
				somme[c.name if c != w.companies[0] else "joueur"] = s
				var m: Array = moy.get(c.name if c != w.companies[0] else "joueur", [0.0, 0, 0])
				m[0] += v / n; m[1] += (1 if c.bankrupt else 0); m[2] += ventes.get(c.name, 0) / n
				moy[c.name if c != w.companies[0] else "joueur"] = m
			var j: String = w.companies[0].name
			if tete == j:
				gagne += 1
			var tete_k := "joueur" if tete == j else tete
			var r: Array = somme.get("_tete_" + tete_k, [0])
			r[0] += 1
			somme["_tete_" + tete_k] = r
			var rang := 1
			for k in vals:
				if vals[k] > vals[j]:
					rang += 1
			var rr: Array = somme.get("_rang_joueur", [0.0])
			rr[0] += rang
			somme["_rang_joueur"] = rr
		var txt := "  %-12s" % (strat if strat != null else "IA libre")
		for k in ["joueur", "Montclair", "Adler"]:
			var m: Array = moy.get(k, [0.0, 0, 0])
			txt += " | %-9s %5.1f M€ %5d v%s" % [k, m[0] / 1e6, int(m[2]), (" %d F" % m[1]) if m[1] else ""]
		txt += " | joueur 1er : %d/%d" % [gagne, n]
		print(txt)
	var total := n * STRATEGIES.size()
	print("En tête : joueur %d, Montclair %d, Adler %d (sur %d) ; rang moyen du joueur %.2f ; %d s" % [
			somme.get("_tete_joueur", [0])[0], somme.get("_tete_Montclair", [0])[0], somme.get("_tete_Adler", [0])[0],
			total, somme["_rang_joueur"][0] / total, (Time.get_ticks_msec() - t0) / 1000])
	quit(0)
