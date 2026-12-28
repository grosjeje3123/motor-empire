# Les événements de l'histoire en une du journal (0.16a3, demande du joueur : « mettre plus d'informations sur les
# conséquences et une photo, comme un journal »). Rien n'est décidé ici : le moteur applique ses effets comme avant
# (données : « histoire », « chronique », regles_010.carrefours) ; ce module les raconte et les chiffre pour le joueur.
# Photos : assets/presse/<clé>.jpg (planches de GPT) ; sans photo, la page se passe d'elle.
extends RefCounted

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const T = preload("res://moteur/types.gd")
const Fmt = preload("res://moteur/fmt.gd")

## clé -> titre, chapeau, article, légende de la photo, conseils [texte, écran ouvert par le bouton, libellé].
const TEXTES := {
	"acier": {"titre": "L'acier manque", "chapeau": "La guerre de Corée fait flamber les matières premières.",
		"article": "Les forges servent d'abord les commandes militaires. Les constructeurs attendent leurs tôles, et les paient plus cher. Les maîtres de forges parlent d'un retour à la normale avant l'été.",
		"legende": "Dans le Nord, des quais déserts et des wagons à moitié vides.",
		"conseils": [["Vos voitures les plus lourdes sont les plus touchées : vérifiez leur marge.", "catalogue", "Voir la gamme"]]},
	"greves": {"titre": "La France s'arrête en août", "chapeau": "Postiers, cheminots, puis l'industrie : les grèves gagnent le pays.",
		"article": "Parti des services publics, le mouvement touche maintenant les usines. Les trains ne roulent plus, les pièces n'arrivent pas. Les ateliers qui restent ouverts tournent à effectif réduit.",
		"legende": "Devant les grilles, on attend des nouvelles.",
		"conseils": [["Si vous avez du stock, il fera le trimestre à la place de l'usine.", "production", "Voir la production"]]},
	"froid": {"titre": "Le pays sous la neige", "chapeau": "Un hiver comme on n'en avait plus vu : routes coupées, canaux gelés.",
		"article": "La ville disparaît sous la neige. On chauffe une pièce sur deux, on sort peu, et l'on remet au printemps l'achat d'une voiture. Les concessionnaires balaient devant leur porte et attendent.",
		"legende": "Rue du centre, hier matin.",
		"conseils": [["Produire moins ce trimestre évite de remplir le parc.", "production", "Voir la production"]]},
	"drame": {"titre": "Les courses suspendues", "chapeau": "Après le drame de juin, plus une épreuve n'est autorisée.",
		"article": "Circuits fermés, calendriers annulés : la course automobile s'arrête un an. Dans les concessions, les questions changent. On parle moins de vitesse, davantage de freins et de tenue de route.",
		"legende": "Les tribunes vides du circuit régional.",
		"conseils": [["La fiabilité pèse plus lourd dans le choix des clients.", "recherche", "Voir la recherche"]]},
	"conges": {"titre": "Trois semaines au soleil", "chapeau": "La troisième semaine de congés payés jette la France sur les routes.",
		"article": "Valises sur le toit, enfants à l'arrière : jamais on n'avait vu autant de monde vers la côte. Pour partir, il faut une voiture, et beaucoup n'attendent pas la rentrée pour se décider.",
		"legende": "Sur la route de la mer, dimanche.",
		"conseils": [["La demande monte : assurez-vous que l'usine suit.", "production", "Voir la production"]]},
	"suez": {"titre": "Le canal de Suez est fermé", "chapeau": "Des dizaines de navires immobilisés, dont les pétroliers qui nous ravitaillent.",
		"article": "Le pétrole doit faire le tour de l'Afrique : trois semaines de plus. Les raffineries tirent sur leurs réserves, les files s'allongent devant les pompes et l'on parle de tickets pour janvier.",
		"legende": "À l'entrée du canal, plus rien ne passe.",
		"conseils": [["Les voitures sobres se vendent mieux que les autres.", "catalogue", "Voir la gamme"]]},
	"rationnement": {"titre": "L'essence en tickets", "chapeau": "Quelques litres par mois et par voiture, jusqu'à l'été.",
		"article": "Les tickets sont distribués en mairie. Médecins et livreurs passent d'abord ; les autres comptent leurs kilomètres ou reprennent le vélo. Les rues n'ont pas été aussi calmes depuis dix ans.",
		"legende": "Deux heures d'attente pour dix litres.",
		"conseils": [["Les voitures sobres gardent l'avantage tant que l'essence est chère.", "catalogue", "Voir la gamme"]]},
	"ralentissement": {"titre": "Les affaires ralentissent", "chapeau": "Les ménages reportent leurs achats, et la voiture la première.",
		"article": "Prix en hausse, avenir incertain : on répare l'ancienne plutôt que d'acheter la neuve. Les parcs des usines se remplissent. Les banquiers recommandent la prudence, comme toujours.",
		"legende": "Des voitures neuves qui n'ont pas trouvé preneur.",
		"conseils": [["Ajustez la production avant que le parc déborde.", "production", "Voir la production"], ["Un crédit cher à porter se négocie avant la crise, pas pendant.", "finances", "Voir les finances"]]},
	"marche_commun": {"titre": "Le Marché commun s'ouvre", "chapeau": "Les droits de douane baissent de dix pour cent au premier janvier.",
		"article": "Les voitures étrangères entrent à meilleur prix et prennent leurs premiers clients. L'inverse est vrai aussi : passer la frontière coûte désormais moins cher à qui a quelque chose à vendre.",
		"legende": "À la frontière, un convoi de voitures étrangères.",
		"conseils": [["Vos voitures aussi peuvent passer la frontière.", "etranger", "Voir l'étranger"]]},
	"croissance": {"titre": "Tout le monde veut une voiture", "chapeau": "Salaires en hausse, crédit facile : la demande s'emballe.",
		"article": "Une famille sur deux aura bientôt sa voiture. Les délais de livraison s'allongent, et le client pressé achète chez celui qui peut livrer. Les économistes voient trois ou quatre années de ce train.",
		"legende": "La sortie des ateliers, un jour comme un autre.",
		"conseils": [["Qui peut livrer gagne : agrandissez avant les autres.", "usines", "Voir les usines"]]},
	"mai68": {"titre": "Le pays à l'arrêt", "chapeau": "Dix millions de grévistes. Les usines sont occupées.",
		"article": "Plus d'essence, plus de trains, plus de courrier. Dans les ateliers, on joue aux cartes devant les machines arrêtées. À Paris, on négocie sur les salaires. Personne ne sait quand le travail reprendra.",
		"legende": "Les grilles fermées, le personnel sur le mur.", "conseils": []},
	"securite": {"titre": "Votre voiture vous protège-t-elle ?", "chapeau": "Un hebdomadaire publie des essais de choc. Les photos font le tour du pays.",
		"article": "Lancées contre un mur de béton, dix voitures du marché ont été examinées par des ingénieurs. Peu en sortent grandies. Dans les concessions, on demande maintenant des ceintures.",
		"legende": "Au laboratoire, après l'essai.", "conseils": []},
	"petrole": {"titre": "Le baril quadruple", "chapeau": "En trois mois, le monde de l'essence bon marché a disparu.",
		"article": "Vitesse limitée, chauffage coupé, vitrines éteintes le soir. Devant les stations fermées, les automobilistes font leurs comptes. Les commandes de voitures neuves tombent de jour en jour, les grosses d'abord.",
		"legende": "Plus d'essence avant lundi.", "conseils": []},
	"essence": {"titre": "L'essence reste chère", "chapeau": "Un an après le choc, plus personne n'achète sans demander la consommation.",
		"article": "Les prix se sont calmés sans redescendre. Le client a changé : il compare les litres aux cent, calcule le coût d'une année et regarde la puissance en dernier.",
		"legende": "Le plein, désormais, se surveille.",
		"conseils": [["Un moteur plus sobre vaut mieux qu'un rabais.", "recherche", "Voir la recherche"]]},
}
## Les entrées d'« histoire » n'ont pas de clé : on les reconnaît à leur premier trimestre.
const HISTOIRE := {27: "suez", 32: "ralentissement", 52: "croissance", 73: "mai68", 95: "petrole", 100: "essence"}
const TARD := 2                       # trimestres pendant lesquels un événement pas encore lu peut encore s'ouvrir


## Tous les événements racontés : [{cle, t, fin, effets}], du plus ancien au plus récent.
static func tous(w: T.World) -> Array:
	var out := []
	for h in D.HISTORY:
		if HISTOIRE.has(int(h[0])):
			out.append({"cle": HISTOIRE[int(h[0])], "t": int(h[0]), "fin": int(h[1]), "effets": h[2]})
	if w.chronique_active():
		for h in D.CHRONIQUE:
			if TEXTES.has(h[4]):
				out.append({"cle": h[4], "t": int(h[0]), "fin": int(h[1]), "effets": h[2]})
	out.append({"cle": "securite", "t": 80, "fin": 80, "effets": {}})
	out.sort_custom(func(a, b): return a["t"] < b["t"])
	return out


static func trouver(w: T.World, cle: String) -> Dictionary:
	for e in tous(w):
		if e["cle"] == cle:
			return e
	return {}


## L'événement à annoncer maintenant (le plus récent pas encore lu), ou {}. vus : clés déjà lues.
static func a_annoncer(w: T.World, vus: Dictionary) -> Dictionary:
	var l := tous(w)
	l.reverse()
	for e in l:
		if e["t"] <= w.t and w.t < e["t"] + TARD and w.t <= e["fin"] and not vus.has("evt:" + e["cle"]):
			return e
	return {}


static func photo(cle: String) -> Texture2D:
	var ch := "res://assets/presse/%s.jpg" % cle
	return load(ch) if ResourceLoader.exists(ch) else null


## f appelée comme si l'événement n'avait pas lieu, toutes choses égales d'ailleurs.
static func _sans(w: T.World, effets: Dictionary, f: Callable):
	E.chronique(w, "steel")                  # la mémoire du trimestre est à jour
	var g := [w.fuel, w.demand, w.eco_mult, w.strike, w.chron.duplicate()]
	w.fuel /= float(effets.get("fuel", 1.0))
	w.demand /= float(effets.get("demand", 1.0))
	w.eco_mult /= float(effets.get("eco", 1.0))
	w.strike /= float(effets.get("strike", 1.0))
	for k in effets:
		if w.chron.has(k) and float(effets[k]) != 0.0:
			w.chron[k] = float(w.chron[k]) / float(effets[k])
	var r = f.call()
	w.fuel = g[0]
	w.demand = g[1]
	w.eco_mult = g[2]
	w.strike = g[3]
	w.chron = g[4]
	return r


static func _pct(x: float) -> String:
	return "%s%d %%" % ["+" if x >= 1.0 else "−", int(round(100.0 * absf(x - 1.0)))]


## « jusqu'à l'été 1957 »
static func jusqua(fin: int) -> String:
	return "jusqu'%s %d" % [["au printemps", "à l'été", "à l'automne", "à la fin de"][fin % 4], D.START_YEAR + fin / 4]


## Ce que l'événement change : [[texte, valeur, couleur "bien", "mal" ou ""]], pour le pays puis pour le joueur.
static func consequences(w: T.World, c: T.Company, e: Dictionary) -> Dictionary:
	var ef: Dictionary = e["effets"]
	var pays := []
	var vous := []
	if ef.has("fuel"):
		pays.append(["Prix de l'essence", _pct(ef["fuel"]), "mal"])
	if ef.has("demand"):
		pays.append(["Acheteurs de voitures neuves", _pct(ef["demand"]), "bien" if ef["demand"] > 1.0 else "mal"])
	if ef.has("eco"):
		pays.append(["Poids de la consommation dans le choix", _pct(ef["eco"]), ""])
	if ef.has("fiab"):
		pays.append(["Poids de la fiabilité dans le choix", _pct(ef["fiab"]), ""])
	if ef.has("steel"):
		pays.append(["Prix de l'acier", _pct(ef["steel"]), "mal"])
	if ef.has("strike"):
		pays.append(["Usines du pays", "à %d %%" % int(round(100.0 * float(ef["strike"]))), "mal"])
	if e["cle"] == "drame":
		pays.append(["Courses et rallyes", "suspendus un an", "mal"])
	if e["cle"] == "rationnement" and w.fuel > 1.0:
		pays.append(["Prix de l'essence", "toujours " + _pct(w.fuel), "mal"])
	if int(e["fin"]) >= int(e["t"]) and not pays.is_empty():
		pays.append(["Durée", "ce trimestre" if int(e["fin"]) == w.t else jusqua(int(e["fin"])), ""])
	if c != null and not c.active_models().is_empty() and not ef.is_empty():
		var lire := func(): return E.forecast(w, c)
		var pa: Array = lire.call()
		var ps: Array = _sans(w, ef, lire)
		var avec: Dictionary = pa[0]
		var sans: Dictionary = ps[0]
		var ta := D.psum(avec.values())
		var ts := D.psum(sans.values())
		if ts > 0.5 and absf(ta - ts) >= 0.5:
			vous.append(["Vos clients ce trimestre", "%d au lieu de %d" % [roundi(ta), roundi(ts)], "bien" if ta > ts else "mal"])
			var dm: float = pa[1] - ps[1]
			if absf(dm) >= 500.0:
				vous.append(["Marge sur vos ventes, si l'usine suit", "%s%s" % ["+" if dm > 0.0 else "−", Fmt.money(absf(dm))], "bien" if dm > 0.0 else "mal"])
			var l := []
			for m in avec:
				if float(sans.get(m, 0.0)) > 4.0:
					l.append([float(avec[m]) / float(sans[m]), m])
			if l.size() > 1:
				l.sort_custom(func(a, b): return a[0] > b[0])
				if l[0][0] - l[-1][0] > 0.02:
					vous.append(["Celle qui s'en sort le mieux", "%s (%s)" % [_nom(l[0][1]), _pct(l[0][0])], ""])
					vous.append(["La plus touchée", "%s (%s)" % [_nom(l[-1][1]), _pct(l[-1][0])], "mal" if l[-1][0] < 1.0 else ""])
		if ef.has("strike"):
			var n := roundi(c.capacity * (1.0 - float(ef["strike"])) * float(c.cf.get("greve", 1.0)))
			if n > 0:
				vous.append(["Voitures que l'usine ne fera pas", "jusqu'à %d" % n, "mal"])
		if ef.has("steel"):
			var m0 = c.active_models()[0]
			var cout := func(): return E.unit_cost(m0.spec, c, w, m0.cum_prod)
			var plus: float = cout.call() - _sans(w, ef, cout)
			if plus >= 1.0:
				vous.append(["Chaque %s vous coûte" % _nom(m0), "%s de plus" % Fmt.money(plus), "mal"])
	# les concurrents subissent la même chose, chacun selon sa gamme
	var eux := []
	if not ef.is_empty():
		for r in w.active():
			if r == c or r.active_models().is_empty():
				continue
			var total := func(): return D.psum(E.forecast(w, r)[0].values())
			var ta: float = total.call()
			var ts: float = _sans(w, ef, total)
			if ts > 0.5 and roundi(ta) != roundi(ts):
				eux.append([r.name, "%d clients au lieu de %d" % [roundi(ta), roundi(ts)], ""])
	return {"pays": pays, "vous": vous, "eux": eux}


static func _nom(m) -> String:
	return m.name if m is Object else String(m)
