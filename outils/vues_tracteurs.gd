# Captures des travaux des champs : labour (printemps) et moisson (été), vus de près.
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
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
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var carte = p.ecrans["ville"].carte
	var tr = carte._tracteurs
	for vue in [["labour", 5], ["moisson", 6]]:
		jeu.world.t = vue[1]
		await create_timer(1.0).timeout
		var c: Dictionary = tr.chantiers[0]
		var ch: Dictionary = tr.champs[c["champ"]]
		carte.viser(Ville.ecran(ch["centre"].x, ch["centre"].y), 0.45)
		await create_timer(8.0).timeout
		root.get_texture().get_image().save_png("%s/%s.png" % [dossier, vue[0]])
		print("vue ", vue[0], " : ", tr.travail, ", ", tr.champs.size(), " champs, chantier ", c["k"], "/", c["passes"].size())
	quit()
