# 0.18a1 : les captures de la version. xvfb-run … -s res://outils/vues_018.gd -- <dossier> [ville] [quelles vues, séparées par des virgules]
extends SceneTree
const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")
var p
var dossier := ""
var vues: Array = []


func _initialize() -> void:
	_go.call_deferred()


func _photo(nom: String, attente := 0.8) -> void:
	if not vues.is_empty() and not vues.has(nom):
		return
	await create_timer(attente).timeout
	root.get_texture().get_image().save_png("%s/%s.png" % [dossier, nom])
	print("photo ", nom)


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	dossier = a[0]
	var cle: String = a[1] if a.size() > 1 else "cote_01"
	if a.size() > 2 and a[2] != "":
		vues = Array(a[2].split(","))
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 20:
		await process_frame
	p._fondation_usine(cle)
	await _photo("1_fondation", 1.5)
	jeu.nouvelle_partie("Minerva", 7, "hasard", cle)
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	await _photo("2_quartiers", 2.0)
	var ecran = p.ecrans["ville"]
	var pris := []
	for d in ["residentiel", "bourgeois", "ouvrier", "touristique", "centre"]:
		if pris.size() < 2 and not E.free_lots(jeu.world, d).is_empty():
			ecran.choisir_terrain(E.free_lots(jeu.world, d)[0])
			pris.append(d)
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.joueur.cash += 9000000.0
	jeu.world.t = 1
	var carte = ecran.carte
	carte.rafraichir()
	await _photo("3_ville", 2.0)
	var q := "centre"
	ecran.selection = q
	ecran.rafraichir()
	ecran.chercher_ilot(q)
	await _photo("4_chercher", 1.0)
	var id: String = E.rachetables(jeu.world, q)[2]
	var ici: Vector2 = carte.ville.centre_parcelle(carte.ville.parcelle(id))
	carte.viser(ici, 0.75)
	await _photo("5_avant", 1.0)
	ecran.selection = "lot:" + id
	ecran.rafraichir()
	await _photo("6_fiche", 0.6)
	print(jeu.commande({"cmd": "dealer_open", "district": q, "lot": id}))
	ecran.rafraichir()
	await _photo("7_demolition", 1.2)
	jeu.commande({"cmd": "advance"}) if false else null
	var C = load("res://moteur/commandes.gd")
	C.advance(jeu.world)
	jeu.change.emit()
	p.fermer_fenetres()
	ecran.selection = ""
	ecran.rafraichir()
	await _photo("8_chantier", 1.2)
	C.advance(jeu.world)
	jeu.change.emit()
	p.fermer_fenetres()
	await _photo("9_ouverte", 1.2)
	quit()
