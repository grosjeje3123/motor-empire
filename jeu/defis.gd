# Les défis (0.15a7) : des parties courtes avec un but, choisies à la fondation. Rien ne passe par le moteur : un défi
# fixe la durée, l'argent de départ, et mesure une seule chose. Les défis réussis sont gardés à part des parties.
extends RefCounted

const D = preload("res://moteur/D.gd")
const Fmt = preload("res://moteur/fmt.gd")
const FICHIER := "user://motor_empire_defis.json"

## [clé, nom, dernière année, but, ce qu'il faut savoir, part de l'argent de départ]
const DEFIS := [
	["tete", "Cinq ans pour s'imposer", 1954, "Être le constructeur le mieux valorisé de la ville à la fin de 1954.",
			"Pas le temps de tout essayer : une voiture juste, puis une deuxième.", 1.0],
	["peuple", "La voiture du peuple", 1955, "Vendre 6 000 citadines avant la fin de 1955.",
			"Le prix fait tout, et l'usine doit suivre.", 1.0],
	["frontiere", "De l'autre côté de la frontière", 1957, "Vendre 2 000 voitures à l'étranger avant la fin de 1957.",
			"Commerce, « À l'étranger » : la Belgique s'ouvre en 1951.", 1.0],
	["poches", "Les poches presque vides", 1956, "Partir avec les trois quarts de l'argent, et valoir 6 millions à la fin de 1956.",
			"Les trois banques prêtent, chacune à ses conditions.", 0.75],
]


static func un(cle: String) -> Array:
	for d in DEFIS:
		if d[0] == cle:
			return d
	return []


## Où il en est : [valeur, cible].
static func mesure(jeu) -> Array:
	var c = jeu.joueur
	match String(jeu.defi):
		"tete":
			var devant := 0
			for x in jeu.world.active():
				if x != c and x.value() >= c.value():
					devant += 1
			return [1 if devant == 0 else 0, 1]
		"peuple":
			var n := 0
			for m in c.models:
				if m.spec.body == "citadine":
					n += int(m.sold_total)
			return [n, 6000]
		"frontiere":
			var n := 0
			for cle in c.export:
				n += int(c.export[cle].get("vendues", 0))
			return [n + int(jeu.defi_acquis), 2000]
		"poches":
			return [maxi(0, int(c.value())), 6000000]
	return [0, 1]


## Un but compté se gagne dès qu'il est atteint ; une valeur ou un rang, au dernier jour seulement.
static func gagne(jeu) -> bool:
	if jeu.defi == "" or jeu.joueur == null or jeu.joueur.bankrupt:
		return false
	var m := mesure(jeu)
	return m[0] >= m[1] and (jeu.defi in ["peuple", "frontiere"] or jeu.world.t >= jeu.world.end_t)


static func reussis() -> Dictionary:
	if not FileAccess.file_exists(FICHIER):
		return {}
	var d = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	return d if d is Dictionary else {}


static func noter(cle: String, date: String) -> void:
	var d := reussis()
	if d.has(cle):
		return
	d[cle] = date
	var f := FileAccess.open(FICHIER, FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(d))
