# Les passants marchent-ils dans des bâtiments ? Simule deux minutes et compte les positions dans une emprise bâtie.
extends SceneTree
const E = preload("res://moteur/moteur.gd")
const Ville = preload("res://ville/ville.gd")


func _initialize() -> void:
	_essai.call_deferred()


func _essai() -> void:
	var p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	var jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	for i in 30:
		await process_frame
	p.fermer_fenetres()
	var carte = p.ecrans["ville"].carte
	carte.set_process(false)
	var pi = carte._pietons
	var obs: Array = carte.ville.obstacles
	print("obstacles : %d ; passants %d" % [obs.size(), pi.gens.size()])
	var dans_flaneurs := 0
	var dans_rue := 0
	var dans_ilot := 0
	var exemples := {}
	var n := 0
	for pas in 3600:
		pi.avancer(1.0 / 30.0, 1.0)
		if pas % 15 != 0:
			continue
		for g in pi.gens:
			var q: Vector2 = g["p"]
			n += 1
			for o: Rect2 in obs:
				if o.grow(-0.01).has_point(q):
					if g.has("zone"):
						dans_flaneurs += 1
					else:
						dans_rue += 1
					exemples[str(o)] = exemples.get(str(o), 0) + 1
					break
			if not g.has("zone"):
				var c := Vector2i(-1, -1)
				for cc in carte.ville.urbain:
					if Rect2(Ville.bloc_u(cc.x) + 0.02, Ville.bloc_v(cc.y) + 0.02, 0.96, 0.96).has_point(q):
						c = cc
						break
				if c != Vector2i(-1, -1):
					dans_ilot += 1
					exemples["îlot " + str(c)] = exemples.get("îlot " + str(c), 0) + 1
	print("positions relevées %d : flâneurs dans un bâtiment %d, marcheurs dans un bâtiment %d, marcheurs dans un îlot %d" % [n, dans_flaneurs, dans_rue, dans_ilot])
	var cles := exemples.keys()
	cles.sort_custom(func(a, b): return exemples[a] > exemples[b])
	for k in cles.slice(0, 8):
		var nom := ""
		for o: Rect2 in obs:
			if str(o) == k:
				var pied := Ville.ecran(o.end.x, o.end.y)
				for sp in carte.ville.objets.get_children():
					if sp is Sprite2D and sp.position.distance_to(pied) < 2.0 and sp.texture:
						nom = sp.texture.resource_path.get_file()
		print("  ", k, " : ", exemples[k], " ", nom)
	for c in [Vector2i(22, 7), Vector2i(21, 7), Vector2i(23, 7)]:
		print(c, " ", carte.ville.urbain.get(c, {}).get("quartier", "-"), " decor ", carte.ville.decors.get(c, ""))
	for v in carte._rues.get("touristique", []):
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		if a.x == 22 or a.x == 23:
			var selon_u := a.y == b.y
			print("  voie ", a, b, " ", Ville.voie(selon_u, a.y if selon_u else a.x))
			break
	quit()
