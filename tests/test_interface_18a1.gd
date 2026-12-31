# 0.18a1 (sous xvfb-run) : chaque ville de la réserve chargée dans le jeu (terrains, usines, circuit, rail, fêtes, cortèges, Tour),
# le choix de la ville à la fondation, le rachat d'un îlot de maisons sur la carte, et la reprise d'une partie.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Ev = preload("res://jeu/evenements.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const Ville = preload("res://ville/ville.gd")

var echecs := 0
var p
var jeu
var carte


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
	if n is Label or n is Button:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	for ch in n.get_children():
		_textes(ch, out)
	return " ".join(out)


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


## Place la partie à un trimestre et un mois, sans jouer ce qu'il y a entre les deux ; le temps reste arrêté.
func _au(t: int, mois := 0) -> void:
	p.fermer_fenetres()
	p.vitesse = 0
	if jeu.world.t != t:                       # le Tour ou le meeting d'une autre année ne doivent pas gêner
		carte.tour.arreter()
		carte.meeting.arreter()
	jeu.world.t = t
	jeu.world.news.clear()
	E.update_events(jeu.world)
	Cf.actualiser(jeu.world)
	p.mois = mois
	jeu.mois = mois
	await _attendre(3)
	p.fermer_fenetres()                        # la une s'est ouverte : on l'a lue
	await _attendre(3)


## Fait passer du temps de la ville, vite.
func _passer(secondes: float, pas := 0.1) -> void:
	var s := 0.0
	while s < secondes:
		carte._process(pas)
		s += pas
	await _attendre(1)


func _fonder(ville: String) -> void:
	p.fermer_fenetres()
	jeu.regler_defi("")
	jeu.regler_duree(1975)
	p._fondation_usine(ville)
	jeu.nouvelle_partie("Minerva", 7, "hasard", ville)
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	var n := 0
	for d in ["residentiel", "bourgeois", "ouvrier", "touristique", "centre", "industriel"]:
		if n < 2 and not E.free_lots(jeu.world, d).is_empty():
			ecran.choisir_terrain(E.free_lots(jeu.world, d)[0])
			n += 1
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.joueur.cash += 30000000.0
	carte = p.ecrans["ville"].carte
	await _attendre(6)


## Une ville de la réserve chargée dans le jeu : tout ce dont les règles et les fêtes ont besoin s'y trouve.
func _controler_ville(cle: String, usines: Dictionary) -> void:
	await _fonder(cle)
	var v = carte.ville
	var fautes := []
	if v.terrains_usine.size() != 3:
		fautes.append("%d terrains d'usine" % v.terrains_usine.size())
	if v.circuit.is_empty() or v.rail.size() < 2 or v.lieux.size() < 8:
		fautes.append("circuit, rail ou interlocuteurs (%d)" % v.lieux.size())
	if carte._circulation.sorties.is_empty():
		fautes.append("aucune sortie")
	for q in D.DISTRICT:
		for t in jeu.terrains_concession(q):
			if v.parcelle(t["id"]).is_empty() or v.parcelle(t["id"])["usage"] != "concession":
				fautes.append("terrain %s" % t["id"])
		for id in D.BATIS_IN.get(q, []):
			var a: Dictionary = v.parcelle(id)
			if a.is_empty() or a.has("usage") or a["quartier"] != q or a["i"] != int(D.LOTS[id].fiche["i"]) or v.lieux_cases.has(Vector2i(a["i"], a["j"])) or v.equip_cases.has(Vector2i(a["i"], a["j"])):
				fautes.append("îlot %s" % id)
	for u in Ville.USAGES_USINE:
		if carte.parcelle_usine(u).is_empty():
			fautes.append(u)
		else:
			usines["%s %s" % [u, carte.parcelle_usine(u)["id"]]] = true
	await _au(49)
	await _passer(1.0)
	var f = carte._chronique.fetes
	if f.lieu_foraine == Vector2.ZERO:
		fautes.append("pas de fête foraine")
	await _au(72)
	await _passer(0.5)
	if carte.tour.genre != "flamme" or carte.tour.route.size() < 6:
		fautes.append("pas de flamme (%s, %d)" % [carte.tour.genre, carte.tour.route.size()])
	await _au(89)
	await _passer(1.0)
	if f.lieu_pietonne == Vector2.ZERO:
		fautes.append("pas de rue piétonne")
	var courts := 0
	for g in 12:
		courts += 1 if carte.tour.parcours(g).size() < 9 else 0
	if courts > 2:
		fautes.append("%d parcours du Tour trop courts" % courts)
	_verifier(fautes.is_empty(), "%s (%s) : %d terrains, %d îlots à racheter %s" % [jeu.nom_ville(), cle, D.LOTS_IN.values().reduce(func(s, l): return s + l.size(), 0), D.BATIS_IN.values().reduce(func(s, l): return s + l.size(), 0), str(fautes) if not fautes.is_empty() else ""])


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	await _attendre(20)

	print("Choisir sa ville")
	p._fonder()
	await _attendre(6)
	var plan: Array = _avec_meta(p.calque_fenetres, "plan_ville")
	var tiree: String = p._ville_choisie
	_verifier(plan.size() == 1 and tiree != "" and jeu.world.ville == tiree and jeu.nom_ville() in _textes(p.calque_fenetres), "« Nouvelle partie » tire une ville : %s" % jeu.nom_ville())
	await _photo("1_fondation")
	_avec_meta(p.calque_fenetres, "autre_ville")[0].pressed.emit()
	await _attendre(2)
	_verifier(p._ville_choisie != tiree and p._ville_choisie != "" and jeu.world.ville == tiree, "« Tirer une autre ville » en propose une autre (%s), sans rien rebâtir encore" % jeu.nom_ville(p._ville_choisie))
	var voulue: String = p._ville_choisie
	p._s_installer()
	p._fondation_quartiers()
	await _attendre(4)
	_verifier(jeu.world.ville == voulue and p.ecrans["ville"].carte.ville.carte["graine"] == JSON.parse_string(FileAccess.get_file_as_string(D.fichier_ville(voulue)))["graine"], "« Continuer » la bâtit")
	p._fonder()
	await _attendre(3)
	jeu.regler_defi(load("res://jeu/defis.gd").DEFIS[0][0])
	p._montrer_ville()
	_verifier(jeu.nom_ville("officielle") in _textes(p._ville_section) and _avec_meta(p._ville_section, "autre_ville")[0].disabled, "un défi se joue dans la ville d'origine")
	p._s_installer()
	_verifier(jeu.world.ville == "" and jeu.defi != "", "  et il est gardé")
	jeu.regler_defi("")

	print("Toutes les villes")
	var usines := {}
	for cle in D.VILLES:
		if D.paysage(cle) == "cote":              # rivière et intérieur : test_interface_18a2
			await _controler_ville(cle, usines)
	var mains := {}
	for g in 40:
		jeu.world.seed = g
		mains[str(jeu.terrains_des_usines())] = true
	_verifier(usines.size() >= 6 and mains.size() == 6, "les usines changent de main d'une partie à l'autre (%d façons)" % mains.size())

	print("Racheter un îlot")
	await _fonder("cote_02")
	jeu.world.t = 1
	var ecran = p.ecrans["ville"]
	var v2 = carte.ville
	ecran.selection = "centre"
	ecran.rafraichir()
	var bt: Array = _avec_meta(ecran.panneau, "rachat")
	_verifier(bt.size() == 1, "la fiche du quartier le propose")
	bt[0].pressed.emit()
	await _attendre(3)
	_verifier(carte.rachat == "centre" and "encadré d'orange" in _textes(ecran.panneau), "la carte montre les îlots possibles")
	await _photo("2_chercher")
	var id: String = E.rachetables(jeu.world, "centre")[1]
	carte.viser(v2.centre_parcelle(v2.parcelle(id)), 0.6)
	await _attendre(3)
	var sol: Vector2 = v2.centre_parcelle(v2.parcelle(id))
	var touche := ""
	for dy in [0.0, 60.0, -60.0, 120.0]:
		if touche != "lot:" + id:
			touche = carte._touche(carte.vers_ecran(sol + Vector2(0, dy)))
	_verifier(touche == "lot:" + id, "on le choisit du doigt (%s)" % touche)
	ecran._lot_choisi(id)
	await _attendre(3)
	var tx := _textes(ecran.panneau)
	_verifier("Îlot de maisons" in tx and "Racheter et raser" in tx and "Clients à portée" in tx, "sa fiche dit ce qu'il coûte et ce qu'il rapporte")
	await _photo("3_fiche")
	var maisons: Array = v2.objets.get_children().filter(func(n): return n is Sprite2D and n.visible and n.get_meta("parcelle", "") == id)
	var r: Dictionary = jeu.ouvrir_sur(id, "centre")
	ecran.rafraichir()
	await _attendre(4)
	_verifier(r["ok"] and not maisons.is_empty() and maisons.all(func(n): return not n.visible) and carte._chantiers.demolitions.has(id), "les %d maisons et arbres disparaissent, le chantier s'installe" % maisons.size())
	_verifier("On rase les maisons" in _textes(ecran.panneau), "la fiche le dit")
	await _photo("4_demolition")
	_verifier(jeu.annuler() and jeu.world.rases.is_empty(), "la dépense s'annule")
	var chemin: String = OS.get_user_data_dir() + "/essai_18a1.json"
	if jeu.world.rases.is_empty():
		jeu.ouvrir_sur(id, "centre")
	_verifier(SV.save(jeu.world, chemin, jeu._extra() if jeu.has_method("_extra") else {}) == "", "sauvée")
	D.charger_ville("")
	_verifier(jeu.charger(chemin) and jeu.world.ville == "cote_02" and jeu.world.rases == [id], "la partie reprise est dans la même ville, îlot rasé compris")
	p._reconstruire_ecrans()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(8)
	carte = p.ecrans["ville"].carte
	_verifier(carte.ville.rases.has(id) and carte._chantiers.demolitions.has(id), "la carte refaite montre le chantier")
	C.advance(jeu.world)
	jeu.change.emit()
	await _attendre(6)
	p.fermer_fenetres()
	_verifier(carte._concessions.has(id) and not carte._chantiers.demolitions.has(id) and jeu.adresse(id) != "", "au trimestre suivant, la concession se bâtit et ouvre (%s)" % jeu.adresse(id))
	carte.viser(carte.ville.centre_parcelle(carte.ville.parcelle(id)), 0.6)
	await _photo("5_ouverte")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
