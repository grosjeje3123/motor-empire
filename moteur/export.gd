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
	var maj := majoration(x, world.t)
	var items := []
	for m in comp.active_models():
		items.append([m, m.spec.body, exp(E.utility_base(m.spec, comp, d, world, m.q_mature, m.q_style) - d.beta * m.price * maj / d.budget(world.t))])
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


## Après les ventes de la ville : la voiture m part à l'étranger, dans la limite de ce qui reste au parc.
static func livrer(comp: T.Company, m: T.Model, fiab: float) -> void:
	if not comp.last.has("export_dem") or not m.active():
		return
	var veut := 0
	for cle in comp.last["export_dem"]:
		veut += int(comp.last["export_dem"][cle].get(m, 0))
	if veut <= 0:
		return
	var part: float = minf(1.0, float(m.stock) / veut)
	var recu: float = net(m.price)
	var tot := 0
	for cle in comp.last["export_dem"]:
		var q := int(comp.last["export_dem"][cle].get(m, 0))
		var n: int = mini(D.rnd(q * part), m.stock)
		var b: Dictionary = comp.last["export_pays"][cle]
		b["manque"] = int(b["manque"]) + q - n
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
