# Valeur des décisions permanentes (règles 0.8a15), mesure et non test. Le « joueur » est le joueur automatique du banc
# (stratégie type) ; les offres des personnages sont laissées à la logique des IA ; par-dessus, la politique étudiée
# prend des décisions permanentes. On compare la valeur de l'entreprise fin 1960 à la même partie sans décision.
#   godot --headless --path . --script res://tests/diag_decisions.gd -- politiques=a,b graines=N strategies=a,b
extends SceneTree
const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const TOUTES := ["libre", "Populaire", "Innovant", "Généraliste", "Premium"]


var regles := "0.8"


func partie(strat: String, g: int, politique: String) -> Array:
	var idx := TOUTES.find(strat)
	var w := IA.new_world(1000 + 37 * g + idx * 7, false, strat, false, 1960, true, regles, 1.0, 0.93)
	var j = w.companies[0]
	var faites := 0
	while w.t < w.end_t:
		var restant: int = w.end_t - w.t
		match politique:
			"outillage_tot":
				if w.t >= 8 and j.outillage_n == 0:
					var o := O.permanente(w, j, "outillage")
					if not o.is_empty() and j.cash >= o["cout"] + 300000.0 and C.execute(w, j, {"cmd": "decide", "kind": "outillage"})["ok"]:
						faites += 1
			"outillage_carte":
				var o := O.permanente(w, j, "outillage")
				if not o.is_empty() and j.cash >= o["cout"] + 300000.0 and O.chiffres(w, j, o).get("retour", INF) <= 0.5 * restant:
					if C.execute(w, j, {"cmd": "decide", "kind": "outillage"})["ok"]:
						faites += 1
			"outillage_tout":
				var o := O.permanente(w, j, "outillage")
				if not o.is_empty() and j.cash >= o["cout"] + 300000.0 and C.execute(w, j, {"cmd": "decide", "kind": "outillage"})["ok"]:
					faites += 1
			"savoir":
				var mieux := {}
				for t in D.TECHS:
					var o := O.permanente(w, j, "transfert", t.key)
					if not o.is_empty() and (mieux.is_empty() or o["prix"] < mieux["prix"]):
						mieux = o
				if not mieux.is_empty() and j.cash >= mieux["prix"] + 500000.0 and C.execute(w, j, {"cmd": "decide", "kind": "transfert", "arg": mieux["tech"]})["ok"]:
					faites += 1
			"presse_favori", "presse_tout":
				for m in j.active_models():
					var o := O.permanente(w, j, "essai", m.name)
					if not o.is_empty() and (politique == "presse_tout" or o["proba"] >= 0.65):
						if C.execute(w, j, {"cmd": "decide", "kind": "essai", "arg": m.name})["ok"]:
							faites += 1
						break
		C.advance(w)
		w.news.clear()
	var vj: float = 0.0 if j.bankrupt else j.value()
	var rang := 1
	for c in w.companies.slice(1):
		if (0.0 if c.bankrupt else c.value()) > vj:
			rang += 1
	return [vj, rang, faites]


func _initialize() -> void:
	D.charger()
	var politiques := ["outillage_tot", "outillage_carte", "outillage_tout", "savoir", "presse_favori", "presse_tout"]
	var graines := 6
	var strategies := ["Populaire", "Innovant", "Généraliste"]
	for arg in OS.get_cmdline_user_args():
		var kv := arg.split("=")
		match kv[0]:
			"politiques": politiques = Array(kv[1].split(","))
			"regles": regles = kv[1]
			"graines": graines = int(kv[1])
			"strategies": strategies = Array(kv[1].split(","))
	var base := {}
	for s in strategies:
		for g in graines:
			base["%s|%d" % [s, g]] = partie(s, g, "aucune")
	var vb := 0.0
	for k in base:
		vb += base[k][0]
	print("sans décision permanente : %.2f M€ en moyenne sur %d parties" % [vb / base.size() / 1e6, base.size()])
	for pol in politiques:
		var ecart := 0.0
		var mieux := 0
		var pire := 0
		var faites := 0
		var rangs := [0, 0, 0]
		for s in strategies:
			for g in graines:
				var r := partie(s, g, pol)
				var b: Array = base["%s|%d" % [s, g]]
				ecart += r[0] - b[0]
				if r[0] > b[0] + 1000.0:
					mieux += 1
				elif r[0] < b[0] - 1000.0:
					pire += 1
				faites += r[2]
				rangs[clampi(r[1] - 1, 0, 2)] += 1
		print("%-16s écart moyen %+6.0f k€ ; mieux %d, pire %d, égal %d ; %.1f décisions par partie ; rangs %s" % [pol, ecart / base.size() / 1000.0,
				mieux, pire, base.size() - mieux - pire, float(faites) / base.size(), str(rangs)])
	quit()
