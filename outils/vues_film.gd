# Captures du film de la ville (0.10a6).
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/vues_film.gd -- /tmp/dossier
extends SceneTree
# (outil de capture dérivé de tests/test_interface_10a6.gd)

const E = preload("res://moteur/moteur.gd")

var echecs := 0
var p
var jeu


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 3) -> void:
	for i in n:
		await process_frame


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.joueur.cash += 8000000.0
	E.buy_capacity(jeu.joueur, 600)        # 0.10a21 : au-delà d'une tranche de 300, directement dans le moteur
	var cr = ecran.carte._croissance
	for t in 26:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		cr.avancer(0.1, 0.3)
	var bati: int = cr.compte("fini") + cr.compte("chantier")
	_verifier(bati > 0, "la ville a grandi (%d îlots bâtis ou en chantier)" % bati)

	var dossier: String = OS.get_cmdline_user_args()[0]
	DirAccess.make_dir_recursive_absolute(dossier)
	p.film_ville()
	for k in 4:
		await create_timer(4.0).timeout
		root.get_texture().get_image().save_png(dossier + "/film_%d.png" % k)
	print("captures faites")
	quit()
