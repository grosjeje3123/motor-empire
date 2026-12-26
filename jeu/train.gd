# Le train (0.9a9) : sur la voie ferrée qui va de la gare au bord de la carte, un train à vapeur arrive, locomotive en
# tête, et s'arrête à quai ; un peu plus tard, un autre repart vers la campagne. Une rame : la locomotive, son
# tender et deux voitures vertes. Fumée au départ. Pur habillage.
# 0.10a20 : la rame est faite des images de GPT (une 141 R, son tender, des voitures SNCF vertes ; découpées par
# outils/vehicules/decouper.py), vues de l'avant quand elle descend vers la gare, de l'arrière quand elle remonte.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const ECHELLE := 0.7                 # des images à l'écran (même échelle pour toute la rame)
# longueurs sur la voie, tampons compris, en côtés d'îlot : l'étendue de l'image le long de l'axe (406 px × 0,7 / 405
# pour la locomotive) moins la largeur du véhicule, qui l'allonge à l'écran (3 m pour 24, 11 et 23 m)
const LONG_LOCO := 0.62
const LONG_TENDER := 0.31
const LONG_VOITURE := 0.56
## Images (outils/vehicules/reperes.json) : ancre = milieu de la voie sous le véhicule ; cheminée pour la fumée.
const IMAGES := {
	"loco_av": [Vector2(184.6, 214.6), Vector2(261.0, 142.8)], "loco_ar": [Vector2(179.2, 199.0), Vector2(75.0, 7.2)],
	"tender_av": [Vector2(109.6, 146.0)], "tender_ar": [Vector2(105.2, 140.3)],
	"voiture_av": [Vector2(167.5, 186.5)], "voiture_ar": [Vector2(165.0, 182.5)],
}
const JEU := 0.004                   # entre deux véhicules (tampons contre tampons)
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
	_Vehicule.charger()
	for k in 4:                          # 0.11a5 : deux voitures et non trois, sinon la rame à quai barrait le boulevard
		var v := _Vehicule.new()
		v.genre = ["loco", "tender", "voiture", "voiture"][k]
		v.dernier = k == 3
		v.visible = false
		ville.objets.add_child(v)
		vehicules.append(v)


func longueur_rame() -> float:
	return LONG_LOCO + LONG_TENDER + 2 * LONG_VOITURE + 3 * JEU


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
	var longs := [LONG_LOCO, LONG_TENDER, LONG_VOITURE, LONG_VOITURE]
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
		v.regler_image()
		if v.fumee:
			v.queue_redraw()


## Un véhicule de la rame : son image (vue de l'avant ou de l'arrière, retournée selon le sens de la voie) et, pour
## la locomotive, le panache de fumée dessiné par-dessus.
class _Vehicule extends Node2D:
	var genre := "voiture"
	var dernier := false             # la dernière voiture montre ses feux rouges quand le train s'éloigne
	var avant := Vector2(1, 0)       # direction de marche, à l'écran
	var longueur := 0.3
	var fumee := false
	var effort := 0.0
	var t := 0.0
	var _sp: Sprite2D
	var _cle := ""
	var _cheminee := Vector2.ZERO    # à l'écran, depuis le milieu du véhicule

	func _ready() -> void:
		_sp = Sprite2D.new()
		_sp.centered = false
		_sp.show_behind_parent = true        # la fumée (dessinée par le nœud) passe devant
		_sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		add_child(_sp)

	static var _images := {}             # 0.16a1 : gardées en mémoire ; relues du disque, elles bloquaient une image à chaque départ

	static func charger() -> void:
		for nom in IMAGES:
			if not _images.has(nom):
				_images[nom] = load("res://assets/vehicules/train_%s.png" % nom)

	func regler_image() -> void:
		var vers_nous := avant.y > 0.0                       # il descend vers la gare : on le voit de l'avant
		var vue := "av" if vers_nous or (genre == "voiture" and not dernier) else "ar"
		if genre == "tender" or genre == "loco":
			vue = "av" if vers_nous else "ar"
		# les images vont vers le bas à droite (avant) ou le haut à gauche (arrière) : sinon, en miroir
		var miroir := (avant.x < 0.0) if vers_nous else (avant.x > 0.0)
		var cle := "%s_%s_%s" % [genre, vue, miroir]
		if cle == _cle:
			return
		_cle = cle
		var nom := "%s_%s" % [genre, vue]
		var rep: Array = IMAGES[nom]
		_sp.texture = _images[nom]
		_sp.offset = -rep[0]
		_sp.scale = Vector2(-ECHELLE if miroir else ECHELLE, ECHELLE)
		if rep.size() > 1:
			_cheminee = (rep[1] - rep[0]) * ECHELLE * Vector2(-1 if miroir else 1, 1)
		queue_redraw()

	func _draw() -> void:
		if not fumee or genre != "loco":
			return
		var ch := _cheminee
		for k in 7:                            # le panache : des bouffées qui montent, grossissent et pâlissent
			var age := fposmod(t * (0.6 + effort) + k / 7.0, 1.0)
			var p := ch + Vector2(0, -6) - avant * age * 60.0 * (0.4 + effort) + Vector2(0, -age * 90.0)
			draw_circle(p, 7.0 + age * 22.0, Color(0.88, 0.88, 0.86, 0.55 * (1.0 - age)))
