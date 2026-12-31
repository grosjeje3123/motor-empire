# Les grandes décisions (0.15a6, regles_010.carrefours) : à quelques dates de l'histoire — Suez, Mai 68, les ceintures de
# sécurité, le choc pétrolier — chaque constructeur choisit entre trois conduites, et ce choix pèse des années. Parties
# neuves du joueur seulement (World.chaine). Une décision se prend pendant le trimestre de l'événement ; sans réponse,
# la conduite « defaut » s'applique. Les concurrents tranchent selon leur caractère (« ia »).
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Cr = preload("res://moteur/crises.gd")

## Les effets qui se multiplient ; les autres s'ajoutent.
const FACTEURS := ["salaire", "capacite", "fixe", "greve"]


static func liste() -> Array:
	return D.REGLES_010.get("carrefours", {}).get("liste", [])


static func fiche(cle: String) -> Dictionary:
	for x in liste():
		if x["cle"] == cle:
			return x
	return D.REGLES_010.get("crises", {}).get("vice", {}).get("fiche", {}) if cle == "vice" else {}        # 0.18a3


static func option(cle: String, choix: String) -> Dictionary:
	for o in fiche(cle).get("options", []):
		if o["cle"] == choix:
			return o
	return {}


## La décision à prendre ce trimestre par cette entreprise ; {} s'il n'y en a pas.
static func du_moment(world: T.World, comp: T.Company) -> Dictionary:
	if world == null or comp == null or not world.chaine or comp.bankrupt or comp.capacity <= 0:
		return {}
	for x in liste():
		if int(x["t"]) == world.t and not comp.carrefours.has(x["cle"]) and not (x.get("historiques", false) and not E.importateur(world, comp).is_empty()):
			return x
	if int(Cr.de_type(comp, "vice").get("t", -1)) == world.t and not comp.carrefours.has("vice"):      # 0.18a3 : le vice de série
		return fiche("vice")
	return {}


static func cout(world: T.World, comp: T.Company, o: Dictionary) -> float:
	var k: float = pow(1 + D.BUDGET_GROWTH, world.t / 4.0)
	return round((float(o.get("cout", 0.0)) + float(o.get("cout_place", 0.0)) * comp.capacity) * k / 1000.0) * 1000.0 \
			+ (roundf(float(o["cout_ca"]) * D.psum_last(comp.revenue_hist, 8) / 10000.0) * 10000.0 if o.has("cout_ca") else 0.0)


## Applique un choix : la dépense, la réputation, puis les effets qui durent. (Qui paie est vérifié par la commande.)
static func choisir(world: T.World, comp: T.Company, cle: String, choix: String) -> float:
	var o := option(cle, choix)
	var c := cout(world, comp, o)
	comp.carrefours[cle] = choix
	if o.has("reputation"):
		comp.reputation = D.clampx(comp.reputation + float(o["reputation"]))
	recalculer(world, comp)
	if cle == "vice":
		Cr.apres_choix(world, comp, choix)
	return c


## Ce que pèsent ce trimestre toutes les décisions prises : {effet: valeur}. Relu par le moteur (Company.cf).
static func recalculer(world: T.World, comp: T.Company) -> void:
	comp.cf = {}
	for cle in comp.carrefours:
		var f := fiche(cle)
		if f.is_empty():
			continue
		for e in option(cle, comp.carrefours[cle]).get("effets", []):
			var age: int = world.t - int(f["t"] if f.has("t") else Cr.de_type(comp, cle).get("t", 999)) - int(e.get("de", 0))
			if age < 0 or age >= int(e.get("duree", 999)):
				continue
			var q: String = e["quoi"]
			if q in FACTEURS:
				comp.cf[q] = float(comp.cf.get(q, 1.0)) * float(e["val"])
			else:
				comp.cf[q] = float(comp.cf.get(q, 0.0)) + float(e["val"])
	# 0.16a1 : à trop voir la même marque en ville, on s'en lasse
	var b: Dictionary = D.REGLES_010.get("essor", {}).get("banalite", {}) if world.chaine else {}
	if not b.is_empty() and world.t >= int(b["des_t"]):
		var trop: float = E.part_ville(world, comp) - float(b["seuil"])
		if trop > 0.0:
			comp.cf["banal"] = -minf(float(b["maxi"]), float(b["force"]) * trop)
	Cr.peser(world, comp)                # 0.18a3


## Au moment de jouer le trimestre : les concurrents tranchent, et le joueur qui n'a rien dit laisse faire.
static func trancher(world: T.World) -> void:
	if not world.chaine:
		return
	for c in world.companies:
		var f := du_moment(world, c)
		if not f.is_empty():
			var choix: String = f["defaut"]
			if c.is_ai:
				choix = String(f.get("ia", {}).get(c.name, choix))
				if f["cle"] == "vice" and c.ai_mem.get("forme", "") == "endormi":
					choix = "nier"
				if cout(world, c, option(f["cle"], choix)) > c.cash * 0.4:
					choix = f["defaut"]
				c.cash -= choisir(world, c, f["cle"], choix)
				world.news.append("%s : %s" % [c.name, option(f["cle"], choix)["nouvelle"]])
			else:
				choisir(world, c, f["cle"], choix)
				world.news.append("%s n'a rien décidé : %s" % [c.name, option(f["cle"], choix)["nouvelle"]])
		recalculer(world, c)


static func actualiser(world: T.World) -> void:
	if world.chaine:
		for c in world.companies:
			recalculer(world, c)
