# Captures des équipements de quartier (0.10a11).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_equipements.gd -- /tmp/dossier
extends SceneTree


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	root.get_node("Sons").guide = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	var carte = p.ecrans["ville"].carte
	var ville = carte.ville
	print("équipements : ", ville.equip_cases)
	var Ville = load("res://ville/ville.gd")
	for c in ville.equip_cases:
		carte.viser(Ville.ecran(Ville.bloc_u(c.x) + 0.8, Ville.bloc_v(c.y) + 0.8) + Vector2(0, -80), 0.6)
		await create_timer(1.5).timeout
		root.get_texture().get_image().save_png(dossier + "/%s.png" % ville.equip_cases[c])
	print("captures faites")
	quit()
