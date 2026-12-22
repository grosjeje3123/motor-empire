# Captures de l'écran d'accueil animé (0.10a13) : le menu à gauche, la caméra qui se promène dans la ville.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_accueil.gd -- /tmp/dossier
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
	for i in 60:
		await process_frame
	print("haltes : ", p._promenade_pts.size(), " barre visible : ", p.barre.visible)
	for k in 4:
		await create_timer(5.0).timeout
		root.get_texture().get_image().save_png(dossier + "/accueil_%d.png" % k)
	print("captures faites")
	quit()
