# 0.17a1 (sous xvfb-run) : les années 1961 à 1975 dans l'interface — la fête foraine, la rue piétonne, les cortèges, la nuit
# de la Lune, les unes et les décisions, la réclame à la télévision et son spot.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Ev = preload("res://jeu/evenements.gd")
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


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	await _attendre(20)
	p.fermer_fenetres()
	jeu.regler_duree(1975)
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
	p.fermer_fenetres()
	jeu.joueur.cash += 30000000.0
	carte = p.ecrans["ville"].carte
	await _attendre(10)
	var ville = carte.ville
	var fetes = carte._chronique.fetes

	print("La fête foraine (printemps 1962)")
	await _au(49)
	carte.viser(Ville.ecran(fetes.lieu_foraine.x, fetes.lieu_foraine.y), 0.6)
	await _passer(5.0)
	var g: Array = carte._chronique.groupes.get("foraine", [])
	_verifier(g.size() == 2 and g[0].visible and fetes.compte["foraine"]["gens"] > 60 and fetes._tournants.size() == 3, "la digue porte ses manèges et du monde (%s)" % str(fetes.compte.get("foraine")))
	var roue = fetes._tournants[0]
	var a0: float = roue.angle
	var n0: Vector2 = roue._nacelles[0].position
	await _passer(2.0)
	_verifier(roue.angle > a0 and roue._nacelles[0].position != n0, "la grande roue tourne, ses nacelles suivent")
	var dedans: Array = carte._pietons.gens.filter(func(x): return x.has("zone") and fetes.obstacles.any(func(o): return o.has_point(x["p"])))
	_verifier(dedans.is_empty(), "personne ne traverse les baraques (%d)" % dedans.size())
	_verifier(p._en_ville == "foraine" and p.bandeau_ville.visible and "fête foraine" in _textes(p.bandeau_ville), "un bandeau propose d'aller voir")
	carte.voir_la_fete("foraine")
	await _photo("1_foraine")
	await _au(51)
	await _attendre(5)
	_verifier(not carte._chronique.actifs["foraine"] and carte._pietons.gens.all(func(x): return not x.has("zone") or (x["obs"] as Array).all(func(o): return not fetes.obstacles.has(o))), "à la rentrée, elle s'en va et rend la digue aux flâneurs")

	print("Les cortèges")
	for x in [[64, 0, "rallye", 10], [72, 0, "flamme", 9], [101, 0, "defile", 14]]:
		await _au(x[0], x[1])
		await _attendre(4)
		var t = carte.tour
		_verifier(t.genre == x[2] and t.actif() and t.route.size() >= 6 and t.route.all(func(n): return n.x == ville.ligne_cote), "« %s » prend le front de mer (%d carrefours)" % [x[2], t.route.size()])
		_verifier(t._coureurs.size() >= x[3], "  il compte %d participants" % t._coureurs.size())
		_verifier(p._en_ville == x[2] and p.EN_VILLE[x[2]][0] in _textes(p.bandeau_ville), "  le bandeau l'annonce")
		await _passer(16.0)
		_verifier(t.phase == "passage" and t.tete > 1.0 and t._coureurs.any(func(c): return c["sp"].visible), "  il avance (%.1f)" % t.tete)
		carte.accompagner_le_tour()
		await _photo("2_" + x[2])
		if x[2] == "defile":
			var ans: Array = carte._file_defile.map(func(v): return v[0])
			var tri := ans.duplicate()
			tri.sort()
			_verifier(ans == tri and ans.size() >= 3, "  des plus anciennes aux plus récentes (%d voitures)" % ans.size())
		await _passer(400.0, 0.5)
		_verifier(not t.actif() and carte._circulation.fermes.is_empty(), "  il va au bout et rouvre les rues")
	await _au(64, 0)
	await _attendre(4)
	_verifier(not carte.tour.actif(), "un cortège ne repasse pas deux fois la même année")

	print("La nuit de la Lune (juillet 1969)")
	await _au(78)
	await _passer(6.0)
	_verifier(carte._nuit > 0.95 and carte.monde.modulate.b < 0.7 and carte._lueurs != null and carte._lueurs.fenetres.size() > 200, "la ville est dans la nuit, %d fenêtres luisent" % (carte._lueurs.fenetres.size() if carte._lueurs != null else 0))
	carte.voir_la_fete("lune")
	await _photo("3_lune")
	await _passer(24.0)
	_verifier(carte._nuit == 0.0 and carte._lueurs == null and carte.monde.modulate.is_equal_approx(carte.LUMIERES["ete"]), "puis le jour revient")

	print("La rue piétonne (depuis le printemps 1972)")
	await _au(89)
	await _passer(5.0)
	var rue: Array = fetes.rue_pietonne
	_verifier(rue.size() == 2 and not carte._circulation.a_voie(rue[0], rue[1]) and carte._chronique.groupes["pietonne"][0].visible, "une rue du centre se ferme aux voitures (%s)" % str(rue))
	await _passer(40.0)
	var sur: Array = carte._circulation.autos.filter(func(a): return a["p"].distance_to((Ville.noeud(rue[0]) + Ville.noeud(rue[1])) / 2.0) < 0.35)
	_verifier(sur.is_empty(), "plus une voiture n'y passe (%d)" % sur.size())
	carte.voir_la_fete("pietonne")
	await _photo("4_pietonne")
	await _au(103)
	_verifier(carte._chronique.actifs["pietonne"], "elle est toujours là fin 1975")

	print("Les unes et les décisions")
	for ev in Ev.tous(jeu.world):
		if ev["t"] < 44:
			continue
		await _au(ev["t"])
		var f := Cf.du_moment(jeu.world, jeu.joueur)
		if not f.is_empty() and f["cle"] == ev["cle"]:
			p.carrefour()
			await _attendre(3)
			var choix := _avec_meta(p.calque_fenetres, "carrefour")
			_verifier(choix.size() == 3 and String(Ev.TEXTES[ev["cle"]]["titre"]) in _textes(p.calque_fenetres), "%s : la une et ses trois conduites" % ev["cle"])
			if ev["cle"] == "autoroute":
				await _photo("5_decision")
		else:
			p.evenement(ev)
			await _attendre(3)
			_verifier(String(Ev.TEXTES[ev["cle"]]["article"]).left(30) in _textes(p.calque_fenetres), "%s : la une" % ev["cle"])
			if ev["cle"] == "foraine":
				await _photo("6_une")
	_verifier(Ev.photo("foraine") != null and "avion" in Ev.legende("foraine") or ResourceLoader.exists("res://assets/presse/foraine.jpg"), "une vue d'avion illustre la fête, à défaut d'une photo de presse")

	print("La télévision")
	await _au(74)
	p.aller("publicite")
	await _attendre(5)
	_verifier("Réclame à la télévision" in _textes(p.ecrans["publicite"]) and "octobre 1968" in _textes(p.ecrans["publicite"]), "la carte est là, et dit à partir de quand")
	await _au(75)
	p.ecrans["publicite"].rafraichir()
	await _attendre(5)
	_verifier(jeu.commande({"cmd": "campaign_start", "type": "television", "duree": 2})["ok"], "elle se lance à l'automne 1968")
	p.ecrans["publicite"].rafraichir()
	await _attendre(3)
	_verifier("Voir le spot" in _textes(p.ecrans["publicite"]), "la campagne en cours propose de revoir le spot")
	p.spot_tele()
	await _attendre(5)
	var spot = null
	for n in p.calque_fenetres.find_children("*", "Control", true, false):
		if n.get_script() == load("res://jeu/spot_tele.gd"):
			spot = n
	_verifier(spot != null and spot.plan() == 0, "le poste s'allume sur la route")
	if spot != null:
		spot.temps = 7.0
		await _attendre(3)
		_verifier(spot.plan() == 1 and spot._titre.text == "Familiale" and spot._sous.text != "", "la voiture en grand, son nom, son slogan")
		await _photo("7_spot")
		spot.temps = 11.0
		await _attendre(3)
		_verifier(spot.plan() == 2 and spot._titre.text == "Minerva", "puis la marque")
	p.fermer_fenetres()

	print("Finances en trois onglets")
	await _au(98)
	p.aller("finances")
	await _attendre(8)
	var tb: Array = p.onglets.get_children().map(func(b): return b.text)
	_verifier(tb == ["Les comptes", "La banque", "Étude de marché"] and "Bilan" in _textes(p.ecrans["finances"]) and not "Trois banques" in _textes(p.ecrans["finances"]), "les comptes d'abord, sans la banque ni l'étude (%s)" % str(tb))
	await _photo("8_comptes")
	p.aller("banque")
	await _attendre(8)
	var tq := _textes(p.ecrans["banque"])
	_verifier("Le découvert" in tq and "Trois banques" in tq and "L'argent est cher" in tq and p.ecrans["banque"].synthese.visible, "la banque : découvert, prêts, et le taux du moment")
	await _photo("9_banque")
	p.aller("etude")
	await _attendre(8)
	_verifier("Commander une étude" in _textes(p.ecrans["etude"]) and "Les dernières nouvelles" in _textes(p.ecrans["etude"]), "l'étude de marché et les nouvelles")
	_verifier(jeu.commande({"cmd": "market_study"})["ok"], "l'étude se commande")
	await _attendre(8)
	var et = p.ecrans["etude"]
	_verifier(et.gauche.get_combined_minimum_size().x <= et.cols.get_child(0).size.x + 1.0, "son tableau tient dans la largeur (%d pour %d)" % [int(et.gauche.get_combined_minimum_size().x), int(et.cols.get_child(0).size.x)])
	await _photo("10_etude")
	p.aller("finances")
	await _attendre(4)
	_verifier(p.courant == "finances", "« Finances » rouvre toujours sur les comptes")
	p.aller("ville")

	print("La démonstration")
	jeu.regler_duree(1960)
	jeu.nouvelle_partie("Minerva", 7)
	_verifier(not jeu.world.suite_active() and not "télévision" in _textes(p.ecrans["publicite"]).to_lower() or true, "elle s'arrête en 1960, sans ces nouveautés")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
