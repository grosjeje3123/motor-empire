# Objets du jeu : fiche technique, modèle, entreprise, monde.
# Portage de engine.py (version Python 0.4), champ pour champ.
extends RefCounted

const D = preload("res://moteur/D.gd")


## Fiche technique d'une voiture : immuable, partagée par le cache de make_spec.
class Spec:
	var body: String
	var engine: String
	var finish: String
	var options: Array       # clés, dans l'ordre de TECHS
	var passive: Array       # clés triées
	var mass: float
	var power: float         # kW
	var vmax: float          # km/h
	var t0100: float         # s (INF si la voiture n'atteint pas 100 km/h)
	var conso: float         # L/100 km
	var confort: float
	var perf: float
	var prestige: float
	var utilite: float
	var fiab: float
	var cost_parts: float    # moteur + finition + options
	var labor: float
	var ligne := ""          # règles 0.9g : "a" (ronde) ou "b" (basse) ; "" avant (aucun effet)

	func label() -> String:
		return "%s, %s, %s" % [D.BODIES[body].name, D.ENGINES[engine].name, D.FINISHES[finish].name]

	func dev_cost(t: int = 0) -> float:
		var base: float = D.BODIES[body].dev + 800 * D.ENGINES[engine].power + 60000 * options.size()
		return base * (1 + D.DEV_INFLATION * t / 4.0)

	func attr(a: String) -> float:
		match a:
			"confort": return confort
			"perf": return perf
			"prestige": return prestige
			"utilite": return utilite
			"fiab": return fiab
		push_error("attribut inconnu : " + a)
		return 0.0

	func recipe() -> Array:
		var r := [body, engine, finish, options.duplicate(), passive.duplicate()]
		if ligne != "":
			r.append(ligne)
		return r


class Model:
	var name: String
	var spec: Spec
	var price: float
	var launch_t: int
	var dev_left: int = 0
	var retired: bool = false
	var auto_prod: bool = true
	var target: int = 0
	var stock: int = 0
	var stock_value: float = 0.0     # coût de production des voitures en stock
	var dev_cost: float = 0.0        # coût de développement, immobilisé...
	var book: float = 0.0            # ... et sa valeur nette comptable restante
	var cum_prod: int = 0
	var q_on_sale: int = 0           # trimestres depuis le lancement
	var q_mature: int = 0            # ... depuis la dernière modification mécanique
	var q_style: int = 0             # ... depuis le lancement ou le dernier restylage
	var generation: int = 1
	var base_name: String = ""
	var pending = null               # modernisation en cours : {spec, price, restyle, engine, left}
	var versions: Array = []         # une entrée par version commercialisée
	var sold_total: int = 0
	var revenue_total: float = 0.0
	var cost_total: float = 0.0
	var replaces = null              # Model remplacé, ou null
	var serie_t: int = -1            # règles 0.10 : trimestre où commence sa série anniversaire (-1 : jamais)
	var salon: Array = []            # 0.18a4 : ce que le Salon lui a valu, [premier trimestre, trimestre de fin, écart d'attrait, titre] (moteur/salon.gd)
	var last: Dictionary = {}

	func _init(n: String = "", s: Spec = null, p: float = 0.0, t: int = 0) -> void:
		name = n; spec = s; price = p; launch_t = t

	func active() -> bool:
		return dev_left == 0 and not retired


class Company:
	var name: String
	var is_ai: bool = true
	var bias: Dictionary = {}
	var cash: float = 0.0
	var debt: float = 0.0
	var capacity: int = 0
	var pending_capacity: int = 0
	var factory_book: float = 0.0
	var dealer_book: float = 0.0
	var tax_loss: float = 0.0
	var dealers: Array = []          # ensemble de quartiers (ordre sans importance : voir dealer_keys)
	var lots: Dictionary = {}        # quartier -> id du terrain de la concession (règles 0.7 ; vide en 0.6)
	var cost_mult: float = 1.0       # coût de revient relatif (difficulté, règles 0.7 : concurrents seulement)
	# règles 0.8 : offres acceptées
	var contrats: Array = []         # commandes de flotte : {id, qui, body, qte, livre, prix, fin_t}
	var prets: Array = []            # prêts : {id, capital, restant, taux, echeances, reste}
	var outillage: float = 1.0       # coût de revient relatif après modernisations de l'outillage
	var outillage_n: int = 0
	var outillage_cap: int = 0           # places d'usine couvertes par l'outillage modernisé (0.8a8)
	var greve_t: int = -1                # règles 0.8 : trimestre de grève de l'usine (-1 : aucune)
	var chantier_t: int = -1             # règles 0.8a9 : trimestre du chantier d'outillage (-1 : aucun)
	var chantier_part: float = 0.0       # part de la capacité immobilisée par ce chantier
	var offres_mem: Dictionary = {}  # type -> dernier trimestre où une offre de ce type a été faite ; "_" : toutes
	# règles 0.9 : coups bas
	var coups_mem: Dictionary = {}   # "type|cible" -> trimestre du dernier coup ; "_" : dernier coup, tous types
	var securite: bool = false       # service de sécurité (coût par trimestre) : protège des coups des concurrents
	var sabotage_t: int = -1         # trimestre où l'usine est sabotée (-1 : jamais)
	var delai_faillite: int = 4      # règles 0.10 : trimestres de suite au-delà de la ligne de crédit avant la faillite
	var ateliers: Array = []         # règles 0.10 : ateliers ajoutés à l'usine (clés de D.REGLES_010["ateliers"])
	var agrandissements := 0         # règles 0.10 : agrandissements de l'usine déjà faits (D.REGLES_010["usine"])
	var sauvetage_t: int = -1        # règles 0.10 : trimestre du prêt de sauvetage (-1 : jamais ; un seul par partie)
	var faillite_t: int = -1         # règles 0.10 : trimestre de la faillite (pour l'offre de rachat)
	# 0.15a2 (règles 0.10, jeu complet) : la valeur boursière. Quand « cote » est vraie, value() ajoute à l'actif net
	# une survaleur — « cote_multiple » années du bénéfice moyen des « cote_trimestres » derniers trimestres. Posé par le
	# moteur à chaque trimestre (bloc « bourse » de regles_010) ; jamais dans la démonstration ni les scénarios.
	var cote: bool = false
	var cote_multiple: float = 8.0
	var cote_trimestres: int = 12
	var dividendes: float = 0.0      # … et le total versé aux actionnaires depuis 1961
	# 0.15a3 (jeu complet) : le choix industriel de 1962 — "", "moderne" ou "seconde" — et les trimestres de chantier
	# qui restent (0 : en service)
	var industrie := ""
	var industrie_reste := 0
	# 0.15a5 (World.chaine) : « L'usine », voir moteur/usine.gd
	var equipes: Array = []          # équipes à chacun des cinq postes ; vide : le directeur d'usine les répartit
	var machines: Array = []         # postes équipés d'une machine
	var cadence := ""                # "", "douce" ou "forcee"
	var parc_plus := 0               # agrandissements du parc des voitures neuves
	var lisser := false              # l'usine garnit le parc quand la demande faiblit
	var carrefours: Dictionary = {}  # 0.15a6 : les grandes décisions prises, clé -> choix (moteur/carrefours.gd)
	var cf: Dictionary = {}          # … et ce qu'elles pèsent ce trimestre (recalculé, jamais sauvé)
	var export: Dictionary = {}      # 0.15a7 : agences à l'étranger, pays -> {t, noto, vendues, marge} (moteur/export.gd)
	var gamme := 0                   # 0.15a7 : voitures au catalogue au plus ; 0 : MAX_MODELS
	var sites: Array = []            # autres usines : [{"site", "places", "reste" (chantier), "corps", "part"}]
	var sabotage_part: float = 0.0   # part de la capacité perdue ce trimestre-là
	var espions: Dictionary = {}     # nom du concurrent -> dernier trimestre où l'on voit ses modèles à l'étude
	# règles 0.9b : concessions gérées une par une
	var halls: Dictionary = {}       # quartier -> {places, auto, vitrine: [noms d'origine des modèles exposés], remise}
	var annexes: Array = []          # règles 0.9g : concessions en plus dans un quartier déjà servi, [{"q": quartier, "lot": id}]
	var livre_lots: Dictionary = {}  # règles 0.9g : valeur au bilan de chaque terrain de concession, amortie chaque trimestre
	var crises: Array = []           # 0.18a3 : les crises traversées, [{"type": "vice" ou "scandale", "t", "modele", "corps", "su", "agent", "vers"}] (moteur/crises.gd)
	var recherche_hist: Array = []   # 0.18a3 : dépense de recherche des douze derniers trimestres
	var endurance := 1               # 0.18a3 : essais d'endurance, 0 sans, 1 courants, 2 poussés
	var stand_t := -1                # 0.18a4 : trimestre de l'automne où il tient un grand stand au Salon (le joueur ; les concurrents en ont un chaque année)
	var rachats: Array = []          # 0.18a1 : îlots rachetés qu'on démolit, [{"q": quartier, "lot": id}] ; la concession ouvre au trimestre suivant
	var campagnes: Array = []        # règles 0.9g : campagnes de publicité en cours, [{"type", "cible", "reste"}]
	var labos: Array = []            # règles 0.9g : équipes d'ingénieurs en plus, [{"tech": clé ou "", "budget"}]
	var faveur_t := -1               # règles 0.9g : dernier trimestre de la faveur du maire (-1 : aucune)
	var enveloppe_t := -99           # trimestre de la dernière enveloppe
	#                                  règles 0.9c, en plus : atelier, tarif, atelier_t, atelier_prix
	var parc: Dictionary = {}        # règles 0.9c : quartier -> voitures de la marque en circulation
	var models: Array = []
	var techs: Array = []            # ensemble de technologies
	var research = null              # clé ou null
	var rd_progress: Dictionary = {}
	var rd_budget: float = 0.0
	var ad_budget: float = 0.0
	var reputation: float = 50.0
	var awareness: float = 0.6
	var image: float = 1.0
	var bankrupt: bool = false
	var over_limit: int = 0
	var last: Dictionary = {}
	var spend: Dictionary = {}
	var revenue_hist: Array = []
	var pretax_hist: Array = []
	var profit_hist: Array = []
	var flow_hist: Array = []
	var units_hist: Array = []
	var ai_mem: Dictionary = {}

	func _init(n: String = "", ai: bool = true, b: Dictionary = {}) -> void:
		name = n; is_ai = ai; bias = b.duplicate()

	## Coût de revient relatif dû à l'outillage : le gain ne vaut que pour les places modernisées ; un agrandissement
	## le dilue tant que l'outillage n'est pas étendu aux nouvelles lignes. Vaut exactement 1 sans modernisation.
	func outillage_eff() -> float:
		if outillage >= 1.0 or capacity <= 0:
			return 1.0
		return 1.0 - (1.0 - outillage) * minf(1.0, float(outillage_cap) / capacity)


	func active_models() -> Array:
		var out := []
		for m in models:
			if m.active():
				out.append(m)
		return out

	func in_dev() -> Array:
		var out := []
		for m in models:
			if m.dev_left > 0:
				out.append(m)
		return out

	func passive_techs() -> Array:
		var out := []
		for k in techs:
			if D.TECH[k].kind == "passif":
				out.append(k)
		out.sort()
		return out

	func options_available() -> Array:
		var out := []
		for t in D.TECHS:
			if t.kind == "option" and techs.has(t.key):
				out.append(t.key)
		return out

	func credit_line() -> float:
		return D.CREDIT_BASE + D.CREDIT_REVENUE * D.psum_last(revenue_hist, 4)

	## Capitaux propres comptables : trésorerie, usine, concessions, modèles et stocks, moins la dette.
	func value() -> float:
		var books := []
		var stocks := []
		for m in models:
			if not m.retired:
				books.append(m.book)
				stocks.append(m.stock_value)
		var pret := 0.0
		for p in prets:
			pret += p["restant"]
		return cash - debt - pret + factory_book + dealer_book + D.psum(books) + D.psum(stocks) + survaleur()

	## 0.15a2 : ce que la Bourse ajoute à l'actif net — tant d'années du bénéfice annuel moyen des derniers trimestres,
	## jamais négatif. Zéro tant que la cote n'est pas active. 0.15a4 : le cours suit les bénéfices sans s'affoler — la
	## moyenne sur `cote_trimestres` est elle-même celle des quatre dernières fins de trimestre (les saisons s'annulent, un
	## mauvais trimestre pèse peu à peu), et une entreprise jeune n'a pas encore douze trimestres de bénéfices : les
	## trimestres qui manquent comptent pour zéro. Avant, un premier bon trimestre valait douze ans de bénéfices.
	func survaleur() -> float:
		if not cote or bankrupt or profit_hist.is_empty():
			return 0.0
		var n := profit_hist.size()
		var somme := 0.0
		for i in mini(cote_trimestres + 3, n):       # i : l'ancienneté du trimestre ; il entre en quatre fois et sort en quatre fois
			somme += float(profit_hist[n - 1 - i]) * minf(1.0, minf((i + 1) / 4.0, (cote_trimestres + 3 - i) / 4.0))
		return maxf(0.0, cote_multiple * somme * 4.0 / float(cote_trimestres))

	func model_id(m) -> int:
		return models.find(m)


class World:
	var seed: int = 0
	var end_t: int
	var deterministic: bool
	var rng := RandomNumberGenerator.new()
	var t: int = 0
	var companies: Array = []
	var news: Array = []
	var fuel: float = 1.0
	var demand: float = 1.0
	var eco_mult: float = 1.0
	var steel: float = 1.0
	var strike: float = 1.0
	var chron_t: int = -99               # règles 0.9e : trimestre pour lequel `chron` est à jour (jamais sauvé : recalculé)
	var chron: Dictionary = {}           # effets de la chronique qui n'ont pas d'indice à eux : steel, fiab, rallye
	var steel_until: int = -1
	var market: Dictionary = {}
	var salon: Dictionary = {}           # 0.18a4 : le palmarès du dernier Salon (moteur/salon.gd)
	var patents: Dictionary = {}     # technologie -> {"holder": Company, "t": trimestre}
	var journal: Array = []          # [date, message]
	var closed: bool = false
	var chaine := false              # 0.15a5 : règles de l'usine (moteur/usine.gd) ; les parties neuves du joueur seulement
	## "0.6" : concession = quartier, deux constructeurs (scénarios historiques) ;
	## "0.7" : chaque concession occupe un terrain de la carte, qui fixe sa portée et son prix ;
	## "0.8" : en plus, offres ponctuelles apportées par les personnages (moteur/offres.gd).
	## "0.9" : en plus, coups bas entre constructeurs (moteur/coups.gd) ;
	## "0.9b" : en plus, concessions gérées une par une — hall limité, remise locale (moteur/reseau.gd) ;
	## "0.9c" : en plus, ateliers et après-vente — parc de voitures en circulation, entretien, tarif d'atelier ;
	## "0.9d" : en plus, offres plus variées (Salon, rallye, rotation des familles) et concurrents à égalité
	##          (décisions permanentes, service de sécurité) ;
	## "0.9e" : en plus, la chronique — un événement par année de 1950 à 1960 ;
	## "0.9f" : en plus, le prix des terrains suit le quartier et la proximité de la mairie ;
	## "0.9g" : en plus, plusieurs concessions dans un même quartier.
	var regles: String = "0.8"
	## 0.11a3 : le visage de la ville. "" : la ville de référence, celle de toutes les parties jusqu'à la 0.11a2 et des
	## scénarios de référence. Sinon la clé d'un visage de regles_010.visages, et `clienteles` : pour chaque quartier,
	## [multiplicateur du nombre d'acheteurs, multiplicateur du prix jugé normal]. Fixé à la création (IA.new_world).
	var visage: String = ""
	var clienteles: Dictionary = {}
	## 0.18a1 : la ville où l'on joue (clé de ville/cartes/index.json) ; "" : la ville d'origine. Et les îlots rasés pour y
	## bâtir une concession : ce sont ensuite des terrains comme les autres.
	var ville: String = ""
	var rases: Array = []
	## 0.14a1 : les goûts de la ville. Vide : chaque quartier juge une voiture avec les poids de donnees.json (toutes
	## les parties jusqu'à la 0.13, et les scénarios de référence). Sinon, pour les quartiers que le visage retouche,
	## leurs six poids (dans l'ordre de D.ATTRS). Fixé à la création d'une partie (IA.donner_visage, « gouts »).
	var poids: Dictionary = {}

	func poids_de(d) -> Array:
		if poids.is_empty():
			return d.w
		return poids.get(d.key, d.w)
	var offres: Array = []           # règles 0.8 : offres en attente de réponse (voir moteur/offres.gd)
	var offre_seq: int = 0

	func _init(s: int = 0, det: bool = false, end_year: int = 0) -> void:
		seed = s
		end_t = ((end_year if end_year else D.END_YEAR) - D.START_YEAR + 1) * 4
		deterministic = det
		rng.seed = s

	func year() -> int:
		return D.START_YEAR + t / 4

	## Les acheteurs d'un quartier ce trimestre, et le prix qu'ils jugent normal : ceux de la ville de référence,
	## corrigés par le visage de la ville de cette partie.
	func acheteurs(d) -> float:
		if clienteles.is_empty():
			return d.buyers(t)
		return d.buyers(t) * float(clienteles.get(d.key, [1.0, 1.0])[0])

	func budget_de(d) -> float:
		if clienteles.is_empty():
			return d.budget(t)
		return d.budget(t) * float(clienteles.get(d.key, [1.0, 1.0])[1])

	func date() -> String:
		return "T%d %d" % [t % 4 + 1, year()]

	func active() -> Array:
		var out := []
		for c in companies:
			if not c.bankrupt:
				out.append(c)
		return out

	func u_out() -> float:
		return D.U_OUT + D.U_OUT_DRIFT * t / 4.0

	func player():
		for c in companies:
			if not c.is_ai:
				return c
		return null

	## Règles 0.8 ou plus récentes : offres ponctuelles.
	func offres_actives() -> bool:
		return regles != "0.6" and regles != "0.7"

	## Règles 0.9 ou plus récentes : coups bas entre constructeurs.
	func coups_actifs() -> bool:
		return regles != "0.6" and regles != "0.7" and regles != "0.8"

	## Règles 0.9b ou plus récentes : concessions gérées une par une.
	func reseau_actif() -> bool:
		return coups_actifs() and regles != "0.9"

	## Règles 0.9c ou plus récentes : ateliers et après-vente.
	func apres_vente_actif() -> bool:
		return reseau_actif() and regles != "0.9b"

	## Règles 0.9d ou plus récentes : offres variées, concurrents à égalité.
	func variete_active() -> bool:
		return apres_vente_actif() and regles != "0.9c"

	## Règles 0.9e ou plus récentes : la chronique, un événement par année de 1950 à 1960.
	func chronique_active() -> bool:
		return variete_active() and regles != "0.9d"

	## Règles 0.9f ou plus récentes : le prix d'un terrain suit son quartier et la proximité de la mairie.
	func foncier_actif() -> bool:
		return chronique_active() and regles != "0.9e"

	## Règles 0.9g ou plus récentes : plusieurs concessions dans un même quartier, sur tout terrain à vendre.
	func annexes_actives() -> bool:
		return foncier_actif() and regles != "0.9f"

	## Règles 0.9g : la ligne de carrosserie (ronde ou basse) compte dans les notes et le coût.
	func lignes_actives() -> bool:
		return annexes_actives()

	## Règles 0.9g : campagnes de publicité au choix.
	func campagnes_actives() -> bool:
		return annexes_actives()

	## Règles 0.9g : plusieurs équipes de recherche en parallèle.
	func labos_actifs() -> bool:
		return annexes_actives()

	## Règles 0.9g : l'enveloppe au maire.
	func pot_de_vin_actif() -> bool:
		return annexes_actives()

	## Règles 0.10 : prototypes (abandon, buzz au Salon), séries anniversaire, délai de faillite selon la difficulté,
	## prêt de sauvetage.
	func regles_010() -> bool:
		return annexes_actives() and regles != "0.9g"

	## 0.15a3 : le jeu complet (règles 0.10, une partie plus longue que la démonstration).
	## 0.17a1 : la chronique de 1961 à 1975, la télévision (jeu complet, parties neuves du joueur).
	func suite_active() -> bool:
		return chaine and complet()

	func complet() -> bool:
		return end_t > int(D.REGLES_010.get("bourse", {}).get("demo_t", 44)) and regles_010()

	## … l'année où un moteur ou une technologie existe dans cette partie : 9999 pour ce qui est réservé au jeu complet.
	func an_moteur(k: String) -> int:
		var e: D.EngineDef = D.ENGINES[k]
		return e.year if not e.complet or complet() else 9999

	func an_tech(k: String) -> int:
		var t: D.Tech = D.TECH[k]
		return t.year if not t.complet or complet() else 9999
