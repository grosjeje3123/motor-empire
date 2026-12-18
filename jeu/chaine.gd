# La chaîne de montage, en coupe : la voiture avance de poste en poste (emboutissage, soudure, peinture, moteur,
# finition), au rythme de la production du trimestre et à la couleur de la marque. Une usine en grève ou en
# chantier s'y voit : la chaîne ralentit ou s'arrête. Pur habillage : rien ici ne touche au moteur de jeu.
extends Control

const S = preload("res://jeu/style.gd")

const POSTES := ["Emboutissage", "Soudure", "Peinture", "Moteur", "Finition"]
## Profils de caisse, de l'avant (à droite) vers l'arrière, dans un rectangle 0..1 × 0..1 (y vers le haut).
const PROFILS := {
	"berline": [[0.0, 0.0], [0.0, 0.42], [0.05, 0.50], [0.22, 0.56], [0.33, 0.95], [0.66, 0.95], [0.78, 0.58], [0.97, 0.50], [1.0, 0.38], [1.0, 0.0]],
	"break": [[0.0, 0.0], [0.0, 0.50], [0.03, 0.92], [0.64, 0.95], [0.76, 0.58], [0.97, 0.50], [1.0, 0.38], [1.0, 0.0]],
	"coupe": [[0.0, 0.0], [0.0, 0.40], [0.10, 0.50], [0.36, 0.84], [0.60, 0.84], [0.72, 0.54], [0.97, 0.46], [1.0, 0.34], [1.0, 0.0]],
	"citadine": [[0.0, 0.0], [0.0, 0.46], [0.08, 0.58], [0.26, 0.98], [0.66, 0.98], [0.80, 0.60], [0.97, 0.52], [1.0, 0.38], [1.0, 0.0]],
	"utilitaire": [[0.0, 0.0], [0.0, 1.0], [0.60, 1.0], [0.66, 0.92], [0.76, 0.58], [0.97, 0.50], [1.0, 0.38], [1.0, 0.0]],
}
## Longueur et hauteur de chaque type, par rapport à la berline.
const GABARIT := {"berline": Vector2(1.0, 1.0), "break": Vector2(1.06, 1.04), "coupe": Vector2(1.0, 0.86),
		"citadine": Vector2(0.78, 0.96), "utilitaire": Vector2(1.04, 1.22)}

var cadence := 1.0                 # 0 : chaîne à l'arrêt ; 1 : usine à plein
var couleur := Color("1f4f36")     # peinture de la marque
var file: Array = ["berline"]      # types de voiture qui se suivent sur la chaîne, au prorata de la production
var arret := ""                    # raison de l'arrêt, écrite sur la chaîne (« Grève », « Chantier »…)
var _t := 0.0
var _avance := 0.0                 # position de la chaîne, en entre-postes


func _ready() -> void:
	custom_minimum_size.y = 230
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_avance += delta * 0.16 * clampf(cadence, 0.0, 1.2)
	queue_redraw()


func _draw() -> void:
	var w := size.x
	var h := size.y
	var police := S.police("Inter", 600)
	# le mur et le sol de l'atelier
	draw_rect(Rect2(0, 0, w, h), Color("d9d0bd"))
	draw_rect(Rect2(0, 0, w, h * 0.16), Color("c7bda8"))
	for i in int(w / 120.0) + 1:                                   # verrière en dents de scie
		draw_colored_polygon(PackedVector2Array([Vector2(i * 120.0, h * 0.16), Vector2(i * 120.0 + 84, h * 0.02), Vector2(i * 120.0 + 120, h * 0.16)]), Color("e9e4d6"))
		draw_line(Vector2(i * 120.0 + 84, h * 0.02), Vector2(i * 120.0 + 120, h * 0.16), Color("8d8574"), 2.0)
	var sol := h * 0.80
	draw_rect(Rect2(0, sol, w, h - sol), Color("8b8377"))
	draw_rect(Rect2(0, sol - 9, w, 9), Color("4b4640"))              # le convoyeur
	var n := POSTES.size()
	var pas := w / float(n + 1)
	var defile := fposmod(_avance, 1.0)
	for i in int(w / 26.0) + 2:                                     # maillons qui défilent
		var x := fposmod(i * 26.0 + defile * pas, w + 26.0) - 13.0
		draw_rect(Rect2(x, sol - 7, 12, 5), Color("6b655c"))
	# les postes
	for i in n:
		var x := pas * (i + 0.5)
		_poste(i, x, sol, pas)
		var nom: String = POSTES[i]
		var lw := police.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		draw_string(police, Vector2(x - lw / 2, h - 10), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f1e9d8"))
	# les voitures : une par entre-poste, chacune à l'état que lui a donné le dernier poste franchi
	var base := int(floor(_avance))
	for k in range(-1, n + 2):
		var x := (k + defile) * pas
		var numero := base - k
		var genre: String = file[posmod(numero, file.size())] if not file.is_empty() else "berline"
		var etat := clampi(int(floor((x - pas * 0.5) / pas)) + 1, 0, n)     # nombre de postes franchis
		_voiture(genre, x, sol - 9, etat, pas)
	if arret != "":
		var tw := police.get_string_size(arret, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		draw_rect(Rect2(w / 2 - tw / 2 - 16, h * 0.30, tw + 32, 40), Color(0.55, 0.18, 0.18, 0.92))
		draw_string(police, Vector2(w / 2 - tw / 2, h * 0.30 + 28), arret, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f8f3e8"))


## Voiture en cours de montage : tôle nue, caisse soudée, caisse peinte, mécanique posée, voiture finie.
func _voiture(genre: String, x: float, y: float, etat: int, pas: float) -> void:
	if etat <= 0:
		# avant la presse : une pile de tôles sur un chariot
		for i in 4:
			draw_rect(Rect2(x - 44, y - 12 - i * 5, 88, 3), Color("a9adb0"))
		draw_rect(Rect2(x - 48, y - 8, 96, 6), Color("5a554e"))
		return
	var g: Vector2 = GABARIT.get(genre, Vector2.ONE)
	var long := minf(pas * 0.62, 190.0) * g.x
	var haut := long / g.x * 0.36 * g.y
	var garde := haut * 0.20                     # hauteur sous caisse
	var pts := PackedVector2Array()
	for p in PROFILS.get(genre, PROFILS["berline"]):
		pts.append(Vector2(x - long / 2 + p[0] * long, y - garde - p[1] * (haut - garde)))
	var tole := Color("a7abae")
	var teinte := tole if etat < 3 else couleur
	if etat == 1:
		# juste emboutie : le soubassement et les flancs, pas encore de pavillon
		var bas := PackedVector2Array()
		for p in pts:
			bas.append(Vector2(p.x, maxf(p.y, y - garde - (haut - garde) * 0.5)))
		draw_colored_polygon(bas, tole)
		draw_polyline(bas, Color("70757a"), 1.5, true)
	else:
		draw_colored_polygon(pts, teinte)
		var ferme := pts.duplicate()
		ferme.append(pts[0])
		draw_polyline(ferme, teinte.darkened(0.35), 1.5, true)
		if etat >= 3:                              # reflet de la peinture fraîche
			draw_line(Vector2(x - long * 0.42, y - garde - (haut - garde) * 0.40), Vector2(x + long * 0.44, y - garde - (haut - garde) * 0.36), teinte.lightened(0.28), 2.0, true)
	# passages de roue, puis roues (posées au poste « Moteur »)
	var r := haut * 0.23
	for cx in [x - long * 0.30, x + long * 0.30]:
		draw_circle(Vector2(cx, y - r), r * 1.12, Color("3a3630") if etat >= 2 else Color("8f9396"))
		if etat >= 4:
			draw_circle(Vector2(cx, y - r), r, Color("23201d"))
			draw_circle(Vector2(cx, y - r), r * 0.52, Color("d9d2bd"))
			draw_circle(Vector2(cx, y - r), r * 0.18, Color("8d8574"))
	if etat < 4:
		# pas encore de roues : la caisse repose sur des chandelles
		for cx in [x - long * 0.30, x + long * 0.30]:
			draw_rect(Rect2(cx - 3, y - r * 1.1, 6, r * 1.1), Color("5a554e"))
	if etat >= 5 and genre != "":
		# vitres, pare-chocs et phare : la voiture est finie
		var vitre := Color("b9cdd3")
		var vy := y - garde - (haut - garde) * 0.60
		var vh := (haut - garde) * 0.28
		match genre:
			"utilitaire":
				draw_rect(Rect2(x + long * 0.12, vy - vh, long * 0.12, vh), vitre)
			"break":
				draw_rect(Rect2(x - long * 0.42, vy - vh, long * 0.26, vh), vitre)
				draw_rect(Rect2(x - long * 0.13, vy - vh, long * 0.25, vh), vitre)
			"coupe":
				draw_rect(Rect2(x - long * 0.10, vy - vh * 0.7, long * 0.19, vh * 0.7), vitre)
			_:
				draw_rect(Rect2(x - long * 0.15, vy - vh, long * 0.14, vh), vitre)
				draw_rect(Rect2(x + long * 0.01, vy - vh, long * 0.14, vh), vitre)
		draw_rect(Rect2(x - long / 2 - 3, y - garde - 5, 7, 4), Color("d7d9da"))
		draw_rect(Rect2(x + long / 2 - 4, y - garde - 5, 7, 4), Color("d7d9da"))
		draw_circle(Vector2(x + long / 2 - 3, y - garde - (haut - garde) * 0.42), 3.2, Color("f4e7a8"))


## Machines d'un poste, dessinées autour de la chaîne. Elles ne bougent que si la chaîne tourne.
func _poste(i: int, x: float, sol: float, pas: float) -> void:
	var acier := Color("5c6166")
	var fonce := Color("3f4347")
	var actif := cadence > 0.02
	var bat := (sin(_t * 5.0 + i) * 0.5 + 0.5) if actif else 0.0
	var haut := sol - size.y * 0.16
	match i:
		0:
			# presse : deux montants, un coulisseau qui descend
			draw_rect(Rect2(x - 66, sol - haut * 0.86, 14, haut * 0.86 - 9), acier)
			draw_rect(Rect2(x + 52, sol - haut * 0.86, 14, haut * 0.86 - 9), acier)
			draw_rect(Rect2(x - 72, sol - haut * 0.92, 144, 18), fonce)
			var course := haut * 0.22 * (1.0 - bat)
			draw_rect(Rect2(x - 8, sol - haut * 0.80, 16, haut * 0.18 + course), Color("8a9095"))
			draw_rect(Rect2(x - 50, sol - haut * 0.62 + course, 100, 16), fonce)
		1:
			# soudure : deux potences, des étincelles
			for cote in [-1.0, 1.0]:
				draw_rect(Rect2(x + cote * 70 - 5, sol - haut * 0.80, 10, haut * 0.80 - 9), acier)
				draw_line(Vector2(x + cote * 70, sol - haut * 0.78), Vector2(x + cote * 34, sol - haut * 0.46), fonce, 5.0, true)
				draw_line(Vector2(x + cote * 34, sol - haut * 0.46), Vector2(x + cote * 26, sol - haut * 0.34), Color("8a9095"), 3.0, true)
				if actif and fposmod(_t * 3.0 + cote, 1.0) < 0.6:
					var c := Vector2(x + cote * 26, sol - haut * 0.33)
					draw_circle(c, 4.0 + 3.0 * bat, Color(1.0, 0.95, 0.7, 0.9))
					for k in 5:
						var a: float = _t * 9.0 + k * 1.3 + cote
						draw_line(c, c + Vector2(cos(a), -absf(sin(a))) * (10.0 + 8.0 * fposmod(a, 1.0)), Color(1.0, 0.78, 0.3, 0.8), 1.5, true)
		2:
			# cabine de peinture : un caisson ouvert, deux pistolets, un voile de couleur
			draw_rect(Rect2(x - 78, sol - haut * 0.90, 156, 12), fonce)
			draw_rect(Rect2(x - 78, sol - haut * 0.90, 8, haut * 0.90 - 9), fonce)
			draw_rect(Rect2(x + 70, sol - haut * 0.90, 8, haut * 0.90 - 9), fonce)
			draw_rect(Rect2(x - 70, sol - haut * 0.90 + 12, 140, haut * 0.90 - 21), Color(couleur.r, couleur.g, couleur.b, 0.10 + (0.10 * bat if actif else 0.0)))
			for cote in [-1.0, 1.0]:
				var buse := Vector2(x + cote * 52, sol - haut * 0.66)
				draw_rect(Rect2(buse.x - 5, buse.y - 4, 10, 8), acier)
				if actif:
					draw_colored_polygon(PackedVector2Array([buse, buse + Vector2(-cote * 40, 18 + 6 * bat), buse + Vector2(-cote * 40, -6 - 6 * bat)]), Color(couleur.r, couleur.g, couleur.b, 0.35))
		3:
			# pose du moteur : un palan sur son rail, le bloc qui descend
			draw_rect(Rect2(x - 80, sol - haut * 0.92, 160, 10), fonce)
			var desc := haut * (0.20 + 0.22 * bat)
			draw_rect(Rect2(x + 22, sol - haut * 0.92, 16, 14), acier)
			draw_line(Vector2(x + 30, sol - haut * 0.80), Vector2(x + 30, sol - haut * 0.92 + desc + 14), Color("2e2b28"), 2.0)
			draw_rect(Rect2(x + 16, sol - haut * 0.92 + desc + 14, 28, 20), Color("6f7478"))
			draw_rect(Rect2(x + 20, sol - haut * 0.92 + desc + 8, 20, 6), Color("8a9095"))
		4:
			# finition : une rampe de lampes, un établi
			draw_rect(Rect2(x - 80, sol - haut * 0.90, 160, 8), fonce)
			for k in 4:
				var lx := x - 60 + k * 40
				draw_rect(Rect2(lx - 10, sol - haut * 0.90 + 8, 20, 7), Color("f4e7a8"))
				draw_colored_polygon(PackedVector2Array([Vector2(lx - 10, sol - haut * 0.90 + 15), Vector2(lx + 10, sol - haut * 0.90 + 15), Vector2(lx + 26, sol - 9), Vector2(lx - 26, sol - 9)]), Color(1.0, 0.96, 0.75, 0.10))
