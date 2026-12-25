# 0.14a2 (sous xvfb-run, 1920 × 1200) : les ombres portées — cuites en une texture, de la hauteur des bâtiments, à la
# longueur de la saison ; les voitures et les passants qui s'assombrissent à l'ombre ; les ombres des nuages ; le
# réglage « Ombres » ; l'usine agrandie et l'îlot bâti qui recuisent.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")

var echecs := 0
var p
var jeu
var sons


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _photo(nom: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await _attendre(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


## La part de la texture cuite qui est à l'ombre (de 0 à 1).
func _couverture(ville) -> float:
	var o: PackedByteArray = ville._portees_octets
	if o.is_empty():
		return 0.0
	var s := 0
	for k in range(0, o.size(), 7):
		s += o[k]
	return float(s) / 255.0 / float(o.size() / 7)


## Attend la fin d'une cuisson demandée (ou rien, si aucune n'est en route).
func _cuisson(ville) -> void:
	await _attendre(3)
	var garde := 0
	while (ville._portees_demandees or ville._portees_en_cours) and garde < 600:
		await process_frame
		garde += 1
	await _attendre(2)


func _saison(t: int, carte) -> void:
	jeu.world.t = t
	jeu.mois = 1
	p._maj()
	jeu.change.emit()
	await _attendre(4)
	await _cuisson(carte.ville)


func _essai() -> void:
	print("Les bandes de hauteur")
	var v0 = Ville.new()
	var eg: Array = v0._bandes_batiment("res://assets/batiments/eglise.png", Ville.MONUMENTS["eglise"][0], Vector2(Ville.MONUMENTS["eglise"][1], Ville.MONUMENTS["eglise"][2]), false, 1.0)
	var hmin := 1e9
	var hmax := 0.0
	for b in eg:
		hmin = minf(hmin, b[2])
		hmax = maxf(hmax, b[2])
	_verifier(eg.size() >= 2 and eg.size() <= 6 and hmax > 1.5 * hmin and is_equal_approx(eg[0][0], -Ville.MONUMENTS["eglise"][1]) and is_equal_approx(eg[-1][1], Ville.MONUMENTS["eglise"][2]),
			"l'église : %d bandes d'un bord à l'autre de son emprise, la nef à %d et le clocher à %d" % [eg.size(), int(hmin), int(hmax)])
	var ch: Array = v0._bandes_batiment("res://assets/batiments/cheminee.png", Ville.MONUMENTS["cheminee"][0], Vector2(Ville.MONUMENTS["cheminee"][1], Ville.MONUMENTS["cheminee"][2]), false, 1.0)
	var hch := 0.0
	for b in ch:
		hch = maxf(hch, b[2])
	_verifier(hch > 300.0, "la cheminée d'usine garde sa hauteur (%d pixels de son image)" % int(hch))
	var co: Array = v0._bandes_batiment("res://assets/batiments/coron_a1.png", Ville.CORONS["coron_a1"][0], Vector2(Ville.CORONS["coron_a1"][1], Ville.CORONS["coron_a1"][2]), false, 0.5)
	var co_m: Array = v0._bandes_batiment("res://assets/batiments/coron_a1.png", Ville.CORONS["coron_a1"][0], Vector2(Ville.CORONS["coron_a1"][2], Ville.CORONS["coron_a1"][1]), true, 0.5)
	_verifier(co.size() >= 1 and co.size() == co_m.size() and absf(co[0][2] - co_m[-1][2]) < 1.0 and co[0][2] > 40.0 and co[0][2] < 140.0,
			"un coron à demi-échelle : %d bandes, %d pixels de haut ; retourné, les mêmes bandes dans l'autre sens" % [co.size(), int(co[0][2])])
	_verifier(v0._bandes_batiment("res://assets/batiments/inconnu.png", Vector2(100, 300), Vector2(80, 60), false, 1.0).size() == 1, "une image sans profil : une seule bande, de la hauteur de l'image")
	v0.free()

	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	sons = root.get_node("Sons")
	sons.guide = false
	sons.saisons = true
	sons.ombres = true
	sons.economie = false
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
	p.contempler(true)
	var carte = ecran.carte
	var ville = carte.ville

	print("La cuisson")
	await _saison(21, carte)                      # printemps 1955
	var op: Sprite2D = ville.ombre_portee
	_verifier(op.texture != null and op.visible and ville.portees_cuites >= 1 and ville.portees_comptees > 800,
			"une texture pour toute la ville : %d ombres, %d × %d points" % [ville.portees_comptees, op.texture.get_width() if op.texture else 0, op.texture.get_height() if op.texture else 0])
	_verifier(op.texture != null and maxi(op.texture.get_width(), op.texture.get_height()) <= 3072 and op.texture.get_image().get_format() == Image.FORMAT_R8,
			"3072 points au plus, un octet par point")
	_verifier(op.get_index() < ville.ombres.get_index() and ville.ombres.get_index() < ville.objets.get_index(), "sous les ombres de contact, elles-mêmes sous les dessins")
	_verifier(ville._groupes_portees.size() >= 4, "les usines ont leur groupe d'ombres (%d groupes)" % ville._groupes_portees.size())
	var conc: Array = ville._groupes_portees.filter(func(g): return g["noeud"] == null)
	_verifier(conc.size() >= 2 and conc.all(func(g): return g["compte"] == 1), "les concessions ont la leur (%d concessions en ville)" % conc.size())
	_verifier(ville.portees_ms[1] < 400 and ville.portees_maillage_max < 1500, "le premier maillage de toute la ville : %d ms ; une cuisson : %d ms de lecture et de mise en texture" % [ville.portees_maillage_max, ville.portees_ms[1]])
	# un point à l'ombre : juste à droite d'un bâtiment haut ; un point au soleil : un coin de campagne
	var a_l_ombre := 0
	var essais := 0
	for g in ville._groupes_portees:
		for o in g["ombres"]:
			if o[0] != "pied" or essais >= 40:
				continue
			var haut := 0.0
			for b in o[4]:
				haut = maxf(haut, b[2])
			if haut < 60.0:
				continue
			essais += 1
			var q: Vector2 = o[1] + Vector2(o[3], -o[3] * Ville.K) * 0.55 + ville.soleil * haut * 0.25
			if ville.ombre_au_plan(Ville.plan(q)) > 0.6:
				a_l_ombre += 1
	_verifier(essais == 40 and a_l_ombre >= 36, "à droite d'un bâtiment, on est à l'ombre (%d fois sur %d)" % [a_l_ombre, essais])
	_verifier(ville.ombre_au_plan(Vector2(-0.45, -0.45)) == 0.0 and ville.ombre_au_plan(Vector2(-50, 3)) == 0.0, "un coin de campagne est au soleil ; hors de la carte aussi")
	await _photo("1_printemps")

	print("Le soleil des saisons")
	var c_printemps := _couverture(ville)
	var l_printemps: float = ville.soleil.length()
	await _saison(22, carte)                      # été
	var c_ete := _couverture(ville)
	var l_ete: float = ville.soleil.length()
	var cuissons: int = ville.portees_cuites
	_verifier(l_ete < 0.7 * l_printemps and c_ete < c_printemps, "en été l'ombre est plus courte (%.2f contre %.2f) et couvre moins de sol (%.1f %% contre %.1f %%)" % [l_ete, l_printemps, 100 * c_ete, 100 * c_printemps])
	_verifier(ville.portees_ms[0] <= 5, "changer de saison ne refait aucun maillage (%d ms)" % ville.portees_ms[0])
	await create_timer(4.0).timeout
	_verifier(absf(ville.force_portees - carte.SOLEILS["ete"][1]) < 0.01, "elle est plus marquée, en fondu (opacité %.2f)" % ville.force_portees)
	var nu = carte._nuages
	_verifier(nu.cible > 0.1 and nu.visible and nu.force > 0.05 and nu.get_index() > ville.objets.get_index(), "les ombres des nuages passent sur la ville, par-dessus les toits (opacité %.2f)" % nu.force)
	var d0: Vector2 = nu._derive
	await create_timer(1.0).timeout
	_verifier(nu._derive != d0, "elles avancent")
	p.ville_vive = false                      # en jeu, hors contemplation : la pause arrête la ville
	p.contempler(false)
	await _attendre(4)
	d0 = nu._derive
	await create_timer(0.6).timeout
	_verifier(carte.allure == 0.0 and nu._derive == d0, "en pause, elles s'arrêtent")
	p.ville_vive = true
	p.contempler(true)
	await _photo("2_ete")
	await _saison(20, carte)                      # hiver
	var c_hiver := _couverture(ville)
	_verifier(ville.soleil.length() > 1.5 * l_printemps and c_hiver > c_printemps and ville.portees_cuites > cuissons,
			"en hiver elle est longue (%.2f) et couvre plus de sol (%.1f %%)" % [ville.soleil.length(), 100 * c_hiver])
	await create_timer(6.0).timeout
	_verifier(absf(ville.force_portees - carte.SOLEILS["hiver"][1]) < 0.01 and ville.force_portees < carte.SOLEILS["ete"][1] and ville.teinte_portees.b > 2.0 * ville.teinte_portees.r,
			"sous la neige elle pâlit et bleuit (opacité %.2f)" % ville.force_portees)
	_verifier(nu.cible == 0.0, "ciel couvert : plus d'ombres de nuages")
	await _photo("3_hiver")

	print("Voitures et passants à l'ombre")
	await _saison(21, carte)
	var circ = carte._circulation
	var vraie: Callable = circ.ombre
	_verifier(vraie.is_valid() and carte._pietons.ombre.is_valid(), "la circulation et les passants lisent la carte des ombres")
	if not circ.autos.is_empty():
		var a: Dictionary = circ.autos[0]
		circ.ombre = func(_q): return 1.0
		for k in 20:
			circ._placer(a)
		var sombre: float = a["sp"].modulate.r
		circ.ombre = func(_q): return 0.0
		for k in 30:
			circ._placer(a)
		_verifier(sombre < 0.78 and sombre > 0.6 and a["sp"].modulate.r > 0.98, "une voiture s'assombrit à l'ombre (%.2f) et retrouve sa couleur au soleil (%.2f)" % [sombre, a["sp"].modulate.r])
		circ.ombre = vraie
	else:
		_verifier(false, "aucune voiture en circulation pour l'essai")
	var pi = carte._pietons
	var g0: Dictionary = pi.gens[0]
	var vraie_p: Callable = pi.ombre
	pi.ombre = func(_q): return 1.0
	pi._poser(g0, Vector2(1, 0))
	var sombre_p: float = g0["sp"].modulate.r
	pi.ombre = func(_q): return 0.0
	pi._poser(g0, Vector2(1, 0))
	_verifier(sombre_p < 0.75 and g0["sp"].modulate.r > 0.98, "un passant aussi (%.2f, puis %.2f)" % [sombre_p, g0["sp"].modulate.r])
	pi.ombre = vraie_p
	var garees_ombre := 0
	for sp in carte._garees:
		if is_instance_valid(sp) and sp.modulate.r < 0.9:
			garees_ombre += 1
	_verifier(carte._garees.size() > 0 and garees_ombre > 0 and garees_ombre < carte._garees.size(), "des voitures garées à l'ombre, d'autres au soleil (%d sur %d à l'ombre)" % [garees_ombre, carte._garees.size()])

	print("L'usine agrandie")
	var c_avant := _couverture(ville)
	cuissons = ville.portees_cuites
	ville.regler_usine("usine_joueur", 1.0, true)
	await _cuisson(ville)
	var c_grande := _couverture(ville)
	_verifier(ville.portees_cuites > cuissons and c_grande > c_avant and ville.portees_ms[0] < 60, "au troisième stade, la chaufferie et le pont roulant jettent leur ombre : on recuit, et on ne remaille que l'usine (%d ms)" % ville.portees_ms[0])
	ville.regler_usine("usine_joueur", 0.9, true)
	await _cuisson(ville)
	_verifier(absf(_couverture(ville) - c_avant) < 0.0005, "revenue au deuxième stade, leurs ombres s'en vont (%.3f %%, %.3f %% agrandie, %.3f %% avant)" % [100 * _couverture(ville), 100 * c_grande, 100 * c_avant])
	cuissons = ville.portees_cuites
	ville.regler_usine("usine_joueur", 0.9, true)
	await _attendre(6)
	_verifier(ville.portees_cuites == cuissons, "rien ne change : rien n'est recuit")

	print("Le réglage « Ombres »")
	sons.ombres = false
	await _attendre(5)
	_verifier(not op.visible and ville.ombre_au_plan(Vector2(5, 5)) == 0.0 and nu.cible == 0.0 and ville.ombres.visible, "décoché : ni ombres portées ni nuages, les ombres de contact restent")
	sons.ombres = true
	await _attendre(5)
	_verifier(op.visible, "recoché : elles reviennent sans recuire")
	sons.economie = true
	await _saison(22, carte)
	_verifier(nu.cible == 0.0 and op.visible, "en mode économie : pas d'ombres de nuages, les ombres portées restent (une image)")
	sons.economie = false
	p._options()
	await _attendre(6)
	var cases := []
	var pile := [p]
	while not pile.is_empty():
		var n: Node = pile.pop_back()
		if n.has_meta("option_ombres"):
			cases.append(n)
		pile.append_array(n.get_children())
	_verifier(cases.size() == 1 and cases[0].button_pressed and cases[0].size.y >= 40.0, "la case des options")
	p.fermer_fenetres()

	print("Un îlot qui se bâtit")
	var cr = carte._croissance
	var site = null
	for s in cr.sites:
		if s["etat"] == "" and String(s["fam"]) != "pavillons":
			site = s
			break
	if site != null:
		cuissons = ville.portees_cuites
		var groupes: int = ville._groupes_portees.size()
		cr._ouvrir(site)
		site["etat"] = "chantier"
		cr._montrer(site, 0.5)
		await _cuisson(ville)
		var c_chantier := _couverture(ville)
		site["etat"] = "fini"
		cr._montrer(site, 1.0)
		await _cuisson(ville)
		_verifier(ville._groupes_portees.size() == groupes + 1 and _couverture(ville) > c_chantier, "en chantier il ne jette pas d'ombre ; fini, la sienne s'ajoute")
	else:
		_verifier(false, "aucun îlot à bâtir pour l'essai")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
