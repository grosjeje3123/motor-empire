# 0.15a2 : que devient Bellandi ? Une carrière automatique ; une ligne par trimestre depuis son arrivée :
# ventes, prix, capacité, concessions, résultat, caisse, dette, et ce que coûte chaque poste.
#   godot --headless --path . --script res://tests/diag_bellandi.gd -- <graine> [visage] [année de fin] [marque]
extends SceneTree
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var vis: String = a[1] if a.size() > 1 and a[1] != "-" else ""
	var fin := int(a[2]) if a.size() > 2 else 1975
	var marque: String = a[3] if a.size() > 3 else "Bellandi"
	var w = IA.new_world(int(a[0]), true, null, false, fin, true, "0.10", 1.0, 0.93, vis)
	w.set_meta("joueur_auto", true)
	while w.t < w.end_t:
		C.advance(w)
		w.news.clear()
		for c in w.companies:
			if c.name == marque and (not c.bankrupt or c.last.has("profit")):
				var l: Dictionary = c.last
				print("B t=%d %s cap=%d conc=%s modeles=%s ventes=%d ca=%d marge=%d usine=%d conc=%d generaux=%d rd=%d pub=%d amort=%d interets=%d resultat=%d caisse=%d dette=%d ligne=%d dev=%s%s" % [
						w.t, w.date() if w.has_method("date") else "", c.capacity, str(c.dealers), str(c.active_models().map(func(m): return [m.spec.body, m.spec.engine, int(m.price), int(m.last.get("sold", 0)), int(m.last.get("demand", 0))])),
						int(l.get("units", 0)), int(l.get("revenue", 0)), int(l.get("revenue", 0) - l.get("cogs", 0) - l.get("sales", 0) - l.get("warranty", 0)),
						int(l.get("factory", 0)), int(l.get("dealers", 0)), int(l.get("overhead", 0)), int(l.get("rd", 0)), int(l.get("ads", 0)), int(l.get("deprec", 0)), int(l.get("interest", 0)),
						int(l.get("profit", 0)), int(c.cash), int(c.debt), int(c.credit_line()), str(c.in_dev().map(func(m): return m.spec.body)), " FAILLITE" if c.bankrupt else ""])
				if c.bankrupt:
					quit()
					return
	quit()
