# Valeur des décisions d'offres (règles 0.8). Le « joueur » est le joueur automatique du banc (stratégie type) ;
# entre deux trimestres, ses offres en attente reçoivent la réponse de la politique étudiée ; les offres laissées
# de côté sont tranchées par la logique des IA (« contexte »). « cartes » : un joueur attentif qui suit les chiffres
# affichés. Critère visé : « cartes » bat « tout » (tout accepter) et « rien » (tout refuser).
#   godot --headless --path . --script res://tests/diag_politiques.gd -- mode=politiques|familles|cartes graines=N strategies=a,b,c
# « detail=1 » écrit aussi une ligne par partie (graine, valeur, rang, offres acceptées).
# « politiques=a,b » choisit les politiques comparées à l'IA du jeu, dont « carte:<famille> » (suivre la carte pour cette
# famille seulement) ; « trace=<famille> » écrit chaque offre de cette famille avec les chiffres de sa carte.
extends SceneTree
const D = preload("res://moteur/D.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const O = preload("res://moteur/offres.gd")
const TOUTES := ["libre", "Populaire", "Innovant", "Généraliste", "Premium"]
const FAMILLES := ["flotte", "pret", "outillage", "terrain", "transfert", "essai", "revendication"]

var trace := ""          # « trace=terrain » : une ligne par offre de cette famille, avec les chiffres de sa carte


## Un joueur attentif qui suit les chiffres affichés sur la carte.
func carte_dit_oui(w, j, o: Dictionary) -> bool:
	var ch := O.chiffres(w, j, o)
	var restant: int = w.end_t - w.t
	match o["type"]:
		"flotte": return ch.get("total", 0.0) > 0.0 and ch.get("util", 1.0) < 0.9
		"pret": return true
		"outillage": return ch.get("retour", INF) <= 0.5 * restant
		"terrain": return 0.5 * (ch.get("marge", 0.0) + ch.get("marge_terme", ch.get("marge", 0.0))) * mini(20, restant) > o["prix"]
		"transfert": return not (o["rivaux"] as Array).is_empty() or (ch.get("trimestres", 0.0) > 6 and j.cash >= 2.0 * o["prix"])
		"essai": return ch.get("proba", 0.5) > 0.5
		"revendication": return o["prime"] <= ch.get("esperance", 0.0)
	return false


func partie(strat: String, g: int, politique: String) -> Dictionary:
	var idx := TOUTES.find(strat)
	var graine := 1000 + 37 * g + idx * 7
	var w := IA.new_world(graine, strat == "libre", null if strat == "libre" else strat, false, 1960, true, "0.8", 1.0, 0.93)
	var j = w.companies[0]
	var h := RandomNumberGenerator.new()
	h.seed = hash([graine, "politique"])
	var vues := {}
	var oui_n := {}
	while w.t < w.end_t:
		for o in O.pendantes(w, j):
			var typ: String = o["type"]
			vues[typ] = vues.get(typ, 0) + 1
			var rep := ""          # "" : laissée à la logique des IA
			if politique == "tout":
				rep = "oui"
			elif politique == "rien":
				rep = "non"
			elif politique == "hasard":
				rep = "oui" if h.randf() < 0.5 else "non"
			elif politique == "cartes" or politique == "carte:" + typ:
				rep = "oui" if carte_dit_oui(w, j, o) else "non"
			elif politique == "oui:" + typ:
				rep = "oui"
			elif politique == "non:" + typ:
				rep = "non"
			if typ == trace:
				print("      t=%d %s : %s | carte %s | réponse %s | trésorerie %d k€" % [w.t, typ, O.resume(o), O.chiffres(w, j, o), rep, int(j.cash / 1000.0)])
			if rep == "oui" and O.impossible(w, j, o) == "":
				O.accepter(w, j, o["id"])
				oui_n[typ] = oui_n.get(typ, 0) + 1
				if typ == "essai" and o.get("gagne", false):
					oui_n["essai_gagné"] = oui_n.get("essai_gagné", 0) + 1
			elif rep != "":
				O.refuser(w, j, o["id"])
				if typ == "revendication" and o.get("greve", false):
					oui_n["grève"] = oui_n.get("grève", 0) + 1
		C.advance(w)
		w.news.clear()
	var vj: float = 0.0 if j.bankrupt else j.value()
	var rang := 1
	for c in w.companies.slice(1):
		if (0.0 if c.bankrupt else c.value()) > vj:
			rang += 1
	var ctx := {}
	for k in j.ai_mem:
		if String(k).begins_with("offres_"):
			ctx[k] = j.ai_mem[k]
	return {"v": vj, "rang": rang, "faillite": j.bankrupt, "vues": vues, "oui": oui_n, "ctx": ctx}

func _init() -> void:
	D.charger()
	var args := {}
	for a in OS.get_cmdline_user_args():
		var p := a.split("=")
		args[p[0]] = p[1]
	var n := int(args.get("graines", "6"))
	var strats: Array = Array(String(args.get("strategies", ",".join(TOUTES))).split(","))
	var politiques := ["contexte", "tout", "rien", "hasard", "cartes"]
	trace = args.get("trace", "")
	if args.has("politiques"):
		politiques = ["contexte"] + Array(String(args["politiques"]).split(","))
	elif args.get("mode", "politiques") == "cartes":
		politiques = ["contexte", "cartes"]
	if args.get("mode", "politiques") == "familles":
		politiques = ["contexte"]
		for f in FAMILLES:
			politiques.append("oui:" + f)
			politiques.append("non:" + f)
	var base := {}
	for pol in politiques:
		var somme := 0.0
		var rangs := [0, 0, 0]
		var faillites := 0
		var mieux := 0
		var pire := 0
		var diff := 0.0
		var vues := {}
		var oui_n := {}
		var ctx := {}
		var par_strat := {}
		for s in strats:
			for g in n:
				var r := partie(s, g, pol)
				var cle := "%s/%d" % [s, g]
				if args.has("detail"):
					print("   %-10s %-12s graine %d : %.2f M€, rang %d, oui %s" % [pol, s, 1000 + 37 * g + TOUTES.find(s) * 7, r["v"] / 1e6, r["rang"], r["oui"]])
				if pol == "contexte":
					base[cle] = r["v"]
				somme += r["v"]
				par_strat[s] = par_strat.get(s, 0.0) + r["v"] / n
				rangs[r["rang"] - 1] += 1
				faillites += 1 if r["faillite"] else 0
				var d: float = r["v"] - base.get(cle, r["v"])
				diff += d
				if d > 1000.0:
					mieux += 1
				elif d < -1000.0:
					pire += 1
				for k in r["vues"]:
					vues[k] = vues.get(k, 0) + r["vues"][k]
				for k in r["oui"]:
					oui_n[k] = oui_n.get(k, 0) + r["oui"][k]
				for k in r["ctx"]:
					ctx[k] = ctx.get(k, 0) + r["ctx"][k]
		var tot: int = strats.size() * n
		var det := ""
		for s in strats:
			det += " %s %.2f" % [s.left(4), par_strat[s] / 1e6]
		print("%-18s valeur %.2f M€ | rangs %s | faillites %d | contre contexte : %+.0f k€ en moyenne, mieux %d, pire %d, égal %d | par stratégie :%s | vues %s | oui %s | ia %s" % [
				pol, somme / tot / 1e6, rangs, faillites, diff / tot / 1e3, mieux, pire, tot - mieux - pire, det, vues, oui_n, ctx])
	quit(0)
