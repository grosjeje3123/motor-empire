# Vues de contrôle de la 0.9a3 : atelier d'une concession (avant ouverture, puis après un an), carte avec la pastille.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_atelier.gd -- DOSSIER
extends SceneTree

const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp"
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.joueur.cash += 4000000.0
	for etude in [{"cmd": "design_model", "name": "Puce", "body": "citadine", "engine": "bi", "finish": "eco", "price": 3900},
			{"cmd": "design_model", "name": "Grand Large", "body": "berline", "engine": "4m", "finish": "luxe", "price": 11500}]:
		jeu.commande(etude)
		for t in 5:
			jeu.trimestre_suivant()
			for i in 3:
				await process_frame
			p.fermer_fenetres()
	for t in 4:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
	p.aller("ville")
	p._concession("residentiel")
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/avant.png")
	jeu.commande({"cmd": "open_garage", "district": "residentiel", "tariff": "modere"})
	p.fermer_fenetres()
	for t in 4:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
	p._concession("residentiel")
	for i in 12:
		await process_frame
	var corps = p.calque_fenetres.find_children("*", "ScrollContainer", true, false)
	if corps.size() > 0:
		corps[0].scroll_vertical = 520
	for i in 6:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/apres.png")
	p.fermer_fenetres()
	p.montrer_en_ville("lot:" + jeu.lot_de(jeu.joueur, "residentiel"))
	for i in 20:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/carte.png")
	quit()
