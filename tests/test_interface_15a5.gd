# 0.15a5 (sous xvfb-run, 1920 × 1200) : « L'usine » à l'écran et en ville — la chaîne qu'on règle, le parc des voitures
# neuves, les usines qu'on bâtit sur les terrains de la carte.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Us = preload("res://moteur/usine.gd")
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
	jeu.regler_duree(1960)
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
	var prod = p._ecran("production")
	print("La chaîne")
	prod.section = "chaine"
	p.aller("production")
	await _attendre(10)
	var postes: Array = _avec_meta(prod, "poste")
	_verifier(postes.size() == 5 and "La chaîne sort 200 voitures" in _textes(prod), "cinq postes sous leur dessin, et ce que sort la chaîne")
	var petits := 0
	for b in _avec_meta(prod, "equipe_plus") + _avec_meta(prod, "equipe_moins") + _avec_meta(prod, "machine") + _avec_meta(prod, "cadence"):
		if b.size.y < 57.0 or b.size.x < 57.0:
			petits += 1
	_verifier(petits == 0, "les boutons se touchent du doigt (7 mm)")
	_verifier(j.equipes.is_empty(), "au départ, le directeur d'usine répartit")
	_un(prod, "equipe_plus", 2).pressed.emit()
	await _attendre(4)
	_verifier(j.equipes.size() == 5 and int(D.psum(j.equipes)) == 30, "« + » à la peinture : %s, toujours trente équipes" % str(j.equipes))
	for i in 4:
		_un(prod, "equipe_plus", 2).pressed.emit()
		await _attendre(3)
	_verifier(j.equipes[2] >= 10 and Us.rendement(jeu.world, j) < 0.95 and "il retient les autres" in _textes(prod), "cinq de plus : un autre poste retient la chaîne, et on le voit")
	await _photo("1_chaine_goulot")
	_un(prod, "chaine_conseil", true).pressed.emit()
	await _attendre(4)
	_verifier(Us.rendement(jeu.world, j, prod._volumes(j, jeu.world)) > 1.0, "la proposition du directeur la remet d'aplomb (%s)" % str(j.equipes))
	_un(prod, "chaine_auto", true).pressed.emit()
	await _attendre(4)
	_verifier(j.equipes.is_empty(), "et on peut lui rendre la main")
	var c0: float = j.cash
	_un(prod, "machine", "soudure").pressed.emit()
	await _attendre(4)
	_verifier(j.machines == ["soudure"] and j.cash < c0 and _un(prod, "machine", "soudure") == null, "une machine s'achète d'un toucher")
	_verifier(jeu.annuler() and jeu.joueur.machines.is_empty(), "« Annuler » la reprend")
	j = jeu.joueur
	await _attendre(4)
	_un(prod, "cadence", "forcee").pressed.emit()
	await _attendre(4)
	_verifier(j.cadence == "forcee" and "224 voitures" in _textes(prod), "cadence forcée : 224 voitures")
	_un(prod, "cadence", "").pressed.emit()
	await _attendre(4)
	print("Le parc")
	j.models[0].stock = 60
	j.models[0].stock_value = 220000.0
	prod.section = "produire"
	prod.rafraichir()
	await _attendre(8)
	var parcs: Array = _avec_meta(prod, "parc")
	_verifier(parcs.size() == 1 and parcs[0].get_child_count() == int(round(30 * 60.0 / 80.0)) and "60 voitures sur 80 places" in _textes(prod), "soixante voitures sur quatre-vingts places : le dessin en montre les trois quarts")
	await _photo("2_parc")
	j.models[0].stock = 130
	j.models[0].stock_value = 480000.0
	prod.rafraichir()
	await _attendre(6)
	_verifier("50 voitures dehors" in _textes(prod) and "Le parc déborde" in _textes(prod), "au-delà, elles dorment dehors : c'est écrit, chiffré, et le directeur le dit")
	await _photo("3_parc_deborde")
	_un(prod, "parc_agrandir", true).pressed.emit()
	await _attendre(4)
	_verifier(j.parc_plus == 1 and "120 places" in _textes(prod), "le parc s'agrandit")
	_un(prod, "parc_garnir", true).pressed.emit()
	await _attendre(4)
	_verifier(j.lisser, "« garnir le parc » se règle là")
	j.lisser = false
	print("Les autres usines")
	jeu.world.t = 12
	j.cash = 9000000.0
	jeu.change.emit()
	p.aller("ville")
	await _attendre(6)
	var ecran = p.ecrans["ville"]
	var carte = ecran.carte
	_verifier(carte.ville.terrains_usine.size() == 3, "trois terrains sur la carte")
	var tr: Dictionary = carte.ville.terrains_usine["corons"]
	_verifier(carte.usages_usine().size() == 3 and carte.ville.usines["usine_site_corons"].all(func(m): return not m[0].visible), "ce sont des champs tant que personne n'y bâtit")
	carte.viser(carte.ville.centre_parcelle(tr), 0.6)
	await _attendre(6)
	carte.cliquer(carte.vers_ecran(carte.ville.centre_parcelle(tr)))
	await _attendre(6)
	_verifier(ecran.selection == "usine_site_corons" and "Les Corons" in _textes(ecran) and "Bâtir une usine ici" in _textes(ecran), "on touche le terrain : sa fiche, et de quoi y bâtir")
	await _photo("4_terrain")
	p.ouvrir_usines()
	await _attendre(10)
	_verifier(prod.section == "usines" and _avec_meta(prod, "site").size() == 3, "le bouton ouvre l'écran Usine, sur les trois terrains")
	_un(prod, "site_taille", ["corons", 300]).pressed.emit()
	await _attendre(4)
	await _photo("5_usines")
	_un(prod, "usine_batir", "corons").pressed.emit()
	await _attendre(6)
	_verifier(j.sites.size() == 1 and int(j.sites[0]["places"]) == 300 and int(j.sites[0]["reste"]) == 3 and "encore 3 trimestres" in _textes(prod), "300 places commandées : le chantier est annoncé")
	p.aller("ville")
	jeu.change.emit()
	await _attendre(6)
	_verifier(carte._usines_ville.etats["corons"]["etat"] == "chantier" and carte._usines_ville.etats["corons"]["decor"].size() >= 5, "en ville : la terre est retournée, la grue est là")
	await _photo("6_chantier")
	j.sites[0]["reste"] = 0
	j.capacity += 300
	jeu.change.emit()
	await _attendre(8)
	_verifier(carte._usines_ville.etats["corons"]["etat"] == "usine" and carte.ville.usines["usine_site_corons"].any(func(m): return m[0].visible) and "usine_site_corons" in carte.usages_usine(), "puis l'usine paraît, à la couleur de la marque")
	_verifier(carte._usines_ville.voitures.has("usine_site_corons") and not carte._usines_ville.voitures["usine_joueur"].is_empty(), "des voitures neuves attendent dans les cours")
	await _photo("7_usine")
	p.ouvrir_usines()
	await _attendre(8)
	_un(prod, "usine_corps", ["corons", "berline"]).pressed.emit()
	await _attendre(4)
	_verifier(j.sites[0]["corps"] == "berline", "on la réserve à la berline")
	await _photo("8_usines_apres")
	print("Une sauvegarde d'avant la 0.15a5")
	jeu.world.chaine = false
	j.sites = []
	j.capacity = 200
	prod.section = "produire"
	jeu.change.emit()
	prod.rafraichir()
	await _attendre(8)
	var tx := _textes(prod)
	_verifier(not "La chaîne\n" in tx and _avec_meta(prod, "parc").is_empty() and "Agrandir" in tx and not "Usines " in tx, "l'usine d'avant, avec ses boutons d'avant")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
