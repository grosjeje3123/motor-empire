# Fenêtre « Direction », onglet « Votre cap » (0.12a1) : où en est la carrière (l'étape visée, les ambitions, les
# étapes franchies), le classement des constructeurs et le palmarès. Ce qui tenait dans la colonne de gauche, dans la
# barre du haut (valeur, concurrent de tête) et dans la vitrine, réuni au même endroit.
extends HBoxContainer

const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Carriere = preload("res://jeu/carriere.gd")

var centre: VBoxContainer
var droite: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	centre = _colonne(0, S.PAPIER_CLAIR)
	droite = _colonne(680, S.PAPIER)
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


func _principal():
	return get_tree().get_first_node_in_group("principal")


func rafraichir() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not Jeu.en_cours() or _principal() == null:
		return
	_cap()
	_classement()


func _cap() -> void:
	U.vider(centre)
	var p = _principal()
	var e: Dictionary = Carriere.etat(Jeu)
	var nb: Array = Carriere.nombre(Jeu)
	centre.add_child(U.titre("Votre cap", 26))
	centre.add_child(U.texte("[b]%d étape%s[/b] sur %d, et %d ambition%s sur %d. Rien de tout cela ne rapporte un franc : c'est l'histoire de votre marque." % [
			nb[0], "s" if nb[0] > 1 else "", Carriere.ETAPES.size(), nb[1], "s" if nb[1] > 1 else "", Carriere.AMBITIONS.size()], 16))
	var carte := U.panneau(S.PAPIER, 14)
	var h := U.hbox(14)
	carte.add_child(h)
	var v := U.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	if e["cap"].is_empty():
		v.add_child(U.titre("Toutes les étapes sont franchies", 22, S.VERT))
	else:
		v.add_child(U.label("PROCHAINE ÉTAPE", 15, S.BORDEAUX, 700))
		v.add_child(U.titre(e["cap"][1], 24))
		v.add_child(p._ligne_objectif(e["cap"][2], e["progres"], S.VERT))
		var o: Control = p.objet_vitrine(e["cap"][0], false, 120)
		o.modulate.a = 0.5
		o.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(o)
	centre.add_child(carte)
	if not e["ambitions"].is_empty():
		centre.add_child(U.titre("Ambitions, si le cœur vous en dit", 21))
		var g := U.grille(2)
		g.add_theme_constant_override("h_separation", 28)
		g.add_theme_constant_override("v_separation", 12)
		for a in e["ambitions"]:
			var l: Control = p._ligne_objectif(a[1], a[2], S.OR)
			l.custom_minimum_size.x = 420
			g.add_child(l)
		centre.add_child(g)
	var faites := Carriere.ETAPES.filter(func(x): return Carriere.acquis(Jeu, x[0]))
	if not faites.is_empty():
		centre.add_child(U.titre("Étapes franchies", 21))
		var et := HFlowContainer.new()             # 0.16a4 : les trophées gagnés, comme sur l'étagère du bureau
		et.add_theme_constant_override("h_separation", 14)
		et.add_theme_constant_override("v_separation", 12)
		for x in faites:
			var vt := U.vbox(2)
			vt.custom_minimum_size.x = 180
			var tr: Control = p.objet_vitrine(x[0], true, 120)
			tr.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			vt.add_child(tr)
			for y in [U.label(x[1], 16, S.ENCRE, 700), U.label(str(Jeu.distinctions[x[0]]), 15, S.ENCRE_DOUCE)]:
				y.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				vt.add_child(y)
			et.add_child(vt)
		centre.add_child(et)
	var hb := U.hbox(10)
	hb.add_child(U.bouton("Ouvrir la vitrine", func(): _principal().vitrine(), "Vos trophées sur deux étagères, conquis ou à conquérir.", 16))
	hb.add_child(U.bouton("Votre bureau", func(): _principal().bureau(), "Téléphone, journal, grand livre, carte de la ville, trophées.", 16))
	centre.add_child(hb)


func _classement() -> void:
	U.vider(droite)
	var p = _principal()
	droite.add_child(U.titre("Le classement", 24))
	if Jeu.joueur != null and Jeu.joueur.cote:        # 0.15a2, jeu complet
		droite.add_child(U.texte("[i]La valeur boursière classe les constructeurs : ce qu'ils possèdent, dettes déduites, plus %d années de leur bénéfice moyen des trois dernières années, lissé sur un an. Un constructeur qui vit sur ses réserves recule ; celui qui gagne de l'argent aujourd'hui monte.[/i]" % int(Jeu.joueur.cote_multiple), 15))
	else:
		droite.add_child(U.texte("[i]La valeur de l'entreprise classe les constructeurs : ce que valent l'usine, les concessions, le stock et la trésorerie, dettes déduites.[/i]", 15))
	var liste: Array = Jeu.world.companies.filter(func(c): return c != null and not c.bankrupt and c.capacity > 0)
	liste.sort_custom(func(a, b): return a.value() > b.value())
	var rang := 0
	for c in liste:
		rang += 1
		var moi: bool = c == Jeu.joueur
		var h := U.hbox(10)
		var lr := U.label("%d." % rang, 19, S.ENCRE_DOUCE, 700)
		lr.custom_minimum_size.x = 30
		h.add_child(lr)
		h.add_child(Jeu.pastille(c, 30))
		var ln := U.titre(c.name + (" (vous)" if moi else ""), 20, S.VERT if moi else S.ENCRE)
		ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(ln)
		h.add_child(U.label("%d voit./trim." % c.capacity, 15, S.ENCRE_DOUCE))
		var lv := U.label(Fmt.money(c.value()), 19, S.VERT if moi else S.ENCRE, 700)
		lv.custom_minimum_size.x = 150
		lv.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		lv.set_meta("valeur_de", c.name)
		h.add_child(lv)
		droite.add_child(h)
	for c in Jeu.world.companies:
		if c != null and c.bankrupt:
			droite.add_child(U.texte("[i]%s a fait faillite.[/i]" % c.name, 15))
	if Jeu.world.t >= 4:
		droite.add_child(U.separateur())
		var nt: int = Carriere.titres(Jeu).size()
		droite.add_child(U.titre("Le palmarès de %d" % (D.START_YEAR + int(Jeu.world.end_t / 4) - 1), 22))
		droite.add_child(U.texte("S'il était décerné aujourd'hui : %s sur %d." % [("[b]%d titre%s pour vous[/b]" % [nt, "s" if nt > 1 else ""]) if nt > 0 else "aucun titre pour vous",
				Carriere.PALMARES.size()], 16))
		droite.add_child(p.tableau_palmares())
