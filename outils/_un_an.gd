extends SceneTree
const D = preload("res://moteur/D.gd")
const Ville = preload("res://ville/ville.gd")
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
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
	jeu.joueur.cash += 3000000.0
	for t in 4:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	var total := 0
	for essai in 8:
		p.fermer_fenetres()
		var t0: int = jeu.world.t
		p._annee()
		for i in 5:
			await process_frame
		var fen := []
		for ch in p.calque_fenetres.get_children():
			for l in ch.find_children("*", "Label", true, false):
				if l.text.begins_with("Bilan"):
					fen.append(l.text)
		total += jeu.world.t - t0
		print("Un an depuis %s : %d trimestre(s) joué(s) ; raison du dernier : « %s » ; %s" % [str(t0), jeu.world.t - t0, jeu.raison(jeu.dernier_rapport), str(fen)])
		if jeu.finie():
			break
	print("moyenne : %.2f trimestres par clic" % (total / 8.0))
	quit()
