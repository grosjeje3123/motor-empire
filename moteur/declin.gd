# 0.18a4 : le vieillissement d'une voiture, prévu et expliqué (audit 0.18a3 : « le joueur risque de sortir d'une décennie
# profitable sans comprendre pourquoi son entreprise devient dépassée »). Le marché ne change pas ses règles ici : ce module
# relit celles de moteur.gd (utility_base) à une date à venir, et rend ce que chaque cause retirera aux ventes.
#   âge de la ligne, confort, performances et fiabilité que les acheteurs jugent normaux, exigences de la carrosserie, sécurité.
# S'y ajoute ce que les concurrents prennent d'ordinaire à une maison qui ne bouge pas (regles_010.declin, mesuré par
# outils/diag_pression.gd sur des parties entières) : sans cela, la prévision de 1960 pour 1962 était deux fois trop douce.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Cr = preload("res://moteur/crises.gd")
const C = preload("res://moteur/commandes.gd")
const IA = preload("res://moteur/ia.gd")

## cause -> [ce qu'on en dit dans une phrase, son nom court, ce qui la soigne]
const CAUSES := {
	"age": ["sa ligne se démode", "Ligne démodée", "un restylage"],
	"confort": ["on la trouve inconfortable", "Confort dépassé", "une meilleure finition ou une remplaçante"],
	"perf": ["elle paraît lente", "Performances dépassées", "un moteur plus puissant"],
	"fiab": ["on attend plus de fiabilité", "Fiabilité insuffisante", "la recherche et les essais d'endurance"],
	"eco": ["elle boit trop", "Consommation trop forte", "un moteur plus sobre"],
	"prestige": ["elle manque d'allure", "Prestige insuffisant", "une finition plus soignée"],
	"utilite": ["elle n'est plus assez pratique", "Trop peu pratique", "une remplaçante"],
	"securite": ["elle n'a pas les équipements de sécurité", "Sécurité absente", "l'option sécurité"],
}
const RETOUR := 16                   # une dépense qui se rembourse en quatre ans vaut d'être proposée
const JEUNE := 8                     # avant deux ans de vente, on ne parle pas encore de la remplacer
const MENACE := 0.22                 # … et « menacée » quand elle en aura perdu cette part dans deux ans
const SEUIL := 0.35                  # une voiture est « à renouveler » quand elle aura perdu cette part de ses clients


## Ce que chaque cause retire à l'attrait de la voiture m dans le quartier d, au trimestre t, si sa ligne a q_style trimestres.
static func penalites(world: T.World, c: T.Company, m: T.Model, d: D.District, t: int, q_style: int) -> Dictionary:
	var s := E.scores(m.spec, c, world, maxi(m.q_mature, 8))
	var w: Array = world.poids_de(d)
	var out := {}
	out["age"] = minf(D.AGE_PENALTY_MAX, D.AGE_PENALTY * maxf(0.0, q_style / 4.0 - D.AGE_FREE_YEARS))
	out["confort"] = D.EXPECT_WEIGHT * (0.5 + w[2]) * maxf(0.0, E.expected("confort", t) - s["confort"]) / 100
	out["perf"] = D.EXPECT_WEIGHT * (0.5 + w[3]) * maxf(0.0, E.expected("perf", t) - s["perf"]) / 100
	out["fiab"] = D.EXPECT_WEIGHT * (0.5 + w[1]) * maxf(0.0, Cr.fiab_attendue(world, t) - s["fiab"]) / 100 if world.chaine else 0.0
	out["securite"] = D.SAFETY_PENALTY if D.START_YEAR + t / 4 >= D.SAFETY_YEAR and not m.spec.options.has("securite") else 0.0
	for k in D.SEGMENT_EXPECT[m.spec.body]:
		var a: float = D.clampx(100 * (15 - m.spec.conso) / 10.5) if k == "eco" else (E.effective_fiab(m.spec, c, maxi(m.q_mature, 8)) if k == "fiab" else m.spec.attr(k))
		out[k] = float(out.get(k, 0.0)) + D.SEGMENT_WEIGHT * maxf(0.0, E.segment_expected(m.spec.body, k, t) - a) / 100
	return out


## De combien l'attrait de m aura baissé dans `dans` trimestres, par quartier et par cause. restyle : avec une ligne neuve.
static func baisse(world: T.World, c: T.Company, m: T.Model, dans: int, restyle := false) -> Dictionary:
	var par_quartier := {}
	var causes := {}
	var n := 0.0
	for d in D.DISTRICTS:
		var a := penalites(world, c, m, d, world.t, m.q_style)
		var b := penalites(world, c, m, d, mini(world.t + dans, D.N_QUARTERS), maxi(0, dans - 2) if restyle else m.q_style + dans)
		var poids: float = E.coverage(c, d) * world.acheteurs(d)
		n += poids
		var tot := 0.0
		for k in b:
			var x: float = float(b[k]) - float(a.get(k, 0.0))
			tot += x
			causes[k] = float(causes.get(k, 0.0)) + x * poids
		par_quartier[d.key] = -tot
	for k in causes:
		causes[k] = causes[k] / maxf(1.0, n)
	return {"quartiers": par_quartier, "causes": causes}


## Ce que les concurrents laissent, dans `dans` trimestres, à une gamme qui ne change pas : 1 dans une partie sans ces règles.
static func concurrence(world: T.World, dans: int) -> float:
	var l: Array = D.REGLES_010.get("declin", {}).get("concurrence", []) if world.chaine and world.regles_010() else []
	var f := 1.0
	for a in int(ceil(dans / 4.0)):
		var an := world.year() + a
		for x in l:
			if an >= int(x[0]) and an <= int(x[1]):
				f *= float(x[2])
	return f


## La gamme dans `dans` trimestres, toutes les voitures vieillies ensemble : [ventes par voiture, marge de la gamme]. projets :
## [[fiche, prix, production cumulée]…] mis en vente aujourd'hui (« x0 », « x1 »…) ; sans : les voitures qu'ils remplacent ;
## restyle : celles qui auront une ligne neuve ; nus : face aux concurrents d'aujourd'hui, sans ce qu'ils feront (mesures).
static func prevoir(world: T.World, c: T.Company, dans: int, projets: Array = [], sans: Array = [], restyle: Array = [], nus := false) -> Array:
	var pr := {}
	var extra := []
	if dans > 0:
		for m in c.active_models():
			if not sans.has(m):
				pr[m] = baisse(world, c, m, dans, restyle.has(m))["quartiers"]
	for i in projets.size():
		extra.append([projets[i][0], projets[i][1], projets[i][2] if projets[i].size() > 2 else 0, 0])
		if dans > 0:
			pr["x%d" % i] = baisse(world, c, _essai(projets[i][0], projets[i][1], world.t), dans)["quartiers"]
	E.projection = pr
	var f: Array = E.forecast(world, c, null, null, extra, sans)
	E.projection = {}
	var k := concurrence(world, dans) if dans > 0 and not nus else 1.0
	var v := {}
	for m in f[0]:
		v[m] = float(f[0][m]) * k
	return [v, float(f[1]) * k]


## 0.18a5 : la croissance habituelle de la ville, de maintenant à dans `dans` trimestres (1,06 : 6 % d'acheteurs en plus). Les
## prévisions d'ici ne la comptent pas : elles disent l'effet de l'âge, à marché égal.
static func croissance(world: T.World, dans: int) -> float:
	var ici := 0.0
	var apres := 0.0
	for d in D.DISTRICTS:
		var n: float = world.acheteurs(d)
		ici += n
		apres += n * d.buyers(world.t + dans) / maxf(0.001, d.buyers(world.t))
	return apres / maxf(1.0, ici)


## Les ventes seules.
static func ventes(world: T.World, c: T.Company, dans: int, restyle: Array = [], nus := false) -> Dictionary:
	return prevoir(world, c, dans, [], [], restyle, nus)[0]


## Un modèle rodé à la ligne neuve, hors du catalogue, pour mesurer comment un projet vieillira.
static func _essai(spec: T.Spec, prix: float, t: int) -> T.Model:
	var m := T.Model.new("projet", spec, prix, t)
	m.q_mature = 8
	return m


## Ce qu'il faut savoir de chaque voiture en vente, la plus menacée d'abord :
## [{"m", "ventes": [aujourd'hui, dans 1 an, … dans `annees` ans], "perte": part perdue dans deux ans, "causes": [[clé, part]…]
##   de la plus lourde à la plus légère, "avant": l'année où elle aura perdu SEUIL de ses clients (0 : pas d'ici là),
##   "restylage": ventes dans deux ans avec une ligne neuve (-1 : impossible), "releve": une remplaçante est à l'étude}]
static func gamme(world: T.World, c: T.Company, annees := 5) -> Array:
	var courbes := []
	for a in annees + 1:
		courbes.append(ventes(world, c, a * 4))
	var out := []
	for m in c.active_models():
		var v := courbes.map(func(x): return float(x.get(m, 0.0)))
		var avant := 0
		for a in range(1, annees + 1):
			if v[a] < v[0] * (1.0 - SEUIL):
				avant = world.year() + a
				break
		var cs := _rangees(baisse(world, c, m, 8)["causes"])
		var neuve := -1.0
		if m.generation < D.MAX_GENERATIONS and m.pending == null:
			neuve = float(ventes(world, c, 8, [m]).get(m, 0.0))
		out.append({"m": m, "ventes": v, "perte": 1.0 - v[2] / maxf(1.0, v[0]), "causes": cs, "avant": avant, "restylage": neuve,
				"releve": c.in_dev().any(func(x): return x.replaces == m or x.spec.body == m.spec.body)})
	out.sort_custom(func(x, y): return x["perte"] * x["ventes"][0] > y["perte"] * y["ventes"][0])
	return out


## Une voiture encore à l'étude, mise en vente aujourd'hui à ce prix, à la place de celles de `sans` : ses ventes aujourd'hui et
## dans trois ans, la part perdue et ce qui la fera vieillir, et ce qu'elle rapporterait de plus par trimestre, en moyenne sur
## ces trois ans, par rapport à ne rien faire. Celle qu'elle remplace aurait perdu des clients entre-temps : comparer aux
## seules ventes d'aujourd'hui faisait dire « jamais remboursée » d'une remplaçante qui sauvait la maison.
## {"v0", "v3", "perte", "causes": [[clé, part]…], "gain"}. Deux prévisions ; celles de la gamme actuelle sont gardées.
static func projet(world: T.World, c: T.Company, spec: T.Spec, prix: float, sans: Array = []) -> Dictionary:
	var p0 := prevoir(world, c, 0, [[spec, prix]], sans)
	var p3 := prevoir(world, c, 12, [[spec, prix]], sans)
	var b := _sans_rien_faire(world, c)
	var v0 := float(p0[0].get("x0", 0.0))
	var v3 := float(p3[0].get("x0", 0.0))
	return {"v0": v0, "v3": v3, "perte": 1.0 - v3 / maxf(1.0, v0), "causes": _rangees(baisse(world, c, _essai(spec, prix, world.t), 12)["causes"]),
			"gain": (float(p0[1]) + float(p3[1]) - float(b[0]) - float(b[1])) / 2.0}


static func gain_moyen(world: T.World, c: T.Company, spec: T.Spec, prix: float, sans: Array = []) -> float:
	return projet(world, c, spec, prix, sans)["gain"]


static var _base := {}


## La marge de la gamme telle qu'elle est, aujourd'hui et dans trois ans.
static func _sans_rien_faire(world: T.World, c: T.Company) -> Array:
	var cle := _etat(world, c)
	if _base.get("cle", []) != cle:
		_base = {"cle": cle, "x": [prevoir(world, c, 0)[1], prevoir(world, c, 12)[1]]}
	return _base["x"]


## Ce dont dépendent les prévisions d'une maison pendant un trimestre.
static func _etat(w: T.World, c: T.Company) -> Array:
	var cle := [w.get_instance_id(), w.t, c.dealers.size(), c.techs.size(), c.in_dev().size(), c.campagnes.size(), c.endurance, snappedf(c.reputation, 0.1), snappedf(c.awareness, 0.001), str(c.halls).hash()]
	for m in c.active_models():
		cle.append_array([m.name, m.price, m.q_style, m.pending != null, m.salon.size()])
	return cle


## La carrosserie qui manque au catalogue, quand la caisse le permet et qu'elle se rembourse (étude et places d'usine) avant
## RETOUR trimestres ; {} sinon. {"spec", "prix", "dev", "places", "usine", "gain": par trimestre en moyenne sur trois ans, "retour"}
static var _carrosserie := {}


static func carrosserie_de_plus(world: T.World, c: T.Company) -> Dictionary:
	var cle := [world.get_instance_id(), world.t, c.dealers.size(), c.models.size(), c.in_dev().size(), int(c.cash / 500000.0)]
	if _carrosserie.get("cle", []) == cle:
		return _carrosserie["x"]
	_carrosserie = {"cle": cle, "x": {}}
	if not world.chaine or world.t < 8 or not c.in_dev().is_empty() or c.active_models().is_empty() or c.active_models().size() >= maxi(D.MAX_MODELS, c.gamme) \
			or c.cash < 1200000.0 or world.end_t - world.t < RETOUR + D.DEV_QUARTERS:
		return {}
	var corps: Array = D.BODIES.keys().filter(func(b): return E.replaced_by(c, b) == null)
	var f = IA.best_design(world, c, null, corps) if not corps.is_empty() else null
	if f == null:
		return {}
	var spec: T.Spec = f[1]
	var prix: float = f[2]
	var gain := gain_moyen(world, c, spec, prix)
	var unites: float = D.psum(E.forecast(world, c, null, null, [[spec, prix]])[0].values())
	var places: int = int(ceil(maxf(0.0, 1.1 * unites - c.capacity - c.pending_capacity) / 50.0)) * 50
	places = mini(places, E.pas_maxi_usine(world)) if E.agrandissements_restants(world, c) > 0 else 0
	var usine: float = places * D.CAPEX_UNIT
	gain -= places * D.FACTORY_FIXED * E.wage(world.t)
	var dev: float = spec.dev_cost(world.t)
	if gain > 0.0 and gain * RETOUR >= dev + usine and c.cash >= dev + usine + 400000.0:
		_carrosserie["x"] = {"spec": spec, "prix": prix, "dev": dev, "places": places, "usine": usine, "gain": gain, "retour": int(ceil((dev + usine) / gain))}
	return _carrosserie["x"]


## Un autre choix qui durerait mieux : même carrosserie, au même taux de marge, une finition ou un moteur différent. Compare la
## marge moyenne entre aujourd'hui et dans trois ans ; {} si le projet est déjà le bon.
## {"finish", "engine", "prix", "ventes": dans trois ans, "gain": marge moyenne en plus par trimestre}
static func plus_durable(world: T.World, c: T.Company, spec: T.Spec, prix: float, sans: Array = []) -> Dictionary:
	var cout := E.unit_cost(spec, c, world)
	var moyenne := func(sp: T.Spec, px: float) -> Array:
		var v0 := float(prevoir(world, c, 0, [[sp, px]], sans)[0].get("x0", 0.0))
		var v3 := float(prevoir(world, c, 12, [[sp, px]], sans)[0].get("x0", 0.0))
		return [(v0 + v3) / 2.0 * E.unit_margin(px, sp, c, world), v3]
	var ici: Array = moyenne.call(spec, prix)
	var best := {}
	var essais := []
	for f in D.FINISHES:
		if f != spec.finish:
			essais.append([f, spec.engine])
	for k in D.BODIES[spec.body].engines:
		if k != spec.engine and world.an_moteur(k) <= world.year():
			essais.append([spec.finish, k])
	for x in essais:
		var sp := E.make_spec(spec.body, x[1], x[0], spec.options, spec.passive, spec.ligne)
		var px := D.rnd10(prix * E.unit_cost(sp, c, world) / maxf(1.0, cout))
		var r: Array = moyenne.call(sp, px)
		if r[0] > float(ici[0]) * 1.04 and (best.is_empty() or r[0] - ici[0] > best["gain"]):
			best = {"finish": x[0], "engine": x[1], "prix": px, "ventes": r[1], "gain": r[0] - ici[0]}
	return best


## La modernisation (ligne neuve, et la finition ou le moteur qui va avec) qui prolonge le mieux une voiture, {} si aucune ne se
## rembourse en trois ans. Environ le tiers du prix d'une remplaçante.
## {"finish", "engine": "" s'il reste, "prix", "cout", "ventes": dans deux ans, "sans": dans deux ans si l'on ne fait rien}
static func modernisation(world: T.World, c: T.Company, m: T.Model) -> Dictionary:
	if m.pending != null or m.generation >= D.MAX_GENERATIONS:
		return {}
	var v0 := float(ventes(world, c, 0).get(m, 0.0))
	var v2 := float(ventes(world, c, 8).get(m, 0.0))
	var ici := (v0 + v2) / 2.0 * E.unit_margin(m.price, m.spec, c, world, m.cum_prod, m.q_mature)
	var cout_ici := E.unit_cost(m.spec, c, world, m.cum_prod)
	var best := {}
	var rangs: Array = D.FINISHES.keys()
	for f in rangs.slice(rangs.find(m.spec.finish)):          # on ne rajeunit pas une voiture en l'appauvrissant
		for k in D.BODIES[m.spec.body].engines:
			if k != m.spec.engine and world.an_moteur(k) > world.year():
				continue
			var r: Array = C.modernized_spec(world, c, m, true, k if k != m.spec.engine else null, f, m.spec.options)
			if r[1] != null:
				continue
			var sp: T.Spec = r[0]
			var px := D.rnd10(m.price * E.unit_cost(sp, c, world, m.cum_prod) / maxf(1.0, cout_ici))
			var n0 := float(prevoir(world, c, 0, [[sp, px, m.cum_prod]], [m])[0].get("x0", 0.0))
			var n2 := float(prevoir(world, c, 8, [[sp, px, m.cum_prod]], [m])[0].get("x0", 0.0))
			var gain: float = (n0 + n2) / 2.0 * E.unit_margin(px, sp, c, world, m.cum_prod) - ici
			var cout := E.modernize_cost(world, sp, true, k != m.spec.engine)
			if gain * 12.0 > cout and (best.is_empty() or gain - cout / 12.0 > best["net"]):
				best = {"finish": f, "engine": k if k != m.spec.engine else "", "prix": px, "cout": cout, "ventes": n2, "sans": v2, "net": gain - cout / 12.0}
	return best


static func _rangees(b: Dictionary) -> Array:
	var tot := 0.0
	for k in b:
		tot += maxf(0.0, b[k])
	var cs := []
	for k in b:
		if b[k] > 0.004:
			cs.append([k, b[k] / maxf(0.001, tot)])
	cs.sort_custom(func(x, y): return x[1] > y[1])
	return cs


static var _memo := {}


## La même chose, calculée une fois par état de la partie (les écrans la redemandent à chaque dessin).
static func gamme_memo(w: T.World, c: T.Company) -> Array:
	var cle := _etat(w, c)
	if _memo.get("cle", []) != cle:
		_memo = {"cle": cle, "l": gamme(w, c)}
	return _memo["l"]


## La voiture dont il faut préparer la suite : elle aura perdu le quart de ses clients dans deux ans, et rien n'est lancé.
static func menacee(w: T.World, c: T.Company) -> Dictionary:
	for l in gamme_memo(w, c):
		if l["perte"] >= MENACE and l["m"].q_on_sale >= JEUNE and not l["releve"] and l["m"].pending == null and l["ventes"][0] >= 8.0:
			return l
	return {}


## Les causes d'une ligne de « gamme », en une phrase : « sa ligne se démode, et elle paraît lente ».
static func phrase(l: Dictionary, n := 2) -> String:
	var t: Array = (l["causes"] as Array).slice(0, n).map(func(x): return CAUSES[x[0]][0])
	return " et ".join(t) if t.size() == 2 else ", ".join(t)
