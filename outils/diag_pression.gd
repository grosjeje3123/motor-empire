# 0.18a4 : ce que les concurrents prennent à un constructeur qui ne bouge pas, en plus du vieillissement de ses voitures
# (moteur/declin.gd) : ventes attendues un an après, sur ventes prévues à concurrence égale. Sert à régler
# regles_010.declin.concurrence.   godot --headless --path . --script res://outils/diag_pression.gd -- <graine> <nombre>
extends SceneTree
const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")
const T = preload("res://moteur/types.gd")
const Dc = preload("res://moteur/declin.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")


func _init() -> void:
	var a := OS.get_cmdline_user_args()
	D.charger()
	var cartes: Array = D.VILLES.keys().filter(func(k): return k != "officielle")
	for g in range(int(a[0]), int(a[0]) + int(a[1])):
		var w = IA.new_world(g, false, null, false, 1975, true, "0.10", 1.0, 1.0, "", cartes[(g * 7) % cartes.size()])
		w.chaine = true
		var moi := T.Company.new("Minerva", false)
		moi.cost_mult = 0.93
		w.companies.insert(0, moi)
		Diag._ouvrir(w, moi, ["citadine", "berline", "break", "coupe", "utilitaire"][g % 5])
		moi.is_ai = false
		var prevu := -1.0
		while w.t < w.end_t and not moi.bankrupt:
			moi.cash = maxf(moi.cash, 3000000.0)          # il survit : on mesure le marché, pas sa caisse
			moi.debt = 0.0
			C.advance(w)
			w.news.clear()
			if w.t % 4 == 0 and w.t >= 4:
				var v: float = D.psum(Dc.ventes(w, moi, 0).values())
				if prevu > 0.0:
					print("P %d %d %.4f %.1f" % [g, w.year(), v / prevu, v])
				prevu = D.psum(Dc.ventes(w, moi, 4, [], true).values())
	quit()
