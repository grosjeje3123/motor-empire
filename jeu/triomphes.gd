# 0.18a5 : les réussites à la une (audit 0.18a4 : « donner autant de personnalité aux succès commerciaux, aux modèles
# emblématiques et aux victoires contre les rivaux qu'aux crises »). Une page de L'Écho, avec la voiture ou le patron battu, ce
# qu'ils en disent, et les chiffres de l'affaire : un concurrent dépassé ou tombé, la première place, un succès dès la sortie, une
# voiture qui fait carrière, ses adieux, la fin des pertes, les clients revenus après une panne.
# Rien ne change aux comptes. Une page au plus tous les trois trimestres (la première place et la chute d'un rival passent
# toujours) ; dix à dix-sept par partie complète (mesuré par outils/joueur_applique.gd) ; chaque réussite ne se raconte qu'une fois : Jeu.records garde « triomphe:<clé> ».
extends RefCounted

const D = preload("res://moteur/D.gd")
const Cr = preload("res://moteur/crises.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Rivaux = preload("res://jeu/rivaux.gd")

const ECART := 3                     # trimestres entre deux pages
const INSTALLE := 12                 # avant la quatrième année, les rangs bougent pour un rien
const CARRIERE := [2500, 5000, 10000, 20000, 40000]
## Les photos de reportage, quand elles existent (assets/presse/triomphe_<sujet>.jpg), et leur légende. Sans elles, la page montre la
## voiture, ou le patron tombé.
const LEGENDES := {"chute": "Devant les grilles, lundi matin.", "tete": "À la concession du centre, vendredi soir.", "retour": "Devant la concession, samedi matin.", "rouge": "À la comptabilité, le soir de la clôture."}
const EN_LETTRES := {2500: "Deux mille cinq cents", 5000: "Cinq mille", 10000: "Dix mille", 20000: "Vingt mille", 40000: "Quarante mille"}

## Ce que dit un patron qui perd sa maison, et celui dont la meilleure voiture vient d'être battue.
const CHUTE := {
	"Montclair": "J'ai rendu les clés de la maison de mon père. Prenez soin de la vôtre : cela va plus vite qu'on ne croit.",
	"Adler": "Mes voitures étaient les mieux faites de la ville. Je le croyais suffisant.",
	"Bellandi": "J'ai tout perdu sauf ma voiture. Je la garde, et je pars vers le sud.",
	"Kessler": "Le plan était bon. Les clients ne l'avaient pas lu.",
}
const BATTU := {
	"Montclair": "La {voiture} se vend, je l'ai vue sous mes fenêtres. Mes agents me disent que c'est la mode.",
	"Adler": "J'ai acheté une {voiture}. Je l'ai démontée, je l'ai remontée. Je comprends mieux, et cela m'agace.",
	"Bellandi": "Ma secrétaire a commandé une {voiture}. Je lui parle encore, mais moins.",
	"Kessler": "La {voiture} dépasse nos prévisions. Nous avons refait les prévisions.",
}


## La réussite du trimestre, {} s'il n'y en a pas. avant, apres : deux clôtures de jeu/explication.gd ; rangs par valeur.
## {"cle", "titre", "chapeau", "article", "modele": nom ou "", "rival": nom ou "", "mot_rival", "qui", "mot", "chiffres": [[nom, valeur]], "legende"}
static func chercher(jeu, avant: Dictionary, apres: Dictionary, rangs_avant: Dictionary, rangs_apres: Dictionary) -> Dictionary:
	var w = jeu.world
	var moi = jeu.joueur
	if not w.chaine or avant.is_empty() or apres.is_empty() or moi.bankrupt or w.t < 6:
		return {}
	var trop_tot: bool = w.t - int((jeu.records.get("triomphe", [0, -99]) as Array)[1]) < ECART
	for f in [_chute, _tete, _depasse, _adieu, _succes, _carriere, _retour, _sortie_du_rouge]:
		if trop_tot and f not in [_chute, _tete]:
			break
		var x: Dictionary = f.call(jeu, avant, apres, rangs_avant, rangs_apres)
		if not x.is_empty():
			jeu.records["triomphe"] = [0, w.t, w.t]
			jeu.records["triomphe:" + String(x["cle"])] = [int(x.get("seuil", 1)), w.t, w.t]
			return x
	return {}


## Le nom d'une voiture sans ses phases : restylée, la Junior reste la Junior.
static func _nom(m) -> String:
	return m.base_name if m.base_name != "" else m.name


static func _deja(jeu, cle: String) -> bool:
	return jeu.records.has("triomphe:" + cle)


static func _il_y_a(jeu) -> String:
	var n: int = jeu.world.year() - D.START_YEAR
	return "il y a %d ans" % n if n > 1 else "il y a un an à peine"


static func _an(_c, hist: Array) -> int:
	return int(D.psum_last(hist, 4))


static func _meilleure(moi):
	var best = null
	for m in moi.active_models():
		if best == null or int(m.last.get("sold", 0)) > int(best.last.get("sold", 0)):
			best = m
	return best


## Ce qu'il roule encore d'une voiture dans la ville.
static func en_circulation(jeu, m) -> int:
	var k := "%d|%d" % [jeu.world.companies.find(jeu.joueur), jeu.joueur.models.find(m)]
	var n := 0.0
	for q in jeu.parc:
		n += float(jeu.parc[q].get(k, 0.0))
	return int(round(n))


# ----------------------------------------------------------------------------- face aux autres
static func _chute(jeu, avant: Dictionary, _apres: Dictionary, _ra: Dictionary, _rb: Dictionary) -> Dictionary:
	var moi = jeu.joueur
	for c in jeu.world.companies:
		if c == moi or not c.bankrupt or not Rivaux.PATRONS.has(c.name) or _deja(jeu, "chute:" + c.name):
			continue
		if not (avant["rivaux"] as Dictionary).keys().any(func(k): return String(k).begins_with(c.name + "|")):
			continue                          # tombé avant qu'on regarde
		return {"cle": "chute:" + c.name, "titre": "%s ferme ses portes" % c.name, "chapeau": "Les grilles sont restées closes lundi matin. La marque ne se relèvera pas.",
			"article": "%s a reçu la presse debout, dans un bureau déjà vidé. Les terrains seront vendus, les ouvriers cherchent une place, et les clients une autre marque. En ville, on se souvient qu'%s, personne n'aurait parié sur %s contre %s." % [Rivaux.nom(c), _il_y_a(jeu), moi.name, c.name],
			"modele": "", "rival": c.name, "mot_rival": CHUTE.get(c.name, ""), "qui": "directrice",
			"mot": "Ne riez pas trop fort : cela aurait pu être nous. Ses clients, en revanche, sont à prendre ce trimestre, et ses terrains aussi.",
			"chiffres": [["Voitures %s encore en ville" % Fmt.de(c.name), "%d" % _parc_de(jeu, c)], ["Constructeurs encore debout", "%d" % jeu.world.active().size()]],
			"legende": "%s, à sa dernière conférence de presse." % Rivaux.nom(c), "ecran": "reseau", "bouton": "Voir les terrains"}
	return {}


static func _parc_de(jeu, c) -> int:
	var n := 0.0
	var tete := "%d|" % jeu.world.companies.find(c)
	for q in jeu.parc:
		for k in jeu.parc[q]:
			if String(k).begins_with(tete):
				n += float(jeu.parc[q][k])
	return int(round(n))


static func _tete(jeu, _avant: Dictionary, _apres: Dictionary, _ra: Dictionary, rb: Dictionary) -> Dictionary:
	var moi = jeu.joueur
	if jeu.world.t < INSTALLE or int(rb.get(moi.name, 9)) != 1 or _deja(jeu, "tete") or rb.size() < 2:
		return {}
	var second = null
	for c in jeu.world.active():
		if c != moi and (second == null or c.value() > second.value()):
			second = c
	var x := _face_a(jeu, second)
	x["cle"] = "tete"
	jeu.records["triomphe:passe:" + second.name] = [1, jeu.world.t, jeu.world.t]
	x["titre"] = "%s, première maison de la ville" % moi.name
	x["chapeau"] = "Plus un constructeur devant elle. Et dire qu'%s, elle vendait sa première voiture." % _il_y_a(jeu)
	x["article"] = "La nouvelle est tombée avec les comptes du trimestre : %s vaut désormais plus que %s. Dans les concessions, on a ouvert une bouteille entre deux clients. À l'usine, l'équipe du soir a appris la chose par celle du matin. Reste le plus difficile : garder la place." % [moi.name, second.name]
	x["qui"] = "directrice"
	x["mot"] = "Savourez ce soir. Demain, tout le monde nous vise."
	return x


static func _depasse(jeu, _avant: Dictionary, _apres: Dictionary, ra: Dictionary, rb: Dictionary) -> Dictionary:
	var moi = jeu.joueur
	if jeu.world.t < INSTALLE:
		return {}
	for c in jeu.world.active():
		if c == moi or not Rivaux.PATRONS.has(c.name) or not ra.has(c.name) or not rb.has(c.name) or _deja(jeu, "passe:" + c.name):
			continue
		if int(ra[moi.name]) > int(ra[c.name]) and int(rb[moi.name]) < int(rb[c.name]):
			var x := _face_a(jeu, c)
			x["cle"] = "passe:" + c.name
			x["titre"] = "%s passe devant %s" % [moi.name, c.name]
			x["chapeau"] = "Un rang de gagné, et un constructeur qui ne s'y attendait pas."
			x["article"] = {
				"Montclair": "On n'avait pas l'habitude de voir quelqu'un doubler %s. La maison a des murs épais, des agents partout et une clientèle qui se transmet de père en fils. Les fils, apparemment, regardent ailleurs." % c.name,
				"Adler": "Les ingénieurs d'Adler passent pour les meilleurs de la ville. Les comptes disent qu'il ne suffit pas d'avoir raison : il faut aussi vendre, et %s vend." % moi.name,
				"Bellandi": "Chez Bellandi, on aime les entrées fracassantes. Celle-ci est pour un autre : sans bruit, %s a pris la place." % moi.name,
				"Kessler": "Kessler avance d'après un plan, et le plan prévoyait tout, sauf %s. Le directeur a demandé une réunion, puis une autre." % moi.name,
			}[c.name]
			x["qui"] = "directrice"
			x["mot"] = "Une place, cela se gagne en un trimestre et se perd en deux. Regardons ce qu'il va faire."
			return x
	return {}


static func _face_a(jeu, c) -> Dictionary:
	var moi = jeu.joueur
	var m = _meilleure(moi)
	var mots: Dictionary = Rivaux.PHRASES["passe"]
	return {"modele": m.name if m != null else "", "rival": c.name if Rivaux.PATRONS.has(c.name) else "", "mot_rival": String(mots[c.name][0]).format({"moi": moi.name}) if mots.has(c.name) else "",
		"chiffres": [["Valeur %s" % Fmt.de(moi.name), Fmt.money(roundf(moi.value() / 10000.0) * 10000.0)], ["Valeur %s" % Fmt.de(c.name), Fmt.money(roundf(c.value() / 10000.0) * 10000.0)],
			["Ventes de l'année", "%d contre %d" % [_an(moi, moi.units_hist), _an(c, c.units_hist)]]],
		"legende": "La %s, la voiture la plus vendue de la maison." % m.name if m != null else "", "ecran": "concurrents", "bouton": "Voir les concurrents"}


# ----------------------------------------------------------------------------- les voitures
## Une voiture neuve (un an au plus) que personne ne bat en ville, ou dans sa catégorie (une fois par catégorie).
static func _succes(jeu, _avant: Dictionary, apres: Dictionary, _ra: Dictionary, _rb: Dictionary) -> Dictionary:
	var moi = jeu.joueur
	for m in moi.active_models():
		if m.q_on_sale > 4 or jeu.world.t - m.launch_t > 8 or not (apres["modeles"] as Dictionary).has(m.name):
			continue
		var n := int(apres["modeles"][m.name]["sold"])
		for partout in [true, false]:
			var cle: String = "succes:" + (_nom(m) if partout else String(m.spec.body))
			if _deja(jeu, cle) or _deja(jeu, "succes:" + _nom(m)):
				continue
			var dauphin := {}
			for k in apres["rivaux"]:
				if (partout or apres["rivaux"][k]["corps"] == m.spec.body) and (dauphin.is_empty() or int(apres["rivaux"][k]["sold"]) > int(dauphin["sold"])):
					dauphin = apres["rivaux"][k]
			if dauphin.is_empty() or int(dauphin["sold"]) < 5 or n < 25 or n <= int(dauphin["sold"]) * (1.0 if partout else 1.2):
				continue
			if partout and (apres["modeles"] as Dictionary).keys().any(func(k): return int(apres["modeles"][k]["sold"]) > n):
				continue
			var d := "%s %s" % [Rivaux._sans(dauphin["nom"], dauphin["qui"]), Fmt.de(dauphin["qui"])]
			var depuis: String = {1: "Un trimestre", 2: "Six mois", 3: "Neuf mois"}.get(m.q_on_sale, "Un an")
			return {"cle": cle, "titre": "On se dispute la %s" % _nom(m), "chapeau": ("%s depuis sa sortie, et la voilà en tête des ventes de la ville." if partout else "%s depuis sa sortie, et plus personne ne la bat dans sa catégorie.") % depuis,
				"article": "Les vendeurs ne finissent plus leurs phrases : on signe avant. %d exemplaires livrés ce trimestre, devant la %s (%d). Les voisins se penchent aux fenêtres, les enfants la reconnaissent au bruit, et l'on commence à dire « une %s » comme on dit « une voiture »." % [n, d, int(dauphin["sold"]), _nom(m)],
				"modele": m.name, "rival": dauphin["qui"] if BATTU.has(dauphin["qui"]) else "", "mot_rival": String(BATTU.get(dauphin["qui"], "")).format({"voiture": _nom(m)}), "qui": "concessionnaire",
				"mot": "J'ai vendu celle de la vitrine. Et puis celle du patron. Il m'en faut d'autres.",
				"chiffres": [["Vendues ce trimestre", "%d" % n], ["Sa première poursuivante", "%s, %d" % [d, int(dauphin["sold"])]], ["Prix", Fmt.money(m.price)]],
				"legende": "La %s, photographiée devant la concession." % _nom(m), "ecran": "production", "bouton": "Voir la production"}
	return {}


static func _carriere(jeu, _avant: Dictionary, _apres: Dictionary, _ra: Dictionary, _rb: Dictionary) -> Dictionary:
	for m in jeu.joueur.active_models():
		var vu := 0                          # le plus haut palier déjà raconté, toutes voitures confondues : chaque page bat la précédente
		for k in jeu.records:
			if String(k).begins_with("triomphe:carriere:"):
				vu = maxi(vu, int((jeu.records[k] as Array)[0]))
		var seuil := 0
		for s in CARRIERE:
			if m.sold_total >= s and s > vu:
				seuil = s
		if seuil == 0:
			continue
		var ans: int = maxi(1, (jeu.world.t - m.launch_t) / 4)
		return {"cle": "carriere:" + _nom(m), "seuil": seuil, "titre": "%s %s" % [EN_LETTRES[seuil], _nom(m)], "chapeau": "%d ans de carrière, et elle fait maintenant partie de la rue." % ans if ans > 1 else "Un an de carrière, et elle fait déjà partie de la rue.",
			"article": "Le médecin en a une, le boulanger aussi, et celle de l'instituteur attend toujours devant l'école. On la prête au cousin, on la revend au voisin. À l'usine, les plus anciens disent qu'ils pourraient la monter les yeux fermés ; le directeur préfère qu'ils les gardent ouverts.",
			"modele": m.name, "rival": "", "mot_rival": "", "qui": "directeur_usine",
			"mot": "Les gars ont écrit le numéro à la craie sur le capot. Le client a demandé qu'on le laisse.",
			"chiffres": [["Vendues depuis %d" % (D.START_YEAR + m.launch_t / 4), Fmt.entier(m.sold_total)], ["Encore en circulation en ville", "environ %s" % Fmt.entier(en_circulation(jeu, m))], _gagne(m)],
			"legende": "La %s numéro %s, à la sortie des ateliers." % [_nom(m), Fmt.entier(seuil)], "ecran": "catalogue", "bouton": "Voir la gamme"}
	return {}


## Une voiture qui a compté s'en va : la plus vendue de l'histoire de la maison (cinq ans de carrière, quatre mille exemplaires), ou
## la toute première.
static func _adieu(jeu, avant: Dictionary, _apres: Dictionary, _ra: Dictionary, _rb: Dictionary) -> Dictionary:
	for m in jeu.joueur.models:
		var premiere: bool = m == jeu.joueur.models[0]
		if not premiere and jeu.joueur.models.any(func(x): return x != m and x.sold_total >= m.sold_total):
			continue                             # seule la voiture la plus vendue de l'histoire de la maison a droit à ses adieux
		if not m.retired or m.sold_total < (1000 if premiere else 4000) or jeu.world.t - m.launch_t < (12 if premiere else 20) or _deja(jeu, "adieu:" + _nom(m)) or not (avant["modeles"] as Dictionary).has(m.name):
			continue
		var suite = null
		for x in jeu.joueur.active_models():
			if x.replaces == m or (x.spec.body == m.spec.body and jeu.world.t - x.launch_t <= 1):
				suite = x
		return {"cle": "adieu:" + _nom(m), "titre": "La dernière %s" % _nom(m), "chapeau": ("C'était la première voiture de la maison. Sortie en %d, elle quitte la chaîne." if premiere else "Sortie en %d, elle quitte la chaîne. Elle ne quittera pas la rue de sitôt.") % (D.START_YEAR + m.launch_t / 4),
			"article": "La chaîne s'est arrêtée une minute, ce qui n'arrive jamais. On a laissé passer la dernière %s, puis on a remis en route%s. Dehors, la première de la série roule encore : son propriétaire est venu la garer devant la grille." % [_nom(m), " : la %s attendait derrière" % suite.name if suite != null else ""],
			"modele": m.name, "rival": "", "mot_rival": "", "qui": "styliste",
			"mot": "J'en connais chaque courbe. Je vais faire semblant d'être triste pour qu'on ne voie pas que je le suis.",
			"chiffres": [["Sa carrière", "%d à %d" % [D.START_YEAR + m.launch_t / 4, jeu.world.year()]], ["Vendues", Fmt.entier(m.sold_total)], ["Encore en circulation en ville", "environ %s" % Fmt.entier(en_circulation(jeu, m))], _gagne(m)],
			"legende": "La dernière %s, signée par tout l'atelier." % _nom(m), "ecran": "catalogue", "bouton": "Voir la gamme"}
	return {}


static func _gagne(m) -> Array:
	var x: float = roundf((m.revenue_total - m.cost_total) / 1000.0) * 1000.0
	return ["Ce qu'elle a rapporté", Fmt.money(x)] if x >= 0.0 else ["Ce qu'elle aura coûté", Fmt.money(-x)]


# ----------------------------------------------------------------------------- les retours
## Après sa propre panne en série : les ventes ont rejoint celles d'avant.
static func _retour(jeu, _avant: Dictionary, _apres: Dictionary, _ra: Dictionary, _rb: Dictionary) -> Dictionary:
	var moi = jeu.joueur
	var v: Dictionary = Cr.de_type(moi, "vice")
	if v.is_empty() or _deja(jeu, "retour") or jeu.world.t - int(v["t"]) < 4:
		return {}
	var h: Array = moi.units_hist
	var depuis: int = jeu.world.t - int(v["t"])          # trimestres joués depuis la panne, celui-ci compris
	if h.size() < depuis + 4:
		return {}
	var avant := D.psum_last(h.slice(0, h.size() - depuis), 4) / 4.0
	if avant < 10.0 or float(h[-1]) < avant:
		return {}
	var m = _meilleure(moi)
	return {"cle": "retour", "titre": "Les clients sont revenus", "chapeau": "%s après la panne de la %s, %s vend autant qu'avant." % ["Un an" if depuis < 8 else "%d ans" % (depuis / 4), v["modele"], moi.name],
		"article": "Il y a eu les dépanneuses, les lettres de lecteurs et les plaisanteries de comptoir. Et puis, une voiture après l'autre, les gens sont revenus. « Ils se sont trompés, ils l'ont réparée », dit un client qui vient d'en racheter une. On ne lui a pas demandé laquelle des deux choses avait le plus compté.",
		"modele": m.name if m != null else "", "rival": "", "mot_rival": "", "qui": "ingenieur",
		"mot": "J'ai gardé une des pièces cassées sur mon bureau. Elle y reste.",
		"chiffres": [["Ventes avant la panne", "%d par trimestre" % int(round(avant))], ["Ce trimestre", "%d" % int(h[-1])]],
		"legende": "Devant la concession, samedi matin.", "ecran": "recherche", "bouton": "Voir les essais"}


static func _sortie_du_rouge(jeu, _avant: Dictionary, _apres: Dictionary, _ra: Dictionary, _rb: Dictionary) -> Dictionary:
	var h: Array = jeu.joueur.profit_hist
	if h.size() < 5 or float(h[-1]) <= 0.0 or h.slice(-5, -1).any(func(x): return float(x) >= 0.0) or jeu.world.t - int((jeu.records.get("triomphe:rouge", [0, -99]) as Array)[1]) < 20:
		return {}
	var n := 0
	for k in range(h.size() - 2, -1, -1):
		if float(h[k]) >= 0.0:
			break
		n += 1
	var m = _meilleure(jeu.joueur)
	return {"cle": "rouge", "titre": "%s sort du rouge" % jeu.joueur.name, "chapeau": "Après %d trimestres de pertes, les comptes remontent." % n,
		"article": "On la disait perdue. Les banquiers changeaient de trottoir, les fournisseurs demandaient à être payés d'avance. Ce trimestre, la maison gagne de l'argent, et ceux qui l'avaient enterrée expliquent qu'ils y avaient toujours cru.",
		"modele": m.name if m != null else "", "rival": "", "mot_rival": "", "qui": "banquier",
		"mot": "J'avais préparé une lettre. Je l'ai rangée. Gardons cette allure, et je la jetterai.",
		"chiffres": [["Résultat du trimestre", Fmt.money(h[-1])], ["Le trimestre d'avant", Fmt.money(h[-2])], ["En caisse", Fmt.money(jeu.joueur.cash)]],
		"legende": "La %s, celle qui a tenu la maison." % m.name if m != null else "", "ecran": "finances", "bouton": "Voir les comptes"}
