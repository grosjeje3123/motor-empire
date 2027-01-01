# 0.14a4 : le bilan expliqué. D'un trimestre à l'autre, le résultat bouge : ce fichier dit de combien, poste par
# poste (le pont entre les deux résultats tombe juste au franc près), et retient UNE cause — le poste qui pèse le
# plus dans le sens du mouvement — avec l'écran où l'on peut y faire quelque chose. Une cause n'est avancée que si
# les chiffres la montrent : prix changé, concession ouverte, usine pleine, modèle concurrent arrivé, impôt de
# l'année… ; sinon le texte dit simplement ce qui a bougé. Rien ici ne touche au moteur.
# Et les records : meilleur trimestre de ventes, meilleur résultat, première place des ventes de la ville.
extends RefCounted

const D = preload("res://moteur/D.gd")
const Fmt = preload("res://moteur/fmt.gd")
const E = preload("res://moteur/moteur.gd")
const Cr = preload("res://moteur/crises.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Sl = preload("res://moteur/salon.gd")

## En dessous, le résultat est dit stable et rien n'est expliqué : 5 000 F, ou 2 % du chiffre d'affaires (une petite
## maison de 25 voitures par trimestre s'inquiète de 7 000 F, une grande de 100 000).
const SEUIL := 5000.0
const SEUIL_PART := 0.02
const NOMS_ECRANS := {"catalogue": "Voir le catalogue", "production": "Voir l'usine", "reseau": "Voir les concessions",
		"concurrents": "Voir les concurrents", "finances": "Voir les comptes", "publicite": "Voir la publicité",
		"recherche": "Voir la recherche"}


## Ce que le marché promettait avant le tirage du trimestre (à prendre AVANT de jouer le trimestre).
static func avant_tour(jeu) -> Dictionary:
	var w = jeu.world
	var attendu := 0.0
	for k in jeu.joueur.dealers:
		attendu += w.acheteurs(D.DISTRICT[k]) * w.demand
	return {"conjoncture": w.demand, "attendu": attendu, "effets": effets(jeu)}


## 0.18a5 (audit 0.18a4 : « expliquer les variations importantes de ventes par leurs causes précises »). Ce que pèsent en ce
## moment les choses qui passent : une crise, chez soi ou en face, un prix du Salon, la réclame. Pour chacune, les ventes prévues
## avec elle moins les ventes prévues sans elle : {clé: {"n", …}}. Comparé d'un trimestre à l'autre, c'est sa part du mouvement.
static func effets(jeu) -> Dictionary:
	var w = jeu.world
	var c = jeu.joueur
	var out := {}
	if not w.chaine or c.dealers.is_empty() or c.active_models().is_empty():
		return out
	var ventes := func() -> float: return D.psum(E.forecast(w, c)[0].values())
	var tout: Dictionary = E.forecast(w, c)[0]
	var ici: float = D.psum(tout.values())
	var v: Dictionary = Cr.de_type(c, "vice")
	var a := _poids_du_vice(w, c, v)
	if absf(a) > 0.001:
		var cf0: Dictionary = c.cf
		var rep0: float = c.reputation
		c.cf = cf0.duplicate()
		c.cf["attrait"] = float(c.cf.get("attrait", 0.0)) - a
		c.reputation = D.clampx(rep0 + _reputation_perdue(w, c, v))
		out["vice"] = {"n": snappedf(ici - ventes.call(), 0.1), "modele": v["modele"], "choix": c.carrefours.get("vice", ""), "su": int(v.get("su", -1)) >= 0}
		c.cf = cf0
		c.reputation = rep0
	for r in w.companies:
		var vr: Dictionary = Cr.de_type(r, "vice") if r != c else {}
		if vr.is_empty() or not r.carrefours.has("vice"):
			continue
		var g: Dictionary = Cr.p(w)["vice"]["conquete"][r.carrefours["vice"]]
		if w.t - int(vr["t"]) < int(g["duree"]):
			var cf1: Dictionary = c.cf
			c.cf = cf1.duplicate()
			c.cf["attrait"] = float(c.cf.get("attrait", 0.0)) - float(g["val"])
			out["vice:" + String(r.name)] = {"n": snappedf(ici - ventes.call(), 0.1), "modele": vr["modele"]}
			c.cf = cf1
	for m in c.active_models():
		if not m.salon.is_empty() and absf(Sl.attrait(w, m)) > 0.001:
			var s0: Array = m.salon
			m.salon = []
			out["salon"] = {"n": snappedf(ici - ventes.call(), 0.1), "modele": m.name}
			m.salon = s0
			break
	var vus: Dictionary = jeu.etat_bilan.get("modeles", {})
	var par := {}
	for m in c.active_models():
		if vus.has(m.name) and absf(m.price / maxf(1.0, float(vus[m.name]["prix"])) - 1.0) >= 0.01:
			par[m.name] = snappedf(float(tout.get(m, 0.0)) - float(E.forecast(w, c, {m: float(vus[m.name]["prix"])})[0].get(m, 0.0)), 0.1)
	if not par.is_empty():
		out["prix"] = {"par": par}
	if not c.campagnes.is_empty():
		var c0: Array = c.campagnes
		c.campagnes = []
		out["reclame"] = {"n": snappedf(ici - ventes.call(), 0.1)}
		c.campagnes = c0
	return out


## L'attrait que sa propre panne retire à la maison ce trimestre (la conduite choisie, puis la fuite dans L'Écho).
static func _poids_du_vice(w, c, v: Dictionary) -> float:
	if v.is_empty() or not c.carrefours.has("vice"):
		return 0.0
	var s := 0.0
	for x in [[Cf.option("vice", c.carrefours["vice"]).get("effets", []), int(v["t"])], [Cr.p(w)["vice"]["fuite"]["effets"], int(v["su"])] if int(v.get("su", -1)) >= 0 else [[], 0]]:
		for e in x[0]:
			var age: int = w.t - x[1] - int(e.get("de", 0))
			if e["quoi"] == "attrait" and age >= 0 and age < int(e.get("duree", 999)):
				s += float(e["val"])
	return s


## Ce qui manque encore à la réputation : elle remonte peu à peu pendant la méfiance des clients.
static func _reputation_perdue(w, c, v: Dictionary) -> float:
	var q: Dictionary = Cr.p(w)["vice"]
	var d := 0.0
	for x in [[float(Cf.option("vice", c.carrefours["vice"]).get("reputation", 0.0)), int(v["t"])], [float(q["fuite"]["reputation"]), int(v["su"])] if int(v.get("su", -1)) >= 0 else [0.0, 0]]:
		d -= x[0] * clampf(1.0 - float(w.t - x[1]) / float(q["mefiance"]), 0.0, 1.0)
	return d


## L'état du joueur à la clôture d'un trimestre : ce qu'il faut pour le comparer au suivant.
static func etat(jeu, avant: Dictionary = {}) -> Dictionary:
	var w = jeu.world
	var j = jeu.joueur
	var modeles := {}
	for m in j.models:
		if m.dev_left > 0 or (m.retired and int(m.last.get("sold", 0)) <= 0):
			continue
		modeles[m.name] = {"prix": float(m.last.get("prix", m.price)), "sold": int(m.last.get("sold", 0)) if not m.retired else 0,
				"missed": int(m.last.get("missed", 0)), "stock": int(m.stock), "q": int(m.q_on_sale), "style": int(m.q_style),
				"corps": m.spec.body, "par_quartier": (m.last.get("par_quartier", {}) as Dictionary).duplicate()}
	var rivaux := {}
	for c in w.companies:
		if c == j or c.bankrupt:
			continue
		for m in c.active_models():
			rivaux[c.name + "|" + m.name] = {"qui": c.name, "nom": m.name, "prix": float(m.last.get("prix", m.price)),
					"sold": int(m.last.get("sold", 0)), "corps": m.spec.body}
	var reel := 0.0
	for k in j.dealers:
		reel += float(w.market.get(k, {}).get("n", 0.0))
	var attendu := float(avant.get("attendu", 0.0))
	var l: Dictionary = j.last.duplicate()
	return {"t": w.t, "date": avant.get("date", ""), "last": l, "modeles": modeles, "rivaux": rivaux,
			"quartiers": j.dealers.duplicate(), "capacite": int(j.capacity), "conjoncture": float(avant.get("conjoncture", w.demand)),
			"alea": (reel / attendu) if attendu > 0.0 and reel > 0.0 else 1.0,
			"units": int(l.get("units", 0)) + int(l.get("fleet_units", 0)), "dette": float(j.debt)}.merged({"effets": _avec_le_salon(w, j, avant["effets"])} if avant.has("effets") else {}).merged(_agent_parti(w, j))


## L'agent que la panne a fait partir, dans l'année : {"agent": {"q", "vers"}}.
static func _agent_parti(w, j) -> Dictionary:
	var v: Dictionary = Cr.de_type(j, "vice")
	return {"agent": {"q": v["agent"], "vers": v.get("vers", "")}} if v.has("agent") and w.t - int(v["t"]) <= 5 else {}


## Le Salon se tient pendant le trimestre : ce qu'il a changé aux ventes ce trimestre-là est dans son palmarès.
static func _avec_le_salon(w, j, ef: Dictionary) -> Dictionary:
	if int(w.salon.get("t", -1)) != w.t - 1 or int(w.salon.get("plus", 0)) == 0:
		return ef
	for m in j.active_models():
		if not m.salon.is_empty():
			ef["salon"] = {"n": float(w.salon["plus"]), "modele": m.name}
	return ef


static func _f(l: Dictionary, k: String) -> float:
	return float(l.get(k, 0.0))


static func _marge_voitures(l: Dictionary) -> float:
	return _f(l, "revenue") - _f(l, "cogs") - _f(l, "sales") - _f(l, "warranty")


static func _exceptionnel(l: Dictionary) -> float:
	return -(_f(l, "prime") + _f(l, "transfert") + _f(l, "outillage") + _f(l, "essai") + _f(l, "coups") + _f(l, "promotion") + _f(l, "carrefour") + _f(l, "export_frais")) \
			- _f(l, "penalty") + _f(l, "disposal") - _f(l, "study") + _f(l, "licence")


## Compare deux clôtures qui se suivent. Rend {} si elles ne se suivent pas ou si l'une n'a pas de comptes.
## Sinon {"avant", "apres", "delta", "stable", "postes": [[clé, libellé, montant]…] du plus lourd au plus léger,
## "cause": {"cle", "texte", "court", "ecran", "bouton", "montant"} ou {}}.
static func comparer(a: Dictionary, b: Dictionary) -> Dictionary:
	if a.is_empty() or b.is_empty() or int(b.get("t", 0)) != int(a.get("t", -9)) + 1:
		return {}
	var la: Dictionary = a["last"]
	var lb: Dictionary = b["last"]
	if not la.has("profit") or not lb.has("profit"):
		return {}
	var pa := _f(la, "profit")
	var pb := _f(lb, "profit")
	var delta := pb - pa
	# le pont : marge des voitures (volume, puis marge par voiture), puis chaque ligne des comptes
	var ua := maxi(0, int(a["units"]))
	var ub := maxi(0, int(b["units"]))
	var ma := _marge_voitures(la)
	var mb := _marge_voitures(lb)
	var volume := float(ub - ua) * (ma / ua) if ua > 0 else (mb if ub > 0 else 0.0)
	var unitaire := (mb - ma) - volume
	var postes := [["volume", "Nombre de voitures vendues", volume], ["marge", "Marge par voiture", unitaire]]
	for x in [["usine", "Usine", "factory"], ["concessions", "Concessions", "dealers"], ["generaux", "Frais généraux", "overhead"],
			["recherche", "Recherche", "rd"], ["publicite", "Publicité", "ads"], ["stockage", "Stockage", "holding"],
			["amortissements", "Amortissements", "deprec"], ["interets", "Intérêts", "interest"], ["impot", "Impôt sur les bénéfices", "tax"]]:
		postes.append([x[0], x[1], -(_f(lb, x[2]) - _f(la, x[2]))])
	postes.append(["exceptionnel", "Dépenses et recettes exceptionnelles", _exceptionnel(lb) - _exceptionnel(la)])
	postes.append(["apres_vente", "Ateliers d'après-vente", (_f(lb, "av_recette") - _f(lb, "av_couts")) - (_f(la, "av_recette") - _f(la, "av_couts"))])
	var somme := 0.0
	for p in postes:
		somme += p[2]
	if absf(delta - somme) > 1.0:
		postes.append(["divers", "Divers", delta - somme])
	postes = postes.filter(func(p): return absf(p[2]) >= 1.0)
	postes.sort_custom(func(x, y): return absf(x[2]) > absf(y[2]))
	var stable := absf(delta) < maxf(SEUIL, SEUIL_PART * maxf(_f(la, "revenue"), _f(lb, "revenue")))
	var r := {"avant": pa, "apres": pb, "delta": delta, "stable": stable, "postes": postes, "cause": {}, "ventes": ub - ua, "mouvement": mouvement(a, b)}
	if stable:
		return r
	for p in postes:                              # le plus lourd dans le sens du mouvement
		if signf(p[2]) == signf(delta):
			r["cause"] = _cause(p[0], p[2], a, b)
			break
	return r


static func _pc(x: float) -> String:
	return ("%d" % int(round(absf(x) * 100.0)))


static func _c(cle: String, montant: float, texte: String, court: String, ecran: String = "") -> Dictionary:
	return {"cle": cle, "montant": montant, "texte": texte, "court": court, "ecran": ecran, "bouton": NOMS_ECRANS.get(ecran, "")}


static func _dans(k: String) -> String:
	return load("res://moteur/offres.gd").dans(k)


static func _nom_quartier(k: String) -> String:
	return String(D.DISTRICT[k].name) if D.DISTRICT.has(k) else k


static func _cause(cle: String, montant: float, a: Dictionary, b: Dictionary) -> Dictionary:
	var la: Dictionary = a["last"]
	var lb: Dictionary = b["last"]
	var plus := montant > 0.0
	var m := Fmt.money(absf(montant))
	match cle:
		"volume":
			return _ventes(montant, a, b)
		"marge":
			return _marge(montant, a, b)
		"usine":
			if int(b["capacite"]) != int(a["capacite"]):
				return _c(cle, montant, "L'usine est passée de %d à %d voitures par trimestre : ses frais %s de %s." % [
						int(a["capacite"]), int(b["capacite"]), "baissent" if plus else "montent", m],
						"usine %s" % ("réduite" if plus else "agrandie"), "production")
			return _c(cle, montant, "Les frais d'usine %s de %s (salaires, équipes, ateliers)." % ["baissent" if plus else "montent", m],
					"frais d'usine", "production")
		"concessions":
			var neuves: Array = (b["quartiers"] as Array).filter(func(k): return not (a["quartiers"] as Array).has(k))
			var fermees: Array = (a["quartiers"] as Array).filter(func(k): return not (b["quartiers"] as Array).has(k))
			if not neuves.is_empty():
				var n := _ventes_quartier(b, neuves[0])
				return _c(cle, montant, "La concession ouverte à %s coûte %s de plus par trimestre ; elle a vendu %d voiture%s." % [
						_nom_quartier(neuves[0]), m, n, "s" if n > 1 else ""], "concession ouverte", "reseau")
			if not fermees.is_empty():
				return _c(cle, montant, "La concession fermée à %s ne coûte plus rien : %s de frais en moins." % [_nom_quartier(fermees[0]), m],
						"concession fermée", "reseau")
			return _c(cle, montant, "Les frais des concessions %s de %s." % ["baissent" if plus else "montent", m], "frais des concessions", "reseau")
		"recherche":
			return _c(cle, montant, "La recherche coûte %s de %s que le trimestre dernier." % [m, "moins" if plus else "plus"],
					"recherche", "recherche")
		"publicite":
			return _c(cle, montant, "La publicité coûte %s de %s que le trimestre dernier." % [m, "moins" if plus else "plus"],
					"publicité", "publicite")
		"stockage":
			var st := 0
			for k in b["modeles"]:
				st += int(b["modeles"][k]["stock"])
			return _c(cle, montant, "Le stock (%d voitures invendues) coûte %s de %s à garder." % [st, m, "moins" if plus else "plus"],
					"stock", "catalogue")
		"amortissements":
			return _c(cle, montant, "Les amortissements %s de %s : c'est l'investissement récent (usine, modèle) qui s'étale sur les comptes, sans sortie de caisse." % [
					"baissent" if plus else "montent", m], "amortissements", "finances")
		"interets":
			return _c(cle, montant, "La dette coûte %s d'intérêts de %s." % [m, "moins" if plus else "plus"], "intérêts de la dette", "finances")
		"impot":
			if plus:
				return _c(cle, montant, "Pas d'impôt ce trimestre : celui de l'année (%s) a été compté d'un coup au trimestre dernier." % Fmt.money(_f(la, "tax")),
						"impôt de l'année passé", "")
			return _c(cle, montant, "L'impôt sur les bénéfices de l'année, %s, est compté d'un coup ce trimestre. Il revient chaque premier trimestre : ce n'est pas un recul de l'activité." % Fmt.money(_f(lb, "tax")),
					"impôt de l'année", "finances")
		"exceptionnel":
			var noms := {"prime": "prime au personnel", "transfert": "savoir-faire acheté", "outillage": "modernisation de l'outillage",
					"essai": "essai de presse", "coups": "affaires réservées", "promotion": "promotion", "carrefour": "grande décision", "export_frais": "agences à l'étranger", "penalty": "pénalités de livraison",
					"study": "étude de marché"}
			var pire := ""
			for k in noms:
				var d := _f(lb, k) - _f(la, k)
				if (d > 0.0) != plus and absf(d) > 0.5 and (pire == "" or absf(d) > absf(_f(lb, pire) - _f(la, pire))):
					pire = k
			if pire != "":
				var d2 := _f(lb, pire) - _f(la, pire)
				return _c(cle, montant, ("Dépense ponctuelle ce trimestre : %s, %s." if d2 > 0.0 else "La dépense du trimestre dernier (%s, %s) ne se répète pas.") % [
						noms[pire], Fmt.money(absf(d2))], noms[pire], "finances")
			return _c(cle, montant, "Recettes et dépenses exceptionnelles : %s de %s." % [m, "plus" if plus else "moins"], "exceptionnel", "finances")
		"apres_vente":
			return _c(cle, montant, "Les ateliers d'après-vente rapportent %s de %s." % [m, "plus" if plus else "moins"], "après-vente", "reseau")
	return _c(cle, montant, "Le résultat bouge de %s sans cause isolée." % m, "", "finances")


static func _ventes_quartier(e: Dictionary, k: String) -> int:
	var n := 0
	for nom in e["modeles"]:
		n += int((e["modeles"][nom]["par_quartier"] as Dictionary).get(k, 0))
	return n


## Pourquoi le nombre de voitures vendues a bougé : la première cause que les chiffres montrent. Un grand mouvement
## (un septième des ventes) en dit jusqu'à trois : mouvement (0.18a5).
static func _ventes(montant: float, a: Dictionary, b: Dictionary) -> Dictionary:
	return _causes_ventes(montant, a, b)[0]


## Un grand mouvement des ventes : de combien à combien, et jusqu'à trois causes ; {} si elles n'ont guère bougé.
static func mouvement(a: Dictionary, b: Dictionary) -> Dictionary:
	var ua := int(a["units"])
	var ub := int(b["units"])
	if ua <= 0 or absi(ub - ua) < 12 or absi(ub - ua) < 0.15 * ua:
		return {}
	var l := _causes_ventes(float(ub - ua), a, b)
	var rang := {}
	for i in l.size():
		rang[l[i]["texte"]] = i
	l.sort_custom(func(x, y): return rang[x["texte"]] < rang[y["texte"]] if int(x.get("n", 0)) == int(y.get("n", 0)) else int(x.get("n", 0)) > int(y.get("n", 0)))      # la plus lourde d'abord
	return {"de": ua, "a": ub, "causes": l.slice(0, 3).filter(func(x): return not ("sans cause isolée" in x["texte"])).map(func(x): return [x["texte"], x["ecran"], x["bouton"]])}


## Les causes passagères dont la part a changé d'un trimestre à l'autre (effets) : [[voitures, cause]], les plus lourdes d'abord.
static func _passageres(montant: float, a: Dictionary, b: Dictionary) -> Array:
	if not a.has("effets") or not b.has("effets"):
		return []
	var plus := montant > 0.0
	var du := absi(int(b["units"]) - int(a["units"]))
	var out := []
	var cles := {}
	for e in [a["effets"], b["effets"]]:
		for k in e:
			cles[k] = true
	cles.erase("prix")
	for k in cles:
		var xa: Dictionary = a["effets"].get(k, {})
		var xb: Dictionary = b["effets"].get(k, {})
		var dn: float = float(xb.get("n", 0.0)) - float(xa.get("n", 0.0))
		var n := int(round(absf(dn)))
		if (dn > 0.0) != plus or n < maxi(3, int(0.12 * du)):
			continue
		var modele: String = String((xb if not xb.is_empty() else xa).get("modele", ""))
		var combien := "environ %d" % n
		var t := ""
		var court := ""
		var ecran := "publicite"
		if k == "vice" and not plus:
			ecran = "recherche"
			court = "la panne de la %s" % modele
			if bool(xb.get("su", false)) and not bool(xa.get("su", false)):
				court = "L'Écho révèle la panne cachée"
				t = "L'Écho a révélé la panne de la %s, réparée en silence : %s clients de moins ce trimestre." % [modele, combien]
			else:
				t = "La panne en série de la %s : %s clients de moins ce trimestre. %s" % [modele, combien,
						{"rappel": "Vous avez tout rappelé : ils reviendront au bout de trois trimestres.", "silence": "Réparée en silence, elle pèsera plus d'un an.", "nier": "Vous avez nié : ils s'en souviendront longtemps."}.get(xb.get("choix", ""), "")]
		elif k == "vice":
			ecran = "recherche"
			court = "la panne de la %s s'oublie" % modele
			t = "La panne de la %s s'oublie : %s clients reviennent ce trimestre." % [modele, combien]
		elif String(k).begins_with("vice:"):
			var qui := String(k).substr(5)
			ecran = "concurrents"
			court = "la panne %s" % _de(qui)
			t = "Les voitures %s tombent en panne : %s de ses clients sont passés chez vous." % [_de(qui), combien] if plus else "Les clients déçus %s ont fini de changer de marque : %s de moins chez vous." % [_de(qui), combien]
		elif k == "salon":
			court = "le Salon" if plus else "l'effet du Salon est passé"
			if plus:
				t = "Le Salon a fait parler de la %s : %s clients de plus." % [modele, combien] if float(xb.get("n", 0.0)) > 0.0 else "Le mauvais accueil du Salon s'oublie : %s clients reviennent vers la %s." % [combien, modele]
			else:
				t = "La %s a été mal reçue au Salon : %s clients de moins." % [modele, combien] if float(xb.get("n", 0.0)) < 0.0 else "L'effet du Salon est passé pour la %s : %s clients de moins." % [modele, combien]
		elif k == "reclame":
			court = "la réclame" if plus else "la fin d'une campagne"
			t = "Vos campagnes de réclame ont amené %s clients de plus qu'au trimestre dernier." % combien if plus \
					else ("La réclame s'est arrêtée : %s clients de moins." % combien if xb.is_empty() else "Votre réclame porte moins : %s clients de moins qu'au trimestre dernier." % combien)
		out.append([n, _c("volume", montant, t, court, ecran)])
	out.sort_custom(func(x, y): return x[0] > y[0])
	return out


## Les ventes que le changement de prix explique : la prévision au prix d'avant le disait ; à défaut, tout le mouvement.
static func _part_du_prix(b: Dictionary, nom: String, dp: float, ne: int) -> int:
	var x: Dictionary = (b.get("effets", {}) as Dictionary).get("prix", {}) if b.get("effets") is Dictionary else {}
	if x.is_empty() or not (x["par"] as Dictionary).has(nom):
		return ne
	var n := float(x["par"][nom])
	if (n > 0.0) != (dp < 0.0) or absf(n) < maxf(2.0, 0.1 * ne):
		return 0
	return mini(ne, int(round(absf(n))))


static func _causes_ventes(montant: float, a: Dictionary, b: Dictionary) -> Array:
	var l := []
	var plus := montant > 0.0
	var du: int = int(b["units"]) - int(a["units"])
	var n := absi(du)
	var s := "s" if n > 1 else ""
	var ma: Dictionary = a["modeles"]
	var mb: Dictionary = b["modeles"]
	var passageres := _passageres(montant, a, b)
	var deja := 0                                         # ce qui est déjà expliqué, en voitures
	for x in passageres:
		deja += int(x[0])
		x[1]["n"] = x[0]
	for x in passageres:                                  # 0.18a5 : le tiers du mouvement ou plus, c'est la cause
		if x[0] >= 0.33 * n:
			l.append(x[1])
	var effet := "%d vente%s de %s, soit environ %s de marge" % [n, s, "plus" if plus else "moins", Fmt.money(absf(montant))]
	# 1. un modèle qui arrive ou qui s'en va
	for nom in mb:
		if plus and int(mb[nom]["sold"]) > 0 and (not ma.has(nom) or int(ma[nom]["sold"]) == 0) and int(mb[nom]["q"]) <= 2:
			l.append(_c("volume", montant, "Votre %s est arrivée en concession : %d voitures vendues pour son premier trimestre." % [nom, mb[nom]["sold"]],
					"%s en vente" % nom, "catalogue").merged({"n": int(mb[nom]["sold"])}))
			break
	for nom in ma:
		if not plus and int(ma[nom]["sold"]) > 0 and (not mb.has(nom) or int(mb[nom]["sold"]) == 0):
			l.append(_c("volume", montant, "La %s ne se vend plus : %d ventes de moins qu'au trimestre dernier." % [nom, int(ma[nom]["sold"])],
					"%s retirée" % nom, "catalogue").merged({"n": int(ma[nom]["sold"])}))
			break
	# 2. une concession ouverte ou fermée
	for k in b["quartiers"]:
		if plus and not (a["quartiers"] as Array).has(k):
			var nq := _ventes_quartier(b, k)
			if nq > 0:
				l.append(_c("volume", montant, "La concession ouverte %s a vendu %d voiture%s dès ce trimestre." % [_dans(k), nq, "s" if nq > 1 else ""],
						"concession ouverte", "reseau").merged({"n": nq}))
				deja += nq
				break
	for k in a["quartiers"]:
		if not plus and not (b["quartiers"] as Array).has(k):
			var nf := _ventes_quartier(a, k)
			var parti: Dictionary = b.get("agent", {}) if b.get("agent") is Dictionary else {}
			if parti.get("q", "") == k:              # 0.18a5 : la panne l'a fait partir, il faut le dire
				l.append(_c("volume", montant, "Après la panne, votre agent %s %s. Il avait vendu %d voiture%s au trimestre d'avant." % [_dans(k), "est passé chez %s" % parti["vers"] if parti.get("vers", "") != "" else "a fermé boutique", nf, "s" if nf > 1 else ""],
						"un agent vous quitte", "reseau").merged({"n": nf}))
			else:
				l.append(_c("volume", montant, "Votre concession %s est fermée. Elle avait vendu %d voiture%s au trimestre d'avant." % [_dans(k), nf, "s" if nf > 1 else ""],
						"concession fermée", "reseau").merged({"n": nf}))
			deja += nf
			break
	# le modèle dont les ventes bougent le plus, dans le sens du mouvement
	var vedette := ""
	var ecart := 0
	for nom in mb:
		if ma.has(nom):
			var d: int = int(mb[nom]["sold"]) - int(ma[nom]["sold"])
			if (d > 0) == plus and absi(d) > absi(ecart):
				ecart = d
				vedette = nom
	# 3. l'usine pleine et le stock vide
	var manques_a := 0
	var manques_b := 0
	var stock_b := 0
	for nom in ma:
		manques_a += int(ma[nom]["missed"])
	for nom in mb:
		manques_b += int(mb[nom]["missed"])
		stock_b += int(mb[nom]["stock"])
	if not plus and manques_b > manques_a and manques_b >= maxi(10, n / 2) and stock_b == 0:
		l.append(_c("volume", montant, "L'usine a atteint sa capacité et le stock est vide : %d clients sont repartis sans voiture." % manques_b,
				"usine pleine, %d clients manqués" % manques_b, "production").merged({"n": manques_b - manques_a}))
	if plus and manques_a > manques_b and manques_a >= maxi(10, n / 2):
		l.append(_c("volume", montant, "L'usine suit mieux la demande : %d clients manqués au lieu de %d." % [manques_b, manques_a],
				"l'usine suit la demande", "production").merged({"n": manques_a - manques_b}))
	if vedette != "" and absi(ecart) > deja:
		var va: Dictionary = ma[vedette]
		var vb: Dictionary = mb[vedette]
		var ne := absi(ecart) - deja
		var se := "s" if ne > 1 else ""
		# 4. votre prix
		var dp: float = (float(vb["prix"]) - float(va["prix"])) / maxf(1.0, float(va["prix"]))
		var np := _part_du_prix(b, vedette, dp, ne)          # 0.18a5 : ce que ce prix-là change, pas tout le mouvement
		if absf(dp) >= 0.01 and (dp < 0.0) == plus and np > 0:
			l.append(_c("volume", montant, "Vous avez %s le prix de la %s de %s %% : %s%d vente%s de %s." % [
					"baissé" if dp < 0.0 else "relevé", vedette, _pc(dp), "environ " if np != ne else "", np, "s" if np > 1 else "", "plus" if plus else "moins"],
					"prix de la %s %s" % [vedette, "baissé" if dp < 0.0 else "relevé"], "catalogue").merged({"n": np}))
			ne -= np
			se = "s" if ne > 1 else ""
		# 5. un concurrent : modèle arrivé ou prix baissé sur la même carrosserie
		if ne <= 0:
			pass
		elif not plus:
			for cle in b["rivaux"]:
				var rb: Dictionary = b["rivaux"][cle]
				if rb["corps"] != vb["corps"] or int(rb["sold"]) <= 0:
					continue
				if not (a["rivaux"] as Dictionary).has(cle) or int(a["rivaux"][cle]["sold"]) == 0:
					l.append(_c("volume", montant, "La %s %s est arrivée en face de votre %s : %d vente%s de moins pour elle ce trimestre." % [
							_sans_marque(rb["nom"], rb["qui"]), _de(rb["qui"]), vedette, ne, se], "%s lance la %s" % [rb["qui"], _sans_marque(rb["nom"], rb["qui"])], "concurrents"))
					break
			for cle in b["rivaux"]:
				var rb2: Dictionary = b["rivaux"][cle]
				if rb2["corps"] == vb["corps"] and (a["rivaux"] as Dictionary).has(cle):
					var dr: float = (float(rb2["prix"]) - float(a["rivaux"][cle]["prix"])) / maxf(1.0, float(a["rivaux"][cle]["prix"]))
					if dr <= -0.04:
						l.append(_c("volume", montant, "%s a baissé de %s %% le prix de sa %s, en face de votre %s : %d vente%s de moins pour elle." % [
								rb2["qui"], _pc(dr), _sans_marque(rb2["nom"], rb2["qui"]), vedette, ne, se], "%s baisse ses prix" % rb2["qui"], "concurrents").merged({"n": ne}))
						break
		else:
			for cle in a["rivaux"]:
				var ra: Dictionary = a["rivaux"][cle]
				if ra["corps"] == vb["corps"] and int(ra["sold"]) > 0 and not (b["rivaux"] as Dictionary).has(cle):
					l.append(_c("volume", montant, "La %s %s a quitté le marché : votre %s récupère des clients (%d vente%s de plus)." % [
							_sans_marque(ra["nom"], ra["qui"]), _de(ra["qui"]), vedette, ne, se], "la %s n'est plus vendue" % _sans_marque(ra["nom"], ra["qui"]), "concurrents"))
					break
	for x in passageres:
		if x[0] < 0.33 * n:
			l.append(x[1])
	# 6. la conjoncture, puis l'aléa du trimestre
	var dc: float = float(b["conjoncture"]) / maxf(0.01, float(a["conjoncture"])) - 1.0
	if absf(dc) >= 0.02 and (dc > 0.0) == plus:
		l.append(_c("volume", montant, "La conjoncture %s : %s %% d'acheteurs de %s dans toute la ville%s." % [
				"s'améliore" if plus else "se dégrade", _pc(dc), "plus" if plus else "moins", " (%s)" % effet if l.is_empty() else ""], "conjoncture", ""))
	var da: float = float(b["alea"]) / maxf(0.01, float(a["alea"])) - 1.0
	if absf(da) >= 0.03 and (da > 0.0) == plus:
		l.append(_c("volume", montant, "Trimestre %s chez les acheteurs de vos quartiers (%s %% de %s que le précédent) : c'est l'aléa du marché, il ne dure pas.%s" % [
				"animé" if plus else "calme", _pc(da), "plus" if plus else "moins", " %s." % _maj(effet) if l.is_empty() else ""], "aléa du marché", ""))
	if not l.is_empty():
		return l
	# 7. l'âge du modèle
	if vedette != "":
		var vb2: Dictionary = mb[vedette]
		var ne2 := absi(ecart)
		if not plus and int(vb2["style"]) >= 16:
			return [_c("volume", montant, "La %s n'a pas changé de ligne depuis %d ans : sa demande recule (%d vente%s de moins)." % [
					vedette, int(vb2["style"]) / 4, ne2, "s" if ne2 > 1 else ""], "la %s vieillit" % vedette, "catalogue")]
		if plus and int(vb2["q"]) <= 8:
			return [_c("volume", montant, "La %s, en vente depuis %d trimestre%s, se fait connaître : %d vente%s de plus." % [
					vedette, vb2["q"], "s" if int(vb2["q"]) > 1 else "", ne2, "s" if ne2 > 1 else ""], "la %s monte" % vedette, "catalogue")]
		return [_c("volume", montant, "La %s se vend %s (%d voiture%s de %s) sans cause isolée : acheteurs, réputation et concurrence bougent un peu chaque trimestre." % [
				vedette, "mieux" if plus else "moins bien", ne2, "s" if ne2 > 1 else "", "plus" if plus else "moins"],
				"ventes de la %s" % vedette, "catalogue")]
	return [_c("volume", montant, _maj(effet) + ".", "ventes", "catalogue")]


static func _maj(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Le nom d'un modèle concurrent sans la marque devant (« Adler Coupé 1 » → « Coupé 1 ») : la phrase la dit déjà.
static func _sans_marque(nom: String, marque: String) -> String:
	return nom.substr(marque.length() + 1) if nom.begins_with(marque + " ") else nom


static func _de(nom: String) -> String:
	return ("d'" if nom.left(1).to_lower() in ["a", "e", "i", "o", "u", "y", "é", "è"] else "de ") + nom


## Pourquoi chaque voiture rapporte plus ou moins.
static func _marge(montant: float, a: Dictionary, b: Dictionary) -> Dictionary:
	var plus := montant > 0.0
	var m := Fmt.money(absf(montant))
	var ma: Dictionary = a["modeles"]
	var mb: Dictionary = b["modeles"]
	var vedette := ""
	var poids := 0.0
	for nom in mb:
		if ma.has(nom):
			var dp: float = float(mb[nom]["prix"]) - float(ma[nom]["prix"])
			var effet: float = dp * float(mb[nom]["sold"])
			if absf(dp) >= 0.005 * float(ma[nom]["prix"]) and (effet > 0.0) == plus and absf(effet) > absf(poids):
				poids = effet
				vedette = nom
	if vedette != "":
		var dpc: float = (float(mb[vedette]["prix"]) - float(ma[vedette]["prix"])) / maxf(1.0, float(ma[vedette]["prix"]))
		return _c("marge", montant, "Le prix de la %s, %s de %s %%, %s environ %s de marge sur les voitures vendues." % [
				vedette, "relevé" if dpc > 0.0 else "baissé", _pc(dpc), "ajoute" if plus else "retire", Fmt.money(absf(poids) * (1.0 - D.SALES_RATE))],
				"prix de la %s %s" % [vedette, "relevé" if dpc > 0.0 else "baissé"], "catalogue")
	var ua := maxi(1, int(a["units"]))
	var ub := maxi(1, int(b["units"]))
	var ca: float = _f(a["last"], "cogs") / ua
	var cb: float = _f(b["last"], "cogs") / ub
	var pa: float = _f(a["last"], "revenue") / ua
	var pb: float = _f(b["last"], "revenue") / ub
	if absf(cb - ca) >= absf(pb - pa):
		if cb < ca:
			return _c("marge", montant, "Chaque voiture coûte moins à fabriquer (%s au lieu de %s en moyenne) : l'usine prend le tour de main. %s de marge en plus." % [
					Fmt.money(cb), Fmt.money(ca), m], "voitures moins chères à fabriquer", "production")
		return _c("marge", montant, "Chaque voiture coûte plus à fabriquer (%s au lieu de %s en moyenne) : acier, salaires ou voitures plus chères dans les ventes. %s de marge en moins." % [
				Fmt.money(cb), Fmt.money(ca), m], "prix de revient en hausse", "finances")
	return _c("marge", montant, "Vos ventes se déplacent vers des voitures %s chères (prix moyen %s au lieu de %s) : %s de marge en %s." % [
			"plus" if pb > pa else "moins", Fmt.money(pb), Fmt.money(pa), m, "plus" if plus else "moins"], "répartition des ventes", "catalogue")


# ----------------------------------------------------------------------------- les records
## Ce trimestre bat-il un record de la maison ? Met à jour `records` (clé -> [valeur, t]) et rend les records à
## annoncer : [{"cle", "titre", "texte"}]. Un record de ventes ou de résultat ne s'annonce qu'une fois par an au plus,
## et jamais pendant la première année (tout y est record).
static func records(jeu, e: Dictionary, records_m: Dictionary) -> Array:
	var w = jeu.world
	var j = jeu.joueur
	var neufs := []
	var t := int(e["t"])
	for x in [["ventes", int(e["units"]), "Record de ventes", "%d voitures vendues en un trimestre : la maison n'avait jamais fait mieux (%d jusqu'ici)."],
			["resultat", int(_f(e["last"], "profit")), "Record de résultat", "%s de bénéfice en un trimestre : le meilleur de la maison (%s jusqu'ici)."]]:
		var ancien: Array = records_m.get(x[0], [0, -99, -99])
		if x[1] > int(ancien[0]) and x[1] > 0:
			var annonce: bool = t > 4 and int(ancien[0]) > 0 and t - int(ancien[2]) >= 4
			if annonce:
				neufs.append({"cle": x[0], "titre": x[2], "texte": x[3] % ([x[1], int(ancien[0])] if x[0] == "ventes"
						else [Fmt.money(float(x[1])), Fmt.money(float(ancien[0]))])})
			records_m[x[0]] = [x[1], t, t if annonce else int(ancien[2])]
	# première place des ventes de la ville, puis voiture la plus vendue de la ville
	if not records_m.has("premier") and int(e["units"]) > 0:
		var devant := true
		var n_rivaux := 0
		for c in w.companies:
			if c != j and not c.bankrupt:
				n_rivaux += 1
				if jeu.ventes_totales(c) >= int(e["units"]):
					devant = false
		if devant and n_rivaux > 0:
			records_m["premier"] = [int(e["units"]), t, t]
			neufs.append({"cle": "premier", "titre": "Premier vendeur de la ville",
					"texte": "Pour la première fois, vous vendez plus de voitures en un trimestre que chacun de vos concurrents."})
	if not records_m.has("vedette"):
		var meilleure := ""
		var top := 0
		for nom in e["modeles"]:
			if int(e["modeles"][nom]["sold"]) > top:
				top = int(e["modeles"][nom]["sold"])
				meilleure = nom
		var battue := false
		for cle in e["rivaux"]:
			if int(e["rivaux"][cle]["sold"]) >= top:
				battue = true
		if meilleure != "" and not battue and not (e["rivaux"] as Dictionary).is_empty():
			records_m["vedette"] = [top, t, t]
			neufs.append({"cle": "vedette", "titre": "La voiture la plus vendue de la ville",
					"texte": "Votre %s est, ce trimestre, la voiture la plus vendue de la ville : %d exemplaires." % [meilleure, top]})
	return neufs
