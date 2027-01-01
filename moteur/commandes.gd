# Commandes du joueur : la seule porte d'entrée pour modifier une partie.
# Portage de commands.py (version Python 0.4). Une commande est un dictionnaire
# {"cmd": nom, ...arguments} ; la réponse contient toujours "ok" et "message".
# Une commande refusée ne modifie rien. Les modèles sont désignés par leur rang
# dans la liste des modèles de l'entreprise.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const Caracteres = preload("res://moteur/caracteres.gd")
const O = preload("res://moteur/offres.gd")
const K = preload("res://moteur/coups.gd")
const R = preload("res://moteur/reseau.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Us = preload("res://moteur/usine.gd")
const Cr = preload("res://moteur/crises.gd")
const Sl = preload("res://moteur/salon.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Ex = preload("res://moteur/export.gd")
const Bq = preload("res://moteur/banques.gd")
const En = preload("res://moteur/encheres.gd")

# arguments obligatoires et facultatifs de chaque commande (pour refuser une commande mal formée)
const SIGNATURES := {
	"found": [["capacity", "dealers"], ["lots"]],
	"design_model": [["name", "body", "engine", "finish", "price"], ["options", "immediate", "ligne"]],
	"modernize_model": [["model"], ["restyle", "engine", "finish", "options", "price"]],
	"retire": [["model"], []],
	"anniversary": [["model"], []],         # règles 0.10 : série anniversaire d'un modèle
	"abandon_dev": [["model"], []],         # règles 0.10 : abandon d'un prototype (index dans comp.models)
	"rescue_loan": [[], []],                # règles 0.10 : prêt de sauvetage
	"build_workshop": [["kind"], []],       # règles 0.10 : un atelier de plus à l'usine
	"set_price": [["model", "price"], []],
	"set_production": [["model"], ["auto", "target"]],
	"dealer_open": [["district"], ["lot", "mise"]],
	"dealer_close": [["district"], []],
	"annex_close": [["lot"], []],
	"campaign_start": [["type", "duree"], ["cible"]],
	"campaign_stop": [["index"], []],
	"lab_hire": [[], []],
	"bribe": [[], []],
	"lab_fire": [["index"], []],
	"lab_set": [["index"], ["tech", "budget"]],
	"change_capacity": [["delta"], []],
	"resize_foundation": [["capacity"], []],
	"set_research": [["tech"], []],
	"industrie": [["choix"], []],
	"chaine_equipes": [[], ["equipes"]],     # 0.15a5 : sans « equipes », le directeur d'usine répartit
	"chaine_machine": [["poste"], []],
	"chaine_cadence": [["cadence"], []],
	"parc_agrandir": [[], []],
	"parc_garnir": [["on"], []],
	"usine_batir": [["site", "places"], []],
	"usine_corps": [["site"], ["corps"]],
	"usine_vendre": [["site"], []],
	"agence_ouvrir": [["pays"], []],        # 0.15a7 : vendre à l'étranger (moteur/export.gd)
	"agence_fermer": [["pays"], []],
	"banque": [["banque", "montant"], []],  # 0.15a7 : un prêt d'une des trois banques
	"banque_solder": [["banque"], []],
	"enchere_ceder": [["lot", "mise"], []], # 0.15a7 : laisser un terrain au concurrent
	"carrefour": [["choix"], []],            # 0.15a6 : la grande décision du trimestre
	"set_rd_budget": [["amount"], []],
	"set_ad_budget": [["amount"], []],
	"set_endurance": [["niveau"], []],
	"borrow": [["amount"], []],
	"market_study": [[], ["free"]],
	"offer_accept": [["offer"], []],
	"offer_decline": [["offer"], []],
	"decide": [["kind"], ["arg"]],
	"coup": [["kind", "target"], []],
	"set_security": [["on"], []],
	"set_showroom": [["district"], ["models"]],      # sans « models » : hall tenu automatiquement
	"set_discount": [["district", "rate"], []],
	"salon_stand": [[], []],
	"salon_vedette": [["model"], []],
	"enlarge_hall": [["district"], []],
	"open_garage": [["district"], ["tariff"]],
	"close_garage": [["district"], []],
	"set_garage_tariff": [["district", "tariff"], []],
}


static func ok(message: String = "", data: Dictionary = {}) -> Dictionary:
	var r := {"ok": true, "message": message}
	r.merge(data)
	return r


static func no(message: String) -> Dictionary:
	return {"ok": false, "message": message}


## Valide et applique une commande.
static func execute(world: T.World, comp: T.Company, order: Dictionary) -> Dictionary:
	var r := _execute(world, comp, order)
	if r["ok"] and world.reseau_actif() and not comp.bankrupt:
		R.regler(world, comp)                # règles 0.9b : les halls suivent la gamme et le réseau
	return r


static func _execute(world: T.World, comp: T.Company, order: Dictionary) -> Dictionary:
	var name = order.get("cmd")
	if not SIGNATURES.has(name):
		return no("Commande inconnue : %s." % str(name))
	var sig: Array = SIGNATURES[name]
	for k in sig[0]:
		if not order.has(k):
			return no("Arguments invalides pour %s : argument « %s » manquant." % [name, k])
	for k in order:
		if k != "cmd" and not sig[0].has(k) and not sig[1].has(k):
			return no("Arguments invalides pour %s : argument « %s » inattendu." % [name, k])
	if comp.bankrupt:
		return no("L'entreprise a fait faillite.")
	var a := order
	match name:
		"found": return found(world, comp, a["capacity"], a["dealers"], a.get("lots"))
		"design_model": return design_model(world, comp, a["name"], a["body"], a["engine"], a["finish"], a["price"],
				a.get("options", []), a.get("immediate", false), a.get("ligne"))
		"modernize_model": return modernize_model(world, comp, a["model"], a.get("restyle", false), a.get("engine"),
				a.get("finish"), a.get("options"), a.get("price"))
		"retire": return retire(world, comp, a["model"])
		"anniversary": return anniversary(world, comp, a["model"])
		"abandon_dev": return abandon_dev(world, comp, a["model"])
		"rescue_loan": return rescue_loan(world, comp)
		"build_workshop": return build_workshop(world, comp, a["kind"])
		"set_price": return set_price(world, comp, a["model"], a["price"])
		"set_production": return set_production(world, comp, a["model"], a.get("auto", true), a.get("target", 0))
		"dealer_open": return dealer_open(world, comp, a["district"], a.get("lot"), a.get("mise", 0.0))
		"offer_accept": return offer_answer(world, comp, a["offer"], true)
		"offer_decline": return offer_answer(world, comp, a["offer"], false)
		"decide": return decide(world, comp, a["kind"], a.get("arg"))
		"coup": return coup(world, comp, a["kind"], a["target"])
		"set_security": return set_security(world, comp, a["on"])
		"set_showroom": return set_showroom(world, comp, a["district"], a.get("models"))
		"set_discount": return set_discount(world, comp, a["district"], a["rate"])
		"salon_stand": return salon_stand(world, comp)
		"salon_vedette": return salon_vedette(world, comp, a["model"])
		"enlarge_hall": return enlarge_hall(world, comp, a["district"])
		"open_garage": return open_garage(world, comp, a["district"], a.get("tariff", "normal"))
		"close_garage": return close_garage(world, comp, a["district"])
		"set_garage_tariff": return set_garage_tariff(world, comp, a["district"], a["tariff"])
		"dealer_close": return dealer_close(world, comp, a["district"])
		"annex_close": return annex_close(world, comp, a["lot"])
		"campaign_start": return campaign_start(world, comp, a["type"], a["duree"], a.get("cible"))
		"campaign_stop": return campaign_stop(world, comp, a["index"])
		"lab_hire": return lab_hire(world, comp)
		"bribe": return bribe(world, comp)
		"lab_fire": return lab_fire(world, comp, a["index"])
		"lab_set": return lab_set(world, comp, a["index"], a.get("tech", "keep"), a.get("budget"))
		"change_capacity": return change_capacity(world, comp, a["delta"])
		"set_research": return set_research(world, comp, a["tech"])
		"industrie": return choix_industriel(world, comp, a["choix"])
		"chaine_equipes": return chaine_equipes(world, comp, a.get("equipes"))
		"chaine_machine": return chaine_machine(world, comp, a["poste"])
		"chaine_cadence": return chaine_cadence(world, comp, a["cadence"])
		"parc_agrandir": return parc_agrandir(world, comp)
		"parc_garnir": return parc_garnir(world, comp, a["on"])
		"usine_batir": return usine_batir(world, comp, a["site"], a["places"])
		"usine_corps": return usine_corps(world, comp, a["site"], a.get("corps", ""))
		"usine_vendre": return usine_vendre(world, comp, a["site"])
		"agence_ouvrir": return agence_ouvrir(world, comp, a["pays"])
		"agence_fermer": return agence_fermer(world, comp, a["pays"])
		"banque": return banque(world, comp, a["banque"], a["montant"])
		"banque_solder": return banque_solder(world, comp, a["banque"])
		"enchere_ceder": return enchere_ceder(world, comp, a["lot"], a["mise"])
		"carrefour": return carrefour(world, comp, a["choix"])
		"resize_foundation": return resize_foundation(world, comp, a["capacity"])
		"set_rd_budget": return set_rd_budget(world, comp, a["amount"])
		"set_endurance": return set_endurance(world, comp, a["niveau"])
		"set_ad_budget": return set_ad_budget(world, comp, a["amount"])
		"borrow": return borrow(world, comp, a["amount"])
		"market_study": return market_study(world, comp, a.get("free", false))
	return no("Commande inconnue.")


## Fait passer un trimestre : décisions des IA, simulation, événements du trimestre suivant,
## puis arrêt des comptes si la partie se termine.
static func advance(world: T.World) -> void:
	if Sl.ouvert(world):
		Sl.juger(world)                   # 0.18a4 : le Salon d'octobre, si le joueur n'a pas présenté sa vedette lui-même
	if world.regles_010():
		IA.nouveaux_venus(world)          # règles 0.10 : Bellandi s'installe en 1958
		if world.chaine:                  # 0.16a1 : le classement peut bouger
			IA.directions(world)
			IA.alliances(world)               # 0.16a5 : un groupe étranger relance celui que le premier a distancé
			if (D.REGLES_010.get("essor", {}).get("permis", []) as Array).any(func(t): return int(t) == world.t) and world.t < world.end_t - 4:
				world.news.append("La commune agrandit la zone industrielle : chaque constructeur peut demander un agrandissement de plus.")
	for c in world.active():
		if c.is_ai:
			IA.ai_decide(world, c)
			Caracteres.agir(world, c)          # 0.11a1 : le coup propre à chaque concurrent (règles 0.10)
	Cf.trancher(world)                   # 0.15a6 : les grandes décisions
	K.debut_de_trimestre(world)          # règles 0.9 : service de sécurité, coups bas des concurrents
	R.debut_de_trimestre(world)          # règles 0.9b : halls remis en ordre, agrandissements des concurrents
	E.run_quarter(world)
	E.update_events(world)
	O.fin_de_trimestre(world)
	E.close_books(world)
	Cr.fin_de_trimestre(world)           # 0.18a3 : vice de série, scandale
	Cf.actualiser(world)                 # 0.15a6 : ce que pèsent les décisions au trimestre qui s'ouvre


# ----------------------------------------------------------------------------- le Salon de l'automobile (0.18a4)
## Un grand stand pris en octobre, au même prix et avec le même effet que l'offre du printemps.
static func salon_stand(world: T.World, comp: T.Company) -> Dictionary:
	if not Sl.ouvert(world):
		return no("Le Salon ouvre en octobre.")
	if Sl.a_un_stand(world, comp):
		return no("Votre stand est déjà retenu.")
	if Sl.candidates(comp).is_empty():
		return no("Vous n'avez aucune voiture à exposer.")
	var cout := Sl.prix_stand(world)
	if comp.cash + maxf(0.0, comp.credit_line() - comp.debt) < cout:
		return no("Trésorerie et crédit insuffisants pour le stand.")
	E.book(comp, "promotion", cout)          # réglé avec les frais du trimestre
	comp.awareness = minf(1.0, comp.awareness + float(D.OFFRES["salon"]["notoriete"]))
	comp.stand_t = world.t
	return ok("Stand retenu au Salon, pour %s." % Fmt.money(cout), {"cost": cout})


## La voiture que le joueur met en vedette : le Salon se juge aussitôt.
static func salon_vedette(world: T.World, comp: T.Company, model) -> Dictionary:
	if not Sl.ouvert(world):
		return no("Le Salon ouvre en octobre, et son palmarès est déjà connu." if not Sl.palmares(world).is_empty() else "Le Salon ouvre en octobre.")
	if not Sl.a_un_stand(world, comp):
		return no("Il faut un stand pour présenter une voiture.")
	var m = comp.models[int(model)] if is_int(model) and int(model) >= 0 and int(model) < comp.models.size() else null
	if m == null or not Sl.candidates(comp).has(m):
		return no("Cette voiture n'est ni en vente ni à l'étude.")
	Sl.juger(world, {comp: m})
	return ok("La %s est présentée au Salon." % m.name)


# ----------------------------------------------------------------------------- utilitaires
## Vérité au sens de Python : null, "", 0 et false sont faux.
static func truthy(x) -> bool:
	match typeof(x):
		TYPE_NIL: return false
		TYPE_BOOL: return x
		TYPE_INT, TYPE_FLOAT: return x != 0
		TYPE_STRING: return not x.is_empty()
		TYPE_ARRAY, TYPE_DICTIONARY: return not x.is_empty()
	return true


static func is_int(x) -> bool:
	return typeof(x) == TYPE_INT or (typeof(x) == TYPE_FLOAT and is_finite(x) and x == floor(x))


static func get_model(comp: T.Company, mid):
	if is_int(mid):
		var i := int(mid)
		if i >= 0 and i < comp.models.size() and comp.models[i].active():
			return comp.models[i]
	return null


static func number(x, lo: float, hi: float) -> bool:
	return (typeof(x) == TYPE_INT or typeof(x) == TYPE_FLOAT) and lo <= x and x <= hi


## Somme mobilisable pour un investissement : trésorerie plus crédit disponible.
static func financing(comp: T.Company) -> float:
	return comp.cash + maxf(0.0, comp.credit_line() - comp.debt)


static func check_spec(world: T.World, comp: T.Company, body, engine, finish, options: Array):
	if not D.BODIES.has(body) or not D.FINISHES.has(finish) or not D.ENGINES.has(engine):
		return "Carrosserie, moteur ou finition inconnus."
	if not D.BODIES[body].engines.has(engine):
		return "Le moteur %s ne tient pas dans une %s." % [D.ENGINES[engine].name, D.BODIES[body].name.to_lower()]
	if world.an_moteur(engine) == 9999:
		return "Ce moteur n'existe que dans le jeu complet."
	if world.an_moteur(engine) > world.year():
		return "Le moteur %s n'est pas disponible avant %d." % [D.ENGINES[engine].name, D.ENGINES[engine].year]
	var missing := []
	var avail := comp.options_available()
	for o in options:
		if not avail.has(o):
			missing.append(o)
	if not missing.is_empty():
		return "Option non maîtrisée : " + ", ".join(missing) + "."
	for o in options:
		if not D.option_convient(body, o):
			return "%s : cette option ne se monte pas sur une carrosserie %s." % [D.TECH[o].name, D.BODIES[body].name.to_lower()]
	return null


# ----------------------------------------------------------------------------- fondation
static func found(world: T.World, comp: T.Company, capacity, dealers, lots = null) -> Dictionary:
	if comp.capacity:
		return no("L'entreprise est déjà fondée.")
	var caps := []
	for tier in D.FACTORY_TIERS:
		caps.append(tier[1])
	if not is_int(capacity) or not caps.has(int(capacity)):
		return no("Taille d'usine inconnue.")
	if typeof(dealers) != TYPE_ARRAY or dealers.size() != 2 or dealers[0] == dealers[1] \
			or not D.DISTRICT.has(dealers[0]) or not D.DISTRICT.has(dealers[1]):
		return no("Il faut deux quartiers distincts pour les concessions de départ.")
	var chosen := {}
	if world.regles != "0.6":
		if lots != null and typeof(lots) != TYPE_DICTIONARY:
			return no("Terrains de départ invalides.")
		for k in dealers:
			var id = lots.get(k) if lots != null else null
			if id == null:
				var free := E.free_lots(world, k)
				if free.is_empty():
					return no("Plus aucun terrain libre dans le quartier %s." % D.DISTRICT[k].name)
				id = free[0]
			var err := _lot_error(world, k, id)
			if err != "":
				return no(err)
			chosen[k] = id
		var extra := 0.0
		for k in chosen:
			extra += E.lot_supplement(world, chosen[k])
		var caps_cost := 0.0
		for tier in D.FACTORY_TIERS:
			if tier[1] == int(capacity):
				caps_cost = int(capacity) * D.FOUNDING_UNIT
		if D.START_ENVELOPE - caps_cost < extra:
			return no("L'enveloppe de départ ne couvre pas ces terrains.")
	elif lots != null:
		return no("Les terrains ne comptent pas dans cette partie.")
	E.found_company(comp, int(capacity))
	comp.dealers = [dealers[0], dealers[1]]
	if not chosen.is_empty():
		E.found_lots(world, comp, chosen)
	return ok("Usine de %d voitures par trimestre achetée, il reste %s." % [int(capacity), Fmt.money(comp.cash)],
			{"cash": comp.cash})


## 0.10a23 : la taille de l'usine se choisit après la première voiture. Permis seulement avant toute commande de
## modèle, au premier trimestre : c'est une fondation refaite à une autre taille, sans frais ni pénalité.
static func resize_foundation(world: T.World, comp: T.Company, capacity) -> Dictionary:
	if comp.capacity <= 0:
		return no("L'entreprise n'est pas encore fondée.")
	if world.t != 0 or not comp.models.is_empty():
		return no("L'usine ne se choisit plus : il faut l'agrandir ou la réduire.")
	var caps := []
	for tier in D.FACTORY_TIERS:
		caps.append(tier[1])
	if not is_int(capacity) or not caps.has(int(capacity)):
		return no("Taille d'usine inconnue.")
	if comp.cash + comp.factory_book - int(capacity) * D.FOUNDING_UNIT < 0:
		return no("L'enveloppe de départ ne couvre pas cette usine.")
	E.resize_foundation(comp, int(capacity))
	return ok("Usine de %d voitures par trimestre, il reste %s." % [int(capacity), Fmt.money(comp.cash)], {"cash": comp.cash})


# ----------------------------------------------------------------------------- gamme
static func design_model(world: T.World, comp: T.Company, name, body, engine, finish, price, options = [],
		immediate = false, ligne = null) -> Dictionary:
	var opts := D.ordered_options(options if typeof(options) == TYPE_ARRAY else [])
	var err = check_spec(world, comp, body, engine, finish, opts)
	if err != null:
		return no(err)
	if not number(price, 100, 1000000) or typeof(name) != TYPE_STRING or name.strip_edges().is_empty():
		return no("Nom ou prix invalide.")
	if truthy(immediate) and not comp.models.is_empty():
		return no("Seule la première voiture sort immédiatement.")
	if world.offres_actives():          # règles 0.8 : un nom désigne une seule voiture de la gamme
		for x in comp.models:
			if not x.retired and x.name == name.strip_edges():
				return no("Vous avez déjà une voiture appelée %s : choisissez un autre nom." % x.name)
	if not comp.in_dev().is_empty():
		return no("Un modèle est déjà en développement.")
	var lg := ""
	if world.lignes_actives():
		lg = E.ligne_par_defaut(world, comp) if ligne == null else str(ligne)
		if not D.LIGNES.has(lg):
			return no("Ligne de carrosserie inconnue.")
	elif ligne != null:
		return no("La ligne de carrosserie ne compte pas dans cette partie.")
	var spec := E.make_spec(body, engine, finish, opts, comp.passive_techs(), lg)
	var cost := spec.dev_cost(world.t)
	if cost > financing(comp):
		return no("Financement insuffisant pour ce développement.")
	var removed = E.replaced_by(comp, body)
	var m := E.order_model(world, comp, name.strip_edges(), spec, float(price), truthy(immediate), removed)
	if truthy(immediate):
		comp.spend = {}
		return ok("%s est en concession." % m.name, {"model": comp.model_id(m), "cost": cost, "replaces": null, "ready_in": 0})
	var msg := "%s sera commercialisé dans %d trimestres" % [m.name, D.DEV_QUARTERS]
	msg += (" et remplacera %s." % removed.name) if removed != null else "."
	return ok(msg, {"model": comp.model_id(m), "cost": cost,
			"replaces": comp.model_id(removed) if removed != null else null, "ready_in": D.DEV_QUARTERS})


## Fiche d'une version modernisée : [spec, null] ou [null, message d'erreur].
static func modernized_spec(world: T.World, comp: T.Company, m: T.Model, restyle, engine = null, finish = null,
		options = null) -> Array:
	if not (truthy(restyle) or truthy(engine)):
		return [null, "Il faut au moins un restylage ou un nouveau moteur."]
	if truthy(restyle) and m.generation >= D.MAX_GENERATIONS:
		return [null, "%s a déjà été restylé deux fois." % m.name]
	if finish != null and finish != m.spec.finish and not truthy(restyle):
		return [null, "Changer de finition demande un restylage."]
	var opts := D.ordered_options(m.spec.options if options == null else options)
	if opts.has("injection") and not m.spec.options.has("injection") and not truthy(engine):
		return [null, "L'injection demande un changement de moteur."]
	var new_engine = engine if truthy(engine) else m.spec.engine
	var new_finish = finish if truthy(finish) else m.spec.finish
	var err = check_spec(world, comp, m.spec.body, new_engine, new_finish, opts)
	if err != null:
		return [null, err]
	var passive: Array = m.spec.passive.duplicate()
	if truthy(engine) and comp.techs.has("oht") and not passive.has("oht"):
		passive.append("oht")
	passive.sort()
	return [E.make_spec(m.spec.body, new_engine, new_finish, opts, passive, m.spec.ligne), null]


static func modernize_model(world: T.World, comp: T.Company, model, restyle = false, engine = null, finish = null,
		options = null, price = null) -> Dictionary:
	var m = get_model(comp, model)
	if m == null:
		return no("Modèle inconnu ou indisponible.")
	if m.pending:
		return no("%s est déjà en cours de modernisation." % m.name)
	var r := modernized_spec(world, comp, m, restyle, engine, finish, options)
	if r[1] != null:
		return no(r[1])
	var spec: T.Spec = r[0]
	if price == null:
		price = m.price
	if not number(price, 100, 1000000):
		return no("Prix invalide.")
	var cost := E.modernize_cost(world, spec, truthy(restyle), truthy(engine))
	if cost > financing(comp):
		return no("Financement insuffisant.")
	E.modernize(world, comp, m, spec, float(price), truthy(restyle), truthy(engine))
	var delay := 2 if truthy(restyle) else 1
	return ok("Travaux lancés : la nouvelle version arrive dans %d trimestre(s). Les invendus de l'ancienne seront alors soldés à 60 %% de leur coût." % delay,
			{"cost": cost, "ready_in": delay})


static func retire(world: T.World, comp: T.Company, model) -> Dictionary:
	var m = get_model(comp, model)
	if m == null:
		return no("Modèle inconnu ou indisponible.")
	E.retire_model(world, comp, m)
	return ok("%s est retiré du catalogue." % m.name)


## Règles 0.10 : série anniversaire (édition numérotée) d'un modèle qui a fait carrière.
static func anniversary(world: T.World, comp: T.Company, model) -> Dictionary:
	var m = get_model(comp, model)
	if m == null:
		return no("Modèle inconnu ou indisponible.")
	var refus := E.serie_impossible(world, comp, m)
	if refus != "":
		return no(refus)
	var cout := E.cout_serie(world)
	E.book(comp, "promotion", cout)          # réglé avec les frais du trimestre (0.15a7 : il l'était deux fois)
	m.serie_t = world.t
	var p: Dictionary = D.REGLES_010["serie"]
	comp.awareness = minf(1.0, comp.awareness + float(p["notoriete"]))
	world.news.append("%s présente la série anniversaire de la %s : une édition numérotée, teinte et sellerie à part." % [comp.name, m.name])
	return ok("Série anniversaire de la %s : pendant %d trimestres, elle attire davantage d'acheteurs." % [m.name, int(p["duree"])])


## Règles 0.10 : abandon d'un modèle encore en développement (un prototype). Le modèle qu'il devait remplacer reste.
static func abandon_dev(world: T.World, comp: T.Company, model) -> Dictionary:
	if not world.regles_010():
		return no("On ne peut pas abandonner un prototype dans cette partie.")
	if not is_int(model) or int(model) < 0 or int(model) >= comp.models.size():
		return no("Modèle inconnu.")
	var m: T.Model = comp.models[int(model)]
	if m.dev_left <= 0 or m.retired:
		return no("Ce modèle n'est pas en développement.")
	var rendu := E.remboursement_abandon(m)
	comp.cash += rendu
	E.book(comp, "proceeds", rendu)
	E.book(comp, "disposal", rendu - m.book)
	m.cost_total -= rendu
	m.book = 0.0
	m.dev_left = 0
	m.retired = true
	m.pending = null
	return ok("Le prototype de la %s est abandonné%s." % [m.name, (" : le bureau d'études récupère %s" % Fmt.money(rendu)) if rendu > 0 else ""])


## Règles 0.10 : prêt de sauvetage, une fois par partie, quand la dette dépasse la ligne de crédit.
static func rescue_loan(world: T.World, comp: T.Company) -> Dictionary:
	if not E.sauvetage_possible(world, comp):
		return no("La banque ne propose pas de prêt de sauvetage." if comp.sauvetage_t < 0 else "La banque a déjà accordé son prêt de sauvetage.")
	var p: Dictionary = D.REGLES_010["sauvetage"]
	var montant := E.montant_sauvetage(comp)
	comp.debt = maxf(0.0, comp.debt - montant)
	comp.prets.append({"id": -1, "capital": montant, "restant": montant, "taux": float(p["taux"]),
			"echeances": int(p["echeances"]), "reste": int(p["echeances"])})
	comp.sauvetage_t = world.t
	comp.over_limit = 0
	comp.reputation = maxf(0.0, comp.reputation - float(p["reputation"]))
	world.news.append("La banque sauve %s : %s de dette transformés en prêt à long terme." % [comp.name, Fmt.money(montant)])
	return ok("Prêt de sauvetage : %s de dette deviennent un prêt de %d trimestres. Le compteur de la faillite repart de zéro." % [Fmt.money(montant), int(p["echeances"])])


## Règles 0.10 : un atelier de plus à l'usine (immobilisé avec elle).
static func build_workshop(world: T.World, comp: T.Company, kind) -> Dictionary:
	if not world.regles_010():
		return no("Les ateliers n'existent pas dans cette partie.")
	if typeof(kind) != TYPE_STRING or kind == "doc" or not D.REGLES_010["ateliers"].has(kind):
		return no("Atelier inconnu.")
	if comp.ateliers.has(kind):
		return no("L'usine a déjà cet atelier.")
	if comp.capacity <= 0:
		return no("Il faut d'abord une usine.")
	var a: Dictionary = D.REGLES_010["ateliers"][kind]
	var prix := E.prix_atelier(world, kind)
	if prix > comp.cash + maxf(0.0, comp.credit_line() - comp.debt):
		return no("Trésorerie et crédit insuffisants (%s)." % Fmt.money(prix))
	E.batir_atelier(world, comp, kind)
	return ok("%s : c'est fait (%s). %s" % [a["nom"], Fmt.money(prix), a["effet"]])


static func set_price(world: T.World, comp: T.Company, model, price) -> Dictionary:
	var m = get_model(comp, model)
	if m == null or not number(price, 100, 1000000):
		return no("Modèle ou prix invalide.")
	m.price = float(price)
	return ok("%s : %s." % [m.name, Fmt.money(m.price)])


static func set_production(world: T.World, comp: T.Company, model, auto = true, target = 0) -> Dictionary:
	var m = get_model(comp, model)
	if m == null or not number(target, 0, 1000000):
		return no("Modèle ou quantité invalide.")
	m.auto_prod = truthy(auto)
	if not truthy(auto):
		m.target = int(target)
	return ok("%s : production %s" % [m.name, "automatique." if truthy(auto) else "de %d par trimestre." % m.target])


# ----------------------------------------------------------------------------- réseau et usine
static func dealer_open(world: T.World, comp: T.Company, district, lot = null, mise = 0.0) -> Dictionary:
	if D.DISTRICT.has(district) and comp.dealers.has(district) and world.annexes_actives():
		return _annexe(world, comp, district, lot, mise)
	if not D.DISTRICT.has(district) or comp.dealers.has(district):
		return no("Quartier inconnu ou concession déjà ouverte.")
	if world.regles == "0.6":
		if lot != null:
			return no("Les terrains ne comptent pas dans cette partie.")
		if comp.cash < D.DEALER_OPEN:
			return no("Trésorerie insuffisante.")
		E.open_dealer(comp, district)
		return ok("Concession ouverte : %s." % D.DISTRICT[district].name)
	if lot == null:
		var free := E.free_lots(world, district)
		if free.is_empty():
			return no("Plus aucun terrain libre dans ce quartier.")
		lot = free[0]
	var err := _lot_error(world, district, lot)
	if err != "":
		return no(err)
	if E.a_raser(world, lot):
		return _racheter(world, comp, district, lot)
	var cost: float = E.prix_terrain(world, comp, lot)
	var enchere := _enchere(world, comp, lot, mise)
	if enchere != "":
		return no(enchere)
	if number(mise, 0, 1e12):
		cost = maxf(cost, float(mise))
	if comp.cash < cost:
		return no("Trésorerie insuffisante : ce terrain coûte %s." % Fmt.money(cost))
	E.open_dealer(comp, district, lot, cost)
	E.noter_terrain(world, comp, lot, cost)
	return ok("Concession ouverte : %s, pour %s." % [D.DISTRICT[district].name, Fmt.money(cost)], {"lot": lot, "cost": cost})


## 0.18a1 : une concession à la place d'un îlot de maisons. Un seul chantier de ce genre à la fois.
static func _racheter(world: T.World, comp: T.Company, district: String, lot: String) -> Dictionary:
	if not E.rachetables(world, district).has(lot):
		return no("Cet îlot n'est pas à vendre.")
	if not comp.rachats.is_empty():
		return no("Vous démolissez déjà un îlot : un seul à la fois.")
	var cost: float = E.prix_terrain(world, comp, lot)
	if comp.cash < cost:
		return no("Trésorerie insuffisante : racheter et raser cet îlot coûte %s." % Fmt.money(cost))
	E.racheter(world, comp, lot, cost)
	return ok("Îlot racheté pour %s : on démolit ce trimestre, la concession ouvre au suivant." % Fmt.money(cost), {"lot": lot, "cost": cost, "rachat": true})


## 0.15a7 : ce terrain a-t-il un autre preneur, que cette mise ne décourage pas ? "" : il est à nous à ce prix.
static func _enchere(world: T.World, comp: T.Company, lot: String, mise) -> String:
	var r := En.rival(world, comp, lot)
	if r.is_empty():
		return ""
	if not number(mise, 0, 1e12) or float(mise) < E.prix_terrain(world, comp, lot) or En.riposte(r, float(mise)) > 0.0:
		return "%s veut aussi ce terrain : il part aux enchères." % r["qui"].name
	return ""


## 0.15a7 : on laisse le terrain au concurrent, qui l'achète un cran au-dessus de notre dernière mise.
static func enchere_ceder(world: T.World, comp: T.Company, lot, mise) -> Dictionary:
	if typeof(lot) != TYPE_STRING or not number(mise, 0, 1e12):
		return no("Terrain inconnu.")
	var r := En.rival(world, comp, lot)
	if r.is_empty():
		return no("Personne d'autre ne veut de ce terrain.")
	var qui: T.Company = r["qui"]
	var prix: float = maxf(float(r["prix"]), En.riposte(r, float(mise)) if float(mise) > 0.0 else 0.0)
	var q: String = D.LOTS[lot].district
	E.open_dealer(qui, q, lot, prix)
	E.noter_terrain(world, qui, lot, prix)
	if world.reseau_actif():
		R.regler(world, qui)
	world.news.append("%s emporte le terrain du quartier %s, pour %s." % [qui.name, D.DISTRICT[q].name, Fmt.money(prix)])
	return ok("%s emporte le terrain, pour %s." % [qui.name, Fmt.money(prix)], {"qui": qui.name, "prix": prix})


# ----------------------------------------------------------------------------- l'étranger et les banques (0.15a7)
static func agence_ouvrir(world: T.World, comp: T.Company, pays) -> Dictionary:
	var x := Ex.un_pays(String(pays))
	if not Ex.actif(world) or x.is_empty() or not Ex.ouvert(world, x):
		return no("Ce pays ne s'ouvre pas à vous.")
	if comp.export.has(x["cle"]):
		return no("Vous y êtes déjà.")
	var prix := Ex.prix_agence(world, x)
	if comp.cash < prix:
		return no("Trésorerie insuffisante : l'agence coûte %s." % Fmt.money(prix))
	E.book(comp, "promotion", prix)          # réglée avec les frais du trimestre
	comp.export[x["cle"]] = {"t": world.t, "noto": float(Ex.p()["notoriete"]), "vendues": 0, "marge": 0.0}
	return ok("%s ouvre une agence à %s, pour %s." % [comp.name, x["ville"], Fmt.money(prix)])


static func agence_fermer(world: T.World, comp: T.Company, pays) -> Dictionary:
	if not comp.export.has(String(pays)):
		return no("Aucune agence dans ce pays.")
	comp.export.erase(String(pays))
	return ok("L'agence de %s est fermée." % Ex.un_pays(String(pays))["ville"])


static func banque(world: T.World, comp: T.Company, cle, montant) -> Dictionary:
	var b := Bq.une(String(cle))
	if not world.chaine or b.is_empty():
		return no("Banque inconnue.")
	var non := Bq.refus(comp, b)
	if non != "":
		return no("%s : %s" % [b["nom"], non])
	if not number(montant, 10000, Bq.plafond(comp, b) + 0.5):
		return no("%s prête %s au plus." % [b["nom"], Fmt.money(Bq.plafond(comp, b))])
	comp.cash += float(montant)
	E.book(comp, "pret", float(montant))
	comp.prets.append({"id": -2, "banque": b["cle"], "capital": float(montant), "restant": float(montant), "taux": Bq.taux(world, b),
			"echeances": int(b["echeances"]), "reste": int(b["echeances"])})
	return ok("%s vous prête %s sur %d trimestres." % [b["nom"], Fmt.money(montant), int(b["echeances"])])


static func banque_solder(world: T.World, comp: T.Company, cle) -> Dictionary:
	var x := Bq.pret(comp, String(cle))
	if x.is_empty():
		return no("Aucun prêt en cours dans cette banque.")
	if comp.cash < float(x["restant"]):
		return no("Il reste %s à rembourser." % Fmt.money(x["restant"]))
	comp.cash -= float(x["restant"])
	comp.spend["pret"] = comp.spend.get("pret", 0.0) - float(x["restant"])
	var solde: float = x["restant"]
	comp.prets.erase(x)
	return ok("Prêt soldé : %s remboursés d'un coup." % Fmt.money(solde))


static func _lot_error(world: T.World, district: String, lot) -> String:
	if typeof(lot) != TYPE_STRING or not D.LOTS.has(lot):
		return "Terrain inconnu."
	if D.LOTS[lot].district != district:
		return "Ce terrain n'est pas dans le quartier %s." % D.DISTRICT[district].name
	if E.lot_owner(world, lot) != null:
		return "Ce terrain est déjà occupé."
	return ""


## Règles 0.9g : une concession de plus dans un quartier où l'on en a déjà une.
static func _annexe(world: T.World, comp: T.Company, district, lot, mise = 0.0) -> Dictionary:
	if lot == null:
		var free := E.free_lots(world, district)
		if free.is_empty():
			return no("Plus aucun terrain libre dans ce quartier.")
		lot = free[0]
	if not D.LOTS.has(lot) or D.LOTS[lot].district != district:
		return no("Ce terrain n'est pas dans le quartier %s." % D.DISTRICT[district].name)
	if E.lot_owner(world, lot) != null:
		return no("Ce terrain est déjà occupé.")
	if E.a_raser(world, lot):
		return _racheter(world, comp, district, lot)
	var cost: float = E.prix_terrain(world, comp, lot)
	var enchere := _enchere(world, comp, lot, mise)
	if enchere != "":
		return no(enchere)
	if number(mise, 0, 1e12):
		cost = maxf(cost, float(mise))
	if comp.cash < cost:
		return no("Trésorerie insuffisante : ce terrain coûte %s." % Fmt.money(cost))
	E.open_annex(comp, district, lot, cost)
	E.noter_terrain(world, comp, lot, cost)
	return ok("Deuxième concession ouverte : %s, pour %s." % [D.DISTRICT[district].name, Fmt.money(cost)], {"lot": lot, "cost": cost, "annexe": true})


## Règles 0.9g : lance une campagne de publicité de 1 à 4 trimestres ; sa cible dépend de son genre (un modèle, désigné par
## son nom d'origine ; un quartier où l'on a une concession ; rien).
static func campaign_start(world: T.World, comp: T.Company, type, duree, cible = null) -> Dictionary:
	if not world.campagnes_actives():
		return no("Les campagnes ne comptent pas dans cette partie.")
	if not D.CAMPAGNES.has(type):
		return no("Campagne inconnue.")
	var p: Dictionary = D.CAMPAGNES[type]
	if world.year() < int(p.get("annee", 0)):
		return no("%s : pas avant %d." % [p["nom"], int(p["annee"])])
	if p.get("complet", false) and not world.suite_active():
		return no("Campagne inconnue.")
	if world.t < int(p.get("des_t", 0)):             # 0.17a1 : la réclame de marques entre à la télévision le 1er octobre 1968
		return no("%s : pas avant octobre %d." % [p["nom"], D.START_YEAR + int(p["des_t"]) / 4])
	if not number(duree, 1, int(p.get("duree_max", 4))):
		return no("Durée invalide : de 1 à %d trimestres." % int(p.get("duree_max", 4)))
	var c_ok := ""
	match str(p.get("cible", "aucune")):
		"modele":
			for m in comp.active_models():
				if m.base_name == cible or m.name == cible:
					c_ok = m.base_name
			if c_ok == "":
				return no("Choisissez une de vos voitures en vente.")
		"quartier":
			if typeof(cible) != TYPE_STRING or not comp.dealers.has(cible):
				return no("Choisissez un quartier où vous avez une concession.")
			c_ok = cible
	for x in comp.campagnes:
		if x["type"] == type and x["cible"] == c_ok:
			return no("Cette campagne est déjà en cours.")
	if comp.cash < float(p["cout"]):
		return no("Trésorerie insuffisante.")
	comp.campagnes.append({"type": type, "cible": c_ok, "reste": int(duree)})
	return ok("%s lancée pour %d trimestre%s : %s par trimestre." % [p["nom"], int(duree), "s" if int(duree) > 1 else "", Fmt.money(float(p["cout"]))])


## Règles 0.9g : une enveloppe au maire. Il facilite les choses pendant un an (terrains et loyers des concessions),
## jusqu'à ce qu'un journaliste s'en mêle.
static func bribe(world: T.World, comp: T.Company) -> Dictionary:
	if not world.pot_de_vin_actif():
		return no("Le maire ne reçoit pas d'enveloppes dans cette partie.")
	var p := D.POT_DE_VIN
	if world.t - comp.enveloppe_t < int(p.get("delai", 4)):
		return no("Le maire ne veut pas vous revoir avant un an.")
	var cout := float(p.get("cout", 40000))
	if comp.cash < cout:
		return no("Trésorerie insuffisante.")
	E.book(comp, "coups", cout)              # payé avec le trimestre, comme les coups bas
	comp.enveloppe_t = world.t
	comp.faveur_t = world.t + int(p.get("duree", 4)) - 1
	return ok("Enveloppe remise au maire (%s) : terrains de la commune moins chers de %d %% et loyers des concessions allégés de %d %% pendant %d trimestres, tant que la presse n'en sait rien." % [
			Fmt.money(cout), int(round(100 * float(p.get("remise_terrain", 0.2)))), int(round(100 * float(p.get("remise_frais", 0.25)))), int(p.get("duree", 4))])


## Règles 0.9g : une équipe d'ingénieurs de plus (salaire fixe par trimestre), pour mener un programme en parallèle.
static func lab_hire(world: T.World, comp: T.Company) -> Dictionary:
	if not world.labos_actifs():
		return no("Une seule équipe de recherche dans cette partie.")
	if comp.labos.size() >= int(D.EQUIPES_RD.get("max", 2)):
		return no("Le bureau d'études ne peut pas accueillir d'autre équipe.")
	comp.labos.append({"tech": "", "budget": 0.0})
	return ok("Nouvelle équipe d'ingénieurs : %s de salaires par trimestre." % Fmt.money(E.salaire_labo(world)))


static func lab_fire(world: T.World, comp: T.Company, index) -> Dictionary:
	if not number(index, 0, comp.labos.size() - 1):
		return no("Équipe inconnue.")
	var l: Dictionary = comp.labos[int(index)]
	comp.labos.remove_at(int(index))
	return ok("Équipe dissoute%s : ce qu'elle a investi reste acquis." % ((" (programme %s)" % D.TECH[l["tech"]].name) if l["tech"] != "" else ""))


## Programme et budget d'une équipe en plus ; tech "" la met en attente, "keep" ne change pas le programme.
static func lab_set(world: T.World, comp: T.Company, index, tech = "keep", budget = null) -> Dictionary:
	if not number(index, 0, comp.labos.size() - 1):
		return no("Équipe inconnue.")
	var l: Dictionary = comp.labos[int(index)]
	if tech != "keep":
		if tech == null or tech == "":
			l["tech"] = ""
		else:
			if not D.TECH.has(tech) or comp.techs.has(tech):
				return no("Technologie inconnue ou déjà maîtrisée.")
			if world.an_tech(tech) > world.year() + 1:
				return no("Trop tôt : cette technologie n'est pas encore à portée.")
			if not E.tech_terms(world, comp, tech)[0]:
				return no("Un brevet du concurrent vous en interdit l'accès pour l'instant.")
			if comp.research == tech or comp.labos.any(func(x): return x != l and x["tech"] == tech):
				return no("Une autre équipe mène déjà ce programme.")
			l["tech"] = tech
	if budget != null:
		if not number(budget, 0, 10000000):
			return no("Budget invalide.")
		l["budget"] = float(budget)
	return ok("Équipe %d : %s, %s par trimestre." % [int(index) + 2, D.TECH[l["tech"]].name if l["tech"] != "" else "sans programme", Fmt.money(float(l["budget"]))])


static func campaign_stop(world: T.World, comp: T.Company, index) -> Dictionary:
	if not number(index, 0, comp.campagnes.size() - 1):
		return no("Campagne inconnue.")
	var x: Dictionary = comp.campagnes[int(index)]
	comp.campagnes.remove_at(int(index))
	return ok("%s arrêtée." % D.CAMPAGNES[x["type"]]["nom"])


static func annex_close(world: T.World, comp: T.Company, lot) -> Dictionary:
	for a in comp.annexes:
		if a["lot"] == lot:
			E.close_annex(comp, lot)
			return ok("Concession fermée : %s." % D.DISTRICT[a["q"]].name)
	return no("Ce terrain n'est pas une de vos concessions en plus.")


static func dealer_close(world: T.World, comp: T.Company, district) -> Dictionary:
	if not comp.dealers.has(district):
		return no("Vous n'avez pas de concession dans ce quartier.")
	if world.annexes_actives() and comp.halls.has(district) and comp.halls[district].get("atelier", false):
		R.fermer_atelier(world, comp, district)      # règles 0.9g : l'atelier sort du bilan pour sa propre valeur (audit 0.9a7)
	E.close_dealer(comp, district)
	return ok("Concession fermée : %s." % D.DISTRICT[district].name)


static func change_capacity(world: T.World, comp: T.Company, delta) -> Dictionary:
	if typeof(delta) == TYPE_BOOL or not is_int(delta) or int(delta) == 0:
		return no("Variation de capacité invalide.")
	var dl := int(delta)
	if dl > 0:
		if E.agrandissements_restants(world, comp) == 0:
			return no("Le terrain de l'usine est plein : elle a fait tous ses agrandissements.")
		if dl > E.pas_maxi_usine(world):
			return no("Un agrandissement ne dépasse pas %d places." % E.pas_maxi_usine(world))
		if dl * D.CAPEX_UNIT > comp.cash:
			return no("Trésorerie insuffisante.")
		E.buy_capacity(comp, dl)
		if world.regles_010():
			comp.agrandissements += 1
		return ok("Extension commandée : +%d voitures/trim. au prochain trimestre." % dl)
	if comp.capacity - Us.places_sites(comp) + dl < 50:
		return no("L'usine ne peut pas descendre sous 50 voitures par trimestre.")
	E.sell_capacity(comp, -dl)
	return ok("Capacité ramenée à %d voitures/trim." % comp.capacity)


# ----------------------------------------------------------------------------- le choix industriel (0.15a3)
static func choix_industriel(world: T.World, comp: T.Company, choix) -> Dictionary:
	if typeof(choix) != TYPE_STRING or not choix in ["moderne", "seconde"]:
		return no("Choix inconnu.")
	var tm := E.industrie_termes(world, comp, choix)
	if not tm["possible"]:
		return no(tm["raison"])
	if financing(comp) < tm["cout"]:
		return no("Financement insuffisant : il faut %s." % Fmt.money(tm["cout"]))
	E.lancer_industrie(world, comp, choix)
	return ok("%s : %s, %d trimestres de travaux." % [D.REGLES_010["industrie"][choix]["nom"], Fmt.money(tm["cout"]), int(tm["delai"])], {"cost": tm["cout"]})


# ----------------------------------------------------------------------------- l'usine (0.15a5, moteur/usine.gd)
static func _pas_de_chaine(world: T.World, comp: T.Company) -> String:
	if not world.chaine:
		return "Cette partie garde l'usine d'avant la 0.15a5."
	return "Il faut une usine." if comp.capacity <= 0 else ""


static func chaine_equipes(world: T.World, comp: T.Company, equipes) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	if equipes == null:
		comp.equipes = []
		return ok("Le directeur d'usine répartit les équipes.")
	if typeof(equipes) != TYPE_ARRAY or equipes.size() != 5:
		return no("Il faut un nombre d'équipes pour chacun des cinq postes.")
	var tot := 0
	var propre := []
	for x in equipes:
		if typeof(x) == TYPE_BOOL or not is_int(x) or int(x) < 1:
			return no("Il faut au moins une équipe à chaque poste.")
		propre.append(int(x))
		tot += int(x)
	if tot != int(Us.p()["equipes"]):
		return no("L'usine compte %d équipes, ni plus ni moins." % int(Us.p()["equipes"]))
	comp.equipes = propre
	return ok("Équipes réparties.")


static func chaine_machine(world: T.World, comp: T.Company, poste) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	if typeof(poste) != TYPE_STRING or not Us.POSTES.has(poste):
		return no("Poste inconnu.")
	if comp.machines.has(poste):
		return no("Ce poste a déjà sa machine.")
	var prix := Us.prix_machine(world, comp)
	if prix > financing(comp):
		return no("Financement insuffisant : il faut %s." % Fmt.money(prix))
	comp.cash -= prix
	comp.factory_book += prix
	E.book(comp, "capex", prix)
	comp.machines.append(poste)
	return ok("%s installé%s : le poste va %d %% plus vite." % [Us.p()["machines"][poste], "e" if poste == "emboutissage" else "", int(round(100 * (float(Us.p()["machine"]["debit"]) - 1.0)))], {"cost": prix})


static func chaine_cadence(world: T.World, comp: T.Company, cadence) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	if typeof(cadence) != TYPE_STRING or not (cadence == "" or Us.p()["cadences"].has(cadence)):
		return no("Cadence inconnue.")
	comp.cadence = cadence
	return ok("Cadence %s." % (String(Us.p()["cadences"][cadence]["nom"]).to_lower() if cadence != "" else "normale"))


static func parc_agrandir(world: T.World, comp: T.Company) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	if comp.parc_plus >= int(Us.p()["parc"]["maxi"]):
		return no("Le parc a pris toute la place qu'il pouvait.")
	var prix := Us.prix_parc(world, comp)
	if prix > financing(comp):
		return no("Financement insuffisant : il faut %s." % Fmt.money(prix))
	comp.cash -= prix
	comp.factory_book += prix
	E.book(comp, "capex", prix)
	comp.parc_plus += 1
	return ok("Le parc passe à %d places." % Us.places_parc(world, comp), {"cost": prix})


static func parc_garnir(world: T.World, comp: T.Company, on) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	comp.lisser = truthy(on)
	return ok("L'usine garnit le parc quand la demande faiblit." if comp.lisser else "L'usine suit la demande.")


static func usine_batir(world: T.World, comp: T.Company, site, places) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	if typeof(site) != TYPE_STRING or typeof(places) == TYPE_BOOL or not is_int(places):
		return no("Terrain ou taille inconnus.")
	var dv := Us.devis(world, comp, site, int(places), E.part_ville(world, comp))
	if not dv["possible"]:
		return no(dv["raison"])
	if dv["cout"] > financing(comp):
		return no("Financement insuffisant : il faut %s." % Fmt.money(dv["cout"]))
	comp.cash -= dv["cout"]
	comp.factory_book += dv["cout"]
	E.book(comp, "capex", dv["cout"])
	comp.sites.append({"site": site, "places": int(places), "reste": int(dv["delai"]), "corps": "", "part": 1.0})
	return ok("Usine de %s commandée : %s, %d trimestres de chantier." % [Us.p()["sites"][site]["nom"], Fmt.money(dv["cout"]), int(dv["delai"])], {"cost": dv["cout"], "ready_in": int(dv["delai"])})


static func usine_corps(world: T.World, comp: T.Company, site, corps = "") -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	var s := Us.site(comp, String(site))
	if s.is_empty() or s.get("ia", false):
		return no("Vous n'avez pas d'usine sur ce terrain.")
	if typeof(corps) != TYPE_STRING or not (corps == "" or D.BODIES.has(corps)):
		return no("Carrosserie inconnue.")
	s["corps"] = corps
	s["part"] = 1.0
	return ok("L'usine de %s fabrique %s." % [Us.p()["sites"][site]["nom"], ("seulement des carrosseries « %s »" % D.BODIES[corps].name.to_lower()) if corps != "" else "toute la gamme"])


## Revente d'une usine en service : 30 % du neuf, terrain compris ; l'écart avec sa valeur au bilan passe en résultat.
static func usine_vendre(world: T.World, comp: T.Company, site) -> Dictionary:
	var refus := _pas_de_chaine(world, comp)
	if refus != "":
		return no(refus)
	var s := Us.site(comp, String(site))
	if s.is_empty() or s.get("ia", false):
		return no("Vous n'avez pas d'usine sur ce terrain.")
	if s["reste"] > 0:
		return no("Le chantier n'est pas fini.")
	var n := int(s["places"])
	var nbv: float = comp.factory_book * n / comp.capacity
	var prix: float = round(0.3 * (n * float(Us.p()["cout_place"]) + float(Us.p()["sites"][site]["terrain"])) / 1000.0) * 1000.0
	comp.capacity -= n
	comp.factory_book -= nbv
	comp.cash += prix
	E.book(comp, "proceeds", prix)
	E.book(comp, "disposal", prix - nbv)
	comp.sites.erase(s)
	return ok("Usine de %s vendue %s." % [Us.p()["sites"][site]["nom"], Fmt.money(prix)])


## 0.15a6 : la grande décision du trimestre (moteur/carrefours.gd).
static func carrefour(world: T.World, comp: T.Company, choix) -> Dictionary:
	var f := Cf.du_moment(world, comp)
	if f.is_empty():
		return no("Rien à trancher ce trimestre.")
	var o := Cf.option(f["cle"], String(choix))
	if o.is_empty():
		return no("Choix inconnu.")
	var prix := Cf.cout(world, comp, o)
	if prix > financing(comp):
		return no("Financement insuffisant : il faut %s." % Fmt.money(prix))
	Cf.choisir(world, comp, f["cle"], String(choix))
	if prix > 0.0:
		E.book(comp, "carrefour", prix)          # payée avec les frais du trimestre
	return ok("%s : %s" % [f["titre"], o["nouvelle"]], {"cost": prix})


# ----------------------------------------------------------------------------- recherche, publicité, banque
## 0.18a3 : les essais d'endurance, 0 sans, 1 courants, 2 poussés (moteur/crises.gd).
static func set_endurance(world: T.World, comp: T.Company, niveau) -> Dictionary:
	if Cr.p(world).is_empty() or not is_int(niveau) or int(niveau) < 0 or int(niveau) > 2:
		return no("Ces essais n'existent pas dans cette partie.")
	comp.endurance = int(niveau)
	Cf.recalculer(world, comp)
	return ok("%s : %s par trimestre." % [Cr.p(world)["endurance"][Cr.NIVEAUX[int(niveau)]]["nom"], Fmt.money(Cr.cout_endurance(world, comp))])


static func set_research(world: T.World, comp: T.Company, tech) -> Dictionary:
	if tech == null:
		comp.research = null
		return ok("Recherche suspendue.")
	if not D.TECH.has(tech) or comp.techs.has(tech):
		return no("Technologie inconnue ou déjà maîtrisée.")
	if world.an_tech(tech) > world.year() + 1:
		return no("Trop tôt : cette technologie n'est pas encore à portée.")
	if not E.tech_terms(world, comp, tech)[0]:
		return no("Un brevet du concurrent vous en interdit l'accès pour l'instant.")
	if comp.labos.any(func(x): return x["tech"] == tech):
		return no("Une autre équipe mène déjà ce programme.")
	comp.research = tech
	return ok("Programme lancé : %s." % D.TECH[tech].name)


static func set_rd_budget(world: T.World, comp: T.Company, amount) -> Dictionary:
	if not number(amount, 0, 10000000):
		return no("Budget invalide.")
	comp.rd_budget = float(amount)
	return ok("Budget de recherche : %s par trimestre." % Fmt.money(amount))


static func set_ad_budget(world: T.World, comp: T.Company, amount) -> Dictionary:
	if not number(amount, 0, 10000000):
		return no("Budget invalide.")
	comp.ad_budget = float(amount)
	return ok("Budget publicitaire : %s par trimestre." % Fmt.money(amount))


static func borrow(world: T.World, comp: T.Company, amount) -> Dictionary:
	if not number(amount, -1e12, 1e12) or amount == 0:
		return no("Montant invalide.")
	if amount > 0 and amount > maxf(0.0, comp.credit_line() - comp.debt) + 1e-6:
		return no("Ce montant dépasse votre ligne de crédit.")
	if amount < 0 and -amount > minf(comp.debt, comp.cash) + 1e-6:
		return no("Remboursement supérieur à la dette ou à la trésorerie.")
	comp.debt += amount
	comp.cash += amount
	return ok("%s de %s. Dette : %s." % ["Emprunt" if amount > 0 else "Remboursement", Fmt.money(absf(amount)),
			Fmt.money(comp.debt)])


# ----------------------------------------------------------------------------- coups bas (règles 0.9)
static func coup(world: T.World, comp: T.Company, kind, target) -> Dictionary:
	if not world.coups_actifs():
		return no("Ces pratiques n'existent pas dans cette partie.")
	if typeof(kind) != TYPE_STRING or not K.TYPES.has(kind) or typeof(target) != TYPE_STRING:
		return no("Coup inconnu.")
	var cible: T.Company = null
	for c in world.companies:
		if c != null and c.name == target:
			cible = c
	var r := K.lancer(world, comp, kind, cible)
	if not r.get("ok", false):
		return no(r.get("message", "Coup impossible."))
	return ok(r["message"], {"reussi": r["reussi"], "decouvert": r["decouvert"], "cout": r["cout"]})


static func set_security(world: T.World, comp: T.Company, on) -> Dictionary:
	if not world.coups_actifs():
		return no("Ce service n'existe pas dans cette partie.")
	comp.securite = truthy(on)
	return ok(("Service de sécurité engagé : %s par trimestre." % Fmt.money(K.cout_securite(world))) if comp.securite else "Service de sécurité congédié.")


# ----------------------------------------------------------------------------- concessions une par une (règles 0.9b)
static func _hall(world: T.World, comp: T.Company, district):
	if not world.reseau_actif():
		return "Les concessions ne se règlent pas une par une dans cette partie."
	if typeof(district) != TYPE_STRING or not comp.dealers.has(district):
		return "Vous n'avez pas de concession dans ce quartier."
	R.regler(world, comp)
	return comp.halls[district]


## Choisit les modèles exposés dans le hall (rangs dans la liste des modèles) ; sans liste, le hall redevient
## automatique : les modèles les plus demandés par les acheteurs que sert la concession.
static func set_showroom(world: T.World, comp: T.Company, district, models) -> Dictionary:
	var h = _hall(world, comp, district)
	if h is String:
		return no(h)
	if models == null or (models is String and models == "auto"):
		h["auto"] = true
		return ok("%s : le hall est tenu automatiquement." % D.DISTRICT[district].name)
	if typeof(models) != TYPE_ARRAY:
		return no("Liste de modèles invalide.")
	if models.size() > int(h["places"]):
		return no("Ce hall n'a que %d places." % int(h["places"]))
	var bases := []
	var noms := []
	for mid in models:
		var m = get_model(comp, mid)
		if m == null or bases.has(m.base_name):
			return no("Modèle inconnu, retiré ou cité deux fois.")
		bases.append(m.base_name)
		noms.append(m.name)
	h["auto"] = false
	h["vitrine"] = bases
	return ok("%s expose : %s." % [D.DISTRICT[district].name, ", ".join(noms) if not noms.is_empty() else "rien"])


static func set_discount(world: T.World, comp: T.Company, district, rate) -> Dictionary:
	var h = _hall(world, comp, district)
	if h is String:
		return no(h)
	if typeof(rate) != TYPE_INT and typeof(rate) != TYPE_FLOAT:
		return no("Taux invalide.")
	for x in D.RESEAU["remises"]:
		if absf(float(x) - float(rate)) < 1e-6:
			h["remise"] = float(x)
			if float(x) <= 0:
				return ok("%s : plus de remise." % D.DISTRICT[district].name)
			return ok("%s : remise de %d %% sur tous les modèles." % [D.DISTRICT[district].name, int(round(100.0 * float(x)))])
	return no("Remise possible : 0, 3, 5, 8 ou 10 %.")


static func enlarge_hall(world: T.World, comp: T.Company, district) -> Dictionary:
	var h = _hall(world, comp, district)
	if h is String:
		return no(h)
	var cout := R.cout_agrandir(world, comp, district)
	if cout < 0:
		return no("Ce hall ne peut plus s'agrandir : %d places." % int(h["places"]))
	if comp.cash < cout:
		return no("Trésorerie insuffisante : l'agrandissement coûte %s." % Fmt.money(cout))
	R.agrandir(world, comp, district)
	return ok("%s : le hall passe à %d places, pour %s." % [D.DISTRICT[district].name, int(h["places"]), Fmt.money(cout)], {"cost": cout})


# ----------------------------------------------------------------------------- ateliers (règles 0.9c)
static func _atelier(world: T.World, comp: T.Company, district):
	if not world.apres_vente_actif():
		return "Les concessions n'ont pas d'atelier dans cette partie."
	return _hall(world, comp, district)


static func open_garage(world: T.World, comp: T.Company, district, tariff) -> Dictionary:
	var h = _atelier(world, comp, district)
	if h is String:
		return no(h)
	if h["atelier"]:
		return no("Cette concession a déjà son atelier.")
	if typeof(tariff) != TYPE_STRING or not D.TARIFS_ATELIER.has(tariff):
		return no("Tarif inconnu : modere, normal ou eleve.")
	var prix := R.cout_atelier(world)
	if comp.cash < prix:
		return no("Trésorerie insuffisante : l'atelier coûte %s." % Fmt.money(prix))
	R.ouvrir_atelier(world, comp, district, tariff)
	return ok("%s : atelier ouvert pour %s, tarif %s." % [D.DISTRICT[district].name, Fmt.money(prix), String(D.APRES_VENTE["tarifs"][tariff]["nom"]).to_lower()], {"cost": prix})


static func close_garage(world: T.World, comp: T.Company, district) -> Dictionary:
	var h = _atelier(world, comp, district)
	if h is String:
		return no(h)
	if not h["atelier"]:
		return no("Cette concession n'a pas d'atelier.")
	var perte := R.fermer_atelier(world, comp, district)
	return ok("%s : atelier fermé ; %s de valeur comptable perdus." % [D.DISTRICT[district].name, Fmt.money(perte)])


static func set_garage_tariff(world: T.World, comp: T.Company, district, tariff) -> Dictionary:
	var h = _atelier(world, comp, district)
	if h is String:
		return no(h)
	if not h["atelier"]:
		return no("Cette concession n'a pas d'atelier.")
	if typeof(tariff) != TYPE_STRING or not D.TARIFS_ATELIER.has(tariff):
		return no("Tarif inconnu : modere, normal ou eleve.")
	h["tarif"] = tariff
	return ok("%s : tarif d'atelier %s." % [D.DISTRICT[district].name, String(D.APRES_VENTE["tarifs"][tariff]["nom"]).to_lower()])


# ----------------------------------------------------------------------------- décisions permanentes (règles 0.8a15)
## Outillage, savoir-faire ou essai de presse, décidés par l'entreprise au plein tarif : la décision devient une offre
## acceptée sur-le-champ (mêmes effets, mêmes contrôles, même confirmation que l'occasion d'un personnage).
static func decide(world: T.World, comp: T.Company, kind, arg) -> Dictionary:
	if not world.offres_actives():
		return no("Cette décision n'existe pas dans cette partie.")
	if typeof(kind) != TYPE_STRING or not (kind in ["outillage", "transfert", "essai"]):
		return no("Décision inconnue.")
	var o := O.permanente(world, comp, kind, arg)
	if o.is_empty():
		return no(O.refus_permanente(world, comp, kind, arg))
	var refus := O.impossible(world, comp, o)
	if refus != "":
		return no(refus)
	world.offre_seq += 1
	o["id"] = world.offre_seq
	o["company"] = comp.name
	o["t"] = world.t
	o["expire"] = world.t
	world.offres.append(o)
	var avant := O.chiffres(world, comp, o) if kind == "outillage" else {}
	avant["capacite"] = comp.capacity
	var err := O.accepter(world, comp, o["id"])
	if err != "":
		world.offres.erase(o)
		return no(err)
	return ok(O.confirmation(world, o, true, avant), {"offre": o})


# ----------------------------------------------------------------------------- offres (règles 0.8)
static func offer_answer(world: T.World, comp: T.Company, id, oui: bool) -> Dictionary:
	if not world.offres_actives():
		return no("Il n'y a pas d'offres dans cette partie.")
	if not is_int(id):
		return no("Offre inconnue.")
	var o := O.trouver(world, comp, id)
	if o.is_empty():
		return no("Cette offre n'existe plus.")
	# 0.8a13 : la baisse réelle et les places couvertes se lisent avant l'acceptation, qui change l'usine
	var avant := O.chiffres(world, comp, o) if oui and o.get("type", "") == "outillage" else {}
	avant["capacite"] = comp.capacity
	var err := O.accepter(world, comp, id) if oui else O.refuser(world, comp, id)
	if err != "":
		return no(err)
	return ok(O.confirmation(world, o, oui, avant))


# ----------------------------------------------------------------------------- étude de marché
## [gain, spec, prix, modèle remplacé] de best_design, au prix le plus rentable (E.best_price) et avec le gain
## recalculé à ce prix par la prévision du moteur.
static func _affiner(world: T.World, comp: T.Company, design: Array, dealers) -> Array:
	var spec: T.Spec = design[1]
	var removed = design[3]
	var exclude := [removed] if removed != null else []
	var bp: Array = E.best_price(world, comp, spec, dealers, exclude, design[2])
	var base: float = E.forecast(world, comp, null, dealers)[1]
	return [bp[1] - base, spec, bp[0], removed]

## Potentiel de chaque segment, calculé avec l'outil qu'utilise l'IA. Gratuite à la fondation seulement.
static func market_study(world: T.World, comp: T.Company, free = false) -> Dictionary:
	if truthy(free) and not comp.models.is_empty():
		return no("L'étude gratuite n'est offerte qu'à la fondation.")
	if not truthy(free):
		if comp.cash < D.STUDY_COST:
			return no("Trésorerie insuffisante.")
		comp.cash -= D.STUDY_COST
		E.book(comp, "study", D.STUDY_COST)
	var everywhere := []
	for d in D.DISTRICTS:
		everywhere.append(d.key)
	var rivals := []
	for c in world.active():
		if c != comp:
			rivals.append(c)
	var rows := []
	for body in D.BODIES:
		# deux recettes, chacune avec SA marge : l'une pour les concessions actuelles (appliquée par défaut),
		# l'autre pour un réseau couvrant tous les quartiers
		var bd: Array = IA.best_design(world, comp, everywhere, [body])
		var here = IA.best_design(world, comp, null, [body]) if not comp.dealers.is_empty() else null
		# la conception vient de l'optimiseur de l'IA (grille de prix grossière) ; le prix est ensuite affiné
		# comme le fait l'écran Conception, et le gain recalculé au prix retenu, sur le réseau considéré
		bd = _affiner(world, comp, bd, everywhere)
		if here != null:
			here = _affiner(world, comp, here, null)
		var main: Array = here if here != null else bd
		var spec: T.Spec = main[1]
		var price: float = main[2]
		var removed = main[3]
		var by_d: Dictionary = E.forecast(world, comp, null, everywhere, [[spec, price]],
				[removed] if removed != null else [])[2]
		var shares: Dictionary = by_d.get("x0", {})
		var keys := []
		for d in D.DISTRICTS:
			keys.append(shares.get(d.key, 0.0) * world.acheteurs(d))
		var top := D.sort_desc_stable(D.DISTRICTS, keys).slice(0, 3)
		var theirs := []
		var others := []
		for r in rivals:
			for m in r.active_models():
				if m.spec.body == body:
					theirs.append(m)
					others.append({"company": r.name, "name": m.name, "price": m.price})
		var top_keys := []
		for d in top:
			top_keys.append(d.key)
		var spec_all: T.Spec = bd[1]
		rows.append({"body": body,
				"rival": {"name": theirs[0].name, "price": theirs[0].price} if not theirs.is_empty() else null,
				"rivals": others,
				"reseau": "local" if here != null else "tous", "concessions": E.dealer_keys(comp),
				"gain_here": here[0] if here != null else null, "gain_everywhere": bd[0],
				"engine": spec.engine, "finish": spec.finish, "options": spec.options.duplicate(), "price": price,
				"districts": top_keys, "replaces": removed.name if removed != null else null,
				"projet_tous": {"engine": spec_all.engine, "finish": spec_all.finish, "options": spec_all.options.duplicate(),
						"price": bd[2], "gain": bd[0], "replaces": bd[3].name if bd[3] != null else null}})
	return ok("Étude de marché réalisée.", {"rows": rows})
