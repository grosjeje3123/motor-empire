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
	if id != null and D.LOTS.has(id) and D.LOTS[id].vitrine:
		return int(D.RESEAU["places_vitrine"])
	return int(D.RESEAU["places"])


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
			s += d.buyers(world.t) * exp(E.utility_base(m.spec, comp, d, world, m.q_mature, m.q_style)
					- d.beta * m.price * (1.0 - rem * float(D.RESEAU.get("visible", 1.0))) / d.budget(world.t))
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
	return {"ventes": apres - avant, "marge": avec[1] - base[1], "avant": avant, "apres": apres}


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
	return {"quartiers": noms, "ventes": ventes, "total": total, "recette": recette, "marge": marge, "frais": frais,
			"resultat": marge - frais}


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
