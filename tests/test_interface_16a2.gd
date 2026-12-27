# 0.16a2 (sous xvfb-run, 1920 × 1200) : les concessions et les usines changent d'époque, chacune à sa date ; le bureau de
# 1972 et le Salon de la porte de Versailles.
extends SceneTree

const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Attention = preload("res://jeu/attention.gd")
const Ex = preload("res://moteur/export.gd")
const En = preload("res://moteur/encheres.gd")
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")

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


func _nouvelle() -> void:
	jeu.regler_duree(1975)
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["residentiel", "bourgeois"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Première", "body": "berline", "engine": "4m", "finish": "std", "price": 7400, "immediate": true}, false)
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(8)





func _calque(sp: Sprite2D) -> String:
	for e in sp.get_children():
		if e is Sprite2D and e.texture != null and e.texture.resource_path.ends_with("_marque.png") and "plaques" in e.texture.resource_path:
			return e.texture.resource_path.get_file()
	return ""


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	await _attendre(20)
	await _nouvelle()
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(10)
	var carte = p.ecrans["ville"].carte
	var Carte = load("res://jeu/carte.gd")
	print("Les dates")
	var compte := {}
	var recule := false
	for a in 60:
		var avant := 0
		for t in 104:
			var ep: int = Carte.epoque_concession("lot_%d" % a, t)
			recule = recule or ep < avant
			avant = ep
			if t in [51, 60, 72, 83, 90, 98]:
				var cle := "%d %d" % [1950 + t / 4, ep]
				compte[cle] = compte.get(cle, 0) + 1
	_verifier(not recule and compte.get("1962 1950", 0) == 60 and compte.get("1968 1965", 0) == 60 and compte.get("1974 1973", 0) == 60, "toutes de 1950 en 1962, modernisées en 1968, reconstruites mi-1974")
	_verifier(compte.get("1965 1950", 0) > 8 and compte.get("1965 1965", 0) > 8 and compte.get("1972 1973", 0) > 8 and compte.get("1972 1965", 0) > 8, "chacune à sa date (%s)" % str(compte))
	var ici: String = carte._concessions.keys()[0]
	for x in carte._concessions:
		if jeu.lot_de(jeu.joueur, "bourgeois") == x:
			ici = x
	for cas in [[0, 1950, "concession_marque.png"], [73, 1965, "concession_1965_marque.png"], [99, 1973, "concession_1973_marque.png"]]:
		print("En %d" % (1950 + cas[0] / 4))
		jeu.world.t = cas[0]
		jeu.joueur.cash = 9000000.0
		carte.rafraichir()
		await _attendre(3)
		var justes := 0
		for id in carte._concessions:
			justes += 1 if carte._concessions[id].get_meta("epoque") == cas[1] and _calque(carte._concessions[id]) == cas[2] else 0
		_verifier(justes == carte._concessions.size() and justes >= 5, "%d concessions sur %d au dessin de %d" % [justes, carte._concessions.size(), cas[1]])
		_verifier(carte._chantiers.concessions.size() == (carte._concessions.size() if cas[1] == 1973 else (2 if cas[1] == 1950 else 0)), "chantiers : %d" % carte._chantiers.concessions.size())
		if cas[1] == 1973:
			carte._chantiers.avancer(0.1)
			_photo_ville(carte, ici)
			await _photo("4_chantier")
			jeu.world.t = 100
			carte.rafraichir()
			carte._chantiers.avancer(0.1)
			_verifier(carte._chantiers.concessions.is_empty(), "le trimestre suivant, tout est rouvert")
			var visibles: bool = carte._concessions[ici].get_children().all(func(n): return n.visible)
			_verifier(visibles, "enseigne, drapeau et voiture sont revenus")
		_photo_ville(carte, ici)
		await _photo("%d" % cas[1])
	print("L'usine")
	var c = jeu.joueur
	c.capacity = 450
	jeu.world.t = 44
	carte.rafraichir()
	var modules := func(): return carte.ville.usines["usine_joueur"].filter(func(m): return m[0].texture.resource_path.ends_with("_70.png")).size()
	_verifier(modules.call() == 0, "en 1961, les bâtiments de 1950")
	var avant := {}
	for m in carte.ville.usines["usine_joueur"]:
		avant[m[0]] = [m[0].offset, m[0].texture]
	_photo_usine(carte)
	await _photo("5_usine_1961")
	c.industrie = "moderne"
	c.industrie_reste = 2
	carte.rafraichir()
	_verifier(modules.call() == 0, "travaux en cours : rien ne change encore")
	c.industrie_reste = 0
	carte.rafraichir()
	_verifier(modules.call() == 10, "modernisation finie : %d modules refaits" % modules.call())
	carte.ville.echelles.regler(0.2)
	_verifier(carte.ville.usines["usine_joueur"].all(func(m): return not m[0].has_meta("module") or carte.ville.echelles._places.has(m[0].texture.resource_path)), "la vue lointaine connaît les nouveaux bâtiments")
	carte.ville.echelles.regler(1.3)
	_photo_usine(carte)
	await _photo("6_usine_moderne")
	c.industrie = ""
	carte.rafraichir()
	var pareil := true
	for sp in avant:
		pareil = pareil and sp.offset.is_equal_approx(avant[sp][0]) and sp.texture == avant[sp][1]
	_verifier(pareil, "retour en arrière (autre partie) : les dessins d'origine, à leur place")
	jeu.world.t = 88
	carte.rafraichir()
	_verifier(modules.call() == 10 and Carte.usine_moderne(jeu.rivaux()[0], "usine_rival", 88) and not Carte.usine_moderne(jeu.rivaux()[0], "usine_rival", 60), "en 1972, toutes les usines sont refaites")
	print("Le bureau et le Salon")
	c.models[0].sold_total = 9000
	_verifier(p.etape_bureau(c, jeu.world) == "annees_70", "en 1972, le bureau des années 1970")
	p.bureau()
	await _photo("7_bureau")
	p.fermer_fenetres()
	jeu.world.t = 83
	p.salon()
	await _attendre(3)
	_verifier("Porte de Versailles, octobre 1970" in _textes(p.calque_fenetres), "le Salon, porte de Versailles")
	await _photo("8_salon")
	p.fermer_fenetres()
	jeu.world.t = 23
	p.salon()
	await _attendre(3)
	_verifier("Grand Palais, octobre 1955" in _textes(p.calque_fenetres), "en 1955, au Grand Palais")
	p.fermer_fenetres()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)


func _photo_ville(carte, id: String) -> void:
	p.fermer_fenetres()
	carte.viser(carte.ville.centre_parcelle(carte.ville.parcelle(id)), 1.3)


func _photo_usine(carte) -> void:
	p.fermer_fenetres()
	var a: Dictionary = carte.parcelle_usine("usine_joueur")
	carte.viser(carte.ville.centre_parcelle(a), 1.05)
