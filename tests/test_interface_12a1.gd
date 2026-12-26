# 0.12a1 (sous xvfb-run, 1920 × 1200) : la barre à huit entrées, la fenêtre Direction, la barre du haut allégée et les
# quatre lectures de la carte.
#   -- <dossier> [échelle du texte] : enregistre aussi des captures.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const D = preload("res://moteur/D.gd")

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


func _essai() -> void:
	if OS.get_cmdline_user_args().size() > 1:
		S.echelle_texte = float(OS.get_cmdline_user_args()[1])
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	_verifier(not p.lectures.visible, "pas de lectures de la carte pendant la fondation")
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	for k in 5:
		p._avancer(1)
		await _attendre(4)
		p.fermer_fenetres()
	p.vitesse = 0
	await _attendre(10)

	print("La barre à huit entrées")
	var cles: Array = p.boutons_nav.keys()
	_verifier(cles == ["ville", "direction", "etudes", "usine", "reseau", "catalogue", "finances", "journal"], "Ville, Direction, Études, Usine, Commerce, Catalogue, Finances, Journal (%s)" % ", ".join(cles))
	var barre: String = _textes(p.barre_bas)
	_verifier("Direction" in barre and "Études" in barre and "Commerce" in barre and "Finances" in barre
			and not "Équipe" in barre and not "Banque" in barre and not "Concessions" in barre, "les noms de la barre : %s" % barre)
	var petits := 0
	for k in p.boutons_nav:
		if p.boutons_nav[k].size.y < 57.0 or p.boutons_nav[k].size.x < 57.0:
			petits += 1
	_verifier(petits == 0 and p.barre_bas.get_global_rect().end.x <= root.size.x and p.barre_bas.get_global_rect().position.x >= 0.0, "huit boutons d'au moins 7 mm, dans l'écran")

	print("La Direction")
	p.aller("direction")
	await _attendre(8)
	var t: String = _textes(p.cadre)
	_verifier(p.fenetre_ouverte == "direction" and p.courant == "cap" and p.onglets.get_child_count() == 3 and "Direction Minerva" in t, "la Direction s'ouvre sur « Votre cap », trois onglets")
	_verifier("Le classement" in t and "Minerva (vous)" in t and "Montclair" in t and "PROCHAINE ÉTAPE" in t and "Le palmarès" in t, "le cap, le classement et le palmarès au même endroit")
	var rg: Array = p.rang_joueur()
	var devant := 0
	for c in jeu.world.companies:
		if c != null and c != jeu.joueur and not c.bankrupt and c.capacity > 0 and c.value() > jeu.joueur.value():
			devant += 1
	_verifier(rg[0] == devant + 1 and rg[1] == 3 and ("%de sur 3" % rg[0] if rg[0] > 1 else "1er sur 3") in p.sous_titre_cadre.text, "le rang du joueur : %d sur %d (%s)" % [rg[0], rg[1], p.sous_titre_cadre.text])
	await _photo("direction_cap")
	p.aller("equipe")
	await _attendre(8)
	t = _textes(p.cadre)
	_verifier(p.fenetre_ouverte == "direction" and p.courant == "equipe" and "Votre équipe" in t and "Directrice commerciale" in t and "En ville" in t, "onglet « Votre équipe » : l'annuaire, dans la fenêtre")
	await _photo("direction_equipe")
	p.aller("concurrents")
	await _attendre(8)
	_verifier(p.fenetre_ouverte == "direction" and "Vos concurrents" in _textes(p.cadre), "onglet « Concurrents et ville » : il a quitté les concessions")
	p.aller("reseau")
	await _attendre(8)
	_verifier(p.fenetre_ouverte == "reseau" and p.onglets.get_child_count() == 3 and p.titre_cadre.text == "Commerce Minerva" and "notoriété" in p.sous_titre_cadre.text,
			"le Commerce : concessions, publicité, étranger (%s — %s)" % [p.titre_cadre.text, p.sous_titre_cadre.text])
	_verifier(not p.lectures.visible, "une fenêtre ouverte cache les lectures de la carte")
	p._annuaire()
	await _attendre(5)
	_verifier(p.calque_fenetres.get_child_count() > 0 and "Votre équipe et la ville" in _textes(p.calque_fenetres), "l'ancienne fenêtre de l'équipe s'ouvre encore (bureau, raccourcis)")
	p.fermer_fenetres()
	p.aller("ville")
	await _attendre(8)

	print("La barre du haut allégée")
	_verifier(p.stats["rang"].text == ("%de sur 3" % rg[0] if rg[0] > 1 else "1er sur 3") and p.stats["rang_col"].visible and not p.stats["value_col"].visible and not p.stats["rival_col"].visible,
			"le classement remplace la valeur et le concurrent de tête (%s)" % p.stats["rang"].text)
	_verifier(p.stats["contempler"].get_parent() == p.lectures and not p.barre.is_ancestor_of(p.stats["contempler"]), "« Contempler » a rejoint les lectures de la carte")
	_verifier(p.barre.get_child(0).get_minimum_size().x <= root.size.x, "la barre tient dans l'écran (%d sur %d)" % [int(p.barre.get_child(0).get_minimum_size().x), root.size.x])

	print("Les quatre lectures de la carte")
	var carte = ecran.carte
	carte.ajuster()
	_verifier(p.lectures.visible and p.boutons_lecture.size() == 4 and p.boutons_lecture["ville"].button_pressed and carte.lecture == "ville", "quatre lectures, « Ville » par défaut")
	var bas := 0
	for k in p.boutons_lecture:
		if p.boutons_lecture[k].size.y < 57.0:
			bas += 1
	_verifier(bas == 0 and p.lectures.get_global_rect().position.x >= p.cote_defile.get_global_rect().end.x, "boutons d'au moins 7 mm, à droite de la colonne")
	var lus := {}
	for l in ["ville", "commerce", "industrie", "concurrence"]:
		p.lire_carte(l)
		await _attendre(6)
		lus[l] = carte.calque.ecrits.duplicate(true)
		await _photo("carte_" + l)
	var quartiers: Array = D.DISTRICTS.map(func(d): return d.name.to_upper())
	var de_quartier := func(liste: Array) -> Array: return liste.filter(func(x): return x[0] in quartiers)
	var d_usine := func(liste: Array) -> Array: return liste.filter(func(x): return String(x[0]).begins_with("USINE"))
	_verifier(de_quartier.call(lus["ville"]).size() == 6 and de_quartier.call(lus["ville"]).all(func(x): return x[1] == "") and d_usine.call(lus["ville"]).all(func(x): return x[1] == ""),
			"Ville : les noms seuls, sans chiffres (%d étiquettes)" % lus["ville"].size())
	_verifier(de_quartier.call(lus["commerce"]).size() == 6 and de_quartier.call(lus["commerce"]).all(func(x): return String(x[1]).begins_with("vous :") or String(x[1]).begins_with("aucune vente"))
			and d_usine.call(lus["commerce"]).is_empty() and de_quartier.call(lus["commerce"]).any(func(x): return "sans concession ici" in x[1]),
			"Commerce : vos ventes et votre part par quartier, pas d'usines (%s)" % de_quartier.call(lus["commerce"])[0][1])
	var mienne: Array = d_usine.call(lus["industrie"]).filter(func(x): return "MINERVA" in x[0])
	_verifier(de_quartier.call(lus["industrie"]).is_empty() and d_usine.call(lus["industrie"]).size() == 3 and mienne.size() == 1 and "utilisée à" in mienne[0][1] and "en stock" in mienne[0][1],
			"Industrie : les usines seules, la vôtre avec son utilisation et son stock (%s)" % (mienne[0][1] if not mienne.is_empty() else "?"))
	_verifier(de_quartier.call(lus["concurrence"]).size() == 6 and de_quartier.call(lus["concurrence"]).all(func(x): return "%" in x[1]) and d_usine.call(lus["concurrence"]).size() == 3,
			"Concurrence : les parts de chacun par quartier, et les usines (%s)" % de_quartier.call(lus["concurrence"])[0][1])
	_verifier(p.boutons_lecture["concurrence"].button_pressed and not p.boutons_lecture["ville"].button_pressed, "le bouton de la lecture en cours est enfoncé")
	var part: float = carte.calque._part_joueur("residentiel")
	var mk: Dictionary = jeu.world.market["residentiel"]
	var total := 0.0
	for c in jeu.world.companies:
		total += float(mk.get(c.name, 0.0))
	_verifier(total > 0.0 and absf(part - float(mk.get("Minerva", 0.0)) / total) < 1e-6 and carte.calque._en_tete("residentiel") != null, "la part du joueur et la marque en tête viennent du marché du trimestre (%.0f %%)" % (100.0 * part))
	p.contempler(true)
	await _attendre(5)
	_verifier(not p.lectures.visible, "« Contempler » cache aussi les lectures")
	p.contempler(false)
	await _attendre(5)
	_verifier(p.lectures.visible and carte.lecture == "concurrence", "et les rend, sans changer la lecture")
	p.lire_carte("ville")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
