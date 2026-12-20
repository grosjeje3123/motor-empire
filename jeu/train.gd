# Le train (0.9a9) : sur la voie ferrée qui va de la gare au bord de la carte, un train à vapeur arrive, locomotive en
# tête, et s'arrête à quai ; un peu plus tard, un autre repart vers la campagne. Une rame : la locomotive, son
# tender et trois voitures vertes. Fumée au départ. Pur habillage.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const LONG_LOCO := 0.26
const LONG_TENDER := 0.13
const LONG_VOITURE := 0.30
const JEU := 0.018                   # entre deux véhicules
const VMAX := 0.55                   # côtés d'îlot par seconde
const ACCEL := 0.18
const ZOOM_MINI := 0.1

var rail := PackedVector2Array()     # de la gare (indice 0) au bord de la carte
var cumul: Array = []                # distance depuis la gare de chaque point
var longueur := 0.0
var vehicules: Array = []            # nœuds à l'écran, locomotive d'abord
var etat := "attente"                # "arrivee", "a_quai", "depart", "attente"
var tete := 0.0                      # distance de l'avant du train à la gare
var vitesse := 0.0
var passages := 0                    # trains partis (contrôles)
var _minuteur := 4.0
var _sortant := false                # la locomotive regarde vers la campagne


func _init(ville: Ville) -> void:
	rail = ville.rail
	if rail.size() < 2:
		return
	cumul = [0.0]
	for k in range(1, rail.size()):
		cumul.append(cumul[-1] + rail[k - 1].distance_to(rail[k]))
	longueur = cumul[-1]
	for k in 5:
		var v := _Vehicule.new()
		v.genre = ["loco", "tender", "voiture", "voiture", "voiture"][k]
		v.visible = false
		ville.objets.add_child(v)
		vehicules.append(v)


func longueur_rame() -> float:
	return LONG_LOCO + LONG_TENDER + 3 * LONG_VOITURE + 4 * JEU


## Point et direction de la voie à la distance s de la gare.
func _sur_voie(s: float) -> Array:
	s = clampf(s, 0.0, longueur)
	var k := 1
	while k < cumul.size() - 1 and cumul[k] < s:
		k += 1
	var a: Vector2 = rail[k - 1]
	var b: Vector2 = rail[k]
	var l: float = cumul[k] - cumul[k - 1]
	var t: float = (s - float(cumul[k - 1])) / l if l > 0.0 else 0.0
	return [a.lerp(b, t), (b - a).normalized()]


func avancer(delta: float, zoom: float) -> void:
	if longueur <= 0.0:
		return
	var quai := 0.08                                     # l'avant du train à l'arrêt, au fond de la cour
	var dehors := longueur + 0.2
	match etat:
		"attente":
			_minuteur -= delta
			if _minuteur <= 0.0:
				if _sortant:
					# un train prêt à partir apparaît à quai, locomotive vers la campagne
					etat = "a_quai"
					tete = quai + longueur_rame()
					_minuteur = 9.0
				else:
					etat = "arrivee"
					tete = dehors + longueur_rame()
					vitesse = VMAX
		"arrivee":
			# il ralentit sur la fin, pour s'arrêter l'avant au quai
			var reste := tete - quai
			vitesse = minf(VMAX, maxf(0.06, sqrt(2.0 * ACCEL * maxf(reste, 0.0))))
			tete -= vitesse * delta
			if tete <= quai:
				tete = quai
				vitesse = 0.0
				etat = "a_quai"
				_minuteur = 14.0
		"a_quai":
			_minuteur -= delta
			if _minuteur <= 0.0:
				if _sortant:
					etat = "depart"
				else:
					# le train arrivé reste en gare ; il disparaît, un autre partira tout à l'heure
					etat = "attente"
					_sortant = true
					_minuteur = 3.0
		"depart":
			vitesse = minf(VMAX, vitesse + ACCEL * delta)
			tete += vitesse * delta
			if tete - longueur_rame() > dehors:
				etat = "attente"
				_sortant = false
				passages += 1
				_minuteur = 30.0
	_placer(zoom)


func _placer(zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI and etat != "attente"
	# `tete` : distance à la gare de l'avant de la locomotive. En arrivée, la rame s'étend derrière elle vers la
	# campagne ; au départ, derrière elle vers la gare.
	var sens := 1.0 if _sortant else -1.0                # sens de marche le long de la voie (+ : vers la campagne)
	var longs := [LONG_LOCO, LONG_TENDER, LONG_VOITURE, LONG_VOITURE, LONG_VOITURE]
	var arriere := tete                                  # avant du véhicule courant
	for k in vehicules.size():
		var v = vehicules[k]
		var l: float = longs[k]
		var centre := arriere - sens * l / 2.0
		arriere -= sens * (l + JEU)
		var p: Array = _sur_voie(centre)
		v.visible = voir and centre <= longueur + 0.1 and centre >= 0.0
		v.position = Ville.ecran(p[0].x, p[0].y)
		var d: Vector2 = p[1] * sens
		v.avant = (Ville.ecran(d.x, d.y)).normalized()
		v.longueur = l
		v.fumee = k == 0
		v.effort = clampf(vitesse / VMAX, 0.0, 1.0) if etat == "depart" else 0.25
		v.t += 0.016
		v.queue_redraw()


## Un véhicule de la rame, en volume simple vu en perspective : une caisse posée sur la voie, son toit, ses fenêtres.
class _Vehicule extends Node2D:
	var genre := "voiture"
	var avant := Vector2(1, 0)       # direction de marche, à l'écran
	var longueur := 0.3
	var fumee := false
	var effort := 0.0
	var t := 0.0

	func _draw() -> void:
		var L := longueur * 685.0 / 2.0 * 1.15        # demi-longueur en pixels, environ
		var dir := avant
		if dir.y < 0:
			dir = -dir
		var lat := Vector2(-0.82, 0.57) * 22.0         # demi-largeur, en travers de la voie
		var h := 52.0 if genre != "tender" else 40.0
		var couleur: Color = {"loco": Color("2a2725"), "tender": Color("2f2c29"), "voiture": Color("3d5f48")}[genre]
		var a := -dir * L
		var b := dir * L
		# ombre, puis flanc, puis toit
		draw_colored_polygon(PackedVector2Array([a + lat, b + lat, b - lat, a - lat]), Color(0, 0, 0, 0.2))
		var bas := PackedVector2Array([a + lat, b + lat, b + lat + Vector2(0, -h), a + lat + Vector2(0, -h)])
		draw_colored_polygon(bas, couleur)
		var toit := PackedVector2Array([a + lat + Vector2(0, -h), b + lat + Vector2(0, -h), b - lat + Vector2(0, -h), a - lat + Vector2(0, -h)])
		draw_colored_polygon(toit, couleur.lightened(0.18) if genre != "loco" else Color("3a3632"))
		draw_polyline(PackedVector2Array([bas[0], bas[1], bas[2], bas[3], bas[0]]), Color(0, 0, 0, 0.35), 1.2, true)
		match genre:
			"voiture":
				for k in 6:                                # la rangée de fenêtres
					var f := -0.8 + k * 0.32
					var c := dir * L * f + lat + Vector2(0, -h * 0.62)
					draw_colored_polygon(PackedVector2Array([c, c + dir * L * 0.2, c + dir * L * 0.2 + Vector2(0, -h * 0.22), c + Vector2(0, -h * 0.22)]), Color("c9d6d3"))
				draw_line(a + lat + Vector2(0, -h * 0.3), b + lat + Vector2(0, -h * 0.3), Color("e2b23a"), 1.5, true)
			"loco":
				# la chaudière (un cylindre couché, vu de biais), la cheminée, la cabine à l'arrière, les roues rouges
				var av := avant * L * 0.9
				var ch := av * 0.55 + Vector2(0, -h - 10)
				draw_line(-avant * L * 0.3 + Vector2(0, -h - 4), av + Vector2(0, -h - 4), Color("1c1a19"), 22.0, true)
				draw_rect(Rect2(ch.x - 5, ch.y - 16, 10, 16), Color("1c1a19"))
				var cab := -avant * L * 0.65 + lat
				draw_colored_polygon(PackedVector2Array([cab + Vector2(0, -h), cab + Vector2(0, -h - 24), cab + avant * 26 + Vector2(0, -h - 24), cab + avant * 26 + Vector2(0, -h)]), Color("1f1d1b"))
				for k in 3:
					draw_circle(lat + dir * L * (-0.5 + k * 0.45) + Vector2(0, -8), 9.0, Color("8c2a20"))
				if fumee:
					for k in 7:                            # le panache : des bouffées qui montent, grossissent et pâlissent
						var age := fposmod(t * (0.6 + effort) + k / 7.0, 1.0)
						var p := ch + Vector2(0, -16) - avant * age * 60.0 * (0.4 + effort) + Vector2(0, -age * 90.0)
						draw_circle(p, 7.0 + age * 22.0, Color(0.88, 0.88, 0.86, 0.55 * (1.0 - age)))
