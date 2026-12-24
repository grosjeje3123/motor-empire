# Caractères des concurrents (règles 0.10, depuis la 0.11a1 ; audits de décembre 2026). Chaque constructeur a un coup
# qui lui ressemble, déclenché par ce que fait le joueur et suivi d'effets économiques réels : rien n'est tiré au sort.
#   Montclair, l'industriel établi : baisse le prix d'une voiture que celle du joueur devance deux trimestres de suite.
#   Adler, le technicien : recrute un ingénieur réputé quand le joueur le concurrence sur la recherche.
#   Bellandi, le challenger : ouvre une concession dans un quartier où le joueur est installé.
# Paramètres : bloc « caracteres » de regles_010 (donnees.json). Sans joueur humain en activité, il ne se passe rien.
extends RefCounted

const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Fmt = preload("res://moteur/fmt.gd")


static func agir(world: T.World, c: T.Company) -> void:
	if not world.regles_010() or c.bankrupt or not c.is_ai:
		return
	var p: Dictionary = D.REGLES_010.get("caracteres", {})
	if p.is_empty() or world.t < int(p.get("des_t", 0)):
		return
	var joueur: T.Company = null
	for x in world.companies:
		if not x.is_ai and x.capacity > 0 and not x.bankrupt:
			joueur = x
	# pour les mesures (tests/diag_auto.gd) : un joueur automatique en première place tient lieu de joueur
	if joueur == null and world.has_meta("joueur_auto") and world.companies[0] != c and not world.companies[0].bankrupt:
		joueur = world.companies[0]
	if joueur == null:
		return
	match c.name:
		"Montclair":
			baisse(world, c, joueur, p["montclair"])
		"Adler":
			ingenieur(world, c, joueur, p["adler"])
		"Bellandi":
			en_face(world, c, joueur, p["bellandi"])


## Montclair défend ses volumes : une de ses voitures se vend moins que celle du joueur dans la même carrosserie, deux
## trimestres de suite ? Il en baisse le prix (jamais sous son prix de revient majoré), au plus une fois tous les deux ans.
static func baisse(world: T.World, c: T.Company, joueur: T.Company, p: Dictionary) -> bool:
	var mem := c.ai_mem
	var pret: bool = world.t - int(mem.get("baisse_t", -99)) >= int(p["repos"]) and c.cash >= float(p["caisse_mini"])
	for m in c.active_models():
		if m.pending:
			continue
		var cle: String = "devance_" + m.spec.body
		var leur := int(m.last.get("sold", 0))
		var sien := 0
		for jm in joueur.active_models():
			if jm.spec.body == m.spec.body:
				sien += int(jm.last.get("sold", 0))
		if leur > 0 and float(sien) >= float(p.get("seuil", 1.0)) * float(leur) and (sien > leur or p.has("seuil")):
			mem[cle] = int(mem.get(cle, 0)) + 1
		else:
			mem.erase(cle)
		# 0.11a6 : il défend aussi une voiture dont les ventes reculent deux trimestres de suite, si le joueur vend
		# la même carrosserie — face à un joueur prudent, il ne bougeait jamais (audit 0.11a5 : 17 carrières sur 27)
		var recul: String = "recul_" + m.name
		var avant: String = "vendues_" + m.name
		var defend := false
		if p.has("recul") and sien > 0:
			if mem.has(avant) and float(leur) < float(mem[avant]) * (1.0 - float(p["recul"])):
				mem[recul] = int(mem.get(recul, 0)) + 1
			else:
				mem.erase(recul)
			defend = int(mem.get(recul, 0)) >= 2
		mem[avant] = leur
		var faites: String = "baisses_" + m.name
		if pret and (int(mem.get(cle, 0)) >= 2 or defend) and int(mem.get(faites, 0)) < int(p.get("par_modele", 99)):
			var plancher: float = E.unit_cost(m.spec, c, world) * float(p["marge_mini"]) / (1.0 - D.SALES_RATE)
			var nouveau: float = maxf(plancher, D.rnd10(m.price * (1.0 - float(p["baisse"]))))
			if nouveau <= m.price * 0.97:
				world.news.append("Montclair baisse de %d %% le prix de sa %s : %s au lieu de %s. %s" % [
						int(round(100.0 * (1.0 - nouveau / m.price))), m.name, Fmt.money(nouveau), Fmt.money(m.price),
						"La vôtre se vendait mieux." if sien > leur else ("La vôtre le talonnait." if int(mem.get(cle, 0)) >= 2 else "Ses ventes reculaient, et vous êtes sur le même créneau.")])
				m.price = nouveau
				mem["baisse_t"] = world.t
				mem[faites] = int(mem.get(faites, 0)) + 1
				mem.erase(cle)
				mem.erase(recul)
				return true
	return false


## Adler ne se laisse pas distancer au bureau d'études : si le joueur cherche la même technologie que lui, ou en
## maîtrise davantage, il s'offre un ingénieur réputé — une prime, et une part du chemin qui restait.
static func ingenieur(world: T.World, c: T.Company, joueur: T.Company, p: Dictionary) -> bool:
	var mem := c.ai_mem
	if c.research == null or world.t - int(mem.get("ingenieur_t", -99)) < int(p["repos"]) or c.cash < float(p["caisse_mini"]):
		return false
	if not (joueur.research == c.research or joueur.techs.size() > c.techs.size()):
		return false
	var tt: Array = E.tech_terms(world, c, c.research)
	if not tt[0]:
		return false
	var reste: float = float(tt[1]) - float(c.rd_progress.get(c.research, 0.0))
	if reste < float(p["reste_mini"]):
		return false
	c.cash -= float(p["prime"])
	c.rd_progress[c.research] = float(c.rd_progress.get(c.research, 0.0)) + reste * float(p["part"])
	mem["ingenieur_t"] = world.t
	world.news.append("Adler recrute un ingénieur réputé, venu de l'aviation : ses travaux sur « %s » avancent d'un coup%s." % [
			D.TECH[c.research].name, " — c'est le programme que vous menez aussi" if joueur.research == c.research else ""])
	return true


## Bellandi cherche le contact : il ouvre une concession dans le quartier le plus peuplé où le joueur est installé et
## où lui ne l'est pas, s'il y reste un terrain et s'il en a les moyens ; au plus une fois tous les deux ans.
static func en_face(world: T.World, c: T.Company, joueur: T.Company, p: Dictionary) -> bool:
	var mem := c.ai_mem
	if c.active_models().is_empty() or world.t - int(mem.get("face_t", -99)) < int(p["repos"]):
		return false
	var best = null
	for d in D.DISTRICTS:
		if not joueur.dealers.has(d.key) or c.dealers.has(d.key):
			continue
		var libres: Array = E.free_lots(world, d.key)
		if libres.is_empty():
			continue
		var cout: float = E.dealer_cost(world, libres[0])
		if c.cash < cout + float(p["caisse_mini"]):
			continue
		var poids: float = world.acheteurs(d) * float(c.bias.get(d.key, 1.0))
		if best == null or poids > best[0]:
			best = [poids, d, libres[0], cout]
	if best == null:
		return false
	E.open_dealer(c, best[1].key, best[2], best[3])
	E.noter_terrain(world, c, best[2], best[3])
	mem["face_t"] = world.t
	mem["dealer_t"] = world.t
	world.news.append("Bellandi ouvre une concession dans le quartier %s, en face de la vôtre." % best[1].name)
	return true
