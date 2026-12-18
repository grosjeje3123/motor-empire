# Mode démonstration automatique : joue une partie complète et photographie les écrans.
#   godot --path . -- --capture=/chemin/du/dossier
extends Node

const Ville = preload("res://ville/ville.gd")
const O = preload("res://moteur/offres.gd")
const E = preload("res://moteur/moteur.gd")

var p
var dossier := ""
var n := 0


func demarrer(principal, d: String) -> void:
	p = principal
	dossier = d
	DirAccess.make_dir_recursive_absolute(dossier)
	_scenario.call_deferred()


func photo(nom: String) -> void:
	for i in 4:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	n += 1
	get_viewport().get_texture().get_image().save_png("%s/%02d_%s.png" % [dossier, n, nom])
	print("photo ", nom)


func attendre(s: float) -> void:
	await get_tree().create_timer(s).timeout


func jouer(k: int) -> void:
	for i in k:
		if Jeu.finie():
			return
		p._suivant()
		await get_tree().process_frame
		if not Jeu.finie():
			p.fermer_fenetres()


func _scenario() -> void:
	await attendre(1.0)
	await photo("titre")
	p.fermer_fenetres()
	await attendre(1.5)
	await photo("carte_vide")
	# « -- --capture=DOSSIER --teinte=rouge » : la même visite avec une autre couleur de marque, en ligne basse
	var autre_teinte := ""
	for arg in OS.get_cmdline_user_args():
		if arg.begins_with("--teinte="):
			autre_teinte = arg.get_slice("=", 1)
	if autre_teinte != "":
		Jeu.teinte = autre_teinte
		Jeu.embleme = "tour"
		Jeu._materiaux = {}
	p._fondation_usine()
	await attendre(0.3)
	await photo("fondation_usine")
	p._fondation_quartiers()
	await attendre(0.3)
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(Jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(Jeu.world, "centre")[0])
	await attendre(0.8)
	await photo("fondation_quartiers")
	Jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	p._fondation_voiture()
	var conc = p.ecrans["conception"]
	conc.body = "break"
	conc.engine = "4s"
	conc.finish = "eco"
	conc.nom = "Familiale"
	conc.prix = 6040
	if autre_teinte != "":
		conc.ligne = "b"
	conc.rafraichir()
	await attendre(0.3)
	await photo("premiere_voiture")
	conc._lancer()
	await attendre(0.3)
	await photo("debut")
	p.fermer_fenetres()
	Jeu.commande({"cmd": "set_research", "tech": "oht"}, false)
	Jeu.commande({"cmd": "set_rd_budget", "amount": 120000}, false)
	Jeu.commande({"cmd": "set_ad_budget", "amount": 20000}, false)
	p._suivant()
	await attendre(0.3)
	await photo("rapport")
	p.fermer_fenetres()
	await jouer(5)
	Jeu.commande({"cmd": "dealer_open", "district": "ouvrier"}, false)
	Jeu.commande({"cmd": "market_study"}, false)
	ville.selection = "bourgeois"
	ville.rafraichir()
	await attendre(3.0)
	await photo("ville_quartier")
	# terrain précis : le moins bien placé du quartier des pavillons, pour vérifier que le choix est respecté
	var libres: Array = Jeu.terrains_concession("residentiel").filter(func(t): return Jeu.occupant(t["id"]) == null)
	if Jeu.joueur.dealers.has("residentiel"):
		libres = Jeu.terrains_concession("touristique").filter(func(t): return Jeu.occupant(t["id"]) == null)
	var cible: Dictionary = libres[-1]
	ville._lot_choisi(cible["id"])
	await attendre(0.5)
	await photo("terrain_a_vendre")
	var achat: Dictionary = Jeu.ouvrir_sur(cible["id"], cible["quartier"])
	print("terrain choisi %s (%s) : %s ; attribué %s" % [cible["id"], cible["quartier"], achat.get("ok"), Jeu.lot_de(Jeu.joueur, cible["quartier"])])
	print("terrain occupé refusé : ", not Jeu.ouvrir_sur(cible["id"], cible["quartier"]).get("ok", true))
	ville.carte.viser(ville.carte.ville.centre_parcelle(ville.carte.ville.parcelle(cible["id"])), 0.5)
	await attendre(1.0)
	await photo("terrain_construit")
	ville.carte._utilisateur = false
	ville.carte.ajuster()
	ville.carte.viser_quartier("bourgeois", 0.22)
	await attendre(3.0)
	await photo("ville_zoom")
	ville.carte._utilisateur = false
	ville.carte.ajuster()
	ville.carte.viser(ville.carte.ville.centre_parcelle(ville.carte.ville.parcelle(Jeu.lot_de(Jeu.joueur, "ouvrier"))), 0.55)
	await attendre(3.5)
	await photo("ville_zoom_concessions")
	ville.carte._utilisateur = false
	ville.carte.ajuster()
	p.aller("conception")
	conc.body = "citadine"
	conc.engine = "bi"
	conc.finish = "eco"
	conc.nom = "Junior"
	conc.prix = 4600
	conc.rafraichir()
	await attendre(0.3)
	await photo("conception")
	conc._lancer()
	await jouer(2)
	p.aller("catalogue")
	await attendre(0.3)
	await photo("catalogue")
	p.ecrans["catalogue"]._moderniser(0)
	await attendre(0.4)
	await photo("modernisation")
	p.fermer_fenetres()
	p.aller("production")
	await attendre(0.3)
	await photo("production")
	p.aller("recherche")
	await attendre(0.3)
	await photo("recherche")
	p.aller("finances")
	await attendre(0.3)
	await photo("finances")
	p.aller("reseau")
	await attendre(0.3)
	await photo("concessions")
	p._annuaire()
	await attendre(0.4)
	await photo("equipe")
	p.fermer_fenetres()
	print("terrains avant sauvegarde : ", Jeu.world.companies.map(func(c): return c.lots))
	Jeu.sauver()
	var t_sauve: int = Jeu.world.t
	Jeu.rapports_importants = true
	# règles 0.8 : avancer jusqu'à la prochaine décision et photographier la première offre
	var garde := 0
	while not Jeu.finie() and garde < 12:
		garde += 1
		p._jusqua_decision()
		await get_tree().process_frame
		if p.calque_fenetres.get_child_count() == 0:
			continue
		var pourquoi: String = Jeu.raison(Jeu.dernier_rapport)
		print("  décision ", Jeu.dernier_rapport["date"], " : ", pourquoi)
		if pourquoi == "offre" and not Jeu.offres().is_empty():
			var o: Dictionary = Jeu.offres()[0]
			print("  offre : ", O.resume(o))
			await attendre(0.4)
			await photo("offre_rapport")
			p.fermer_fenetres()
			await attendre(0.3)
			await photo("a_decider")
			p._fenetre_offre(o)
			await attendre(0.3)
			await photo("offre_fenetre")
			var b := _bouton(p.calque_fenetres, "Accepter")
			if b != null and not b.disabled:
				b.pressed.emit()
			await attendre(0.3)
			await photo("offre_acceptee")
			print("  après réponse : contrats ", Jeu.joueur.contrats.size(), ", prêts ", Jeu.joueur.prets.size(), ", outillage ", Jeu.joueur.outillage)
			p.fermer_fenetres()
			p.aller("production")
			await attendre(0.3)
			await photo("production_flotte")
			p._suivant()                     # un trimestre de livraisons, pour les comptes
			await get_tree().process_frame
			p.fermer_fenetres()
			p.aller("finances")
			await attendre(0.3)
			await photo("finances_offre")
			# la carte du délégué du personnel, montrée telle quelle puis retirée sans réponse
			var w = Jeu.world
			w.offre_seq += 1
			var rv := {"type": "revendication", "qui": "delegue", "id": w.offre_seq, "company": Jeu.joueur.name, "t": w.t, "expire": w.t + 1,
					"prime": maxf(10000.0, round(Jeu.joueur.capacity * 180.0 * Jeu.E.wage(w.t) / 5000.0) * 5000.0)}
			w.offres.append(rv)
			p._fenetre_offre(rv)
			await attendre(0.3)
			await photo("revendication")
			w.offres.erase(rv)
			p.fermer_fenetres()
			# la carte du maire : l'offre réelle si un quartier s'y prête, sinon une offre montée pour la photo
			var tr: Dictionary = O._terrain(w, Jeu.joueur)
			if tr.is_empty():
				for d in Jeu.D.DISTRICTS:
					if tr.is_empty() and not Jeu.joueur.dealers.has(d.key) and not Jeu.E.free_lots(w, d.key).is_empty():
						var id: String = Jeu.E.free_lots(w, d.key)[0]
						var normal: float = Jeu.E.dealer_cost(w, id)
						tr = {"type": "terrain", "qui": "maire", "district": d.key, "lot": id, "prix": round(normal * float(Jeu.D.OFFRES["terrain"]["part"]) / 1000.0) * 1000.0, "prix_normal": normal}
			if not tr.is_empty():
				w.offre_seq += 1
				tr["id"] = w.offre_seq
				tr["company"] = Jeu.joueur.name
				tr["t"] = w.t
				tr["expire"] = w.t + 1
				w.offres.append(tr)
				p._fenetre_offre(tr)
				await attendre(0.3)
				await photo("terrain")
				w.offres.erase(tr)
				p.fermer_fenetres()
			break
		p.fermer_fenetres()
	var interruptions := 0
	while not Jeu.finie():
		p._annee()
		await get_tree().process_frame
		if OS.get_cmdline_user_args().has("--film") and Jeu.world.t >= 24:
			p.fermer_fenetres()
			p.aller("ville")
			if OS.get_cmdline_user_args().has("--suivre"):
				await suivre(p.ecrans["ville"].carte)
			else:
				await filmer(p.ecrans["ville"].carte)
			get_tree().quit()
			return
		if p.calque_fenetres.get_child_count() > 0:
			interruptions += 1
			print("  interruption ", Jeu.dernier_rapport["date"], " : ", Jeu.raison(Jeu.dernier_rapport))
			if Jeu.finie():
				break
			p.fermer_fenetres()
	print("avance par années : ", interruptions, " interruptions jusqu'à fin 1960")
	await attendre(0.5)
	await photo("fin")
	p.fermer_fenetres()
	p._fin()
	await attendre(0.5)
	await photo("bilan_final")
	p.fermer_fenetres()
	p.aller("finances")
	await attendre(0.3)
	await photo("finances_fin")
	p.aller("ville")
	await attendre(2.5)
	await photo("ville_fin")
	# la place du marché et la gare, de près : parkings remplis par le parc roulant
	var carte = p.ecrans["ville"].carte
	if carte:
		for a in carte.ville.parcelles:
			if a.get("lieu", "") == "mairie_place":
				carte.viser(carte.ville.centre_parcelle(a), 0.7)
		await attendre(1.0)
		await photo("place_fin")
		carte.viser(carte.ville.centre_parcelle(carte.ville.parcelle("i0")), 0.55)
		await attendre(1.0)
		await photo("gare_fin")
	p._charger()
	await attendre(0.5)
	print("reprise : t=", Jeu.world.t, " (sauvé à ", t_sauve, ")")
	print("terrains après reprise : ", Jeu.world.companies.map(func(c): return c.lots))
	await photo("reprise")
	# faillite forcée : une dette énorme, quatre trimestres au-delà de la ligne de crédit
	Jeu.joueur.debt = 30000000.0
	for i in 6:
		p._suivant()
		await get_tree().process_frame
		if Jeu.finie():
			break
		p.fermer_fenetres()
	print("faillite : ", Jeu.joueur.bankrupt, " finie : ", Jeu.finie(), " t=", Jeu.world.t)
	var r = Jeu.commande({"cmd": "set_ad_budget", "amount": 1000})
	print("ordre après la fin : ", r["ok"], " — ", r["message"])
	await attendre(0.4)
	await photo("faillite_rapport")
	p.fermer_fenetres()
	p._fin()
	await attendre(0.5)
	await photo("faillite_bilan")
	get_tree().quit()


## Séquence animée (lancer Godot avec --fixed-fps 15 : un pas de temps constant par image enregistrée) :
## la place de la mairie puis la gare, de près, avec la circulation et les piétons.
## Premier bouton visible dont le texte est exactement celui-là, sous ce nœud.
func _bouton(racine: Node, texte: String) -> Button:
	for e in racine.get_children():
		if e is Button and e.text == texte and e.is_visible_in_tree():
			return e
		var b := _bouton(e, texte)
		if b != null:
			return b
	return null


func filmer(carte) -> void:
	var dossier_film := dossier + "/film"
	DirAccess.make_dir_recursive_absolute(dossier_film)
	var vues := []
	for a in carte.ville.parcelles:
		if a.get("lieu", "") == "mairie_place":
			vues.append([carte.ville.centre_parcelle(a) + Vector2(-Ville.L * 0.6, Ville.L * 0.25), 0.62])
	vues.append([carte.ville.centre_parcelle(carte.ville.parcelle("i0")), 0.5])
	if not carte.ville.digues.is_empty():
		var d: Rect2 = carte.ville.digues[carte.ville.digues.size() / 2]
		vues.append([Ville.ecran(d.get_center().x - 0.6, d.get_center().y), 0.6])
	var k := 0
	for vue in vues:
		carte.viser(vue[0], vue[1])
		for i in 60:                      # la circulation s'installe
			await get_tree().process_frame
		for i in 150:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [dossier_film, k], 0.88)
			k += 1
	print("film : ", k, " images ; voitures effacées en route : ", carte._circulation.effacees, " ; en circulation : ", carte._circulation.autos.size())


## Plans fixes rapprochés sur les carrefours autour de la place du marché : on voit les berlines 3D tourner,
## arriver dans les deux sens, céder le passage.
func suivre(carte) -> void:
	var dossier_film := dossier + "/suivi"
	DirAccess.make_dir_recursive_absolute(dossier_film)
	var place := Vector2i.ZERO
	for c in carte.ville.decors:
		if carte.ville.decors[c] == "place":
			place = c
	var k := 0
	for n in [Vector2i(place.x, place.y + 1), Vector2i(place.x + 1, place.y + 1), Vector2i(place.x + 1, place.y)]:
		var p: Vector2 = Ville.noeud(n)
		carte.viser(Ville.ecran(p.x, p.y), 1.25)
		for i in 45:
			await get_tree().process_frame
		for i in 210:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg("%s/%04d.jpg" % [dossier_film, k], 0.9)
			k += 1
	print("suivi : ", k, " images")
