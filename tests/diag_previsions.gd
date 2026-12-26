# 0.16a1 : ce que le jeu annonce au joueur, et ce qui arrive. Un joueur automatique qui exporte ; à chaque trimestre, la
# demande annoncée en ville (E.forecast) et à l'étranger (Export.livrables) contre la demande et les livraisons constatées.
#   godot --headless --path . --script res://tests/diag_previsions.gd -- <première graine> <nombre> [année de fin]
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const T = preload("res://moteur/types.gd")
const Ex = preload("res://moteur/export.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
const CORPS := ["citadine", "berline", "break", "coupe", "utilitaire"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var fin := int(a[2]) if a.size() > 2 else 1962
	D.charger()
	var ville := []
	var dehors := []
	var an := {}
	for g in range(int(a[0]), int(a[0]) + int(a[1])):
		var w = IA.new_world(g, false, null, false, fin, true, "0.10", 1.0, 0.93, "")
		w.chaine = true
		var bot := T.Company.new("Minerva", true)
		bot.cost_mult = 0.93
		w.companies.insert(0, bot)
		Diag._ouvrir(w, bot, CORPS[g % CORPS.size()])
		w.set_meta("joueur_auto", true)
		while w.t < w.end_t and not bot.bankrupt:
			for x in Ex.pays():
				if Ex.ouvert(w, x) and not bot.export.has(x["cle"]) and bot.cash > 1500000.0 + Ex.prix_agence(w, x):
					C.execute(w, bot, {"cmd": "agence_ouvrir", "pays": x["cle"]})
			var annonce := D.psum(E.forecast(w, bot)[0].values())
			var pays := {}
			for cle in bot.export:
				pays[cle] = Ex.livrables(w, bot, Ex.un_pays(cle))["n"]
			C.advance(w)
			w.news.clear()
			var reel := 0.0
			for m in bot.models:
				if not m.retired:
					reel += float(m.last.get("sold", 0)) + float(m.last.get("missed", 0))
			if annonce > 20.0 and reel > 0.0:
				ville.append(reel / annonce)
				var y: int = 1950 + (w.t - 1) / 4
				an[y] = an.get(y, []) + [reel / annonce]
			for cle in pays:
				var b: Dictionary = bot.last.get("export_pays", {}).get(cle, {})
				if pays[cle] > 5.0 and not b.is_empty():
					dehors.append(float(b["n"]) / pays[cle])
	_dire("ville : demande constatée / annoncée", ville)
	_dire("étranger : livré / livrable annoncé", dehors)
	for y in an:
		_dire("   ville %d" % y, an[y])
	quit()


func _dire(quoi: String, v: Array) -> void:
	if v.is_empty():
		print(quoi, " : rien")
		return
	v.sort()
	print("%-40s %4d mesures : 10 %% %.2f, médiane %.2f, 90 %% %.2f ; à ±15 %% près %d %%" % [quoi, v.size(), v[v.size() / 10], v[v.size() / 2], v[v.size() * 9 / 10], roundi(100.0 * v.filter(func(x): return absf(x - 1.0) <= 0.15).size() / v.size())])
