# 0.10a18 dans l'interface (sous xvfb-run) : la ville allégée (sol en un maillage, météo sur la carte graphique,
# passants hors écran ralentis) et des passants qui ne traversent plus les bâtiments.
# Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")
const Pietons = preload("res://jeu/pietons.gd")

var echecs := 0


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
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = false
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
	var carte = ecran.carte
	var ville = carte.ville

	print("Sol en un maillage")
	var m: ArrayMesh = ville.sol.maillage()
	_verifier(m.get_surface_count() == 1 and int(m.get_meta("sommets", 0)) > 20000, "le sol est un seul maillage (%d sommets)" % int(m.get_meta("sommets", 0)))
	carte.viser(ville.centre_parcelle(ville.parcelle(jeu.lot_de(jeu.joueur, jeu.joueur.dealers[0]))), 0.45)
	await _attendre(10)
	_verifier(ville.sol.visible, "au zoom moyen, c'est le sol vectoriel qui est montré")
	var avec := 0.0
	for i in 4:
		await process_frame
		avec += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	ville.sol.visible = false
	var sans := 0.0
	for i in 4:
		await process_frame
		sans += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	ville.sol.visible = true
	_verifier((avec - sans) / 4.0 <= 5.0, "le sol coûte %d appel(s) de dessin (près de 4 000 avant)" % int(round((avec - sans) / 4.0)))
	carte._sol_saison._materiaux(true)
	carte._sol_saison._poser_neige(1.0)
	_verifier(ville.sol.enneige and float(ville.sol.material.get_shader_parameter("neige")) == 1.0, "la neige se pose dans le shader du sol")
	carte._sol_saison._poser_neige(0.0)
	carte._sol_saison._materiaux(false)

	print("Météo")
	carte.meteo.regler("neige", true)
	carte.meteo._force = 0.999
	await _attendre(5)
	_verifier(carte.meteo._mm.instance_count == 920 and carte.meteo._mmi.visible, "grand froid : 920 flocons dans un seul MultiMesh")
	carte.set_process(false)             # 0.14a3 : la ville arrêtée pendant la mesure (la circulation fait varier le compte)
	await _attendre(3)
	var mn := 0.0
	for i in 4:
		await process_frame
		mn += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	carte.meteo._mmi.visible = false
	var ms := 0.0
	for i in 4:
		await process_frame
		ms += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	carte.set_process(true)
	_verifier((mn - ms) / 4.0 <= 3.0, "la neige coûte %d appel(s) de dessin (le voile et les flocons)" % int(round((mn - ms) / 4.0)))
	carte.meteo.regler("pluie")
	await _attendre(3)
	_verifier(carte.meteo._mm.instance_count == 330 and bool(carte.meteo._mat.get_shader_parameter("pluie")), "la pluie : 330 gouttes")
	carte.meteo.regler("")
	carte.meteo._force = 0.0
	await _attendre(3)
	_verifier(not carte.meteo._mmi.visible, "beau temps : rien à dessiner")

	print("Passants")
	var pi = carte._pietons
	var hors := 0
	for i in pi.gens.size():
		if pi._hors.size() > i and pi._hors[i] == 1:
			hors += 1
	_verifier(hors > 200, "hors de l'écran, %d passants n'avancent qu'une image sur huit" % hors)
	carte.set_process(false)
	var obs: Array = ville.obstacles
	var dedans := 0
	var ilots := 0
	for pas in 900:
		pi.avancer(1.0 / 30.0, 1.0)
		if pas % 30 != 0:
			continue
		for g in pi.gens:
			var q: Vector2 = g["p"]
			if g.has("zone"):
				for o: Rect2 in obs:
					if o.grow(-0.01).has_point(q):
						dedans += 1
						break
			else:
				for c in ville.urbain:
					if Rect2(Ville.bloc_u(c.x) + 0.02, Ville.bloc_v(c.y) + 0.02, 0.96, 0.96).has_point(q):
						ilots += 1
						break
	carte.set_process(true)
	_verifier(dedans == 0, "les flâneurs contournent la halle de la place du marché (%d positions dans un bâtiment)" % dedans)
	_verifier(ilots == 0, "les passants restent sur les trottoirs, front de mer compris (%d positions dans un îlot)" % ilots)
	var internes := 0
	for q in carte._rues:
		for v in carte._rues[q]:
			if ville.interne(v):
				internes += 1
	var sous_usine := 0
	for n in carte._voies_par_noeud:
		for v in carte._voies_par_noeud[n]:
			if ville.interne(v):
				sous_usine += 1
	_verifier(internes == 0 and sous_usine == 0, "ni passants ni voitures dans les rues sous l'usine Adler")
	var prom := false
	for k in 40:
		if Ville.voie(false, k)["type"] == "promenade" or Ville.voie(true, k)["type"] == "promenade":
			prom = true
			var selon_u: bool = Ville.voie(true, k)["type"] == "promenade"
			var vo := Ville.voie(selon_u, k)
			var a := Vector2i(0, k) if selon_u else Vector2i(k, 0)
			var b := Vector2i(1, k) if selon_u else Vector2i(k, 1)
			var cote := int(signf(vo["decalage"]))
			var t: Vector2 = Pietons.trottoir(a, b, cote)
			var d: float = absf(t.y if selon_u else t.x)
			_verifier(absf(d - (vo["ecart"] / 2.0 + 0.022)) < 0.001, "promenade : le trottoir côté ville est au bord des îlots")
			break
	_verifier(prom, "la carte a une promenade")

	print("Train et tracteurs en images (0.10a20)")
	var trn = carte._train
	trn._sortant = false
	trn.etat = "a_quai"
	trn.tete = 0.08
	trn._minuteur = 99.0
	trn.avancer(0.0, 1.0)
	await _attendre(2)
	var images := 0
	for v in trn.vehicules:
		if v._sp != null and v._sp.texture != null and "assets/vehicules/train_" in v._sp.texture.resource_path:
			images += 1
	_verifier(images == 4, "les quatre véhicules de la rame sont des images (%d)" % images)
	_verifier("_av" in trn.vehicules[0]._sp.texture.resource_path and "voiture_av" in trn.vehicules[3]._sp.texture.resource_path, "arrivé en gare : vu de l'avant")
	trn._sortant = true
	trn.etat = "depart"
	trn.avancer(0.0, 1.0)
	await _attendre(2)
	_verifier("loco_ar" in trn.vehicules[0]._sp.texture.resource_path and "voiture_ar" in trn.vehicules[3]._sp.texture.resource_path
			and "voiture_av" in trn.vehicules[2]._sp.texture.resource_path, "au départ : vu de l'arrière, feux rouges sur la dernière voiture seulement")
	var tc = carte._tracteurs
	tc.regler("ete")
	tc.avancer(0.1, 1.0)
	await _attendre(2)
	var e0 = tc.engins[0]
	_verifier(e0.texture != null and "voitures3d/tracteur_moisson" in e0.texture.resource_path and e0.hframes == 4, "en été, le tracteur tire sa moissonneuse-lieuse (modèle 3D, seize vues)")
	var caps := {}
	for k in 16:
		e0.cap(Vector2.from_angle(TAU * k / 16.0))
		caps[e0.frame] = true
	_verifier(caps.size() == 16, "il a une vue pour chaque direction")
	var tourne := false
	for k in 3000:
		tc.avancer(0.1, 1.0)
		tourne = tourne or tc.chantiers.any(func(c): return c.has("virage"))
	_verifier(tourne, "il fait demi-tour en bout de champ")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
