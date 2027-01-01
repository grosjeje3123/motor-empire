# Les huit personnages récurrents : portraits fixes (planche colorisée façon années 1950) et paroles
# tirées de la situation réelle de la partie. Ils ne décident rien : ils informent et conseillent
# (les décisions qui engagent l'entreprise viendront avec la 0.8).
#
# Cadence (audit 0.7a5) : un personnage ne parle dans le rapport que pour une nouveauté (événement, critique,
# lancement concurrent, technologie, faillite) ou un changement net de situation. Une même nouvelle n'est
# jamais répétée ; les constats de routine attendent quatre trimestres et un vrai changement ; un rapport
# peut n'avoir aucune voix. Tout ce qu'ils ont à dire reste consultable à la demande (fiche « L'équipe »).
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Cr = preload("res://moteur/crises.gd")
const Fmt = preload("res://moteur/fmt.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")

const LISTE := {
	"maire": ["Jacques Morel", "Maire"],
	"banquier": ["Paul Duhamel", "Banquier"],
	"directrice": ["Madeleine Vasseur", "Directrice commerciale"],
	"ingenieur": ["Henri Delcourt", "Ingénieur en chef"],
	"directeur_usine": ["Lucien Carpentier", "Directeur d'usine"],
	"concessionnaire": ["Roger Lemaire", "Concessionnaire"],
	"journaliste": ["Claire Dumont", "Journaliste automobile"],
	"delegue": ["Marcel Dewaele", "Délégué du personnel"],
	"detective": ["Victor Lenoir", "Détective privé"],
	"publicitaire": ["Odette Marchal", "Publicitaire"],
	"styliste": ["Armand Bertin", "Chef du style"],
	"avocat": ["Me Étienne Vandamme", "Avocat"],
	"pilote": ["Pierre Lambert", "Pilote d'essai"],
}
const ORDRE := ["maire", "banquier", "directrice", "ingenieur", "styliste", "directeur_usine", "concessionnaire", "pilote", "journaliste",
		"delegue", "detective", "publicitaire", "avocat"]
## 0.10a3 : où on les rencontre en ville (ville/ville.gd, LIEUX) ; le pilote au circuit d'essai, que montre sa fenêtre.
const LIEUX := {
	"maire": "Hôtel de ville",
	"banquier": "Banque",
	"publicitaire": "Agence de réclame",
	"avocat": "Cabinet d'avocat",
	"detective": "Agence de détective",
	"journaliste": "L'Écho de l'Automobile",
	"delegue": "Maison des syndicats",
	"pilote": "Circuit d'essai",
}
## Fenêtre « Équipe » : ceux qui travaillent pour l'entreprise, puis ceux de la ville (pas à ses ordres).
const EQUIPE := ["directrice", "ingenieur", "styliste", "directeur_usine", "concessionnaire", "pilote", "delegue"]
const CONSEILS := ["detective", "publicitaire", "avocat"]          # payés à l'affaire, pas salariés
const VILLE := ["maire", "banquier", "journaliste"]

## Qui porte un conseil, selon l'écran vers lequel il renvoie.
const PAR_ECRAN := {
	"finances": "banquier",
	"banque": "banquier",
	"etude": "banquier",
	"production": "directeur_usine",
	"recherche": "ingenieur",
	"catalogue": "directrice",
	"conception": "directrice",
	"ville": "concessionnaire",
}

const ROUTINE_DELAI := 4      # trimestres entre deux constats de routine d'un même personnage
const ROUTINE_ECART := 5.0    # points de part de marché qui font changer un constat de routine
const PERTES_DELAI := 4       # trimestres avant que le banquier reparle des pertes (sauf dette en forte hausse)


static func portrait(id: String) -> String:
	return "res://assets/personnages/%s.png" % id


static func nom(id: String) -> String:
	return LISTE[id][0]


static func fonction(id: String) -> String:
	return LISTE[id][1]


## Ceux qui comptent dans cette partie : chacun n'existe qu'avec les règles qui lui donnent du travail.
static func present(id: String, w: T.World) -> bool:
	match id:
		"detective", "avocat":
			return w != null and w.coups_actifs()
		"publicitaire", "styliste":
			return w != null and w.annexes_actives()
		"pilote":
			return w != null and w.offres_actives() and D.OFFRES.has("rallye")
	return true


static func presents(ids: Array, w: T.World) -> Array:
	return ids.filter(func(id): return present(id, w))


## Qui apporte une offre : le pilote pour les rallyes, la publicitaire pour le Salon (quand ils existent).
static func qui_offre(o: Dictionary, w: T.World) -> String:
	if o.get("type", "") == "rallye" and present("pilote", w):
		return "pilote"
	if o.get("type", "") == "salon" and present("publicitaire", w):
		return "publicitaire"
	return String(o.get("qui", "directrice"))


## Un personnage qui parle : portrait, nom et fonction, puis son texte (BBCode). En dessous de 60 pixels de portrait
## (colonne étroite), portrait et nom sur une ligne, le texte dessous.
static func parole(id: String, texte: String, taille: int = 16, cote: float = 72, largeur: float = 0.0) -> Control:
	var h := U.hbox(10)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", S.boite(Color("fbf6ea"), S.BORD, 1, 2, 2))
	cadre.add_child(U.image(portrait(id), Vector2(cote, cote)))
	cadre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(cadre)
	var v := U.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(U.label(nom(id), taille, S.ENCRE, 700))
	v.add_child(U.label(fonction(id), taille - 2, S.ENCRE_DOUCE))
	var t := U.texte(texte, taille, largeur)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	if cote < 60:
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pile := U.vbox(4)
		pile.add_child(h)
		pile.add_child(t)
		return pile
	v.add_child(t)
	return h


## 0.18a5 (audit 0.18a4 : « descendue » alors qu'elle montait) : deux trimestres de pertes sans dette, et ce que la caisse a
## vraiment fait pendant ces deux trimestres. caisses : la trésorerie aux trois dernières clôtures.
static func _deux_pertes(c: T.Company, caisses: Array) -> String:
	var fin := "Pas de dette pour l'instant, mais c'est le moment de réduire les frais ou de vendre davantage."
	if caisses.size() < 3:
		return "Deux trimestres de pertes de suite. Il reste %s en caisse. %s" % [Fmt.money(c.cash), fin]
	var avant := float(caisses[0])
	var ecart := c.cash - avant
	if ecart < -0.01 * maxf(1.0, absf(avant)):
		return "Deux trimestres de pertes de suite : votre trésorerie est descendue de %s à %s. %s" % [Fmt.money(avant), Fmt.money(c.cash), fin]
	var perte: float = -float(c.profit_hist[-1]) - float(c.profit_hist[-2])
	var usure: float = 2.0 * float(c.last.get("deprec", 0.0))
	var pourquoi := "Les amortissements, environ %s en six mois, comptent comme une charge sans rien sortir de la caisse" % Fmt.money(roundf(usure / 1000.0) * 1000.0) if usure >= perte + maxf(0.0, ecart) * 0.5 else "De l'argent est rentré par ailleurs, du stock vendu par exemple"
	return "Deux trimestres de pertes de suite, et pourtant votre trésorerie %s : %s, contre %s six mois plus tôt. %s. Cela ne dure qu'un temps : il faudra bien remplacer les machines et les modèles." % [
			"monte" if ecart > 0.01 * maxf(1.0, absf(avant)) else "ne bouge presque pas", Fmt.money(c.cash), Fmt.money(avant), pourquoi]


static func pour_ecran(ecran: String) -> String:
	return PAR_ECRAN.get(ecran, "directrice")


## Ce que disent les personnages à la fin d'un trimestre : au plus deux voix, [[id, texte]], les plus
## importantes d'abord, peut-être aucune. r est le rapport de Jeu._rapport ; jeu est l'autoload Jeu, dont
## jeu.voix garde la mémoire de ce qui a déjà été dit (id -> {"t", "cle", "val"}) et est mise à jour ici.
static func paroles(r: Dictionary, jeu) -> Array:
	var c: T.Company = jeu.joueur
	var w: T.World = jeu.world
	var memoire: Dictionary = jeu.voix
	var cands := []          # [priorité, id, texte, clé, valeur, routine]
	var histoire := {}
	for h in D.HISTORY + (D.CHRONIQUE_SUITE if w.suite_active() else []):
		histoire[h[3]] = h
	for n in r["nouvelles"]:
		if histoire.has(n):
			var effets: Dictionary = histoire[n][2]
			if effets.has("strike"):
				cands.append([90, "delegue", "Les ateliers suivent le mouvement national. On tournera au ralenti ce trimestre : ce n'est pas contre la maison, mais les gars veulent être entendus.", "hist:" + n, 0.0, false])
			elif effets.has("fuel"):
				cands.append([85, "directrice", "%s Les clients regardent la consommation avant tout : c'est le moment de mettre en avant nos modèles sobres." % n, "hist:" + n, 0.0, false])
			elif float(effets.get("demand", 1.0)) > 1.0:          # 0.17a1 : la croissance n'appelle pas à la prudence
				cands.append([85, "directrice", "%s Les clients n'attendront pas : il faut pouvoir livrer." % n, "hist:" + n, 0.0, false])
			elif effets.has("taux"):
				cands.append([85, "banquier", "%s Le découvert vous coûtera plus cher : mieux vaut le réduire tout de suite." % n, "hist:" + n, 0.0, false])
			elif effets.has("change"):
				cands.append([85, "directrice", "%s Si l'usine a de la marge, c'est l'année pour vendre dehors." % n, "hist:" + n, 0.0, false])
			elif effets.has("demand"):
				cands.append([85, "banquier", "%s Prudence sur la trésorerie tant que le marché n'est pas reparti." % n, "hist:" + n, 0.0, false])
		elif n.begins_with("FAILLITE") and n.contains(c.name):
			cands.append([100, "banquier", "Je suis désolé : votre dette dépasse votre ligne de crédit depuis un an. La banque ne peut plus vous suivre, vos comptes sont fermés.", "faillite", 0.0, false])
		elif n.begins_with("FAILLITE"):
			cands.append([80, "maire", "%s Ses terrains de la ville sont de nouveau à vendre : la commune préférerait les voir repris vite." % n.substr(10), "faillite:" + n, 0.0, false])
		elif n.begins_with("C'est un concurrent direct"):
			cands.append([70, "directrice", "Attention : %s Surveillons nos prix dans les quartiers où nous nous croisons." % n.replace("C'est un", "il s'agit d'un"), "direct:" + n, 0.0, false])
		elif n.begins_with("La presse : "):
			cands.append([65, "journaliste", n.substr(12), "presse:" + n, 0.0, false])
		elif n.begins_with("Un homme ") and n.contains("surpris dans notre bureau d'études"):
			cands.append([75, "detective", "%s Mes gens l'ont reconnu. %s" % [n, "Notre service de sécurité a fait son travail." if c.securite else "Sans service de sécurité, ils reviendront : je vous conseille d'en monter un (fenêtre Concessions)."], "coup:" + n, 0.0, false])
		elif n.begins_with("Un de nos ingénieurs est parti chez"):
			cands.append([72, "detective", "%s Rien d'illégal, hélas : on lui a fait une meilleure offre. %s" % [n, "La sécurité n'y pouvait rien cette fois." if c.securite else "Un service de sécurité aurait surveillé les approches."], "coup:" + n, 0.0, false])
		elif n.begins_with("Sabotage ou accident ?") or n.begins_with("Notre usine a été sabotée"):
			cands.append([78, "detective", "%s %s" % [n, "Je cherche qui a payé ces hommes. En attendant, un service de sécurité compliquerait la prochaine tentative." if not c.securite else "Ils sont passés malgré notre sécurité : du travail de professionnels."], "coup:" + n, 0.0, false])
		elif n.begins_with("Scandale : %s pris la main dans le sac" % c.name):
			cands.append([76, "detective", "Mauvaise affaire, patron : notre homme s'est fait prendre. On fera profil bas un trimestre ou deux.", "coup:" + n, 0.0, false])
			cands.append([74, "avocat", "J'ai obtenu qu'on en reste à l'amende : pas de poursuites contre la direction. La presse, en revanche, ne se tiendra pas tranquille avant un moment.", "avocat:" + n, 0.0, false])
		elif n.begins_with("SCANDALE À LA MAIRIE : %s" % c.name):
			cands.append([77, "avocat", "L'affaire de l'enveloppe est sortie. J'ai négocié l'amende ; le maire, lui, ne vous connaît plus. Je vous déconseille d'y revenir de sitôt.", "avocat:" + n, 0.0, false])
		elif n.contains(" remporte sa classe.") and n.contains(c.name):
			cands.append([66, "pilote", "Victoire de classe ! La voiture n'a pas bronché de toute l'épreuve. Les clients vont en parler dans les concessions.", "rallye:" + n, 0.0, false])
		elif n.contains(" abandonne sur panne.") and n.contains(c.name):
			cands.append([66, "pilote", "Abandon sur panne, désolé. J'ai noté ce qui a lâché pour le bureau d'études : une voiture plus fiable tiendrait la distance.", "rallye:" + n, 0.0, false])
		elif n.begins_with("Nouvelle technologie accessible"):
			cands.append([60, "ingenieur", "%s Si vous me donnez le budget, mon bureau d'études peut s'y mettre dès ce trimestre." % n, "tech:" + n, 0.0, false])
	if r.get("manque_nouveau", false):
		cands.append(_diagnostic_manque(c))
	if c.over_limit > 0 and not c.bankrupt:
		var exces: float = c.debt - c.credit_line()
		var delai: int = c.delai_faillite if w.regles_010() else 4      # règles 0.10 : le délai suit la difficulté
		var reste: int = delai - c.over_limit
		var txt: String
		if c.over_limit == 1 and reste > 1:
			txt = "Alerte : votre dette (%s) dépasse votre ligne de crédit de %s. La banque vous suit encore, mais si la dette reste au-dessus de la ligne %s trimestres de suite, c'est la faillite : il vous en reste %d pour la ramener dessous." % [Fmt.money(c.debt), Fmt.money(exces), {1: "un", 2: "deux", 3: "trois", 4: "quatre", 6: "six", 8: "huit"}.get(delai, str(delai)), reste]
		elif reste > 1:
			txt = "%s trimestre au-dessus de votre ligne de crédit (%s de trop). Je dois vous mettre sous surveillance : réduisez les frais, vendez du stock, fermez ce qui perd de l'argent. Encore %d trimestres." % [{2: "Deuxième", 3: "Troisième", 4: "Quatrième", 5: "Cinquième", 6: "Sixième", 7: "Septième"}.get(c.over_limit, "Encore un"), Fmt.money(exces), reste]
		else:
			txt = "[color=#a33a2a]Dernier trimestre avant la faillite.[/color] Il faut faire rentrer %s, ou réduire d'autant la dette, avant la clôture : vendre une concession ou de la capacité, arrêter un projet, baisser la production et les frais. Après, je ne pourrai plus rien pour vous." % Fmt.money(exces)
		cands.append([98, "banquier", txt, "alerte:%d" % w.t, c.debt, false])
	var hist: Array = c.profit_hist
	if hist.size() >= 2 and hist[-1] < 0 and hist[-2] < 0 and not c.bankrupt:
		var m: Dictionary = memoire.get("banquier", {})
		var depuis: int = w.t - int(m.get("t", -99)) if m.get("cle", "") == "pertes" else 99
		if depuis >= PERTES_DELAI or c.debt > 1.25 * float(m.get("val", 0.0)) + 50000:
			var txt: String
			if c.debt > 0:
				txt = "Deux trimestres de pertes de suite. Votre dette est de %s pour une ligne de crédit de %s ; je préférerais ne pas avoir à la revoir." % [Fmt.money(c.debt), Fmt.money(c.credit_line())]
			else:
				txt = _deux_pertes(c, jeu.etat_bilan.get("caisses", []))
			cands.append([55, "banquier", txt, "pertes", c.debt, false])
	if w.t % 4 == 0 and not c.bankrupt and Cr.en_vue(w):          # 0.18a5 : l'ingénieur prévient, une fois par an, tant qu'il est temps
		var rq: Array = Cr.risque(w, c)
		if rq[0] in ["moyen", "élevé"]:
			var part := int(round(100.0 * float(Cr.effort(w, c)["part"])))
			var an := int(D.psum_last(c.units_hist, 4))
			cands.append([58 if rq[0] == "élevé" else 45, "ingenieur", ("Nous avons vendu %d voitures cette année, et %d %% de nos moyens vont à la recherche et aux essais. Si une pièce lâche, elle lâchera partout à la fois. Laissez-moi les faire rouler avant la vente." if rq[0] == "élevé"
					else "%d voitures vendues cette année, %d %% de nos moyens à la recherche : c'est un peu juste. Une panne en série, cela arrive à ceux qui vont trop vite.") % [an, part], "vice:%d" % (w.t / 4), 0.0, false])
	if w.coups_actifs() and not c.securite and not c.bankrupt and w.t >= 4:
		var premier := true
		for x in w.active():
			if x != c and x.value() >= c.value():
				premier = false
		if premier:
			cands.append([40, "detective", "Vous êtes désormais le constructeur le mieux valorisé de la ville. Montclair et Adler visent d'abord celui-là : sans service de sécurité, vous êtes une cible facile.", "cible:%d" % (w.t / 8), 0.0, false])
	var routine = _routine_concessionnaire(c, w, memoire)
	if routine != null:
		cands.append(routine)

	# une nouvelle n'est jamais répétée ; la routine ne parle que si personne d'autre n'a rien de neuf
	var deja := {}
	for id in memoire:
		for cle in memoire[id].get("dites", []):
			deja[cle] = true
	cands = cands.filter(func(x): return x[5] or not deja.has(x[3]))
	cands.sort_custom(func(a, b): return a[0] > b[0])
	var retenues := []
	var ids := {}
	for x in cands:
		if retenues.size() >= 2 or ids.has(x[1]) or (x[5] and not retenues.is_empty()):
			continue
		retenues.append(x)
		ids[x[1]] = true
	var out := []
	for x in retenues:
		var m: Dictionary = memoire.get(x[1], {})
		var dites: Array = m.get("dites", [])
		if not x[5]:
			dites.append(x[3])
			if dites.size() > 40:
				dites = dites.slice(-40)
		memoire[x[1]] = {"t": w.t, "cle": x[3], "val": x[4], "dites": dites}
		out.append([x[1], x[2]])
	return out


## Clients perdus : le directeur d'usine ne réclame de la capacité que si l'usine est pleine ; sinon ce sont
## les réglages de production d'un modèle (cadence manuelle) qui limitent les ventes.
static func _diagnostic_manque(c: T.Company) -> Array:
	var manquees := 0
	var pire: T.Model = null
	for m in c.active_models():
		var x: int = m.last.get("missed", 0)
		manquees += x
		if x > 0 and (pire == null or x > pire.last.get("missed", 0)):
			pire = m
	var util: float = c.last.get("util", 0.0)
	if util > 0.97 or pire == null:
		return [75, "directeur_usine", "On n'arrive plus à suivre : l'usine tourne à %d %% et [b]%d clients[/b] sont repartis sans voiture ce trimestre. Il me faudrait de la capacité en plus." % [int(round(100 * util)), manquees], "manque:capacite", float(manquees), false]
	if not pire.auto_prod:
		return [75, "directeur_usine", "L'usine ne tourne qu'à %d %%, et pourtant la [b]%s[/b] a laissé partir %d clients : sa cadence manuelle (%d par trimestre) est trop basse. Repassez-la en automatique ou relevez-la." % [int(round(100 * util)), pire.name, pire.last.get("missed", 0), pire.target], "manque:reglage:" + pire.name, float(manquees), false]
	return [75, "directeur_usine", "L'usine ne tourne qu'à %d %%, et pourtant la [b]%s[/b] a laissé partir %d clients : le stock n'a pas suivi une demande qui a grimpé d'un coup. Ce n'est pas la capacité qui manque ; la production va s'ajuster." % [int(round(100 * util)), pire.name, pire.last.get("missed", 0)], "manque:pointe:" + pire.name, float(manquees), false]


## Constat de routine du concessionnaire : seulement après ROUTINE_DELAI trimestres de silence, et si le meilleur
## quartier a changé ou si la part de marché y a bougé d'au moins ROUTINE_ECART points.
static func _routine_concessionnaire(c: T.Company, w: T.World, memoire: Dictionary):
	var q := _meilleur_quartier(c, w)
	if q == "":
		return null
	var mk: Dictionary = w.market.get(q, {})
	var total := 0.0
	for x in w.companies:
		total += mk.get(x.name, 0.0)
	var part: float = 100.0 * mk.get(c.name, 0.0) / total if total > 0 else 0.0
	var m: Dictionary = memoire.get("concessionnaire", {})
	if not m.is_empty():
		if w.t - int(m.get("t", -99)) < ROUTINE_DELAI:
			return null
		if m.get("cle", "") == "ventes:" + q and absf(part - float(m.get("val", 0.0))) < ROUTINE_ECART:
			return null
	var d: D.District = D.DISTRICT[q]
	var evolution := ""
	if m.get("cle", "") == "ventes:" + q:
		evolution = " (%s de %d points depuis mon dernier point)" % ["en hausse" if part > float(m["val"]) else "en baisse", int(round(absf(part - float(m["val"]))))]
	return [10, "concessionnaire", "Quartier %s : %d voitures vendues, %d %% du marché%s. Ici, les clients regardent d'abord [b]%s[/b]." % [d.name.to_lower(), int(round(mk.get(c.name, 0.0))), int(round(part)), evolution, _critere(d, w)], "ventes:" + q, part, true]


static func _critere(d: D.District, w: T.World = null) -> String:
	var pds: Array = w.poids_de(d) if w != null else d.w       # 0.14a1 : les goûts de la ville
	var i_max := 0
	for i in pds.size():
		if pds[i] > pds[i_max]:
			i_max = i
	return D.ATTR_LABEL[D.ATTRS[i_max]].to_lower()


static func _meilleur_quartier(c: T.Company, w: T.World) -> String:
	var best := ""
	var v := 0.0
	for k in E.dealer_keys(c):
		var x: float = w.market.get(k, {}).get(c.name, 0.0)
		if x > v:
			v = x
			best = k
	return best


static func _part(w: T.World, nom_: String, k: String) -> float:
	var mk: Dictionary = w.market.get(k, {})
	var total := 0.0
	for x in w.companies:
		total += mk.get(x.name, 0.0)
	return 100.0 * mk.get(nom_, 0.0) / total if total > 0 else 0.0


## Ce que chacun dirait si on venait le voir maintenant (fiche « L'équipe ») : uniquement l'état réel.
static func etat(id: String, jeu) -> String:
	var c: T.Company = jeu.joueur
	var w: T.World = jeu.world
	if not jeu.fondee():
		return "Rien à signaler avant la fondation de votre marque."
	match id:
		"maire":
			var libres := []
			for d in D.DISTRICTS:
				for lid in E.free_lots(w, d.key):
					libres.append(lid)
			if libres.is_empty():
				return "Tous les terrains de concession de la ville sont occupés."
			libres.sort_custom(func(a, b): return D.LOTS[a].valeur > D.LOTS[b].valeur)
			var l = D.LOTS[libres[0]]
			return "La ville compte [b]%d terrains[/b] de concession à vendre. Le mieux placé : quartier %s, %s%s." % [libres.size(),
					D.DISTRICT[l.district].name.to_lower(), Fmt.money(E.dealer_cost(w, l.id)), " (vitrine)" if l.vitrine else ""]
		"banquier":
			var t := "Trésorerie [b]%s[/b], dette %s sur une ligne de crédit de %s. Dernier résultat : %s." % [Fmt.money(c.cash),
					Fmt.money(c.debt), Fmt.money(c.credit_line()), Fmt.money(c.last.get("profit", 0.0))]
			if c.debt > c.credit_line():
				var delai_b: int = c.delai_faillite if w.regles_010() else 4
				t += " [color=#a33a2a]La dette dépasse la ligne%s : %s trimestre%s de suite et c'est la faillite.[/color]" % [
						" depuis %d trimestre%s" % [c.over_limit, "s" if c.over_limit > 1 else ""] if c.over_limit > 0 else "",
						{1: "un", 2: "deux", 3: "trois", 4: "quatre", 6: "six", 8: "huit"}.get(delai_b, str(delai_b)), "s" if delai_b > 1 else ""]
			return t
		"directrice":
			var tot := 0.0
			for x in w.companies:
				tot += x.last.get("units", 0)
			var parts := []
			for x in w.companies:
				if not x.bankrupt:
					parts.append("%s %d %%" % [x.name, int(round(100.0 * x.last.get("units", 0) / tot)) if tot > 0 else 0])
			var sans := []
			for b in D.BODIES:
				if jeu.modele_actif_par_carrosserie(c, b) == null:
					sans.append(D.BODIES[b].name.to_lower())
			return "Parts de marché au dernier trimestre : %s.%s" % [", ".join(parts),
					(" Carrosseries où nous n'avons rien : %s." % ", ".join(sans)) if not sans.is_empty() else " Nous sommes présents dans toutes les carrosseries."]
		"ingenieur":
			if c.research:
				return "Programme en cours : [b]%s[/b]. Il reste %s à financer ; budget de recherche : %s par trimestre." % [D.TECH[c.research].name,
						Fmt.money(E.rd_remaining(w, c)), Fmt.money(c.rd_budget)]
			var n := 0
			for k in D.TECH:
				if not c.techs.has(k) and w.an_tech(k) < 9999 and E.tech_terms(w, c, k)[0]:
					n += 1
			return "Aucun programme en cours. %d technologies nous sont accessibles dans l'onglet Recherche." % n
		"directeur_usine":
			var stock := 0
			var manque := 0
			for m in c.active_models():
				stock += m.stock
				manque += m.last.get("missed", 0)
			return "Capacité : %d voitures par trimestre%s, utilisée à %d %%. Stock : %d voitures. Clients repartis sans voiture au dernier trimestre : %d." % [c.capacity,
					(" (+%d en construction)" % c.pending_capacity) if c.pending_capacity else "", int(round(100 * c.last.get("util", 0.0))), stock, manque]
		"concessionnaire":
			var lignes := []
			for k in E.dealer_keys(c):
				lignes.append("%s : %d voitures (%d %%)" % [D.DISTRICT[k].name, int(round(w.market.get(k, {}).get(c.name, 0.0))), int(round(_part(w, c.name, k)))])
			if lignes.is_empty():
				return "Nous n'avons aucune concession."
			var hall := ""
			if w.reseau_actif():
				var n: int = c.active_models().size()
				for k in E.dealer_keys(c):
					if c.halls.has(k) and n > c.halls[k]["vitrine"].size():
						hall = " Le hall de %s n'expose que %d de nos %d modèles : les autres s'y vendent sur catalogue, deux fois moins bien." % [D.DISTRICT[k].name, c.halls[k]["vitrine"].size(), n]
						break
			var atelier := ""
			if w.apres_vente_actif() and hall == "":
				var sans := 0.0
				var ou := ""
				for k in E.dealer_keys(c):
					if c.halls.has(k) and not c.halls[k].get("atelier", false):
						var n_parc: float = E.atelier(w, c, k)["parc"]
						if n_parc > sans:
							sans = n_parc
							ou = D.DISTRICT[k].name
				if sans >= 400:
					atelier = " Près de %s voitures de notre marque roulent autour de la concession de %s, et elles vont se faire entretenir ailleurs : un atelier les ferait revenir chez nous." % [Fmt.entier(int(round(sans / 100.0) * 100)), ou]
			return "Au dernier trimestre — " + " ; ".join(lignes) + "." + hall + atelier
		"journaliste":
			var noms := []
			for m in c.models:
				noms.append(m.name)
			for i in range(w.journal.size() - 1, -1, -1):
				var txt: String = w.journal[i][1]
				if txt.begins_with("La presse : "):
					for n in noms:
						if txt.contains("« " + n + ","):
							return "Mon dernier essai d'une de vos voitures (%s) : %s" % [w.journal[i][0], txt.substr(12)]
			return "Je n'ai encore essayé aucune de vos voitures."
		"delegue":
			if c.greve_t >= 0 and w.t - c.greve_t <= 4:
				return "La grève du T%d %d a coûté cher à tout le monde. Les gars s'en souviendront à la prochaine demande." % [c.greve_t % 4 + 1, D.START_YEAR + c.greve_t / 4]
			if w.strike < 1.0:
				return "Le mouvement social ralentit la production : les ateliers tournent à %d %% de leur rythme." % int(round(100 * w.strike))
			return "Pas de conflit en cours. Les salaires ont progressé de %d %% depuis 1950." % int(round(100 * (E.wage(w.t) - 1.0)))
		"publicitaire":
			var t := "Notoriété de la marque : [b]%d %%[/b] des acheteurs la connaissent. Budget de réclame : %s par trimestre." % [int(round(100 * c.awareness)), Fmt.money(c.ad_budget)]
			if c.campagnes.is_empty():
				t += " Aucune campagne en cours : une affiche fait connaître la marque, un lancement fait vendre un modèle (Commerce, onglet Publicité et image)."
			else:
				var noms := []
				for x in c.campagnes:
					noms.append("%s (encore %d trim.)" % [String(D.CAMPAGNES[x["type"]]["nom"]).to_lower(), int(x["reste"])])
				t += " En cours : %s." % ", ".join(noms)
			return t
		"styliste":
			var vieux = null
			var par := {}
			for m in c.active_models():
				par[m.spec.ligne] = int(par.get(m.spec.ligne, 0)) + 1
				if vieux == null or m.q_style > vieux.q_style:
					vieux = m
			if vieux == null:
				return "Aucun modèle en vente : la planche à dessin attend votre première voiture."
			var t := "Ligne Moderne sur %d modèle%s, ligne Élégance sur %d." % [int(par.get("a", 0)), "s" if int(par.get("a", 0)) > 1 else "", int(par.get("b", 0))]
			if vieux.q_style >= 12:
				t += " La %s a %d ans de dessin : [color=#a33a2a]un restylage la rajeunirait[/color]." % [vieux.name, vieux.q_style / 4]
			else:
				t += " Le plus ancien dessin, celui de la %s, a %d trimestre%s : il tient encore." % [vieux.name, vieux.q_style, "s" if vieux.q_style > 1 else ""]
			return t
		"avocat":
			var brevets := []
			for k in w.patents:
				if w.patents[k].get("holder") == c:
					brevets.append(D.TECH[k].name.to_lower())
			var t := ("Brevets à votre nom : %s." % ", ".join(brevets)) if not brevets.is_empty() else "Aucun brevet à votre nom."
			if E.en_faveur(w, c):
				t += " [color=#a33a2a]L'enveloppe au maire : tant que la presse n'en sait rien, il n'y a pas d'affaire. Si cela sort, amende de %s.[/color]" % Fmt.money(float(D.POT_DE_VIN["amende"]))
			else:
				t += " Aucune affaire en cours."
			return t
		"pilote":
			if E.chronique(w, "rallye") == 0.0:
				return "Les épreuves sont suspendues depuis le drame du Mans. Je roule pour le bureau d'études en attendant."
			var recent = null
			for m in c.active_models():
				if recent == null or m.q_on_sale < recent.q_on_sale:
					recent = m
			if recent == null:
				return "Pas encore de voiture à engager en course."
			return "Prêt à engager la %s (%d km/h) au prochain rallye : une victoire de classe fait connaître la marque, un abandon coûte de la réputation." % [recent.name, int(round(recent.spec.vmax))]
		"detective":
			var t := ""
			if c.securite:
				t = "Notre service de sécurité veille sur l'usine et le bureau d'études."
			else:
				t = "[color=#a33a2a]Pas de service de sécurité :[/color] Montclair et Adler ont les mains libres chez nous."
			var infos := []
			for x in w.active():
				if x != c and int(c.espions.get(x.name, -1)) >= w.t:
					infos.append("chez %s jusqu'au %s" % [x.name, jeu.date_t(int(c.espions[x.name]))])
			t += (" Nos informateurs : %s." % ", ".join(infos)) if not infos.is_empty() else " Aucun informateur en place : on ne sait rien de leurs projets."
			if int(c.coups_mem.get("_", -99)) == w.t:
				t += " Un coup a déjà été tenté ce trimestre : le prochain attendra."
			else:
				t += " Un coup est possible ce trimestre : ouvrez le dossier d'un concurrent (Direction, onglet Concurrents et ville)."
			return t
	return ""
