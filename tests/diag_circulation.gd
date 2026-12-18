# Mesure de la circulation (pas un test) : nombre de voitures en ville après quelques années de ventes, et temps de
# calcul d'un pas de circulation. Sous xvfb-run, comme les tests d'interface :
#   godot --path . --rendering-driver opengl3 --script res://tests/diag_circulation.gd
extends SceneTree

const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	var jeu = root.get_node("Jeu")
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)       # toujours la même partie : les mesures se comparent
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	jeu.commande({"cmd": "found", "capacity": 300, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.etape = "jeu"
	for t in 24:
		jeu.world.offres.clear()
		jeu.trimestre_suivant()
		p.fermer_fenetres()
	p.aller("ville")
	var carte = ville.carte
	# « -- centre=24 quartier=18 base=6 racine=0.65 par_rue=9 » : essayer d'autres densités
	for arg in OS.get_cmdline_user_args():
		if "=" in arg and carte.densite.has(arg.get_slice("=", 0)):
			carte.densite[arg.get_slice("=", 0)] = float(arg.get_slice("=", 1))
	print("densité : ", carte.densite)
	var maxi := 0
	for i in 4000:
		carte._process(0.1)
		maxi = maxi(maxi, carte._circulation.autos.size())
	var n: int = carte._circulation.autos.size()
	# bouchons : part des voitures à l'arrêt, relevée toutes les 5 s pendant 5 minutes, par quartier
	var arretees := {}
	var presentes := {}
	var bloquees := 0
	for k in 60:
		for i in 50:
			carte._process(0.1)
		for a in carte._circulation.autos:
			presentes[a["q"]] = presentes.get(a["q"], 0) + 1
			if a["v"] < 0.01:
				arretees[a["q"]] = arretees.get(a["q"], 0) + 1
			if a.get("attente", 0.0) > 2.5:
				bloquees += 1
	for q in presentes:
		print("  %-12s %3d rues, %5.1f voitures en moyenne, %4.1f %% à l'arrêt" % [q, carte._rues[q].size(), presentes[q] / 60.0, 100.0 * arretees.get(q, 0) / presentes[q]])
	print("  voitures arrêtées depuis plus de 2,5 s (relevés cumulés) : %d" % bloquees)
	print("  voitures retirées d'un bouchon depuis le début : %d ; parties par la route : %d ; arrivées : %d" % [carte._circulation.rangees, carte._circulation.sorties_prises, carte._circulation.entrees])
	var t0 := Time.get_ticks_usec()
	for i in 300:
		carte._circulation.avancer(0.016)
	var pas := (Time.get_ticks_usec() - t0) / 300.0
	t0 = Time.get_ticks_usec()
	for i in 300:
		carte._process(0.016)
	var image := (Time.get_ticks_usec() - t0) / 300.0
	print("T%d : %d voitures en ville (%d au plus), %d sur les routes ; pas de circulation %.0f µs ; _process de la carte %.0f µs" % [
			jeu.world.t, n, maxi, carte._ruraux.size(), pas, image])
	var mob = carte._mobilier
	if mob != null:
		print("mobilier : %s ; %d objets" % [str(mob.compte), mob.sprites.size()])
	print("objets de la ville : %d nœuds" % carte.ville.objets.get_child_count())
	quit()
