# Le passage à niveau (0.11a5) : là où la voie ferrée coupe une rue, deux barrières rouges et blanches s'abaissent à
# l'approche du train et se relèvent derrière lui. Voitures et passants attendent (jeu/circulation.gd, jeu/pietons.gd).
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const RETRAIT := 0.15                # des barrières à l'axe de la voie, en côtés d'îlot
const APPROCHE := 1.5                # le train ferme le passage à cette distance (deux à trois secondes)
const DUREE := 1.4                   # secondes pour abaisser ou relever les barrières

var lieu := Vector2.ZERO             # le croisement, dans le plan de la ville
var s_voie := 0.0                    # sa distance à la gare le long de la voie
var existe := false
var ferme := false                   # dès que les barrières commencent à descendre
var baisse := 0.0                    # 0 : levées ; 1 : baissées
var fermetures := 0                  # pour les contrôles
var barrieres: Array = []


func _init(ville: Ville, train) -> void:
	if train == null or train.rail.size() < 2:
		return
	for vo in ville.voies:
		if ville.aretes_remplacees.has(ville.cle_arete(vo["a"], vo["b"])):
			continue
		var a := Ville.noeud(vo["a"])
		var b := Ville.noeud(vo["b"])
		if absf(a.x - b.x) > 0.01:
			continue                         # la voie suit les rues est-ouest : elle ne coupe que les autres
		for k in range(1, train.rail.size()):
			var x = Geometry2D.segment_intersects_segment(a, b, train.rail[k - 1], train.rail[k])
			if x != null and not existe:
				lieu = x
				s_voie = float(train.cumul[k - 1]) + train.rail[k - 1].distance_to(x)
				existe = true
				_poser(ville, Ville.voie(false, vo["a"].x))


func _poser(ville: Ville, rue: Dictionary) -> void:
	var demi: float = float(rue["chaussee"]) / 2.0 + 0.02
	var u: float = lieu.x + float(rue["decalage"])
	var sol := _Sol.new()
	sol.lieu = Vector2(u, lieu.y)
	sol.demi = demi
	ville.ombres.add_child(sol)
	for cote in [-1, 1]:
		var b := _Barriere.new()
		var v: float = lieu.y + cote * RETRAIT
		# le pivot est sur le trottoir de gauche pour l'une, de droite pour l'autre
		b.pivot = Ville.ecran(u - cote * demi, v)
		b.bout = Ville.ecran(u + cote * demi, v)
		b.position = Ville.ecran(u, v) + Vector2(0, 3)
		ville.objets.add_child(b)
		barrieres.append(b)


func avancer(delta: float, train, zoom: float) -> void:
	if not existe:
		return
	var long: float = train.longueur_rame()
	var veut := false
	match train.etat:
		"arrivee":                       # l'avant descend vers la gare, la queue suit vers la campagne
			veut = train.tete - s_voie < APPROCHE and train.tete + long > s_voie - 0.2
		"a_quai":
			veut = train._sortant and train._minuteur < 4.0
		"depart":
			veut = train.tete - long < s_voie + 0.2
	if veut and not ferme:
		fermetures += 1
	ferme = veut
	baisse = move_toward(baisse, 1.0 if ferme else 0.0, delta / DUREE)
	for b in barrieres:
		b.visible = zoom >= 0.16
		if b.baisse != baisse:
			b.baisse = baisse
			b.queue_redraw()


## Au sol : les madriers entre les rails et les lignes d'arrêt.
class _Sol extends "res://ville/dessin_fige.gd":
	var lieu := Vector2.ZERO
	var demi := 0.14

	func _plaque(u0: float, v0: float, u1: float, v1: float, c: Color) -> void:
		_d_poly(PackedVector2Array([Ville.ecran(u0, v0), Ville.ecran(u1, v0), Ville.ecran(u1, v1), Ville.ecran(u0, v1)]), c)

	func _formes() -> void:
		for k in 6:
			var v := lieu.y - 0.045 + k * 0.0155
			if k in [1, 4]:
				continue                         # l'ornière des rails
			_plaque(lieu.x - demi, v, lieu.x + demi, v + 0.012, Color("6d5a46") if k % 2 else Color("77634d"))
		for cote in [-1, 1]:
			_plaque(lieu.x - demi + 0.02, lieu.y + cote * 0.185 - 0.006, lieu.x + demi - 0.02, lieu.y + cote * 0.185 + 0.006, Color(0.93, 0.9, 0.82, 0.8))


## Une barrière oscillante : un poteau, un contrepoids, une lisse rouge et blanche, une lanterne.
class _Barriere extends Node2D:
	var pivot := Vector2.ZERO
	var bout := Vector2.ZERO
	var baisse := 0.0

	func _draw() -> void:
		var p := pivot - position + Vector2(0, -17)
		var e := bout - pivot
		var a := (1.0 - baisse) * 1.36                 # 78 degrés levée
		var fin := p + e * cos(a) + Vector2(0, -e.length() * sin(a))
		var l := (fin - p)
		draw_line(p + Vector2(4, 18), fin + Vector2(4, 18) if baisse > 0.7 else p + Vector2(12, 18), Color(0, 0, 0, 0.22), 4.0)
		draw_rect(Rect2(p.x - 3.5, p.y - 3, 7, 21), Color("4a4a48"))
		draw_rect(Rect2(p.x - 3.5, p.y - 3, 3, 21), Color("6b6b67"))
		draw_line(p, p - l * 0.13, Color("3c3c3a"), 4.0, true)
		draw_circle(p - l * 0.13, 4.6, Color("3c3c3a"))
		var n := 8
		for k in n:
			draw_line(p + l * k / n, p + l * (k + 1) / n, Color("b3352b") if k % 2 == 0 else Color("ece5d6"), 3.6, true)
		var m := p + l * 0.55
		draw_circle(m + Vector2(0, 5), 3.4, Color("5a1712"))
		draw_circle(m + Vector2(0, 5), 2.3, Color("e0452f") if baisse > 0.05 else Color("8f2a20"))
