# 0.10a12 dans l'interface (sous xvfb-run) : le circuit d'essai en ville (six îlots en lisière, sorti de la campagne,
# tribunes, tour et portail posés et touchés, grillage, piste fermée, rien au milieu), les voitures d'essai qui tournent, le bouton
# de l'équipe qui mène au circuit. Code de sortie : nombre d'échecs.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const P = preload("res://jeu/personnages.gd")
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


func _attendre(n: int = 3) -> void:
	for i in n:
		await process_frame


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
	var ecran = p.ecrans["ville"]
	var carte = ecran.carte
	var ville = carte.ville

	print("Le circuit d'essai")
	var c: Dictionary = ville.circuit
	_verifier(not c.is_empty(), "la ville officielle a son circuit d'essai")
	if c.is_empty():
		quit(echecs)
		return
	var a: Dictionary = c["parcelle"]
	_verifier(int(a["l"]) * int(a["h"]) == 6, "six îlots (%d × %d)" % [a["l"], a["h"]])
	_verifier(not ville.campagne.has(a), "la parcelle a quitté la campagne (ni labours ni croissance)")
	var proche := 99
	for u in ville.urbain:
		proche = mini(proche, maxi(maxi(maxi(a["i"] - u.x, u.x - (a["i"] + a["l"] - 1)), 0), maxi(maxi(a["j"] - u.y, u.y - (a["j"] + a["h"] - 1)), 0)))
	_verifier(proche <= 2, "en lisière de la ville (%d case(s) des îlots)" % proche)
	var r: Rect2 = c["rect"]
	var dedans := true
	for q in c["piste"]:
		if not r.grow(-0.05).has_point(q):
			dedans = false
	_verifier(c["piste"].size() > 100 and dedans, "la piste fait une boucle fermée dans la parcelle (%d points)" % c["piste"].size())
	_verifier(not c.has("routier"), "pelouse nue au milieu de l'anneau")
	var tribunes := 0
	for po in c["poses"]:
		if po[0] == "tribune":
			tribunes += 1
	_verifier(tribunes >= 2, "%d tribunes le long de la grande ligne droite" % tribunes)
	_verifier(ville.lieux.has("pilote") and ville.lieux["pilote"].get_meta("interlocuteur", "") == "pilote",
			"la tour de chronométrage est le lieu du pilote")
	var grillage: Array = ville.objets.get_children().filter(func(n): return n.get_script() == preload("res://ville/grillage.gd"))
	_verifier(grillage.size() > 20, "le grillage fait le tour (%d tronçons)" % grillage.size())
	var cases := {}
	for x in range(a["i"], a["i"] + a["l"]):
		for y in range(a["j"], a["j"] + a["h"]):
			cases[Vector2i(x, y)] = true

	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	ecran.carte.surlignes = []
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	jeu.commande({"cmd": "design_model", "name": "Ville", "body": "citadine", "engine": "4s", "finish": "eco", "price": 4200})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	await _attendre(5)

	# la croissance de la ville ne bâtit jamais sur le circuit
	var sur_circuit := 0
	for s in carte._croissance.sites:
		if cases.has(s["cell"]):
			sur_circuit += 1
	_verifier(sur_circuit == 0, "aucun chantier de la ville sur le circuit")

	# les voitures d'essai
	print("Voitures d'essai")
	carte.viser(Ville.ecran(r.get_center().x, r.get_center().y), 0.5)
	await _attendre(5)
	_verifier(carte._essais.size() == 2, "deux voitures d'essai : le prototype et le modèle au catalogue (%d)" % carte._essais.size())
	if not carte._essais.is_empty():
		var sp: Sprite2D = carte._essais[0]["sp"]
		_verifier(String(sp.get_meta("fiche", "")).begins_with("Prototype de la Ville"), "la première est le prototype en développement (%s)" % sp.get_meta("fiche", ""))
		var p0: Vector2 = sp.position
		await create_timer(0.6).timeout
		_verifier(sp.position.distance_to(p0) > 5.0, "elle roule (%.0f px)" % sp.position.distance_to(p0))
		_verifier(sp.get_meta("marque", null) == jeu.couleur(jeu.joueur) and (sp.material != null or jeu.teinte == "vert"),
				"à la couleur de la marque (teinte %s)" % jeu.teinte)
	# les imprévus : une panne (la voiture se range, s'arrête, fume, repart), un tête-à-queue (elle tourne, soulève
	# de la poussière, s'arrête dans l'herbe, repart)
	print("Imprévus d'essai")
	if carte._essais.size() == 2:
		var ea: Dictionary = carte._essais[0]
		var eb: Dictionary = carte._essais[1]
		_verifier(ea["minuteur"] > 10.0 and eb["minuteur"] > 10.0, "pas d'imprévu tout de suite (%.0f s, %.0f s)" % [ea["minuteur"], eb["minuteur"]])
		carte.provoquer_incident(ea, "panne")
		carte.provoquer_incident(eb, "tete")
		await create_timer(0.5).timeout
		_verifier(absf(float(eb["spin"])) > 1.0, "tête-à-queue : la voiture tourne sur elle-même (%.1f rad)" % eb["spin"])
		_verifier(carte._incidents.actives() > 0, "de la poussière dans l'herbe")
		var t0 := Time.get_ticks_msec()
		while ea["etat"] != "arret" and Time.get_ticks_msec() - t0 < 8000:
			await process_frame
		_verifier(ea["etat"] == "arret" and String(ea["sp"].get_meta("fiche")).contains("panne de moteur"), "panne : la voiture s'arrête au bord (%s)" % ea["etat"])
		var bord: float = absf(float(ea["decal"]))
		_verifier(bord > Ville.PISTE_LARGEUR / 2.0, "rangée hors de la piste (écart %.2f)" % bord)
		await create_timer(1.0).timeout
		_verifier(carte._incidents.actives() > 3, "le moteur fume (%d bouffées)" % carte._incidents.actives())
		var pa: Vector2 = ea["sp"].position
		await create_timer(0.5).timeout
		_verifier(ea["sp"].position.distance_to(pa) < 0.5, "elle ne bouge plus")
		ea["minuteur"] = 0.2
		eb["minuteur"] = minf(float(eb["minuteur"]), 0.2)
		t0 = Time.get_ticks_msec()
		while (ea["etat"] != "roule" or eb["etat"] != "roule") and Time.get_ticks_msec() - t0 < 10000:
			await process_frame
		_verifier(ea["etat"] == "roule" and eb["etat"] == "roule", "les deux repartent (%s, %s)" % [ea["etat"], eb["etat"]])
		_verifier(not String(ea["sp"].get_meta("fiche")).contains("panne"), "la fiche redevient celle de l'essai")
	# coups bas en ville : l'espion d'un concurrent devant le circuit, l'usine sabotée qui brûle
	print("Coups bas en ville")
	var riv = jeu.entreprise_usine("usine_rival")
	_verifier(carte._coups != null and carte._coups.espion == null and carte._coups._feux.is_empty(), "rien tant que personne ne triche")
	riv.espions[jeu.joueur.name] = jeu.world.t + 4
	riv.sabotage_t = jeu.world.t
	await create_timer(1.3).timeout
	_verifier(carte._coups.espion != null and String(carte._coups.espion.get_meta("fiche")).contains(riv.name),
			"l'homme de %s photographie les essais devant le grillage" % riv.name)
	if carte._coups.espion != null:
		var pe: Vector2 = carte._coups.espion.get_meta("p")
		_verifier(not r.has_point(pe) and r.grow(0.3).has_point(pe), "il est dehors, contre le grillage")
	_verifier(carte._coups._feux.size() == 1 and carte._coups._feux[0]["nom"] == riv.name, "l'usine de %s brûle" % riv.name)
	riv.espions.erase(jeu.joueur.name)
	riv.sabotage_t = jeu.world.t - 3
	await create_timer(1.3).timeout
	_verifier(carte._coups.espion == null and carte._coups._feux.is_empty(), "l'espion parti, le feu éteint")
	# toucher la tour mène au pilote
	var tour: Sprite2D = ville.lieux["pilote"]
	carte.viser(tour.position, 0.6)
	await _attendre(3)
	var rt: Rect2 = tour.get_rect()
	var trouve := false
	for fx in [0.5, 0.35, 0.65]:
		for fy in [0.45, 0.6, 0.3, 0.75]:
			var g: Vector2 = tour.get_global_transform() * (rt.position + rt.size * Vector2(fx, fy))
			var local: Vector2 = carte.get_global_transform().affine_inverse() * g
			if carte._touche(local) == "perso:pilote":
				trouve = true
	_verifier(trouve, "la tour se touche et mène au pilote")
	# l'équipe : « → Circuit d'essai, en ville »
	p._annuaire()
	await _attendre(3)
	var boutons: Array = p.calque_fenetres.find_children("*", "Button", true, false).filter(func(b): return b.text == "→ Circuit d'essai, en ville")
	if P.present("pilote", jeu.world):
		_verifier(boutons.size() == 1, "l'équipe mène au circuit, en ville")
	else:
		print("  (le pilote n'est pas encore dans l'équipe)")
		p.fermer_fenetres()
	if boutons.size() == 1:
		boutons[0].pressed.emit()
		await _attendre(5)
		_verifier(p.calque_fenetres.get_child_count() == 0 and carte.monde.position.distance_to(carte.size / 2 - tour.position * carte.zoom) < 400,
				"la vue se centre sur la tour")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
