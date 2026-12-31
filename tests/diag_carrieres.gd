# 0.16a1 : une carrière se joue-t-elle à la première voiture ? Beaucoup de carrières courtes à lire : une ligne par carrière,
# la valeur de chacun au T4 de chaque année. Le joueur automatique ouvre tour à tour avec chaque carrosserie, dans chaque ville.
#   godot --headless --path . --script res://tests/diag_carrieres.gd -- <première graine> <nombre> [année de fin] [villes]
# villes (0.18a1) : « toutes » (la réserve, tour à tour), « cote », « riviere », « interieur », ou une clé ; sans, la ville d'origine
# Dépouillement : outils/mesures/carrieres.py
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
const CORPS := ["citadine", "berline", "break", "coupe", "utilitaire"]


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var fin := int(a[2]) if a.size() > 2 else 1975
	D.charger()
	var villes := [""]
	for v in D.REGLES_010["visages"]["liste"]:
		if v["cle"] != "":
			villes.append(v["cle"])
	var cartes := [""]
	if a.size() > 3:
		cartes = D.VILLES.keys().filter(func(k): return k != "officielle" and (a[3] == "toutes" or D.VILLES[k]["paysage"] == a[3] or k == a[3]))
	for g in range(int(a[0]), int(a[0]) + int(a[1])):
		var corps: String = CORPS[g % CORPS.size()]
		var ville: String = villes[g % villes.size()]
		var t0 := Time.get_ticks_msec()
		var w = IA.new_world(g, false, null, false, fin, true, "0.10", 1.0, 0.93, ville, cartes[(g * 7) % cartes.size()])
		w.chaine = true
		var bot := T.Company.new("Minerva", true)
		bot.cost_mult = 0.93
		w.companies.insert(0, bot)
		Diag._ouvrir(w, bot, corps)
		w.set_meta("joueur_auto", true)
		var ans := []
		var seul := 0
		while w.t < w.end_t:
			C.advance(w)
			w.news.clear()
			if not w.companies.any(func(c): return c != bot and not c.bankrupt and c.active_models().any(func(m): return m.spec.body == corps)):
				seul += 1
			if w.t % 4 == 0:
				var l := {}
				for c in w.companies:
					l[c.name] = -1 if c.bankrupt else int(c.value() / 1000.0)
				ans.append(l)
		var crises := {}                  # 0.18a3
		for c in w.companies:
			for x in c.crises:
				crises[c.name + " " + x["type"]] = x.merged({"choix": c.carrefours.get("vice", "")})
		print("CARR ", JSON.stringify({"graine": g, "ville": w.visage, "corps": corps, "seul": seul, "ans": ans, "crises": crises, "suivis": w.get_meta("suivis", []), "ms": Time.get_ticks_msec() - t0}))
	print("FINI")
	quit()
