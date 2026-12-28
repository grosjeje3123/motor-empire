# Ville, couleurs de marque, sons et guide (0.8a11), avec affichage (sous xvfb-run sans écran) : choix des terrains
# à la fondation, clic sur une concession, fiche de la concession, liseré et drapeaux à la couleur de la marque,
# voitures repeintes, avis du bureau d'études, sons présents, guide du joueur. Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")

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


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	var sons = root.get_node("Sons")
	await _attendre(30)
	p.fermer_fenetres()

	print("Fondation : deux terrains précis")
	for essai in 12:                     # 0.15a4 : les concurrents s'installent au hasard ; il nous faut deux terrains libres au résidentiel
		p._fondation_usine()
		await _attendre()
		if E.free_lots(jeu.world, "residentiel").size() >= 2 and E.free_lots(jeu.world, "centre").size() >= 1 and E.free_lots(jeu.world, "ouvrier").size() >= 1:
			break
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	var carte = ville.carte
	_verifier(carte.fondation and ville.lots_choisis.is_empty(), "la carte montre tous les terrains libres")
	var res: Array = E.free_lots(jeu.world, "residentiel")
	var cen: Array = E.free_lots(jeu.world, "centre")
	var ouv: Array = E.free_lots(jeu.world, "ouvrier")
	_verifier(res.size() >= 2 and cen.size() >= 1 and ouv.size() >= 1, "des terrains libres dans trois quartiers")
	ville._quartier("residentiel")
	await _attendre()
	_verifier("Terrains à vendre" in _textes(ville.panneau) and "Choisir" in _textes(ville.panneau), "la fiche du quartier liste ses terrains, avec « Choisir »")
	ville.choisir_terrain(res[0])
	ville.choisir_terrain(res[1])
	_verifier(ville.choisis == ["residentiel"] and ville.lots_choisis["residentiel"] == res[1], "un second terrain du même quartier remplace le premier")
	ville.choisir_terrain(cen[0])
	ville.choisir_terrain(ouv[0])
	await _attendre()
	# 0.10a21 : un troisième quartier demande lequel remplacer
	_verifier(ville.choisis == ["residentiel", "centre"] and is_instance_valid(ville._remplacement), "un troisième quartier demande lequel remplacer")
	ville._remplacement.queue_free()
	ville.choisir_terrain(ouv[0], "residentiel")
	_verifier(ville.choisis == ["centre", "ouvrier"] and not ville.lots_choisis.has("residentiel"), "… et remplace celui que l'on désigne")
	ville.choisir_terrain(ouv[0])
	_verifier(ville.choisis == ["centre"], "retoucher un terrain choisi le retire")
	# le terrain le moins bon du quartier résidentiel, pas le meilleur : c'est bien le joueur qui choisit
	var modeste: String = res[res.size() - 1]
	ville._lot_choisi(modeste)
	_verifier(ville.lots_choisis.get("residentiel", "") == modeste and carte.lots_fondation.has(modeste), "toucher un terrain libre sur la carte le choisit")
	var r: Dictionary = jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	_verifier(r["ok"] and jeu.joueur.lots.get("residentiel", "") == modeste and jeu.joueur.lots.get("centre", "") == cen[0],
			"la fondation ouvre les concessions sur les terrains choisis (%s)" % r["message"])
	ville.mode_fondation = false
	ville.carte.surlignes = []
	_verifier(not carte.fondation and carte.lots_fondation.is_empty(), "fin de la fondation : la carte revient à la normale")
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "break"
	conc.engine = "4s"
	conc.finish = "eco"
	conc.nom = "Familiale"
	conc.prix = 6040
	conc.rafraichir()
	conc._lancer()
	await _attendre()
	p.fermer_fenetres()
	jeu.world.offres.clear()
	for i in 3:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.aller("ville")
	await _attendre(5)

	print("Couleurs de marque")
	_verifier(carte._concessions.has(modeste), "la concession est dessinée sur son terrain")
	var sp: Sprite2D = carte._concessions.get(modeste)
	var teinte := false
	var enseigne := ""
	if sp != null:
		for e in sp.get_children():
			if e is Sprite2D and e.texture != null and e.texture.resource_path.ends_with("concession_marque.png"):
				teinte = e.modulate.g > e.modulate.r and e.modulate.g > e.modulate.b     # vert : la couleur du joueur
			if "texte" in e:
				enseigne = e.texte
	_verifier(teinte and enseigne == jeu.joueur.name.to_upper(), "bandeau à la couleur de la marque et enseigne « %s »" % enseigne)
	var rival = jeu.rivaux()[0]
	var id_rival: String = rival.lots[rival.dealers[0]]
	var sp_r: Sprite2D = carte._concessions.get(id_rival)
	var teinte_r := Color.WHITE
	if sp_r != null:
		for e in sp_r.get_children():
			if e is Sprite2D and e.texture != null and e.texture.resource_path.ends_with("concession_marque.png"):
				teinte_r = e.modulate
	_verifier(teinte_r.b > teinte_r.g or teinte_r.r > teinte_r.g, "la concession d'un concurrent porte une autre couleur")
	_verifier(carte._liseres != null and carte._liseres.get_child_count() >= 4 and carte._drapeaux.get_child_count() >= 2,
			"liserés au sol (%d) et drapeaux d'usine (%d)" % [carte._liseres.get_child_count() if carte._liseres else 0, carte._drapeaux.get_child_count() if carte._drapeaux else 0])
	var peintes := 0
	for marque in ["minerva", "montclair", "adler"]:
		for corps in ["berline", "break", "citadine", "coupe", "utilitaire"]:
			if ResourceLoader.exists("res://assets/voitures_marque/%s_%s.png" % [marque, corps]) and ResourceLoader.exists("res://assets/voitures3d/%s_%s.png" % [marque, corps]):
				peintes += 1
	_verifier(peintes == 15, "15 voitures peintes à la couleur de leur marque (vitrine et rue)")
	# une voiture de la rue porte la couleur de sa marque
	for i in 400:
		carte._process(0.1)
	var marquees := 0
	for a in carte._circulation.autos:
		if a["sp"].has_meta("marque"):
			marquees += 1
	_verifier(marquees > 0, "%d voitures en circulation portent la couleur de leur marque" % marquees)
	# la route : on quitte la ville et on y entre en roulant, plus en s'effaçant sur place
	_verifier(carte._circulation.sorties.size() >= 1, "%d route(s) relient la ville au bord de la carte" % carte._circulation.sorties.size())
	var maxi_autos := 0
	for i in 6000:
		carte._process(0.1)
		maxi_autos = maxi(maxi_autos, carte._circulation.autos.size())
	_verifier(carte._circulation.sorties_prises >= 5 and carte._circulation.entrees >= 3,
			"dix minutes de circulation : %d voitures parties par la route, %d arrivées, %d effacées dans une impasse" % [
			carte._circulation.sorties_prises, carte._circulation.entrees, carte._circulation.effacees])
	_verifier(maxi_autos <= 300 and carte._circulation.autos.size() >= 20, "la circulation reste bornée (%d voitures au plus, %d à la fin)" % [maxi_autos, carte._circulation.autos.size()])
	# 0.8a14 : rues plus pleines, mais pas de bouchon — peu de voitures à l'arrêt, presque aucune retirée d'un embouteillage
	var arret := 0
	for a3 in carte._circulation.autos:
		if a3["v"] < 0.01:
			arret += 1
	_verifier(arret * 8 <= carte._circulation.autos.size() and carte._circulation.rangees <= 20,
			"pas d'embouteillage : %d voitures à l'arrêt sur %d, %d retirées d'un bouchon en dix minutes" % [arret, carte._circulation.autos.size(), carte._circulation.rangees])
	var mob = carte._mobilier
	_verifier(mob != null and mob.compte.get("reverbere", 0) >= 200 and mob.compte.get("banc_face", 0) >= 10 and mob.compte.get("boite_lettres", 0) >= 5
			and mob.compte.get("colonne", 0) >= 2 and mob.compte.get("fontaine", 0) >= 2, "mobilier urbain posé : %s" % (str(mob.compte) if mob else "aucun"))
	var zoom_avant: float = carte.zoom
	mob.regler(0.1)
	var cache: bool = not mob.sprites[0].visible
	mob.regler(0.5)
	_verifier(cache and mob.sprites[0].visible, "le mobilier est masqué de loin et montré de près")
	mob.regler(zoom_avant)
	_verifier(carte.ville.case_cimetiere.x >= 0 and ResourceLoader.exists("res://assets/plaques/cimetiere.png"), "le cimetière est posé à la lisière de la ville (case %s)" % str(carte.ville.case_cimetiere))
	var saut := 0.0
	for a2 in carte._circulation.autos:
		if a2.has("decal"):
			saut = maxf(saut, (a2["decal"] as Vector2).length())
	for r2 in carte._ruraux:
		if r2.has("decal"):
			saut = maxf(saut, (r2["decal"] as Vector2).length())
	_verifier(saut < 0.6, "raccord entre la route et la rue : écart résorbé en roulant (%.2f îlot au plus)" % saut)

	print("Clic sur une concession")
	var a: Dictionary = carte.ville.parcelle(modeste)
	carte.viser(carte.ville.centre_parcelle(a), 0.5)
	await _attendre()
	var s: String = carte._touche(carte.vers_ecran(carte.ville.centre_parcelle(a)))
	_verifier(s == "lot:" + modeste, "le pointeur sur la concession renvoie sa fiche (%s)" % s)
	carte.cliquer(carte.vers_ecran(carte.ville.centre_parcelle(a)))
	await _attendre()
	var txt := _textes(ville.panneau)
	_verifier("Concession " + jeu.joueur.name in txt and "En vitrine" in txt and "Familiale" in txt and "Loyer et personnel" in txt and "Fermer la concession" in txt,
			"fiche de la concession : vitrine, frais, fermeture")
	var total := 0.0
	var vm := 0.0
	for q in jeu.joueur.dealers:
		var vc: Dictionary = jeu.ventes_concession(jeu.joueur, q)
		total += vc["ventes"]
		vm = vc["marque"]
	_verifier(vm > 0 and total <= vm + 0.01 and total > 0, "ventes attribuées aux concessions : %.0f sur %.0f pour la marque" % [total, vm])
	ville.selection = "lot:" + id_rival
	ville.rafraichir()
	await _attendre()
	txt = _textes(ville.panneau)
	_verifier("Concession " + rival.name in txt and "En vitrine" in txt and not ("Fermer la concession" in txt), "fiche d'une concession concurrente, sans bouton de fermeture")
	ville._quartier("ouvrier")
	await _attendre()
	txt = _textes(ville.panneau)
	_verifier("Terrains à vendre" in txt and "Ouvrir ici" in txt, "un quartier sans concession liste ses terrains, avec « Ouvrir ici »")

	print("Bureau d'études")
	var a_venir = null
	for t in D.TECHS:
		if t.year >= 1953 and not jeu.joueur.techs.has(t.key) and (a_venir == null or t.year < a_venir.year):
			a_venir = t
	if a_venir != null:
		var garde: int = jeu.world.t
		jeu.world.t = (a_venir.year - 1 - D.START_YEAR) * 4
		var noms: Array = jeu.nouveaux_programmes().map(func(x): return x.key)
		_verifier(noms.has(a_venir.key), "début %d : le bureau d'études annonce « %s »" % [a_venir.year - 1, a_venir.name])
		jeu.world.t += 1
		_verifier(jeu.nouveaux_programmes().is_empty(), "le trimestre suivant, plus d'annonce")
		jeu.world.t = garde
	p.aller("recherche")
	await _attendre()
	txt = ""
	for cat in ["passif", "usine", "option"]:          # 0.8a13 : les programmes sont rangés en trois sous-catégories
		p.ecrans["recherche"].categorie = cat
		p.ecrans["recherche"].rafraichir()
		await _attendre()
		txt += _textes(p.ecrans["recherche"])
	_verifier(not ("Trop tôt" in txt) and "bureau d'études pourra s'y mettre en" in txt, "les programmes à venir donnent leur année, plus « Trop tôt »")

	print("Monnaie")
	p.aller("finances")
	await _attendre()
	var ecran := _textes(p)
	_verifier(" F" in ecran and not ("€" in ecran), "l'écran Finances compte en francs, sans aucun « € »")
	p.aller("recherche")
	await _attendre()
	ecran = _textes(p)
	_verifier(not ("€" in ecran), "les descriptions des technologies aussi")
	_verifier(load("res://moteur/fmt.gd").money(6040.0) == "6\u00a0040\u00a0F" and load("res://moteur/fmt.gd").money_short(1250000.0) == "1,25\u00a0MF", "6 040 F, 1,25 MF")

	print("Sons et guide")
	var manquants := []
	for nom in ["ambiance_ville", "ambiance_mer", "ambiance_usine", "ambiance_campagne", "clic", "papier", "valider", "erreur", "trimestre",
			"caisse", "perte", "telephone", "tampon", "froisse", "chantier", "klaxon"]:
		if not ResourceLoader.exists("res://assets/sons/%s.ogg" % nom):
			manquants.append(nom)
	_verifier(manquants.is_empty(), "16 sons présents" + ("" if manquants.is_empty() else " — manquent : %s" % ", ".join(manquants)))
	p.aller("ville")
	carte.ajuster()
	sons._melanger()
	var loin: float = sons._cible["campagne"]
	carte.viser_quartier("touristique", 0.5)
	sons._melanger()
	_verifier(sons._cible["mer"] > 0.4 and sons._cible["mer"] > sons._cible["usine"] and sons._cible["campagne"] < loin,
			"près de la digue, on entend surtout la mer (mer %.2f, usine %.2f, ville %.2f)" % [sons._cible["mer"], sons._cible["usine"], sons._cible["ville"]])
	carte.viser_quartier("industriel", 0.5)
	sons._melanger()
	_verifier(sons._cible["usine"] > 0.4 and sons._cible["usine"] > sons._cible["mer"], "près des usines, l'usine (%.2f)" % sons._cible["usine"])
	p.aller("finances")
	await _attendre()
	sons._melanger()
	_verifier(sons._cible["mer"] == 0.0 and sons._cible["usine"] < 0.3, "dans les autres espaces, l'ambiance s'efface")
	var v0: float = sons.volume
	sons.volume = 0.3
	_verifier(absf(db_to_linear(AudioServer.get_bus_volume_db(0)) - 0.3) < 0.01, "le volume règle la sortie générale")
	sons.coupe = true
	_verifier(AudioServer.is_bus_mute(0), "le son se coupe")
	sons.coupe = false
	sons.volume = v0
	p._ecran_titre()
	await _attendre()
	_verifier("Guide du joueur" in _textes(p.calque_fenetres) and "Revenir à la partie en cours" in _textes(p.calque_fenetres), "le menu propose le guide et le retour à la partie")
	p._guide()
	await _attendre()
	txt = _textes(p.calque_fenetres)
	_verifier("Ce que le jeu ne fait pas encore" in txt and "Les interventions" in txt, "le guide dit ce qu'on peut faire et ce que la démonstration ne fait pas")
	p._ecran_titre()
	await _attendre()
	_verifier("Revenir à la partie en cours" in _textes(p.calque_fenetres), "retour du guide : on peut toujours revenir à la partie")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
