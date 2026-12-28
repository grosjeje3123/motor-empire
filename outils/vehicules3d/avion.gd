# 0.16a3 : trois avions pour le meeting aérien et le 14 Juillet, modélisés ici puis rendus en 16 directions par
# rendre_vehicules.gd (rendre_avions.sh). Formes génériques d'époque, sans marque ni cocarde : un appareil d'école à hélice
# (1950), un chasseur à ailes en flèche (1955), un delta (1964). L'avant vers -X, en mètres.
#   godot --headless --path . -s res://outils/vehicules3d/avion.gd
extends SceneTree

var mats := {}
var racine: Node3D


func _initialize() -> void:
	for nom in ["helice", "fleche", "delta"]:
		racine = Node3D.new()
		racine.name = "Avion"
		root.add_child(racine)
		call("_" + nom)
		var doc := GLTFDocument.new()
		var etat := GLTFState.new()
		doc.append_from_scene(racine, etat)
		print("avion_", nom, " ", error_string(doc.write_to_filesystem(etat, ProjectSettings.globalize_path("res://outils/vehicules3d/modeles/avion_%s.glb" % nom))))
		racine.free()
	quit()


func _mat(nom: String, c: Color, rug := 0.5, metal := 0.0) -> StandardMaterial3D:
	if not mats.has(nom):
		var m := StandardMaterial3D.new()
		m.resource_name = nom
		m.albedo_color = c
		m.roughness = rug
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats[nom] = m
	return mats[nom]


func _alu() -> Material: return _mat("Aluminium", Color("c3c7ca"), 0.42, 0.45)
func _sombre() -> Material: return _mat("Aluminium sombre", Color("8b9094"), 0.5, 0.4)
func _rouge() -> Material: return _mat("Rouge", Color("a8332a"), 0.55)
func _jaune() -> Material: return _mat("Jaune", Color("d3a93a"), 0.55)
func _bleu() -> Material: return _mat("Bleu", Color("253a63"), 0.5, 0.15)
func _blanc() -> Material: return _mat("Blanc", Color("e8e4da"), 0.5)
func _noir() -> Material: return _mat("Noir", Color("23231f"), 0.8)
func _verriere() -> Material: return _mat("Verrière", Color("33434f"), 0.12, 0.35)


func _ajouter(m: Mesh, mat: Material) -> void:
	var n := MeshInstance3D.new()
	m.surface_set_material(0, mat)
	n.mesh = m
	racine.add_child(n)
	n.owner = racine


## Un fuseau : anneaux [x, demi-largeur, demi-hauteur, hauteur du centre].
func _fuseau(an: Array, mat: Material, cotes := 20) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var pt := func(a: Array, k: int) -> Vector3:
		var t := TAU * k / cotes
		return Vector3(a[0], a[3] + a[2] * sin(t), a[1] * cos(t))
	for i in range(1, an.size()):
		for k in cotes:
			var p := [pt.call(an[i - 1], k), pt.call(an[i], k), pt.call(an[i], k + 1), pt.call(an[i - 1], k + 1)]
			for q in [0, 1, 2, 0, 2, 3]:
				st.add_vertex(p[q])
	st.generate_normals()
	_ajouter(st.commit(), mat)


## Une surface portante : contour [x, z] à plat (ou [x, y] si debout), d'épaisseur e, au niveau h ; miroir : l'autre aile.
func _voilure(contour: Array, e: float, h: float, mat: Material, debout := false, miroir := true, diedre := 0.0) -> void:
	for cote in ([1.0, -1.0] if miroir else [1.0]):
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_smooth_group(-1)
		var p := func(c: Vector2, dessus: float) -> Vector3:
			if debout:
				return Vector3(c.x, c.y, dessus * e / 2.0)
			return Vector3(c.x, h + dessus * e / 2.0 + absf(c.y) * diedre, c.y * cote)
		var n := contour.size()
		for d in [1.0, -1.0]:
			for k in range(1, n - 1):
				for q in ([0, k, k + 1] if d * cote > 0.0 else [0, k + 1, k]):
					st.add_vertex(p.call(contour[q], d))
		for k in n:
			var a: Vector2 = contour[k]
			var b: Vector2 = contour[(k + 1) % n]
			for q in [[a, 1.0], [a, -1.0], [b, -1.0], [a, 1.0], [b, -1.0], [b, 1.0]]:
				st.add_vertex(p.call(q[0], q[1]))
		st.generate_normals()
		_ajouter(st.commit(), mat)


func _helice() -> void:
	# moteur en étoile, long cockpit vitré, ailes droites à bouts arrondis jaunes
	_fuseau([[-4.2, 0.25, 0.25, 0.0], [-4.1, 0.66, 0.66, 0.0], [-3.7, 0.72, 0.72, 0.0], [-3.1, 0.70, 0.72, 0.0]], _rouge())
	_fuseau([[-3.1, 0.68, 0.70, 0.0], [-1.6, 0.62, 0.72, 0.02], [0.4, 0.55, 0.66, 0.05], [2.4, 0.34, 0.42, 0.10], [4.4, 0.10, 0.16, 0.18], [4.6, 0.02, 0.04, 0.18]], _alu())
	_fuseau([[-1.9, 0.05, 0.05, 0.62], [-1.4, 0.36, 0.42, 0.68], [0.6, 0.36, 0.44, 0.66], [1.5, 0.08, 0.08, 0.56]], _verriere(), 14)
	_fuseau([[-4.55, 0.02, 0.02, 0.0], [-4.35, 0.17, 0.17, 0.0], [-4.15, 0.22, 0.22, 0.0]], _rouge(), 12)
	_voilure([Vector2(-2.0, 0.3), Vector2(-1.35, 5.2), Vector2(0.05, 5.2), Vector2(0.55, 0.3)], 0.20, -0.36, _alu(), false, true, 0.07)
	_voilure([Vector2(-1.35, 5.2), Vector2(-1.05, 6.25), Vector2(-0.35, 6.45), Vector2(0.05, 5.2)], 0.17, -0.36, _rouge(), false, true, 0.07)
	_voilure([Vector2(3.0, 0.1), Vector2(3.35, 1.9), Vector2(4.2, 1.9), Vector2(4.4, 0.1)], 0.10, 0.25, _alu())
	_voilure([Vector2(2.9, 0.3), Vector2(3.6, 1.65), Vector2(4.5, 1.65), Vector2(4.6, 0.1)], 0.10, 0.0, _alu(), true, false)
	var m := CylinderMesh.new()                    # le disque de l'hélice qui tourne
	m.top_radius = 1.35
	m.bottom_radius = 1.35
	m.height = 0.02
	var n := MeshInstance3D.new()
	var d := StandardMaterial3D.new()
	d.resource_name = "Hélice"
	d.albedo_color = Color(0.35, 0.33, 0.30, 0.22)
	d.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = d
	n.mesh = m
	n.position = Vector3(-4.3, 0, 0)
	n.rotation_degrees = Vector3(0, 0, 90)
	racine.add_child(n)
	n.owner = racine


func _fleche() -> void:
	_fuseau([[-5.9, 0.42, 0.44, 0.0], [-5.6, 0.52, 0.55, 0.0], [-4.0, 0.66, 0.74, 0.0], [-1.0, 0.76, 0.84, 0.02], [2.0, 0.72, 0.78, 0.03], [4.6, 0.50, 0.54, 0.05], [5.4, 0.42, 0.44, 0.05]], _alu())
	_fuseau([[-5.92, 0.40, 0.42, 0.0], [-5.4, 0.05, 0.05, 0.0]], _noir())
	_fuseau([[5.41, 0.38, 0.40, 0.05], [5.0, 0.05, 0.05, 0.05]], _noir())
	_fuseau([[-4.1, 0.05, 0.05, 0.62], [-3.5, 0.36, 0.42, 0.72], [-2.4, 0.36, 0.42, 0.76], [-0.6, 0.10, 0.12, 0.74]], _verriere(), 14)
	_voilure([Vector2(-2.0, 0.5), Vector2(1.7, 5.4), Vector2(2.9, 5.4), Vector2(1.3, 0.5)], 0.20, -0.18, _alu(), false, true, 0.02)
	_voilure([Vector2(1.7, 5.4), Vector2(2.0, 5.75), Vector2(3.0, 5.75), Vector2(2.9, 5.4)], 0.16, -0.18, _alu(), false, true, 0.02)
	_voilure([Vector2(3.9, 0.2), Vector2(5.2, 2.0), Vector2(6.0, 2.0), Vector2(5.3, 0.2)], 0.11, 0.95, _alu())
	_voilure([Vector2(2.6, 0.5), Vector2(4.9, 2.6), Vector2(6.1, 2.6), Vector2(5.3, 0.4)], 0.13, 0.0, _alu(), true, false)


func _delta() -> void:
	_fuseau([[-7.4, 0.02, 0.02, 0.0], [-6.4, 0.26, 0.27, 0.0], [-4.6, 0.52, 0.56, 0.02], [-2.6, 0.66, 0.74, 0.05], [1.0, 0.74, 0.78, 0.05], [4.6, 0.66, 0.66, 0.05], [6.2, 0.55, 0.55, 0.05]], _bleu())
	_fuseau([[-7.42, 0.02, 0.02, 0.0], [-6.5, 0.255, 0.265, 0.0]], _noir())
	_fuseau([[6.21, 0.5, 0.5, 0.05], [5.8, 0.05, 0.05, 0.05]], _noir())
	_fuseau([[-5.0, 0.04, 0.04, 0.5], [-4.3, 0.32, 0.36, 0.60], [-3.2, 0.32, 0.38, 0.66], [-1.6, 0.10, 0.10, 0.70]], _verriere(), 14)
	for z in [0.78, -0.78]:                         # les entrées d'air
		var b := BoxMesh.new()
		b.size = Vector3(1.9, 0.52, 0.24)
		b.material = _bleu()
		var n := MeshInstance3D.new()
		n.mesh = b
		n.position = Vector3(-1.5, 0.05, z)
		racine.add_child(n)
		n.owner = racine
	_voilure([Vector2(-1.6, 0.6), Vector2(4.6, 4.2), Vector2(5.2, 4.2), Vector2(5.0, 0.6)], 0.16, -0.28, _bleu())
	_voilure([Vector2(3.7, 3.68), Vector2(4.6, 4.2), Vector2(5.2, 4.2), Vector2(5.17, 3.68)], 0.17, -0.28, _bleu())
	_voilure([Vector2(1.6, 0.6), Vector2(4.8, 2.9), Vector2(6.0, 2.9), Vector2(6.0, 0.5)], 0.13, 0.0, _bleu(), true, false)
