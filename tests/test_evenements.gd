# 0.16a3 (sous xvfb-run, 1920 × 1200) : les événements de l'histoire en une du journal, avec leurs conséquences chiffrées ;
# la grande décision porte la une quand il y en a une ; rien n'est modifié dans la partie.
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






const Ev = preload("res://jeu/evenements.gd")
const G = preload("res://moteur/moteur.gd")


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
	await _attendre(5)
	var w = jeu.world
	var c = jeu.joueur
	jeu.commande({"cmd": "design_model", "name": "Petite", "body": "citadine", "engine": "2t" if false else "4s", "finish": "std", "price": 5200, "immediate": true}, false)
	c.cash = 6000000.0
	var liste: Array = Ev.tous(w)
	var crises: int = Ev.TEXTES.keys().filter(func(k): return k.begins_with("vice") or k == "scandale").size()      # 0.18a3 : sans date à l'avance (test_interface_18a3)
	_verifier(liste.size() == Ev.TEXTES.size() - crises, "%d événements racontés, tous datés" % liste.size())
	print("Chaque une, chiffrée")
	var vues := 0
	var debordent := []
	for e in liste:
		w.t = e["t"]
		w.chron_t = -1
		w.news.clear()
		G.update_events(w)
		var avant := [w.fuel, w.demand, w.eco_mult, w.strike, w.chron.duplicate(), c.cash]
		var cq: Dictionary = Ev.consequences(w, c, e)
		G.chronique(w, "steel")
		if avant[0] != w.fuel or avant[1] != w.demand or avant[2] != w.eco_mult or avant[3] != w.strike or avant[5] != c.cash:
			debordent.append(e["cle"])
		p.evenement(e)
		await _attendre(6)
		var txt := _textes(p.calque_fenetres)
		if Ev.TEXTES[e["cle"]]["titre"] in txt and (cq["pays"].is_empty() or "Dans le pays" in txt):
			vues += 1
		print("   %s %d T%d : %s | %s" % [e["cle"], 1950 + w.t / 4, w.t % 4 + 1, cq["pays"].map(func(x): return "%s %s" % [x[0], x[1]]), cq["vous"].map(func(x): return "%s : %s" % [x[0], x[1]])])
		await _photo("une_" + e["cle"])
		p.fermer_fenetres()
	_verifier(vues == liste.size(), "%d unes affichées sur %d" % [vues, liste.size()])
	_verifier(debordent.is_empty(), "chiffrer ne change rien à la partie %s" % str(debordent))
	print("Annoncées au bon moment, une seule fois")
	jeu.vus = {}
	w.t = 4
	w.chron_t = -1
	G.update_events(w)
	p._evenement_vu = -1
	await _attendre(4)
	_verifier("L'acier manque" in _textes(p.calque_fenetres), "début 1951 : la une s'ouvre toute seule")
	p.fermer_fenetres()
	p._evenement_vu = -1
	await _attendre(4)
	_verifier(p.calque_fenetres.get_child_count() == 0, "refermée, elle ne revient pas")
	w.t = 27
	w.chron_t = -1
	G.update_events(w)
	p._evenement_vu = -1
	p._carrefour_vu = -1
	await _attendre(6)
	var t2 := _textes(p.calque_fenetres)
	_verifier("Le canal de Suez est fermé" in t2 and "Que faites-vous" in t2 and "Vanter la sobriété" in t2, "fin 1956 : la une et la décision dans la même page")
	await _photo("decision_suez")
	p.fermer_fenetres()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
