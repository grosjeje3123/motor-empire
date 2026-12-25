# 0.15a4 (sous xvfb-run, 1920 × 1200) : les silhouettes des années soixante et soixante-dix — chaque voiture garde celle
# de sa sortie ou de son dernier restylage, partout où on la voit — et rien de changé dans la démonstration.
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


const CORPS := ["citadine", "berline", "break", "coupe", "utilitaire"]


func _nouvelle(complet: bool) -> void:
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


func _voiture_de(conc) -> Node:
	var pile: Array = [conc.voiture]
	while not pile.is_empty():
		var n: Node = pile.pop_back()
		if n is Control and "cadre" in n and "texture" in n:
			return n
		pile.append_array(n.get_children())
	return null


func _essai() -> void:
	D.charger()
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	print("Les planches")
	var manque := []
	for an in ["60", "70"]:
		for c in CORPS:
			for s in ["moderne", "elegance", "montclair", "adler"]:
				for d in ["voitures3d", "voitures_marque", "voitures_grandes"]:
					if not ResourceLoader.exists("res://assets/%s/%s%s_%s.png" % [d, s, an, c]):
						manque.append([d, s, an, c])
			for s in ["moderne", "elegance"]:
				if not ResourceLoader.exists("res://assets/usine/chaine_%s%s_%s.png" % [s, an, c]):
					manque.append(["chaine", s, an, c])
			if not ResourceLoader.exists("res://assets/catalogue/%s%s.png" % [c, an]):
				manque.append(["catalogue", an, c])
	_verifier(manque.is_empty(), "quatre séries, cinq carrosseries, deux époques : tout est là" + ("" if manque.is_empty() else " " + str(manque)))
	print("Démonstration (1950–1960)")
	await _nouvelle(false)
	var m = jeu.joueur.models[0]
	jeu.world.t = 43
	_verifier(jeu.style_de(m) == "" and jeu.style_projet() == "" and jeu.sprite_voiture(jeu.joueur, "berline", m).get_file() == "moderne_berline.png"
			and jeu.image_catalogue("berline") == "res://assets/catalogue/berline.png", "à la fin de 1960, rien n'a changé")
	print("Jeu complet (1950–1975)")
	await _nouvelle(true)
	var j = jeu.joueur
	j.cash = 9000000.0
	m = j.models[0]
	_verifier(jeu.style_de(m) == "", "la voiture de 1950 a sa silhouette de 1950")
	jeu.world.t = 60
	m.q_on_sale = 60
	m.q_style = 60
	_verifier(jeu.style_de(m) == "", "en 1965, si on ne l'a jamais redessinée, elle l'a toujours")
	m.q_style = 3
	_verifier(jeu.style_de(m) == "60" and jeu.sprite_voiture(j, "berline", m).get_file() == "moderne60_berline.png", "restylée en 1964, elle prend la ligne des années soixante")
	jeu.world.t = 100
	m.retired = true
	_verifier(jeu.style_de(m) == "60", "retirée du catalogue, elle ne rajeunit pas : ses voitures roulent encore telles quelles")
	jeu.world.t = 78
	m.q_on_sale = 78
	m.q_style = 78
	m.retired = false
	var rep: Dictionary = jeu.commande({"cmd": "design_model", "name": "Nouvelle", "body": "citadine", "engine": "4s", "finish": "eco", "price": 7000}, false)
	var n = j.models[-1]
	_verifier(rep["ok"] and n.dev_left > 0 and jeu.sortie_prevue(n) == 78 + n.dev_left and jeu.style_de(n) == jeu.style_a(78 + n.dev_left), "un prototype a déjà la ligne de l'année où il sortira")
	print("Les écrans")
	for x in [[60, "60", "1965"], [92, "70", "1973"]]:
		jeu.world.t = x[0]
		p._ecran("conception").premiere = false
		p.aller("conception")
		await _attendre(8)
		var conc = p.ecrans["conception"]
		for corps in ["berline", "coupe"]:
			conc.body = corps
			conc.ligne = "b" if corps == "coupe" else "a"
			conc._modifie()
			await _attendre(5)
			var v = _voiture_de(conc)
			var att := "%s%s_%s.png" % ["elegance" if corps == "coupe" else "moderne", x[1], corps]
			_verifier(v != null and v.texture.resource_path == "res://assets/voitures_grandes/" + att and v.cadre.size.x == 640.0 and v.serre.has_area(), "Études, %s : %s" % [x[2], att])
			await _photo("1_etudes_%s_%s" % [x[2], corps])
	_verifier(jeu.image_catalogue("break") == "res://assets/catalogue/break70.png", "les cinq types de voiture ont leur dessin d'époque")
	var carte = p._ecran("ville").carte
	var ps: Sprite2D = carte._sprite_vehicule("res://assets/voitures/adler70_berline.png")
	var va: Sprite2D = carte._sprite_vehicule("res://assets/voitures/adler_berline.png")
	_verifier(ps.hframes == 4 and is_equal_approx(ps.scale.x, va.scale.x), "en ville, elles sont à la même échelle que les anciennes")
	_verifier(carte._teinte_epoque("res://assets/voitures/montclair60_break.png", Color.RED) != null, "et se repeignent comme elles")
	carte._peindre(ps, "res://assets/voitures/elegance60_berline.png", jeu.COULEURS_VENUS["Bellandi"])
	_verifier(ps.material == jeu.materiau_couleur(jeu.COULEURS_VENUS["Bellandi"]), "les voitures de Bellandi restent rouges")
	ps.free()
	va.free()
	print("Le Salon et la une")
	var V = load("res://jeu/salon_vue.gd")
	var liste := []
	for y in [["Minerva", "elegance70_coupe", Color("2f5d46")], ["Montclair", "montclair70_berline", Color("2c4a7c")], ["Adler", "adler60_berline", Color("6a2c52")]]:
		liste.append({"nom": y[0], "couleur": y[2], "chemin": "res://assets/voitures/%s.png" % y[1], "materiau": null, "fiche": y[0]})
	var salon = V.new(liste, 1000.0)
	p.calque_fenetres.add_child(salon)
	await _attendre(6)
	var larg: Array = salon._voitures.map(func(sp): return sp.region_rect.size.x)
	_verifier(larg == [640.0, 640.0, 640.0], "au Salon, elles viennent des grandes vues")
	await _photo("2_salon")
	salon.queue_free()
	n.dev_left = 0
	n.launch_t = 84
	jeu.world.t = 92
	n.q_on_sale = 8
	n.q_style = 8
	var une: TextureRect = p._photo_presse(j, "citadine", n, Vector2(500, 360))
	_verifier(une.texture is AtlasTexture and une.texture.atlas.resource_path.get_file() == "moderne70_citadine.png" and une.texture.region.size.x > 250.0, "la photo de la une aussi")
	une.free()
	await _attendre(3)
	p.aller("production")
	await _attendre(12)
	await _photo("3_usine")
	p.aller("catalogue")
	await _attendre(12)
	await _photo("4_catalogue")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
