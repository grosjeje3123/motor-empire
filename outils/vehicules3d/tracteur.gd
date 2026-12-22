# Modèle 3D d'un petit tracteur du début des années 50 (d'après le Ferguson TE20), avec son conducteur et son outil :
# charrue à deux corps ou moissonneuse-lieuse. Construit ici en formes simples, exporté en .glb, puis rendu en
# 16 directions par rendre_vehicules.gd comme les voitures (voir rendre_tracteurs.sh). L'avant vers -X, en mètres.
#   godot --headless --path . -s res://outils/vehicules3d/tracteur.gd
extends SceneTree

var mats := {}
var racine: Node3D


func _initialize() -> void:
	for outil in ["charrue", "moisson"]:
		racine = Node3D.new()
		racine.name = "Tracteur"
		root.add_child(racine)
		_tracteur()
		if outil == "charrue":
			_charrue()
		else:
			_lieuse()
		var doc := GLTFDocument.new()
		var etat := GLTFState.new()
		doc.append_from_scene(racine, etat)
		var err := doc.write_to_filesystem(etat, ProjectSettings.globalize_path("res://outils/vehicules3d/modeles/tracteur_%s.glb" % outil))
		print("tracteur_", outil, " ", error_string(err))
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


func _tole() -> Material: return _mat("Tôle", Color("8b8e8b"), 0.5, 0.1)
func _noir() -> Material: return _mat("Pneu", Color("2b2927"), 0.95)
func _fonte() -> Material: return _mat("Fonte", Color("5c5e5b"), 0.75, 0.2)
func _jante() -> Material: return _mat("Jante", Color("a7a8a2"), 0.6, 0.1)
func _fer() -> Material: return _mat("Fer", Color("6f6256"), 0.55, 0.4)
func _bois() -> Material: return _mat("Bois", Color("9a7a52"), 0.9)
func _terre() -> Material: return _mat("Terre", Color("6a4f38"), 1.0)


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


## Cylindre d'un point à un autre.
func _tube(a: Vector3, b: Vector3, r: float, mat: Material, r2 := -1.0) -> void:
	var m := CylinderMesh.new()
	m.bottom_radius = r
	m.top_radius = r if r2 < 0.0 else r2
	m.height = a.distance_to(b)
	m.radial_segments = 14
	var n := MeshInstance3D.new()
	m.material = mat
	n.mesh = m
	var y := (b - a).normalized()
	var x := y.cross(Vector3.FORWARD if absf(y.dot(Vector3.FORWARD)) < 0.9 else Vector3.RIGHT).normalized()
	n.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2.0)
	racine.add_child(n)
	n.owner = racine


func _boule(p: Vector3, t: Vector3, mat: Material) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 16
	m.rings = 8
	_pose(m, mat, p, Vector3.ZERO, t)


## Une roue d'axe Z : pneu, sculptures en chevrons, jante creuse, moyeu.
func _roue(p: Vector3, r: float, l: float, crans: int) -> void:
	var dz := Vector3(0, 0, l / 2.0)
	_tube(p - dz * 0.72, p + dz * 0.72, r, _noir())
	_tube(p - dz, p - dz * 0.7, r * 0.93, _noir(), r)
	_tube(p + dz * 0.7, p + dz, r, _noir(), r * 0.93)
	for cote in [-1.0, 1.0]:
		_tube(p + dz * cote * 0.6, p + dz * cote * 1.02, r * 0.66, _jante())
		_tube(p + dz * cote * 0.6, p + dz * cote * 1.05, r * 0.5, _fonte())
		_tube(p, p + dz * cote * 1.25, r * 0.2, _jante())
		for k in 6:
			var a := TAU * k / 6.0
			var d := Vector3(cos(a), sin(a), 0)
			_tube(p + d * r * 0.18 + dz * cote * 1.07, p + d * r * 0.6 + dz * cote * 1.07, r * 0.055, _jante())
		for k in crans:
			var a := TAU * (k + (0.25 if cote > 0 else 0.0)) / crans
			var d := Vector3(cos(a), sin(a), 0)
			_boite(Vector3(r * 0.09, r * 0.1, l * 0.52), _noir(), p + d * r * 1.0 + dz * cote * 0.42, Vector3(0, 0, rad_to_deg(a) - 90 + 0.0))


func _tracteur() -> void:
	# roues : arrière au ras de l'essieu, avant plus petites
	for z in [-0.62, 0.62]:
		_roue(Vector3(0.72, 0.63, z), 0.61, 0.30, 18)
		_roue(Vector3(-1.05, 0.34, z * 0.92), 0.33, 0.16, 0)
	_tube(Vector3(0.72, 0.63, -0.55), Vector3(0.72, 0.63, 0.55), 0.13, _fonte())
	_tube(Vector3(-1.05, 0.36, -0.5), Vector3(-1.05, 0.36, 0.5), 0.05, _fonte())
	_boite(Vector3(1.0, 0.36, 0.36), _fonte(), Vector3(0.42, 0.66, 0))                   # pont et boîte
	_boite(Vector3(1.15, 0.34, 0.30), _fonte(), Vector3(-0.55, 0.62, 0))                 # bloc moteur
	# capot : une boîte et son dessus arrondi, le nez bombé, la calandre à lames
	_boite(Vector3(1.26, 0.40, 0.46), _tole(), Vector3(-0.58, 0.95, 0))
	_tube(Vector3(-1.19, 1.13, 0), Vector3(0.05, 1.15, 0), 0.232, _tole())
	_boule(Vector3(-1.18, 0.98, 0), Vector3(0.22, 0.60, 0.47), _tole())
	for k in 7:
		_boite(Vector3(0.03, 0.40, 0.018), _noir(), Vector3(-1.285, 0.93, -0.12 + k * 0.04))
	for z in [-0.30, 0.30]:                                                              # phares
		_tube(Vector3(-1.20, 1.08, z), Vector3(-1.07, 1.08, z), 0.085, _tole(), 0.05)
		_tube(Vector3(-1.215, 1.08, z), Vector3(-1.195, 1.08, z), 0.075, _mat("Verre", Color("efe6c8"), 0.2))
	for z in [-0.236, 0.236]:                                                            # ouïes du capot
		for k in 5:
			_boite(Vector3(0.03, 0.2, 0.012), _fonte(), Vector3(-0.85 + k * 0.09, 0.9, z))
	_tube(Vector3(-0.62, 1.3, 0.13), Vector3(-0.62, 1.86, 0.13), 0.034, _fer())          # échappement
	_boite(Vector3(0.12, 0.34, 0.5), _tole(), Vector3(0.08, 1.05, 0))                    # tableau de bord
	_tube(Vector3(0.12, 1.12, 0), Vector3(0.42, 1.34, 0), 0.022, _fer())
	var volant := TorusMesh.new()
	volant.inner_radius = 0.17
	volant.outer_radius = 0.205
	_pose(volant, _noir(), Vector3(0.43, 1.35, 0), Vector3(0, 0, -52))
	# garde-boue : des arcs de tôle au-dessus des roues arrière
	for z in [-0.60, 0.60]:
		for k in 9:
			var a := deg_to_rad(18.0 + k * 17.0)
			_boite(Vector3(0.21, 0.025, 0.36), _tole(), Vector3(0.72 + cos(a) * 0.70, 0.63 + sin(a) * 0.70, z), Vector3(0, 0, rad_to_deg(a) - 90))
	_boite(Vector3(0.42, 0.05, 0.42), _tole(), Vector3(0.82, 0.98, 0))                   # siège
	_boite(Vector3(0.05, 0.22, 0.40), _tole(), Vector3(1.04, 1.08, 0), Vector3(0, 0, -12))
	# le conducteur : bleu de travail, béret
	var bleu := _mat("Bleu", Color("3f5670"), 0.95)
	var peau := _mat("Peau", Color("c89a78"), 0.8)
	_boule(Vector3(0.80, 1.30, 0), Vector3(0.34, 0.66, 0.44), bleu)
	for z in [-0.12, 0.12]:
		_tube(Vector3(0.80, 1.05, z), Vector3(0.38, 1.02, z * 1.4), 0.085, bleu)
		_tube(Vector3(0.38, 1.02, z * 1.4), Vector3(0.32, 0.70, z * 1.6), 0.07, bleu)
		_tube(Vector3(0.78, 1.48, z * 1.7), Vector3(0.46, 1.38, z * 1.2), 0.055, bleu)
	_boule(Vector3(0.76, 1.74, 0), Vector3(0.23, 0.27, 0.22), peau)
	_boule(Vector3(0.77, 1.86, 0), Vector3(0.32, 0.10, 0.31), _noir())


func _charrue() -> void:
	for z in [-0.22, 0.22]:                                                              # attelage trois points
		_tube(Vector3(0.95, 0.52, z), Vector3(1.75, 0.55, z * 0.8), 0.03, _fer())
	_tube(Vector3(0.98, 0.95, 0), Vector3(1.75, 0.98, 0), 0.028, _fer())
	_tube(Vector3(1.75, 0.98, 0), Vector3(1.75, 0.5, -0.22), 0.03, _fer())
	_tube(Vector3(1.75, 0.98, 0), Vector3(1.75, 0.5, 0.22), 0.03, _fer())
	var rouge := _mat("Bati", Color("74382c"), 0.7)
	_tube(Vector3(1.70, 0.55, -0.28), Vector3(3.05, 0.55, 0.30), 0.05, rouge)
	_tube(Vector3(1.75, 0.55, 0.22), Vector3(2.45, 0.55, 0.05), 0.04, rouge)
	for k in 2:
		var x := 2.10 + k * 0.68
		var z := -0.12 + k * 0.30
		_tube(Vector3(x, 0.55, z), Vector3(x - 0.05, 0.10, z), 0.045, rouge)
		_boite(Vector3(0.50, 0.30, 0.03), _mat("Versoir", Color("a9a49a"), 0.3, 0.7), Vector3(x + 0.05, 0.17, z + 0.06), Vector3(-24, 26, 6))
		_boule(Vector3(x + 0.35, 0.03, z + 0.16), Vector3(0.6, 0.16, 0.3), _terre())


func _lieuse() -> void:
	var rouge := _mat("Bati", Color("7d3a2e"), 0.7)
	_tube(Vector3(1.0, 0.5, 0), Vector3(1.9, 0.5, 0.1), 0.04, _fer())
	_boite(Vector3(1.0, 0.07, 1.7), _bois(), Vector3(2.35, 0.36, 0.55))                  # tablier
	_boite(Vector3(0.9, 0.05, 0.75), _mat("Toile", Color("a39474"), 1.0), Vector3(2.35, 0.72, -0.45), Vector3(38, 0, 0))
	_boite(Vector3(0.08, 0.75, 0.08), rouge, Vector3(1.9, 0.7, -0.75))
	_boite(Vector3(0.08, 0.75, 0.08), rouge, Vector3(2.8, 0.7, -0.75))
	_boite(Vector3(1.05, 0.06, 0.5), rouge, Vector3(2.35, 1.05, -0.8))
	_roue(Vector3(2.45, 0.40, -0.15), 0.40, 0.16, 12)
	_roue(Vector3(2.45, 0.26, 1.46), 0.26, 0.09, 0)
	# le rabatteur : quatre lattes de bois autour d'un axe
	_tube(Vector3(1.95, 0.95, -0.2), Vector3(1.95, 0.95, 1.4), 0.03, _fer())
	for k in 5:
		var a := TAU * k / 5.0 + 0.3
		var d := Vector3(cos(a), sin(a), 0) * 0.46
		_boite(Vector3(0.11, 0.025, 1.6), _bois(), Vector3(1.95, 0.95, 0.6) + d, Vector3(0, 0, rad_to_deg(a)))
		for z in [-0.15, 1.35]:
			_tube(Vector3(1.95, 0.95, z), Vector3(1.95, 0.95, z) + d, 0.018, _bois())
	for k in 9:                                                                          # épis couchés sur le tablier
		_boule(Vector3(2.35 + 0.05 * (k % 3), 0.44, -0.1 + k * 0.17), Vector3(0.85, 0.09, 0.16), _mat("Ble", Color("a88f5e"), 1.0))
	_boule(Vector3(2.45, 1.15, -0.85), Vector3(0.75, 0.26, 0.3), _mat("Ble", Color("a88f5e"), 1.0))
