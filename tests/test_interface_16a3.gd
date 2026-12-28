# 0.16a3 (sous xvfb-run, 1920 × 1200) : au menu d'accueil, toucher la ville n'ouvre rien ; en partie, elle répond comme avant.
extends SceneTree

const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Attention = preload("res://jeu/attention.gd")
const Ex = preload("res://moteur/export.gd")
const En = preload("res://moteur/encheres.gd")
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")

var echecs := 0
var p
var jeu


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _photo(nom: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await _attendre(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _textes(n: Node, out: Array = []) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	elif n is Button:
		out.append(n.text)
	for ch in n.get_children():
		_textes(ch, out)
	return " ".join(out)


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


func _nouvelle() -> void:
	jeu.regler_duree(1975)
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["residentiel", "bourgeois"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Première", "body": "berline", "engine": "4m", "finish": "std", "price": 7400, "immediate": true}, false)
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(8)







func _toucher(ou: Vector2, glisse := Vector2.ZERO) -> void:
	for appui in [true, false]:
		var ev := InputEventMouseButton.new()
		ev.button_index = MOUSE_BUTTON_LEFT
		ev.button_mask = MOUSE_BUTTON_MASK_LEFT if appui else 0
		ev.pressed = appui
		ev.position = ou if appui else ou + glisse
		ev.global_position = ev.position
		root.push_input(ev, true)
		await _attendre(2)
		if appui and glisse != Vector2.ZERO:
			var g := InputEventMouseMotion.new()
			g.button_mask = MOUSE_BUTTON_MASK_LEFT
			g.position = ou + glisse
			g.global_position = g.position
			g.relative = glisse
			root.push_input(g, true)
			await _attendre(2)


const POINTS := [Vector2(1300, 300), Vector2(1500, 600), Vector2(1700, 900), Vector2(1200, 1000), Vector2(1850, 200)]


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	await _attendre(30)
	print("Au menu, au lancement")
	await _au_menu()
	print("En partie")
	await _nouvelle()
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	p._maj()
	await _attendre(10)
	var v = p.ecrans["ville"]
	var ouverts := 0
	for q in ["centre", "ouvrier", "bourgeois"]:
		v.carte.viser(v.carte.ville.centre_quartier(q), 0.17)
		await _attendre(4)
		v.selection = ""
		await _toucher(Vector2(960, 600))
		ouverts += 1 if v.selection != "" and v.fiche.visible else 0
	_verifier(ouverts == 3, "toucher la ville ouvre sa fiche (%d sur 3)" % ouverts)
	print("Retour au menu, fiche ouverte")
	p._ecran_titre()
	await _attendre(10)
	await _au_menu()
	await _photo("accueil")
	print("De retour en partie")
	p.etape = "jeu"
	p.fermer_fenetres()
	p._maj()
	await _attendre(6)
	v.carte.viser(v.carte.ville.centre_quartier("ouvrier"), 0.17)
	await _attendre(4)
	await _toucher(Vector2(960, 600))
	_verifier(p.lectures.is_visible_in_tree() and v.fiche.visible, "les barres sont revenues, la ville répond de nouveau")
	print("Le dossier d'un concurrent")
	jeu.world.t = 13
	var rivaux: Array = jeu.rivaux()
	rivaux[1].securite = true
	var St = load("res://jeu/style.gd")
	for cas in [[rivaux[0], 1.0], [rivaux[1], 1.0], [rivaux[1], 1.15]]:      # 1.15 : « Grand texte », réglage d'origine sur tablette
		var r = cas[0]
		St.echelle_texte = cas[1]
		p.theme = St.theme()
		p._dossier(r)
		await _attendre(8)
		var sc: ScrollContainer = p.calque_fenetres.find_children("*", "ScrollContainer", true, false)[0]
		var tenter: Array = p.calque_fenetres.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with("Tenter"))
		var barre := sc.get_v_scroll_bar()
		_verifier(tenter.size() == 3 and not barre.visible and tenter.all(func(b): return sc.get_global_rect().encloses(b.get_global_rect())), "%s : les trois coups bas à l'écran, rien à faire défiler (%d de haut)" % [r.name, sc.size.y])
		_verifier(absf(tenter[0].global_position.y - tenter[2].global_position.y) < 1.0 and tenter[0].global_position.x < tenter[1].global_position.x, "côte à côte, boutons alignés")
		await _photo("dossier_%s_%d" % [r.name, int(cas[1] * 100)])
	St.echelle_texte = 1.0
	print("Le doigt fait défiler où qu'il se pose")
	Input.emulate_touch_from_mouse = true           # ici, pas d'écran tactile : on dit au moteur qu'il y en a un
	p._guide()
	await _attendre(8)
	var g: ScrollContainer = p.calque_fenetres.find_children("*", "ScrollContainer", true, false)[0]
	var ou := g.get_global_rect().get_center()
	await _glisser(ou, -240)
	_verifier(g.scroll_vertical > 120, "glisser sur du texte fait défiler le guide (%d)" % g.scroll_vertical)
	p.fermer_fenetres()
	p.size.y = 1200
	var v2 := VBoxContainer.new()
	v2.add_theme_constant_override("separation", 0)      # pas de vide entre deux boutons
	var touches := []
	for i in 30:
		var b := Button.new()
		b.text = "Bouton %d" % i
		b.custom_minimum_size.y = 60
		b.pressed.connect(func(): touches.append(i))
		v2.add_child(b)
	p.fenetre(p._defilant(v2, 600.0), 600)
	await _attendre(8)
	g = p.calque_fenetres.find_children("*", "ScrollContainer", true, false)[0]
	ou = g.get_global_rect().get_center()
	await _glisser(ou, 0)
	_verifier(touches.size() == 1, "toucher un bouton l'actionne (%s)" % str(touches))
	touches.clear()
	await _glisser(ou, -240)
	_verifier(g.scroll_vertical > 120 and touches.is_empty(), "glisser sur un bouton fait défiler sans l'actionner (%d, %s)" % [g.scroll_vertical, touches])
	var avant := -1
	while avant != g.scroll_vertical:          # l'élan retombe
		avant = g.scroll_vertical
		await _attendre(12)
	await _glisser(ou, 0)
	_verifier(touches.size() == 1, "le toucher sans glisser l'actionne une fois (%s)" % str(touches))
	Input.emulate_touch_from_mouse = false
	p.fermer_fenetres()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)


func _au_menu() -> void:
	var v = p.ecrans["ville"]
	_verifier(p.etape == "titre" and not v.fiche.visible, "aucune fiche au départ")
	for pt in POINTS:
		await _toucher(pt)
	await _toucher(POINTS[0], Vector2(120, 60))
	_verifier(v.selection == "" and v.carte.choix == "" and not v.fiche.visible, "cinq touchers et un glissement : rien ne s'ouvre")
	_verifier(not p.lectures.is_visible_in_tree() and not p.barre.is_visible_in_tree() and not p.barre_bas.is_visible_in_tree(), "aucune barre du jeu derrière le menu")
	_verifier(p.calque_fenetres.get_child_count() == 1, "le menu est toujours là")


## Un doigt posé en `ou`, glissé de `dy` pixels, puis levé.
func _glisser(ou: Vector2, dy: float) -> void:
	var t := InputEventMouseButton.new()
	t.button_index = MOUSE_BUTTON_LEFT
	t.button_mask = MOUSE_BUTTON_MASK_LEFT
	t.pressed = true
	t.position = ou
	t.global_position = ou
	Input.parse_input_event(t)
	await _attendre(2)
	for i in 8:
		if dy == 0.0:
			break
		var d := InputEventMouseMotion.new()
		d.button_mask = MOUSE_BUTTON_MASK_LEFT
		d.position = ou + Vector2(0, dy * (i + 1) / 8.0)
		d.global_position = d.position
		d.relative = Vector2(0, dy / 8.0)
		Input.parse_input_event(d)
		await _attendre(1)
	var f := t.duplicate()
	f.pressed = false
	f.button_mask = 0
	f.position = ou + Vector2(0, dy)
	f.global_position = f.position
	Input.parse_input_event(f)
	await _attendre(3)
