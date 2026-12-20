# Plusieurs concessions dans un même quartier (règles 0.9g), sans affichage : ouverture sur un terrain libre, portée
# (la meilleure, pas la somme), frais fixes, places du hall, notoriété, fermeture, sauvegarde ; rien en règles 0.9f.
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
	C.execute(w, c, {"cmd": "found", "capacity": 300, "dealers": ["centre", "ouvrier"], "lots": {"centre": "t3", "ouvrier": "t16"}})
	C.execute(w, c, {"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	C.execute(w, c, {"cmd": "design_model", "name": "Petite", "body": "citadine", "engine": "bi", "finish": "eco", "price": 4200, "immediate": true})
	c.cash += 2000000.0
	C.advance(w)
	return [w, c]


func _initialize() -> void:
	D.charger()
	var x := _monde("0.9f")
	var r0 := C.execute(x[0], x[1], {"cmd": "dealer_open", "district": "centre", "lot": "t2"})
	_verifier(not r0["ok"], "en règles 0.9f : une seule concession par quartier")
	var mw := _monde("0.9g")
	var w: T.World = mw[0]
	var c: T.Company = mw[1]
	print("Ouverture")
	var pv := E.dealer_forecast(w, c, "centre", "t2")
	_verifier(pv.get("annexe", false) and pv["prix"] == E.dealer_cost(w, "t2"), "la prévision d'une deuxième concession au centre (%s, %+d clients)" % [str(pv["prix"]), int(pv["clients"])])
	var cash0 := c.cash
	var fixes0 := D.psum(E.frais_concessions(w, c))
	var cov0 := E.coverage(c, D.DISTRICT["residentiel"])
	var places0: int = c.halls["centre"]["places"]
	var r := C.execute(w, c, {"cmd": "dealer_open", "district": "centre", "lot": "t2"})
	_verifier(r["ok"] and c.annexes.size() == 1 and absf(cash0 - c.cash - E.dealer_cost(w, "t2")) < 1.0, "deuxième concession au centre, face à la mairie, payée %s" % str(cash0 - c.cash))
	_verifier(E.lot_owner(w, "t2") == c and not E.free_lots(w, "centre").has("t2"), "le terrain est pris")
	_verifier(D.psum(E.frais_concessions(w, c)) > fixes0, "ses frais fixes s'ajoutent")
	_verifier(c.halls["centre"]["places"] > places0, "le hall du centre gagne des places (%d → %d)" % [places0, c.halls["centre"]["places"]])
	var cov1 := E.coverage(c, D.DISTRICT["residentiel"])
	_verifier(cov1 >= cov0, "elle porte vers le résidentiel au moins autant (%.3f → %.3f)" % [cov0, cov1])
	var aw_centre := E.coverage(c, D.DISTRICT["centre"]) / c.awareness
	_verifier(aw_centre <= 1.0 + 1e-9, "dans son quartier, la portée reste la meilleure des deux, sans s'additionner (%.3f)" % aw_centre)
	var r2 := C.execute(w, c, {"cmd": "dealer_open", "district": "centre", "lot": "t17"})
	_verifier(r2["ok"] and c.annexes.size() == 2, "une troisième, sur l'autre terrain face à la mairie")
	C.advance(w)
	_verifier(w.t == 2 and c.last.has("profit"), "le trimestre se joue avec trois concessions au centre")
	print("Sauvegarde et fermeture")
	var s: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(s.companies[0].annexes.size() == 2 and E.lot_owner(s, "t17") == s.companies[0], "la partie rechargée garde ses deux concessions en plus")
	var book0 := c.dealer_book
	var r3 := C.execute(w, c, {"cmd": "annex_close", "lot": "t17"})
	_verifier(r3["ok"] and c.annexes.size() == 1 and c.dealer_book < book0 and E.lot_owner(w, "t17") == null, "on ferme la troisième : le terrain se libère")
	var r4 := C.execute(w, c, {"cmd": "dealer_close", "district": "centre"})
	_verifier(r4["ok"] and c.annexes.is_empty() and not c.dealers.has("centre") and E.lot_owner(w, "t2") == null, "fermer le centre ferme aussi ce qui reste du quartier")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
