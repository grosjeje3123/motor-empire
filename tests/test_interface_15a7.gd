# 0.15a7 (sous xvfb-run, 1920 × 1200) : l'onglet « À l'étranger », les trois banques, la salle des ventes, les cinq voitures.
extends SceneTree

const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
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


func _un(n: Node, cle: String, valeur) -> Node:
	for x in _avec_meta(n, cle):
		if x.get_meta(cle) == valeur:
			return x
	return null


func _essai() -> void:
	D.charger()
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	await _nouvelle()
	var j = jeu.joueur
	j.cash = 6000000.0
	print("À l'étranger")
	p.aller("etranger")
	await _attendre(8)
	var tx := _textes(p)
	_verifier("Vendre à l'étranger" in tx and "S'ouvre aux constructeurs français" in tx, "l'onglet existe ; les pays s'ouvrent avec les années")
	for i in 4:
		jeu.trimestre_suivant()
	await _attendre(4)
	p.fermer_fenetres()
	p.aller("etranger")
	await _attendre(8)
	_un(p, "agence_ouvrir", "belgique").pressed.emit()
	await _attendre(6)
	_verifier(j.export.has("belgique") and _avec_meta(p, "agence_fermer").size() == 1, "un toucher ouvre l'agence de Bruxelles")
	jeu.world.t = 40
	for pays in ["allemagne", "suisse"]:
		jeu.commande({"cmd": "agence_ouvrir", "pays": pays})
	for i in 3:
		jeu.trimestre_suivant()
	await _attendre(4)
	p.fermer_fenetres()
	await _attendre(8)
	tx = _textes(p.ecrans["etranger"])
	_verifier("Dernier trimestre" in tx and "Notoriété là-bas" in tx and "Marché commun" in tx, "les cartes disent ce que l'agence a rapporté")
	_verifier(_avec_meta(p, "agence_fermer").all(func(b): return b.size.y >= 55.0), "des boutons à toucher du doigt")
	await _photo("1_etranger")
	print("Les banques")
	p.aller("finances")
	await _attendre(8)
	tx = _textes(p.ecrans["finances"])
	p.aller("banque")                              # 0.17a1 : la banque a son onglet
	await _attendre(8)
	tx += _textes(p.ecrans["banque"])
	_verifier("Trois banques" in tx and "Comptoir Wallet" in tx and "dont l'étranger" in tx and "Agences à l'étranger" in tx, "les banques, et l'étranger dans les comptes")
	var cash: float = j.cash
	_avec_meta(p.ecrans["banque"], "banque").back().pressed.emit()
	await _attendre(6)
	_verifier(j.cash > cash and j.prets.size() == 1 and _avec_meta(p.ecrans["banque"], "banque_solder").size() == 1, "un toucher emprunte ; la carte montre ce qui reste")
	var sc = _avec_meta(p.ecrans["banque"], "banque_solder")[0]
	var pr: Node = sc
	while pr != null and not pr is ScrollContainer:
		pr = pr.get_parent()
	pr.scroll_vertical = 100000
	await _attendre(6)
	await _photo("2_banques")
	print("La salle des ventes")
	p.aller("ville")
	await _attendre(6)
	var lot := ""
	for g in 300:
		for d in D.DISTRICTS:
			for l in E.free_lots(jeu.world, d.key):
				var r := En.rival(jeu.world, j, l)
				if lot == "" and not r.is_empty() and float(r["plafond"]) > 1.3 * float(r["prix"]):
					lot = l
		if lot != "":
			break
		jeu.world.seed += 1
	_verifier(lot != "", "un terrain convoité")
	var ev = p._ecran("ville")
	ev.selection = "lot:" + lot
	ev.rafraichir()
	await _attendre(6)
	_verifier("veut aussi ce terrain" in _textes(ev), "la fiche du terrain le dit")
	await _photo("3_terrain")
	p.enchere(lot)
	await _attendre(6)
	_verifier(_avec_meta(p.calque_fenetres, "enchere").size() == 3, "monter, laisser ou sortir")
	_un(p.calque_fenetres, "enchere", "monter").pressed.emit()
	await _attendre(6)
	_verifier(p._mise > 0.0 and p._contre > p._mise and _avec_meta(p.calque_fenetres, "enchere").size() == 2, "le concurrent suit ; on ne peut plus sortir sans rien dire")
	await _photo("4_salle")
	for i in 20:
		if p._contre <= 0.0:
			break
		_un(p.calque_fenetres, "enchere", "monter").pressed.emit()
		await _attendre(3)
	await _photo("5_adjuge")
	cash = j.cash
	_un(p.calque_fenetres, "enchere", "signer").pressed.emit()
	await _attendre(6)
	_verifier(E.lot_owner(jeu.world, lot) == j and absf(cash - j.cash - p._mise) < 1.0 and p.calque_fenetres.get_child_count() == 0, "adjugé, payé, ouvert")
	print("Cinq voitures")
	for b in ["citadine", "break", "coupe", "utilitaire", "berline"]:
		if j.active_models().any(func(m): return m.spec.body == b):
			continue
		j.cash = 6000000.0
		jeu.commande({"cmd": "design_model", "name": "Minerva " + b.capitalize(), "body": b, "engine": "4s", "finish": "std", "price": 7500})
		for i in 3:
			jeu.trimestre_suivant()
	p.fermer_fenetres()
	_verifier(j.active_models().size() == 5, "une voiture par carrosserie")
	for e in ["catalogue", "production"]:
		p.aller(e)
		await _attendre(20)
		await _photo("6_" + e)
	print("La musique")
	var so = root.get_node("Sons")
	jeu.world.t = 20
	_verifier(so.morceau_du_moment() == "musique_1950", "la valse en 1955")
	jeu.world.t = 48
	_verifier(so.morceau_du_moment() == "musique_1960", "la bossa en 1962")
	so.musique = 0.5
	so._lecteur.stop()
	so._repit = 0.0
	await _attendre(5)
	_verifier(so._lecteur.playing and so._morceau == "musique_1960" and so._lecteur.stream.get_length() > 60.0, "elle joue")
	p._options()
	await _attendre(6)
	_verifier(_avec_meta(p.calque_fenetres, "musique").size() == 2, "son volume à part, dans les options")
	for i in 6:
		_avec_meta(p.calque_fenetres, "musique")[0].pressed.emit()
	await _attendre(4)
	_verifier(so.musique == 0.0 and not so._lecteur.playing, "on peut la couper sans couper les bruits de la ville")
	await _photo("65_options")
	print("Les défis")
	p.fermer_fenetres()
	p._fondation_usine()
	await _attendre(8)
	var cash0: float = jeu.joueur.cash
	_un(p.calque_fenetres, "duree", 0).pressed.emit()
	await _attendre(8)
	_verifier(jeu.defi == "tete" and jeu.annee_fin() == 1954 and _avec_meta(p.calque_fenetres, "defi").size() == 4, "« Un défi court » : quatre défis, le premier choisi, la partie s'arrête en 1954")
	_un(p.calque_fenetres, "defi", "poches").pressed.emit()
	_un(p.calque_fenetres, "defi", "poches").button_pressed = true
	await _attendre(6)
	_verifier(jeu.defi == "poches" and absf(jeu.joueur.cash - 0.75 * cash0) < 1.0 and jeu.annee_fin() == 1956, "les poches presque vides : trois quarts de l'argent")
	await _photo("7_defis")
	_un(p.calque_fenetres, "defi", "tete").pressed.emit()
	_verifier(absf(jeu.joueur.cash - cash0) < 1.0, "changer de défi rend l'argent")
	p.fermer_fenetres()
	await _nouvelle()
	jeu.regler_defi("peuple")
	p.etape = "jeu"
	p._maj()
	await _attendre(4)
	_verifier("VOTRE DÉFI" in _textes(p) and "6\u00a0000" in _textes(p), "le défi en tête de la colonne de gauche")
	await _photo("8_colonne")
	jeu.joueur.models[0].spec.body = "citadine"
	jeu.joueur.models[0].sold_total = 6000
	jeu.trimestre_suivant()
	_verifier(jeu.defi_fait != "" and preload("res://jeu/defis.gd").reussis().has("peuple"), "réussi, daté, gardé pour les parties suivantes")
	jeu.world.t = jeu.world.end_t - 1
	jeu.trimestre_suivant()
	await _attendre(6)
	p.fermer_fenetres()
	p._fin()
	await _attendre(10)
	_verifier("Défi réussi : La voiture du peuple" in _textes(p.calque_fenetres), "le bilan de fin le dit")
	await _photo("9_fin")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
