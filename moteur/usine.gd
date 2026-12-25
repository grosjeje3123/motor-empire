# « L'usine » (0.15a5, regles_010.chaine) : la chaîne de montage et ses cinq postes, le parc des voitures neuves, les
# usines qu'on bâtit ailleurs en ville. Actif quand World.chaine est vrai (parties neuves du joueur) ; les parties de
# référence, les anciennes sauvegardes et les concurrents gardent une usine d'un seul bloc : tous les effets valent 1.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")

const POSTES := ["emboutissage", "soudure", "peinture", "mecanique", "finition"]


static func p() -> Dictionary:
	return D.REGLES_010.get("chaine", {})


# ----------------------------------------------------------------------------- la chaîne
## Travail que demande une voiture à chaque poste (1 : une berline ordinaire).
static func travail(spec: T.Spec) -> Array:
	var c := p()
	var base: Array = c["travail"].get(spec.body, [1.0, 1.0, 1.0, 1.0, 1.0])
	var out := []
	for i in POSTES.size():
		out.append(float(base[i]))
	out[4] *= float(c["travail_finition"].get(spec.finish, 1.0))
	out[3] *= float(c["travail_moteur"].get(spec.engine, 1.0))
	return out


## Le travail de la chaîne ce trimestre, poste par poste, ramené à une moyenne de 1 : ce que chaque poste a à faire par
## rapport aux autres. volumes : {modèle: nombre de voitures} ; vide, toute la gamme à parts égales.
static func besoins(comp: T.Company, volumes: Dictionary = {}) -> Array:
	var tot := [0.0, 0.0, 0.0, 0.0, 0.0]
	var n := 0.0
	for m in comp.active_models():
		var v: float = maxf(0.0, float(volumes.get(m, 0.0))) if not volumes.is_empty() else 1.0
		if v <= 0.0:
			continue
		var t := travail(m.spec)
		for i in 5:
			tot[i] += t[i] * v
		n += v
	if n <= 0.0:
		return [1.0, 1.0, 1.0, 1.0, 1.0]
	var s: float = D.psum(tot)
	return tot.map(func(x): return x * 5.0 / s)


## Ce qu'une machine ajoute au débit d'un poste.
static func debit_machine(comp: T.Company, i: int) -> float:
	return float(p()["machine"]["debit"]) if comp.machines.has(POSTES[i]) else 1.0


## Débit de chaque poste, en part de la capacité de l'usine (1 : il suit exactement).
static func debits(comp: T.Company, volumes: Dictionary = {}) -> Array:
	var b := besoins(comp, volumes)
	var parts := repartition(comp, volumes)
	var out := []
	var base: float = float(p()["equipes"]) / 5.0
	for i in 5:
		out.append(float(parts[i]) / base * debit_machine(comp, i) / maxf(0.05, b[i]))
	return out


## Les équipes à chaque poste : celles du joueur, ou la part exacte que donne le directeur d'usine (en automatique, le
## débit est le même partout).
static func repartition(comp: T.Company, volumes: Dictionary = {}) -> Array:
	if comp.equipes.size() == 5:
		return comp.equipes
	var b := besoins(comp, volumes)
	var w := []
	for i in 5:
		w.append(b[i] / debit_machine(comp, i))
	var s: float = D.psum(w)
	return w.map(func(x): return x * float(p()["equipes"]) / s)


## La meilleure répartition en équipes entières pour ces volumes (ce que propose l'écran).
static func conseil(comp: T.Company, volumes: Dictionary = {}) -> Array:
	var b := besoins(comp, volumes)
	var e := [1, 1, 1, 1, 1]
	for _k in int(p()["equipes"]) - 5:
		var pire := 0
		var bas := INF
		for i in 5:
			var d: float = e[i] * debit_machine(comp, i) / maxf(0.05, b[i])
			if d < bas - 1e-9:
				bas = d
				pire = i
		e[pire] += 1
	return e


## Ce que la chaîne sort, en part de la capacité : le poste le plus lent commande. Un réglage à la main bien fait
## gagne « main » ; en automatique, exactement la capacité (plus les machines).
static func rendement(world: T.World, comp: T.Company, volumes: Dictionary = {}) -> float:
	if not world.chaine or comp.is_ai:
		return 1.0
	var d := debits(comp, volumes)
	var r: float = d.min()
	if comp.equipes.size() == 5:
		r *= float(p()["main"])
	return minf(r, 1.6) * cadence(comp, "debit", 1.0)


## Le poste qui retient la chaîne : son indice, ou -1 si tous vont du même pas.
static func goulot(comp: T.Company, volumes: Dictionary = {}) -> int:
	var d := debits(comp, volumes)
	return d.find(d.min()) if d.max() - d.min() > 0.02 else -1


## Un réglage de la cadence choisie (débit, fiabilité, prestige, humeur) ; « defaut » à la cadence normale.
static func cadence(comp: T.Company, quoi: String, defaut: float) -> float:
	if comp.cadence == "":
		return defaut
	return float(p().get("cadences", {}).get(comp.cadence, {}).get(quoi, defaut))


static func prix_machine(world: T.World, comp: T.Company) -> float:
	return ceilf(maxf(100.0, comp.capacity) * float(p()["machine"]["prix_place"]) * salaire(world) / 1000.0) * 1000.0


static func salaire(world: T.World) -> float:
	return pow(1 + D.BUDGET_GROWTH, world.t / 4.0)


# ----------------------------------------------------------------------------- le parc des voitures neuves
## Places du parc : une part de la capacité, plus les agrandissements.
static func places_parc(world: T.World, comp: T.Company) -> int:
	if not world.chaine:
		return 1000000
	var k: Dictionary = p()["parc"]
	var n: float = comp.capacity * (float(k["part"]) + float(k["pas"]) * comp.parc_plus)
	for s in comp.sites:
		if s["reste"] == 0:
			n += float(s["places"]) * float(p()["sites"][s["site"]].get("parc", 0.0))
	return int(D.rnd10(n))


static func stock_total(comp: T.Company) -> int:
	var n := 0
	for m in comp.active_models():
		n += m.stock
	return n


static func prix_parc(world: T.World, comp: T.Company) -> float:
	var k: Dictionary = p()["parc"]
	return ceilf(maxf(100.0, comp.capacity) * float(k["pas"]) * float(k["prix_place"]) * salaire(world) / 1000.0) * 1000.0


## Ce que coûte le trop-plein en fin de trimestre : un terrain loué par voiture, et la décote des voitures restées dehors.
static func debordement(world: T.World, comp: T.Company) -> Dictionary:
	var n := stock_total(comp) - places_parc(world, comp)
	if not world.chaine or n <= 0:
		return {"n": 0, "cout": 0.0}
	var valeur := 0.0
	for m in comp.active_models():
		valeur += m.stock_value
	var k: Dictionary = p()["parc"]
	return {"n": n, "cout": n * float(k["location"]) * salaire(world) + valeur * n / maxf(1.0, stock_total(comp)) * float(k["decote"])}


# ----------------------------------------------------------------------------- les autres usines
static func site(comp: T.Company, cle: String) -> Dictionary:
	for s in comp.sites:
		if s["site"] == cle:
			return s
	return {}


## Places en service dans les autres usines (elles comptent dans capacity).
static func places_sites(comp: T.Company) -> int:
	var n := 0
	for s in comp.sites:
		if s["reste"] == 0:
			n += int(s["places"])
	return n


## Qui occupe ce terrain (une entreprise, ou null).
static func occupant(world: T.World, cle: String) -> T.Company:
	for c in world.companies:
		if c != null and not c.bankrupt and not site(c, cle).is_empty():
			return c
	return null


## Frais fixes en plus des places : une direction par usine.
static func siege(world: T.World, comp: T.Company) -> float:
	var n := 0
	for s in comp.sites:
		if s["reste"] == 0 and not s.get("ia", false):
			n += 1
	return n * float(p().get("siege", 0.0)) * salaire(world)


## Ce que coûte une usine de « places » places sur ce terrain : {possible, raison, terrain, usine, cout, delai, frais}.
static func devis(world: T.World, comp: T.Company, cle: String, places: int, part: float) -> Dictionary:
	var c := p()
	if not world.chaine or not c["sites"].has(cle):
		return {"possible": false, "raison": "Ce terrain n'existe pas."}
	var s: Dictionary = c["sites"][cle]
	var out := {"possible": true, "raison": "", "terrain": round(float(s["terrain"]) * salaire(world) / 1000.0) * 1000.0,
			"usine": places * float(c["cout_place"]), "delai": int(s.get("delai", c["delai"])),
			"frais": (places * D.FACTORY_FIXED + float(c["siege"])) * salaire(world)}
	out["cout"] = out["terrain"] + out["usine"]
	var o := occupant(world, cle)
	if o != null:
		out["possible"] = false
		out["raison"] = "Vous y avez déjà une usine." if o == comp else "%s y a bâti la sienne." % o.name
	elif not (c["places"] as Array).any(func(x): return int(x) == places):
		out["possible"] = false
		out["raison"] = "Taille inconnue."
	elif world.t < int(c["des_t"]):
		out["possible"] = false
		out["raison"] = "Pas avant %d : la banque veut d'abord voir tourner la première usine." % (D.START_YEAR + int(c["des_t"]) / 4)
	elif part > float(c["part_maxi"]) and not s.get("libre", false):
		out["possible"] = false
		out["raison"] = "La préfecture refuse : vous vendez déjà %d %% des voitures de la ville, plus que les %d %% admis ici." % [int(round(100 * part)), int(round(100 * float(c["part_maxi"])))]
	elif world.t + out["delai"] + 4 >= world.end_t:
		out["possible"] = false
		out["raison"] = "Trop tard : elle ouvrirait à la fin de la partie."
	return out


## Coût de revient d'une carrosserie selon l'endroit où on la fabrique : une usine qui ne fait qu'elle travaille en série
## (« serie »), et chaque terrain a son avantage ou son défaut (« cout »).
static func cout_sites(comp: T.Company, corps: String) -> float:
	if comp.sites.is_empty() or comp.capacity <= 0:
		return 1.0
	var c := p()
	var f := 1.0
	for s in comp.sites:
		if s["reste"] > 0:
			continue
		var part: float = float(s["places"]) / comp.capacity
		if s.get("corps", "") == corps:
			var fait: float = clampf(float(s.get("part", 1.0)), 0.0, 1.0)
			f -= float(c["serie"]) * fait
			f += (float(c["sites"][s["site"]].get("cout", 1.0)) - 1.0) * fait
		elif s.get("corps", "") == "":
			f += (float(c["sites"][s["site"]].get("cout", 1.0)) - 1.0) * part
	return f


## Répartit la capacité entre les modèles quand une usine est réservée à une carrosserie. objectifs : {modèle: voitures} ;
## rend {modèle: voitures fabriquées}. cap : ce que toutes les usines sortent ce trimestre ; cap_pleine : leur capacité.
static func repartir(comp: T.Company, objectifs: Dictionary, cap: float) -> Dictionary:
	var reserve := {}
	var plein: float = maxf(1.0, comp.capacity)
	for s in comp.sites:
		if s["reste"] == 0 and s.get("corps", "") != "":
			reserve[s["corps"]] = reserve.get(s["corps"], 0.0) + float(s["places"]) * cap / plein
	var commun := cap
	for k in reserve:
		commun -= reserve[k]
	var out := {}
	var reste := {}
	var total_reste := 0.0
	for m in objectifs:
		var r: float = minf(float(objectifs[m]), reserve.get(m.spec.body, 0.0))
		out[m] = r
		reste[m] = float(objectifs[m]) - r
		total_reste += reste[m]
	var ech: float = minf(1.0, maxf(0.0, commun) / total_reste) if total_reste > 0.0 else 0.0
	for m in objectifs:
		out[m] += reste[m] * ech
	# ce que l'usine réservée fait de sa carrosserie, pour le coût de revient du trimestre suivant
	for s in comp.sites:
		if s["reste"] == 0 and s.get("corps", "") != "":
			for m in objectifs:
				if m.spec.body == s["corps"] and out[m] > 0.0:
					s["part"] = minf(1.0, reserve[s["corps"]] / out[m])
	return out
