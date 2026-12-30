# Vendre à l'étranger (0.15a7, regles_010.export) : quatre pays, une agence dans chacun, les droits de douane qui fondent
# entre 1959 et 1968. L'étranger est servi sur ce que la ville laisse en stock. Actif quand World.chaine est vrai (parties
# neuves du joueur) ; les concurrents locaux et Montclair, Adler… y sont tous compris dans « rivaux ».
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Fmt = preload("res://moteur/fmt.gd")

static var _quartiers := {}          # pays -> D.District : mêmes calculs d'attrait qu'un quartier de la ville


static func p() -> Dictionary:
	return D.REGLES_010.get("export", {})


static func pays() -> Array:
	return p().get("pays", [])


static func un_pays(cle: String) -> Dictionary:
	for x in pays():
		if x["cle"] == cle:
			return x
	return {}


static func actif(world: T.World) -> bool:
	return world.chaine and not p().is_empty()


static func ouvert(world: T.World, x: Dictionary) -> bool:
	return world.t >= int(x["des_t"])


static func quartier(x: Dictionary) -> D.District:
	if not _quartiers.has(x["cle"]):
		var d := D.District.new()
		d.key = "pays_" + String(x["cle"])
		d.name = x["nom"]
		d.buyers0 = float(x["acheteurs"])
		d.growth = float(x["croissance"])
		d.budget0 = float(x["budget"])
		d.beta = float(x["beta"])
		d.budget_growth = D.BUDGET_GROWTH
		d.w = []
		for a in D.ATTRS:
			d.w.append(float(x["poids"][a]))
		_quartiers[x["cle"]] = d
	return _quartiers[x["cle"]]


## Droit de douane au trimestre t. Dans le Marché commun, il baisse chaque année de 1959 à juillet 1968, puis disparaît.
static func droit(x: Dictionary, t: int) -> float:
	var d := float(x["droit"])
	if not x.get("union", false):
		return d
	var a: float = float(p()["union_debut_t"])
	var b: float = float(p()["union_fin_t"])
	if t < a:
		return d
	if t >= b:
		return 0.0
	return d * (1.0 - (floorf((t - a) / 4.0) + 1.0) * 4.0 / (b - a + 4.0))


## Ce que le client étranger paie pour une voiture vendue p francs ici : le droit de douane et le transport en plus.
static func majoration(x: Dictionary, t: int) -> float:
	return 1.0 + droit(x, t) + float(p()["transport"])


static func prix_agence(world: T.World, x: Dictionary) -> float:
	return roundf(float(x["agence"]) * E.wage(world.t) / E.wage(0) / 1000.0) * 1000.0


static func fixe(world: T.World, x: Dictionary) -> float:
	return float(x["fixe"]) * E.wage(world.t) / E.wage(0)


static func frais(world: T.World, comp: T.Company) -> float:
	var f := 0.0
	for cle in comp.export:
		f += fixe(world, un_pays(cle))
	return f


## Commandes attendues dans un pays ce trimestre : {modèle: voitures}. noto : la part des acheteurs qui connaissent la
## marque là-bas (celle de l'agence, ou celle du départ si l'on n'y est pas encore).
static func commandes_pays(world: T.World, comp: T.Company, x: Dictionary, noto: float = -1.0) -> Dictionary:
	var out := {}
	if noto < 0.0:
		noto = float(comp.export[x["cle"]]["noto"]) if comp.export.has(x["cle"]) else float(p()["notoriete"])
	var d := quartier(x)
	var maj := majoration(x, world.t) * E.chronique(world, "change")          # 0.17a1 : la dévaluation de 1969
	var items := []
	for m in comp.active_models():
		items.append([m, m.spec.body, exp(E.utility_base(m.spec, comp, d, world, m.q_mature, m.q_style) - float(comp.cf.get("banal", 0.0)) - d.beta * m.price * maj / d.budget(world.t))])
	if items.is_empty():
		return out
	var parts := E.nested_shares(items, world.u_out() + float(x["rivaux"]) + float(p()["rivaux_an"]) * world.t / 4.0)
	for i in items.size():
		out[items[i][0]] = d.buyers(world.t) * noto * parts[i]
	return out


## Toutes les commandes de l'étranger : {modèle: voitures}, pour régler la production.
static func attendues(world: T.World, comp: T.Company) -> Dictionary:
	var out := {}
	for cle in comp.export:
		var c := commandes_pays(world, comp, un_pays(cle))
		for m in c:
			out[m] = out.get(m, 0.0) + c[m]
	return out


## Ce que l'usine aura à fournir ce trimestre : la ville (E.forecast) et l'étranger, {modèle: voitures}.
static func demande(world: T.World, comp: T.Company) -> Dictionary:
	var u: Dictionary = E.forecast(world, comp)[0]
	if not comp.export.is_empty():
		var a := attendues(world, comp)
		for m in a:
			u[m] = u.get(m, 0.0) + a[m]
	return u


## Ce que rapporterait un pays par trimestre, frais d'agence déduits : [voitures, marge], à cette notoriété.
static func prevision(world: T.World, comp: T.Company, x: Dictionary, noto: float = -1.0) -> Array:
	var c := commandes_pays(world, comp, x, noto)
	var n := 0.0
	var g := 0.0
	for m in c:
		n += c[m]
		g += c[m] * (net(m.price) - E.unit_cost(m.spec, comp, world, m.cum_prod) - E.warranty_cost(m.spec, comp, m.q_mature))
	return [n, g - fixe(world, x)]


## 0.16a1 : ce que l'usine pourra vraiment envoyer dans un pays à cette notoriété, une fois la ville et les autres agences
## servies, en régime établi (le stock du moment n'y compte pas). {"demande", "n", "marge_demande", "marge", "frein"} ;
## frein : "" tout part, "usine" la capacité manque, "manuel" des voitures sont fixées à la main trop bas.
static func livrables(world: T.World, comp: T.Company, x: Dictionary, noto: float = -1.0) -> Dictionary:
	var c := commandes_pays(world, comp, x, noto)
	var ici: Dictionary = demande(world, comp)
	if comp.export.has(x["cle"]):
		var deja := commandes_pays(world, comp, x)
		for m in deja:
			ici[m] = maxf(0.0, ici.get(m, 0.0) - deja[m])
	var voulus := {}
	var pris := 0.0
	for m in comp.active_models():
		voulus[m] = ici.get(m, 0.0) + c.get(m, 0.0) if m.auto_prod else float(m.target)
		pris += ici.get(m, 0.0) if m.auto_prod else float(m.target)
	var libre: float = maxf(0.0, E.capacite_utile(world, comp, voulus) - pris)
	var auto := 0.0
	for m in c:
		if m.auto_prod:
			auto += c[m]
	var part: float = 1.0 if auto <= libre else libre / auto
	var r := {"demande": 0.0, "n": 0.0, "marge_demande": -fixe(world, x), "marge": -fixe(world, x), "frein": ""}
	var manuel := 0.0
	for m in c:
		var g: float = net(m.price) - E.unit_cost(m.spec, comp, world, m.cum_prod) - E.warranty_cost(m.spec, comp, m.q_mature)
		var n: float = c[m] * part if m.auto_prod else clampf(m.target - ici.get(m, 0.0), 0.0, c[m])
		if not m.auto_prod:
			manuel += c[m] - n
		r["demande"] += c[m]
		r["n"] += n
		r["marge_demande"] += c[m] * g
		r["marge"] += n * g
	var manque: float = r["demande"] - r["n"]
	if manque > maxf(1.0, 0.05 * r["demande"]):
		r["frein"] = "manuel" if manuel > manque / 2.0 else "usine"
	return r


## Ce qui revient au constructeur sur une voiture vendue p francs, commission de l'importateur déduite.
static func net(prix: float) -> float:
	return prix * (1.0 - float(p()["commission"]))


## Au début du trimestre : les commandes de chaque pays, tirées une fois.
static func preparer(world: T.World, comp: T.Company) -> void:
	if comp.export.is_empty():
		return
	var r := {}
	for cle in comp.export:
		var c := commandes_pays(world, comp, un_pays(cle))
		var alea: float = 1.0 if world.deterministic else world.rng.randf_range(0.92, 1.08)
		for m in c:
			c[m] = D.rnd(c[m] * alea)
		r[cle] = c
	comp.last["export_dem"] = r
	comp.last["export_pays"] = {}
	for cle in r:
		comp.last["export_pays"][cle] = {"n": 0, "manque": 0, "rev": 0.0, "marge": 0.0}


## 0.16a1 : `stock` voitures entre des commandes, au prorata, sans en laisser au parc quand quelqu'un attend : chacun reçoit
## la partie entière de sa part, puis les restes vont aux plus fortes fractions ; à égalité, la priorité tourne (`tour`).
static func partager(stock: int, commandes: Array, tour: int = 0) -> Array:
	var veut := 0
	for q in commandes:
		veut += int(q)
	if veut <= stock:
		return commandes.duplicate()
	var out := []
	var restes := []
	var donne := 0
	for i in commandes.size():
		var produit: int = int(commandes[i]) * maxi(0, stock)      # en entiers : pas d'égalité faussée par les virgules
		out.append(produit / veut)
		donne += produit / veut
		restes.append([produit % veut, posmod(i - tour, commandes.size()), i])
	restes.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	for k in maxi(0, stock) - donne:
		out[restes[k][2]] += 1
	return out


## Après les ventes de la ville : la voiture m part à l'étranger, dans la limite de ce qui reste au parc.
static func livrer(world: T.World, comp: T.Company, m: T.Model, fiab: float) -> void:
	if not comp.last.has("export_dem") or not m.active():
		return
	var pays_: Array = comp.last["export_dem"].keys()
	var qs: Array = pays_.map(func(cle): return int(comp.last["export_dem"][cle].get(m, 0)))
	if qs.all(func(q): return q <= 0):
		return
	var parts := partager(m.stock, qs, world.t)
	var recu: float = net(m.price)
	var tot := 0
	for i in pays_.size():
		var n: int = parts[i]
		var b: Dictionary = comp.last["export_pays"][pays_[i]]
		b["manque"] = int(b["manque"]) + int(qs[i]) - n
		if n <= 0:
			continue
		var cout: float = m.stock_value / m.stock * n
		var gar: float = n * (100 - fiab) * D.WARRANTY
		m.stock -= n
		m.stock_value -= cout
		m.sold_total += n
		m.revenue_total += n * recu
		m.cost_total += cout + gar
		tot += n
		b["n"] = int(b["n"]) + n
		b["rev"] += n * recu
		b["marge"] += n * recu - cout - gar
		comp.last["export_rev"] = comp.last.get("export_rev", 0.0) + n * recu
		comp.last["export_cogs"] = comp.last.get("export_cogs", 0.0) + cout
		comp.last["export_warranty"] = comp.last.get("export_warranty", 0.0) + gar
	m.last["export"] = tot


## En fin de trimestre : la marque se fait connaître là où l'on livre, s'oublie là où l'on ne livre rien.
static func cloturer(world: T.World, comp: T.Company) -> void:
	if comp.export.is_empty():
		return
	var tot := 0
	for cle in comp.export:
		var a: Dictionary = comp.export[cle]
		var b: Dictionary = comp.last.get("export_pays", {}).get(cle, {"n": 0, "manque": 0, "rev": 0.0, "marge": 0.0})
		var demande: int = int(b["n"]) + int(b["manque"])
		var servi: float = float(b["n"]) / demande if demande > 0 else 0.0
		a["noto"] = clampf(float(a["noto"]) + float(p()["notoriete_pas"]) * (servi if demande > 0 and servi >= 0.3 else -0.6), float(p()["notoriete"]), 1.0)
		a["vendues"] = int(a.get("vendues", 0)) + int(b["n"])
		a["marge"] = float(a.get("marge", 0.0)) + float(b["marge"]) - fixe(world, un_pays(cle))
		tot += int(b["n"])
	comp.last["export_units"] = tot
	comp.last.erase("export_dem")
