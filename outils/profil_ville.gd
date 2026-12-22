# Profil d'une image de la ville : temps de chaque morceau de carte._process, appels de dessin, nœuds.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/profil_ville.gd -- [eco] [zoom] [trimestres]
extends SceneTree
const E = preload("res://moteur/moteur.gd")

var temps := {}


func _initialize() -> void:
	_essai.call_deferred()


func _t(nom: String, debut: int) -> void:
	temps[nom] = temps.get(nom, 0) + Time.get_ticks_usec() - debut


func _essai() -> void:
	var args := OS.get_cmdline_user_args()
	var eco := args.size() > 0 and args[0] == "eco"
	var z: float = float(args[1]) if args.size() > 1 else 0.45
	var trimestres: int = int(args[2]) if args.size() > 2 else 8
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").economie = eco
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
	for k in trimestres:
		jeu.world.offres = []
		jeu.trimestre_suivant()
		await process_frame
		p.fermer_fenetres()
	var carte = ecran.carte
	carte.rafraichir()
	carte.viser(carte.ville.centre_parcelle(carte.ville.parcelle(jeu.lot_de(jeu.joueur, jeu.joueur.dealers[0]))), z)
	for i in 120:
		await process_frame
	carte.set_process(false)
	var n := 240
	var appels := 0.0
	var objets := 0.0
	var prims := 0.0
	var proc := 0.0
	var debut_total := Time.get_ticks_usec()
	for f in n:
		var delta := 1.0 / 60.0
		var d := Time.get_ticks_usec()
		carte.ville.regler_detail(carte.zoom); _t("ville.regler_detail", d); d = Time.get_ticks_usec()
		carte._regler_saison(); _t("_regler_saison", d); d = Time.get_ticks_usec()
		var vu := Rect2(-carte.monde.position / carte.zoom, carte.size / carte.zoom).grow(160.0)
		carte._circulation.avancer(delta, vu); _t("circulation", d); d = Time.get_ticks_usec()
		if carte.zoom < carte.SEUIL_POINTS:
			carte.calque.queue_redraw()
		carte._pietons.avancer(delta, carte.zoom, vu); _t("pietons", d); d = Time.get_ticks_usec()
		carte._large.avancer(delta, carte.zoom); _t("large", d); d = Time.get_ticks_usec()
		carte._plage.avancer(delta, carte.zoom); _t("plage", d); d = Time.get_ticks_usec()
		carte._chronique.avancer(delta, carte.zoom); _t("chronique", d); d = Time.get_ticks_usec()
		carte._tracteurs.avancer(delta, carte.zoom); _t("tracteurs", d); d = Time.get_ticks_usec()
		carte._croissance.avancer(delta, carte.zoom); _t("croissance", d); d = Time.get_ticks_usec()
		carte._chantiers.avancer(delta); _t("chantiers", d); d = Time.get_ticks_usec()
		carte._calendrier.regler(jeu.mois_annee(), carte)
		carte._calendrier.avancer(delta, carte.zoom); _t("calendrier", d); d = Time.get_ticks_usec()
		carte._train.avancer(delta, carte.zoom); _t("train", d); d = Time.get_ticks_usec()
		if is_instance_valid(carte._fumees):
			carte._fumees.avancer(delta, carte.zoom)
		_t("fumees", d); d = Time.get_ticks_usec()
		carte._greve.avancer(delta); _t("greve", d); d = Time.get_ticks_usec()
		carte._publicite.avancer(carte.zoom); _t("publicite", d); d = Time.get_ticks_usec()
		carte._mobilier.regler(carte.zoom)
		carte._mobilier.avancer(delta); _t("mobilier", d); d = Time.get_ticks_usec()
		for q in carte._autos:
			carte._circuler(q, delta)
		_t("_circuler (voitures)", d); d = Time.get_ticks_usec()
		carte._circuler_campagne(delta); _t("_circuler_campagne", d); d = Time.get_ticks_usec()
		carte._rouler_essais(delta); _t("_rouler_essais", d); d = Time.get_ticks_usec()
		if carte._coups != null:
			carte._coups.avancer(delta, carte.zoom)
		_t("coups", d); d = Time.get_ticks_usec()
		await process_frame
		appels += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
		objets += Performance.get_monitor(Performance.RENDER_TOTAL_OBJECTS_IN_FRAME)
		prims += Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)
		proc += Performance.get_monitor(Performance.TIME_PROCESS)
	var total := Time.get_ticks_usec() - debut_total
	var cles := temps.keys()
	cles.sort_custom(func(a, b): return temps[a] > temps[b])
	var somme := 0
	for k in cles:
		somme += temps[k]
	print("== %s, zoom %.2f, %d trimestres, %s ==" % ["économie" if eco else "complet", z, trimestres, jeu.date_courte() if jeu.has_method("date_courte") else str(jeu.world.t)])
	print("carte._process : %.2f ms par image" % (somme / 1000.0 / n))
	for k in cles:
		if temps[k] / n >= 20:
			print("  %-24s %6.2f ms" % [k, temps[k] / 1000.0 / n])
	print("autres _process (moteur) : %.2f ms" % (proc / n * 1000.0))
	print("image complète (logiciel) : %.1f ms" % (total / 1000.0 / n))
	print("appels de dessin %d, objets %d, primitives %d" % [int(appels / n), int(objets / n), int(prims / n)])
	var noeuds := Performance.get_monitor(Performance.OBJECT_NODE_COUNT)
	var sprites := 0
	var visibles := 0
	var materiaux := 0
	var textures := {}
	var vu := Rect2(-carte.monde.position / carte.zoom, carte.size / carte.zoom)
	var pile: Array = [carte.monde]
	while not pile.is_empty():
		var nd: Node = pile.pop_back()
		for c in nd.get_children():
			pile.append(c)
		if nd is Sprite2D:
			sprites += 1
			if (nd as Sprite2D).is_visible_in_tree():
				visibles += 1
				if (nd as Sprite2D).material != null:
					materiaux += 1
				textures[(nd as Sprite2D).texture] = true
	print("nœuds %d, sprites %d (visibles %d, avec matériau %d, textures distinctes %d)" % [int(noeuds), sprites, visibles, materiaux, textures.size()])
	print("piétons %d, voitures en circulation %d" % [carte._pietons.gens.size(), carte._circulation.autos.size()])
	print("fenêtre %s, vue du monde %s" % [str(root.size), str(vu.size)])
	var msol: ArrayMesh = carte.ville.sol.maillage()
	print("sol : %d sommets, enregistré en %.0f ms" % [int(msol.get_meta("sommets", 0)), float(msol.get_meta("ms", 0.0))])
	# d'où viennent les appels de dessin : on cache une famille à la fois
	var familles := {}
	for c in carte.ville.objets.get_children():
		var cle := "autre"
		if c is Sprite2D and (c as Sprite2D).texture != null:
			var ch: String = (c as Sprite2D).texture.resource_path
			if ch == "" and (c as Sprite2D).texture is AtlasTexture:
				var at: AtlasTexture = (c as Sprite2D).texture
				cle = "atlas " + (at.atlas.resource_path.get_file() if at.atlas else "?")
			elif ch == "":
				cle = "texture créée " + (c as Sprite2D).texture.get_class()
			elif "/pietons/" in ch:
				cle = "piétons"
			elif "arbre_" in ch or "bosquet_" in ch:
				cle = "arbres"
			elif "/voitures" in ch:
				cle = "voitures"
			else:
				cle = ch.get_base_dir().get_file()
			if c.has_meta("decor"):
				cle += " (décor)"
		else:
			cle = c.get_class() + ("" if c.get_script() == null else " " + String(c.get_script().resource_path.get_file()))
			if c.get_script() == null and c.get_child_count() > 0:
				var enf = c.get_child(0)
				cle += " [%d enfants : %s %s]" % [c.get_child_count(), enf.get_class(), "" if enf.get_script() == null else (String(enf.get_script().resource_path.get_file()) + ":" + str(enf.get_script().get_global_name()) + str(enf.get_script()))]
		if not familles.has(cle):
			familles[cle] = []
		familles[cle].append(c)
	var base := await _appels()
	print("appels de dessin, base : %d" % base)
	var rangs := []
	for cle in familles:
		var l: Array = familles[cle]
		var avant := []
		for c in l:
			avant.append(c.visible)
			c.visible = false
		var sans := await _appels()
		for i in l.size():
			l[i].visible = avant[i]
		rangs.append([base - sans, cle, l.size()])
	for nd in [carte.ville.sol, carte.ville.sol_cuit, carte.ville.objets, carte.calque, p.barre, p.barre_bas]:
		if nd == null:
			continue
		var v0: bool = nd.visible
		nd.visible = false
		var sans := await _appels()
		nd.visible = v0
		rangs.append([base - sans, "[nœud] " + nd.name + " " + nd.get_class(), 1])
	for c in carte.ville.get_children():
		if c == carte.ville.objets or c == carte.ville.sol or c == carte.ville.sol_cuit:
			continue
		var v1: bool = c.visible
		c.visible = false
		var sans := await _appels()
		c.visible = v1
		var sc = c.get_script()
		for nom_ref in [["plage.sable", carte._plage.sable], ["plage.debout", carte._plage.debout], ["tracteurs.sol", carte._tracteurs.sol],
				["croissance.sol", carte._croissance.sol], ["large.vagues", carte._large.vagues], ["calendrier.defile", carte._calendrier.defile], ["calendrier.bande", carte._calendrier.bande]]:
			if nom_ref[1] == c:
				sc = null
				c.name = nom_ref[0]
		rangs.append([base - sans, "[ville] " + c.name + " " + c.get_class() + ("" if sc == null else " " + str(sc.resource_path) + " " + str(sc)), c.get_child_count()])
	rangs.sort_custom(func(a, b): return a[0] > b[0])
	for r in rangs:
		if r[0] >= 5:
			print("  %5d appels  %-40s (%d)" % r)
	quit()


func _appels() -> int:
	for i in 3:
		await process_frame
	var s := 0.0
	for i in 4:
		await process_frame
		s += Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	return int(s / 4)
