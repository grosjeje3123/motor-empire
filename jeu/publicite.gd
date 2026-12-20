# Les campagnes du joueur, en ville (règles 0.9g) :
#   « affiches » et « radio » : des colonnes et panneaux d'affichage à la couleur de la marque, le long des rues ;
#   « portes_ouvertes » : une guirlande de fanions et un chevalet devant la concession du quartier choisi.
# Posé une fois, montré ou retiré en fondu quand les campagnes changent. Pur habillage.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Pietons = preload("res://jeu/pietons.gd")
const Chronique = preload("res://jeu/chronique.gd")
const ZOOM_MINI := 0.14

var affiches: Node2D                 # les panneaux de toute la ville
var nb_affiches := 0
var fanions := {}                    # quartier -> groupe posé devant la concession
var signature := ""                  # campagnes montrées (pour ne refaire que si elles changent)
var _ville: Ville
var _rues: Dictionary
var _fondus := {}


func _init(ville: Ville, rues: Dictionary) -> void:
	_ville = ville
	_rues = rues


## Montre ce que les campagnes en cours demandent ; `couleur` et `lettre` : la marque du joueur.
func regler(campagnes: Array, couleur: Color, lettre: String, lots: Dictionary, hote: Node) -> void:
	var sig := JSON.stringify(campagnes.map(func(x): return [x["type"], x["cible"]])) + couleur.to_html() + lettre
	if sig == signature:
		return
	signature = sig
	var veut_affiches := campagnes.any(func(x): return x["type"] in ["affiches", "radio"])
	if affiches == null and veut_affiches:
		_poser_affiches()
	if affiches != null:
		for p in affiches.get_children():
			p.couleur = couleur
			p.lettre = lettre
			p.queue_redraw()
		_fondre("affiches", affiches, veut_affiches, hote)
	var quartiers := []
	for x in campagnes:
		if x["type"] == "portes_ouvertes" and lots.has(x["cible"]) and lots[x["cible"]] != "":
			quartiers.append(x["cible"])
	for q in quartiers:
		if not fanions.has(q):
			fanions[q] = _poser_fanions(lots[q], couleur)
	for q in fanions:
		_fondre("po_" + q, fanions[q], quartiers.has(q), hote)


func avancer(zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI
	if affiches != null:
		for p in affiches.get_children():
			p.visible = voir
	for q in fanions:
		for n in fanions[q].get_children():
			n.visible = voir


func _fondre(cle: String, n: Node2D, oui: bool, hote: Node) -> void:
	if _fondus.has(cle) and _fondus[cle].is_valid():
		_fondus[cle].kill()
	if oui:
		n.visible = true
	var f := hote.create_tween()
	f.tween_property(n, "modulate:a", 1.0 if oui else 0.0, 3.0)
	if not oui:
		f.tween_callback(func(): n.visible = false)
	_fondus[cle] = f


func _groupe() -> Node2D:
	var g := Node2D.new()
	g.y_sort_enabled = true
	g.visible = false
	g.modulate = Color(1, 1, 1, 0)
	_ville.objets.add_child(g)
	return g


## Une affiche sur deux rues de chaque quartier habité, côté trottoir, au tiers de la rue.
func _poser_affiches() -> void:
	affiches = _groupe()
	var r := RandomNumberGenerator.new()
	r.seed = 1953
	for q in _rues:
		if q == "industriel":
			continue
		var voies: Array = _rues[q]
		for k in voies.size():
			if r.randf() > 0.42:
				continue
			var a: Vector2i = voies[k]["a"]
			var b: Vector2i = voies[k]["b"]
			var p := Ville.noeud(a).lerp(Ville.noeud(b), r.randf_range(0.25, 0.75)) + Pietons.trottoir(a, b, -1 if r.randf() < 0.5 else 1) * 1.15
			var n := _Affiche.new()
			n.position = Ville.ecran(p.x, p.y)
			n.colonne = r.randf() < 0.35
			affiches.add_child(n)
			nb_affiches += 1


func _poser_fanions(lot: String, couleur: Color) -> Node2D:
	var g := _groupe()
	var a: Dictionary = _ville.parcelle(lot)
	if a.is_empty():
		return g
	var u0: float = Ville.bloc_u(a["i"])
	var u1: float = Ville.fin_u(a["i"], a["l"])
	var v: float = Ville.fin_v(a["j"], a["h"]) + 0.04
	var gl := Chronique._Guirlande.new()
	var e1 := Ville.ecran(u0 + 0.05, v)
	var e2 := Ville.ecran(u1 - 0.05, v)
	gl.position = (e1 + e2) / 2.0
	gl.a = e1 - gl.position
	gl.b = e2 - gl.position
	gl.teintes = [couleur, Color("f1ece0"), couleur.lightened(0.35)]
	g.add_child(gl)
	var ch := _Chevalet.new()
	ch.position = Ville.ecran((u0 + u1) / 2.0, v + 0.03)
	ch.couleur = couleur
	g.add_child(ch)
	return g


## Un panneau d'affichage (ou une colonne) : l'affiche à la couleur de la marque, son initiale, une voiture esquissée.
class _Affiche extends Node2D:
	var couleur := Color("1f4f36")
	var lettre := "M"
	var colonne := false

	func _draw() -> void:
		var bois := Color("4a4038")
		if colonne:
			draw_rect(Rect2(-9, -78, 18, 78), Color("3f5a48"))                    # colonne d'affichage
			draw_colored_polygon(PackedVector2Array([Vector2(-12, -78), Vector2(12, -78), Vector2(0, -92)]), Color("3f5a48"))
			draw_rect(Rect2(-8, -66, 16, 40), couleur)
			draw_string(ThemeDB.fallback_font, Vector2(-5, -42), lettre.left(1), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color("f1ece0"))
			return
		draw_line(Vector2(-18, 0), Vector2(-18, -44), bois, 3.0)
		draw_line(Vector2(18, 0), Vector2(18, -44), bois, 3.0)
		draw_rect(Rect2(-26, -84, 52, 40), Color("f1ece0"))
		draw_rect(Rect2(-24, -82, 48, 36), couleur)
		draw_rect(Rect2(-26, -84, 52, 40), Color(0.15, 0.13, 0.1, 0.8), false, 1.2)
		draw_string(ThemeDB.fallback_font, Vector2(-20, -60), lettre.left(2), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Color("f1ece0"))
		# une petite voiture de profil, en clair
		var c := Color(1, 1, 1, 0.85)
		draw_rect(Rect2(-2, -58, 22, 6), c)
		draw_rect(Rect2(3, -63, 11, 5), c)
		draw_circle(Vector2(2, -51), 2.2, c)
		draw_circle(Vector2(16, -51), 2.2, c)


## Le chevalet « Portes ouvertes » devant la concession.
class _Chevalet extends Node2D:
	var couleur := Color("1f4f36")

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(-11, 0), Vector2(-4, -30), Vector2(4, -30), Vector2(11, 0)]), Color("5a4632"))
		draw_rect(Rect2(-10, -28, 20, 18), Color("f1ece0"))
		draw_rect(Rect2(-10, -28, 20, 5), couleur)
		draw_line(Vector2(-7, -18), Vector2(7, -18), Color(0.3, 0.25, 0.2), 1.2)
		draw_line(Vector2(-7, -14), Vector2(4, -14), Color(0.3, 0.25, 0.2), 1.2)
