# 0.18a4 : le concours du Salon de l'automobile (audit 0.18a3 : 60 000 F de stand pour 8 000 F de gain en dix ans, « pour un
# événement aussi emblématique, son potentiel ludique mérite davantage »). Chaque octobre, chaque stand présente une vedette ;
# le public vote, un jury technique aussi, et la presse n'épargne pas une nouveauté trop chère. Le résultat se voit dans les
# ventes : l'attrait de la voiture primée monte pendant un an. Les concurrents concourent aux mêmes règles.
# Paramètres : bloc « salon » de regles_010 (donnees.json). Parties neuves (World.chaine) ; ailleurs, le Salon reste une visite.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Fmt = preload("res://moteur/fmt.gd")


static func p(world: T.World) -> Dictionary:
	return D.REGLES_010.get("salon", {}) if world.chaine and world.regles_010() else {}


## Le Salon de cette année se juge-t-il en ce moment (octobre, et pas encore jugé) ?
static func ouvert(world: T.World) -> bool:
	var q := p(world)
	return not q.is_empty() and world.t >= int(q["des_t"]) and world.t % 4 == 3 and int(world.salon.get("t", -1)) != world.t


## Le palmarès de ce trimestre-ci, {} s'il n'est pas encore connu.
static func palmares(world: T.World) -> Dictionary:
	return world.salon if int(world.salon.get("t", -1)) == world.t else {}


## Ce que le Salon ajoute ou retire à l'attrait d'une voiture ce trimestre.
static func attrait(world: T.World, m: T.Model) -> float:
	return float(m.salon[2]) if world.t >= int(m.salon[0]) and world.t < int(m.salon[1]) else 0.0


static func a_un_stand(world: T.World, c: T.Company) -> bool:
	return c.is_ai or (c.stand_t >= 0 and c.stand_t / 4 == world.t / 4)


## Le prix d'un stand pris en octobre : celui de l'offre du printemps.
static func prix_stand(world: T.World) -> float:
	return round(float(D.OFFRES["salon"]["stand"]) * E.wage(world.t) / 1000.0) * 1000.0


## Les voitures qu'une maison peut présenter : ses prototypes, puis sa gamme, la plus récente d'abord.
static func candidates(c: T.Company) -> Array:
	var out: Array = c.in_dev()
	var actifs: Array = c.active_models()
	actifs.sort_custom(func(x, y): return x.launch_t > y.launch_t)
	return out + actifs


static func neuve(m: T.Model) -> bool:
	return m.dev_left > 0 or (m.q_on_sale < 4 and m.generation == 1)


## Ce que le public pense d'une voiture sur son stand : la moyenne de la ville, sans la notoriété de la marque. On vient au
## Salon pour rêver : le prix y pèse moins qu'en concession, l'allure et les performances davantage.
static func note(world: T.World, c: T.Company, m: T.Model) -> float:
	var q := p(world)
	var tot := 0.0
	var n := 0.0
	for d in D.DISTRICTS:
		var a: float = world.acheteurs(d)
		tot += a * (E.utility_base(m.spec, c, d, world, 8, 0 if m.dev_left > 0 else m.q_style) - float(q["prix"]) * d.beta * m.price / world.budget_de(d))
		n += a
	return tot / maxf(1.0, n) + float(q["reve"]) * (m.spec.perf + m.spec.prestige) / 200.0 + (float(q["nouveaute"]) if neuve(m) else 0.0)


## Ce que le jury technique regarde : les techniques embarquées, récentes ou que personne d'autre ne sait faire, et le moteur.
static func note_technique(world: T.World, c: T.Company, m: T.Model) -> float:
	var n := 0.0
	for k in m.spec.options + m.spec.passive:
		n += 1.0 / (1.0 + 0.25 * maxf(0.0, world.year() - world.an_tech(k)))
	n += 1.0 / (1.0 + 0.25 * maxf(0.0, world.year() - world.an_moteur(m.spec.engine)))
	return n + 0.5 * E.exclusives_in(world, c, m.spec).size() + (0.3 if neuve(m) else 0.0)


## Le prix moyen, chez les autres, des voitures de même carrosserie (0 : il n'y en a pas).
static func prix_des_autres(world: T.World, c: T.Company, m: T.Model) -> float:
	var s := 0.0
	var n := 0
	for x in world.active():
		if x != c:
			for a in x.active_models():
				if a.spec.body == m.spec.body:
					s += a.price
					n += 1
	return s / n if n > 0 else 0.0


## La nouveauté est-elle hors de prix ? Trop chère face aux autres, et pas assez bonne pour que le public l'oublie.
static func hors_de_prix(world: T.World, c: T.Company, m: T.Model) -> bool:
	var ref := prix_des_autres(world, c, m)
	if ref <= 0.0 or m.price <= ref * float(p(world)["bide"]["ecart"]) or not neuve(m):
		return false
	var meilleure := -INF
	for x in world.active():
		if x != c:
			for a in x.active_models():
				if a.spec.body == m.spec.body:
					meilleure = maxf(meilleure, note(world, x, a))
	return note(world, c, m) < meilleure


## La vedette d'une maison qui n'a rien dit : la voiture que le public préférerait.
static func vedette(world: T.World, c: T.Company) -> T.Model:
	var best: T.Model = null
	var b := -INF
	for m in candidates(c):
		var n := note(world, c, m)
		if n > b:
			b = n
			best = m
	return best


## Juge le Salon de l'année. choix : {maison: la vedette qu'elle a choisie}. Rend le palmarès, gardé dans World.salon :
## {"t", "votes": [{"qui", "modele", "part", "proto"}] du plus aimé au moins aimé, "public", "technique": {"qui", "modele"},
##  "bide": [{"qui", "modele"}], "plus": voitures que le Salon vaudra au joueur ce trimestre}.
static func juger(world: T.World, choix: Dictionary = {}) -> Dictionary:
	if not ouvert(world):
		return {}
	var q := p(world)
	var stands := []
	for c in world.active():
		if c.capacity <= 0 and not c.ai_mem.get("importateur", false) or not a_un_stand(world, c):
			continue
		var m: T.Model = choix[c] if choix.has(c) and candidates(c).has(choix[c]) else vedette(world, c)
		if m == null:
			continue
		var des := RandomNumberGenerator.new()
		des.seed = hash([world.seed, "salon", world.t, c.name])
		des.randi()
		stands.append({"c": c, "m": m, "note": note(world, c, m) + des.randfn(0.0, float(q["hasard"])), "tech": note_technique(world, c, m)})
	world.salon = {"t": world.t, "votes": [], "public": {}, "technique": {}, "bide": [], "plus": 0}
	if stands.is_empty():
		return world.salon
	stands.sort_custom(func(x, y): return x["note"] > y["note"])
	var somme := 0.0
	for s in stands:
		s["voix"] = exp(float(q["voix"]) * (float(s["note"]) - float(stands[0]["note"])))
		somme += s["voix"]
	var effets := {}                             # voiture -> [attrait, durée, titre]
	for s in stands:
		world.salon["votes"].append({"qui": s["c"].name, "modele": s["m"].name, "part": s["voix"] / somme, "proto": s["m"].dev_left > 0})
		effets[s["m"]] = [float(q["vedette"]["attrait"]), int(q["vedette"]["duree"]), "vedette"]
		if hors_de_prix(world, s["c"], s["m"]):
			world.salon["bide"].append({"qui": s["c"].name, "modele": s["m"].name})
			effets[s["m"]] = [float(q["bide"]["attrait"]), int(q["bide"]["duree"]), "bide"]
	if stands.size() >= 2:                       # un prix ne se gagne pas seul
		var g: Dictionary = stands[0]
		if effets[g["m"]][2] != "bide":
			world.salon["public"] = {"qui": g["c"].name, "modele": g["m"].name}
			effets[g["m"]] = [float(q["public"]["attrait"]), int(q["public"]["duree"]), "public"]
			g["c"].awareness = minf(1.0, g["c"].awareness + float(q["public"]["notoriete"]))
		var t = null
		for s in stands.slice(1):
			if t == null or s["tech"] > t["tech"]:
				t = s
		world.salon["technique"] = {"qui": t["c"].name, "modele": t["m"].name}
		if effets[t["m"]][2] != "bide":
			effets[t["m"]] = [float(q["technique"]["attrait"]), int(q["technique"]["duree"]), "technique"]
		t["c"].reputation = minf(100.0, t["c"].reputation + float(q["technique"]["reputation"]))
	var joueur: T.Company = null
	for s in stands:
		if not s["c"].is_ai:
			joueur = s["c"]
	var avant: float = D.psum(E.forecast(world, joueur)[0].values()) if joueur != null else 0.0
	for m in effets:
		var de: int = world.t + m.dev_left       # un prototype en profite à sa sortie
		m.salon = [de, de + int(effets[m][1]), float(effets[m][0]), String(effets[m][2])]
	if joueur != null:
		world.salon["plus"] = int(round(D.psum(E.forecast(world, joueur)[0].values()) - avant))
	if not (world.salon["public"] as Dictionary).is_empty():
		world.news.append("Salon de l'automobile : le public donne son prix à %s. Le prix de la technique va à %s." % [_voiture(world.salon["public"]), _voiture(world.salon["technique"])])
	for b in world.salon["bide"]:
		world.news.append("Salon de l'automobile : %s fait parler d'elle pour son prix, et pas en bien." % _voiture(b))
	return world.salon


## « la Minerva Junior », « l'Adler Coupé 1 » : la marque, une seule fois, et le modèle.
static func _voiture(x: Dictionary) -> String:
	var nom: String = x["modele"] if String(x["modele"]).begins_with(x["qui"]) else "%s %s" % [x["qui"], x["modele"]]
	return ("l'" if "aeiouéèêh".contains(nom.left(1).to_lower()) else "la ") + nom
