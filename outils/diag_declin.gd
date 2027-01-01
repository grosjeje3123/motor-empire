# 0.18a4 : le vieillissement prévu (moteur/declin.gd) contre ce qui arrive, et les campagnes de l'audit 0.18a3 rejouées.
#   godot --headless --path . --script res://outils/diag_declin.gd -- <dossier des fichiers base.json et long.json de l'audit>
extends SceneTree
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const Dc = preload("res://moteur/declin.gd")


func _initialize() -> void:
	_tout.call_deferred()


func _tout() -> void:
	var j = root.get_node("Jeu")
	var dossier: String = OS.get_cmdline_user_args()[0]
	var IA = load("res://moteur/ia.gd")
	var E = load("res://moteur/moteur.gd")
	# « conseil » : la campagne B de l'audit, et en plus ce que dit « L'avenir de la gamme » (la voiture menacée est remplacée ou
	# restylée), une recherche modeste, et rien d'autre
	for essai in (["fixe", "gestion", "conseil"] if OS.get_cmdline_user_args().size() < 2 else [OS.get_cmdline_user_args()[1]]):
		j.charger(dossier + "/long.json")
		var w = j.world
		var c = j.joueur
		var prevus := {}
		while not j.finie() and not j.en_faillite():
			if essai in ["gestion", "conseil"]:
				if w.t == 2:
					C.dealer_open(w, c, "centre"); C.dealer_open(w, c, "residentiel")
				if w.t == 12:
					C.change_capacity(w, c, 100); C.design_model(w, c, "Grande", "berline", "4s", "std", 6500)
				if essai == "conseil" and w.t >= 16:
					if c.research == null:
						for x in D.TECHS:
							if not c.techs.has(x.key) and w.year() >= w.an_tech(x.key) and E.tech_terms(w, c, x.key)[0]:
								C.set_rd_budget(w, c, 60000)
								C.set_research(w, c, x.key)
								break
					var pc: Dictionary = load("res://jeu/attention.gd").percee(w, c)      # l'autre conseil du jeu : la percée
					if not pc.is_empty() and c.in_dev().is_empty() and C.dealer_open(w, c, pc["q"], pc["lot"])["ok"]:
						C.design_model(w, c, "Percée %d" % w.year(), pc["spec"].body, pc["spec"].engine, pc["spec"].finish, pc["prix"], pc["spec"].options)
						if int(pc["places"]) > 0:
							C.change_capacity(w, c, int(ceil(int(pc["places"]) / 50.0)) * 50)
						print("   %s : percée %s, %s" % [w.date(), pc["q"], pc["spec"].body])
					var me: Dictionary = Dc.menacee(w, c)
					if not me.is_empty() and c.in_dev().is_empty() and c.cash > 1200000.0:
						var m = me["m"]
						var mo: Dictionary = Dc.modernisation(w, c, m)
						if not mo.is_empty():
							var rm: Dictionary = C.modernize_model(w, c, c.models.find(m), true, mo["engine"] if mo["engine"] != "" else null, mo["finish"], null, mo["prix"])
							print("   %s : %s (−%d %%) modernisée %s %s, %d F → %d ventes au lieu de %d : %s" % [w.date(), m.name, int(100 * me["perte"]), mo["finish"], mo["engine"], int(mo["cout"]), int(mo["ventes"]), int(mo["sans"]), rm["ok"]])
							j.trimestre_suivant()
							continue
						var b = IA.best_design(w, c, null, [m.spec.body])
						if OS.get_cmdline_user_args().size() > 2:
							print("   -- ", w.date(), " prix ", b[2], " choix ", b[1].label())
							for fi in D.FINISHES:
								for en in D.BODIES[m.spec.body].engines:
									if w.an_moteur(en) > w.year():
										continue
									var sp = E.make_spec(m.spec.body, en, fi, [], c.techs.filter(func(t): return not D.TECH[t].optional if "optional" in D.TECH[t] else false), E.ligne_par_defaut(w, c))
									var bp: Array = E.best_price(w, c, sp, null, [m])
									var pj: Dictionary = Dc.projet(w, c, sp, bp[0], [m])
									print("      %s %s %d F : %s marge %d  %s conf %d perf %d" % [fi, en, int(bp[0]), pj["ventes"].map(func(x): return int(x)), int(pj["ventes"][0] * E.unit_margin(bp[0], sp, c, w)), pj["causes"].map(func(x): return "%s %d" % [x[0], int(100 * x[1])]), int(sp.confort), int(sp.perf)])
						var mx: Dictionary = Dc.plus_durable(w, c, b[1], b[2], [m])      # le bouton « Essayer… » de l'écran d'étude
						if not mx.is_empty():
							b[1] = E.make_spec(b[1].body, mx["engine"], mx["finish"], b[1].options, b[1].passive, b[1].ligne)
							b[2] = mx["prix"]
						var r: Dictionary = C.design_model(w, c, "%s %d" % [String(m.spec.body).capitalize(), w.year()], b[1].body, b[1].engine, b[1].finish, b[2], b[1].options)
						print("   %s : %s à renouveler (−%d %%) → %s" % [w.date(), m.name, int(100 * me["perte"]), r["message"]])
				if w.t % 4 == 0 and w.t > 0 and (essai == "gestion" or w.t < 16):
					for k in c.models.size():
						if not c.models[k].retired and c.models[k].dev_left == 0:
							C.set_price(w, c, k, round((4070 if k == 0 else 6500) * pow(1.023, w.t / 4.0)))
				if w.t in [24, 48] and essai == "gestion":
					C.modernize_model(w, c, 0, true)
			if w.t % 8 == 0 and w.t >= 16:
				for l in Dc.gamme(w, c):
					print("%s %d %s : %s  perte 2 ans %d %%  avant %d  restylé %d  causes %s" % [essai, w.year(), l["m"].name, l["ventes"].map(func(x): return int(x)), int(100 * l["perte"]), l["avant"], int(l["restylage"]),
							l["causes"].map(func(x): return "%s %d%%" % [x[0], int(100 * x[1])])])
				print("     vendues : ", c.active_models().map(func(m): return [m.name, int(m.last.get("sold", 0))]), "  caisse ", int(c.cash), "  rivaux ", j.rivaux().map(func(r): return int(r.last.get("units", 0))))
			j.trimestre_suivant()
		print(essai, " fin ", w.date(), " faillite ", j.en_faillite())
	j.attendre_ecriture()
	quit()
