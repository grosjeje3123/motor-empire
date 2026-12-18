# État de la partie, partagé par tous les écrans (chargé automatiquement sous le nom « Jeu »).
# Toute modification passe par le moteur : commande() pour les ordres du joueur,
# trimestre_suivant() pour avancer. Les écrans ne font que lire.
extends Node

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const O = preload("res://moteur/offres.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const Fmt = preload("res://moteur/fmt.gd")
const S = preload("res://jeu/style.gd")

const FICHIER := "user://motor_empire_sauvegarde.json"
const FIN := 1960
const CARTE := "res://ville/cartes/officielle.json"   # ville gelée (docs/CARTE_OFFICIELLE.md)

signal change                     # l'état a changé : les écrans se redessinent
signal message(texte: String, ok: bool)
signal trimestre_joue(rapport: Dictionary)
signal partie_finie

var world: T.World = null
var joueur: T.Company = null
var historique := {}              # nom d'entreprise -> [valeur en fin de chaque trimestre]
var etude: Array = []             # dernière étude de marché (lignes)
var etude_date := ""
var dernier_rapport := {}
var parc := {}                    # quartier -> {"entreprise|modèle": voitures en circulation}
var rapports_importants := false  # n'ouvrir le rapport que pour les trimestres qui comptent
## Depuis la 0.7, le moteur connaît le terrain de chaque concession (Company.lots) : il fixe sa portée et son prix.
var _terrains := {}               # quartier -> terrains de concession de la carte, meilleure valeur d'abord


func _ready() -> void:
	D.charger()
	Fmt.symbole = "F"                 # le jeu compte en francs ; le moteur seul garde « € » (voir moteur/fmt.gd)


# ----------------------------------------------------------------------------- partie
var difficulte := "normal"
var voix := {}                    # ce que les personnages ont déjà dit (voir jeu/personnages.gd)


func nouvelle_partie(nom: String, graine: int = -1) -> void:
	if graine < 0:
		graine = randi() % 1000000
	world = IA.new_world(graine, false, null, false, FIN)
	joueur = T.Company.new(nom, false)
	regler_difficulte(difficulte)
	world.companies.insert(0, joueur)
	historique = {}
	for c in world.companies:
		historique[c.name] = []
	etude = []
	etude_date = ""
	dernier_rapport = {}
	parc = {}
	voix = {}
	world.news.clear()
	change.emit()


## Niveau de difficulté (règles 0.7) : le coût de revient du joueur par rapport aux concurrents.
func regler_difficulte(k: String) -> void:
	if not D.DIFFICULTES.has(k):
		return
	difficulte = k
	if joueur != null and world != null and world.regles != "0.6":
		joueur.cost_mult = float(D.DIFFICULTES[k]["cout_joueur"])


func en_cours() -> bool:
	return world != null


func fondee() -> bool:
	return joueur != null and joueur.capacity > 0 and not joueur.models.is_empty()


## Fin de partie : fin 1960, ou faillite du joueur.
func finie() -> bool:
	return world != null and (world.t >= world.end_t or (joueur != null and joueur.bankrupt))


func en_faillite() -> bool:
	return joueur != null and joueur.bankrupt


## Premier concurrent (Montclair).
func rival() -> T.Company:
	for c in world.companies:
		if c != joueur:
			return c
	return null


## Tous les concurrents, dans l'ordre de la partie (Montclair, puis Adler).
func rivaux() -> Array:
	var out := []
	for c in world.companies:
		if c != joueur:
			out.append(c)
	return out


## Les concurrents encore en activité, réunis en une phrase : « Montclair et Adler ».
func noms_rivaux() -> String:
	var noms := []
	for c in rivaux():
		if not c.bankrupt:
			noms.append(c.name)
	if noms.size() <= 1:
		return noms[0] if noms.size() == 1 else "vos concurrents"
	return ", ".join(noms.slice(0, -1)) + " et " + noms[-1]


## « de Montclair », « d'Adler » : la préposition élidée devant une voyelle.
func de(nom: String) -> String:
	return ("d'" if nom.left(1).to_lower() in ["a", "e", "i", "o", "u", "y", "é", "è", "â", "ê", "î", "ô", "û"] else "de ") + nom


func couleur(c: T.Company) -> Color:
	if c == joueur:
		return S.COULEUR_JOUEUR
	return S.COULEUR_ADLER if c != null and c.name == "Adler" else S.COULEUR_RIVAL


## Initiale de la marque ; deux lettres si une autre marque commence pareil (Minerva, Montclair).
func initiale(c: T.Company) -> String:
	for autre in world.companies:
		if autre != c and autre.name.left(1).to_upper() == c.name.left(1).to_upper():
			return c.name.left(2).capitalize()
	return c.name.left(1).to_upper()


func marque_sprite(c: T.Company) -> String:
	if c == joueur:
		return "minerva"
	return "adler" if c.name == "Adler" else "montclair"


## Terrain d'usine de chaque entreprise : le joueur, puis les concurrents dans l'ordre (Ville.USAGES_USINE).
const USINES := ["usine_joueur", "usine_rival", "usine_rival_2"]


func usine_de(c: T.Company) -> String:
	if c == joueur:
		return USINES[0]
	var i := rivaux().find(c)
	return USINES[i + 1] if i >= 0 and i + 1 < USINES.size() else ""


func entreprise_usine(usage: String) -> T.Company:
	var i := USINES.find(usage)
	if i == 0:
		return joueur
	var r := rivaux()
	return r[i - 1] if i > 0 and i - 1 < r.size() else null


func sprite_voiture(c: T.Company, body: String) -> String:
	return "res://assets/voitures/%s_%s.png" % [marque_sprite(c), body]


## La même voiture peinte à la couleur de la marque (rendu 3D) : vitrines des concessions et fiches de la ville.
## Les rues et les parkings prennent la planche de même nom dans assets/voitures3d/, à la même couleur.
func sprite_marque(c: T.Company, body: String) -> String:
	return "res://assets/voitures_marque/%s_%s.png" % [marque_sprite(c), body]


## Ordre du joueur, transmis au moteur. Renvoie la réponse du moteur.
func commande(ordre: Dictionary, annoncer: bool = true) -> Dictionary:
	if finie():
		var fin := {"ok": false, "message": "La partie est terminée : les comptes sont arrêtés."}
		message.emit(fin["message"], false)
		return fin
	var r := C.execute(world, joueur, ordre)
	if annoncer or not r["ok"]:
		message.emit(r["message"], r["ok"])
	# sons : par le nœud, pas par son nom global (ce script est aussi chargé seul par des tests, sans les autoloads)
	var sons := get_node_or_null("/root/Sons") if is_inside_tree() else null
	if sons != null:
		sons.commande(ordre, r)
	if r["ok"] and ordre["cmd"] == "market_study":
		etude = r["rows"]
		etude_date = world.date()
	change.emit()
	return r


func trimestre_suivant() -> void:
	if finie():
		return
	var date := world.date()
	# modèles en vente pendant ce trimestre : eux seuls ont des ventes à compter
	# (un modèle retiré garde les chiffres de son dernier trimestre)
	var en_vente := []
	for c in world.companies:
		var ids := []
		for mi in c.models.size():
			if c.models[mi].active():
				ids.append(mi)
		en_vente.append(ids)
	C.advance(world)
	var nouvelles: Array = world.news.duplicate()
	world.news.clear()
	for tech in nouveaux_programmes():
		nouvelles.append("Bureau d'études : un nouveau programme de recherche est à notre portée — %s." % tech.name)
	for n in nouvelles:
		world.journal.append([date, n])
	for c in world.companies:
		if not historique.has(c.name):
			historique[c.name] = []
		historique[c.name].append(c.value())
	_maj_parc(en_vente)
	dernier_rapport = _rapport(date, nouvelles, en_vente[world.companies.find(joueur)])
	change.emit()
	trimestre_joue.emit(dernier_rapport)
	if finie():
		partie_finie.emit()


## Parc roulant : les voitures vendues restent en circulation et disparaissent peu à peu,
## d'autant plus vite qu'elles sont peu fiables. Sert à la circulation sur la carte.
func _maj_parc(en_vente: Array) -> void:
	for d in D.DISTRICTS:
		var p: Dictionary = parc.get(d.key, {})
		for k in p.keys():
			var ij: PackedStringArray = k.split("|")
			var m: T.Model = world.companies[int(ij[0])].models[int(ij[1])]
			p[k] *= 1.0 - (0.02 + (100.0 - m.spec.fiab) / 1000.0)
			if p[k] < 0.5:
				p.erase(k)
		var mk: Dictionary = world.market.get(d.key, {})
		for ci in world.companies.size():
			var c: T.Company = world.companies[ci]
			var vendues: float = mk.get(c.name, 0.0)
			var total := 0.0
			for mi in en_vente[ci]:
				total += c.models[mi].last.get("sold", 0)
			if vendues <= 0 or total <= 0:
				continue
			for mi in en_vente[ci]:
				var sold: int = c.models[mi].last.get("sold", 0)
				if sold > 0:
					var k := "%d|%d" % [ci, mi]
					p[k] = p.get(k, 0.0) + vendues * sold / total
		parc[d.key] = p


## Voitures de chaque entreprise en circulation dans un quartier.
func parc_quartier(dkey: String) -> Dictionary:
	var out := {}
	for c in world.companies:
		out[c.name] = 0.0
	var p: Dictionary = parc.get(dkey, {})
	for k in p:
		out[world.companies[int(k.split("|")[0])].name] += p[k]
	return out


## Un trimestre qui mérite d'interrompre le joueur, et pourquoi ("" sinon) : nouvelles qui le concernent,
## modèle lancé par Montclair, brevet, événement historique, clients perdus, passage en perte, fin de partie.
func raison(r: Dictionary) -> String:
	if r["fin"]:
		return "fin de partie"
	var histoire := []
	for h in D.HISTORY:
		histoire.append(h[3])
	for n in r["nouvelles"]:
		if n.begins_with("Offre à étudier"):
			return "offre"
		if n.begins_with("Commande de flotte échue"):
			return "flotte"
		if n.begins_with("Grève dans vos ateliers"):
			return "grève"
	for o in offres():
		if O.tours_restants(world, o) <= 1:
			return "offre"      # dernier délai pour répondre
	for n in r["nouvelles"]:
		if histoire.has(n):
			return "événement"
		if "FAILLITE" in n or "découvert" in n:
			return "finances"
		if n.begins_with(joueur.name + " lance") or n.begins_with(joueur.name + " présente") or n.begins_with(joueur.name + " maîtrise"):
			return "votre entreprise"
		if "lance un nouveau modèle" in n:
			return "nouveau modèle concurrent"
	if r.get("manque_nouveau", false):
		return "clients perdus"
	var hist: Array = joueur.profit_hist
	if hist.size() >= 3 and hist[-1] < 0 and hist[-2] < 0 and hist[-3] >= 0:
		return "pertes"
	return ""


func important(r: Dictionary) -> bool:
	return raison(r) != ""


func _rapport(date: String, nouvelles: Array, en_vente: Array) -> Dictionary:
	var lignes := []
	for i in en_vente:
		var m: T.Model = joueur.models[i]
		lignes.append({"id": i, "name": m.name, "prod": m.last.get("prod", 0), "sold": m.last.get("sold", 0), "flotte": m.last.get("flotte", 0),
				"missed": m.last.get("missed", 0), "stock": m.stock, "price": m.price, "demand": m.last.get("demand", 0.0)})
	var r := rival()
	# des clients repartis sans voiture : on n'interrompt que la première fois, pas tant que ça dure
	var vendues := 0
	var manquees := 0
	for l in lignes:
		vendues += l["sold"]
		manquees += l["missed"]
	var manque := manquees > maxi(10, vendues / 5)
	return {"date": date, "lignes": lignes, "manque": manque,
			"manque_nouveau": manque and not dernier_rapport.get("manque", false), "revenue": joueur.last.get("revenue", 0.0),
			"profit": joueur.last.get("profit", 0.0), "flow": joueur.last.get("flow", 0.0),
			"units": int(joueur.last.get("units", 0)), "flottes": _livrees_flottes(), "cash": joueur.cash, "debt": joueur.debt,
			"rival_units": ventes_totales(r) if r else 0, "rival_revenue": r.last.get("revenue", 0.0) if r else 0.0,
			"rivaux": rivaux().map(func(x): return {"name": x.name, "units": ventes_totales(x),
					"revenue": x.last.get("revenue", 0.0), "bankrupt": x.bankrupt}),
			"nouvelles": nouvelles, "fin": finie()}


# ----------------------------------------------------------------------------- sauvegarde
func sauver() -> bool:
	var err := SV.save(world, FICHIER, {"joueur": world.companies.find(joueur), "historique": historique,
			"etude": etude, "etude_date": etude_date, "parc": parc, "rapports_importants": rapports_importants, "difficulte": difficulte, "voix": voix})
	if err != "":
		message.emit(err, false)
		return false
	message.emit("Partie sauvegardée (%s)." % world.date(), true)
	return true


func sauvegarde_existe() -> bool:
	return FileAccess.file_exists(FICHIER)


func charger() -> bool:
	var r := SV.load(FICHIER)
	if r[0] == null:
		message.emit(r[1], false)
		return false
	world = r[0]
	var extra: Dictionary = r[2]
	if r.size() > 3 and String(r[3]) != "":
		world.journal.append([world.date(), r[3]])
		message.emit(r[3], false)
	for ligne in world.journal:       # journal d'une sauvegarde d'avant les francs
		if ligne is Array and ligne.size() > 1:
			ligne[1] = Fmt.local(String(ligne[1]))
	joueur = world.companies[int(extra.get("joueur", 0))]
	historique = extra.get("historique", {})
	etude = extra.get("etude", [])
	etude_date = extra.get("etude_date", "")
	parc = extra.get("parc", {})
	rapports_importants = extra.get("rapports_importants", false)
	voix = extra.get("voix", {})
	_migrer_lots(extra.get("lots", {}))
	for n in E.repair_lots(world):
		world.journal.append([world.date(), n])
		message.emit(n, false)
	if world.regles == "0.7":
		world.regles = "0.8"      # les parties 0.7 reprises reçoivent désormais des offres
	difficulte = extra.get("difficulte", "difficile" if is_equal_approx(joueur.cost_mult, 1.0) else "normal")
	dernier_rapport = {}
	message.emit("Partie reprise : %s." % world.date(), true)
	change.emit()
	return true


## Sauvegarde antérieure à la 0.7 : la partie passe aux règles des terrains. Chaque concession reprend
## le terrain que l'interface lui avait donné (s'il est libre), sinon le meilleur terrain libre du quartier.
func _migrer_lots(anciens: Dictionary) -> void:
	if world.regles != "0.6":
		return
	world.regles = "0.7"
	for c in world.companies:
		c.lots = {}
	for c in world.companies:
		for q in E.dealer_keys(c):
			var id: String = anciens.get(c.name + "|" + q, "")
			if id == "" or not D.LOTS.has(id) or D.LOTS[id].district != q or E.lot_owner(world, id) != null:
				var libres := E.free_lots(world, q)
				id = libres[0] if not libres.is_empty() else ""
			if id != "":
				c.lots[q] = id


# ----------------------------------------------------------------------------- décisions (règles 0.8)
func date_t(t: int) -> String:
	return "T%d %d" % [t % 4 + 1, D.START_YEAR + t / 4]


func offres() -> Array:
	return O.pendantes(world, joueur) if world != null and joueur != null else []


## Ce qui attend le joueur, le plus pressant d'abord : [texte, id d'offre ou -1, écran ou ""].
func echeances() -> Array:
	var out := []
	if world == null or joueur == null or not fondee() or finie():
		return out
	var c := joueur
	for o in offres():
		var reste := O.tours_restants(world, o)
		out.append(["[b]Offre[/b] — %s %s" % [O._maj(O.resume(o)), "[color=#a33a2a]Dernier trimestre pour répondre.[/color]" if reste <= 1 else "Deux trimestres pour répondre."], int(o["id"]), ""])
	for k in c.contrats:
		out.append(["Flotte pour %s : %d %s sur %d livrés, échéance %s." % [k["client"], int(k["livre"]), D.BODIES[k["body"]].name.to_lower() + "s",
				int(k["qte"]), date_t(int(k["fin_t"]))], -1, "production"])
	for m in c.in_dev():
		out.append(["%s : en concession dans %d trimestre%s." % [m.name, m.dev_left, "s" if m.dev_left > 1 else ""], -1, "catalogue"])
	for m in c.active_models():
		if m.pending:
			out.append(["%s : modernisation prête dans %d trimestre%s." % [m.name, int(m.pending["left"]), "s" if int(m.pending["left"]) > 1 else ""], -1, "catalogue"])
	if c.research:
		var reste_rd := E.rd_remaining(world, c)
		if c.rd_budget > 0:
			var n := int(ceil(reste_rd / c.rd_budget))
			out.append(["Recherche : %s, aboutit dans %s au budget actuel." % [D.TECH[c.research].name,
					"le trimestre" if n <= 1 else "%d trimestres environ" % n], -1, "recherche"])
		else:
			out.append(["Recherche : %s, à l'arrêt faute de budget (encore %s)." % [D.TECH[c.research].name, Fmt.money(reste_rd)], -1, "recherche"])
	for pr in c.prets:
		out.append(["Prêt : %d échéances restantes, %s à rembourser." % [int(pr["reste"]), Fmt.money(pr["restant"])], -1, "finances"])
	return out


## Voitures livrées aux flottes ce trimestre, y compris par un modèle retiré depuis (0.8a10 : total tenu par le
## moteur pendant les livraisons).
func _livrees_flottes() -> int:
	return int(joueur.last.get("fleet_units", 0))


## Ventes du trimestre, concessions et flottes comprises.
func ventes_totales(c) -> int:
	return int(c.last.get("units", 0)) + int(c.last.get("fleet_units", 0))


## Répond à une offre ; renvoie la réponse de la commande. La réponse entre au journal (Finances), à côté des
## nouvelles : on y retrouve ce qui a été décidé et ce qui s'en est suivi.
func repondre(id: int, oui: bool) -> Dictionary:
	var r := commande({"cmd": "offer_accept" if oui else "offer_decline", "offer": id})
	if r.get("ok", false):
		world.journal.append([world.date(), r["message"]])
	return r


# ----------------------------------------------------------------------------- lectures utiles aux écrans
func modele_actif_par_carrosserie(c: T.Company, body: String) -> T.Model:
	for m in c.active_models():
		if m.spec.body == body:
			return m
	return null


## Ventes du dernier trimestre dans un quartier, par entreprise.
func ventes_quartier(dkey: String) -> Dictionary:
	var out := {}
	var mk: Dictionary = world.market.get(dkey, {})
	for c in world.companies:
		out[c.name] = mk.get(c.name, 0.0)
	return out


func acheteurs_quartier(dkey: String) -> float:
	return world.market.get(dkey, {}).get("n", D.DISTRICT[dkey].buyers(world.t) * world.demand)


# ----------------------------------------------------------------------------- terrains de concession
## Terrains de concession d'un quartier dans la carte officielle, meilleure valeur d'abord.
func terrains_concession(q: String) -> Array:
	if _terrains.is_empty():
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(CARTE))
		if d is Dictionary:
			for t in d.get("terrains", []):
				if t.get("usage", "") == "concession":
					var liste: Array = _terrains.get(t["quartier"], [])
					liste.append(t)
					_terrains[t["quartier"]] = liste
			for k in _terrains:
				_terrains[k].sort_custom(func(a, b): return a["valeur"] > b["valeur"] or (a["valeur"] == b["valeur"] and a["id"] < b["id"]))
	return _terrains.get(q, [])


## Qui occupe un terrain : l'entreprise, ou null s'il est à vendre.
func occupant(id: String) -> T.Company:
	return E.lot_owner(world, id)


## Terrain de la concession de c dans le quartier q ("" s'il n'y en a pas).
func lot_de(c: T.Company, q: String) -> String:
	if c == null or c.bankrupt or not c.dealers.has(q):
		return ""
	return c.lots.get(q, "")


## Ventes du dernier trimestre qu'on peut attribuer à la concession de c dans le quartier q : celles des quartiers
## dont elle est la concession de la marque la mieux placée (le moteur ne retient que la meilleure portée).
## Renvoie {ventes, marque, quartiers}.
func ventes_concession(c: T.Company, q: String) -> Dictionary:
	var out := {"ventes": 0.0, "marque": 0.0, "quartiers": []}
	for d in D.DISTRICTS:
		var mk: Dictionary = world.market.get(d.key, {})
		var n: float = mk.get(c.name, 0.0)
		out["marque"] += n
		var meilleur := ""
		var portee: float = D.COV_NO_DEALER
		for k in c.dealers:
			var id = c.lots.get(k)
			var r: float = D.LOTS[id].reach.get(d.key, 0.0) if id != null and D.LOTS.has(id) else (1.0 if k == d.key else 0.0)
			if r > portee + 1e-9:
				portee = r
				meilleur = k
		if meilleur == q:
			out["ventes"] += n
			out["quartiers"].append(d.key)
	return out


## Programmes de recherche qui deviennent possibles ce trimestre (on peut s'y mettre un an avant l'année de la
## technologie) et que le joueur ne maîtrise pas : le bureau d'études le signale.
func nouveaux_programmes() -> Array:
	var out := []
	if world == null or joueur == null or world.t % 4 != 0 or world.t == 0:
		return out
	for tech in D.TECHS:
		if tech.year == world.year() + 1 and not joueur.techs.has(tech.key):
			out.append(tech)
	return out


## Ouvre la concession du joueur sur un terrain précis.
func ouvrir_sur(id: String, q: String) -> Dictionary:
	return commande({"cmd": "dealer_open", "district": q, "lot": id})


## Prévision pour le joueur avec une concession de plus dans le quartier q, sur le terrain id
## (le meilleur terrain libre si id est vide). Renvoie {clients, marge, frais, prix, terrain, plafond}.
func prevision_concession(q: String, id: String = "") -> Dictionary:
	var c := joueur
	if id == "":
		var libres := E.free_lots(world, q)
		if libres.is_empty():
			return {}
		id = libres[0]
	return E.dealer_forecast(world, c, q, id)
