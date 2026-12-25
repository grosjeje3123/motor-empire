# La chaîne de montage, en coupe : une chaîne à postes. Les voitures avancent d'un poste, s'arrêtent, et chaque
# poste fait son travail sur la voiture qui est devant lui : la caisse sort de la presse, les soudeurs la ferment,
# la peinture la recouvre, les roues sont montées, la finition allume les phares. La voiture finie
# sort à droite.
# Le rythme suit la production du trimestre ; une usine en grève ou en chantier s'y voit (chaîne ralentie).
# Pur habillage : rien ici ne touche au moteur de jeu.
#
# 0.11a6 : réalisme miniature. Le décor est une image de l'atelier (assets/usine/atelier.png, planche de GPT), les
# voitures sont les modèles 3D du joueur rendus de profil (outils/vehicules3d/rendre_chaine.sh) : une caisse en
# blanc, une caisse peinte sans roues, une voiture finie. La peinture de la marque est posée en addition sur un
# rendu noir (« laque »), ce qui sert les huit teintes avec une seule planche par modèle.
# 0.11a7 : les ouvriers reviennent, en figurines de profil (planche de GPT), chacun à son poste.
extends Control

const S = preload("res://jeu/style.gd")

const POSTES := ["Emboutissage", "Soudure", "Peinture", "Moteur et roues", "Finition"]
const ATELIER := "res://assets/usine/atelier.png"
const IMAGE := Vector2(1536.0, 350.0)             # le décor ; tout ce qui suit est en pixels de cette image
## Le milieu de chaque poste dans le décor, précédé de deux places d'entrée et suivi de deux places de sortie.
const PLACES := [-460.0, -155.0, 150.0, 445.0, 765.0, 1070.0, 1380.0, 1690.0, 2000.0]
const SOL := 321.0                                # le bas des roues, sur le convoyeur
const RAIL := 315.0
## Les planches des voitures : cinq cases de 448 × 208 l'une sous l'autre, à 96 pixels par mètre ; le sol est à
## 12 pixels du bas de la case. Dans le décor, un mètre vaut 64 pixels : un break de 4,50 m tient entre deux postes.
const CASE := Vector2(448.0, 208.0)
const CASE_SOL := 196.0
const METRE := 64.0
const REDUCTION := METRE / 96.0
const NUE := 0
const NOIRE_SANS := 1
const LAQUE_SANS := 2
const NOIRE := 3
const LAQUE := 4
const CLAIR := 0.7                                # la laque a été rendue en gris clair : la teinte est divisée d'autant
## Longueur de chaque carrosserie, en mètres (pour poser le chariot, les étincelles et les phares).
const LONGUEUR := {"berline": 4.3, "break": 4.5, "coupe": 4.25, "citadine": 3.25, "utilitaire": 4.25}
## Écart des essieux au milieu de la voiture, en mètres (arrière, avant) : le monteur serre la roue arrière.
const ESSIEUX := {"berline": [-1.31, 1.37], "break": [-1.38, 1.45], "coupe": [-1.29, 1.23], "citadine": [-0.93, 0.98], "utilitaire": [-1.29, 1.35]}
## 0.11a7 : les ouvriers, figurines de profil d'une planche de GPT (outils/usine/decouper_ouvriers.py) : huit cases de
## 160 × 176, les pieds en (56, 170). Ils se tiennent devant le convoyeur ; les voitures passent derrière eux.
const OUVRIERS := "res://assets/usine/ouvriers.png"
const CASE_OUVRIER := Vector2(160.0, 176.0)
const ANCRE_OUVRIER := Vector2(56.0, 170.0)
const REDUCTION_OUVRIER := 0.709              # un homme de 1,75 m fait 112 pixels du décor
const PIEDS := SOL + 4.0
const DEBOUT := 0
const SOUDEUR := 1
const PEINTRE := 2
const MONTEUR := 3
const PENCHE := 4
const CONTROLEUR := 5
const PORTEUR := 6
## Où tombe l'outil de chacun, depuis ses pieds, en pixels du décor (tourné vers la droite) : le bout de la pince à
## souder, la buse du pistolet, le bout de la clé, les mains de l'ouvrier penché.
const PINCE := Vector2(58.0, -73.0)
const BUSE := Vector2(43.0, -82.0)
const CLE := Vector2(51.0, -29.0)
const MAINS := Vector2(52.0, -50.0)
const MOUVEMENT := 0.3             # part du cycle où la chaîne avance ; le reste, les postes travaillent

var cadence := 1.0                 # 0 : chaîne à l'arrêt ; 1 : usine à plein
var couleur := Color("1f4f36")     # peinture de la marque
var file: Array = ["berline"]      # types de voiture qui se suivent sur la chaîne, au prorata de la production
var series: Array = []             # 0.11a6 : la ligne de chacune (« moderne » ou « elegance »), dans le même ordre
var arret := ""                    # raison de l'arrêt, écrite sur la chaîne (« Grève », « Chantier »…)
var legende := ""                  # en haut à droite : production du trimestre
var goulot := -1                   # 0.15a5 : le poste qui retient les autres (-1 : aucun), écrit en rouge
var greve := false                 # les ouvriers ont quitté leur poste
var _t := 0.0
var _cycle := 0.0                  # nombre de cycles faits (partie entière) et avancement du cycle en cours
var sorties := 0                   # voitures sorties depuis l'ouverture de la fenêtre
# 0.11a4 : la chaîne redessinait tout son décor à chaque image, et c'est ce qui faisait hésiter la tablette à
# l'ouverture de l'usine. Le décor est maintenant un calque à part, dessiné une fois ; les voitures et les effets
# sont redessinés 24 fois par seconde (12 en économie d'énergie).
const IMAGES_PAR_SECONDE := 24.0
const IMAGES_ECONOMIE := 12.0
var _fond: Control                 # le décor
var _laque: Control                # la peinture des voitures, en addition
var _devant: Control               # les effets, les noms des postes, la légende
var _attente := 0.0
var dessins := 0                   # nombre de dessins faits (pour les tests)
var _planches := {}
var _decor: Texture2D
var _ouvriers: Texture2D


func _ready() -> void:
	custom_minimum_size.y = 250
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_decor = load(ATELIER) if ResourceLoader.exists(ATELIER) else null
	_ouvriers = load(OUVRIERS) if ResourceLoader.exists(OUVRIERS) else null
	_fond = _calque(_dessiner_fond)
	_fond.show_behind_parent = true
	_laque = _calque(_dessiner_laque)
	var ajout := CanvasItemMaterial.new()
	ajout.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_laque.material = ajout
	_devant = _calque(_dessiner_devant)
	resized.connect(_taille)
	_taille()


func _calque(dessin: Callable) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	c.draw.connect(dessin)
	add_child(c)
	return c


## La hauteur suit la largeur : le décor garde ses proportions.
func _taille() -> void:
	var h := roundf(size.x * IMAGE.y / IMAGE.x)
	if size.x > 10.0 and absf(custom_minimum_size.y - h) > 1.0:
		custom_minimum_size.y = h
	_fond.queue_redraw()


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
		if _laque != null:
			_laque.queue_redraw()
			_devant.queue_redraw()


## Où en est le cycle : [décalage des voitures depuis leur poste précédent (0 à 1), avancement du travail (0 à 1)].
func phase() -> Vector2:
	var ph := fposmod(_cycle, 1.0)
	if ph < MOUVEMENT:
		return Vector2(smoothstep(0.0, 1.0, ph / MOUVEMENT), 0.0)
	return Vector2(1.0, (ph - MOUVEMENT) / (1.0 - MOUVEMENT))


## L'échelle du décor dans le cadre.
func _e() -> float:
	return size.x / IMAGE.x


func _planche(numero: int) -> Texture2D:
	var n := file.size()
	var genre: String = file[posmod(numero, n)] if n > 0 else "berline"
	var serie: String = series[posmod(numero, n)] if series.size() == n and n > 0 else "moderne"
	var cle := serie + "_" + genre
	if not _planches.has(cle):
		var chemin := "res://assets/usine/chaine_%s.png" % cle
		if not ResourceLoader.exists(chemin):
			chemin = "res://assets/usine/chaine_moderne_%s.png" % (genre if LONGUEUR.has(genre) else "berline")
		_planches[cle] = load(chemin) if ResourceLoader.exists(chemin) else null
	return _planches[cle]


## Les voitures de la chaîne, de la gauche vers la droite. Chacune : {"x" (milieu, en pixels du décor), "genre",
## "planche", "rang" (-1 : pas encore au premier poste ; 5 et plus : finie), "travail" (avancement du poste, 0 à 1)}.
func voitures() -> Array:
	var ph := phase()
	var marche := cadence > 0.02
	var defile := ph.x if marche else 1.0
	var travaille := marche and ph.x >= 1.0
	var base := int(floor(_cycle))
	var n := POSTES.size()
	var out := []
	for k in range(-1, n + 2):
		var numero := base - k
		var genre: String = file[posmod(numero, file.size())] if not file.is_empty() else "berline"
		out.append({"x": lerpf(PLACES[k + 1], PLACES[k + 2], defile), "genre": genre, "planche": _planche(numero), "rang": k,
				"travail": ph.y if travaille and k >= 0 and k < n else (0.0 if marche else 1.0)})
	return out


func _case(ci: CanvasItem, planche: Texture2D, case: int, x: float, teinte: Color) -> void:
	if planche == null or teinte.a <= 0.01:
		return
	var e := _e()
	var g := e * REDUCTION
	ci.draw_texture_rect_region(planche, Rect2(x * e - CASE.x / 2.0 * g, SOL * e - CASE_SOL * g, CASE.x * g, CASE.y * g),
			Rect2(0.0, case * CASE.y, CASE.x, CASE.y), teinte)


## Ce que montre une voiture : [part de caisse en blanc, part de caisse peinte, part de roues]. La caisse apparaît
## à l'emboutissage, se couvre de peinture au troisième poste, reçoit ses roues au quatrième.
func _etat(v: Dictionary) -> Vector3:
	var rang: int = v["rang"]
	var tr: float = v["travail"]
	if rang < 0:
		return Vector3.ZERO
	if rang == 0:
		return Vector3(smoothstep(0.1, 0.9, tr), 0.0, 0.0)
	if rang == 1:
		return Vector3(1.0, 0.0, 0.0)
	if rang == 2:
		return Vector3(1.0, smoothstep(0.1, 0.9, tr), 0.0)
	if rang == 3:
		return Vector3(0.0, 1.0, smoothstep(0.5, 0.65, tr))
	return Vector3(0.0, 1.0, 1.0)


## Les caisses et les voitures, sous la laque.
func _draw() -> void:
	dessins += 1
	var e := _e()
	# le convoyeur : des maillons clairs qui n'avancent qu'avec la chaîne
	var defile := phase().x if cadence > 0.02 else 0.0
	var avance: float = (floorf(_cycle) + defile) * 305.0
	for i in int(IMAGE.x / 48.0) + 2:
		var x := fposmod(i * 48.0 + avance, IMAGE.x + 48.0) - 24.0
		draw_rect(Rect2(x * e, (RAIL - 1.5) * e, 14.0 * e, 3.0 * e), Color(0.86, 0.82, 0.72, 0.5))
	for v in voitures():
		var etat := _etat(v)
		if etat.x <= 0.0 and etat.y <= 0.0:
			continue
		var long: float = LONGUEUR.get(v["genre"], 4.3) * METRE
		if etat.z < 1.0:
			# le chariot qui porte la caisse tant qu'elle n'a pas ses roues
			var a := maxf(etat.x, etat.y) * (1.0 - etat.z)
			for cote: float in [-1.0, 1.0]:
				draw_rect(Rect2((v["x"] + cote * long * 0.30 - 5.0) * e, (SOL - 26.0) * e, 10.0 * e, 24.0 * e), Color(0.23, 0.22, 0.21, a))
			draw_rect(Rect2((v["x"] - long * 0.36) * e, (SOL - 6.0) * e, long * 0.72 * e, 6.0 * e), Color(0.17, 0.16, 0.15, a))
		if etat.y < 1.0:
			_case(self, v["planche"], NUE, v["x"], Color(1, 1, 1, etat.x))
		if etat.y > 0.0:
			if etat.z < 1.0:
				_case(self, v["planche"], NOIRE_SANS, v["x"], Color(1, 1, 1, etat.y))
			if etat.z > 0.0:
				_case(self, v["planche"], NOIRE, v["x"], Color(1, 1, 1, etat.y * etat.z))


## La peinture de la marque, ajoutée par-dessus le rendu noir.
func _dessiner_laque() -> void:
	var t := Color(couleur.r / CLAIR, couleur.g / CLAIR, couleur.b / CLAIR)
	for v in voitures():
		var etat := _etat(v)
		if etat.y <= 0.0:
			continue
		# en addition, l'opacité se règle par la couleur
		var k := etat.y
		if etat.z < 1.0:
			_case(_laque, v["planche"], LAQUE_SANS, v["x"], Color(t.r * k * (1.0 - etat.z), t.g * k * (1.0 - etat.z), t.b * k * (1.0 - etat.z)))
		if etat.z > 0.0:
			_case(_laque, v["planche"], LAQUE, v["x"], Color(t.r * k * etat.z, t.g * k * etat.z, t.b * k * etat.z))


## Le décor fixe, dessiné une fois (et à chaque changement de taille).
func _dessiner_fond() -> void:
	var f := _fond
	var w := size.x
	var h := size.y
	if _decor != null:
		f.draw_texture_rect(_decor, Rect2(0, 0, w, w * IMAGE.y / IMAGE.x), false)
	else:
		f.draw_rect(Rect2(0, 0, w, h), Color("b7ad98"))
		f.draw_rect(Rect2(0, RAIL * _e(), w, h - RAIL * _e()), Color("8b8377"))
	# les noms des postes, sur une bande au pied du décor
	var e := _e()
	var police := S.police("SourceSans3", 600)
	var bande := 26.0
	f.draw_rect(Rect2(0, h - bande, w, bande), Color(0.13, 0.12, 0.11, 0.66))
	for i in POSTES.size():
		var nom: String = POSTES[i]
		var lw := police.get_string_size(nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		if i == goulot:
			f.draw_rect(Rect2(PLACES[i + 2] * e - lw / 2.0 - 8.0, h - 24.0, lw + 16.0, 22.0), Color("a33a2a"))
		f.draw_string(police, Vector2(PLACES[i + 2] * e - lw / 2.0, h - 8.0), nom, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f1e9d8"))


## Les ouvriers à leur poste : [pose, x des pieds (pixels du décor), tourné vers la droite]. En grève, ils ont quitté
## la chaîne : trois d'entre eux tiennent le piquet devant la presse. Chaîne arrêtée, ils attendent, les bras ballants.
func ouvriers() -> Array:
	var out := []
	if greve:
		return [[DEBOUT, PLACES[2] - 62.0, true], [DEBOUT, PLACES[2] + 48.0, false], [DEBOUT, PLACES[2] + 92.0, false]]
	if cadence <= 0.02:
		for i in POSTES.size():
			out.append([DEBOUT, PLACES[i + 2] - 95.0, i % 2 == 0])
		return out
	for v in voitures():
		var rang: int = v["rang"]
		if rang < 0 or rang >= POSTES.size():
			continue
		var x: float = PLACES[rang + 2]
		var long: float = LONGUEUR.get(v["genre"], 4.3) * METRE
		var essieux: Array = ESSIEUX.get(v["genre"], ESSIEUX["berline"])
		match rang:
			0:
				out.append([PORTEUR, x - long * 0.25 - 40.0, true])
			1:
				out.append([SOUDEUR, x - long * 0.22 - PINCE.x, true])
				out.append([SOUDEUR, x + long * 0.22 + PINCE.x, false])
			2:
				# l'arrière d'abord, puis l'avant
				if v["travail"] < 0.5:
					out.append([PEINTRE, x - long * 0.5 + 16.0, true])
				else:
					out.append([PEINTRE, x + long * 0.5 - 16.0, false])
			3:
				out.append([MONTEUR, x + essieux[0] * METRE - CLE.x, true])
				out.append([PENCHE, x + essieux[1] * METRE - MAINS.x, true])
			4:
				out.append([CONTROLEUR, x - 34.0, true])
				out.append([DEBOUT, x + long * 0.5 - 6.0, false])
	return out


func _ouvrier(pose: int, x: float, vers_droite: bool) -> void:
	if _ouvriers == null:
		return
	var e := _e()
	var g := e * REDUCTION_OUVRIER
	_devant.draw_set_transform(Vector2(x * e, PIEDS * e), 0.0, Vector2(g if vers_droite else -g, g))
	_devant.draw_texture_rect_region(_ouvriers, Rect2(-ANCRE_OUVRIER, CASE_OUVRIER), Rect2(pose * CASE_OUVRIER.x, 0.0, CASE_OUVRIER.x, CASE_OUVRIER.y))
	_devant.draw_set_transform(Vector2.ZERO)


## Ce qui passe devant les voitures : les ouvriers, le travail des postes, la légende, l'arrêt.
func _dessiner_devant() -> void:
	var d := _devant
	var e := _e()
	var w := size.x
	var h := size.y
	var police := S.police("SourceSans3", 600)
	var equipe := ouvriers()
	if greve:
		_piquet(PLACES[2] * e, SOL * e)
	for o in equipe:
		_ouvrier(o[0], o[1], o[2])
	if not greve:
		for v in voitures():
			var rang: int = v["rang"]
			var tr: float = v["travail"]
			if rang < 0 or rang >= POSTES.size() or tr <= 0.0 or tr >= 1.0 or cadence <= 0.02:
				continue
			var x: float = v["x"]
			var long: float = LONGUEUR.get(v["genre"], 4.3) * METRE
			match rang:
				0:
					# la presse frappe : un éclat bref à chaque coup
					var coup := fposmod(tr * 5.0, 1.0)
					if coup < 0.18:
						d.draw_circle(Vector2((x - long * 0.1) * e, (SOL - 70.0) * e), (10.0 + 30.0 * coup) * e, Color(1.0, 0.96, 0.85, 0.35 * (1.0 - coup / 0.18)))
				1:
					# deux soudeurs, deux gerbes d'étincelles
					for cote: float in [-1.0, 1.0]:
						if int(_t * 6.0 + cote) % 3 == 0:
							continue
						var c := Vector2((x + cote * long * 0.22) * e, (PIEDS + PINCE.y) * e)
						d.draw_circle(c, (9.0 + 5.0 * absf(sin(_t * 20.0))) * e, Color(1.0, 0.93, 0.7, 0.35))
						d.draw_circle(c, (3.0 + 2.0 * absf(sin(_t * 20.0))) * e, Color(1.0, 0.97, 0.85, 0.95))
						for s in 6:
							var a: float = _t * 9.0 + s * 1.3 + cote
							var lg := (9.0 + 10.0 * fposmod(_t * 3.0 + s * 0.37, 1.0)) * e
							d.draw_line(c, c + Vector2(cos(a) * lg, absf(sin(a)) * lg * 0.9), Color(1.0, 0.75, 0.28, 0.85), maxf(1.0, 1.4 * e), true)
				2:
					# le peintre fait l'arrière puis l'avant : un nuage à la couleur de la marque, devant sa buse
					var sens := 1.0 if tr < 0.5 else -1.0
					var px := x - sens * (long * 0.5 - 16.0 - BUSE.x - 34.0)
					for s in 5:
						var p := Vector2((px + sin(_t * 3.0 + s * 2.1) * 20.0) * e, (PIEDS + BUSE.y + 12.0 + cos(_t * 2.3 + s * 1.7) * 24.0) * e)
						d.draw_circle(p, (26.0 + 6.0 * s) * e, Color(couleur.r, couleur.g, couleur.b, 0.07))
				4:
					# dernier contrôle : les phares s'allument
					if tr > 0.75:
						var phare := Vector2((x + long * 0.49) * e, (SOL - 50.0) * e)
						d.draw_circle(phare, 9.0 * e, Color(1.0, 0.95, 0.72, 0.55))
						d.draw_colored_polygon(PackedVector2Array([phare, phare + Vector2(70.0, -14.0) * e, phare + Vector2(70.0, 18.0) * e]), Color(1.0, 0.95, 0.7, 0.20))
	if legende != "":
		var lw2 := police.get_string_size(legende, HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		d.draw_rect(Rect2(w - lw2 - 26, 10, lw2 + 18, 26), Color(0.17, 0.15, 0.13, 0.78))
		d.draw_string(police, Vector2(w - lw2 - 17, 28), legende, HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("f3e3a6"))
	if arret != "":
		var tw := police.get_string_size(arret, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
		d.draw_rect(Rect2(w / 2 - tw / 2 - 16, h * 0.30, tw + 32, 40), Color(0.55, 0.18, 0.18, 0.92))
		d.draw_string(police, Vector2(w / 2 - tw / 2, h * 0.30 + 28), arret, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("f8f3e8"))


## Le piquet de grève, planté devant la presse.
func _piquet(x: float, sol: float) -> void:
	var d := _devant
	var p := Vector2(x, sol - 70.0)
	d.draw_line(p + Vector2(0, 70), p + Vector2(0, 0), Color("5a4632"), 3.0)
	d.draw_rect(Rect2(p.x - 44, p.y - 22, 88, 34), Color("ece6d6"))
	d.draw_rect(Rect2(p.x - 44, p.y - 22, 88, 34), Color("5a4632"), false, 1.5)
	var police := S.police("SourceSans3", 700)
	var lw := police.get_string_size("GRÈVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18).x
	d.draw_string(police, Vector2(p.x - lw / 2.0, p.y + 1), "GRÈVE", HORIZONTAL_ALIGNMENT_LEFT, -1, 18, Color("9c3228"))
