# 0.18a3 : les crises (moteur/crises.gd) : essais d'endurance, tirage du vice de série, conduites, fuite, agent perdu, scandale,
# sauvegarde.   godot --headless --path . --script res://tests/test_crises.gd
extends SceneTree
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Cr = preload("res://moteur/crises.gd")
const Sauvegarde = preload("res://moteur/sauvegarde.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
var echecs := 0


func _verifier(ok: bool, quoi: String) -> void:
	print(("  ok  " if ok else "  ÉCHEC  ") + quoi)
	echecs += 0 if ok else 1


## Une partie avec un joueur (Minerva) qui a déjà une voiture, une usine et des concessions.
func _partie(g: int, fin := 1975) -> T.World:
	var w = IA.new_world(g, false, null, false, fin, true, "0.10", 1.0, 0.93, "")
	w.chaine = true
	var moi := T.Company.new("Minerva", true)
	w.companies.insert(0, moi)
	Diag._ouvrir(w, moi, "berline")
	w.set_meta("joueur_auto", true)
	return w


func _avancer(w: T.World, t: int) -> void:
	while w.t < t:
		C.advance(w)


func _initialize() -> void:
	D.charger()
	D.REGLES_010["salon"] = {}          # 0.18a4 : le concours du Salon changerait qui vend quoi au moment de la crise (tests/test_avenir.gd)
	print("Hors des parties neuves, rien")
	var vieux = IA.new_world(3)
	_verifier(Cr.p(vieux).is_empty() and Cr.cout_endurance(vieux, vieux.companies[0]) == 0.0 and Cr.fiab_attendue(vieux) == 0.0, "sans « chaine » : ni essais, ni crise, ni exigence")

	print("Les dates")
	var dv := {}
	var scandales := 0
	for g in 300:
		var w0 = T.World.new()
		w0.seed = g
		w0.regles = "0.10"
		w0.chaine = true
		w0.end_t = 104
		var a := Cr.date_vice(w0)
		var s := Cr.date_scandale(w0)
		dv[a] = true
		scandales += 1 if s >= 0 else 0
		if a < 46 or a > 79 or a in [64, 73] or (s >= 0 and (absi(s - a) < 8 or s < 20 or s > 86)):
			_verifier(false, "graine %d : vice %d, scandale %d" % [g, a, s])
	_verifier(dv.size() > 25, "le vice de série tombe à %d trimestres différents, entre 1961 et 1969" % dv.size())
	_verifier(scandales > 170 and scandales < 235, "un scandale dans %d parties sur 300" % scandales)

	var courtes := {}
	for g in 100:
		var w1 = T.World.new()
		w1.seed = g
		w1.regles = "0.10"
		w1.chaine = true
		w1.end_t = 44
		courtes[Cr.date_vice(w1)] = true
	_verifier(courtes.keys().min() >= 22 and courtes.keys().max() <= 35 and not courtes.has(27), "partie courte : entre 1955 et 1958, jamais pendant Suez")

	print("Qui risque quoi")
	var w = _partie(1000)
	_avancer(w, 30)
	var moi: T.Company = w.companies[0]
	var riche: T.Company = w.companies[1]
	_verifier(moi.recherche_hist.size() == 12 and Cr.effort(w, moi)["part"] > 0.0 and Cr.effort(w, moi)["part"] <= 1.0, "effort de recherche : %d %%" % int(100 * Cr.effort(w, moi)["part"]))
	var part := func(c) -> float:
		for x in Cr.risques(w):
			if x[0] == c:
				return x[1]
		return -1.0
	for c in w.active():
		c.cash = maxf(c.cash, 3000000.0)
		c.over_limit = 0
	var avant: float = part.call(moi)
	moi.recherche_hist = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	_verifier(part.call(moi) > avant and part.call(moi) > 0.5, "sans recherche, le risque passe de %d à %d %%" % [100 * avant, 100 * part.call(moi)])
	moi.endurance = 2
	var pousses: float = part.call(moi)
	moi.endurance = 0
	_verifier(pousses < part.call(moi) - 0.1, "essais poussés %d %%, sans essais %d %%" % [100 * pousses, 100 * part.call(moi)])
	moi.recherche_hist = [9e6]
	_verifier(part.call(moi) < 0.12, "gros effort de recherche : %d %%" % [100 * part.call(moi)])
	moi.over_limit = 1
	_verifier(part.call(moi) == 0.0, "une maison au bord de la faillite est épargnée")
	moi.over_limit = 0
	moi.endurance = 1
	var f1: float = E.effective_fiab(moi.active_models()[0].spec, moi, 8)
	C.execute(w, moi, {"cmd": "set_endurance", "niveau": 2})
	_verifier(moi.endurance == 2 and absf(E.effective_fiab(moi.active_models()[0].spec, moi, 8) - f1 - 2.0) < 1e-6 and Cr.cout_endurance(w, moi) > 0, "essais poussés : fiabilité %.1f → %.1f, %d F par trimestre, recettes %s" % [f1, E.effective_fiab(moi.active_models()[0].spec, moi, 8), int(Cr.cout_endurance(w, moi)), str(moi.revenue_hist.slice(-4))])
	_verifier(not C.execute(w, moi, {"cmd": "set_endurance", "niveau": 7})["ok"], "un niveau inconnu est refusé")

	print("Le joueur frappé")
	D.REGLES_010["crises"]["vice"]["reference"] = 0.0              # il ne reste que lui à tirer : le tirage doit le trouver
	for choix in ["rappel", "silence", "nier"]:
		w = _partie(1000)
		w.set_meta("joueur_auto", true)
		var tv := Cr.date_vice(w)
		_avancer(w, tv - 1)
		moi = w.companies[0]
		moi.is_ai = false
		for c in w.active():
			if c != moi:
				c.over_limit = 1                           # il ne reste que lui à tirer
		moi.cash = maxf(moi.cash, 6e6)
		C.advance(w)
		var v := Cr.de_type(moi, "vice")
		if choix == "rappel":
			_verifier(not v.is_empty() and int(v["t"]) == w.t and v["modele"] != "" and "tombe en panne" in " ".join(w.news), "%s : la %s (T%d %d)" % [moi.name, v.get("modele", "?"), w.t % 4 + 1, w.year()])
			_verifier(Cf.du_moment(w, moi).get("cle", "") == "vice", "la décision est à prendre")
		var u0: float = E.utility_base(moi.active_models()[0].spec, moi, D.DISTRICTS[0], w)
		var rep := moi.reputation
		var nd := moi.dealers.size()
		var r: Dictionary = C.execute(w, moi, {"cmd": "carrefour", "choix": choix})
		var u1: float = E.utility_base(moi.active_models()[0].spec, moi, D.DISTRICTS[0], w)
		_verifier(r["ok"] and u1 < u0 - 0.3 and moi.reputation < rep, "%s : %s ; attrait %.2f, réputation %d" % [choix, r["message"], u1 - u0, moi.reputation - rep])
		_verifier((moi.dealers.size() == nd - 1) == (choix == "nier"), "  concessions %d → %d %s" % [nd, moi.dealers.size(), Cr.de_type(moi, "vice").get("vers", "")])
		Cf.actualiser(w)
		_verifier(float(w.companies[2].cf.get("attrait", 0.0)) > 0.0 or w.companies[2].bankrupt, "  les autres y gagnent")
		var d := Sauvegarde.world_to_dict(w)
		var w2: T.World = Sauvegarde.world_from_dict(JSON.parse_string(JSON.stringify(d)))[0]
		_verifier(JSON.stringify(Sauvegarde.world_to_dict(w2)["monde"]["companies"][0]["crises"]) == JSON.stringify(d["monde"]["companies"][0]["crises"]) and w2.companies[0].endurance == moi.endurance and w2.companies[0].recherche_hist.size() == moi.recherche_hist.size(), "  la crise se sauve")
		var c2: float = w2.companies[0].cf.get("attrait", 0.0)
		_verifier(absf(c2 - float(moi.cf.get("attrait", 0.0))) < 1e-6, "  et pèse autant après chargement")

	print("Sur des parties entières")
	D.REGLES_010["crises"]["vice"]["reference"] = 0.2
	# 0.18a5 : chacun ses dés. Les parts sont respectées, et un petit changement ne déplace presque jamais la crise
	var wt = T.World.new()
	var quatre := []
	for n in ["A", "B", "C"]:
		var ct = T.Company.new()
		ct.name = n
		quatre.append(ct)
	var compte := {}
	var bouge := 0
	for g in 4000:
		wt.seed = g
		wt.t = 50
		var r1: Array = Cr.tirer(wt, [[quatre[0], 0.45], [quatre[1], 0.44], [quatre[2], 0.0]])
		var r2: Array = Cr.tirer(wt, [[quatre[1], 0.45], [quatre[0], 0.44], [quatre[2], 0.0]])      # l'ordre des risques s'inverse
		var n1: String = r1[0].name if not r1.is_empty() else "-"
		compte[n1] = int(compte.get(n1, 0)) + 1
		bouge += 1 if n1 != (r2[0].name if not r2.is_empty() else "-") else 0
	_verifier(absf(compte["A"] / 4000.0 - 0.45) < 0.03 and absf(compte["B"] / 4000.0 - 0.44) < 0.03 and absf(compte["-"] / 4000.0 - 0.11) < 0.02 and not compte.has("C"), "le tirage respecte les parts : %s" % compte)
	_verifier(bouge < 80, "deux risques qui s'échangent leur rang : la crise change de maison dans %d parties sur 4 000" % bouge)
	var qui := {}
	var fuites := 0
	var agents := 0
	var scand := 0
	for g in [1001, 1006, 1030]:
		w = _partie(g, 1975)
		_avancer(w, 90)
		var n := 0
		for c in w.companies:
			var v := Cr.de_type(c, "vice")
			if not v.is_empty():
				n += 1
				qui[c.name] = int(qui.get(c.name, 0)) + 1
				fuites += 1 if v.has("su") else 0
				agents += 1 if v.has("agent") else 0
			if not Cr.de_type(c, "scandale").is_empty():
				scand += 1
				_verifier(c != w.companies[0] and E.importateur(w, c).is_empty(), "graine %d : scandale chez %s" % [g, c.name])
		_verifier(n == 1, "graine %d : un vice de série et un seul (%s)" % [g, str(qui)])
		if Cr.date_scandale(w) >= 0 and Cr.date_scandale(w) < 86:
			_verifier(w.companies.any(func(c): return not Cr.de_type(c, "scandale").is_empty()), "  et le scandale annoncé a eu lieu")
	print("  fuites %d, agents partis %d, scandales %d" % [fuites, agents, scand])
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
