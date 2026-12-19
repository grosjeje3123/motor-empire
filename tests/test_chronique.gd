# La chronique (règles 0.9e), sans affichage : un événement par année de 1950 à 1960, ses effets sur le trimestre
# (acier, grève, demande, fiabilité, rallyes suspendus), ses annonces, ses décors ; rien de tout cela en règles 0.9d.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(regles := "0.9e", trimestres := 0) -> T.World:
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
	return w


## Le monde placé au trimestre t (indices et annonces refaits), sans jouer les trimestres d'avant.
func _au(w: T.World, t: int) -> T.World:
	w.t = t
	w.news.clear()
	E.update_events(w)
	return w


func _initialize() -> void:
	D.charger()
	print("Le calendrier")
	var ans := {}
	for h in D.CHRONIQUE:
		ans[h[0] / 4] = true
	for h in D.HISTORY:
		for t in range(h[0], h[1] + 1):
			ans[t / 4] = true
	var manque := []
	for a in 11:
		if not ans.has(a):
			manque.append(1950 + a)
	_verifier(manque.is_empty() and D.CHRONIQUE.size() >= 9, "chaque année de 1950 à 1960 a son événement (%d dans la chronique, manquent : %s)" % [D.CHRONIQUE.size(), str(manque)])
	var w := _monde()
	var vus := 0
	for a in 11:
		_au(w, 4 * a)
		if not E.evenement_de_l_annee(w).is_empty() and E.evenement_de_l_annee(w)["titre"] != "":
			vus += 1
	_verifier(vus == D.CHRONIQUE.size(), "l'événement de l'année se lit dès janvier, avec son titre (%d)" % vus)

	print("Les effets")
	var m: T.Model = w.companies[0].models[0]
	var v := _monde("0.9d")                      # le même monde sans chronique, pour comparer au même trimestre
	var mv: T.Model = v.companies[0].models[0]
	_au(v, D.qidx(1951, 1))
	var c0 := E.unit_cost(mv.spec, v.companies[0], v, 0)
	_au(w, D.qidx(1951, 1))
	var c1 := E.unit_cost(m.spec, w.companies[0], w, 0)
	_verifier(c1 > c0 * 1.005 and c1 < c0 * 1.03 and w.news.size() == 1 and "Corée" in w.news[0], "1951 : l'acier renchérit le prix de revient (%.0f → %.0f), annoncé une fois" % [c0, c1])
	_au(w, D.qidx(1951, 2))
	_verifier(w.news.is_empty() and E.chronique(w, "steel") > 1.0, "l'annonce ne revient pas au trimestre suivant, l'effet dure")
	_au(w, D.qidx(1951, 3))
	_au(v, D.qidx(1951, 3))
	_verifier(absf(E.unit_cost(m.spec, w.companies[0], w, 0) - E.unit_cost(mv.spec, v.companies[0], v, 0)) < 1e-6, "été 1951 : le prix de revient est revenu")
	_au(w, D.qidx(1953, 3))
	_verifier(absf(w.strike - 0.75) < 1e-9 and E.decors(w) == ["greve"], "été 1953 : les usines aux trois quarts, piquets en ville")
	_au(w, D.qidx(1953, 4))
	_verifier(w.strike == 1.0 and E.decors(w).is_empty(), "automne 1953 : le travail a repris")
	_au(w, D.qidx(1954, 1))
	_verifier(absf(w.demand - 0.93) < 1e-9 and E.decors(w) == ["grand_froid"], "hiver 1954 : moins d'acheteurs, la ville sous la neige")
	var d: D.District = D.DISTRICTS[0]
	_au(v, D.qidx(1955, 3))
	var u0 := E.utility_base(mv.spec, v.companies[0], d, v)
	_au(w, D.qidx(1955, 3))
	var u1 := E.utility_base(m.spec, w.companies[0], d, w)
	_verifier(u1 > u0 and E.chronique(w, "rallye") == 0.0 and E.chronique(w, "fiab") == 1.25, "été 1955 : la fiabilité pèse plus lourd (%.3f → %.3f), épreuves suspendues" % [u0, u1])
	_au(w, D.qidx(1955, 4))
	w.companies[0].models[0].q_on_sale = 4
	_verifier(O._rallye(w, w.companies[0]).is_empty(), "pas de rallye proposé à l'automne 1955")
	_au(w, D.qidx(1956, 4))
	_verifier(E.chronique(w, "rallye") == 1.0 and not O._rallye(w, w.companies[0]).is_empty(), "les rallyes reviennent à l'automne 1956")
	_au(w, D.qidx(1956, 3))
	_verifier(absf(w.demand - 1.04) < 1e-9 and E.decors(w) == ["foule_plage"], "été 1956 : congés payés, la plage se remplit")
	_au(w, D.qidx(1957, 1))
	_verifier(w.fuel > 1.0 and E.decors(w).has("rationnement") and E.decors(w).has("foule_plage"), "1957 : essence rationnée (Suez), rues vides ; la plage reste courue")
	_au(w, D.qidx(1958, 2))
	_verifier(absf(w.demand - 0.9) < 1e-9, "1958 : le ralentissement est toujours là")
	_au(w, D.qidx(1959, 2))
	_verifier(absf(w.demand - 0.97) < 1e-9, "1959 : le Marché commun prend quelques clients")
	_au(w, D.qidx(1960, 3))
	_verifier(w.demand == 1.0 and E.decors(w).has("course"), "été 1960 : la course cycliste en ville, sans effet sur les comptes")
	_au(w, D.qidx(1950, 3))
	_verifier(E.decors(w) == ["pavoise"] and w.demand == 1.0 and E.chronique(w, "steel") == 1.0, "été 1950 : la ville pavoise, l'année guidée n'est pas touchée")

	print("Hors chronique")
	var tout_neutre := true
	for t in 44:
		_au(v, t)
		if not E.decors(v).is_empty() or E.chronique(v, "steel") != 1.0 or E.chronique(v, "fiab") != 1.0 or E.chronique(v, "rallye") != 1.0 or not E.evenement_de_l_annee(v).is_empty():
			tout_neutre = false
		if t == D.qidx(1953, 3) and v.strike != 1.0:
			tout_neutre = false
	_verifier(tout_neutre, "en règles 0.9d : ni effet, ni décor, ni annonce")

	print("Sauvegarde")
	var s := _monde("0.9e", 4)
	_verifier(s.t == 4 and E.chronique(s, "steel") > 1.0, "partie jouée jusqu'à l'hiver 1951 : l'acier est cher")
	var s2: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(s, {}))))[0]
	_verifier(s2.regles == "0.9e" and E.chronique(s2, "steel") == E.chronique(s, "steel") and absf(E.unit_cost(s2.companies[0].models[0].spec, s2.companies[0], s2, 0) - E.unit_cost(s.companies[0].models[0].spec, s.companies[0], s, 0)) < 1e-6, "la partie rechargée retrouve l'effet en cours")
	C.advance(s)
	C.advance(s2)
	_verifier(absf(s.companies[0].cash - s2.companies[0].cash) < 1e-6, "et donne les mêmes comptes au trimestre suivant")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
