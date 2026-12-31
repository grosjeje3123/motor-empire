# 0.10a12 : les coups bas (règles 0.9, moteur/coups.gd) se voient en ville. Une usine sabotée ce trimestre ou le
# précédent brûle encore : flammes et fumée noire au-dessus d'un de ses bâtiments, des ouvriers qui regardent. Un
# concurrent qui espionne le joueur (espionnage réussi, valable un an) a son homme en imperméable devant le grillage
# du circuit d'essai, qui photographie les prototypes (un éclair de flash de temps en temps). Pure affaire d'image.
extends Node2D

const Ville = preload("res://ville/ville.gd")
const P = preload("res://jeu/pietons.gd")

var ville: Ville
var _t := 0.0
var _attente := 0.0
var _feux: Array = []              # [{"sp": Sprite2D du bâtiment, "nom": entreprise}]
var _temoins: Array = []           # ouvriers qui regardent l'incendie
var espion: Sprite2D               # l'homme du concurrent devant le circuit (null s'il n'y en a pas)
var _flash := 0.0
var _cle := ""


func _init(v: Ville) -> void:
	ville = v
	z_index = 0          # 0.10a23 : au niveau 2, le dessin passait par-dessus les fenêtres
	ville.add_child(self)


func _regler() -> void:
	var feux := []
	var espionne_par := ""
	if Jeu.en_cours() and Jeu.fondee() and Jeu.world != null:
		var w = Jeu.world
		for usage in Ville.USAGES_USINE:
			var c = Jeu.entreprise_usine(usage)
			if c != null and not c.bankrupt and c.sabotage_t >= 0 and w.t - c.sabotage_t <= 1 and ville.usines.has(usage):
				var best: Sprite2D = null
				for m in ville.usines[usage]:
					var sp: Sprite2D = m[0]
					if is_instance_valid(sp) and sp.visible and sp.modulate.a > 0.5 and sp.texture != null \
							and not sp.texture.resource_path.ends_with("/cheminee.png") \
							and (best == null or sp.get_rect().size.x * sp.scale.x > best.get_rect().size.x * best.scale.x):
						best = sp
				if best != null:
					feux.append({"sp": best, "nom": c.name})
		for c in w.active():
			if c != Jeu.joueur and int(c.espions.get(Jeu.joueur.name, -1)) > w.t:
				espionne_par = c.name
	var cle := ",".join(feux.map(func(f): return f["nom"])) + "|" + espionne_par
	if cle == _cle:
		return
	_cle = cle
	_feux = feux
	for t in _temoins:
		if is_instance_valid(t):
			t.queue_free()
	_temoins.clear()
	for f in _feux:
		var sp: Sprite2D = f["sp"]
		for k in 4:
			var o := _silhouette(["ouvrier", "homme_brun", "ouvrier", "homme_beret"][k])
			o.position = sp.position + Vector2(-60 + k * 38, 26 + (k % 2) * 12)
			o.frame = 3 * 8                   # tournés vers le haut de l'écran : vers le feu
			_temoins.append(o)
	if is_instance_valid(espion):
		espion.queue_free()
	espion = null
	if espionne_par != "" and not ville.circuit.is_empty():
		var g: Array = ville.circuit["grille"]
		# devant le grillage, au milieu du côté qui longe la grande ligne droite opposée aux tribunes
		var a: Vector2 = g[0]
		var b: Vector2 = g[1]
		var mil := a.lerp(b, 0.45)
		var centre: Vector2 = Rect2(ville.circuit["rect"]).get_center()
		var dehors := (mil - centre)
		dehors = Vector2(signf(dehors.x), 0.0) if absf(a.x - b.x) < 0.01 else Vector2(0.0, signf(dehors.y))
		var p := mil + dehors * 0.09
		espion = _silhouette("homme_gris")
		espion.position = Ville.ecran(p.x, p.y)
		espion.frame = posmod(int(round(atan2(-dehors.y, -dehors.x) / (PI / 4.0))), 8) * 8
		espion.set_meta("fiche", "Un homme en imperméable photographie vos essais : %s vous espionne" % espionne_par)
		espion.set_meta("p", p)


func _silhouette(nom: String) -> Sprite2D:
	var sp := Sprite2D.new()
	sp.texture = load("res://assets/pietons/%s.png" % nom)
	sp.hframes = 8
	sp.vframes = 8
	sp.centered = false
	sp.offset = -P.PIED
	sp.scale = Vector2.ONE * P.ECHELLE
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	ville.objets.add_child(sp)
	return sp


func avancer(delta: float, zoom: float) -> void:
	_t += delta
	_attente -= delta
	if _attente <= 0.0:
		_attente = 1.0
		_regler()
	if espion != null:
		_flash -= delta
		if _flash < -3.5 - fposmod(_t * 7.3, 2.5):
			_flash = 0.12                    # clic : un éclair de flash
	visible = zoom >= 0.1
	if visible and (not _feux.is_empty() or espion != null):
		queue_redraw()


## Sprites qu'on peut toucher pour savoir ce qu'ils font (jeu/carte.gd, cliquer).
func fiches() -> Array:
	return [espion] if espion != null else []


func _draw() -> void:
	for f in _feux:
		if not is_instance_valid(f["sp"]):
			continue
		var sp: Sprite2D = f["sp"]
		var r := sp.get_rect()
		var toit := sp.position + (r.position + r.size * Vector2(0.45, 0.32)) * sp.scale
		var e: float = sp.scale.x * 1.6
		# flammes : flammèches qui montent, pâlissent et s'éteignent (cœur jaune, bord orangé), lueur dessous
		draw_set_transform(toit, 0.0, Vector2(1.0, 0.45))
		draw_circle(Vector2.ZERO, 46.0 * e, Color(1.0, 0.55, 0.2, 0.16 + 0.05 * sin(_t * 9.0)))
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
		for k in 22:
			var age := fposmod(_t * 1.6 + float(k) * 0.618, 1.0)
			var x := (fposmod(k * 0.37, 1.0) - 0.5) * 44.0 * e + sin(_t * 6.0 + k) * 3.0 * e
			var c := toit + Vector2(x * (1.0 - 0.5 * age), -age * 42.0 * e)
			var rf := (7.0 + 5.0 * sin(k * 1.3)) * e * (1.0 - 0.6 * age)
			draw_circle(c, rf * 1.5, Color(0.95, 0.35, 0.08, 0.35 * (1.0 - age)))
			draw_circle(c, rf, Color(1.0, 0.72 - 0.3 * age, 0.25, 0.8 * (1.0 - age)))
		# fumée noire, épaisse, poussée par le vent
		for k in 16:
			var age := fposmod(_t * 0.22 + float(k) / 16.0, 1.0)
			var c := toit + Vector2(age * 120.0, -30.0 - age * 300.0) * e + Vector2(sin(k * 2.1) * 10.0, 0) * e
			var g := 0.12 + 0.3 * age
			draw_circle(c, (10.0 + age * 55.0) * e, Color(g, g, g, 0.7 * pow(1.0 - age, 0.7)))
	if espion != null and _flash > 0.0:
		var tete := espion.position + Vector2(0, -P.PIED.y * P.ECHELLE * 0.82)
		draw_circle(tete, 7.0, Color(1, 1, 0.95, 0.9))
		draw_circle(tete, 16.0, Color(1, 1, 0.9, 0.35))
