# Scénarios déterministes de référence : rejoue ceux du moteur Python et compare les traces.
# Portage de scenarios.py (version Python 0.4). Voir docs/MOTEUR.md, section 10.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const C = preload("res://moteur/commandes.gd")

const FICHIER := "res://reference/scenarios.json"
const ATTENDUS := "res://reference/attendus/%s.json"
const ABS_TOL := 0.01          # un centime...
const REL_TOL := 1e-9          # ... ou un milliardième de la valeur


## État observable des entreprises à la fin d'un trimestre.
static func snapshot(world: T.World) -> Dictionary:
	var companies := []
	for c in world.companies:
		var techs := []
		for t in D.TECHS:
			if c.techs.has(t.key):
				techs.append(t.key)
		var models := []
		for i in c.models.size():
			var m: T.Model = c.models[i]
			var state := "retire" if m.retired else ("etude" if m.dev_left else "vente")
			models.append([i, m.name, state, m.price, m.last.get("sold", 0) if m.active() else 0, m.stock, m.sold_total])
		companies.append({
			"name": c.name, "bankrupt": c.bankrupt,
			"cash": c.cash, "debt": c.debt, "value": c.value(),
			"capacity": c.capacity,
			"revenue": c.last.get("revenue", 0.0), "units": int(c.last.get("units", 0)),
			"profit": c.last.get("profit", 0.0), "flow": c.last.get("flow", 0.0),
			"reputation": c.reputation, "awareness": c.awareness, "image": c.image,
			"dealers": E.dealer_keys(c), "techs": techs, "research": c.research,
			"models": models,
		})
		if world.offres_actives():
			companies[-1]["offres"] = {"contrats": c.contrats.map(func(k): return [k["body"], int(k["qte"]), int(k["livre"]), k["prix"], int(k["fin_t"])]),
					"prets": c.prets.map(func(p): return [p["capital"], p["restant"], int(p["reste"])]),
					"outillage": c.outillage, "outillage_n": c.outillage_n, "outillage_cap": c.outillage_cap}
		if world.coups_actifs():
			companies[-1]["coups"] = {"frais": c.last.get("coups", 0.0), "securite": c.securite, "sabotage_t": c.sabotage_t,
					"espions": c.espions.keys(), "avancement": c.rd_progress.duplicate()}
		if world.reseau_actif():
			var halls := []
			for k in E.dealer_keys(c):
				var h: Dictionary = c.halls.get(k, {})
				halls.append([k, int(h.get("places", 0)), bool(h.get("auto", true)), h.get("vitrine", []).duplicate(), float(h.get("remise", 0.0))])
				if world.apres_vente_actif():
					halls[-1].append_array([bool(h.get("atelier", false)), String(h.get("tarif", "normal"))])
			companies[-1]["reseau"] = halls
			if world.apres_vente_actif():
				companies[-1]["apres_vente"] = {"parc": D.psum(c.parc.values()), "recette": c.last.get("av_recette", 0.0), "couts": c.last.get("av_couts", 0.0)}
		if world.regles != "0.6":
			var lots := []
			for k in E.dealer_keys(c):
				lots.append(c.lots.get(k, ""))
			companies[-1]["lots"] = lots
	return {"t": world.t, "date": world.date(), "companies": companies}


static func load_scenarios() -> Array:
	var doc: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(FICHIER))
	var out := []
	for defn in doc["scenarios"]:
		var d: Dictionary = defn.duplicate(true)
		var orders = d.get("ordres")
		if typeof(orders) == TYPE_STRING:
			d["ordres"] = doc[orders.substr(1)].duplicate(true)
		# ordres propres à un scénario, ajoutés à la liste commune (les autres scénarios n'en sont pas changés)
		for extra in d.get("ordres_plus", []):
			d["ordres"].append(extra.duplicate(true))
		out.append(d)
	return out


## Joue un scénario et renvoie sa trace : réponses aux ordres et état à chaque fin de trimestre.
## `step` (facultatif) est appelé après chaque trimestre avec la trace en cours.
static func run_scenario(defn: Dictionary) -> Dictionary:
	D.charger()
	var end := int(defn.get("fin", D.END_YEAR))
	var orders: Array = defn.get("ordres", [])
	var player = null
	var world: T.World
	var regles: String = defn.get("regles", "0.6")
	if defn.has("strategie"):
		var strat = defn["strategie"]
		world = IA.new_world(0, strat == null, strat, true, end, true, regles)
	else:
		world = IA.new_world(0, false, null, true, end, defn.get("concurrent", true), regles)
		player = T.Company.new(defn["joueur"], false)
		world.companies.insert(0, player)
	var answers := []
	var quarters := []
	while world.t < world.end_t:
		for order in orders:
			if int(order["t"]) == world.t:
				var args: Dictionary = order.duplicate(true)
				args.erase("t")
				var result := C.execute(world, player, args)
				answers.append({"t": world.t, "cmd": args["cmd"], "ok": result["ok"], "message": result["message"]})
		# règles 0.8 : le joueur scripté accepte ou décline toutes ses offres (« offres » : "accepter" / "refuser")
		if player != null and defn.has("offres"):
			for o in world.offres.filter(func(x): return x["company"] == player.name):
				var cmd: String = "offer_accept" if defn["offres"] == "accepter" else "offer_decline"
				var result := C.execute(world, player, {"cmd": cmd, "offer": o["id"]})
				answers.append({"t": world.t, "cmd": cmd, "ok": result["ok"], "message": result["message"]})
		C.advance(world)
		world.news.clear()
		quarters.append(snapshot(world))
	return {"scenario": defn["nom"], "reponses": answers, "trimestres": quarters}


## Écarts entre deux traces : nombres à la tolérance, tout le reste à l'identique.
static func differences(expected, actual, path: String = "", out: Array = [], limit: int = 12) -> Array:
	if out.size() >= limit:
		return out
	var te := typeof(expected)
	var ta := typeof(actual)
	var num_e := te == TYPE_INT or te == TYPE_FLOAT
	var num_a := ta == TYPE_INT or ta == TYPE_FLOAT
	if te == TYPE_DICTIONARY and ta == TYPE_DICTIONARY:
		var keys: Array = expected.keys()
		for k in actual.keys():
			if not keys.has(k):
				keys.append(k)
		for k in keys:
			if k == "message":
				continue
			if not expected.has(k) or not actual.has(k):
				out.append("%s/%s : présent d'un seul côté" % [path, k])
			else:
				differences(expected[k], actual[k], "%s/%s" % [path, k], out, limit)
	elif te == TYPE_ARRAY and ta == TYPE_ARRAY:
		if expected.size() != actual.size():
			out.append("%s : %d éléments attendus, %d obtenus" % [path, expected.size(), actual.size()])
		for i in mini(expected.size(), actual.size()):
			differences(expected[i], actual[i], "%s[%d]" % [path, i], out, limit)
	elif num_e or num_a:
		if not (num_e and num_a) or absf(expected - actual) > maxf(ABS_TOL, REL_TOL * absf(expected)):
			out.append("%s : attendu %s, obtenu %s" % [path, str(expected), str(actual)])
	elif expected != actual:
		out.append("%s : attendu %s, obtenu %s" % [path, str(expected), str(actual)])
	return out


## Première fin de trimestre où les deux traces divergent (-1 si aucune).
static func first_divergence(expected: Dictionary, actual: Dictionary) -> int:
	var qe: Array = expected["trimestres"]
	var qa: Array = actual["trimestres"]
	for i in mini(qe.size(), qa.size()):
		if not differences(qe[i], qa[i], "", [], 1).is_empty():
			return i
	return -1 if qe.size() == qa.size() else mini(qe.size(), qa.size())


static func load_reference(name: String) -> Dictionary:
	return JSON.parse_string(FileAccess.get_file_as_string(ATTENDUS % name))
