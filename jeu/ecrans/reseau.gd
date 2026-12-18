# Fenêtre « Concessions » : la marque (notoriété, réputation, publicité), le réseau du joueur, celui des concurrents.
extends HBoxContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const V = preload("res://jeu/ecrans/ville.gd")
const K = preload("res://moteur/coups.gd")

var gauche: VBoxContainer
var centre: VBoxContainer
var droite: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	gauche = _colonne(430, S.PAPIER)
	centre = _colonne(0, S.PAPIER_CLAIR)
	droite = _colonne(470, S.PAPIER)
	Jeu.change.connect(rafraichir)
	rafraichir()


func _colonne(largeur: float, fond: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(fond, S.BORD, 0, 0, 18))
	if largeur > 0:
		p.custom_minimum_size.x = largeur
	else:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := U.vbox(10)
	p.add_child(U.defilant(v))
	add_child(p)
	return v


func rafraichir() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not Jeu.en_cours():
		return
	_marque()
	_reseau()
	_concurrents()


func _marque() -> void:
	U.vider(gauche)
	var c := Jeu.joueur
	var h := U.hbox(10)
	h.add_child(Jeu.pastille(c, 44))
	h.add_child(U.titre(c.name, 28, Jeu.encre(c)))
	gauche.add_child(h)
	gauche.add_child(V._note("Notoriété", c.awareness * 100, "Part des acheteurs qui connaissent votre marque. La publicité et les concessions la font monter."))
	gauche.add_child(V._note("Réputation", c.reputation, "Elle suit la fiabilité des voitures vendues."))
	var img := "populaire" if c.image < 0.85 else ("haut de gamme" if c.image > 1.25 else "milieu de gamme")
	gauche.add_child(U.ligne("Image de marque", img))
	gauche.add_child(U.separateur())
	gauche.add_child(U.titre("Publicité", 21))
	gauche.add_child(U.texte("Budget par trimestre. Il entretient la notoriété : sans publicité, elle retombe peu à peu.", 15))
	gauche.add_child(V._pas_a_pas(c.ad_budget, 5000, 0, 400000, func(v): Jeu.commande({"cmd": "set_ad_budget", "amount": v}, false)))
	if Jeu.world.coups_actifs():
		gauche.add_child(U.separateur())
		gauche.add_child(U.titre("Service de sécurité", 21))
		gauche.add_child(U.texte("Gardiens, coffres, enquêtes à l'embauche : les coups bas de vos concurrents réussissent bien moins souvent (quatre fois sur dix de leurs chances) et sont deux fois plus souvent découverts. Ils visent surtout le constructeur le mieux valorisé : à engager quand vous prenez la tête. [b]%s par trimestre.[/b]" % Fmt.money(K.cout_securite(Jeu.world)), 15))
		var cs := CheckBox.new()
		cs.text = "Service engagé" if c.securite else "Engager un service de sécurité"
		cs.focus_mode = Control.FOCUS_NONE
		cs.button_pressed = c.securite
		cs.add_theme_font_size_override("font_size", 17)
		cs.toggled.connect(func(on): Jeu.commande({"cmd": "set_security", "on": on}))
		gauche.add_child(cs)
	gauche.add_child(U.separateur())
	gauche.add_child(U.texte("[color=#6b5d4f]Les prix se règlent dans le [b]Catalogue[/b] : un prix vaut pour toutes vos concessions.[/color]", 15))
	gauche.add_child(U.bouton("Ouvrir le catalogue", func(): get_tree().call_group("principal", "aller", "catalogue"), "", 16))


func _voir(selection: String) -> void:
	get_tree().call_group("principal", "montrer_en_ville", selection)


func _reseau() -> void:
	U.vider(centre)
	var c := Jeu.joueur
	var w := Jeu.world
	centre.add_child(U.titre("Vos concessions", 26))
	centre.add_child(U.texte("Une concession par quartier. Chacune vend aussi aux quartiers voisins que son emplacement lui amène.", 15))
	var total := 0.0
	for k in c.dealers:
		var d: D.District = D.DISTRICT[k]
		var id: String = Jeu.lot_de(c, k)
		var p := U.panneau(S.PAPIER, 12)
		var v := U.vbox(4)
		p.add_child(v)
		var h := U.hbox(10)
		h.add_child(U.titre(d.name, 20))
		h.add_child(U.label(V._nom_terrain(id), 15, S.ENCRE_DOUCE))
		h.add_child(U.etire())
		h.add_child(U.bouton("Voir dans la ville", _voir.bind("lot:" + id), "", 15))
		v.add_child(h)
		var vc: Dictionary = Jeu.ventes_concession(c, k)
		var frais := E.dealer_fixed(d, w.t)
		total += frais
		if vc.get("nouvelle", false):
			v.add_child(U.ligne("Ventes", "premier bilan au prochain trimestre"))
		elif vc["marque"] > 0.5:
			v.add_child(U.ligne("Ventes du dernier trimestre" + (" (estimation)" if vc.get("estimation", false) else ""), "%d voitures sur %d" % [int(round(vc["ventes"])), int(round(vc["marque"]))]))
			if c.last.get("units", 0) > 0:
				var net: float = vc["ventes"] * Jeu.marge_detail(c) - frais
				v.add_child(U.ligne("Marge estimée, frais déduits", ("+" if net >= 0 else "") + Fmt.money(net), S.POSITIF if net >= 0 else S.NEGATIF))
		v.add_child(U.ligne("Loyer et personnel", "%s par trimestre" % Fmt.money(frais)))
		centre.add_child(p)
	if c.dealers.is_empty():
		centre.add_child(U.texte("[i]Aucune concession pour l'instant.[/i]", 16))
	var libres := []
	for d in D.DISTRICTS:
		if not c.dealers.has(d.key):
			libres.append(d)
	if not libres.is_empty():
		centre.add_child(U.separateur())
		centre.add_child(U.titre("Quartiers sans concession", 20))
		for d in libres:
			var h := U.hbox(10)
			var n: int = E.free_lots(w, d.key).size()
			h.add_child(U.label(d.name, 17, S.ENCRE, 600))
			h.add_child(U.label("%d terrain%s à vendre" % [n, "s" if n > 1 else ""] if n > 0 else "aucun terrain libre", 15, S.ENCRE_DOUCE))
			h.add_child(U.etire())
			h.add_child(U.bouton("Chercher un terrain", _voir.bind(d.key), "", 15))
			centre.add_child(h)


func _concurrents() -> void:
	U.vider(droite)
	droite.add_child(U.titre("Vos concurrents", 24))
	for r in Jeu.rivaux():
		var h := U.hbox(8)
		h.add_child(Jeu.pastille(r, 26))
		h.add_child(U.titre(r.name, 20, Jeu.encre(r)))
		droite.add_child(h)
		if r.bankrupt:
			droite.add_child(U.texte("[i]En faillite : ses terrains sont de nouveau à vendre.[/i]", 15))
			droite.add_child(U.separateur())
			continue
		droite.add_child(U.texte("[color=#6b5d4f][i]%s[/i][/color]" % V.PROFILS.get(r.name, ""), 14))
		droite.add_child(U.ligne("Notoriété", "%d %%" % int(round(r.awareness * 100))))
		droite.add_child(U.texte("[b]Concessions :[/b] " + ", ".join(E.dealer_keys(r).map(func(k): return D.DISTRICT[k].name)), 15))
		var noms := []
		for m in r.active_models():
			noms.append("%s (%s)" % [m.name, Fmt.money(m.price)])
		droite.add_child(U.texte("[b]Gamme :[/b] " + (", ".join(noms) if not noms.is_empty() else "aucun modèle"), 15))
		if Jeu.world.coups_actifs():
			droite.add_child(U.bouton("Ouvrir son dossier…", func(): get_tree().call_group("principal", "_dossier", r), "Ce qu'on sait de lui, et ce qu'on peut tenter contre lui.", 15))
		droite.add_child(U.separateur())
