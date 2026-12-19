# Ateliers et après-vente (règles 0.9c), sans affichage : parc de voitures en circulation, ouverture d'un atelier,
# entretiens et comptes, attrait pour les acheteurs, tarifs, fermeture, projections chiffrées, sauvegarde ; les
# concurrents ouvrent leurs ateliers aussi ; rien de tout cela en règles 0.9b. Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const R = preload("res://moteur/reseau.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _monde(regles := "0.9c", trimestres := 8) -> T.World:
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


func _initialize() -> void:
	D.charger()
	var P: Dictionary = D.APRES_VENTE
	print("Parc")
	var w := _monde("0.9c", 0)
	var p: T.Company = w.companies[0]
	_verifier(p.parc.is_empty() and p.halls["residentiel"].has("atelier") and not p.halls["residentiel"]["atelier"], "au départ : aucun parc, des halls sans atelier")
	C.advance(w)
	var vendu := 0.0
	for d in D.DISTRICTS:
		vendu += float(w.market[d.key].get("Minerva", 0.0))
	_verifier(vendu > 0 and absf(D.psum(p.parc.values()) - vendu) < 1e-6, "après un trimestre, le parc compte les voitures vendues (%.1f)" % vendu)
	var avant := D.psum(p.parc.values())
	C.advance(w)
	var vendu2 := 0.0
	for d in D.DISTRICTS:
		vendu2 += float(w.market[d.key].get("Minerva", 0.0))
	_verifier(absf(D.psum(p.parc.values()) - (avant * (1.0 - float(P["usure"])) + vendu2)) < 1e-6, "chaque trimestre le parc perd %d %% de ses voitures et reçoit les ventes" % int(round(100 * float(P["usure"]))))

	print("Ouvrir un atelier")
	w = _monde()
	p = w.companies[0]
	var k := "residentiel"
	var ch := R.chiffres_atelier(w, p, k)
	_verifier(ch["parc"] > 0 and ch["parc_terme"] > ch["parc"] and ch["terme"]["resultat"] > ch["maintenant"]["resultat"], "la fiche : parc de %.0f voitures, %.0f dans %d trimestres ; résultat %.0f aujourd'hui, %.0f à terme" % [
			ch["parc"], ch["parc_terme"], ch["terme_q"], ch["maintenant"]["resultat"], ch["terme"]["resultat"]])
	_verifier(ch["ventes"] > 0 and ch["ventes_marge"] > 0, "les acheteurs attirés : %+.1f voitures, %+.0f de marge par trimestre" % [ch["ventes"], ch["ventes_marge"]])
	var caisse := p.cash
	var immo := p.dealer_book
	var r := C.execute(w, p, {"cmd": "open_garage", "district": k})
	_verifier(r["ok"] and p.halls[k]["atelier"] and absf(caisse - p.cash - ch["prix"]) < 1e-6 and absf(p.dealer_book - immo - ch["prix"]) < 1e-6, "%s (immobilisé avec la concession)" % r["message"])
	_verifier(not C.execute(w, p, {"cmd": "open_garage", "district": k})["ok"] and not C.execute(w, p, {"cmd": "open_garage", "district": "ouvrier"})["ok"]
			and not C.execute(w, p, {"cmd": "open_garage", "district": "bourgeois", "tariff": "gratuit"})["ok"], "refusés : deuxième atelier, quartier sans concession, tarif inconnu")
	var prevu: Dictionary = E.atelier(w, p, k)
	C.advance(w)
	var a: Dictionary = p.last.get("ateliers", {}).get(k, {})
	_verifier(not a.is_empty() and absf(a["resultat"] - prevu["resultat"]) < 1e-6 and absf(a["recette"] - a["entretiens"] * float(P["entretien"]) * E.wage(w.t - 1)) < 1e-3,
			"au trimestre : %.0f entretiens, recette %.0f, résultat %.0f, comme prévu" % [a["entretiens"], a["recette"], a["resultat"]])
	_verifier(absf(p.last["av_recette"] - a["recette"]) < 1e-6 and absf(p.last["av_couts"] - (a["couts"] + a["frais"])) < 1e-6, "au compte de résultat : recette et coûts de l'atelier")
	var b := R.bilan(w, p, k)
	_verifier(b.has("atelier") and absf(b["resultat"] - (b["marge"] - b["frais"] + a["resultat"])) < 1e-6, "le bilan de la concession inclut son atelier")

	print("Comptes")
	var w1 := _monde()
	var w2 := _monde()
	C.execute(w2, w2.companies[0], {"cmd": "open_garage", "district": k})
	C.advance(w1)
	C.advance(w2)
	var q1: T.Company = w1.companies[0]
	var q2: T.Company = w2.companies[0]
	_verifier(q2.last["av_recette"] > 0 and q1.last.get("av_recette", 0.0) == 0.0, "sans atelier : rien au compte ; avec : %.0f d'entretiens" % q2.last["av_recette"])
	var ventes := float(q2.last["units"]) - float(q1.last["units"])
	_verifier(ventes > 0, "le même trimestre, l'atelier fait vendre %d voitures de plus" % int(ventes))

	print("Tarifs")
	w = _monde()
	p = w.companies[0]
	C.execute(w, p, {"cmd": "open_garage", "district": k})
	var parc: float = E.atelier(w, p, k)["parc"]
	var res := {}
	for tf in D.TARIFS_ATELIER:
		res[tf] = E.atelier(w, p, k, tf)
	_verifier(res["modere"]["entretiens"] > res["normal"]["entretiens"] and res["normal"]["entretiens"] > res["eleve"]["entretiens"], "plus le tarif est bas, plus de propriétaires reviennent")
	_verifier(res["eleve"]["recette"] / res["eleve"]["entretiens"] > res["modere"]["recette"] / res["modere"]["entretiens"], "plus il est haut, plus chaque entretien rapporte")
	_verifier(E.attrait_atelier(p, k) == float(P["attrait"]) and E.attrait_atelier(p, "bourgeois") == 0.0, "attrait : %.2f avec l'atelier au tarif normal, rien sans atelier" % E.attrait_atelier(p, k))
	var e := R.effet(w, p, k, {"tarif": "modere"})
	_verifier(e["ventes"] > 0 and absf(e["atelier"] - (res["modere"]["resultat"] - res["normal"]["resultat"])) < 1e-6, "tarif modéré : %+.1f voitures vendues, %+.0f à l'atelier, %+.0f en tout" % [e["ventes"], e["atelier"], e["marge"]])
	r = C.execute(w, p, {"cmd": "set_garage_tariff", "district": k, "tariff": "eleve"})
	_verifier(r["ok"] and p.halls[k]["tarif"] == "eleve" and E.attrait_atelier(p, k) < float(P["attrait"]), r["message"])
	_verifier(not C.execute(w, p, {"cmd": "set_garage_tariff", "district": "bourgeois", "tariff": "eleve"})["ok"], "refusé : pas d'atelier dans ce quartier")

	print("Fermeture, sauvegarde")
	for i in 4:
		C.advance(w)
	var photo := JSON.stringify(p.halls)
	var w3: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	var p3: T.Company = w3.companies[0]
	_verifier(w3.regles == "0.9c" and JSON.stringify(p3.halls) == photo and absf(D.psum(p3.parc.values()) - D.psum(p.parc.values())) < 1e-6,
			"la sauvegarde garde les règles 0.9c, les ateliers et le parc")
	_verifier(absf(E.atelier(w3, p3, k)["resultat"] - E.atelier(w, p, k)["resultat"]) < 1e-6 and absf(E.forecast(w3, p3)[1] - E.forecast(w, p)[1]) < 1e-6, "même atelier et même prévision après reprise")
	immo = p.dealer_book
	var prix: float = p.halls[k]["atelier_prix"]
	r = C.execute(w, p, {"cmd": "close_garage", "district": k})
	var perte := immo - p.dealer_book
	_verifier(r["ok"] and not p.halls[k]["atelier"] and perte > 0 and perte < prix and absf(perte - prix * pow(1.0 - D.DEPREC_RATE, 4)) < 1.0, "%s" % r["message"])
	C.execute(w, p, {"cmd": "open_garage", "district": k})
	r = C.execute(w, p, {"cmd": "dealer_close", "district": k})
	_verifier(r["ok"] and not p.halls.has(k), "fermer la concession emporte son atelier")

	print("Sans atelier")
	var a9 := _monde("0.9b")
	var b9 := _monde("0.9c")
	for i in 4:
		C.advance(a9)
		C.advance(b9)
	_verifier(absf(a9.companies[0].value() - b9.companies[0].value()) < 0.01 and absf(a9.companies[1].value() - b9.companies[1].value()) < 0.01,
			"personne n'ouvre d'atelier : mêmes comptes qu'en règles 0.9b (%.2f)" % b9.companies[0].value())
	_verifier(a9.companies[0].parc.is_empty() and not C.execute(a9, a9.companies[0], {"cmd": "open_garage", "district": "residentiel"})["ok"] and not a9.companies[0].halls["residentiel"].has("atelier"),
			"règles 0.9b : ni parc ni atelier")

	print("Concurrents")
	var ouverts := 0
	var tarifs := {}
	var premier := 99
	for g in 4:
		var wi := IA.new_world(700 + g, false, "Généraliste", false, 1962, true, "0.9c", 1.0, 0.93)
		while wi.t < wi.end_t:
			C.advance(wi)
			wi.news.clear()
			for c in wi.active():
				for q in E.dealer_keys(c):
					if c.halls[q].get("atelier", false) and int(c.halls[q]["atelier_t"]) < premier:
						premier = int(c.halls[q]["atelier_t"])
		for c in wi.active():
			for q in E.dealer_keys(c):
				if c.halls[q].get("atelier", false):
					ouverts += 1
					tarifs[c.halls[q]["tarif"]] = tarifs.get(c.halls[q]["tarif"], 0) + 1
	_verifier(ouverts > 0 and premier >= 8, "en 4 parties automatiques jusqu'en 1962 : %d ateliers ouverts, le premier au T%d %d ; tarifs %s" % [ouverts, premier % 4 + 1, 1950 + premier / 4, str(tarifs)])

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
