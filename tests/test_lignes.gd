# Les deux lignes de carrosserie (règles 0.9g), sans affichage : leurs effets sur la fiche, le choix au dessin, la ligne
# gardée aux modernisations et à la sauvegarde, celle des concurrents ; aucun effet en règles 0.9f.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _initialize() -> void:
	D.charger()
	print("La fiche")
	var o := E.make_spec("berline", "4s", "eco")
	var a := E.make_spec("berline", "4s", "eco", [], [], "a")
	var b := E.make_spec("berline", "4s", "eco", [], [], "b")
	_verifier(o.ligne == "" and a.ligne == "a" and b.ligne == "b", "trois fiches distinctes")
	_verifier(a.utilite > o.utilite and a.confort > o.confort and a.prestige < o.prestige and a.labor == o.labor, "ronde : plus logeable, plus confortable, moins de prestige")
	_verifier(b.prestige > o.prestige and b.utilite < o.utilite and b.labor > o.labor and b.conso < o.conso and b.vmax > o.vmax, "basse : plus de prestige, moins de place, plus de main-d'œuvre ; plus rapide et plus sobre (Cx)")
	print("    berline 4s eco : utilité %d/%d/%d, prestige %d/%d/%d, conso %.1f/%.1f/%.1f, vmax %d/%d/%d" % [o.utilite, a.utilite, b.utilite, o.prestige, a.prestige, b.prestige, o.conso, a.conso, b.conso, o.vmax, a.vmax, b.vmax])
	_verifier(E.spec_from(b.recipe()) == b and E.spec_from(o.recipe()) == o and o.recipe().size() == 5, "la recette garde la ligne (et reste à cinq éléments sans ligne)")

	print("Au dessin")
	var v := T.World.new(11, true, 1960)
	v.regles = "0.9f"
	var cv := T.Company.new("Minerva", false)
	v.companies.append(cv)
	C.execute(v, cv, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "ouvrier"]})
	var rv := C.execute(v, cv, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	_verifier(rv["ok"] and cv.models[0].spec.ligne == "", "en règles 0.9f : pas de ligne")
	var rv2 := C.execute(v, cv, {"cmd": "design_model", "name": "Autre", "body": "berline", "engine": "4s", "finish": "eco", "price": 6040, "ligne": "b"})
	_verifier(not rv2["ok"], "en 0.9f, une ligne demandée est refusée")
	var w := T.World.new(11, true, 1960)
	w.regles = "0.9g"
	var c := T.Company.new("Minerva", false)
	w.companies.append(c)
	C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "ouvrier"]})
	var r1 := C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true, "ligne": "b"})
	_verifier(r1["ok"] and c.models[0].spec.ligne == "b", "en règles 0.9g : la ligne basse est retenue")
	var r2 := C.execute(w, c, {"cmd": "design_model", "name": "Petite", "body": "citadine", "engine": "bi", "finish": "eco", "price": 4200})
	_verifier(r2["ok"] and c.in_dev()[0].spec.ligne == "a", "sans ligne demandée : la ronde")
	var r3 := C.execute(w, c, {"cmd": "design_model", "name": "X", "body": "coupe", "engine": "4s", "finish": "eco", "price": 9000, "ligne": "z"})
	_verifier(not r3["ok"], "une ligne inconnue est refusée")
	print("Concurrents, modernisation, sauvegarde")
	_verifier(E.ligne_par_defaut(w, T.Company.new("Adler", true)) == "b" and E.ligne_par_defaut(w, T.Company.new("Montclair", true)) == "a", "Adler dessine en ligne basse, Montclair en ligne ronde")
	c.cash += 1000000.0
	for i in 2:
		C.advance(w)
	var s: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(s.companies[0].models[0].spec.ligne == "b", "la partie rechargée garde la ligne basse")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
