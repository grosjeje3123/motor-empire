# 0.16a4 (sous xvfb-run) : audit d'ergonomie — colonne à une affaire, pause ou reprise, essai de prix, étude douteuse,
# diagnostic des finances, ventes réconciliées, fermeture en haut à droite, objets du bureau.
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







func _boutons(n: Node, meta: String) -> Array:
	return _avec_meta(n, meta).filter(func(b): return b.is_visible_in_tree())


func _essai() -> void:
	D.charger()
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	await _attendre(30)
	await _nouvelle()
	var c = jeu.joueur
	var m = c.active_models()[0]
	print("Premier trimestre")
	p._maj()
	await _attendre()
	_verifier(_boutons(p.decider, "premieres_ventes").size() == 1 and m.name in _textes(p.decider), "la première voiture est annoncée, avec le chemin vers ses ventes")
	var ville = p.ecrans["ville"]
	ville.selection = "residentiel"
	ville.rafraichir()
	await _attendre()
	_verifier(not ville.fiche.get_global_rect().intersects(p.barre_bas.get_global_rect()), "la fiche d'un quartier ne passe plus sous la barre du bas")
	ville.selection = ""
	ville.rafraichir()
	print("Le temps")
	p._regler_vitesse(1)
	_verifier(p.boutons_vitesse[0].visible and not p.bouton_reprendre.visible, "le temps passe : « Pause » seulement")
	p._regler_vitesse(0)
	_verifier(not p.boutons_vitesse[0].visible and p.bouton_reprendre.visible, "à l'arrêt : « Reprendre » seulement")
	p.bouton_reprendre.pressed.emit()
	_verifier(p.vitesse == 1, "et il relance à la vitesse d'avant")
	p._regler_vitesse(0)
	for q in 6:
		p._suivant()
		await _attendre(2)
		p.fermer_fenetres()
	c.last["profit"] = -90000.0
	p._maj()
	await _attendre()
	print("À votre attention")
	var att: Array = Attention.liste(jeu)
	var dev := _boutons(p.decider, "attention")
	var pli := _boutons(p.decider, "attention_ligne")
	_verifier(dev.size() == 1 and dev[0].get_meta("attention") == att[0]["cle"] and pli.size() == mini(att.size(), 5) - 1, "une affaire développée, la plus pressée ; %d repliées" % pli.size())
	_verifier(att.all(func(x): return String(x.get("c", "")) != ""), "chaque affaire a son titre court")
	if not pli.is_empty():
		var cle: String = pli[-1].get_meta("attention_ligne")
		pli[-1].pressed.emit()
		await _attendre()
		_verifier(_boutons(p.decider, "attention").size() == 1 and _boutons(p.decider, "attention")[0].get_meta("attention") == cle, "la toucher la développe, et replie l'autre")
	var bas: float = p.cote.get_global_rect().end.y
	_verifier(bas < p.barre_bas.get_global_rect().position.y, "la colonne s'arrête avant la barre du bas (%d)" % int(bas))
	_boutons(p.decider, "replier")[0].pressed.emit()
	await _attendre()
	_verifier(p.cote_replie.visible and not p.cote_defile.visible, "elle se replie depuis son en-tête")
	p.cote_replie.pressed.emit()
	print("Finances")
	p.aller("finances")
	await _attendre()
	var f = p.ecrans["finances"]
	var be: Array = E.break_even(jeu.world, c)
	_verifier(f.synthese.visible and str(int(ceil(be[2]))) in _textes(f.synthese) and _boutons(f.synthese, "levier").size() == 3, "le diagnostic, l'équilibre à %d voitures, trois chemins" % int(ceil(be[2])))
	print("Concessions")
	p.aller("reseau")
	await _attendre()
	var r = p.ecrans["reseau"]
	var lt := _avec_meta(r, "ventes_reconciliees")
	var tout: int = int(c.last["units"]) + int(c.last.get("fleet_units", 0)) + int(c.last.get("export_units", 0))
	_verifier(lt.size() == 1 and lt[0].get_meta("ventes_reconciliees") == tout, "les ventes du réseau s'additionnent : %d" % tout)
	var nombres := []
	for x in RegEx.create_from_string("\\d+").search_all(lt[0].get_parsed_text()):
		nombres.append(int(x.get_string()))
	_verifier(nombres[0] == nombres.slice(1).reduce(func(a, b): return a + b, 0), "et la phrase aussi : %s" % lt[0].get_parsed_text())
	_verifier(not ("valeur 1" in _textes(r)) and c.dealers.all(func(k): return jeu.adresse(jeu.lot_de(c, k)) in _textes(r)), "chaque concession a une adresse qu'on comprend")
	var lignes := 0
	for x in _avec_meta(r, "vendues"):
		lignes += int(x.get_meta("vendues"))
	_verifier(lignes == nombres[1], "les lignes du tableau font le nombre de la phrase : %d" % lignes)
	for x in _avec_meta(r, "concession"):
		_verifier(x.get_global_rect().end.x <= r.get_global_rect().end.x, "la ligne « %s » tient dans la fenêtre" % x.get_meta("concession"))
	print("Essayer un prix")
	p.aller("catalogue")
	await _attendre()
	var cat = p.ecrans["catalogue"]
	var prix: float = m.price
	p._regler_vitesse(2)
	cat._essayer(m, prix + 500.0)
	await _attendre()
	_verifier(m.price == prix and p.vitesse == 0, "à l'essai : le prix en vente n'a pas bougé, le temps s'arrête")
	_verifier("À l'essai" in _textes(cat) and _boutons(cat, "appliquer_prix").size() == 1, "les deux prix côte à côte")
	_boutons(cat, "appliquer_prix")[0].pressed.emit()
	await _attendre()
	_verifier(m.price == prix + 500.0 and _boutons(cat, "appliquer_prix").is_empty(), "« Appliquer » le met en vente")
	var pc: float = cat._prix_conseille(m)
	var g: float = cat._au_prix(m, pc)[2]
	_verifier(g >= cat._au_prix(m, m.price)[2] - 1.0 and g >= cat._au_prix(m, pc + 100.0)[2] - 1.0 and g >= cat._au_prix(m, pc - 100.0)[2] - 1.0, "le prix conseillé (%d) rapporte plus que ses voisins" % int(pc))
	print("Une étude qui ne se rembourse pas")
	p.aller("conception")
	var conc = p.ecrans["conception"]
	conc.body = m.spec.body
	conc.engine = m.spec.engine
	conc.finish = m.spec.finish
	conc.prix = 1000.0
	conc.rafraichir()
	await _attendre()
	var bt: Button = conc.pied.get_child(0)
	if not bt.disabled:
		var n0: int = c.in_dev().size()
		bt.pressed.emit()
		await _attendre()
		_verifier(c.in_dev().size() == n0 and _boutons(p.calque_fenetres, "lancer_quand_meme").size() == 1, "elle demande confirmation")
		_boutons(p.calque_fenetres, "lancer_quand_meme")[0].pressed.emit()
		await _attendre()
		_verifier(c.in_dev().size() == n0 + 1, "et le joueur reste libre de la lancer")
	else:
		_verifier(false, "l'étude devait pouvoir être lancée : %s" % bt.text)
	print("Fermer, toujours au même endroit")
	p.fermer_fenetres()
	p.aller("ville")
	for ouvrir in [["le courrier", p._agenda], ["une concession", p._concession.bind(c.dealers[0])], ["le bureau", p.bureau], ["la vitrine", p.vitrine], ["le registre", p.registre], ["le journal", p.journal]]:
		p.fermer_fenetres()
		ouvrir[1].call()
		await _attendre(4)
		var fen: Control = p.calque_fenetres.get_child(p.calque_fenetres.get_child_count() - 1)
		var b := _boutons(fen, "fermeture")
		var bien: bool = b.size() == 1
		if bien:
			var rb: Rect2 = b[0].get_global_rect()
			var rf: Rect2 = fen.get_global_rect()
			bien = rf.end.x - rb.end.x < 60.0 and rb.position.y - rf.position.y < 60.0
		_verifier(bien, "%s : en haut à droite" % ouvrir[0])
	print("Le bureau")
	p.fermer_fenetres()
	p.bureau()
	await _attendre(4)
	var voir: Button = _avec_meta(p.calque_fenetres, "voir_objets")[0]
	voir.button_pressed = true
	await _attendre()
	_verifier("Le téléphone" in _textes(p.calque_fenetres), "« Voir les objets » les nomme")
	_verifier(load("res://jeu/ui.gd").accorde("Remplacera la [b]Aronde[/b], lire la une, la Vedette") == "Remplacera l'[b]Aronde[/b], lire la une, la Vedette", "l'article s'accorde au nom")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
