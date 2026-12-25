# 0.15a6 (sous xvfb-run, 1920 × 1200) : les grandes décisions à l'écran (Suez, Mai 68, la sécurité, le choc pétrolier), les
# camions et l'autobus des années soixante-dix en ville.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const Cf = preload("res://moteur/carrefours.gd")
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


func _un(n: Node, cle: String, valeur) -> Node:
	for x in _avec_meta(n, cle):
		if x.get_meta(cle) == valeur:
			return x
	return null


func _essai() -> void:
	D.charger()
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	await _nouvelle()
	var j = jeu.joueur
	print("Mai 68")
	j.cash = 5000000.0
	jeu.world.t = 72
	jeu.trimestre_suivant()
	_verifier(jeu.raison(jeu.dernier_rapport) == "décision" and jeu.a_traiter(jeu.dernier_rapport) and jeu.urgent(jeu.dernier_rapport), "le temps s'arrête : une décision est à prendre")
	await _attendre(4)
	p.fermer_fenetres()
	await _attendre(6)
	var bs: Array = _avec_meta(p.calque_fenetres, "carrefour")
	var tx := _textes(p.calque_fenetres)
	_verifier(bs.size() == 3 and "L'usine est occupée" in tx and "Salaires +9 %" in tx and "Attendre les accords de Grenelle" in tx, "la fenêtre s'ouvre : trois conduites, ce que chacune change")
	_verifier(bs.all(func(b): return b.size.y >= 57.0), "des boutons à toucher du doigt")
	await _photo("1_mai68")
	p.fermer_fenetres()
	await _attendre(20)
	_verifier(p.calque_fenetres.get_child_count() == 0, "« Y réfléchir » : elle ne revient pas s'imposer")
	_verifier(jeu.echeances().any(func(x): return x[2] == "carrefour") and "Décider…" in _textes(p), "la colonne de gauche la rappelle")
	p.carrefour()
	await _attendre(6)
	_un(p.calque_fenetres, "carrefour", "nuit").pressed.emit()
	await _attendre(6)
	_verifier(j.carrefours == {"mai68": "nuit"} and p.calque_fenetres.get_child_count() == 0 and not jeu.echeances().any(func(x): return x[2] == "carrefour"), "un toucher décide, la fenêtre se ferme")
	jeu.trimestre_suivant()
	await _attendre(4)
	_verifier(jeu.dernier_rapport["nouvelles"].any(func(n): return n.begins_with("Montclair : ")), "les nouvelles disent ce que les concurrents ont fait")
	p.fermer_fenetres()
	for x in [[80, "2_securite"], [95, "3_petrole"]]:
		jeu.world.t = x[0]
		jeu.change.emit()
		p.carrefour()
		await _attendre(8)
		_verifier(_avec_meta(p.calque_fenetres, "carrefour").size() == 3 and not "Demande" in "" and _textes(p.calque_fenetres).count("·") >= 5, "%s : trois conduites chiffrées" % Cf.du_moment(jeu.world, j)["titre"])
		await _photo(x[1])
		p.fermer_fenetres()
	print("Les camions")
	var carte = p._ecran("ville").carte
	var vus := {}
	for i in 60:
		vus[String(carte._utilitaire("industriel")).get_file()] = true
	_verifier(vus.keys().all(func(n): return n.begins_with("camion70_")), "en 1973, plus un camion d'avant : %s" % str(vus.keys()))
	jeu.world.t = 20
	vus = {}
	for i in 40:
		vus[String(carte._utilitaire("centre")).get_file()] = true
	_verifier(not vus.keys().any(func(n): return "70" in n), "en 1955, aucun moderne")
	var bus: Sprite2D = carte._sprite_vehicule("res://assets/vehicules/autobus70.png")
	var auto: Sprite2D = carte._sprite_vehicule("res://assets/voitures/moderne70_berline.png")
	_verifier(bus.hframes == 4 and float(bus.get_meta("demi")) > 2.0 * float(auto.get_meta("demi")), "l'autobus fait plus de deux fois la longueur d'une berline")
	bus.free()
	auto.free()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
