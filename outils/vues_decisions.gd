# Vues de contrôle de la 0.8a15 : bandeau de la première année guidée, décisions permanentes dans les fenêtres.
#   godot --path . --rendering-driver opengl3 --resolution 1920x1080 --script res://outils/vues_decisions.gd -- DOSSIER
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")
const O = preload("res://moteur/offres.gd")

var p
var dossier := "/tmp"


func _initialize() -> void:
	_essai.call_deferred()


func _photo(nom: String) -> void:
	for i in 12:
		await process_frame
	root.get_texture().get_image().save_png("%s/%s.png" % [dossier, nom])
	print("vue ", nom)


func _essai() -> void:
	if OS.get_cmdline_user_args().size() > 0:
		dossier = OS.get_cmdline_user_args()[0]
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = true
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	p._fondation_usine()
	await _photo("fondation")
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "citadine"
	conc.engine = "bi"
	conc.finish = "eco"
	conc.nom = "Junior"
	conc.prix = 4600
	conc.rafraichir()
	conc._lancer()
	for i in 5:
		await process_frame
	p.fermer_fenetres()
	await _photo("guide_ville")
	p.aller("usine")
	p._guide_maj()
	await _photo("guide_usine")
	p._guide_arreter()
	jeu.joueur.cash += 2500000.0
	for t in 9:
		jeu.trimestre_suivant()
		for i in 3:
			await process_frame
		p.fermer_fenetres()
		jeu.world.offres = jeu.world.offres.filter(func(x): return x["company"] != jeu.joueur.name)
	p.aller("usine")
	await _photo("usine_decisions")
	p.aller("recherche")
	for t in D.TECHS:
		if not O.permanente(jeu.world, jeu.joueur, "transfert", t.key).is_empty():
			p.ecrans["recherche"].categorie = t.kind
			p.ecrans["recherche"].rafraichir()
			break
	await _photo("recherche_achat")
	p.aller("catalogue")
	p.ecrans["catalogue"]._essai(0)
	await _photo("essai_presse")
	quit()
