# 0.11a4 (sous xvfb-run) : la ville à deux échelles — atlas à jour, même image de loin avec ou sans atlas aux trois saisons,
# moins d'appels de dessin ; calque des voitures séparé des étiquettes ; limite de dézoom ; chaîne de l'usine allégée.
#   -- <dossier> [échelle du texte] : enregistre aussi des captures.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const D = preload("res://moteur/D.gd")
const Carriere = preload("res://jeu/carriere.gd")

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
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(20)
	p.fermer_fenetres()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 100, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Riviera", "body": "coupe", "engine": "6", "finish": "luxe", "price": 12660, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var carte = ville.carte
	var v = carte.ville
	var ech = v.echelles
	await _attendre(5)

	print("L'atlas")
	var perimes := []
	for ch in ech._places:
		var t: Texture2D = load(ch)
		if t.get_width() != int(ech._places[ch][2]) or t.get_height() != int(ech._places[ch][3]):
			perimes.append(ch)
	var absents := {}
	for n in v.objets.get_children():
		if n is Sprite2D and n.has_meta("decor") and n.texture and not ech._places.has(n.texture.resource_path):
			absents[n.texture.resource_path] = true
	_verifier(ech._places.size() > 90 and perimes.is_empty(), "l'atlas est à jour (sinon : outils/atlas/generer.py) %s" % str(perimes))
	print("    hors atlas : ", absents.keys())

	print("Deux échelles")
	carte.viser_quartier("centre", 0.9)
	await _attendre(3)
	_verifier(not ech.loin, "de près, les images d'origine")
	carte.ajuster()
	await _attendre(3)
	_verifier(ech.loin, "ville entière : l'atlas")
	p.visible = true
	carte.set_process(false)
	jeu.set_process(false)
	var sais = carte._sol_saison
	for s in ["ete", "automne", "hiver"]:
		sais.regler(s, carte, false)
		for f in [sais._fondu, sais._fondu_arbres]:
			if f != null and f.is_valid():
				f.custom_step(60.0)
		for z in [0.13, 0.36]:
			carte.viser_quartier("bourgeois", z)
			await _attendre(4)
			await _comparer(v, ech, s, z)
	carte.ajuster()
	v.regler_detail(carte.zoom)
	await _attendre(3)
	var avec: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_force(ech, false)
	await _attendre(3)
	var sans: float = Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)
	_force(ech, true)
	_verifier(avec < sans * 0.6, "au moins 40 %% d'appels de dessin en moins de loin (%d contre %d)" % [avec, sans])
	carte.set_process(true)

	print("Étiquettes et circulation")
	carte.ajuster()
	await _attendre(3)
	var e0: int = carte.calque.dessins
	var p0: int = carte._points.dessins
	await create_timer(3.0).timeout
	_verifier(carte.calque.dessins - e0 <= 1, "vue immobile : les étiquettes ne sont pas redessinées (%d)" % (carte.calque.dessins - e0))
	_verifier(carte._points.dessins > p0, "… les points des voitures, si (%d)" % (carte._points.dessins - p0))
	var ajuste: float = carte.zoom
	for k in 40:
		carte._zoomer(1 / 1.12, carte.size / 2.0)
	_verifier(carte.zoom > ajuste * 0.75 and carte.zoom < ajuste, "le dézoom s'arrête à 80 %% de la vue d'ensemble (%.3f pour %.3f)" % [carte.zoom, ajuste])

	print("Les rendus de la ville")
	carte.set_process(false)
	var Rendu = load("res://jeu/rendu_ville.gd")
	carte.viser_quartier("bourgeois", 0.5)
	v.regler_detail(carte.zoom)
	carte._points.visible = false
	carte.meteo.visible = false
	carte.calque.visible = false
	await _attendre(3)
	var cam := [carte.zoom, carte.monde.position]
	var coup: Vector2 = carte.size * Vector2(0.45, 0.55)
	var touche: String = carte._touche(coup)
	var ref: Image = await _vue(carte)
	for k in Rendu.PROFILS:
		carte.rendu.regler(k, 1.0)
		await _attendre(3)
		var im: Image = await _vue(carte)
		var ecart: float = im.compute_image_metrics(ref, false)["mean"]
		_verifier((ecart < 0.01) if k == "original" else (ecart > 0.5 and ecart < 45.0), "%s : écart avec l'original %.2f" % [Rendu.PROFILS[k]["nom"], ecart])
		_verifier(carte.zoom == cam[0] and carte.monde.position == cam[1] and carte._touche(coup) == touche, "… sans bouger la caméra, et le toucher vise juste")
		if k != "original":
			carte.monde.position += Vector2(3, 5)          # un glissement de quelques pixels : l'image glisse, rien ne grouille
			await _attendre(3)
			var im2: Image = await _vue(carte)
			carte.monde.position -= Vector2(3, 5)
			var t: Vector2i = im.get_size() - Vector2i(40, 40)
			var m2: float = im.get_region(Rect2i(Vector2i(20, 20), t - Vector2i(20, 20))).compute_image_metrics(im2.get_region(Rect2i(Vector2i(23, 25), t - Vector2i(20, 20))), false)["mean"]
			_verifier(m2 < 0.6, "… et sans scintiller quand la caméra glisse (%.2f)" % m2)
	for f in Rendu.FINESSES:
		carte.rendu.regler("original", f)
		await _attendre(2)
		_verifier((carte.rendu.fenetre == null) == (f > 0.99), "finesse %d %% : %s" % [int(f * 100), str(carte.rendu.fenetre.size) if carte.rendu.fenetre else "dessin direct"])
	carte.rendu.regler("original", 1.0)
	await _attendre(3)
	_verifier((await _vue(carte)).compute_image_metrics(ref, false)["mean"] < 0.01 and carte.monde.get_parent() == carte, "retour à l'original : au pixel près")
	carte._points.visible = true
	carte.calque.visible = true
	carte.set_process(true)

	print("La chaîne de l'usine")
	var ch = load("res://jeu/chaine.gd").new()
	ch.size = Vector2(1000, 250)
	root.add_child(ch)
	await _attendre(2)
	var d0: int = ch.dessins
	for k in 60:
		ch._process(1.0 / 60.0)
	_verifier(absi(int(round(ch._cycle * ch.periode() * 60.0)) - 60) < 40 and ch._attente < 1.0 / 24.0, "la chaîne avance à la même vitesse, dessinée 24 fois par seconde au plus")
	await _attendre(1)
	_verifier(ch.dessins >= d0 and ch._fond != null, "son décor est un calque à part, dessiné une fois")
	# 0.11a6 : le décor est l'image de l'atelier, les voitures des rendus 3D de profil, peints à la teinte de la marque
	ch.file = ["break", "berline"]
	ch.series = ["elegance", "moderne"]
	ch._cycle = 4.65
	var vs: Array = ch.voitures()
	_verifier(ch._decor != null and vs.size() == 8 and vs[1]["planche"] != null and vs[2]["planche"] != null and vs[1]["planche"] != vs[2]["planche"],
			"le décor de l'atelier et une planche par modèle (%d voitures sur la chaîne)" % vs.size())
	_verifier(ch._etat(vs[2]).x == 1.0 and ch._etat(vs[2]).y == 0.0 and ch._etat(vs[3]).y > 0.0 and ch._etat(vs[3]).y < 1.0 and ch._etat(vs[4]).y == 1.0
			and ch._etat(vs[4]).z == 0.0 and ch._etat(vs[5]).z == 1.0,
			"caisse en blanc à la soudure, en cours de peinture au troisième poste, sans roues au quatrième, finie au cinquième")
	_verifier(ch._laque.material is CanvasItemMaterial and (ch._laque.material as CanvasItemMaterial).blend_mode == CanvasItemMaterial.BLEND_MODE_ADD
			and absf(ch.custom_minimum_size.y - roundf(1000.0 * 350.0 / 1536.0)) <= 1.0, "la peinture est un calque en addition ; la hauteur suit la largeur (%d)" % int(ch.custom_minimum_size.y))
	# 0.11a7 : les ouvriers, figurines de profil, chacun à son poste
	var eq: Array = ch.ouvriers()
	var soudeurs := eq.filter(func(o): return o[0] == ch.SOUDEUR)
	_verifier(ch._ouvriers != null and eq.size() == 8 and soudeurs.size() == 2 and soudeurs[0][2] != soudeurs[1][2]
			and absf((soudeurs[0][1] + soudeurs[1][1]) / 2.0 - ch.PLACES[3]) < 0.01,
			"huit ouvriers sur la chaîne qui tourne, deux soudeurs face à face de part et d'autre de la caisse")
	var monteur: Array = eq.filter(func(o): return o[0] == ch.MONTEUR)[0]
	_verifier(absf(monteur[1] + ch.CLE.x - (ch.PLACES[5] + ch.ESSIEUX[vs[4]["genre"]][0] * ch.METRE)) < 0.01, "la clé du monteur tombe sur la roue arrière de la voiture (%s)" % vs[4]["genre"])
	ch.greve = true
	var piquet: Array = ch.ouvriers()
	ch.greve = false
	ch.cadence = 0.0
	var attente: Array = ch.ouvriers()
	ch.cadence = 1.0
	_verifier(piquet.size() == 3 and piquet.all(func(o): return o[0] == ch.DEBOUT) and attente.size() == 5 and attente.all(func(o): return o[0] == ch.DEBOUT),
			"en grève, trois ouvriers au piquet ; chaîne arrêtée, un ouvrier attend à chaque poste")
	var Sol = load("res://ville/sol.gd")
	_verifier(Sol.textures_champs().get_layers() == 12 and Sol.MAILLE_RUE.size() == 10, "douze textures de sol : quatre champs, quatre rues, quatre sols végétaux ; la rue pavée puis goudronnée en mêle deux")
	var essences := {}
	for sp in v.objets.get_children():
		if sp is Sprite2D and sp.texture != null and "arbre_" in sp.texture.resource_path:
			essences[sp.texture.resource_path.get_file()] = int(essences.get(sp.texture.resource_path.get_file(), 0)) + 1
	_verifier(essences.size() >= 6 and essences.has("arbre_buisson.png") and int(essences.get("arbre_2.png", 0)) > 20,
			"les arbres de la planche : %d images, des platanes le long des boulevards (%d), des massifs d'arbustes (%d)" % [essences.size(), int(essences.get("arbre_2.png", 0)), int(essences.get("arbre_buisson.png", 0))])
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)


## Le milieu de la carte à l'écran, sans l'interface.
func _vue(carte) -> Image:
	p.visible = true
	await RenderingServer.frame_post_draw
	return root.get_texture().get_image().get_region(Rect2i(500, 330, 460, 380))


func _force(ech, oui: bool) -> void:
	ech.loin = oui
	ech.matieres()


## La même vue avec et sans l'atlas : l'écart moyen doit rester sous un seuil invisible.
func _comparer(v, ech, saison: String, z: float) -> void:
	_force(ech, true)
	await _attendre(4)
	await RenderingServer.frame_post_draw
	var a: Image = root.get_texture().get_image()
	_force(ech, false)
	await _attendre(4)
	await RenderingServer.frame_post_draw
	var b: Image = root.get_texture().get_image()
	_force(ech, true)
	if not OS.get_cmdline_user_args().is_empty():
		var d: String = OS.get_cmdline_user_args()[0]
		DirAccess.make_dir_recursive_absolute(d)
		a.save_png("%s/%s_%d_atlas.png" % [d, saison, int(z * 100)])
		b.save_png("%s/%s_%d_images.png" % [d, saison, int(z * 100)])
	var m: Dictionary = a.compute_image_metrics(b, false)
	_verifier(m["mean"] < 3.0, "%s, zoom %.2f : même image (écart moyen %.2f sur 255)" % [saison, z, m["mean"]])


## Les lignes du palmarès présentes sous un nœud.
func _titres(n: Node) -> Array:
	var out := []
	if n.has_meta("titre_palmares"):
		out.append(n)
	for e in n.get_children():
		out.append_array(_titres(e))
	return out
