# Concessions gérées une par une (règles 0.9b). Paramètres : donnees.json, « reseau ».
# Chaque quartier est servi par la concession qui y porte le mieux (E.desservant). Le hall d'une concession n'expose
# qu'un nombre limité de modèles ; les autres s'y vendent sur catalogue, moins bien. Une remise locale baisse le prix
# pour les acheteurs que la concession sert. Par défaut le hall est tenu automatiquement : sans rien régler, on a un
# réseau raisonnable. Le joueur et les concurrents ont les mêmes règles. Aucun effet en règles 0.9 et antérieures.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Fmt = preload("res://moteur/fmt.gd")


## Places d'exposition d'une concession neuve : une de plus sur un terrain en vue.
static func places_base(comp: T.Company, k: String) -> int:
	var id = comp.lots.get(k)
	var n := int(D.RESEAU["places"])
	if id != null and D.LOTS.has(id) and D.LOTS[id].vitrine:
		n = int(D.RESEAU["places_vitrine"])
	for a in comp.annexes:                           # règles 0.9g : les concessions en plus agrandissent le hall du quartier
		if a["q"] == k:
			n += int(D.RESEAU["places_vitrine"]) if D.LOTS.has(a["lot"]) and D.LOTS[a["lot"]].vitrine else int(D.RESEAU["places"])
	return n


## Quartiers servis par la concession k.
static func quartiers(comp: T.Company, k: String) -> Array:
	var out := []
	for d in D.DISTRICTS:
		if E.desservant(comp, d) == k:
			out.append(d)
	return out


## Modèles en vente, du plus demandé au moins demandé chez les acheteurs que sert la concession k.
static func classement(world: T.World, comp: T.Company, k: String) -> Array:
	var servis := quartiers(comp, k)
	if servis.is_empty() and D.DISTRICT.has(k):
		servis = [D.DISTRICT[k]]
	var rem := 0.0
	if comp.halls.has(k):
		rem = float(comp.halls[k]["remise"])
	var notes := []
	var rang := 0
	for m in comp.active_models():
		var s := 0.0
		for d in servis:
			s += world.acheteurs(d) * exp(E.utility_base(m.spec, comp, d, world, m.q_mature, m.q_style)
					- d.beta * m.price * (1.0 - rem * float(D.RESEAU.get("visible", 1.0))) / world.budget_de(d))
		notes.append([s, rang, m])
		rang += 1
	notes.sort_custom(func(a, b): return a[0] > b[0] or (a[0] == b[0] and a[1] < b[1]))
	var out := []
	for n in notes:
		out.append(n[2])
	return out


## Met les halls d'une entreprise en ordre : un hall par concession, plus rien pour une concession fermée ; hall
## automatique regarni ; hall tenu à la main débarrassé des modèles retirés, le successeur prenant la place de
## l'ancien. À appeler après toute décision et au début de chaque trimestre.
static func regler(world: T.World, comp: T.Company) -> void:
	if not world.reseau_actif():
		return
	for k in comp.halls.keys():
		if not comp.dealers.has(k):
			comp.halls.erase(k)
	var actifs := {}
	for m in comp.active_models():
		actifs[m.base_name] = m
	for k in E.dealer_keys(comp):
		if not comp.halls.has(k):
			comp.halls[k] = {"places": places_base(comp, k), "auto": true, "vitrine": [], "remise": 0.0}
		var h: Dictionary = comp.halls[k]
		if world.apres_vente_actif() and not h.has("atelier"):     # règles 0.9c (et parties reprises)
			h["atelier"] = false
			h["tarif"] = "normal"
			h["atelier_t"] = -1
			h["atelier_prix"] = 0.0
		if h["auto"]:
			var noms := []
			for m in classement(world, comp, k):
				if noms.size() >= int(h["places"]):
					break
				noms.append(m.base_name)
			h["vitrine"] = noms
		else:
			var noms := []
			for nom in h["vitrine"]:
				var garde = nom if actifs.has(nom) else _successeur(comp, nom)
				if garde != null and not noms.has(garde) and noms.size() < int(h["places"]):
					noms.append(garde)
			h["vitrine"] = noms


## 0.18a4 : une partie relue garde ses vitrines telles qu'elles étaient. Les regarnir au chargement montrait un trimestre
## trop tôt les modèles sortis à la clôture, et les concurrents décidaient autrement que sans la pause (audit 0.18a3).
## Seuls des halls absents, d'une ancienne règle ou abîmés sont remis en ordre ; le trimestre suivant regarnira les autres.
## Un hall peut manquer (un constructeur arrivé ce trimestre-ci) ; quand aucun n'existe en ville, c'est une vieille partie.
static func reprendre(world: T.World) -> void:
	if not world.reseau_actif():
		return
	var vieille: bool = world.companies.all(func(c): return c.halls.is_empty())
	for c in world.active():
		if vieille or not _halls_entiers(world, c):
			regler(world, c)


static func _halls_entiers(world: T.World, comp: T.Company) -> bool:
	var noms := {}
	for m in comp.models:
		noms[m.base_name] = true
	for h in comp.halls.values():
		if world.apres_vente_actif() and not h.has("atelier") or (h["vitrine"] as Array).size() > int(h["places"]):
			return false
		for nom in h["vitrine"]:
			if not noms.has(nom):
				return false
	return true


## Nom d'origine du modèle en vente qui remplace le modèle retiré `nom`, ou null.
static func _successeur(comp: T.Company, nom: String):
	for m in comp.active_models():
		if m.replaces != null and m.replaces.base_name == nom:
			return m.base_name
	return null


## Modèles exposés dans le hall k, dans l'ordre du hall (les halls retiennent le nom d'origine d'un modèle).
static func exposes(comp: T.Company, k: String) -> Array:
	var out := []
	if comp.halls.has(k):
		for nom in comp.halls[k]["vitrine"]:
			for m in comp.active_models():
				if m.base_name == nom:
					out.append(m)
	return out


## Prix de la place suivante dans le hall k (indexé sur les salaires), ou -1 si le hall est au maximum.
static func cout_agrandir(world: T.World, comp: T.Company, k: String) -> float:
	if not comp.halls.has(k):
		return -1.0
	var places := int(comp.halls[k]["places"])
	if places >= int(D.RESEAU["places_max"]):
		return -1.0
	var prix: Array = D.RESEAU["agrandir"]
	var rang := clampi(places - 2, 0, prix.size() - 1)
	return round(float(prix[rang]) * E.wage(world.t) / 1000.0) * 1000.0


## Agrandit le hall d'une place. Le prix s'immobilise avec la concession.
static func agrandir(world: T.World, comp: T.Company, k: String) -> float:
	var cout := cout_agrandir(world, comp, k)
	comp.halls[k]["places"] = int(comp.halls[k]["places"]) + 1
	comp.cash -= cout
	comp.dealer_book += cout
	E.book(comp, "capex", cout)
	regler(world, comp)
	return cout


## Ce que changerait un réglage du hall k, avant de le décider : prévision du trimestre avec et sans.
## changement : {"remise": taux} ou {"places": n} ou {"vitrine": [noms d'origine]} ou {"auto": true}.
## Renvoie {"ventes": écart de voitures, "marge": écart de marge brute, "avant": ventes, "apres": ventes}.
static func effet(world: T.World, comp: T.Company, k: String, changement: Dictionary) -> Dictionary:
	var base: Array = E.forecast(world, comp)
	var garde: Dictionary = comp.halls.duplicate(true)
	var h: Dictionary = comp.halls[k]
	for c in changement:
		h[c] = changement[c]
	if changement.has("vitrine"):
		h["auto"] = false
	regler(world, comp)
	var avec: Array = E.forecast(world, comp)
	for q in garde:                      # remise en l'état sur place : qui tient un hall en main le garde
		var hq: Dictionary = comp.halls[q]
		hq.clear()
		hq.merge(garde[q])
	var avant := D.psum(base[0].values())
	var apres := D.psum(avec[0].values())
	var out := {"ventes": apres - avant, "marge": avec[1] - base[1], "avant": avant, "apres": apres}
	if world.apres_vente_actif() and (changement.has("atelier") or changement.has("tarif")):
		# règles 0.9c : le résultat de l'atelier change aussi (sur le parc d'aujourd'hui)
		var ch_ouv = changement.get("atelier")
		var ch_tf = changement.get("tarif")
		var a0: Dictionary = E.atelier(world, comp, k)
		var a1: Dictionary = E.atelier(world, comp, k, ch_tf, ch_ouv)
		out["atelier"] = a1["resultat"] - a0["resultat"]
		out["marge"] = out["marge"] + out["atelier"]
	return out


# ----------------------------------------------------------------------------- ateliers (règles 0.9c)
## Prix d'ouverture d'un atelier (indexé sur les salaires).
static func cout_atelier(world: T.World) -> float:
	return round(float(D.APRES_VENTE["ouverture"]) * E.wage(world.t) / 1000.0) * 1000.0


## Voitures de la marque vendues au dernier trimestre dans les quartiers que sert la concession k.
static func ventes_servies(world: T.World, comp: T.Company, k: String) -> float:
	var n := 0.0
	for d in quartiers(comp, k):
		n += float(world.market.get(d.key, {}).get(comp.name, 0.0))
	return n


## Parc des quartiers servis par k dans `q` trimestres, si les ventes y restent celles du dernier trimestre.
static func parc_projete(world: T.World, comp: T.Company, k: String, q: int) -> float:
	var u: float = float(D.APRES_VENTE["usure"])
	var reste: float = pow(1.0 - u, q)
	return E.atelier(world, comp, k)["parc"] * reste + ventes_servies(world, comp, k) * (1.0 - reste) / u


## Tout ce qu'il faut pour décider d'ouvrir un atelier dans la concession k : prix, résultat de l'atelier aujourd'hui
## et à terme (parc projeté), gain de ventes du trimestre (acheteurs attirés), gain total à terme par trimestre.
static func chiffres_atelier(world: T.World, comp: T.Company, k: String, tarif: String = "normal") -> Dictionary:
	var q := int(D.APRES_VENTE["terme"])
	var parc_terme := parc_projete(world, comp, k, q)
	var maintenant: Dictionary = E.atelier(world, comp, k, tarif, true)
	var terme: Dictionary = E.atelier(world, comp, k, tarif, true, parc_terme)
	var e := effet(world, comp, k, {"atelier": true, "tarif": tarif})
	var ventes_marge: float = e["marge"] - e.get("atelier", 0.0)
	return {"prix": cout_atelier(world), "parc": maintenant["parc"], "parc_terme": parc_terme, "terme_q": q,
			"maintenant": maintenant, "terme": terme, "ventes": e["ventes"], "ventes_marge": ventes_marge,
			"gain_terme": terme["resultat"] + ventes_marge, "gain_maintenant": maintenant["resultat"] + ventes_marge}


static func ouvrir_atelier(world: T.World, comp: T.Company, k: String, tarif: String = "normal") -> float:
	var prix := cout_atelier(world)
	var h: Dictionary = comp.halls[k]
	h["atelier"] = true
	h["tarif"] = tarif
	h["atelier_t"] = world.t
	h["atelier_prix"] = prix
	comp.cash -= prix
	comp.dealer_book += prix
	E.book(comp, "capex", prix)
	return prix


## Ferme l'atelier : sa valeur comptable restante (prix amorti depuis l'ouverture) est perdue.
static func fermer_atelier(world: T.World, comp: T.Company, k: String) -> float:
	var h: Dictionary = comp.halls[k]
	var nbv: float = minf(comp.dealer_book, float(h.get("atelier_prix", 0.0)) * pow(1.0 - D.DEPREC_RATE, maxi(0, world.t - int(h.get("atelier_t", world.t)))))
	h["atelier"] = false
	h["atelier_t"] = -1
	h["atelier_prix"] = 0.0
	comp.dealer_book -= nbv
	E.book(comp, "disposal", -nbv)
	return nbv


## Tarif d'atelier que la prévision du trimestre (ventes et atelier) annonce le plus rentable pour la concession k.
static func meilleur_tarif(world: T.World, comp: T.Company, k: String, seuil: float = 1000.0) -> String:
	var mieux: String = String(comp.halls[k]["tarif"])
	var gain := 0.0
	for tf in D.TARIFS_ATELIER:
		var e := effet(world, comp, k, {"tarif": tf})
		if float(e["marge"]) > gain + seuil:
			gain = float(e["marge"])
			mieux = tf
	return mieux


## Bilan du dernier trimestre pour la concession k : quartiers servis, ventes par modèle, recette, marge brute
## (frais commerciaux et garanties déduits), frais fixes et résultat.
static func bilan(world: T.World, comp: T.Company, k: String) -> Dictionary:
	var servis := quartiers(comp, k)
	var rem: float = float(comp.halls[k]["remise"]) if comp.halls.has(k) else 0.0
	var ventes := {}
	var total := 0.0
	var recette := 0.0
	var marge := 0.0
	for m in comp.active_models():
		var ici: Dictionary = m.last.get("par_quartier", {})
		var n := 0.0
		for d in servis:
			n += float(ici.get(d.key, 0.0))
		if n > 0:
			ventes[m.name] = n
			total += n
			recette += n * m.price * (1.0 - rem)
			marge += n * E.unit_margin(m.price * (1.0 - rem), m.spec, comp, world, m.cum_prod, m.q_mature)
	var frais := E.dealer_fixed(D.DISTRICT[k], world.t)
	var noms := []
	for d in servis:
		noms.append(d.name)
	var out := {"quartiers": noms, "ventes": ventes, "total": total, "recette": recette, "marge": marge, "frais": frais,
			"resultat": marge - frais}
	if world.apres_vente_actif():
		# règles 0.9c : l'atelier du trimestre, s'il était ouvert ; le résultat de la concession l'inclut
		var a: Dictionary = comp.last.get("ateliers", {}).get(k, {})
		if not a.is_empty():
			out["atelier"] = a
			out["resultat"] = out["resultat"] + float(a["resultat"])
	return out


## Taux de remise que la prévision annonce le plus rentable pour le hall k (marge du trimestre), et son gain sur le
## taux en vigueur. Le taux en vigueur est gardé si aucun autre ne fait mieux d'au moins `seuil`.
static func meilleure_remise(world: T.World, comp: T.Company, k: String, seuil: float = 1000.0) -> Array:
	var mieux: float = float(comp.halls[k]["remise"])
	var gain := 0.0
	for x in D.RESEAU["remises"]:
		var e := effet(world, comp, k, {"remise": float(x)})
		if float(e["marge"]) > gain + seuil:
			gain = float(e["marge"])
			mieux = float(x)
	return [mieux, gain]


## Début du calcul d'un trimestre : les halls sont remis en ordre. Puis chaque concurrent agrandit au plus un hall
## trop petit pour sa gamme, si le gain prévu couvre le prix en « retour » trimestres et que sa trésorerie le permet,
## et règle une fois par an la remise de chaque concession au taux que la prévision annonce le plus rentable
## (sauf `ai_mem["sans_remise"]`, pour les bancs de mesure).
static func debut_de_trimestre(world: T.World) -> void:
	if not world.reseau_actif():
		return
	for c in world.active():
		regler(world, c)
		if not c.is_ai or world.t < 4:
			continue
		if world.t % 4 == 0 and not c.ai_mem.get("sans_remise", false) and not c.active_models().is_empty():
			for k in E.dealer_keys(c):
				var taux: float = meilleure_remise(world, c, k)[0]
				c.halls[k]["remise"] = taux
			regler(world, c)
		if world.apres_vente_actif() and world.t % 4 == 0 and world.t >= 8 and not c.ai_mem.get("sans_atelier", false) and not c.active_models().is_empty():
			_ateliers_ia(world, c)
		var n: int = c.active_models().size()
		for k in E.dealer_keys(c):
			var h: Dictionary = c.halls[k]
			if n <= int(h["places"]):
				continue
			var cout := cout_agrandir(world, c, k)
			if cout < 0 or c.cash < cout + 400000.0:
				continue
			var e := effet(world, c, k, {"places": int(h["places"]) + 1})
			if float(e["marge"]) * float(D.RESEAU["retour"]) > cout:
				agrandir(world, c, k)
				break


## Une fois par an : chaque atelier prend le tarif le plus rentable ; puis au plus un atelier ouvert, là où le gain
## à terme (atelier sur le parc projeté, plus les acheteurs attirés) rembourse le prix en « retour » trimestres.
static func _ateliers_ia(world: T.World, c: T.Company) -> void:
	for k in E.dealer_keys(c):
		if c.halls[k].get("atelier", false):
			c.halls[k]["tarif"] = meilleur_tarif(world, c, k)
	var prix := cout_atelier(world)
	if c.cash < prix + 400000.0:
		return
	var mieux := ""
	var gain := 0.0
	for k in E.dealer_keys(c):
		if c.halls[k].get("atelier", false):
			continue
		var ch := chiffres_atelier(world, c, k)
		if float(ch["gain_terme"]) * float(D.APRES_VENTE["retour"]) > prix and float(ch["gain_terme"]) > gain:
			gain = float(ch["gain_terme"])
			mieux = k
	if mieux != "":
		ouvrir_atelier(world, c, mieux)
