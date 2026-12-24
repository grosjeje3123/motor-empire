# 0.11a4 : la ville à deux échelles. De près, chaque dessin garde son image. Dès que la vue recule assez pour que les
# images soient réduites de moitié, tous les dessins fixes (bâtiments, arbres, îlots) prennent leur copie dans un atlas
# commun (assets/atlas/loin.png, outils/atlas/generer.py), avec une seule matière : la carte graphique les dessine par
# paquets au lieu d'un appel par dessin. Le tri en profondeur ne change pas, et rien n'est à recuire quand la ville
# bouge. Une teinte portée par le nœud (modulate, self_modulate) empêche le regroupement : elle passe dans la commande
# de dessin, pour la même image à l'écran. Les nœuds gardent leur texture et leur matière : seul ce qu'on envoie au serveur de rendu change.
extends RefCounted

const ENTREE := 0.46                # zoom à l'écran (pixels réels) sous lequel on passe à l'atlas…
const SORTIE := 0.50                # … et au-dessus duquel on revient aux images : pas de va-et-vient au seuil

var loin := false
var materiau: ShaderMaterial        # la matière des arbres (jeu/saisons.gd), qui sait aussi rendre un bâtiment
var connues: Array = []              # les matières qu'elle peut remplacer (neige des toits, feuillages) ; les autres restent
var economie := false
var _objets: Node2D
var _atlas: Texture2D
var _places := {}
var _echelle := 0.5
var _limite := 1.0
var _limite_nu := 2.0


func _init(objets: Node2D) -> void:
	_objets = objets
	if not ResourceLoader.exists("res://assets/atlas/loin.png") or not FileAccess.file_exists("res://assets/atlas/loin.json"):
		return
	_atlas = load("res://assets/atlas/loin.png")
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/atlas/loin.json"))
	_places = d["places"]
	_echelle = float(d["echelle"])
	_limite = float(d["limite"]) / float(d["hauteur"])
	_limite_nu = float(d.get("limite_nu", d["hauteur"] * 2)) / float(d["hauteur"])
	objets.child_entered_tree.connect(_suivre)


func _suivre(n: Node) -> void:
	if n is Sprite2D and not n.draw.is_connected(_dessiner.bind(n)):
		n.draw.connect(_dessiner.bind(n))
		if loin:
			_matiere.call_deferred(n)


## À chaque changement de zoom : `z` est le zoom en pixels réels de l'écran.
func regler(z: float) -> void:
	if _atlas == null:
		return
	var veut := z < (SORTIE if loin else ENTREE)
	if veut == loin:
		return
	loin = veut
	matieres()


## À rappeler quand les saisons ou le mode économie changent les matières des dessins.
func matieres() -> void:
	if _atlas == null:
		return
	if materiau != null:
		materiau.set_shader_parameter("limite", _limite if loin else 1.0)
		materiau.set_shader_parameter("limite_nu", _limite_nu if loin else 2.0)
		materiau.set_shader_parameter("epaisseur", 42.0 * (_echelle if loin else 1.0))
	for n in _objets.get_children():
		if n is Sprite2D:
			_matiere(n)


func _matiere(n) -> void:
	if not is_instance_valid(n) or n.texture == null or not _places.has(n.get_meta("image_loin", n.texture.resource_path)):
		return
	if not n.has_meta("decor") and n.material != null and not n.has_meta("lueur"):
		return                          # passants et mobilier (0.11a6) : seulement ceux qui n'ont pas de matière à eux
	n.queue_redraw()                    # la teinte des arbres a pu changer avec la saison ou le mode économie
	var m: Material = n.material
	if loin and not economie and materiau != null and not n.region_enabled and (m == null or m in connues or n.has_meta("lueur")):
		m = materiau
	RenderingServer.canvas_item_set_material(n.get_canvas_item(), m.get_rid() if m != null else RID())


## Après le dessin ordinaire d'un sprite : de loin, on le remplace par sa copie de l'atlas (mêmes bords à l'écran).
func _dessiner(n: Sprite2D) -> void:
	var ci := n.get_canvas_item()
	# 0.13a1 : un bâtiment à antenne (jeu/antennes.gd) est dessiné de loin par son image sans antenne, décalée d'autant
	var p = _places.get(n.get_meta("image_loin", n.texture.resource_path)) if loin and n.texture != null and not n.region_enabled else null
	if p == null:
		if n.has_meta("teinte_passee"):                # de retour près : le nœud reprend sa teinte
			n.remove_meta("teinte_passee")
			RenderingServer.canvas_item_set_self_modulate(ci, n.self_modulate)
			RenderingServer.canvas_item_set_modulate(ci, n.modulate)
		return
	var teinte := Color.WHITE
	if n.has_meta("decor"):
		teinte = n.modulate * n.self_modulate
		n.set_meta("teinte_passee", true)
		RenderingServer.canvas_item_set_self_modulate(ci, Color.WHITE)
		RenderingServer.canvas_item_set_modulate(ci, Color.WHITE)
	# une planche d'images (les passants : 8 × 8 poses) : on prend la case de la pose en cours
	var t := Vector2(p[2], p[3]) / Vector2(n.hframes, n.vframes)
	var case := Vector2(n.frame % n.hframes, n.frame / n.hframes) * t
	var coin: Vector2 = n.offset + n.get_meta("decalage_loin", Vector2.ZERO) - (t / 2.0 if n.centered else Vector2.ZERO)
	RenderingServer.canvas_item_clear(ci)
	RenderingServer.canvas_item_add_texture_rect_region(ci, Rect2(coin, Vector2(-t.x if n.flip_h else t.x, -t.y if n.flip_v else t.y)),
			_atlas.get_rid(), Rect2(Vector2(p[0], p[1]) + case * _echelle, t * _echelle), teinte, false, true)
