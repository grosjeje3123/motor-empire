# 0.10a23 (sous xvfb-run, 1920 × 1200) : la fondation dans le nouvel ordre (marque, quartiers, voiture, usine conseillée
# par Lucien), la barre du haut qui ne déborde pas, « Annuler » sur une dépense, l'appui long qui montre une infobulle,
# l'alerte de pertes qui compte les trimestres.   -- <dossier> [échelle du texte] : enregistre aussi des captures.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")

var echecs := 0
var p
var jeu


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


func _textes(n: Node, out: Array = []) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	elif n is Button:
		out.append(n.text)
	for ch in n.get_children():
		_textes(ch, out)
	return " ".join(out)


func _boutons(n: Node, debut: String, out: Array = []) -> Array:
	if n is CanvasItem and not n.visible:
		return out
	if n is Button and n.text.begins_with(debut):
		out.append(n)
	for ch in n.get_children():
		_boutons(ch, debut, out)
	return out


func _calme() -> void:
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)


func _essai() -> void:
	if OS.get_cmdline_user_args().size() > 1:
		S.echelle_texte = float(OS.get_cmdline_user_args()[1])
	Input.emulate_touch_from_mouse = true
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()

	print("Fondation : la voiture d'abord, l'usine ensuite")
	p._fondation_usine()
	await _attendre()
	_verifier(not ("Choisissez votre usine" in _textes(p.calque_fenetres)), "la première fenêtre ne demande plus la taille de l'usine")
	await _photo("1_marque")
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	await _attendre(10)
	_verifier(conc.body == "coupe", "ouvrier et bourgeois : l'étude propose un coupé")
	_verifier("Atelier, 100 places" in _textes(conc), "la fiche du projet annonce déjà l'Atelier")
	conc.dessiner()                                 # 0.16a5 : les projets d'abord ; on passe au dessin
	await _attendre(10)
	var tx := _textes(conc)
	_verifier("Usine conseillée" in tx and "Atelier · 100 places" in tx, "le bureau d'études annonce l'usine conseillée (Atelier)")
	_verifier(_boutons(conc, "Continuer : dimensionner l'usine").size() == 1, "le bouton mène à l'usine")
	await _photo("2_voiture")
	_boutons(conc, "Continuer : dimensionner l'usine")[0].pressed.emit()
	await _attendre(8)
	var tf := _textes(p.calque_fenetres)
	_verifier("Dimensionnez votre usine" in tf and "Lucien" in tf and "voitures par trimestre" in tf, "Lucien chiffre les trois usines")
	_verifier(p._carte_usine[100].button_pressed and "conseillée" in _textes(p._carte_usine[100]), "l'Atelier est conseillé et présélectionné")
	_verifier(jeu.joueur.models.is_empty() and jeu.joueur.capacity == 200, "rien n'est encore engagé")
	await _photo("3_usine")
	var caisse_200: float = jeu.joueur.cash
	_boutons(p.calque_fenetres, "Lancer la production")[0].pressed.emit()
	await _attendre(8)
	_verifier(jeu.joueur.capacity == 100 and jeu.joueur.models.size() == 1, "la production est lancée dans l'Atelier (%d places)" % jeu.joueur.capacity)
	_verifier(is_equal_approx(jeu.joueur.cash, caisse_200 + 100 * load("res://moteur/D.gd").FOUNDING_UNIT - jeu.joueur.models[0].dev_cost),
			"la trésorerie est celle d'une fondation à 100 places")
	var r: Dictionary = jeu.commande({"cmd": "resize_foundation", "capacity": 300}, false)
	_verifier(not r["ok"], "l'usine ne se choisit plus une fois la voiture lancée")
	p.fermer_fenetres()

	print("Barre du haut")
	p.vitesse = 0
	await _attendre()
	_verifier(p.barre.get_combined_minimum_size().x <= root.get_visible_rect().size.x, "la barre tient dans l'écran (%d sur %d)" % [p.barre.get_combined_minimum_size().x, root.get_visible_rect().size.x])
	_verifier(not p.stats["debt_col"].visible, "pas de dette : la colonne ne s'affiche pas")
	p.aller("production")
	p.vitesse = 2
	p.pause_reglage()
	await _attendre()
	_verifier(p.bouton_reprendre.visible and p.barre.get_combined_minimum_size().x <= root.get_visible_rect().size.x, "avec « Reprendre » aussi (%d)" % p.barre.get_combined_minimum_size().x)
	p._regler_vitesse(0)
	p.aller("ville")
	await _photo("4_ville")

	print("Annuler une dépense")
	jeu.joueur.cash += 2000000.0
	var caisse: float = jeu.joueur.cash
	p.aller("production")
	p.ecrans["production"].section = "agrandir"
	await _attendre()
	jeu.commande({"cmd": "change_capacity", "delta": 300})
	await _attendre()
	_verifier(jeu.joueur.agrandissements == 1 and jeu.joueur.cash < caisse and p.barre_annuler.visible, "+300 places : la dépense est partie, « Annuler » s'affiche")
	await _photo("5_annuler")
	_boutons(p.barre_annuler, "Annuler cette dépense")[0].pressed.emit()
	await _attendre(8)
	_verifier(is_equal_approx(jeu.joueur.cash, caisse) and jeu.joueur.agrandissements == 0 and jeu.joueur.pending_capacity == 0, "annulée : caisse et permis d'agrandir rendus")
	_verifier(p.courant == "production" and p.ecrans["production"].section in ["agrandir", "usines"] and not p.barre_annuler.visible, "on revient où l'on était")
	_verifier(jeu.joueur == jeu.world.companies[0] and jeu.joueur.models.size() == 1, "la partie est intacte")
	jeu.commande({"cmd": "change_capacity", "delta": 100})
	jeu.commande({"cmd": "set_price", "model": 0, "price": 14000})
	await _attendre()
	_verifier(jeu.annulable.is_empty() and not p.barre_annuler.visible, "une autre commande passée : plus rien à annuler")
	p.aller("ville")

	print("Infobulle au doigt")
	await _attendre()
	var cible: Button = p.stats["contempler"]
	var pos: Vector2 = cible.get_global_rect().get_center()
	var t := InputEventScreenTouch.new()
	t.position = pos
	t.pressed = true
	Input.parse_input_event(t)
	await create_timer(0.9).timeout
	_verifier(p.bulle.visible and "Masquer toute l'interface" in p._bulle_texte.get_parsed_text(), "appui long sur « Contempler » : son explication s'affiche")
	await _photo("6_infobulle")
	var f := InputEventScreenTouch.new()
	f.position = pos
	f.pressed = false
	Input.parse_input_event(f)
	await _attendre(8)
	_verifier(not p.contemplation, "en relâchant, la commande ne part pas")
	t = InputEventScreenTouch.new()
	t.position = pos
	t.pressed = true
	Input.parse_input_event(t)
	await _attendre(3)
	f = InputEventScreenTouch.new()
	f.position = pos
	f.pressed = false
	Input.parse_input_event(f)
	await _attendre(8)
	_verifier(p.contemplation, "un toucher bref, lui, la déclenche")
	p.contempler(false)
	await _attendre()

	print("Pertes")
	_calme()
	var r0 := {"fin": false, "nouvelles": [], "premieres": false}
	jeu.joueur.profit_hist = [-5.0, -5.0, -5.0]
	_verifier(jeu.raison(r0) == "", "trois trimestres de pertes depuis le début : pas encore d'alerte")
	jeu.joueur.profit_hist = [-5.0, -5.0, -5.0, -5.0]
	_verifier(jeu.raison(r0) == "pertes" and jeu.a_traiter(r0), "le quatrième arrête le temps")
	jeu.joueur.profit_hist = [-5.0, -5.0, -5.0, -5.0, -5.0]
	_verifier(jeu.raison(r0) == "", "le cinquième non ; le huitième oui")
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	jeu.joueur.profit_hist = [-5.0, -5.0, -5.0]
	var rp: Dictionary = jeu.dernier_rapport.duplicate()
	rp["profit"] = -5.0
	rp["premieres"] = false
	p._rapport(rp)
	await _attendre()
	_verifier("Troisième trimestre de pertes de suite" in _textes(p.calque_fenetres) and _boutons(p.calque_fenetres, "Voir où passe l'argent").size() == 1, "le bilan en rouge dit pourquoi et où agir")
	await _photo("7_bilan_pertes")
	p.fermer_fenetres()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
