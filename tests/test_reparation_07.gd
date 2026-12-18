# Réparation des terrains au chargement (audit 0.7a5, P1/P2).
# Cas : partie valide (intacte), concession sans terrain (fantôme de la 0.7a1), terrain en double, terrain d'un
# autre quartier, terrain inconnu, quartier plein (fermeture), et reprise complète par Jeu.charger().
# Lancer avec un dossier de données isolé, par exemple : XDG_DATA_HOME=/tmp/me_test godot --headless ...
# Code de sortie 1 en cas d'échec.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


## Monde 0.7 de référence : Montclair, Adler, puis Minerva fondée avec deux concessions, 6 trimestres joués.
func _monde() -> Array:
	var w := IA.new_world(11, false, null, false, 1960, true, "0.7")
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["centre", "bourgeois"]})
	for i in 6:
		C.advance(w)
		w.news.clear()
	return [w, j]


## Invariant : chaque concession active a un terrain connu, de son quartier, et aucun terrain n'est partagé.
func _coherent(w: T.World) -> bool:
	var pris := {}
	for c in w.active():
		for k in c.dealers:
			var id = c.lots.get(k)
			if not (id is String and D.LOTS.has(id) and D.LOTS[id].district == k) or pris.has(id):
				return false
			pris[id] = true
	return true


func _etat(w: T.World) -> String:
	return JSON.stringify(SV.world_to_dict(w, {}))


func _initialize() -> void:
	D.charger()
	# 1. une partie valide n'est pas modifiée
	var m := _monde()
	var w: T.World = m[0]
	var avant := _etat(w)
	var notes := E.repair_lots(w)
	_verifier(notes.is_empty() and _etat(w) == avant and _coherent(w), "partie valide : aucune modification")

	# 2. concession fantôme (terrain retiré) : reçoit un terrain libre de son quartier, sans frais
	m = _monde()
	w = m[0]
	var j: T.Company = m[1]
	var perdu: String = j.lots["bourgeois"]
	j.lots.erase("bourgeois")
	var cov_fantome := E.coverage(j, D.DISTRICT["bourgeois"])
	var cash := j.cash
	var book := j.dealer_book
	notes = E.repair_lots(w)
	_verifier(notes.size() == 1 and j.lots.get("bourgeois") == perdu and _coherent(w), "fantôme : terrain rendu (%s)" % perdu)
	_verifier(j.cash == cash and j.dealer_book == book, "fantôme : réparation sans frais")
	_verifier(E.coverage(j, D.DISTRICT["bourgeois"]) < cov_fantome + 1e-9, "fantôme : la couverture n'est plus celle d'un quartier entier gratuit (%.3f → %.3f)" % [cov_fantome, E.coverage(j, D.DISTRICT["bourgeois"])])

	# 3. terrain en double : le premier qui le revendique le garde, l'autre reçoit un terrain libre
	m = _monde()
	w = m[0]
	j = m[1]
	var mont: T.Company = w.companies[1]
	var k_m: String = E.dealer_keys(mont)[0]
	var id_m: String = mont.lots[k_m]
	if not j.dealers.has(k_m):
		j.dealers.append(k_m)
	j.lots[k_m] = id_m
	notes = E.repair_lots(w)
	_verifier(_coherent(w) and (j.lots.get(k_m, "") != mont.lots.get(k_m, "") or not j.dealers.has(k_m)), "double : un seul propriétaire par terrain (%s)" % id_m)

	# 4. terrain d'un autre quartier, et terrain inconnu
	m = _monde()
	w = m[0]
	j = m[1]
	j.lots["centre"] = D.LOTS_IN["touristique"][0]
	j.lots["bourgeois"] = "t999"
	notes = E.repair_lots(w)
	_verifier(notes.size() == 2 and _coherent(w) and D.LOTS[j.lots["centre"]].district == "centre", "mauvais quartier et terrain inconnu : réaffectés")

	# 5. quartier plein : la concession est fermée comme une fermeture ordinaire
	m = _monde()
	w = m[0]
	j = m[1]
	var plein := ""
	for d in D.DISTRICTS:
		if plein == "" and not j.dealers.has(d.key):
			plein = d.key
	for id in D.LOTS_IN[plein]:
		if E.lot_owner(w, id) == null:
			var bouche := T.Company.new("Bouche-trou %s" % id, true)
			bouche.dealers = [plein]
			bouche.lots = {plein: id}
			w.companies.append(bouche)
	j.dealers.append(plein)
	j.dealer_book += D.DEALER_OPEN
	var n_av := j.dealers.size()
	book = j.dealer_book
	cash = j.cash
	notes = E.repair_lots(w)
	var nbv := book / n_av
	_verifier(not j.dealers.has(plein) and _coherent(w), "quartier plein (%s) : concession fermée" % plein)
	_verifier(is_equal_approx(j.dealer_book, book - nbv) and j.cash == cash, "quartier plein : valeur comptable sortie en cession, trésorerie intacte")

	# 6. reprise complète : sauvegarde 0.7 abîmée, rechargée par Jeu.charger()
	m = _monde()
	w = m[0]
	j = m[1]
	var doc := SV.world_to_dict(w, {"joueur": 0})
	for cd in doc["monde"]["companies"]:
		if cd["name"] == "Minerva":
			cd["lots"].erase("bourgeois")
	var f := FileAccess.open("user://motor_empire_sauvegarde.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(doc))
	f.close()
	var jeu = load("res://jeu/jeu.gd").new()
	var ok: bool = jeu.charger()
	var journal_ok := false
	for e in jeu.world.journal:
		if String(e[1]).begins_with("Réparation de la sauvegarde"):
			journal_ok = true
	_verifier(ok and _coherent(jeu.world) and journal_ok, "Jeu.charger : sauvegarde réparée et réparation inscrite au journal")
	for t in 4:
		C.advance(jeu.world)
	_verifier(_coherent(jeu.world), "4 trimestres après la reprise : terrains toujours cohérents")
	jeu.free()

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
