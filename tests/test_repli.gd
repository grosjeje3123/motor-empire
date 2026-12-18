# Repli d'une IA en difficulté (audit 0.7a5, P2) : scénario forcé.
# Montclair est mis en pertes sur trois trimestres, endetté au-delà de 70 % de sa ligne de crédit, avec au moins
# deux concessions, une usine à moitié vide et assez de trésorerie pour s'agrandir. On vérifie : une concession
# fermée (la plus coûteuse), aucune ouverture ni extension le même trimestre ni l'année suivante tant que la
# difficulté dure, usine réduite, comptes cohérents, terrains cohérents, et la partie continue sans erreur.
# Code de sortie 1 en cas d'échec.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _coherent(w: T.World) -> bool:
	var pris := {}
	for c in w.active():
		for k in c.dealers:
			var id = c.lots.get(k)
			if not (id is String and D.LOTS.has(id) and D.LOTS[id].district == k) or pris.has(id):
				return false
			pris[id] = true
	return true


func _mettre_en_difficulte(m: T.Company) -> void:
	m.profit_hist.append_array([-90000.0, -120000.0, -80000.0])
	m.debt = 0.8 * m.credit_line()
	m.cash = 1000000.0          # assez pour une concession (prix + 400 000 €) et pas assez pour rembourser
	m.last["util"] = 0.5


func _initialize() -> void:
	D.charger()
	var w := IA.new_world(21, false, null, false, 1960, true, "0.7")
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["centre", "residentiel"]})
	for i in 8:
		C.advance(w)
		w.news.clear()
	var m: T.Company = w.companies[1]
	_verifier(m.name == "Montclair" and m.dealers.size() >= 2, "Montclair a %d concessions après deux ans" % m.dealers.size())
	# une concession mal placée pour une marque populaire : le quartier touristique (voitures chères, peu d'acheteurs)
	if not m.dealers.has("touristique"):
		var libres := E.free_lots(w, "touristique")
		E.open_dealer(m, "touristique", libres[0], D.DEALER_OPEN)
	m.ai_mem["dealer_t"] = -99       # rien ne l'empêcherait d'ouvrir une concession, sinon le repli
	m.ai_mem["close_t"] = -99
	_mettre_en_difficulte(m)
	var avant_dealers: Array = m.dealers.duplicate()
	var avant_cap := m.capacity
	var avant_book := m.dealer_book
	var avant_factory := m.factory_book

	# 1. la règle de repli seule, appliquée à l'état présent : on calcule d'abord ce qu'elle devrait faire
	var base: float = E.forecast(w, m)[1]
	var pire := ""
	var pire_v := INF
	for k in E.dealer_keys(m):
		var sans: Array = m.dealers.filter(func(x): return x != k)
		var v: float = (base - E.forecast(w, m, null, sans)[1]) - E.dealer_fixed(D.DISTRICT[k], w.t)
		print("     contribution %-12s %10.0f €/trim." % [k, v])
		if v < pire_v:
			pire_v = v
			pire = k
	var repli: bool = IA._survive(w, m, m.ai_mem)
	var fermees := avant_dealers.filter(func(k): return not m.dealers.has(k))
	_verifier(repli, "difficulté reconnue (pertes sur trois trimestres, dette > 70 % de la ligne)")
	if pire_v < 0:
		_verifier(fermees == [pire], "la concession qui coûte le plus est fermée : %s (attendue : %s, %.0f €/trim.)" % [str(fermees), pire, pire_v])
	else:
		_verifier(fermees.is_empty(), "toutes les concessions rapportent : aucune fermeture")
	_verifier(m.pending_capacity == 0 and m.capacity == avant_cap - int(0.2 * avant_cap), "usine réduite de 20 %% (%d → %d)" % [avant_cap, m.capacity])
	var nbv: float = avant_book / avant_dealers.size() if not fermees.is_empty() else 0.0
	_verifier(is_equal_approx(m.dealer_book, avant_book - nbv), "valeur comptable des concessions : %.0f → %.0f (cession %.0f)" % [avant_book, m.dealer_book, nbv])
	var n_vendu := int(0.2 * avant_cap)
	_verifier(is_equal_approx(m.factory_book, avant_factory - avant_factory * n_vendu / avant_cap),
			"usine : valeur comptable %.0f → %.0f (part des %d places vendues)" % [avant_factory, m.factory_book, n_vendu])
	_verifier(int(m.ai_mem.get("repli", 0)) == 1 and int(m.ai_mem.get("repli_t", -1)) == w.t, "repli enregistré dans la mémoire de l'IA")
	_verifier(_coherent(w), "terrains cohérents après le repli")

	# 1 bis. mêmes conditions, mais des frais de concession alourdis (+30 000 € par trimestre) : certaines
	# concessions coûtent alors plus qu'elles ne rapportent, et la règle doit fermer celle qui coûte le plus
	_mettre_en_difficulte(m)
	m.ai_mem["close_t"] = -99
	var base_frais := D.DEALER_BASE
	D.DEALER_BASE = base_frais + 30000.0
	base = E.forecast(w, m)[1]
	pire = ""
	pire_v = INF
	for k in E.dealer_keys(m):
		var sans: Array = m.dealers.filter(func(x): return x != k)
		var v: float = (base - E.forecast(w, m, null, sans)[1]) - E.dealer_fixed(D.DISTRICT[k], w.t)
		if v < pire_v:
			pire_v = v
			pire = k
	var dl0: Array = m.dealers.duplicate()
	var book0 := m.dealer_book
	var lot_ferme: String = m.lots.get(pire, "")
	IA._survive(w, m, m.ai_mem)
	D.DEALER_BASE = base_frais
	var f2 := dl0.filter(func(k): return not m.dealers.has(k))
	_verifier(pire_v < 0 and f2 == [pire], "frais alourdis : la concession qui coûte le plus est fermée : %s (attendue : %s, %.0f €/trim.)" % [str(f2), pire, pire_v])
	_verifier(is_equal_approx(m.dealer_book, book0 - book0 / dl0.size()), "frais alourdis : sa part de valeur comptable sort en cession")
	_verifier(E.lot_owner(w, lot_ferme) == null and _coherent(w), "frais alourdis : son terrain (%s) est libéré" % lot_ferme)

	# 2. une décision complète de l'IA dans le même état : ni ouverture de concession, ni extension d'usine
	_mettre_en_difficulte(m)
	m.ai_mem["dealer_t"] = -99
	m.ai_mem["tight"] = 5             # elle aurait voulu s'agrandir
	var dl: Array = m.dealers.duplicate()
	IA.ai_decide(w, m)
	var ouvertes := m.dealers.filter(func(k): return not dl.has(k))
	_verifier(ouvertes.is_empty(), "décision complète : aucune concession ouverte")
	_verifier(m.pending_capacity == 0, "décision complète : aucune extension d'usine")

	# l'année suivante, toujours en difficulté : pas de réouverture, au plus une fermeture par an
	var n_apres := m.dealers.size()
	for q in 4:
		m.profit_hist.append(-50000.0)
		m.debt = maxf(m.debt, 0.8 * m.credit_line())
		C.advance(w)
		w.news.clear()
		_verifier(m.bankrupt or m.dealers.size() <= n_apres, "trimestre %s : pas de réouverture (%d concessions)" % [w.date(), m.dealers.size()])
	_verifier(_coherent(w), "terrains cohérents après un an de repli")

	# la difficulté passée, la partie continue jusqu'au bout sans erreur
	while w.t < w.end_t:
		C.advance(w)
		w.news.clear()
	# (la dette ajoutée de force n'a pas de contrepartie : une faillite ensuite ne dit rien de l'équilibre réel)
	_verifier(_coherent(w), "fin de partie (%s) : terrains cohérents ; Montclair %s" % [w.date(), "en faillite" if m.bankrupt else "en activité, %d concessions" % m.dealers.size()])
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
