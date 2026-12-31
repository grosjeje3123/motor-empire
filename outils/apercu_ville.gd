# 0.18a2 : une ville candidate vue d'ensemble puis de près. xvfb-run … -s res://outils/apercu_ville.gd -- <dossier> <fichier.json> [u,v,zoom;u,v,zoom…]
extends SceneTree
const Ville = preload("res://ville/ville.gd")


func _initialize() -> void:
	_go.call_deferred()


func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var v = Ville.new()
	v.demo = false
	root.add_child(v)
	print(v.charger(a[1]))
	var pen = preload("res://jeu/peniches.gd").new(v)
	print("péniches ", pen.bateaux.map(func(b): return [b["u"], b["voie"]]), " ponts ", pen.ponts, " quais ", v.quais, " foire ", v.champ_de_foire, " fête ", v.rues_de_fete)
	var cam := Camera2D.new()
	root.add_child(cam)
	cam.make_current()
	var r: Rect2 = v.emprise_ville()
	var vues := [[r.get_center(), minf(1920.0 / r.size.x, 1200.0 / r.size.y)]]
	for x in (a[2].split(";") if a.size() > 2 else []):
		var t: PackedStringArray = x.split(",")
		vues.append([Ville.ecran(float(t[0]), float(t[1])), float(t[2])])
	for i in 30:
		await process_frame
	for k in vues.size():
		cam.position = vues[k][0]
		cam.zoom = Vector2.ONE * vues[k][1]
		for i in 6:
			await process_frame
		root.get_texture().get_image().save_png("%s/%s_%d.png" % [a[0], a[1].get_file().get_basename(), k])
	quit()
