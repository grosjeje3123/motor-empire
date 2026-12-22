# Vues de contrôle de la ville vivante (0.8a14) : place du marché, digue, rue du centre, cimetière. Sous xvfb-run :
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_ville_vivante.gd -- DOSSIER
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var dossier: String = OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else "/tmp"
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	jeu.commande({"cmd": "found", "capacity": 300, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	for t in 20:
		jeu.world.offres.clear()
		jeu.trimestre_suivant()
		p.fermer_fenetres()
	p.aller("ville")
	var carte = ville.carte
	var v: Ville = carte.ville
	for i in 1500:
		carte._process(0.1)
	var vues := []
	for c in v.decors:
		if v.decors[c] == "place":
			vues.append(["place", Vector2(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5), 0.75])
			vues.append(["centre", Vector2(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5), 0.32])
		if v.decors[c] == "square" and vues.filter(func(x): return x[0] == "square").is_empty():
			vues.append(["square", Vector2(Ville.bloc_u(c.x) + 0.5, Ville.bloc_v(c.y) + 0.5), 0.8])
	if not v.digues.is_empty():
		var d: Rect2 = v.digues[v.digues.size() / 2]
		vues.append(["digue", d.get_center(), 0.8])
	if v.case_cimetiere.x >= 0:
		vues.append(["cimetiere", Vector2(Ville.bloc_u(v.case_cimetiere.x) + 0.5, Ville.bloc_v(v.case_cimetiere.y) + 0.5), 0.55])
		vues.append(["cimetiere_loin", Vector2(Ville.bloc_u(v.case_cimetiere.x) + 0.5, Ville.bloc_v(v.case_cimetiere.y) + 0.5), 0.2])
	for vue in vues:
		carte.viser(Ville.ecran(vue[1].x, vue[1].y), vue[2])
		for i in 40:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s.png" % [dossier, vue[0]])
		print("vue ", vue[0])
	quit()
