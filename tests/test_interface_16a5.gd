# 0.16a5 (sous xvfb-run) : la première voiture en deux étapes, le nom des projets, les parts de marché en barres, et la percée
# (une concession et sa voiture, chiffrées ensemble) : pour les concurrents, et proposée au joueur.
extends SceneTree

const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Attention = preload("res://jeu/attention.gd")
const Ex = preload("res://moteur/export.gd")
const En = preload("res://moteur/encheres.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const T = preload("res://moteur/types.gd")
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


func _boutons(n: Node, meta: String) -> Array:
	return _avec_meta(n, meta).filter(func(b): return b.is_visible_in_tree())


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	await _attendre(30)
	print("La première voiture, en deux étapes")
	jeu.regler_duree(1975)
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 1003, "notables")
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["bourgeois", "touristique"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 100, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
	ville.mode_fondation = false
	p._fondation_voiture()
	await _attendre(10)
	var conc = p.ecrans["conception"]
	_verifier(conc.etape_projets.is_visible_in_tree() and not conc.pied.is_visible_in_tree(), "d'abord les projets, sans le dessin")
	var choix := _boutons(conc.etape_projets, "choisir_projet")
	_verifier(choix.size() == jeu.etude.size() and choix.all(func(b): return conc.get_global_rect().grow(1).encloses(b.get_global_rect())), "les %d carrosseries, toutes à l'écran" % choix.size())
	await _photo("1_projets")
	choix.filter(func(b): return b.get_meta("choisir_projet") == "coupe")[0].pressed.emit()
	await _attendre()
	_verifier(conc.body == "coupe" and conc.pied.is_visible_in_tree() and not conc.etape_projets.visible, "le coupé choisi, le dessin s'ouvre")
	_boutons(conc.choix, "revoir_projets")[0].pressed.emit()
	await _attendre()
	_verifier(conc.etape_projets.is_visible_in_tree(), "on peut revenir aux projets")
	conc.dessiner()
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	p.etape = "jeu"
	var c = jeu.joueur
	_verifier(c.active_models().size() == 1 and c.active_models()[0].spec.body == "coupe", "la partie commence avec un coupé")
	p.aller("conception")
	await _attendre()
	_verifier(conc.nom != c.active_models()[0].name and not conc.etape_projets.visible and "Nouveau projet" in conc.etiquette.text, "le projet suivant a son nom (« %s ») et se dit nouveau projet" % conc.nom)

	print("Les parts de marché")
	for q in 3:
		p._suivant()
		await _attendre(2)
		p.fermer_fenetres()
	p.aller("ville")
	var calque = ville.carte.calque
	var juste := true
	for q in Ville.QUARTIERS:
		var b: Array = calque._parts_barre(q)
		if not b.is_empty() and absf(b.reduce(func(a, x): return a + x[1], 0.0) - 1.0) > 1e-6:
			juste = false
	_verifier(juste, "dans chaque quartier, la barre fait le total des ventes")
	var somme := 0.0
	for x in jeu.world.companies:
		somme += maxf(0.0, calque._part_ville(x))
	_verifier(absf(somme - 1.0) < 1e-6, "et les parts de la ville aussi")
	p.lire_carte("concurrence")
	await _attendre(6)
	_verifier(calque.ecrits.filter(func(x): return String(x[0]).begins_with("USINE")).all(func(x): return "des ventes de la ville" in x[1]), "les usines disent la part de la ville, plus leur capacité")
	await _photo("2_parts")
	p.lire_carte("ville")

	print("La percée")
	while jeu.world.t < 13 or jeu.world.t % 4 == 0:
		p._suivant()
		await _attendre(2)
		p.fermer_fenetres()
	c.cash = 6000000.0
	c.debt = 0.0
	for r in jeu.world.companies:          # 0.18a4 : l'effet d'un Salon passe en un an, la percée se juge sans lui
		for m in r.models:
			m.salon = []
	var avant := [c.dealers.duplicate(), c.lots.duplicate(), c.models.size(), c.cash]
	var x := IA.percee(jeu.world, c)
	_verifier([c.dealers, c.lots, c.models.size(), c.cash] == avant, "la chercher ne change rien à la maison")
	_verifier(not x.is_empty() and float(x["gain"]) > 0.0 and int(x["retour"]) <= int(D.REGLES_010["essor"]["percee"]["retour"]), "une maison de luxe qui a de l'argent : %s, %s, %d F par trimestre, remboursé en %d trimestres" % [
			x.get("q", "-"), x["spec"].body if x.has("spec") else "-", int(x.get("gain", 0)), int(x.get("retour", 0))])
	var base: float = E.forecast(jeu.world, c)[1]
	c.lots[x["q"]] = x["lot"]
	var ensemble: float = E.forecast(jeu.world, c, null, c.dealers + [x["q"]], [[x["spec"], x["prix"]]])[1] - base - E.dealer_fixed(D.DISTRICT[x["q"]], jeu.world.t) - int(x["places"]) * D.FACTORY_FIXED * E.wage(jeu.world.t)
	c.lots.erase(x["q"])
	_verifier(absf(ensemble - float(x["gain"])) < 0.03 * absf(ensemble) + 500.0, "le gain annoncé est bien celui des deux ensemble (%d contre %d)" % [int(x["gain"]), int(ensemble)])
	p._maj()
	await _attendre()
	var att: Array = Attention.liste(jeu).filter(func(a): return String(a["cle"]).begins_with("percee:"))
	_verifier(att.size() == 1 and att[0]["n"] == 0, "elle est proposée au joueur, sans presser")
	p.percee()
	await _attendre(4)
	await _photo("3_percee")
	if not load("res://moteur/encheres.gd").rival(jeu.world, c, x["lot"]).is_empty():
		_verifier("Participer aux enchères" in _textes(p.calque_fenetres), "un concurrent veut le terrain : la fenêtre mène aux enchères")
		for r in jeu.rivaux():
			r.cash = 0.0
		p.fermer_fenetres()
		p.percee()
		await _attendre(4)
	var ok := _boutons(p.calque_fenetres, "percee")
	_verifier(ok.size() == 1, "la fenêtre chiffre les deux ensemble")
	ok[0].pressed.emit()
	await _attendre()
	_verifier(c.dealers.has(x["q"]) and p.courant == "conception" and conc.body == x["spec"].body and is_equal_approx(conc.prix, float(x["prix"])), "le terrain est acheté, la voiture prête à lancer (%s, %s, %s, %d)" % [c.dealers, p.courant, conc.body, int(conc.prix)])
	jeu.world.chaine = false
	c.dealers.erase(x["q"])
	c.lots.erase(x["q"])
	_verifier(IA.percee(jeu.world, c).is_empty(), "les parties d'avant gardent leurs règles")
	jeu.world.chaine = true

	print("Un concurrent fait la sienne")
	var w = IA.new_world(1003, false, null, false, 1975, true, "0.10", 1.0, 1.0, "notables")
	w.chaine = true
	var fait := false
	for t in 60:
		for r in w.companies:
			r.cash = maxf(r.cash, 4000000.0)
		C.advance(w)
		if w.companies.any(func(r): return int(r.ai_mem.get("percees", 0)) > 0):
			fait = true
			break
	_verifier(fait and w.news.any(func(n): return "sort de ses quartiers" in n), "au trimestre %d, et la presse le dit" % w.t)
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
