# Valeur des coups bas (règles 0.9), mesure et non test. Le « joueur » est le joueur automatique du banc (stratégie
# type) ; par-dessus, la politique étudiée tente un coup par an contre le concurrent le mieux valorisé, ou engage un
# service de sécurité. On compare la valeur fin 1960 à la même partie en règles 0.9 sans rien faire (« base »), et
# cette base à la même partie en règles 0.8 (ce que coûtent les coups des concurrents).
#   godot --headless --path . --script res://tests/diag_coups.gd -- politiques=a,b graines=N strategies=a,b
extends SceneTree
const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const K = preload("res://moteur/coups.gd")
const TOUTES := ["libre", "Populaire", "Innovant", "Généraliste", "Premium"]


func _stock(c) -> int:
	var n := 0
	for m in c.active_models():
		n += int(m.stock)
	return n


func partie(strat: String, g: int, politique: String, regles := "0.9") -> Array:
	var idx := TOUTES.find(strat)
	var w := IA.new_world(1000 + 37 * g + idx * 7, false, strat, false, 1960, true, regles, 1.0, 0.93)
	var j = w.companies[0]
	var faits := 0
	var compte := {"depense": 0.0, "recherche": 0.0, "retard": 0.0, "voitures": 0, "reparations": 0.0}
	var decouverts := 0
	var subis := 0
	while w.t < w.end_t:
		if politique == "securite" and not j.securite and w.t >= 8:
			C.execute(w, j, {"cmd": "set_security", "on": true})
		var type := politique.trim_suffix("_vise")
		var vise := politique.ends_with("_vise")
		if type in K.TYPES and w.t >= 8 and (vise or w.t % 4 == 0):
			var cible = null
			for o in w.active():
				if o == j or o.capacity <= 0:
					continue
				# « visé » : le coup n'est tenté que là où il sert. Espionnage : la cible connaît ce que nous cherchons.
				# Débauchage : nous avons un programme en cours et elle aussi. Sabotage : son usine tourne à plein.
				var bon := true
				if vise:
					match type:
						"espionnage": bon = j.research != null and K.tech_a_copier(w, j, o) == j.research
						"debauchage": bon = j.research != null and o.research != null
						"sabotage": bon = int(K.chiffres(w, j, "sabotage", o).get("perte", 0)) > 0
				if bon and (cible == null or o.value() > cible.value()):
					cible = o
			var ch: Dictionary = K.chiffres(w, j, type, cible) if cible != null else {}
			if cible != null and j.cash >= 400000.0 and ch.get("possible", false):
				var r := C.execute(w, j, {"cmd": "coup", "kind": type, "target": cible.name})
				if r["ok"]:
					faits += 1
					compte["depense"] += float(r["cout"])
					if r["decouvert"]:
						decouverts += 1
					if r["reussi"]:
						compte["recherche"] += float(ch.get("gain", ch.get("elan", 0.0)))
						compte["retard"] += float(ch.get("recul", 0.0))
						compte["voitures"] += int(ch.get("perte", 0))
						compte["reparations"] += float(ch.get("reparation", 0.0))
		var avant := {}
		for o in w.active():
			if o != j:
				for ty in K.TYPES:
					avant["%s|%s" % [o.name, ty]] = int(o.coups_mem.get("%s|%s" % [ty, j.name], -99))
		C.advance(w)
		for o in w.active():
			if o != j:
				for ty in K.TYPES:
					if int(o.coups_mem.get("%s|%s" % [ty, j.name], -99)) != int(avant.get("%s|%s" % [o.name, ty], -99)):
						subis += 1
		w.news.clear()
	var vj: float = 0.0 if j.bankrupt else j.value()
	var vr := 0.0                                  # le meilleur concurrent : c'est lui que les coups visent
	for o in w.companies:
		if o != j and not o.bankrupt:
			vr = maxf(vr, o.value())
	return [vj, faits, decouverts, subis, vr, compte]


func _initialize() -> void:
	D.charger()
	var politiques := ["espionnage", "debauchage", "sabotage", "securite"]
	var graines := 6
	var strategies := ["Populaire", "Innovant", "Généraliste"]
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		match kv[0]:
			"politiques": politiques = Array(kv[1].split(","))
			"graines": graines = int(kv[1])
			"strategies": strategies = Array(kv[1].split(","))
	var base := {}
	var v9 := 0.0
	var v8 := 0.0
	var sab := 0
	for s in strategies:
		for g in graines:
			base["%s|%d" % [s, g]] = partie(s, g, "aucune")
			v9 += base["%s|%d" % [s, g]][0]
			sab += base["%s|%d" % [s, g]][3]
			if politiques.has("securite"):
				v8 += partie(s, g, "aucune", "0.8")[0]
	print("base 0.9 : %.2f M€ en moyenne sur %d parties ; %.1f coups tentés contre nous par partie" % [v9 / base.size() / 1e6, base.size(), float(sab) / base.size()])
	if politiques.has("securite"):
		print("mêmes parties en règles 0.8 (sans coups bas) : %.2f M€" % (v8 / base.size() / 1e6))
	for pol in politiques:
		var ecart := 0.0
		var rival := 0.0
		var mieux := 0
		var pire := 0
		var faits := 0
		var dec := 0
		var tot := {"depense": 0.0, "recherche": 0.0, "retard": 0.0, "voitures": 0, "reparations": 0.0}
		for s in strategies:
			for g in graines:
				var r := partie(s, g, pol)
				var b: Array = base["%s|%d" % [s, g]]
				ecart += r[0] - b[0]
				rival += r[4] - b[4]
				if r[0] > b[0] + 1000.0:
					mieux += 1
				elif r[0] < b[0] - 1000.0:
					pire += 1
				faits += r[1]
				dec += r[2]
				for k in tot:
					tot[k] += r[5][k]
		print("%-16s nous %+6.0f k€, premier concurrent %+6.0f k€ ; mieux %d, pire %d, égal %d ; %.1f coups par partie, %.1f découverts" % [pol,
				ecart / base.size() / 1000.0, rival / base.size() / 1000.0, mieux, pire, base.size() - mieux - pire, float(faits) / base.size(), float(dec) / base.size()])
		if faits > 0:
			print("                 par coup : %.0f k€ dépensés (prix, frais, amendes) ; %.0f k€ de recherche gagnés ; %.0f k€ de retard infligé ; %.0f voitures perdues par le concurrent et %.0f k€ de réparations à sa charge" % [
					tot["depense"] / faits / 1000.0, tot["recherche"] / faits / 1000.0, tot["retard"] / faits / 1000.0, float(tot["voitures"]) / faits, tot["reparations"] / faits / 1000.0])
	quit()
