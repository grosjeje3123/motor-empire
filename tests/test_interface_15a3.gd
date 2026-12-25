# 0.15a3 (sous xvfb-run, 1920 × 1200) : le contenu du jeu complet dans l'interface — moteurs et options proposés selon
# l'année et la carrosserie, recherche, choix industriel de 1962 — et rien de tout cela dans la démonstration.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const X = preload("res://jeu/explication.gd")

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


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


func _essai() -> void:
	D.charger()
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._ecran_titre()
	await _attendre(10)
	var logos: Array = _avec_meta(p.calque_fenetres, "logo")
	_verifier(logos.size() == 1 and logos[0].size.y >= 200.0 and "jusqu'en 1975" in _textes(p.calque_fenetres), "l'écran d'accueil porte l'emblème du jeu")
	await _photo("0_accueil")
	p.fermer_fenetres()
	# le Salon : les voitures ne tournent plus
	var V = load("res://jeu/salon_vue.gd")
	var liste := []
	for x in [["Minerva", "moderne_berline", Color("2f5d46")], ["Montclair", "montclair_citadine", Color("2c4a7c")], ["Adler", "adler_coupe", Color("6a2c52")]]:
		liste.append({"nom": x[0], "couleur": x[2], "chemin": "res://assets/voitures/%s.png" % x[1], "materiau": null, "fiche": x[0]})
	var salon = V.new(liste, 1000.0)
	p.calque_fenetres.add_child(salon)
	await _attendre(6)
	var vues: Array = salon._voitures.map(func(sp): return [sp.region_rect, sp.rotation])
	await create_timer(1.2).timeout
	_verifier(vues.size() == 3 and vues[0][0].position.x == 0.0 and salon._voitures.map(func(sp): return [sp.region_rect, sp.rotation]) == vues, "au Salon, les trois voitures restent immobiles, de trois quarts avant")
	await _photo("6_salon")
	salon.queue_free()
	await _attendre(3)
	for complet in [false, true]:
		print("Jeu complet (1950–1975)" if complet else "Démonstration (1950–1960)")
		jeu.regler_duree(1975 if complet else 1960)
		p._fondation_usine()
		jeu.nouvelle_partie("Minerva", 7)
		p._reconstruire_ecrans()
		p._fondation_quartiers()
		var ville = p.ecrans["ville"]
		for q in ["residentiel", "bourgeois"]:
			ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
		jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
		ville.mode_fondation = false
		jeu.commande({"cmd": "design_model", "name": "Première", "body": "berline", "engine": "4m", "finish": "std", "price": 9000, "immediate": true}, false)
		p.fermer_fenetres()
		p.etape = "jeu"
		p.aller("ville")
		await _attendre(8)
		var w = jeu.world
		var j = jeu.joueur
		# on saute à la date voulue : seuls les écrans sont en cause ici
		w.t = 80 if complet else 42
		j.cash = 9000000.0
		j.techs = ["mono", "oht", "susp", "disques", "injection", "securite", "auto", "hayon"] if complet else ["mono", "oht", "susp", "disques"]
		p._ecran("conception").premiere = false
		p.aller("conception")
		await _attendre(8)
		var conc = p.ecrans["conception"]
		var moteurs := {}
		for corps in ["berline", "coupe", "citadine"]:
			conc.body = corps
			conc._modifie()
			await _attendre(4)
			moteurs[corps] = _textes(conc)
		if complet:
			_verifier("4 cyl. 1,1 L alu" in moteurs["berline"] and "4 cyl. 2,0 L Diesel" in moteurs["berline"] and "V6 2,6 L" in moteurs["berline"], "Études, 1970 : les moteurs nouveaux sont proposés pour une berline")
			_verifier("Boîte automatique" in moteurs["berline"] and "Hayon arrière" in moteurs["berline"], "… avec la boîte automatique et le hayon")
			_verifier("4 cyl. 1,6 L double arbre" in moteurs["coupe"] and not "Diesel" in moteurs["coupe"] and not "Hayon arrière" in moteurs["coupe"], "un coupé reçoit le double arbre, ni le Diesel ni le hayon")
			_verifier("Hayon arrière" in moteurs["citadine"] and not "Boîte automatique" in moteurs["citadine"], "une citadine reçoit le hayon, pas la boîte automatique")
			conc.body = "coupe"
			conc.engine = "4x"
			conc._modifie()
			await _attendre(6)
			await _photo("1_moteurs_1970")
		else:
			var aucun := true
			for k in D.REGLES_010["complet"]["moteurs"]:
				for corps in moteurs:
					if D.ENGINES[k].name in moteurs[corps]:
						aucun = false
			_verifier(aucun and not "Hayon" in moteurs["berline"], "Études, 1960 : aucun moteur ni option du jeu complet")
		p.aller("recherche")
		await _attendre(8)
		var rech = p.ecrans["recherche"]
		var vu := ""
		for cat in ["passif", "usine", "option"]:
			rech.categorie = cat
			rech.rafraichir()
			await _attendre(4)
			vu += _textes(rech)
			if complet and cat == "usine":
				await _photo("2_recherche_1970")
		if complet:
			_verifier("Traction avant" in vu and "Soudage automatisé" in vu and "Traitement anticorrosion" in vu, "Recherche, 1970 : les techniques nouvelles sont là")
			_verifier(jeu.commande({"cmd": "set_research", "tech": "robots"}, false)["ok"], "et se lancent")
		else:
			_verifier(not "Traction avant" in vu and not "Boîte automatique" in vu, "Recherche, 1960 : rien du jeu complet, même en annonce")
			_verifier(not jeu.commande({"cmd": "set_research", "tech": "traction"}, false)["ok"], "et rien à lancer")
		var prod = p._ecran("production")
		prod.section = "moderniser"
		p.aller("production")
		await _attendre(8)
		prod.section = "moderniser"
		prod.rafraichir()
		await _attendre(6)
		var titres: Array = _avec_meta(prod, "industrie")
		var choix: Array = _avec_meta(prod, "industrie_choix")
		if complet:
			_verifier(titres.size() == 1 and choix.size() == 1 and not choix[0].disabled and choix[0].size.y >= 40.0, "Usine : le choix industriel ; les autres usines se bâtissent sur la carte (0.15a5)")
			var tp := _textes(prod)
			_verifier("une fois pour toutes" in tp, "la carte dit que c'est définitif")
			await _photo("3_choix_industriel")
			var avant: float = j.cash
			choix[0].pressed.emit()
			await _attendre(6)
			_verifier(j.industrie == "moderne" and j.cash < avant and _avec_meta(prod, "industrie_choix").is_empty() and "trimestres de travaux" in _textes(prod), "un toucher lance le chantier ; l'écran montre ce qu'il reste de travaux")
			_verifier(jeu.annuler() and jeu.joueur.industrie == "", "« Annuler » le reprend, comme les autres dépenses")
			var rp := {"fin": false, "nouvelles": ["Le temps d'un choix industriel : moderniser l'usine, ou en construire une seconde. Pas les deux."], "distinctions": []}
			jeu.world.offres.clear()
			jeu.joueur.carrefours["securite"] = "progres"      # 0.15a6 : la décision de 1970 passerait devant
			_verifier(jeu.raison(rp) == "choix industriel", "l'annonce de 1962 arrête le temps (%s, t = %d)" % [jeu.raison(rp), jeu.world.t])
		else:
			_verifier(titres.is_empty() and choix.is_empty(), "Usine : pas de choix industriel dans la démonstration")
		p.fermer_fenetres()
		p.aller("ville")
		await _attendre(4)
	print("Kessler dans l'interface")
	jeu.world.t = 73
	jeu.trimestre_suivant()
	await _attendre(4)
	jeu.trimestre_suivant()
	await _attendre(4)
	p.fermer_fenetres()
	var kes = null
	for c in jeu.world.companies:
		if c.name == "Kessler":
			kes = c
	_verifier(kes != null and jeu.couleur(kes) == jeu.COULEURS_VENUS["Kessler"] and jeu.marque_sprite(kes) == "moderne" and jeu.materiau_marque(kes, "") != null, "il a sa couleur et ses voitures repeintes")
	_verifier("Kessler" in _textes(p), "son nom est à l'écran, dans la légende des constructeurs")
	await _photo("4_kessler_ville")
	p.aller("concurrents")
	await _attendre(10)
	_verifier("Kessler" in _textes(p._ecran("concurrents")), "et dans l'écran des concurrents")
	await _photo("5_kessler_concurrents")
	print("La courbe d'un concurrent arrivé en cours de partie")
	p.aller("finances")
	await _attendre(8)
	var G = load("res://jeu/graphique.gd")
	var alignes := 0
	var pile: Array = [p.ecrans["finances"]]
	while not pile.is_empty():
		var n: Node = pile.pop_back()
		if n.get_script() == G and n.aligner_fin:
			alignes += 1
		pile.append_array(n.get_children())
	_verifier(alignes == 1, "Finances : elle commence à son arrivée, comme dans le bilan final")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
