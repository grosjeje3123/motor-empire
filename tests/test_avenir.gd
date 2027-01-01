# 0.18a4, sans affichage : le vieillissement prévu (moteur/declin.gd), l'assemblée des actionnaires, le concours du Salon
# (moteur/salon.gd), les patrons concurrents (jeu/rivaux.gd) et les couleurs des marques.
#   godot --headless --path . --script res://tests/test_avenir.gd
extends SceneTree
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const Dc = preload("res://moteur/declin.gd")
const Sl = preload("res://moteur/salon.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
var echecs := 0


func _verifier(ok: bool, quoi: String) -> void:
	print(("  ok  " if ok else "  ÉCHEC  ") + quoi)
	echecs += 0 if ok else 1


func _partie(g: int, fin := 1975) -> T.World:
	var w = IA.new_world(g, false, null, false, fin, true, "0.10", 1.0, 1.0, "")
	w.chaine = true
	var moi := T.Company.new("Minerva", false)
	w.companies.insert(0, moi)
	Diag._ouvrir(w, moi, "citadine")
	moi.is_ai = false
	return w


func _avancer(w: T.World, t: int) -> void:
	while w.t < t:
		w.companies[0].cash = maxf(w.companies[0].cash, 2000000.0)
		C.advance(w)
		w.news.clear()


func _initialize() -> void:
	_essais.call_deferred()


func _essais() -> void:
	D.charger()
	print("Le vieillissement")
	var w := _partie(5)
	_avancer(w, 30)
	var moi: T.Company = w.companies[0]
	var m: T.Model = moi.active_models()[0]
	var d: D.District = D.DISTRICT[moi.dealers[0]]
	var pires := 0.0
	for pas in [4, 8, 16]:
		var u0 := E.utility_base(m.spec, moi, d, w, maxi(m.q_mature, 8), m.q_style)
		var a := D.psum(Dc.penalites(w, moi, m, d, w.t, m.q_style).values())
		var b := D.psum(Dc.penalites(w, moi, m, d, w.t, m.q_style + pas).values())
		pires = maxf(pires, absf((E.utility_base(m.spec, moi, d, w, maxi(m.q_mature, 8), m.q_style + pas) - u0) + (b - a)))
	_verifier(pires < 1e-9, "l'âge compte ici comme au marché (écart %.12f)" % pires)
	pires = 0.0
	var n := 0
	var t0 := w.t
	for t1 in range(31, 100):
		w.t = t0
		var ref := E.utility_base(m.spec, moi, d, w, 12, m.q_style) + D.psum(Dc.penalites(w, moi, m, d, t0, m.q_style).values())
		var c0 := [E.chronique(w, "fiab"), E.chronique(w, "confort"), E.chronique(w, "perf"), E.chronique(w, "prestige"), E.chronique(w, "utilite")]
		w.t = t1
		if [E.chronique(w, "fiab"), E.chronique(w, "confort"), E.chronique(w, "perf"), E.chronique(w, "prestige"), E.chronique(w, "utilite")] == c0:
			n += 1
			pires = maxf(pires, absf(E.utility_base(m.spec, moi, d, w, 12, m.q_style) + D.psum(Dc.penalites(w, moi, m, d, t1, m.q_style).values()) - ref))
	w.t = t0
	_verifier(pires < 1e-9 and n > 10, "les exigences de l'époque aussi, à %d dates jusqu'en 1974 (écart %.12f)" % [n, pires])
	var l := Dc.gamme(w, moi)
	_verifier(l.size() == moi.active_models().size() and E.projection.is_empty(), "une ligne par voiture, et le marché retrouve ses règles")
	var v: Array = l[0]["ventes"]
	_verifier(v.size() == 6 and v[5] < v[2] and v[2] < v[0] and l[0]["causes"].size() >= 1, "les ventes prévues baissent : %s, %s" % [v.map(func(x): return int(x)), Dc.phrase(l[0])])
	_verifier(absf(v[0] - float(E.forecast(w, moi)[0][m])) < 1e-6, "l'année en cours est la prévision ordinaire")
	var q0 := m.q_style
	var neuf: float = l[0]["restylage"]
	_verifier(neuf > v[2], "une ligne neuve fait mieux : %d au lieu de %d" % [int(neuf), int(v[2])])
	_verifier(m.q_style == q0 and w.t == t0, "rien n'a bougé dans la partie")
	_verifier(l[0]["ventes"][2] < float(Dc.ventes(w, moi, 8, [], true)[m]), "la concurrence est comptée en plus du vieillissement (×%.2f en deux ans)" % Dc.concurrence(w, 8))
	var nm: int = moi.models.size()
	var eco := E.make_spec("citadine", "4s", "eco", [], [], "a")
	var std := E.make_spec("citadine", "4s", "std", [], [], "a")
	w.t = 47                                     # fin 1961 : la finition Économique se vend mieux aujourd'hui, la Standard dure
	var pe := Dc.projet(w, moi, eco, 4560.0, [m])
	var ps := Dc.projet(w, moi, std, 5010.0, [m])
	_verifier(pe["v3"] < pe["v0"] and pe["perte"] > ps["perte"] and moi.models.size() == nm, "fin 1961, une citadine économique perd %d %% de ses clients en trois ans, une Standard %d %%" % [int(100 * pe["perte"]), int(100 * ps["perte"])])
	var pd := Dc.plus_durable(w, moi, eco, 4560.0, [m])
	_verifier(pd.is_empty() or float(pd["gain"]) > 0.0, "un choix qui dure mieux : %s" % str(pd))
	w.t = t0
	var g0: float = E.forecast(w, moi, null, null, [[eco, 4200.0]], [m])[1] - E.forecast(w, moi)[1]
	_verifier(Dc.gain_moyen(w, moi, eco, 4200.0, [m]) > g0 - 1.0 and moi.models.size() == nm, "une remplaçante vaut plus que ne le dit le trimestre (%d F par trimestre sur trois ans, %d F aujourd'hui)" % [int(Dc.gain_moyen(w, moi, eco, 4200.0, [m])), int(g0)])
	moi.cash = 6000000.0
	var cp := Dc.carrosserie_de_plus(w, moi)
	_verifier(cp.is_empty() or (E.replaced_by(moi, cp["spec"].body) == null and float(cp["gain"]) * 16.0 >= float(cp["dev"]) + float(cp["usine"])), "une carrosserie de plus : %s" % ("%s, remboursée en %d trimestres" % [cp["spec"].body, cp["retour"]] if not cp.is_empty() else "aucune ne se rembourse"))
	moi.cash = 300000.0
	_verifier(Dc.carrosserie_de_plus(w, moi).is_empty(), "sans argent, on n'en parle pas")
	moi.cash = 2000000.0

	print("L'assemblée des actionnaires")
	var demo := _partie(5, 1960)
	_avancer(demo, 6)
	_verifier(E.dividende_prevu(demo, demo.companies[0]).is_empty(), "pas dans la partie courte")
	_avancer(w, 46)
	moi.cash = 9000000.0
	moi.debt = 0.0
	moi.prets = []
	var pv := E.dividende_prevu(w, moi)
	_verifier(int(pv["t"]) == 47 and int(pv["dans"]) == 1 and float(pv["verse"]) > 1000000.0, "en juillet 1961, décembre s'annonce : %d F sur %d" % [int(pv["verse"]), int(pv["caisse"])])
	_avancer(w, 47)
	moi.cash = 9000000.0
	pv = E.dividende_prevu(w, moi)
	var avant := moi.cash
	C.advance(w)
	var verse: float = moi.last.get("dividende", 0.0)
	_verifier(verse > 0.0 and absf(verse - float(pv["verse"])) < 0.15 * verse, "prévu %d F, versé %d F (caisse %d → %d)" % [int(pv["verse"]), int(verse), int(avant), int(moi.cash)])
	_verifier(w.news.any(func(x): return "Assemblée générale" in x), "la presse l'annonce")
	w.news.clear()

	print("Le Salon")
	var vieux = IA.new_world(3)
	_verifier(Sl.p(vieux).is_empty() and not Sl.ouvert(vieux), "hors des parties neuves, rien")
	w = _partie(8)
	moi = w.companies[0]
	_avancer(w, 3)
	_verifier(not Sl.ouvert(w), "en 1950, on visite")
	_avancer(w, 6)
	_verifier(not Sl.ouvert(w) and not C.salon_stand(w, moi)["ok"], "il n'ouvre qu'en octobre")
	_avancer(w, 11)
	_verifier(Sl.ouvert(w), "octobre 1952 : il est ouvert")
	m = moi.active_models()[0]
	_verifier(not C.salon_vedette(w, moi, 0)["ok"], "sans stand, pas de vedette")
	var no := moi.awareness
	_verifier(C.execute(w, moi, {"cmd": "salon_stand"})["ok"] and moi.awareness > no and not C.salon_stand(w, moi)["ok"], "on prend un stand, une fois")
	var texte := SV.texte(w)
	_verifier(C.execute(w, moi, {"cmd": "salon_vedette", "model": 0})["ok"], "la vedette est présentée")
	var pa := Sl.palmares(w)
	var somme := 0.0
	for x in pa["votes"]:
		somme += x["part"]
	_verifier(pa["votes"].size() == w.active().size() and absf(somme - 1.0) < 1e-9, "%d stands, et toutes les voix comptées" % pa["votes"].size())
	_verifier(pa["public"]["qui"] == pa["votes"][0]["qui"] and pa["technique"]["qui"] != pa["public"]["qui"], "le prix du public au plus aimé (%s), la technique à un autre (%s)" % [pa["public"]["qui"], pa["technique"]["qui"]])
	_verifier(not m.salon.is_empty() and Sl.attrait(w, m) != 0.0 and not Sl.ouvert(w) and not C.salon_vedette(w, moi, 0)["ok"], "l'effet court, et le Salon ne se rejuge pas")
	var w2 = SV.world_from_dict(JSON.parse_string(texte))[0]
	C.execute(w2, w2.companies[0], {"cmd": "salon_vedette", "model": 0})
	_verifier(JSON.stringify(w2.salon) == JSON.stringify(JSON.parse_string(JSON.stringify(pa))) or str(w2.salon) == str(pa), "reprise, la partie donne le même palmarès")
	var w3 = SV.world_from_dict(JSON.parse_string(SV.texte(w)))[0]
	_verifier(w3.companies[0].models[0].salon == m.salon and w3.salon["votes"].size() == pa["votes"].size() and w3.companies[0].stand_t == 11, "la sauvegarde garde le palmarès et l'effet")
	# hors de prix : une nouveauté deux fois plus chère que les autres
	w = SV.world_from_dict(JSON.parse_string(texte))[0]
	moi = w.companies[0]
	m = moi.active_models()[0]
	m.q_on_sale = 1
	m.generation = 1
	var r = w.companies[1]
	r.active_models()[0].spec = E.make_spec(m.spec.body, m.spec.engine, m.spec.finish, [], [], "a")
	r.active_models()[0].price = m.price
	m.price *= 2.0
	_verifier(Sl.hors_de_prix(w, moi, m), "une nouveauté au double du prix des autres est hors de prix")
	Sl.juger(w, {moi: m})
	_verifier(w.salon["bide"].size() == 1 and Sl.attrait(w, m) < 0.0, "la presse le dit, et les ventes s'en ressentent")
	# sans réponse, le Salon se juge tout seul ; un seul palmarès par an
	w = _partie(9)
	_avancer(w, 12)
	_verifier(int(w.salon.get("t", -1)) == 11 and not w.salon["votes"].any(func(x): return x["qui"] == "Minerva"), "sans stand, le joueur n'y est pas, et le Salon a lieu quand même")
	var gagnants := {}
	_avancer(w, 24)
	for c in w.active():
		for x in c.models:
			if not x.salon.is_empty():
				gagnants[c.name] = true
	_verifier(gagnants.size() >= 2, "les concurrents y gagnent et y perdent aussi (%s)" % ", ".join(gagnants.keys()))

	print("Les patrons")
	var Rv = load("res://jeu/rivaux.gd")
	var trous := 0
	for s in Rv.PHRASES:
		for c in Rv.PHRASES[s]:
			for x in Rv.PHRASES[s][c]:
				if "{" in String(x).format({"moi": "Minerva", "voiture": "Junior", "dans": "dans le centre-ville", "corps": "Une berline"}) or x.length() > 130:
					trous += 1
					print("    ", s, " ", c, " : ", x)
	_verifier(trous == 0, "toutes les phrases se remplissent et tiennent en deux lignes")
	var j = root.get_node("Jeu")
	j._silence = true
	j.fin_voulue = 1975
	j.nouvelle_partie("Minerva", 21)
	Diag._ouvrir(j.world, j.joueur, "berline")
	var dits := []
	for _i in 60:
		j.joueur.cash = maxf(j.joueur.cash, 2000000.0)
		if j.world.t == 9:
			C.set_price(j.world, j.joueur, 0, j.joueur.models[0].price * 0.85)
		if j.world.t == 14:
			for q in D.DISTRICTS:
				if not j.joueur.dealers.has(q.key) and j.world.companies[1].dealers.has(q.key):
					C.dealer_open(j.world, j.joueur, q.key)
					break
		j.trimestre_suivant()
		if j.dernier_rapport.has("rival_dit"):
			dits.append([j.world.t - 1, j.dernier_rapport["rival_dit"]["sujet"], j.dernier_rapport["rival_dit"]["patron"]])
	j.attendre_ecriture()
	var trop := 0
	for i in range(1, dits.size()):
		if dits[i][2] == dits[i - 1][2] and dits[i][0] - dits[i - 1][0] < 3:
			trop += 1
	_verifier(dits.size() >= 3 and dits.size() <= 25 and trop == 0, "%d prises de parole en quinze ans : %s" % [dits.size(), str(dits).left(260)])

	print("Les couleurs")
	var mini_ := INF
	for t in j.TEINTES:
		j.teinte = t[0]
		var l2: Array = [Color(t[2]), j.S.COULEUR_RIVAL, j.S.COULEUR_ADLER] + j.couleurs_venues().values()
		for a in l2.size():
			for b in range(a + 1, l2.size()):
				if a > 0 or b > 2:                 # la teinte du joueur face à Montclair et Adler : il l'a choisie en les voyant
					mini_ = minf(mini_, j.ecart_couleurs(l2[a], l2[b]))
	_verifier(mini_ >= 10.0, "les nouveaux venus se distinguent de toutes les marques, quelle que soit la teinte du joueur (écart le plus faible : %.1f)" % mini_)
	j.teinte = "rouge"
	_verifier(j.couleurs_venues()["Bellandi"] != j.COULEURS_VENUS["Bellandi"], "devant un joueur vermillon, Bellandi n'est plus rouge")
	j.teinte = "vert"
	_verifier(j.couleurs_venues()["Bellandi"] == j.COULEURS_VENUS["Bellandi"] and j.couleurs_venues()["Kessler"] == j.COULEURS_VENUS["Kessler"], "ailleurs, chacun garde la sienne")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
