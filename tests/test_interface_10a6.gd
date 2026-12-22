# 0.10a6 dans l'interface (sous xvfb-run) : le film de la ville (la croissance rejouée depuis 1950, interface masquée,
# puis tout revient). Code de sortie : nombre d'échecs.
extends SceneTree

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
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	jeu.joueur.cash += 8000000.0
	load("res://moteur/moteur.gd").buy_capacity(jeu.joueur, 400)     # 0.10a21 : une commande ne dépasse plus 100 places
	var cr = ecran.carte._croissance
	for t in 14:
		jeu.trimestre_suivant()
		await _attendre()
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
		cr.avancer(0.1, 0.3)
	var bati: int = cr.compte("fini") + cr.compte("chantier")
	_verifier(bati > 0, "la ville a grandi (%d îlots bâtis ou en chantier)" % bati)

	print("Le film de la ville")
	p.vitesse = 1
	p.film_ville()
	await _attendre(5)
	cr.avancer(0.1, 0.3)
	_verifier(p.contemplation and not p.barre.visible and cr.tau_force >= 0.0 and p.vitesse == 0, "interface masquée, temps arrêté, la ville revient en 1950")
	var au_debut: int = cr.compte("fini") + cr.compte("chantier")
	_verifier(au_debut < bati, "au début du film, moins d'îlots (%d contre %d)" % [au_debut, bati])
	await create_timer(5.0).timeout
	_verifier(p._film_annee.visible and p._film_annee.text.to_int() >= 1950, "l'année défile (%s)" % p._film_annee.text)
	await create_timer(6.5).timeout
	cr.avancer(0.1, 0.3)
	var a_la_fin: int = cr.compte("fini") + cr.compte("chantier")
	_verifier(cr.tau_force < 0.0 and not p.contemplation and p.barre.visible and p.vitesse == 1, "le film fini, l'interface et le temps reviennent")
	_verifier(a_la_fin == bati, "la ville est revenue à aujourd'hui (%d îlots)" % a_la_fin)
	# l'arrêter en cours de route
	p.film_ville()
	await _attendre(5)
	p.contempler(false)
	await _attendre(3)
	cr.avancer(0.1, 0.3)
	_verifier(cr.tau_force < 0.0 and not p.contemplation and cr.compte("fini") + cr.compte("chantier") == bati, "« Revenir » arrête le film et rend la ville d'aujourd'hui")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
