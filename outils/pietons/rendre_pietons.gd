# Rendu des piétons : petites silhouettes 3D des années 1950 (manteaux, chapeaux, cabas), animées en marche,
# photographiées par une caméra orthographique à l'angle exact de la carte (sin(élévation) = 0,63, azimut 45°),
# lumière venant du haut à gauche de l'écran. Une planche par silhouette : 8 directions × 8 images.
#
#   xvfb-run godot --path . --rendering-driver opengl3 -s res://outils/pietons/rendre_pietons.gd
extends SceneTree

const K := 0.63
const IMAGES := 8
const CASE := Vector2i(64, 96)
const PIED := Vector2(32, 86)          # point de contact au sol dans chaque case
const PX_PAR_M := 40.0
const SORTIE := "res://assets/pietons/"

# silhouette : [nom, taille (m), manteau, pantalon/jupe, chapeau ("feutre", "beret", "casquette", "foulard", ""),
#               couleur du chapeau, jupe ?, cabas ?]
const SILHOUETTES := [
	["homme_gris", 1.76, Color("6d6a66"), Color("3e3c3a"), "feutre", Color("3a3530"), false, false],
	["homme_beret", 1.70, Color("2f3a52"), Color("2c2e36"), "beret", Color("1e2230"), false, false],
	["ouvrier", 1.72, Color("3d5a80"), Color("34507a"), "casquette", Color("4a4440"), false, false],
	["femme_rouge", 1.62, Color("9c3a32"), Color("3a3634"), "foulard", Color("d8c8a0"), true, true],
	["femme_beige", 1.64, Color("b9a888"), Color("4a4038"), "feutre", Color("6a4a3a"), true, false],
	["femme_verte", 1.60, Color("4f6a4a"), Color("4f6a4a"), "", Color.BLACK, true, true],
	["enfant", 1.25, Color("b8863a"), Color("3a4a6a"), "", Color.BLACK, false, false],
	["homme_brun", 1.78, Color("6a4a32"), Color("3a3230"), "feutre", Color("2a2420"), false, false],
]

var vue: SubViewport
var pivot: Node3D


func _initialize() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SORTIE))
	vue = SubViewport.new()
	vue.size = CASE
	vue.transparent_bg = true
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_4X
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	var e := asin(K)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CASE.y / PX_PAR_M          # hauteur visible en mètres
	# u = axe X, v = axe Z ; la caméra regarde depuis (+u, +v) en plongée : +u descend à droite, +v à gauche
	var vers := Vector3(-cos(e) / sqrt(2.0), -sin(e), -cos(e) / sqrt(2.0))
	var base := Basis.looking_at(vers, Vector3.UP)
	cam.transform = Transform3D(base, -vers * 20.0)
	vue.add_child(cam)
	# décaler pour que le pied tombe sur PIED : on déplace la caméra dans le plan de l'écran
	var droite := base.x
	var haut := base.y
	var dx := (PIED.x - CASE.x / 2.0) / PX_PAR_M
	var dy := (PIED.y - CASE.y / 2.0) / PX_PAR_M
	cam.position += -droite * dx + haut * dy
	var soleil := DirectionalLight3D.new()
	# du haut à gauche de l'écran : depuis -u (gauche-haut) et un peu +v, en hauteur
	soleil.transform = Transform3D(Basis.looking_at(-Vector3(-1.0, 2.2, 0.4).normalized(), Vector3.UP), Vector3(-1.0, 2.2, 0.4))
	soleil.light_energy = 1.15
	vue.add_child(soleil)
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c8c4bc")
	env.ambient_light_energy = 0.55
	var we := WorldEnvironment.new()
	we.environment = env
	vue.add_child(we)
	pivot = Node3D.new()
	vue.add_child(pivot)
	_tout_rendre.call_deferred()


func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.85
	return m


func _piece(mesh: Mesh, c: Color, pos: Vector3, parent: Node3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c)
	mi.position = pos
	parent.add_child(mi)
	return mi


## Construit la silhouette ; rend [jambe gauche, jambe droite, bras gauche, bras droit, corps].
func _construire(s: Array) -> Array:
	for n in pivot.get_children():
		n.free()
	var h: float = s[1]
	var f := h / 1.75
	var peau := Color("d9b49a")
	var corps := Node3D.new()
	pivot.add_child(corps)
	var hanche := 0.92 * f
	var jambes := []
	for cote in [-1.0, 1.0]:
		var j := Node3D.new()
		j.position = Vector3(0, hanche, 0.09 * f * cote)
		corps.add_child(j)
		var cap := CapsuleMesh.new()
		cap.radius = 0.065 * f
		cap.height = 0.86 * f
		_piece(cap, s[3], Vector3(0, -0.43 * f, 0), j)
		var chaussure := BoxMesh.new()
		chaussure.size = Vector3(0.24, 0.08, 0.11) * f
		_piece(chaussure, Color("231e1a"), Vector3(0.05 * f, -0.86 * f, 0), j)
		jambes.append(j)
	# manteau (tronc), jupe éventuelle
	var tronc := CylinderMesh.new()
	tronc.top_radius = 0.17 * f
	tronc.bottom_radius = 0.21 * f if not s[6] else 0.27 * f
	tronc.height = (0.62 if not s[6] else 0.78) * f
	var y_tronc := hanche + 0.26 * f - (0.08 * f if s[6] else 0.0)
	var t := _piece(tronc, s[2], Vector3(0, y_tronc, 0), corps)
	t.scale = Vector3(0.75, 1, 1.15)
	var epaules := SphereMesh.new()
	epaules.radius = 0.2 * f
	epaules.height = 0.22 * f
	var ep := _piece(epaules, s[2], Vector3(0, hanche + 0.56 * f, 0), corps)
	ep.scale = Vector3(0.8, 1, 1.15)
	var cou := CylinderMesh.new()
	cou.top_radius = 0.05 * f
	cou.bottom_radius = 0.06 * f
	cou.height = 0.08 * f
	_piece(cou, peau, Vector3(0, hanche + 0.66 * f, 0), corps)
	var tete := SphereMesh.new()
	tete.radius = 0.11 * f
	tete.height = 0.24 * f
	_piece(tete, peau, Vector3(0, hanche + 0.79 * f, 0), corps)
	# cheveux à l'arrière du crâne (donne le sens du regard)
	var cheveux := SphereMesh.new()
	cheveux.radius = 0.115 * f
	cheveux.height = 0.25 * f
	_piece(cheveux, Color("4a3628") if s[1] > 1.3 else Color("8a6a3a"), Vector3(-0.025 * f, hanche + 0.805 * f, 0), corps)
	match s[4]:
		"feutre":
			var bord := CylinderMesh.new()
			bord.top_radius = 0.17 * f
			bord.bottom_radius = 0.17 * f
			bord.height = 0.02 * f
			_piece(bord, s[5], Vector3(0, hanche + 0.87 * f, 0), corps)
			var calotte := CylinderMesh.new()
			calotte.top_radius = 0.09 * f
			calotte.bottom_radius = 0.11 * f
			calotte.height = 0.1 * f
			_piece(calotte, s[5], Vector3(0, hanche + 0.92 * f, 0), corps)
		"beret":
			var b := SphereMesh.new()
			b.radius = 0.13 * f
			b.height = 0.07 * f
			_piece(b, s[5], Vector3(0, hanche + 0.88 * f, 0), corps)
		"casquette":
			var c := SphereMesh.new()
			c.radius = 0.12 * f
			c.height = 0.1 * f
			_piece(c, s[5], Vector3(0, hanche + 0.87 * f, 0), corps)
			var visiere := BoxMesh.new()
			visiere.size = Vector3(0.1, 0.015, 0.16) * f
			_piece(visiere, s[5], Vector3(0.11 * f, hanche + 0.85 * f, 0), corps)
		"foulard":
			var fo := SphereMesh.new()
			fo.radius = 0.125 * f
			fo.height = 0.2 * f
			_piece(fo, s[5], Vector3(-0.01 * f, hanche + 0.81 * f, 0), corps)
	var bras := []
	for cote in [-1.0, 1.0]:
		var b := Node3D.new()
		b.position = Vector3(0, hanche + 0.56 * f, 0.22 * f * cote)
		corps.add_child(b)
		var cap := CapsuleMesh.new()
		cap.radius = 0.05 * f
		cap.height = 0.62 * f
		_piece(cap, s[2], Vector3(0, -0.3 * f, 0), b)
		var main := SphereMesh.new()
		main.radius = 0.045 * f
		main.height = 0.09 * f
		_piece(main, peau, Vector3(0, -0.62 * f, 0), b)
		if s[7] and cote > 0:
			var cabas := BoxMesh.new()
			cabas.size = Vector3(0.22, 0.24, 0.1) * f
			_piece(cabas, Color("7a5a3a"), Vector3(0, -0.78 * f, 0.04 * f), b)
		bras.append(b)
	return [jambes[0], jambes[1], bras[0], bras[1], corps]


func _tout_rendre() -> void:
	for s in SILHOUETTES:
		var parts := _construire(s)
		var planche := Image.create(CASE.x * IMAGES, CASE.y * 8, false, Image.FORMAT_RGBA8)
		for d in 8:
			# direction de marche : d = 0 → +u (vers le bas à droite de l'écran), puis par pas de 45° (sens +u → +v)
			pivot.rotation.y = -d * PI / 4.0
			for k in IMAGES:
				var ph := k * TAU / IMAGES
				var a := sin(ph) * 0.32
				parts[0].rotation.z = a
				parts[1].rotation.z = -a
				parts[2].rotation.z = -a * 0.7
				parts[3].rotation.z = a * 0.7
				parts[4].position.y = absf(cos(ph)) * 0.025
				await process_frame
				await RenderingServer.frame_post_draw
				var img := vue.get_texture().get_image()
				img.convert(Image.FORMAT_RGBA8)
				planche.blit_rect(img, Rect2i(Vector2i.ZERO, CASE), Vector2i(k * CASE.x, d * CASE.y))
		planche.save_png(ProjectSettings.globalize_path(SORTIE + s[0] + ".png"))
		print("piéton ", s[0])
	quit()
