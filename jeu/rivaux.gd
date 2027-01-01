# 0.18a4 : les patrons d'en face (audit 0.18a3 : « une rivalité plus incarnée, avec des réactions des dirigeants concurrents
# aux décisions du joueur »). Chaque constructeur a une tête et une façon de parler ; quand le joueur le gêne, ou quand il
# gêne le joueur, il le dit à L'Écho. Ces phrases ne changent rien aux comptes : les coups qu'elles annoncent sont ceux de
# moteur/caracteres.gd, moteur/ia.gd et moteur/salon.gd. Au plus une par trimestre ; la même tête se tait ensuite un moment.
extends RefCounted

const D = preload("res://moteur/D.gd")
const Fmt = preload("res://moteur/fmt.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")

## marque -> [le patron, celui qui lui succède après un scandale, sa fonction]
const PATRONS := {
	"Montclair": ["Édouard Montclair", "Bernard Lacaze", "Président de Montclair"],
	"Adler": ["Ernest Adler", "Hélène Adler", "À la tête d'Adler"],
	"Bellandi": ["Aldo Bellandi", "Carla Bellandi", "À la tête de Bellandi"],
	"Kessler": ["Werner Kessler", "Karl Brandt", "Directeur de Kessler France"],
}
const CORPS := {"citadine": "Une citadine", "berline": "Une berline", "break": "Un break", "coupe": "Un coupé", "utilitaire": "Un utilitaire"}
const SILENCE := 3                   # trimestres avant que le même patron reparle
const REDITE := 12                   # … et avant qu'il revienne sur le même sujet

## sujet -> marque -> phrases ; {moi} : la marque du joueur, {voiture}, {quartier} : ce dont il parle.
const PHRASES := {
	"salon_moi": {
		"Montclair": ["Le public a voté pour {moi}. Il votera pour nous à la caisse, comme d'habitude."],
		"Adler": ["Le prix du public à la {voiture}. J'ai demandé à la voir sur un pont élévateur : on en reparlera."],
		"Bellandi": ["Bravo pour la {voiture}. L'an prochain, prévoyez un stand plus loin du mien."],
		"Kessler": ["Un vote n'est pas une vente. Nous comptons les ventes."]},
	"salon_eux": {
		"Montclair": ["Le public a bon goût. Je le savais avant le dépouillement."],
		"Adler": ["Ce prix va à mes ingénieurs. {moi} devrait en embaucher."],
		"Bellandi": ["Vous avez vu la foule ? Chez {moi}, on entendait le gardien bâiller."],
		"Kessler": ["Nous n'avions pas prévu de place pour la coupe. Ce sera corrigé."]},
	"passe": {
		"Montclair": ["{moi} devant Montclair ? Mon père a connu cela une fois. Cela n'a pas duré."],
		"Adler": ["{moi} nous passe devant. Je note, et je retourne au bureau d'études."],
		"Bellandi": ["Profitez de la vue, mes amis de {moi}. Je suis juste derrière, et je conduis vite."],
		"Kessler": ["{moi} a pris une place. Nous avons un plan pour la reprendre, il tient en quatre pages."]},
	"repris": {
		"Montclair": ["Chacun retrouve sa place. {moi} s'est bien battu, je le dis sans malice."],
		"Adler": ["Nous voilà devant {moi}. La technique finit toujours par se voir."],
		"Bellandi": ["J'ai doublé {moi}. Par la droite, je l'avoue."],
		"Kessler": ["Le plan prévoyait de dépasser {moi} ce trimestre. C'est fait."]},
	"quartier": {
		"Montclair": ["{moi} s'installe {dans}, chez nous. Mes agents savent recevoir."],
		"Adler": ["{moi} ouvre {dans} ? Tant mieux : les clients pourront comparer."],
		"Bellandi": ["{moi} vient {dans}. Je laisserai mes vitrines allumées toute la nuit."],
		"Kessler": ["{moi} ouvre {dans}. Nous y avons déjà nos pièces et nos mécaniciens."]},
	"corps": {
		"Montclair": ["{corps} chez {moi} ? Nous en vendions avant eux. Nous en vendrons après."],
		"Adler": ["J'ai lu la fiche de la {voiture}. Il manque une page : celle des solutions."],
		"Bellandi": ["La {voiture} ? Jolie. La mienne se gare mieux devant un casino."],
		"Kessler": ["La {voiture} a trois vis de trop. Nous les avons comptées."]},
	"prix": {
		"Montclair": ["La {voiture} à ce prix-là ? Demandez à {moi} ce qu'ils ont enlevé."],
		"Adler": ["{moi} baisse ses prix. Moi, je n'ai rien à solder."],
		"Bellandi": ["{moi} brade la {voiture}. On ne brade pas ce qu'on aime."],
		"Kessler": ["Le prix de la {voiture} est intéressant. Nous vérifions s'il leur reste une marge."]},
	"panne": {
		"Montclair": ["Je ne commente pas les malheurs de {moi}. Mes agents, eux, ont des voitures en stock."],
		"Adler": ["Un joint. Chez nous, on l'aurait vu au troisième essai."],
		"Bellandi": ["Pauvres clients de {moi}. Qu'ils passent me voir, même à pied."],
		"Kessler": ["Nos voitures roulent. C'est tout ce que j'ai à dire sur {moi}."]},
	"pertes": {
		"Montclair": ["{moi} perd de l'argent, dit-on. Si leur terrain est à vendre, j'ai toujours aimé ce quartier."],
		"Adler": ["Les comptes de {moi} baissent. Un bon ingénieur y cherche peut-être une place : la mienne est ouverte."],
		"Bellandi": ["On me dit que {moi} compte ses sous. Moi, je compte mes clients."],
		"Kessler": ["Chez {moi}, on dépense plus qu'on ne vend. Cela se corrige, ou cela s'arrête."]},
	"coup": {
		"Montclair": ["Oui, nous baissons nos prix. {moi} nous chatouillait, nous nous sommes grattés."],
		"Adler": ["Cet ingénieur avait d'autres offres. {moi} n'aura qu'à lire ses brevets."],
		"Bellandi": ["Juste en face de {moi}, oui. J'aime voir la tête de mes voisins."],
		"Kessler": []},
}


## Ce que le patron en cause répond à L'Écho, le jour de la panne ou du scandale (0.18a5).
const EN_CRISE := {
	"vice": {
		"Montclair": "Quelques cas isolés. Mes agents ont des pièces, du café et de la patience.",
		"Adler": "Une pièce à trois francs. Je ne dors plus depuis mardi.",
		"Bellandi": "Une voiture de caractère s'arrête parfois. Pas toutes le même jour, je l'admets.",
		"Kessler": "Nous cherchons la cause. Nous avons déjà trouvé le responsable."},
	"scandale": {
		"Montclair": "Je me retire pour raisons de santé. Celle de mon épouse, surtout.",
		"Adler": "J'ai passé ma vie à chercher les défauts des autres. On vient de trouver le mien.",
		"Bellandi": "Je ne regrette rien. Enfin, si : la note.",
		"Kessler": "Cette soirée n'était pas prévue au plan."},
}


## ancien : celui d'avant le scandale, pour la page qui raconte son départ.
static func nom(c, ancien := false) -> String:
	var p: Array = PATRONS.get(c.name, ["La direction de %s" % c.name, "La direction de %s" % c.name, ""])
	return p[1] if not ancien and c.crises.any(func(x): return x["type"] == "scandale") else p[0]


static func fonction(c) -> String:
	return PATRONS.get(c.name, ["", "", c.name])[2]


## Le portrait s'il existe (assets/personnages/rival_montclair.png, rival_montclair_2.png pour le successeur), sinon "".
static func portrait(c, ancien := false) -> String:
	var ch := "res://assets/personnages/rival_%s%s.png" % [String(c.name).to_lower(), "_2" if not ancien and c.crises.any(func(x): return x["type"] == "scandale") else ""]
	return ch if ResourceLoader.exists(ch) else ""


## 0.18a5 : son portrait encadré à la couleur de sa marque (coul), ou null s'il n'y en a pas (un constructeur étranger).
static func cadre(c, cote: float, coul: Color, ancien := false) -> Control:
	var ch := portrait(c, ancien)
	if ch == "":
		return null
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(Color("fbf6ea"), coul, 2, 2, 2))
	p.add_child(U.image(ch, Vector2(cote, cote)))
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	p.set_meta("portrait_rival", c.name)
	return p


## Ce qu'un patron dit ce trimestre, {} si personne n'a rien à dire. avant, apres : deux clôtures de jeu/explication.gd ;
## nouvelles : les annonces du trimestre ; rangs : {marque: rang} à la clôture d'avant et à celle-ci.
## {"qui": marque, "patron", "sujet", "texte"}
static func reaction(jeu, avant: Dictionary, apres: Dictionary, nouvelles: Array, rang_avant: Dictionary, rang_apres: Dictionary) -> Dictionary:
	var w = jeu.world
	var moi = jeu.joueur
	if not w.chaine or avant.is_empty() or apres.is_empty() or w.t < 4:
		return {}
	var sujets := []                     # [sujet, entreprise, mots], du plus fort au plus banal
	var eux: Array = w.active().filter(func(c): return c != moi and PATRONS.has(c.name))
	var par_nom := {}
	for c in eux:
		par_nom[c.name] = c
	for x in moi.crises:
		if x["type"] == "vice" and int(x["t"]) == w.t:
			sujets.append(["panne", _plus_gros(eux), {}])
	var s: Dictionary = w.salon
	if int(s.get("t", -1)) == w.t - 1 and not (s.get("public", {}) as Dictionary).is_empty():
		var g: String = s["public"]["qui"]
		if g == moi.name:
			for v in s["votes"]:
				if par_nom.has(v["qui"]):
					sujets.append(["salon_moi", par_nom[v["qui"]], {"voiture": _sans(s["public"]["modele"], g)}])
					break
		elif par_nom.has(g) and s["votes"].any(func(v): return v["qui"] == moi.name):
			sujets.append(["salon_eux", par_nom[g], {}])
	for c in eux:
		if [c.name, moi.name].all(func(n): return rang_avant.has(n) and rang_apres.has(n)):
			if rang_avant[moi.name] > rang_avant[c.name] and rang_apres[moi.name] < rang_apres[c.name]:
				sujets.append(["passe", c, {}])
			elif rang_avant[moi.name] < rang_avant[c.name] and rang_apres[moi.name] > rang_apres[c.name]:
				sujets.append(["repris", c, {}])
	for c in eux:
		if nouvelles.any(func(n): return String(n).begins_with("%s baisse de" % c.name) or String(n).begins_with("%s recrute un ingénieur" % c.name) or (String(n).begins_with("%s ouvre une concession" % c.name) and "en face de la vôtre" in String(n))):
			sujets.append(["coup", c, {}])
	for q in apres["quartiers"]:
		if not (avant["quartiers"] as Array).has(q):
			for c in eux:
				if c.dealers.has(q):
					sujets.append(["quartier", c, {"dans": _dans(q)}])
	for n in apres["modeles"]:
		var m: Dictionary = apres["modeles"][n]
		if not (avant["modeles"] as Dictionary).has(n) and int(m["q"]) <= 1:
			for c in eux:
				if c.active_models().any(func(x): return x.spec.body == m["corps"]):
					sujets.append(["corps", c, {"voiture": n, "corps": String(CORPS.get(m["corps"], "Une voiture"))}])
		elif (avant["modeles"] as Dictionary).has(n) and float(m["prix"]) < 0.96 * float(avant["modeles"][n]["prix"]):
			for c in eux:
				if c.active_models().any(func(x): return x.spec.body == m["corps"] and x.price > float(m["prix"])):
					sujets.append(["prix", c, {"voiture": n}])
	if jeu.pertes_de_suite() == 3:
		sujets.append(["pertes", _plus_gros(eux), {}])
	for x in sujets:
		if x[1] == null or not PHRASES[x[0]].has(x[1].name) or PHRASES[x[0]][x[1].name].is_empty():
			continue
		var cle: String = "rival:" + String(x[1].name)
		var vu: Dictionary = jeu.voix.get(cle, {})
		if w.t - int(vu.get("t", -99)) < SILENCE or w.t - int(vu.get(x[0], -99)) < REDITE:
			continue
		vu["t"] = w.t
		vu[x[0]] = w.t
		jeu.voix[cle] = vu
		var l: Array = PHRASES[x[0]][x[1].name]
		var mots: Dictionary = {"moi": moi.name}
		mots.merge(x[2])
		return {"qui": x[1].name, "patron": nom(x[1]), "sujet": x[0], "texte": String(l[w.t % l.size()]).format(mots)}
	return {}


static func _plus_gros(l: Array):
	var best = null
	for c in l:
		if best == null or c.value() > best.value():
			best = c
	return best


static func _sans(modele: String, marque: String) -> String:
	return modele.substr(marque.length() + 1) if modele.begins_with(marque + " ") else modele


static func _dans(q: String) -> String:
	return load("res://moteur/offres.gd").dans(q)
