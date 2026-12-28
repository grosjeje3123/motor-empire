# 0.16a3 (sous xvfb-run, 1920 × 1200) : le Tour traverse la ville : parcours différents, rues fermées, voitures arrêtées aux
# barrières, foule, peloton, réouverture.
extends SceneTree

const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Attention = preload("res://jeu/attention.gd")
const Ex = preload("res://moteur/export.gd")
const En = preload("res://moteur/encheres.gd")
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


func _textes(n: Node, out: Array = []) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	elif n is Button:
		out.append(n.text)
	for ch in n.get_children():
		_textes(ch, out)
	return " ".join(out)


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


func _nouvelle() -> void:
	jeu.regler_duree(1975)
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["residentiel", "bourgeois"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
	ville.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Première", "body": "berline", "engine": "4m", "finish": "std", "price": 7400, "immediate": true}, false)
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(8)







const Tour = preload("res://jeu/tour.gd")


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	await _attendre(20)
	await _nouvelle()
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	p._maj()
	jeu.world.chaine = false            # pas de une pendant l'essai
	var carte = p.ecrans["ville"].carte
	p.ville_vive = true                 # la ville vit, le calendrier est arrêté
	carte.allure = 1.0
	carte.set_process(false)
	print("Les années et les parcours")
	var ok := true
	for g in 40:
		var l: Array = Tour.annees(g)
		for i in range(1, l.size()):
			ok = ok and l[i] - l[i - 1] in [3, 4, 5] and not l.has(1960)
	_verifier(ok, "tous les trois ou quatre ans, jamais en 1960 (%s)" % str(Tour.annees(7)))
	var vus := {}
	var courts := 0
	for g in 24:
		var r: Array = carte.tour.parcours(g)
		vus[str(r)] = true
		courts += 1 if r.size() < 9 else 0
	_verifier(vus.size() >= 20 and courts <= 2, "%d parcours différents sur 24, %d courts" % [vus.size(), courts])
	print("Le passage")
	for k in 700:
		carte._process(0.05)
	jeu.world.t = (int(Tour.annees(jeu.world.seed)[0]) - 1950) * 4 + 2
	jeu.mois = 0
	carte.rafraichir()
	var avant: int = carte._circulation.autos.size()
	carte._process(0.05)
	var tour = carte.tour
	_verifier(tour.phase == "barrage" and tour.route.size() >= 9 and p._en_ville == "tour", "en juillet %d, le Tour est annoncé : %d carrefours, %d tronçons de foule" % [jeu.world.year(), tour.route.size(), tour._foule.size()])
	var gens := 0
	for f in tour._foule:
		gens += f.gens.size()
	_verifier(gens > 150 and tour._barrieres.size() >= 8, "%d spectateurs, %d barrières" % [gens, tour._barrieres.size()])
	await _attendre(2)
	p.ecrans["ville"].selection = ""
	p.ecrans["ville"].rafraichir()
	carte.accompagner_le_tour()
	var intrus := 0
	var pas_voitures := 0
	var attente := 0
	var secondes := 0.0
	var pris := 0
	while tour.actif() and secondes < 200.0:
		carte._process(0.05)
		secondes += 0.05
		if tour.phase == "passage" and tour.tete > 1.0:
			for a in carte._circulation.autos:
				pas_voitures += 1
				if tour.sur_la_course(a["p"]) and not a.has("fondu"):
					var devant: float = 9.0
					intrus += 1
			var att := 0
			for a in carte._circulation.autos:
				if float(a["v"]) < 0.01:
					att += 1
			attente = maxi(attente, att)
			for vise in [[4.6, "1_echappee"], [6.2, "2_peloton"], [8.5, "3_peloton"]]:
				if absf(tour.tete - vise[0]) < 0.011:
					pris += 1
					await _photo("tour_" + vise[1])
	_verifier(tour.passages == 1 and not tour.actif(), "la course va à son terme en %d s de jeu" % int(secondes))
	_verifier(intrus == 0, "aucune voiture sur le parcours pendant la course (%d sur %d relevés ; %d rangées avant)" % [intrus, pas_voitures, tour.degagees])
	_verifier(attente >= 2, "des voitures attendent aux barrières (%d à la fois)" % attente)
	_verifier(carte._circulation.fermes.is_empty() and p._en_ville == "", "les rues rouvrent, le bandeau s'en va")
	for k in 400:
		carte._process(0.05)
	var bloquees := 0
	for a in carte._circulation.autos:
		bloquees += 1 if float(a.get("attente", 0.0)) > 9.0 else 0
	_verifier(bloquees <= 1 and carte._circulation.autos.size() > avant / 2, "vingt secondes après, la circulation est normale (%d voitures, %d avant)" % [carte._circulation.autos.size(), avant])
	_verifier(not tour.actif(), "une seule fois dans l'année")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
