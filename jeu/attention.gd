# 0.16a1 : « À votre attention » — ce que le trimestre demande au joueur, du plus grave au plus léger, chaque ligne menant
# d'un toucher à la décision elle-même. Une ligne disparaît quand la cause a disparu ; les lignes légères peuvent être
# marquées « vu ». Les simples échéances (modèle à l'étude, prêt, flotte) restent au calendrier du bureau.
#   [{n: 2 grave, 1 à voir, 0 occasion, cle, t (texte), b (bouton), f: [action, argument]}]
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")
const Us = preload("res://moteur/usine.gd")
const Ex = preload("res://moteur/export.gd")
const Bq = preload("res://moteur/banques.gd")
const En = preload("res://moteur/encheres.gd")
const Cf = preload("res://moteur/carrefours.gd")
const IA = preload("res://moteur/ia.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Cr = preload("res://moteur/crises.gd")
const Sl = preload("res://moteur/salon.gd")
const Dc = preload("res://moteur/declin.gd")

const CORPS := {"citadine": "Une citadine", "berline": "Une berline", "break": "Un break", "coupe": "Un coupé", "utilitaire": "Un utilitaire"}
const RAPPEL := 6                    # une ligne vue revient au bout de tant de trimestres si rien n'a changé
static var _terrain := {}            # le terrain convoité du trimestre (le calcul essaie chaque quartier)


static func liste(jeu, tout: bool = false) -> Array:
	var w: T.World = jeu.world
	var c: T.Company = jeu.joueur
	var out := []
	if w == null or c == null or not jeu.fondee() or jeu.finie():
		return out
	var l := func(n: int, cle: String, t: String, b: String, f: Array) -> void:
		out.append({"n": n, "cle": cle, "t": t, "b": b, "f": f})
	# ------------------------------------------------------------ ce qui ne peut pas attendre
	if c.over_limit >= 1 and not c.bankrupt:
		l.call(2, "crise", jeu.echeances()[0][0], "Réunion de crise…", ["crise"])
	var cf := Cf.du_moment(w, c)
	if not cf.is_empty():
		l.call(2, "carrefour", "[b]%s[/b] : une grande décision, avant la fin du trimestre." % cf["titre"], "Décider…", ["carrefour"])
	for o in jeu.offres():
		var dernier: bool = O.tours_restants(w, o) <= 1
		l.call(2 if dernier else 1, "offre:%d" % int(o["id"]), "[b]Offre[/b] — %s%s" % [O._maj(O.resume(o)), " [b]Dernier trimestre pour répondre.[/b]" if dernier else ""], "Étudier l'offre", ["offre", int(o["id"])])
	_ventes_perdues(w, c, l)
	if float(c.last.get("profit", 0.0)) < 0.0:
		var be := E.break_even(w, c)
		if be[1] > 0 and is_finite(be[2]):
			# 0.16a4 : c'est la prévision de ventes (be[3]) ; la phrase donnait la marge moyenne (be[1])
			if be[3] < be[2]:
				l.call(2, "pertes", "[b]Vous perdez de l'argent[/b] : il faudrait environ %d ventes par trimestre, vous en prévoyez %d." % [int(ceil(be[2])), int(round(be[3]))], "Comprendre la perte", ["ecran", "finances"])
				out[-1]["d"] = [["Ventes prévues", "%d" % int(round(be[3]))], ["Pour l'équilibre", "%d" % int(ceil(be[2]))], ["Il en manque", "%d" % (int(ceil(be[2])) - int(round(be[3])))]]
			else:
				l.call(1, "pertes", "[b]Perte au dernier trimestre[/b] : avec %d ventes prévues, celui-ci devrait être bénéficiaire." % int(round(be[3])), "Voir les comptes", ["ecran", "finances"])
	# ------------------------------------------------------------ ce qui mérite un regard
	if jeu.salon_ouvert():
		var sl: String = "votre stand vous attend." if jeu.a_un_stand() else "les concurrents exposent, vous n'avez pas de stand."
		if Sl.ouvert(w):                         # 0.18a4 : le concours
			sl = "choisissez la voiture que vous présentez au public." if jeu.a_un_stand() else "le public votera pour la plus belle voiture, et vous n'avez pas encore de stand."
		l.call(1, "salon:%d" % (w.t / 4), "[b]Salon de l'automobile[/b] : %s" % sl, "Choisir ma vedette" if Sl.ouvert(w) and jeu.a_un_stand() else "Visiter le Salon", ["salon"])
	var dv := E.dividende_prevu(w, c)            # 0.18a4 : prévenir avant l'assemblée, tant que l'argent peut encore servir
	if not dv.is_empty() and int(dv["dans"]) <= 3 and float(dv["verse"]) >= 100000.0:
		l.call(1, "assemblee:%d" % (int(dv["t"]) / 4), "En décembre, vos actionnaires se partageront environ [b]%s[/b] : la moitié de la caisse au-delà de votre réserve. Ce que vous investissez avant reste à la maison." % Fmt.money(roundf(float(dv["verse"]) / 10000.0) * 10000.0), "Voir la trésorerie", ["ecran", "finances"])
	var tc := _terrain_convoite(w, c)
	if not tc.is_empty():
		l.call(1, "terrain:" + tc["lot"], "%s convoite un terrain, quartier [b]%s[/b]. Il vous rapporterait %s par trimestre." % [tc["qui"], D.DISTRICT[tc["q"]].name, Fmt.money(tc["marge"])], "Participer aux enchères", ["enchere", tc["lot"]])
	# 0.18a4 : la voiture qui perdra le plus, et pourquoi, au lieu du seul âge de sa ligne
	var me := Dc.menacee(w, c) if w.chaine else {}
	if not me.is_empty():
		l.call(1, "age:%s:%d" % [me["m"].name, me["m"].generation], "La [b]%s[/b] perdra %d %% de ses clients en deux ans : %s." % [me["m"].name, int(round(100.0 * me["perte"])), Dc.phrase(me)], "Préparer la suite", ["avenir"])
	elif not w.chaine:
		for m in c.active_models():
			if m.q_style >= 20 and not m.pending and m.generation < D.MAX_GENERATIONS and not c.in_dev().any(func(x): return x.replaces == m):
				l.call(1, "age:%s:%d" % [m.name, m.generation], "La [b]%s[/b] vieillit : %d ans sans restylage." % [m.name, m.q_style / 4], "Étudier un restylage", ["ecran", "catalogue"])
				break
	if w.chaine:
		var trop := Us.debordement(w, c)
		if trop["n"] > 0:
			l.call(1, "parc", "[b]%d voitures[/b] dorment hors du parc : %s ce trimestre." % [trop["n"], Fmt.money(trop["cout"])], "Voir le parc", ["usine", "produire"])
	if not out.any(func(x): return x["cle"] == "parc"):
		for m in c.active_models():
			if m.stock > 2.5 * maxf(1.0, m.last.get("sold", 0)) and m.stock > 40:
				l.call(1, "stock:" + m.name, "Les [b]%s[/b] s'accumulent : %d en stock." % [m.name, m.stock], "Régler la production", ["usine", "produire"])
				break
	if c.research == null and w.t >= 2 and D.TECHS.any(func(x): return not c.techs.has(x.key) and w.an_tech(x.key) <= w.year() + 1 and E.tech_terms(w, c, x.key)[0]):
		l.call(1, "recherche", "Aucune recherche en cours : vos concurrents déposeront les brevets avant vous.", "Choisir un programme", ["ecran", "recherche"])
	if w.chaine and c.research != null and c.rd_budget <= 0.0 and c.recherche_hist.size() >= 2 and float(c.recherche_hist[-1]) + float(c.recherche_hist[-2]) < 1000.0 + Cr.cout_endurance(w, c) * 2.5 and c.cash > 200000.0:
		# 0.18a5 : suspendue un jour de crise, puis oubliée
		l.call(1, "recherche_arret", "Le programme [b]%s[/b] n'a plus de budget depuis deux trimestres. Sans recherche, vos voitures vieillissent et l'on ne remonte plus." % D.TECH[c.research].name, "Reprendre la recherche", ["ecran", "recherche"])
	if Cr.en_vue(w):                                  # 0.18a3 ; 0.18a5 : dès « moyen », avec le chiffre et le prix du remède
		var rq: Array = Cr.risque(w, c)
		if rq[0] in ["moyen", "élevé"]:
			var remede: String = " Des essais poussés, %s par trimestre, le diviseraient par %s." % [Fmt.money(Cr.cout_endurance(w, c, 2)), "trois" if c.endurance == 1 else "quatre"] if c.endurance < 2 else " La recherche ne suit pas vos ventes."
			l.call(1 if rq[0] == "élevé" else 0, "vice:" + rq[0], "[b]Risque d'une panne en série : %s[/b] (%d %% des risques de la ville sont chez vous).%s" % [rq[0], int(round(100.0 * float(rq[1]))), remede], "Essais poussés" if c.endurance < 2 and rq[0] == "élevé" else "Voir la recherche",
					["commande", {"cmd": "set_endurance", "niveau": 2}] if c.endurance < 2 and rq[0] == "élevé" else ["ecran", "recherche"])
	# ------------------------------------------------------------ les occasions
	var neufs: Array = jeu.nouveaux_programmes()
	if not neufs.is_empty() and c.research != null:
		l.call(0, "neufs:%d" % w.t, "Le bureau d'études peut maintenant travailler sur [b]%s[/b]." % ", ".join(neufs.map(func(x): return x.name)), "Voir la recherche", ["ecran", "recherche"])
	var pc := percee(w, c)
	if not pc.is_empty():
		l.call(0, "percee:" + String(pc["q"]), "Votre caisse dort. Une concession %s et %s, ensemble, rapporteraient environ [b]%s[/b] par trimestre." % [O.dans(pc["q"]),
				String(D.REGLES_010["suiveurs"]["noms"].get(pc["spec"].body, "une voiture")), Fmt.money(roundf(float(pc["gain"]) / 1000.0) * 1000.0)], "Étudier cette percée", ["percee"])
	var cp := Dc.carrosserie_de_plus(w, c) if pc.is_empty() else {}      # 0.18a4 : la voiture qui manque, chiffrée
	if not cp.is_empty():
		l.call(0, "carrosserie:" + cp["spec"].body, "Votre caisse dort. %s, la carrosserie qui vous manque, rapporterait environ [b]%s[/b] par trimestre, et se rembourserait en %d trimestres." % [CORPS.get(cp["spec"].body, "Une voiture"),
				Fmt.money(roundf(float(cp["gain"]) / 1000.0) * 1000.0), int(cp["retour"])], "Ouvrir ce projet", ["projet"])
	if pc.is_empty() and cp.is_empty() and c.active_models().size() == 1 and c.in_dev().is_empty() and w.t >= 4:
		l.call(0, "une_seule", "Une seule voiture au catalogue : une deuxième carrosserie toucherait d'autres clients.", "Dessiner une voiture", ["ecran", "conception"])
	if w.chaine:
		for x in Ex.pays():
			if Ex.ouvert(w, x) and not c.export.has(x["cle"]) and w.t - int(x["des_t"]) < 8 and not c.active_models().is_empty():
				var pv := Ex.livrables(w, c, x, 1.0)
				if pv["marge"] > 0.0 and c.cash >= Ex.prix_agence(w, x):
					l.call(0, "pays:" + x["cle"], "[b]%s%s[/b] s'ouvre aux constructeurs français : %d voitures par trimestre, une fois la marque connue." % ["L'" if String(x["nom"])[0] in "AEIOU" else "La ", x["nom"], int(round(pv["n"]))], "Étudier ce marché", ["ecran", "etranger"])
		if c.cash < 900000.0 and c.debt <= 0.0:
			for b in Bq.liste():
				if float(b["taux"]) < 0.02 and Bq.refus(c, b) == "":
					l.call(0, "banque:" + b["cle"], "[b]%s[/b] accepterait votre dossier : jusqu'à %s." % [b["nom"], Fmt.money(Bq.plafond(c, b))], "Voir le financement", ["ecran", "banque"])
					break
		for x in w.active():
			if x != c and x.ai_mem.get("forme", "") == "endormi" and w.t < int(x.ai_mem.get("forme_fin", 0)):
				l.call(0, "endormi:%s:%d" % [x.name, int(x.ai_mem["forme_fin"])], "[b]%s[/b] se repose sur ses lauriers : ses voitures vieillissent, ses prix ne bougent plus." % x.name, "Comparer", ["ecran", "concurrents"])
				break
	for x in out:
		x["c"] = _court(jeu, x)
	if not tout:
		out = out.filter(func(x): return x["n"] == 2 or w.t - int(jeu.vus.get(x["cle"], -99)) >= RAPPEL)
	var rang := {}
	for i in out.size():
		rang[out[i]["cle"]] = i
	out.sort_custom(func(a, b): return a["n"] > b["n"] or (a["n"] == b["n"] and rang[a["cle"]] < rang[b["cle"]]))
	return out


## 0.16a5 : la percée que l'argent qui dort permettrait (IA.percee, la même que pour les concurrents), cherchée une fois
## par trimestre et par état de la maison.
static var _percee := {}


static func percee(w: T.World, c: T.Company) -> Dictionary:
	var cle := [w.get_instance_id(), w.t, c.dealers.size(), c.active_models().size(), c.in_dev().size()]
	if _percee.get("cle", []) != cle:
		_percee = {"cle": cle, "x": IA.percee(w, c)}
	var x: Dictionary = _percee["x"]
	return x if not x.is_empty() and E.lot_owner(w, x["lot"]) == null and c.cash >= float(x["terrain"]) + float(x["dev"]) else {}


## 0.16a4 : la même chose en trois mots, pour les lignes repliées de la colonne.
static func _court(jeu, x: Dictionary) -> String:
	var w: T.World = jeu.world
	var p: PackedStringArray = String(x["cle"]).split(":")
	match p[0]:
		"crise": return "Découvert à la banque"
		"carrefour": return Cf.du_moment(w, jeu.joueur).get("titre", "Une grande décision")
		"offre":
			var o := O.trouver(w, jeu.joueur, int(p[1]))
			var n: int = O.tours_restants(w, o)
			var quoi: String = {"flotte": "Commande de flotte", "rachat": "Rachat d'un concurrent", "pret": "Prêt de la banque", "outillage": "Moderniser l'outillage",
					"transfert": "Savoir-faire à vendre", "salon": "Un stand au Salon", "rallye": "Un rallye", "essai": "Match de presse", "terrain": "Terrain cédé par la ville",
					"revendication": "Le personnel réclame"}.get(o.get("type", ""), "Une offre")
			return "%s · %s" % [quoi, "à saisir" if n <= 1 else "%d trim." % n]
		"manque": return "Clients sans voiture"
		"pertes": return "Déficit à corriger" if x["n"] == 2 else "Perte passagère"
		"salon": return "Salon de l'automobile"
		"terrain": return "Enchères · %s" % D.DISTRICT[_terrain["x"]["q"]].name
		"age": return "La %s vieillit" % p[1]
		"assemblee": return "Les actionnaires en décembre"
		"parc": return "Voitures hors du parc"
		"stock": return "Trop de stock"
		"recherche": return "Recherche à l'arrêt"
		"recherche_arret": return "Recherche sans budget"
		"vice": return "Pannes à craindre"
		"neufs": return "Un nouveau programme"
		"carrosserie": return "Une voiture à ajouter"
		"une_seule": return "Une deuxième voiture ?"
		"percee": return "Une percée · %s" % D.DISTRICT[p[1]].name
		"pays": return "Un marché s'ouvre"
		"banque": return "Un financement possible"
		"endormi": return "%s s'endort" % p[1]
	return x["b"]


## Des clients repartis sans voiture, en ville ou à l'étranger : la cause, et le geste qui la règle.
static func _ventes_perdues(w: T.World, c: T.Company, l: Callable) -> void:
	var ville := 0
	var vendues := 0
	var fautive: T.Model = null          # la voiture fixée à la main qui manque le plus
	for m in c.active_models():
		ville += int(m.last.get("missed", 0))
		vendues += int(m.last.get("sold", 0))
		if not m.auto_prod and int(m.last.get("missed", 0)) > (0 if fautive == null else int(fautive.last.get("missed", 0))):
			fautive = m
	var dehors := 0
	var voulu := 0
	var ou := ""
	var pire := 0
	for cle in c.last.get("export_pays", {}):
		var b: Dictionary = c.last["export_pays"][cle]
		dehors += int(b["manque"])
		voulu += int(b["manque"]) + int(b["n"])
		if int(b["manque"]) > pire and c.export.has(cle):
			pire = int(b["manque"])
			ou = Ex.un_pays(cle)["nom"]
	var perd_ville: bool = ville > maxi(10, vendues / 10)
	var perd_dehors: bool = ou != "" and dehors > maxi(8, voulu / 5)
	if not perd_ville and not perd_dehors:
		return
	var quoi: String = "[b]%d clients[/b] repartis sans voiture" % ville if perd_ville else "[b]%d commandes perdues[/b] à l'étranger (surtout en %s)" % [dehors, ou]
	if perd_ville and perd_dehors:
		quoi += ", et %d commandes perdues à l'étranger" % dehors
	if fautive == null and perd_dehors and not perd_ville:
		for m in c.active_models():
			if not m.auto_prod:
				fautive = m
	if fautive != null:
		l.call(2, "manque", "%s : la production de la [b]%s[/b] est fixée à la main, trop bas." % [quoi, fautive.name], "Passer en automatique", ["commande", {"cmd": "set_production", "model": c.models.find(fautive), "auto": true}])
	elif float(c.last.get("util", 0.0)) > 0.93:
		if c.pending_capacity > 0:
			return                           # l'agrandissement est déjà en route
		l.call(2, "manque", "%s : l'usine tourne à plein." % quoi, "Agrandir ou bâtir", ["usine", "usines" if w.chaine else "agrandir"])
	else:
		l.call(2, "manque", "%s : le stock n'a pas suivi." % quoi, "Régler la production", ["usine", "produire"])


## Un terrain qu'un concurrent veut aussi, dans un quartier où vous n'êtes pas et où il vous rapporterait. Cherché une
## fois par trimestre et par réseau.
static func _terrain_convoite(w: T.World, c: T.Company) -> Dictionary:
	if not w.chaine or c.active_models().is_empty():
		return {}
	var cle := [w.get_instance_id(), w.t, c.dealers.size(), c.active_models().size()]
	if _terrain.get("cle", []) != cle:
		_terrain = {"cle": cle, "x": {}}
		for d in D.DISTRICTS:
			if c.dealers.has(d.key):
				continue
			for lot in E.free_lots(w, d.key):
				var r := En.rival(w, c, lot)
				if r.is_empty():
					continue
				var pv := E.dealer_forecast(w, c, d.key, lot)
				if pv["marge"] > float(_terrain["x"].get("marge", 8000.0)):
					_terrain["x"] = {"lot": lot, "q": d.key, "qui": r["qui"].name, "marge": pv["marge"], "prix": r["prix"]}
	var x: Dictionary = _terrain["x"]
	return x if not x.is_empty() and c.cash >= float(x["prix"]) and E.lot_owner(w, x["lot"]) == null else {}
