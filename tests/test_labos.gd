# Les équipes de recherche en plus (règles 0.9g), sans affichage : embauche, deux programmes menés de front, salaires
# et budgets comptés, technologie acquise par l'équipe, équipe libérée, sauvegarde ; une seule équipe en règles 0.9f.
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


func _monde(regles: String) -> Array:
	var w := T.World.new(11, true, 1960)
	w.regles = regles
	var c := T.Company.new("Minerva", false)
	w.companies.append(c)
	C.execute(w, c, {"cmd": "found", "capacity": 200, "dealers": ["residentiel", "ouvrier"]})
	C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	c.cash += 3000000.0
	return [w, c]


func _initialize() -> void:
	D.charger()
	var x := _monde("0.9f")
	_verifier(not C.execute(x[0], x[1], {"cmd": "lab_hire"})["ok"], "en règles 0.9f : une seule équipe")
	var mw := _monde("0.9g")
	var w: T.World = mw[0]
	var c: T.Company = mw[1]
	var possibles := []
	for t in D.TECHS:
		if t.year <= w.year() + 1 and not c.techs.has(t.key) and E.tech_terms(w, c, t.key)[0]:
			possibles.append(t.key)
	_verifier(possibles.size() >= 2, "deux programmes à portée en 1950 : %s" % str(possibles.slice(0, 3)))
	var a: String = possibles[0]
	var b: String = possibles[1]
	C.execute(w, c, {"cmd": "set_research", "tech": a})
	C.execute(w, c, {"cmd": "set_rd_budget", "amount": 60000})
	var r1 := C.execute(w, c, {"cmd": "lab_hire"})
	_verifier(r1["ok"] and c.labos.size() == 1, "une deuxième équipe embauchée (%s)" % r1["message"])
	var r2 := C.execute(w, c, {"cmd": "lab_set", "index": 0, "tech": a, "budget": 60000})
	_verifier(not r2["ok"], "elle ne peut pas mener le même programme que la première")
	var r3 := C.execute(w, c, {"cmd": "lab_set", "index": 0, "tech": b, "budget": 60000})
	_verifier(r3["ok"] and c.labos[0]["tech"] == b, "elle mène %s" % b)
	C.execute(w, c, {"cmd": "lab_hire"})
	_verifier(not C.execute(w, c, {"cmd": "lab_hire"})["ok"], "deux équipes en plus au plus")
	C.execute(w, c, {"cmd": "lab_fire", "index": 1})
	var salaire: float = E.salaire_labo(w)
	C.advance(w)
	_verifier(c.rd_progress.get(a, 0.0) > 0 and c.rd_progress.get(b, 0.0) > 0, "deux programmes avancent le même trimestre (%s, %s)" % [str(c.rd_progress.get(a, 0.0)), str(c.rd_progress.get(b, 0.0))])
	_verifier(c.last["rd"] >= 60000.0 + salaire + minf(60000.0, c.rd_progress.get(b, 0.0)) - 1.0, "la recherche coûte les deux budgets et le salaire (%s)" % str(c.last["rd"]))
	var s: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(s.companies[0].labos.size() == 1 and s.companies[0].labos[0]["tech"] == b, "la partie rechargée garde l'équipe et son programme")
	var n := 0
	while not c.techs.has(b) and n < 20:
		C.advance(w)
		n += 1
	_verifier(c.techs.has(b) and c.labos[0]["tech"] == "", "%s acquise au bout de %d trimestres de plus ; l'équipe est libre" % [b, n])
	C.advance(w)
	_verifier(c.last["rd"] >= salaire - 1.0, "une équipe sans programme coûte encore son salaire")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
