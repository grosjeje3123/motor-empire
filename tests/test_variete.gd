# Offres variées et concurrents à égalité (règles 0.9d), sans affichage : Salon de l'automobile, rallye, rotation des
# familles d'offres, décisions permanentes et service de sécurité des concurrents ; rien de tout cela en règles 0.9c.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(regles := "0.9d", trimestres := 6) -> T.World:
	var w := T.World.new(11, true, 1960)
	w.regles = regles
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w.companies.append(c)
		C.execute(w, c, {"cmd": "found", "capacity": 300, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco",
				"price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	w.companies[0].cash += 2000000.0
	for i in trimestres:
		C.advance(w)
	w.offres.clear()
	w.news.clear()
	return w


func _poser(w: T.World, c: T.Company, o: Dictionary) -> Dictionary:
	w.offre_seq += 1
	o["id"] = w.offre_seq
	o["company"] = c.name
	o["t"] = w.t
	o["expire"] = w.t + 1
	w.offres.append(o)
	return o


func _initialize() -> void:
	D.charger()
	print("Salon de l'automobile")
	var w := _monde()               # t = 6 : troisième trimestre de l'année
	var p: T.Company = w.companies[0]
	_verifier(w.t % 4 == 2 and not O._salon(w, p).is_empty(), "proposé au printemps ou à l'été (T%d)" % (w.t % 4 + 1))
	var o := _poser(w, p, O._salon(w, p))
	var ch := O.chiffres(w, p, o)
	_verifier(ch["possible"] and ch["gain"] > 0 and absf(ch["apres"] - (p.awareness + float(o["notoriete"]))) < 1e-9, "la carte : notoriété de %d à %d %%, gain attendu %.0f pour %.0f de stand" % [
			int(round(100 * ch["notoriete"])), int(round(100 * ch["apres"])), ch["gain"], o["cout"]])
	var aw := p.awareness
	var r := C.execute(w, p, {"cmd": "offer_accept", "offer": o["id"]})
	_verifier(r["ok"] and absf(p.awareness - (aw + float(o["notoriete"]))) < 1e-9 and absf(p.spend.get("promotion", 0.0) - float(o["cout"])) < 1e-6, r["message"])
	C.advance(w)
	_verifier(absf(p.last.get("promotion", 0.0) - float(o["cout"])) < 1e-6 and p.awareness < aw + float(o["notoriete"]), "le stand est au compte de résultat ; l'effet commence à s'estomper")
	w = _monde("0.9d", 8)
	_verifier(O._salon(w, w.companies[0]).is_empty(), "pas de Salon en hiver (T%d)" % (w.t % 4 + 1))
	w = _monde()
	w.companies[0].awareness = 0.95
	_verifier(O._salon(w, w.companies[0]).is_empty(), "pas de stand pour une marque déjà connue de presque tous")

	print("Rallye")
	w = _monde("0.9d", 7)           # t = 7 : fin d'année
	p = w.companies[0]
	var ro := O._rallye(w, p)
	_verifier(w.t % 4 == 3 and not ro.is_empty() and ro["modele"] == "Familiale" and ro["p_abandon"] >= 0.05 and ro["p_abandon"] <= 0.5
			and ro["p_victoire"] > 0 and ro["p_victoire"] + ro["p_abandon"] < 1.0, "proposé en fin d'année : victoire %d %%, abandon %d %%" % [int(round(100 * ro["p_victoire"])), int(round(100 * ro["p_abandon"]))])
	var issues := {}
	for g in range(1, 60):
		var wg := _monde("0.9d", 7)
		wg.seed = g
		var pg: T.Company = wg.companies[0]
		var og := _poser(wg, pg, O._rallye(wg, pg))
		var aw0 := pg.awareness
		var rep0 := pg.reputation
		var rg := C.execute(wg, pg, {"cmd": "offer_accept", "offer": og["id"]})
		var issue := String(og.get("issue", ""))
		if not issues.has(issue):
			var pr: Dictionary = D.OFFRES["rallye"]
			var bon := false
			match issue:
				"victoire": bon = absf(pg.awareness - (aw0 + float(pr["victoire_notoriete"]))) < 1e-9 and absf(pg.reputation - (rep0 + float(pr["victoire_reputation"]))) < 1e-9
				"arrivee": bon = absf(pg.awareness - (aw0 + float(pr["arrivee_notoriete"]))) < 1e-9 and pg.reputation == rep0
				"abandon": bon = pg.awareness == aw0 and absf(pg.reputation - (rep0 - float(pr["abandon"]))) < 1e-9
			issues[issue] = bon and rg["ok"] and absf(pg.spend.get("promotion", 0.0) - float(og["cout"])) < 1e-6
			print("          %s : %s" % [issue, rg["message"]])
	_verifier(issues.size() == 3 and issues.get("victoire", false) and issues.get("arrivee", false) and issues.get("abandon", false), "les trois issues : victoire, arrivée, abandon, avec leurs effets")
	w = _monde("0.9d", 6)
	_verifier(O._rallye(w, w.companies[0]).is_empty(), "pas de rallye en été")

	print("Rotation des familles")
	w = _monde()
	p = w.companies[0]
	var pause := int(D.OFFRES["pause_type"])
	p.offres_mem = {"flotte": w.t - pause - 1, "n_flotte": 1}
	var vu_flotte := false
	for g in 40:
		w.seed = g
		p.offres_mem["_"] = -99
		var op := O._proposer(w, p)
		if not op.is_empty() and op["type"] == "flotte":
			vu_flotte = true
	_verifier(not vu_flotte, "une famille déjà proposée une fois attend deux fois plus longtemps")
	var w9 := _monde("0.9c")
	_verifier(not w9.variete_active() and O._proposer(w9, w9.companies[0]).get("type", "") not in ["salon", "rallye"], "règles 0.9c : ni Salon ni rallye")
	var compte := {}
	var doublons := 0
	for g in 3:
		var wi := IA.new_world(900 + g, false, "Généraliste", false, 1960, true, "0.9d", 1.0, 0.93)
		var j: T.Company = wi.companies[0]
		while wi.t < wi.end_t:
			C.advance(wi)
			wi.news.clear()
		for k in j.offres_mem:
			if String(k).begins_with("n_"):
				compte[k.substr(2)] = int(compte.get(k.substr(2), 0)) + int(j.offres_mem[k])
				doublons = maxi(doublons, int(j.offres_mem[k]))
	_verifier(compte.size() >= 6 and doublons <= 3, "en 3 parties automatiques : %d familles proposées, aucune plus de %d fois dans une partie (%s)" % [compte.size(), doublons, str(compte)])

	print("Concurrents à égalité")
	var decisions := {}
	var securite := 0
	for g in 4:
		var wi := IA.new_world(700 + g, false, "Généraliste", false, 1960, true, "0.9d", 1.0, 0.93)
		while wi.t < wi.end_t:
			C.advance(wi)
			wi.news.clear()
		for c in wi.companies:
			for k in c.ai_mem:
				if String(k).begins_with("decide_"):
					decisions[k] = int(decisions.get(k, 0)) + int(c.ai_mem[k])
			if c.securite:
				securite += 1
	_verifier(not decisions.is_empty(), "en 4 parties automatiques, les constructeurs prennent des décisions permanentes : %s" % str(decisions))
	_verifier(securite >= 1 and securite <= 4, "un service de sécurité chez le mieux valorisé (%d en fin de partie, sur 4 parties)" % securite)
	var w8 := IA.new_world(700, false, "Généraliste", false, 1960, true, "0.9c", 1.0, 0.93)
	while w8.t < w8.end_t:
		C.advance(w8)
	var rien := true
	for c in w8.companies:
		rien = rien and not c.securite
		for k in c.ai_mem:
			rien = rien and not String(k).begins_with("decide_")
	_verifier(rien, "règles 0.9c : ni décision permanente ni service de sécurité chez les concurrents")

	print("Sauvegarde")
	w = _monde("0.9d", 7)
	p = w.companies[0]
	_poser(w, p, O._rallye(w, p))
	var w2: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(w2.regles == "0.9d" and w2.offres.size() == 1 and w2.offres[0]["type"] == "rallye" and O.chiffres(w2, w2.companies[0], w2.offres[0])["possible"], "une offre de rallye en attente survit à la sauvegarde")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
