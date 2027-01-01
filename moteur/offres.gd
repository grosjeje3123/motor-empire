# Règles 0.8 : offres ponctuelles faites aux entreprises (joueur et concurrents, mêmes règles), d'après leur
# situation réelle. Sept familles, une par personnage ou presque :
#   « flotte »        : commande ferme d'une commune ou d'une entreprise (quantité, prix, délai, pénalité plafonnée) ;
#   « pret »          : agrandissement de l'usine financé par la banque (prêt à taux et échéancier connus) ;
#   « outillage »     : modernisation de l'outillage (dépense contre un coût de revient plus bas sur l'usine du moment) ;
#   « terrain »       : terrain cédé par la ville à prix réduit, pour une concession ;
#   « transfert »     : savoir-faire acheté sur la technologie en cours de recherche ;
#   « essai »         : match de presse entre une voiture de l'entreprise et celle d'un concurrent ;
#   « revendication » : prime demandée par le personnel, avec un risque de grève en cas de refus.
# Au plus une offre en attente par entreprise ; elle se répond dans les deux fenêtres de décision qui suivent,
# sinon elle expire. Une offre ne crée jamais d'argent : tout se paie (production, intérêts, investissement).
# Les livraisons et les échéances sont dans moteur.gd (deliver_fleets, loan_payments) ; la décision des IA
# est dans ia.gd (answer_offers).
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Fmt = preload("res://moteur/fmt.gd")

## Clients possibles d'une commande de flotte, par carrosserie (tirés au sort ; la commune passe par le maire).
const CLIENTS := {
	"utilitaire": ["la commune", "la commune", "une coopérative agricole"],
	"berline": ["une compagnie d'assurances", "une entreprise de la région", "les taxis de la ville"],
	"break": ["une entreprise de la région", "une coopérative agricole", "un réseau de représentants de commerce"],
}


## Règles 0.10 : les commandes des institutions, sur cahier des charges (notes minimales de la voiture, au même barème
## que les acheteurs). Mieux payées, plus grandes, et la réputation y gagne quand elles sont honorées.
const INSTITUTIONS := {
	"utilitaire": [["les PTT", {"fiab": 80, "eco": 50}]],
	"berline": [["la gendarmerie", {"perf": 55, "fiab": 75}], ["la préfecture", {"confort": 70, "prestige": 60}],
			["les taxis de la ville", {"confort": 50, "eco": 55}]],
	"break": [["Électricité de France", {"fiab": 78, "utilite": 75}]],
}
const NOTES := {"fiab": "fiabilité", "eco": "économie", "confort": "confort", "perf": "performances", "prestige": "prestige", "utilite": "utilité"}


## Ce qui manque à un modèle pour tenir un cahier des charges : [[note, exigée, la sienne], ...] (vide : conforme).
static func ecarts_cahier(world: T.World, c: T.Company, m: T.Model, exigences: Dictionary) -> Array:
	var s := E.scores(m.spec, c, world, m.q_mature)
	var out := []
	for k in exigences:
		if float(s[k]) < float(exigences[k]):
			out.append([k, int(exigences[k]), int(s[k])])
	return out


## « fiabilité 80, économie 50 »
static func texte_cahier(exigences: Dictionary) -> String:
	var l := []
	for k in exigences:
		l.append("%s %d" % [NOTES.get(k, k), int(exigences[k])])
	return ", ".join(l)


static func pendantes(world: T.World, comp: T.Company) -> Array:
	return world.offres.filter(func(o): return o["company"] == comp.name)


static func trouver(world: T.World, comp: T.Company, id) -> Dictionary:
	for o in world.offres:
		if o["company"] == comp.name and int(o["id"]) == int(id):
			return o
	return {}


## Tirage propre à l'entreprise et au trimestre : il ne consomme pas le hasard du monde (les autres tirages,
## et donc les parties sans offres, ne changent pas).
static func _tirage(world: T.World, comp: T.Company) -> RandomNumberGenerator:
	var r := RandomNumberGenerator.new()
	r.seed = hash([world.seed, world.t, comp.name, "offres"])
	return r


## Fin de trimestre : les offres sans réponse expirent, puis chaque entreprise peut recevoir une offre.
static func fin_de_trimestre(world: T.World) -> void:
	if not world.offres_actives():
		return
	for o in world.offres.duplicate():
		var c = _entreprise(world, o["company"])
		if c == null or c.bankrupt or int(o["expire"]) < world.t:
			world.offres.erase(o)
			if c != null and not c.bankrupt and o["type"] == "flotte":
				_transmettre(world, o, c)
			if c != null and not c.bankrupt and o["type"] == "revendication":
				_greve(world, c, o)
			if c != null and not c.is_ai and not c.bankrupt:
				world.news.append("Sans réponse de votre part, l'offre a expiré : %s%s" % [resume(o),
						(" %s se tourne vers %s." % [_maj(o["client"]), o["transmise_a"]]) if o.has("transmise_a") else ""])
	if world.t > world.end_t - 2:
		return          # il faut deux trimestres pour répondre : rien de nouveau au dernier trimestre
	if world.regles_010():
		_rachats(world)
	for c in world.active():
		var o := _proposer(world, c)
		var util: float = c.last.get("util", 0.0)
		c.offres_mem["util_1"] = util
		if o.is_empty():
			continue
		world.offre_seq += 1
		o["id"] = world.offre_seq
		o["company"] = c.name
		o["t"] = world.t
		o["expire"] = world.t + 1
		world.offres.append(o)
		c.offres_mem["_"] = world.t
		c.offres_mem[o["type"]] = world.t
		if world.variete_active():           # règles 0.9d : ce qu'on a déjà vu revient moins vite et moins souvent
			c.offres_mem["n_" + o["type"]] = int(c.offres_mem.get("n_" + o["type"], 0)) + 1
		if not c.is_ai:
			world.news.append("Offre à étudier : %s" % resume(o))


## Règles 0.10 : le trimestre qui suit la faillite d'un concurrent, l'avocat propose au joueur de racheter son réseau
## (les terrains de concession encore libres) et une part de son usine, à prix de liquidation.
static func _rachats(world: T.World) -> void:
	var j = _joueur(world)
	if j == null or j.bankrupt or j.capacity <= 0:
		return
	for b in world.companies:
		if b == j or not b.bankrupt or b.faillite_t != world.t - 1:
			continue
		var o := _rachat(world, j, b)
		if o.is_empty():
			continue
		world.offre_seq += 1
		o["id"] = world.offre_seq
		o["company"] = j.name
		o["t"] = world.t
		o["expire"] = world.t + 1
		world.offres.append(o)
		world.news.append("Offre à étudier : %s" % resume(o))


static func _rachat(world: T.World, j: T.Company, b: T.Company) -> Dictionary:
	var p: Dictionary = D.REGLES_010["rachat"]
	var lots := []
	var valeur := 0.0
	var ids := []
	for k in b.dealers:
		if b.lots.has(k):
			ids.append([k, String(b.lots[k])])
	for a in b.annexes:
		ids.append([String(a["q"]), String(a["lot"])])
	for x in ids:
		if D.LOTS.has(x[1]) and E.lot_owner(world, x[1]) == null:
			lots.append(x)
			valeur += E.prix_terrain(world, j, x[1])
	var cap: int = int(round(b.capacity * float(p["capacite_part"]) / 10.0)) * 10
	if lots.is_empty() and cap <= 0:
		return {}
	var prix: float = round((valeur * float(p["remise"]) + cap * D.CAPEX_UNIT * float(p["capacite_prix"])) / 1000.0) * 1000.0
	return {"type": "rachat", "qui": "avocat", "de": b.name, "lots": lots, "capacite": cap, "prix": prix,
			"valeur": valeur + cap * D.CAPEX_UNIT}


## Une commande de flotte déclinée ou laissée sans réponse passe au concurrent qui vend le plus de cette
## carrosserie et peut la prendre (pas de commande en cours ni d'offre en attente, pas de dépassement de ligne) ;
## chacun ne la voit qu'une fois. Même client, même quantité, même remise, sur le prix de son modèle.
static func _transmettre(world: T.World, o: Dictionary, de: T.Company) -> void:
	var vus: Array = (o.get("de", []) as Array).duplicate()
	vus.append(de.name)
	var preneur = null
	var modele = null
	for c in world.active():
		if vus.has(c.name) or c.over_limit > 0 or not c.contrats.is_empty() or not pendantes(world, c).is_empty():
			continue
		var m = E.fleet_model(c, o["body"])
		if m != null and (modele == null or int(m.last.get("sold", 0)) > int(modele.last.get("sold", 0))):
			preneur = c
			modele = m
	if preneur == null:
		return
	# le joueur ne la reçoit que d'une IA, pendant le calcul du trimestre : ses deux trimestres commencent au suivant
	var decale := 0 if preneur.is_ai else 1
	if world.t + decale + int(o["delai"]) >= world.end_t:
		return          # même acceptée au dernier moment, elle doit pouvoir être livrée avant la fin
	var p: Dictionary = D.OFFRES["flotte"]
	var remise: float = float(o.get("remise", 0.5 * (float(p["prix_min"]) + float(p["prix_max"]))))
	var n := o.duplicate(true)
	n.erase("transmise_a")
	world.offre_seq += 1
	n["id"] = world.offre_seq
	n["company"] = preneur.name
	n["de"] = vus
	# le budget du client est celui de sa commande d'origine : le tarif du repreneur peut le baisser, jamais le monter
	var plafond: float = float(o.get("prix_ref", o["prix"]))
	n["prix_ref"] = plafond
	n["prix"] = minf(plafond, D.rnd10(modele.price * (1 - D.SALES_RATE) * remise))
	n["qui"] = "maire" if o["client"] == "la commune" else "directrice"
	n["t"] = world.t + decale
	n["expire"] = world.t + 1 + decale
	world.offres.append(n)
	preneur.offres_mem["_"] = world.t + decale
	preneur.offres_mem["flotte"] = world.t + decale
	o["transmise_a"] = preneur.name
	if not preneur.is_ai:
		world.news.append("Offre à étudier : %s (%s n'a pas donné suite.)" % [resume(n), de.name])


static func _joueur(world: T.World):
	for c in world.companies:
		if not c.is_ai:
			return c
	return null


static func _entreprise(world: T.World, nom: String):
	for c in world.companies:
		if c.name == nom:
			return c
	return null


## L'offre que reçoit l'entreprise ce trimestre, ou {} : seulement si sa situation la justifie.
static func _proposer(world: T.World, c: T.Company) -> Dictionary:
	if c.capacity <= 0 or c.active_models().is_empty() or c.over_limit > 0 or not pendantes(world, c).is_empty():
		return {}
	if world.t - int(c.offres_mem.get("_", -99)) < int(D.OFFRES["pause"]):
		return {}
	var r := _tirage(world, c)
	if r.randf() >= float(D.OFFRES["chance"]):
		return {}          # tiré d'abord : les types possibles (dont la prévision des terrains) ne sont évalués qu'ensuite
	var possibles := []
	var variete := world.variete_active()
	var types := ["flotte", "pret", "outillage", "revendication", "terrain", "essai", "transfert"]
	if variete:
		types += ["salon", "rallye"]
	for type in types:
		var pause := int(D.OFFRES["pause_type"])
		if variete:
			pause *= mini(int(D.OFFRES["variete"]["pause_max"]), 1 + int(c.offres_mem.get("n_" + type, 0)))
		if world.t - int(c.offres_mem.get(type, -99)) < pause:
			continue
		var o: Dictionary = {}
		match type:
			"salon": o = _salon(world, c)
			"rallye": o = _rallye(world, c)
			"flotte": o = _flotte(world, c)
			"pret": o = _pret(world, c)
			"outillage": o = _outillage(world, c)
			"revendication": o = _revendication(world, c)
			"terrain": o = _terrain(world, c)
			"essai": o = _essai(world, c)
			"transfert": o = _transfert(world, c)
		if o.is_empty():
			continue
		if type in ["pret", "outillage", "terrain", "transfert"] and world.t + 4 >= world.end_t:
			continue          # trop tard pour qu'un investissement serve avant la fin de la partie
		if type == "revendication" and world.t + 2 >= world.end_t:
			continue          # 0.8a10 : sans réponse, la grève tomberait après la fin de la partie (expire + 1)
		possibles.append(o)
	if possibles.is_empty():
		return {}
	if variete:
		# les familles qu'on a le moins vues d'abord : poids 1 / (1 + fois déjà proposée)²
		var poids := []
		var total := 0.0
		for o in possibles:
			var n := float(c.offres_mem.get("n_" + String(o["type"]), 0))
			poids.append(1.0 / ((1.0 + n) * (1.0 + n)))
			total += poids[-1]
		var x := r.randf() * total
		for i in possibles.size():
			x -= poids[i]
			if x <= 0.0:
				return possibles[i]
		return possibles[-1]
	return possibles[r.randi() % possibles.size()]


## Gain de marge qu'apporte un surcroît de notoriété `bonus` tant qu'il dure : l'écart revient vers le niveau habituel
## d'un quart par trimestre, soit quatre trimestres pleins en tout ; plafonné par ce que l'usine peut produire.
static func gain_notoriete(world: T.World, c: T.Company, bonus: float) -> float:
	var base: Array = E.forecast(world, c)
	var garde := c.awareness
	c.awareness = minf(1.0, garde + bonus)
	var avec: Array = E.forecast(world, c)
	c.awareness = garde
	var avant := D.psum(base[0].values())
	var gain_u := D.psum(avec[0].values()) - avant
	var marge: float = avec[1] - base[1]
	var possible := clampf(float(c.capacity + c.pending_capacity) - avant, 0.0, gain_u)
	if gain_u > 0 and possible < gain_u:
		marge *= possible / gain_u
	return 4.0 * marge


## Salon de l'automobile (la directrice commerciale) : un grand stand, pour faire connaître la marque. Au printemps
## ou à l'été seulement, et tant que la marque n'est pas déjà connue de presque tous.
static func _salon(world: T.World, c: T.Company) -> Dictionary:
	var p: Dictionary = D.OFFRES["salon"]
	if not (p["trimestres"] as Array).has(float(world.t % 4)) and not (p["trimestres"] as Array).has(world.t % 4):
		return {}
	if c.awareness > float(p["plafond"]):
		return {}
	var bonus := float(p["notoriete"])
	var nouveaute := ""
	for m in c.active_models():
		if m.q_on_sale <= 4 and m.generation == 1:
			nouveaute = m.name
	if world.regles_010():                          # règles 0.10 : un prototype exposé fait aussi l'événement
		for m in c.in_dev():
			nouveaute = m.name
	if nouveaute != "":
		bonus += float(p["nouveaute"])
	return {"type": "salon", "qui": "directrice", "cout": round(float(p["stand"]) * E.wage(world.t) / 1000.0) * 1000.0,
			"notoriete": bonus, "nouveaute": nouveaute}


## Rallye (l'ingénieur en chef) : le modèle le plus performant de la gamme, face au plateau (la voiture la plus
## performante des concurrents). En fin d'année seulement.
static func _rallye(world: T.World, c: T.Company) -> Dictionary:
	var p: Dictionary = D.OFFRES["rallye"]
	if E.chronique(world, "rallye") == 0.0:          # règles 0.9e : épreuves suspendues après le drame de 1955
		return {}
	if not (p["trimestres"] as Array).has(float(world.t % 4)) and not (p["trimestres"] as Array).has(world.t % 4):
		return {}
	var choix = null
	for m in c.active_models():
		if m.q_on_sale >= 1 and (choix == null or m.spec.perf > choix.spec.perf):
			choix = m
	var plateau := -1.0
	var rival := ""
	for r in world.active():
		if r == c:
			continue
		for rm in r.active_models():
			if rm.spec.perf > plateau:
				plateau = rm.spec.perf
				rival = r.name
	if choix == null or plateau < 0:
		return {}
	var fiab: float = E.effective_fiab(choix.spec, c, choix.q_mature)
	var abandon := clampf(float(p["abandon_base"]) + (float(p["abandon_fiab"]) - fiab) / 100.0, 0.05, 0.5)
	var classe: float = 1.0 / (1.0 + exp(-(choix.spec.perf - plateau) / float(p["ecart"])))
	var epreuves: Array = p["epreuves"]
	return {"type": "rallye", "qui": "ingenieur", "modele": choix.name, "body": choix.spec.body, "rival": rival,
			"epreuve": String(epreuves[(world.t / 4) % epreuves.size()]),
			"cout": round(float(p["engagement"]) * E.wage(world.t) / 1000.0) * 1000.0,
			"p_abandon": abandon, "p_victoire": (1.0 - abandon) * classe}


## Commande de flotte : la commune pour un utilitaire, une entreprise pour une berline ou un break ; le modèle
## doit être en vente depuis deux trimestres et s'être vendu (au moins 15 voitures au dernier trimestre).
static func _flotte(world: T.World, c: T.Company) -> Dictionary:
	if not c.contrats.is_empty():
		return {}
	var p: Dictionary = D.OFFRES["flotte"]
	if world.t + int(p["delai"]) >= world.end_t:
		return {}          # même acceptée au second trimestre, la commande doit pouvoir être livrée avant la fin
	if world.regles_010():
		var inst := _institution(world, c, p)
		if not inst.is_empty():
			return inst
	var best: T.Model = null
	for m in c.active_models():
		if CLIENTS.has(m.spec.body) and m.q_on_sale >= 2 and int(m.last.get("sold", 0)) >= 15:
			if best == null or int(m.last.get("sold", 0)) > int(best.last.get("sold", 0)):
				best = m
	if best == null:
		return {}
	var r := RandomNumberGenerator.new()          # tirage propre : le client n'est pas lié au choix de la famille
	r.seed = hash([world.seed, world.t, c.name, "flotte"])
	var clients: Array = CLIENTS[best.spec.body]
	var client: String = clients[r.randi() % clients.size()]
	var qte: int = clampi(int(round(p["part"] * int(best.last["sold"]) * p["delai"] / 5.0)) * 5, int(p["mini"]), int(p["maxi"]))
	var remise: float = r.randf_range(p["prix_min"], p["prix_max"])
	var prix: float = D.rnd10(best.price * (1 - D.SALES_RATE) * remise)
	return {"type": "flotte", "qui": "maire" if client == "la commune" else "directrice", "client": client,
			"body": best.spec.body, "qte": qte, "prix": prix, "prix_ref": prix, "delai": int(p["delai"]), "remise": remise}


## Règles 0.10 : une institution lance un appel d'offres que la voiture de la marque peut tenir (une fois sur deux à peu
## près, quand c'est le cas). Le modèle qui livrerait (E.fleet_model) doit être conforme au cahier des charges.
## 0.10a18 : une administration ne lance son appel d'offres qu'à son tour, un trimestre tous les trois ans (deux
## commandes d'EDF à quelques trimestres d'écart, c'était trop) ; les tours sont répartis entre les administrations.
static func _a_son_tour(world: T.World, client: String) -> bool:
	var i := 0
	for body in INSTITUTIONS:
		for inst in INSTITUTIONS[body]:
			if inst[0] == client:
				return world.t % 12 == (i * 5) % 12
			i += 1
	return false


static func _institution(world: T.World, c: T.Company, p: Dictionary) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash([world.seed, world.t, c.name, "institution"])
	if r.randf() >= float(D.REGLES_010["institutions"]["chance"]):
		return {}
	var cands := []
	for body in INSTITUTIONS:
		var m = E.fleet_model(c, body)
		if m == null or m.q_on_sale < 2:
			continue
		for inst in INSTITUTIONS[body]:
			if _a_son_tour(world, inst[0]) and ecarts_cahier(world, c, m, inst[1]).is_empty():
				cands.append([m, inst])
	if cands.is_empty():
		return {}
	var choix: Array = cands[r.randi() % cands.size()]
	var m: T.Model = choix[0]
	var pi: Dictionary = D.REGLES_010["institutions"]
	var ventes: int = maxi(int(m.last.get("sold", 0)), 20)
	var qte: int = clampi(int(round(float(pi["part"]) * ventes * p["delai"] / 5.0)) * 5, int(pi["mini"]), int(pi["maxi"]))
	var remise: float = r.randf_range(float(pi["prix_min"]), float(pi["prix_max"]))
	var prix: float = D.rnd10(m.price * (1 - D.SALES_RATE) * remise)
	return {"type": "flotte", "qui": "directrice", "client": choix[1][0], "body": m.spec.body, "qte": qte, "prix": prix,
			"prix_ref": prix, "delai": int(p["delai"]), "remise": remise, "exigences": choix[1][1].duplicate()}


## Agrandissement financé : l'usine est pleine, des clients repartent sans voiture, et la trésorerie ne suffit pas
## à payer l'extension en gardant une marge.
static func _pret(world: T.World, c: T.Company) -> Dictionary:
	if not c.prets.is_empty() or c.pending_capacity > 0 or E.agrandissements_restants(world, c) == 0:
		return {}
	var p: Dictionary = D.OFFRES["pret"]
	var manque := 0
	var prod := 0
	for m in c.active_models():
		manque += int(m.last.get("missed", 0))
		prod += int(m.last.get("prod", 0))
	# usine (presque) pleine et des clients qui repartent sans voiture ; seuils dans donnees.json depuis la 0.8a9
	if c.last.get("util", 0.0) < float(p.get("util", 0.95)) or manque < maxi(int(p.get("manque_mini", 20)), int(float(p.get("manque_part", 0.1)) * prod)):
		return {}
	var places: int = mini(maxi(int(p["mini"]), int(D.rnd10(p["extension"] * c.capacity))), E.pas_maxi_usine(world))
	var montant: float = places * D.CAPEX_UNIT
	if c.cash >= montant + float(p.get("tresorerie", 300000)):
		return {}
	return {"type": "pret", "qui": "banquier", "places": places, "montant": montant, "taux": float(p["taux"]),
			"echeances": int(p["echeances"])}


## Modernisation de l'outillage : l'usine tourne à 85 % ou plus depuis deux trimestres, et l'entreprise peut la
## financer (trésorerie et crédit disponible).
## Le gain ne vaut que pour les places modernisées (Company.outillage_eff) : après un agrandissement, le directeur
## propose d'abord d'étendre l'outillage aux nouvelles lignes (« extension »), au prix des places non couvertes.
static func _outillage(world: T.World, c: T.Company) -> Dictionary:
	var p: Dictionary = D.OFFRES["outillage"]
	if c.last.get("util", 0.0) < float(p["util"]):
		return {}
	var o := {}
	if c.outillage_n > 0 and c.outillage_cap < 0.9 * c.capacity:
		var places: int = c.capacity - c.outillage_cap
		o = {"type": "outillage", "qui": "directeur_usine", "extension": true, "places": places, "gain": 0.0,
				"cout": maxf(10000.0, round(places * float(p["cout_place"]) * c.outillage_n * E.wage(world.t) / 5000.0) * 5000.0)}
	elif c.outillage_n < int(p["maxi"]) and float(c.offres_mem.get("util_1", 0.0)) >= float(p["util"]):
		o = {"type": "outillage", "qui": "directeur_usine", "gain": float(p["gain"]), "places": c.capacity,
				"cout": round(c.capacity * float(p["cout_place"]) * E.wage(world.t) / 10000.0) * 10000.0}
	if o.is_empty() or c.cash + maxf(0.0, c.credit_line() - c.debt) < o["cout"]:
		return {}
	return o


## Part de la capacité que le chantier d'outillage immobilise pendant le trimestre de l'acceptation : « chantier »
## pour une modernisation, au prorata des places pour une extension.
static func part_chantier(c: T.Company, o: Dictionary) -> float:
	var ch: float = float(D.OFFRES["outillage"].get("chantier", 0.0))
	if o.get("extension", false):
		return ch * minf(1.0, float(o["places"]) / maxf(1.0, float(c.capacity)))
	return ch


## Ventes qu'une usine privée d'une part `part` de sa capacité (et, si `stock_bloque` > 0, d'autant de son stock)
## manquerait au rythme du dernier trimestre, et marge correspondante : [part des ventes perdue, marge perdue].
static func ventes_manquees(c: T.Company, part: float, stock_bloque: float) -> Array:
	var marge: float = c.last.get("revenue", 0.0) - c.last.get("cogs", 0.0) - c.last.get("sales", 0.0) - c.last.get("warranty", 0.0)
	var stock := 0
	var prod := 0
	var ventes := 0
	for m in c.active_models():
		stock += m.stock
		prod += int(m.last.get("prod", 0))
		ventes += int(m.last.get("sold", 0)) + int(m.last.get("flotte", 0))
	var sortie: float = (1.0 - stock_bloque) * stock + minf(float(prod), (1.0 - part) * c.capacity)
	var part_perdue: float = clampf(1.0 - sortie / ventes, 0.0, 1.0) if ventes > 0 else 0.0
	return [part_perdue, part_perdue * maxf(0.0, marge)]


## Niveau d'outillage (Company.outillage) une fois l'offre acceptée.
static func _outillage_apres(c: T.Company, o: Dictionary) -> float:
	return c.outillage if o.get("extension", false) else c.outillage * (1.0 - float(o["gain"]))


## Places équipées une fois l'offre acceptée (0.8a10) : celles du devis, jamais plus que l'usine. Une modernisation
## couvre les places comptées au moment du devis ; une extension ajoute les siennes à celles déjà équipées. Si l'usine
## s'est agrandie entre-temps, les nouvelles places restent à équiper (le directeur le proposera). Devis d'avant la
## 0.8a10 sans « places » : toute l'usine, comme alors.
static func _outillage_cap_apres(c: T.Company, o: Dictionary) -> int:
	if o.get("extension", false):
		return mini(c.capacity, c.outillage_cap + int(o["places"]))
	return mini(c.capacity, int(o.get("places", c.capacity)))


## Coût de revient relatif sur toute l'usine une fois l'offre acceptée (comme Company.outillage_eff).
static func _outillage_eff_apres(c: T.Company, o: Dictionary) -> float:
	if c.capacity <= 0:
		return 1.0
	return 1.0 - (1.0 - _outillage_apres(c, o)) * minf(1.0, float(_outillage_cap_apres(c, o)) / c.capacity)


## Terrain cédé par la ville (le maire) : la ville choisit le quartier qu'elle veut animer, parmi ceux où l'entreprise
## n'a pas de concession et où un terrain est libre ; ce n'est pas forcément le meilleur pour elle. Elle en demande
## « part » du prix. À l'entreprise de lire la prévision : un bon emplacement moins cher, ou des frais fixes de trop.
static func _terrain(world: T.World, c: T.Company) -> Dictionary:
	if world.t < 4 or world.regles == "0.6" or c.active_models().is_empty():
		return {}
	var candidats := []
	for d in D.DISTRICTS:
		if c.dealers.has(d.key):
			continue
		var libres := E.free_lots(world, d.key)
		if libres.is_empty():
			continue
		var prix: float = round(E.dealer_cost(world, libres[0]) * float(D.OFFRES["terrain"]["part"]) / 1000.0) * 1000.0
		if c.cash >= prix + 100000:
			candidats.append([d.key, libres[0], prix])
	if candidats.is_empty():
		return {}
	var r := RandomNumberGenerator.new()
	r.seed = hash([world.seed, world.t, c.name, "terrain"])
	var choix: Array = candidats[r.randi() % candidats.size()]
	return {"type": "terrain", "qui": "maire", "district": choix[0], "lot": choix[1], "prix": choix[2],
			"prix_normal": E.dealer_cost(world, choix[1])}


## « le quartier ouvrier », « le centre-ville » (le centre n'est pas « le quartier centre-ville »).
static func quartier(key: String) -> String:
	return "le centre-ville" if key == "centre" else "le quartier " + D.DISTRICT[key].name.to_lower()


static func dans(key: String) -> String:
	return "dans " + quartier(key)


static func du(key: String) -> String:
	return "du " + quartier(key).trim_prefix("le ")


## Match de presse (la journaliste) : le plus récent des modèles de l'entreprise en vente depuis moins de trois ans,
## contre la voiture de même carrosserie la plus vendue chez les concurrents. La rédaction a fait ses essais au
## trimestre écoulé : les deux notes et les deux prix sont figés dans l'offre (un prix changé ensuite n'y fait rien).
## Le verdict garde une part d'humeur : « proba » est la chance de l'emporter, connue de tous par le pronostic.
static func _essai(world: T.World, c: T.Company) -> Dictionary:
	var choix = null
	for m in c.active_models():
		if m.q_on_sale < 1 or m.q_on_sale > 12 or (choix != null and m.q_on_sale >= choix[0].q_on_sale):
			continue
		var meilleur = null
		for r in world.active():
			if r == c:
				continue
			var rm = E.fleet_model(r, m.spec.body)
			if rm != null and rm.q_on_sale >= 1 and (meilleur == null or int(rm.last.get("sold", 0)) > int(meilleur[1].last.get("sold", 0))):
				meilleur = [r, rm]
		if meilleur != null:
			choix = [m, meilleur[0], meilleur[1]]
	if choix == null:
		return {}
	var note := note_essai(world, c, choix[0])
	var note_rival := note_essai(world, choix[1], choix[2])
	var proba: float = 1.0 / (1.0 + exp(-(note - note_rival) / float(D.OFFRES["essai"]["ecart"])))
	return {"type": "essai", "qui": "journaliste", "modele": choix[0].name, "body": choix[0].spec.body, "prix": prix_essai(world, choix[0]),
			"rival": choix[1].name, "rival_modele": choix[2].name, "rival_prix": prix_essai(world, choix[2]),
			"note": note, "note_rival": note_rival, "proba": clampf(proba, 0.05, 0.95)}


## « favori », « serré » ou « outsider », d'après la chance de l'emporter.
static func pronostic(proba: float) -> String:
	return "favori" if proba >= 0.65 else ("outsider" if proba <= 0.35 else "serré")


## Transfert de technologie (l'ingénieur en chef) : sur la technologie en cours de recherche, sans brevet, quand il
## reste au moins « mini_part » de son coût à financer. « rivaux » : les concurrents qui la cherchent aussi.
static func _transfert(world: T.World, c: T.Company) -> Dictionary:
	var p: Dictionary = D.OFFRES["transfert"]
	if c.research == null or world.t < int(p.get("des_t", 0)):
		return {}
	var key: String = c.research
	if world.patents.has(key) or world.year() < world.an_tech(key) or not E.tech_terms(world, c, key)[0]:
		return {}
	var reste := E.rd_remaining(world, c)
	if reste < float(p["mini_part"]) * D.TECH[key].cost:
		return {}
	var rivaux := []          # ceux qui la cherchent aussi, et sont au moins aussi avancés
	for r in world.active():
		if r != c and r.research == key and r.rd_progress.get(key, 0.0) >= c.rd_progress.get(key, 0.0):
			rivaux.append(r.name)
	return {"type": "transfert", "qui": "ingenieur", "tech": key, "prix": maxf(10000.0, round(reste * float(p["prime"]) / 5000.0) * 5000.0),
			"rivaux": rivaux}


static func _voyelle(t: String) -> bool:
	return "aeiouyéèêàhAEIOUYÉÈÊÀH".contains(t.left(1))


## « la Montclair Berline 3 », « l'Adler Break 3 », « la Familiale de Minerva » : un modèle et, si son nom ne le dit
## pas déjà, sa marque.
static func voiture(nom: String, marque: String = "") -> String:
	var txt := ("l'" if _voyelle(nom) else "la ") + nom
	if marque != "" and not nom.begins_with(marque):
		txt += (" d'" if _voyelle(marque) else " de ") + marque
	return txt


## Note d'un modèle pour la rédaction : l'utilité des acheteurs, prix compris, en moyenne sur les quartiers
## (pondérée par leurs acheteurs).
static func note_essai(world: T.World, c: T.Company, m: T.Model) -> float:
	var tot := 0.0
	var poids := 0.0
	var prix := prix_essai(world, m)
	for d in D.DISTRICTS:
		var b: float = world.acheteurs(d)
		tot += b * (E.utility_base(m.spec, c, d, world, m.q_mature, m.q_style) - d.beta * prix / world.budget_de(d))
		poids += b
	return tot / poids if poids > 0 else 0.0


## Prix d'une voiture pour un essai de presse. Règles 0.9g : celui du dernier trimestre terminé (la rédaction a acheté la
## voiture au prix du catalogue d'alors) : un prix baissé le temps de commander l'essai n'y change rien (audit 0.9a7).
static func prix_essai(world: T.World, m: T.Model) -> float:
	if world.annexes_actives() and m.last.has("prix"):
		return float(m.last["prix"])
	return m.price


static func _modele(c, nom: String):
	if c == null:
		return null
	for m in c.active_models():
		if m.name == nom:
			return m
	return null


## Le terrain dans une phrase : « son meilleur terrain libre du quartier ouvrier », avec la vitrine s'il en a une.
static func nom_terrain(o: Dictionary) -> String:
	var txt := "son meilleur terrain libre %s" % du(o["district"])
	if D.LOTS.has(o["lot"]) and D.LOTS[o["lot"]].vitrine:
		txt += " (face à la mer)" if o["district"] == "touristique" else " (face à la mairie)"
	return txt


## Revendication du personnel : la maison a gagné de l'argent sur l'année et l'usine tourne à 80 % au moins ;
## pas pendant un mouvement national ni dans les deux ans qui suivent une grève de l'usine.
static func _revendication(world: T.World, c: T.Company) -> Dictionary:
	var p: Dictionary = D.OFFRES["revendication"]
	if world.strike < 1.0 or (c.greve_t >= 0 and world.t - c.greve_t < 8):
		return {}
	# 0.15a5 : une cadence forcée use les hommes (ils réclament plus tôt), une cadence soignée les ménage
	if c.last.get("util", 0.0) < float(p["util"]) / clampf(E.Us.cadence(c, "humeur", 1.0), 0.75, 1.25) or c.profit_hist.size() < 4 or D.psum_last(c.profit_hist, 4) <= 0.0:
		return {}
	if c.ateliers.has("cantine"):
		# règles 0.10 : la cantine et les vestiaires apaisent l'atelier : une revendication sur deux n'a pas lieu
		var rc := RandomNumberGenerator.new()
		rc.seed = hash([world.seed, world.t, c.name, "cantine"])
		if rc.randf() < float(D.REGLES_010["ateliers"]["cantine"].get("apaise", 0.5)):
			return {}
	var prime: float = maxf(float(p["mini"]), round(c.capacity * float(p["prime_place"]) * E.wage(world.t) / 5000.0) * 5000.0)
	return {"type": "revendication", "qui": "delegue", "prime": prime}


## Revendication refusée ou laissée sans réponse : grève au trimestre world.t avec la probabilité « risque ».
## Tirage propre à l'offre et fixé à sa création (répondre plus tôt ou plus tard ne le change pas) ; la suite
## aléatoire du monde n'est pas touchée.
static func _greve(world: T.World, c: T.Company, o: Dictionary) -> bool:
	var r := RandomNumberGenerator.new()
	r.seed = hash([world.seed, int(o.get("t", world.t)), c.name, "greve", int(o["id"])])
	var p: Dictionary = D.OFFRES["revendication"]
	o["greve"] = r.randf() < float(p["risque"])
	if o["greve"]:
		c.greve_t = world.t
		if c.is_ai:
			world.news.append("Grève chez %s : ses ateliers tournent au ralenti ce trimestre." % c.name)
		else:
			world.news.append("Grève dans vos ateliers : le personnel débraye ; l'usine perd %d %% de sa capacité ce trimestre et autant de son stock reste bloqué." % int(round(100 * float(p["greve"]))))
	return o["greve"]


## Une ligne qui résume l'offre (nouvelles, journal).
static func resume(o: Dictionary) -> String:
	match o["type"]:
		"flotte":
			return "%s %s %d %s à %s pièce, livrables en %d trimestres%s." % [_maj(o["client"]),
					"commandent" if String(o["client"]).begins_with("les ") else "commande",
					int(o["qte"]), D.BODIES[o["body"]].name.to_lower() + "s", Fmt.money(o["prix"]), int(o["delai"]),
					(", sur cahier des charges (%s)" % texte_cahier(o["exigences"])) if o.has("exigences") else ""]
		"pret":
			return "la banque propose de financer %d places d'usine (%s) à %s %% par trimestre sur %d trimestres." % [int(o["places"]),
					Fmt.money(o["montant"]), String.num(100.0 * o["taux"], 1).replace(".", ","), int(o["echeances"])]
		"outillage":
			if o.get("extension", false):
				return "étendre l'outillage modernisé aux %d places ajoutées depuis, pour %s." % [int(o["places"]), Fmt.money(o["cout"])]
			return "moderniser l'outillage pour %s : coût de revient -%d %%." % [Fmt.money(o["cout"]), int(round(100 * o["gain"]))]
		"revendication":
			return "le personnel demande une prime exceptionnelle de %s." % Fmt.money(o["prime"])
		"essai":
			return "%s propose un match entre votre %s et %s." % [D.OFFRES["essai"]["journal"], o["modele"], voiture(o["rival_modele"], o["rival"])]
		"salon":
			return "un grand stand au Salon de l'automobile, pour %s." % Fmt.money(o["cout"])
		"rachat":
			return "racheter ce qui reste de %s : %d terrain%s de concession et %d places d'usine, pour %s." % [o["de"], (o["lots"] as Array).size(),
					"s" if (o["lots"] as Array).size() > 1 else "", int(o["capacite"]), Fmt.money(o["prix"])]
		"rallye":
			return "engager la %s au %s, pour %s." % [o["modele"], o["epreuve"], Fmt.money(o["cout"])]
		"transfert":
			return "un constructeur étranger vous cède son savoir-faire (%s) pour %s." % [D.TECH[o["tech"]].name.to_lower(), Fmt.money(o["prix"])]
		"terrain":
			return "la ville vous cède %s pour %s au lieu de %s, si vous y ouvrez une concession." % [
					nom_terrain(o), Fmt.money(o["prix"]), Fmt.money(o["prix_normal"])]
	return ""


# ----------------------------------------------------------------------------- décisions permanentes (0.8a15)
## Ce que les personnages proposent parfois peut aussi se décider à tout moment, au plein tarif (D.OFFRES["permanent"]) :
## « outillage » (moderniser, ou d'abord étendre l'outillage aux places ajoutées), « transfert » (arg : clef de la
## technologie), « essai » (arg : nom du modèle). Renvoie une offre prête à être acceptée, marquée « permanente », ou {}
## si la décision n'est pas possible (pourquoi : refus_permanente). Les occasions des personnages restent moins chères.
static func permanente(world: T.World, c: T.Company, type: String, arg = null) -> Dictionary:
	if not world.offres_actives() or c.capacity <= 0 or not D.OFFRES.has("permanent"):
		return {}
	var p: Dictionary = D.OFFRES["permanent"]
	match type:
		"outillage":
			var q: Dictionary = D.OFFRES["outillage"]
			var k: float = float(p.get("outillage_09", p["outillage"])) if world.coups_actifs() else float(p["outillage"])
			if c.outillage_n > 0 and c.outillage_cap < c.capacity:
				var places: int = c.capacity - c.outillage_cap
				return {"type": "outillage", "qui": "directeur_usine", "extension": true, "places": places, "gain": 0.0, "permanente": true,
						"cout": maxf(10000.0, round(places * float(q["cout_place"]) * k * c.outillage_n * E.wage(world.t) / 5000.0) * 5000.0)}
			if c.outillage_n >= int(q["maxi"]):
				return {}
			if world.annexes_actives() and c.chantier_t == world.t:       # règles 0.9g : un chantier à la fois (audit 0.9a7)
				return {}
			return {"type": "outillage", "qui": "directeur_usine", "gain": float(q["gain"]), "places": c.capacity, "permanente": true,
					"cout": round(c.capacity * float(q["cout_place"]) * k * E.wage(world.t) / 10000.0) * 10000.0}
		"transfert":
			if typeof(arg) != TYPE_STRING or not D.TECH.has(arg) or c.techs.has(arg) or world.patents.has(arg):
				return {}
			if world.year() < world.an_tech(arg) or world.t < int(D.OFFRES["transfert"].get("des_t", 0)):
				return {}
			var tt: Array = E.tech_terms(world, c, arg)
			var reste: float = maxf(0.0, tt[1] - c.rd_progress.get(arg, 0.0)) if tt[0] else 0.0
			if reste <= 0.0:
				return {}
			return {"type": "transfert", "qui": "ingenieur", "tech": arg, "rivaux": [], "permanente": true,
					"prix": maxf(10000.0, round(reste * float(p["transfert"]) / 5000.0) * 5000.0)}
		"essai":
			if typeof(arg) != TYPE_STRING or world.t - int(c.offres_mem.get("essai_perm", -99)) < int(p["essai_delai"]):
				return {}
			var m = _modele(c, arg)
			if m == null or not m.active() or m.q_on_sale < 1:
				return {}
			var meilleur = null
			for r in world.active():
				if r == c:
					continue
				var rm = E.fleet_model(r, m.spec.body)
				if rm != null and rm.q_on_sale >= 1 and (meilleur == null or int(rm.last.get("sold", 0)) > int(meilleur[1].last.get("sold", 0))):
					meilleur = [r, rm]
			if meilleur == null:
				return {}
			var note := note_essai(world, c, m)
			var note_rival := note_essai(world, meilleur[0], meilleur[1])
			var proba: float = 1.0 / (1.0 + exp(-(note - note_rival) / float(D.OFFRES["essai"]["ecart"])))
			return {"type": "essai", "qui": "journaliste", "modele": m.name, "body": m.spec.body, "prix": prix_essai(world, m),
					"rival": meilleur[0].name, "rival_modele": meilleur[1].name, "rival_prix": prix_essai(world, meilleur[1]),
					"note": note, "note_rival": note_rival, "proba": clampf(proba, 0.05, 0.95), "permanente": true,
					"cout": round(float(p["essai"]) * E.wage(world.t) / 1000.0) * 1000.0}
	return {}


## Pourquoi une décision permanente n'est pas possible (à afficher à la place du bouton).
static func refus_permanente(world: T.World, c: T.Company, type: String, arg = null) -> String:
	if not world.offres_actives() or not D.OFFRES.has("permanent"):
		return "Cette décision n'existe pas dans cette partie."
	match type:
		"outillage":
			if c.outillage_n >= int(D.OFFRES["outillage"]["maxi"]):
				return "L'outillage a déjà été modernisé %d fois : il n'y a plus rien à gagner de ce côté." % c.outillage_n
			if world.annexes_actives() and c.chantier_t == world.t:
				return "Un chantier d'outillage est déjà en cours ce trimestre : le suivant attendra le prochain."
		"transfert":
			if typeof(arg) != TYPE_STRING or not D.TECH.has(arg):
				return "Technologie inconnue."
			if c.techs.has(arg):
				return "Vous maîtrisez déjà cette technologie."
			if world.patents.has(arg):
				return "Un brevet la protège : aucun constructeur étranger ne peut vous céder ce savoir-faire."
			if world.year() < world.an_tech(arg):
				return "Personne ne maîtrise encore cette technologie : rien à acheter avant %d." % world.an_tech(arg)
			if world.t < int(D.OFFRES["transfert"].get("des_t", 0)):
				return "Les constructeurs étrangers ne cèdent leur savoir-faire qu'à partir de %d." % (D.START_YEAR + int(D.OFFRES["transfert"]["des_t"]) / 4)
		"essai":
			var delai: int = int(D.OFFRES["permanent"]["essai_delai"]) - (world.t - int(c.offres_mem.get("essai_perm", -99)))
			if delai > 0:
				return "La rédaction ne revient pas avant %d trimestre%s." % [delai, "s" if delai > 1 else ""]
			var m = _modele(c, arg) if typeof(arg) == TYPE_STRING else null
			if m == null or not m.active():
				return "Ce modèle n'est pas en vente."
			if m.q_on_sale < 1:
				return "La voiture vient de sortir : la rédaction l'essaiera au trimestre prochain."
			return "Aucun concurrent ne vend de voiture de cette carrosserie : pas d'adversaire pour le match."
	return "Décision impossible pour l'instant."


## Trimestres où l'on peut encore répondre, celui-ci compris : 2 quand l'offre arrive, 1 au dernier délai.
## (Une offre naît après le calcul d'un trimestre, avec t = le trimestre qui s'ouvre et expire = t + 1 ;
## sans réponse, elle disparaît après le calcul du trimestre expire.)
static func tours_restants(world: T.World, o: Dictionary) -> int:
	return int(o["expire"]) - world.t + 1


## Ce qu'on dit au joueur une fois sa réponse donnée (o tel qu'il était avant la réponse).
static func confirmation(world: T.World, o: Dictionary, oui: bool, avant: Dictionary = {}) -> String:
	match o["type"]:
		"rachat":
			if not oui:
				return "Pas de rachat : les terrains de %s reviennent à qui les voudra." % o["de"]
			var n_l: int = (o["lots"] as Array).size()
			if n_l == 0:
				return "Rachat conclu : %d places d'usine de plus au trimestre suivant." % int(o["capacite"])
			return "Rachat conclu : %s (%s) et %d places d'usine rejoignent votre maison." % ["un terrain de concession" if n_l == 1 else "%d terrains de concession" % n_l,
					", ".join((o["lots"] as Array).map(func(x): return D.DISTRICT[x[0]].name)), int(o["capacite"])]
		"salon":
			if not oui:
				return "Pas de grand stand cette année."
			return "Stand retenu : la notoriété de la marque monte de %d points dès ce trimestre, puis revient peu à peu vers son niveau habituel." % int(round(100.0 * float(o["notoriete"])))
		"rallye":
			if not oui:
				return "La %s restera au garage." % o["modele"]
			match String(o.get("issue", "")):
				"victoire": return "%s : la %s remporte sa classe ! Notoriété +%d points, réputation +%d." % [o["epreuve"], o["modele"],
						int(round(100.0 * float(D.OFFRES["rallye"]["victoire_notoriete"]))), int(D.OFFRES["rallye"]["victoire_reputation"])]
				"arrivee": return "%s : la %s termine, sans gagner sa classe. Notoriété +%s point." % [o["epreuve"], o["modele"],
						Fmt.fr(100.0 * float(D.OFFRES["rallye"]["arrivee_notoriete"]), 1)]
			return "%s : la %s abandonne sur panne. Réputation −%d points." % [o["epreuve"], o["modele"], int(D.OFFRES["rallye"]["abandon"])]
		"flotte":
			if not oui:
				return ("Commande déclinée : %s se tourne vers %s." % [o["client"], o["transmise_a"]]) if o.has("transmise_a") else "Commande déclinée."
			var fin: int = world.t + int(o["delai"]) - 1
			return "Commande acceptée : %d %s à livrer d'ici la fin du T%d %d." % [int(o["qte"]), D.BODIES[o["body"]].name.to_lower() + "s",
					fin % 4 + 1, D.START_YEAR + fin / 4]
		"pret":
			return "Prêt accepté : %d places d'usine commandées, en service au trimestre suivant." % int(o["places"]) if oui else "Prêt décliné."
		"outillage":
			if o.get("extension", false):
				return "Outillage étendu à toute l'usine ; les nouvelles lignes sont arrêtées le temps du chantier, ce trimestre." if oui else "Les nouvelles lignes gardent l'ancien outillage."
			if not oui:
				return "Modernisation écartée pour l'instant."
			# la baisse annoncée est celle de toute l'usine : un devis qui ne couvre qu'une partie des places pèse moins
			var baisse: float = float(avant.get("baisse", o["gain"]))
			var places: int = int(avant.get("places", o.get("places", 0)))
			var capacite: int = int(avant.get("capacite", places))
			var sur := (" sur %d des %d places" % [places, capacite]) if places > 0 and places < capacite else ""
			return "Outillage modernisé%s : coût de revient -%s %% sur l'ensemble de l'usine dès ce trimestre ; le chantier immobilise %d %% de l'usine jusqu'à la fin du trimestre." % [
					sur, Fmt.fr(100.0 * baisse, 1 if absf(100.0 * baisse - round(100.0 * baisse)) > 0.05 else 0), int(round(100 * float(D.OFFRES["outillage"]["chantier"])))]
		"transfert":
			if oui:
				return "Savoir-faire acheté : %s est acquise dès maintenant." % D.TECH[o["tech"]].name.to_lower()
			return "Vos ingénieurs poursuivent leurs travaux (%s)." % D.TECH[o["tech"]].name.to_lower()
		"essai":
			if not oui:
				return "Pas de match cette fois : la rédaction trouvera un autre sujet."
			var pts := int(D.OFFRES["essai"]["points"])
			if o.get("gagne", false):
				return "Votre %s remporte le match : la réputation de la marque monte de %d points." % [o["modele"], pts]
			return "Votre %s perd le match : la réputation de la marque baisse de %d points." % [o["modele"], pts]
		"terrain":
			if oui:
				return "Concession ouverte %s, pour %s au lieu de %s." % [dans(o["district"]), Fmt.money(o["prix"]), Fmt.money(o["prix_normal"])]
			return "Le terrain reste à vendre, au prix normal."
		"revendication":
			if oui:
				return "Prime accordée : %s, versée ce trimestre. Les ateliers sont rassurés." % Fmt.money(o["prime"])
			if o.get("greve", false):
				return "Prime refusée : le personnel débraye ; l'usine perd %d %% de sa capacité ce trimestre et autant de son stock reste bloqué." % int(round(100 * float(D.OFFRES["revendication"]["greve"])))
			return "Prime refusée : les ateliers grondent, mais le travail continue."
	return "Réponse enregistrée."


static func _maj(t: String) -> String:
	return t.left(1).to_upper() + t.substr(1)


## Ce que l'offre rapporterait ou coûterait, pour l'afficher et pour la décision des IA.
## flotte : marge par voiture livrée et totale ; pret : intérêts totaux ; outillage : économie par trimestre.
static func chiffres(world: T.World, c: T.Company, o: Dictionary) -> Dictionary:
	match o["type"]:
		"rachat":
			var libres := []
			for x in o["lots"]:
				if E.lot_owner(world, String(x[1])) == null:
					libres.append(x)
			var payable_r: bool = c.cash + maxf(0.0, c.credit_line() - c.debt) >= float(o["prix"])
			return {"possible": payable_r and (not libres.is_empty() or int(o["capacite"]) > 0), "libres": libres.size(),
					"valeur": float(o.get("valeur", 0.0)), "payable": payable_r}
		"salon":
			var payable: bool = c.cash + maxf(0.0, c.credit_line() - c.debt) >= float(o["cout"])
			var bonus: float = minf(float(o["notoriete"]), 1.0 - c.awareness)
			return {"possible": payable and not c.active_models().is_empty(), "gain": gain_notoriete(world, c, bonus), "bonus": bonus,
					"notoriete": c.awareness, "apres": c.awareness + bonus}
		"rallye":
			var m = _modele(c, o["modele"])
			var payable: bool = c.cash + maxf(0.0, c.credit_line() - c.debt) >= float(o["cout"])
			var pa := float(o["p_abandon"])
			var pv := float(o["p_victoire"])
			return {"possible": m != null and payable, "p_abandon": pa, "p_victoire": pv, "p_arrivee": maxf(0.0, 1.0 - pa - pv),
					"gain_victoire": gain_notoriete(world, c, minf(float(D.OFFRES["rallye"]["victoire_notoriete"]), 1.0 - c.awareness)) if m != null else 0.0}
		"flotte":
			var m = E.fleet_model(c, o["body"])
			if m == null:
				return {"possible": false}
			if o.has("exigences") and not ecarts_cahier(world, c, m, o["exigences"]).is_empty():
				return {"possible": false, "modele": m.name, "ecarts": ecarts_cahier(world, c, m, o["exigences"])}
			var cout: float = E.unit_cost(m.spec, c, world, m.cum_prod)
			var garantie: float = (100 - E.effective_fiab(m.spec, c, m.q_mature)) * D.WARRANTY
			var marge: float = o["prix"] - cout - garantie
			var detail: float = m.price * (1 - D.SALES_RATE) - cout - garantie
			var par: int = int(ceil(float(o["qte"]) / o["delai"]))
			var out := {"possible": true, "modele": m.name, "marge": marge, "total": marge * o["qte"], "marge_detail": detail,
					"par_trimestre": par, "util": c.last.get("util", 0.0)}
			# un successeur qui sort pendant la commande livrera le reste, au même prix
			for x in c.in_dev():
				if x.spec.body == o["body"] and x.dev_left < int(o["delai"]):
					var n_succ: int = maxi(0, int(o["qte"]) - par * x.dev_left)
					var marge_succ: float = o["prix"] - E.unit_cost(x.spec, c, world, 0) - (100 - E.effective_fiab(x.spec, c, 0)) * D.WARRANTY
					out["successeur"] = x.name
					out["n_successeur"] = n_succ
					out["marge_successeur"] = marge_succ
					out["total"] = marge * (int(o["qte"]) - n_succ) + marge_succ * n_succ
			return out
		"pret":
			var interets := 0.0
			var restant: float = o["montant"]
			for i in int(o["echeances"]):
				interets += restant * o["taux"]
				restant -= o["montant"] / o["echeances"]
			return {"possible": c.pending_capacity == 0 and E.agrandissements_restants(world, c) != 0, "interets": interets,
					"echeance": o["montant"] / o["echeances"] + o["montant"] * o["taux"]}
		"outillage":
			var units := 0
			var cout_moyen := 0.0
			for m in c.active_models():
				var n: int = int(m.last.get("prod", 0))
				units += n
				cout_moyen += n * E.unit_cost(m.spec, c, world, m.cum_prod)
			# cout_moyen est au coût de revient d'aujourd'hui ; l'offre le ramène à « apres » sur toute l'usine
			var avant: float = c.outillage_eff()
			var apres: float = _outillage_eff_apres(c, o)
			var economie: float = cout_moyen * (1.0 - apres / avant)
			var financement: float = c.cash + maxf(0.0, c.credit_line() - c.debt)
			# règles 0.8a9 : le chantier immobilise une part de l'usine pendant le trimestre ; les ventes manquées
			# s'ajoutent à la dépense dans le délai de remboursement
			var part: float = part_chantier(c, o)
			var vm: Array = ventes_manquees(c, part, 0.0)
			return {"possible": financement >= o["cout"], "economie": economie, "baisse": 1.0 - apres / avant,
					"chantier": part, "part_perdue": vm[0], "perte": vm[1], "places": _outillage_cap_apres(c, o),
					"retour": ((o["cout"] + vm[1]) / economie) if economie > 0 else INF}
		"transfert":
			var financement: float = c.cash + maxf(0.0, c.credit_line() - c.debt)
			if o.get("permanente", false):
				# décision permanente : n'importe quelle technologie accessible, pas seulement le programme en cours
				var tt: Array = E.tech_terms(world, c, o["tech"])
				var a_payer: float = maxf(0.0, tt[1] - c.rd_progress.get(o["tech"], 0.0)) if tt[0] else 0.0
				return {"possible": a_payer > 0 and not c.techs.has(o["tech"]) and not world.patents.has(o["tech"]) and financement >= o["prix"],
						"reste": a_payer, "trimestres": (ceil(a_payer / c.rd_budget) if c.rd_budget > 0 else INF)}
			var reste := E.rd_remaining(world, c) if c.research == o["tech"] else 0.0
			return {"possible": c.research == o["tech"] and reste > 0 and not world.patents.has(o["tech"]) and financement >= o["prix"],
					"reste": reste, "trimestres": (ceil(reste / c.rd_budget) if c.rd_budget > 0 else INF)}
		"essai":
			var m = _modele(c, o["modele"])
			var rm = _modele(_entreprise(world, o["rival"]), o["rival_modele"])
			var proba: float = float(o.get("proba", 0.5))
			var payable: bool = c.cash + maxf(0.0, c.credit_line() - c.debt) >= float(o.get("cout", 0.0))
			return {"possible": m != null and rm != null and payable, "proba": proba, "pronostic": pronostic(proba)}
		"terrain":
			var libre: bool = E.lot_owner(world, o["lot"]) == null and not c.dealers.has(o["district"])
			var pv := E.dealer_forecast(world, c, o["district"], o["lot"]) if libre else {}
			if libre:
				pv.merge(_terrain_a_terme(world, c, o["district"], o["lot"]))
			pv["possible"] = libre and c.cash >= o["prix"]
			pv["libre"] = libre
			return pv
		"revendication":
			var p: Dictionary = D.OFFRES["revendication"]
			# la grève ôte 40 % de la capacité et bloque 40 % du stock : ce qui peut sortir de l'usine, au rythme du
			# dernier trimestre, contre ce qui s'est vendu ; la marge perdue est celle des ventes manquées
			var g: float = float(p["greve"])
			var vm: Array = ventes_manquees(c, g, g)
			var part_perdue: float = vm[0]
			var perte: float = vm[1]
			var financement: float = c.cash + maxf(0.0, c.credit_line() - c.debt)
			return {"possible": financement >= o["prime"], "perte": perte, "part_perdue": part_perdue, "risque": float(p["risque"]),
					"esperance": float(p["risque"]) * perte}
	return {"possible": false}


## Règles 0.8a9 : la même prévision une fois que la concession a fait monter la notoriété de la marque (chaque
## concession vise +5 points, davantage sur un terrain en vitrine ; la notoriété s'en approche d'un quart par
## trimestre). La notoriété joue dans tous les quartiers : c'est ce qu'une concession apporte à une jeune marque,
## et ce que la prévision du jour ne voit pas. Approximation : la publicité du moment est supposée inchangée.
static func _terrain_a_terme(world: T.World, c: T.Company, q: String, id: String) -> Dictionary:
	var dn: float = E.AW_PAR_CONCESSION + (D.LOT_VITRINE if D.LOTS.has(id) and D.LOTS[id].vitrine else 0.0)
	var aw0: float = c.awareness
	var gain_aw: float = minf(dn, 1.0 - aw0)
	var base: Array = E.forecast(world, c)
	var avant_lot = c.lots.get(q)
	c.lots[q] = id
	c.awareness = aw0 + gain_aw
	var avec: Array = E.forecast(world, c, null, c.dealers + [q])
	c.awareness = aw0
	if avant_lot == null:
		c.lots.erase(q)
	else:
		c.lots[q] = avant_lot
	var avant := D.psum(base[0].values())
	var gain_u := D.psum(avec[0].values()) - avant
	var marge_u: float = avec[1] - base[1]
	var cap := float(c.capacity + c.pending_capacity)
	var possible := clampf(cap - avant, 0.0, gain_u)
	if gain_u > 0 and possible < gain_u:
		marge_u *= possible / gain_u
	return {"notoriete": gain_aw, "clients_terme": gain_u, "possibles_terme": possible,
			"marge_terme": marge_u - E.dealer_fixed(D.DISTRICT[q], world.t)}


## Pourquoi l'offre ne peut pas être acceptée maintenant, ou "".
static func impossible(world: T.World, c: T.Company, o: Dictionary) -> String:
	if chiffres(world, c, o).get("possible", false):
		return ""
	match o["type"]:
		"salon":
			return "Vous n'avez aucune voiture à exposer." if c.active_models().is_empty() else "Trésorerie et crédit insuffisants pour le stand."
		"rachat":
			return "Trésorerie et crédit insuffisants pour le rachat." if not chiffres(world, c, o).get("payable", false) else "Les terrains ont déjà été repris."
		"rallye":
			return "Ce modèle n'est plus en vente." if _modele(c, o["modele"]) == null else "Trésorerie et crédit insuffisants pour l'engagement."
		"flotte":
			var mc = E.fleet_model(c, o["body"])
			if mc != null and o.has("exigences"):
				var ec := ecarts_cahier(world, c, mc, o["exigences"])
				return "La %s ne tient pas le cahier des charges : %s." % [mc.name, ", ".join(ec.map(func(x): return "%s %d au lieu de %d" % [NOTES.get(x[0], x[0]), x[2], x[1]]))]
			var nom: String = D.BODIES[o["body"]].name.to_lower()
			return "Vous n'avez plus %s en vente." % (("d'" if "aeiouyéèêh".contains(nom.left(1)) else "de ") + nom)
		"pret":
			if E.agrandissements_restants(world, c) == 0:
				return "Le terrain de l'usine est plein : elle a fait ses trois agrandissements."
			return "Un agrandissement de l'usine est déjà en cours."
		"outillage":
			return "Financement insuffisant (trésorerie et crédit disponible)."
		"revendication":
			return "Financement insuffisant pour verser la prime."
		"transfert":
			if o.get("permanente", false):
				if world.patents.has(o["tech"]):
					return "Un brevet protège déjà cette technologie."
				return "Financement insuffisant (trésorerie et crédit disponible)."
			if c.research != o["tech"] or E.rd_remaining(world, c) <= 0:
				return "Vous ne travaillez plus sur cette technologie."
			if world.patents.has(o["tech"]):
				return "Un concurrent a déposé le brevet entre-temps."
			return "Financement insuffisant (trésorerie et crédit disponible)."
		"essai":
			if _modele(c, o["modele"]) != null and _modele(_entreprise(world, o["rival"]), o["rival_modele"]) != null:
				return "Financement insuffisant pour inviter la rédaction."
			return "L'une des deux voitures n'est plus en vente : le match est annulé."
		"terrain":
			if c.dealers.has(o["district"]):
				return "Vous avez déjà une concession %s." % dans(o["district"])
			if E.lot_owner(world, o["lot"]) != null:
				return "Le terrain n'est plus libre."
			return "Trésorerie insuffisante : il faut %s." % Fmt.money(o["prix"])
	return "Offre impossible à accepter."


## Accepte une offre. Renvoie "" si c'est fait, sinon la raison du refus.
static func accepter(world: T.World, c: T.Company, id) -> String:
	var o := trouver(world, c, id)
	if o.is_empty():
		return "Cette offre n'existe plus."
	var refus := impossible(world, c, o)
	if refus != "":
		return refus
	match o["type"]:
		"rachat":
			var pr: Dictionary = D.REGLES_010["rachat"]
			c.cash -= float(o["prix"])
			var reste := float(o["prix"])
			var cap := int(o["capacite"])
			var part_usine: float = cap * D.CAPEX_UNIT * float(pr["capacite_prix"])
			if cap > 0:
				c.factory_book += part_usine
				c.pending_capacity += cap
				E.book(c, "capex", part_usine)
				reste -= part_usine
			var libres := []
			for x in o["lots"]:
				if E.lot_owner(world, String(x[1])) == null:
					libres.append(x)
			if libres.is_empty():
				c.cash += reste                     # les terrains ont été repris entre-temps : leur part est rendue
			for x in libres:
				var k: String = x[0]
				var lot: String = x[1]
				var prix_lot: float = reste / libres.size()
				c.cash += prix_lot                  # open_dealer et open_annex débitent eux-mêmes : on leur rend la part du lot
				if c.dealers.has(k):
					if world.annexes_actives():
						E.open_annex(c, k, lot, prix_lot)
					else:
						c.cash -= prix_lot
						continue
				else:
					E.open_dealer(c, k, lot, prix_lot)
				E.noter_terrain(world, c, lot, prix_lot)
			world.news.append("%s rachète ce qui reste de %s." % [c.name, o["de"]])
		"salon":
			E.book(c, "promotion", o["cout"])
			c.awareness = minf(1.0, c.awareness + float(o["notoriete"]))
			if world.chaine:
				c.stand_t = world.t                 # 0.18a4 : le stand de cet automne (moteur/salon.gd)
			if c.is_ai and _joueur(world) != null:
				world.news.append("%s tient un grand stand au Salon de l'automobile." % c.name)
		"rallye":
			var pr: Dictionary = D.OFFRES["rallye"]
			E.book(c, "promotion", o["cout"])
			var sort := RandomNumberGenerator.new()            # tirage fixé par l'offre : rejouer ne change pas l'issue
			sort.seed = hash([world.seed, int(o["id"]), c.name, "rallye"])
			var x := sort.randf()
			var nous := voiture(o["modele"], c.name)
			if x < float(o["p_abandon"]):
				o["issue"] = "abandon"
				c.reputation = D.clampx(c.reputation - float(pr["abandon"]))
				world.news.append("%s : %s abandonne sur panne." % [o["epreuve"], nous])
			elif x < float(o["p_abandon"]) + float(o["p_victoire"]):
				o["issue"] = "victoire"
				c.awareness = minf(1.0, c.awareness + float(pr["victoire_notoriete"]))
				c.reputation = D.clampx(c.reputation + float(pr["victoire_reputation"]))
				world.news.append("%s : %s remporte sa classe." % [o["epreuve"], nous])
			else:
				o["issue"] = "arrivee"
				c.awareness = minf(1.0, c.awareness + float(pr["arrivee_notoriete"]))
				world.news.append("%s : %s termine l'épreuve." % [o["epreuve"], nous])
		"flotte":
			var mf = E.fleet_model(c, o["body"])
			c.contrats.append({"id": o["id"], "qui": o["qui"], "client": o["client"], "body": o["body"], "qte": o["qte"],
					"livre": 0, "prix": o["prix"], "fin_t": world.t + int(o["delai"]) - 1, "modele": mf.name, "marge": 0.0})
			if o.has("exigences"):
				c.contrats[-1]["exigences"] = o["exigences"].duplicate()
			var j = _joueur(world)
			if c.is_ai and (o["client"] == "la commune" or (j != null and (o.get("de", []) as Array).has(j.name))):
				world.news.append("%s confie à %s sa commande de %d %s." % [_maj(o["client"]), c.name, int(o["qte"]),
						D.BODIES[o["body"]].name.to_lower() + "s"])
		"pret":
			E.buy_capacity(c, int(o["places"]))
			if world.regles_010():
				c.agrandissements += 1          # 0.10a21 : un agrandissement financé compte
			c.cash += o["montant"]
			E.book(c, "pret", o["montant"])
			c.prets.append({"id": o["id"], "capital": o["montant"], "restant": o["montant"], "taux": o["taux"],
					"echeances": int(o["echeances"]), "reste": int(o["echeances"])})
		"outillage":
			# règles 0.8a9 : une dépense du trimestre (réglages, formation, arrêt des lignes), pas un investissement
			# porté à la valeur de l'usine ; payée avec les frais du trimestre, comme le savoir-faire
			E.book(c, "outillage", o["cout"])
			var cap_apres := _outillage_cap_apres(c, o)       # avant de changer le niveau : l'extension lit l'ancien
			if not o.get("extension", false):
				c.outillage *= 1.0 - o["gain"]
				c.outillage_n += 1
			c.outillage_cap = cap_apres
			c.chantier_t = world.t
			c.chantier_part = part_chantier(c, o)
		"revendication":
			E.book(c, "prime", o["prime"])      # versée avec les frais du trimestre
		"transfert":
			E.grant_tech(world, c, o["tech"])        # acquise tout de suite : rien ne peut plus la faire manquer
			E.book(c, "transfert", o["prix"])
		"essai":
			if float(o.get("cout", 0.0)) > 0.0:                 # essai demandé par l'entreprise : elle reçoit la rédaction
				E.book(c, "essai", o["cout"])
				c.offres_mem["essai_perm"] = world.t
			var hasard := RandomNumberGenerator.new()          # tirage fixé par l'offre : rejouer ne change pas le verdict
			hasard.seed = hash([world.seed, int(o["id"]), c.name, "essai"])
			o["gagne"] = hasard.randf() < float(o.get("proba", 0.5))
			var pts := float(D.OFFRES["essai"]["points"])
			c.reputation = D.clampx(c.reputation + (pts if o["gagne"] else -pts))
			var nous := voiture(o["modele"], c.name)
			var eux := voiture(o["rival_modele"], o["rival"])
			if o["gagne"]:
				world.news.append("Match de %s : %s bat %s." % [D.OFFRES["essai"]["journal"], nous, eux])
			else:
				world.news.append("Match de %s : %s s'incline devant %s." % [D.OFFRES["essai"]["journal"], nous, eux])
		"terrain":
			E.open_dealer(c, o["district"], o["lot"], o["prix"])
			E.noter_terrain(world, c, o["lot"], o["prix"])
			if c.is_ai:
				c.ai_mem["dealer_t"] = world.t
				var j = _joueur(world)
				if j != null:
					world.news.append("%s ouvre une concession %s, sur un terrain cédé par la ville." % [c.name, dans(o["district"])])
	world.offres.erase(o)
	return ""


static func refuser(world: T.World, c: T.Company, id) -> String:
	var o := trouver(world, c, id)
	if o.is_empty():
		return "Cette offre n'existe plus."
	world.offres.erase(o)
	if o["type"] == "flotte":
		_transmettre(world, o, c)
	elif o["type"] == "revendication":
		_greve(world, c, o)
	return ""
