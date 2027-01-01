# Les événements de l'histoire en une du journal (0.16a3, demande du joueur : « mettre plus d'informations sur les
# conséquences et une photo, comme un journal »). Rien n'est décidé ici : le moteur applique ses effets comme avant
# (données : « histoire », « chronique », regles_010.carrefours) ; ce module les raconte et les chiffre pour le joueur.
# Photos : assets/presse/<clé>.jpg (planches de GPT) ; sans photo, la page se passe d'elle.
extends RefCounted

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const T = preload("res://moteur/types.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Ex = preload("res://moteur/export.gd")
const Cr = preload("res://moteur/crises.gd")

## clé -> titre, chapeau, article, légende de la photo, conseils [texte, écran ouvert par le bouton, libellé].
const TEXTES := {
	# 0.18a3 : les crises ; {marque}, {de_marque} et {modele} sont remplis par « page »
	"vice": {"titre": "{marque} : la {modele} en panne", "chapeau": "Des centaines de voitures immobilisées en quinze jours. Les garages manquent de pièces.",
		"article": "C'est toujours le même joint qui lâche, vers dix mille kilomètres. D'anciens ingénieurs {de_marque} parlent d'essais écourtés et d'un budget d'études « ramené à peu de chose ». À la direction, on n'a eu qu'une phrase pour nous.",
		"legende": "Dans la cour d'une concession, lundi matin.",
		"conseils": [["Ses clients cherchent une autre voiture : c'est le moment de se montrer.", "publicite", "Ouvrir la réclame"], ["Et chez vous ? Les essais d'endurance se règlent à la recherche.", "recherche", "Voir la recherche"]]},
	"vice_moi": {"titre": "La {modele} en panne", "chapeau": "Des centaines de voitures immobilisées en quinze jours. À la concession, la file fait le tour de l'îlot.",
		"article": "C'est toujours le même joint qui lâche, vers dix mille kilomètres. Les clients attendent de savoir ce que {marque} compte faire, et les concurrents aussi : leurs vendeurs ont déjà ressorti les catalogues.",
		"legende": "Dans la cour d'une concession, lundi matin.",
		"conseils": [["Des essais plus longs auraient montré le défaut.", "recherche", "Voir la recherche"]]},
	"vice_su": {"titre": "{marque} savait", "chapeau": "Une note interne demandait de réparer la {modele} « sans en parler ».",
		"article": "Le document date du premier jour des pannes. Les clients qui ont payé leur réparation se regroupent, et un agent de la marque a déjà décroché son enseigne.",
		"legende": "Dans la cour d'une concession, lundi matin.",
		"conseils": [["Des clients à prendre, encore.", "publicite", "Ouvrir la réclame"]]},
	"vice_su_moi": {"titre": "{marque} savait", "chapeau": "Votre note interne est dans le journal : réparer la {modele} « sans en parler ».",
		"article": "Le document date du premier jour des pannes. Les clients qui ont payé leur réparation se regroupent, et l'un de vos agents a décroché son enseigne.",
		"legende": "Dans la cour d'une concession, lundi matin.",
		"conseils": [["Regagner la confiance prendra du temps : fiabilité, réclame, prix.", "publicite", "Ouvrir la réclame"]]},
	"scandale": {"titre": "Le patron {de_marque} s'en va", "chapeau": "Photographié samedi au casino, au bras d'une danseuse. La note était au nom de la maison.",
		"article": "Trois nuits, une suite, du champagne : les actionnaires ont reconnu l'écriture du chef comptable. Le patron a remis sa démission lundi matin, « pour raisons de santé ». On lui cherche un successeur, et l'on dit que les candidats ne manquent pas d'idées.",
		"legende": "Le casino, samedi soir.",
		"conseils": [["Une maison sans patron réagit moins vite : profitez-en.", "concurrents", "Voir les concurrents"]]},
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
		"conseils": [["Ajustez la production avant que le parc déborde.", "production", "Voir la production"], ["Un crédit cher à porter se négocie avant la crise, pas pendant.", "banque", "Voir la banque"]]},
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
	# 0.17a1 : la suite de la chronique, de 1961 à 1975 (jeu complet)
	"autoroute": {"titre": "La mer à deux heures", "chapeau": "Un nouveau tronçon d'autoroute s'ouvre : deux fois deux voies, et pas un carrefour.",
		"article": "Le ruban a été coupé samedi. Dès l'après-midi, des centaines de familles venaient l'essayer, pour voir. On y roule à cent, à cent dix, sans lever le pied. Au retour, plus d'un radiateur fumait sur le bas-côté : toutes les voitures ne sont pas faites pour ça.",
		"legende": "Premier dimanche sur la grande route.", "conseils": []},
	"foraine": {"titre": "La grande roue tourne", "chapeau": "Manèges, tirs et barbes à papa : la fête s'installe au bord de la mer jusqu'à la rentrée.",
		"article": "Les camions sont arrivés de nuit. En trois jours, la grande roue était debout, et l'on voit de là-haut toute la ville : les usines d'un côté, la mer de l'autre. Le maire a fait un tour, et n'a pas voulu en faire deux.",
		"legende": "Du haut de la roue, dimanche après-midi.",
		"conseils": [["Du monde sur le front de mer : le bon moment pour des affiches.", "publicite", "Voir la publicité"]]},
	"grand_hiver": {"titre": "L'hiver du siècle", "chapeau": "La mer gèle au bord des plages. Les anciens ne se souviennent pas d'un froid aussi long.",
		"article": "Depuis Noël, la neige ne fond plus. Les péniches sont prises dans la glace, les tuyaux éclatent, les écoles chauffent une classe sur deux. Dans les concessions, on vend des chaînes et des batteries, et bien peu de voitures.",
		"legende": "Le port, pris par les glaces.",
		"conseils": [["Produire moins ce trimestre évite de remplir le parc.", "production", "Voir la production"]]},
	"semaine4": {"titre": "Une semaine de plus", "chapeau": "Usine après usine, la quatrième semaine de congés entre dans les accords.",
		"article": "On partait trois semaines, on partira quatre. Les campings affichent complet, les routes aussi. Les concessionnaires l'ont compris : en juin, on ne demande plus la puissance, on demande la date de livraison.",
		"legende": "Le grand départ, à six heures du matin.",
		"conseils": [["La demande monte : assurez-vous que l'usine suit.", "production", "Voir la production"]]},
	"campagne": {"titre": "Une ferme pour le dimanche", "chapeau": "Les citadins achètent des maisons de campagne, et les remplissent en voiture.",
		"article": "Une armoire sur le toit, trois sacs de ciment à l'arrière, le chien entre les deux. Tous les vendredis soir, la ville se vide vers les villages. Le vendeur ouvre le coffre avant le capot : c'est là que la vente se fait.",
		"legende": "Vendredi soir, on charge.",
		"conseils": [["Un break ou un utilitaire se vendra mieux cette année.", "conception", "Dessiner une voiture"]]},
	"rallye": {"titre": "Quarante voitures dans la nuit", "chapeau": "Le rallye d'hiver fait étape en ville, entre deux nuits de montagne.",
		"article": "Phares jaunes, boue jusqu'aux vitres, un numéro sur chaque portière. Elles sont passées sur le front de mer devant dix mille personnes. Ce matin, dans les cafés, tout le monde parle de moteurs, même ceux qui vont au travail à bicyclette.",
		"legende": "Le numéro 14 au contrôle de l'aube.", "conseils": []},
	"couleur": {"titre": "La télévision prend des couleurs", "chapeau": "Depuis le 1er octobre, la deuxième chaîne diffuse en couleur. Le poste coûte le prix d'une petite voiture.",
		"article": "On fait la queue devant les vitrines pour voir des fleurs rouges et une mer bleue. Les teinturiers, les peintres et les couturiers se frottent les mains. Dans les concessions, le gris souris ne se vend plus : on demande de l'orange, du vert pomme, un toit blanc.",
		"legende": "Devant le premier poste en couleur de la ville.",
		"conseils": [["Une voiture qui se remarque se vendra mieux cette année.", "conception", "Dessiner une voiture"]]},
	"flamme": {"titre": "La flamme passe chez nous", "chapeau": "En route vers Grenoble, le flambeau traverse la ville, de main en main.",
		"article": "Les écoles avaient congé et la mairie avait sorti les drapeaux. Le dernier relayeur avait seize ans et courait trop vite : les motards ont dû accélérer. Les Jeux d'hiver s'ouvrent le 6 février.",
		"legende": "Le relais sur la place, vers midi.", "conseils": []},
	"lune": {"titre": "Ils marchent sur la Lune", "chapeau": "Dans la nuit du 20 au 21 juillet, la ville entière a veillé devant les postes.",
		"article": "Ceux qui n'ont pas la télévision s'étaient serrés devant les vitrines des marchands de postes. À quatre heures moins quatre, plus personne ne parlait. Puis quelqu'un a levé les yeux, et tout le trottoir l'a imité.",
		"legende": "Devant la vitrine, à quatre heures du matin.",
		"conseils": [["Un poste dans chaque foyer, ou presque : la réclame y a sa place.", "publicite", "Voir la publicité"]]},
	"devaluation": {"titre": "Le franc perd onze pour cent", "chapeau": "Décidée en plein mois d'août, la dévaluation a surpris tout le monde.",
		"article": "Le voyageur qui part à l'étranger fait la grimace : tout y est plus cher. L'exportateur se frotte les mains, car là-bas nos produits sont devenus bon marché du jour au lendemain. Reste à avoir quelque chose à livrer.",
		"legende": "Au guichet de change, en rentrant de vacances.",
		"conseils": [["Vos voitures n'ont jamais été aussi bon marché dehors.", "etranger", "Voir l'étranger"]]},
	"os": {"titre": "« On n'est pas des machines »", "chapeau": "Les ouvriers spécialisés, ceux des chaînes, arrêtent le travail les uns après les autres.",
		"article": "Le même geste, toutes les cinquante secondes, huit heures par jour. Ils ne demandent pas seulement une prime : ils demandent un autre travail. Dans les bureaux, on découvre qu'une chaîne s'arrête quand un seul maillon s'assied.",
		"legende": "À la sortie de l'équipe du matin.", "conseils": []},
	"pietonne": {"titre": "Une rue sans voitures", "chapeau": "La mairie essaie ce que Rouen a osé : rendre une rue du centre à ceux qui marchent.",
		"article": "Les commerçants avaient prédit la ruine. Le premier samedi, on ne pouvait plus avancer tant il y avait de monde. Des bancs, des jardinières, des enfants au milieu de la chaussée : les automobilistes, eux, cherchent encore par où passer.",
		"legende": "Premier samedi, plus un moteur.", "conseils": []},
	"vitesse": {"titre": "Cent à l'heure, pas plus", "chapeau": "Depuis le 1er juillet, la vitesse est limitée sur les routes et la ceinture obligatoire à l'avant, hors des villes.",
		"article": "Seize mille morts l'an dernier : l'État a tranché. Les amateurs de vitesse parlent de brimade, les médecins de bon sens. Dans les concessions, le compteur gradué jusqu'à deux cents ne fait plus rêver ; on tire sur la ceinture pour voir si elle tient.",
		"legende": "Un panneau neuf, à la sortie de la ville.",
		"conseils": [["Une voiture rapide se vendra moins bien qu'une voiture solide.", "catalogue", "Voir la gamme"]]},
	"credit": {"titre": "L'argent devient cher", "chapeau": "Pour freiner la hausse des prix, l'État serre le crédit. Les banques comptent leurs prêts.",
		"article": "Les prix ont pris près de quinze pour cent en un an, et l'on veut éteindre l'incendie. Emprunter coûte plus cher à tout le monde : au constructeur qui agrandit, au client qui achète. Celui qui a de la caisse devant lui dort mieux que les autres.",
		"legende": "Au guichet, on reviendra le mois prochain.",
		"conseils": [["Un découvert coûte plus cher qu'hier.", "banque", "Voir la banque"]]},
	"jubile": {"titre": "Vingt-cinq ans qui roulent", "chapeau": "La ville fête un quart de siècle d'automobile. Toutes les voitures d'ici défilent, des plus vieilles aux plus neuves.",
		"article": "On en a retrouvé dans des granges, sous des bâches, chez un médecin à la retraite. Les plus anciennes ouvrent la marche, au pas, et le public reconnaît la sienne : « On avait la même, en vert. » Vingt-cinq ans tiennent sur le front de mer.",
		"legende": "En tête du défilé, une ancienne de 1950.", "conseils": []},
}
## Les entrées d'« histoire » n'ont pas de clé : on les reconnaît à leur premier trimestre.
const HISTOIRE := {27: "suez", 32: "ralentissement", 52: "croissance", 73: "mai68", 95: "petrole", 100: "essence"}
const POIDS := {"perf": "Poids des performances dans le choix", "confort": "Poids du confort dans le choix", "prestige": "Poids du prestige dans le choix",
		"utilite": "Poids du côté pratique dans le choix"}
const TARD := 2                       # trimestres pendant lesquels un événement pas encore lu peut encore s'ouvrir


## Tous les événements racontés : [{cle, t, fin, effets}], du plus ancien au plus récent.
static func tous(w: T.World) -> Array:
	var out := []
	for h in D.HISTORY:
		if HISTOIRE.has(int(h[0])):
			out.append({"cle": HISTOIRE[int(h[0])], "t": int(h[0]), "fin": int(h[1]), "effets": h[2]})
	if w.chronique_active():
		for h in E.chroniques(w):
			if TEXTES.has(h[4]):
				out.append({"cle": h[4], "t": int(h[0]), "fin": int(h[1]), "effets": h[2]})
	out.append({"cle": "securite", "t": 80, "fin": 80, "effets": {}})
	for c in w.companies:                    # 0.18a3 : les crises
		for x in c.crises:
			out.append({"cle": x["type"], "t": int(x["t"]), "fin": int(x["t"]) + 6, "effets": {}, "qui": c, "modele": x.get("modele", "")})
			if x.has("su"):
				out.append({"cle": "vice_su", "t": int(x["su"]), "fin": int(x["su"]) + 6, "effets": {}, "qui": c, "modele": x.get("modele", ""), "agent": x.get("agent", ""), "vers": x.get("vers", "")})
	out.sort_custom(func(a, b): return a["t"] < b["t"] if a["t"] != b["t"] else a["fin"] > b["fin"])      # à égalité, le plus bref se lit d'abord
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


## 0.18a2 : la page de L'Écho telle qu'on la lit dans cette ville-là (les textes sont écrits pour une ville de la côte).
static func texte(cle: String) -> Dictionary:
	return _local(TEXTES[cle])


## 0.18a3 : la page d'un événement : celle de sa clé, au nom de la maison et de la voiture en cause.
static func page(e: Dictionary, moi: T.Company) -> Dictionary:
	if not e.has("qui"):
		return texte(e["cle"])
	var tx := texte(e["cle"] + ("_moi" if e["qui"] == moi and TEXTES.has(e["cle"] + "_moi") else ""))
	if e["cle"] == "vice" and String(e["modele"]).begins_with(e["qui"].name):      # « Montclair : la Montclair Break 1… » le dirait deux fois
		tx["titre"] = "La {modele} en panne"
	for k in ["titre", "chapeau", "article"]:
		tx[k] = String(tx[k]).format({"marque": e["qui"].name, "de_marque": Fmt.de(e["qui"].name), "modele": e["modele"]})
	return tx


static func _local(x):
	if x is String:
		return D.local(x)
	if x is Array:
		return x.map(func(y): return _local(y))
	if x is Dictionary:
		var out := {}
		for k in x:
			out[k] = _local(x[k])
		return out
	return x


static func photo(cle: String) -> Texture2D:
	if cle.begins_with("vice") and not ResourceLoader.exists("res://assets/presse/%s.jpg" % cle):      # 0.18a5 : vice_su aura la sienne
		cle = "vice"
	for ch in ["res://assets/presse/%s_%s.jpg" % [cle, D.paysage()], "res://assets/presse/%s.jpg" % cle, "res://assets/presse/%s_avion.jpg" % cle]:      # 0.17a1 : à défaut, la ville vue d'avion
		if ResourceLoader.exists(ch):
			return load(ch)
	return null


## La légende de la photo : celle du reporter, ou celle de la vue d'avion.
const AVION := {"foraine": "La fête, vue d'avion, dimanche après-midi.", "grand_hiver": "Le front de mer, vu d'avion : la neige va jusqu'à l'eau.",
		"rallye": "Vues d'avion : les premières voitures sur le front de mer.", "flamme": "Le flambeau sur le front de mer, vu d'avion.",
		"lune": "La ville à quatre heures du matin : une fenêtre sur deux éclairée.", "pietonne": "La rue rendue aux passants, vue d'avion.",
		"jubile": "Vu d'avion : la tête du défilé sur le front de mer."}


static func legende(cle: String) -> String:
	if AVION.has(cle) and not ResourceLoader.exists("res://assets/presse/%s.jpg" % cle):
		return D.local(AVION[cle])
	return D.local(String(TEXTES[cle]["legende"]))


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
	if e.has("qui"):                         # 0.18a3
		return _suites_d_une_crise(w, c, e)
	if ef.has("fuel"):
		pays.append(["Prix de l'essence", _pct(ef["fuel"]), "mal"])
	if ef.has("demand"):
		pays.append(["Acheteurs de voitures neuves", _pct(ef["demand"]), "bien" if ef["demand"] > 1.0 else "mal"])
	if ef.has("eco"):
		pays.append(["Poids de la consommation dans le choix", _pct(ef["eco"]), ""])
	if ef.has("fiab"):
		pays.append(["Poids de la fiabilité dans le choix", _pct(ef["fiab"]), ""])
	for k in POIDS:                             # 0.17a1
		if ef.has(k):
			pays.append([POIDS[k], _pct(ef[k]), ""])
	if ef.has("taux"):
		pays.append(["Coût du crédit", _pct(ef["taux"]), "mal"])
	if ef.has("change"):
		pays.append(["Prix de nos voitures à l'étranger", _pct(ef["change"]), "bien"])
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
		if ef.has("change") and not c.export.is_empty():
			var dehors := func(): return D.psum(Ex.attendues(w, c).values())
			var da: float = dehors.call()
			var ds: float = _sans(w, ef, dehors)
			if roundi(da) != roundi(ds):
				vous.append(["Vos commandes de l'étranger", "%d au lieu de %d" % [roundi(da), roundi(ds)], "bien"])
		if ef.has("taux"):
			vous.append(["Votre découvert", ("%s, soit %s d'intérêts de plus par trimestre" % [Fmt.money(c.debt), Fmt.money(c.debt * D.INTEREST * (float(ef["taux"]) - 1.0))]) if c.debt > 0.0 else "aucun : rien ne change", "mal" if c.debt > 0.0 else "bien"])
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


## Une crise : ce que la maison touchée y perd, ce que les autres y gagnent (la demande de ce trimestre, avec et sans).
static func _suites_d_une_crise(w: T.World, c: T.Company, e: Dictionary) -> Dictionary:
	var q: T.Company = e["qui"]
	var pays := []
	var vous := []
	if e["cle"] == "vice":
		var n := 0
		for m in q.models:
			if m.name == e["modele"]:
				n += int(m.cum_prod)
		if n > 0:
			pays.append(["%s sur les routes" % e["modele"], "%d" % n, ""])
	if e["cle"] == "vice_su" and e.get("agent", "") != "":
		pays.append(["L'agent %s" % D.DISTRICT[e["agent"]].name.to_lower(), "passe chez %s" % e["vers"] if e.get("vers", "") != "" else "ferme boutique", "mal" if q == c else ""])
	if q == c:
		if e["cle"] == "vice":
			var ef := Cr.effort(w, c)
			vous.append(["Votre recherche, sur trois ans", "%d %% de vos moyens" % int(round(100.0 * float(ef["part"]))), "mal"])
			vous.append(["Il en fallait, pour être à l'abri", "%d %%" % int(round(100.0 * float(Cr.p(w)["vice"]["effort_sur"]))), ""])
			vous.append(["Vos essais avant la vente", String(Cr.p(w)["endurance"][Cr.NIVEAUX[c.endurance]]["nom"]).to_lower(), "bien" if c.endurance == 2 else "mal"])
			vous.append(["Voitures vendues en trois ans", "%d" % int(D.psum_last(c.units_hist, 12)), ""])
			var v := Cr.de_type(c, "vice")
			if v.has("part"):                # 0.18a5 : pourquoi nous : le risque au moment du tirage
				vous.append(["Le risque que ce soit vous", "%d chances sur 100" % int(round(100.0 * float(v["part"]))), "mal"])
	elif c != null and not c.active_models().is_empty():
		var gain := 0.0
		if q.carrefours.has("vice") and e["cle"] != "scandale":
			gain = float(Cr.p(w)["vice"]["conquete"][q.carrefours["vice"]]["val"])
		if gain > 0.0:
			var avec := D.psum(E.forecast(w, c)[0].values())
			var cf0: Dictionary = c.cf.duplicate()
			c.cf["attrait"] = float(c.cf.get("attrait", 0.0)) - gain
			var sans := D.psum(E.forecast(w, c)[0].values())
			c.cf = cf0
			if roundi(avec) > roundi(sans):
				vous.append(["Vos clients ce trimestre", "%d au lieu de %d" % [roundi(avec), roundi(sans)], "bien"])
		else:
			vous.append(["Ses clients", "à prendre dès maintenant", "bien"])
	return {"pays": pays, "vous": vous, "eux": []}


static func _nom(m) -> String:
	return m.name if m is Object else String(m)
