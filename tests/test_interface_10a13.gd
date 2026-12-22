# 0.10a13 dans l'interface (sous xvfb-run) : l'écran d'accueil animé (interface masquée, promenade de la caméra),
# le bureau qui évolue avec l'entreprise, le Salon de l'automobile (stands, prototype, presse, sauvegarde).
# Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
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


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(40)
	var carte = p.ecrans["ville"].carte

	print("Écran d'accueil animé")
	_verifier(p.etape == "titre", "on démarre sur le menu")
	_verifier(not p.barre.visible and not p.barre_bas.visible, "l'interface du jeu est masquée")
	_verifier(not carte.calque.visible and not p.ecrans["ville"].legende.visible, "ni étiquettes ni légende sur la ville")
	_verifier(p._promenade_pts.size() >= 4, "%d haltes de promenade" % p._promenade_pts.size())
	var m0: Vector2 = carte.monde.position
	await create_timer(6.0).timeout
	_verifier(carte.monde.position.distance_to(m0) > 20.0, "la caméra se promène (%.0f px)" % carte.monde.position.distance_to(m0))
	_verifier("Nouvelle partie" in _textes(p.calque_fenetres), "le menu est là")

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
	jeu.commande({"cmd": "design_model", "name": "Ville", "body": "citadine", "engine": "4s", "finish": "eco", "price": 4200})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	await _attendre(5)
	carte = p.ecrans["ville"].carte
	_verifier(p.barre.visible and p.barre_bas.visible and carte.calque.visible, "en partie, l'interface revient")
	var pos: Vector2 = carte.monde.position
	await create_timer(1.0).timeout
	_verifier(carte.monde.position == pos, "la caméra ne bouge plus toute seule")

	print("Le bureau qui évolue")
	var c = jeu.joueur
	_verifier(p.etape_bureau(c, jeu.world) == "debuts", "au départ : les débuts")
	c.models[0].sold_total = 6000
	_verifier(p.etape_bureau(c, jeu.world) == "prosperite", "6 000 voitures vendues : la prospérité")
	var t0: int = jeu.world.t
	jeu.world.t = 40
	_verifier(p.etape_bureau(c, jeu.world) == "annees_60", "en 1960, marque installée : les années 1960")
	jeu.world.t = t0
	_verifier(ResourceLoader.exists(p.image_bureau()), "l'image choisie existe (%s)" % p.image_bureau().get_file())
	c.models[0].sold_total = 0
	p.bureau()
	await _attendre(3)
	_verifier("Le bureau du président" in _textes(p.calque_fenetres), "le bureau s'ouvre")
	p.fermer_fenetres()

	print("Le Salon de l'automobile")
	_verifier(not jeu.salon_ouvert(), "pas de Salon en janvier")
	jeu.world.t = 3                                   # octobre 1950
	_verifier(jeu.salon_ouvert(), "le Salon ouvre en octobre")
	var items: Array = jeu.echeances().filter(func(x): return x[2] == "salon")
	_verifier(items.size() == 1 and "pas de stand" in String(items[0][0]), "au calendrier, sans stand")
	p.salon()
	await _attendre(3)
	var txt: String = _textes(p.calque_fenetres)
	_verifier("Le Salon de l'automobile" in txt and "Montclair" in txt and "Adler" in txt, "les stands des concurrents")
	_verifier("Pas de stand cette année" in txt, "le joueur sans stand")
	_verifier("Ce qu'en dit la presse" in txt and "La vedette du Salon" in txt, "la presse")
	p.fermer_fenetres()
	jeu.salons["1950"] = {"t": 1, "nouveaute": "Familiale"}
	_verifier(jeu.a_un_stand(), "un grand stand pris cette année")
	p.salon()
	await _attendre(3)
	txt = _textes(p.calque_fenetres)
	_verifier("Prototype" in txt and "la Minerva Ville" in txt, "le prototype de la Ville est exposé")
	_verifier("La Minerva Familiale" in txt, "la Familiale aussi")
	_verifier(not ("Adler Adler" in txt or "la Adler" in txt or "Montclair Montclair" in txt), "noms et articles corrects (l'Adler…)")
	p.fermer_fenetres()
	p._agenda()
	await _attendre(3)
	_verifier(p.calque_fenetres.find_children("*", "Button", true, false).any(func(b): return b.text == "Visiter le Salon"),
			"le calendrier mène au Salon")
	p.fermer_fenetres()
	# sauvegarde
	jeu.sauver()
	jeu.salons = {}
	jeu.charger()
	_verifier(jeu.salons.has("1950"), "le stand est gardé dans la sauvegarde")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
