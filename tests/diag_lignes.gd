# Banc des lignes de carrosserie (règles 0.9g) : pour chaque type de voiture, la part de marché d'un même modèle en ligne
# ronde et en ligne basse, quartier par quartier, au même prix, dans des parties automatiques arrivées en 1953.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")


func _initialize() -> void:
	D.charger()
	var tot := {}
	for g in 3:
		var w: T.World = IA.new_world(2000 + 37 * g, false, "Généraliste", false, 1960, true, "0.9g", 1.0, 0.93)
		for i in 8:
			C.advance(w)
		var c: T.Company = w.companies[0]
		for body in D.BODIES:
			var eng: String = D.BODIES[body].engines[1] if D.BODIES[body].engines.size() > 1 else D.BODIES[body].engines[0]
			var res := {}
			for lg in ["a", "b"]:
				var spec := E.make_spec(body, eng, "eco", [], c.passive_techs(), lg)
				res[lg] = spec
			for d in D.DISTRICTS:
				var ua := E.utility_base(res["a"], c, d, w)
				var ub := E.utility_base(res["b"], c, d, w)
				var cle := "%s|%s" % [body, d.key]
				var l: Array = tot.get(cle, [0.0, 0.0, 0.0])
				# écart d'utilité ramené en francs : ce qu'il faudrait baisser le prix de la moins bonne pour l'égaler
				var k: float = d.beta / d.budget(w.t)          # utilité perdue par franc de prix
				l[0] += (ub - ua) / k                           # écart en francs : ce que vaut la basse de plus que la ronde
				l[1] += E.unit_cost(res["b"], c, w) - E.unit_cost(res["a"], c, w)
				l[2] += 1
				tot[cle] = l
	print("ce que la ligne basse vaut de plus que la ronde pour l'acheteur, en francs, et son surcoût de fabrication (1952, 3 parties) :")
	for body in D.BODIES:
		var t := "  %-11s" % body
		for d in D.DISTRICTS:
			var l: Array = tot["%s|%s" % [body, d.key]]
			t += "  %s %+5.0f" % [d.key.left(5), l[0] / l[2]]
		var l0: Array = tot["%s|%s" % [body, D.DISTRICTS[0].key]]
		t += "   surcoût %+.0f F" % (l0[1] / l0[2])
		print(t)
	quit()
