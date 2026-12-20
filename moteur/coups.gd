# Coups bas entre constructeurs (règles 0.9) : espionnage industriel, débauchage d'un ingénieur, sabotage d'usine,
# et le service de sécurité qui en protège. Paramètres : donnees.json, « coups ». Chaque coup a un prix, une chance
# de réussir et, pour les deux coups illégaux, un risque d'être découvert (amende, réputation). Le joueur et les
# concurrents ont les mêmes règles. Aucun effet en règles 0.8 et antérieures.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Fmt = preload("res://moteur/fmt.gd")

const TYPES := ["espionnage", "debauchage", "sabotage"]
const NOMS := {"espionnage": "Espionnage industriel", "debauchage": "Débauchage d'un ingénieur", "sabotage": "Sabotage de l'usine"}


static func _entreprise(world: T.World, nom) -> T.Company:
	for c in world.companies:
		if c != null and c.name == nom:
			return c
	return null


static func _cout(world: T.World, base: float) -> float:
	return round(base * E.wage(world.t) / 1000.0) * 1000.0


## Technologie que l'espion peut copier chez la cible : une qu'elle maîtrise ou qu'elle cherche et que nous n'avons
## pas, accessible (pas d'exclusivité en cours). Notre programme en cours d'abord, si la cible le connaît : c'est là
## que les plans servent tout de suite ; sinon la moins chère. "" s'il n'y a rien à prendre.
static func tech_a_copier(world: T.World, c: T.Company, cible: T.Company) -> String:
	if c.research != null and (cible.techs.has(c.research) or cible.research == c.research):
		var tc: Array = E.tech_terms(world, c, c.research)
		if tc[0] and c.rd_progress.get(c.research, 0.0) < 0.95 * tc[1]:
			return c.research
	var mieux := ""
	for t in D.TECHS:
		if c.techs.has(t.key) or not (cible.techs.has(t.key) or cible.research == t.key):
			continue
		var tt: Array = E.tech_terms(world, c, t.key)
		if not tt[0] or c.rd_progress.get(t.key, 0.0) >= 0.95 * tt[1]:
			continue
		if mieux == "" or t.cost < D.TECH[mieux].cost:
			mieux = t.key
	return mieux


## Ce que vaut un coup contre cette cible, pour l'afficher et pour la décision des IA :
## {possible, raison, cout, reussite, decouvert, amende, reputation, …}.
static func chiffres(world: T.World, c: T.Company, type: String, cible: T.Company) -> Dictionary:
	if not world.coups_actifs() or not D.COUPS.has(type):
		return {"possible": false, "raison": "Ces pratiques n'existent pas dans cette partie."}
	var p: Dictionary = D.COUPS[type]
	var out := {"possible": true, "raison": "", "cout": _cout(world, float(p["cout"])), "reussite": float(p["reussite"]),
			"decouvert": float(p.get("decouvert", 0.0)), "amende": 0.0, "reputation": float(p.get("reputation", 0.0))}
	if cible != null and cible.securite:
		var s: Dictionary = D.COUPS["securite"]
		out["reussite"] *= float(s["reussite"])
		out["decouvert"] = minf(0.9, out["decouvert"] * float(s["decouvert"]))
		out["garde"] = true
	match type:
		"espionnage":
			out["amende"] = float(p["amende"]) * out["cout"]
			out["tech"] = tech_a_copier(world, c, cible) if cible != null else ""
			out["gain"] = float(p["part"]) * D.TECH[out["tech"]].cost if out["tech"] != "" else 0.0
		"debauchage":
			out["frais_echec"] = round(float(p["frais_echec"]) * out["cout"] / 1000.0) * 1000.0
			out["recul"] = float(p["recul"]) * D.TECH[cible.research].cost if cible != null and cible.research != null else 0.0
			out["elan"] = float(p["elan"]) * D.TECH[c.research].cost if c.research != null else 0.0
		"sabotage":
			out["amende"] = _cout(world, float(p["amende"]))
			out["part"] = float(p["part"])
			# Ce que le coup lui coûterait vraiment : une usine qui ne tourne pas à plein rattrape sans rien perdre.
			out["util"] = float(cible.last.get("util", 0.0)) if cible != null else 0.0
			out["perte"] = maxi(0, int(round(cible.capacity * (out["util"] - (1.0 - out["part"]))))) if cible != null else 0
			# La remise en état des chaînes, à la charge de la victime : c'est par là que le coup lui coûte à coup sûr.
			out["reparation"] = round(out["part"] * cible.capacity * float(p.get("reparation", 0.0)) * E.wage(world.t) / 1000.0) * 1000.0 if cible != null else 0.0
	var raison := ""
	if cible == null or cible == c or cible.bankrupt or cible.capacity <= 0:
		raison = "Cette entreprise n'est pas une cible."
	elif c.bankrupt or c.capacity <= 0:
		raison = "Votre entreprise n'est pas encore fondée."
	elif int(c.coups_mem.get("_", -99)) == world.t:
		raison = "Un seul coup par trimestre : attendez le prochain."
	elif world.t - int(c.coups_mem.get("%s|%s" % [type, cible.name], -99)) < int(D.COUPS["pause"]):
		var reste: int = int(D.COUPS["pause"]) - (world.t - int(c.coups_mem.get("%s|%s" % [type, cible.name], -99)))
		raison = "Trop tôt pour recommencer contre %s : encore %d trimestre%s." % [cible.name, reste, "s" if reste > 1 else ""]
	elif type == "debauchage" and cible.research == null:
		raison = "%s ne mène aucun programme de recherche : personne à débaucher." % cible.name
	elif c.cash + maxf(0.0, c.credit_line() - c.debt) < out["cout"]:
		raison = "Financement insuffisant (trésorerie et crédit disponible)."
	out["possible"] = raison == ""
	out["raison"] = raison
	return out


## Tente un coup. Renvoie {"ok": false, "message"} s'il est impossible, sinon
## {"ok": true, "reussi", "decouvert", "message", "cout"} : le message est ce qu'on dit à son auteur.
static func lancer(world: T.World, c: T.Company, type: String, cible: T.Company) -> Dictionary:
	var ch := chiffres(world, c, type, cible)
	if not ch.get("possible", false):
		return {"ok": false, "message": ch.get("raison", "Coup impossible.")}
	var hasard := RandomNumberGenerator.new()
	hasard.seed = hash([world.seed, world.t, c.name, type, cible.name, "coup"])
	var reussi: bool = hasard.randf() < float(ch["reussite"])
	var decouvert: bool = hasard.randf() < float(ch["decouvert"])
	c.coups_mem["_"] = world.t
	c.coups_mem["%s|%s" % [type, cible.name]] = world.t
	var cout: float = ch["cout"]
	var msg := ""
	match type:
		"espionnage":
			if reussi:
				c.espions[cible.name] = world.t + 4
				var cle: String = ch.get("tech", "")
				if cle != "":
					var tt: Array = E.tech_terms(world, c, cle)
					c.rd_progress[cle] = minf(0.95 * tt[1], c.rd_progress.get(cle, 0.0) + float(ch["gain"]))
					msg = "Espionnage réussi chez %s : des plans rapportés (%s : %s de recherche gagnés), et ses projets de modèles connus pendant un an." % [
							cible.name, D.TECH[cle].name.to_lower(), Fmt.money(ch["gain"])]
				else:
					msg = "Espionnage réussi chez %s : rien à copier côté technique, mais ses projets de modèles sont connus pendant un an." % cible.name
			else:
				msg = "Espionnage manqué chez %s : notre homme est revenu les mains vides." % cible.name
		"debauchage":
			if reussi:
				if cible.research != null:
					cible.rd_progress[cible.research] = maxf(0.0, cible.rd_progress.get(cible.research, 0.0) - float(ch["recul"]))
				var gain := 0.0
				if c.research != null:
					var tt: Array = E.tech_terms(world, c, c.research)
					var avant: float = c.rd_progress.get(c.research, 0.0)
					# jamais de recul : un programme déjà au-delà du plafond garde son avancement (audit 0.9a7)
					var plafond := minf(0.95 * tt[1], avant + float(ch["elan"]))
					c.rd_progress[c.research] = maxf(avant, plafond) if world.annexes_actives() else plafond
					gain = c.rd_progress[c.research] - avant
				var notre := " (nous n'avions aucun programme à lui confier)"
				if c.research != null:
					notre = (", le nôtre avance de %s" % Fmt.money(gain)) if gain >= 1.0 else ", mais le nôtre était presque achevé : il n'y gagne rien"
				msg = "Un ingénieur %s rejoint notre bureau d'études : son ancien programme prend du retard%s." % [Fmt.de(cible.name), notre]
				world.news.append("%s débauche un ingénieur %s." % [c.name, Fmt.de(cible.name)])
			else:
				cout = float(ch["frais_echec"])
				msg = "L'ingénieur %s a décliné notre offre : il reste les frais d'approche." % Fmt.de(cible.name)
		"sabotage":
			if reussi:
				cible.sabotage_t = world.t
				cible.sabotage_part = float(ch["part"])
				E.book(cible, "coups", float(ch.get("reparation", 0.0)))
				msg = "Sabotage réussi : l'usine %s perd %d %% de sa capacité ce trimestre, et la remise en état lui coûtera %s." % [Fmt.de(cible.name),
						int(round(100 * float(ch["part"]))), Fmt.money(ch.get("reparation", 0.0))]
				world.news.append("Incident à l'usine %s : une partie des chaînes est à l'arrêt ce trimestre." % Fmt.de(cible.name))
			else:
				msg = "Sabotage manqué : l'usine %s tourne comme avant." % Fmt.de(cible.name)
	if decouvert:
		cout += float(ch["amende"])
		c.reputation = D.clampx(c.reputation - float(ch["reputation"]))
		msg += " [b]L'affaire est découverte[/b] : %s d'amende, et la réputation de la marque perd %d points." % [Fmt.money(ch["amende"]), int(ch["reputation"])]
		world.news.append("Scandale : %s pris la main dans le sac (%s chez %s). Amende et réputation ternie." % [c.name, NOMS[type].to_lower(), cible.name])
	E.book(c, "coups", cout)
	return {"ok": true, "reussi": reussi, "decouvert": decouvert, "message": msg, "cout": cout}


## Voit-on les modèles à l'étude de ce concurrent (espionnage réussi il y a moins d'un an) ?
static func voit_projets(world: T.World, c: T.Company, cible: T.Company) -> bool:
	return world.coups_actifs() and int(c.espions.get(cible.name, -1)) >= world.t


## Service de sécurité : coût du trimestre (0 s'il n'y en a pas).
static func cout_securite(world: T.World) -> float:
	return _cout(world, float(D.COUPS["securite"]["cout"])) if D.COUPS.has("securite") else 0.0


## Début du calcul d'un trimestre : le service de sécurité se paie, puis chaque concurrent peut tenter un coup, le plus
## souvent contre le constructeur le mieux valorisé (tirage propre à l'entreprise et au trimestre).
static func debut_de_trimestre(world: T.World) -> void:
	if not world.coups_actifs():
		return
	if world.pot_de_vin_actif():
		_scandales(world)
	if world.variete_active() and world.t >= 8 and world.t % 4 == 0:
		# règles 0.9d : une fois par an, le concurrent le mieux valorisé engage un service de sécurité (c'est lui que
		# visent les coups) ; celui qui ne l'est plus le congédie
		var premier: T.Company = null
		for c in world.active():
			if premier == null or c.value() > premier.value():
				premier = c
		for c in world.active():
			if c.is_ai and not c.ai_mem.get("sans_securite", false):
				c.securite = c == premier and c.cash > 400000.0
	for c in world.active():
		if c.securite:
			E.book(c, "coups", cout_securite(world))
	var p: Dictionary = D.COUPS.get("ia", {})
	if world.t < int(p.get("des_t", 8)) or world.t >= world.end_t - 1:
		return
	for c in world.active():
		if not c.is_ai or c.capacity <= 0 or c.over_limit > 0:
			continue
		var r := RandomNumberGenerator.new()
		r.seed = hash([world.seed, world.t, c.name, "coups"])
		if r.randf() >= float(p.get("chance", 0.0)):
			continue
		var cible: T.Company = null
		var autres: Array = []
		for o in world.active():
			if o != c and o.capacity > 0:
				autres.append(o)
				if cible == null or o.value() > cible.value():
					cible = o
		if cible == null:
			continue
		if r.randf() >= float(p.get("premier", 1.0)):   # pas toujours le premier : personne n'est à l'abri
			cible = autres[r.randi_range(0, autres.size() - 1)]
		var ordre: Array = TYPES.duplicate()
		var k := r.randi_range(0, 2)                 # un type au hasard d'abord, les autres ensuite s'il est impossible
		ordre = ordre.slice(k) + ordre.slice(0, k)
		for type in ordre:
			var ch := chiffres(world, c, type, cible)
			if ch.get("possible", false) and _utile(type, ch) and c.cash >= 4.0 * float(ch["cout"]) + float(ch["amende"]):
				var res := lancer(world, c, type, cible)
				if res.get("ok", false) and not cible.is_ai:
					_prevenir(world, c, cible, type, res)
				break


## Le coup rapporterait-il quelque chose ? Les concurrents ne paient pas pour rien : pas d'espion là où il n'y a
## rien à copier, pas de sabotage d'une usine qui a de la marge.
## Règles 0.9g : chaque trimestre de faveur, la presse peut découvrir l'enveloppe : amende, réputation, fin de la faveur.
static func _scandales(world: T.World) -> void:
	var p := D.POT_DE_VIN
	for c in world.active():
		if c.faveur_t < world.t or c.enveloppe_t < 0:
			continue
		var h := RandomNumberGenerator.new()
		h.seed = hash([world.seed, world.t, c.name, "enveloppe"])
		if h.randf() < float(p.get("scandale", 0.12)):
			var amende := float(p.get("amende", 100000))
			c.reputation = maxf(0.0, c.reputation - float(p.get("reputation", 6)))
			c.faveur_t = -1
			E.book(c, "coups", amende)
			world.news.append("SCANDALE À LA MAIRIE : %s a glissé une enveloppe au maire. Amende de %s, et la faveur s'arrête là." % [c.name, Fmt.money(amende)])


static func _utile(type: String, ch: Dictionary) -> bool:
	match type:
		"espionnage": return float(ch.get("gain", 0.0)) > 0.0
		"debauchage": return float(ch.get("recul", 0.0)) > 0.0
		"sabotage": return int(ch.get("perte", 0)) > 0
	return false


## Ce que la victime apprend (le joueur) : rien d'un espionnage resté secret ; le reste se voit.
static func _prevenir(world: T.World, auteur: T.Company, cible: T.Company, type: String, res: Dictionary) -> void:
	match type:
		"espionnage":
			if res["decouvert"]:
				world.news.append("Un homme %s a été surpris dans notre bureau d'études%s." % [Fmt.de(auteur.name), " ; il avait eu le temps de copier des plans" if res["reussi"] else ""])
		"debauchage":
			if res["reussi"]:
				world.news.append("Un de nos ingénieurs est parti chez %s : notre programme de recherche prend du retard." % auteur.name)
		"sabotage":
			if res["reussi"] and not res["decouvert"]:
				world.news.append("Sabotage ou accident ? Personne n'a rien vu, mais notre usine tournera au ralenti ce trimestre, et il faut payer la remise en état.")
			elif res["reussi"]:
				world.news.append("Notre usine a été sabotée par des hommes %s : elle tournera au ralenti ce trimestre, et il faut payer la remise en état." % Fmt.de(auteur.name))
