# Un terrain que deux constructeurs veulent (0.15a7, regles_010.encheres) : le concurrent suit jusqu'à son plafond, que
# personne ne connaît. Tout est tiré de la graine de la partie, du terrain et du semestre : rouvrir la fiche ne change
# rien. Actif quand World.chaine est vrai.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")


static func p() -> Dictionary:
	return D.REGLES_010.get("encheres", {})


## Le concurrent qui veut aussi ce terrain : {"qui": Company, "plafond": F}, ou {}.
static func rival(world: T.World, comp: T.Company, lot: String) -> Dictionary:
	if not world.chaine or p().is_empty() or comp.is_ai or world.t < int(p()["des_t"]) or not D.LOTS.has(lot) or E.lot_owner(world, lot) != null \
			or E.a_raser(world, lot):
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([world.seed, "enchere", lot, world.t / 2])
	if r.randf() >= float(p()["chance"]):
		return {}
	var prix: float = E.prix_terrain(world, comp, lot)
	var q: String = D.LOTS[lot].district
	var qui := []
	for c in world.active():
		if c.is_ai and c.cash > prix * float(p()["aisance"]) and not c.dealers.has(q) and not c.active_models().is_empty():
			qui.append(c)
	if qui.is_empty():
		return {}
	var c = qui[r.randi() % qui.size()]
	var pl: float = prix * r.randf_range(float(p()["plafond"][0]), float(p()["plafond"][1]))
	return {"qui": c, "plafond": minf(pl, c.cash * 0.6), "prix": prix}


## L'offre du concurrent après une mise du joueur : une somme, ou 0 s'il se retire.
static func riposte(r: Dictionary, mise: float) -> float:
	var suite := arrondi(mise * (1.0 + float(p()["pas"])))
	return suite if suite <= float(r["plafond"]) else 0.0


static func arrondi(x: float) -> float:
	return ceilf(x / 1000.0) * 1000.0
