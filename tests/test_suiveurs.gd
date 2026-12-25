# 0.14a4, sans affichage : les concurrents suivent le joueur sur un segment qui rapporte (moteur/ia.gd, bloc
# « suiveurs » de regles_010). Un joueur ouvre avec une berline dans les beaux quartiers : un concurrent met une
# berline en chantier bien avant son rythme de deux ans, le mieux placé d'abord, et la nouvelle le dit ; rien quand le
# segment ne rapporte pas, quand un concurrent y est déjà, sans joueur, ni dans les règles d'avant.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


## Une partie contre Montclair et Adler ; le joueur ouvre dans les beaux quartiers avec la voiture donnée.
func _partie(graine: int, corps: String, moteur: String, finition: String, prix: int, regles := "0.10") -> T.World:
	var w: T.World = IA.new_world(graine, false, null, false, 1960, true, regles, 1.0, 1.0, "")
	var j := T.Company.new("Minerva", false)
	w.companies.insert(0, j)
	var lots := {}
	for q in ["bourgeois", "touristique"]:
		lots[q] = E.free_lots(w, q)[0]
	C.execute(w, j, {"cmd": "found", "capacity": 200, "dealers": ["bourgeois", "touristique"], "lots": lots})
	C.execute(w, j, {"cmd": "design_model", "name": "Première", "body": corps, "engine": moteur, "finish": finition,
			"price": prix, "immediate": true})
	return w


func _en_chantier(w: T.World, corps: String) -> Array:
	var qui := []
	for c in w.companies:
		if c.is_ai:
			for m in c.active_models() + c.in_dev():
				if m.spec.body == corps:
					qui.append(c.name)
	return qui


func _initialize() -> void:
	D.charger()
	var p: Dictionary = D.REGLES_010.get("suiveurs", {})
	_verifier(not p.is_empty() and int(p["delai"]) < 8 and float(p["marge"]) > 0.0, "les réglages des suiveurs sont dans regles_010")

	print("Une berline seule dans les beaux quartiers")
	var w := _partie(31, "berline", "6", "luxe", 15150)
	var j: T.Company = w.companies[0]
	_verifier(_en_chantier(w, "berline").is_empty(), "au départ, aucun concurrent n'a de berline")
	var suivi_t := -1
	var nouvelle := ""
	var convoite_vu := false
	var avant_des_t := true
	for t in 8:
		if IA.segment_convoite(w, w.companies[1]) == "berline":
			convoite_vu = true
			if w.t < int(p["des_t"]):
				avant_des_t = false
		C.advance(w)
		for n in w.news:
			if "met en chantier une berline" in String(n):
				nouvelle = String(n)
		w.news.clear()
		if suivi_t < 0 and not _en_chantier(w, "berline").is_empty():
			suivi_t = w.t
	_verifier(convoite_vu and avant_des_t, "la berline du joueur est repérée comme un segment qui rapporte, pas avant le trimestre %d" % int(p["des_t"]))
	_verifier(suivi_t > 0 and suivi_t <= int(p["delai"]) + 1, "un concurrent met une berline en chantier dès le trimestre %d (sans la règle : le neuvième)" % suivi_t)
	_verifier(nouvelle != "" and "votre succès" in nouvelle, "la nouvelle le dit : « %s »" % nouvelle)
	var suiveurs := _en_chantier(w, "berline")
	var premier: String = suiveurs[0] if not suiveurs.is_empty() else ""
	var communs := {}
	for c in w.companies:
		if c.is_ai:
			communs[c.name] = c.dealers.filter(func(k): return j.dealers.has(k)).size()
	var mieux_place := true
	for nom in communs:
		if communs[nom] > communs.get(premier, 0):
			mieux_place = false
	_verifier(premier != "" and mieux_place, "c'est le mieux placé qui répond : %s (quartiers en commun avec le joueur : %s)" % [premier, str(communs)])
	_verifier(IA.segment_convoite(w, w.companies[1]) == "", "une fois la berline concurrente en chantier, le segment n'est plus à prendre")
	var suivis := 0
	for c in w.companies:
		suivis += int(c.ai_mem.get("suivi", 0))
	_verifier(suivis == 1, "une seule réponse pour ce segment (%d)" % suivis)

	print("Ce qui ne déclenche rien")
	var w2 := _partie(31, "berline", "6", "luxe", 15150)
	w2.companies[0].models[0].last["sold"] = 2
	w2.companies[0].models[0].q_on_sale = 4
	w2.t = 5
	_verifier(IA.segment_convoite(w2, w2.companies[1]) == "", "deux berlines vendues par trimestre : le segment ne rapporte pas assez pour être suivi")
	w2.companies[0].models[0].last["sold"] = 200
	_verifier(IA.segment_convoite(w2, w2.companies[1]) == "berline", "deux cents : il l'est")
	w2.companies[0].models[0].q_on_sale = 1
	_verifier(IA.segment_convoite(w2, w2.companies[1]) == "", "une voiture en vente depuis un trimestre seulement : on attend de voir")
	w2.companies[0].models[0].q_on_sale = 4
	w2.t = 1
	_verifier(IA.segment_convoite(w2, w2.companies[1]) == "", "rien avant le trimestre %d" % int(p["des_t"]))
	w2.t = 5
	var corps_montclair: String = w2.companies[1].models[0].spec.body
	var w3 := _partie(31, corps_montclair, w2.companies[1].models[0].spec.engine, w2.companies[1].models[0].spec.finish, int(w2.companies[1].models[0].price))
	w3.companies[0].models[0].last["sold"] = 300
	w3.companies[0].models[0].q_on_sale = 4
	w3.t = 5
	_verifier(IA.segment_convoite(w3, w3.companies[2]) == "", "une %s comme celle de Montclair : le segment est déjà disputé" % corps_montclair)
	var w4: T.World = IA.new_world(31, true, null, false, 1960, true, "0.10")
	w4.t = 5
	_verifier(IA.segment_convoite(w4, w4.companies[1]) == "", "sans joueur à la main, les concurrents ne suivent personne")
	var w5 := _partie(31, "berline", "6", "luxe", 15150, "0.9g")
	var suivi_09 := false
	for t in 7:
		C.advance(w5)
		for n in w5.news:
			if "met en chantier" in String(n):
				suivi_09 = true
		w5.news.clear()
	_verifier(not suivi_09 and _en_chantier(w5, "berline").is_empty(), "règles 0.9g : rien de tout cela, pas de berline concurrente avant le rythme habituel")

	print("Sauvegarde")
	var lu: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w))))
	var wl: T.World = lu[0] if lu.size() > 0 and lu[0] is T.World else null
	var suivis_l := 0
	if wl != null:
		for c in wl.companies:
			suivis_l += int(c.ai_mem.get("suivi", 0))
	_verifier(wl != null and suivis_l == 1 and IA.segment_convoite(wl, wl.companies[1]) == "", "la partie relue garde la réponse en cours")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
