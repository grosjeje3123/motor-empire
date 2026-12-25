# 0.14a3 (sous xvfb-run, 1920 × 1200) : l'évolution temporelle — le mobilier par époque, les quatre commerces qui
# refont leur devanture, les deux-roues, les immeubles neufs et les commerces nouveaux des îlots bâtis en cours de
# partie.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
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


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _photo(nom: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await _attendre(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _annee(t: int) -> void:
	jeu.world.t = t
	jeu.mois = 0
	p._maj()
	jeu.change.emit()
	await _attendre(12)


func _presents(mob, nom: String) -> Array:
	var n := [0, 0]
	for d in mob.dates:
		if (d[0] as Sprite2D).texture.resource_path.get_file().get_basename() == nom:
			n[1] += 1
			if d[0].get_meta("present", true):
				n[0] += 1
	return n


func _essai() -> void:
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	root.get_node("Sons").saisons = false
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
	jeu.croissance_emplois = false          # les chantiers suivent le calendrier prévu : on peut sauter d'une année à l'autre
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	p.contempler(true)
	var carte = ecran.carte
	var ville = carte.ville
	var mob = carte._mobilier

	print("Le mobilier par époque")
	await _annee(1)
	var total: int = mob.reverberes.size()
	_verifier(total > 300 and mob.compte_modernes() == 0 and mob.modernes.size() == total, "1950 : %d réverbères, tous à lanterne" % total)
	var feux := _presents(mob, "feu_tricolore")
	var vesp := _presents(mob, "vespasienne")
	var abris := _presents(mob, "abribus")
	_verifier(feux[1] >= 2 and feux[0] == 0 and abris[1] >= 5 and abris[0] == 0 and vesp[1] >= 2 and vesp[0] == vesp[1],
			"ni feux tricolores (%d à venir) ni abribus (%d à venir) ; les %d vespasiennes sont là" % [feux[1], abris[1], vesp[1]])
	_verifier(_presents(mob, "pompe_ancienne") == [1, 1] and _presents(mob, "pompe_moderne") == [0, 1], "devant l'atelier, la pompe à bras")
	for sp in mob.sprites:
		if not sp.get_meta("present", true) and sp.visible:
			_verifier(false, "un objet pas encore posé est visible")
			break
	await _annee(22)                         # été 1955
	var m55: int = mob.compte_modernes()
	_verifier(m55 > 0 and m55 < total / 2 and _presents(mob, "feu_tricolore")[0] == feux[1] and _presents(mob, "cabine")[0] == 0,
			"1955 : %d réverbères modernes, les feux tricolores sont posés, pas encore les cabines" % m55)
	await _annee(40)                         # 1960
	var m60: int = mob.compte_modernes()
	_verifier(m60 > m55 and m60 > total / 2 and m60 < total, "1960 : %d réverbères modernes sur %d, les corons gardent des lanternes" % [m60, total])
	_verifier(_presents(mob, "vespasienne")[0] == 0 and _presents(mob, "abribus")[0] == abris[1] and _presents(mob, "cabine")[0] > 0
			and _presents(mob, "pompe_ancienne")[0] == 0 and _presents(mob, "pompe_moderne")[0] == 1 and _presents(mob, "panneau_ancien")[0] == 0,
			"les vespasiennes et les flèches émaillées ont disparu ; abribus, cabines et pompe électrique sont là")
	var moderne: Sprite2D = null
	for i in total:
		if mob._est_moderne[i]:
			moderne = mob.reverberes[i]
			break
	_verifier(moderne != null and moderne.texture.resource_path.ends_with("reverbere_moderne.png") and moderne.offset == -mob.PIEDS["reverbere_moderne"]
			and ville.echelles._places.has("res://assets/mobilier/reverbere_moderne.png"), "le réverbère moderne : son image, son pied, sa place dans l'atlas de la vue lointaine")
	await _photo("1_centre_1960")

	print("Les commerces qui refont leur devanture")
	var v = carte._vieillir
	_verifier(v.commerces.size() == 4 and v.modernises == 4, "quatre commerces, tous modernisés en 1960")
	var ok60 := true
	for c in v.commerces:
		var sp: Sprite2D = c[0]
		var a50: Vector2 = Ville.EQUIPEMENTS[c[1]][0]
		var a60: Vector2 = Ville.EQUIPEMENTS_1960[c[1]]
		if not sp.texture.resource_path.ends_with("equip_%s_1960.png" % c[1]) or not (c[3][0] + a50).is_equal_approx(sp.offset + a60):
			ok60 = false
	_verifier(ok60, "chacun montre son image de 1960, le coin avant au même endroit")
	await _annee(24)                         # janvier 1956
	_verifier(v.modernises == 2, "en janvier 1956 : l'atelier (1955) et l'épicerie (1956), pas encore le café ni la boulangerie")
	await _annee(1)
	var ok50 := true
	for c in v.commerces:
		if (c[0] as Sprite2D).texture != c[2][0] or (c[0] as Sprite2D).offset != c[3][0]:
			ok50 = false
	_verifier(v.modernises == 0 and ok50 and mob.compte_modernes() == 0, "partie reprise en 1950 : devantures de bois et lanternes reviennent")
	var cases_boutiques := 0
	for c in ville.equip_cases:
		if ville.equip_cases[c] in ["cafe", "boulangerie", "epicerie", "atelier"] and ville.urbain[c].get("famille", "") == "ouvrier":
			cases_boutiques += 1
	_verifier(cases_boutiques == 4, "ils tiennent l'angle de quatre îlots de corons")

	print("Les deux-roues")
	var vus50 := {}
	var vus60 := {}
	for k in 400:
		vus50[carte._deux_roues("ouvrier", 1950.0)] = true
		vus60[carte._deux_roues("centre", 1960.0)] = true
	_verifier(vus50.has("charrette") and vus50.has("triporteur") and vus50.has("cycliste_ouvrier") and not vus50.has("scooter") and not vus50.has("velomoteur"),
			"1950 : vélos, triporteurs, la charrette du charbonnier ; ni vélomoteur ni scooter (%s)" % ", ".join(vus50.keys()))
	_verifier(vus60.has("scooter") and vus60.has("velomoteur") and not vus60.has("charrette"), "1960 : le vélomoteur et le scooter sont là, la charrette a disparu")
	var manque := []
	for nom in carte.DEUX_ROUES:
		var tex: Texture2D = load("res://assets/deux_roues/%s.png" % nom) if ResourceLoader.exists("res://assets/deux_roues/%s.png" % nom) else null
		if tex == null or tex.get_width() != 2 * int(carte.DEUX_ROUES[nom][0]):
			manque.append(nom)
	_verifier(manque.is_empty() and carte.DEUX_ROUES.size() >= 8, "huit sujets au moins, deux vues de même largeur dans chaque image")
	await create_timer(25.0).timeout
	var deux := 0
	var sens := 0                            # ceux dont la vue ne va pas avec le sens de marche (en plein virage, c'est permis)
	var dos := 0
	for au in carte._circulation.autos:
		if not au.has("deux") or not is_instance_valid(au["sp"]):
			continue
		deux += 1
		var d: Vector2 = au["dir"]
		var sp: Sprite2D = au["sp"]
		if sp.frame == 1:
			dos += 1
		if sp.frame > 1 or not sp.has_meta("fiche"):
			sens += 1000
		elif sp.frame != (0 if d.x + d.y > 0.0 else 1) or sp.flip_h != (absf(d.x) > absf(d.y)):
			sens += 1
	var cc: Dictionary = carte.compte_circulation()
	_verifier(deux >= 5 and deux < cc["actifs"] + cc["sortants"] and sens * 5 <= deux and dos > 0,
			"%d deux-roues dans les rues sur %d véhicules ; chacun montre la vue de son sens de marche (%d de dos)" % [deux, cc["actifs"] + cc["sortants"], dos])
	carte.viser_quartier("ouvrier", 1.0)
	await _photo("2_rue_1950")

	print("Les îlots bâtis en cours de partie")
	await _annee(40)
	await create_timer(3.0).timeout
	var cr = carte._croissance
	var cites := 0
	var corons_neufs := 0
	var neufs_centre := 0
	var commerces := {}
	var fautes := []
	for s in cr.sites:
		if s["etat"] != "fini":
			continue
		var annee: int = 1950 + int(s["t0"]) / 4
		var noms := {}
		for n in s["noeuds"]:
			if is_instance_valid(n) and n is Sprite2D and n.texture != null:
				noms[n.texture.resource_path.get_file().get_basename()] = true
		var recon: bool = noms.keys().any(func(n): return n.begins_with("centre_r") or n.begins_with("recon_angle"))
		var vieux: bool = noms.keys().any(func(n): return n.begins_with("coron_") or (n.begins_with("centre_") and not n.begins_with("centre_r")))
		for n in noms:
			if n.begins_with("equip_"):
				commerces[n.substr(6)] = annee
		match String(s["fam"]):
			"ouvrier":
				if annee >= 1954:
					cites += 1
					if not recon or vieux:
						fautes.append("%s %d" % [s["fam"], annee])
				else:
					corons_neufs += 1
					if recon:
						fautes.append("%s %d" % [s["fam"], annee])
			"centre":
				if annee >= 1952:
					neufs_centre += 1
					if not recon or vieux:
						fautes.append("%s %d" % [s["fam"], annee])
				elif recon:
					fautes.append("%s %d" % [s["fam"], annee])
	_verifier(cites >= 1 and fautes.is_empty(), "%d cité(s) de logements depuis 1954, %d îlot(s) de corons avant, %d îlot(s) du centre depuis 1952 : chacun a les bâtiments de son année" % [cites, corons_neufs, neufs_centre])
	var dates_ok := true
	for e in cr.COMMERCES_NEUFS:
		if commerces.has(e[0]) and int(commerces[e[0]]) < int(e[1]):
			dates_ok = false
	_verifier(commerces.size() >= 1 and dates_ok, "les commerces nouveaux arrivent à leur heure (%s)" % str(commerces))
	_verifier(ville.echelles._places.has("res://assets/batiments/centre_r1.png") and ville.echelles._places.has("res://assets/batiments/equip_cine.png")
			and ville._toits.has("centre_r3") and ville._toits.has("equip_cafe_1960"), "les images neuves sont dans l'atlas de la vue lointaine, et leurs toits dans les ombres")
	var c0: Vector2i = cr._commerces_poses.values()[0] if not cr._commerces_poses.is_empty() else Vector2i.ZERO
	carte.viser(Ville.ecran(Ville.bloc_u(c0.x) + 0.5, Ville.bloc_v(c0.y) + 0.5), 0.8)
	await _photo("3_cite_1960")
	await _annee(1)
	await create_timer(1.0).timeout
	var restes := 0
	for c in ville.equip_cases:
		if not ville.equip_cases[c] in ["cinema", "kiosque", "caserne", "ecole", "garage", "station_service", "cafe", "boulangerie", "epicerie", "atelier"]:
			restes += 1
	_verifier(restes == 0 and cr._commerces_poses.is_empty(), "partie reprise en 1950 : les commerces nouveaux quittent la carte")

	# un îlot du centre bâti en 1956 (cette ville-ci n'en bâtit pas après 1951 : on en ouvre un à la main)
	var site_c = null
	for s in cr.sites:
		if String(s["fam"]) == "centre" and s["etat"] == "":
			site_c = s
			break
	if site_c != null:
		site_c["t0"] = 24
		cr._ouvrir(site_c)
		site_c["etat"] = "fini"
		cr._montrer(site_c, 1.0)
		var noms_c := {}
		for n in site_c["noeuds"]:
			if is_instance_valid(n) and n is Sprite2D and n.texture != null:
				noms_c[n.texture.resource_path.get_file().get_basename()] = true
		var neufs: Array = noms_c.keys().filter(func(n): return n.begins_with("centre_r") or n.begins_with("recon_angle") or n.begins_with("equip_"))
		var vieux_c: Array = noms_c.keys().filter(func(n): return n.begins_with("centre_") and not n.begins_with("centre_r"))
		_verifier(neufs.size() >= 3 and vieux_c.is_empty() and ville.epoque_ilot == "", "un îlot du centre bâti en 1956 : immeubles de la Reconstruction seulement (%s)" % ", ".join(neufs))
		var cc2: Vector2i = site_c["cell"]
		carte.viser(Ville.ecran(Ville.bloc_u(cc2.x) + 0.5, Ville.bloc_v(cc2.y) + 0.5), 0.8)
		await _photo("4_centre_1956")
	else:
		_verifier(false, "aucun îlot du centre à bâtir pour l'essai")

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
