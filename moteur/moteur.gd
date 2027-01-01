# Moteur économique : physique des voitures, marché, comptabilité, trimestre.
# Portage de engine.py (version Python 0.4). Le moteur Python fait foi : chaque formule
# garde l'ordre de ses opérations, pour retrouver les mêmes résultats au centime près.
# Aucune entrée-sortie ici.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Us = preload("res://moteur/usine.gd")
const Ex = preload("res://moteur/export.gd")
const Cr = preload("res://moteur/crises.gd")
const Sl = preload("res://moteur/salon.gd")

static var _spec_cache: Dictionary = {}


# ----------------------------------------------------------------------------- physique
## Vitesse maximale (m/s) : puissance aux roues = traînée + roulement.
static func top_speed(mass_run: float, cda: float, power_w: float) -> float:
	var lo := 5.0
	var hi := 90.0
	for _i in 40:
		var v := (lo + hi) / 2
		var need := 0.5 * D.RHO * cda * pow(v, 3.0) + D.CRR * mass_run * D.G * v
		if need < power_w * D.ETA_TRANS:
			lo = v
		else:
			hi = v
	return lo


static func _eta(eta_max: float, load: float) -> float:
	return eta_max * (0.55 + 0.45 * minf(1.0, load / 0.35))


## L/100 km sur un cycle mixte (60 % route à 80 km/h, 40 % ville).
static func fuel_consumption(mass_run: float, cda: float, power_w: float, eta_max: float) -> float:
	var v := 80 / 3.6
	var force := 0.5 * D.RHO * cda * v * v + D.CRR * mass_run * D.G
	var e_route := force * 1e5 / D.ETA_TRANS / _eta(eta_max, force * v / D.ETA_TRANS / power_w)

	v = 30 / 3.6
	var v_peak := 50 / 3.6
	var stops := 250
	force = 0.5 * D.RHO * cda * v * v + D.CRR * mass_run * D.G
	var energy := force * 1e5 + 0.5 * mass_run * pow(v_peak, 2.0) * stops
	var p_mean := energy / (1e5 / v) / D.ETA_TRANS
	var e_ville := energy / D.ETA_TRANS / _eta(eta_max, p_mean / power_w)
	return (0.6 * e_route + 0.4 * e_ville) / (D.FUEL_MJ_L * 1e6)


static func spec_key(body: String, engine: String, finish: String, options: Array, passive: Array, ligne: String = "") -> String:
	return "%s|%s|%s|%s|%s%s" % [body, engine, finish, ",".join(options), ",".join(passive), ("|" + ligne) if ligne != "" else ""]


## Fiche technique (fonction pure, mise en cache).
static func make_spec(body: String, engine: String, finish: String, options: Array = [], passive: Array = [], ligne: String = "") -> T.Spec:
	if not D.LIGNES.has(ligne):
		ligne = ""
	var key := spec_key(body, engine, finish, options, passive, ligne)
	var lg: Dictionary = D.LIGNES.get(ligne, {})
	var cached = _spec_cache.get(key)
	if cached != null:
		return cached
	var b: D.Body = D.BODIES[body]
	var e: D.EngineDef = D.ENGINES[engine]
	var f: D.Finish = D.FINISHES[finish]
	var mass: float = (b.mass * (0.92 if passive.has("mono") else 1.0) + e.mass + f.mass
			+ (15 if options.has("susp") else 0) + (25 if options.has("securite") else 0))
	var power: float = e.power * (1.08 if passive.has("oht") else 1.0) * (1.10 if options.has("injection") else 1.0)
	var eta: float = e.eta + (0.015 if passive.has("oht") else 0.0) + (0.02 if options.has("injection") else 0.0)
	var cda: float = b.cda * (0.90 if passive.has("aero") else 1.0) * float(lg.get("cda", 1.0))
	var m_run: float = mass + D.PAYLOAD
	var vmax := top_speed(m_run, cda, power * 1000) * 3.6
	var t0100: float = 386 * m_run / (0.55 * D.ETA_TRANS * power * 1000) if vmax > 105 else INF
	var conso := fuel_consumption(m_run, cda, power * 1000, eta)
	var pw: float = power * 1000 / m_run
	var perf: float = 100 * (0.5 * D.clampx((pw - 12) / 68, 0, 1) + 0.5 * D.clampx((vmax - 80) / 110, 0, 1))
	perf = D.clampx(perf + (5 if options.has("disques") else 0))
	var confort := D.clampx(b.confort + f.confort + e.confort
			+ (8 if options.has("susp") else 0) + (2 if options.has("securite") else 0) + float(lg.get("confort", 0.0)))
	var prestige := D.clampx(b.prestige + f.prestige + e.prestige
			+ (6 if options.has("disques") else 0) + (3 if options.has("securite") else 0) + float(lg.get("prestige", 0.0)))
	var utilite := D.clampx(b.utilite - (15 if pw < 14 else 0) + float(lg.get("utilite", 0.0)))
	var fiab: float = D.clampx(e.fiab + f.fiab - (5 if options.has("injection") else 0))
	# 0.15a3 : les technologies du jeu complet décrivent leurs effets dans les données
	for k in options + passive:
		var ef: Dictionary = D.TECH[k].effets if D.TECH.has(k) else {}
		if ef.is_empty():
			continue
		var masse2: float = mass * float(ef.get("masse", 1.0))
		eta += float(ef.get("rendement", 0.0))
		if masse2 != mass or ef.has("rendement"):
			mass = masse2
			m_run = mass + D.PAYLOAD
			vmax = top_speed(m_run, cda, power * 1000) * 3.6
			t0100 = 386 * m_run / (0.55 * D.ETA_TRANS * power * 1000) if vmax > 105 else INF
			conso = fuel_consumption(m_run, cda, power * 1000, eta)
			var pw2: float = power * 1000 / m_run
			perf = D.clampx(perf + 50 * (D.clampx((pw2 - 12) / 68, 0, 1) - D.clampx((pw - 12) / 68, 0, 1)))
			pw = pw2
		perf = D.clampx(perf + float(ef.get("perf", 0.0)))
		confort = D.clampx(confort + float(ef.get("confort", 0.0)))
		prestige = D.clampx(prestige + float(ef.get("prestige", 0.0)))
		utilite = D.clampx(utilite + float(ef.get("utilite", 0.0)))
		fiab = D.clampx(fiab + float(ef.get("fiab", 0.0)))
	var opt_costs := []
	for o in options:
		opt_costs.append(float(D.OPTION_COST[o]))
	var parts: float = e.cost + f.cost + D.psum(opt_costs)
	var labor: float = b.labor * (0.97 if passive.has("mono") else 1.0) * float(lg.get("labor", 1.0))

	var s := T.Spec.new()
	s.body = body; s.engine = engine; s.finish = finish
	s.options = options.duplicate(); s.passive = passive.duplicate()
	s.mass = mass; s.power = power; s.vmax = vmax; s.t0100 = t0100; s.conso = conso
	s.confort = confort; s.perf = perf; s.prestige = prestige; s.utilite = utilite; s.fiab = fiab
	s.cost_parts = parts; s.labor = labor
	s.ligne = ligne
	_spec_cache[key] = s
	return s


static func spec_from(recipe: Array) -> T.Spec:
	return make_spec(recipe[0], recipe[1], recipe[2], recipe[3], recipe[4], str(recipe[5]) if recipe.size() > 5 else "")


## Règles 0.9g : la ligne qu'un constructeur donne à ses voitures quand il ne choisit pas (les concurrents : Adler la
## basse, Montclair la ronde ; le joueur la ronde par défaut). "" avant 0.9g.
static func ligne_par_defaut(world: T.World, comp: T.Company) -> String:
	if not world.lignes_actives():
		return ""
	return "b" if comp.name == "Adler" else "a"


# ----------------------------------------------------------------------------- coûts, notes, attentes
## Indice des salaires : ils suivent le pouvoir d'achat des acheteurs.
static func wage(t: int) -> float:
	return pow(1 + D.BUDGET_GROWTH, t / 4.0)


static func dealer_fixed(d: D.District, t: int) -> float:
	return (D.DEALER_BASE + D.DEALER_PER_BUYER * d.buyers(t)) * wage(t)


static func warranty_cost(spec: T.Spec, comp: T.Company, q_on_sale: int = 8) -> float:
	return (100 - effective_fiab(spec, comp, q_on_sale)) * D.WARRANTY


## Marge par voiture, frais commerciaux et garanties déduits.
## 0.15a2 : pose la cote boursière sur chaque entreprise (jeu complet, règles 0.10). Le trimestre le refait de
## lui-même ; l'interface l'appelle après une fondation, un changement de durée ou un chargement, pour que la valeur
## affichée soit la bonne sans attendre le trimestre suivant.
static func poser_cote(world: T.World) -> void:
	var pb: Dictionary = D.REGLES_010.get("bourse", {}) if world.regles_010() else {}
	var oui: bool = not pb.is_empty() and world.end_t > int(pb.get("demo_t", 44))
	for c in world.companies:
		c.cote = oui
		if oui:
			c.cote_multiple = float(pb.get("multiple", 8.0))
			c.cote_trimestres = int(pb.get("trimestres", 12))


## 0.18a4 : ce que les actionnaires prendraient sur une caisse de `cash`, et la réserve qu'ils laissent à la maison. La règle
## est la même pour tous ; la fin d'année l'applique (run_quarter), les écrans l'annoncent (dividende_prevu).
static func dividende(c: T.Company, cash: float) -> Dictionary:
	var pb: Dictionary = D.REGLES_010.get("bourse", {})
	var fixes: float = float(c.last.get("factory", 0.0)) + float(c.last.get("dealers", 0.0)) + float(c.last.get("overhead", 0.0)) \
			+ float(c.last.get("rd", 0.0)) + float(c.last.get("ads", 0.0))
	var reserve: float = maxf(float(pb.get("reserve_mini", 3000000.0)), float(pb.get("reserve_trimestres", 8)) * fixes)
	var verse: float = float(pb.get("part", 0.5)) * (cash - reserve)
	return {"reserve": reserve, "verse": floorf(verse / 1000.0) * 1000.0 if verse >= 10000.0 else 0.0}


## 0.18a4 (audit 0.18a3 : deux millions partis en décembre 1961 sans prévenir) : la prochaine assemblée, {} s'il n'y en a pas.
## {"t": le trimestre où elle se tient, "dans": trimestres d'ici là, "caisse": celle qu'on prévoit alors, "reserve", "verse"}.
static func dividende_prevu(world: T.World, c: T.Company) -> Dictionary:
	var pb: Dictionary = D.REGLES_010.get("bourse", {}) if world.regles_010() else {}
	if pb.is_empty() or world.end_t <= int(pb.get("demo_t", 44)) or c.capacity <= 0 or c.last.is_empty():
		return {}
	var t := maxi(world.t, int(pb.get("des_t", 44)))
	t += posmod(3 - t, 4)
	if t >= world.end_t:
		return {}
	var n := t - world.t + 1                          # les trimestres à jouer jusqu'à la clôture comprise
	var flux: float = float(c.last.get("profit", 0.0)) + float(c.last.get("deprec", 0.0))      # le trimestre dernier, sans les dépenses d'un jour
	var caisse: float = maxf(0.0, c.cash + n * flux)
	var r := dividende(c, caisse)
	return {"t": t, "dans": n - 1, "caisse": caisse, "reserve": r["reserve"], "verse": r["verse"] if c.debt <= 0.0 else 0.0}


static func unit_margin(price: float, spec: T.Spec, comp: T.Company, world: T.World, cum: int = 0, q_on_sale: int = 8) -> float:
	return price * (1 - D.SALES_RATE) - unit_cost(spec, comp, world, cum) - warranty_cost(spec, comp, q_on_sale)


## Courbe d'apprentissage : le coût baisse avec la production cumulée.
static func learning(cum: int) -> float:
	return maxf(0.82, 1 - 0.06 * (log(1 + cum / 300.0) / log(10.0)))


static func unit_cost(spec: T.Spec, comp: T.Company, world: T.World, cum: int = 0) -> float:
	var labor: float = spec.labor * (0.85 if comp.techs.has("chaine") else 1.0) * wage(world.t)
	if not comp.cf.is_empty():                       # 0.15a6 : les grandes décisions
		labor *= float(comp.cf.get("salaire", 1.0))
	if comp.techs.has("robots"):                     # 0.15a3
		labor *= float(D.TECH["robots"].effets["main_oeuvre"])
	if comp.industrie == "moderne" and comp.industrie_reste == 0:
		labor *= float(D.REGLES_010["industrie"]["moderne"]["main_oeuvre"])
	return (spec.mass * D.MAT_COST_KG * world.steel * chronique(world, "steel") + spec.cost_parts + labor + float(comp.cf.get("voiture", 0.0)) * wage(world.t)) * learning(cum) * comp.cost_mult * comp.outillage_eff() \
			* (atelier_cout(comp) if not comp.ateliers.is_empty() else 1.0) * (Us.cout_sites(comp, spec.body) if not comp.sites.is_empty() else 1.0)


static func effective_fiab(spec: T.Spec, comp: T.Company, q_on_sale: int) -> float:
	var youth: float = 8 * maxf(0.0, 1 - q_on_sale / 4.0)          # défauts de jeunesse
	return D.clampx(spec.fiab + (5 if comp.techs.has("qualite") else 0) + (float(D.TECH["corrosion"].effets["fiab"]) if comp.techs.has("corrosion") else 0.0) - youth
			+ (atelier_note(comp, "fiab") if not comp.ateliers.is_empty() else 0.0) + (Us.cadence(comp, "fiab", 0.0) if comp.cadence != "" else 0.0) + float(comp.cf.get("fiab", 0.0)))


## Notes sur 100 telles que les acheteurs les perçoivent ce trimestre.
static func scores(spec: T.Spec, comp: T.Company, world: T.World, q_on_sale: int = 8) -> Dictionary:
	return {
		"eco": D.clampx(100 * (15 - spec.conso * world.fuel) / 10.5 + float(comp.cf.get("eco", 0.0))),
		"fiab": effective_fiab(spec, comp, q_on_sale),
		"confort": spec.confort if not comp.cf.has("confort") else D.clampx(spec.confort + float(comp.cf["confort"])),      # 0.17a1
		"perf": spec.perf if not comp.cf.has("perf") else D.clampx(spec.perf + float(comp.cf["perf"])),
		"prestige": D.clampx(spec.prestige + D.clampx(40 * (comp.image - 1), -20, 20)
				+ (atelier_note(comp, "prestige") if not comp.ateliers.is_empty() else 0.0) + (Us.cadence(comp, "prestige", 0.0) if comp.cadence != "" else 0.0) + float(comp.cf.get("prestige", 0.0))),
		"utilite": spec.utilite,
	}


## Niveau de confort ou de performances que les acheteurs jugent normal à la date t.
static func expected(attr: String, t: int) -> float:
	return D.EXPECT_1975[attr] * minf(1.0, float(t) / D.N_QUARTERS)


static func segment_expected(body: String, attr: String, t: int) -> float:
	var r: Array = D.SEGMENT_EXPECT[body][attr]
	var lo: float = r[0]
	var hi: float = r[1]
	return lo + (hi - lo) * minf(1.0, float(t) / D.N_QUARTERS)


## Écarts aux exigences du segment : [[attribut, note, niveau attendu]] pour chaque exigence non tenue.
static func segment_gaps(spec: T.Spec, comp: T.Company, world: T.World, q_mature: int = 8) -> Array:
	var gaps := []
	for attr in D.SEGMENT_EXPECT[spec.body]:
		var have: float
		if attr == "eco":
			have = D.clampx(100 * (15 - spec.conso) / 10.5)
		elif attr == "fiab":
			have = effective_fiab(spec, comp, q_mature)
		else:
			have = spec.attr(attr)
		var need := segment_expected(spec.body, attr, world.t)
		if have < need:
			gaps.append([attr, have, need])
	return gaps


## Technologies que `comp` est seul à maîtriser.
static func exclusive_techs(world: T.World, comp: T.Company) -> Array:
	var out := []
	for k in comp.techs:
		var shared := false
		for c in world.active():
			if c != comp and c.techs.has(k):
				shared = true
				break
		if not shared:
			out.append(k)
	return out


static func exclusives_in(world: T.World, comp: T.Company, spec: T.Spec) -> Array:
	var excl := exclusive_techs(world, comp)
	var out := []
	for k in spec.options + spec.passive:
		if excl.has(k):
			out.append(k)
	return out


## Utilité hors prix d'un modèle pour les acheteurs du quartier d.
## q_style < 0 tient lieu du None de Python : l'âge se compte alors depuis q_mature.
static func utility_base(spec: T.Spec, comp: T.Company, d: D.District, world: T.World, q_mature: int = 8, q_style: int = -1) -> float:
	var s := scores(spec, comp, world, q_mature)
	var w: Array = world.poids_de(d)          # 0.14a1 : les goûts de la ville (visage), sinon les poids du quartier
	var u: float = (w[0] * world.eco_mult * s["eco"] + w[1] * chronique(world, "fiab") * s["fiab"] + w[2] * s["confort"]
			+ w[3] * s["perf"] + w[4] * s["prestige"] + w[5] * s["utilite"]) / 100
	if world.suite_active():                         # 0.17a1 : ce que l'époque met en avant ou en retrait
		for k in ["confort", "perf", "prestige", "utilite"]:
			var g := chronique(world, k)
			if g != 1.0:
				u += (g - 1.0) * w[D.ATTRS.find(k)] * s[k] / 100
	for pair in [["confort", 2], ["perf", 3]]:       # exigences qui montent avec les années
		var k: String = pair[0]
		u -= D.EXPECT_WEIGHT * (0.5 + w[pair[1]]) * maxf(0.0, expected(k, world.t) - s[k]) / 100
	if world.chaine:                                 # 0.18a3 : la fiabilité qu'on juge normale monte aussi
		var attendue := Cr.fiab_attendue(world)
		if attendue > s["fiab"]:
			u -= D.EXPECT_WEIGHT * (0.5 + w[1]) * (attendue - s["fiab"]) / 100
	u += D.REP_WEIGHT * comp.reputation / 100
	var age := (q_mature if q_style < 0 else q_style) / 4.0
	u -= minf(D.AGE_PENALTY_MAX, D.AGE_PENALTY * maxf(0.0, age - D.AGE_FREE_YEARS))
	if world.year() >= D.SAFETY_YEAR and not spec.options.has("securite"):
		u -= D.SAFETY_PENALTY
	u += minf(D.EXCLU_MAX, D.EXCLU_BONUS * exclusives_in(world, comp, spec).size())
	for g in segment_gaps(spec, comp, world, q_mature):
		u -= D.SEGMENT_WEIGHT * (g[2] - g[1]) / 100
	if spec.body == "coupe" and world.complet():      # 0.15a3 : la clientèle sportive
		u += gout_sport(world) * 0.5 * (w[3] + w[4]) * envie_sport(s["perf"])
	return u + D.U_BASE + float(comp.cf.get("attrait", 0.0)) + float(comp.cf.get("banal", 0.0))


## 0.15a3 : la force de la clientèle sportive ce trimestre (bloc « sport »), et ce qu'une voiture en capte selon ses
## performances (0 à 1).
static func gout_sport(world: T.World) -> float:
	var p: Dictionary = D.REGLES_010.get("sport", {})
	if p.is_empty() or not world.complet():
		return 0.0
	return float(p["poids"]) * D.clampx((world.t - float(p["des_t"])) / maxf(1.0, float(p["plein_t"]) - float(p["des_t"])), 0, 1) / maxf(1.0, world.fuel)


static func envie_sport(perf: float) -> float:
	var p: Dictionary = D.REGLES_010.get("sport", {})
	return D.clampx((perf - float(p["perf_mini"])) / (float(p["perf_plein"]) - float(p["perf_mini"])), 0, 1)


## 0.15a3 : ce que coûte à cette entreprise le développement d'une voiture : le coût de la fiche, ou la part qu'en
## paie un importateur (Bellandi, jeu complet).
static func cout_dev(world: T.World, comp: T.Company, spec: T.Spec) -> float:
	var dev: float = spec.dev_cost(world.t)
	return dev * float(importateur(world, comp).get("part_dev", 1.0))


## … les conditions d'un importateur (Bellandi, Kessler) dans le jeu complet ; {} pour tous les autres.
static func importateur(world: T.World, comp: T.Company) -> Dictionary:
	if not comp.ai_mem.get("importateur", false) or not world.complet():
		return {}
	return D.REGLES_010.get(comp.ai_mem.get("venu", "bellandi"), {}).get("importateur", {})


## 0.15a3 : les frais fixes de l'usine (personnel, entretien), avec le choix industriel ou le dépôt d'un importateur.
static func frais_usine(world: T.World, c: T.Company) -> float:
	var f: float = c.capacity * D.FACTORY_FIXED * wage(world.t) * float(c.cf.get("fixe", 1.0))
	if not c.sites.is_empty():
		f += Us.siege(world, c)                      # 0.15a5 : une direction par usine
	if not world.complet():
		return f
	f *= float(importateur(world, c).get("part_usine", 1.0))
	if c.industrie != "" and c.industrie_reste == 0:
		var pi: Dictionary = D.REGLES_010["industrie"][c.industrie]
		f = f * float(pi.get("fixe", 1.0)) + float(pi.get("siege", 0.0)) * wage(world.t)
	return f


# ----------------------------------------------------------------------------- le choix industriel (0.15a3)
## Part des voitures vendues dans la ville par cette entreprise, sur les quatre derniers trimestres.
static func part_ville(world: T.World, comp: T.Company) -> float:
	var tout := 0.0
	var moi := 0.0
	for c in world.companies:
		if c.bankrupt:
			continue
		var n := D.psum_last(c.units_hist, 4)
		tout += n
		if c == comp:
			moi = n
	return moi / tout if tout > 0.0 else 0.0


## Ce que propose le choix industriel : {possible, raison, cout, delai, …}. quoi : "moderne" ou "seconde".
static func industrie_termes(world: T.World, comp: T.Company, quoi: String) -> Dictionary:
	var p: Dictionary = D.REGLES_010.get("industrie", {})
	if not world.complet() or not p.has(quoi) or not (p[quoi] is Dictionary):
		return {"possible": false, "raison": "Ce choix n'existe pas dans cette partie."}
	var q: Dictionary = p[quoi]
	var places: int = comp.capacity + comp.pending_capacity if quoi == "moderne" else int(q["places"])
	var out := {"possible": true, "raison": "", "cout": float(places) * float(q["cout_place"]), "delai": int(q["delai"]), "places": places,
			"frais": (float(q.get("fixe", 1.0)) - 1.0) * comp.capacity * D.FACTORY_FIXED * wage(world.t) if quoi == "moderne"
					else (places * D.FACTORY_FIXED + float(q["siege"])) * wage(world.t), "part": part_ville(world, comp)}
	if world.t < int(p["des_t"]):
		out["possible"] = false
		out["raison"] = "Pas avant %d." % (D.START_YEAR + int(p["des_t"]) / 4)
	elif comp.industrie != "":
		out["possible"] = false
		out["raison"] = "Votre choix est fait."
	elif comp.capacity <= 0:
		out["possible"] = false
		out["raison"] = "Il faut une usine."
	elif quoi == "seconde" and world.chaine and not comp.is_ai:
		out["possible"] = false
		out["raison"] = "Vos autres usines se bâtissent sur les terrains de la carte."
	elif quoi == "seconde" and world.chaine and Us.p()["sites"].keys().all(func(k): return Us.occupant(world, k) != null):
		out["possible"] = false
		out["raison"] = "Tous les terrains industriels sont pris."
	elif quoi == "seconde" and out["part"] > float(p["part_maxi"]):
		out["possible"] = false
		out["raison"] = "La préfecture refuse : vous vendez déjà %d %% des voitures de la ville, plus que les %d %% admis." % [int(round(100 * out["part"])), int(round(100 * float(p["part_maxi"])))]
	elif world.t + int(q["delai"]) >= world.end_t:
		out["possible"] = false
		out["raison"] = "Trop tard pour s'y retrouver."
	return out


## Lance le chantier (les conditions sont vérifiées par l'appelant).
static func lancer_industrie(world: T.World, comp: T.Company, quoi: String) -> void:
	var tm := industrie_termes(world, comp, quoi)
	comp.industrie = quoi
	comp.industrie_reste = int(tm["delai"])
	if quoi == "seconde" and world.chaine:           # 0.15a5 : elle prend un des terrains de la carte (« ia » : ses places sont comptées par « industrie »)
		for k in Us.p()["sites"]:
			if Us.occupant(world, k) == null:
				comp.sites.append({"site": k, "places": int(tm["places"]), "reste": int(tm["delai"]), "corps": "", "part": 0.0, "ia": true})
				break
	comp.cash -= tm["cout"]
	comp.factory_book += tm["cout"]
	book(comp, "capex", tm["cout"])
	world.news.append("%s %s : %s de travaux, %d trimestres." % [comp.name,
			"modernise son usine" if quoi == "moderne" else "construit une seconde usine", Fmt.money(tm["cout"]), int(tm["delai"])])


## Concessions dans l'ordre canonique des quartiers.
static func dealer_keys(comp: T.Company) -> Array:
	var out := []
	for d in D.DISTRICTS:
		if comp.dealers.has(d.key):
			out.append(d.key)
	return out


## Part des acheteurs du quartier d qui connaissent l'entreprise et ont une concession à portée.
## Une concession sans terrain (règles 0.6, ou concession hypothétique) atteint tout son quartier et lui seul ;
## avec un terrain, sa portée est celle du terrain (D.Lot.reach). On garde la meilleure.
static func coverage(comp: T.Company, d: D.District, dealers = null) -> float:
	var dl: Array = comp.dealers if dealers == null else dealers
	if dl.is_empty():
		return 0.0
	if comp.lots.is_empty():
		return comp.awareness * (1.0 if dl.has(d.key) else D.COV_NO_DEALER)
	var best := D.COV_NO_DEALER
	for k in dl:
		var id = comp.lots.get(k)
		if id == null or not D.LOTS.has(id):
			if k == d.key:
				best = maxf(best, 1.0)
		else:
			best = maxf(best, D.LOTS[id].reach.get(d.key, 0.0))
	for a in comp.annexes:                           # règles 0.9g : la meilleure portée l'emporte, elle ne s'additionne pas
		if dl.has(a["q"]) and D.LOTS.has(a["lot"]):
			best = maxf(best, D.LOTS[a["lot"]].reach.get(d.key, 0.0))
	return comp.awareness * best


# ----------------------------------------------------------------------------- concessions une par une (règles 0.9b)
## Concession qui sert le quartier d : celle qui y porte le mieux. "" si aucune n'y porte mieux que le bouche-à-oreille
## (les acheteurs viennent alors d'eux-mêmes, où ils veulent).
static func desservant(comp: T.Company, d: D.District, dealers = null) -> String:
	var dl: Array = comp.dealers if dealers == null else dealers
	var best := D.COV_NO_DEALER
	var qui := ""
	for q in D.DISTRICTS:
		if not dl.has(q.key):
			continue
		var id = comp.lots.get(q.key)
		var r := 0.0
		if id == null or not D.LOTS.has(id):
			r = 1.0 if q.key == d.key else 0.0
		else:
			r = float(D.LOTS[id].reach.get(d.key, 0.0))
		if r > best:
			best = r
			qui = q.key
	for a in comp.annexes:                           # une annexe sert ses clients par le hall de son quartier
		if dl.has(a["q"]) and D.LOTS.has(a["lot"]):
			var ra := float(D.LOTS[a["lot"]].reach.get(d.key, 0.0))
			if ra > best:
				best = ra
				qui = a["q"]
	return qui


## Le modèle (désigné par son nom d'origine, que les restylages ne changent pas) est-il exposé dans le hall de la
## concession k ? Sans hall connu (concession à l'étude, partie qui n'a
## pas encore tourné), tout est exposé ; pour un quartier que personne ne sert, il suffit d'un hall quelque part.
static func expose(comp: T.Company, k: String, nom: String) -> bool:
	if comp.halls.is_empty():
		return true
	if k == "":
		for h in comp.halls.values():
			if h["vitrine"].has(nom):
				return true
		return false
	var h = comp.halls.get(k)
	return h == null or h["vitrine"].has(nom)


## Après-vente de la concession k sur un trimestre (règles 0.9c) : voitures de la marque en circulation dans les
## quartiers qu'elle sert, entretiens, recette, coûts, frais fixes et résultat de l'atelier. `tarif` et `ouvert`
## permettent de chiffrer un autre réglage que celui du hall ; `parc` remplace le parc d'aujourd'hui (projection).
static func atelier(world: T.World, comp: T.Company, k: String, tarif = null, ouvert = null, parc = null) -> Dictionary:
	var P: Dictionary = D.APRES_VENTE
	var h: Dictionary = comp.halls.get(k, {})
	var ouv: bool = bool(h.get("atelier", false)) if ouvert == null else bool(ouvert)
	var tf: String = String(h.get("tarif", "normal")) if tarif == null else String(tarif)
	var n_parc := 0.0
	if parc != null:
		n_parc = float(parc)
	else:
		for d in D.DISTRICTS:
			if comp.parc.has(d.key) and desservant(comp, d) == k:
				n_parc += float(comp.parc[d.key])
	var out := {"parc": n_parc, "ouvert": ouv, "tarif": tf, "entretiens": 0.0, "recette": 0.0, "couts": 0.0, "frais": 0.0, "resultat": 0.0}
	if not ouv or P.is_empty():
		return out
	var tp: Dictionary = P["tarifs"][tf]
	var base: float = float(P["entretien"]) * wage(world.t)
	var n: float = n_parc * float(tp["fidelite"])
	out["entretiens"] = n
	out["recette"] = n * base * float(tp["prix"])
	out["couts"] = n * base * float(P["cout"])
	out["frais"] = float(P["frais"]) * wage(world.t)
	out["resultat"] = out["recette"] - out["couts"] - out["frais"]
	return out


## Attrait d'un atelier pour les acheteurs des quartiers que sert la concession k (0 sans atelier).
static func attrait_atelier(comp: T.Company, k: String) -> float:
	var h = comp.halls.get(k)
	if h == null or not h.get("atelier", false):
		return 0.0
	return float(D.APRES_VENTE["attrait"]) * float(D.APRES_VENTE["tarifs"][h["tarif"]]["attrait"])


## Remise locale accordée aux acheteurs du quartier d (celle de la concession qui le sert).
static func remise_de(comp: T.Company, d: D.District, dealers = null) -> float:
	if comp.halls.is_empty():
		return 0.0
	var h = comp.halls.get(desservant(comp, d, dealers))
	return float(h["remise"]) if h != null else 0.0


# ----------------------------------------------------------------------------- terrains (règles 0.7)
## Entreprise qui occupe un terrain, ou null.
static func lot_owner(world: T.World, id: String):
	for c in world.active():
		for k in c.lots:
			if c.lots[k] == id and c.dealers.has(k):
				return c
		for a in c.annexes:
			if a["lot"] == id:
				return c
		for a in c.rachats:                          # 0.18a1 : l'îlot qu'il a racheté et qu'on démolit
			if a["lot"] == id:
				return c
	return null


# ----------------------------------------------------------------------------- racheter un îlot bâti (0.18a1)
## regles_010.ilots : dans les parties neuves du joueur, une concession peut aussi s'installer à la place d'un îlot de
## maisons. On rachète, on rase (le trimestre en cours), la concession ouvre au trimestre suivant. L'îlot reste ensuite un
## terrain de concession, à vendre si on ferme.
static func rachats_actifs(world: T.World) -> bool:
	return world.chaine and D.REGLES_010.has("ilots") and not D.BATIS_IN.is_empty()


## Ce terrain est-il encore bâti (il faudra le raser) ?
static func a_raser(world: T.World, id: String) -> bool:
	return D.LOTS.has(id) and D.LOTS[id].bati and not world.rases.has(id)


## Les îlots qu'on peut racheter dans un quartier, le mieux placé d'abord.
static func rachetables(world: T.World, key: String) -> Array:
	if not rachats_actifs(world) or world.t < int(D.REGLES_010["ilots"]["des_t"]):
		return []
	return D.BATIS_IN.get(key, []).filter(func(id): return not world.rases.has(id))


## Rachète et rase l'îlot : tout est payé tout de suite, la concession ouvre au trimestre suivant (_ouvrir_rachats).
static func racheter(world: T.World, comp: T.Company, id: String, prix: float) -> void:
	var q: String = D.LOTS[id].district
	comp.rachats.append({"q": q, "lot": id})
	world.rases.append(id)
	comp.cash -= prix
	comp.dealer_book += prix
	book(comp, "capex", prix)
	noter_terrain(world, comp, id, prix)


static func _ouvrir_rachats(world: T.World, comp: T.Company) -> void:
	for x in comp.rachats.duplicate():
		if comp.dealers.has(x["q"]):
			open_annex(comp, x["q"], x["lot"], 0.0)
		else:
			open_dealer(comp, x["q"], x["lot"], 0.0)
		world.news.append("%s ouvre sa concession du quartier %s, là où se dressaient des maisons." % [comp.name, D.DISTRICT[x["q"]].name])
	comp.rachats.clear()


## Règles 0.9g : nombre de concessions (principales et annexes).
static func nb_concessions(comp: T.Company) -> int:
	return comp.dealers.size() + comp.annexes.size()


## Frais fixes de toutes les concessions d'une entreprise pour un trimestre.
static func frais_concessions(world: T.World, comp: T.Company) -> Array:
	var df := []
	var f := 1.0 - (float(D.POT_DE_VIN.get("remise_frais", 0.0)) if en_faveur(world, comp) else 0.0)
	if world.chaine:
		f *= float(importateur(world, comp).get("filiale", {}).get("agents", 1.0))
	for k in dealer_keys(comp):
		df.append(dealer_fixed(D.DISTRICT[k], world.t) * f)
	for a in comp.annexes:
		df.append(dealer_fixed(D.DISTRICT[a["q"]], world.t) * f)
	return df


## Règles 0.9g : le maire est-il bien disposé envers comp ce trimestre (enveloppe acceptée, pas encore de scandale) ?
static func en_faveur(world: T.World, comp: T.Company) -> bool:
	return world.pot_de_vin_actif() and comp.faveur_t >= world.t


## Prix d'un terrain pour comp : celui de la commune, moins la remise du maire s'il est bien disposé.
static func prix_terrain(world: T.World, comp: T.Company, id: String) -> float:
	var p := dealer_cost(world, id)
	if en_faveur(world, comp):
		p = roundf(p * (1.0 - float(D.POT_DE_VIN.get("remise_terrain", 0.0))) / 1000.0) * 1000.0
	return p


## Règles 0.9g : ouvre une concession de plus dans un quartier déjà servi. Ses places d'exposition s'ajoutent au hall
## du quartier ; sa portée compte partout où elle est la meilleure ; ses frais fixes sont ceux d'une concession.
static func open_annex(comp: T.Company, key: String, lot: String, cost: float) -> void:
	comp.annexes.append({"q": key, "lot": lot})
	comp.cash -= cost
	comp.dealer_book += cost
	book(comp, "capex", cost)
	if comp.halls.has(key):
		comp.halls[key]["places"] = int(comp.halls[key]["places"]) + _places_lot(lot)


static func _places_lot(lot: String) -> int:
	if D.LOTS.has(lot) and D.LOTS[lot].vitrine:
		return int(D.RESEAU.get("places_vitrine", 3))
	return int(D.RESEAU.get("places", 2))


## Ferme une annexe : sa part de la valeur des concessions sort du bilan, ses places quittent le hall.
static func close_annex(comp: T.Company, lot: String) -> void:
	for i in comp.annexes.size():
		if comp.annexes[i]["lot"] == lot:
			var key: String = comp.annexes[i]["q"]
			var nbv: float = _valeur_terrain(comp, lot, comp.dealer_book / maxi(1, nb_concessions(comp)))
			comp.annexes.remove_at(i)
			comp.dealer_book -= nbv
			book(comp, "disposal", -nbv)
			if comp.halls.has(key):
				comp.halls[key]["places"] = maxi(1, int(comp.halls[key]["places"]) - _places_lot(lot))
			return


## Terrains libres d'un quartier, meilleure valeur d'abord.
static func free_lots(world: T.World, key: String) -> Array:
	var out := []
	for id in D.LOTS_IN.get(key, []):
		if lot_owner(world, id) == null:
			out.append(id)
	if not world.rases.is_empty():                   # 0.18a1 : un îlot rasé puis abandonné est un terrain comme les autres
		for id in world.rases:
			if D.LOTS.has(id) and D.LOTS[id].district == key and lot_owner(world, id) == null:
				out.append(id)
		out.sort_custom(func(a, b): return D.LOTS[a].valeur > D.LOTS[b].valeur or (D.LOTS[a].valeur == D.LOTS[b].valeur and a < b))
	return out


## Règles 0.7 : remet d'aplomb les terrains d'une partie chargée (sauvegardes de la 0.7a1 touchées par la
## « concession fantôme », migrations 0.6 sans terrain libre, fichiers abîmés). Une partie valide n'est pas
## modifiée. Les entreprises sont lues dans l'ordre de la partie et leurs concessions dans l'ordre alphabétique :
## un terrain valide (connu, du bon quartier, pas déjà pris) est gardé par le premier qui le revendique ; une
## concession sans terrain valide reçoit le meilleur terrain libre de son quartier, sans frais (c'est une
## réparation, pas un achat) ; s'il n'en reste aucun, elle est fermée comme une fermeture ordinaire (sa part de
## valeur comptable sort en cession). Renvoie les messages à inscrire au journal.
static func repair_lots(world: T.World) -> Array:
	var notes := []
	if world.regles == "0.6":
		return notes
	var pris := {}            # id -> entreprise
	var a_reparer := []       # [entreprise, quartier]
	for c in world.companies:
		if c.bankrupt:
			continue
		for k in c.lots.keys():
			if not c.dealers.has(k):
				c.lots.erase(k)          # reste d'une concession fermée : sans effet, on nettoie
		for k in dealer_keys(c):
			var id = c.lots.get(k)
			if id is String and D.LOTS.has(id) and D.LOTS[id].district == k and not pris.has(id):
				pris[id] = c
			else:
				a_reparer.append([c, k])
	for x in a_reparer:
		var c: T.Company = x[0]
		var k: String = x[1]
		var libre := ""
		for id in D.LOTS_IN.get(k, []):
			if not pris.has(id):
				libre = id
				break
		if libre != "":
			c.lots[k] = libre
			pris[libre] = c
			notes.append("Réparation de la sauvegarde : la concession %s du quartier %s reçoit le terrain %s, sans frais." % [c.name, D.DISTRICT[k].name, libre])
		else:
			c.lots.erase(k)
			close_dealer(c, k)
			notes.append("Réparation de la sauvegarde : plus aucun terrain libre dans le quartier %s, la concession %s y est fermée." % [D.DISTRICT[k].name, c.name])
	return notes


## Prix d'ouverture d'une concession : celui du terrain en règles 0.7, sinon le prix unique.
## Ce qu'une concession sur le terrain id du quartier q apporterait à comp, d'après la prévision du moteur :
## clients en plus, ceux que l'usine peut servir, marge après les frais de la concession, prix du terrain.
## Notoriété visée apportée par chaque concession (voir la mise à jour de la marque dans run_quarter).
const AW_PAR_CONCESSION := 0.05


static func dealer_forecast(world: T.World, c: T.Company, q: String, id: String) -> Dictionary:
	if c.dealers.has(q) and world.annexes_actives():
		return _annex_forecast(world, c, q, id)
	var base: Array = forecast(world, c)
	var avant_lot = c.lots.get(q)
	c.lots[q] = id
	var avec: Array = forecast(world, c, null, c.dealers + [q])
	if avant_lot == null:
		c.lots.erase(q)
	else:
		c.lots[q] = avant_lot
	var avant := D.psum(base[0].values())
	var gain_u := D.psum(avec[0].values()) - avant
	var marge_u: float = avec[1] - base[1]
	# l'usine plafonne les ventes : la prévision du moteur, elle, n'en tient pas compte
	var cap := capacite_utile(world, c) + c.pending_capacity
	var possible := clampf(cap - avant, 0.0, gain_u)
	if gain_u > 0 and possible < gain_u:
		marge_u *= possible / gain_u
	var frais := dealer_fixed(D.DISTRICT[q], world.t)
	return {"clients": gain_u, "possibles": possible, "marge": marge_u - frais, "frais": frais,
			"prix": prix_terrain(world, c, id), "terrain": id, "usine": cap}


## Règles 0.9g : ce qu'une concession de plus dans le quartier q, sur le terrain id, apporterait (mêmes clés que
## dealer_forecast, plus "annexe" : true).
static func _annex_forecast(world: T.World, c: T.Company, q: String, id: String) -> Dictionary:
	var base: Array = forecast(world, c)
	c.annexes.append({"q": q, "lot": id})
	var avec: Array = forecast(world, c)
	c.annexes.pop_back()
	var avant := D.psum(base[0].values())
	var gain_u := D.psum(avec[0].values()) - avant
	var marge_u: float = avec[1] - base[1]
	var cap := capacite_utile(world, c) + c.pending_capacity
	var possible := clampf(cap - avant, 0.0, gain_u)
	if gain_u > 0 and possible < gain_u:
		marge_u *= possible / gain_u
	var frais := dealer_fixed(D.DISTRICT[q], world.t)
	return {"clients": gain_u, "possibles": possible, "marge": marge_u - frais, "frais": frais,
			"prix": prix_terrain(world, c, id), "terrain": id, "usine": cap, "annexe": true}


# ----------------------------------------------------------------------------- campagnes (règles 0.9g)
## Bonus d'utilité que les campagnes en cours donnent au modèle `nom` (nom d'origine) dans le quartier q.
static func attrait_campagnes(c: T.Company, nom: String, q: String) -> float:
	var u := 0.0
	for x in c.campagnes:
		var p: Dictionary = D.CAMPAGNES.get(x["type"], {})
		var a := float(p.get("attrait", 0.0))
		if a <= 0.0:
			continue
		match str(p.get("cible", "aucune")):
			"modele":
				if x["cible"] != nom:
					continue
			"quartier":
				if x["cible"] != q:
					continue
		if p.has("quartiers") and not p["quartiers"].has(q):
			continue
		u += a
	return u


## Ce que coûtent les campagnes en cours, ce trimestre.
static func cout_campagnes(c: T.Company) -> float:
	var s := 0.0
	for x in c.campagnes:
		s += float(D.CAMPAGNES.get(x["type"], {}).get("cout", 0.0))
	return s


## Notoriété visée en plus grâce aux campagnes en cours.
static func notoriete_campagnes(c: T.Company) -> float:
	var s := 0.0
	for x in c.campagnes:
		s += float(D.CAMPAGNES.get(x["type"], {}).get("notoriete", 0.0))
	return s


static func dealer_cost(world: T.World, id: String = "") -> float:
	if world.regles == "0.6" or id == "" or not D.LOTS.has(id):
		return D.DEALER_OPEN
	if a_raser(world, id):                           # 0.18a1 : le terrain, les maisons et leur démolition
		var ra: Dictionary = D.REGLES_010.get("ilots", {})
		return roundf((D.LOTS[id].cost_foncier * alea_terrain(world, id) * (1.0 + float(ra.get("maisons", 0.5))) + float(ra.get("demolition", 0.0))) / 1000.0) * 1000.0
	if world.annexes_actives():
		return roundf(D.LOTS[id].cost_foncier * alea_terrain(world, id) / 1000.0) * 1000.0
	if world.foncier_actif():
		return D.LOTS[id].cost_foncier
	return D.LOTS[id].cost


## Règles 0.9g : un peu de hasard dans le prix des terrains, propre à chaque partie (tiré de sa graine) : chaque quartier
## est un peu plus ou moins recherché (± alea_quartier), chaque terrain un peu mieux ou moins bien coté (± alea_terrain).
static func alea_terrain(world: T.World, id: String) -> float:
	var fo: Dictionary = D.RAW.get("foncier", {})
	var hq := RandomNumberGenerator.new()
	hq.seed = hash([world.seed, "quartier", D.LOTS[id].district])
	var ht := RandomNumberGenerator.new()
	ht.seed = hash([world.seed, "terrain", id])
	return (1.0 + float(fo.get("alea_quartier", 0.0)) * (2.0 * hq.randf() - 1.0)) * (1.0 + float(fo.get("alea_terrain", 0.0)) * (2.0 * ht.randf() - 1.0))


## Ce qu'un terrain de départ coûte en plus de la concession ordinaire comprise dans la fondation. En règles 0.9f,
## un terrain moins cher rend la différence (le supplément est négatif) ; avant, il ne rendait rien.
static func lot_supplement(world: T.World, id: String) -> float:
	var d := dealer_cost(world, id) - D.DEALER_OPEN
	return d if world.foncier_actif() else maxf(0.0, d)


## Logit emboîté par carrosserie, avec l'option « ne pas acheter ».
## items : [[clé, carrosserie, poids]] ; renvoie les parts dans le même ordre.
static func nested_shares(items: Array, u_out: float) -> Array:
	var tot := {}
	var xs := []
	for it in items:
		var x := pow(float(it[2]), 1 / D.NEST_LAMBDA)
		xs.append(x)
		tot[it[1]] = tot.get(it[1], 0.0) + x
	var incl := {}
	for g in tot:
		incl[g] = pow(tot[g], D.NEST_LAMBDA)
	var denom := exp(u_out) + D.psum(incl.values())
	var out := []
	for i in items.size():
		var g = items[i][1]
		out.append((xs[i] / tot[g]) * incl[g] / denom)
	return out


## 0.18a4 : ce que le temps retirera à des voitures, pour les prévisions de moteur/declin.gd : modèle, ou « x0 »
## pour un projet -> {quartier: écart d'attrait}. Vide le reste du temps, et vidé par celui qui l'a rempli.
static var projection := {}


## Parts de marché dans un quartier : [[entreprise, clé, part]], la clé étant un Model ou "x<i>"
## pour un modèle hypothétique de `focus` (voir forecast).
static func district_shares(world: T.World, d: D.District, focus = null, prices = null, dealers = null,
		extra: Array = [], exclude: Array = [], extra_q: int = 8) -> Array:
	var budget := world.budget_de(d)
	var comps := []
	var reseau := world.reseau_actif()
	var catalogue: float = float(D.RESEAU.get("catalogue", 1.0)) if reseau else 1.0
	var visible: float = float(D.RESEAU.get("visible", 1.0)) if reseau else 1.0
	var apres := world.apres_vente_actif()
	for c in world.active():
		var mine: bool = c == focus
		var cov := coverage(c, d, dealers if mine else null)
		if cov <= 0:
			continue
		var items := []
		# règles 0.9b : la concession qui sert le quartier ne met en avant que son hall, à son prix
		var hall: bool = reseau and not c.halls.is_empty()
		var k: String = desservant(c, d, dealers if mine else null) if hall else ""
		var rem := 0.0
		if hall and c.halls.has(k):
			rem = float(c.halls[k]["remise"])
		var bonus: float = attrait_atelier(c, k) if apres and hall and k != "" else 0.0    # règles 0.9c
		for m in c.active_models():
			if mine and exclude.has(m):
				continue
			var p: float = prices.get(m, m.price) if (mine and prices) else m.price
			if rem > 0:
				p *= 1.0 - rem * visible          # une remise se sait moins qu'un prix affiché
			var w := exp(utility_base(m.spec, c, d, world, m.q_mature, m.q_style) - d.beta * p / budget
					+ (attrait_campagnes(c, m.base_name, d.key) if not c.campagnes.is_empty() else 0.0)
					+ (attrait_serie(world, m) if m.serie_t >= 0 else 0.0))
			if not projection.is_empty() and projection.has(m):
				w *= exp(float(projection[m].get(d.key, 0.0)))
			if not m.salon.is_empty():                # 0.18a4 : ce que le Salon a fait de sa voiture vedette
				w *= exp(Sl.attrait(world, m))
			if hall and not expose(c, k, m.base_name):
				w *= catalogue
			if bonus > 0:
				w *= exp(bonus)
			items.append([[c, m], m.spec.body, w])
		if mine:
			for i in extra.size():
				var e: Array = extra[i]
				var spec: T.Spec = e[0]
				var p: float = e[1]
				if rem > 0:
					p *= 1.0 - rem * visible
				var w := exp(utility_base(spec, c, d, world, extra_q, e[3] if e.size() > 3 else -1)
						- d.beta * p / budget)
				if not projection.is_empty() and projection.has("x%d" % i):
					w *= exp(float(projection["x%d" % i].get(d.key, 0.0)))
				if bonus > 0:
					w *= exp(bonus)
				items.append([[c, "x%d" % i], spec.body, w])
		if not items.is_empty():
			comps.append([cov, items])
	var index := {}        # clé -> rang dans res (ordre de première apparition)
	var res := []
	var u_out := world.u_out()
	for mask in range(1, 1 << comps.size()):
		var prob := 1.0
		var items := []
		for i in comps.size():
			if (mask >> i) & 1:
				prob *= comps[i][0]
				items += comps[i][1]
			else:
				prob *= 1 - comps[i][0]
		if prob > 0:
			var shares := nested_shares(items, u_out)
			for j in items.size():
				var key = items[j][0][1]
				var r = index.get(key)
				if r == null:
					index[key] = res.size()
					res.append([items[j][0][0], key, 0.0 + prob * shares[j]])
				else:
					res[r][2] = res[r][2] + prob * shares[j]
	return res


## Ventes attendues ce trimestre pour `focus`, sans aléa ni limite de stock ou de capacité.
## extra : modèles hypothétiques [fiche, prix(, production cumulée(, âge du style))].
## Renvoie [unités par clé, marge totale, parts par clé puis par quartier].
static func forecast(world: T.World, focus: T.Company, prices = null, dealers = null, extra: Array = [],
		exclude: Array = [], extra_q: int = 8) -> Array:
	var units := {}
	var by_d := {}
	var remises := {}      # règles 0.9b : clé -> voitures × remise locale (pour retrancher la recette abandonnée)
	var reseau: bool = world.reseau_actif() and not focus.halls.is_empty()
	for d in D.DISTRICTS:
		var n: float = world.acheteurs(d) * world.demand
		var rem: float = remise_de(focus, d, dealers) if reseau else 0.0
		for r in district_shares(world, d, focus, prices, dealers, extra, exclude, extra_q):
			if r[0] == focus:
				var key = r[1]
				units[key] = units.get(key, 0.0) + n * r[2]
				if rem > 0:
					remises[key] = remises.get(key, 0.0) + n * r[2] * rem
				if not by_d.has(key):
					by_d[key] = {}
				by_d[key][d.key] = r[2]
	var gross := 0.0
	for key in units:
		var u: float = units[key]
		if key is String:
			var e: Array = extra[int(key.substr(1))]
			gross += u * unit_margin(e[1], e[0], focus, world, e[2] if e.size() > 2 else 0, extra_q)
			if remises.has(key):
				gross -= remises[key] * e[1] * (1 - D.SALES_RATE)
		else:
			var p: float = prices.get(key, key.price) if prices else key.price
			gross += u * unit_margin(p, key.spec, focus, world, key.cum_prod, key.q_mature)
			if remises.has(key):
				gross -= remises[key] * p * (1 - D.SALES_RATE)
	return [units, gross, by_d]


## Prix le plus rentable d'une conception, par pas de 2 % du coût de revient, de 1,1 à 4 fois ce coût
## (la recherche du bouton « Proposer le prix le plus rentable »). Renvoie [prix, marge brute de l'entreprise
## avec cette voiture], sur le réseau dealers (null : les concessions actuelles).
static func best_price(world: T.World, comp: T.Company, spec: T.Spec, dealers = null, exclude: Array = [], start: float = 0.0) -> Array:
	var cout := unit_cost(spec, comp, world)
	var best := start
	var best_g := -INF
	var p := D.rnd10(cout * 1.1)
	while p <= cout * 4.0:
		var g: float = forecast(world, comp, null, dealers, [[spec, p]], exclude)[1]
		if g > best_g:
			best_g = g
			best = p
		p += maxf(10.0, D.rnd10(cout * 0.02))
	return [best, best_g]


## Conditions d'accès à une technologie : [accessible ?, coût total à financer, titulaire à payer].
static func tech_terms(world: T.World, comp: T.Company, key: String) -> Array:
	var cost: float = D.TECH[key].cost
	var patent = world.patents.get(key)
	if patent and patent["holder"] != comp and not patent["holder"].bankrupt:
		var age: int = world.t - patent["t"]
		if age < D.EXCLU_Q:
			return [false, cost, patent["holder"]]
		if age < D.PATENT_Q:
			return [true, cost * (1 + D.LICENSE_RATE), patent["holder"]]
	return [true, cost, null]


## Somme restant à investir dans le programme de recherche en cours (zéro s'il est bloqué).
static func rd_remaining(world: T.World, comp: T.Company) -> float:
	if not comp.research:
		return 0.0
	var tt := tech_terms(world, comp, comp.research)
	return maxf(0.0, tt[1] - comp.rd_progress.get(comp.research, 0.0)) if tt[0] else 0.0


## Règles 0.9g : ce qui reste à financer sur le programme `key` d'une équipe en plus.
static func reste_programme(world: T.World, comp: T.Company, key: String) -> float:
	if key == "" or not D.TECH.has(key) or comp.techs.has(key):
		return 0.0
	var tt := tech_terms(world, comp, key)
	return maxf(0.0, tt[1] - comp.rd_progress.get(key, 0.0)) if tt[0] else 0.0


## Règles 0.9g : salaire d'une équipe de recherche en plus ce trimestre (indexé, arrondi à la centaine).
static func salaire_labo(world: T.World) -> float:
	return roundf(float(D.EQUIPES_RD.get("salaire", 12000)) * wage(world.t) / 100.0) * 100.0


## Règles 0.9g : salaires des équipes en plus, et ce que leurs programmes consommeront ce trimestre (hors trésorerie).
static func cout_labos(world: T.World, comp: T.Company) -> float:
	var s := 0.0
	for l in comp.labos:
		s += salaire_labo(world) + minf(float(l["budget"]), reste_programme(world, comp, l["tech"]))
	return s


## Les bureaux de la maison. 0.16a5 : un importateur n'a en France qu'une filiale commerciale (« filiale_siege »).
static func frais_siege(world: T.World, comp: T.Company) -> float:
	var f: float = D.OVERHEAD * wage(world.t)
	return f * float(importateur(world, comp).get("filiale", {}).get("siege", 1.0)) if world.chaine else f


## Charges fixes d'un trimestre : ce que la marge des ventes doit couvrir.
static func fixed_charges(world: T.World, comp: T.Company) -> float:
	var am := []
	for m in comp.active_models():
		am.append(minf(m.book, m.dev_cost / D.DEV_AMORT_Q))
	var amort := D.DEPREC_RATE * (comp.factory_book + comp.dealer_book) + D.psum(am)
	var rd := minf(comp.rd_budget, rd_remaining(world, comp)) + cout_labos(world, comp) + (Cr.cout_endurance(world, comp) if world.chaine else 0.0)
	var df := frais_concessions(world, comp)
	return (frais_usine(world, comp) + frais_siege(world, comp)
			+ D.psum(df) + rd + comp.ad_budget + cout_campagnes(comp) + Ex.frais(world, comp) + amort + comp.debt * D.INTEREST * chronique(world, "taux"))


## [charges fixes, marge moyenne par voiture, ventes nécessaires, ventes prévues] pour un trimestre.
static func break_even(world: T.World, comp: T.Company) -> Array:
	var fixed := fixed_charges(world, comp)
	var fc := forecast(world, comp)
	var total := D.psum(fc[0].values())
	var avg: float = fc[1] / total if total > 0 else 0.0
	return [fixed, avg, (fixed / avg if avg > 0 else INF), total]


# ----------------------------------------------------------------------------- opérations
## Arrondi des ventes : stochastique en partie normale, au plus proche en mode déterministe.
static func sround(x: float, world: T.World) -> int:
	if world.deterministic:
		return D.rnd(x)
	return int(x) + (1 if world.rng.randf() < x - int(x) else 0)


## Modèle qu'une nouvelle voiture de cette carrosserie remplacerait (une par carrosserie, MAX_MODELS au total).
static func replaced_by(comp: T.Company, body: String):
	var active := comp.active_models()
	for m in active:
		if m.spec.body == body:
			return m
	if active.size() >= (comp.gamme if comp.gamme > 0 else D.MAX_MODELS):
		var best = active[0]
		for m in active:
			if m.q_on_sale > best.q_on_sale:
				best = m
		return best
	return null


static func book(comp: T.Company, key: String, amount: float) -> void:
	comp.spend[key] = comp.spend.get(key, 0.0) + amount


static func found_company(comp: T.Company, capacity: int) -> void:
	comp.capacity = capacity
	comp.factory_book = capacity * D.FOUNDING_UNIT
	comp.cash = D.START_ENVELOPE - comp.factory_book


## 0.10a23 : à la fondation, tant qu'aucune voiture n'est commandée, l'usine se choisit à nouveau sans frais
## (le joueur la dimensionne après avoir dessiné sa première voiture). Même résultat qu'une fondation à cette taille.
static func resize_foundation(comp: T.Company, capacity: int) -> void:
	var livre: float = capacity * D.FOUNDING_UNIT
	comp.cash += comp.factory_book - livre
	comp.capacity = capacity
	comp.factory_book = livre


## Charges fixes qu'aurait l'entreprise avec une usine de « capacity » places achetée à la fondation.
static func fixed_charges_at(world: T.World, comp: T.Company, capacity: int) -> float:
	var c0 := comp.capacity
	var b0 := comp.factory_book
	comp.capacity = capacity
	comp.factory_book = capacity * D.FOUNDING_UNIT
	var f := fixed_charges(world, comp)
	comp.capacity = c0
	comp.factory_book = b0
	return f


## Règles 0.10 (0.10a21) : agrandissements de l'usine encore possibles (-1 : sans limite, règles plus anciennes).
static func agrandissements_restants(world: T.World, comp: T.Company) -> int:
	if not world.regles_010():
		return -1
	return maxi(0, int(D.REGLES_010.get("usine", {}).get("agrandissements", 3)) + permis_de_plus(world, comp) - comp.agrandissements)


## 0.16a1 : les agrandissements que la commune a accordés à chacun depuis, avec les années.
static func permis_de_plus(world: T.World, comp: T.Company) -> int:
	if not world.chaine or world.t < 40 or part_ville(world, comp) > float(D.REGLES_010.get("essor", {}).get("permis_part", 1.0)):
		return 0
	return (D.REGLES_010.get("essor", {}).get("permis", []) as Array).filter(func(t): return world.t >= int(t)).size()


static func pas_maxi_usine(world: T.World) -> int:
	return int(D.REGLES_010.get("usine", {}).get("pas_maxi", 100)) if world.regles_010() else 1000000


static func buy_capacity(comp: T.Company, n: int) -> void:
	comp.cash -= n * D.CAPEX_UNIT
	comp.factory_book += n * D.CAPEX_UNIT
	comp.pending_capacity += n
	book(comp, "capex", n * D.CAPEX_UNIT)


## Revend de la capacité à 30 % du prix du neuf ; l'écart avec la valeur comptable passe en résultat.
static func sell_capacity(comp: T.Company, n: int) -> void:
	var nbv: float = comp.factory_book * n / comp.capacity
	var proceeds: float = 0.3 * n * D.CAPEX_UNIT
	comp.capacity -= n
	comp.factory_book -= nbv
	comp.cash += proceeds
	book(comp, "proceeds", proceeds)
	book(comp, "disposal", proceeds - nbv)


static func open_dealer(comp: T.Company, key: String, lot: String = "", cost: float = -1.0) -> void:
	if not comp.dealers.has(key):
		comp.dealers.append(key)
	if lot != "":
		comp.lots[key] = lot
	var price: float = D.DEALER_OPEN if cost < 0 else cost
	comp.cash -= price
	comp.dealer_book += price
	book(comp, "capex", price)


static func close_dealer(comp: T.Company, key: String) -> void:
	for a in comp.annexes.duplicate():               # règles 0.9g : fermer le quartier ferme aussi ses annexes
		if a["q"] == key:
			close_annex(comp, a["lot"])
	var nbv: float = _valeur_terrain(comp, String(comp.lots.get(key, "")), comp.dealer_book / comp.dealers.size())
	comp.dealers.erase(key)
	comp.lots.erase(key)
	comp.halls.erase(key)
	comp.dealer_book -= nbv
	book(comp, "disposal", -nbv)


## Règles 0.9g : la valeur au bilan d'un terrain est suivie terrain par terrain (prix payé, amorti comme le reste des
## concessions). Fermer une concession retire sa propre valeur, plus la moyenne de toutes (audit 0.9a7) : ouvrir un
## terrain bon marché puis fermer un terrain cher ne gonfle plus la valeur de l'entreprise.
static func noter_terrain(world: T.World, comp: T.Company, lot: String, prix: float) -> void:
	if world.annexes_actives() and lot != "":
		comp.livre_lots[lot] = prix


## Valeur à retirer du bilan pour le terrain lot (et l'oublier) ; la moyenne si le terrain n'est pas suivi.
static func _valeur_terrain(comp: T.Company, lot: String, moyenne: float) -> float:
	if not comp.livre_lots.has(lot):
		return moyenne
	var v: float = minf(comp.dealer_book, float(comp.livre_lots[lot]))
	comp.livre_lots.erase(lot)
	return v


## Concessions de départ sur des terrains (règles 0.7) : la fondation couvre le prix d'une concession
## ordinaire ; un terrain plus cher se paie en supplément.
static func found_lots(world: T.World, comp: T.Company, lots: Dictionary) -> void:
	for k in lots:
		comp.lots[k] = lots[k]
		var extra: float = lot_supplement(world, lots[k])
		noter_terrain(world, comp, lots[k], extra)        # la fondation paie le reste : seul le supplément est au bilan
		if extra > 0:
			comp.cash -= extra
			comp.dealer_book += extra
			book(comp, "capex", extra)
		elif extra < 0:                  # règles 0.9f : terrain moins cher, la différence revient en trésorerie
			comp.cash -= extra
			comp.dealer_book += extra


static func order_model(world: T.World, comp: T.Company, name: String, spec: T.Spec, price: float,
		instant: bool = false, replaces = null) -> T.Model:
	var m := T.Model.new(name, spec, price, world.t)
	m.dev_left = 0 if instant else D.DEV_QUARTERS
	m.replaces = replaces
	m.base_name = name
	if instant:
		log_version(world, m)
	m.dev_cost = cout_dev(world, comp, spec)
	m.book = m.dev_cost
	comp.cash -= m.dev_cost
	m.cost_total += m.dev_cost
	book(comp, "dev", m.dev_cost)
	comp.models.append(m)
	return m


## Inscrit la version qui entre en concession dans l'historique du modèle.
static func log_version(world: T.World, m: T.Model) -> void:
	m.versions.append({"t": world.t, "name": m.name, "label": m.spec.label(), "price": m.price, "sold0": m.sold_total})


static func modernize_cost(world: T.World, spec: T.Spec, restyle: bool, engine: bool) -> float:
	var share: float
	if restyle and engine:
		share = D.RESTYLE_SHARE + D.ENGINE_SHARE - 0.05
	elif restyle:
		share = D.RESTYLE_SHARE
	else:
		share = D.ENGINE_SHARE
	return share * spec.dev_cost(world.t)


## Lance un restylage et/ou un changement de moteur ; l'ancienne version reste en vente pendant les travaux.
static func modernize(world: T.World, comp: T.Company, m: T.Model, spec: T.Spec, price: float, restyle: bool, engine: bool) -> float:
	var cost: float = modernize_cost(world, spec, restyle, engine)
	comp.cash -= cost
	m.book += cost
	m.dev_cost += cost
	m.cost_total += cost
	book(comp, "dev", cost)
	m.pending = {"spec": spec, "price": price, "restyle": restyle, "engine": engine, "left": 2 if restyle else 1}
	return cost


static func finish_modernization(world: T.World, comp: T.Company, m: T.Model) -> void:
	var job: Dictionary = m.pending
	m.pending = null
	if m.stock:
		var proceeds: float = 0.6 * m.stock_value
		comp.cash += proceeds
		book(comp, "proceeds", proceeds)
		book(comp, "disposal", proceeds - m.stock_value)
		m.cost_total += m.stock_value - proceeds
		if not comp.is_ai:
			world.news.append("%d %s de l'ancienne version sont soldées à 60 %% de leur coût." % [m.stock, m.name])
		m.stock = 0
		m.stock_value = 0.0
	m.spec = job["spec"]
	m.price = job["price"]
	if job["engine"]:
		m.q_mature = mini(m.q_mature, 2)
	if job["restyle"]:
		m.q_style = 0
		m.generation += 1
		var phase := "I".repeat(m.generation)
		var last_char := m.base_name.right(1)
		# 0.18a6 : « Junior II » restylée devient « Junior II phase II », et non « Junior II II »
		m.name = ("%s phase %s" if last_char.is_valid_int() or m.base_name.get_slice(" ", m.base_name.get_slice_count(" ") - 1) in ["II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"] else "%s %s") % [m.base_name, phase]
	log_version(world, m)
	m.versions[-1]["t"] = world.t + 1
	var what := "restylé" if job["restyle"] else "remotorisé"
	world.news.append("%s présente %s, modèle %s (%s), %s." % [comp.name, m.name, what, m.spec.label(), Fmt.money(m.price)])
	world.news.append(press_review(world, comp, m))


## Arrête les comptes en fin de partie : opérations du dernier trimestre et impôt du dernier exercice.
static func close_books(world: T.World) -> void:
	if world.closed or world.t < world.end_t:
		return
	world.closed = true
	for c in world.active():
		var s: Dictionary = c.spend
		c.spend = {}
		var late: float = s.get("disposal", 0.0) - s.get("study", 0.0)
		var annual: float = D.psum_last(c.pretax_hist, 4) + late
		var tax: float = D.TAX_RATE * maxf(0.0, annual - c.tax_loss)
		c.cash -= tax
		c.pretax_hist[-1] += late
		c.profit_hist[-1] += late - tax
		c.flow_hist[-1] += s.get("proceeds", 0.0) - s.get("dev", 0.0) - s.get("capex", 0.0) - s.get("study", 0.0) - tax
		c.last["final_tax"] = tax
		if c.cash < 0:
			c.debt -= c.cash
			c.cash = 0.0


## Retire un modèle : stock soldé à 60 % de son coût, développement restant passé en perte.
static func retire_model(world: T.World, comp: T.Company, m: T.Model) -> void:
	var proceeds: float = 0.6 * m.stock_value
	comp.cash += proceeds
	book(comp, "proceeds", proceeds)
	book(comp, "disposal", proceeds - m.stock_value - m.book)
	m.cost_total += m.stock_value - proceeds
	m.stock = 0
	m.stock_value = 0.0
	m.book = 0.0
	m.retired = true
	m.pending = null


## Ce que la grève générale du trimestre laisse d'activité à cette entreprise (1 : aucune grève). 0.15a6 : qui a négocié
## tout de suite n'en subit qu'une part.
static func greve_generale(world: T.World, comp: T.Company) -> float:
	return 1.0 - (1.0 - world.strike) * float(comp.cf.get("greve", 1.0)) if world.strike < 1.0 else world.strike


## 0.15a5 : ce que l'usine peut sortir en un trimestre : sa capacité, corrigée par la chaîne (postes, machines, cadence).
static func capacite_utile(world: T.World, comp: T.Company, volumes: Dictionary = {}) -> float:
	return comp.capacity * Us.rendement(world, comp, volumes) if world.chaine else float(comp.capacity)


## Fabrique les voitures du trimestre, dans la limite de la capacité.
static func produce(world: T.World, comp: T.Company) -> void:
	var models := comp.active_models()
	var exp_units: Dictionary = forecast(world, comp)[0]
	if not comp.export.is_empty():                 # 0.15a7 : l'usine travaille aussi pour l'étranger
		var dehors := Ex.attendues(world, comp)
		for m in dehors:
			exp_units[m] = exp_units.get(m, 0.0) + dehors[m]
	for m in models:
		if m.auto_prod:
			var cover := 1.0 if (m.pending and m.pending["left"] == 1) else 1.25
			m.target = maxi(0, D.rnd(cover * exp_units.get(m, 0.0) - m.stock))
	# règles 0.8 : la part de commande de flotte due ce trimestre s'ajoute à l'objectif du modèle qui la livre
	for k in comp.contrats:
		var mf = fleet_model(comp, k["body"])
		if mf != null and mf.auto_prod:
			mf.target += fleet_due(k, world.t)
	var voulus := {}
	for m in models:
		voulus[m] = float(m.target)
	if world.chaine and comp.lisser and not comp.is_ai:
		# 0.15a5 : « garnir le parc » — ce que la demande laisse de capacité remplit le parc des voitures neuves, au
		# prorata des ventes prévues ; il se videra au trimestre où la demande dépassera l'usine
		var util_: float = capacite_utile(world, comp, voulus) * greve_generale(world, comp)
		var attendu := 0.0
		var stock_ := 0.0
		var cible_ := 0.0
		for m in models:
			attendu += exp_units.get(m, 0.0)
			stock_ += m.stock
			cible_ += m.target
		var plus: float = minf(util_ - cible_, Us.places_parc(world, comp) - (stock_ + cible_ - attendu))
		if plus > 0.0 and attendu > 0.0:
			for m in models:
				if m.auto_prod:
					m.target += int(plus * exp_units.get(m, 0.0) / attendu)
					voulus[m] = float(m.target)
	var cap := int(capacite_utile(world, comp, voulus) * greve_generale(world, comp) * float(comp.cf.get("capacite", 1.0)))
	var cap_pleine := cap
	var greve := 0.0
	if comp.greve_t == world.t:          # règles 0.8 : grève de l'usine après une revendication refusée
		greve = float(D.OFFRES["revendication"]["greve"])
		cap = int(cap * (1.0 - greve))
	if comp.chantier_t == world.t:       # règles 0.8a9 : chantier de modernisation de l'outillage
		cap = int(cap * (1.0 - comp.chantier_part))
	if comp.industrie == "moderne" and comp.industrie_reste > 0:      # 0.15a3 : une partie de l'usine est en travaux
		cap = int(cap * (1.0 - float(D.REGLES_010["industrie"]["moderne"]["immobilise"])))
	if comp.sabotage_t == world.t:       # règles 0.9 : sabotage de l'usine par un concurrent
		cap = int(cap * (1.0 - comp.sabotage_part))
	var want := 0
	for m in models:
		want += m.target
	var scale := minf(1.0, float(cap) / want) if want else 0.0
	var plan := {}
	if not comp.sites.is_empty():
		plan = Us.repartir(comp, voulus, cap)        # 0.15a5 : une usine réservée à une carrosserie ne fait qu'elle
	var spent := 0.0
	for m in models:
		var n := int(plan[m]) if not plan.is_empty() else int(m.target * scale)
		var cost: float = n * unit_cost(m.spec, comp, world, m.cum_prod)
		m.stock += n
		m.stock_value += cost
		m.cum_prod += n
		spent += cost
		m.last = {"prod": n}
		if greve > 0.0:
			# la grève bloque aussi les expéditions : la même part du stock ne sort pas de l'usine ce trimestre
			# (elle y reste et sera vendue plus tard ; voir run_quarter)
			var bloque := int(greve * (m.stock - n))      # stock d'avant la production du trimestre
			if bloque > 0:
				var valeur: float = m.stock_value * bloque / m.stock
				m.stock -= bloque
				m.stock_value -= valeur
				m.last["bloque"] = [bloque, valeur]
	comp.last["prod_cost"] = spent
	var made := 0
	for m in models:
		made += m.last["prod"]
	comp.last["util"] = (float(made) / cap_pleine) if cap_pleine else 0.0
	comp.last["wanted"] = want


# ----------------------------------------------------------------------------- règles 0.8 : flottes, prêts, savoir-faire
## Technologie acquise tout de suite (savoir-faire acheté) : mêmes effets que l'aboutissement d'un programme de
## recherche, brevet compris si personne ne l'a déposé.
static func grant_tech(world: T.World, c: T.Company, key: String) -> void:
	if not c.techs.has(key):
		c.techs.append(key)
	c.rd_progress[key] = maxf(c.rd_progress.get(key, 0.0), D.TECH[key].cost)
	if c.research == key:
		c.research = null
	for l in c.labos:
		if l["tech"] == key:
			l["tech"] = ""
	world.news.append("%s maîtrise une nouvelle technologie : %s." % [c.name, D.TECH[key].name])
	if not world.patents.has(key):
		world.patents[key] = {"holder": c, "t": world.t}
		world.news.append("%s dépose un brevet : %d trimestres d'exclusivité, puis licence due par les suivants." % [c.name, D.EXCLU_Q])



## Modèle actif qui livre une commande de flotte de cette carrosserie (le plus récent), ou null.
static func fleet_model(comp: T.Company, body: String):
	var best = null
	for m in comp.active_models():
		if m.spec.body == body and (best == null or m.launch_t >= best.launch_t):
			best = m
	return best


## Voitures d'une commande de flotte à livrer au trimestre t : le reste, réparti également sur les trimestres
## qui restent jusqu'à l'échéance (arrondi au-dessus).
static func fleet_due(k: Dictionary, t: int) -> int:
	var reste: int = int(k["qte"]) - int(k["livre"])
	var trimestres: int = maxi(1, int(k["fin_t"]) - t + 1)
	return maxi(0, int(ceil(float(reste) / trimestres)))


## Livraisons des commandes de flotte, prises sur le stock juste après la production (avant le marché : les
## voitures livrées ne sont plus en vente). À l'échéance, pénalité par voiture manquante, plafonnée.
static func deliver_fleets(world: T.World, comp: T.Company) -> void:
	if comp.contrats.is_empty():
		return
	var unites := 0
	var rev := 0.0
	var cogs := 0.0
	var warranty := 0.0
	var penalty := 0.0
	var finis := []
	for k in comp.contrats:
		var m = fleet_model(comp, k["body"])
		var n := 0
		if m != null:
			if k.has("modele") and k["modele"] != m.name:
				if not comp.is_ai:
					world.news.append("Commande de flotte pour %s : votre %s prend la relève de la %s, au prix convenu de %s pièce pour un coût de revient de %s." % [
							k["client"], m.name, k["modele"], Fmt.money(k["prix"]), Fmt.money(unit_cost(m.spec, comp, world, m.cum_prod))])
				k["modele"] = m.name
			n = mini(fleet_due(k, world.t), m.stock)
			if n > 0:
				var unit_value: float = m.stock_value / m.stock
				var fiab: float = effective_fiab(m.spec, comp, m.q_mature)
				var m_cogs: float = n * unit_value
				var m_warranty: float = n * (100 - fiab) * D.WARRANTY
				m.stock -= n
				m.stock_value -= m_cogs
				m.sold_total += n
				m.revenue_total += n * k["prix"]
				m.cost_total += m_cogs + m_warranty
				m.last["flotte"] = int(m.last.get("flotte", 0)) + n
				unites += n
				rev += n * k["prix"]
				cogs += m_cogs
				warranty += m_warranty
				k["marge"] = float(k.get("marge", 0.0)) + n * k["prix"] - m_cogs - m_warranty
		k["livre"] = int(k["livre"]) + n
		if world.t >= int(k["fin_t"]):
			var manque: int = int(k["qte"]) - int(k["livre"])
			if manque > 0:
				var p: float = minf(manque * k["prix"] * D.OFFRES["flotte"]["penalite"],
						int(k["qte"]) * k["prix"] * D.OFFRES["flotte"]["penalite_plafond"])
				penalty += p
				if not comp.is_ai:
					world.news.append("Commande de flotte échue : %d voitures sur %d livrées ; pénalité de %s. Marge sur les voitures livrées : %s." % [
							int(k["livre"]), int(k["qte"]), Fmt.money(p), Fmt.money(k.get("marge", 0.0))])
			elif k.has("exigences") and world.regles_010():
				# règles 0.10 : une commande d'institution honorée, la réputation de la marque y gagne
				comp.reputation = D.clampx(comp.reputation + float(D.REGLES_010["institutions"]["reputation"]))
				var cl: String = k["client"]
				var pl := cl.begins_with("les ")
				var fem := cl.begins_with("la ") or cl.begins_with("Électricité") or cl.begins_with("une ")
				world.news.append("%s %s satisfait%s des %s %s : la réputation de la marque y gagne." % [cl.left(1).to_upper() + cl.substr(1),
						"sont" if pl else "est", "s" if pl else ("e" if fem else ""), D.BODIES[k["body"]].name.to_lower() + "s", comp.name])
			elif not comp.is_ai:
				world.news.append("Commande de flotte honorée : %d %s livrés à %s. Marge réalisée : %s." % [int(k["qte"]),
						D.BODIES[k["body"]].name.to_lower() + "s", k["client"], Fmt.money(k.get("marge", 0.0))])
			finis.append(k)
	for k in finis:
		comp.contrats.erase(k)
	comp.last["fleet_rev"] = rev
	comp.last["fleet_units"] = unites       # 0.8a10 : voitures livrées aux flottes (ventes en concession : « units »)
	comp.last["fleet_cogs"] = cogs
	comp.last["fleet_warranty"] = warranty
	comp.last["penalty"] = penalty


## Échéances des prêts du trimestre : [intérêts, capital remboursé]. Les prêts soldés disparaissent.
static func loan_payments(world: T.World, comp: T.Company) -> Array:
	if comp.prets.is_empty():
		return [0.0, 0.0]
	var interest := 0.0
	var principal := 0.0
	var soldes := []
	for p in comp.prets:
		interest += p["restant"] * p["taux"]
		var part: float = minf(p["restant"], p["capital"] / p["echeances"])
		principal += part
		p["restant"] -= part
		p["reste"] = int(p["reste"]) - 1
		if p["reste"] <= 0 or p["restant"] <= 0.5:
			principal += p["restant"]
			p["restant"] = 0.0
			soldes.append(p)
	for p in soldes:
		comp.prets.erase(p)
		if not comp.is_ai:
			world.news.append("Votre prêt de %s est entièrement remboursé." % Fmt.money(p["capital"]))
	return [interest, principal]


static func ref_price(world: T.World) -> float:
	var bb := []
	var b := []
	for d in D.DISTRICTS:
		bb.append(world.budget_de(d) * world.acheteurs(d))
		b.append(world.acheteurs(d))
	return D.psum(bb) / D.psum(b)


## Une ligne de presse au lancement, tirée des notes de la voiture.
static func press_review(world: T.World, comp: T.Company, m: T.Model) -> String:
	var s := scores(m.spec, comp, world)
	var best := ""
	for k in D.PRAISE:
		if best == "" or s[k] > s[best]:
			best = k
	var worst := ""
	for k in D.BLAME:
		if worst == "" or s[k] < s[worst]:
			worst = k
	var ref := ref_price(world)
	var tag := "bon marché" if m.price < 0.75 * ref else ("chère" if m.price > 1.6 * ref else "au prix du marché")
	var body: String = D.BODIES[m.spec.body].name.to_lower()
	var first := exclusives_in(world, comp, m.spec)
	var scoop := (" Une première sur le marché : %s." % D.TECH[first[-1]].name.to_lower()) if not first.is_empty() else ""
	if s[best] < 45:
		return "La presse : « %s, %s %s, sans qualité marquante.%s »" % [m.name, body, tag, scoop]
	return "La presse : « %s, %s %s et %s, mais %s.%s »" % [m.name, body, D.PRAISE[best], tag, D.BLAME[worst], scoop]


# ----------------------------------------------------------------------------- trimestre
static func run_quarter(world: T.World) -> void:
	var comps := world.active()
	for c in comps:
		c.last = {}
		for k in ["dev", "capex", "proceeds", "disposal", "study", "licence"]:
			c.last[k] = c.spend.get(k, 0.0)
		if c.spend.has("prime"):             # règles 0.8 : prime accordée au personnel
			c.last["prime"] = c.spend["prime"]
		if c.spend.has("transfert"):         # règles 0.8 : savoir-faire acheté
			c.last["transfert"] = c.spend["transfert"]
		if c.spend.has("outillage"):         # règles 0.8a9 : modernisation de l'outillage
			c.last["outillage"] = c.spend["outillage"]
		if c.spend.has("essai"):             # règles 0.8a15 : essai de presse demandé par l'entreprise
			c.last["essai"] = c.spend["essai"]
		if c.spend.has("coups"):             # règles 0.9 : coups bas, amendes, service de sécurité
			c.last["coups"] = c.spend["coups"]
		if c.spend.has("promotion"):         # règles 0.9d : stand au Salon, engagement en rallye
			c.last["promotion"] = c.spend["promotion"]
		if c.spend.has("carrefour"):         # 0.15a6 : ce que coûte une grande décision
			c.last["carrefour"] = c.spend["carrefour"]
		if c.spend.has("pret"):              # règles 0.8 : capital d'un prêt encaissé à l'acceptation
			c.last["loan_in"] = c.spend["pret"]
		c.spend = {}
		produce(world, c)
		deliver_fleets(world, c)
		Ex.preparer(world, c)

	# --- Marché
	var demand := {}       # Model -> demande totale (ordre de première apparition)
	var dist := {}         # Model -> {quartier: demande}
	world.market = {}
	for d in D.DISTRICTS:
		var n: float = world.acheteurs(d) * world.demand * (1.0 if world.deterministic else world.rng.randf_range(0.94, 1.06))
		world.market[d.key] = {"n": n}
		for r in district_shares(world, d):
			var m = r[1]
			demand[m] = demand.get(m, 0.0) + n * r[2]
			if not dist.has(m):
				dist[m] = {}
			dist[m][d.key] = n * r[2]
	# Ruptures de stock : une partie des acheteurs déçus se reporte sur une voiture disponible
	var fill := {}
	for m in demand:
		var q: float = demand[m]
		fill[m] = minf(1.0, m.stock / q) if q > 0 else 1.0
	var final := {}
	for m in dist:
		final[m] = {}
		for dk in dist[m]:
			final[m][dk] = dist[m][dk] * fill[m]
	for d in D.DISTRICTS:
		var here := []
		for m in demand:
			if dist[m].has(d.key):
				here.append(m)
		var lost_parts := []
		for m in here:
			lost_parts.append(dist[m][d.key] * (1 - fill[m]))
		var lost: float = D.psum(lost_parts)
		var takers := []
		for m in here:
			if m.stock > demand[m]:
				takers.append(m)
		var wparts := []
		for m in takers:
			wparts.append(dist[m][d.key])
		var weight: float = D.psum(wparts)
		if lost > 0 and weight > 0:
			for m in takers:
				final[m][d.key] += D.SPILL_RATE * lost * dist[m][d.key] / weight
	var wanted := {}
	for m in final:
		for dk in final[m]:
			wanted[m] = wanted.get(m, 0.0) + final[m][dk]
	var bl := []
	for d in D.DISTRICTS:
		bl.append(world.acheteurs(d))
	var buyers: float = D.psum(bl)
	var refp: float = ref_price(world)
	var player = world.player()
	var reseau := world.reseau_actif()

	# --- Recherche : progression par technologie, brevet au premier arrivé, licence pour les suivants
	var done := {}
	for c in comps:
		var rd := minf(minf(c.rd_budget, rd_remaining(world, c)), maxf(0.0, c.cash))
		c.last["rd"] = rd
		var en_cours := []
		if c.research:
			var key: String = c.research
			c.rd_progress[key] = c.rd_progress.get(key, 0.0) + rd
			en_cours.append(key)
		# règles 0.9g : les équipes en plus, chacune sur son programme ; leurs salaires passent en recherche
		var reste_caisse := maxf(0.0, c.cash - rd)
		for l in c.labos:
			var salaire: float = salaire_labo(world)
			var part := minf(minf(float(l["budget"]), reste_programme(world, c, l["tech"])), reste_caisse)
			reste_caisse -= part
			c.last["rd"] += salaire + part
			if l["tech"] != "" and part > 0.0:
				c.rd_progress[l["tech"]] = c.rd_progress.get(l["tech"], 0.0) + part
			if l["tech"] != "" and not en_cours.has(l["tech"]):
				en_cours.append(l["tech"])
		if world.chaine:                         # 0.18a3 : les essais d'endurance
			c.last["rd"] += minf(Cr.cout_endurance(world, c), maxf(0.0, c.cash - c.last["rd"]))
		for key in en_cours:
			var tt := tech_terms(world, c, key)
			if tt[0] and c.rd_progress.get(key, 0.0) >= tt[1] - 0.5 and world.year() >= world.an_tech(key):
				if not done.has(key):
					done[key] = []
				done[key].append([c, tt[2]])
	for key in done:
		var winners: Array = done[key]
		for w in winners:
			var c: T.Company = w[0]
			var holder = w[1]
			if not c.techs.has(key):
				c.techs.append(key)
			if c.research == key:
				c.research = null
			for l in c.labos:                       # règles 0.9g : l'équipe qui l'a menée est libre
				if l["tech"] == key:
					l["tech"] = ""
			world.news.append("%s maîtrise une nouvelle technologie : %s." % [c.name, D.TECH[key].name])
			if holder:
				var fee: float = D.LICENSE_RATE * D.TECH[key].cost
				holder.cash += fee
				holder.last["licence"] += fee
				world.news.append("%s verse %s de licence à %s." % [c.name, Fmt.money(fee), holder.name])
		if not world.patents.has(key) and winners.size() == 1:
			world.patents[key] = {"holder": winners[0][0], "t": world.t}
			world.news.append("%s dépose un brevet : %d trimestres d'exclusivité, puis licence due par les suivants."
					% [winners[0][0].name, D.EXCLU_Q])

	for c in comps:
		var revenue := 0.0
		var units := 0.0
		var warranty := 0.0
		var holding := 0.0
		var cogs := 0.0
		var amort := 0.0
		var fiab_sum := 0.0
		for m in c.active_models():
			var want: float = wanted.get(m, 0.0)
			var sold: int = mini(sround(want, world), m.stock)
			var unit_value: float = m.stock_value / m.stock if m.stock else 0.0
			var fiab: float = effective_fiab(m.spec, c, m.q_mature)
			var m_cogs: float = sold * unit_value
			var m_warranty: float = sold * (100 - fiab) * D.WARRANTY
			# règles 0.9b : prix encaissé, remises locales déduites (moyenne sur les quartiers où la voiture se vend)
			var pv: float = m.price
			if reseau and not c.halls.is_empty() and final.has(m):
				var tot := 0.0
				var rb := 0.0
				for dk in final[m]:
					tot += final[m][dk]
					rb += final[m][dk] * remise_de(c, D.DISTRICT[dk])
				if rb > 0 and tot > 0:
					pv = m.price * (1.0 - rb / tot)
					m.last["remise"] = rb / tot
			m.stock -= sold
			m.stock_value -= m_cogs
			m.sold_total += sold
			m.revenue_total += sold * pv
			m.cost_total += m_cogs + m_warranty + D.SALES_RATE * sold * pv
			m.last["sold"] = sold
			m.last["prix"] = m.price                     # prix du trimestre terminé (essais de presse, règles 0.9g)
			m.last["missed"] = maxi(0, D.rnd(demand.get(m, 0.0)) - sold)
			m.last["demand"] = want
			revenue += sold * pv
			units += sold
			cogs += m_cogs
			warranty += m_warranty
			fiab_sum += sold * fiab
			if not c.export.is_empty():
				Ex.livrer(world, c, m, fiab)
			if m.last.has("bloque"):             # 0.8 : voitures retenues par la grève, de retour au stock
				m.stock += int(m.last["bloque"][0])
				m.stock_value += float(m.last["bloque"][1])
				m.last["bloque"] = int(m.last["bloque"][0])
			holding += m.stock_value * D.HOLDING_RATE
			var ratio: float = sold / want if want > 0 else 0.0
			var ici := {}
			for d in D.DISTRICTS:
				var mk: Dictionary = world.market[d.key]
				var fv: float = final[m].get(d.key, 0.0) if final.has(m) else 0.0
				mk[c.name] = mk.get(c.name, 0.0) + fv * ratio
				if reseau and fv > 0:
					ici[d.key] = fv * ratio
			if reseau:
				m.last["par_quartier"] = ici       # ventes du trimestre par quartier (bilan des concessions)
			var m_amort: float = minf(m.book, m.dev_cost / D.DEV_AMORT_Q)
			m.book -= m_amort
			amort += m_amort
			m.q_on_sale += 1
			m.q_mature += 1
			m.q_style += 1

		if world.chaine and not c.is_ai:              # 0.15a5 : les voitures qui ne tiennent pas dans le parc
			var trop := Us.debordement(world, c)
			holding += trop["cout"]
			c.last["trop"] = trop["n"]
			c.last["trop_cout"] = trop["cout"]
			if trop["n"] > 0:
				world.news.append("Le parc de l'usine déborde : %d voitures dehors, %s de location et de décote." % [trop["n"], Fmt.money(trop["cout"])])

		# --- Compte de résultat
		var factory: float = frais_usine(world, c)
		var dealers: float = D.psum(frais_concessions(world, c))
		var overhead: float = frais_siege(world, c)
		var sales: float = D.SALES_RATE * revenue + float(c.cf.get("geste", 0.0)) * revenue      # 0.15a6 : le geste fait aux clients
		# règles 0.8 : ventes aux flottes (sans commission de concession), pénalités, prêts
		var retail: float = revenue
		# règles 0.9c : ateliers, sur le parc du début du trimestre ; puis le parc vieillit et reçoit les ventes du trimestre
		var av_rec := 0.0
		var av_cout := 0.0
		if world.apres_vente_actif():
			var ats := {}
			for k in dealer_keys(c):
				var a := atelier(world, c, k)
				if a["ouvert"]:
					ats[k] = a
					av_rec += a["recette"]
					av_cout += a["couts"] + a["frais"]
			c.last["ateliers"] = ats
			c.last["av_recette"] = av_rec
			c.last["av_couts"] = av_cout
			var usure: float = float(D.APRES_VENTE["usure"])
			for d in D.DISTRICTS:
				var neuf: float = float(world.market[d.key].get(c.name, 0.0))
				var vieux: float = float(c.parc.get(d.key, 0.0)) * (1.0 - usure)
				if neuf + vieux > 0.0:
					c.parc[d.key] = vieux + neuf
		revenue += c.last.get("fleet_rev", 0.0)
		cogs += c.last.get("fleet_cogs", 0.0)
		warranty += c.last.get("fleet_warranty", 0.0)
		if not c.export.is_empty():              # 0.15a7 : l'étranger (la commission de l'importateur est déjà déduite)
			revenue += c.last.get("export_rev", 0.0)
			cogs += c.last.get("export_cogs", 0.0)
			warranty += c.last.get("export_warranty", 0.0)
			c.last["export_frais"] = Ex.frais(world, c)
			Ex.cloturer(world, c)
		var penalty: float = c.last.get("penalty", 0.0)
		var prime: float = c.last.get("prime", 0.0) + c.last.get("transfert", 0.0) + c.last.get("outillage", 0.0) + c.last.get("essai", 0.0) + c.last.get("coups", 0.0) + c.last.get("promotion", 0.0) + c.last.get("carrefour", 0.0) + c.last.get("export_frais", 0.0)   # 0.8 : prime, savoir-faire, outillage, essai de presse ; 0.9 : coups bas
		var loan := loan_payments(world, c)
		var rd: float = c.last["rd"]
		var ads: float = c.ad_budget + cout_campagnes(c)           # règles 0.9g : les campagnes passent en publicité
		var deprec: float = D.DEPREC_RATE * (c.factory_book + c.dealer_book)
		c.factory_book *= 1 - D.DEPREC_RATE
		c.dealer_book *= 1 - D.DEPREC_RATE
		for l in c.livre_lots:
			c.livre_lots[l] *= 1 - D.DEPREC_RATE
		var interest: float = c.debt * D.INTEREST * chronique(world, "taux") + maxf(0.0, c.debt - c.credit_line()) * D.INTEREST_PENALTY + loan[0]
		var operating: float = (revenue - cogs - sales - warranty - factory - dealers - overhead - rd - ads - holding
				- deprec - amort + c.last["disposal"] - c.last["study"] + c.last["licence"]) - penalty - prime
		if av_rec != 0.0 or av_cout != 0.0:
			operating += av_rec - av_cout
		var pretax: float = operating - interest
		var tax: float = 0.0
		if world.t % 4 == 0 and world.t > 0:
			var annual: float = D.psum_last(c.pretax_hist, 4)
			if annual < 0:
				c.tax_loss -= annual
			else:
				var used: float = minf(c.tax_loss, annual)
				c.tax_loss -= used
				tax = D.TAX_RATE * (annual - used)

		# --- Trésorerie
		var cash_out: float = (c.last["prod_cost"] + sales + warranty + factory + dealers + overhead + rd + ads + holding
				+ interest + tax) + penalty + prime
		c.cash += revenue - cash_out - loan[1]
		var flow: float = (revenue - cash_out - c.last["dev"] - c.last["capex"] + c.last["proceeds"] - c.last["study"]
				+ c.last["licence"]) + c.last.get("loan_in", 0.0) - loan[1]
		if av_rec != 0.0 or av_cout != 0.0:
			c.cash += av_rec - av_cout
			flow += av_rec - av_cout
		var upd := {"revenue": revenue, "units": units, "cogs": cogs, "sales": sales, "warranty": warranty,
				"factory": factory, "dealers": dealers, "overhead": overhead, "rd": rd, "ads": ads, "holding": holding,
				"deprec": deprec + amort, "operating": operating, "interest": interest, "pretax": pretax, "tax": tax,
				"profit": pretax - tax, "flow": flow, "penalty": penalty, "loan_principal": loan[1]}
		c.last.merge(upd, true)
		c.revenue_hist.append(revenue)
		c.pretax_hist.append(pretax)
		c.profit_hist.append(pretax - tax)
		c.flow_hist.append(flow)
		c.units_hist.append(units)

		# --- Marque
		if units:
			var target: float = D.clampx(2.5 * (fiab_sum / units - 55))
			c.reputation += (0.10 if not c.cf.has("mefiance") or target < c.reputation else 0.035) * (target - c.reputation)      # 0.18a3 : après une panne en série, la confiance revient trois fois moins vite
			c.image += 0.10 * (retail / units / refp - c.image)
		var aw: float = 0.40 + AW_PAR_CONCESSION * c.dealers.size() + 0.35 * (1 - exp(-ads / (25 * buyers)))
		for k in c.lots:
			if c.dealers.has(k) and D.LOTS.has(c.lots[k]) and D.LOTS[c.lots[k]].vitrine:
				aw += D.LOT_VITRINE
		for a in c.annexes:                          # règles 0.9g : une annexe fait connaître la marque comme une concession
			aw += AW_PAR_CONCESSION + (D.LOT_VITRINE if D.LOTS.has(a["lot"]) and D.LOTS[a["lot"]].vitrine else 0.0)
		aw += notoriete_campagnes(c)
		for x in c.campagnes:                        # un trimestre de campagne de moins
			x["reste"] = int(x["reste"]) - 1
		c.campagnes = c.campagnes.filter(func(x): return int(x["reste"]) > 0)
		c.awareness = D.clampx(c.awareness + 0.25 * (minf(1.0, aw) - c.awareness), 0.0, 1.0)

		# --- Développements et usine
		for m in c.in_dev():
			m.dev_left -= 1
			if m.dev_left == 0:
				m.launch_t = world.t + 1
				log_version(world, m)
				world.news.append("%s lance un nouveau modèle : %s (%s), %s." % [c.name, m.name, m.spec.label(), Fmt.money(m.price)])
				world.news.append(press_review(world, c, m))
				if m.replaces and not m.replaces.retired:
					retire_model(world, c, m.replaces)
				if player and c != player:
					for pm in player.active_models():
						if pm.spec.body == m.spec.body:
							world.news.append("C'est un concurrent direct de votre %s." % pm.name)
		for m in c.active_models():
			if m.pending:
				m.pending["left"] -= 1
				if m.pending["left"] == 0:
					finish_modernization(world, c, m)
		c.capacity += c.pending_capacity
		c.pending_capacity = 0
		if not c.rachats.is_empty():                 # 0.18a1 : les maisons sont tombées, la concession ouvre
			_ouvrir_rachats(world, c)
		for s in c.sites:                            # 0.15a5 : les usines en chantier
			if s["reste"] > 0:
				s["reste"] -= 1
				if s["reste"] == 0 and not s.get("ia", false):
					c.capacity += int(s["places"])
					world.news.append("%s ouvre son usine de %s : %d voitures de plus par trimestre." % [c.name, Us.p()["sites"][s["site"]]["nom"], int(s["places"])])
		if c.industrie_reste > 0:                    # 0.15a3 : le chantier industriel avance
			c.industrie_reste -= 1
			if c.industrie_reste == 0:
				if c.industrie == "seconde":
					c.capacity += int(D.REGLES_010["industrie"]["seconde"]["places"])
				world.news.append("%s : %s." % [c.name, "l'usine modernisée tourne, chaque voiture demande moins d'heures" if c.industrie == "moderne"
						else "la seconde usine ouvre, %d voitures de plus par trimestre" % int(D.REGLES_010["industrie"]["seconde"]["places"])])

		# --- 0.15a2 (règles 0.10, jeu complet) : la Bourse et les actionnaires. La valeur de l'entreprise compte une
		# survaleur (types.gd, survaleur) ; et à chaque fin d'année depuis « des_t », une entreprise sans dette verse à
		# ses actionnaires « part » de la caisse qui dépasse sa réserve (« reserve_trimestres » de frais fixes, au moins
		# « reserve_mini »). Rien de tout cela dans la démonstration (« demo_t » trimestres) ni les règles d'avant.
		if world.regles_010():
			var pb: Dictionary = D.REGLES_010.get("bourse", {})
			c.cote = not pb.is_empty() and world.end_t > int(pb.get("demo_t", 44))
			if c.cote:
				c.cote_multiple = float(pb.get("multiple", 8.0))
				c.cote_trimestres = int(pb.get("trimestres", 12))
				if world.t >= int(pb.get("des_t", 44)) and world.t % 4 == 3 and c.debt <= 0.0 and c.capacity > 0:
					var dv := dividende(c, c.cash)
					var verse: float = dv["verse"]
					if verse > 0.0:
						c.cash -= verse
						c.dividendes += verse
						c.last["dividende"] = verse
						if not c.is_ai:
							world.news.append("Assemblée générale : vos actionnaires se partagent %s, la moitié de la caisse qui dépasse votre réserve de %s." % [Fmt.money(verse), Fmt.money(dv["reserve"])])

		# --- Dette et faillite
		if c.cash < 0:
			c.debt -= c.cash
			c.cash = 0.0
			if not c.is_ai:
				world.news.append("Votre découvert a été converti en dette.")
		c.over_limit = c.over_limit + 1 if c.debt > c.credit_line() else 0
		if c.over_limit >= (c.delai_faillite if world.regles_010() else 4):
			c.bankrupt = true
			if world.regles_010():
				c.faillite_t = world.t
			world.news.append("FAILLITE : %s ne peut plus honorer ses dettes." % c.name)
	world.t += 1


## Les événements de cette partie : 1950–1960, et dans le jeu complet leur suite jusqu'en 1975 (0.17a1).
static func chroniques(world: T.World) -> Array:
	return D.CHRONIQUE + D.CHRONIQUE_SUITE if world.suite_active() else D.CHRONIQUE


## Règles 0.9e. Effet de la chronique sur le trimestre en cours, pour ceux qui n'ont pas d'indice à eux : "steel"
## (prix des matières), "fiab" (poids de la fiabilité chez l'acheteur), "rallye" (0 : épreuves suspendues).
## Recalculé quand le trimestre change, jamais sauvé ; vaut `defaut` hors chronique.
static func chronique(world: T.World, cle: String, defaut: float = 1.0) -> float:
	if world.chron_t != world.t:
		world.chron_t = world.t
		world.chron = {}
		if world.chronique_active():
			for h in chroniques(world):
				if h[0] <= world.t and world.t <= h[1]:
					for k in h[2]:
						world.chron[k] = float(world.chron.get(k, 1.0)) * float(h[2][k])
	return world.chron.get(cle, defaut)


## Règles 0.9e. Ce que la chronique montre en ville ce trimestre : les décors en cours ("pavoise", "greve"…).
static func decors(world: T.World) -> Array:
	var r: Array = []
	if world != null and world.chronique_active():
		for h in chroniques(world):
			if h[5] != "" and h[0] <= world.t and world.t <= h[6]:
				r.append(h[5])
	return r


## Règles 0.9e. L'événement de l'année en cours : {cle, titre, message, debut, fin, en_cours}, ou {} s'il n'y en a pas.
static func evenement_de_l_annee(world: T.World) -> Dictionary:
	if world == null or not world.chronique_active():
		return {}
	var an := world.t / 4
	for h in chroniques(world):
		if h[0] / 4 == an and h[7] != "":
			return {"cle": h[4], "titre": h[7], "message": h[3], "debut": h[0], "fin": h[1], "en_cours": h[0] <= world.t and world.t <= h[1]}
	return {}


## Fixe les indices du trimestre qui commence et annonce les nouveautés.
static func update_events(world: T.World) -> void:
	world.fuel = 1.0
	world.demand = 1.0
	world.eco_mult = 1.0
	world.strike = 1.0
	for h in D.HISTORY:
		if h[0] <= world.t and world.t <= h[1]:
			var eff: Dictionary = h[2]
			world.fuel *= eff.get("fuel", 1.0)
			world.demand *= eff.get("demand", 1.0)
			world.eco_mult *= eff.get("eco", 1.0)
			world.strike *= eff.get("strike", 1.0)
			if world.t == h[0]:
				world.news.append(h[3])
	if world.chronique_active():         # règles 0.9e : un événement par année ; mêmes indices, mêmes annonces
		for h in chroniques(world):
			if h[0] <= world.t and world.t <= h[1]:
				var eff: Dictionary = h[2]
				world.fuel *= eff.get("fuel", 1.0)
				world.demand *= eff.get("demand", 1.0)
				world.eco_mult *= eff.get("eco", 1.0)
				world.strike *= eff.get("strike", 1.0)
				if world.t == h[0] and h[3] != "":
					world.news.append(h[3])
	if world.t > world.steel_until:
		world.steel = 1.0
		if world.t > 4 and not world.deterministic and world.rng.randf() < 0.04:
			world.steel = 1.12
			world.steel_until = world.t + 3
			world.news.append("Tensions sur l'acier : matières premières +12 % pendant un an.")
	for tech in D.TECHS:
		if tech.year == world.year() and world.t % 4 == 0 and tech.year > D.START_YEAR and world.an_tech(tech.key) == tech.year:
			world.news.append("Nouvelle technologie accessible à la recherche : %s." % tech.name)
	if world.t % 4 == 0 and world.complet():          # 0.15a3 : les moteurs du jeu complet s'annoncent aussi
		for k in D.ENGINES:
			if D.ENGINES[k].complet and D.ENGINES[k].year == world.year():
				world.news.append("Nouveau moteur disponible : %s (%d ch)." % [D.ENGINES[k].name, int(round(D.ENGINES[k].power * 1.36))])
		if world.t == int(D.REGLES_010.get("sport", {}).get("des_t", -1)) + 4:
			world.news.append("On court, on compare, on se fait remarquer : une clientèle sportive se forme autour des coupés rapides.")
		if world.t == int(D.REGLES_010.get("industrie", {}).get("des_t", -1)):
			world.news.append("Le temps d'un choix industriel : l'usine peut être modernisée de fond en comble, une fois pour toutes." if world.chaine
					else "Le temps d'un choix industriel : moderniser l'usine, ou en construire une seconde. Pas les deux.")
	if world.t % 20 == 0 and world.t > 0:
		world.news.append("Les acheteurs deviennent plus exigeants : en %d, ils jugent normal un confort de %.0f et des performances de %.0f."
				% [world.year(), expected("confort", world.t), expected("perf", world.t)])
	if world.year() == D.SAFETY_YEAR and world.t % 4 == 0:
		world.news.append("Les acheteurs exigent désormais la sécurité passive : les modèles qui en sont dépourvus sont pénalisés.")
	if world.year() == 1953 and world.t % 4 == 0:
		world.news.append("Le moteur V8 3,5 L est disponible pour les nouveaux modèles.")


# ----------------------------------------------------------------------------- règles 0.10
## Série anniversaire : pendant ses trimestres, le modèle attire davantage (édition numérotée, teinte et sellerie à
## part, réclame de la marque). Rien hors des règles 0.10.
static func attrait_serie(world: T.World, m: T.Model) -> float:
	if not world.regles_010() or m.serie_t < 0:
		return 0.0
	var p: Dictionary = D.REGLES_010["serie"]
	var age := world.t - m.serie_t
	return float(p["attrait"]) if age >= 0 and age < int(p["duree"]) else 0.0


## Le modèle peut-il recevoir sa série anniversaire ? "" si oui, sinon la raison.
static func serie_impossible(world: T.World, comp: T.Company, m: T.Model) -> String:
	var p: Dictionary = D.REGLES_010["serie"]
	if not world.regles_010():
		return "Les séries anniversaire n'existent pas dans cette partie."
	if m.serie_t >= 0:
		return "La %s a déjà eu sa série anniversaire." % m.name
	if m.q_on_sale < int(p["anciennete"]):
		return "Il faut %d ans de carrière à la %s." % [int(p["anciennete"]) / 4, m.name]
	if m.sold_total < int(p["ventes"]):
		return "Il faut %s voitures vendues (la %s en est à %s)." % [Fmt.entier(int(p["ventes"])), m.name, Fmt.entier(m.sold_total)]
	if comp.cash + maxf(0.0, comp.credit_line() - comp.debt) < cout_serie(world):
		return "Trésorerie et crédit insuffisants."
	return ""


static func cout_serie(world: T.World) -> float:
	return round(float(D.REGLES_010["serie"]["cout"]) * wage(world.t) / 1000.0) * 1000.0


## Prototype abandonné : ce que le bureau d'études rend (une part du coût, au prorata du développement qui restait).
static func remboursement_abandon(m: T.Model) -> float:
	return round(float(D.REGLES_010["abandon"]["part"]) * m.dev_cost * float(m.dev_left) / D.DEV_QUARTERS / 1000.0) * 1000.0


## Prêt de sauvetage : la dette au-delà de la ligne devient un prêt à long terme, plus cher ; une seule fois par partie.
static func sauvetage_possible(world: T.World, comp: T.Company) -> bool:
	return world.regles_010() and comp.sauvetage_t < 0 and comp.over_limit >= 1 and not comp.bankrupt \
			and comp.debt > comp.credit_line()


static func montant_sauvetage(comp: T.Company) -> float:
	return ceil((comp.debt - comp.credit_line()) * float(D.REGLES_010["sauvetage"]["marge"]) / 1000.0) * 1000.0


## Règles 0.10 : les ateliers de l'usine (une seule fois chacun). Seules les entreprises qui en ont bâti en tirent
## quelque chose ; les ateliers n'existent qu'en règles 0.10 (la commande les refuse ailleurs).
static func atelier_cout(comp: T.Company) -> float:
	var f := 1.0
	for k in comp.ateliers:
		f *= 1.0 - float(D.REGLES_010["ateliers"][k].get("cout", 0.0))
	return f


static func atelier_note(comp: T.Company, note: String) -> float:
	var n := 0.0
	for k in comp.ateliers:
		n += float(D.REGLES_010["ateliers"][k].get(note, 0.0))
	return n


static func prix_atelier(world: T.World, k: String) -> float:
	return round(float(D.REGLES_010["ateliers"][k]["prix"]) * wage(world.t) / 1000.0) * 1000.0


## Bâtit un atelier (sans contrôle : la commande et les concurrents vérifient avant).
static func batir_atelier(world: T.World, comp: T.Company, kind: String) -> void:
	var prix := prix_atelier(world, kind)
	comp.cash -= prix
	comp.factory_book += prix
	book(comp, "capex", prix)
	comp.ateliers.append(kind)
	if comp.is_ai:
		world.news.append("%s équipe son usine : %s." % [comp.name, String(D.REGLES_010["ateliers"][kind]["nom"]).to_lower()])

