# 0.10a5 dans l'interface (sous xvfb-run) : registre des établissements, temps de jeu sur la fiche, copie d'une
# sauvegarde dans un emplacement libre. Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")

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
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	for t in 3:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)

	print("Registre des établissements")
	p.registre()
	await _attendre(3)
	var txt := _textes(p.calque_fenetres)
	_verifier("Registre des établissements" in txt and "Usine Minerva" in txt and "Concession — Centre-ville" in txt and "Concession — Résidentiel" in txt,
			"l'usine et les deux concessions")
	_verifier("Agence de réclame — Odette Marchal" in txt and "Hôtel de ville — Jacques Morel" in txt, "les adresses des interlocuteurs")
	_verifier(_boutons(p.calque_fenetres, "Voir en ville").size() >= 8 and _boutons(p.calque_fenetres, "Gérer").size() == 2, "chaque ligne se montre en ville ; les concessions se gèrent")
	_boutons(p.calque_fenetres, "Voir en ville")[0].pressed.emit()
	await _attendre(3)
	_verifier(p.courant == "ville" and p.calque_fenetres.get_child_count() == 0 and p.ecrans["ville"].selection == "usine_joueur", "« Voir en ville » montre l'usine")
	p.registre()
	await _attendre(3)
	_boutons(p.calque_fenetres, "Voir en ville")[1].pressed.emit()
	await _attendre(3)
	_verifier(p.ecrans["ville"].selection.begins_with("lot:"), "… et une concession (%s)" % p.ecrans["ville"].selection)
	p.objet_bureau("carte")
	await _attendre(3)
	_verifier("Registre des établissements" in _textes(p.calque_fenetres), "la carte murale du bureau ouvre le registre")
	p.fermer_fenetres()
	p.aller("reseau")
	await _attendre(3)
	_verifier(_boutons(p.ecrans["reseau"], "Registre des établissements").size() == 1, "la fenêtre Concessions y mène aussi")
	p.aller("ville")

	print("Voitures qu'on touche")
	var carte = p.ecrans["ville"].carte
	for i in 400:
		carte._process(0.1)
	var cible = null
	for a in carte._circulation.autos:
		# 0.13a1 : les voitures d'avant-guerre ont aussi leur fiche ; on vise ici une voiture de constructeur
		if a["sp"].has_meta("fiche") and String(a["sp"].get_meta("fiche")) != "" and a["sp"].has_meta("marque"):
			cible = a["sp"]
			break
	_verifier(cible != null, "des voitures de marque roulent avec leur fiche")
	if cible != null:
		carte.viser(cible.position, 0.6)
		await _attendre(2)
		carte.cliquer(carte.vers_ecran(cible.position + Vector2(0, -12)))
		await _attendre(3)
		_verifier(p.toast.visible and "sortie en" in p.toast.text, "toucher une voiture dit sa marque, son modèle et son année (%s)" % p.toast.text)

	print("Fiches de sauvegarde")
	jeu.temps_jeu = 2.0 * 3600 + 14 * 60
	_verifier(jeu.sauver_emplacement(1), "sauvegarde dans l'emplacement 1")
	p._sauvegardes()
	await _attendre(3)
	txt = _textes(p.calque_fenetres)
	_verifier("2 h 14 de jeu" in txt, "le temps de jeu sur la fiche")
	var dup := _boutons(p.calque_fenetres, "Dupliquer")
	_verifier(dup.size() == 1, "l'emplacement occupé se duplique")
	dup[0].pressed.emit()
	await _attendre(3)
	_verifier(FileAccess.file_exists(jeu.fichier_emplacement(2)) and FileAccess.file_exists(jeu.fichier_emplacement(2) + ".fiche.json"), "copie dans l'emplacement 2, avec sa fiche")
	var copier := _boutons(p.calque_fenetres, "Copier dans un emplacement")
	_verifier(copier.size() >= 1, "les automatiques se copient dans un emplacement")
	copier[0].pressed.emit()
	await _attendre(3)
	_verifier(FileAccess.file_exists(jeu.fichier_emplacement(3)), "copie dans l'emplacement 3")
	_verifier(_boutons(p.calque_fenetres, "Dupliquer").all(func(b): return b.disabled), "tout est pris : plus de copie possible")
	p.fermer_fenetres()
	jeu.temps_jeu = 0.0
	jeu.charger(jeu.fichier_emplacement(2))
	_verifier(absf(jeu.temps_jeu - (2.0 * 3600 + 14 * 60)) < 1.0, "le temps de jeu revient avec la partie")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
