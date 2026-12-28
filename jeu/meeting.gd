# Le meeting aérien (0.16a3, demande du joueur) : à la fin de l'été, tous les trois ou quatre ans, cinq numéros au-dessus de
# la ville — neuf avions en formation et fumées tricolores, un croisement, une boucle en solo, un losange qui tourne, une
# gerbe finale. Les appareils sont ceux de l'époque (outils/vehicules3d/avion.gd). Pur habillage. Comme le Tour, il va à son
# terme même si le mois change.
extends Node2D

const Ville = preload("res://ville/ville.gd")
const AVIONS := {"helice": "res://assets/vehicules/avion_helice.png", "fleche": "res://assets/vehicules/avion_fleche.png",
		"delta": "res://assets/vehicules/avion_delta.png"}
## Les mêmes appareils dessinés par GPT (outils/deux_roues_tour/vehicules.py), deux vues : de face, vers le bas à gauche, et
## de dos, vers le haut à droite. Plus beaux ; ils servent partout sauf au losange, où l'on tourne sous tous les angles.
const AVIONS2 := {"helice": "res://assets/vehicules/avion2_helice.png", "fleche": "res://assets/vehicules/avion2_fleche.png",
		"delta": "res://assets/vehicules/avion2_delta.png"}
const PENTE := 0.562                 # angle à l'écran d'une rue de la ville (32,2°), en radians
const CASE := 320.0
const TAILLE := 1.25                 # échelle à l'écran de la ville
const TRICOLORE := [Color("f1ece0"), Color("2f5fa8"), Color("c8322a")]
const PAS_FUMEE := 0.10
const DUREE_FUMEE := 4.5
const ENTRACTE := 3.0

## [durée en secondes, nombre d'avions, numéro]
const PROGRAMME := [[12.0, 9, "formation"], [9.0, 2, "croisement"], [13.0, 1, "boucle"], [17.0, 4, "losange"], [12.0, 9, "gerbe"]]

var annee := 0
var numero := -1                     # numéro en cours, -1 : pas de meeting
var centre := Vector2.ZERO           # dans le plan
var genre := "fleche"
var termines := 0                    # numéros joués, pour les contrôles
var _t := 0.0
var _h := 0.0
var _depuis := 0.0
var _traces: Array = []              # par avion : [[point écran, instant]]
var _tex := {}
var _etat: Array = []                # par avion : [point écran, direction dans le plan, ombre au sol (écran)]


static func appareil(an: int) -> String:
	return "helice" if an < 1954 else ("fleche" if an < 1964 else "delta")


## Les années du meeting : 1952 (la chronique), puis tous les trois ou quatre ans, jamais l'année du Tour.
static func annees(graine: int, tours: Array) -> Array:
	var out := [1952]
	var k := 0
	while out[-1] < 1972:
		var a: int = out[-1] + 3 + absi(hash([graine, "meeting", k])) % 2
		if tours.has(a):
			a += 1
		out.append(a)
		k += 1
	return out


func actif() -> bool:
	return numero >= 0


func lancer(an: int, ou: Vector2) -> void:
	annee = an
	centre = ou
	genre = appareil(an)
	z_index = 40
	visible = true
	_commencer(0)


func arreter() -> void:
	numero = -1
	_traces.clear()
	_etat.clear()
	visible = false


func _commencer(k: int) -> void:
	numero = k
	_t = -ENTRACTE
	_depuis = 0.0


func avancer(delta: float) -> void:
	if numero < 0:
		return
	_h += delta
	_t += delta
	var pr: Array = PROGRAMME[numero]
	var n: int = pr[1]
	for k in _traces.size():
		while not _traces[k][1].is_empty() and _h - float(_traces[k][1][0][1]) > DUREE_FUMEE:
			_traces[k][1].pop_front()
	_traces = _traces.filter(func(x): return x[2] == numero or not x[1].is_empty())
	_etat.clear()
	if _t >= 0.0 and _t < float(pr[0]):
		if _traces.is_empty() or _traces[-1][2] != numero:
			for k in n:
				_traces.append([_couleur(String(pr[2]), k), [], numero])
		_depuis += delta
		var fume := _depuis >= PAS_FUMEE
		if fume:
			_depuis = 0.0
		var base := _traces.size() - n
		for k in n:
			var f := _t / float(pr[0])
			var a := _position(String(pr[2]), k, f)
			var b := _position(String(pr[2]), k, f + 0.004)
			var pa := Ville.ecran(a.x, a.y) - Vector2(0, a.z)
			var pb := Ville.ecran(b.x, b.y) - Vector2(0, b.z)
			var d := Ville.plan(pb - pa)                      # la montée se lit comme un éloignement : c'est ce que voit l'œil
			_etat.append([pa, d, Ville.ecran(a.x, a.y)])
			if fume:
				_traces[base + k][1].append([pa, _h])
	elif _t >= float(pr[0]):
		termines += 1
		if numero + 1 < PROGRAMME.size():
			_commencer(numero + 1)
		elif _t > float(pr[0]) + DUREE_FUMEE:
			arreter()
			return
		else:
			termines -= 1
	queue_redraw()


func _couleur(num: String, k: int) -> Color:
	match num:
		"formation": return TRICOLORE[[0, 1, 2, 1, 2, 1, 2, 0, 0][k]]
		"losange": return TRICOLORE[[0, 1, 2, 0][k]]
		"gerbe": return TRICOLORE[k % 3]
	return TRICOLORE[0]


## Place de l'avion k dans le plan (x = u, y = v) et son altitude (z, en pixels), à la part f du numéro.
func _position(num: String, k: int, f: float) -> Vector3:
	var rang := int((k + 1) / 2)
	var cote := 0.0 if k == 0 else (1.0 if k % 2 == 1 else -1.0)
	match num:
		"formation":
			var d := Vector2(0, 1)
			var p := centre + d * lerpf(-7.5, 8.5, f) - d * 0.46 * rang + Vector2(-d.y, d.x) * 0.46 * rang * cote
			return Vector3(p.x, p.y, 330.0)
		"croisement":
			var d := Vector2(1, 0) * (1.0 if k == 0 else -1.0)
			var p := centre + d * lerpf(-6.5, 6.5, f) + Vector2(-d.y, d.x) * 0.22
			return Vector3(p.x, p.y, 240.0 + 40.0 * k)
		"boucle":
			var d := Vector2(0.72, -0.70).normalized()        # de gauche à droite de l'écran : la boucle se voit de profil
			var av := 0.30
			var ap := 0.72
			if f < av or f > ap:
				var x := lerpf(-6.0, 0.0, f / av) if f < av else lerpf(0.0, 6.5, (f - ap) / (1.0 - ap))
				var p := centre + d * x
				return Vector3(p.x, p.y, 230.0)
			var th := TAU * (f - av) / (ap - av)
			var p := centre + d * 0.72 * sin(th)
			return Vector3(p.x, p.y, 230.0 + 350.0 * (1.0 - cos(th)))
		"losange":
			var th := -PI * 0.75 + TAU * 1.35 * f
			var r := 2.3 + 5.0 * pow(absf(2.0 * f - 1.0), 6.0)
			var ec: Array = [[0.0, 0.0], [0.40, 0.34], [0.40, -0.34], [0.80, 0.0]][k]
			th -= float(ec[0]) / r
			var p := centre + Vector2(cos(th), sin(th)) * (r + float(ec[1]))
			return Vector3(p.x, p.y, 300.0)
		_:                                                    # la gerbe : ensemble, puis chacun de son côté
			var d := Vector2(0, -1)
			var s := lerpf(-6.5, 7.5, f)
			var angle := 0.0
			var reste := maxf(0.0, s)
			if s > 0.0:
				angle = cote * rang * 0.26
			var p := centre + d * minf(s, 0.0) - d * 0.44 * rang * (1.0 - smoothstep(0.0, 2.0, s)) + Vector2(-d.y, d.x) * 0.44 * rang * cote
			p += d.rotated(angle) * reste
			return Vector3(p.x, p.y, 310.0 + 26.0 * reste)


func _draw() -> void:
	for x in _traces:
		_fumee(self, x[1], x[0], _h, DUREE_FUMEE)
	if numero < 0:
		return
	var num: String = PROGRAMME[numero][2]
	var g := "helice" if num == "boucle" else genre
	var tournant := num == "losange"
	var cle := g + ("3" if tournant else "2")
	if not _tex.has(cle):
		_tex[cle] = load((AVIONS if tournant else AVIONS2)[g])
	var tex: Texture2D = _tex[cle]
	for e in _etat:                                            # l'ombre court sur les toits
		if tournant:
			dessiner_avion(self, tex, e[2], e[1], TAILLE * 0.8, Color(0, 0, 0, 0.16))
		elif num != "boucle":
			dessiner_avion2(self, tex, e[2], e[1], TAILLE * 0.6, Color(0, 0, 0, 0.16))
	for e in _etat:
		if tournant:
			dessiner_avion(self, tex, e[0], e[1], TAILLE)
		else:
			dessiner_avion2(self, tex, e[0], e[1], TAILLE * 0.85, Color.WHITE, num == "boucle")


## Un avion à deux vues, tourné vers d (dans le plan). La vue la plus proche, à peine inclinée. voltige : une seule vue,
## qui tourne avec lui (au sommet de la boucle, il est sur le dos).
static func dessiner_avion2(sur: CanvasItem, tex: Texture2D, p: Vector2, d: Vector2, taille: float, teinte := Color.WHITE, voltige := false) -> void:
	var e := Ville.ecran(d.x, d.y)
	var angle := atan2(e.y, e.x)
	var dos := e.y < 0.0 and not voltige
	var droite := e.x > 0.0 or voltige
	var base: float = (-PENTE if droite else PENTE - PI) if dos else (PENTE if droite else PI - PENTE)
	var c := Vector2(tex.get_width() / 2.0, tex.get_height())
	# vue 0 : vers le bas à gauche ; vue 1 : vers le haut à droite ; les deux autres caps par symétrie
	var miroir := -1.0 if droite != dos else 1.0
	sur.draw_set_transform(p, angle_difference(base, angle), Vector2(miroir, 1.0) * taille)
	sur.draw_texture_rect_region(tex, Rect2(-c / 2.0, c), Rect2(Vector2(c.x if dos else 0.0, 0.0), c), teinte)
	sur.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


## Un avion de la planche (16 directions), tourné vers d (dans le plan), centré en p.
static func dessiner_avion(sur: CanvasItem, tex: Texture2D, p: Vector2, d: Vector2, taille: float, teinte := Color.WHITE) -> void:
	var k := posmod(int(round(atan2(d.y, d.x) / (TAU / 16.0))), 16)
	var c := Vector2.ONE * CASE
	sur.draw_texture_rect_region(tex, Rect2(p - c * taille / 2.0, c * taille), Rect2(Vector2(k % 4, k / 4) * CASE, c), teinte)


## Une traînée : un ruban qui s'élargit et pâlit.
static func _fumee(sur: CanvasItem, pts: Array, c: Color, h: float, duree: float) -> void:
	if pts.size() < 2:
		return
	for i in range(1, pts.size()):                             # par tronçons : une boucle se croise elle-même
		var a: Vector2 = pts[i - 1][0]
		var b: Vector2 = pts[i][0]
		if a.distance_squared_to(b) < 1.0:
			continue
		var n := (b - a).normalized().orthogonal()
		var av: Vector2 = (a - (pts[i - 2][0] as Vector2)).normalized().orthogonal() if i > 1 else n
		var ea := h - float(pts[i - 1][1])
		var eb := h - float(pts[i][1])
		var la := 11.0 + ea * 10.0
		var lb := 11.0 + eb * 10.0
		var ca := Color(c, clampf(0.72 * (1.0 - ea / duree), 0.0, 0.72))
		var cb := Color(c, clampf(0.72 * (1.0 - eb / duree), 0.0, 0.72))
		sur.draw_primitive(PackedVector2Array([a + av * la, b + n * lb, b - n * lb, a - av * la]), PackedColorArray([ca, cb, cb, ca]), PackedVector2Array())
