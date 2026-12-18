# Plan de la ville vu de dessus (sans perspective) : le sol de la carte officielle tel que le jeu le dessine
# (rues hiérarchisées, voie ferrée, mer, champs, jardins, parkings), îlots bâtis teintés par quartier, repères et
# légende.
#
#   xvfb-run godot --path . --rendering-driver opengl3 -s res://outils/plan_ville.gd -- --sortie=/chemin/plan.png
extends SceneTree

const Ville = preload("res://ville/ville.gd")
const D = preload("res://moteur/D.gd")
const PX := 84.0                       # pixels par côté d'îlot (≈ 28 m)
const MARGE := 1.2

const TEINTES := {
	"centre": Color("b0574a"), "ouvrier": Color("b9824f"), "industriel": Color("6f6a64"),
	"residentiel": Color("c9a35c"), "bourgeois": Color("7d6a9c"), "touristique": Color("4f8aa6"),
}

var ville
var vue: SubViewport


func _initialize() -> void:
	D.charger()
	_faire.call_deferred()


func _faire() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.trim_prefix("--").split("=", true, 1)
		args[p[0]] = p[1] if p.size() > 1 else "1"
	ville = Ville.new()
	ville.demo = false
	var largeur: float = Ville.axe_u(26) + 2.0 * MARGE
	var hauteur: float = Ville.axe_v(22) + 2.0 * MARGE
	vue = SubViewport.new()
	vue.size = Vector2i(int(largeur * PX), int(hauteur * PX) + 150)
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vue.transparent_bg = false
	root.add_child(vue)
	var fond := ColorRect.new()
	fond.color = Color("efe9dc")
	fond.size = Vector2(vue.size)
	vue.add_child(fond)
	vue.add_child(ville)
	ville.charger("res://ville/cartes/officielle.json")
	ville.visible = false
	# le sol, sorti de la ville et posé à plat
	var sol: Node2D = ville.sol
	ville.remove_child(sol)
	sol.transform = Transform2D(0.0, Vector2(PX, PX), 0.0, Vector2(MARGE, MARGE) * PX)
	vue.add_child(sol)
	var dessus := _Dessus.new()
	dessus.ville = ville
	vue.add_child(dessus)
	for k in 4:
		await process_frame
	await RenderingServer.frame_post_draw
	var img := vue.get_texture().get_image()
	img.save_png(args.get("sortie", "/tmp/plan.png"))
	print("plan : ", vue.size)
	quit()


class _Dessus:
	extends Node2D
	var ville

	func _p(u: float, v: float) -> Vector2:
		return (Vector2(u, v) + Vector2(MARGE, MARGE)) * PX

	func _draw() -> void:
		var f := ThemeDB.fallback_font
		var V = Ville
		# îlots bâtis : teinte du quartier en transparence, liseré
		for a in ville.parcelles:
			if a.get("usage", "") != "" or not a.has("quartier"):
				continue
			var r := Rect2(_p(V.bloc_u(a["i"]), V.bloc_v(a["j"])), Vector2.ZERO)
			r.end = _p(V.fin_u(a["i"], a["l"]), V.fin_v(a["j"], a["h"]))
			var c: Color = TEINTES.get(a["quartier"], Color.GRAY)
			draw_rect(r, Color(c, 0.28))
			draw_rect(r, Color(c, 0.75), false, 2.0)
		# terrains d'usine et de concession
		for a in ville.parcelles:
			if a.get("usage", "") == "":
				continue
			var r := Rect2(_p(V.bloc_u(a["i"]), V.bloc_v(a["j"])), Vector2.ZERO)
			r.end = _p(V.fin_u(a["i"], a["l"]), V.fin_v(a["j"], a["h"]))
			var usine: bool = String(a["usage"]).begins_with("usine")
			draw_rect(r, Color("2b2b2b", 0.85), false, 3.0 if usine else 1.5)
			if not usine:
				# prix du terrain (règles 0.7) ; doré pour les vitrines (face à la mairie ou à la mer)
				var lot = D.LOTS.get(a["id"])
				if lot != null:
					var vit: bool = lot.vitrine
					draw_rect(r.grow(-6), Color("f4d35e" if vit else "fbf6ea", 0.92))
					draw_rect(r.grow(-6), Color("2b2b2b"), false, 1.5)
					var t1: String = "%d k€" % int(round(lot.cost / 1000.0))
					var w1 := f.get_string_size(t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x
					draw_string(f, r.get_center() + Vector2(-w1 / 2, 7), t1, HORIZONTAL_ALIGNMENT_LEFT, -1, 19, Color("1d1d1d"))
		# noms de quartiers
		for q in TEINTES:
			var c: Vector2 = Ville.plan(ville.centre_quartier(q))
			if c == Vector2.ZERO:
				continue
			var pq := _p(c.x, c.y)
			for a in ville.parcelles:
				if a.get("lieu", "") == "mairie_place" and q == "centre":
					pq.y += 90.0
			if q == "touristique":
				pq.y += 70.0
			if q == "industriel":
				pq.x -= 330.0
			_etiquette(pq, String(Ville.NOMS.get(q, q)).to_upper(), 30, TEINTES[q].darkened(0.35))
		# repères
		var reperes := []
		for a in ville.parcelles:
			var centre := (Vector2(V.bloc_u(a["i"]), V.bloc_v(a["j"])) + Vector2(V.fin_u(a["i"], a["l"]), V.fin_v(a["j"], a["h"]))) / 2.0
			if a.get("lieu", "") == "mairie_place":
				reperes.append(["Hôtel de ville", centre])
			if a.get("famille", "") == "gare":
				reperes.append(["Gare", centre])
			match String(a.get("usage", "")):
				"usine_joueur": reperes.append(["Usine Minerva", centre])
				"usine_rival": reperes.append(["Usine Montclair", centre])
				"usine_rival_2": reperes.append(["Usine Adler", centre])
		for c in ville.decors:
			var centre := Vector2(V.bloc_u(c.x) + 0.5, V.bloc_v(c.y) + 0.5)
			match String(ville.decors[c]):
				"place": reperes.append(["Place du marché", centre])
				"eglise": reperes.append(["Église", centre])
		if ville.case_mine.x >= 0:
			reperes.append(["Fosse et terril", Vector2(V.bloc_u(ville.case_mine.x) + 0.5, V.bloc_v(ville.case_mine.y) + 0.5)])
		if ville._case_casino.x >= 0:
			reperes.append(["Casino", Vector2(V.bloc_u(ville._case_casino.x) + 0.5, V.bloc_v(ville._case_casino.y) + 0.5)])
		for r in reperes:
			var p := _p(r[1].x, r[1].y)
			draw_circle(p, 9.0, Color("1d1d1d"))
			draw_circle(p, 6.0, Color("f4d35e"))
			_etiquette(p + Vector2(0, -30), r[0], 22, Color("1d1d1d"))
		# légende et échelle
		var y := float(get_viewport().size.y) - 120.0
		var x := 40.0
		draw_string(f, Vector2(x, y), "MOTOR EMPIRE — plan de la ville officielle (littoral, graine 7)", HORIZONTAL_ALIGNMENT_LEFT, -1, 30, Color("1d1d1d"))
		y += 50.0
		for q in TEINTES:
			draw_rect(Rect2(x, y - 22, 30, 26), Color(TEINTES[q], 0.6))
			draw_rect(Rect2(x, y - 22, 30, 26), TEINTES[q], false, 2.0)
			draw_string(f, Vector2(x + 40, y), Ville.NOMS.get(q, q), HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("1d1d1d"))
			x += 260.0
		draw_rect(Rect2(x, y - 22, 30, 26), Color("2b2b2b"), false, 3.0)
		draw_string(f, Vector2(x + 40, y), "Terrains d'usine et de concession (prix ; doré : vitrine)", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("1d1d1d"))
		# barre d'échelle : 100 m
		var l := 100.0 / 27.6 * PX
		var e := Vector2(float(get_viewport().size.x) - l - 60.0, y)
		draw_line(e, e + Vector2(l, 0), Color("1d1d1d"), 5.0)
		draw_string(f, e + Vector2(0, -12), "100 m", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color("1d1d1d"))

	func _etiquette(p: Vector2, t: String, taille: int, c: Color) -> void:
		var f := ThemeDB.fallback_font
		var w := f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
		draw_rect(Rect2(p.x - w / 2 - 8, p.y - taille, w + 16, taille + 10), Color(1, 1, 1, 0.82))
		draw_string(f, Vector2(p.x - w / 2, p.y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille, c)
