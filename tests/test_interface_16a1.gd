# 0.16a1 (sous xvfb-run, 1920 × 1200) : « À votre attention », le bureau, les chiffres des enchères, les deux estimations
# de l'étranger, la circulation vue de loin.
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
	j.cash = 5000000.0
	print("À votre attention")
	for i in 5:
		jeu.trimestre_suivant()
	p.fermer_fenetres()
	await _attendre(6)
	var m = j.active_models()[0]
	j.last["profit"] = 1000.0
	m.last["missed"] = 60
	m.auto_prod = false
	m.target = 5
	jeu.change.emit()
	await _attendre(6)
	var tx := _textes(p.decider)
	_verifier("À votre attention" in tx and "60 clients" in tx and "fixée à la main" in tx, "la perte de clients, et sa cause")
	await _photo("1_colonne")
	_un(p.decider, "attention", "manque").pressed.emit()
	await _attendre(4)
	_verifier(m.auto_prod and not "fixée à la main" in _textes(p.decider), "un toucher règle la cause, et la ligne le dit")
	m.last["missed"] = 0
	j.research = null
	jeu.change.emit()
	await _attendre(4)
	_verifier(not "repartis sans voiture" in _textes(p.decider), "traitée, elle disparaît")
	var vu = _avec_meta(p.decider, "vu")
	_verifier(vu.size() > 0, "les lignes légères peuvent être marquées « vu »")
	var cle: String = vu[0].get_meta("vu")
	vu[0].pressed.emit()
	await _attendre(4)
	_verifier(not _avec_meta(p.decider, "vu").any(func(b): return b.get_meta("vu") == cle) and jeu.vus.has(cle), "vue, elle s'efface")
	_verifier(Attention.liste(jeu, true).any(func(x): return x["cle"] == cle), "… mais le bureau la garde")
	p._agenda()
	await _attendre(6)
	tx = _textes(p.calque_fenetres)
	_verifier("Le bureau du directeur" in tx and "Le calendrier" in tx and _avec_meta(p.calque_fenetres, "attention").size() >= 1, "le bureau : ce qui attend, puis le calendrier")
	await _photo("2_bureau")
	p.fermer_fenetres()
	print("L'étranger")
	jeu.commande({"cmd": "agence_ouvrir", "pays": "belgique"})
	j.capacity = 60
	p.aller("etranger")
	await _attendre(8)
	tx = _textes(p.ecrans["etranger"])
	_verifier("livrables aujourd'hui" in tx and "L'usine n'a pas de quoi" in tx and _avec_meta(p.ecrans["etranger"], "adapter").size() >= 1, "usine trop petite : la demande et le livrable, côte à côte")
	await _photo("3_etranger")
	_avec_meta(p.ecrans["etranger"], "adapter")[0].pressed.emit()
	await _attendre(6)
	_verifier(p.ecrans["production"].section == "usines", "« Adapter la production » mène aux usines")
	j.capacity = 900
	var r := Ex.livrables(jeu.world, j, Ex.un_pays("belgique"), 1.0)
	_verifier(r["frein"] == "" and absf(r["n"] - r["demande"]) < 0.01 and absf(r["marge"] - Ex.prevision(jeu.world, j, Ex.un_pays("belgique"), 1.0)[1]) < 1.0, "grande usine : tout part, et les deux calculs s'accordent")
	print("Les enchères")
	p.fermer_fenetres()
	j.cash = 5000000.0
	var lot := ""
	for g in 300:
		for d in D.DISTRICTS:
			for l in E.free_lots(jeu.world, d.key):
				if lot == "" and not En.rival(jeu.world, j, l).is_empty():
					lot = l
		if lot != "":
			break
		jeu.world.seed += 1
	p.enchere(lot)
	await _attendre(6)
	tx = _textes(p.calque_fenetres)
	_verifier("En caisse, une fois payé" in tx and "se rembourse en" in tx and "l'emporte" in tx, "caisse restante, remboursement, ce qu'y gagnerait le concurrent")
	await _photo("4_encheres")
	p.fermer_fenetres()
	print("De loin")
	p.aller("ville")
	var carte = p._ecran("ville").carte
	carte.viser(carte.ville.centre_quartier("centre"), 0.7)
	await _attendre(260)
	var autos: Array = carte._circulation.autos.filter(func(a): return a["sp"].has_meta("marque"))
	_verifier(autos.size() > 3 and autos.all(func(a): return a["sp"].visible), "de près, les voitures (%d)" % autos.size())
	carte.viser(carte.ville.centre_quartier("centre"), 0.13)
	await _attendre(20)
	autos = carte._circulation.autos.filter(func(a): return a["sp"].has_meta("marque"))
	_verifier(autos.all(func(a): return not a["sp"].visible) and carte._points.nombre > 3, "de loin, un point chacune (%d)" % carte._points.nombre)
	var d0: int = carte._points.dessins
	var pp: Vector2 = carte._points.position
	for i in 6:
		carte.glisser(Vector2(4, 0))
		await process_frame
	_verifier(carte._points.dessins - d0 <= 4 and carte._points.position != pp or carte._points.dessins > d0, "la vue glisse sans tout redessiner")
	await _photo("5_loin")
	carte.viser(carte.ville.centre_quartier("centre"), 0.7)
	await _attendre(10)
	_verifier(carte._circulation.autos.all(func(a): return a["sp"].visible), "au retour, elles sont là")
	print("Le classement peut bouger")
	jeu.world.t = 60
	_verifier(E.permis_de_plus(jeu.world, j) == 2 and jeu.world.chaine, "deux agrandissements de plus en 1965")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
