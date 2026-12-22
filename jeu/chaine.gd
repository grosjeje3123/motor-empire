# La chaîne de montage, en coupe : une chaîne à postes. Les voitures avancent d'un poste, s'arrêtent, et chaque
# poste fait son travail sur la voiture qui est devant lui : la presse emboutit la tôle, les soudeurs posent le
# pavillon, la peinture recouvre la caisse d'avant en arrière, le palan descend le moteur puis les roues sont
# montées, la finition pose vitres et chromes et allume les phares. La voiture finie sort à droite.
# Le rythme suit la production du trimestre ; une usine en grève ou en chantier s'y voit (chaîne ralentie,
# ouvriers absents). Pur habillage : rien ici ne touche au moteur de jeu.
extends Control

const S = preload("res://jeu/style.gd")

const POSTES := ["Emboutissage", "Soudure", "Peinture", "Moteur et roues", "Finition"]
## Profils de caisse, de l'arrière (à gauche) vers l'avant (à droite), dans un rectangle 0..1 × 0..1 (y vers le haut).
const PROFILS := {
	"berline": [[0.0, 0.0], [0.0, 0.42], [0.05, 0.50], [0.22, 0.56], [0.33, 0.95], [0.66, 0.95], [0.78, 0.58], [0.97, 0.50], [1.0, 0.38], [1.0, 0.0]],
	"break": [[0.0, 0.0], [0.0, 0.50], [0.03, 0.92], [0.64, 0.95], [0.76, 0.58], [0.97, 0.50], [1.0, 0.38], [1.0, 0.0]],
	"coupe": [[0.0, 0.0], [0.0, 0.40], [0.10, 0.50], [0.36, 0.84], [0.60, 0.84], [0.72, 0.54], [0.97, 0.46], [1.0, 0.34], [1.0, 0.0]],
	"citadine": [[0.0, 0.0], [0.0, 0.46], [0.08, 0.58], [0.26, 0.98], [0.66, 0.98], [0.80, 0.60], [0.97, 0.52], [1.0, 0.38], [1.0, 0.0]],
	"utilitaire": [[0.0, 0.0], [0.0, 1.0], [0.60, 1.0], [0.66, 0.92], [0.76, 0.58], [0.97, 0.50], [1.0, 0.38], [1.0, 0.0]],
}
## Vitres, en fractions de la longueur : [début, fin] de chaque vitre latérale.
const VITRES := {
	"berline": [[0.30, 0.47], [0.50, 0.68]],
	"break": [[0.06, 0.24], [0.27, 0.45], [0.48, 0.67]],
	"coupe": [[0.38, 0.62]],
	"citadine": [[0.28, 0.46], [0.49, 0.70]],
	"utilitaire": [[0.62, 0.70]],
}
## Longueur et hauteur de chaque type, par rapport à la berline.
const GABARIT := {"berline": Vector2(1.0, 1.0), "break": Vector2(1.06, 1.04), "coupe": Vector2(1.0, 0.86),
		"citadine": Vector2(0.78, 0.96), "utilitaire": Vector2(1.04, 1.22)}
const MOUVEMENT := 0.3             # part du cycle où la chaîne avance ; le reste, les postes travaillent
const BLEU_TRAVAIL := Color("3e5a7a")
const PEAU := Color("d2a27f")

var cadence := 1.0                 # 0 : chaîne à l'arrêt ; 1 : usine à plein
var couleur := Color("1f4f36")     # peinture de la marque
var file: Array = ["berline"]      # types de voiture qui se suivent sur la chaîne, au prorata de la production
var arret := ""                    # raison de l'arrêt, écrite sur la chaîne (« Grève », « Chantier »…)
var legende := ""                  # en haut à gauche : production du trimestre
var greve := false                 # les ouvriers ont quitté leur poste
var _t := 0.0
var _cycle := 0.0                  # nombre de cycles faits (partie entière) et avancement du cycle en cours
var sorties := 0                   # voitures sorties depuis l'ouverture de la fenêtre
## 0.11a4 (ralentissements à l'ouverture de l'usine, sur tablette) : la chaîne se redessinait en entier à chaque
## image — décor, postes, neuf voitures découpées et triangulées en GDScript. Le décor fixe est maintenant un calque
## dessiné une seule fois, et les voitures ne sont redessinées que 24 fois par seconde (12 en mode Économie).
const IMAGES_PAR_SECONDE := 24.0
const IMAGES_ECONOMIE := 12.0
var _fond: Control
var _attente := 0.0
var dessins := 0                   # nombre de dessins faits (pour les tests)


func _ready() -> void:
	custom_minimum_size.y = 250
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fond = Control.new()
	_fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fond.show_behind_parent = true
	_fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fond.draw.connect(_dessiner_fond)
	add_child(_fond)
	resized.connect(_fond.queue_redraw)


## Durée d'un cycle (avancer d'un poste, puis travailler) : plus courte quand l'usine tourne à plein.
func periode() -> float:
	return lerpf(6.0, 3.0, clampf(cadence, 0.0, 1.0))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	if cadence > 0.02:
		var avant := int(floor(_cycle))
		_cycle += delta / periode()
		sorties += int(floor(_cycle)) - avant
	_attente += delta
	var sons: Node = get_node_or_null("/root/Sons")
	var rythme := IMAGES_ECONOMIE if (sons != null and sons.economie) else IMAGES_PAR_SECONDE
	if _attente >= 1.0 / rythme:
		_attente = fmod(_attente, 1.0 / rythme)
		queue_redraw()


## Où en est le cycle : [décalage des voitures depuis leur poste précédent (0 à 1), avancement du travail (0 à 1)].
func phase() -> Vector2:
	var ph := fposmod(_cycle, 1.0)
	if ph < MOUVEMENT:
		return Vector2(smoothstep(0.0, 1.0, ph / MOUVEMENT), 0.0)
	return Vector2(1.0, (ph - MOUVEMENT) / (1.0 - MOUVEMENT))


func _draw() -> void:
	var w := size.x
	var h := size.y
	var police := S.police("SourceSans3", 600)
	var n := POSTES.size()
	var pas := w / float(n + 1)
	var ph := phase()
	var travaille := cadence > 0.02 and ph.x >= 1.0
	var tr := ph.y if travaille else 0.0
	dessins += 1
	var sol := h * 0.80
	var defile := ph.x if cadence > 0.02 else 0.0
	for i in int(w / 26.0) + 2:                                     # maillons : ils n'avancent qu'avec la chaîne
		var x := fposmod(i * 26.0 + (floor(_cycle) + defile) * pas, w + 26.0) - 13.0
		draw_rect(Rect2(x, sol - 7, 12, 5), Color("6b655c"))
	# les postes, derrière les voitures
	for i in n:
		_poste(i, pas * (i + 0.5), sol, tr, travaille)
	# les voitures : à l'arrêt, la voiture de rang k est au poste k ; elle a fini les postes 0 à k-1
	var base := int(floor(_cycle))
	for k in range(-1, n + 2):
		var x := pas * (k - 1 + defile + 0.5)
		var numero := base - k
		var genre: String = file[posmod(numero, file.size())] if not file.is_empty() else "berline"
		var fait := clampi(k, 0, n)
		var poste := k if travaille and k >= 0 and k < n else -1
		_voiture(genre, x, sol - 9, fait, poste, tr if poste >= 0 else 0.0, pas)
	# les ouvriers, devant
	if not greve:
		for i in n:
			_ouvriers(i, pas * (i + 0.5), sol, tr, travaille)
	else:
		_piquet(pas * 0.5, sol)
	if legende != "":
		var lw2 := police.get_string_size(legende, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_rect(Rect2(w - lw2 - 26, h * 0.20, lw2 + 18, 26), Color(0.17, 0.15, 0.13, 0.78))
		draw_string(police, Vector2(w - lw2 - 17, h * 0.20 + 18), legende, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f3e3a6"))
	if arret != "":
		var tw := police.get_string_size(arret, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(w / 2 - tw / 2 - 16, h * 0.30, tw + 32, 40), Color(0.55, 0.18, 0.18, 0.92))
		draw_string(police, Vector2(w / 2 - tw / 2, h * 0.30 + 28), arret, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f8f3e8"))


## Le décor fixe, dessiné une fois (et à chaque changement de taille) : mur, verrière en dents de scie, fenêtres
## hautes, sol, convoyeur, noms des postes.
func _dessiner_fond() -> void:
	var f := _fond
	var w := size.x
	var h := size.y
	f.draw_rect(Rect2(0, 0, w, h), Color("d9d0bd"))
	f.draw_rect(Rect2(0, 0, w, h * 0.16), Color("c7bda8"))
	for i in int(w / 120.0) + 1:
		f.draw_colored_polygon(PackedVector2Array([Vector2(i * 120.0, h * 0.16), Vector2(i * 120.0 + 84, h * 0.02), Vector2(i * 120.0 + 120, h * 0.16)]), Color("e9e4d6"))
		f.draw_line(Vector2(i * 120.0 + 84, h * 0.02), Vector2(i * 120.0 + 120, h * 0.16), Color("8d8574"), 2.0)
	for i in int(w / 160.0) + 1:
		var fx := 40.0 + i * 160.0
		f.draw_rect(Rect2(fx, h * 0.22, 70, h * 0.13), Color("bfc9c6"))
		f.draw_rect(Rect2(fx, h * 0.22, 70, h * 0.13), Color("8d8574"), false, 2.0)
		f.draw_line(Vector2(fx + 35, h * 0.22), Vector2(fx + 35, h * 0.35), Color("8d8574"), 1.5)
	var sol := h * 0.80
	f.draw_rect(Rect2(0, sol, w, h - sol), Color("8b8377"))
	for i in int(w / 60.0) + 1:                                     # dalles du sol
		f.draw_line(Vector2(i * 60.0, sol + 9), Vector2(i * 60.0 - 30, h), Color(0, 0, 0, 0.08), 1.0)
	f.draw_rect(Rect2(0, sol - 9, w, 9), Color("4b4640"))            # le convoyeur
	var police := S.police("SourceSans3", 600)
	var n := POSTES.size()
	var pas := w / float(n + 1)
	for i in n:
		var nom: String = POSTES[i]
		var lw := police.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		f.draw_string(police, Vector2(pas * (i + 0.5) - lw / 2, h - 10), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f1e9d8"))


# ----------------------------------------------------------------------------- voitures
## Polygone de la caisse d'un type, posé à (x, y) (y : le dessus du convoyeur).
func _caisse(genre: String, x: float, y: float, pas: float) -> Dictionary:
	var g: Vector2 = GABARIT.get(genre, Vector2.ONE)
	var long := minf(pas * 0.66, 200.0) * g.x
	var haut := long / g.x * 0.36 * g.y
	var garde := haut * 0.20
	var pts := PackedVector2Array()
	for p in PROFILS.get(genre, PROFILS["berline"]):
		pts.append(Vector2(x - long / 2 + p[0] * long, y - garde - p[1] * (haut - garde)))
	return {"pts": pts, "long": long, "haut": haut, "garde": garde, "x0": x - long / 2, "bas": y - garde}


## Partie d'un polygone dont x est entre a et b (ou dont y est sous `ymin` si `dessous`).
func _coupe(pts: PackedVector2Array, r: Rect2) -> Array:
	var boite := PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])
	return Geometry2D.intersect_polygons(pts, boite)


## Voiture : `fait` postes terminés ; si `poste` >= 0, la voiture est à ce poste et le travail en est à `tr`.
func _voiture(genre: String, x: float, y: float, fait: int, poste: int, tr: float, pas: float) -> void:
	var tole := Color("a7abae")
	var c := _caisse(genre, x, y, pas)
	var pts: PackedVector2Array = c["pts"]
	var long: float = c["long"]
	var haut: float = c["haut"]
	var garde: float = c["garde"]
	var x0: float = c["x0"]
	var hc := haut - garde
	var emboutie := fait >= 1 or (poste == 0 and tr > 0.42)
	var soudee := fait >= 2 or (poste == 1 and tr > 0.62)
	var peinte := fait >= 3
	var montee := fait >= 4
	var finie := fait >= 5
	if not emboutie:
		# avant la presse : une pile de tôles sur un chariot (une tôle de moins quand la presse descend)
		var nb := 4
		for i in nb:
			draw_rect(Rect2(x - 46, y - 12 - i * 5, 92, 3), Color("a9adb0"))
		draw_rect(Rect2(x - 50, y - 8, 100, 6), Color("5a554e"))
		return
	# ombre sous la caisse
	draw_colored_polygon(_ellipse(Vector2(x, y - 2), Vector2(long * 0.52, 5)), Color(0, 0, 0, 0.16))
	var mi := y - garde - hc * 0.52                                       # ceinture de caisse
	if not soudee:
		# emboutie : soubassement et flancs ; au poste de soudure, le pavillon descend puis se soude
		for morceau in _coupe(pts, Rect2(x0 - 2, mi, long + 4, y)):
			draw_colored_polygon(morceau, tole)
			draw_polyline(_ferme(morceau), Color("70757a"), 1.5, true)
		if poste == 1:
			var chute := (1.0 - smoothstep(0.0, 0.32, tr)) * hc * 0.9
			for morceau in _coupe(pts, Rect2(x0 - 2, 0, long + 4, mi - 0.0)):
				var m2 := PackedVector2Array()
				for p in morceau:
					m2.append(p + Vector2(0, -chute))
				draw_colored_polygon(m2, Color("b4b8ba"))
				draw_polyline(_ferme(m2), Color("70757a"), 1.5, true)
	else:
		var teinte := tole
		draw_colored_polygon(pts, teinte)
		if peinte or poste == 2:
			# la peinture recouvre la caisse d'arrière en avant (au poste de peinture), puis reste
			var front := 1.0 if peinte else smoothstep(0.08, 0.86, tr)
			for morceau in _coupe(pts, Rect2(x0 - 2, 0, (long + 4) * front, y + 10)):
				draw_colored_polygon(morceau, couleur)
			if not peinte and front > 0.0 and front < 1.0:
				var fx := x0 + long * front
				draw_line(Vector2(fx, y - haut - 4), Vector2(fx, y - garde), Color(couleur.r, couleur.g, couleur.b, 0.45), 6.0)
		var base_c := couleur if peinte else tole
		# bas de caisse plus sombre, reflet, contour
		for morceau in _coupe(pts, Rect2(x0 - 2, y - garde - hc * 0.22, long + 4, y)):
			draw_colored_polygon(morceau, Color(base_c.darkened(0.22), 0.55 if peinte else 0.35))
		draw_polyline(_ferme(pts), base_c.darkened(0.4), 1.5, true)
		if peinte:
			draw_line(Vector2(x0 + long * 0.08, mi - hc * 0.06), Vector2(x0 + long * 0.9, mi - hc * 0.09), couleur.lightened(0.3), 2.0, true)
		# portes et vitres (encore ouvertes : gris sombre ; vitrées à la finition)
		var vitre_posee := finie or (poste == 4 and tr > 0.25)
		for v in VITRES.get(genre, []):
			var r := Rect2(x0 + long * v[0], y - garde - hc * 0.88, long * (v[1] - v[0]), hc * 0.30)
			for morceau in _coupe(pts, r.grow(-1.5)):
				draw_colored_polygon(morceau, Color("b9cdd3") if vitre_posee else Color("3d4448"))
			if genre != "utilitaire":
				draw_line(Vector2(r.position.x - 3, mi - hc * 0.30), Vector2(r.position.x - 3, y - garde - 2), base_c.darkened(0.35), 1.2)
		if finie or (poste == 4 and tr > 0.5):                       # baguette chromée, pare-chocs
			draw_line(Vector2(x0 + long * 0.04, mi), Vector2(x0 + long * 0.96, mi), Color("dfe2e3"), 1.6, true)
			draw_rect(Rect2(x0 - 3, y - garde - 6, 9, 5), Color("d7d9da"))
			draw_rect(Rect2(x0 + long - 6, y - garde - 6, 9, 5), Color("d7d9da"))
	# passages de roue ; roues posées au poste 3, après le moteur
	var r := haut * 0.23
	var roues := [x - long * 0.30, x + long * 0.30]
	for i in 2:
		var cx: float = roues[i]
		draw_circle(Vector2(cx, y - r), r * 1.12, Color("3a3630") if soudee else Color("8f9396"))
		var posee := montee or (poste == 3 and tr > (0.62 if i == 1 else 0.78))
		if posee:
			draw_circle(Vector2(cx, y - r), r, Color("23201d"))
			draw_circle(Vector2(cx, y - r), r * 0.52, Color("d9d2bd"))
			draw_circle(Vector2(cx, y - r), r * 0.18, Color("8d8574"))
		else:
			draw_rect(Rect2(cx - 3, y - r * 1.1, 6, r * 1.1), Color("5a554e"))   # chandelle
	# le moteur, vu par le capot ouvert pendant qu'on le pose
	if poste == 3 and tr < 0.62:
		var desc := smoothstep(0.0, 0.5, tr)
		var cible := Vector2(x + long * 0.30, y - garde - hc * 0.45)
		var depart := Vector2(cible.x, y - size.y * 0.55)
		var p := depart.lerp(cible, desc)
		draw_rect(Rect2(p.x - 16, p.y - 12, 32, 22), Color("6f7478"))
		draw_rect(Rect2(p.x - 12, p.y - 18, 24, 6), Color("8a9095"))
	# phares : allumés à l'essai de fin de chaîne, et sur la voiture qui sort
	if finie or (poste == 4 and tr > 0.5):
		var allume := finie or fposmod(tr * 6.0, 1.0) < 0.6
		var phare := Vector2(x0 + long - 3, y - garde - hc * 0.42)
		draw_circle(phare, 3.4, Color("f4e7a8") if allume else Color("c9c3a8"))
		if allume and (poste == 4 or fait >= 5):
			draw_colored_polygon(PackedVector2Array([phare, phare + Vector2(46, -10), phare + Vector2(46, 12)]), Color(1.0, 0.95, 0.7, 0.18))


func _ferme(pts: PackedVector2Array) -> PackedVector2Array:
	var f := pts.duplicate()
	f.append(pts[0])
	return f


func _ellipse(c: Vector2, r: Vector2) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 16:
		var a := TAU * k / 16.0
		pts.append(c + Vector2(cos(a) * r.x, sin(a) * r.y))
	return pts


# ----------------------------------------------------------------------------- postes
## Machines d'un poste ; elles travaillent sur la voiture arrêtée devant elles (tr : avancement, 0 à 1).
func _poste(i: int, x: float, sol: float, tr: float, actif: bool) -> void:
	var acier := Color("5c6166")
	var fonce := Color("3f4347")
	var haut := sol - size.y * 0.16
	match i:
		0:
			# presse : le coulisseau descend sur la tôle, frappe, remonte
			draw_rect(Rect2(x - 66, sol - haut * 0.86, 14, haut * 0.86 - 9), acier)
			draw_rect(Rect2(x + 52, sol - haut * 0.86, 14, haut * 0.86 - 9), acier)
			draw_rect(Rect2(x - 72, sol - haut * 0.92, 144, 18), fonce)
			var bas := 0.0
			if actif:
				bas = smoothstep(0.1, 0.42, tr) * (1.0 - smoothstep(0.5, 0.85, tr))
			var course := haut * 0.34 * bas
			draw_rect(Rect2(x - 8, sol - haut * 0.80, 16, haut * 0.10 + course), Color("8a9095"))
			draw_rect(Rect2(x - 54, sol - haut * 0.70 + course, 108, 16), fonce)
			if actif and tr > 0.40 and tr < 0.52:                          # le choc
				for k in 6:
					var a := PI + PI * k / 5.0
					var c := Vector2(x, sol - haut * 0.70 + course + 18)
					draw_line(c + Vector2(cos(a), sin(a)) * 56, c + Vector2(cos(a), sin(a)) * 70, Color(0.3, 0.3, 0.3, 0.5), 2.0)
		1:
			# soudure : deux potences ; les étincelles jaillissent sur la jointure du pavillon une fois posé
			for cote in [-1.0, 1.0]:
				draw_rect(Rect2(x + cote * 76 - 5, sol - haut * 0.84, 10, haut * 0.84 - 9), acier)
				draw_line(Vector2(x + cote * 76, sol - haut * 0.80), Vector2(x + cote * 44, sol - haut * 0.62), fonce, 5.0, true)
			if actif and tr > 0.32 and tr < 0.9:
				for cote in [-1.0, 1.0]:
					var c := Vector2(x + cote * 40 + sin(_t * 3.0 + cote) * 10, sol - haut * 0.50)
					if fposmod(_t * 4.0 + cote, 1.0) < 0.7:
						draw_circle(c, 4.0 + 2.0 * absf(sin(_t * 20.0)), Color(1.0, 0.95, 0.7, 0.95))
						for k in 7:
							var a: float = _t * 11.0 + k * 0.9 + cote
							var lg := 8.0 + 14.0 * fposmod(a * 1.7, 1.0)
							draw_line(c, c + Vector2(cos(a) * lg, absf(sin(a)) * lg * 0.8), Color(1.0, 0.75, 0.28, 0.85), 1.5, true)
		2:
			# cabine de peinture : un caisson, deux pistolets qui suivent le front de peinture
			draw_rect(Rect2(x - 84, sol - haut * 0.92, 168, 12), fonce)
			draw_rect(Rect2(x - 84, sol - haut * 0.92, 8, haut * 0.92 - 9), fonce)
			draw_rect(Rect2(x + 76, sol - haut * 0.92, 8, haut * 0.92 - 9), fonce)
			var voile := 0.08 + (0.16 * sin(PI * tr) if actif else 0.0)
			draw_rect(Rect2(x - 76, sol - haut * 0.92 + 12, 152, haut * 0.92 - 21), Color(couleur.r, couleur.g, couleur.b, voile))
		3:
			# pose du moteur : un palan sur son rail, la chaîne qui descend avec le bloc
			draw_rect(Rect2(x - 84, sol - haut * 0.92, 168, 10), fonce)
			draw_rect(Rect2(x + 22, sol - haut * 0.92, 18, 14), acier)
		4:
			# finition : une rampe de lampes, plus vive pendant l'essai des phares
			draw_rect(Rect2(x - 84, sol - haut * 0.92, 168, 8), fonce)
			for k in 4:
				var lx := x - 60 + k * 40
				draw_rect(Rect2(lx - 10, sol - haut * 0.92 + 8, 20, 7), Color("f4e7a8"))
				draw_colored_polygon(PackedVector2Array([Vector2(lx - 10, sol - haut * 0.92 + 15), Vector2(lx + 10, sol - haut * 0.92 + 15), Vector2(lx + 26, sol - 9), Vector2(lx - 26, sol - 9)]), Color(1.0, 0.96, 0.75, 0.10))


# ----------------------------------------------------------------------------- ouvriers
## Un ouvrier de profil, en bleu de travail ; `bras` : angle du bras avant (0 le long du corps, PI/2 tendu
## devant) ; `masque` : visière de soudeur ou de peintre.
func _ouvrier(pied: Vector2, sens: float, bras: float, masque := false, outil := "") -> void:
	var taille := 70.0
	var hanche := pied + Vector2(0, -taille * 0.46)
	var epaule := pied + Vector2(0, -taille * 0.80)
	var tete := pied + Vector2(sens * 2, -taille * 0.91)
	draw_line(pied + Vector2(-5, 0), hanche, BLEU_TRAVAIL.darkened(0.25), 6.0, true)          # jambes
	draw_line(pied + Vector2(5, 0), hanche, BLEU_TRAVAIL.darkened(0.15), 6.0, true)
	draw_rect(Rect2(pied.x - 8, pied.y - 3, 16, 4), Color("2e2b28"))                          # sabots
	draw_line(hanche, epaule, BLEU_TRAVAIL, 15.0, true)                                        # torse
	var main := epaule + Vector2(sin(bras) * sens, cos(bras)) * taille * 0.36
	draw_line(epaule, main, BLEU_TRAVAIL.lightened(0.08), 5.0, true)                           # bras
	draw_circle(main, 3.0, PEAU)
	draw_circle(tete, 8.0, PEAU)
	draw_arc(tete + Vector2(0, -1.5), 7.4, PI, TAU, 10, Color("2f3440"), 4.0, true)            # casquette
	draw_line(tete + Vector2(sens * 2, -5.5), tete + Vector2(sens * 11, -5.5), Color("2f3440"), 2.2, true)
	if masque:
		draw_rect(Rect2(tete.x + (2 if sens > 0 else -9), tete.y - 4, 7, 9), Color("23262b"))
	match outil:
		"chalumeau":
			draw_line(main, main + Vector2(sens * 14, -3), Color("8a9095"), 3.0, true)
		"pistolet":
			draw_rect(Rect2(main.x - 4 + sens * 4, main.y - 5, 10, 7), Color("6f7478"))
		"cle":
			draw_line(main, main + Vector2(sens * 9, 6), Color("8a9095"), 2.5, true)
		"planchette":
			draw_rect(Rect2(main.x - 6, main.y - 10, 12, 15), Color("d8cdb0"))


func _ouvriers(i: int, x: float, sol: float, tr: float, actif: bool) -> void:
	var y := sol + 16
	var calme := 0.15 + 0.05 * sin(_t * 1.3 + i)
	match i:
		0:
			# le pressier à son pupitre, la main sur la commande au moment de frapper
			draw_rect(Rect2(x - 108, sol - 40, 16, 30), Color("4f5357"))
			draw_circle(Vector2(x - 100, sol - 44), 4.0, Color("b8322a"))
			_ouvrier(Vector2(x - 84, y), -1.0, (PI * 0.55 if actif and tr > 0.3 and tr < 0.5 else 0.5))
		1:
			for cote in [-1.0, 1.0]:
				var b := PI * 0.62 + 0.12 * sin(_t * 3.0 + cote) if actif and tr > 0.3 else calme
				_ouvrier(Vector2(x + cote * 66, y), -cote, b, true, "chalumeau")
		2:
			var b2 := PI * 0.5 + 0.2 * sin(_t * 2.0) if actif else calme
			_ouvrier(Vector2(x - 70 + (100.0 * smoothstep(0.08, 0.86, tr) if actif else 0.0), y + 4), 1.0, b2, true, "pistolet")
			if actif and tr > 0.08 and tr < 0.86:
				var buse := Vector2(x - 70 + 100.0 * smoothstep(0.08, 0.86, tr) + 22, y - 44)
				draw_colored_polygon(PackedVector2Array([buse, buse + Vector2(36, -22), buse + Vector2(40, 8)]), Color(couleur.r, couleur.g, couleur.b, 0.35))
		3:
			# le monteur guide le bloc, puis serre les roues
			var b3 := PI * 0.85 if actif and tr < 0.55 else (PI * 0.45 + 0.15 * sin(_t * 8.0) if actif else calme)
			_ouvrier(Vector2(x + 82, y), -1.0, b3, false, "cle")
		4:
			# le contrôleur passe la voiture en revue
			var b4 := PI * 0.35 if actif else calme
			_ouvrier(Vector2(x + 84 - (30.0 * tr if actif else 0.0), y), -1.0, b4, false, "planchette")


## Grève : les postes sont vides, les ouvriers sont rassemblés au bout de la chaîne avec une pancarte.
func _piquet(x: float, sol: float) -> void:
	for k in 5:
		_ouvrier(Vector2(x - 40 + k * 22, sol + 16 + (k % 2) * 3), 1.0 if k % 2 == 0 else -1.0, 0.2)
	var p := Vector2(x + 10, sol - 70)
	draw_line(p + Vector2(0, 56), p + Vector2(0, 0), Color("5a4632"), 3.0)
	draw_rect(Rect2(p.x - 34, p.y - 18, 68, 26), Color("ece6d6"))
	draw_line(Vector2(p.x - 26, p.y - 8), Vector2(p.x + 24, p.y - 8), Color("9c3228"), 2.6)
	draw_line(Vector2(p.x - 26, p.y), Vector2(p.x + 14, p.y), Color("9c3228"), 2.6)
