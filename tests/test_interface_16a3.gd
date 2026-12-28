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
