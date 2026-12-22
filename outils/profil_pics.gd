# Les à-coups de la partie qui tourne : ce que coûtent le passage d'un mois (_maj) et d'un trimestre (vignette,
# moteur, sauvegarde automatique, ville), et la régularité des images en vitesse rapide.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/profil_pics.gd -- [vitesse]
extends SceneTree
const E = preload("res://moteur/moteur.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _ms(debut: int) -> float:
	return (Time.get_ticks_usec() - debut) / 1000.0


func _essai() -> void:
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
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	for k in 4:
		jeu.world.offres = []
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
	for i in 60:
		await process_frame
	var d := Time.get_ticks_usec()
	for k in 5:
		p._maj()
	print("_maj (un mois) : %.1f ms" % (_ms(d) / 5.0))
	d = Time.get_ticks_usec()
	p._prendre_vignette()
	print("vignette : %.1f ms" % _ms(d))
	var carte = ecran.carte
	var r0 := Time.get_ticks_usec()
	jeu.world.offres = []
	var t_rafr := [0.0]
	var appel := func():
		pass
	var C = load("res://moteur/commandes.gd")
	var SV = load("res://moteur/sauvegarde.gd")
	var copie = SV.from_dict(SV.to_dict(jeu.world)) if SV.has_method("from_dict") else null
	if copie != null:
		d = Time.get_ticks_usec()
		C.advance(copie)
		print("  moteur seul (C.advance sur une copie) : %.1f ms" % _ms(d))
	d = Time.get_ticks_usec()
	jeu.sauver_auto()
	print("  sauvegarde automatique : %.1f ms" % _ms(d))
	var J = load("res://jeu/journal.gd")
	d = Time.get_ticks_usec()
	J.numero(jeu.dernier_rapport, jeu, {})
	print("  journal.numero : %.1f ms" % _ms(d))
	var nb_change := [0.0]
	var t_sig := func(_x = null):
		pass
	d = Time.get_ticks_usec()
	jeu.change.emit()
	print("  signal change (écrans à jour) : %.1f ms" % _ms(d))
	d = Time.get_ticks_usec()
	jeu.trimestre_joue.emit(jeu.dernier_rapport)
	print("  signal trimestre_joue (rapport, ville…) : %.1f ms" % _ms(d))
	p.fermer_fenetres()
	d = Time.get_ticks_usec()
	jeu.trimestre_suivant()
	var total := _ms(d)
	d = Time.get_ticks_usec()
	carte.rafraichir()
	var rafr := _ms(d)
	print("trimestre (moteur + sauvegarde + ville + journal) : %.1f ms ; carte.rafraichir seul : %.1f ms" % [total, rafr])
	p.fermer_fenetres()
	# régularité : vitesse rapide pendant 30 s
	var v: int = int(OS.get_cmdline_user_args()[0]) if OS.get_cmdline_user_args().size() > 0 else 3
	p.vitesse = v
	var temps := []
	var debut := Time.get_ticks_usec()
	var prec := debut
	var t0: int = jeu.world.t
	while Time.get_ticks_usec() - debut < 30_000_000:
		await process_frame
		var maintenant := Time.get_ticks_usec()
		temps.append(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0)
		prec = maintenant
		if p.calque_fenetres.get_child_count() > 0:
			p.fermer_fenetres()
	temps.sort()
	var n := temps.size()
	print("vitesse %d, %d images, %d trimestres passés : traitement médian %.1f ms, 95 %% %.1f ms, 99 %% %.1f ms, max %.1f ms" % [v, n, jeu.world.t - t0, temps[n / 2], temps[int(n * 0.95)], temps[int(n * 0.99)], temps[n - 1]])
	quit()
