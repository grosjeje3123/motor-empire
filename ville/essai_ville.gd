extends Node2D
## Scène d'essai du rendu de ville, indépendante de la partie.
##   godot --path . res://ville/essai_ville.tscn -- --carte=littoral_7
##   ... -- --carte=littoral_7 --capture=/chemin/dossier     (prend des vues puis quitte)
## Souris : glisser pour déplacer, molette pour zoomer. Touche N : noms des quartiers.

const Ville := preload("res://ville/ville.gd")
const S := preload("res://jeu/style.gd")

var ville: Node2D
var cam := Camera2D.new()
var calque := CanvasLayer.new()
var etiquettes: Control
var _glisse := false
var montrer_noms := true


func _ready() -> void:
	RenderingServer.set_default_clear_color(Color("2e3436"))
	var nom := "officielle"
	var capture := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--carte="):
			nom = arg.trim_prefix("--carte=")
		elif arg.begins_with("--capture="):
			capture = arg.trim_prefix("--capture=")
	ville = Ville.new()
	add_child(ville)
	var pb: Array = ville.charger("res://ville/cartes/%s.json" % nom)
	if not pb.is_empty():
		for p in pb:
			printerr("carte refusée : ", p)
		get_tree().quit(1)
		return
	add_child(cam)
	add_child(calque)
	etiquettes = preload("res://ville/etiquettes.gd").new()
	etiquettes.essai = self
	etiquettes.set_anchors_preset(Control.PRESET_FULL_RECT)
	etiquettes.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.add_child(etiquettes)
	cadrer(ville.emprise_ville())
	await ville.sol_pret
	print("carte %s : %d parcelles de ville, %d cases de campagne, %d voies" % [nom, ville.parcelles.size(),
			ville.campagne.size(), ville.voies.size()])
	if OS.get_cmdline_user_args().has("--vehicules"):
		_defile_vehicules(capture)
		return
	var cles: Array = ville.manques.keys()
	cles.sort()
	for k in cles:
		print("  manque : %s × %d" % [k, ville.manques[k]])
	if capture != "":
		_capturer(capture, nom)


func cadrer(r: Rect2) -> void:
	var ecran := get_viewport_rect().size
	var z: float = min(ecran.x / r.size.x, ecran.y / r.size.y)
	cam.zoom = Vector2.ONE * z
	cam.position = r.get_center()


func viser(p: Vector2, z: float) -> void:
	cam.zoom = Vector2.ONE * z
	cam.position = p


func _unhandled_input(ev: InputEvent) -> void:
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_LEFT:
			_glisse = ev.pressed
		elif ev.pressed and ev.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			var f := 1.15 if ev.button_index == MOUSE_BUTTON_WHEEL_UP else 1.0 / 1.15
			var avant := get_global_mouse_position()
			cam.zoom = Vector2.ONE * clampf(cam.zoom.x * f, 0.04, 1.5)
			cam.position += avant - get_global_mouse_position()
	elif ev is InputEventMouseMotion and _glisse:
		cam.position -= ev.relative / cam.zoom.x
	elif ev is InputEventKey and ev.pressed and ev.keycode == KEY_N:
		montrer_noms = not montrer_noms


func _process(_dt: float) -> void:
	if ville:
		ville.regler_detail(cam.zoom.x)
	if etiquettes:
		etiquettes.queue_redraw()


func _capturer(dossier: String, nom: String) -> void:
	DirAccess.make_dir_recursive_absolute(dossier)
	var vues: Array = [["ensemble", null, 0.0]]
	if OS.get_cmdline_user_args().has("--avant-apres"):
		# trois quartiers à trois niveaux de zoom (quartier, îlots, rue), même cadrage avant et après
		vues = [["ensemble", null, 0.0]]
		for q in ["centre", "ouvrier", "touristique"]:
			var c: Vector2 = ville.centre_quartier(q)
			if q == "touristique":
				c += Vector2(Ville.L * 0.9, Ville.L * 0.2)
			for z in [[0.16, "1_quartier"], [0.34, "2_ilots"], [0.75, "3_rue"]]:
				vues.append([q + "_" + z[1], c, z[0]])
	if not OS.get_cmdline_user_args().has("--avant-apres"):
		vues.append(["carte_entiere", ville.emprise(), 0.0])
	for q in ([] if OS.get_cmdline_user_args().has("--avant-apres") else ["centre", "touristique", "industriel", "ouvrier", "residentiel", "bourgeois"]):
		vues.append([q, ville.centre_quartier(q), 0.42])
	for a in (ville.parcelles if not OS.get_cmdline_user_args().has("--avant-apres") else []):
		if a.get("usage", "") == "usine_joueur":
			vues.append(["usine_joueur", ville.centre_parcelle(a), 0.75])
		if a.get("lieu", "") == "mairie_place":
			vues.append(["mairie", ville.centre_parcelle(a), 0.9])
	if ville.case_mine.x >= 0 and not OS.get_cmdline_user_args().has("--avant-apres"):
		for c in ville.decors:
			if ville.decors[c] == "eglise":
				vues.append(["eglise", Ville.ecran(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5), 0.8])
		vues.append(["mine", Ville.ecran(Ville.bloc_u(ville.case_mine.x) + 0.5, Ville.bloc_v(ville.case_mine.y) + 0.5), 0.5])
		vues.append(["gare", ville.centre_parcelle(ville._par_id.get("i0", {})) if ville._par_id.has("i0") else Vector2.ZERO, 0.55])
	for a in (ville.campagne if not OS.get_cmdline_user_args().has("--avant-apres") else []):
		if a["sous_type"] == "ferme":
			vues.append(["campagne", Ville.ecran(Ville.bloc_u(a["i"]) + 0.5, Ville.bloc_v(a["j"]) + 0.5), 0.5])
			break
	for v in vues:
		if v[1] == null:
			cadrer(ville.emprise_ville())
		elif v[1] is Rect2:
			cadrer(v[1])
		else:
			viser(v[1], v[2])
		montrer_noms = cam.zoom.x < 0.3
		for k in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := get_viewport().get_texture().get_image()
		img.save_png("%s/%s_%s.png" % [dossier, nom, v[0]])
	print("captures faites : ", vues.size())
	get_tree().quit()


## Contrôle d'échelle : tous les véhicules de ville alignés sur la rue devant la place, avec deux voitures.
func _defile_vehicules(dossier: String) -> void:
	var place := Vector2i.ZERO
	for c in ville.decors:
		if ville.decors[c] == "place":
			place = c
	var noms := ["res://assets/voitures/minerva_berline.png", "res://assets/vehicules/camionnette.png",
			"res://assets/vehicules/fourgonnette.png", "res://assets/vehicules/triporteur.png",
			"res://assets/vehicules/camion_laitier.png", "res://assets/vehicules/camion_brasserie.png",
			"res://assets/vehicules/autobus.png", "res://assets/vehicules/camion_plateau.png",
			"res://assets/vehicules/camion_citerne.png", "res://assets/voitures/montclair_utilitaire.png"]
	# au bord de la place, côté mairie, sur le pavé dégagé (rangée arrière de la case)
	var v := Ville.bloc_v(place.y) + 0.03
	var u0 := Ville.bloc_u(place.x) - 2.2
	for k in noms.size():
		var sp := Sprite2D.new()
		sp.texture = load(noms[k])
		sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		sp.scale = Vector2.ONE * Ville.VOITURE
		sp.flip_h = true
		sp.position = Ville.ecran(u0 + k * 0.36, v)
		sp.z_index = 5
		ville.objets.add_child(sp)
	viser(Ville.ecran(u0 + 1.6, v), 0.95)
	for k in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	DirAccess.make_dir_recursive_absolute(dossier)
	get_viewport().get_texture().get_image().save_png(dossier + "/vehicules_echelle.png")
	print("captures faites : 1")
	get_tree().quit()
