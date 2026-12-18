# Décisions permanentes (règles 0.8a15), sans affichage : moderniser l'outillage, acheter un savoir-faire et faire
# essayer une voiture par la presse se décident à tout moment, au plein tarif ; mêmes effets que l'occasion d'un
# personnage, qui reste moins chère. Code de sortie : 0 si tout est bon.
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


func _monde(regles := "0.8") -> T.World:
	var w := T.World.new(41, true, 1960)
	w.regles = regles
	for nom in ["Minerva", "Rival"]:
		var c := T.Company.new(nom, false)
		w.companies.append(c)
		C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "bourgeois"]})
		C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco",
				"price": 6040 if nom == "Minerva" else 5540, "immediate": true})
	C.advance(w)
	w.offres.clear()
	return w


func _initialize() -> void:
	D.charger()
	print("Outillage au plein tarif")
	var w := _monde()
	var p: T.Company = w.companies[0]
	p.cash += 3000000.0
	var tarif: float = float(D.OFFRES["permanent"]["outillage"])
	p.last["util"] = 1.0
	p.offres_mem["util_1"] = 1.0
	var devis := O._outillage(w, p)
	var perm := O.permanente(w, p, "outillage")
	_verifier(not devis.is_empty() and not perm.is_empty() and absf(perm["cout"] - round(devis["cout"] * tarif / 10000.0) * 10000.0) < 1.0 and perm["cout"] > devis["cout"],
			"plein tarif %.0f, devis du directeur %.0f (rapport %.2f)" % [perm.get("cout", 0.0), devis.get("cout", 0.0), tarif])
	p.last["util"] = 0.3
	_verifier(O._outillage(w, p).is_empty() and not O.permanente(w, p, "outillage").is_empty(), "usine à 30 % : le directeur ne propose rien, la décision reste possible")
	var avant_cash := p.cash
	var r := C.execute(w, p, {"cmd": "decide", "kind": "outillage"})
	_verifier(r["ok"] and p.outillage_n == 1 and p.outillage_cap == 200 and absf(p.spend.get("outillage", 0.0) - perm["cout"]) < 0.01 and p.chantier_t == w.t
			and w.offres.is_empty(), "décidé : −4 %% sur 200 places, %.0f en frais du trimestre, chantier ce trimestre (%s)" % [perm["cout"], r["message"]])
	_verifier(absf(p.cash - avant_cash) < 0.01, "payé avec les frais du trimestre, pas sur-le-champ")
	C.execute(w, p, {"cmd": "change_capacity", "delta": 100})
	C.advance(w)
	w.offres.clear()
	var ext := O.permanente(w, p, "outillage")
	_verifier(ext.get("extension", false) and int(ext["places"]) == 100, "usine agrandie : la décision devient l'extension aux 100 nouvelles places")
	_verifier(C.execute(w, p, {"cmd": "decide", "kind": "outillage"})["ok"] and p.outillage_cap == 300 and p.outillage_n == 1, "extension faite : 300 places équipées, toujours une modernisation")
	for i in 2:
		_verifier(C.execute(w, p, {"cmd": "decide", "kind": "outillage"})["ok"], "modernisation n° %d" % (i + 2))
	var trop := C.execute(w, p, {"cmd": "decide", "kind": "outillage"})
	_verifier(not trop["ok"] and p.outillage_n == 3, "pas de quatrième (%s)" % trop["message"])

	print("Savoir-faire acheté")
	w = _monde()
	p = w.companies[0]
	p.cash += 5000000.0
	var cle := ""
	for t in D.TECHS:
		if not p.techs.has(t.key) and t.year <= 1952 and not w.patents.has(t.key) and cle == "":
			cle = t.key
	_verifier(cle != "", "une technologie de 1952 ou d'avant à acquérir (%s)" % cle)
	var tot := C.execute(w, p, {"cmd": "decide", "kind": "transfert", "arg": cle})
	_verifier(not tot["ok"], "avant 1952 : refusé (%s)" % tot["message"])
	while w.t < 8:
		C.advance(w)
		w.offres.clear()
	if w.patents.has(cle) or p.techs.has(cle):
		cle = ""
		for t in D.TECHS:
			if not p.techs.has(t.key) and t.year <= w.year() and not w.patents.has(t.key) and cle == "":
				cle = t.key
	_verifier(p.research != cle, "ce n'est pas le programme en cours (%s)" % str(p.research))
	var achat := O.permanente(w, p, "transfert", cle)
	var reste: float = E.tech_terms(w, p, cle)[1] - p.rd_progress.get(cle, 0.0)
	_verifier(not achat.is_empty() and absf(achat["prix"] - round(reste * float(D.OFFRES["permanent"]["transfert"]) / 5000.0) * 5000.0) < 1.0,
			"prix : deux fois ce qui reste à financer (%.0f pour %.0f)" % [achat.get("prix", 0.0), reste])
	r = C.execute(w, p, {"cmd": "decide", "kind": "transfert", "arg": cle})
	_verifier(r["ok"] and p.techs.has(cle) and w.patents.has(cle) and w.patents[cle]["holder"] == p and absf(p.spend.get("transfert", 0.0) - achat["prix"]) < 0.01,
			"acquise sur-le-champ, brevet déposé (%s)" % r["message"])
	_verifier(not C.execute(w, p, {"cmd": "decide", "kind": "transfert", "arg": cle})["ok"], "pas deux fois")
	var q: T.Company = w.companies[1]
	q.cash += 5000000.0
	var brevet := C.execute(w, q, {"cmd": "decide", "kind": "transfert", "arg": cle})
	_verifier(not brevet["ok"], "le concurrent ne peut plus l'acheter : un brevet la protège (%s)" % brevet["message"])
	_verifier(not C.execute(w, p, {"cmd": "decide", "kind": "transfert", "arg": "inconnue"})["ok"] and not C.execute(w, p, {"cmd": "decide", "kind": "magie"})["ok"],
			"technologie ou décision inconnue : refusées")

	print("Essai de presse demandé")
	w = _monde()
	p = w.companies[0]
	var essai := O.permanente(w, p, "essai", "Familiale")
	_verifier(not essai.is_empty() and essai["rival"] == "Rival" and essai["cout"] > 0 and essai.has("proba") and essai.has("rival_prix") and essai.has("qui"),
			"match possible contre %s, pronostic %s, coût %.0f" % [O.voiture(essai.get("rival_modele", "?"), essai.get("rival", "")), O.pronostic(essai.get("proba", 0.5)), essai.get("cout", 0.0)])
	var rep := p.reputation
	r = C.execute(w, p, {"cmd": "decide", "kind": "essai", "arg": "Familiale"})
	var pts := float(D.OFFRES["essai"]["points"])
	_verifier(r["ok"] and absf(absf(p.reputation - rep) - pts) < 0.01 and absf(p.spend.get("essai", 0.0) - essai["cout"]) < 0.01, "verdict rendu : réputation %+.0f, %.0f de frais (%s)" % [p.reputation - rep, essai["cout"], r["message"]])
	var encore := C.execute(w, p, {"cmd": "decide", "kind": "essai", "arg": "Familiale"})
	_verifier(not encore["ok"], "pas deux fois dans l'année (%s)" % encore["message"])
	C.advance(w)
	_verifier(absf(p.last.get("essai", 0.0) - essai["cout"]) < 0.01, "la dépense est au compte de résultat du trimestre")
	var w2: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {"joueur": 0}))))[0]
	_verifier(not C.execute(w2, w2.companies[0], {"cmd": "decide", "kind": "essai", "arg": "Familiale"})["ok"], "le délai d'un an survit à la sauvegarde")
	for i in 3:
		C.advance(w)
		w.offres.clear()
	_verifier(not O.permanente(w, p, "essai", "Familiale").is_empty(), "un an plus tard, la rédaction peut revenir")
	_verifier(not C.execute(w, p, {"cmd": "decide", "kind": "essai", "arg": "Inconnue"})["ok"], "modèle inconnu : refusé")

	print("Garde-fous")
	var w7 := _monde("0.7")
	_verifier(not C.execute(w7, w7.companies[0], {"cmd": "decide", "kind": "outillage"})["ok"] and O.permanente(w7, w7.companies[0], "outillage").is_empty(),
			"règles 0.7 : aucune décision permanente")
	w = _monde()
	p = w.companies[0]
	p.cash = 0.0
	p.debt = p.credit_line()
	var pauvre := C.execute(w, p, {"cmd": "decide", "kind": "outillage"})
	_verifier(not pauvre["ok"] and p.outillage_n == 0 and w.offres.is_empty(), "sans financement : refusé, rien ne reste en attente (%s)" % pauvre["message"])
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
