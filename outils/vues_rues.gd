# 0.15a7 : la même rue en 1950, 1956, 1960 et 1968 ; et la ville de loin.
#   xvfb-run godot --path . --script res://outils/vues_rues.gd -- <dossier>
extends SceneTree
const Ville = preload("res://ville/ville.gd")
func _init() -> void:
	_go.call_deferred()
func _go() -> void:
	var jeu = root.get_node("Jeu")
	var dos: String = OS.get_cmdline_user_args()[0]
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	for i in 30:
		await process_frame
	jeu.regler_duree(1975)
	jeu.nouvelle_partie("Minerva", 7)
	var E = load("res://moteur/moteur.gd")
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ["residentiel", "centre"], "lots": {"residentiel": E.free_lots(jeu.world, "residentiel")[0], "centre": E.free_lots(jeu.world, "centre")[0]}})
	jeu.commande({"cmd": "design_model", "name": "Une", "body": "berline", "engine": "4s", "finish": "std", "price": 6900, "immediate": true})
	p.fermer_fenetres()
	p.etape = "jeu"
	p._maj()
	p.contemplation = true
	p.aller("ville")
	var carte = p._ecran("ville").carte
	for x in [[2, 1950], [24, 1956], [42, 1960], [74, 1968]]:
		jeu.world.t = x[0]
		jeu.change.emit()
		for z in [["rue", 0.62, "ouvrier"], ["centre", 0.45, "centre"], ["loin", 0.13, "centre"]]:
			carte.viser(carte.ville.centre_quartier(z[2]), z[1])
			for i in 50:
				await process_frame
			await RenderingServer.frame_post_draw
			root.get_texture().get_image().save_png("%s/%s_%d.png" % [dos, z[0], x[1]])
	quit()
