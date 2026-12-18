# Sauvegarde puis reprise : la partie reprise doit finir exactement comme l'originale.
extends SceneTree
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const S = preload("res://moteur/scenarios.gd")
const SV = preload("res://moteur/sauvegarde.gd")

func play(world: T.World, until: int) -> void:
	while world.t < until:
		C.advance(world)

func _init() -> void:
	var good := true
	for cfg in [[7, false, null], [11, false, "Généraliste"], [0, true, "Innovant"], [5, false, null]]:
		var a := IA.new_world(cfg[0], cfg[2] == null, cfg[2], cfg[1], 1960)
		var b := IA.new_world(cfg[0], cfg[2] == null, cfg[2], cfg[1], 1960)
		play(a, 23); play(b, 23)
		SV.save(b, "user://essai.json")
		var r := SV.load("user://essai.json")
		if r[1] != null:
			printerr("erreur ", r[1]); good = false; continue
		var b2: T.World = r[0]
		play(a, a.end_t); play(b2, b2.end_t)
		var diffs := S.differences(S.snapshot(a), S.snapshot(b2))
		var da := SV.world_to_dict(a); var db := SV.world_to_dict(b2)
		da["monde"].erase("market"); db["monde"].erase("market")
		var same_doc := JSON.stringify(da, "", false, true) == JSON.stringify(db, "", false, true)
		printerr("graine %d %s : %s, document %s, valeurs %s" % [cfg[0], str(cfg[2]), "identique" if diffs.is_empty() else str(diffs), "identique au bit près" if same_doc else "écarts au-delà de la 12e décimale",
			", ".join(a.companies.map(func(c): return "%s %.2f M€" % [c.name, c.value() / 1e6]))])
		good = good and diffs.is_empty()
	var bad := SV.load("res://project.godot")
	printerr("fichier invalide : ", bad[1])
	printerr("TOUT BON" if good else "ÉCHEC")
	quit(0 if good else 1)
