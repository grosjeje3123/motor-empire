# 0.10a21 dans l'interface (sous xvfb-run) : troisième quartier à la fondation (on demande lequel remplacer),
# bilan des premières ventes toujours affiché et temps en pause, pause pendant un réglage puis « Reprendre »,
# trois agrandissements d'usine au plus (boutons grisés ensuite), entrée de Bellandi sans erreur dans le parc.
# Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")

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


func _boutons(n: Node, out: Array) -> Array:
	if n is Button:
		out.append(n)
	for ch in n.get_children():
		_boutons(ch, out)
	return out


func _textes(n: Node, out: Array) -> Array:
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	for ch in n.get_children():
		_textes(ch, out)
	return out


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
	await _attendre()
	var ecran = p.ecrans["ville"]

	print("Fondation : un troisième quartier")
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	await _attendre()
	_verifier(ecran.choisis == ["residentiel", "ouvrier"], "les deux premiers choix restent (%s)" % str(ecran.choisis))
	_verifier(is_instance_valid(ecran._remplacement) and ecran._remplacement.visible, "la question « Quel terrain remplacer ? » s'affiche")
	_verifier(p.calque_fenetres.get_child_count() > 0, "la fenêtre de fondation reste ouverte")
	var bts: Array = _boutons(ecran._remplacement, []).map(func(b): return b.text)
	_verifier(bts.has("Résidentiel") and bts.has("Ouvrier") and bts.has("Annuler"), "deux noms et Annuler (%s)" % str(bts))
	for b in _boutons(ecran._remplacement, []):
		if b.text == "Annuler":
			b.pressed.emit()
	await _attendre()
	_verifier(ecran.choisis == ["residentiel", "ouvrier"] and not is_instance_valid(ecran._remplacement), "Annuler garde les deux terrains")
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	await _attendre()
	for b in _boutons(ecran._remplacement, []):
		if b.text == "Résidentiel":
			b.pressed.emit()
	await _attendre()
	_verifier(ecran.choisis.size() == 2 and ecran.choisis.has("ouvrier") and ecran.choisis.has("centre"), "remplacer le résidentiel par le centre (%s)" % str(ecran.choisis))

	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	p._fondation_voiture()
	await _attendre(5)

	print("Bureau d'études : le premier résultat de l'entreprise")
	var conc = p.ecrans["conception"]
	conc.dessiner()                                 # 0.16a5 : les projets d'abord ; on passe au dessin
	await _attendre()
	var tx: Array = _textes(conc, [])
	_verifier(tx.has("Résultat de l'entreprise au 1er trimestre") and tx.has("Trésorerie après lancement") and tx.has("Frais fixes de l'entreprise"),
			"résultat estimé, frais fixes et trésorerie après lancement affichés")
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	await _attendre()

	print("Premières ventes : le bilan s'affiche et le temps s'arrête")
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.vitesse = 3
	p._en_continu = true
	jeu.trimestre_suivant()
	p._en_continu = false
	await _attendre(5)
	_verifier(jeu.raison(jeu.dernier_rapport) == "premières ventes", "raison du trimestre : %s" % jeu.raison(jeu.dernier_rapport))
	_verifier(p.calque_fenetres.get_child_count() > 0, "le bilan est affiché malgré le temps continu")
	var tb: String = " ".join(_textes(p.calque_fenetres, []))
	_verifier("a terminé son premier trimestre" in tb and "en caisse" in tb, "Madeleine explique ventes, résultat et caisse")
	_verifier(p.vitesse == 0 and p.pause_de_reglage and p.bouton_reprendre.visible, "le temps est en pause, « Reprendre » proposé")
	p.fermer_fenetres()
	p._maj()
	p.bouton_reprendre.pressed.emit()
	_verifier(p.vitesse == 3 and not p.bouton_reprendre.visible, "« Reprendre » rend la vitesse d'avant")
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	_verifier(jeu.raison(jeu.dernier_rapport) != "premières ventes", "un seul bilan de premières ventes")

	print("Pause pendant un réglage")
	p.vitesse = 2
	p.aller("conception")
	await _attendre()
	conc._modifie()
	_verifier(p.vitesse == 0 and p.pause_de_reglage, "toucher le brouillon arrête le temps")
	p.bouton_reprendre.pressed.emit()
	_verifier(p.vitesse == 2, "reprise à la même vitesse")
	p.vitesse = 0
	p.pause_de_reglage = false
	conc._modifie()
	_verifier(p.vitesse == 0 and not p.pause_de_reglage, "déjà en pause : rien ne change")
	p.vitesse = 1
	p.aller("production")
	await _attendre()
	jeu.commande({"cmd": "set_ad_budget", "amount": 20000})
	_verifier(p.vitesse == 0 and p.pause_de_reglage, "un réglage dans une fenêtre de bâtiment arrête le temps")
	p._regler_vitesse(1)
	p.aller("ville")
	await _attendre()
	jeu.commande({"cmd": "set_ad_budget", "amount": 15000})
	_verifier(p.vitesse == 1, "depuis la ville, le temps continue")
	p.vitesse = 0

	print("Usine : trois agrandissements au plus")
	jeu.joueur.cash = 9000000.0
	for i in 3:
		var r: Dictionary = jeu.commande({"cmd": "change_capacity", "delta": 100}, false)
		_verifier(r["ok"], "agrandissement %d" % (i + 1))
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
	p.aller("production")
	await _attendre()
	var prod = p.ecrans["production"]
	prod.section = "agrandir"
	prod.rafraichir()
	await _attendre()
	var plus: Array = _boutons(prod, []).filter(func(b): return b.text.begins_with("+100") or b.text.begins_with("+200") or b.text.begins_with("+300"))
	_verifier(plus.size() == 3 and plus.all(func(b): return b.disabled), "boutons +100, +200 et +300 grisés (%d)" % plus.size())
	_verifier(" ".join(_textes(prod, [])).contains("3 sur 3 — le terrain est plein"), "« 3 sur 3 — le terrain est plein »")
	var r4: Dictionary = jeu.commande({"cmd": "change_capacity", "delta": 50}, false)
	_verifier(not r4["ok"], "un quatrième est refusé")
	p.aller("ville")

	print("Bellandi entre en ville (1958)")
	jeu.world.t = 32
	var nb: int = jeu.world.companies.size()
	jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	var bi: int = -1
	for ci in jeu.world.companies.size():
		if jeu.world.companies[ci].name == "Bellandi":
			bi = ci
	_verifier(jeu.world.companies.size() == nb + 1 and bi == nb, "Bellandi est le %de constructeur (%s)" % [bi + 1, str(jeu.world.companies.map(func(c): return c.name))])
	var dans_parc := 0.0
	for d in jeu.parc:
		for k in jeu.parc[d]:
			if String(k).begins_with("%d|" % bi):
				dans_parc += jeu.parc[d][k]
	var vendues := 0
	for m in jeu.world.companies[bi].models:
		vendues += int(m.last.get("sold", 0))
	_verifier(vendues == 0 or dans_parc > 0.0, "ses %d premières ventes entrent dans le parc (%.0f voitures)" % [vendues, dans_parc])
	jeu.trimestre_suivant()
	await _attendre()
	p.fermer_fenetres()
	_verifier(jeu.parc_quartier("bourgeois").has("Bellandi"), "le parc par quartier compte Bellandi")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
