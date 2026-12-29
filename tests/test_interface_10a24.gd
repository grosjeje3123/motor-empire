# 0.10a24 (sous xvfb-run, 1920 × 1200) : deux projets de départ au bureau d'études, le guide qui commence par lancer le
# temps, le cap de carrière et les ambitions dans la colonne, une distinction au bilan, la vitrine, la sauvegarde.
#   -- <dossier> [échelle du texte] : enregistre aussi des captures.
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
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = true
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	await _attendre(10)

	print("Deux projets de départ")
	var pr: Array = conc.projets
	for x in pr:
		print("    ", x["ligne"]["body"], " ", x["mot"], " — ventes ", int(x["plan"]["rode"]), ", ", x["plan"]["nom"], ", rodée ", int(x["plan"]["net_rode"]), ", caisse ", int(x["plan"]["caisse"]))
	_verifier(pr.size() >= 1 and (pr[0]["mot"] == "Meilleur résultat estimé après rodage") == (pr[0]["plan"]["net_rode"] >= 0) and pr[0]["mot"] != "" and conc.body == pr[0]["ligne"]["body"], "le projet le plus rentable est proposé d'abord (%s)" % conc.body)
	_verifier(pr.size() == 2 and pr[1]["ligne"]["body"] != pr[0]["ligne"]["body"], "un second projet, d'une autre carrosserie")
	if pr.size() == 2:
		_verifier(pr[1]["plan"]["rode"] > pr[0]["plan"]["rode"] or pr[1]["plan"]["caisse"] > pr[0]["plan"]["caisse"], "il fait mieux que le premier sur un point : « %s »" % pr[1]["mot"])
		_verifier(pr[1]["plan"]["net_rode"] <= pr[0]["plan"]["net_rode"], "et il rapporte moins : c'est un arbitrage")
	_verifier(conc.etape_projets.is_visible_in_tree() and not conc.voiture.is_visible_in_tree() and pr[0]["mot"] in _textes(conc), "les deux fiches d'abord, le dessin ensuite")
	await _photo("1_projets")
	if pr.size() == 2:
		var choisir: Array = conc.etape_projets.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("choisir_projet"))
		_verifier(choisir.size() == jeu.etude.size(), "chaque carrosserie étudiée peut être choisie (%d)" % choisir.size())
		choisir[1].pressed.emit()
		await _attendre()
		_verifier(conc.voiture.is_visible_in_tree() and not conc.etape_projets.visible, "le choix ouvre le dessin")
		_verifier(conc.body == pr[1]["ligne"]["body"] and is_equal_approx(conc.prix, float(pr[1]["ligne"]["price"])), "toucher le second l'applique (%s)" % conc.body)
		conc.choix.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("revoir_projets"))[0].pressed.emit()
		await _attendre()
		_verifier(conc.etape_projets.is_visible_in_tree(), "« Revoir les projets » ramène aux fiches")
		conc.etape_projets.find_children("*", "Button", true, false).filter(func(b): return b.has_meta("choisir_projet"))[0].pressed.emit()
		await _attendre()
	_verifier(conc.body == pr[0]["ligne"]["body"], "retour au premier")
	p.fondation_dimension()
	await _attendre(8)
	_boutons(p.calque_fenetres, "Lancer la production")[0].pressed.emit()
	await _attendre(8)
	p.fermer_fenetres()
	await _attendre()

	print("Guide et cap")
	_verifier(p.bandeau_guide.visible and "Passer au trimestre suivant" in _textes(p.bandeau_guide) and "ÉTAPE 1 SUR" in _textes(p.bandeau_guide), "le guide commence par lancer le temps")
	_verifier(p._cap_panneau.visible and "Les débuts" in _textes(p.cap) and "Vendre 100 voitures" in _textes(p.cap), "la colonne affiche le cap : « Les débuts »")
	# 0.16a4 : la colonne ne garde que l'étape visée ; les ambitions sont dans Direction, « Votre cap »
	p.aller("cap")
	await _attendre()
	_verifier(not ("Une deuxième voiture au catalogue" in _textes(p.cap)) and "Une deuxième voiture au catalogue" in _textes(p.ecrans["cap"]) and "Quatre trimestres de suite sans perte" in _textes(p.ecrans["cap"]), "et deux ambitions, dans la Direction")
	p.aller("ville")
	await _photo("2_cap")

	print("Une distinction")
	_calme()
	jeu.trimestre_suivant()
	await _attendre(8)
	var vendues := 0
	for m in jeu.joueur.models:
		vendues += m.sold_total
	_verifier(vendues >= 100 and jeu.distinctions.has("debuts"), "%d voitures vendues : « Les débuts » sont franchis" % vendues)
	_verifier("Les débuts — La première une" in _textes(p.calque_fenetres), "le bilan le dit, avec le mot du journaliste")
	var ob: Array = _objets(p.calque_fenetres)
	_verifier(ob.size() == jeu.dernier_rapport["distinctions"].filter(func(d): return not d["ambition"]).size() and ob[0].get_meta("objet") == "debuts" and ob[0].get_meta("conquis") and ob[0].texture != null, "… et montre l'objet conquis (0.11a2)")
	_verifier(jeu.a_traiter(jeu.dernier_rapport), "le temps s'arrête pour cela")
	await _photo("3_bilan")
	p.fermer_fenetres()
	await _attendre()
	_verifier(not ("Les débuts" in _textes(p.cap)), "le cap passe à l'étape suivante (%s)" % _textes(p.cap).left(60))
	p.vitrine()
	await _attendre()
	var tv := _textes(p.calque_fenetres)
	_verifier("Votre vitrine" in tv and "La première une de L'Écho de l'Automobile — " in tv and "Les clés de la ville" not in tv, "la vitrine montre l'étape franchie et celles à conquérir")
	var ov: Array = _objets(p.calque_fenetres)
	_verifier(ov.size() == 8 and ov.filter(func(o): return o.get_meta("conquis")).size() == jeu.distinctions.keys().filter(func(k): return k in ["debuts", "reconnaissance", "decollage", "expansion", "innovation", "consecration", "puissance", "empire"]).size(),
			"huit objets sur les étagères, en couleurs pour les étapes franchies, en ombre pour les autres (0.11a2)")
	_verifier(ov.all(func(o): return o.modulate.a > 0.9 if o.get_meta("conquis") else o.modulate.a < 0.5), "l'ombre d'un objet à conquérir reste discrète")
	_verifier(_objets(p.cap).size() == 1 and not _objets(p.cap)[0].get_meta("conquis"), "le cap montre l'ombre du prochain objet")
	await _photo("4_vitrine")
	p.fermer_fenetres()

	print("Sauvegarde")
	var avant: Dictionary = jeu.distinctions.duplicate()
	jeu.sauver()
	jeu.distinctions = {}
	jeu.charger()
	_verifier(jeu.distinctions == avant and not avant.is_empty(), "les distinctions sont gardées (%s)" % str(avant.keys()))
	jeu.joueur.dealers.append("ouvrier")
	_verifier(E.dealer_keys(jeu.joueur).size() == 3 and load("res://jeu/carriere.gd").mesure(jeu, "expansion") == [3, 3], "trois concessions : l'expansion est mesurée")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)


## Les objets de la vitrine (0.11a2) présents sous un nœud.
func _objets(n: Node) -> Array:
	var out := []
	if n.has_meta("objet"):
		out.append(n)
	for e in n.get_children():
		out.append_array(_objets(e))
	return out
