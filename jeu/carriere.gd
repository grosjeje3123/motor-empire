# Carrière (0.10a24, audits d'ergonomie) : un cap principal, deux ambitions facultatives, des distinctions honorifiques.
# Rien ne passe par le moteur : ce sont des constats sur la partie, gardés dans Jeu.distinctions (id -> date). Les
# étapes se suivent pour l'affichage (le cap est la première qui reste à conquérir), mais chacune est acquise dès que
# sa condition est remplie : le joueur garde sa liberté, populaire, luxe ou technique.
extends RefCounted

const E = preload("res://moteur/moteur.gd")

## [id, étape, objectif, qui félicite, ce qui entre dans la vitrine, ce qu'il ou elle dit]
const ETAPES := [
	["debuts", "Les débuts", "Vendre 100 voitures", "journaliste", "La première une de L'Écho de l'Automobile",
			"Cent voitures à votre nom dans les rues : L'Écho vous consacre sa une. On vous regarde, maintenant."],
	["reconnaissance", "La reconnaissance", "Finir un trimestre en bénéfice", "banquier", "Les félicitations du banquier",
			"Un trimestre dans le vert. Je n'ai pas l'habitude de féliciter mes clients : considérez que c'est fait."],
	["decollage", "Le décollage", "Vendre 1 000 voitures", "directrice", "La photo de la millième voiture",
			"La millième est sortie ce matin. Tout l'atelier a posé devant : la photo est pour votre bureau."],
	["expansion", "L'expansion", "Ouvrir une troisième concession", "concessionnaire", "Le plan de la ville et ses trois fanions",
			"Trois adresses en ville : on ne peut plus faire ses courses sans passer devant chez nous."],
	["innovation", "L'innovation", "Déposer un premier brevet", "ingenieur", "Le brevet encadré",
			"Le brevet est déposé, à notre nom. Les autres paieront la licence, ou ils attendront."],
	["consecration", "La consécration", "Être la vedette du Salon", "journaliste", "La coupe du Salon",
			"La foule ne quittait pas votre stand. Cette année, la vedette du Salon, c'est vous."],
	["puissance", "La puissance industrielle", "Une usine de 500 voitures par trimestre", "directeur_usine", "La visite du préfet",
			"Cinq cents voitures par trimestre. Le préfet veut visiter la chaîne : je fais repeindre le portail."],
	["empire", "L'empire", "Devenir le constructeur le mieux valorisé de la ville", "maire", "Les clés de la ville",
			"La première entreprise de la ville, c'est la vôtre. Le conseil municipal vous remet les clés : c'est symbolique, mais c'est mérité."],
]

## Ambitions facultatives : [id, texte]. Deux sont proposées à la fois, dans cet ordre.
const AMBITIONS := [
	["gamme", "Une deuxième voiture au catalogue"],
	["annee_verte", "Quatre trimestres de suite sans perte"],
	["flotte", "Remporter une commande de flotte"],
	["notoriete", "Une notoriété de 80 %"],
	["million", "Un million de francs de bénéfices cumulés"],
	["cinq_mille", "5 000 voitures vendues"],
	["six_quartiers", "Une concession dans chacun des six quartiers"],
]


static func _vendues(jeu) -> int:
	var n := 0
	for m in jeu.joueur.models:
		n += int(m.sold_total)
	return n


## Où en est cet objectif : [valeur, cible]. Acquis quand valeur >= cible.
static func mesure(jeu, id: String) -> Array:
	var c = jeu.joueur
	var w = jeu.world
	match id:
		"debuts":
			return [_vendues(jeu), 100]
		"reconnaissance":
			return [1 if c.profit_hist.any(func(x): return x > 0) else 0, 1]
		"decollage":
			return [_vendues(jeu), 1000]
		"expansion":
			return [c.dealers.size(), 3]
		"innovation":
			var n := 0
			for k in w.patents:
				if w.patents[k].get("holder") == c:
					n += 1
			return [mini(n, 1), 1]
		"consecration":
			return [1 if _vedette(jeu) else 0, 1]
		"puissance":
			return [c.capacity, 500]
		"empire":
			var mieux := true
			for r in jeu.rivaux():
				if not r.bankrupt and r.value() >= c.value():
					mieux = false
			return [1 if (mieux and w.t >= 8) else 0, 1]
		"gamme":
			return [c.active_models().size(), 2]
		"annee_verte":
			var suite := 0
			for i in range(c.profit_hist.size() - 1, -1, -1):
				if c.profit_hist[i] < 0:
					break
				suite += 1
			return [mini(suite, 4), 4]
		"flotte":
			return [1 if (not c.contrats.is_empty() or not jeu.livraisons.is_empty()) else 0, 1]
		"notoriete":
			return [int(round(c.awareness * 100.0)), 80]
		"million":
			var total := 0.0
			for x in c.profit_hist:
				total += x
			return [int(maxf(0.0, total)), 1000000]
		"cinq_mille":
			return [_vendues(jeu), 5000]
		"six_quartiers":
			return [c.dealers.size(), 6]
	return [0, 1]


## La vedette du Salon (au trimestre qui suit celui d'octobre) est-elle une voiture du joueur ? Même calcul que
## « Ce qu'en dit la presse » : la meilleure somme de notes parmi les voitures exposées.
static func _vedette(jeu) -> bool:
	var w = jeu.world
	if w.t <= 0 or w.t % 4 != 0 or not jeu.is_inside_tree():
		return false
	var p = jeu.get_tree().get_first_node_in_group("principal")
	if p == null:
		return false
	var meilleur = null
	var note_max := -1.0
	for c in w.active():
		for e in p.exposes(c):
			var q: Array = p._qualite(c, e[0])
			var total := 0.0
			for k in p.QUALITES:
				total += float(q[2][k])
			if total > note_max:
				note_max = total
				meilleur = c
	return meilleur == jeu.joueur


static func acquis(jeu, id: String) -> bool:
	return jeu.distinctions.has(id)


## Ce que la colonne affiche : {"cap": étape ou [], "progres": [v, cible], "ambitions": [[id, texte, [v, cible]], …]}.
static func etat(jeu) -> Dictionary:
	var cap := []
	for e in ETAPES:
		if not acquis(jeu, e[0]):
			cap = e
			break
	var amb := []
	for a in AMBITIONS:
		if not acquis(jeu, a[0]) and amb.size() < 2:
			amb.append([a[0], a[1], mesure(jeu, a[0])])
	return {"cap": cap, "progres": mesure(jeu, cap[0]) if not cap.is_empty() else [1, 1], "ambitions": amb}


## En fin de trimestre : ce qui vient d'être conquis. Chaque entrée : {"id", "titre", "objet", "qui", "mot", "ambition"}.
static func verifier(jeu, date: String = "") -> Array:
	if date == "":
		date = jeu.world.date()
	var neufs := []
	if jeu.joueur == null or jeu.joueur.capacity <= 0:
		return neufs
	for e in ETAPES:
		if acquis(jeu, e[0]):
			continue
		var m := mesure(jeu, e[0])
		if m[0] >= m[1]:
			jeu.distinctions[e[0]] = date
			neufs.append({"id": e[0], "titre": e[1], "objet": e[4], "qui": e[3], "mot": e[5], "ambition": false})
	for a in AMBITIONS:
		if acquis(jeu, a[0]):
			continue
		var m := mesure(jeu, a[0])
		if m[0] >= m[1]:
			jeu.distinctions[a[0]] = date
			neufs.append({"id": a[0], "titre": a[1], "objet": "", "qui": "", "mot": "", "ambition": true})
	return neufs


## 0.11a3 : le palmarès de fin de carrière. Six titres, chacun décerné au constructeur qui fait le mieux sur un
## critère : on peut finir deuxième par la valeur et repartir avec trois titres. [id, titre, critère, unité].
const PALMARES := [
	["valeur", "Premier constructeur de la ville", "l'entreprise la mieux valorisée", "F"],
	["populaire", "Constructeur populaire", "le plus de voitures vendues", "voitures"],
	["innovation", "Grand prix de l'innovation", "le plus de technologies maîtrisées", "technologies"],
	["prestige", "Marque de prestige", "la meilleure réputation", "sur 100"],
	["reseau", "Premier réseau de la ville", "le plus de concessions", "concessions"],
	["solidite", "Maison solide", "le plus de trimestres en bénéfice", "trimestres"],
]


## Ce que vaut un constructeur sur un critère du palmarès.
static func note_palmares(c, id: String) -> float:
	match id:
		"valeur":
			return c.value()
		"populaire":
			var n := 0
			for m in c.models:
				n += m.sold_total
			return float(n)
		"innovation":
			return float(c.techs.size())
		"prestige":
			return snappedf(c.reputation, 0.1)
		"reseau":
			return float(c.dealers.size() + c.annexes.size())
		"solidite":
			return float(c.profit_hist.filter(func(x): return x > 0).size())
	return 0.0


## Le palmarès à cet instant : un dictionnaire par titre, {"id", "titre", "critere", "unite", "rangs": [[nom, note],
## …] du meilleur au moins bon (hors faillites), "tenant": le nom du premier, "joueur": le titre revient-il au joueur
## (seul ou à égalité), "partage": plusieurs premiers à égalité}.
static func palmares(jeu) -> Array:
	var out := []
	var en_lice := []
	for c in jeu.world.companies:
		if not c.bankrupt and c.capacity + c.models.size() > 0:
			en_lice.append(c)
	for p in PALMARES:
		var rangs := []
		for c in en_lice:
			rangs.append([c.name, note_palmares(c, p[0])])
		rangs.sort_custom(func(a, b): return a[1] > b[1])
		var d := {"id": p[0], "titre": p[1], "critere": p[2], "unite": p[3], "rangs": rangs, "tenant": "", "joueur": false, "partage": false}
		if not rangs.is_empty() and rangs[0][1] > 0.0:
			d["tenant"] = rangs[0][0]
			d["partage"] = rangs.size() > 1 and is_equal_approx(rangs[1][1], rangs[0][1])
			for r in rangs:
				if r[0] == jeu.joueur.name and is_equal_approx(r[1], rangs[0][1]) and not jeu.joueur.bankrupt:
					d["joueur"] = true
					d["tenant"] = r[0]
		out.append(d)
	return out


## Les titres du joueur au palmarès.
static func titres(jeu) -> Array:
	return palmares(jeu).filter(func(d): return d["joueur"]).map(func(d): return d["titre"])


static func nombre(jeu) -> Array:
	var e := 0
	var a := 0
	for x in ETAPES:
		if acquis(jeu, x[0]):
			e += 1
	for x in AMBITIONS:
		if acquis(jeu, x[0]):
			a += 1
	return [e, a]
