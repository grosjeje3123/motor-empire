# Sauvegarde et reprise d'une partie au format JSON, structuré et versionné.
# Même structure que savegame.py (format 1), à une différence près : l'état du
# générateur aléatoire est celui de Godot (une sauvegarde Python ne se reprend
# donc pas telle quelle en mode aléatoire). Voir docs/MOTEUR.md, section 9.
extends RefCounted

const D = preload("res://moteur/D.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Ex = preload("res://moteur/export.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")

const FORMAT := "motor-empire-sauvegarde"
const VERSION := 1

const MODEL_FIELDS := ["name", "price", "launch_t", "dev_left", "retired", "auto_prod", "target", "stock", "stock_value",
		"dev_cost", "book", "cum_prod", "q_on_sale", "q_mature", "q_style", "generation", "base_name",
		"versions", "sold_total", "revenue_total", "cost_total", "last"]
const COMPANY_FIELDS := ["name", "is_ai", "bias", "cash", "debt", "capacity", "pending_capacity", "factory_book",
		"dealer_book", "tax_loss", "research", "rd_progress", "rd_budget", "ad_budget", "reputation",
		"awareness", "image", "bankrupt", "over_limit", "last", "spend", "revenue_hist", "pretax_hist",
		"profit_hist", "flow_hist", "units_hist", "ai_mem"]
const WORLD_FIELDS := ["seed", "deterministic", "end_t", "t", "news", "fuel", "demand", "eco_mult", "steel", "strike",
		"steel_until", "market", "closed"]
# champs entiers : le JSON les relit en décimaux
const INT_FIELDS := ["launch_t", "dev_left", "target", "stock", "cum_prod", "q_on_sale", "q_mature", "q_style",
		"generation", "sold_total", "capacity", "pending_capacity", "over_limit", "seed", "end_t", "t", "steel_until"]


static func _model_to_dict(comp: T.Company, m: T.Model) -> Dictionary:
	var d := {}
	for k in MODEL_FIELDS:
		d[k] = m.get(k)
	d["spec"] = m.spec.recipe()
	d["replaces"] = comp.models.find(m.replaces) if m.replaces != null else null
	if m.serie_t >= 0:
		d["serie_t"] = m.serie_t
	if not m.salon.is_empty():
		d["salon"] = m.salon.duplicate()
	if m.pending:
		var p: Dictionary = m.pending.duplicate()
		p["spec"] = m.pending["spec"].recipe()
		d["pending"] = p
	else:
		d["pending"] = null
	return d


static func world_to_dict(world: T.World, extra: Dictionary = {}) -> Dictionary:
	var companies := []
	for c in world.companies:
		var d := {}
		for k in COMPANY_FIELDS:
			d[k] = c.get(k)
		d["dealers"] = E.dealer_keys(c)
		d["lots"] = c.lots.duplicate()
		if not c.annexes.is_empty():
			d["annexes"] = c.annexes.duplicate(true)
		if not c.rachats.is_empty():
			d["rachats"] = c.rachats.duplicate(true)
		if not c.livre_lots.is_empty():
			d["livre_lots"] = c.livre_lots.duplicate()
		if not c.campagnes.is_empty():
			d["campagnes"] = c.campagnes.duplicate(true)
		if not c.labos.is_empty():
			d["labos"] = c.labos.duplicate(true)
		if c.enveloppe_t > -99:
			d["enveloppe_t"] = c.enveloppe_t
			d["faveur_t"] = c.faveur_t
		d["cost_mult"] = c.cost_mult
		d["contrats"] = c.contrats.duplicate(true)
		d["prets"] = c.prets.duplicate(true)
		d["outillage"] = c.outillage
		d["outillage_n"] = c.outillage_n
		d["outillage_cap"] = c.outillage_cap
		d["greve_t"] = c.greve_t
		d["chantier_t"] = c.chantier_t
		d["chantier_part"] = c.chantier_part
		d["offres_mem"] = c.offres_mem.duplicate(true)
		d["coups_mem"] = c.coups_mem.duplicate(true)
		d["securite"] = c.securite
		d["sabotage_t"] = c.sabotage_t
		d["sabotage_part"] = c.sabotage_part
		if c.delai_faillite != 4:
			d["delai_faillite"] = c.delai_faillite
		if c.sauvetage_t >= 0:
			d["sauvetage_t"] = c.sauvetage_t
		if not c.ateliers.is_empty():
			d["ateliers"] = c.ateliers.duplicate()
		if c.agrandissements > 0:
			d["agrandissements"] = c.agrandissements
		if c.faillite_t >= 0:
			d["faillite_t"] = c.faillite_t
		if c.dividendes > 0.0:
			d["dividendes"] = c.dividendes
		if c.industrie != "":
			d["industrie"] = c.industrie
			d["industrie_reste"] = c.industrie_reste
		if world.chaine:                             # 0.15a5 : l'usine
			d["usine"] = {"equipes": c.equipes.duplicate(), "machines": c.machines.duplicate(), "cadence": c.cadence,
					"parc_plus": c.parc_plus, "lisser": c.lisser, "sites": c.sites.duplicate(true)}
			if not c.export.is_empty():
				d["export"] = c.export.duplicate(true)
			if not c.carrefours.is_empty():
				d["carrefours"] = c.carrefours.duplicate()
			d["endurance"] = c.endurance             # 0.18a3
			if c.stand_t >= 0:
				d["stand_t"] = c.stand_t             # 0.18a4
			d["recherche_hist"] = c.recherche_hist.duplicate()
			if not c.crises.is_empty():
				d["crises"] = c.crises.duplicate(true)
		d["espions"] = c.espions.duplicate(true)
		d["halls"] = c.halls.duplicate(true)
		d["parc"] = c.parc.duplicate()
		var techs := []
		for t in D.TECHS:
			if c.techs.has(t.key):
				techs.append(t.key)
		d["techs"] = techs
		var models := []
		for m in c.models:
			models.append(_model_to_dict(c, m))
		d["models"] = models
		companies.append(d)
	var state := {}
	for k in WORLD_FIELDS:
		state[k] = world.get(k)
	state["rng"] = {"godot": true, "seed": str(world.rng.seed), "state": str(world.rng.state)}
	state["journal"] = world.journal.duplicate(true)
	var patents := {}
	for k in world.patents:
		patents[k] = {"holder": world.companies.find(world.patents[k]["holder"]), "t": world.patents[k]["t"]}
	state["patents"] = patents
	state["companies"] = companies
	state["regles"] = world.regles
	state["offres"] = world.offres.duplicate(true)
	state["offre_seq"] = world.offre_seq
	if world.chaine:
		state["chaine"] = true
	if not world.salon.is_empty():
		state["salon"] = world.salon.duplicate(true)
	if world.ville != "":
		state["ville"] = world.ville
	if not world.rases.is_empty():
		state["rases"] = world.rases.duplicate()
	if world.visage != "":
		state["visage"] = world.visage
		state["clienteles"] = world.clienteles.duplicate(true)
	if not world.poids.is_empty():
		state["poids"] = world.poids.duplicate(true)
	return {"format": FORMAT, "version": VERSION, "jeu": D.RAW["version_donnees"], "monde": state, "interface": extra}


static func _set_fields(obj: Object, src: Dictionary, fields: Array) -> void:
	for k in fields:
		var v = src[k]
		if INT_FIELDS.has(k) and typeof(v) == TYPE_FLOAT:
			v = int(v)
		elif typeof(v) == TYPE_DICTIONARY or typeof(v) == TYPE_ARRAY:
			v = v.duplicate(true)
		obj.set(k, v)


## Contrôle la forme d'une sauvegarde avant de la reconstruire : renvoie "" ou ce qui manque. Une sauvegarde
## tronquée ou retouchée à la main est refusée proprement au lieu de provoquer une erreur de script.
static func _defaut(doc: Dictionary) -> String:
	if typeof(doc.get("monde")) != TYPE_DICTIONARY:
		return "monde absent"
	var st: Dictionary = doc["monde"]
	for k in ["seed", "deterministic", "journal", "companies", "patents"]:
		if not st.has(k):
			return "« %s » absent" % k
	for k in WORLD_FIELDS:
		if not st.has(k):
			return "« %s » absent" % k
	if typeof(st["companies"]) != TYPE_ARRAY or st["companies"].is_empty() or typeof(st["journal"]) != TYPE_ARRAY \
			or typeof(st["patents"]) != TYPE_DICTIONARY:
		return "entreprises, journal ou brevets mal formés"
	var n: int = st["companies"].size()
	var noms := {}
	for cd in st["companies"]:
		if typeof(cd) != TYPE_DICTIONARY:
			return "entreprise mal formée"
		for k in ["name", "dealers", "techs", "models"]:
			if not cd.has(k):
				return "entreprise sans « %s »" % k
		for k in COMPANY_FIELDS:
			if not cd.has(k):
				return "entreprise sans « %s »" % k
		if typeof(cd["models"]) != TYPE_ARRAY or typeof(cd["dealers"]) != TYPE_ARRAY or typeof(cd["techs"]) != TYPE_ARRAY:
			return "entreprise mal formée"
		noms[cd["name"]] = true
		var nm: int = cd["models"].size()
		for md in cd["models"]:
			if typeof(md) != TYPE_DICTIONARY:
				return "modèle mal formé"
			for k in ["name", "spec", "price", "launch_t", "pending", "replaces"]:
				if not md.has(k):
					return "modèle sans « %s »" % k
			for k in MODEL_FIELDS:
				if not md.has(k):
					return "modèle sans « %s »" % k
			var r = md["replaces"]
			if r != null and (not (typeof(r) in [TYPE_INT, TYPE_FLOAT]) or int(r) < 0 or int(r) >= nm):
				return "modèle remplacé inconnu"
	for k in st["patents"]:
		var p = st["patents"][k]
		if typeof(p) != TYPE_DICTIONARY or not p.has("holder") or not p.has("t") \
				or not (typeof(p["holder"]) in [TYPE_INT, TYPE_FLOAT]) or int(p["holder"]) < 0 or int(p["holder"]) >= n:
			return "brevet au détenteur inconnu"
	var offres = st.get("offres", [])
	if typeof(offres) != TYPE_ARRAY:
		return "offres mal formées"
	for o in offres:
		if typeof(o) != TYPE_DICTIONARY or not o.has("id") or not o.has("type") or not o.has("expire") or not noms.has(o.get("company")):
			return "offre mal formée"
		# 0.8a10 : les champs que lisent la carte et l'acceptation, type par type
		if not CHAMPS_OFFRE.has(o["type"]):
			return "offre de type inconnu"
		for k in CHAMPS_OFFRE[o["type"]]:
			if not o.has(k):
				return "offre « %s » sans « %s »" % [o["type"], k]
	var joueur = doc.get("interface", {}).get("joueur", 0) if typeof(doc.get("interface", {})) == TYPE_DICTIONARY else 0
	if not (typeof(joueur) in [TYPE_INT, TYPE_FLOAT]) or int(joueur) < 0 or int(joueur) >= n:
		return "joueur inconnu"
	return ""


## Champs indispensables de chaque type d'offre (ceux que lisent la carte, les chiffres et l'acceptation).
const CHAMPS_OFFRE := {
	"flotte": ["client", "body", "qte", "prix", "delai"],
	"pret": ["places", "montant", "taux", "echeances"],
	"outillage": ["gain", "cout"],
	"terrain": ["district", "lot", "prix", "prix_normal"],
	"transfert": ["tech", "prix", "rivaux"],
	"essai": ["qui", "modele", "body", "rival", "rival_modele", "rival_prix"],
	"revendication": ["prime"],
	"salon": ["cout", "notoriete"],
	"rallye": ["modele", "cout", "epreuve", "p_abandon", "p_victoire"],
	"rachat": ["de", "lots", "capacite", "prix"],
}


## Reconstruit une partie. Renvoie [monde, null] ou [null, message d'erreur].
static func world_from_dict(doc) -> Array:
	if typeof(doc) != TYPE_DICTIONARY or doc.get("format") != FORMAT:
		return [null, "Ce fichier n'est pas une sauvegarde de Motor Empire."]
	if int(doc.get("version", -1)) != VERSION:
		return [null, "Sauvegarde au format %s, ce programme lit le format %d." % [str(doc.get("version")), VERSION]]
	D.charger()
	var defaut := _defaut(doc)
	if defaut != "":
		return [null, "Sauvegarde incomplète ou abîmée (%s)." % defaut]
	var state: Dictionary = doc["monde"]
	var world := T.World.new(int(state["seed"]), state["deterministic"])
	_set_fields(world, state, WORLD_FIELDS)
	var rng = state.get("rng")
	if typeof(rng) == TYPE_DICTIONARY and rng.get("godot", false):
		world.rng.seed = int(rng["seed"])
		world.rng.state = int(rng["state"])
	world.journal = state["journal"].duplicate(true)
	world.regles = String(state.get("regles", "0.6"))   # sauvegardes antérieures à la 0.7
	world.offres = state.get("offres", []).duplicate(true)
	world.offre_seq = int(state.get("offre_seq", 0))
	world.visage = String(state.get("visage", ""))
	world.ville = String(state.get("ville", ""))
	if not D.charger_ville(world.ville):             # 0.18a1 : les terrains de cette ville-là, avant de lire qui les occupe
		return [null, "Cette partie se joue dans une ville que cette version du jeu ne connaît pas."]
	for id in (state.get("rases", []) as Array):
		if D.LOTS.has(str(id)) and not world.rases.has(str(id)):
			world.rases.append(str(id))
	world.chaine = bool(state.get("chaine", false)) and world.regles_010()
	world.salon = state["salon"].duplicate(true) if state.get("salon") is Dictionary and state["salon"].get("votes") is Array and world.chaine else {}      # 0.18a4
	world.clienteles = (state.get("clienteles", {}) as Dictionary).duplicate(true)
	world.poids = {}
	for k in (state.get("poids", {}) as Dictionary):
		world.poids[k] = Array(state["poids"][k]).map(func(x): return float(x))
	for cd in state["companies"]:
		var c := T.Company.new(cd["name"])
		_set_fields(c, cd, COMPANY_FIELDS)
		if c.last.has("wanted"):
			c.last["wanted"] = int(c.last["wanted"])
		c.dealers = cd["dealers"].duplicate()
		c.lots = cd.get("lots", {}).duplicate()
		c.annexes = []
		if cd.get("annexes", []) is Array:
			for a in cd.get("annexes", []):
				if a is Dictionary and D.LOTS.has(str(a.get("lot", ""))) and D.DISTRICT.has(str(a.get("q", ""))):
					c.annexes.append({"q": str(a["q"]), "lot": str(a["lot"])})
		c.rachats = []
		if cd.get("rachats", []) is Array:
			for a in cd.get("rachats", []):
				if a is Dictionary and D.LOTS.has(str(a.get("lot", ""))) and D.LOTS[str(a["lot"])].district == str(a.get("q", "")):
					c.rachats.append({"q": str(a["q"]), "lot": str(a["lot"])})
		c.livre_lots = {}
		var ll = cd.get("livre_lots", {})
		if ll is Dictionary:
			for l in ll:
				if D.LOTS.has(str(l)):
					c.livre_lots[str(l)] = float(ll[l])
		c.enveloppe_t = int(cd.get("enveloppe_t", -99))
		c.faveur_t = int(cd.get("faveur_t", -1))
		c.labos = []
		if cd.get("labos", []) is Array:
			for l in cd.get("labos", []):
				if l is Dictionary:
					var tk := str(l.get("tech", ""))
					c.labos.append({"tech": tk if D.TECH.has(tk) else "", "budget": float(l.get("budget", 0.0))})
		c.campagnes = []
		if cd.get("campagnes", []) is Array:
			for x in cd.get("campagnes", []):
				if x is Dictionary and D.CAMPAGNES.has(str(x.get("type", ""))):
					c.campagnes.append({"type": str(x["type"]), "cible": str(x.get("cible", "")), "reste": int(x.get("reste", 1))})
		c.cost_mult = float(cd.get("cost_mult", 1.0))
		c.contrats = cd.get("contrats", []).duplicate(true)
		c.prets = cd.get("prets", []).duplicate(true)
		c.outillage = float(cd.get("outillage", 1.0))
		c.outillage_n = int(cd.get("outillage_n", 0))
		# sauvegardes antérieures à la 0.8a8 : l'outillage modernisé couvrait toute l'usine
		c.outillage_cap = int(cd.get("outillage_cap", int(cd.get("capacity", 0)) if c.outillage_n > 0 else 0))
		c.greve_t = int(cd.get("greve_t", -1))
		c.chantier_t = int(cd.get("chantier_t", -1))
		c.chantier_part = float(cd.get("chantier_part", 0.0))
		c.offres_mem = cd.get("offres_mem", {}).duplicate(true)
		c.coups_mem = cd.get("coups_mem", {}).duplicate(true) if cd.get("coups_mem", {}) is Dictionary else {}
		c.securite = bool(cd.get("securite", false))
		c.sabotage_t = int(cd.get("sabotage_t", -1))
		c.sabotage_part = float(cd.get("sabotage_part", 0.0))
		c.delai_faillite = clampi(int(cd.get("delai_faillite", 4)), 1, 12)
		c.sauvetage_t = int(cd.get("sauvetage_t", -1))
		c.faillite_t = int(cd.get("faillite_t", -1))
		c.dividendes = float(cd.get("dividendes", 0.0))
		c.industrie = String(cd.get("industrie", "")) if String(cd.get("industrie", "")) in ["moderne", "seconde"] else ""
		c.industrie_reste = clampi(int(cd.get("industrie_reste", 0)), 0, 12)
		if world.chaine and cd.get("usine") is Dictionary:
			_lire_usine(c, cd["usine"])
		c.export = {}
		c.gamme = int(D.REGLES_010.get("gamme", 0)) if world.chaine and not c.is_ai else 0
		if world.chaine and cd.get("export") is Dictionary:
			for k in cd["export"]:
				var ag = cd["export"][k]
				if not Ex.un_pays(String(k)).is_empty() and ag is Dictionary:
					c.export[String(k)] = {"t": int(ag.get("t", 0)), "noto": clampf(float(ag.get("noto", 0.2)), 0.0, 1.0), "vendues": int(ag.get("vendues", 0)), "marge": float(ag.get("marge", 0.0))}
		c.crises = []                                # 0.18a3
		c.endurance = clampi(int(cd["endurance"]), 0, 2) if typeof(cd.get("endurance")) in [TYPE_INT, TYPE_FLOAT] else 1
		c.stand_t = int(cd["stand_t"]) if typeof(cd.get("stand_t")) in [TYPE_INT, TYPE_FLOAT] else -1      # 0.18a4
		c.recherche_hist = []
		if world.chaine:
			for x in cd["recherche_hist"] if cd.get("recherche_hist") is Array else []:
				if typeof(x) in [TYPE_INT, TYPE_FLOAT] and c.recherche_hist.size() < 12:
					c.recherche_hist.append(float(x))
			for x in cd["crises"] if cd.get("crises") is Array else []:
				if x is Dictionary and x.get("type") in ["vice", "scandale"] and typeof(x.get("t")) in [TYPE_INT, TYPE_FLOAT]:
					var cr := {"type": String(x["type"]), "t": int(x["t"])}
					if x["type"] == "vice":
						cr["modele"] = str(x.get("modele", ""))
						cr["corps"] = str(x.get("corps", "berline"))
					if typeof(x.get("su")) in [TYPE_INT, TYPE_FLOAT]:
						cr["su"] = int(x["su"])
					if typeof(x.get("part")) in [TYPE_INT, TYPE_FLOAT]:      # 0.18a5
						cr["part"] = float(x["part"])
					for k in ["agent", "vers", "profite"]:
						if x.has(k):
							cr[k] = str(x[k])
					c.crises.append(cr)
		c.carrefours = {}
		if world.chaine and cd.get("carrefours") is Dictionary:
			for k in cd["carrefours"]:
				if not Cf.option(String(k), String(cd["carrefours"][k])).is_empty():
					c.carrefours[String(k)] = String(cd["carrefours"][k])
		Cf.recalculer(world, c)
		c.agrandissements = clampi(int(cd.get("agrandissements", 0)) if typeof(cd.get("agrandissements", 0)) in [TYPE_INT, TYPE_FLOAT] else 0, 0, 99)
		c.ateliers = []
		var at_lus = cd.get("ateliers", [])
		if at_lus is Array:
			for k in at_lus:
				if D.REGLES_010.get("ateliers", {}).has(String(k)) and not c.ateliers.has(String(k)):
					c.ateliers.append(String(k))
		c.espions = cd.get("espions", {}).duplicate(true) if cd.get("espions", {}) is Dictionary else {}
		c.halls = {}
		if cd.get("halls") is Dictionary:
			for hk in cd["halls"]:
				var h = cd["halls"][hk]
				if h is Dictionary and D.DISTRICT.has(hk) and h.get("vitrine", []) is Array:
					var noms := []
					for nom in h["vitrine"]:
						noms.append(String(nom))
					c.halls[hk] = {"places": clampi(int(h.get("places", 2)), 1, 9), "auto": bool(h.get("auto", true)), "vitrine": noms,
							"remise": clampf(float(h.get("remise", 0.0)), 0.0, 0.5)}
					if h.has("atelier"):            # règles 0.9c
						var tf := String(h.get("tarif", "normal"))
						c.halls[hk]["atelier"] = bool(h["atelier"])
						c.halls[hk]["tarif"] = tf if D.TARIFS_ATELIER.has(tf) else "normal"
						c.halls[hk]["atelier_t"] = int(h.get("atelier_t", -1))
						c.halls[hk]["atelier_prix"] = maxf(0.0, float(h.get("atelier_prix", 0.0)))
		c.parc = {}
		if cd.get("parc") is Dictionary:
			for pk in cd["parc"]:
				if D.DISTRICT.has(pk):
					c.parc[pk] = maxf(0.0, float(cd["parc"][pk]))
		c.techs = cd["techs"].duplicate()
		for md in cd["models"]:
			var m := T.Model.new(md["name"], E.spec_from(md["spec"]), md["price"], int(md["launch_t"]))
			_set_fields(m, md, MODEL_FIELDS)
			m.serie_t = int(md.get("serie_t", -1))
			var sa = md.get("salon")
			if sa is Array and sa.size() == 4:
				m.salon = [int(sa[0]), int(sa[1]), clampf(float(sa[2]), -1.0, 1.0), str(sa[3])]
			if md["pending"] != null:
				var p: Dictionary = md["pending"].duplicate(true)
				p["spec"] = E.spec_from(md["pending"]["spec"])
				p["left"] = int(p["left"])
				m.pending = p
			for v in m.versions:
				v["t"] = int(v["t"])
				v["sold0"] = int(v["sold0"])
			if m.last.has("prod"):
				m.last["prod"] = int(m.last["prod"])
			if m.last.has("sold"):
				m.last["sold"] = int(m.last["sold"])
			if m.last.has("missed"):
				m.last["missed"] = int(m.last["missed"])
			c.models.append(m)
		for i in c.models.size():
			var r = cd["models"][i]["replaces"]
			c.models[i].replaces = c.models[int(r)] if r != null else null
		for k in ["tight", "slack", "model_t", "dealer_t", "pipeline_i", "alliance_t", "distance", "percees", "percee_places", "tele"]:
			if c.ai_mem.has(k):
				c.ai_mem[k] = int(c.ai_mem[k])
		world.companies.append(c)
	for k in state["patents"]:
		var p: Dictionary = state["patents"][k]
		world.patents[k] = {"holder": world.companies[int(p["holder"])], "t": int(p["t"])}
	# devis d'outillage d'avant la 0.8a10 : il ne disait pas combien de places il couvrait. On l'arrête à la capacité
	# de l'usine au moment de la reprise, pour qu'un agrandissement ultérieur ne soit pas modernisé au même prix.
	for o in world.offres:
		if o is Dictionary and o.get("type", "") == "outillage" and not o.has("places"):
			for c in world.companies:
				if c.name == o.get("company", ""):
					o["places"] = c.capacity

	Cf.actualiser(world)                # 0.16a1 : la part de chacun en ville demande que tous soient relus
	return [world, null]


static func save(world: T.World, path: String, extra: Dictionary = {}) -> String:
	return ecrire(texte(world, extra), path)


## Le texte d'une sauvegarde (0.10a18 : séparé de l'écriture, que la sauvegarde automatique fait en tâche de fond).
static func texte(world: T.World, extra: Dictionary = {}) -> String:
	return JSON.stringify(world_to_dict(world, extra), "", false, true)


## Écrit un texte de sauvegarde. Ne touche pas au monde : peut tourner hors du fil principal.
static func ecrire(texte: String, path: String) -> String:
	# on écrit à côté, on relit, puis on remplace : une écriture interrompue ne détruit pas la partie précédente,
	# qui reste de toute façon dans le fichier « .bak »
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return "Impossible d'écrire %s." % path
	f.store_string(texte)
	f.close()
	if FileAccess.get_file_as_string(tmp) != texte:
		DirAccess.remove_absolute(tmp)
		return "La sauvegarde n'a pas pu être écrite entièrement : l'ancienne est conservée."
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(path + ".bak")
		DirAccess.rename_absolute(path, path + ".bak")
	if DirAccess.rename_absolute(tmp, path) != OK:
		# 0.8a10 : on remet l'ancienne sauvegarde à sa place plutôt que de laisser le joueur sans fichier
		if not FileAccess.file_exists(path) and FileAccess.file_exists(path + ".bak"):
			DirAccess.copy_absolute(path + ".bak", path)
		return "Impossible de remplacer %s : l'ancienne sauvegarde est conservée." % path
	return ""


## Renvoie [monde, null, interface, remarque] ou [null, message d'erreur, {}, ""]. Si la sauvegarde est absente,
## illisible ou abîmée et que la précédente (« .bak ») est bonne, c'est elle qui est reprise, avec une remarque.
static func load(path: String) -> Array:
	var r := _lire(path)
	if r[0] != null:
		return r
	var r_bak := _lire(path + ".bak")
	if r_bak[0] != null:
		r_bak[3] = "%s La sauvegarde précédente a été reprise à la place." % r[1]
		return r_bak
	return r


static func _lire(path: String) -> Array:
	if not FileAccess.file_exists(path):
		return [null, "Aucune sauvegarde trouvée.", {}, ""]
	var doc = JSON.parse_string(FileAccess.get_file_as_string(path))
	if doc == null:
		return [null, "Sauvegarde illisible.", {}, ""]
	var r := world_from_dict(doc)
	return [r[0], r[1], doc.get("interface", {}) if typeof(doc) == TYPE_DICTIONARY else {}, ""]


## 0.15a5 : l'usine d'une entreprise (moteur/usine.gd), relue avec prudence.
static func _lire_usine(c: T.Company, u: Dictionary) -> void:
	var r: Dictionary = D.REGLES_010.get("chaine", {})
	var e = u.get("equipes", [])
	c.equipes = []
	if e is Array and e.size() == 5:
		var tot := 0
		for x in e:
			c.equipes.append(clampi(int(x), 0, 99))
			tot += c.equipes[-1]
		if tot != int(r.get("equipes", 20)):
			c.equipes = []
	c.machines = []
	for m in (u.get("machines", []) if u.get("machines", []) is Array else []):
		if r.get("machines", {}).has(String(m)) and not c.machines.has(String(m)):
			c.machines.append(String(m))
	c.cadence = String(u.get("cadence", "")) if r.get("cadences", {}).has(String(u.get("cadence", ""))) else ""
	c.parc_plus = clampi(int(u.get("parc_plus", 0)), 0, 9)
	c.lisser = bool(u.get("lisser", false))
	c.sites = []
	for s in (u.get("sites", []) if u.get("sites", []) is Array else []):
		if s is Dictionary and r.get("sites", {}).has(String(s.get("site", ""))):
			var x := {"site": String(s["site"]), "places": clampi(int(s.get("places", 0)), 0, 5000), "reste": clampi(int(s.get("reste", 0)), 0, 20),
					"corps": String(s.get("corps", "")) if D.BODIES.has(String(s.get("corps", ""))) else "", "part": float(s.get("part", 1.0))}
			if s.get("ia", false):
				x["ia"] = true
			c.sites.append(x)
