# Palette, polices et thème de l'interface : papier crème, encre brune, accents d'époque.
extends RefCounted

const PAPIER := Color("f1e9d8")
const PAPIER_FONCE := Color("e4d8bf")
const PAPIER_CLAIR := Color("f8f3e8")
const BORD := Color("b9a888")
const ENCRE := Color("2d2620")
const ENCRE_DOUCE := Color("6b5d4f")
const BORDEAUX := Color("8c2f2f")
const VERT := Color("2f5d46")
const BLEU := Color("2b4a7a")
const OR := Color("b08a3e")
const BARRE := Color("3a2e25")
const FOND_CARTE := Color("2e3436")
const POSITIF := Color("2f6b3a")
const NEGATIF := Color("a33a2a")

const COULEUR_JOUEUR := Color("2f5d46")
const COULEUR_RIVAL := Color("2b4a7a")      # Montclair
const COULEUR_ADLER := Color("6e2f55")      # Adler (prune)

static var _polices := {}


static func police(nom: String, poids: int = 400) -> Font:
	var cle := "%s-%d" % [nom, poids]
	if _polices.has(cle):
		return _polices[cle]
	var base: FontFile = load("res://assets/polices/%s.ttf" % nom)
	var f := FontVariation.new()
	f.base_font = base
	f.variation_opentype = {TextServerManager.get_primary_interface().name_to_tag("wght"): poids}
	_polices[cle] = f
	return f


static func boite(fond: Color, bord: Color = BORD, epaisseur: int = 1, rayon: int = 4, marge: int = 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = fond
	s.border_color = bord
	s.set_border_width_all(epaisseur)
	s.set_corner_radius_all(rayon)
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = marge * 0.7
	s.content_margin_bottom = marge * 0.7
	return s


## 0.11a3 (patine) : le papier des fenêtres — un carton crème marbré et grenu, filet doré, coins arrondis
## (assets/interface/papier.png, fait par outils/papier/generer.py). En neuf morceaux : le centre et les bords se
## répètent. Mêmes marges intérieures que boite(…, marge). Sans l'image, la boîte unie d'avant.
static var _papier: Texture2D = null


## Une boîte sans fond, aux marges intérieures de boite(…, marge) : pour un écran posé sur le papier d'une fenêtre.
static func vide(marge: int = 22) -> StyleBoxEmpty:
	var s := StyleBoxEmpty.new()
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = marge * 0.7
	s.content_margin_bottom = marge * 0.7
	return s


static func papier(marge: int = 26) -> StyleBox:
	if _papier == null and ResourceLoader.exists("res://assets/interface/papier.png"):
		_papier = load("res://assets/interface/papier.png")
	if _papier == null:
		return boite(PAPIER, OR, 2, 8, marge)
	var s := StyleBoxTexture.new()
	s.texture = _papier
	s.set_texture_margin_all(12)
	s.axis_stretch_horizontal = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.axis_stretch_vertical = StyleBoxTexture.AXIS_STRETCH_MODE_TILE
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = marge * 0.7
	s.content_margin_bottom = marge * 0.7
	return s


## 0.10a23 (audit d'ergonomie) : tailles pour le doigt et pour l'œil. Sur la tablette, une unité vaut 0,122 mm :
## un bouton ordinaire fait 7,6 mm de haut, un bouton d'action 8,6 mm ; aucun texte sous 16 unités (2 mm).
const HAUT_BOUTON := 62.0
const HAUT_FORT := 70.0
const PLANCHER_TEXTE := 16
static var echelle_texte := 1.0      # « Grand texte » (réglages) : 1,15


## Une case à cocher de 30 unités (3,7 mm), dessinée : celle de Godot en fait 16.
static func _case(cochee: bool, force: float) -> ImageTexture:
	var n := 30
	var im := Image.create(n, n, false, Image.FORMAT_RGBA8)
	im.fill(Color(BARRE, force))
	im.fill_rect(Rect2i(2, 2, n - 4, n - 4), Color(VERT if cochee else Color("fffcf5"), force))
	if cochee:
		for i in 60:                       # la coche : deux traits épais
			var k := i / 59.0
			var p := Vector2(7, 15).lerp(Vector2(13, 21), k / 0.35) if k < 0.35 else Vector2(13, 21).lerp(Vector2(23, 9), (k - 0.35) / 0.65)
			im.fill_rect(Rect2i(int(p.x) - 1, int(p.y) - 1, 3, 3), PAPIER_CLAIR)
	return ImageTexture.create_from_image(im)


static func corps(taille: int, plancher: int = PLANCHER_TEXTE) -> int:
	return int(round(maxi(taille, plancher) * echelle_texte))


static func theme() -> Theme:
	var t := Theme.new()
	t.default_font = police("SourceSans3", 500)
	t.default_font_size = corps(17)
	t.set_color("font_color", "Label", ENCRE)
	t.set_color("default_color", "RichTextLabel", ENCRE)
	t.set_font("normal_font", "RichTextLabel", police("SourceSans3", 450))
	t.set_font("bold_font", "RichTextLabel", police("SourceSans3", 700))
	# 0.16a4 : l'italique sortait à la graisse la plus maigre du fichier (200) : gris pâle sur le papier, illisible
	t.set_font("italics_font", "RichTextLabel", police("SourceSans3-Italic", 480))
	t.set_font_size("normal_font_size", "RichTextLabel", corps(17))
	t.set_font_size("bold_font_size", "RichTextLabel", corps(17))
	t.set_font_size("italics_font_size", "RichTextLabel", corps(17))

	t.set_stylebox("panel", "PanelContainer", boite(PAPIER))
	t.set_stylebox("panel", "Panel", boite(PAPIER))

	var b_normal := boite(PAPIER_CLAIR, BORD, 1, 4, 12)
	var b_hover := boite(Color("fbf6ea"), OR, 1, 4, 12)
	var b_press := boite(PAPIER_FONCE, OR, 2, 4, 12)
	var b_dis := boite(Color("e9e2d3"), Color("cfc4ad"), 1, 4, 12)
	var b_focus := boite(Color(0, 0, 0, 0), OR, 2, 4, 12)
	for cls in ["Button", "OptionButton", "MenuButton"]:
		t.set_stylebox("normal", cls, b_normal)
		t.set_stylebox("hover", cls, b_hover)
		t.set_stylebox("pressed", cls, b_press)
		t.set_stylebox("hover_pressed", cls, b_press)
		t.set_stylebox("disabled", cls, b_dis)
		t.set_stylebox("focus", cls, b_focus)
		t.set_color("font_color", cls, ENCRE)
		t.set_color("font_hover_color", cls, ENCRE)
		t.set_color("font_pressed_color", cls, ENCRE)
		t.set_color("font_focus_color", cls, ENCRE)
		t.set_color("font_hover_pressed_color", cls, ENCRE)
		t.set_color("font_disabled_color", cls, Color("a39886"))
		t.set_font("font", cls, police("SourceSans3", 600))
	# menus déroulants : la hauteur d'un bouton, et des lignes de liste que le doigt sépare
	for etat in ["normal", "hover", "pressed", "hover_pressed", "disabled", "focus"]:
		var haut: StyleBoxFlat = t.get_stylebox(etat, "OptionButton").duplicate()
		haut.content_margin_top = 18
		haut.content_margin_bottom = 18
		t.set_stylebox(etat, "OptionButton", haut)
		t.set_stylebox(etat, "MenuButton", haut)
	t.set_constant("v_separation", "PopupMenu", 30)
	t.set_font_size("font_size", "PopupMenu", corps(19))
	t.set_color("font_color", "CheckBox", ENCRE)
	for x in [["unchecked", false, 1.0], ["checked", true, 1.0], ["unchecked_disabled", false, 0.45], ["checked_disabled", true, 0.45]]:
		t.set_icon(x[0], "CheckBox", _case(x[1], x[2]))
	t.set_constant("h_separation", "CheckBox", 12)
	t.set_color("font_hover_color", "CheckBox", ENCRE)
	t.set_color("font_pressed_color", "CheckBox", ENCRE)
	t.set_color("font_hover_pressed_color", "CheckBox", ENCRE)
	t.set_color("font_disabled_color", "CheckBox", Color("a39886"))
	t.set_color("font_color", "CheckButton", ENCRE)
	var vide := StyleBoxEmpty.new()
	vide.content_margin_top = 19          # une case à cocher : 61 unités de haut au lieu de 25
	vide.content_margin_bottom = 19
	for cls in ["CheckBox", "CheckButton"]:
		t.set_stylebox("normal", cls, vide)
		t.set_stylebox("hover", cls, vide)
		t.set_stylebox("pressed", cls, vide)
		t.set_stylebox("hover_pressed", cls, vide)
		t.set_stylebox("focus", cls, vide)
		t.set_stylebox("disabled", cls, vide)

	var champ := boite(Color("fffcf5"), BORD, 1, 3, 8)
	var champ_actif := boite(Color("fffcf5"), OR, 2, 3, 8)
	for c in [champ, champ_actif]:
		c.content_margin_top = 19
		c.content_margin_bottom = 19
	t.set_stylebox("normal", "LineEdit", champ)
	t.set_stylebox("focus", "LineEdit", champ_actif)
	t.set_color("font_color", "LineEdit", ENCRE)
	t.set_color("caret_color", "LineEdit", ENCRE)
	t.set_color("selection_color", "LineEdit", Color(OR, 0.35))

	t.set_stylebox("panel", "PopupMenu", boite(PAPIER_CLAIR))
	t.set_color("font_color", "PopupMenu", ENCRE)
	t.set_color("font_hover_color", "PopupMenu", ENCRE)
	t.set_stylebox("hover", "PopupMenu", boite(PAPIER_FONCE, PAPIER_FONCE, 0, 2, 4))
	t.set_stylebox("panel", "TooltipPanel", boite(Color("fffaf0"), ENCRE_DOUCE, 1, 3, 8))
	t.set_color("font_color", "TooltipLabel", ENCRE)
	t.set_font_size("font_size", "TooltipLabel", corps(17))

	var barre_fond := boite(Color("ddd2bb"), Color("c7b998"), 1, 3, 0)
	var barre_plein := boite(VERT, VERT, 0, 3, 0)
	t.set_stylebox("background", "ProgressBar", barre_fond)
	t.set_stylebox("fill", "ProgressBar", barre_plein)
	t.set_color("font_color", "ProgressBar", ENCRE)

	t.set_stylebox("slider", "HSlider", boite(Color("ddd2bb"), Color("c7b998"), 1, 3, 3))
	t.set_stylebox("grabber_area", "HSlider", boite(OR, OR, 0, 3, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", boite(OR, OR, 0, 3, 3))

	t.set_stylebox("panel", "TabContainer", boite(PAPIER))
	t.set_stylebox("tab_selected", "TabContainer", boite(PAPIER, BORD, 1, 3, 10))
	t.set_stylebox("tab_unselected", "TabContainer", boite(PAPIER_FONCE, BORD, 1, 3, 10))
	t.set_stylebox("tab_hovered", "TabContainer", boite(PAPIER_CLAIR, OR, 1, 3, 10))
	t.set_color("font_selected_color", "TabContainer", ENCRE)
	t.set_color("font_unselected_color", "TabContainer", ENCRE_DOUCE)
	t.set_color("font_hovered_color", "TabContainer", ENCRE)

	t.set_stylebox("panel", "ScrollContainer", StyleBoxEmpty.new())
	# 0.16a4 : la barre de défilement laisse un blanc à sa gauche : les montants alignés à droite ne la touchent plus
	for x in [["scroll", Color("d3c7ad")], ["scroll_focus", Color("d3c7ad")], ["grabber", Color("8d8069")], ["grabber_highlight", Color("776a55")], ["grabber_pressed", BARRE]]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = x[1]
		sb.set_corner_radius_all(4)
		sb.content_margin_left = 11
		sb.content_margin_right = 11
		sb.expand_margin_left = -13
		sb.expand_margin_right = 0
		t.set_stylebox(x[0], "VScrollBar", sb)
	t.set_constant("separation", "VBoxContainer", 8)
	t.set_constant("separation", "HBoxContainer", 8)
	t.set_constant("h_separation", "GridContainer", 14)
	t.set_constant("v_separation", "GridContainer", 5)
	t.set_color("color", "HSeparator", BORD)
	return t
