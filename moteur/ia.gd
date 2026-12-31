# Intelligence artificielle : Montclair, Adler et les stratégies types.
# Portage de ai.py (version Python 0.4). Elle n'utilise que les fonctions du moteur
# ouvertes au joueur, donc les mêmes règles.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")
const R = preload("res://moteur/reseau.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Us = preload("res://moteur/usine.gd")
const Cr = preload("res://moteur/crises.gd")


## Pré-calcul du marché sans le modèle `removed` : un contexte par quartier et par
## combinaison de concurrents que l'acheteur connaît aussi.
## Un contexte : [quartier, beta/budget, exp(u_out), tot, incl, somme incl, own, numer, somme numer, acheteurs × prob].
static func _design_context(world: T.World, comp: T.Company, dealers: Array, removed) -> Array:
	var ctx := []
	var lam := D.NEST_LAMBDA
	var out := exp(world.u_out())
	for d in D.DISTRICTS:
		var cov := E.coverage(comp, d, dealers)
		if cov <= 0:
			continue
		var budget: float = world.budget_de(d)
		var mine := _entries(world, comp, d, budget, removed)
		var rivals := []
		for c in world.active():
			if c == comp:
				continue
			var cv: float = E.coverage(c, d)
			var e := _entries(world, c, d, budget, removed)
			if cv > 0 and not e.is_empty():
				rivals.append([cv, e])
		var n: float = world.acheteurs(d) * world.demand * comp.bias.get(d.key, 1.0)
		for mask in range(1 << rivals.size()):
			var prob := cov
			var tot := {}
			var own := {}
			for it in mine:
				tot[it[0]] = tot.get(it[0], 0.0) + it[1]
				own[it[0]] = own.get(it[0], 0.0) + it[1] * it[2]
			for i in rivals.size():
				if (mask >> i) & 1:
					prob *= rivals[i][0]
					for it in rivals[i][1]:
						tot[it[0]] = tot.get(it[0], 0.0) + it[1]
				else:
					prob *= 1 - rivals[i][0]
			if prob <= 0:
				continue
			var incl := {}
			for g in tot:
				incl[g] = pow(tot[g], lam)
			var numer := {}
			for g in own:
				numer[g] = own[g] / tot[g] * incl[g]
			ctx.append([d, d.beta / budget, out, tot, incl, D.psum(incl.values()), own, numer,
					D.psum(numer.values()), n * prob])
	return ctx


static func _entries(world: T.World, c: T.Company, d: D.District, budget: float, removed) -> Array:
	var lam := D.NEST_LAMBDA
	var out := []
	for m in c.active_models():
		if m == removed:
			continue
		out.append([m.spec.body,
				pow(exp(E.utility_base(m.spec, c, d, world, m.q_mature, m.q_style) - d.beta * m.price / budget), 1 / lam),
				E.unit_margin(m.price, m.spec, c, world, m.cum_prod, m.q_mature)])
	return out


## Meilleure nouvelle voiture pour `comp` : gain de marge attendu par trimestre, en tenant compte du
## modèle remplacé et de la cannibalisation du reste de la gamme.
## Renvoie [gain, spec, prix, modèle remplacé] ou null.
static func best_design(world: T.World, comp: T.Company, dealers = null, bodies = null):
	var dl: Array = comp.dealers if dealers == null else dealers
	var lam := D.NEST_LAMBDA
	var base_ctx := _design_context(world, comp, dl, null)
	if base_ctx.is_empty():
		return null
	var bparts := []
	for c in base_ctx:
		bparts.append(c[9] * c[8] / (c[2] + c[5]))
	var base := D.psum(bparts)
	var ctx_by_removed := {"-": base_ctx}
	var passive := comp.passive_techs()
	var opts := comp.options_available()
	var engines := []
	for k in D.ENGINES:
		if world.an_moteur(k) <= world.year():
			engines.append(k)

	var evaluate := func(spec: T.Spec) -> Array:
		var removed = E.replaced_by(comp, spec.body)
		var rkey = removed if removed != null else "-"
		if not ctx_by_removed.has(rkey):
			ctx_by_removed[rkey] = _design_context(world, comp, dl, removed)
		var ctx: Array = ctx_by_removed[rkey]
		var g := spec.body
		var cost: float = E.unit_cost(spec, comp, world)
		var warranty: float = E.warranty_cost(spec, comp)
		var u0 := {}
		for c in ctx:
			if not u0.has(c[0].key):
				u0[c[0].key] = E.utility_base(spec, comp, c[0], world)
		var best = null
		for mult in D.PRICE_GRID:
			var price: float = D.rnd10(cost * mult)
			var margin: float = price * (1 - D.SALES_RATE) - cost - warranty
			var profit := 0.0
			for c in ctx:
				var k: float = c[1]
				var out: float = c[2]
				var tot: Dictionary = c[3]
				var incl: Dictionary = c[4]
				var own: Dictionary = c[6]
				var numer: Dictionary = c[7]
				var x: float = exp((u0[c[0].key] - k * price) / lam)
				var t: float = tot.get(g, 0.0) + x
				var i: float = pow(t, lam)
				profit += c[9] * ((margin * x + own.get(g, 0.0)) / t * i + c[8] - numer.get(g, 0.0)) \
						/ (out + c[5] - incl.get(g, 0.0) + i)
			if best == null or profit - base > best[0]:
				best = [profit - base, spec, price, removed]
		return best

	var first := []
	var gains := []
	for b in (bodies if bodies != null else D.BODIES.keys()):
		for e in engines:
			if not D.BODIES[b].engines.has(e):
				continue
			for f in D.FINISHES:
				var r: Array = evaluate.call(E.make_spec(b, e, f, [], passive, E.ligne_par_defaut(world, comp)))
				first.append(r)
				gains.append(r[0])
	first = D.sort_desc_stable(first, gains)
	var best: Array = first[0]
	if opts.size() > 4:
		# 0.15a3 : au-delà de quatre options (jeu complet), on les ajoute une à une, la plus rentable d'abord, au lieu
		# d'essayer toutes les combinaisons
		for j in mini(6, first.size()):
			var tete: Array = first[j]
			while true:
				var sp: T.Spec = tete[1]
				var mieux = null
				for o in opts:
					if sp.options.has(o) or not D.option_convient(sp.body, o):
						continue
					var essai: Array = evaluate.call(E.make_spec(sp.body, sp.engine, sp.finish, D.ordered_options(sp.options + [o]), passive, sp.ligne))
					if essai[0] > tete[0] and (mieux == null or essai[0] > mieux[0]):
						mieux = essai
				if mieux == null:
					break
				tete = mieux
			if tete[0] > best[0]:
				best = tete
		return best
	var subsets := []
	for r in range(1, opts.size() + 1):
		subsets += D.combinations(opts, r)
	for j in mini(6, first.size()):
		var spec: T.Spec = first[j][1]
		for options in subsets:
			if options.any(func(o): return not D.option_convient(spec.body, o)):
				continue
			var cand: Array = evaluate.call(E.make_spec(spec.body, spec.engine, spec.finish, options, passive, spec.ligne))
			if cand[0] > best[0]:
				best = cand
	return best


static func ai_name(comp: T.Company, spec: T.Spec) -> String:
	var n := comp.models.size() + 1
	return "%s %s %d" % [comp.name, D.BODIES[spec.body].name.split(" ")[0], n]


## Règles 0.8 : l'IA répond tout de suite aux offres qu'on lui fait, avec les chiffres que voit le joueur, et
## seulement ceux-là (elle ne connaît pas mieux que lui l'issue d'un match ou d'une grève).
## Flotte : acceptée si la marge de la commande dépasse 5 % de son montant et que l'usine a de la marge (moins de
## 92 %). Prêt : accepté sauf en difficulté. Outillage : accepté s'il se rembourse en trois ans au plus, avant la
## fin, sans entamer une réserve de 300 000 €. Prime : payée si elle coûte moins que le refus en moyenne. Match :
## accepté si le pronostic lui donne au moins six chances sur dix. Terrain et transfert : voir ci-dessous.
static func answer_offers(world: T.World, c: T.Company) -> void:
	for o in O.pendantes(world, c):
		var ch := O.chiffres(world, c, o)
		var oui := false
		if ch.get("possible", false):
			match o["type"]:
				"flotte": oui = ch["total"] > 0.05 * o["prix"] * o["qte"] and c.last.get("util", 0.0) < 0.92 and o["qte"] <= 1.5 * c.capacity
				"pret": oui = not _en_difficulte(c)
				# 0.8a9 : la dépense (chantier compris) doit se rembourser dans la première moitié du temps qui reste
				"outillage": oui = ch["retour"] <= minf(20.0, 0.5 * (world.end_t - world.t)) and c.cash >= o["cout"] + 300000
				"revendication": oui = o["prime"] <= ch["esperance"] and c.cash >= o["prime"] + 300000
				# terrain : ses critères habituels d'ouverture (rentabilité, rythme, trésorerie), au prix demandé
				"terrain": oui = _terrain_rentable(world, c, o)
				"essai": oui = ch["proba"] >= 0.6          # le même pronostic que le joueur
				# règles 0.9d : le stand doit rapporter nettement plus qu'il ne coûte ; le rallye, avoir ses chances
				"salon": oui = ch["gain"] >= 1.2 * o["cout"] and c.cash >= o["cout"] + 300000
				"rallye": oui = ch["p_victoire"] >= 0.35 and ch["p_abandon"] <= 0.25 and c.cash >= o["cout"] + 300000
				# course au brevet perdue d'avance sans cela, et de quoi payer largement
				"transfert": oui = not (o["rivaux"] as Array).is_empty() and c.cash >= o["prix"] + 600000
		var cle: String = "offres_" + o["type"] + ("_oui" if oui else "_non")
		c.ai_mem[cle] = int(c.ai_mem.get(cle, 0)) + 1
		if oui:
			O.accepter(world, c, o["id"])
		else:
			O.refuser(world, c, o["id"])


## L'IA ouvrirait-elle une concession sur ce terrain, au prix que demande la ville ? Mêmes critères que
## _open_on_lot : marge prévue (avec sa préférence de quartier) après frais et prix du terrain sur LOT_PAYBACK
## trimestres, une ouverture par an au plus, 400 000 € de trésorerie gardés, pas en difficulté.
static func _terrain_rentable(world: T.World, c: T.Company, o: Dictionary) -> bool:
	if _en_difficulte(c) or world.t - int(c.ai_mem.get("dealer_t", -8)) < 4 or c.cash < o["prix"] + 400000:
		return false
	var base: float = E.forecast(world, c)[1]
	c.lots[o["district"]] = o["lot"]
	var gross: float = E.forecast(world, c, null, c.dealers + [o["district"]])[1]
	c.lots.erase(o["district"])
	var fixed: float = E.dealer_fixed(D.DISTRICT[o["district"]], world.t)
	var gain: float = (gross - base) * c.bias.get(o["district"], 1.0) - fixed - o["prix"] / LOT_PAYBACK
	return gain > 0.5 * fixed


## Décisions trimestrielles d'une entreprise pilotée par l'IA.
static func essor(world: T.World) -> Dictionary:
	return D.REGLES_010.get("essor", {}) if world.chaine else {}


## 0.16a1 : les directions des concurrents passent. Un numéro un s'endort plus volontiers, un dernier ose davantage ; la
## presse l'annonce, c'est au joueur d'en profiter. Appelé au début de chaque trimestre ; tiré de la graine de la partie.
static func directions(world: T.World) -> void:
	var pg: Dictionary = essor(world).get("percee", {})
	if not pg.is_empty() and world.t >= int(pg["gamme_t"]):        # 0.16a5 : la même gamme pour tous
		for c in world.companies:
			if c.is_ai and c.gamme == 0:
				c.gamme = int(D.REGLES_010.get("gamme", 0))
	var p: Dictionary = essor(world).get("formes", {})
	if p.is_empty() or world.t < int(p["des_t"]):
		return
	var rang: Array = world.active()
	rang.sort_custom(func(x, y): return x.value() > y.value())
	for c in rang:
		if not c.is_ai or (world.has_meta("joueur_auto") and c == world.companies[0]) or world.t < int(c.ai_mem.get("forme_fin", 0)):
			continue
		var des := RandomNumberGenerator.new()
		des.seed = hash([world.seed, "direction", c.name, world.t])
		des.randi()
		var avant: String = c.ai_mem.get("forme", "")
		var e: float = float(p["endormi_tete"]) if c == rang[0] else float(p["endormi"])
		var o: float = float(p["audace_queue"]) if c == rang[-1] else float(p["audace"])
		var joueur := _joueur_face_a(world, c)
		if joueur != null and rang[0] == joueur:        # le joueur mène : c'est aux autres de se réveiller
			e = float(p["endormi_mene"])
			o = maxf(o, float(p["audace_mene"]))
		var x := des.randf()
		var forme := "endormi" if x < e else ("audace" if x < e + o else "")
		if c.ai_mem.get("successeur", false):      # 0.18a3 : après le scandale, un patron qui veut faire ses preuves
			forme = "audace"
			c.ai_mem.erase("successeur")
		if forme == "endormi" and avant == "endormi":
			forme = "audace"                 # après l'assoupissement, les actionnaires changent les têtes
		c.ai_mem["forme"] = forme
		c.ai_mem["forme_fin"] = world.t + des.randi_range(int(p["duree"][0]), int(p["duree"][1]))
		if forme == "endormi":
			world.news.append("%s se repose sur ses lauriers : la direction ne voit « aucune raison de changer une formule qui marche »." % c.name)
		elif forme == "audace":
			var rl: Dictionary = essor(world).get("relance", {})
			var apport: float = float(rl["montant"]) * E.wage(world.t) / E.wage(0)
			if c.value() < float(rl["seuil"]) * rang[0].value() and int(c.ai_mem.get("relances", 0)) < int(rl["fois"]):
				c.ai_mem["relances"] = int(c.ai_mem.get("relances", 0)) + 1
				c.cash += apport
				var rendu: float = minf(c.debt, c.cash)
				c.debt -= rendu
				c.cash -= rendu
				c.over_limit = 0
				world.news.append("%s change de direction : ses actionnaires remettent %s, et le nouveau patron promet « une nouveauté par an »." % [c.name, Fmt.money(roundf(apport / 100000.0) * 100000.0)])
			else:
				world.news.append("%s change de direction. Le nouveau patron promet « une nouveauté par an »." % c.name)


## 0.16a1 : un concurrent à l'étroit bâtit ailleurs — sur un des terrains que le joueur peut prendre aussi.
static func _batir_ailleurs(world: T.World, c: T.Company, besoin: float) -> void:
	var p: Dictionary = essor(world).get("site_ia", {})
	if p.is_empty() or world.t < int(p["des_t"]) or world.t % 4 != 1 or c.ai_mem.get("importateur", false) or c.pending_capacity > 0 \
			or c.sites.any(func(s): return int(s["reste"]) > 0) or E.agrandissements_restants(world, c) > 0 or besoin < 1.1 * c.capacity:
		return
	var libres := []
	for k in Us.p()["sites"]:
		if Us.occupant(world, k) == null:
			libres.append(k)
	if libres.size() <= int(p.get("garde", 1)):
		return
	var tot := 0.0
	var moi := 0.0
	var n := 0.0
	var marge := 0.0
	for x in world.active():
		var v := D.psum_last(x.units_hist, 4)
		tot += v
		if x == c:
			moi = v
	for m in c.active_models():
		var v := float(m.last.get("sold", 0))
		n += v
		marge += v * E.unit_margin(m.price, m.spec, c, world, m.cum_prod, m.q_mature)
	if n <= 0.0:
		return
	var best := []
	for k in libres:
		for places in Us.p()["places"]:
			var dv := Us.devis(world, c, k, int(places), moi / maxf(1.0, tot))
			if not dv["possible"] or c.cash < dv["cout"] + 500000.0:
				continue
			var gain: float = minf(float(places), besoin - c.capacity) * marge / n - float(dv["frais"])
			if gain * float(p["retour"]) > dv["cout"] and (best.is_empty() or gain > best[0]):
				best = [gain, k, int(places), dv]
	if best.is_empty():
		return
	c.cash -= best[3]["cout"]
	c.factory_book += best[3]["cout"]
	E.book(c, "capex", best[3]["cout"])
	c.sites.append({"site": best[1], "places": best[2], "reste": int(best[3]["delai"]), "corps": "", "part": 0.0})
	world.news.append("%s bâtit une usine de %d places, %s." % [c.name, best[2], Us.p()["sites"][best[1]]["ou"]])


static func ai_decide(world: T.World, c: T.Company) -> void:
	var mem := c.ai_mem
	var es := essor(world)
	var pf: Dictionary = es.get("formes", {})
	var forme: String = mem.get("forme", "") if not pf.is_empty() else ""
	var credit: float = 1.0 if forme == "audace" else 0.5
	if world.offres_actives():
		answer_offers(world, c)
	if world.variete_active() and world.t >= 8 and not c.ai_mem.get("sans_permanentes", false):
		_decisions_permanentes(world, c)
	var annual := D.psum_last(c.revenue_hist, 4)
	var room := c.credit_line() - c.debt

	# Finance
	if c.cash < 200000 and room > 0:
		var amount: float = minf(room, 500000)
		c.debt += amount
		c.cash += amount
	elif c.debt > 0 and c.cash > 1200000:
		var amount: float = minf(c.debt, c.cash - 900000)
		c.debt -= amount
		c.cash -= amount

	# Recherche et publicité
	if c.research and not E.tech_terms(world, c, c.research)[0]:
		c.research = null
	if c.research == null:
		var best_t = null
		for t in D.TECHS:
			if not c.techs.has(t.key) and world.an_tech(t.key) <= world.year() + 1 - int(mem.get("rd_lag", 0)) \
					and E.tech_terms(world, c, t.key)[0]:
				if best_t == null or t.cost < best_t.cost:
					best_t = t
		if best_t != null:
			c.research = best_t.key
	var earning: bool = D.psum_last(c.profit_hist, 4) > 0 or world.t < 8
	var healthy: bool = c.cash > 300000 and c.debt < 0.6 * c.credit_line()
	if healthy and earning:
		c.rd_budget = maxf(mem.get("rd_min", 30000), mem.get("rd_share", 0.05) * annual / 4)
	else:
		c.rd_budget = 0
	c.ad_budget = maxf(15000, (0.04 if healthy else 0.02) * annual / 4)
	if forme != "":
		c.rd_budget *= float(pf["recherche_" + forme])
		c.ad_budget *= float(pf["pub_" + forme])
	if world.chaine:
		c.endurance = Cr.endurance_ia(c, healthy and earning)

	# Prix : petite optimisation locale, modèle par modèle
	for m in (c.active_models() if forme != "endormi" else []):
		var floor_p: float = 1.15 * E.unit_cost(m.spec, c, world, m.cum_prod)
		var best_p: float = m.price
		var best_g = null
		for mult in [0.95, 1.0, 1.05]:
			var p: float = maxf(D.rnd10(floor_p + 5), D.rnd10(m.price * mult))
			var gross: float = E.forecast(world, c, {m: p})[1]
			if best_g == null or gross > best_g:
				best_p = p
				best_g = gross
		m.price = best_p
	if world.suite_active() and forme != "endormi":
		_tele(world, c, mem)

	# Capacité
	var units: Dictionary = E.forecast(world, c)[0]
	var ul := []
	for m in c.active_models():
		ul.append(units.get(m, 0.0))
	var need: float = D.psum(ul) * 1.1
	mem["tight"] = int(mem.get("tight", 0)) + 1 if need > 0.92 * c.capacity else 0
	mem["slack"] = int(mem.get("slack", 0)) + 1 if need < 0.5 * c.capacity else 0
	var im: Dictionary = E.importateur(world, c)
	if not im.is_empty() and world.chaine and c.over_limit >= 1 and int(mem.get("renforts", 0)) < int(im.get("renforts", 0)):
		# 0.15a6 : la maison mère ne laisse pas tomber sa filiale au premier découvert
		mem["renforts"] = int(mem.get("renforts", 0)) + 1
		c.cash += float(im["renfort"])
		var rendu: float = minf(c.debt, c.cash)
		c.debt -= rendu
		c.cash -= rendu
		c.over_limit = 0
		world.news.append("%s : la maison mère remet %s dans sa filiale française." % [c.name, Fmt.money(float(im["renfort"]))])
	if not im.is_empty() and mem["tight"] >= 2 and not c.pending_capacity:
		# 0.15a3 : un importateur n'agrandit pas d'usine, il commande plus de voitures à la maison mère (dépôt et avance
		# de trésorerie : « cout_place » par place), jusqu'au contingent d'importation
		var plus: int = mini(int(im["contingent"]) - c.capacity, int(maxf(0.25 * c.capacity, need * 1.1 - c.capacity)))
		var prix_plus: float = plus * float(im["cout_place"])
		if plus >= 10 and c.cash > prix_plus + 150000:
			c.cash -= prix_plus
			c.factory_book += prix_plus
			c.pending_capacity += plus
			E.book(c, "capex", prix_plus)
			mem["tight"] = 0
		else:
			for m in c.active_models():
				m.price = D.rnd10(m.price * 1.06)
	elif mem["tight"] >= 2 and not c.pending_capacity:
		var add: int = int(maxf(0.2 * c.capacity, need * 1.15 - c.capacity))
		if world.regles_010():          # règles 0.10 : trois tranches franches au plus, comme le joueur
			add = clampi(maxi(add, int(D.rnd10(float(D.REGLES_010["usine"].get("part_ia", 0.4)) * c.capacity))), 50, E.pas_maxi_usine(world))
		if earning and c.cash + credit * maxf(0, room) > add * D.CAPEX_UNIT + 150000 \
				and not (world.regles != "0.6" and _en_difficulte(c)) and E.agrandissements_restants(world, c) != 0:
			E.buy_capacity(c, add)
			if world.regles_010():
				c.agrandissements += 1
			mem["tight"] = 0
		else:
			for m in c.active_models():
				m.price = D.rnd10(m.price * 1.03)
	elif mem["slack"] >= 4 and c.capacity > 100:
		E.sell_capacity(c, int(0.2 * c.capacity))
		mem["slack"] = 0

	# Règles 0.7 : une entreprise qui perd de l'argent et s'endette se replie avant la faillite,
	# et n'ouvre aucune concession tant qu'elle est en repli
	var en_repli := false
	if world.regles != "0.6":
		en_repli = _survive(world, c, mem)

	# Concessions : au plus une par an, si le gain attendu couvre largement les frais
	if world.regles != "0.6":
		if not en_repli:
			_open_on_lot(world, c, mem)
	elif not c.active_models().is_empty() and world.t - int(mem.get("dealer_t", -8)) >= 4 and c.cash > D.DEALER_OPEN + 400000:
		var base: float = E.forecast(world, c)[1]
		var best = null
		for d in D.DISTRICTS:
			if c.dealers.has(d.key):
				continue
			var with_d: Array = c.dealers + [d.key]
			var gross: float = E.forecast(world, c, null, with_d)[1]
			var fixed: float = E.dealer_fixed(d, world.t)
			var gain: float = (gross - base) * c.bias.get(d.key, 1.0) - fixed
			if gain > 0.5 * fixed and (best == null or gain > best[0]):
				best = [gain, d.key]
		if best != null:
			E.open_dealer(c, best[1])
			mem["dealer_t"] = world.t

	# 0.15a3 : le choix industriel de 1962 (jeu complet)
	if not en_repli and healthy and earning:
		_choisir_industrie(world, c, need)
		if forme != "endormi":
			_batir_ailleurs(world, c, need)

	if not en_repli and earning and forme != "endormi":
		_faire_percee(world, c, mem)

	# Nouveau modèle
	var active := c.active_models()
	var since: int = world.t - int(mem.get("model_t", -99))
	# 0.14a4 : un segment que le joueur tient seul et qui lui rapporte ne reste pas sans réponse — le concurrent placé
	# pour le faire met en chantier une voiture de cette carrosserie sans attendre son rythme habituel de deux ans
	if world.regles_010() and not en_repli and c.in_dev().is_empty():
		var ps: Dictionary = _suiveurs(world)
		var corps := segment_convoite(world, c) if forme != "endormi" else ""
		if corps == "":
			mem.erase("convoite")
		elif since >= int(ps.get("delai", 4)):
			# le mieux placé d'abord (celui qui partage le plus de quartiers avec le joueur) ; les autres lui laissent
			# « patience » trimestres avant de s'y mettre à leur tour
			mem["convoite"] = int(mem.get("convoite", 0)) + 1
			var f = best_design(world, c, null, [corps]) \
					if int(mem["convoite"]) > int(ps.get("patience", 2)) * _rang_suiveur(world, c, int(ps.get("delai", 4))) else null
			if f != null:
				var dev_s: float = E.cout_dev(world, c, f[1])
				var jeune: bool = f[3] != null and f[3].q_on_sale < 16
				if f[0] * float(ps.get("retour", 16)) > dev_s and not jeune and c.cash + credit * maxf(0, room) > dev_s + 400000:
					E.order_model(world, c, ai_name(c, f[1]), f[1], f[2], false, f[3])
					mem["model_t"] = world.t
					mem["suivi"] = int(mem.get("suivi", 0)) + 1
					world.news.append("%s met en chantier %s : votre succès sur ce marché n'est pas passé inaperçu." % [
							c.name, String(ps.get("noms", {}).get(corps, "une " + corps))])
					if world.has_meta("joueur_auto"):
						world.set_meta("suivis", world.get_meta("suivis", []) + [[world.t, c.name, corps]])
	var rythme: int = int(pf["rythme_" + forme]) if forme != "" else int(es.get("rythme", 8))
	if c.in_dev().is_empty() and since >= rythme:
		var planned := mem.has("pipeline")
		var found = next_in_pipeline(world, c) if planned else best_design(world, c)
		if found != null:
			var gain: float = found[0]
			var spec: T.Spec = found[1]
			var price: float = found[2]
			var removed = found[3]
			var dev: float = E.cout_dev(world, c, spec)
			var young: bool = removed != null and removed.q_on_sale < 16
			if (planned or gain * 12 > dev) and not young and c.cash + credit * maxf(0, room) > dev + 400000:
				E.order_model(world, c, ai_name(c, spec), spec, price, false, removed)
				mem["model_t"] = world.t
				mem["pipeline_i"] = int(mem.get("pipeline_i", 0)) + 1
	# Restylage d'un modèle vieillissant, s'il se rembourse en deux ans
	var doomed := []
	for x in c.in_dev():
		doomed.append(x.replaces)
	for m in c.active_models():
		if m.pending or doomed.has(m) or m.generation >= D.MAX_GENERATIONS or m.q_style < 20:
			continue
		var options: Array = m.spec.options.duplicate()
		if c.techs.has("securite") and world.year() >= D.SAFETY_YEAR - 2 and not options.has("securite"):
			options.append("securite")
		if mem.get("options") == "toutes":
			for o in c.options_available():
				if not options.has(o) and D.option_convient(m.spec.body, o):
					options.append(o)
		var spec := E.make_spec(m.spec.body, m.spec.engine, m.spec.finish, D.ordered_options(options), m.spec.passive, m.spec.ligne)
		var cost: float = E.modernize_cost(world, spec, true, false)
		var base: float = E.forecast(world, c)[1]
		var new: float = E.forecast(world, c, null, null, [[spec, m.price, m.cum_prod]], [m])[1]
		if (new - base) * 8 > cost and healthy and c.cash > cost + 300000:
			E.modernize(world, c, m, spec, m.price, true, false)
			break
	# Nouvelle motorisation : examinée une fois par an, et dès que le prix de l'essence bouge
	if world.t % 4 == 1 or mem.get("fuel_seen", 1.0) != world.fuel:
		mem["fuel_seen"] = world.fuel
		var base: float = E.forecast(world, c)[1]
		var best = null
		for m in c.active_models():
			if m.pending or doomed.has(m) or m.q_mature < 12:
				continue
			var passive: Array = m.spec.passive.duplicate()
			if c.techs.has("oht") and not passive.has("oht"):
				passive.append("oht")
			passive.sort()
			for engine in D.BODIES[m.spec.body].engines:
				if engine == m.spec.engine or world.an_moteur(engine) > world.year():
					continue
				var spec := E.make_spec(m.spec.body, engine, m.spec.finish, m.spec.options, passive, m.spec.ligne)
				var cost: float = E.modernize_cost(world, spec, false, true)
				var new: float = E.forecast(world, c, null, null, [[spec, m.price, m.cum_prod, m.q_style]], [m])[1]
				if (new - base) * 8 > cost and (best == null or new - base > best[0]):
					best = [new - base, m, spec, cost]
		if best != null and healthy and c.cash > best[3] + 300000:
			E.modernize(world, c, best[1], best[2], best[1].price, false, true)
	# Retrait d'un modèle très âgé quand la gamme compte un remplaçant
	for m in active:
		if m.q_on_sale >= 44 and c.active_models().size() > 1:
			E.retire_model(world, c, m)


## Règles 0.7 : repli d'une entreprise en difficulté (pertes sur trois trimestres et dette au-delà de 70 %
## de la ligne de crédit) : elle ferme la concession qui lui coûte le plus (au plus une par an) et réduit
## une usine qui tourne à moins de 70 %.
## En difficulté : pertes cumulées sur les trois derniers trimestres et dette au-delà de 70 % de la ligne
## de crédit (ou déjà au-delà de la ligne).
## Règles 0.9d : comme le joueur, un concurrent prend lui-même, au plein tarif, les décisions que les personnages ne
## proposent que parfois — une par trimestre au plus, avec les critères de ses réponses aux offres. Outillage : s'il
## se rembourse dans la première moitié du temps qui reste (trois ans au plus). Savoir-faire : quand un autre
## constructeur cherche la même technologie. Essai de presse : quand le pronostic lui donne 65 % ou plus.
static func _decisions_permanentes(world: T.World, c: T.Company) -> void:
	if _en_difficulte(c) or c.capacity <= 0 or c.active_models().is_empty() or world.t + 4 >= world.end_t:
		return
	var prises: Array = D.OFFRES["variete"].get("ia", [])
	var o := O.permanente(world, c, "outillage") if prises.has("outillage") else {}
	if not o.is_empty() and c.cash >= float(o["cout"]) + 300000.0:
		var ch := O.chiffres(world, c, o)
		if ch.get("possible", false) and float(ch.get("retour", INF)) <= minf(12.0, 0.5 * (world.end_t - world.t)):
			if _decider(world, c, o):
				return
	if c.research != null and prises.has("transfert"):
		var course := false
		for r in world.active():
			if r != c and r.research == c.research:
				course = true
		var ot := O.permanente(world, c, "transfert", c.research)
		if course and not ot.is_empty() and c.cash >= float(ot["prix"]) + 600000.0:
			if _decider(world, c, ot):
				return
	for m in (c.active_models() if prises.has("essai") else []):
		var oe := O.permanente(world, c, "essai", m.name)
		if not oe.is_empty() and float(oe.get("proba", 0.0)) >= 0.65 and c.cash >= float(oe.get("cout", 0.0)) + 300000.0:
			if _decider(world, c, oe):
				return
	# règles 0.10 : un atelier de plus à l'usine, une fois par an au plus, quand la trésorerie le permet largement ;
	# la marque de prestige commence par la peinture, les autres par les presses
	if world.regles_010() and world.t % 4 == 1 and not c.ai_mem.get("importateur", false):
		var ordre: Array = ["peinture", "piste", "emboutissage", "cantine", "rail"] if float(c.bias.get("bourgeois", 1.0)) > 1.2 \
				else ["emboutissage", "rail", "cantine", "piste", "peinture"]
		for k in ordre:
			if not c.ateliers.has(k):
				if c.cash >= 2.0 * E.prix_atelier(world, k) + 600000.0:
					E.batir_atelier(world, c, k)
				return


## 0.15a3 : une fois par an à partir de 1962, l'entreprise compare ce que lui rapporterait chaque chantier : moderniser
## (l'assemblage moins cher sur ce qu'elle fabrique, des frais fixes en baisse) ou bâtir une seconde usine (la demande
## qu'elle ne peut pas servir, moins les frais). Elle prend le plus rentable s'il se rembourse en « retour_ia »
## trimestres et que sa caisse garde 500 000 F.
static func _choisir_industrie(world: T.World, c: T.Company, besoin: float) -> void:
	if c.industrie != "" or world.t % 4 != 2 or c.ai_mem.get("importateur", false) or not world.complet():
		return
	var p: Dictionary = D.REGLES_010.get("industrie", {})
	if p.is_empty() or world.t < int(p["des_t"]):
		return
	var n := 0.0
	var oeuvre := 0.0
	var marge := 0.0
	for m in c.active_models():
		var v := float(m.last.get("sold", 0))
		n += v
		oeuvre += v * m.spec.labor * (0.85 if c.techs.has("chaine") else 1.0) * E.wage(world.t)
		marge += v * E.unit_margin(m.price, m.spec, c, world, m.cum_prod, m.q_mature)
	if n <= 0.0:
		return
	var choix := ""
	var mieux := 0.0
	for quoi in ["moderne", "seconde"]:
		var tm := E.industrie_termes(world, c, quoi)
		if not tm["possible"] or c.cash < tm["cout"] + 500000.0:
			continue
		var gain: float
		if quoi == "moderne":
			gain = oeuvre * (1.0 - float(p["moderne"]["main_oeuvre"])) - float(tm["frais"])
			# ce que coûte le quart de l'usine à l'arrêt : presque rien à qui a des places libres, cher à qui est plein
			var perdu: float = maxf(0.0, besoin - c.capacity * (1.0 - float(p["moderne"]["immobilise"]))) * marge / n * int(tm["delai"])
			if gain * float(p["retour_ia"]) < float(tm["cout"]) + perdu:
				continue
		else:
			# seulement si le terrain actuel est plein : agrandir coûte moins cher
			if E.agrandissements_restants(world, c) > 0:
				continue
			gain = minf(float(tm["places"]), maxf(0.0, besoin - c.capacity)) * marge / n - float(tm["frais"])
		if gain * float(p["retour_ia"]) < float(tm["cout"]):
			continue
		if gain > mieux:
			mieux = gain
			choix = quoi
	if choix != "":
		E.lancer_industrie(world, c, choix)


## 0.14a4 (règles 0.10) : la carrosserie que le joueur est seul à vendre — aucun concurrent ne l'a au catalogue ni en
## chantier — et qui lui rapporte : la marge du dernier trimestre sur ses voitures de cette carrosserie atteint
## « marge », pour une voiture en vente depuis « trimestres » au moins. La plus lucrative, ou "". Paramètres : bloc
## « suiveurs » de regles_010. Sans joueur en activité, rien (comme les coups de caractère).
static func _suiveurs(world: T.World) -> Dictionary:
	var p: Dictionary = D.REGLES_010.get("suiveurs", {}).duplicate()
	if not p.is_empty():
		p.merge(essor(world).get("suiveurs", {}), true)
	return p


static func segment_convoite(world: T.World, c: T.Company) -> String:
	var p: Dictionary = _suiveurs(world)
	if p.is_empty() or world.t < int(p.get("des_t", 0)):
		return ""
	var joueur := _joueur_face_a(world, c)
	if joueur == null:
		return ""
	var marges := {}
	for m in joueur.active_models():
		if m.q_on_sale < int(p.get("trimestres", 2)):
			continue
		marges[m.spec.body] = float(marges.get(m.spec.body, 0.0)) \
				+ float(m.last.get("sold", 0)) * E.unit_margin(m.price, m.spec, joueur, world, m.cum_prod, m.q_mature)
	var meilleur := ""
	for b in marges:
		if marges[b] < float(p.get("marge", 150000.0)):
			continue
		var pris := false
		for x in world.active():
			if x == joueur:
				continue
			for m in x.active_models() + x.in_dev():
				if m.spec.body == b:
					pris = true
		if not pris and (meilleur == "" or marges[b] > marges[meilleur]):
			meilleur = b
	return meilleur


## Le joueur que ce concurrent a en face de lui : l'entreprise menée à la main, ou, pour les mesures
## (tests/diag_auto.gd), le joueur automatique placé en tête. null s'il n'y en a pas en activité.
static func _joueur_face_a(world: T.World, c: T.Company) -> T.Company:
	var joueur: T.Company = null
	for x in world.companies:
		if not x.is_ai and x.capacity > 0 and not x.bankrupt:
			joueur = x
	if joueur == null and world.has_meta("joueur_auto") and world.companies[0] != c and not world.companies[0].bankrupt:
		joueur = world.companies[0]
	return null if joueur == c else joueur


## Combien d'autres concurrents sont mieux placés que `c` pour répondre au joueur : en état de lancer une voiture
## (rien en chantier, pas en repli, « delai » trimestres depuis leur dernier modèle) et installés dans plus de
## quartiers du joueur — à égalité, le premier de la liste passe devant.
static func _rang_suiveur(world: T.World, c: T.Company, delai: int) -> int:
	var joueur := _joueur_face_a(world, c)
	if joueur == null:
		return 0
	var communs := func(x: T.Company) -> int:
		var n := 0
		for k in x.dealers:
			if joueur.dealers.has(k):
				n += 1
		return n
	var moi: int = communs.call(c)
	var devant := 0
	var avant_moi := true
	for x in world.active():
		if x == c:
			avant_moi = false
			continue
		if x == joueur or not x.is_ai or not x.in_dev().is_empty() or _en_difficulte(x) \
				or world.t - int(x.ai_mem.get("model_t", -99)) < delai:
			continue
		var n: int = communs.call(x)
		if n > moi or (n == moi and avant_moi):
			devant += 1
	return devant


## Pose une décision permanente et l'accepte sur-le-champ (comme la commande « decide » du joueur).
static func _decider(world: T.World, c: T.Company, o: Dictionary) -> bool:
	if O.impossible(world, c, o) != "":
		return false
	world.offre_seq += 1
	o["id"] = world.offre_seq
	o["company"] = c.name
	o["t"] = world.t
	o["expire"] = world.t
	world.offres.append(o)
	if O.accepter(world, c, o["id"]) != "":
		world.offres.erase(o)
		return false
	var cle: String = "decide_" + String(o["type"])
	c.ai_mem[cle] = int(c.ai_mem.get(cle, 0)) + 1
	return true


static func _en_difficulte(c: T.Company) -> bool:
	var losing: bool = c.profit_hist.size() >= 3 and D.psum_last(c.profit_hist, 3) < 0
	var stressed: bool = c.debt > 0.7 * c.credit_line() or c.over_limit > 0
	return losing and stressed


static func _survive(world: T.World, c: T.Company, mem: Dictionary) -> bool:
	if not _en_difficulte(c):
		return false
	mem["repli"] = int(mem.get("repli", 0)) + 1
	mem["repli_t"] = world.t
	if c.dealers.size() > 1 and world.t - int(mem.get("close_t", -8)) >= 4:
		var base: float = E.forecast(world, c)[1]
		var worst = null
		for k in E.dealer_keys(c):
			var without: Array = c.dealers.filter(func(x): return x != k)
			var gross: float = E.forecast(world, c, null, without)[1]
			var net: float = (base - gross) - E.dealer_fixed(D.DISTRICT[k], world.t)
			if worst == null or net < worst[0]:
				worst = [net, k]
		if worst != null and worst[0] < 0:
			if world.annexes_actives() and c.halls.has(worst[1]) and c.halls[worst[1]].get("atelier", false):
				R.fermer_atelier(world, c, worst[1])
			E.close_dealer(c, worst[1])
			mem["close_t"] = world.t
	if c.last.get("util", 1.0) < 0.7 and c.capacity > 100 and not c.pending_capacity:
		E.sell_capacity(c, int(0.2 * c.capacity))
	return true


## Règles 0.7 : ouvre au plus une concession par an, sur le terrain qui rapporte le plus une fois payé
## (prix du terrain étalé sur LOT_PAYBACK trimestres), si le gain couvre largement les frais.
const LOT_PAYBACK := 20.0


static func _open_on_lot(world: T.World, c: T.Company, mem: Dictionary) -> void:
	if c.active_models().is_empty() or world.t - int(mem.get("dealer_t", -8)) < 4 or mem.has("percee_places"):      # 0.16a5 : l'argent de l'usine n'est pas à prendre
		return
	var base: float = E.forecast(world, c)[1]
	var best = null
	for d in D.DISTRICTS:
		if c.dealers.has(d.key):
			continue
		var fixed: float = E.dealer_fixed(d, world.t)
		var ou: Array = E.free_lots(world, d.key)
		if ou.is_empty() and c.rachats.is_empty():       # 0.18a1 : plus rien à vendre dans ce quartier ; un îlot de maisons, alors
			ou = E.rachetables(world, d.key).slice(0, 2)
		for id in ou:
			var cost: float = E.dealer_cost(world, id)
			if c.cash < cost + 400000:
				continue
			c.lots[d.key] = id
			var gross: float = E.forecast(world, c, null, c.dealers + [d.key])[1]
			c.lots.erase(d.key)
			var gain: float = (gross - base) * c.bias.get(d.key, 1.0) - fixed - cost / LOT_PAYBACK
			if gain > 0.5 * fixed and (best == null or gain > best[0]):
				best = [gain, d.key, id, cost]
	if best != null and E.a_raser(world, best[2]):
		E.racheter(world, c, best[2], best[3])
		mem["dealer_t"] = world.t
		world.news.append("%s rachète un îlot de maisons %s et le fait raser : une concession y ouvrira." % [c.name, O.dans(best[1])])
	elif best != null:
		E.open_dealer(c, best[1], best[2], best[3])
		E.noter_terrain(world, c, best[2], best[3])
		mem["dealer_t"] = world.t


## 0.16a5 : un groupe étranger entre au capital du concurrent distancé (regles_010.essor.alliance). Appelé chaque trimestre.
static func alliances(world: T.World) -> void:
	var p: Dictionary = essor(world).get("alliance", {})
	if p.is_empty() or world.t < int(p["des_t"]) or world.t + 8 > world.end_t:
		return
	var rang: Array = world.active()
	rang.sort_custom(func(x, y): return x.value() > y.value())
	if rang.size() < 2:
		return
	var tete: float = rang[0].value()
	var faites := 0
	var derniere := -99
	for c in world.companies:
		if c.ai_mem.has("alliance_t"):
			faites += 1
			derniere = maxi(derniere, int(c.ai_mem["alliance_t"]))
	var choisi: T.Company = null
	for c in rang.slice(1):
		if not c.is_ai or (world.has_meta("joueur_auto") and c == world.companies[0]) or c.ai_mem.get("importateur", false):
			continue
		if c.value() >= float(p["ecart"]) * tete:
			c.ai_mem.erase("distance")
			continue
		c.ai_mem["distance"] = int(c.ai_mem.get("distance", 0)) + 1
		if choisi == null and int(c.ai_mem["distance"]) >= int(p["patience"]) and not c.ai_mem.has("alliance_t"):
			choisi = c
	if choisi == null or world.t - derniere < int(p["delai"]):
		return
	var groupe: String = p["groupes"][(absi(hash(world.seed)) + faites) % p["groupes"].size()]
	var apport: float = roundf(minf(float(p["apport"]) * tete, float(p["apport_maxi"]) * E.wage(world.t) / E.wage(0)) / 100000.0) * 100000.0
	choisi.ai_mem["alliance_t"] = world.t
	choisi.ai_mem["alliance"] = groupe
	choisi.cash += apport
	var rendu: float = minf(choisi.debt, choisi.cash)
	choisi.debt -= rendu
	choisi.cash -= rendu
	choisi.over_limit = 0
	choisi.cost_mult = minf(choisi.cost_mult, float(p["cout"]))
	choisi.agrandissements = maxi(0, choisi.agrandissements - 1)
	for t in D.TECHS:
		if not choisi.techs.has(t.key) and world.companies.any(func(c): return c != null and c != choisi and c.techs.has(t.key)) and E.tech_terms(world, choisi, t.key)[0]:
			choisi.techs.append(t.key)
			if choisi.research == t.key:
				choisi.research = null
	choisi.ai_mem["forme"] = "audace"
	choisi.ai_mem["forme_fin"] = world.t + 20
	world.news.append("%s%s entre au capital %s : il apporte %s, ses méthodes et ses techniques. La course est relancée." % [groupe.left(1).to_upper(), groupe.substr(1), Fmt.de(choisi.name), Fmt.money(apport)])


## 0.16a5 : une concession et la voiture qu'elle demande, chiffrées ensemble (regles_010.essor.percee). Renvoie {q, lot,
## terrain, spec, prix, dev, places et usine (ce qu'il faut ajouter à l'usine pour servir tout le monde, et son prix), gain
## (marge en plus par trimestre, frais de la concession et de ces places déduits), retour (trimestres)}, ou
## {} si rien ne se rembourse. Ne change rien à l'entreprise.
static func percee(world: T.World, c: T.Company) -> Dictionary:
	var p: Dictionary = essor(world).get("percee", {})
	if p.is_empty() or world.t < int(p["des_t"]) or c.dealers.is_empty() or c.dealers.size() >= int(p["concessions"]) or not c.in_dev().is_empty() \
			or c.cash < float(p["caisse"]) * E.wage(world.t) / E.wage(0) or world.end_t - world.t < int(p["retour"]) + D.DEV_QUARTERS:
		return {}
	var corps: Array = D.BODIES.keys().filter(func(b): return E.replaced_by(c, b) == null)
	if corps.is_empty():
		return {}
	var ou := []
	for d in D.DISTRICTS:
		if not c.dealers.has(d.key):
			var libres := E.free_lots(world, d.key)
			if not libres.is_empty():
				ou.append([world.acheteurs(d) * world.budget_de(d), d, libres[0]])
	ou.sort_custom(func(x, y): return x[0] > y[0])
	var base: float = E.forecast(world, c)[1]
	var best := {}
	for x in ou.slice(0, int(p["quartiers"])):
		var d: D.District = x[1]
		c.lots[d.key] = x[2]
		var dl: Array = c.dealers + [d.key]
		var f = best_design(world, c, dl, corps)
		var avec: float = E.forecast(world, c, null, dl)[1]
		c.lots.erase(d.key)
		if f == null:
			continue
		c.lots[d.key] = x[2]
		var unites: float = D.psum(E.forecast(world, c, null, dl, [[f[1], f[2]]])[0].values())
		c.lots.erase(d.key)
		# sans les places pour la fabriquer, la voiture ne rapporte rien : elles sont dans la dépense
		var places: int = int(ceil(maxf(0.0, 1.1 * unites - c.capacity - c.pending_capacity) / 10.0)) * 10
		if places > 0 and c.industrie == "" and E.importateur(world, c).is_empty() and E.agrandissements_restants(world, c) == 0:
			continue
		places = mini(maxi(places, 50) if places > 0 else 0, E.pas_maxi_usine(world))
		var usine: float = places * (float(E.importateur(world, c).get("cout_place", D.CAPEX_UNIT)))
		var part_usine: float = float(E.importateur(world, c).get("part_usine", 1.0))
		var gain: float = avec - base + float(f[0]) - E.dealer_fixed(d, world.t) - places * D.FACTORY_FIXED * E.wage(world.t) * part_usine
		var terrain: float = E.dealer_cost(world, x[2])
		var dev: float = E.cout_dev(world, c, f[1])
		var tout: float = terrain + dev + usine
		if gain <= 0.0 or gain * float(p["retour"]) < tout or c.cash < tout + float(p["reserve"]) * E.wage(world.t) / E.wage(0):
			continue
		if best.is_empty() or gain > float(best["gain"]):
			best = {"q": d.key, "lot": x[2], "terrain": terrain, "spec": f[1], "prix": f[2], "dev": dev, "places": places, "usine": usine, "gain": gain, "retour": int(ceil(tout / gain))}
	return best


## Un concurrent fait sa percée : la concession ouvre, la voiture est mise à l'étude, et la presse le dit.
## 0.17a1 : la réclame à la télévision (à partir d'octobre 1968). Un concurrent la prend pour un an quand elle se paie
## tout de suite, avec de l'argent devant lui : même calcul que la fenêtre du joueur.
static func _tele(world: T.World, c: T.Company, mem: Dictionary) -> void:
	var p: Dictionary = D.CAMPAGNES.get("television", {})
	if p.is_empty() or world.t < int(p["des_t"]) or c.active_models().is_empty() or c.cash < 6.0 * float(p["cout"]) \
			or c.campagnes.any(func(x): return x["type"] == "television"):
		return
	var avant: float = E.forecast(world, c)[1]
	c.campagnes.append({"type": "television", "cible": "", "reste": 4})
	if E.forecast(world, c)[1] - avant < 1.1 * float(p["cout"]):
		c.campagnes.pop_back()
	elif int(mem.get("tele", 0)) == 0:
		mem["tele"] = 1
		world.news.append("%s passe à la télévision : trente secondes avant le journal de vingt heures." % c.name)


static func _faire_percee(world: T.World, c: T.Company, mem: Dictionary) -> void:
	var p: Dictionary = essor(world).get("percee", {})
	# l'usine grandit pour l'arrivée de la voiture : sinon elle prend les places de celles qui font vivre la maison
	var pl := int(mem.get("percee_places", 0))
	if pl > 0 and c.in_dev().all(func(m): return m.dev_left <= 1):
		mem.erase("percee_places")
		if E.importateur(world, c).is_empty():
			var moyens: float = c.cash + 0.5 * maxf(0.0, c.credit_line() - c.debt) - 100000.0
			pl = mini(pl, int(moyens / D.CAPEX_UNIT / 10.0) * 10)
			if c.pending_capacity == 0 and E.agrandissements_restants(world, c) != 0 and pl >= 50:
				E.buy_capacity(c, pl)
				c.agrandissements += 1
		elif c.pending_capacity == 0:
			var im: Dictionary = E.importateur(world, c)
			var plus: int = mini(pl, int(im["contingent"]) - c.capacity)
			var prix: float = plus * float(im["cout_place"])
			if plus > 0 and c.cash > prix:
				c.cash -= prix
				c.factory_book += prix
				c.pending_capacity += plus
				E.book(c, "capex", prix)
	if p.is_empty() or world.t % 4 != absi(hash(c.name)) % 4 or world.t - maxi(int(mem.get("model_t", -99)), int(mem.get("dealer_t", -99))) < int(p["delai"]):
		return
	var x := percee(world, c)
	if x.is_empty():
		return
	E.open_dealer(c, x["q"], x["lot"], x["terrain"])
	E.noter_terrain(world, c, x["lot"], x["terrain"])
	mem["dealer_t"] = world.t
	E.order_model(world, c, ai_name(c, x["spec"]), x["spec"], x["prix"])
	mem["model_t"] = world.t
	mem["percees"] = int(mem.get("percees", 0)) + 1
	mem["percee_places"] = int(x["places"])
	world.news.append("%s sort de ses quartiers : une concession %s, et %s à l'étude pour ses habitants." % [c.name, O.dans(x["q"]),
			String(D.REGLES_010["suiveurs"]["noms"].get(x["spec"].body, "une voiture"))])


## Règles 0.7 : un terrain pour chaque concession de départ, le meilleur pour la première voiture une
## fois payé le supplément éventuel ; puis paiement des suppléments.
static func _starting_lots(world: T.World, c: T.Company, spec: T.Spec, price: float, des: RandomNumberGenerator = null) -> void:
	for k in c.dealers.duplicate():
		var best = null
		var tous := []
		c.lots.erase(k)     # le terrain réservé pendant le choix du quartier doit rester candidat
		for id in E.free_lots(world, k):
			c.lots[k] = id
			var gross: float = E.forecast(world, c, null, null, [[spec, price]])[1]
			var score: float = gross - E.lot_supplement(world, id) / LOT_PAYBACK
			tous.append([score, id])
			if best == null or score > best[0]:
				best = [score, id]
		if best != null:
			c.lots[k] = (best if des == null else _au_sort(des, tous, "terrain"))[1]
		else:
			# jamais de concession sans terrain en règles 0.7 (elle toucherait tout son quartier gratuitement)
			c.lots.erase(k)
			c.dealers.erase(k)
	var chosen := c.lots.duplicate()
	c.lots.clear()
	E.found_lots(world, c, chosen)


## Quartiers de départ : en règles 0.7, chaque quartier est évalué avec son meilleur terrain libre.
static func _try_district(world: T.World, c: T.Company, key: String) -> bool:
	if world.regles == "0.6":
		return true
	var free := E.free_lots(world, key)
	if free.is_empty():
		return false
	c.lots[key] = free[0]
	return true


## 0.15a4 : un choix de départ tiré au sort parmi ceux qui rapportent presque autant que le meilleur (regles_010.depart :
## `quoi` donne la part du meilleur score en dessous de laquelle on n'en veut pas). choix : [[score, …], …].
static func _au_sort(des: RandomNumberGenerator, choix: Array, quoi: String) -> Array:
	var haut := -INF
	for x in choix:
		haut = maxf(haut, float(x[0]))
	var bas := haut - absf(haut) * (1.0 - float(D.REGLES_010["depart"][quoi]))
	var bons := choix.filter(func(x): return float(x[0]) >= bas)
	return bons[des.randi() % bons.size()]


## Installe une IA : ses premières concessions et sa première voiture. des (0.15a4) : le tirage de l'ouverture ; null,
## le meilleur choix à chaque fois (parties de référence).
static func setup_ai(world: T.World, c: T.Company, n_dealers: int = 2, des: RandomNumberGenerator = null) -> void:
	for _i in n_dealers:
		var best = null
		var tous := []
		for d in D.DISTRICTS:
			if c.dealers.has(d.key) or not _try_district(world, c, d.key):
				continue
			var found = best_design(world, c, c.dealers + [d.key])
			c.lots.erase(d.key)
			var score: float = found[0] if found != null else 0.0
			tous.append([score, d.key])
			if best == null or score > best[0]:
				best = [score, d.key]
		if des != null:
			best = _au_sort(des, tous, "quartier")
		c.dealers.append(best[1])
		_try_district(world, c, best[1])
	var bd: Array = best_design(world, c)
	if des != null:
		var voitures := []
		for corps in D.BODIES.keys():
			var x = best_design(world, c, null, [corps])
			if x != null:
				voitures.append(x)
		bd = _au_sort(des, voitures, "voiture")
	var spec: T.Spec = bd[1]
	var price: float = bd[2]
	var units: Dictionary = E.forecast(world, c, null, null, [[spec, price]])[0]
	var need: float = 1.15 * D.psum(units.values())
	_found_for(c, need)
	if world.regles != "0.6":
		_starting_lots(world, c, spec, price, des)
	E.order_model(world, c, ai_name(c, spec), spec, price, true)
	c.spend = {}
	c.ai_mem["model_t"] = 0


static func _found_for(c: T.Company, need: float) -> void:
	var cap: int = D.FACTORY_TIERS[-1][1]
	for tier in D.FACTORY_TIERS:
		if tier[1] >= need:
			cap = tier[1]
			break
	E.found_company(c, cap)


## Prochaine voiture d'une stratégie type : la conception est imposée, seul le prix est choisi.
static func next_in_pipeline(world: T.World, c: T.Company):
	var mem := c.ai_mem
	var plan: Array = mem["pipeline"]
	var i: int = int(mem.get("pipeline_i", 0))
	if i >= plan.size() or int(plan[i][0]) > world.year() or world.an_moteur(plan[i][2]) > world.year():
		return null
	var body: String = plan[i][1]
	var engine: String = plan[i][2]
	var finish: String = plan[i][3]
	var options := []
	for o in c.options_available():
		if (mem.get("options") == "toutes" or o == "securite") and D.option_convient(body, o):
			options.append(o)
	var spec := E.make_spec(body, engine, finish, options, c.passive_techs(), E.ligne_par_defaut(world, c))
	var removed = E.replaced_by(c, body)
	var exclude := [removed] if removed != null else []
	var cost: float = E.unit_cost(spec, c, world)
	var best = null
	for mult in D.PRICE_GRID:
		var price: float = D.rnd10(cost * mult)
		var gross: float = E.forecast(world, c, null, null, [[spec, price]], exclude)[1]
		if best == null or gross > best[0]:
			best = [gross, price]
	var base: float = E.forecast(world, c)[1]
	return [best[0] - base, spec, best[1], removed]


## Installe une stratégie type : deux meilleures concessions pour sa première voiture, usine adaptée.
static func setup_archetype(world: T.World, c: T.Company, plan: Dictionary) -> void:
	c.bias = plan["bias"].duplicate()
	c.ai_mem["pipeline"] = plan["pipeline"].duplicate(true)
	c.ai_mem["options"] = plan["options"]
	c.ai_mem["rd_share"] = plan["rd_share"]
	c.ai_mem["pipeline_i"] = 0
	c.ai_mem["rd_min"] = plan.get("rd_min", 30000)
	var keys := []
	for d in D.DISTRICTS:
		keys.append(d.key)
	var best = null
	for pair in D.combinations(keys, 2):
		c.dealers = pair.duplicate()
		c.lots.clear()
		if not (_try_district(world, c, pair[0]) and _try_district(world, c, pair[1])):
			continue
		var found = next_in_pipeline(world, c)
		if best == null or found[0] > best[0][0]:
			best = [found, pair]
	c.lots.clear()
	var spec: T.Spec = best[0][1]
	var price: float = best[0][2]
	c.dealers = best[1].duplicate()
	var units: Dictionary = E.forecast(world, c, null, null, [[spec, price]])[0]
	var need: float = 1.15 * D.psum(units.values())
	_found_for(c, need)
	if world.regles != "0.6":
		_starting_lots(world, c, spec, price)
	E.order_model(world, c, ai_name(c, spec), spec, price, true)
	c.spend = {}
	c.ai_mem["model_t"] = 0
	c.ai_mem["pipeline_i"] = 1


## Règles "0.6" : Montclair seul face au joueur (ou à Adler en joueur automatique), comme les scénarios
## historiques. Règles "0.7" et suivantes : Montclair (populaire) et Adler (haut de gamme, innovant) face au
## joueur, qui s'installe après eux ; le joueur automatique s'appelle alors Minerva. Règles "0.8" : offres.
static func new_world(seed: int = 0, player_ai: bool = false, archetype = null, deterministic: bool = false,
		end_year: int = 0, rival: bool = true, regles: String = "0.8", cout_rivaux: float = 1.0,
		cout_joueur: float = 1.0, visage: String = "", ville: String = "") -> T.World:
	D.charger()
	var world := T.World.new(seed, deterministic, end_year)
	world.regles = regles
	world.ville = ville if D.charger_ville(ville) and ville != "officielle" else ""     # 0.18a1
	if world.ville == "":
		D.charger_ville("")
	if visage != "" and world.regles_010():
		donner_visage(world, visage)       # avant l'installation des concurrents : ils s'installent dans cette ville-là
	var des: RandomNumberGenerator = null
	if visage != "" and world.regles_010() and D.REGLES_010.has("depart"):
		des = RandomNumberGenerator.new()          # 0.15a4 : tirage propre, comme le visage : il ne prend rien au hasard de la partie
		des.seed = hash("depart:%d" % world.seed)
	if rival:
		var montclair := T.Company.new("Montclair", true, D.MONTCLAIR_BIAS)
		montclair.ai_mem.merge(D.MONTCLAIR_STYLE, true)
		if regles != "0.6":
			montclair.cost_mult = cout_rivaux
		world.companies.append(montclair)
		setup_ai(world, montclair, 2, des)
		if regles != "0.6":
			var adler := T.Company.new("Adler", true, D.ADLER_BIAS)
			adler.ai_mem.merge(D.ADLER_STYLE, true)
			adler.cost_mult = cout_rivaux
			world.companies.append(adler)
			setup_ai(world, adler, 2, des)
	if archetype != null:
		var bot := T.Company.new(archetype)
		if regles != "0.6":
			bot.cost_mult = cout_joueur
		world.companies.insert(0, bot)
		setup_archetype(world, bot, D.ARCHETYPES[archetype])
	elif player_ai:
		var bot := T.Company.new("Adler", true, D.ADLER_BIAS) if regles == "0.6" else T.Company.new("Minerva", true)
		if regles != "0.6":
			bot.cost_mult = cout_joueur
		world.companies.insert(0, bot)
		setup_ai(world, bot)
	E.update_events(world)
	return world


# ----------------------------------------------------------------------------- le visage de la ville (0.11a3)
## Donne à la ville de cette partie un visage (regles_010.visages) : « hasard » le tire de la graine, sinon la clé
## demandée. Chaque visage grossit ou réduit des quartiers et déplace un peu ce qu'on y juge un prix normal ; un
## léger bruit s'y ajoute ; le nombre total d'acheteurs de la ville reste celui de la ville de référence, pour que
## l'équilibre économique ne dépende pas du tirage. Tirage propre (graine seule) : il ne consomme rien du hasard
## de la partie.
static func donner_visage(world: T.World, cle: String) -> void:
	var p: Dictionary = D.REGLES_010.get("visages", {})
	var liste: Array = p.get("liste", [])
	if liste.is_empty():
		return
	var rng := RandomNumberGenerator.new()
	rng.seed = hash("visage:%d" % world.seed)
	var v: Dictionary = {}
	if cle == "hasard":
		v = liste[rng.randi() % liste.size()]
	else:
		for x in liste:
			if x["cle"] == cle:
				v = x
	if v.is_empty():
		return
	var bruit := float(p.get("bruit", 0.0))
	var base := 0.0
	var somme := 0.0
	var m := {}
	for d in D.DISTRICTS:
		var a: float = float(v.get("acheteurs", {}).get(d.key, 1.0)) * (1.0 + rng.randf_range(-bruit, bruit)) * D.part_ville(world.ville, d.key)
		var b: float = float(v.get("budget", {}).get(d.key, 1.0)) * (1.0 + rng.randf_range(-bruit, bruit) * 0.5)
		m[d.key] = [a, b]
		base += d.buyers0
		somme += d.buyers0 * a
	for k in m:
		m[k] = [snappedf(m[k][0] * base / somme, 0.001), snappedf(m[k][1], 0.001)]
	world.visage = String(v["cle"])
	world.clienteles = m
	# 0.14a1 : les goûts — ce que le visage ajoute aux poids des attributs dans certains quartiers
	world.poids = {}
	for d in D.DISTRICTS:
		var g: Dictionary = v.get("gouts", {}).get(d.key, {})
		if g.is_empty():
			continue
		var w := []
		for i in D.ATTRS.size():
			w.append(snappedf(maxf(0.0, d.w[i] + float(g.get(D.ATTRS[i], 0.0))), 0.001))   # arrondi : la sauvegarde le rend tel quel
		world.poids[d.key] = w


## Le visage de la ville d'une partie : {"cle", "nom", "mot"}, ou {} pour la ville de référence.
static func visage_de(world: T.World) -> Dictionary:
	for x in D.REGLES_010.get("visages", {}).get("liste", []):
		if x["cle"] == world.visage:
			return x
	return {}


# ----------------------------------------------------------------------------- nouveaux venus (règles 0.10)
## 0.15a3 : Kessler, constructeur allemand de voitures populaires, s'installe de la même façon en 1968 (jeu complet).
static func nouveaux_venus(world: T.World) -> void:
	_nouveau_venu(world, "bellandi", "Bellandi")
	if world.complet():
		_nouveau_venu(world, "kessler", "Kessler")


## Bellandi, constructeur italien de voitures de sport, s'installe en 1958 comme importateur : pas d'usine en ville
## (ses voitures viennent d'Italie), deux concessions dans les quartiers aisés, une gamme haut de gamme. Une seule fois.
static func _nouveau_venu(world: T.World, cle: String, nom: String) -> void:
	var p: Dictionary = D.REGLES_010.get(cle, {})
	if p.is_empty() or world.t != int(p["t"]) or world.t + 4 >= world.end_t:
		return
	for c in world.companies:
		if c.name == nom:
			return
	var b := T.Company.new(nom, true)
	var plan: Dictionary = p["plan"]
	# les deux meilleurs quartiers libres pour son coupé ; s'il n'y a plus de terrain, il reste en Italie
	var libres := 0
	for d in D.DISTRICTS:
		if not E.free_lots(world, d.key).is_empty():
			libres += 1
	if libres < 2:
		return
	world.companies.append(b)
	for k in p.get("techs", []):
		b.techs.append(k)
	setup_archetype(world, b, plan)
	b.cost_mult = float(p["cout"])
	b.ai_mem["importateur"] = true
	if cle != "bellandi":
		b.ai_mem["venu"] = cle
	b.cash += float(p.get("apport", 0.0))
	b.awareness = float(p.get("marque", {}).get("notoriete", b.awareness))
	b.reputation = float(p.get("marque", {}).get("reputation", b.reputation))
	if world.complet():
		E.poser_cote(world)
	var im: Dictionary = p.get("importateur", {})
	if not im.is_empty() and world.complet():        # 0.15a3 : l'usine et l'essentiel du développement sont en Italie
		b.ai_mem["pipeline"] = im["pipeline"].duplicate(true)
		b.cash += b.factory_book
		b.factory_book = 0.0
		for m in b.models:
			var rendu: float = m.dev_cost * (1.0 - float(im["part_dev"]))
			b.cash += rendu
			m.dev_cost -= rendu
			m.book -= rendu
			m.cost_total -= rendu
	world.news.append(String(p.get("nouvelle", "Bellandi, le constructeur italien de voitures de sport, ouvre ses premières concessions : %s.")) % ", ".join(
			b.dealers.map(func(k): return D.DISTRICT[k].name)))

