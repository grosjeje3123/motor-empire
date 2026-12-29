# Interface « la ville d'abord » (0.8a13), avec affichage (sous xvfb-run sans écran) : ville en plein écran, barre des
# bâtiments, fenêtres de l'usine (chaîne animée), du bureau d'études (sous-catégories, ligne de carrosserie) et des
# concessions ; couleur et emblème de la marque ; et les points de l'audit de la 0.8a12 qui touchent l'interface
# (bilan des concessions arrêté à la clôture, copie de secours proposée au menu). Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const Chaine = preload("res://jeu/chaine.gd")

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


func _trouver(racine: Node, type) -> Node:
	for e in racine.get_children():
		if is_instance_of(e, type):
			return e
		var r := _trouver(e, type)
		if r != null:
			return r
	return null


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	await _attendre(30)
	p.fermer_fenetres()

	print("Avant la fondation")
	var ville = p.ecrans["ville"]
	_verifier(ville.size.x >= p.size.x - 2 and not ville.fiche.visible, "la ville occupe toute la largeur (%d px), aucune fiche ouverte" % int(ville.size.x))
	_verifier(p.boutons_nav.size() == 8 and p.boutons_nav.has("journal") and p.boutons_nav.has("usine") and p.boutons_nav.has("etudes") and p.boutons_nav.has("reseau"),
			"barre des bâtiments : %s" % ", ".join(p.boutons_nav.keys()))
	p.aller("usine")
	_verifier(p.fenetre_ouverte == "" and p.boutons_nav["usine"].disabled, "pas de fenêtre de bâtiment tant que la marque n'est pas fondée")

	print("Fondation : nom, couleur, emblème")
	p._fondation_usine()
	await _attendre()
	var txt := _textes(p.calque_fenetres)
	_verifier("Couleur" in txt and "Emblème" in txt and not ("Choisissez votre usine" in txt), "la fenêtre de fondation propose couleur et emblème (l'usine se choisit après la voiture, 0.10a23)")
	_verifier(jeu.TEINTES.size() == 8 and jeu.EMBLEMES.size() == 8, "huit teintes et huit emblèmes")
	var proches := []
	for t in jeu.TEINTES:
		for autre in [load("res://jeu/style.gd").COULEUR_RIVAL, load("res://jeu/style.gd").COULEUR_ADLER]:
			var k := Color(t[2])
			var ecart := absf(k.h - autre.h)
			ecart = minf(ecart, 1.0 - ecart)
			# une teinte vive doit s'écarter d'au moins un dixième du cercle des couleurs ; noir, gris et ivoire ne sont pas des couleurs vives
			if k.s > 0.3 and k.v > 0.25 and ecart < 0.1:
				proches.append(t[1])
	_verifier(proches.is_empty(), "aucune teinte ne se confond avec le bleu de Montclair ni le prune d'Adler" + ("" if proches.is_empty() else " — trop proches : %s" % ", ".join(proches)))
	for e in jeu.EMBLEMES:
		_verifier(ResourceLoader.exists("res://assets/emblemes/%s.png" % e[0]), "emblème « %s »" % e[1])
	jeu.teinte = "rouge"
	jeu.embleme = "tour"
	jeu._materiaux = {}
	p._nom_marque = "Minerva"
	var k_j: Color = jeu.couleur(jeu.joueur)
	_verifier(k_j.r > k_j.g * 2.0 and k_j.r > k_j.b * 2.0, "couleur de la marque : rouge vermillon")
	_verifier(jeu.materiau_peinture("res://assets/voitures3d/minerva_berline.png") != null, "les rendus verts sont repeints")
	p._fondation_quartiers()
	ville = p.ecrans["ville"]
	var res: Array = E.free_lots(jeu.world, "residentiel")
	var ouv: Array = E.free_lots(jeu.world, "ouvrier")
	ville.choisir_terrain(res[0])
	ville.choisir_terrain(ouv[0])
	_verifier(ville.fiche.visible, "pendant la fondation, la fiche de la ville reste ouverte")
	var r: Dictionary = jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	_verifier(r["ok"], "fondation (%s)" % r["message"])
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	await _attendre()
	_verifier(p.fenetre_ouverte == "etudes" and p.courant == "conception" and p.cadre.visible and not p.retour_ville.visible,
			"la première voiture se dessine dans la fenêtre du bureau d'études, sans sortie possible")
	var conc = p.ecrans["conception"]
	conc.dessiner()                                 # 0.16a5 : les projets d'abord ; on passe au dessin
	await _attendre()
	txt = _textes(conc)
	_verifier("Ligne Moderne" in txt and "Ligne Élégance" in txt, "deux lignes de carrosserie proposées")
	conc.body = "break"
	conc.engine = "4s"
	conc.finish = "eco"
	conc.nom = "Familiale"
	conc.prix = 6040
	conc.ligne = "b"
	conc.rafraichir()
	var notes_b = E.scores(conc._spec(), jeu.joueur, jeu.world, 8)
	conc.ligne = "a"
	var notes_a = E.scores(conc._spec(), jeu.joueur, jeu.world, 8)
	if jeu.world.lignes_actives():
		_verifier(notes_b["prestige"] > notes_a["prestige"] and notes_b["utilite"] < notes_a["utilite"], "la ligne basse gagne du prestige et perd de la place")
	else:
		_verifier(str(notes_a) == str(notes_b), "la ligne ne change aucune note")
	conc.ligne = "b"
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	var m = jeu.joueur.models[0]
	_verifier(jeu.ligne_de(m) == "b" and jeu.sprite_voiture(jeu.joueur, "break", m).get_file() == "elegance_break.png"
			and jeu.materiau_peinture(jeu.sprite_voiture(jeu.joueur, "break", m)) != null,
			"la Familiale roule en ligne basse, repeinte à la couleur de la marque")
	_verifier(p.etape == "jeu" and p.fenetre_ouverte == "" and not p.cadre.visible, "la partie commence dans la ville")

	print("Fenêtres des bâtiments")
	jeu.world.offres.clear()
	for i in 2:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.aller("usine")
	await _attendre()
	_verifier(p.fenetre_ouverte == "usine" and p.courant == "production" and p.titre_cadre.text == "Usine Minerva" and "200 voitures" in p.sous_titre_cadre.text,
			"fenêtre de l'usine : « %s », %s" % [p.titre_cadre.text, p.sous_titre_cadre.text])
	var chaine = _trouver(p.ecrans["production"], Chaine)
	_verifier(chaine != null and chaine.file.has("break") and chaine.cadence > 0.0, "la chaîne montre les breaks en fabrication (cadence %.2f)" % (chaine.cadence if chaine else -1.0))
	if chaine != null:
		var k_p: Color = chaine.couleur
		_verifier(k_p.r > k_p.g * 2.0, "… peints à la couleur de la marque")
		var avant: float = chaine._cycle
		for i in 30:
			chaine._process(0.1)
		_verifier(chaine._cycle > avant, "… et elle avance")
	_verifier(p.boutons_nav["usine"].button_pressed and not p.boutons_nav["ville"].button_pressed, "le bouton « Usine » de la barre est enfoncé")
	p.aller("etudes")
	await _attendre()
	_verifier(p.fenetre_ouverte == "etudes" and p.onglets.visible and p.onglets.get_child_count() == 2, "bureau d'études : deux onglets")
	p.aller("recherche")
	await _attendre()
	var rech = p.ecrans["recherche"]
	txt = _textes(rech)
	_verifier("SOUS-CATÉGORIES" in txt and "Conception" in txt and "Fabrication" in txt and "Équipements" in txt, "recherche : trois sous-catégories")
	var par_cat := {}
	for t in D.TECHS:                  # 0.10a18 : seuls les programmes « en vue » (deux ans avant leur année) se montrent
		par_cat[t.kind] = par_cat.get(t.kind, []) + ([t.name] if rech._en_vue(t, jeu.joueur, jeu.world) else [])
	var cloisons := true
	for cat in par_cat:
		rech.categorie = cat
		rech.rafraichir()
		await _attendre()
		txt = _textes(rech)
		for autre in par_cat:
			for nom in par_cat[autre]:
				if (nom in txt) != (autre == cat) and jeu.joueur.research != null and D.TECH[jeu.joueur.research].name != nom:
					cloisons = false
				elif (nom in txt) != (autre == cat) and jeu.joueur.research == null:
					cloisons = false
	_verifier(par_cat.size() == 3 and cloisons, "chaque sous-catégorie ne montre que ses programmes (%s)" % ", ".join(par_cat.keys().map(func(k): return "%s : %d" % [k, par_cat[k].size()])))
	p.aller("etudes")
	_verifier(p.courant == "recherche", "une fenêtre rouvre sur son dernier onglet")
	p.aller("reseau")
	await _attendre()
	txt = _textes(p.ecrans["reseau"])
	_verifier(p.fenetre_ouverte == "reseau" and "Vos concessions" in txt and "Publicité" in txt and "Quartiers sans concession" in txt,
			"fenêtre des concessions : réseau, et la publicité à un clic")
	# 0.10a18 : la publicité et les concurrents à part ; 0.12a1 : les concurrents sont passés à la Direction
	_verifier(p.onglets.get_child_count() == 3, "trois onglets : concessions, publicité, étranger (les concurrents sont à la Direction)")
	p.aller("publicite")
	await _attendre()
	var tp := _textes(p.ecrans["publicite"])
	_verifier(p.fenetre_ouverte == "reseau" and "Budget de publicité, par trimestre" in tp and "Notoriété" in tp, "onglet Publicité : le budget en premier")
	p.aller("concurrents")
	await _attendre()
	_verifier("Vos concurrents" in _textes(p.ecrans["concurrents"]), "onglet Concurrents")
	p.aller("reseau")
	await _attendre()
	p.montrer_en_ville("lot:" + jeu.lot_de(jeu.joueur, "residentiel"))
	await _attendre()
	_verifier(p.fenetre_ouverte == "" and ville.fiche.visible and "Concession Minerva" in _textes(ville.panneau), "« Voir dans la ville » referme la fenêtre et ouvre la fiche de la concession")
	ville.selection = "usine_joueur"
	ville.rafraichir()
	await _attendre()
	txt = _textes(ville.panneau)
	_verifier("Entrer dans l'usine" in txt and "bureau d'études" in txt, "toucher l'usine propose d'y entrer")
	ville.selection = ""
	ville.rafraichir()
	_verifier(not ville.fiche.visible, "rien de sélectionné : la ville est dégagée")
	for cle in ["catalogue", "finances"]:
		p.aller(cle)
		await _attendre()
		_verifier(p.fenetre_ouverte == cle and p.ecrans[cle].is_visible_in_tree(), "fenêtre « %s »" % p.titre_cadre.text)
	p.aller("ville")
	_verifier(not p.cadre.visible and p.boutons_nav["ville"].button_pressed, "retour à la ville")

	print("Voitures dans la rue")
	var carte = ville.carte
	for i in 600:
		carte._process(0.1)
	var miennes := 0
	var repeintes := 0
	for a in carte._circulation.autos:
		if a["sp"].has_meta("marque") and a["sp"].get_meta("marque") == jeu.couleur(jeu.joueur) and not a["sp"].texture.resource_path.ends_with("porte_voitures.png"):
			miennes += 1
			if (a["sp"].material != null or jeu.teinte == "vert") and a["sp"].texture.resource_path.get_file().begins_with("elegance_"):
				repeintes += 1
	_verifier(miennes > 0 and repeintes == miennes, "%d voitures de la marque en circulation, toutes en ligne Élégance et à sa couleur (%d)" % [miennes, repeintes])
	var bleues := 0
	for a in carte._circulation.autos:
		if a["sp"].has_meta("marque") and a["sp"].get_meta("marque") != jeu.couleur(jeu.joueur) and a["sp"].material != null and not a["sp"].has_meta("livree"):
			bleues += 1
	_verifier(bleues == 0, "les voitures des concurrents gardent leur peinture")

	print("Audit 0.8a12 : le bilan d'une concession est arrêté à la clôture")
	var avant_res: Dictionary = jeu.ventes_concession(jeu.joueur, "residentiel").duplicate(true)
	var avant_ouv: Dictionary = jeu.ventes_concession(jeu.joueur, "ouvrier").duplicate(true)
	_verifier(avant_res["marque"] > 0 and not avant_res.get("estimation", false), "bilan arrêté : %.0f ventes au résidentiel sur %.0f" % [avant_res["ventes"], avant_res["marque"]])
	jeu.joueur.cash += 1000000.0
	var cen: Array = E.free_lots(jeu.world, "centre")
	var ro: Dictionary = jeu.ouvrir_sur(cen[0], "centre")
	_verifier(ro.get("ok", false), "ouverture au centre-ville sans avancer le temps (%s)" % ro.get("message", ""))
	var neuve: Dictionary = jeu.ventes_concession(jeu.joueur, "centre")
	_verifier(neuve.get("nouvelle", false) and neuve["ventes"] == 0.0, "la nouvelle concession n'a aucune vente au trimestre écoulé")
	_verifier(str(jeu.ventes_concession(jeu.joueur, "residentiel")) == str(avant_res) and str(jeu.ventes_concession(jeu.joueur, "ouvrier")) == str(avant_ouv),
			"… et les ventes passées des autres ne changent pas")
	ville.selection = "lot:" + cen[0]
	ville.rafraichir()
	await _attendre()
	_verifier("premier bilan au prochain trimestre" in _textes(ville.panneau), "sa fiche annonce le premier bilan au prochain trimestre")
	_verifier(jeu.sauver(), "sauvegarde")
	var garde_bilans := str(jeu.bilans)
	jeu.teinte = "vert"
	jeu.embleme = "chouette"
	jeu.lignes = {}
	jeu.bilans = {}
	_verifier(jeu.charger(), "reprise")
	_verifier(jeu.teinte == "rouge" and jeu.embleme == "tour" and jeu.ligne_de(jeu.joueur.models[0]) == "b", "couleur, emblème et ligne survivent à la sauvegarde")
	_verifier(jeu.ventes_concession(jeu.joueur, "centre").get("nouvelle", false) and absf(jeu.ventes_concession(jeu.joueur, "residentiel")["ventes"] - avant_res["ventes"]) < 1e-6,
			"le bilan des concessions aussi (%s)" % ("identique" if str(jeu.bilans).length() == garde_bilans.length() else "différent"))
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	var apres: Dictionary = jeu.ventes_concession(jeu.joueur, "centre")
	_verifier(not apres.get("nouvelle", false) and apres["ventes"] > 0.0, "un trimestre plus tard, elle a son bilan (%.0f ventes)" % apres["ventes"])
	var somme := jeu.ventes_hors_reseau(jeu.joueur) as float
	for q in jeu.joueur.dealers:
		somme += jeu.ventes_concession(jeu.joueur, q)["ventes"]
	_verifier(absf(somme - apres["marque"]) < 0.01, "concessions + clients hors réseau = ventes de la marque (%.1f)" % apres["marque"])
	_verifier(jeu.commande({"cmd": "dealer_close", "district": "centre"}).get("ok", false)
			and absf(jeu.ventes_concession(jeu.joueur, "residentiel")["ventes"] - jeu.bilans[jeu.joueur.name]["residentiel"]["ventes"]) < 1e-9,
			"fermer une concession ne réécrit pas non plus le trimestre écoulé")

	print("Audit 0.8a12 : la copie de secours est proposée au menu")
	_verifier(jeu.sauver() and jeu.sauver(), "deux sauvegardes")
	var fichier: String = jeu.FICHIER
	_verifier(FileAccess.file_exists(fichier + ".bak"), "la copie de secours existe")
	DirAccess.remove_absolute(ProjectSettings.globalize_path(fichier))
	_verifier(not FileAccess.file_exists(fichier) and jeu.sauvegarde_existe(), "fichier principal disparu : la partie reste proposée")
	p._ecran_titre()
	await _attendre()
	var reprendre: Button = null
	for b in p.calque_fenetres.find_children("*", "Button", true, false):
		if b.text == "Reprendre la partie sauvegardée":
			reprendre = b
	_verifier(reprendre != null and not reprendre.disabled, "le bouton « Reprendre » est actif")
	p.fermer_fenetres()
	_verifier(jeu.charger(), "et la reprise réussit, depuis la copie de secours")

	print("Guide")
	p._guide()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("barre des bâtiments" in txt and "ligne de crédit" in txt and not ("Une trésorerie à sec mène à la faillite" in txt), "le guide décrit la nouvelle interface et la vraie règle de faillite")
	p.fermer_fenetres()

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
