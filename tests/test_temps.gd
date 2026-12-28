# Le temps continu (0.9a7) : pause et trois vitesses, les mois qui passent, le trimestre bouclé au troisième mois,
# l'arrêt du temps quand une fenêtre est ouverte ou qu'une décision attend, la barre d'espace. Avec affichage.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")

var echecs := 0
var jeu
var p


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 3) -> void:
	for i in n:
		await process_frame


func _initialize() -> void:
	_essai.call_deferred()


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
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "bourgeois")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	await _attendre()
	_verifier(p.vitesse == 1 and p.calque_fenetres.get_child_count() > 0, "sans guide, le temps est lancé ; la fenêtre de bienvenue le retient")
	_verifier(p.stats["date"].text == "Janvier 1950", "la date se lit au mois : %s" % p.stats["date"].text)
	p.fermer_fenetres()
	jeu.world.offres.clear()
	print("Les mois passent")
	p._regler_vitesse(3)
	var t0: int = jeu.world.t
	for i in 2:
		p._temps(1.6)
	_verifier(p.mois == 2 and jeu.world.t == t0 and p.stats["date"].text == "Mars 1950", "deux mois passent, le trimestre n'est pas encore bouclé (%s)" % p.stats["date"].text)
	p._temps(1.6)
	await _attendre()
	_verifier(jeu.world.t == t0 + 1 and p.mois == 0 and p.stats["date"].text == "Avril 1950", "au troisième mois, les comptes tombent : %s" % p.stats["date"].text)
	print("Le temps s'arrête")
	p._options()
	await _attendre()
	var m0: int = p.mois
	p._temps(5.0)
	_verifier(p.mois == m0, "une fenêtre ouverte arrête le temps")
	p.fermer_fenetres()
	p._regler_vitesse(0)
	p._temps(5.0)
	_verifier(p.mois == m0 and p.boutons_vitesse[0].button_pressed, "la pause l'arrête aussi, et son bouton est enfoncé")
	var ev := InputEventKey.new()
	ev.keycode = KEY_SPACE
	ev.pressed = true
	p._unhandled_key_input(ev)
	_verifier(p.vitesse == 3, "la barre d'espace relance à la vitesse d'avant")
	p._unhandled_key_input(ev)
	_verifier(p.vitesse == 0, "et remet en pause")
	print("Décisions")
	p._regler_vitesse(3)
	var arrets := 0
	var infos := 0
	for q in 12:
		p.fermer_fenetres()
		for i in 3:
			p._temps(1.6)
		await _attendre()
		var r: Dictionary = jeu.dernier_rapport
		if p.calque_fenetres.get_child_count() > 0:
			arrets += 1
			_verifier(jeu.a_traiter(r) or jeu.vus.values().has(jeu.world.t), "%s : le temps s'arrête pour « %s »" % [r["date"], jeu.raison(r) if jeu.a_traiter(r) else "une édition spéciale"])
		elif jeu.raison(r) != "":
			infos += 1
	_verifier(arrets + infos > 0, "douze trimestres : %d arrêts pour décider, %d nouvelles sans arrêt" % [arrets, infos])
	p._suivant()
	_verifier(p.mois == 0, "« Trimestre suivant » termine le trimestre tout de suite")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
