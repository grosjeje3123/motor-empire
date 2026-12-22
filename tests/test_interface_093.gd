# Ateliers et après-vente dans l'interface (0.9a3), avec affichage (sous xvfb-run sans écran) : section « Atelier et
# après-vente » de la fenêtre d'une concession (chiffres avant ouverture, bilan, tarifs chiffrés, fermeture), fenêtre
# Concessions, fiche de la ville, compte de résultat, conseil du concessionnaire. Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const R = preload("res://moteur/reseau.gd")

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


func _boutons(racine: Node, debut: String) -> Array:
	return racine.find_children("*", "Button", true, false).filter(func(b): return b.text.begins_with(debut) and b.is_visible_in_tree())


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	var c = jeu.joueur
	_verifier(jeu.world.regles == jeu.REGLES and jeu.world.apres_vente_actif(), "une nouvelle partie se joue en règles 0.9c")
	c.cash += 3000000.0
	for i in 8:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != c.name)
	var k := "residentiel"
	_verifier(D.psum(c.parc.values()) > 300, "après deux ans, %d voitures Minerva roulent en ville" % int(D.psum(c.parc.values())))

	print("Avant d'ouvrir")
	p.aller("reseau")
	await _attendre()
	var txt := _textes(p.ecrans["reseau"])
	_verifier("Atelier" in txt and "dans ses quartiers" in txt, "fenêtre Concessions : pas d'atelier, et le parc de chaque concession")
	p._concession(k)
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Atelier et après-vente" in txt and "garagistes indépendants" in txt and "Atelier aujourd'hui (tarif normal)" in txt and "au rythme des ventes" in txt and "Acheteurs attirés par l'atelier" in txt,
			"la fenêtre de la concession chiffre l'atelier : aujourd'hui, à terme, acheteurs attirés")
	var ouvrir := _boutons(p.calque_fenetres, "Ouvrir un atelier")
	_verifier(ouvrir.size() == 1 and not ouvrir[0].disabled and ("rentré en" in txt or "pas encore assez" in txt), "bouton « Ouvrir un atelier » avec son prix et son délai de retour")
	var caisse: float = c.cash
	var prix: float = R.cout_atelier(jeu.world)
	ouvrir[0].pressed.emit()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier(c.halls[k]["atelier"] and absf(caisse - c.cash - prix) < 1.0 and "premier bilan au prochain trimestre" in txt and "Modéré" in txt and "Élevé" in txt and "en vigueur" in txt,
			"atelier ouvert : tarifs chiffrés, premier bilan au prochain trimestre")

	print("Un trimestre plus tard")
	p.fermer_fenetres()
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	p._concession(k)
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Le dernier trimestre" in txt and "Entretiens" in txt and "Pièces et main-d'œuvre" in txt and "Résultat de l'atelier" in txt and "Atelier" in txt,
			"bilan de l'atelier, et ligne « Atelier » dans le bilan de la concession")
	_boutons(p.calque_fenetres, "Modéré")[0].pressed.emit()
	await _attendre()
	_verifier(c.halls[k]["tarif"] == "modere" and _boutons(p.calque_fenetres, "Modéré")[0].disabled, "tarif modéré décidé")
	p.fermer_fenetres()
	p.aller("finances")
	await _attendre()
	_verifier("Ateliers : entretiens" in _textes(p.ecrans["finances"]), "compte de résultat : la ligne des ateliers")

	print("Dans la ville")
	p.montrer_en_ville("lot:" + jeu.lot_de(c, k))
	await _attendre()
	_verifier("Atelier" in _textes(p.ecrans["ville"]) and "tarif modéré" in _textes(p.ecrans["ville"]), "fiche de la concession : son atelier et son tarif")
	p.montrer_en_ville("lot:" + jeu.lot_de(c, "bourgeois"))
	await _attendre()
	_verifier("Pas d'atelier" in _textes(p.ecrans["ville"]), "concession sans atelier : dit où s'entretiennent les voitures")

	print("Fermer")
	p._concession(k)
	await _attendre()
	var bf := _boutons(p.calque_fenetres, "Fermer l'atelier")
	_verifier(bf.size() == 1 and "perdue" in bf[0].tooltip_text, "« Fermer l'atelier » dit ce qui serait perdu")
	bf[0].pressed.emit()
	await _attendre()
	_verifier(not c.halls[k]["atelier"] and _boutons(p.calque_fenetres, "Ouvrir un atelier").size() == 1, "atelier fermé ; on peut le rouvrir")
	p.fermer_fenetres()

	print("Reprise et guide")
	jeu.commande({"cmd": "open_garage", "district": k, "tariff": "eleve"})
	var photo := JSON.stringify(c.halls)
	var parc: float = D.psum(c.parc.values())
	_verifier(jeu.sauver() and jeu.charger() and JSON.stringify(jeu.joueur.halls) == photo and absf(D.psum(jeu.joueur.parc.values()) - parc) < 1e-6 and jeu.world.regles == jeu.REGLES,
			"la sauvegarde garde ateliers, tarifs, parc et règles")
	_verifier("Ateliers et après-vente" in JSON.stringify(p.GUIDE), "le guide explique les ateliers")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
