# Gestes tactiles sur la carte (audit 0.7a5, P2). Deux séries :
#  A. Gestes envoyés directement à la carte (_gui_input), comme sur tablette avec « emulate_mouse_from_touch » :
#     toucher bref = clic ; glisser à un doigt = déplacement sans clic ; pincer = zoom, sans clic à la fin ;
#     retour à un doigt après un pincement = déplacement. C'est ce qui décide du code de sortie.
#  B. Les mêmes événements injectés dans la chaîne d'entrée de Godot (Input.parse_input_event) : selon la version
#     de Godot et le mode sans écran, ils n'arrivent pas toujours jusqu'à la carte. Résultat affiché à titre
#     d'information seulement ; seul un essai sur une vraie tablette le confirme.
# Code de sortie 1 si un geste de la série A échoue.
extends SceneTree

var carte
var clics := 0
var echecs := 0


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _toucher(i: int, pos: Vector2, appui: bool) -> void:
	var t := InputEventScreenTouch.new()
	t.index = i
	t.position = pos
	t.pressed = appui
	carte._gui_input(t)
	if i == 0:      # la souris émulée suit le premier doigt
		var m := InputEventMouseButton.new()
		m.button_index = MOUSE_BUTTON_LEFT
		m.position = pos
		m.pressed = appui
		m.button_mask = MOUSE_BUTTON_MASK_LEFT if appui else 0
		carte._gui_input(m)


func _glisser(i: int, de: Vector2, a: Vector2) -> void:
	var d := InputEventScreenDrag.new()
	d.index = i
	d.position = a
	d.relative = a - de
	carte._gui_input(d)
	if i == 0:
		var m := InputEventMouseMotion.new()
		m.position = a
		m.relative = a - de
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		carte._gui_input(m)


func _essai() -> void:
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	carte = p.ecrans["ville"].carte
	for sig in ["quartier_choisi", "usine_choisie", "lot_choisi"]:
		carte.connect(sig, func(_x): clics += 1)
	carte.vide_choisi.connect(func(): clics += 1)
	var c: Vector2 = carte.size / 2.0
	print("A. gestes envoyés à la carte")

	# toucher bref : un clic
	clics = 0
	_toucher(0, c, true)
	_toucher(0, c, false)
	_verifier(clics == 1, "toucher bref : un clic (%d)" % clics)

	# glisser à un doigt : la carte se déplace, pas de clic
	clics = 0
	var pos0: Vector2 = carte.monde.position
	_toucher(0, c, true)
	var a := c
	for k in 8:
		_glisser(0, a, a + Vector2(10, 4))
		a += Vector2(10, 4)
	_toucher(0, a, false)
	_verifier(carte.monde.position.distance_to(pos0 + Vector2(80, 32)) < 12.0 and clics == 0,
			"glisser à un doigt : déplacement de %s, %d clic" % [str(carte.monde.position - pos0), clics])

	# pincer : zoom, puis fin du geste sans clic parasite
	clics = 0
	var z0: float = carte.zoom
	var f0 := c - Vector2(60, 0)
	var f1 := c + Vector2(60, 0)
	_toucher(0, f0, true)
	_toucher(1, f1, true)
	for k in 10:
		_glisser(1, f1, f1 + Vector2(12, 0))
		f1 += Vector2(12, 0)
	var z1: float = carte.zoom
	_verifier(z1 > z0 * 1.5, "pincer : zoom %.3f → %.3f" % [z0, z1])
	# retour à un doigt : le premier doigt reste et déplace la carte
	_toucher(1, f1, false)
	var pos1: Vector2 = carte.monde.position
	for k in 5:
		_glisser(0, f0, f0 + Vector2(0, 10))
		f0 += Vector2(0, 10)
	_verifier(carte.monde.position.distance_to(pos1 + Vector2(0, 50)) < 12.0 and is_equal_approx(carte.zoom, z1),
			"retour à un doigt : déplacement de %s, zoom inchangé" % str(carte.monde.position - pos1))
	_toucher(0, f0, false)
	_verifier(clics == 0, "fin du pincement : aucun clic parasite (%d)" % clics)

	# B. chaîne d'entrée de Godot (informatif)
	print("B. événements injectés dans la chaîne d'entrée (informatif)")
	var zb: float = carte.zoom
	var g: Vector2 = carte.get_global_rect().get_center()
	var doigts := [g - Vector2(60, 0), g + Vector2(60, 0)]
	for i in 2:
		var t := InputEventScreenTouch.new()
		t.index = i; t.position = doigts[i]; t.pressed = true
		Input.parse_input_event(t)
		await process_frame
	for k in 10:
		var d := InputEventScreenDrag.new()
		d.index = 1; d.position = doigts[1] + Vector2(12 * (k + 1), 0); d.relative = Vector2(12, 0)
		Input.parse_input_event(d)
		await process_frame
	var zc: float = carte.zoom
	for i in 2:
		var t := InputEventScreenTouch.new()
		t.index = i; t.position = doigts[i]; t.pressed = false
		Input.parse_input_event(t)
		await process_frame
	print("  %s  zoom %.3f → %.3f" % ["délivré " if zc > zb * 1.3 else "non délivré (sans conclusion : à vérifier sur tablette)", zb, zc])

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
