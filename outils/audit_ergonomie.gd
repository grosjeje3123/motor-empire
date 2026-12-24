# Audit d'ergonomie (0.10a22) : visite chaque écran au format de la tablette (1920 × 1200 unités), prend une capture
# et recense tout ce qui se touche (taille) et tout ce qui se lit (corps du texte). Écrit recensement.json.
#   xvfb-run -s "-screen 0 1920x1200x24" godot --path . --rendering-driver opengl3 --resolution 1920x1200 -s res://outils/audit_ergonomie.gd -- /dossier
extends SceneTree
const E = preload("res://moteur/moteur.gd")

var p
var jeu
var dossier := ""
var scenes := {}
var debords := []                # textes qui sortent de leur cadre, commandes hors de l'écran
var bulles := []                 # explications qui n'apparaissent qu'au survol de la souris


func _initialize() -> void:
	_essai.call_deferred()


func _attendre(n: int = 8) -> void:
	for i in n:
		await process_frame


func _rect(c: Control) -> Rect2:
	return c.get_global_transform() * Rect2(Vector2.ZERO, c.size)


## Ce qui reste visible d'un contrôle, une fois coupé par les zones défilantes et l'écran.
func _visible(c: Control) -> Rect2:
	var r := _rect(c).intersection(Rect2(Vector2.ZERO, root.get_visible_rect().size))
	var a := c.get_parent()
	while a != null and a is Node:
		if a is Control and (a.clip_contents or a is ScrollContainer):
			r = r.intersection(_rect(a))
		a = a.get_parent()
	return r


func _recenser(n: Node, cibles: Array, textes: Array) -> void:
	if n is CanvasItem and not n.visible:
		return
	if n is Control:
		var vis := _visible(n)
		if vis.size.x > 2 and vis.size.y > 2:
			var r := _rect(n)
			var genre := ""
			if n is BaseButton:
				genre = n.get_class()
			elif n is LineEdit or n is Slider or n is SpinBox or n is TabBar:
				genre = n.get_class()
			elif n.gui_input.get_connections().size() > 0 and n.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				genre = "zone"
			if genre != "" and n.mouse_filter != Control.MOUSE_FILTER_IGNORE:
				var texte := ""
				if n is Button:
					texte = n.text
				if texte == "" and n.tooltip_text != "":
					texte = "(" + n.tooltip_text.left(40) + ")"
				cibles.append({"genre": genre, "texte": texte.left(48), "l": snappedf(r.size.x, 0.1), "h": snappedf(r.size.y, 0.1),
						"inactif": n is BaseButton and n.disabled})
			if n is Label or n is RichTextLabel:
				var a := n.get_parent()
				while a != null and not (a is BaseButton or a is PanelContainer or a is ScrollContainer):
					a = a.get_parent()
				if a is BaseButton or a is PanelContainer:
					var ra: Rect2 = _rect(a).grow(3)
					if not ra.encloses(r):
						debords.append([n.text.left(30) if n is Label else n.get_parsed_text().left(30), snappedf(maxf(r.end.x - ra.end.x, ra.position.x - r.position.x), 1), snappedf(maxf(r.end.y - ra.end.y, ra.position.y - r.position.y), 1)])
			if genre != "" and genre != "zone" and not Rect2(Vector2.ZERO, root.get_visible_rect().size).grow(2).encloses(r) and vis.get_area() < r.get_area() * 0.98:
				var dans_defile := false
				var q := n.get_parent()
				while q != null:
					if q is ScrollContainer:
						dans_defile = true
					q = q.get_parent()
				if not dans_defile:
					debords.append(["HORS ÉCRAN " + (n.text.left(24) if n is Button else genre), snappedf(r.end.x, 1), snappedf(r.end.y, 1)])
			if n.tooltip_text.strip_edges() != "":
				bulles.append(n.tooltip_text)
			if n is Label and n.text.strip_edges() != "":
				textes.append({"corps": n.get_theme_font_size("font_size"), "n": n.text.length(), "t": n.text.left(40)})
			elif n is RichTextLabel and n.get_parsed_text().strip_edges() != "":
				textes.append({"corps": n.get_theme_font_size("normal_font_size"), "n": n.get_parsed_text().length(), "t": n.get_parsed_text().left(40)})
			elif n is Button and n.text.strip_edges() != "":
				textes.append({"corps": n.get_theme_font_size("font_size"), "n": n.text.length(), "t": n.text.left(40)})
			elif n is LineEdit:
				textes.append({"corps": n.get_theme_font_size("font_size"), "n": maxi(1, n.text.length()), "t": n.text.left(40)})
	for ch in n.get_children():
		_recenser(ch, cibles, textes)


func _scene(nom: String) -> void:
	await _attendre(10)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(dossier + "/" + nom + ".png")
	var cibles := []
	var textes := []
	# une fenêtre par-dessus tout : elle seule se touche
	var racine: Node = p
	if p.calque_fenetres.get_child_count() > 0:
		racine = p.calque_fenetres
	_recenser(racine, cibles, textes)
	scenes[nom] = {"cibles": cibles, "textes": textes, "bulles": bulles.duplicate(), "debords": debords.duplicate()}
	debords.clear()
	bulles.clear()
	print(nom, " : ", cibles.size(), " cibles, ", textes.size(), " textes")


func _calme() -> void:
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)


func _essai() -> void:
	dossier = OS.get_cmdline_user_args()[0]
	if OS.get_cmdline_user_args().size() > 1:
		load("res://jeu/style.gd").echelle_texte = float(OS.get_cmdline_user_args()[1])
	DirAccess.make_dir_recursive_absolute(dossier)
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").saisons = false
	await _attendre(40)
	await _scene("01_titre")
	p._options()
	await _scene("02_options")
	p.fermer_fenetres()
	root.get_node("Sons").guide = true
	p._fondation_usine()
	await _scene("03_fondation_usine")
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	await _scene("04_fondation_quartiers")
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	p._fondation_voiture()
	await _scene("05_premiere_voiture")
	p.ecrans["conception"]._lancer()
	await _attendre()
	p.fermer_fenetres()
	await _scene("06_ville_guide")
	_calme()
	jeu.trimestre_suivant()
	await _scene("07_premier_bilan")
	p.fermer_fenetres()
	root.get_node("Sons").guide = false
	p._guide_arreter()
	for t in 9:
		if t == 3:
			jeu.commande({"cmd": "change_capacity", "delta": 100}, false)
			jeu.commande({"cmd": "set_ad_budget", "amount": 20000}, false)
			jeu.commande({"cmd": "set_rd_budget", "amount": 60000}, false)
		if t < 8:
			_calme()
		jeu.trimestre_suivant()
		await _attendre(3)
		if t < 8:
			p.fermer_fenetres()
	await _scene("08_bilan_ordinaire")
	p.fermer_fenetres()
	p.vitesse = 0
	await _scene("09_ville")
	p._options()                       # 0.11a6 : les Options en cours de partie, plus longues que celles de l'écran titre
	await _attendre(6)
	await _scene("09b_options_en_partie")
	p.fermer_fenetres()
	var o: Array = jeu.world.offres.filter(func(x): return x["company"] == jeu.joueur.name)
	print("offres : ", o.map(func(x): return x.get("type", "?")))
	if not o.is_empty():
		p._fenetre_offre(o[0])
		await _scene("10_offre")
		p.fermer_fenetres()
	for e in ["production", "conception", "recherche", "catalogue", "finances", "reseau", "publicite", "concurrents"]:
		p.aller(e)
		await _scene("2_" + e)
	p.aller("production")
	for sec in ["agrandir", "ateliers", "reglages"]:
		if "section" in p.ecrans["production"]:
			p.ecrans["production"].section = sec
			p.ecrans["production"].rafraichir()
			await _scene("2_production_" + sec)
	p.aller("ville")
	var k: String = E.dealer_keys(jeu.joueur)[0]
	for essai in [["3_concession", func(): p._concession(k)], ["3_dossier_rival", func(): p._dossier(jeu.rivaux()[0])],
			["3_agenda", func(): p._agenda()], ["3_annuaire", func(): p._annuaire()], ["3_interlocuteur", func(): p.interlocuteur("directrice")],
			["3_salon", func(): p.salon()], ["3_bureau", func(): p.bureau()], ["3_musee", func(): p.musee()],
			["3_journal", func(): p.journal()], ["3_registre", func(): p.registre()], ["3_sauvegardes", func(): p._sauvegardes()],
			["3_a_decider", func(): p._decider()]]:
		p.fermer_fenetres()
		essai[1].call()
		await _scene(essai[0])
	p.fermer_fenetres()
	var f := FileAccess.open(dossier + "/recensement.json", FileAccess.WRITE)
	f.store_string(JSON.stringify({"ecran": [root.get_visible_rect().size.x, root.get_visible_rect().size.y], "scenes": scenes}))
	f.close()
	quit()
