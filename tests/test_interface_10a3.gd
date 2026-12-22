# 0.10a3 dans l'interface (sous xvfb-run) : bâtiments des interlocuteurs en ville (posés, touchés, leur fenêtre) et
# bureau du président (objets, calendrier). Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")
const P = preload("res://jeu/personnages.gd")

var echecs := 0
var p
var jeu


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 3) -> void:
	for i in n:
		await process_frame


func _textes(racine: Node) -> String:
	var out := ""
	for e in racine.get_children():
		if e is CanvasItem and not e.is_visible_in_tree():
			continue
		if e is RichTextLabel:
			out += e.get_parsed_text() + "\n"
		elif e is Label:
			out += e.text + "\n"
		elif e is Button:
			out += e.text + "\n"
		out += _textes(e)
	return out


func _boutons(racine: Node, debut: String) -> Array:
	return racine.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(debut) and b.is_visible_in_tree())


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	var ville = ecran.carte.ville

	print("Bâtiments des interlocuteurs")
	var attendus := ["publicitaire", "avocat", "detective", "journaliste", "delegue", "maire"]
	var poses := attendus.filter(func(id): return ville.lieux.has(id))
	_verifier(poses.size() == attendus.size(), "les six lieux sont posés en ville (%s)" % ", ".join(ville.lieux.keys()))
	var cases := {}
	for c in ville.lieux_cases:
		cases[ville.lieux_cases[c]] = c
	var voisins := false
	for a in cases:
		for b in cases:
			if a != b and maxi(absi(cases[a].x - cases[b].x), absi(cases[a].y - cases[b].y)) < 2:
				voisins = true
	_verifier(cases.size() == 5 and not voisins, "cinq îlots du centre, jamais voisins (%s)" % str(cases))
	for c in cases.values():
		_verifier(ville.urbain[c]["famille"] == "centre", "%s dans un îlot du centre" % str(c))
	# la même carte donne les mêmes cases
	var avant: Dictionary = ville.lieux_cases.duplicate()
	var sprites: Dictionary = ville.lieux.duplicate()
	ville._choisir_lieux()
	_verifier(str(avant) == str(ville.lieux_cases), "même carte, mêmes cases")
	ville.lieux = sprites
	# pendant la fondation, toucher la mairie ne l'ouvre pas
	_verifier(not jeu.fondee(), "fondation en cours")

	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	ecran.carte.surlignes = []
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.joueur.cash += 3000000.0
	for t in 5:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)

	# toucher chaque bâtiment : le pointeur le trouve (un point au moins de sa façade n'est caché par rien)
	var carte = ecran.carte
	for id in attendus:
		var sp: Sprite2D = ville.lieux[id]
		carte.viser(sp.position, 0.5)
		await _attendre(2)
		var r: Rect2 = sp.get_rect()
		var trouve := false
		for fx in [0.5, 0.35, 0.65, 0.25, 0.75]:
			for fy in [0.45, 0.6, 0.3, 0.75]:
				var g: Vector2 = sp.get_global_transform() * (r.position + r.size * Vector2(fx, fy))
				var local: Vector2 = carte.get_global_transform().affine_inverse() * g
				if carte._touche(local) == "perso:" + id:
					trouve = true
					break
			if trouve:
				break
		_verifier(trouve, "%s : son bâtiment se touche" % id)

	for id in attendus:
		p.interlocuteur(id)
		await _attendre(3)
		var txt := _textes(p.calque_fenetres)
		_verifier(P.LIEUX[id] in txt and P.nom(id) in txt and "Toute l'équipe" in txt, "%s : sa fenêtre (%s, %s)" % [id, P.LIEUX[id], P.nom(id)])
	p.interlocuteur("detective")
	await _attendre(3)
	_verifier(_boutons(p.calque_fenetres, "Dossier ").size() == 2, "le détective ouvre les dossiers des deux concurrents")
	_boutons(p.calque_fenetres, "Dossier ")[0].pressed.emit()
	await _attendre(3)
	_verifier("Les coups bas" in _textes(p.calque_fenetres), "le dossier d'un concurrent s'ouvre")
	p.interlocuteur("delegue")
	await _attendre(3)
	_boutons(p.calque_fenetres, "Le personnel")[0].pressed.emit()
	await _attendre(3)
	_verifier(p.courant == "production" and p.ecrans["production"].section == "personnel" and p.calque_fenetres.get_child_count() == 0,
			"le délégué mène au personnel de l'usine, la fenêtre refermée")
	p.aller("ville")
	# une proposition du pilote s'accepte chez lui
	var o := {"type": "rallye", "qui": "ingenieur", "modele": jeu.joueur.models[0].name, "body": "break", "rival": "Adler",
			"epreuve": "Rallye des Cols", "cout": 48000.0, "p_abandon": 0.2, "p_victoire": 0.4}
	jeu.world.offre_seq += 1
	o["id"] = jeu.world.offre_seq
	o["company"] = jeu.joueur.name
	o["t"] = jeu.world.t
	o["expire"] = jeu.world.t + 1
	jeu.world.offres.append(o)
	p.interlocuteur("pilote")
	await _attendre(3)
	var txt_p := _textes(p.calque_fenetres)
	_verifier("Sa proposition" in txt_p, "le pilote montre sa proposition en attente")
	jeu.world.offres.erase(o)
	p.fermer_fenetres()

	p._annuaire()
	await _attendre(3)
	var lien := _boutons(p.calque_fenetres, "→ Agence de réclame")
	_verifier(lien.size() == 1 and _boutons(p.calque_fenetres, "→ Circuit d'essai").size() == 1, "l'équipe dit où trouver chacun en ville")
	lien[0].pressed.emit()
	await _attendre(3)
	_verifier(p.courant == "ville" and p.calque_fenetres.get_child_count() == 0, "« Agence de réclame, en ville » ramène à la ville")

	print("Bureau du président")
	p.bureau()
	await _attendre(3)
	var objets: Array = p.calque_fenetres.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("objet"))
	_verifier(objets.size() == 12 and "Le bureau du président" in _textes(p.calque_fenetres), "douze objets cliquables (%d)" % objets.size())
	var plan: Control = objets[0].get_parent()
	var dedans := objets.all(func(b): return b.position.x >= -1 and b.position.y >= -1 and b.position.x + b.size.x <= plan.custom_minimum_size.x + 1 and b.position.y + b.size.y <= plan.custom_minimum_size.y + 1)
	_verifier(dedans, "les zones restent dans l'image (%s)" % str(plan.custom_minimum_size))
	var par_objet := {}
	for b in objets:
		par_objet[b.get_meta("objet")] = b
	par_objet["calendrier"].pressed.emit()
	await _attendre(3)
	var txt_c := _textes(p.calque_fenetres)
	_verifier("Le calendrier" in txt_c, "le calendrier ouvre les échéances")
	p.bureau()
	await _attendre(3)
	objets = p.calque_fenetres.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("objet"))
	for b in objets:
		par_objet[b.get_meta("objet")] = b
	par_objet["telephone"].pressed.emit()
	await _attendre(3)
	_verifier("Votre équipe et la ville" in _textes(p.calque_fenetres), "le téléphone appelle l'équipe")
	p.bureau()
	await _attendre(3)
	p.objet_bureau("comptes")
	await _attendre(3)
	_verifier(p.courant == "finances" and p.calque_fenetres.get_child_count() == 0, "le grand livre ouvre la banque, le bureau refermé")
	p.aller("ville")
	p.objet_bureau("journal")
	await _attendre(3)
	_verifier("ÉCHO" in _textes(p.calque_fenetres).to_upper(), "le journal du bureau est L'Écho de l'Automobile")
	p.fermer_fenetres()
	p.objet_bureau("miniature_bleue")
	await _attendre(3)
	_verifier("Dossier Montclair" in _textes(p.calque_fenetres), "la miniature bleue ouvre le dossier Montclair")
	p.fermer_fenetres()
	p.objet_bureau("trophees")
	await _attendre(3)
	_verifier("Votre vitrine" in _textes(p.calque_fenetres), "les trophées du bureau ouvrent la vitrine (0.10a24), d'où l'on va au musée")
	p.fermer_fenetres()
	p.musee()
	await _attendre(3)
	_verifier("Musée automobile" in _textes(p.calque_fenetres) and _boutons(p.calque_fenetres, "Le circuit d'essai").size() == 1,
			"la vitrine des trophées ouvre le musée, qui mène au circuit d'essai du pilote")
	p.fermer_fenetres()
	# la marque, en haut à gauche, ouvre le bureau
	var ev := InputEventMouseButton.new()
	ev.button_index = MOUSE_BUTTON_LEFT
	ev.pressed = true
	var marque: Control = p.stats["pastille"].get_parent()
	marque.gui_input.emit(ev)
	await _attendre(3)
	_verifier("Le bureau du président" in _textes(p.calque_fenetres), "la marque en haut à gauche ouvre le bureau")
	p.fermer_fenetres()

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
