# Petits constructeurs de widgets, pour écrire les écrans en quelques lignes.
extends RefCounted

const S = preload("res://jeu/style.gd")


static func label(texte: String, taille: int = 17, couleur: Color = S.ENCRE, poids: int = 450) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_size_override("font_size", S.corps(taille))
	l.add_theme_color_override("font_color", couleur)
	if poids != 450:
		l.add_theme_font_override("font", S.police("SourceSans3", poids))
	return l


static func titre(texte: String, taille: int = 26, couleur: Color = S.ENCRE) -> Label:
	var l := Label.new()
	l.text = texte
	l.add_theme_font_override("font", S.police("Bitter", 700))
	l.add_theme_font_size_override("font_size", S.corps(taille))
	l.add_theme_color_override("font_color", couleur)
	return l


static func texte(bbcode: String, taille: int = 17, largeur: float = 0.0) -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = bbcode
	r.add_theme_font_size_override("normal_font_size", S.corps(taille))
	r.add_theme_font_size_override("bold_font_size", S.corps(taille))
	r.add_theme_font_size_override("italics_font_size", S.corps(taille))
	r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	if largeur > 0:
		r.custom_minimum_size.x = largeur
	return r


static func bouton(texte: String, action: Callable = Callable(), infobulle: String = "", taille: int = 17) -> Button:
	var b := Button.new()
	b.text = texte
	b.tooltip_text = infobulle
	b.add_theme_font_size_override("font_size", S.corps(taille))
	b.custom_minimum_size = Vector2(S.HAUT_BOUTON, S.HAUT_BOUTON)
	b.focus_mode = Control.FOCUS_NONE
	if action.is_valid():
		b.pressed.connect(action)
	return b


static func bouton_fort(texte: String, action: Callable = Callable(), couleur: Color = S.BORDEAUX, taille: int = 18) -> Button:
	var b := bouton(texte, action, "", taille)
	b.custom_minimum_size.y = S.HAUT_FORT
	b.add_theme_stylebox_override("normal", S.boite(couleur, couleur.darkened(0.25), 1, 4, 14))
	b.add_theme_stylebox_override("hover", S.boite(couleur.lightened(0.12), S.OR, 1, 4, 14))
	b.add_theme_stylebox_override("pressed", S.boite(couleur.darkened(0.15), S.OR, 2, 4, 14))
	b.add_theme_stylebox_override("disabled", S.boite(Color("b3a993"), Color("a39886"), 1, 4, 14))
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(k, S.PAPIER_CLAIR)
	b.add_theme_color_override("font_disabled_color", Color("ece4d2"))
	return b


static func panneau(fond: Color = S.PAPIER, marge: int = 14) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(fond, S.BORD, 1, 6, marge))
	return p


static func vbox(sep: int = 8) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	return v


static func hbox(sep: int = 8) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	return h


static func grille(colonnes: int) -> GridContainer:
	var g := GridContainer.new()
	g.columns = colonnes
	return g


static func espace(h: float = 8, l: float = 0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(l, h)
	return c


static func etire() -> Control:
	var c := Control.new()
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return c


static func separateur() -> HSeparator:
	var s := HSeparator.new()
	s.add_theme_stylebox_override("separator", _ligne())
	return s


static func _ligne() -> StyleBoxLine:
	var l := StyleBoxLine.new()
	l.color = S.BORD
	l.thickness = 1
	return l


## Jauge horizontale de 0 à 100, avec un repère facultatif (exigence du segment).
static func jauge(valeur: float, couleur: Color = S.VERT, repere: float = -1.0, largeur: float = 200, hauteur: float = 12) -> Control:
	var c := _Jauge.new()
	c.valeur = valeur
	c.couleur = couleur
	c.repere = repere
	c.custom_minimum_size = Vector2(largeur, hauteur)
	return c


class _Jauge:
	extends Control
	var valeur := 0.0
	var couleur := Color.GREEN
	var repere := -1.0

	func _draw() -> void:
		var r := Rect2(Vector2.ZERO, size)
		draw_rect(r, Color("ddd2bb"))
		draw_rect(Rect2(Vector2.ZERO, Vector2(size.x * clampf(valeur, 0, 100) / 100.0, size.y)), couleur)
		draw_rect(r, Color("c7b998"), false, 1.0)
		if repere >= 0:
			var x := size.x * clampf(repere, 0, 100) / 100.0
			draw_line(Vector2(x, -3), Vector2(x, size.y + 3), Color("8c2f2f"), 2.0)


static func image(chemin: String, taille: Vector2, couleur: Color = Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = load(chemin)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = taille
	t.modulate = couleur
	return t


## Ligne « libellé ........ valeur » pour les fiches.
static func ligne(libelle: String, valeur: String, couleur: Color = S.ENCRE, taille: int = 17) -> HBoxContainer:
	var h := hbox(6)
	var a := label(libelle, taille, S.ENCRE_DOUCE)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var b := label(valeur, taille, couleur, 600)
	b.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	h.add_child(b)
	return h


static func vider(n: Node) -> void:
	for c in n.get_children():
		n.remove_child(c)
		c.queue_free()


static func defilant(contenu: Control) -> ScrollContainer:
	var s := ScrollContainer.new()
	s.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.size_flags_vertical = Control.SIZE_EXPAND_FILL
	contenu.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.add_child(contenu)
	return s


## Pastille de couleur avec une initiale (marque sur la carte et dans les listes).
static func pastille(couleur: Color, lettre: String, diametre: float = 22) -> Control:
	var p := _Pastille.new()
	p.couleur = couleur
	p.lettre = lettre
	p.custom_minimum_size = Vector2(diametre, diametre)
	return p


class _Pastille:
	extends Control
	var couleur := Color.WHITE
	var lettre := ""
	var embleme: Texture2D = null      # dessiné à la place des initiales (marque du joueur)

	func _draw() -> void:
		var r := minf(size.x, size.y) / 2
		draw_circle(size / 2, r, couleur)
		var clair := couleur.get_luminance() > 0.55
		draw_arc(size / 2, r - 1, 0, TAU, 32, Color("5a4f43") if clair else Color("f1e9d8"), 1.5, true)
		var plume := Color("2d2620") if clair else Color("f8f3e8")
		if embleme != null:
			var cote := r * 1.28
			draw_texture_rect(embleme, Rect2(size / 2 - Vector2(cote, cote) / 2, Vector2(cote, cote)), false, plume)
			return
		var f := get_theme_default_font()
		var fs := int(r * (1.1 if lettre.length() < 2 else 0.85))
		var w := f.get_string_size(lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		draw_string(f, Vector2(size.x / 2 - w / 2, size.y / 2 + fs * 0.36), lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, plume)
