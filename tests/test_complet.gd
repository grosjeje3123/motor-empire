# 0.15a3, sans affichage : le contenu du jeu complet (regles_010.complet, sport, industrie, importateur). Moteurs et
# technologies de 1962–1973 hors de portée de la démonstration et des règles d'avant ; leurs effets ; les options selon
# la carrosserie ; la clientèle sportive ; le choix industriel ; Bellandi importateur ; la sauvegarde.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _initialize() -> void:
	D.charger()
	var neufs_m: Array = D.REGLES_010["complet"]["moteurs"].keys()
	var neufs_t: Array = D.REGLES_010["complet"]["technologies"].map(func(t): return t["key"])

	print("Hors de portée ailleurs")
	var demo: T.World = IA.new_world(31, true, null, false, 1960, true, "0.10")
	var vieux: T.World = IA.new_world(31, true, null, false, 1975, true, "0.9g")
	var w: T.World = IA.new_world(31, true, null, false, 1975, true, "0.10")
	_verifier(not demo.complet() and not vieux.complet() and w.complet(), "jeu complet : règles 0.10 et plus de 44 trimestres seulement")
	var ferme := true
	for monde in [demo, vieux]:
		for k in neufs_m:
			ferme = ferme and monde.an_moteur(k) == 9999
		for k in neufs_t:
			ferme = ferme and monde.an_tech(k) == 9999
	_verifier(ferme and w.an_moteur("4a") == 1962 and w.an_tech("traction") == 1962 and demo.an_moteur("v8") == 1953 and demo.an_tech("aero") == 1960,
			"les %d moteurs et %d technologies nouveaux n'existent que dans le jeu complet ; les anciens gardent leur date" % [neufs_m.size(), neufs_t.size()])
	vieux.t = 100
	var c0: T.Company = vieux.companies[1]
	_verifier(not C.execute(vieux, c0, {"cmd": "set_research", "tech": "traction"})["ok"], "en 1975 avec les règles 0.9g, la traction avant ne se cherche pas")

	print("Ce que changent les techniques")
	var base: T.Spec = E.make_spec("berline", "4m", "std")
	var tr: T.Spec = E.make_spec("berline", "4m", "std", [], ["traction"])
	_verifier(tr.mass < base.mass and tr.confort == base.confort + 3 and tr.utilite == base.utilite + 4 and tr.conso < base.conso and tr.perf > base.perf,
			"traction avant : %d kg au lieu de %d, %.1f L au lieu de %.1f, confort et utilité en hausse" % [int(tr.mass), int(base.mass), tr.conso, base.conso])
	var b5: T.Spec = E.make_spec("berline", "4m", "std", ["boite5"])
	_verifier(b5.conso < base.conso and b5.perf == base.perf + 4 and b5.cost_parts == base.cost_parts + 160, "cinq vitesses : %.2f L au lieu de %.2f, performances +4, +160 F" % [b5.conso, base.conso])
	var au: T.Spec = E.make_spec("berline", "4m", "std", ["auto"])
	_verifier(au.conso > base.conso and au.confort == base.confort + 9, "boîte automatique : plus confortable, un peu plus gourmande")
	var di: T.Spec = E.make_spec("break", "di", "std")
	_verifier(di.conso < 0.85 * E.make_spec("break", "4m", "std").conso, "Diesel : %.1f L au lieu de %.1f dans un break" % [di.conso, E.make_spec("break", "4m", "std").conso])
	var c: T.Company = w.companies[1]
	var cu0: float = E.unit_cost(base, c, w)
	var fi0: float = E.effective_fiab(base, c, 8)
	c.techs.append_array(["robots", "corrosion"])
	_verifier(E.unit_cost(base, c, w) < cu0 and absf(E.effective_fiab(base, c, 8) - fi0 - 4.0) < 0.001, "soudage automatisé et anticorrosion : prix de revient %d F au lieu de %d, fiabilité +4" % [int(E.unit_cost(base, c, w)), int(cu0)])
	c.techs.erase("robots")
	c.techs.erase("corrosion")

	print("Les options selon la carrosserie")
	w.t = 80
	c.techs.append("hayon")
	_verifier(C.check_spec(w, c, "citadine", "4a", "std", ["hayon"]) == null and C.check_spec(w, c, "coupe", "4x", "std", ["hayon"]) != null, "le hayon se pose sur une citadine, pas sur un coupé")
	_verifier(C.check_spec(w, c, "coupe", "di", "std", []) != null, "pas de Diesel dans un coupé")
	_verifier(C.check_spec(w, c, "citadine", "4e", "std", []) != null, "en %d le moteur économe de 1972 est encore refusé" % w.year())
	c.techs.erase("hayon")

	print("La clientèle sportive")
	w.t = 20
	var avant: float = E.gout_sport(w)
	w.t = 72
	w.fuel = 1.0
	var plein: float = E.gout_sport(w)
	w.fuel = 1.7
	var choc: float = E.gout_sport(w)
	w.fuel = 1.0
	_verifier(avant == 0.0 and plein > 0.5 and choc < 0.65 * plein and E.gout_sport(demo) == 0.0, "nulle en 1955, à son plein en 1968 (%.2f), fondue par le choc pétrolier (%.2f), absente de la démonstration" % [plein, choc])
	_verifier(E.envie_sport(30) == 0.0 and E.envie_sport(90) == 1.0 and E.envie_sport(62.5) == 0.5, "elle ne regarde que les voitures rapides")

	print("Le choix industriel")
	w.t = 40
	_verifier(not E.industrie_termes(w, c, "moderne")["possible"], "pas avant 1962")
	w.t = 50
	c.cash = 20000000.0
	c.units_hist = [500, 500, 500, 500]
	for x in w.companies:
		if x != c:
			x.units_hist = [100, 100, 100, 100]
	var refus: Dictionary = E.industrie_termes(w, c, "seconde")
	_verifier(not refus["possible"] and "préfecture" in refus["raison"], "la préfecture refuse une seconde usine au constructeur dominant (« %s »)" % refus["raison"])
	var a: T.Company = w.companies[2]
	a.cash = 20000000.0
	var tm: Dictionary = E.industrie_termes(w, a, "seconde")
	var cap0: int = a.capacity + a.pending_capacity
	var cash0: float = a.cash
	var rep: Dictionary = C.execute(w, a, {"cmd": "industrie", "choix": "seconde"})
	_verifier(rep["ok"] and absf(cash0 - a.cash - tm["cout"]) < 1.0 and a.industrie_reste == int(tm["delai"]), "un challenger la bâtit : %d F, %d trimestres" % [int(tm["cout"]), int(tm["delai"])])
	_verifier(not C.execute(w, a, {"cmd": "industrie", "choix": "moderne"})["ok"], "et ne peut plus moderniser : le choix est fait")
	_verifier(not C.execute(w, a, {"cmd": "industrie", "choix": "autre"})["ok"], "un choix inconnu est refusé")
	var frais0: float = E.frais_usine(w, a)
	var lu: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w))))
	var wl: T.World = lu[0] if lu.size() > 0 and lu[0] is T.World else null
	_verifier(wl != null and wl.companies[2].industrie == "seconde" and wl.companies[2].industrie_reste == a.industrie_reste, "le chantier est gardé dans la sauvegarde")
	a.is_ai = false                       # il ne prend plus d'autre décision : seule la seconde usine change sa capacité
	c.is_ai = false
	c.cash = 20000000.0
	var cm: float = E.unit_cost(base, c, w)
	C.execute(w, c, {"cmd": "industrie", "choix": "moderne"})
	var pendant: float = E.unit_cost(base, c, w)
	for k in int(tm["delai"]):
		C.advance(w)
	_verifier(a.capacity == cap0 + int(D.REGLES_010["industrie"]["seconde"]["places"]) and a.industrie_reste == 0 and E.frais_usine(w, a) > frais0, "elle ouvre : %d places au lieu de %d, frais fixes en hausse" % [a.capacity, cap0])
	_verifier(absf(pendant - cm) < 0.001 and c.industrie == "moderne" and c.industrie_reste == 0 and E.frais_usine(w, c) < c.capacity * D.FACTORY_FIXED * E.wage(w.t), "l'usine modernisée : rien pendant les travaux, puis des frais fixes en baisse")

	print("Bellandi, importateur")
	var wb: T.World = IA.new_world(32, true, null, false, 1975, true, "0.10")
	var wd: T.World = IA.new_world(32, true, null, false, 1960, true, "0.10")
	for monde in [wb, wd]:
		for t in 34:
			C.advance(monde)
	var bl = wb.companies.filter(func(x): return x.name == "Bellandi")
	var bd = wd.companies.filter(func(x): return x.name == "Bellandi")
	_verifier(bl.size() == 1 and bd.size() == 1, "il arrive en 1958 dans les deux durées")
	if bl.size() == 1 and bd.size() == 1:
		_verifier(bl[0].models[0].dev_cost < 0.4 * bd[0].models[0].dev_cost and bl[0].last["factory"] < 0.5 * bd[0].last["factory"], "dans le jeu complet il ne paie que sa part du développement et un dépôt ; dans la démonstration, comme avant")
	print("Kessler, 1968")
	var wk: T.World = IA.new_world(32, true, null, false, 1975, true, "0.10")
	wk.t = 73
	C.advance(wk)
	C.advance(wk)
	var ks = wk.companies.filter(func(x): return x.name == "Kessler")
	_verifier(ks.size() == 1 and ks[0].techs.has("traction") and ks[0].dealers.size() >= 2 and not E.importateur(wk, ks[0]).is_empty() and ks[0].cote,
			"le constructeur allemand s'installe au troisième trimestre 1968, avec ses techniques : %s" % (str(ks[0].dealers) if ks.size() == 1 else "?"))
	_verifier(E.importateur(wk, wk.companies[1]).is_empty(), "Montclair n'est pas un importateur")
	var wv: T.World = IA.new_world(32, true, null, false, 1975, true, "0.9g")
	wv.t = 73
	C.advance(wv)
	C.advance(wv)
	_verifier(wv.companies.filter(func(x): return x.name in ["Kessler", "Bellandi"]).is_empty(), "règles 0.9g : personne n'arrive")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
