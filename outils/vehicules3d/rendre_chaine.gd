# Rendu des voitures du joueur pour la chaîne de l'usine (0.11a6) : vues de profil, l'avant à droite, caméra
# orthographique à peine plongeante (6°), comme le décor de l'atelier (assets/usine/atelier.png).
#
#   xvfb-run godot --path . --rendering-driver opengl3 -s res://outils/vehicules3d/rendre_chaine.gd -- \
#       --sortie=/tmp/chaine outils/vehicules3d/modeles/moderne_berline.glb [autres .glb…]
#
# Par modèle, une colonne de cinq cases de 448 × 208 pixels (96 pixels par mètre) :
#   0 caisse en blanc (tôle nue, sans vitres ni roues)        1 peinte en noir, sans roues      2 peinte en gris clair, sans roues
#   3 peinte en noir, finie                                   4 peinte en gris clair, finie
# outils/vehicules3d/planches_chaine.py en tire la planche du jeu : la peinture de la marque s'obtient par
# « noir + (clair − noir) × teinte / 0,6 », ce qui garde les reflets et les chromes.
extends SceneTree

const CASE := Vector2i(448, 208)
var PX_M := 96.0                     # --px=88 pour les voitures de 1960–1975, un peu plus longues (0.15a4)
const PLONGEE := 6.0
const CLAIR := 0.6                   # la peinture « blanche » : un gris clair, pour garder le modelé sans brûler les reflets
const BAS := 12.0                    # pixels entre le sol (roues du côté de la caméra) et le bas de la case

var vue: SubViewport
var cam: Camera3D
var pivot: Node3D


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--px="):
			PX_M = float(a.trim_prefix("--px="))
	vue = SubViewport.new()
	vue.size = CASE
	vue.transparent_bg = true
	vue.own_world_3d = true
	vue.msaa_3d = Viewport.MSAA_8X
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(vue)
	cam = Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = CASE.y / PX_M
	cam.far = 100.0
	vue.add_child(cam)
	# la lumière d'une verrière : d'en haut, un peu du côté de la caméra et de l'arrière de la voiture
	var dir_soleil := Vector3(0.4, 1.7, -1.0).normalized()
	var soleil := DirectionalLight3D.new()
	soleil.transform = Transform3D(Basis.looking_at(-dir_soleil, Vector3.UP), dir_soleil * 10.0)
	soleil.light_energy = 0.62
	soleil.shadow_enabled = true
	soleil.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	vue.add_child(soleil)
	var appoint := DirectionalLight3D.new()
	var dir_appoint := Vector3(-1.0, 0.5, -0.6).normalized()
	appoint.transform = Transform3D(Basis.looking_at(-dir_appoint, Vector3.UP), dir_appoint * 10.0)
	appoint.light_energy = 0.16
	appoint.sky_mode = DirectionalLight3D.SKY_MODE_LIGHT_ONLY
	vue.add_child(appoint)
	var ciel := ProceduralSkyMaterial.new()
	ciel.sky_top_color = Color("9a9c98")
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
	_rendre.call_deferred()


func _rendre() -> void:
	var sortie := "/tmp/chaine"
	var fichiers := []
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--sortie="):
			sortie = a.trim_prefix("--sortie=")
		else:
			fichiers.append(a)
	DirAccess.make_dir_recursive_absolute(sortie)
	var acier := StandardMaterial3D.new()
	acier.albedo_color = Color("8f9498")
	acier.metallic = 0.35
	acier.roughness = 0.5
	var vide := StandardMaterial3D.new()
	vide.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	vide.albedo_color = Color(0, 0, 0, 0)
	for f in fichiers:
		var doc := GLTFDocument.new()
		var etat := GLTFState.new()
		if doc.append_from_file(f, etat) != OK:
			push_error("lecture impossible : %s" % f)
			continue
		var modele: Node3D = doc.generate_scene(etat)
		pivot.add_child(modele)
		var boite := _boite(modele)
		modele.position = -Vector3(boite.get_center().x, boite.position.y, boite.get_center().z)
		# la caméra : du côté -Z, tournée vers +Z (l'avant du modèle, -X, tombe à droite de l'image)
		var e := deg_to_rad(PLONGEE)
		var vers := Vector3(0.0, -sin(e), cos(e))
		var ty: float = (cam.size / 2.0 - BAS / PX_M - boite.size.z / 2.0 * sin(e)) / cos(e)
		cam.transform = Transform3D(Basis.looking_at(vers, Vector3.UP), Vector3(0.0, ty, 0.0) - vers * 30.0)
		var ombre := _ombre(boite)
		pivot.add_child(ombre)
		var planche := Image.create(CASE.x, CASE.y * 5, false, Image.FORMAT_RGBA8)
		for etape in 5:
			for mi in modele.find_children("*", "MeshInstance3D", true, false):
				var m := mi as MeshInstance3D
				var roue: bool = String(m.name).begins_with("Roue") or String(m.get_parent().name).begins_with("Roue")
				m.visible = not roue or etape >= 3
				for k in m.mesh.get_surface_count():
					var mat := m.mesh.surface_get_material(k)
					var nom: String = mat.resource_name if mat != null else ""
					var neuf: Material = null
					if etape == 0 and not roue:
						if nom.begins_with("Vitr"):
							neuf = vide
						elif not (nom.begins_with("Joint") or nom.begins_with("Jeu") or nom.begins_with("Fond")):
							neuf = acier
					elif nom.begins_with("Tôle") and mat is BaseMaterial3D:
						neuf = mat.duplicate()
						(neuf as BaseMaterial3D).albedo_color = Color.BLACK if etape in [1, 3] else Color(CLAIR, CLAIR, CLAIR)
					m.set_surface_override_material(k, neuf)
			ombre.visible = etape >= 3
			for i in 3:
				await process_frame
			await RenderingServer.frame_post_draw
			var img := vue.get_texture().get_image()
			img.convert(Image.FORMAT_RGBA8)
			planche.blit_rect(img, Rect2i(Vector2i.ZERO, CASE), Vector2i(0, etape * CASE.y))
		var nom_f: String = f.get_file().get_basename()
		planche.save_png("%s/%s.png" % [sortie, nom_f])
		print("%s : %.2f × %.2f × %.2f m" % [nom_f, boite.size.x, boite.size.z, boite.size.y])
		pivot.remove_child(modele)
		modele.queue_free()
		pivot.remove_child(ombre)
		ombre.queue_free()
	quit()


func _ombre(boite: AABB) -> MeshInstance3D:
	var ombre := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(boite.size.x * 1.06, boite.size.z * 1.2)
	ombre.mesh = q
	ombre.rotation.x = -PI / 2
	ombre.position.y = 0.005
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = """shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled;
void fragment() {
	vec2 d = (UV - 0.5) * 2.0;
	ALBEDO = vec3(0.0);
	ALPHA = 0.5 * smoothstep(1.0, 0.35, length(d));
}"""
	ombre.material_override = m
	return ombre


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
