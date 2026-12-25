# 0.15a5 : les usines bâties ailleurs que sur le terrain d'origine (moteur/usine.gd, sites) et les voitures neuves qui
# attendent dans les cours. Un terrain est un champ (ville.gd, terrains_usine) ; quand quelqu'un y bâtit, la terre est
# retournée, une grue s'installe, puis la cour est bétonnée et la halle paraît, plus longue pour 300 et 450 places.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Sol = preload("res://ville/sol.gd")
const Us = preload("res://moteur/usine.gd")
const T = preload("res://moteur/types.gd")

var ville: Ville
var croissance
var sol: Node2D
var etats := {}                      # clé du terrain -> {"etat": "" | "chantier" | "usine", "stade", "decor": [nœuds], "qui"}
var voitures := {}                   # usage -> [Sprite2D] : les voitures neuves de la cour
var _cle_cours := ""


func _init(v: Ville, cr) -> void:
	ville = v
	croissance = cr
	sol = _SolUsines.new()
	sol.hote = self
	sol.transform = ville.sol.transform
	ville.add_child(sol)
	ville.move_child(sol, ville.sol.get_index() + 1)          # sous les ombres


## Remet les terrains et les cours d'accord avec la partie.
func regler() -> void:
	var w = Jeu.world
	var change := false
	for cle in ville.terrains_usine:
		var c: T.Company = Us.occupant(w, cle) if w != null and w.chaine else null
		var s: Dictionary = Us.site(c, cle) if c != null else {}
		var etat := "" if s.is_empty() else ("chantier" if int(s["reste"]) > 0 else "usine")
		var stade := 0 if etat == "" else (1 if int(s["places"]) <= 150 else (2 if int(s["places"]) <= 300 else 3))
		var avant: Dictionary = etats.get(cle, {})
		if avant.get("etat", "") == etat and avant.get("stade", 0) == stade and avant.get("qui") == c:
			continue
		for n in avant.get("decor", []):
			if is_instance_valid(n):
				n.queue_free()
		etats[cle] = {"etat": etat, "stade": stade, "qui": c, "decor": _grue(ville.terrains_usine[cle]) if etat == "chantier" else []}
		ville.montrer_terrain(cle, stade if etat == "usine" else 0)
		change = true
	if change:
		sol.queue_redraw()
	_garnir()


func _grue(a: Dictionary) -> Array:
	var c := Vector2(a["i"], a["j"])
	var d := []
	var g: Sprite2D = croissance._poser(croissance._texture("acc_1_1"), c + Vector2(1.45, 1.1), 0.0, true)
	g.offset = -croissance.GRUE_PIED
	g.scale = Vector2.ONE * 1.1 * Ville.L / 388.0
	d.append(g)
	for x in [["baraque", Vector2(0.35, 1.75)], ["poutrelles", Vector2(0.95, 1.55)], ["betonniere", Vector2(1.65, 1.35)], ["briques", Vector2(0.55, 1.05)], ["ouvriers", Vector2(0.75, 1.85)]]:
		var acc: Array = croissance.ACCESSOIRES[x[0]]
		d.append(croissance._poser(croissance._texture(acc[0]), c + x[1], acc[1], false))
	return d


## Les places de la cour, en côtés d'îlot depuis le coin de la parcelle : deux rangées au bord de la rue.
const PLACES_COUR := 14


static func place(k: int) -> Vector2:
	return Vector2(0.98 + 0.105 * (k % 7), 1.52 + 0.30 * (k / 7))


## Les voitures neuves du joueur, dans la cour de chacune de ses usines : une pour cent quarantième du parc, à la couleur
## de la marque ; la cour est pleine quand le parc l'est.
func _garnir() -> void:
	var w = Jeu.world
	var j: T.Company = Jeu.joueur if w != null else null
	var cours := {}
	if w != null and w.chaine and j != null and Jeu.fondee() and not j.bankrupt:
		var n := clampi(int(ceil(PLACES_COUR * float(Us.stock_total(j)) / maxf(1.0, Us.places_parc(w, j)))), 0, PLACES_COUR)
		cours["usine_joueur"] = n
		for s in j.sites:
			if s["reste"] == 0:
				cours["usine_site_" + String(s["site"])] = n
	var cle := str(cours) + Jeu.teinte + (str(j.active_models().map(func(m): return [m.name, m.stock > 0])) if j != null else "")
	if cle == _cle_cours:
		return
	_cle_cours = cle
	for u in voitures:
		for sp in voitures[u]:
			if is_instance_valid(sp):
				sp.queue_free()
	voitures.clear()
	if cours.is_empty():
		return
	var modeles: Array = j.active_models().filter(func(m): return m.stock > 0)
	if modeles.is_empty():
		return
	for usage in cours:
		var a: Dictionary = {}
		if usage.begins_with("usine_site_"):
			a = ville.terrains_usine.get(usage.substr(11), {})
		else:
			for t in ville.parcelles:
				if t.get("usage", "") == usage:
					a = t
		if a.is_empty():
			continue
		var l := []
		for k in int(cours[usage]):
			var m: T.Model = modeles[(k * 3 / maxi(1, PLACES_COUR / 4)) % modeles.size()]
			var chemin: String = Jeu.sprite_voiture(j, m.spec.body, m)
			var rendu := "res://assets/voitures3d/" + chemin.get_file()
			if not ResourceLoader.exists(rendu):
				continue
			var sp := Sprite2D.new()
			sp.texture = load(rendu)
			sp.hframes = 4
			sp.vframes = 4
			sp.frame = 4
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.scale = Vector2.ONE * Ville.echelle_vehicule(62.0)
			sp.material = Jeu.materiau_peinture(chemin)
			var p := Vector2(Ville.bloc_u(a["i"]), Ville.bloc_v(a["j"])) + place(k)
			sp.position = Ville.ecran(p.x, p.y)
			ville.objets.add_child(sp)
			l.append(sp)
		voitures[usage] = l


class _SolUsines extends Node2D:
	var hote

	func _draw() -> void:
		var v: Ville = hote.ville
		for cle in hote.etats:
			var e: Dictionary = hote.etats[cle]
			if e["etat"] == "":
				continue
			var a: Dictionary = v.terrains_usine[cle]
			var r := Rect2(Ville.bloc_u(a["i"]), Ville.bloc_v(a["j"]), Ville.fin_u(a["i"], a["l"]) - Ville.bloc_u(a["i"]), Ville.fin_v(a["j"], a["h"]) - Ville.bloc_v(a["j"]))
			var demi := Ville.TROT + Ville.RUE / 2.0
			draw_rect(r.grow(demi), Sol.CHAUSSEE)
			draw_rect(r.grow(Ville.TROT), Sol.TROTTOIR)
			draw_rect(r, Sol.BORDURE, false, 0.012)
			if e["etat"] == "chantier":
				draw_rect(r, Color("8d7a5c"))
				for k in 5:
					var y0 := 0.3 + 0.4 * k
					draw_line(r.position + Vector2(0.08, y0), r.position + Vector2(r.size.x - 0.08, y0 + 0.12), Sol.TERRE.darkened(0.25), 0.02)
				draw_rect(r.grow(-0.015), Color("6e5236"), false, 0.022)
			else:
				draw_rect(r, Sol.BETON)
				for k in 8:                  # les places de la cour
					for rang in 2:
						var p: Vector2 = r.position + hote.place(k if k < 7 else 6) + Vector2(0.105 * (0.5 if k == 7 else -0.5), 0.30 * rang)
						draw_line(p - Vector2(0, 0.12), p + Vector2(0, 0.12), Color("cfc6b2"), 0.008)
