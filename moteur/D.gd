# Données du jeu : lit donnees.json (le même fichier que le moteur Python) et expose ses tables.
# Les paramètres entiers de donnees.json restent des entiers ici, les autres des décimaux :
# Godot lit tous les nombres du JSON comme des décimaux, d'où les conversions explicites.
extends RefCounted

const FICHIER := "res://moteur/donnees.json"
const CARTES := "res://ville/cartes/"                    # 0.18a1 : la réserve de villes (index.json), dont la ville d'origine
static var VILLES: Dictionary = {}     # clé -> {nom, paysage, fichier, parts, rachetables}
static var VILLE := ""                 # celle de la partie en cours ("" : la ville d'origine, celle des scénarios de référence)

static var RAW: Dictionary = {}
static var charge := false

# --- Paramètres scalaires (voir la clé "doc" de chacun dans donnees.json)
static var START_YEAR: int
static var END_YEAR: int
static var CRR: float
static var ETA_TRANS: float
static var FUEL_MJ_L: float
static var PAYLOAD: int
static var MAT_COST_KG: float
static var START_ENVELOPE: int
static var FOUNDING_UNIT: int
static var CAPEX_UNIT: int
static var DEPREC_RATE: float
static var DEV_AMORT_Q: int
static var STUDY_COST: int
static var FACTORY_FIXED: int
static var DEALER_OPEN: int
static var DEALER_BASE: int
static var DEALER_PER_BUYER: int
static var OVERHEAD: int
static var SALES_RATE: float
static var DEV_INFLATION: float
static var WARRANTY: int
static var HOLDING_RATE: float
static var DEV_QUARTERS: int
static var RESTYLE_SHARE: float
static var ENGINE_SHARE: float
static var MAX_GENERATIONS: int
static var MAX_MODELS: int
static var INTEREST: float
static var INTEREST_PENALTY: float
static var CREDIT_BASE: int
static var CREDIT_REVENUE: float
static var TAX_RATE: float
static var U_BASE: float
static var U_OUT: float
static var U_OUT_DRIFT: float
static var REP_WEIGHT: float
static var COV_NO_DEALER: float
static var SPILL_RATE: float
static var NEST_LAMBDA: float
static var BUDGET_GROWTH: float
static var AGE_FREE_YEARS: int
static var AGE_PENALTY: float
static var AGE_PENALTY_MAX: float
static var EXPECT_WEIGHT: float
static var SEGMENT_WEIGHT: float
static var SAFETY_YEAR: int
static var SAFETY_PENALTY: float
static var EXCLU_BONUS: float
static var EXCLU_MAX: float
static var EXCLU_Q: int
static var PATENT_Q: int
static var LICENSE_RATE: float
static var RHO: float
static var G: float
static var N_QUARTERS: int          # horizon de référence des tendances
static var LOT_OWN_MIN: float
static var LOT_SPILL: float
static var LOT_SPILL_RANGE: float
static var LOT_CENTRE_SPILL: float
static var LOT_SPILL_MAX: float
static var LOT_COST_REF: float
static var LOT_VITRINE: float

# --- Tables
static var ATTRS: Array = []        # clés des attributs, dans l'ordre
static var ATTR_LABEL: Dictionary = {}
static var FACTORY_TIERS: Array = []   # [nom, capacité, usage]
static var BODIES: Dictionary = {}     # clé -> Body
static var ENGINES: Dictionary = {}
static var FINISHES: Dictionary = {}
static var TECHS: Array = []           # Tech, dans l'ordre de donnees.json
static var TECH: Dictionary = {}
static var OPTION_COST: Dictionary = {}
static var DISTRICTS: Array = []       # District, dans l'ordre de donnees.json
static var DISTRICT: Dictionary = {}
static var EXPECT_1975: Dictionary = {}
static var SEGMENT_EXPECT: Dictionary = {}   # carrosserie -> {attribut: [début, fin]}
static var HISTORY: Array = []         # [début, fin, effets, message]
static var CHRONIQUE_SUITE: Array = []       # 0.17a1 : 1961–1975, même format ; World.suite_active
static var CAMPAGNES: Dictionary = {}  # règles 0.9g : campagnes de publicité
static var POT_DE_VIN: Dictionary = {}  # règles 0.9g : enveloppe au maire
static var REGLES_010: Dictionary = {}  # règles 0.10 : séries anniversaire, abandon de prototype, prêt de sauvetage
static var EQUIPES_RD: Dictionary = {}  # règles 0.9g : équipes d'ingénieurs en plus (salaire, max)
static var LIGNES: Dictionary = {}     # règles 0.9g : effets des deux lignes de carrosserie ("a", "b")
static var CHRONIQUE: Array = []       # règles 0.9e : [début, fin, effets, message, clé, décor, fin du décor, titre]
static var PRAISE: Dictionary = {}
static var BLAME: Dictionary = {}
static var PRICE_GRID: Array = []
static var MONTCLAIR_BIAS: Dictionary = {}
static var MONTCLAIR_STYLE: Dictionary = {}
static var ADLER_BIAS: Dictionary = {}
static var ADLER_STYLE: Dictionary = {}
static var DIFFICULTES: Dictionary = {}  # clé -> {"nom", "cout_joueur", "desc"} (règles 0.7)
static var OFFRES: Dictionary = {}       # paramètres des offres ponctuelles (règles 0.8)
static var COUPS: Dictionary = {}        # paramètres des coups bas (règles 0.9)
static var RESEAU: Dictionary = {}       # concessions gérées une par une (règles 0.9b)
static var APRES_VENTE: Dictionary = {}  # ateliers et après-vente (règles 0.9c)
const TARIFS_ATELIER := ["modere", "normal", "eleve"]
static var LOTS: Dictionary = {}       # id -> Lot (terrains de concession de la carte officielle)
static var LOTS_IN: Dictionary = {}    # quartier -> [id], meilleure valeur d'abord
static var BATIS_IN: Dictionary = {}   # 0.18a1 : quartier -> [id] des îlots bâtis qu'on peut racheter (LOTS les connaît aussi)
static var ARCHETYPES: Dictionary = {}


class Body:
	var key: String
	var name: String
	var mass: float
	var cda: float
	var confort: float
	var utilite: float
	var prestige: float
	var labor: float
	var dev: float
	var engines: Array


class EngineDef:
	var key: String
	var name: String
	var power: float
	var mass: float
	var eta: float
	var cost: float
	var fiab: float
	var prestige: float
	var confort: float
	var year: int
	var complet := false     # 0.15a3 : réservé au jeu complet (T.World.an_moteur)


class Finish:
	var key: String
	var name: String
	var mass: float
	var cost: float
	var confort: float
	var prestige: float
	var fiab: float


class Tech:
	var key: String
	var name: String
	var year: int
	var cost: float
	var kind: String     # "passif", "usine" ou "option"
	var desc: String
	var complet := false     # 0.15a3 : réservée au jeu complet (T.World.an_tech)
	var effets := {}         # … et ce qu'elle change (regles_010.complet)
	var corps := []          # … pour une option : les carrosseries qui l'acceptent ([] : toutes)


## Terrain de concession. reach : part des acheteurs de chaque quartier qu'il atteint (son quartier compris).
class Lot:
	var id: String
	var district: String
	var valeur: float
	var vitrine: bool       # face à la mairie ou face à la mer
	var angle: bool
	var cost: float         # prix d'ouverture
	var cost_foncier: float # règles 0.9f : prix selon le quartier et la proximité de la mairie
	var distance: float     # îlots jusqu'à la mairie
	var bati := false       # 0.18a1 : un îlot bâti ; l'acheter, c'est le raser (moteur/moteur.gd, racheter)
	var fiche: Dictionary = {}    # l'adresse : face_mairie, face_mer, sur_route, angle
	var reach: Dictionary = {}


class District:
	var key: String
	var name: String
	var buyers0: float
	var growth: float
	var budget0: float
	var beta: float
	var w: Array         # poids des attributs, dans l'ordre de ATTRS
	var budget_growth: float

	func buyers(t: int) -> float:
		return buyers0 * pow(1.0 + growth, t / 4.0)

	func budget(t: int) -> float:
		return budget0 * pow(1.0 + budget_growth, t / 4.0)


static func qidx(year: int, quarter: int) -> int:
	return (year - START_YEAR) * 4 + quarter - 1


static func charger() -> void:
	if charge:
		return
	var f := FileAccess.open(FICHIER, FileAccess.READ)
	RAW = JSON.parse_string(f.get_as_text())
	var p: Dictionary = RAW["parametres"]
	START_YEAR = int(p["START_YEAR"]["valeur"])
	END_YEAR = int(p["END_YEAR"]["valeur"])
	CRR = float(p["CRR"]["valeur"])
	ETA_TRANS = float(p["ETA_TRANS"]["valeur"])
	FUEL_MJ_L = float(p["FUEL_MJ_L"]["valeur"])
	PAYLOAD = int(p["PAYLOAD"]["valeur"])
	MAT_COST_KG = float(p["MAT_COST_KG"]["valeur"])
	START_ENVELOPE = int(p["START_ENVELOPE"]["valeur"])
	FOUNDING_UNIT = int(p["FOUNDING_UNIT"]["valeur"])
	CAPEX_UNIT = int(p["CAPEX_UNIT"]["valeur"])
	DEPREC_RATE = float(p["DEPREC_RATE"]["valeur"])
	DEV_AMORT_Q = int(p["DEV_AMORT_Q"]["valeur"])
	STUDY_COST = int(p["STUDY_COST"]["valeur"])
	FACTORY_FIXED = int(p["FACTORY_FIXED"]["valeur"])
	DEALER_OPEN = int(p["DEALER_OPEN"]["valeur"])
	DEALER_BASE = int(p["DEALER_BASE"]["valeur"])
	DEALER_PER_BUYER = int(p["DEALER_PER_BUYER"]["valeur"])
	OVERHEAD = int(p["OVERHEAD"]["valeur"])
	SALES_RATE = float(p["SALES_RATE"]["valeur"])
	DEV_INFLATION = float(p["DEV_INFLATION"]["valeur"])
	WARRANTY = int(p["WARRANTY"]["valeur"])
	HOLDING_RATE = float(p["HOLDING_RATE"]["valeur"])
	DEV_QUARTERS = int(p["DEV_QUARTERS"]["valeur"])
	RESTYLE_SHARE = float(p["RESTYLE_SHARE"]["valeur"])
	ENGINE_SHARE = float(p["ENGINE_SHARE"]["valeur"])
	MAX_GENERATIONS = int(p["MAX_GENERATIONS"]["valeur"])
	MAX_MODELS = int(p["MAX_MODELS"]["valeur"])
	INTEREST = float(p["INTEREST"]["valeur"])
	INTEREST_PENALTY = float(p["INTEREST_PENALTY"]["valeur"])
	CREDIT_BASE = int(p["CREDIT_BASE"]["valeur"])
	CREDIT_REVENUE = float(p["CREDIT_REVENUE"]["valeur"])
	TAX_RATE = float(p["TAX_RATE"]["valeur"])
	U_BASE = float(p["U_BASE"]["valeur"])
	U_OUT = float(p["U_OUT"]["valeur"])
	U_OUT_DRIFT = float(p["U_OUT_DRIFT"]["valeur"])
	REP_WEIGHT = float(p["REP_WEIGHT"]["valeur"])
	COV_NO_DEALER = float(p["COV_NO_DEALER"]["valeur"])
	SPILL_RATE = float(p["SPILL_RATE"]["valeur"])
	NEST_LAMBDA = float(p["NEST_LAMBDA"]["valeur"])
	BUDGET_GROWTH = float(p["BUDGET_GROWTH"]["valeur"])
	AGE_FREE_YEARS = int(p["AGE_FREE_YEARS"]["valeur"])
	AGE_PENALTY = float(p["AGE_PENALTY"]["valeur"])
	AGE_PENALTY_MAX = float(p["AGE_PENALTY_MAX"]["valeur"])
	EXPECT_WEIGHT = float(p["EXPECT_WEIGHT"]["valeur"])
	SEGMENT_WEIGHT = float(p["SEGMENT_WEIGHT"]["valeur"])
	SAFETY_YEAR = int(p["SAFETY_YEAR"]["valeur"])
	SAFETY_PENALTY = float(p["SAFETY_PENALTY"]["valeur"])
	EXCLU_BONUS = float(p["EXCLU_BONUS"]["valeur"])
	EXCLU_MAX = float(p["EXCLU_MAX"]["valeur"])
	EXCLU_Q = int(p["EXCLU_Q"]["valeur"])
	PATENT_Q = int(p["PATENT_Q"]["valeur"])
	LICENSE_RATE = float(p["LICENSE_RATE"]["valeur"])
	RHO = float(p["RHO"]["valeur"])
	G = float(p["G"]["valeur"])
	N_QUARTERS = (END_YEAR - START_YEAR + 1) * 4
	LOT_OWN_MIN = float(p["LOT_OWN_MIN"]["valeur"])
	LOT_SPILL = float(p["LOT_SPILL"]["valeur"])
	LOT_SPILL_RANGE = float(p["LOT_SPILL_RANGE"]["valeur"])
	LOT_CENTRE_SPILL = float(p["LOT_CENTRE_SPILL"]["valeur"])
	LOT_SPILL_MAX = float(p["LOT_SPILL_MAX"]["valeur"])
	LOT_COST_REF = float(p["LOT_COST_REF"]["valeur"])
	LOT_VITRINE = float(p["LOT_VITRINE"]["valeur"])

	ATTRS = []
	for a in RAW["attributs"]:
		ATTRS.append(a["cle"])
		ATTR_LABEL[a["cle"]] = a["nom"]
	FACTORY_TIERS = []
	for u in RAW["usines_depart"]:
		FACTORY_TIERS.append([u["nom"], int(u["capacite"]), u["usage"]])
	for k in RAW["carrosseries"]:
		var v: Dictionary = RAW["carrosseries"][k]
		var b := Body.new()
		b.key = k; b.name = v["name"]; b.mass = v["mass"]; b.cda = v["cda"]; b.confort = v["confort"]
		b.utilite = v["utilite"]; b.prestige = v["prestige"]; b.labor = v["labor"]; b.dev = v["dev"]
		b.engines = v["engines"].duplicate()
		BODIES[k] = b
	for k in RAW["moteurs"]:
		var v: Dictionary = RAW["moteurs"][k]
		var e := EngineDef.new()
		e.key = k; e.name = v["name"]; e.power = v["power"]; e.mass = v["mass"]; e.eta = v["eta"]; e.cost = v["cost"]
		e.fiab = v["fiab"]; e.prestige = v["prestige"]; e.confort = v["confort"]; e.year = int(v["year"])
		ENGINES[k] = e
	for k in RAW["finitions"]:
		var v: Dictionary = RAW["finitions"][k]
		var fi := Finish.new()
		fi.key = k; fi.name = v["name"]; fi.mass = v["mass"]; fi.cost = v["cost"]; fi.confort = v["confort"]
		fi.prestige = v["prestige"]; fi.fiab = v["fiab"]
		FINISHES[k] = fi
	TECHS = []
	for v in RAW["technologies"]:
		var t := Tech.new()
		t.key = v["key"]; t.name = v["name"]; t.year = int(v["year"]); t.cost = v["cost"]; t.kind = v["kind"]
		t.desc = String(v["desc"]).replace("{SAFETY_YEAR}", str(SAFETY_YEAR))
		TECHS.append(t)
		TECH[t.key] = t
	OPTION_COST = RAW["cout_options"].duplicate()
	DISTRICTS = []
	for q in RAW["quartiers"]:
		var d := District.new()
		d.key = q["key"]; d.name = q["name"]; d.buyers0 = q["buyers0"]; d.growth = q["growth"]
		d.budget0 = q["budget0"]; d.beta = q["beta"]; d.budget_growth = BUDGET_GROWTH
		d.w = []
		for a in ATTRS:
			d.w.append(float(q["poids"][a]))
		DISTRICTS.append(d)
		DISTRICT[d.key] = d
	EXPECT_1975 = RAW["attentes_1975"].duplicate()
	SEGMENT_EXPECT = RAW["exigences_segments"].duplicate(true)
	HISTORY = []
	for h in RAW["histoire"]:
		HISTORY.append([qidx(int(h["debut"][0]), int(h["debut"][1])), qidx(int(h["fin"][0]), int(h["fin"][1])),
				h["effets"].duplicate(), h["message"]])
	EQUIPES_RD = RAW.get("equipes_rd", {"salaire": 12000, "max": 2}).duplicate()
	POT_DE_VIN = RAW.get("pot_de_vin", {}).duplicate()
	REGLES_010 = RAW.get("regles_010", {}).duplicate(true)
	_charger_complet(REGLES_010.get("complet", {}))
	CAMPAGNES = {}
	for k in RAW.get("campagnes", {}):
		if RAW["campagnes"][k] is Dictionary:
			CAMPAGNES[k] = RAW["campagnes"][k].duplicate(true)
	LIGNES = {}
	for k in ["a", "b"]:
		if RAW.get("lignes", {}).has(k):
			LIGNES[k] = RAW["lignes"][k].duplicate()
	CHRONIQUE = _chroniques(RAW.get("chronique", []))
	CHRONIQUE_SUITE = _chroniques(REGLES_010.get("chronique_suite", {}).get("liste", []))
	PRAISE = RAW["presse"]["eloges"].duplicate()
	BLAME = RAW["presse"]["reproches"].duplicate()
	PRICE_GRID = RAW["ia"]["grille_prix"].duplicate()
	MONTCLAIR_BIAS = RAW["ia"]["montclair"]["biais"].duplicate()
	MONTCLAIR_STYLE = RAW["ia"]["montclair"]["style"].duplicate()
	ADLER_BIAS = RAW["ia"]["adler"]["biais"].duplicate()
	ADLER_STYLE = RAW["ia"]["adler"].get("style", {}).duplicate()
	OFFRES = RAW.get("offres", {}).duplicate(true)
	COUPS = RAW.get("coups", {}).duplicate(true)
	RESEAU = RAW.get("reseau", {}).duplicate(true)
	APRES_VENTE = RAW.get("apres_vente", {}).duplicate(true)
	DIFFICULTES = {}
	for k in RAW.get("difficultes", {}):
		if not k.begins_with("_"):
			DIFFICULTES[k] = RAW["difficultes"][k].duplicate()
	_charger_lots()
	ARCHETYPES = RAW["ia"]["strategies_types"].duplicate(true)
	charge = true


# --- Utilitaires numériques communs au moteur et à l'IA

## Somme dans l'ordre de la liste, avec la compensation de Neumaier qu'applique sum() de Python 3.12+.
## Le moteur Python fait foi : additionner naïvement donnerait parfois un écart au dernier chiffre.
static func psum(xs: Array) -> float:
	var n := xs.size()
	if n == 0:
		return 0.0
	var f: float = 0.0 + float(xs[0])
	var c := 0.0
	for i in range(1, n):
		var x: float = xs[i]
		var t := f + x
		if absf(f) >= absf(x):
			c += (f - t) + x
		else:
			c += (x - t) + f
		f = t
	if c != 0.0 and is_finite(c):
		f += c
	return f


## Somme des `k` derniers éléments (sum(liste[-k:]) en Python).
static func psum_last(xs: Array, k: int) -> float:
	return psum(xs.slice(max(0, xs.size() - k)))


static func clampx(x: float, lo: float = 0.0, hi: float = 100.0) -> float:
	return maxf(lo, minf(hi, x))


## Arrondi à l'entier le plus proche, demi vers le haut.
static func rnd(x: float) -> int:
	return int(floor(x + 0.5))


## Arrondi à la dizaine : tous les prix proposés par le jeu sont des multiples de 10 €.
static func rnd10(x: float) -> float:
	return float(rnd(x / 10.0) * 10)


## Tri stable par clé décroissante (sorted(..., key=..., reverse=True) de Python).
static func sort_desc_stable(items: Array, keys: Array) -> Array:
	var idx := range(items.size())
	idx.sort_custom(func(a, b): return keys[a] > keys[b] or (keys[a] == keys[b] and a < b))
	var out := []
	for i in idx:
		out.append(items[i])
	return out


## Combinaisons de taille r, dans l'ordre d'itertools.combinations.
static func combinations(xs: Array, r: int) -> Array:
	var out := []
	var n := xs.size()
	if r > n:
		return out
	var idx := range(r)
	while true:
		var c := []
		for i in idx:
			c.append(xs[i])
		out.append(c)
		var i := r - 1
		while i >= 0 and idx[i] == i + n - r:
			i -= 1
		if i < 0:
			break
		idx[i] += 1
		for j in range(i + 1, r):
			idx[j] = idx[j - 1] + 1
	return out


## Clés triées (sorted() de Python sur des chaînes ASCII).
static func sorted_keys(xs: Array) -> Array:
	var out := xs.duplicate()
	out.sort()
	return out


## Liste ordonnée des options selon l'ordre de TECHS.
static func ordered_options(options: Array) -> Array:
	var out := []
	for t in TECHS:
		if t.kind == "option" and options.has(t.key):
			out.append(t.key)
	return out


## Terrains de concession de la carte officielle, et ce que chacun atteint.
## Son quartier : de LOT_OWN_MIN (valeur 1,2) à 100 % (valeur 2,4). Un autre quartier : LOT_SPILL × valeur / 2
## à un îlot de distance, décroissant jusqu'à zéro à 1 + LOT_SPILL_RANGE îlots ; le centre-ville atteint en
## plus chaque quartier à LOT_CENTRE_SPILL × valeur / 2. Distances entre centres de cases, en îlots.
static func _charger_lots() -> void:
	LOTS = {}
	LOTS_IN = {}
	BATIS_IN = {}
	if VILLES.is_empty():
		var idx: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARTES + "index.json"))
		VILLES = idx["villes"] if idx is Dictionary else {}
	var carte: Variant = JSON.parse_string(FileAccess.get_file_as_string(fichier_ville(VILLE)))
	if not carte is Dictionary:
		return
	var cases := {}            # quartier -> [Vector2]
	for a in carte["ilots"] + carte["terrains"]:
		if a.get("famille", "") == "campagne" or not DISTRICT.has(a.get("quartier", "")):
			continue
		for x in int(a["l"]):
			for y in int(a["h"]):
				var liste: Array = cases.get(a["quartier"], [])
				liste.append(Vector2(int(a["i"]) + x + 0.5, int(a["j"]) + y + 0.5))
				cases[a["quartier"]] = liste
	for t in carte["terrains"]:
		if t.get("usage", "") != "concession" or not DISTRICT.has(t["quartier"]):
			continue
		_ajouter_lot(t, cases, LOTS_IN)
	var batis: Dictionary = VILLES.get(VILLE if VILLE != "" else "officielle", {}).get("rachetables", {})
	for id in batis:
		var b: Array = batis[id]     # [i, j, quartier, valeur, face à la mairie, face à la mer, angle, sur une route, distance]
		var lot := _ajouter_lot({"id": id, "i": b[0], "j": b[1], "l": 1, "h": 1, "quartier": b[2], "valeur": b[3], "face_mairie": b[4] != 0,
				"face_mer": b[5] != 0, "angle": b[6] != 0, "sur_route": b[7] != 0, "distance_centre": b[8]}, cases, BATIS_IN)
		lot.bati = true
	for liste in [LOTS_IN, BATIS_IN]:
		for k in liste:
			liste[k].sort_custom(func(a, b): return LOTS[a].valeur > LOTS[b].valeur or (LOTS[a].valeur == LOTS[b].valeur and a < b))


static func _ajouter_lot(t: Dictionary, cases: Dictionary, dans: Dictionary) -> Lot:
	var lot := Lot.new()
	lot.id = t["id"]
	lot.district = t["quartier"]
	lot.valeur = float(t["valeur"])
	lot.vitrine = bool(t.get("face_mairie", false)) or bool(t.get("face_mer", false))
	lot.angle = bool(t.get("angle", false))
	lot.fiche = t
	lot.cost = roundf(DEALER_OPEN * lot.valeur / LOT_COST_REF / 1000.0) * 1000.0
	lot.distance = float(t.get("distance_centre", 0.0))
	var fo: Dictionary = RAW.get("foncier", {})
	var coef: float = float(fo.get("quartiers", {}).get(lot.district, 1.0))
	var proche: float = float(fo.get("proche_mairie", 0.0)) * maxf(0.0, 1.0 - lot.distance / float(fo.get("portee_mairie", 8.0)))
	lot.cost_foncier = roundf(DEALER_OPEN * coef * sqrt(lot.valeur / LOT_COST_REF) * (1.0 + proche) / 1000.0) * 1000.0
	var c := Vector2(int(t["i"]) + 0.5 * int(t["l"]), int(t["j"]) + 0.5 * int(t["h"]))
	for d in DISTRICTS:
		if d.key == lot.district:
			lot.reach[d.key] = LOT_OWN_MIN + (1.0 - LOT_OWN_MIN) * clampf((lot.valeur - 1.2) / 1.2, 0.0, 1.0)
			continue
		var dist := INF
		for p in cases.get(d.key, []):
			dist = minf(dist, c.distance_to(p))
		var r := LOT_SPILL * lot.valeur / 2.0 * maxf(0.0, 1.0 - (dist - 1.0) / LOT_SPILL_RANGE)
		if lot.district == "centre":
			r = maxf(r, LOT_CENTRE_SPILL * lot.valeur / 2.0)
		lot.reach[d.key] = snappedf(minf(r, LOT_SPILL_MAX), 0.001)
	lot.reach[lot.district] = snappedf(lot.reach[lot.district], 0.001)
	LOTS[lot.id] = lot
	var ids: Array = dans.get(lot.district, [])
	ids.append(lot.id)
	dans[lot.district] = ids
	return lot


## 0.18a1 : la ville où se joue la partie. Une seule à la fois : les terrains, ce qu'ils atteignent et leurs prix sont les
## siens. Faux si cette ville n'existe pas (rien ne change alors).
static func charger_ville(cle: String) -> bool:
	charger()
	if cle == "officielle":
		cle = ""
	if cle != "" and not VILLES.has(cle):
		return false
	if cle != VILLE:
		VILLE = cle
		_charger_lots()
		_localiser()
	return true


## 0.18a2 : côte, rivière ou intérieur.
static func paysage(cle: String = "?") -> String:
	return String(VILLES.get(VILLE if cle == "?" else cle, {}).get("paysage", "cote"))


## 0.18a2 : un texte écrit pour une ville de la côte, dit autrement dans une ville sans mer (regles_010.locaux).
static func local(texte: String) -> String:
	for x in REGLES_010.get("locaux", {}).get(paysage(), []):
		texte = texte.replace(x[0], x[1])
	return texte


static var _dits := {}             # les textes tels qu'écrits, pour revenir à la côte

static func _dire(cle: String, ou, champ) -> void:
	if not _dits.has(cle):
		_dits[cle] = ou[champ]
	ou[champ] = local(_dits[cle])


static func _localiser() -> void:
	var l := [HISTORY, CHRONIQUE, CHRONIQUE_SUITE]
	for i in l.size():
		for j in l[i].size():
			_dire("h%d.%d" % [i, j], l[i][j], 3)
	var sites: Dictionary = REGLES_010.get("chaine", {}).get("sites", {})
	for k in sites:
		for c in ["nom", "ou", "atout"]:
			_dire("s%s.%s" % [k, c], sites[k], c)
	for v in REGLES_010.get("visages", {}).get("liste", []):
		for c in ["nom", "mot"]:
			if v.has(c):
				_dire("v%s.%s" % [v["cle"], c], v, c)


static func fichier_ville(cle: String) -> String:
	return CARTES + String(VILLES.get(cle if cle != "" else "officielle", {}).get("fichier", "officielle.json"))


## Part d'îlots d'un quartier par rapport à la ville d'origine (0,8 à 1,2) : ses acheteurs suivent (IA.donner_visage).
static func part_ville(cle: String, quartier: String) -> float:
	return float(VILLES.get(cle, {}).get("parts", {}).get(quartier, 1.0)) if cle != "" else 1.0

## 0.15a3 : ajoute à la suite les moteurs et les technologies du jeu complet (regles_010.complet). Ils portent
## « complet » : T.World.an_moteur et an_tech les tiennent hors de portée de toutes les autres parties.
static func _charger_complet(bloc: Dictionary) -> void:
	for k in bloc.get("moteurs", {}):
		var v: Dictionary = bloc["moteurs"][k]
		var e := EngineDef.new()
		e.key = k; e.name = v["name"]; e.power = v["power"]; e.mass = v["mass"]; e.eta = v["eta"]; e.cost = v["cost"]
		e.fiab = v["fiab"]; e.prestige = v["prestige"]; e.confort = v["confort"]; e.year = int(v["year"])
		e.complet = true
		ENGINES[k] = e
		for b in v["corps"]:
			if not BODIES[b].engines.has(k):
				BODIES[b].engines.append(k)
	for v in bloc.get("technologies", []):
		var t := Tech.new()
		t.key = v["key"]; t.name = v["name"]; t.year = int(v["year"]); t.cost = v["cost"]; t.kind = v["kind"]
		t.desc = String(v["desc"])
		t.complet = true
		t.effets = v.get("effets", {}).duplicate()
		t.corps = v.get("corps", []).duplicate()
		TECHS.append(t)
		TECH[t.key] = t
		if v.has("cout_option"):
			OPTION_COST[t.key] = float(v["cout_option"])


## 0.15a3 : cette carrosserie accepte-t-elle cette option ? (Le hayon ne se pose pas sur un coupé.)
static func option_convient(corps: String, option: String) -> bool:
	return not TECH.has(option) or TECH[option].corps.is_empty() or TECH[option].corps.has(corps)


## La chronique telle que le moteur la lit : [premier trimestre, dernier, effets, message, clé, décor, dernier du décor, titre].
static func _chroniques(l: Array) -> Array:
	var out := []
	for h in l:
		var fin := qidx(int(h["fin"][0]), int(h["fin"][1]))
		var fin_decor := fin
		if h.has("decor_fin"):
			fin_decor = qidx(int(h["decor_fin"][0]), int(h["decor_fin"][1]))
		out.append([qidx(int(h["debut"][0]), int(h["debut"][1])), fin, h["effets"].duplicate(), h["message"],
				h["cle"], h.get("decor", ""), fin_decor, h.get("titre", "")])
	return out
