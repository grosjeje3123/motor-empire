# Coût de chaque événement de la chronique (et des saisons) : appels de dessin et temps des scripts de la carte,
# la caméra posée là où l'événement se voit.
#   xvfb-run godot --path . --rendering-driver opengl3 --resolution 1920x1080 -s res://outils/profil_evenements.gd
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")
const Ville = preload("res://ville/ville.gd")

var temps := {}


func _initialize() -> void:
	_essai.call_deferred()


func _t(nom: String, debut: int) -> void:
	temps[nom] = temps.get(nom, 0) + Time.get_ticks_usec() - debut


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
	var carte = ecran.carte
	var ville = carte.ville
	var centre: Vector2 = ville.centre_quartier("centre")
	var plage := centre
	if ville.ligne_cote >= 0:
		plage = Ville.ecran(Ville.axe_u(ville.ligne_cote) + 0.6, Ville.axe_v(ville.gh) * 0.5)
	var cas := [["été 1950 (rien)", 2, centre]]
	for h in D.CHRONIQUE:
		if h[5] != "":
			cas.append([h[5], h[0], plage if h[5] in ["foule_plage", "course"] else centre])
	cas.append(["été, la plage (sans foule)", 2, plage])
	cas.append(["automne, pluie", 3, centre])
	cas.append(["été 1951, campagne (moisson)", 6, Ville.ecran(Ville.axe_u(ville.gw) * 0.2, Ville.axe_v(ville.gh) * 0.85)])
	cas.append(["hiver sans événement", 4 * 2 + 0, centre])
	for k in cas:
		jeu.world.t = k[1]
		carte.viser(k[2], 0.45)
		for i in 60:
			await process_frame
		if k[0] == "pavoise":
			jeu.mois = 1                   # juillet : le défilé du 14 Juillet passe
			carte._calendrier.regler(jeu.mois_annee(), carte)
			for i in 200:
				await process_frame
		if k[0] == "meeting":
			for i in 600:
				await process_frame
				if carte._large.avion.visible:
					break
			carte.viser(carte._large.avion.position, 0.45)
			for i in 5:
				await process_frame
		temps = {}
		var n := 60
		var appels := 0.0
		var objets := 0.0
		var prims := 0.0
		var proc := 0.0
		carte.set_process(false)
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

		carte.set_process(true)
		var somme := 0
		for x in temps:
			somme += temps[x]
		var cles := temps.keys()
		cles.sort_custom(func(a, b): return temps[a] > temps[b])
		var top := []
		for x in cles.slice(0, 3):
			top.append("%s %.2f" % [x, temps[x] / 1000.0 / n])
		print("%-28s appels %5d  scripts %.2f ms  (%s)" % [k[0], int(appels / n), somme / 1000.0 / n, ", ".join(top)])
	quit()
