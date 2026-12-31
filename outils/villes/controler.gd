# 0.18a1 — charge chaque ville candidate dans le jeu et relève ce qu'elle contient :
#   godot --headless --path . --script res://outils/villes/controler.gd -- <dossier> <rapport.json>
# Terrains d'usine supplémentaires, circuit d'essai, digue, bâtiments des interlocuteurs, équipements, mine, cimetière,
# rail, routes de sortie, et les îlots bâtis qu'on pourra racheter (une case, maisons ordinaires).
extends SceneTree

const Ville = preload("res://ville/ville.gd")
## bâtiments qu'on ne rase pas : ils sont seuls de leur genre dans la ville
const UNIQUES := ["banque", "poste", "a7", "monument", "halle", "mairie", "eglise", "casino"]


func _initialize() -> void:
	var a := OS.get_cmdline_user_args()
	var out := {}
	var fichiers := Array(DirAccess.get_files_at(a[0])).filter(func(f): return f.ends_with(".json"))
	fichiers.sort()
	for f in fichiers:
		var v = Ville.new()
		v.demo = false
		root.add_child(v)
		var pb: Array = v.charger(a[0].path_join(f))
		if not pb.is_empty():
			out[f] = {"illisible": pb}
			v.free()
			continue
		out[f] = releve(v)
		v.free()
	var s := FileAccess.open(a[1], FileAccess.WRITE)
	s.store_string(JSON.stringify(out))
	s.close()
	print("%d villes relevées" % out.size())
	quit()


## Les îlots d'une case qu'on peut racheter : maisons ordinaires, sans interlocuteur, équipement, décor ni monument.
static func rachetables(v) -> Array:
	var uniques := {}
	for sp in v.objets.get_children():
		if sp is Sprite2D and sp.has_meta("parcelle") and (sp.has_meta("interlocuteur") or _remarquable(sp.texture.resource_path.get_file().get_basename())):
			uniques[sp.get_meta("parcelle")] = true
	var out := []
	for p in v.parcelles:
		var c := Vector2i(p["i"], p["j"])
		if v._simple(p) and not p.has("usage") and not uniques.has(p["id"]) and not v.lieux_cases.has(c) and not v.equip_cases.has(c) \
				and c != v._case_casino and c != v.case_mine and c != v.case_cimetiere and p["famille"] != "industriel":
			out.append(p["id"])
	return out


static func _remarquable(n: String) -> bool:
	return n in UNIQUES or n.trim_prefix("centre_") in UNIQUES or n.begins_with("equip_") or n.begins_with("interloc_")


static func releve(v) -> Dictionary:
	var u := {}
	for q in v.usines:
		u[q] = true
	return {"sites": v.terrains_usine.keys(), "circuit": not v.circuit.is_empty(), "digues": v.digues.size(), "lieux": v.lieux.size(),
			"lieux_cases": v.lieux_cases.size(), "equip": v.equip_cases.size(), "mine": v.case_mine.x >= 0, "cimetiere": v.case_cimetiere.x >= 0,
			"rail": v.rail.size(), "routes": v.routes_rurales.size(), "eglise": v.decors.values().has("eglise"), "place": v.decors.values().has("place"),
			"rachetables": rachetables(v), "usines": u.size(),
			"foire": v.champ_de_foire.size(), "banque": v.case_banque.x >= 0, "fete": v.rues_de_fete.values(), "quais": v.quais.size(), "hotels": v._face_au_parc.size(),
			"dessins": _noms(v)}


static func _noms(v) -> Array:
	var n := {}
	for sp in v.objets.get_children():
		if sp is Sprite2D and sp.has_meta("parcelle"):
			n[sp.texture.resource_path.get_file().get_basename()] = true
	return n.keys()
