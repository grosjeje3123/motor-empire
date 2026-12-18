# Image de la ville seule, plein écran, sans interface : fond des maquettes d'écran.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/fond_maquette.gd -- --sortie=/chemin
extends SceneTree

const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_faire.call_deferred()


func _faire() -> void:
	var sortie := "/tmp"
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sortie="):
			sortie = a.substr(9)
	var jeu = root.get_node("Jeu")
	jeu.nouvelle_partie("Minerva")
	var w = jeu.world
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ["centre", "touristique"],
			"lots": {"centre": E.free_lots(w, "centre")[0], "touristique": E.free_lots(w, "touristique")[0]}})
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	for i in 14:
		jeu.trimestre_suivant()
		w.offres.clear()
	var carte = load("res://jeu/carte.gd").new()
	carte.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.add_child(carte)
	for i in 40:
		await process_frame
	carte.calque.visible = false
	for vue in [["ville", "centre", 0.34, Vector2(0.6, 0.9)], ["ensemble", "", 0.0, Vector2.ZERO], ["usine", "industriel", 0.42, Vector2(-0.4, -0.6)]]:
		if vue[1] == "":
			carte.ajuster()
		else:
			carte.viser(carte.ville.centre_quartier(vue[1]) + vue[3] * carte.ville.L, vue[2])
		for i in 900:
			carte._process(0.1)
		for i in 20:
			await process_frame
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/fond_%s.png" % [sortie, vue[0]])
	quit()
