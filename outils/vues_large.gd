# Vues de contrôle de la 0.9a5 : les bateaux au large et l'avion de tourisme, en été.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_large.gd -- DOSSIER
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")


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
	jeu.joueur.cash += 3000000.0
	var v = p.ecrans["ville"]
	for t in 2:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.aller("ville")
	v.selection = ""
	v.rafraichir()
	var lg = v.carte._large
	print("bateaux ", lg.bateaux.size(), " mer u ", lg._u_min, "-", lg._u_max, " v ", lg._v_min, "-", lg._v_max)
	for k in lg.bateaux.size():
		v.carte.viser(lg.bateaux[k]["noeud"].position, 0.9)
		await create_timer(2.0).timeout
		v.carte.viser(lg.bateaux[k]["noeud"].position, 0.9)
		for i in 3:
			await process_frame
		root.get_texture().get_image().save_png(dossier + "/bateau_%d.png" % k)
	lg._attente = 0.0
	await create_timer(7.0).timeout
	v.carte.viser(lg.avion.position + Vector2(0, -lg.HZ * 0.75), 0.55)
	for i in 3:
		await process_frame
	root.get_texture().get_image().save_png(dossier + "/avion.png")
	print("avion visible ", lg.avion.visible, " ", lg._vol)
	quit()
