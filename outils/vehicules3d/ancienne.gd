# Modèles 3D de deux voitures d'avant-guerre (0.13a1), celles qui roulent encore en 1950 et que la décennie fait
# disparaître : une berline à ailes séparées et marchepieds (dans l'esprit des tractions de 1938) et une petite
# populaire à deux portes. Construites ici — une caisse profilée par sections, des ailes, un capot, une calandre
# droite — exportées en .glb, puis rendues en 16 directions par rendre_vehicules.gd comme les autres voitures
# (voir rendre_anciennes.sh). L'avant vers -X, en mètres.
#   godot --headless --path . -s res://outils/vehicules3d/ancienne.gd
extends SceneTree

var mats := {}
var racine: Node3D

## [nom, échelle en longueur, échelle en largeur, échelle en hauteur, quatre portes]
const MODELES := [["berline", 1.0, 1.0, 1.0, true], ["populaire", 0.80, 0.88, 0.94, false]]


func _initialize() -> void:
	for m in MODELES:
		racine = Node3D.new()
		racine.name = "Ancienne"
		root.add_child(racine)
		_voiture(m[1], m[2], m[3], m[4])
		var doc := GLTFDocument.new()
		var etat := GLTFState.new()
		doc.append_from_scene(racine, etat)
		var err := doc.write_to_filesystem(etat, ProjectSettings.globalize_path("res://outils/vehicules3d/modeles/ancienne_%s.glb" % m[0]))
		print("ancienne_", m[0], " ", error_string(err))
		racine.free()
	quit()


func _mat(nom: String, c: Color, rug := 0.7, metal := 0.0) -> StandardMaterial3D:
	if not mats.has(nom):
		var m := StandardMaterial3D.new()
		m.resource_name = nom
		m.albedo_color = c
		m.roughness = rug
		m.metallic = metal
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		mats[nom] = m
	return mats[nom]


func _tole() -> Material: return _mat("Tôle", Color("1f4f36"), 0.38, 0.25)
func _noir() -> Material: return _mat("Pneu", Color("242321"), 0.95)
func _chrome() -> Material: return _mat("Chrome", Color("c9ccce"), 0.25, 0.85)
func _vitre() -> Material: return _mat("Vitrage", Color("26303a"), 0.15, 0.3)
func _jante() -> Material: return _mat("Jante", Color("d8cfb4"), 0.55, 0.1)
func _dessous() -> Material: return _mat("Dessous", Color("1d1c1b"), 0.9)
func _phare() -> Material: return _mat("Verre des phares", Color("efe9c8"), 0.2, 0.1)


func _pose(m: Mesh, mat: Material, p: Vector3, rot := Vector3.ZERO, ech := Vector3.ONE) -> void:
	var n := MeshInstance3D.new()
	m.surface_set_material(0, mat) if m is ArrayMesh else m.set("material", mat)
	n.mesh = m
	n.position = p
	n.rotation_degrees = rot
	n.scale = ech
	racine.add_child(n)
	n.owner = racine


func _boite(t: Vector3, mat: Material, p: Vector3, rot := Vector3.ZERO) -> void:
	var m := BoxMesh.new()
	m.size = t
	_pose(m, mat, p, rot)


func _boule(p: Vector3, t: Vector3, mat: Material, rot := Vector3.ZERO) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 20
	m.rings = 10
	_pose(m, mat, p, rot, t)


func _disque(p: Vector3, r: float, l: float, mat: Material) -> void:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = l
	m.radial_segments = 20
	_pose(m, mat, p, Vector3(90, 0, 0))


## Une caisse profilée : des sections le long de X, chacune une « super-ellipse » (arrondie aux angles).
## sections : [x, demi-largeur, bas, haut, exposant] ; plus l'exposant est grand, plus la section est carrée.
func _profil(sections: Array, mat: Material) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(0)
	var k := 24
	var anneaux := []
	for s in sections:
		var a := PackedVector3Array()
		var yc: float = (s[2] + s[3]) / 2.0
		var ry: float = (s[3] - s[2]) / 2.0
		for i in k:
			var th := TAU * i / k
			var c := cos(th)
			var sn := sin(th)
			var e: float = 2.0 / s[4]
			a.append(Vector3(s[0], yc + ry * signf(sn) * pow(absf(sn), e), s[1] * signf(c) * pow(absf(c), e)))
		anneaux.append(a)
	for j in anneaux.size() - 1:
		for i in k:
			var i2 := (i + 1) % k
			var a: Vector3 = anneaux[j][i]
			var b: Vector3 = anneaux[j][i2]
			var c: Vector3 = anneaux[j + 1][i]
			var d: Vector3 = anneaux[j + 1][i2]
			for v in [a, c, b, b, c, d]:
				st.add_vertex(v)
	# les deux bouts, fermés en éventail
	for bout in [0, anneaux.size() - 1]:
		var centre := Vector3.ZERO
		for v in anneaux[bout]:
			centre += v
		centre /= k
		for i in k:
			var i2 := (i + 1) % k
			if bout == 0:
				for v in [centre, anneaux[bout][i], anneaux[bout][i2]]:
					st.add_vertex(v)
			else:
				for v in [centre, anneaux[bout][i2], anneaux[bout][i]]:
					st.add_vertex(v)
	st.generate_normals()
	var mesh := st.commit()
	_pose(mesh, mat, Vector3.ZERO)


func _roue(p: Vector3, r: float) -> void:
	_disque(p, r, 0.17, _noir())
	_disque(p, r * 0.66, 0.19, _jante())
	_disque(p, r * 0.3, 0.215, _chrome())


func _voiture(el: float, ew: float, eh: float, quatre_portes: bool) -> void:
	# la caisse : capot long et étroit, habitacle haut, arrière fuyant
	var s := []
	for x in [[-2.02, 0.24, 0.50, 0.88, 3.0], [-1.94, 0.30, 0.44, 0.97, 3.2], [-1.30, 0.40, 0.40, 1.02, 3.2], [-0.84, 0.56, 0.36, 1.06, 3.6],
			[-0.78, 0.62, 0.36, 1.10, 3.8], [-0.44, 0.66, 0.36, 1.50, 4.4], [0.30, 0.68, 0.36, 1.54, 4.4], [0.95, 0.67, 0.36, 1.50, 4.0],
			[1.50, 0.60, 0.38, 1.14, 3.0], [1.98, 0.46, 0.44, 0.84, 2.6], [2.10, 0.28, 0.52, 0.70, 2.2]]:
		s.append([x[0] * el, x[1] * ew, x[2], 0.36 + (x[3] - 0.36) * eh, x[4]])
	_profil(s, _tole())
	var av := -1.36 * el              # essieu avant
	var ar := 1.28 * el
	var voie := 0.70 * ew
	var r := 0.33 * (0.5 + 0.5 * eh)
	for cote in [-1.0, 1.0]:
		var z: float = cote * voie
		# ailes séparées, qui filent vers le marchepied
		_boule(Vector3(av + 0.02, r + 0.27, z), Vector3(0.96, 0.34, 0.30), _tole())
		_boule(Vector3(av + 0.56, r + 0.10, z), Vector3(0.86, 0.15, 0.27), _tole(), Vector3(0, 0, -20.0))
		_boule(Vector3(ar + 0.02, r + 0.25, z), Vector3(0.90, 0.34, 0.30), _tole())
		_boite(Vector3((ar - av) * 0.52, 0.04, 0.18), _dessous(), Vector3((av + ar) / 2.0 + 0.05, 0.27, z + cote * 0.02))
		_roue(Vector3(av, r, z + cote * 0.01), r)
		_roue(Vector3(ar, r, z + cote * 0.01), r)
		# phares posés entre l'aile et le capot
		_boule(Vector3(-1.72 * el, 0.80 * (0.6 + 0.4 * eh), cote * 0.42 * ew), Vector3(0.26, 0.21, 0.21), _chrome())
		_boule(Vector3(-1.80 * el, 0.80 * (0.6 + 0.4 * eh), cote * 0.42 * ew), Vector3(0.12, 0.18, 0.18), _phare())
		# vitres latérales
		var haut := 0.36 + (1.26 - 0.36) * eh
		var hv := 0.30 * eh
		var zv: float = cote * 0.672 * ew
		if quatre_portes:
			_boite(Vector3(0.56 * el, hv, 0.02), _vitre(), Vector3(-0.06 * el, haut, zv))
			_boite(Vector3(0.50 * el, hv, 0.02), _vitre(), Vector3(0.56 * el, haut, zv - cote * 0.006))
		else:
			_boite(Vector3(0.78 * el, hv, 0.02), _vitre(), Vector3(0.10 * el, haut, zv))
		# poignée
		_boite(Vector3(0.10, 0.02, 0.02), _chrome(), Vector3(0.24 * el, 0.36 + (0.98 - 0.36) * eh, cote * 0.69 * ew))
	# pare-brise en deux parties, lunette arrière
	var pb := Vector3(-0.615 * el, 0.36 + (1.30 - 0.36) * eh, 0.0)
	for cote in [-1.0, 1.0]:
		_boite(Vector3(0.02, 0.36 * eh, 0.52 * ew), _vitre(), pb + Vector3(0.0, 0.0, cote * 0.285 * ew), Vector3(0, 0, -40.0))
	_boite(Vector3(0.02, 0.20 * eh, 0.62 * ew), _vitre(), Vector3(1.225 * el, 0.36 + (1.30 - 0.36) * eh, 0.0), Vector3(0, 0, 61.0))
	# calandre droite, pare-chocs, roue de secours
	_boite(Vector3(0.04, 0.44, 0.40 * ew), _chrome(), Vector3(-2.035 * el, 0.70, 0.0), Vector3(0, 0, 8.0))
	_boite(Vector3(0.05, 0.07, 1.46 * ew), _chrome(), Vector3(-2.08 * el, 0.46, 0.0))
	_boite(Vector3(0.05, 0.07, 1.40 * ew), _chrome(), Vector3(2.13 * el, 0.46, 0.0))
	var secours := CylinderMesh.new()
	secours.top_radius = r * 0.9
	secours.bottom_radius = r * 0.9
	secours.height = 0.14
	_pose(secours, _tole(), Vector3(1.80 * el, 0.36 + (0.99 - 0.36) * eh, 0.0), Vector3(0, 0, -32.0))
	# le dessous
	_boite(Vector3(3.6 * el, 0.10, 1.10 * ew), _dessous(), Vector3(0.05, 0.32, 0.0))
