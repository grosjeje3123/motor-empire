# Rendu des véhicules 3D (.glb) en planches de sprites : 16 directions, caméra orthographique à l'angle exact de
# la carte (sin(élévation) = 0,63, azimut 45°), lumière du haut à gauche, ciel doux pour les reflets.
#
#   xvfb-run godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_vehicules.gd -- \
#       --glb=/chemin/minerva_berline.glb --sortie=res://assets/voitures3d/minerva_berline.png [--px=72] [--essai]
#
# Le modèle est attendu en mètres, l'avant vers -X, le haut vers +Y (export Blender glTF par défaut).
# Planche : 4 × 4 cases de CASE pixels ; case k = direction de marche k × 22,5° dans le plan de la carte
# (0 = +u, vers le bas à droite de l'écran ; 4 = +v, vers le bas à gauche). Le centre du véhicule au sol tombe
# au centre de la case.
extends SceneTree

const K := 0.63
var CASE := 384
const DIRECTIONS := 16

var vue: SubViewport
var cam: Camera3D
var decalage := 36.0
var pivot: Node3D
var px_par_m := 72.0


func _initialize() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else "1"
	px_par_m = float(args.get("px", "72"))
	CASE = int(args.get("case", "384"))
	vue = SubViewport.new()
	vue.size = Vector2i(CASE, CASE)
	vue.transparent_bg = true
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_8X
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	var e := asin(K)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CASE / px_par_m
	var vers := Vector3(-cos(e) / sqrt(2.0), -sin(e), -cos(e) / sqrt(2.0))
	cam.transform = Transform3D(Basis.looking_at(vers, Vector3.UP), -vers * 30.0)
	cam.far = 100.0
	# centre du véhicule au sol un peu sous le centre de la case, comme sur les dessins 2D du jeu
	decalage = float(args.get("decalage", "36"))
	vue.add_child(cam)
	# soleil : du haut, venant du côté gauche de l'écran (face tournée vers +v éclairée, face +u à l'ombre)
	var dir_soleil := Vector3(-0.55, 1.9, 1.0).normalized()
	var soleil := DirectionalLight3D.new()
	soleil.transform = Transform3D(Basis.looking_at(-dir_soleil, Vector3.UP), dir_soleil * 10.0)
	soleil.light_energy = 0.62
	soleil.shadow_enabled = true
	soleil.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	vue.add_child(soleil)
	var appoint := DirectionalLight3D.new()
	var dir_appoint := Vector3(1.0, 0.6, -0.3).normalized()
	appoint.transform = Transform3D(Basis.looking_at(-dir_appoint, Vector3.UP), dir_appoint * 10.0)
	appoint.light_energy = 0.14
	appoint.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	vue.add_child(appoint)
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Color("8a95a2")
	ciel.sky_horizon_color = Color("b8b4aa")
	ciel.ground_horizon_color = Color("8a8478")
	ciel.ground_bottom_color = Color("4a463e")
	ciel.sky_energy_multiplier = 0.6
	ciel.ground_energy_multiplier = 0.6
	ciel.sun_angle_max = 0.0
	var sky := Sky.new()
	sky.sky_material = ciel
	var env := Environment.new()
	env.background_mode = Environment.BG_CLEAR_COLOR
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("c9bfae")
	env.ambient_light_energy = 0.42
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 0.62
	var we := WorldEnvironment.new()
	we.environment = env
	vue.add_child(we)
	pivot = Node3D.new()
	vue.add_child(pivot)
	_rendre.call_deferred(args)


func _rendre(args: Dictionary) -> void:
	var doc := GLTFDocument.new()
	var etat := GLTFState.new()
	var err := doc.append_from_file(args["glb"], etat)
	if err != OK:
		push_error("lecture impossible : %s" % args["glb"])
		quit(1)
		return
	var modele: Node3D = doc.generate_scene(etat)
	pivot.add_child(modele)
	# --peinture=#rrggbb : repeint la carrosserie (matériaux dont le nom commence par « Tôle »), pour accorder
	# la teinte aux dessins validés ou décliner une marque
	if args.has("peinture"):
		var c := Color(args["peinture"])
		for mi in modele.find_children("*", "MeshInstance3D", true, false):
			var mesh: Mesh = (mi as MeshInstance3D).mesh
			for k in mesh.get_surface_count():
				var mat := mesh.surface_get_material(k)
				if mat is BaseMaterial3D and mat.resource_name.begins_with("Tôle"):
					var neuf: BaseMaterial3D = mat.duplicate()
					neuf.albedo_color = c
					(mi as MeshInstance3D).set_surface_override_material(k, neuf)
	# centrer le véhicule au sol sur l'origine
	var boite := _boite(modele)
	modele.position = -Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
	print("véhicule : %.2f × %.2f × %.2f m" % [boite.size.x, boite.size.z, boite.size.y])
	# case assez grande pour le véhicule sous tous les angles (camions, autobus), multiple de 32
	if not args.has("case"):
		var diag := Vector2(boite.size.x, boite.size.z).length() * px_par_m
		var haut := (boite.size.y * cos(asin(K)) + diag / px_par_m * K / 2.0) * px_par_m
		var besoin := maxf(diag + 24.0, 2.0 * (haut + decalage) + 24.0)
		CASE = maxi(384, int(ceil(besoin / 32.0)) * 32)
	vue.size = Vector2i(CASE, CASE)
	cam.size = CASE / px_par_m
	cam.position = cam.transform.basis.z * 30.0 + cam.transform.basis.y * (decalage / px_par_m)
	# ombre de contact : disque sombre très doux sous le véhicule
	var ombre := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(boite.size.x * 1.08, boite.size.z * 1.25)
	ombre.mesh = q
	ombre.rotation.x = -PI / 2
	ombre.position.y = 0.005
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	float r = length(d * vec2(1.0, 1.0));
	ALBEDO = vec3(0.0);
	ALPHA = 0.42 * smoothstep(1.0, 0.35, r);
}"""
	ombre.material_override = m
	if not args.has("sansombre"):       # 0.16a3 : un avion en vol n'a pas d'ombre sous lui
		pivot.add_child(ombre)
	if args.has("tourner"):
		# vidéo : tour complet lent, une image par degré et demi, dans un dossier
		var dossier: String = args["tourner"]
		DirAccess.make_dir_recursive_absolute(dossier)
		for k in 240:
			pivot.rotation.y = PI - k * TAU / 240.0
			for f in 2:
				await process_frame
			await RenderingServer.frame_post_draw
			var im := vue.get_texture().get_image()
			im.convert(Image.FORMAT_RGBA8)
			im.save_png("%s/%04d.png" % [dossier, k])
		quit()
		return
	var n := 1 if args.has("essai") else DIRECTIONS
	var vues: PackedStringArray = String(args.get("vues", "")).split(",", false)      # 0.15a4 : --vues=4,5, côte à côte
	if not vues.is_empty():
		n = vues.size()
	var cote := 4 if n == DIRECTIONS else n
	var planche := Image.create(CASE * cote, CASE * (4 if n == DIRECTIONS else 1), false, Image.FORMAT_RGBA8)
	for k in n:
		var dk := int(args.get("vue", "4")) if args.has("essai") else (int(vues[k]) if not vues.is_empty() else k)
		var a := dk * TAU / DIRECTIONS
		pivot.rotation.y = PI - a          # l'avant du modèle (-X) tourné vers la direction de marche
		for f in 3:
			await process_frame
		await RenderingServer.frame_post_draw
		var img := vue.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		planche.blit_rect(img, Rect2i(0, 0, CASE, CASE), Vector2i((k % cote) * CASE, (k / cote) * CASE))
	var sortie: String = args.get("sortie", "user://vehicule.png")
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(sortie).get_base_dir())
	planche.save_png(ProjectSettings.globalize_path(sortie))
	print("planche : ", sortie)
	quit()


func _boite(n: Node) -> AABB:
	var b := AABB()
	var premier := true
	for c in n.find_children("*", "MeshInstance3D", true, false):
		var mi := c as MeshInstance3D
		var t := _global(mi)
		var bb := t * mi.mesh.get_aabb()
		b = bb if premier else b.merge(bb)
		premier = false
	return b


func _global(n: Node3D) -> Transform3D:
	var t := n.transform
	var p := n.get_parent()
	while p is Node3D and p != pivot:
		t = (p as Node3D).transform * t
		p = p.get_parent()
	return t
