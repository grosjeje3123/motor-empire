# 0.18a4 : un joueur appliqué, qui ne fait que ce que le jeu lui montre : prix conseillé une fois par an, concession quand la
# prévision la rembourse en quatre ans, usine agrandie quand des clients repartent, voiture menacée modernisée ou remplacée si
# l'étude se rembourse, percée proposée, recherche, et l'argent placé avant l'assemblée. Il répond oui aux offres qui rapportent.
#   godot --headless --path . --script res://outils/joueur_applique.gd -- <base de l'audit ou « - »> <graine> <nombre> [sans_conseils]
extends SceneTree
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const O = preload("res://moteur/offres.gd")
const Sl = preload("res://moteur/salon.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Dc = preload("res://moteur/declin.gd")
const Cr = preload("res://moteur/crises.gd")
const Ex = preload("res://moteur/export.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
var j


func _initialize() -> void:
	_tout.call_deferred()


func _meilleur_prix(w, c, m) -> float:
	var cout: float = E.unit_cost(m.spec, c, w, m.cum_prod)
	var mieux: float = m.price
	var g: float = E.forecast(w, c)[1]
	var p: float = cout * 1.15
	while p < cout * 3.2:
		var x: float = E.forecast(w, c, {m: p})[1]
		if x > g * 1.01:
			g = x
			mieux = p
		p += maxf(40.0, cout * 0.04)
	return D.rnd10(mieux)


## 0.18a5 (audit 0.18a4 : « tester une stratégie adaptative avec recherche, renouvellement, emprunts et gestion des crises »).
## ADAPT : les gestes permis, séparés par des virgules (essais, rappel, emprunt, sauvetage, repli, export) ; sans elle, tous.
static func _permis(quoi: String) -> bool:
	return not OS.has_environment("ADAPT") or quoi in OS.get_environment("ADAPT").split(",")


func _s_adapter(w, c) -> void:
	# les essais d'endurance suivent le risque affiché à la recherche
	var risque: String = Cr.risque(w, c)[0]
	var niveau: int = 2 if _permis("essais") and risque in ["moyen", "élevé"] and float(c.last.get("profit", 0.0)) > 0.0 else 1
	if c.endurance != niveau:
		C.execute(w, c, {"cmd": "set_endurance", "niveau": niveau})
	var an: float = D.psum_last(c.profit_hist, 4)
	# une maison qui gagne emprunte pour avancer ; elle rembourse dès qu'elle le peut
	if _permis("emprunt") and an > 200000.0 and c.cash < 1400000.0 and c.debt < 0.3 * c.credit_line() and w.t >= 8:
		C.borrow(w, c, floorf(0.4 * (c.credit_line() - c.debt) / 10000.0) * 10000.0)
	elif c.debt > 0.0 and c.cash > 2500000.0:
		C.borrow(w, c, -minf(c.debt, c.cash - 2000000.0))
	# la recherche suit le chiffre d'affaires, d'année en année ; la couper quand cela va mal achevait la maison (mesuré)
	if c.research != null and w.t % 4 == 0 and c.cash > 400000.0:
		C.set_rd_budget(w, c, clampf(0.04 * float(c.last.get("revenue", 0.0)), 20000.0, 250000.0))
	# trois trimestres de pertes : on réduit l'usine à moitié vide ; la banque propose son sauvetage
	var h: Array = c.profit_hist
	if _permis("repli") and h.size() >= 3 and h[-1] < 0.0 and h[-2] < 0.0 and h[-3] < 0.0:
		if float(c.last.get("util", 1.0)) < 0.65 and c.capacity > 150 and c.pending_capacity == 0:
			C.change_capacity(w, c, -50)
	if _permis("sauvetage") and E.sauvetage_possible(w, c):
		C.rescue_loan(w, c)
	# un pays s'ouvre : l'agence, si la prévision la rembourse en trois ans
	if _permis("export") and Ex.actif(w) and c.cash > 1500000.0 and w.t % 4 == 1:
		for x in Ex.pays():
			if Ex.ouvert(w, x) and not c.export.has(x["cle"]):
				var pv: Array = Ex.prevision(w, c, x)
				if float(pv[1]) * 12.0 > Ex.prix_agence(w, x) and float(Ex.livrables(w, c, x)["marge"]) > 0.0:
					C.agence_ouvrir(w, c, x["cle"])
					break


func _tour(conseils: bool) -> void:
	var w = j.world
	var c = j.joueur
	var cf: Dictionary = Cf.du_moment(w, c)
	if not cf.is_empty():
		C.carrefour(w, c, "rappel" if cf["cle"] == "vice" and conseils and _permis("rappel") and c.cash > 0.0 else String(cf["defaut"]))      # 0.18a5 : la crise se traite
	if conseils:
		_s_adapter(w, c)
	for o in j.offres():
		var ch: Dictionary = O.chiffres(w, c, o)
		j.repondre(int(o["id"]), ch.get("possible", false) and float(ch.get("gain", ch.get("marge", 0.0))) > float(o.get("cout", 0.0)))
	if w.t % 2 == 1:
		for k in c.models.size():
			if not c.models[k].retired and c.models[k].dev_left == 0:
				C.set_price(w, c, k, _meilleur_prix(w, c, c.models[k]))
	if Sl.ouvert(w) and conseils and (c.active_models().any(Sl.neuve) or not c.in_dev().is_empty()) and c.cash > 800000.0:
		C.salon_stand(w, c)
	if c.research == null and w.t >= 8:
		for x in D.TECHS:
			if not c.techs.has(x.key) and w.year() >= w.an_tech(x.key) and E.tech_terms(w, c, x.key)[0]:
				C.set_rd_budget(w, c, clampf(0.04 * float(c.last.get("revenue", 0.0)), 20000.0, 200000.0))
				C.set_research(w, c, x.key)
				break
	# ce que les écrans de l'usine proposent : ateliers, outillage, modernisation ; les comptes sont ceux des concurrents
	if w.t >= 8:
		IA._decisions_permanentes(w, c)
		IA._choisir_industrie(w, c, 1.1 * D.psum(E.forecast(w, c)[0].values()))
	# les clients repartis sans voiture : on agrandit
	var manque := 0
	for m in c.active_models():
		manque += int(m.last.get("missed", 0))
	if (manque > maxi(10, int(c.last.get("units", 0)) / 12) or float(c.last.get("util", 0.0)) > 0.95) and c.pending_capacity == 0 and c.cash > 900000.0:
		C.change_capacity(w, c, clampi(int(manque / 50.0) * 50 + 50, 50, 150))
	# une concession qui se rembourse en quatre ans
	if c.cash > 1300000.0:
		var best := []
		for d in D.DISTRICTS:
			if c.dealers.has(d.key):
				continue
			for lot in E.free_lots(w, d.key):
				var pv: Dictionary = E.dealer_forecast(w, c, d.key, lot)
				var prix: float = E.dealer_cost(w, lot)
				if float(pv["marge"]) * 16.0 > prix and (best.is_empty() or pv["marge"] > best[0]):
					best = [pv["marge"], d.key, lot]
		if not best.is_empty():
			C.dealer_open(w, c, best[1], best[2])
	if conseils and w.t >= 4:                     # « une réclame régulière »
		C.set_ad_budget(w, c, roundf((0.04 if float(c.last.get("profit", 0.0)) > 0.0 else 0.02) * float(c.last.get("revenue", 0.0)) / 5000.0) * 5000.0)
	if conseils and c.in_dev().is_empty():
		var cp: Dictionary = Dc.carrosserie_de_plus(w, c)
		if not cp.is_empty() and _dessiner(w, c, cp["spec"], cp["prix"], [], false, false):
			if int(cp["places"]) > 0:
				C.change_capacity(w, c, int(cp["places"]))
			return
	if c.in_dev().is_empty() and c.cash > 1300000.0:
		var pc: Dictionary = load("res://jeu/attention.gd").percee(w, c)
		if not pc.is_empty() and C.dealer_open(w, c, pc["q"], pc["lot"])["ok"]:
			_dessiner(w, c, pc["spec"], pc["prix"], [], conseils, false)
			return
		var me: Dictionary = Dc.menacee(w, c) if conseils else {}
		if not me.is_empty():
			var mo: Dictionary = Dc.modernisation(w, c, me["m"])
			if not mo.is_empty():
				C.modernize_model(w, c, c.models.find(me["m"]), true, mo["engine"] if mo["engine"] != "" else null, mo["finish"], null, mo["prix"])
				return
			var b = IA.best_design(w, c, null, [me["m"].spec.body])
			if _dessiner(w, c, b[1], b[2], [me["m"]], conseils, true):
				return
		if w.t % 2 == 0:              # l'étude de marché : la voiture, neuve ou remplaçante, que le marché récompenserait le mieux
			var b2 = IA.best_design(w, c)
			if b2 != null and (b2[3] == null or b2[3].q_on_sale >= 12):
				_dessiner(w, c, b2[1], b2[2], [b2[3]] if b2[3] != null else [], conseils, true)


## Lance l'étude si elle se rembourse en trois ans (ce que l'écran affiche), avec la finition qui dure si le jeu le conseille.
func _dessiner(w, c, spec, prix: float, sans: Array, conseils: bool, juger: bool) -> bool:
	if conseils:
		var mx: Dictionary = Dc.plus_durable(w, c, spec, prix, sans)
		if not mx.is_empty():
			spec = E.make_spec(spec.body, mx["engine"], mx["finish"], spec.options, spec.passive, spec.ligne)
			prix = mx["prix"]
	var gain: float = Dc.gain_moyen(w, c, spec, prix, sans) if conseils else E.forecast(w, c, null, null, [[spec, prix]], sans)[1] - E.forecast(w, c)[1]
	if juger and gain * 12.0 < spec.dev_cost(w.t):
		return false
	return C.design_model(w, c, "%s %d" % [String(spec.body).capitalize(), w.t], spec.body, spec.engine, spec.finish, prix, spec.options)["ok"]


func _tout() -> void:
	j = root.get_node("Jeu")
	j._silence = true
	var a := OS.get_cmdline_user_args()
	var conseils: bool = a.size() < 4
	var auto: bool = a.size() > 3 and a[3] == "auto"       # la même partie tenue par l'automate des concurrents, pour comparer
	for g in range(int(a[1]), int(a[1]) + int(a[2])):
		if a[0] != "-":
			j.charger(a[0])
		else:
			D.charger()
			var cartes: Array = D.VILLES.keys().filter(func(k): return k != "officielle")
			j.fin_voulue = 1975
			j.difficulte = "normal"
			j.nouvelle_partie("Minerva", g, "", cartes[(g * 7) % cartes.size()])
			Diag._ouvrir(j.world, j.joueur, ["citadine", "berline", "break", "coupe", "utilitaire"][g % 5])
			load("res://moteur/reseau.gd").reprendre(j.world)
		var w = j.world
		var c = j.joueur
		var l := []
		if auto:
			c.is_ai = true
			c.gamme = 0
			w.set_meta("joueur_auto", true)
		while not j.finie() and not j.en_faillite():
			if not auto:
				_tour(conseils)
			j.trimestre_suivant()
			if OS.has_environment("DETAIL") and w.t % 4 == 0 and w.t >= 56:
				var la: Dictionary = c.last
				print("  %d CA %d, coût %d, usine %d, conc %d, siège %d, rech %d, études %d, pub %d, rés %d | rep %d noto %.2f techs %s en cours %s" % [w.year(), la.get("revenue", 0) / 1000, la.get("cogs", 0) / 1000, la.get("factory", 0) / 1000, la.get("dealers", 0) / 1000,
						la.get("overhead", 0) / 1000, la.get("rd", 0) / 1000, la.get("dev", 0) / 1000, la.get("ads", 0) / 1000, la.get("profit", 0) / 1000, c.reputation, c.awareness, c.techs, c.research])
				for x in Dc.gamme(w, c):
					print("       %s %s opts %s %d F (sort %d) âge %d : %s %s marge %d" % [x["m"].name, x["m"].spec.label(), x["m"].spec.options, int(x["m"].price), x["m"].launch_t / 4 + 1950, x["m"].q_style / 4, x["ventes"].map(func(y): return int(y)), x["causes"].map(func(y): return "%s %d" % [y[0], int(100 * y[1])]), int(E.unit_margin(x["m"].price, x["m"].spec, c, w, x["m"].cum_prod))])
				for r in w.active():
					if r != c:
						print("       %s : %d v., %d usine, techs %d, gamme %s" % [r.name, int(r.last.get("units", 0)), r.capacity, r.techs.size(), r.active_models().map(func(m): return "%s %d" % [m.spec.label().left(30), int(m.price)])])
			if w.t % 12 == 0:
				l.append("%d : %d v., %.1f M, %d usine, %d conc., %d modèles (%d sortis), %d techs, rech %d, pub %d, rés %d, %de" % [w.year(), int(c.last.get("units", 0)), c.cash / 1e6, c.capacity, c.dealers.size(), c.active_models().size(), c.models.size(),
						c.techs.size(), c.last.get("rd", 0) / 1000, c.last.get("ads", 0) / 1000, c.last.get("profit", 0) / 1000, j.rangs().get(c.name, 9)])
		var rg: Dictionary = j.rangs()
		print("K ", JSON.stringify({"g": g, "ville": w.ville, "mode": "auto" if auto else ("conseils" if conseils else "sans"), "fin": w.t, "faillite": j.en_faillite(), "rang": rg.get(c.name, 9), "n": rg.size(), "valeur": int(c.value()) if not c.bankrupt else 0,
				"modeles": c.models.size(), "techs": c.techs.size(), "crise": Cr.de_type(c, "vice").get("t", -1),
				"export": c.export.keys().map(func(k): return [k, int(c.export[k].get("t", 0)), int(c.export[k].get("marge", 0.0))]), "dette": int(c.debt),
				"gloires": j.records.keys().filter(func(k): return String(k).begins_with("triomphe:")).map(func(k): return [String(k).substr(9), int(j.records[k][1])])}))
		print("J ", "conseils" if conseils else ("automate" if auto else "sans"), " graine ", g, " ", w.ville, " : ", "FAILLITE " + w.date() if j.en_faillite() else "tient, %de sur %d" % [j.rangs()[c.name], j.rangs().size()], "  | ", "  | ".join(l))
	j.attendre_ecriture()
	quit()
