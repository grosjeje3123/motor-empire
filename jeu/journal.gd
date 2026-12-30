# L'Écho de l'Automobile (0.10) : une une par trimestre, tirée des événements de la partie. Le gros titre va à
# l'événement le plus marquant (faillite, scandale, victoire en rallye, prise de la tête des ventes, nouveau modèle,
# match de presse, crise…), avec la photo de la voiture concernée ; viennent ensuite deux ou trois brèves, une
# réclame d'un concurrent et le classement des ventes. Les numéros sont gardés dans la sauvegarde (jeu/jeu.gd).
# Rien ici ne touche au moteur : le journal lit le rapport du trimestre et le monde.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Fmt = preload("res://moteur/fmt.gd")

const SLOGANS := {"citadine": "La ville est à vous.", "berline": "Le confort de toute la famille.",
		"break": "Du travail de la semaine aux vacances d'été.", "coupe": "Le plaisir de conduire, enfin.",
		"utilitaire": "Robuste comme votre métier."}
const MOIS := ["Janvier", "Avril", "Juillet", "Octobre"]


## Le numéro du trimestre qui vient de se clore. r : rapport de Jeu._rapport ; jeu : l'autoload Jeu.
static func numero(r: Dictionary, jeu, precedent: Dictionary) -> Dictionary:
	var w: T.World = jeu.world
	var joueur: T.Company = jeu.joueur
	var ventes := []                                   # [nom, voitures] du trimestre
	for c in w.companies:
		if c != null:
			ventes.append([c.name, int(c.last.get("units", 0)) if not c.bankrupt else 0, c.bankrupt])
	ventes.sort_custom(func(a, b): return a[1] > b[1])
	var total := 0
	for v in ventes:
		total += int(v[1])
	var tete: String = ventes[0][0] if not ventes.is_empty() and int(ventes[0][1]) > 0 else ""
	var nouvelles: Array = r.get("nouvelles", []).filter(func(n): return not String(n).begins_with("Offre à étudier") and not String(n).begins_with("Bureau d'études"))
	var une := _une(r, jeu, nouvelles, tete, precedent)
	var breves := []
	for n in nouvelles:
		if n == une.get("source", "") or breves.size() >= 3:
			continue
		breves.append(_breve(String(n)))
	if breves.size() < 2:
		breves.append({"titre": "Le marché du trimestre", "texte": "%d voitures neuves vendues en ville ce trimestre. %s" % [total,
				("%s mène les ventes avec %d %% du marché." % [tete, int(round(100.0 * ventes[0][1] / maxi(1, total)))]) if tete != "" else ""]})
	var t: int = w.t                                    # paraît au premier mois du trimestre qui commence
	return {"n": int(precedent.get("n", 0)) + 1, "t": t, "date": "%s %d" % [MOIS[posmod(t, 4)], 1950 + int(floor(t / 4.0))],
			"titre": une["titre"], "chapeau": une["chapeau"], "photo": une.get("photo", {}), "legende": une.get("legende", ""),
			"breves": breves, "reclame": _reclame(w, joueur, int(precedent.get("n", 0))), "ventes": ventes, "total": total, "tete": tete,
			"joueur": une.get("joueur", false), "genre": une.get("genre", ""),
			"concessions": _concessions(w), "unites": _unites(w)}


## Le gros titre : chaque événement du trimestre est candidat, avec un poids ; le même genre de titre que le numéro
## précédent perd des points, pour que la une change. Rend {titre, chapeau, photo, légende, source, joueur, genre}.
static func _une(r: Dictionary, jeu, nouvelles: Array, tete: String, precedent: Dictionary) -> Dictionary:
	var w: T.World = jeu.world
	var joueur: T.Company = jeu.joueur
	var nous: String = joueur.name
	var cands := []                                   # [poids, une]
	for n in nouvelles:
		var s := String(n)
		var qui := _entreprise_citee(w, s)
		if s.begins_with("FAILLITE"):
			cands.append([100, {"genre": "faillite", "titre": ("%s DÉPOSE LE BILAN" % qui.to_upper()) if qui != "" else "UN CONSTRUCTEUR DÉPOSE LE BILAN",
					"chapeau": s.substr(10) if s.length() > 10 else s, "source": n, "joueur": qui == nous, "photo": _photo(w, qui)}])
		elif s.begins_with("SCANDALE") or s.begins_with("Scandale"):
			cands.append([95, {"genre": "scandale", "titre": "SCANDALE CHEZ %s !" % qui.to_upper() if qui != "" else "SCANDALE !",
					"chapeau": s.get_slice(" : ", 1) if " : " in s else s, "source": n, "joueur": qui == nous, "photo": _photo(w, qui)}])
		elif s.contains(" remporte sa classe."):
			var epreuve := s.get_slice(" : ", 0)
			cands.append([90, {"genre": "rallye", "titre": "VICTOIRE AU %s !" % epreuve.to_upper().trim_prefix("LE ").trim_prefix("LA "),
					"chapeau": "%s Une belle publicité pour %s." % [s.get_slice(" : ", 1), qui if qui != "" else "le constructeur"],
					"source": n, "joueur": qui == nous, "photo": _photo(w, qui), "legende": "À l'arrivée du %s." % epreuve}])
		elif s.contains(" abandonne sur panne."):
			cands.append([60, {"genre": "rallye", "titre": "PANNE AU %s" % s.get_slice(" : ", 0).to_upper().trim_prefix("LE ").trim_prefix("LA "),
					"chapeau": "%s Les mécaniciens ont du travail." % s.get_slice(" : ", 1), "source": n, "joueur": qui == nous, "photo": _photo(w, qui)}])
		elif s.to_lower().contains("brevet"):
			cands.append([66, {"genre": "brevet", "titre": "%s DÉPOSE UN BREVET" % qui.to_upper() if qui != "" else "UN BREVET QUI CHANGE TOUT",
					"chapeau": s, "source": n, "joueur": qui == nous, "photo": _photo(w, qui)}])
		elif s.to_lower().contains("grève") or s.to_lower().contains("greve"):
			cands.append([64, {"genre": "greve", "titre": "LES USINES EN GRÈVE", "chapeau": s, "source": n, "photo": _photo(w, nous)}])
		elif s.begins_with("Match de"):
			var gagnant := _entreprise_citee(w, s.get_slice(" : ", 1))
			cands.append([55, {"genre": "match", "titre": "NOTRE MATCH DU TRIMESTRE", "chapeau": s.get_slice(" : ", 1), "source": n, "joueur": s.contains(nous), "photo": _photo(w, gagnant)}])
		else:
			for h in D.HISTORY + D.CHRONIQUE_SUITE.filter(func(e): return e[3] != ""):
				if s.begins_with(String(h[3]).left(24)):
					cands.append([62, {"genre": "histoire", "titre": s.get_slice(" : ", 0).to_upper() if " : " in s else "L'ACTUALITÉ DU TRIMESTRE",
							"chapeau": s.get_slice(" : ", 1) if " : " in s else s, "source": n, "photo": _photo(w, tete)}])
					break
	var tete_avant := String(precedent.get("tete", ""))
	if tete != "" and tete_avant != "" and tete != tete_avant:
		cands.append([85, {"genre": "tete", "titre": "%s PREND LA TÊTE DES VENTES !" % tete.to_upper(),
				"chapeau": "Ce trimestre, %s devance %s : les acheteurs ont parlé." % [tete, tete_avant],
				"joueur": tete == nous, "photo": _photo(w, tete), "legende": "Le modèle le plus vendu %s." % jeu.de(tete)}])
	for c in w.companies:
		if c == null or c.bankrupt:
			continue
		var lance := _lancement(w, c)
		if not lance.is_empty():
			cands.append([80 if c == joueur else 70, lance])
		# concession ouverte depuis le numéro précédent
		var avant: int = int(precedent.get("concessions", {}).get(c.name, -1))
		var mtn: int = c.dealers.size() + c.annexes.size()
		if avant >= 0 and mtn > avant:
			cands.append([58 if c == joueur else 50, {"genre": "concession", "titre": "%s OUVRE UNE NOUVELLE CONCESSION" % c.name.to_upper(),
					"chapeau": "%s compte désormais %d concession%s en ville : le réseau s'étend, la concurrence s'aiguise." % [c.name, mtn, "s" if mtn > 1 else ""],
					"joueur": c == joueur, "photo": _photo(w, c.name)}])
		# ventes en forte hausse, ou en forte baisse
		var u_avant: int = int(precedent.get("unites", {}).get(c.name, -1))
		var u: int = int(c.last.get("units", 0))
		if u_avant >= 30 and u >= int(u_avant * 1.3):
			cands.append([48 if c == joueur else 38, {"genre": "hausse", "titre": "%s : LES VENTES S'ENVOLENT" % c.name.to_upper(),
					"chapeau": "%d voitures ce trimestre contre %d au précédent (+%d %%)." % [u, u_avant, int(round(100.0 * (u - u_avant) / u_avant))],
					"joueur": c == joueur, "photo": _photo(w, c.name)}])
		elif u_avant >= 30 and u <= int(u_avant * 0.7):
			cands.append([46 if c == joueur else 36, {"genre": "baisse", "titre": "COUP DE FREIN CHEZ %s" % c.name.to_upper(),
					"chapeau": "%d voitures ce trimestre contre %d au précédent (−%d %%)." % [u, u_avant, int(round(100.0 * (u_avant - u) / u_avant))],
					"joueur": c == joueur, "photo": _photo(w, c.name)}])
	# la ville grandit : un îlot neuf lancé ce trimestre (jeu/croissance.gd), et le marché en chiffres
	var debuts: Array = jeu.chantiers_debuts
	var neufs := debuts.filter(func(t0): return int(t0) == w.t).size()
	if neufs > 0:
		cands.append([30, {"genre": "ville", "titre": "LA VILLE SORT DE TERRE", "chapeau": ("%d nouveaux îlots en chantier aux portes de la ville : " % neufs if neufs > 1 else "Un nouvel îlot en chantier aux portes de la ville : ")
				+ "les usines embauchent, il faut loger les ouvriers. Autant de futurs automobilistes.", "photo": _photo(w, tete)}])
	var total := 0
	for c in w.companies:
		if c != null and not c.bankrupt:
			total += int(c.last.get("units", 0))
	var total_avant := 0
	for k in precedent.get("unites", {}):
		total_avant += int(precedent["unites"][k])
	if total_avant > 0:
		cands.append([16, {"genre": "marche", "titre": "LE MARCHÉ %s" % ("PROGRESSE" if total >= total_avant else "RECULE"),
				"chapeau": "%d voitures neuves vendues en ville ce trimestre, contre %d au précédent. %s" % [total, total_avant,
						"La motorisation des ménages continue." if total >= total_avant else "Les acheteurs hésitent."], "photo": _photo(w, tete)}])
	if tete != "":
		cands.append([20, {"genre": "classement", "titre": "%s EN TÊTE DES VENTES" % tete.to_upper(),
				"chapeau": "Le classement ne bouge pas : %s garde la première place devant ses concurrents." % tete,
				"joueur": tete == nous, "photo": _photo(w, tete), "legende": "Le modèle le plus vendu %s." % jeu.de(tete)}])
		var m = _meilleur(joueur)
		if m != null:
			cands.append([18, {"genre": "portrait", "titre": "AU VOLANT DE LA %s %s" % [nous.to_upper(), m.name.to_upper()] if not m.name.begins_with(nous) else "AU VOLANT DE LA %s" % m.name.to_upper(),
					"chapeau": "Notre essayeur a pris le volant de la %s (%s, %d km/h) : %d exemplaires vendus ce trimestre, à %s." % [m.name,
							D.BODIES[m.spec.body].name.to_lower(), int(round(m.spec.vmax)), int(m.last.get("sold", 0)), Fmt.money(m.price)],
					"joueur": true, "photo": {"entreprise": nous, "carrosserie": m.spec.body, "modele": m.name}}])
	if cands.is_empty():
		return {"genre": "debut", "titre": "LA VILLE SE MOTORISE", "chapeau": "Les premiers constructeurs s'installent : la course est lancée.", "photo": _photo(w, nous)}
	var genre_avant := String(precedent.get("genre", ""))
	var titre_avant := String(precedent.get("titre", ""))
	var meilleur: Array = []
	for x in cands:
		var pts: int = int(x[0]) - (25 if x[1]["genre"] == genre_avant else 0) - (60 if x[1]["titre"] == titre_avant else 0)
		if meilleur.is_empty() or pts > int(meilleur[0]):
			meilleur = [pts, x[1]]
	return meilleur[1]


static func _meilleur(c: T.Company):
	var best = null
	for m in c.active_models():
		if best == null or int(m.last.get("sold", 0)) > int(best.last.get("sold", 0)):
			best = m
	return best


static func _concessions(w: T.World) -> Dictionary:
	var d := {}
	for c in w.companies:
		if c != null:
			d[c.name] = c.dealers.size() + c.annexes.size()
	return d


static func _unites(w: T.World) -> Dictionary:
	var d := {}
	for c in w.companies:
		if c != null:
			d[c.name] = int(c.last.get("units", 0))
	return d


static func _lancement(w: T.World, c: T.Company) -> Dictionary:
	for m in c.active_models():
		if m.q_on_sale == 1:
			return {"genre": "lancement", "titre": ("LA NOUVELLE %s EST ARRIVÉE" % m.name.to_upper()) if m.name.begins_with(c.name) else ("LA NOUVELLE %s %s EST ARRIVÉE" % [c.name.to_upper(), m.name.to_upper()]),
					"chapeau": "%s présente sa %s, %s, à %s. Nous l'avons vue en concession : elle ne passera pas inaperçue." % [c.name, m.name,
							D.BODIES[m.spec.body].name.to_lower(), Fmt.money(m.price)],
					"joueur": not c.is_ai, "photo": {"entreprise": c.name, "carrosserie": m.spec.body, "modele": m.name}, "legende": ("La %s." % m.name) if m.name.begins_with(c.name) else ("La %s %s." % [c.name, m.name])}
	return {}


## La voiture la plus vendue d'une entreprise, pour la photo.
static func _photo(w: T.World, nom: String) -> Dictionary:
	for c in w.companies:
		if c != null and c.name == nom:
			var best = null
			for m in c.active_models():
				if best == null or int(m.last.get("sold", 0)) > int(best.last.get("sold", 0)):
					best = m
			if best != null:
				return {"entreprise": c.name, "carrosserie": best.spec.body, "modele": best.name}
	return {}


static func _entreprise_citee(w: T.World, s: String) -> String:
	for c in w.companies:
		if c != null and s.contains(c.name):
			return c.name
	return ""


static func _breve(s: String) -> Dictionary:
	if " : " in s:
		return {"titre": s.get_slice(" : ", 0), "texte": s.substr(s.find(" : ") + 3)}
	var mots := s.split(" ")
	return {"titre": " ".join(mots.slice(0, mini(5, mots.size()))).trim_suffix(",") + "…", "texte": s}


## La réclame du numéro : un modèle d'un concurrent, à tour de rôle.
static func _reclame(w: T.World, joueur: T.Company, n: int) -> Dictionary:
	var choix := []
	for c in w.companies:
		if c != null and c != joueur and not c.bankrupt:
			for m in c.active_models():
				choix.append([c, m])
	if choix.is_empty():
		return {}
	var x: Array = choix[n % choix.size()]
	var m: T.Model = x[1]
	return {"entreprise": x[0].name, "modele": m.name, "carrosserie": m.spec.body, "prix": m.price, "slogan": SLOGANS.get(m.spec.body, "")}
