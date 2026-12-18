extends SceneTree
func _initialize():
	_go.call_deferred()
func _go():
	var jeu = root.get_node("Jeu")
	jeu.nouvelle_partie("Minerva", 3)
	var fond := ColorRect.new()
	fond.color = Color("d6cdba")
	fond.size = Vector2(1920, 620)
	root.add_child(fond)
	var x := 0
	for t in jeu.TEINTES:
		jeu.teinte = t[0]
		jeu._materiaux = {}
		var a = jeu.image_voiture(jeu.joueur, "berline", Vector2(230, 200), null, "a")
		a.position = Vector2(x, 0); a.size = Vector2(230, 200)
		root.add_child(a)
		var b = jeu.image_voiture(jeu.joueur, "coupe", Vector2(230, 200), null, "b")
		b.position = Vector2(x, 200); b.size = Vector2(230, 200)
		root.add_child(b)
		var sp := Sprite2D.new()
		sp.texture = load("res://assets/voitures3d/minerva_break.png")
		sp.hframes = 4; sp.vframes = 4; sp.frame = 5
		sp.material = jeu.materiau_peinture("res://assets/voitures3d/minerva_break.png")
		sp.position = Vector2(x + 115, 510); sp.scale = Vector2(0.4, 0.4); sp.modulate.a = 0.6 if x > 900 else 1.0
		root.add_child(sp)
		x += 238
	for i in 8:
		await process_frame
	root.get_texture().get_image().save_png("/tmp/essai_peinture.png")
	quit()
