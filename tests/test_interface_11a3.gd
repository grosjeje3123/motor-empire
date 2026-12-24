# 0.11a3 (sous xvfb-run, 1920 × 1200) : le visage de la ville annoncé à la fondation, le palmarès dans la vitrine et à
# l'écran de fin, les titres gardés au musée, les ombres de contact et le papier des fenêtres.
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
	if OS.get_cmdline_user_args().size() > 1:
		S.echelle_texte = float(OS.get_cmdline_user_args()[1])
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()

	print("Le visage de la ville")
	jeu.nouvelle_partie("Minerva", 7)
	_verifier(jeu.world.visage == "" and jeu.phrase_visage() == "", "une graine imposée garde la ville de référence")
	p._fondation_usine()
	_verifier(jeu.world.visage != "" and jeu.phrase_visage() != "", "une partie ordinaire reçoit un visage (%s)" % jeu.world.visage)
	_verifier("Terrain " in jeu.phrase_visage(), "et la fondation dit ce que vaut le terrain (0.11a6)")
	jeu.nouvelle_partie("Minerva", 7, "balneaire")
	p._fondation_quartiers()
	await _attendre(8)
	var tf := _textes(p.calque_fenetres)
	_verifier("Station balnéaire" in tf and "Touristique +" in tf and "Moins :" in tf, "la fenêtre des concessions l'annonce, quartiers à l'appui")
	await _photo("1_fondation")
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "touristique")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 100, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Riviera", "body": "coupe", "engine": "6", "finish": "luxe", "price": 12660, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	await _attendre(10)
	ville.selection = "touristique"
	ville.rafraichir()
	await _attendre(5)
	var attendu: int = int(round(jeu.world.acheteurs(D.DISTRICT["touristique"]) * jeu.world.demand))
	_verifier(str(attendu) in _textes(ville).replace(" ", "").replace(" ", "") and attendu > int(1.5 * D.DISTRICT["touristique"].buyers(jeu.world.t) * jeu.world.demand),
			"la fiche du quartier touristique donne ses acheteurs de cette ville-ci (%d)" % attendu)
	ville.selection = ""
	ville.rafraichir()

	print("Patine")
	var om: Node2D = ville.carte.ville.ombres
	_verifier(om != null and om.get_child_count() >= 1 and om.get_child(0) is MeshInstance2D and om.get_child(0).mesh.get_surface_count() == 1
			and om.get_index() < ville.carte.ville.objets.get_index(), "les ombres de contact : un seul maillage, sous les dessins")
	var Sol = load("res://ville/sol.gd")
	_verifier(Sol.textures_champs().get_layers() == Sol.COUCHES.size() + Sol.RUES.size() + Sol.VEGETAL.size() and Sol.RUES.all(func(n): return ResourceLoader.exists("res://assets/rues/%s.png" % n))
			and Sol.VEGETAL.all(func(n): return ResourceLoader.exists("res://assets/sols/%s.png" % n)),
			"les quatre sols de rue (0.11a4) et les quatre sols végétaux (0.11a6) sont chargés à la suite des champs")
	p.vitrine()
	await _attendre(6)
	var fen: Node = p.calque_fenetres.get_child(p.calque_fenetres.get_child_count() - 1)
	_verifier(fen is PanelContainer and fen.get_theme_stylebox("panel") is StyleBoxTexture, "les fenêtres sont en papier")
	_verifier(not ("Le palmarès de" in _textes(p.calque_fenetres)), "la première année, la vitrine ne parle pas encore de palmarès")
	p.fermer_fenetres()

	print("Le palmarès")
	for k in 4:
		jeu.trimestre_suivant()
		await _attendre(4)
		p.fermer_fenetres()
	var pal: Array = Carriere.palmares(jeu)
	_verifier(pal.size() == 6 and pal.all(func(d): return d["rangs"].size() >= 3 and d["rangs"][0][1] >= d["rangs"][1][1]), "six titres, chaque constructeur classé")
	jeu.joueur.reputation = 99.0
	pal = Carriere.palmares(jeu)
	var prest: Dictionary = pal.filter(func(d): return d["id"] == "prestige")[0]
	_verifier(prest["joueur"] and prest["tenant"] == jeu.joueur.name and "Marque de prestige" in Carriere.titres(jeu), "la meilleure réputation donne « Marque de prestige » au joueur")
	var val: Dictionary = pal.filter(func(d): return d["id"] == "valeur")[0]
	var premier: bool = jeu.rivaux().all(func(r): return r.bankrupt or r.value() < jeu.joueur.value())
	_verifier(val["joueur"] == premier and (val["tenant"] == jeu.joueur.name) == premier, "le titre de la valeur va au mieux valorisé (%s)" % val["tenant"])
	p.vitrine()
	await _attendre(6)
	var tv := _textes(p.calque_fenetres)
	_verifier("Le palmarès de 1960" in tv and "Marque de prestige" in tv and "Constructeur populaire" in tv and "pour vous" in tv, "la vitrine donne le palmarès du moment")
	var marques: Array = _titres(p.calque_fenetres)
	_verifier(marques.size() == 6 and marques.filter(func(t): return t.get_meta("au_joueur")).size() == Carriere.titres(jeu).size(), "six lignes, celles du joueur signalées")
	await _photo("2_vitrine")
	p.fermer_fenetres()

	print("La fin de partie")
	jeu.world.t = jeu.world.end_t
	p._fin()
	await _attendre(8)
	var tfin := _textes(p.calque_fenetres)
	_verifier("Fin 1960" in tfin and "Le palmarès de 1960" in tfin and "au palmarès" in tfin and ("Vous finissez en tête" if premier else "reste le premier constructeur") in tfin, "l'écran de fin donne le rang et le palmarès")
	_verifier(_titres(p.calque_fenetres).size() == 6, "les six titres y sont")
	await _photo("3_fin")
	jeu.Profil.noter(jeu)
	var fiche: Dictionary = jeu.Profil.lire()["parties"].get(jeu.dossier_partie().get_file(), {})
	_verifier(fiche.get("titres", []).has("Marque de prestige") and fiche.get("visage", "") == "balneaire", "le musée garde les titres et le visage de la ville")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)


## Les lignes du palmarès présentes sous un nœud.
func _titres(n: Node) -> Array:
	var out := []
	if n.has_meta("titre_palmares"):
		out.append(n)
	for e in n.get_children():
		out.append_array(_titres(e))
	return out
