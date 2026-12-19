# Une sauvegarde 0.6 (sans terrains dans le moteur) se reprend en règles 0.7.
extends SceneTree
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const E = preload("res://moteur/moteur.gd")

func _init() -> void:
	D.charger()
	var w := IA.new_world(3, false, null, false, 1960, true, "0.6")
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	print(C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["centre", "ouvrier"]})["message"])
	for i in 6:
		C.advance(w)
	var doc := SV.world_to_dict(w, {"joueur": 0, "lots": {"Minerva|centre": "t2"}})
	doc["monde"].erase("regles")
	for c in doc["monde"]["companies"]:
		c.erase("lots")
	var f := FileAccess.open("user://motor_empire_sauvegarde.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(doc))
	f.close()
	var jeu = load("res://jeu/jeu.gd").new()
	var ok: bool = jeu.charger()
	print("repris : ", ok, " règles ", jeu.world.regles)
	for c in jeu.world.companies:
		print("  ", c.name, " ", E.dealer_keys(c), " ", c.lots)
	var bon: bool = ok and jeu.world.regles == jeu.REGLES and jeu.joueur.lots.get("centre") == "t2"
	for c in jeu.world.companies:
		for k in c.dealers:
			bon = bon and c.lots.has(k)
	for t in 4:
		C.advance(jeu.world)
	print("4 trimestres après reprise : ", jeu.world.date(), " — ", "TOUT BON" if bon else "ÉCHEC")
	jeu.free()
	quit(0 if bon else 1)
