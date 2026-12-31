# Les antennes de télévision sur les toits (0.13a1). Chaque maison ou immeuble d'habitation a une seconde image, la
# même avec son antenne (assets/batiments_tv, outils/epoque/antennes.py) ; au fil des années, de plus en plus de
# toits passent de l'une à l'autre, dans un ordre fixé une fois pour toutes par l'emplacement du bâtiment. La part
# de toits équipés vient du calendrier d'époque (jeu/epoque.gd). Aucun dessin de plus à l'écran : l'image change.
extends RefCounted

const MARGE := 110.0                 # les variantes ont 110 pixels de plus en haut, pour le mât
const SOURCE := "res://assets/batiments/"
const VARIANTE := "res://assets/batiments_tv/"

var ville
var part := -1.0                     # la part de toits équipés au dernier réglage
var _vus := -1                       # état des bâtiments au dernier recensement (ville.batis)
var toits: Array = []                # [{sp, seuil, base, variante, pose, decalage (celui de l'image d'origine)}]


func _init(v) -> void:
	ville = v


## Recense les bâtiments qui peuvent porter une antenne (une fois, puis quand la ville a de nouveaux dessins).
func _recenser() -> void:
	var n: int = ville.batis             # 0.16a1 : pas le nombre d'objets, qui bouge à chaque voiture
	if n == _vus:
		return
	_vus = n
	var connus := {}
	for t in toits:
		if is_instance_valid(t["sp"]):
			connus[t["sp"].get_instance_id()] = true
	toits = toits.filter(func(t): return is_instance_valid(t["sp"]))
	for sp in ville.objets.get_children():
		if not (sp is Sprite2D) or sp.texture == null or connus.has(sp.get_instance_id()):
			continue
		var chemin: String = sp.texture.resource_path
		if not chemin.begins_with(SOURCE):
			continue
		var variante: String = VARIANTE + chemin.get_file()
		if not ResourceLoader.exists(variante):
			continue
		# l'ordre d'équipement : un tirage qui ne dépend que de l'endroit
		var h := int(absf(sp.position.x) * 3.0 + absf(sp.position.y) * 11.0) * 2654435761
		toits.append({"sp": sp, "seuil": float(posmod(h, 10007)) / 10007.0, "base": chemin, "variante": variante, "pose": false, "decalage": sp.offset})


## Met les toits à la date : `p` est la part de toits équipés (0 à 1).
func regler(p: float) -> void:
	_recenser()
	if absf(p - part) < 0.0005 and toits.size() == _regles:
		return
	part = p
	_regles = toits.size()
	for t in toits:
		if not is_instance_valid(t["sp"]):     # 0.17a1 : une maison repartie avec son îlot (« La ville au fil des ans »)
			continue
		var sp: Sprite2D = t["sp"]
		if sp.texture == null:
			continue
		var veut: bool = t["seuil"] < p
		if veut == t["pose"]:
			continue
		# un bâtiment en chantier, ou repris par un autre dessin : on n'y touche pas
		if sp.texture.resource_path != (t["base"] if veut else t["variante"]):
			continue
		sp.texture = load(t["variante"] if veut else t["base"])
		sp.offset = t["decalage"] - Vector2(0.0, MARGE) if veut else t["decalage"]
		if veut:
			sp.set_meta("image_loin", t["base"])          # de loin, l'atlas dessine l'image sans antenne (ville/echelles.gd)
			sp.set_meta("decalage_loin", Vector2(0.0, MARGE))
		else:
			sp.remove_meta("image_loin")
			sp.remove_meta("decalage_loin")
		t["pose"] = veut


var _regles := 0


## Nombre de toits équipés (pour les tests).
func poses() -> int:
	return toits.filter(func(t): return t["pose"]).size()
