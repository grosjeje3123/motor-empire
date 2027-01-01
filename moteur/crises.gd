# Les crises (0.18a3, regles_010.crises), parties neuves du joueur (World.chaine) :
# - le vice de série, une fois par partie : une voiture vendue par milliers tombe en panne. Il frappe un des constructeurs
#   historiques, et de loin le plus souvent celui qui met peu en recherche au regard de ce qu'il pourrait y mettre et qui vend
#   beaucoup. Mesuré : à la part du chiffre d'affaires, il tombait toujours sur le constructeur en difficulté, qui n'a plus de
#   quoi chercher ; d'où « effort », la recherche rapportée aux moyens (recherche + bénéfices + caisse qui dort) ;
# - la conduite à tenir passe par les grandes décisions (moteur/carrefours.gd, clé « vice ») ; les rivaux en profitent ;
# - le scandale du patron, chez un concurrent, deux parties sur trois.
# Les dates sont tirées de la graine : rien à sauver avant que la crise n'arrive (Company.crises).
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const O = preload("res://moteur/offres.gd")
const R = preload("res://moteur/reseau.gd")
const Fmt = preload("res://moteur/fmt.gd")

const NIVEAUX := ["sans", "courants", "pousses"]


static func p(world: T.World) -> Dictionary:
	return D.REGLES_010.get("crises", {}) if world != null and world.chaine else {}


static func _des(world: T.World, quoi: String) -> RandomNumberGenerator:
	var des := RandomNumberGenerator.new()
	des.seed = hash([world.seed, "crise", quoi])
	des.randi()
	return des


# ----------------------------------------------------------------------------- la recherche et les essais
## Ce que coûte ce trimestre le banc d'endurance (part du chiffre d'affaires du trimestre moyen de l'année passée).
static func cout_endurance(world: T.World, comp: T.Company, niveau: int = -1) -> float:
	var q := p(world)
	if q.is_empty():
		return 0.0
	var n := comp.endurance if niveau < 0 else niveau
	var part: float = float(q["endurance"][NIVEAUX[clampi(n, 0, 2)]]["part"])
	return roundf(part * D.psum_last(comp.revenue_hist, 4) / maxf(1.0, minf(4.0, comp.revenue_hist.size())) / 100.0) * 100.0


## L'effort de recherche des trois dernières années : {recherche, moyens, part (0 à 1)}.
static func effort(world: T.World, comp: T.Company) -> Dictionary:
	var q: Dictionary = p(world).get("vice", {})
	if q.is_empty():
		return {"recherche": 0.0, "moyens": 0.0, "part": 1.0}
	var r := 0.0
	for x in comp.recherche_hist:
		r += float(x)
	var n := comp.recherche_hist.size()
	var gains := 0.0
	for x in comp.profit_hist.slice(-n) if n > 0 else []:
		gains += maxf(0.0, float(x))
	var dort: float = maxf(0.0, comp.cash - float(q["caisse_utile"]) * E.wage(world.t))
	var moyens: float = r + gains + float(q["caisse_part"]) * dort
	return {"recherche": r, "moyens": moyens, "part": r / moyens if moyens > 0.0 else 1.0}


## Une maison au bord de la faillite est épargnée : la crise doit bousculer le classement, pas achever le dernier.
static func fragile(world: T.World, comp: T.Company) -> bool:
	var q: Dictionary = p(world).get("vice", {})
	if comp.bankrupt or comp.over_limit > 0 or comp.active_models().is_empty() or not E.importateur(world, comp).is_empty():
		return true
	var tete := 0.0
	for c in world.active():
		tete = maxf(tete, c.value())
	return comp.value() < float(q.get("epargne", 0.0)) * tete or (comp.cash < 0.0 and D.psum_last(comp.profit_hist, 4) < 0.0)


## Le poids d'un constructeur au tirage : les voitures vendues en trois ans, fois ce qui manque à son effort.
static func poids(world: T.World, comp: T.Company) -> float:
	var q: Dictionary = p(world).get("vice", {})
	if q.is_empty() or fragile(world, comp):
		return 0.0
	var manque: float = 1.0 - clampf(float(effort(world, comp)["part"]) / float(q["effort_sur"]), 0.0, 1.0)
	var ventes := D.psum_last(comp.units_hist, 12)
	return ventes * (float(q["plancher"]) + pow(manque, float(q["puissance"]))) * float(p(world)["endurance"][NIVEAUX[comp.endurance]]["risque"])


## [[entreprise, sa part du risque]], du plus exposé au moins exposé. La somme fait 1, ou moins quand tous ceux qui pourraient être
## touchés font ce qu'il faut : le tirage peut alors ne frapper personne, et se refait un an plus tard.
static func risques(world: T.World) -> Array:
	var l := []
	var somme := 0.0
	var ventes := 0.0
	for c in world.active():
		var x := poids(world, c)
		somme += x
		ventes += D.psum_last(c.units_hist, 12)
		l.append([c, x])
	somme = maxf(somme, float(p(world).get("vice", {}).get("reference", 0.0)) * ventes)
	for x in l:
		x[1] = x[1] / somme if somme > 0.0 else 0.0
	l.sort_custom(func(a, b): return a[1] > b[1])
	return l


## Le risque du joueur en un mot : "" (hors de portée), "faible", "moyen" ou "élevé", et sa part.
static func risque(world: T.World, comp: T.Company) -> Array:
	if p(world).is_empty() or vice_passe(world) or world.t > fenetre(world)[1]:
		return ["", 0.0]
	for x in risques(world):
		if x[0] == comp:
			return ["élevé" if x[1] >= 0.45 else ("moyen" if x[1] >= 0.2 else "faible"), x[1]]
	return ["faible", 0.0]


## 0.18a5 : la grande panne approche (deux ans avant la première date possible) et n'est pas encore passée : on en parle.
static func en_vue(world: T.World) -> bool:
	return not p(world).is_empty() and not vice_passe(world) and world.t >= int(fenetre(world)[0]) - 8 and world.t <= int(fenetre(world)[1])


# ----------------------------------------------------------------------------- les dates
static func fenetre(world: T.World) -> Array:
	var q: Dictionary = p(world)["vice"]
	return q["fenetre"] if world.complet() else q["fenetre_demo"]


static func date_vice(world: T.World) -> int:
	var f := fenetre(world)
	return _libre(_des(world, "vice").randi_range(int(f[0]), int(f[1])))


## Le premier trimestre à partir de t où aucune autre grande décision n'attend : une seule à la fois.
static func _libre(t: int) -> int:
	while (D.REGLES_010.get("carrefours", {}).get("liste", []) as Array).any(func(x): return int(x["t"]) == t):
		t += 1
	return t


## Le tirage se fait à la date du vice, puis un an plus tard, et ainsi de suite, tant que personne n'est frappé.
static func _tirage(world: T.World) -> bool:
	var a := date_vice(world)
	while a < world.t:
		a = _libre(a + 4)
	return a == world.t


## -1 : pas de scandale dans cette partie.
static func date_scandale(world: T.World) -> int:
	var q: Dictionary = p(world).get("scandale", {})
	if q.is_empty():
		return -1
	var des := _des(world, "scandale")
	if des.randf() >= float(q["chance"]):
		return -1
	var f: Array = q["fenetre"] if world.complet() else q["fenetre_demo"]
	var t := des.randi_range(int(f[0]), int(f[1]))
	var v := date_vice(world)
	if absi(t - v) < int(q["ecart"]):                # pas les deux à la fois
		t = v - int(q["ecart"]) if v - int(q["ecart"]) >= int(f[0]) else v + int(q["ecart"])
	return t


static func de_type(comp: T.Company, type: String) -> Dictionary:
	for x in comp.crises:
		if x["type"] == type:
			return x
	return {}


static func vice_passe(world: T.World) -> bool:
	return world.companies.any(func(c): return not de_type(c, "vice").is_empty())


# ----------------------------------------------------------------------------- le trimestre
## À la fin du trimestre, pour celui qui s'ouvre : la recherche notée, une crise qui éclate, un secret qui sort.
static func fin_de_trimestre(world: T.World) -> void:
	var q := p(world)
	if q.is_empty():
		return
	for c in world.active():
		c.recherche_hist.append(float(c.last.get("rd", 0.0)))
		if c.recherche_hist.size() > 12:
			c.recherche_hist = c.recherche_hist.slice(-12)
	if world.t >= world.end_t:
		return
	if not vice_passe(world) and world.t <= fenetre(world)[1] + 1 and _tirage(world):
		_vice(world)
	for c in world.active():
		var v := de_type(c, "vice")
		if not v.is_empty() and int(v.get("su", -1)) < 0 and c.carrefours.get("vice", "") == "silence" and world.t == int(v["t"]) + int(q["vice"]["fuite"]["delai"]) \
				and _des(world, "fuite").randf() < float(q["vice"]["fuite"]["chance"]):
			v["su"] = world.t
			c.reputation = D.clampx(c.reputation + float(q["vice"]["fuite"]["reputation"]))
			world.news.append("%s savait : L'Écho publie la note interne sur les pannes de la %s, « à réparer sans en parler »." % [c.name, v["modele"]])
			_perdre_un_agent(world, c, v)
	var ts := date_scandale(world)
	if ts >= 0 and world.t >= ts and world.t <= ts + 3 and not world.companies.any(func(c): return not de_type(c, "scandale").is_empty()):
		_scandale(world)


## Qui est frappé, [entreprise, sa part du risque] ou [] si personne. 0.18a5 (audit 0.18a4 : « 100 F de plus sur le prix, et la
## crise passe chez Montclair ») : chacun garde la même part de risque, mais la sienne se tire avec ses propres dés (le plus
## grand de log(part) + un tirage de Gumbel a exactement la probabilité « part »). Un petit changement chez l'un ne déplace
## plus la crise d'un constructeur à l'autre : il faut que les risques aient vraiment changé.
static func tirer(world: T.World, l: Array) -> Array:
	var reste := 1.0
	var best := []
	var haut := -INF
	for x in l + [[null, 0.0]]:
		var part: float = x[1] if x[0] != null else maxf(0.0, reste)
		reste -= x[1]
		if part <= 1e-9:
			continue
		var u := clampf(_des(world, "victime%d|%s" % [world.t, x[0].name if x[0] != null else ""]).randf(), 1e-9, 1.0 - 1e-9)
		var s := log(part) - log(-log(u))
		if s > haut:
			haut = s
			best = [x[0], part]
	return best if not best.is_empty() and best[0] != null else []


static func _vice(world: T.World) -> void:
	var x := tirer(world, risques(world))
	if x.is_empty():
		return
	var c: T.Company = x[0]
	var m = null
	for y in c.active_models():
		if m == null or int(y.last.get("sold", 0)) > int(m.last.get("sold", 0)):
			m = y
	c.crises.append({"type": "vice", "t": world.t, "modele": m.name, "corps": m.spec.body, "part": snappedf(x[1], 0.01)})
	world.news.append("%s : %s" % [c.name, String(p(world)["vice"]["nouvelle"]).replace("{modele}", m.name)])


## La conduite est choisie : les clients perdus vont voir ailleurs, et qui nie perd un agent. Le mieux placé des autres saute sur
## l'occasion. Sans places d'usine en plus, il ne pouvait pas servir ces clients-là, et le premier revenait en deux ans (mesuré).
static func apres_choix(world: T.World, comp: T.Company, choix: String) -> void:
	var v := de_type(comp, "vice")
	if v.is_empty():
		return
	if p(world)["vice"]["agents"].has(choix):
		_perdre_un_agent(world, comp, v)
	var l: Array = world.active().filter(func(c): return c != comp and E.importateur(world, c).is_empty() and not c.active_models().is_empty() and c.over_limit == 0)
	if l.is_empty():
		return
	l.sort_custom(func(a, b): return a.value() > b.value())
	var c: T.Company = l[0]
	v["profite"] = c.name
	c.agrandissements = maxi(0, c.agrandissements - 1)
	if c.is_ai and not (world.has_meta("joueur_auto") and c == world.companies[0]):
		c.ai_mem["forme"] = "audace"
		c.ai_mem["forme_fin"] = world.t + int(p(world)["vice"]["elan"])
		c.ai_mem.erase("successeur")
		var q: Dictionary = p(world)["vice"]
		var apport: float = roundf(minf(float(q["apport"]) * comp.value(), float(q["apport_maxi"]) * E.wage(world.t)) / 100000.0) * 100000.0
		c.cash += apport
		var rendu: float = minf(c.debt, c.cash)
		c.debt -= rendu
		c.cash -= rendu
		world.news.append("%s flaire l'occasion : ses actionnaires remettent %s, la commune lui accorde un agrandissement, et ses vendeurs font le tour des clients %s." % [c.name, Fmt.money(apport), Fmt.de(comp.name)])
	else:
		world.news.append("Les clients %s cherchent une autre marque : la commune vous accorde un agrandissement de plus pour les servir." % Fmt.de(comp.name))


## Un agent quitte la marque : son enseigne passe au concurrent qui a le moins de concessions, s'il peut la payer ; sinon le
## terrain est à vendre.
static func _perdre_un_agent(world: T.World, comp: T.Company, v: Dictionary) -> void:
	if comp.dealers.size() < 2:
		return
	var rivaux: Array = world.active().filter(func(c): return c != comp and c.is_ai and E.importateur(world, c).is_empty() and not c.active_models().is_empty() and not (world.has_meta("joueur_auto") and c == world.companies[0]))
	rivaux.sort_custom(func(a, b): return a.dealers.size() < b.dealers.size() or (a.dealers.size() == b.dealers.size() and a.value() > b.value()))
	var best := []
	for r in rivaux:
		for d in D.DISTRICTS:
			if best.is_empty() and comp.dealers.has(d.key) and not r.dealers.has(d.key) and comp.lots.has(d.key) and r.cash > E.dealer_cost(world, comp.lots[d.key]) + 200000.0:
				best = [r, d.key]
	var q: String = best[1] if not best.is_empty() else E.dealer_keys(comp)[-1]
	var lot: String = comp.lots.get(q, "")
	if comp.halls.has(q) and comp.halls[q].get("atelier", false):
		R.fermer_atelier(world, comp, q)
	E.close_dealer(comp, q)
	v["agent"] = q
	if best.is_empty() or lot == "":
		world.news.append("%s : l'agent %s ferme boutique, le terrain est à vendre." % [comp.name, O.dans(q)])
		return
	var prix: float = E.dealer_cost(world, lot)
	E.open_dealer(best[0], q, lot, prix)
	E.noter_terrain(world, best[0], lot, prix)
	v["vers"] = best[0].name
	world.news.append("%s : l'agent %s change d'enseigne et passe chez %s." % [comp.name, O.dans(q), best[0].name])


static func _scandale(world: T.World) -> void:
	var q: Dictionary = p(world)["scandale"]
	var l: Array = world.active().filter(func(c): return c.is_ai and not fragile(world, c) and not (world.has_meta("joueur_auto") and c == world.companies[0]))
	if l.is_empty():
		return
	l.sort_custom(func(a, b): return a.value() > b.value())
	var c: T.Company = l[0] if _des(world, "qui").randf() < float(q["tete"]) else l[-1]
	c.crises.append({"type": "scandale", "t": world.t})
	c.reputation = D.clampx(c.reputation + float(q["reputation"]))
	c.ai_mem["forme"] = ""                          # deux trimestres sans tête, puis un successeur qui veut faire ses preuves
	c.ai_mem["forme_fin"] = world.t + int(q["vacance"])
	c.ai_mem["successeur"] = true
	world.news.append("%s : %s" % [c.name, q["nouvelle"]])


## Ce que pèsent les crises sur une entreprise ce trimestre, ajouté à Company.cf (moteur/carrefours.gd, recalculer).
static func peser(world: T.World, comp: T.Company) -> void:
	var q := p(world)
	if q.is_empty():
		return
	var plus := func(quoi: String, val: float) -> void:
		comp.cf[quoi] = float(comp.cf.get(quoi, 0.0)) + val
	var mien := de_type(comp, "vice")
	if not mien.is_empty() and world.t - int(mien["t"]) < int(q["vice"]["mefiance"]):
		comp.cf["mefiance"] = true
	if comp.endurance == 2:
		plus.call("fiab", float(q["endurance"]["pousses"]["fiab"]))
	for x in comp.crises:
		var liste: Array = []
		if x["type"] == "scandale":
			liste = [[int(x["t"]), q["scandale"]["effets"] + q["scandale"]["effets_de"].get(comp.name, [])]]
		elif int(x.get("su", -1)) >= 0:
			liste = [[int(x["su"]), q["vice"]["fuite"]["effets"]]]
		for y in liste:
			for e in y[1]:
				var age: int = world.t - y[0] - int(e.get("de", 0))
				if age >= 0 and age < int(e["duree"]):
					plus.call(e["quoi"], float(e["val"]))
	# les clients de la voiture en panne : à celui des autres qui est là pour les prendre
	for c in world.companies:
		var v := de_type(c, "vice") if c != comp else {}
		if v.is_empty() or not c.carrefours.has("vice"):
			continue
		var g: Dictionary = q["vice"]["conquete"][c.carrefours["vice"]]
		var age: int = world.t - int(v["t"])
		if age >= 0 and age < int(g["duree"]):
			plus.call("attrait", float(g["val"]))


# ----------------------------------------------------------------------------- les exigences
## La fiabilité que les acheteurs jugent normale : elle monte avec les années (0 : rien n'est exigé).
static func fiab_attendue(world: T.World, t: int = -1) -> float:
	var q: Dictionary = p(world).get("exigence", {})
	if t < 0:
		t = world.t                       # 0.18a4 : ou une date à venir, pour prévoir (moteur/declin.gd)
	if q.is_empty() or not world.complet() or t < int(q["des_t"]):
		return 0.0
	return lerpf(float(q["debut"]), float(q["fin"]), clampf(float(t - int(q["des_t"])) / (int(q["fin_t"]) - int(q["des_t"])), 0.0, 1.0))


## Le choix d'un concurrent : endormi, il ne teste plus ; audacieux et à l'aise, il teste tout.
static func endurance_ia(comp: T.Company, a_l_aise: bool) -> int:
	var forme: String = comp.ai_mem.get("forme", "")
	if forme == "endormi" or not a_l_aise:
		return 0
	return 2 if forme == "audace" else 1
