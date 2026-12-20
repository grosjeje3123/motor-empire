# Les campagnes de publicité (règles 0.9g), sans affichage : lancement et refus, effets sur les ventes et la
# notoriété, coût payé chaque trimestre, durée, arrêt, sauvegarde ; puis ce que rapporte chaque campagne dans une
# partie type (même graine, avec et sans).
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const IA = preload("res://moteur/ia.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


## Une partie type : le joueur (en automatique) et les deux concurrents, arrivée au trimestre t.
func _partie(graine: int, t: int) -> T.World:
	var w: T.World = IA.new_world(graine, true, null, true, 1960, true, "0.9g", 1.0, 0.93)
	while w.t < t:
		C.advance(w)
	return w


func _ventes(w: T.World, c: T.Company, nom: String, q: String) -> float:
	var d: D.District = D.DISTRICT[q]
	var s := 0.0
	for r in E.district_shares(w, d):
		if r[0] == c and r[1] is T.Model and r[1].base_name == nom:
			s += r[2]
	return s * d.buyers(w.t)


func _initialize() -> void:
	D.charger()
	var w := _partie(4242, 8)
	var c: T.Company = w.companies[0]
	var m: T.Model = c.active_models()[0]
	var nom := m.base_name
	print("Lancement")
	var r0 := C.execute(w, c, {"cmd": "campaign_start", "type": "radio", "duree": 2})
	_verifier(not r0["ok"], "la radio n'est pas proposée avant 1953 (%s)" % r0["message"])
	var r1 := C.execute(w, c, {"cmd": "campaign_start", "type": "journal", "duree": 5, "cible": nom})
	_verifier(not r1["ok"], "pas plus de quatre trimestres")
	var r2 := C.execute(w, c, {"cmd": "campaign_start", "type": "lancement", "duree": 2, "cible": nom})
	_verifier(not r2["ok"], "l'offre de lancement dure un trimestre")
	var avant_b := _ventes(w, c, nom, "bourgeois")
	var avant_o := _ventes(w, c, nom, "ouvrier")
	var r3 := C.execute(w, c, {"cmd": "campaign_start", "type": "journal", "duree": 2, "cible": nom})
	_verifier(r3["ok"] and c.campagnes.size() == 1, "annonces dans L'Écho pour la %s, deux trimestres" % nom)
	var apres_b := _ventes(w, c, nom, "bourgeois")
	var apres_o := _ventes(w, c, nom, "ouvrier")
	_verifier(apres_b > avant_b * 1.03 and absf(apres_o - avant_o) < 1e-6, "elle attire chez les bourgeois (%.1f → %.1f), pas chez les ouvriers" % [avant_b, apres_b])
	var r4 := C.execute(w, c, {"cmd": "campaign_start", "type": "journal", "duree": 1, "cible": nom})
	_verifier(not r4["ok"], "la même campagne ne se lance pas deux fois")
	var q: String = c.dealers[0]
	var r5 := C.execute(w, c, {"cmd": "campaign_start", "type": "portes_ouvertes", "duree": 1, "cible": q})
	var r6 := C.execute(w, c, {"cmd": "campaign_start", "type": "affiches", "duree": 3})
	_verifier(r5["ok"] and r6["ok"] and c.campagnes.size() == 3, "portes ouvertes (%s) et affiches en plus" % q)
	var cout := E.cout_campagnes(c)
	_verifier(absf(cout - (20000.0 + 15000.0 + 12000.0)) < 1.0, "elles coûtent %s ce trimestre" % str(cout))
	print("Trimestres")
	var aw0 := c.awareness
	C.advance(w)
	_verifier(c.campagnes.size() == 2 and c.campagnes.all(func(x): return x["type"] != "portes_ouvertes"), "un trimestre plus tard, les portes ouvertes sont finies")
	_verifier(c.awareness >= aw0 - 0.02, "la notoriété tient (%.3f → %.3f)" % [aw0, c.awareness])
	var s: T.World = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w, {}))))[0]
	_verifier(s.companies[0].campagnes.size() == 2 and int(s.companies[0].campagnes[0]["reste"]) == int(c.campagnes[0]["reste"]), "la partie rechargée garde ses campagnes et ce qui leur reste")
	var r7 := C.execute(w, c, {"cmd": "campaign_stop", "index": 0})
	_verifier(r7["ok"] and c.campagnes.size() == 1, "une campagne s'arrête quand on veut")
	var v := _partie(4242, 8)
	var r8 := C.execute(v, v.companies[0], {"cmd": "campaign_start", "type": "affiches", "duree": 1})
	v.regles = "0.9f"
	var r9 := C.execute(v, v.companies[0], {"cmd": "campaign_start", "type": "affiches", "duree": 1})
	_verifier(r8["ok"] and not r9["ok"], "en règles 0.9f : pas de campagnes")

	print("Ce que rapporte chaque campagne (résultat cumulé sur quatre trimestres, mêmes graines, 1952–1953)")
	for type in ["affiches", "journal", "portes_ouvertes", "lancement", "radio"]:
		var gains := []
		for g in [11, 12, 13, 14]:
			var t0 := 13 if type == "radio" else 8
			var a := _partie(500 + g, t0)
			var b := _partie(500 + g, t0)
			var ca: T.Company = a.companies[0]
			var cb: T.Company = b.companies[0]
			if cb.active_models().is_empty():
				continue
			var p: Dictionary = D.CAMPAGNES[type]
			var cible = null
			if p["cible"] == "modele":
				cible = cb.active_models()[0].base_name
			elif p["cible"] == "quartier":
				cible = cb.dealers[0]
			C.execute(b, cb, {"cmd": "campaign_start", "type": type, "duree": int(p.get("duree_max", 4)), "cible": cible})
			var sa := 0.0
			var sb := 0.0
			for i in 4:
				C.advance(a)
				C.advance(b)
				sa += ca.last.get("profit", 0.0)
				sb += cb.last.get("profit", 0.0)
			gains.append(sb - sa)
		var tot := 0.0
		for x in gains:
			tot += x
		print("    %-16s %s par partie : %s" % [type, "%+.0f F en moyenne" % (tot / maxf(1, gains.size())), str(gains.map(func(x): return int(round(x))))])
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
