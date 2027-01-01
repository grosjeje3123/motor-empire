# État de la partie, partagé par tous les écrans (chargé automatiquement sous le nom « Jeu »).
# Toute modification passe par le moteur : commande() pour les ordres du joueur,
# trimestre_suivant() pour avancer. Les écrans ne font que lire.
extends Node

const Profil = preload("res://jeu/profil.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Us = preload("res://moteur/usine.gd")
const Cf = preload("res://moteur/carrefours.gd")
const Defis = preload("res://jeu/defis.gd")
const IA = preload("res://moteur/ia.gd")
const O = preload("res://moteur/offres.gd")
const K = preload("res://moteur/coups.gd")
const R = preload("res://moteur/reseau.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const Carriere = preload("res://jeu/carriere.gd")
const Explication = preload("res://jeu/explication.gd")
const Rivaux = preload("res://jeu/rivaux.gd")
const Triomphes = preload("res://jeu/triomphes.gd")
const Sl = preload("res://moteur/salon.gd")
const Fmt = preload("res://moteur/fmt.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")

const FICHIER := "user://motor_empire_sauvegarde.json"
const FICHIER_FIN := "user://motor_empire_fin.json"     # état final (faillite, fin de période) : l'automatique garde le dernier état jouable
const FICHIER_AUTO := "user://motor_empire_auto.json"   # sauvegarde automatique : chaque trimestre, et quand l'appli passe en arrière-plan
const FIN := 1960                  # la démonstration
const FIN_COMPLET := 1975          # 0.15a1 : le jeu complet
var vus := {}                      # 0.16a1 : lignes « À votre attention » déjà vues, clé -> trimestre (jeu/attention.gd)
var defi := ""                     # 0.15a7 : le défi de la partie (jeu/defis.gd), ou ""
var defi_fait := ""                # la date où il a été réussi
var defi_acquis := 0               # voitures vendues à l'étranger par des agences fermées depuis
var fin_voulue := FIN              # la durée de la prochaine partie ; celle de la partie en cours est dans world.end_t
const REGLES := "0.10"            # règles des parties neuves et reprises : offres, coups bas, concessions une par une, 0.10

signal change                     # l'état a changé : les écrans se redessinent
signal message(texte: String, ok: bool)
signal trimestre_joue(rapport: Dictionary)
signal partie_finie
signal reglage                    # 0.10a21 : le joueur vient de changer un réglage (prix, production, budget…)

var world: T.World = null
var joueur: T.Company = null
var historique := {}              # nom d'entreprise -> [valeur en fin de chaque trimestre]
var distinctions := {}            # 0.10a24 : étapes de carrière et ambitions conquises (id -> date)
var etude: Array = []             # dernière étude de marché (lignes)
var etude_date := ""
var dernier_rapport := {}
var parc := {}                    # quartier -> {"entreprise|modèle": voitures en circulation}
var triomphe := {}                 # 0.18a5 : la réussite qui attend sa page (jeu/triomphes.gd), montrée une fois
var etat_bilan := {}              # 0.14a4 : la clôture du dernier trimestre (jeu/explication.gd), à comparer au suivant
var causes := []                 # … et ce qui a fait bouger le résultat, trimestre après trimestre : [date, clé, mot, montant, écart]
var records := {}                # … et les records de la maison : clé -> [valeur, trimestre, trimestre de l'annonce]
var bilans := {}                  # entreprise -> bilan des concessions arrêté à la clôture du dernier trimestre
var rapports_importants := false  # n'ouvrir le rapport que pour les trimestres qui comptent
## Depuis la 0.7, le moteur connaît le terrain de chaque concession (Company.lots) : il fixe sa portée et son prix.


func _ready() -> void:
	D.charger()
	Fmt.symbole = "F"                 # le jeu compte en francs ; le moteur seul garde « € » (voir moteur/fmt.gd)
	Fmt.liant = "\u00a0"


# ----------------------------------------------------------------------------- partie
## 0.11a3 : le visage de la ville de cette partie, en une phrase (nom, ce qui la distingue, les quartiers plus ou
## moins peuplés que dans la ville de référence) ; "" pour la ville de référence.
func phrase_visage() -> String:
	if world == null:
		return ""
	var v: Dictionary = IA.visage_de(world)
	if v.is_empty():
		return ""
	var plus := []
	var moins := []
	for d in D.DISTRICTS:
		var m := float(world.clienteles.get(d.key, [1.0, 1.0])[0])
		if m >= 1.08:
			plus.append([m, "%s +%d %%" % [d.name, int(round((m - 1.0) * 100.0))]])
		elif m <= 0.92:
			moins.append([m, "%s −%d %%" % [d.name, int(round((1.0 - m) * 100.0))]])
	plus.sort_custom(func(a, b): return a[0] > b[0])
	moins.sort_custom(func(a, b): return a[0] < b[0])
	var out := "[b]%s.[/b] %s" % [v["nom"], v["mot"]]
	if not plus.is_empty():
		out += " Plus d'acheteurs qu'ailleurs : %s." % ", ".join(plus.map(func(x): return x[1]))
	if not moins.is_empty():
		out += " Moins : %s." % ", ".join(moins.map(func(x): return x[1]))
	if String(v.get("gout", "")) != "" and not world.poids.is_empty():   # 0.14a1 : ce que la ville attend d'une voiture
		out += " " + String(v["gout"])
	var terrain: String = TERRAINS.get(v.get("terrain", ""), "")   # 0.11a6 : les villes ne se valent pas, autant le dire
	if terrain != "":
		out += " " + terrain
	return out


## Ce que vaut le terrain de chaque visage, mesuré sur des carrières automatiques (moteur/donnees.json, « terrain »).
const TERRAINS := {
	"favorable": "[i]Terrain favorable : une clientèle aisée, des marges confortables.[/i]",
	"equilibre": "[i]Terrain équilibré.[/i]",
	"rude": "[i]Terrain rude : des clients nombreux mais regardants, peu de marge pour l'erreur.[/i]",
}


var difficulte := "normal"
var voix := {}                    # ce que les personnages ont déjà dit (voir jeu/personnages.gd)


## `visage` (0.11a3) : le visage de la ville (clé de regles_010.visages, ou « hasard »). Par défaut, une partie à la
## graine tirée au sort reçoit un visage au hasard ; une graine imposée (tests, outils) garde la ville de référence.
func nouvelle_partie(nom: String, graine: int = -1, visage: String = "", ville: String = "") -> void:
	if graine < 0:
		graine = randi() % 1000000
		if visage == "":
			visage = "hasard"
	world = IA.new_world(graine, false, null, false, fin_voulue, true, REGLES, 1.0, 1.0, visage, ville)
	world.chaine = world.regles_010()          # 0.15a5 : la chaîne, le parc et les autres usines (moteur/usine.gd)
	joueur = T.Company.new(nom, false)
	regler_difficulte(difficulte)
	joueur.gamme = int(D.REGLES_010.get("gamme", 0)) if world.chaine else 0      # 0.15a7 : une voiture par carrosserie
	world.companies.insert(0, joueur)
	E.poser_cote(world)
	historique = {}
	for c in world.companies:
		historique[c.name] = []
	etude = []
	etude_date = ""
	distinctions = {}
	dernier_rapport = {}
	parc = {}
	guide_etape = -1
	lecons = false
	lecons_vues = {}
	chantiers_debuts = []
	croissance_besoin = 0.0
	cap_vue = -1
	croissance_emplois = true
	journaux = []
	temps_jeu = 0.0
	livraisons = {}
	salons = {}
	bilans = {}
	etat_bilan = {}
	triomphe = {}
	causes = []
	records = {}
	voix = {}
	lignes = {}
	defi = ""
	defi_fait = ""
	defi_acquis = 0
	vus = {}
	world.news.clear()
	change.emit()


## Niveau de difficulté (règles 0.7) : le coût de revient du joueur par rapport aux concurrents.
func regler_difficulte(k: String) -> void:
	if not D.DIFFICULTES.has(k):
		return
	difficulte = k
	if joueur != null and world != null and world.regles != "0.6":
		joueur.cost_mult = float(D.DIFFICULTES[k]["cout_joueur"])
	if joueur != null and world != null and world.regles_010():
		joueur.delai_faillite = int(D.DIFFICULTES[k].get("delai_faillite", 4))


func en_cours() -> bool:
	return world != null


func fondee() -> bool:
	return joueur != null and joueur.capacity > 0 and not joueur.models.is_empty()


## La dernière année de la partie en cours : 1960 pour la démonstration, 1975 pour le jeu complet.
func annee_fin() -> int:
	return D.START_YEAR + int(world.end_t / 4) - 1 if world != null else fin_voulue


## Choisit la durée de la partie qu'on fonde (avant le premier trimestre) : la fenêtre de fondation crée la partie
## avant qu'on y choisisse quoi que ce soit, comme pour la difficulté.
func regler_duree(an: int) -> void:
	fin_voulue = an
	if world != null and world.t == 0:
		world.end_t = (an - D.START_YEAR + 1) * 4
		E.poser_cote(world)


## 0.15a7 : le défi de la partie qu'on fonde ("" : aucun). Il fixe la durée et l'argent de départ.
func regler_defi(cle: String) -> void:
	var avant := Defis.un(defi)
	var d := Defis.un(cle)
	if world != null and world.t == 0 and joueur != null:
		joueur.cash = roundf(joueur.cash / (float(avant[5]) if not avant.is_empty() else 1.0) * (float(d[5]) if not d.is_empty() else 1.0))
	defi = cle if not d.is_empty() else ""
	defi_fait = ""
	defi_acquis = 0
	if not d.is_empty():
		var garde := fin_voulue
		regler_duree(int(d[2]))
		fin_voulue = garde             # la prochaine partie sans défi garde sa durée


func _suivre_defi() -> void:
	if defi != "" and defi_fait == "" and Defis.gagne(self):
		defi_fait = world.date()
		Defis.noter(defi, defi_fait)
		message.emit("Défi réussi : %s." % Defis.un(defi)[1], true)


## Fin de partie : fin de la dernière année, ou faillite du joueur.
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


# ----------------------------------------------------------------------------- identité de la marque du joueur
## Huit teintes d'époque : clef, nom, couleur d'interface (carte, drapeaux, pastilles), peinture des voitures.
## Ni le bleu de Montclair ni le prune d'Adler : une marque se reconnaît à sa couleur.
const TEINTES := [
	["vert", "Vert anglais", "2f5d46", "1f4f36"],
	["rouge", "Rouge vermillon", "a8362c", "8f2a22"],
	["ivoire", "Ivoire", "cdbf98", "d6c9a4"],
	["noir", "Noir", "2a2623", "1c1a19"],
	["gris", "Gris perle", "7f888c", "8b9498"],
	["ocre", "Jaune ocre", "b8862b", "b98a2e"],
	["canard", "Vert canard", "1d8478", "167468"],
	["tabac", "Brun tabac", "6e4a2c", "5f3f25"],
]
const EMBLEMES := [["chouette", "La chouette"], ["ecu", "L'écu"], ["laurier", "Le laurier"], ["engrenage", "L'engrenage"],
		["soleil", "Le soleil levant"], ["tour", "La tour"], ["ancre", "L'ancre"], ["rose", "La rose des vents"]]
## Deux lignes de carrosserie par type de voiture. Clefs du moteur : "a" (ronde dans donnees.json) et "b" (basse).
## 0.10a2 : chacune a ses propres modèles 3D (séries GPT « moderne » et « elegance », outils/vehicules3d/modeles).
const LIGNES := [["a", "Ligne Moderne", "Pratique et logeable : toit ouvrant, galerie, grand volume. La voiture des familles et des artisans."],
		["b", "Ligne Élégance", "Deux tons, pavillon ivoire, arrière soigné : une allure plus chic qui flatte la clientèle aisée, mais moins de place."]]
## Préfixe des rendus 3D de chaque ligne du joueur (assets/voitures3d, voitures_marque, voitures).
const SERIES := {"a": "moderne", "b": "elegance"}


static func serie_ligne(l: String) -> String:
	return SERIES.get(l, "moderne")


## 0.15a4 : la carrosserie change avec les années (jeu complet). Une voiture garde la silhouette de l'année où elle est
## sortie, ou de son dernier restylage : « » jusqu'à la fin de 1960, « 60 » de 1961 à 1969, « 70 » ensuite. Les planches
## s'appellent moderne60_berline, adler70_coupe… (outils/vehicules3d/epoque/generer.py).
const STYLE_60 := 44
const STYLE_70 := 80


func style_a(t: int) -> String:
	if world == null or not world.complet() or t < STYLE_60:
		return ""
	return "60" if t < STYLE_70 else "70"


## Le trimestre où ce modèle est (ou sera) en concession pour la première fois.
func sortie_prevue(m: T.Model) -> int:
	return m.launch_t if m.dev_left <= 0 else world.t + m.dev_left


## Le trimestre où sa carrosserie a été dessinée : la sortie, ou le dernier restylage. Les compteurs d'un modèle retiré
## s'arrêtent, et son âge avec eux : ses voitures roulent encore avec la même silhouette.
func date_style(m: T.Model) -> int:
	if m == null:
		return world.t if world != null else 0
	return sortie_prevue(m) + (maxi(0, m.q_on_sale - m.q_style) if m.dev_left <= 0 else 0)


func style_de(m: T.Model) -> String:
	return "" if m == null or world == null else style_a(date_style(m))


## La silhouette qu'aurait une voiture dessinée aujourd'hui : elle sort dans D.DEV_QUARTERS trimestres.
func style_projet() -> String:
	return style_a(world.t + D.DEV_QUARTERS) if world != null else ""


## Le dessin de l'écran de conception (assets/catalogue) : celui de l'époque s'il existe, sinon celui de 1950.
func image_catalogue(body: String) -> String:
	var s := style_projet()
	var chemin := "res://assets/catalogue/%s%s.png" % [body, s]
	return chemin if s != "" and ResourceLoader.exists(chemin) else "res://assets/catalogue/%s.png" % body


## Les grandes vues d'une voiture (conception, Salon, une du journal), pour « vue » (4 à 6, trois quarts avant) :
## {"tex", "case" (la région de la vue), "echelle" (pixels par mètre)} ; vide sans planche. Les voitures de 1950 les
## prennent dans leur planche de seize directions ; les suivantes ont les leurs (assets/voitures_grandes).
static func grande_vue(nom: String, vue: int) -> Dictionary:
	var grande := "res://assets/voitures_grandes/%s.png" % nom
	if ResourceLoader.exists(grande):
		var tg: Texture2D = load(grande)
		var h := float(tg.get_height())
		return {"tex": tg, "case": Rect2(h * (clampi(vue, 4, 6) - 4), 0, h, h), "echelle": 112.0}
	var planche := "res://assets/voitures3d/%s.png" % nom
	if not ResourceLoader.exists(planche):
		return {}
	var tp: Texture2D = load(planche)
	var c := tp.get_width() / 4.0
	return {"tex": tp, "case": Rect2((vue % 4) * c, (vue / 4) * c, c, c), "echelle": 82.0}
## Première année guidée (jeu/principal.gd) : -1 si le didacticiel est arrêté ou terminé, sinon l'étape en cours.
var guide_etape := -1
var lecons := false               # après la première année : une explication quand la partie y arrive (0.9a4)
var lecons_vues := {}             # leçons déjà données
## La ville grandit avec l'emploi (0.9a9, jeu/croissance.gd) : un fond de quelques îlots par an, plus un îlot pour
## 80 places d'usine ouvertes (commandées) dans la ville ; une usine qui ferme freine la suite.
var fer := false                      # 0.10a15 : carrière de fer : une seule sauvegarde, automatique ; pas de retour en arrière
var salons := {}                      # 0.10a13 : année -> {"t", "nouveaute"} : le joueur a tenu un grand stand au Salon
var livraisons := {}                  # 0.10a9 : voitures livrées aux flottes du joueur, qui roulent en ville à la livrée du client
var temps_jeu := 0.0                  # 0.10a5 : secondes passées dans la partie (fiche de sauvegarde)
var journaux: Array = []              # L'Écho de l'Automobile (jeu/journal.gd) : un numéro par trimestre, le plus récent à la fin
var chantiers_debuts: Array = []      # trimestre de début de chaque chantier d'îlot, dans l'ordre du plan
var croissance_besoin := 0.0
var cap_vue := -1
var croissance_emplois := true        # false : partie reprise d'avant, calendrier fixe
const CAP_PAR_ILOT := 80.0
var teinte := "vert"
var embleme := "chouette"
var lignes := {}                  # nom de base du modèle -> "a" ou "b"
var mois := 0                     # mois écoulés dans le trimestre affiché (0 à 2), tenu par l'interface (temps continu)


## Mois de l'année affiché (0 : janvier), ou -1 sans partie.
func mois_annee() -> int:
	if world == null:
		return -1
	return (world.t % 4) * 3 + clampi(mois, 0, 2)
var _materiaux := {}


func _teinte() -> Array:
	for t in TEINTES:
		if t[0] == teinte:
			return t
	return TEINTES[0]


func couleur(c: T.Company) -> Color:
	if c == joueur:
		return Color(_teinte()[2])
	if c != null and COULEURS_VENUS.has(c.name):
		return couleurs_venues()[c.name]            # règles 0.10 : le rouge de l'importateur italien ; 0.15a3 : l'orange de l'allemand
	return S.COULEUR_ADLER if c != null and c.name == "Adler" else S.COULEUR_RIVAL


## La couleur de la marque pour écrire sur le papier : assombrie si elle est trop claire (ivoire, gris).
func encre(c: T.Company) -> Color:
	var k := couleur(c)
	return k.darkened(0.5) if k.get_luminance() > 0.45 else k


func peinture() -> Color:
	return Color(_teinte()[3])


func texture_embleme() -> Texture2D:
	return load("res://assets/emblemes/%s.png" % embleme)


## Pastille d'une marque : l'emblème pour le joueur, les initiales pour ses concurrents.
func pastille(c: T.Company, diametre: float = 24) -> Control:
	var p := U.pastille(couleur(c), initiale(c), diametre)
	if c == joueur:
		p.set("embleme", texture_embleme())
	return p


## 0.10a9 : les contrats de flotte se voient en ville (texte de GPT sur l'histoire de la marque) : chaque client a sa
## livrée et ses quartiers ; ses voitures y roulent tant que la partie dure, après la fin du contrat aussi.
const COULEUR_BELLANDI := Color("a8322a")
const COULEURS_VENUS := {"Bellandi": COULEUR_BELLANDI, "Kessler": Color("cf6a24")}
## 0.18a4 (audit 0.18a3) : un nouveau venu prend une autre livrée quand la sienne se confond avec celle du joueur ou d'une
## marque déjà là. Bellandi passe au jaune de Modène devant un joueur vermillon, Kessler au bleu ciel devant un joueur ocre.
const LIVREES_DE_RECHANGE := {"Bellandi": [Color("d8a81e"), Color("5fa3c4")], "Kessler": [Color("5fa3c4"), Color("7fa043")]}
const ECART_COULEURS := 10.0         # distance minimale entre deux marques (OKLab, sur 100) ; le rouge et le vermillon sont à 0,7
var _venues := {}                    # teinte du joueur -> {nom: couleur}


func couleurs_venues() -> Dictionary:
	if not _venues.has(teinte):
		var prises := [Color(_teinte()[2]), S.COULEUR_RIVAL, S.COULEUR_ADLER]
		var out := {}
		for nom in COULEURS_VENUS:
			var choix: Color = COULEURS_VENUS[nom]
			for k: Color in [COULEURS_VENUS[nom]] + LIVREES_DE_RECHANGE[nom]:
				if prises.all(func(x): return ecart_couleurs(k, x) >= ECART_COULEURS):
					choix = k
					break
			out[nom] = choix
			prises.append(choix)
		_venues[teinte] = out
	return _venues[teinte]


## À quel point deux couleurs se distinguent à l'œil (distance dans l'espace OKLab, sur 100).
static func ecart_couleurs(a: Color, b: Color) -> float:
	return 100.0 * _oklab(a).distance_to(_oklab(b))


static func _oklab(c: Color) -> Vector3:
	var x := c.srgb_to_linear()
	var l := pow(0.4122214708 * x.r + 0.5363325363 * x.g + 0.0514459929 * x.b, 1.0 / 3.0)
	var m := pow(0.2119034982 * x.r + 0.6806995451 * x.g + 0.1073969566 * x.b, 1.0 / 3.0)
	var s := pow(0.0883024619 * x.r + 0.2817188376 * x.g + 0.6299787005 * x.b, 1.0 / 3.0)
	return Vector3(0.2104542553 * l + 0.793617785 * m - 0.0040720468 * s, 1.9779984951 * l - 2.428592205 * m + 0.4505937099 * s,
			0.0259040371 * l + 0.7827717662 * m - 0.808675766 * s)


## La couleur qui se lit sur celle d'une marque : clair sur les sombres, encre sur le jaune, l'ivoire ou le bleu ciel.
static func texte_sur(c: Color) -> Color:
	return S.ENCRE if _oklab(c).x > 0.68 else S.PAPIER_CLAIR


const LIVREES := {
	"la commune": ["2c3e5c", ["centre", "ouvrier", "residentiel", "industriel", "bourgeois", "touristique"], "Service de la commune"],
	"les taxis de la ville": ["1c1a19", ["centre", "touristique", "bourgeois"], "Taxi de la ville"],
	"une compagnie d'assurances": ["5d6166", ["centre", "bourgeois"], "Voiture d'une compagnie d'assurances"],
	"une coopérative agricole": ["4a5d2e", ["industriel", "ouvrier"], "Voiture de la coopérative agricole"],
	"une entreprise de la région": ["6b2a22", ["industriel", "centre"], "Voiture d'une entreprise de la région"],
	"un réseau de représentants de commerce": ["8a7a5c", ["centre", "ouvrier", "residentiel", "industriel", "bourgeois", "touristique"], "Voiture de représentant de commerce"],
	# règles 0.10 : les institutions, sur cahier des charges
	"les PTT": ["3b4a3a", ["centre", "ouvrier", "residentiel", "industriel", "bourgeois", "touristique"], "Voiture des PTT"],
	"la gendarmerie": ["1e2840", ["centre", "industriel", "touristique", "ouvrier"], "Voiture de la gendarmerie"],
	"la préfecture": ["121212", ["centre", "bourgeois"], "Voiture de la préfecture"],
	"Électricité de France": ["4d5a66", ["industriel", "ouvrier", "residentiel"], "Voiture d'Électricité de France"],
}


func _noter_livraisons() -> void:
	if joueur == null:
		return
	for k in joueur.contrats:
		var cle := str(int(k["id"]))          # 0.18a4 : relu d'un fichier, l'identifiant est un décimal (« 24.0 »), et la flotte roulait en double
		var e: Dictionary = livraisons.get(cle, {"client": String(k["client"]), "body": String(k["body"]), "modele": String(k.get("modele", "")), "n": 0, "t": world.t})
		e["n"] = maxi(int(e["n"]), int(k["livre"]))
		if String(k.get("modele", "")) != "":
			e["modele"] = String(k["modele"])
		livraisons[cle] = e


## Les flottes du joueur qui roulent dans le quartier q : [modèle, nombre, livrée, fiche].
func flottes_du_quartier(q: String) -> Array:
	var out := []
	for cle in livraisons:
		var e: Dictionary = livraisons[cle]
		var l: Array = LIVREES.get(e["client"], ["2c3e5c", ["centre"], "Voiture de flotte"])
		if int(e["n"]) <= 0 or not q in l[1]:
			continue
		var m = null
		for x in joueur.models:
			if x.name == e["modele"] or x.base_name == e["modele"]:
				m = x
		if m == null:
			continue
		out.append([m, float(e["n"]) / l[1].size(), Color(l[0]), "%s — %s %s, livrée en %d" % [l[2], joueur.name, m.name, D.START_YEAR + int(e["t"]) / 4]])
	return out


## Repeint un rendu vert à une couleur donnée (livrée d'un client), comme materiau_peinture le fait pour la marque.
func materiau_couleur(col: Color) -> Material:
	var cle := "livree|" + col.to_html(false)
	if not _materiaux.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://jeu/peinture.gdshader")
		m.set_shader_parameter("teinte_source", 0.4132)
		m.set_shader_parameter("valeur_source", 0.31)
		m.set_shader_parameter("cible", Vector3(col.r, col.g, col.b))
		_materiaux[cle] = m
	return _materiaux[cle]


## 0.10a9 : la personnalité de la marque (texte de GPT), lue dans ce qu'elle a fait : sept traits de 0 à 100. Pour
## l'instant un portrait ; le moteur n'en tient pas compte.
func personnalite(c: T.Company) -> Array:
	var vendues := 0.0
	var famille := 0.0
	var perf := 0.0
	var n := 0
	for m in c.active_models():
		var sc := E.scores(m.spec, c, world, m.q_mature)
		perf += float(sc["perf"])
		n += 1
	for m in c.models:
		vendues += m.sold_total
		if m.spec.body in ["break", "berline", "utilitaire"]:
			famille += m.sold_total
	var victoires := 0
	for j in world.journal:
		if "remporte sa classe" in String(j[1]):
			for m in c.models:
				if ("la %s " % m.name) in String(j[1]):
					victoires += 1
					break
	var brevets := 0
	for k in world.patents:
		if world.patents[k].get("holder") == c:
			brevets += 1
	var greves := 0 if c.greve_t < 0 else (2 if world.t - c.greve_t <= 8 else 1)
	return [
		["Populaire", clampf((1.25 - c.image) / 0.6 * 100.0, 0.0, 100.0)],
		["Prestigieuse", clampf((c.image - 0.8) / 0.6 * 100.0, 0.0, 100.0)],
		["Sportive", clampf((perf / maxi(n, 1)) * 0.8 + victoires * 15.0, 0.0, 100.0)],
		["Innovante", clampf(brevets * 25.0 + c.techs.size() * 6.0, 0.0, 100.0)],
		["Robuste", clampf(c.reputation, 0.0, 100.0)],
		["Familiale", clampf(100.0 * famille / vendues, 0.0, 100.0) if vendues > 0 else 0.0],
		["Sociale", clampf(80.0 - greves * 35.0, 0.0, 100.0)],
	]


## 0.10a8 : ce que l'histoire retient d'un modèle (texte de GPT sur les modèles mythiques), tiré des chiffres de la
## partie : [étiquette, vrai si c'est une gloire, faux si c'est un échec].
func etiquettes_modele(c: T.Company, m: T.Model) -> Array:
	var out := []
	if world == null or m.dev_left > 0:
		return out
	var meilleur := true
	for x in world.companies:
		if x == null:
			continue
		for autre in x.models:
			if autre != m and autre.sold_total > m.sold_total:
				meilleur = false
	if meilleur and m.sold_total >= 1500:
		out.append(["Le succès de l'époque", true])
	elif m.sold_total >= 2500:
		out.append(["Succès populaire", true])
	var victoires := 0
	for j in world.journal:
		var txt := String(j[1])
		if "remporte sa classe" in txt and ("la %s " % m.name) in txt:
			victoires += 1
	if victoires > 0:
		out.append(["Icône sportive" + (" (%d victoires)" % victoires if victoires > 1 else ""), true])
	var sc := E.scores(m.spec, c, world, m.q_mature)
	if float(sc["fiab"]) >= 85.0:
		out.append(["Référence de fiabilité", true])
	if m.q_on_sale >= 24:
		out.append(["Longue carrière", true])
	if m.spec.body == "coupe" and m.price >= 12000 and m.sold_total < 1500 and m.q_on_sale >= 8:
		out.append(["Voiture de collection", true])
	if m.q_on_sale >= 8 and m.revenue_total - m.cost_total < 0:
		out.append(["Échec commercial", false])
	return out


## Ligne de carrosserie d'un modèle du joueur (« a » par défaut).
func ligne_de(m: T.Model) -> String:
	if m == null:
		return "a"
	if m.spec.ligne != "":                           # règles 0.9g : la ligne est dans la fiche du moteur
		return m.spec.ligne
	return String(lignes.get(m.base_name if m.base_name != "" else m.name, "a"))


## Matériau qui repeint un rendu de voiture à la couleur du joueur ; null si le rendu a déjà la bonne couleur.
## Les rendus « minerva_* », « moderne_* » et « elegance_* » sont verts, les « montclair_* » sont bleus.
func materiau_peinture(chemin: String) -> Material:
	var bleu := chemin.get_file().begins_with("montclair_")
	if not bleu and teinte == "vert":
		return null
	var cle := "%s|%s" % [teinte, bleu]
	if not _materiaux.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://jeu/peinture.gdshader")
		m.set_shader_parameter("teinte_source", 0.6034 if bleu else 0.4132)
		m.set_shader_parameter("valeur_source", 0.44 if bleu else 0.31)
		var p := peinture()
		m.set_shader_parameter("cible", Vector3(p.r, p.g, p.b))
		_materiaux[cle] = m
	return _materiaux[cle]


## Initiale de la marque ; deux lettres si une autre marque commence pareil (Minerva, Montclair).
func initiale(c: T.Company) -> String:
	for autre in world.companies:
		if autre != c and autre.name.left(1).to_upper() == c.name.left(1).to_upper():
			return c.name.left(2).capitalize()
	return c.name.left(1).to_upper()


## Préfixe des rendus d'une voiture : le joueur roule en « moderne » (ligne a) ou « elegance » (ligne b), repeints à
## sa couleur ; Adler et Montclair gardent leurs propres planches.
func marque_sprite(c: T.Company, m: T.Model = null) -> String:
	return _serie_marque(c, m) + style_de(m)


func _serie_marque(c: T.Company, m: T.Model) -> String:
	if c == joueur:
		return serie_ligne(ligne_de(m))
	if c.name == "Kessler":
		return "moderne"                             # 0.15a3 : les mêmes planches vertes, ligne populaire, repeintes en orange
	if c.name == "Bellandi":
		return "elegance"                            # règles 0.10 : les planches vertes, repeintes en rouge (materiau_marque)
	return "adler" if c.name == "Adler" else "montclair"


## Terrain d'usine de chaque entreprise : le joueur, puis les concurrents dans l'ordre (Ville.USAGES_USINE).
const USINES := ["usine_joueur", "usine_rival", "usine_rival_2"]


func usine_de(c: T.Company) -> String:
	if c == joueur:
		return USINES[0]
	var i := rivaux().find(c)
	return USINES[i + 1] if i >= 0 and i + 1 < USINES.size() else ""


func entreprise_usine(usage: String) -> T.Company:
	if usage.begins_with("usine_site_"):             # 0.15a5 : une autre usine, sur un terrain pris à la campagne
		return Us.occupant(world, usage.substr(11)) if world != null else null
	var i := USINES.find(usage)
	if i == 0:
		return joueur
	var r := rivaux()
	return r[i - 1] if i > 0 and i - 1 < r.size() else null


func sprite_voiture(c: T.Company, body: String, m: T.Model = null) -> String:
	return "res://assets/voitures/%s_%s.png" % [marque_sprite(c, m), body]


## La même voiture peinte à la couleur de la marque (rendu 3D) : vitrines des concessions et fiches de la ville.
## Les rues et les parkings prennent la planche de même nom dans assets/voitures3d/, à la même couleur.
func sprite_marque(c: T.Company, body: String, m: T.Model = null) -> String:
	return "res://assets/voitures_marque/%s_%s.png" % [marque_sprite(c, m), body]


## Image d'une voiture pour les fiches et les fenêtres : rendu 3D à la couleur de la marque.
func image_voiture(c: T.Company, body: String, taille: Vector2, m: T.Model = null, ligne: String = "") -> TextureRect:
	var chemin := sprite_marque(c, body, m)
	if c == joueur and ligne != "":
		chemin = "res://assets/voitures_marque/%s%s_%s.png" % [serie_ligne(ligne), style_de(m) if m != null else style_projet(), body]
	var img := U.image(chemin, taille)
	# les rendus laissent une large marge autour de la voiture : on la rogne, la même pour toutes
	var rogne := AtlasTexture.new()
	rogne.atlas = img.texture
	rogne.region = Rect2(34, 26, 320, 288)
	img.texture = rogne
	var mat := materiau_marque(c, chemin)
	if mat != null:
		img.material = mat
	return img


## La peinture d'une voiture de marque : le joueur (sa teinte) et Bellandi (rouge, sur les planches vertes) ; les autres
## gardent la couleur de leurs planches.
func materiau_marque(c: T.Company, chemin: String) -> Material:
	if c == joueur:
		return materiau_peinture(chemin)
	if c != null and COULEURS_VENUS.has(c.name):
		return materiau_couleur(couleurs_venues()[c.name])
	return null


## Ordre du joueur, transmis au moteur. Renvoie la réponse du moteur.
## 0.10a23 (audit d'ergonomie) : une dépense partie d'un toucher raté se reprend. Avant chacune de ces commandes, la
## partie est gardée en mémoire ; « Annuler » la rétablit, tant qu'aucune autre commande n'a été passée et que le
## trimestre n'est pas joué (rien n'est calculé avant la fin du trimestre : annuler ne refait aucun tirage).
const ANNULABLES := ["change_capacity", "lab_hire", "lab_fire", "market_study", "enlarge_hall", "open_garage", "close_garage",
		"campaign_start", "set_research", "industrie", "chaine_machine", "parc_agrandir", "usine_batir", "usine_vendre", "design_model", "modernize_model", "build_workshop", "anniversary", "retire",
		"dealer_open", "dealer_close", "annex_close", "abandon_dev", "agence_ouvrir", "agence_fermer", "banque", "usine_batir", "usine_vendre"]
var annulable := {}               # {"texte": la partie avant la dernière dépense, "quoi": ce qu'elle a annoncé}
var _silence := false


func annuler() -> bool:
	if annulable.is_empty() or finie():
		return false
	var a := annulable
	annulable = {}
	var chemin := "user://annuler.json"
	if SV.ecrire(a["texte"], chemin) != "":
		return false
	var rapport := dernier_rapport
	_silence = true
	var ok := charger(chemin)
	_silence = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(chemin))
	if ok:
		dernier_rapport = rapport
		message.emit("Annulé. " + String(a["quoi"]).get_slice(" : ", 0).get_slice(",", 0) + " : rien n'a été dépensé.", true)
	return ok


## Trimestres de pertes de suite, le dernier compris.
## Le rang de chaque marque à la valeur, à cet instant : {nom: 1, 2…}.
func rangs() -> Dictionary:
	var l: Array = world.companies.filter(func(c): return c != null and not c.bankrupt and (c.capacity > 0 or c.ai_mem.get("importateur", false)))
	l.sort_custom(func(a, b): return a.value() > b.value())
	var out := {}
	for i in l.size():
		out[l[i].name] = i + 1
	return out


func pertes_de_suite() -> int:
	var n := 0
	if joueur == null:
		return 0
	for i in range(joueur.profit_hist.size() - 1, -1, -1):
		if joueur.profit_hist[i] >= 0:
			break
		n += 1
	return n


func commande(ordre: Dictionary, annoncer: bool = true) -> Dictionary:
	if finie():
		var fin := {"ok": false, "message": "La partie est terminée : les comptes sont arrêtés."}
		message.emit(fin["message"], false)
		return fin
	var avant := ""
	var cmd: String = ordre.get("cmd", "")
	if cmd in ANNULABLES and world != null and joueur != null and not ordre.get("free", false) and not ordre.get("immediate", false) \
			and not (cmd == "change_capacity" and float(ordre.get("delta", 0)) < 0):
		avant = SV.texte(world, _extra())
	var offre_avant := O.trouver(world, joueur, ordre["offer"]) if ordre.get("cmd", "") == "offer_accept" and world != null and joueur != null else {}
	var partis: int = int(joueur.export.get(String(ordre.get("pays", "")), {}).get("vendues", 0)) if cmd == "agence_fermer" and joueur != null else 0
	var r := C.execute(world, joueur, ordre)
	if r["ok"]:
		defi_acquis += partis if defi != "" else 0
		annulable = {"texte": avant, "quoi": String(r["message"])} if avant != "" else {}
	if r["ok"] and not ordre.get("cmd", "") in ["found", "offer_accept", "decide"]:
		reglage.emit()
	if r["ok"] and offre_avant.get("type", "") == "salon":
		salons[str(D.START_YEAR + int(world.t / 4))] = {"t": world.t, "nouveaute": String(offre_avant.get("nouveaute", ""))}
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
	var caisse_avant: float = joueur.cash
	# modèles en vente pendant ce trimestre : eux seuls ont des ventes à compter
	# (un modèle retiré garde les chiffres de son dernier trimestre)
	var en_vente := []
	for c in world.companies:
		var ids := []
		for mi in c.models.size():
			if c.models[mi].active():
				ids.append(mi)
		en_vente.append(ids)
	annulable = {}
	var avant_tour: Dictionary = Explication.avant_tour(self)
	var rangs_avant := rangs()
	C.advance(world)
	# 0.10a21 : un constructeur entré pendant le trimestre (Bellandi en 1958) vend dès ce trimestre-là ; sans
	# cette ligne, la mise à jour du parc lisait une case de trop et s'interrompait (signalé par l'audit 0.10a20)
	for ci in range(en_vente.size(), world.companies.size()):
		var ids_n := []
		for mi in world.companies[ci].models.size():
			if world.companies[ci].models[mi].active():
				ids_n.append(mi)
		en_vente.append(ids_n)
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
	_clore_concessions()
	_croissance_trimestre()
	_noter_livraisons()
	dernier_rapport = _rapport(date, nouvelles, en_vente[world.companies.find(joueur)])
	dernier_rapport["cash_avant"] = caisse_avant
	dernier_rapport["distinctions"] = Carriere.verifier(self, date)
	# 0.14a4 : ce qui a fait bouger le résultat depuis le trimestre dernier, et les records de la maison
	if joueur.capacity > 0 or not joueur.models.is_empty():
		var cloture: Dictionary = Explication.etat(self, avant_tour)
		var ex: Dictionary = Explication.comparer(etat_bilan, cloture)
		dernier_rapport["explication"] = ex
		if not ex.is_empty() and not (ex["cause"] as Dictionary).is_empty():
			causes.append([date, ex["cause"]["cle"], ex["cause"]["court"], ex["cause"]["montant"], ex["delta"]])
			if causes.size() > 40:
				causes = causes.slice(-40)
		dernier_rapport["records"] = Explication.records(self, cloture, records)
		for rec in dernier_rapport["records"]:
			world.journal.append([date, "%s. %s" % [rec["titre"], rec["texte"]]])
		# 0.18a4 : un patron d'en face réagit (jeu/rivaux.gd)
		var rangs_la := rangs()
		var mot: Dictionary = Rivaux.reaction(self, etat_bilan, cloture, nouvelles, rangs_avant, rangs_la)
		var gloire: Dictionary = Triomphes.chercher(self, etat_bilan, cloture, rangs_avant, rangs_la)      # 0.18a5 : une réussite à la une
		if not gloire.is_empty():
			triomphe = gloire
			triomphe["t"] = world.t
			world.journal.append([date, "%s. %s" % [gloire["titre"], gloire["chapeau"]]])
			if mot.get("sujet", "") in ["passe", "corps"] and mot["qui"] == gloire["rival"]:
				mot = {}                         # il le dira sur la page
		if not mot.is_empty():
			dernier_rapport["rival_dit"] = mot
			world.journal.append([date, "%s : « %s »" % [mot["patron"], mot["texte"]]])
		cloture["caisses"] = ((etat_bilan.get("caisses", []) as Array) + [joueur.cash]).slice(-3)       # 0.18a5 : pour dire juste si la caisse monte ou descend
		etat_bilan = cloture
	for d in dernier_rapport["distinctions"]:
		world.journal.append([date, ("Ambition atteinte : %s." % d["titre"]) if d["ambition"] else ("%s : %s." % [d["titre"], d["objet"]])])
	journaux.append(preload("res://jeu/journal.gd").numero(dernier_rapport, self, journaux[-1] if not journaux.is_empty() else {}))
	if journaux.size() > 120:
		journaux = journaux.slice(-120)
	_suivre_defi()
	change.emit()
	trimestre_joue.emit(dernier_rapport)
	sauver_auto(true)          # 0.10a18 : écrite en tâche de fond (c'était un à-coup de plus à chaque trimestre)
	if finie():
		partie_finie.emit()


## Besoin de logements du trimestre : le fond de l'époque, plus les places d'usine gagnées (ou perdues) dans la ville.
func _croissance_trimestre() -> void:
	var cap := 0
	for c in world.companies:
		if c != null and not c.bankrupt:
			cap += c.capacity + c.pending_capacity
	if cap_vue < 0:
		cap_vue = cap
	var an := world.year()
	var fond := 0.0 if an <= 1950 else (0.5 if an <= 1955 else (1.0 if an <= 1960 else 1.5))
	croissance_besoin = maxf(-2.0, croissance_besoin + fond / 4.0 + float(cap - cap_vue) / CAP_PAR_ILOT)
	cap_vue = cap
	while croissance_besoin >= 1.0:
		chantiers_debuts.append(world.t)
		croissance_besoin -= 1.0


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
	if not Cf.du_moment(world, joueur).is_empty():
		return "décision"                 # 0.15a6 : Suez, Mai 68, la sécurité, le choc pétrolier
	if r.get("premieres", false):
		return "premières ventes"
	var histoire := []
	for h in D.HISTORY:
		histoire.append(h[3])
	if world.suite_active():
		for h in D.CHRONIQUE_SUITE:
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
	if not (r.get("distinctions", []) as Array).is_empty():
		return "distinction"      # 0.10a24 : une étape de carrière ou une ambition vient d'être conquise
	for n in r["nouvelles"]:
		if histoire.has(n):
			return "événement"
		if "FAILLITE" in n or "découvert" in n:
			return "finances"
		if n.begins_with(joueur.name + " lance") or n.begins_with(joueur.name + " présente") or n.begins_with(joueur.name + " maîtrise"):
			return "votre entreprise"
		if n.begins_with("Le temps d'un choix industriel"):       # 0.15a3
			return "choix industriel"
		if n.begins_with("Montclair baisse de") or "recrute un ingénieur réputé" in n or "en face de la vôtre" in n \
				or "n'est pas passé inaperçu" in n:          # 0.14a4 : un concurrent vous suit sur un segment qui rapporte
			return "coup d'un concurrent"      # 0.11a1 : un concurrent réagit à ce que vous faites
		if "lance un nouveau modèle" in n:
			return "nouveau modèle concurrent"
	if not (r.get("assemblee", {}) as Dictionary).is_empty():
		return "assemblée"                # 0.18a4 : la caisse vient de baisser d'un coup, il faut dire pourquoi
	if (r.get("salon", {}) as Dictionary).get("votes", []).any(func(v): return v["qui"] == joueur.name):
		return "palmarès"                 # 0.18a4 : votre voiture au Salon
	if r.get("manque_nouveau", false):
		return "clients perdus"
	var mv: Dictionary = (r.get("explication", {}) as Dictionary).get("mouvement", {})
	if not mv.is_empty() and float(mv["a"]) <= 0.7 * float(mv["de"]):
		return "ventes en chute"          # 0.18a5 : trois clients sur dix de moins, le bilan dit pourquoi
	var hist: Array = joueur.profit_hist
	if hist.size() >= 3 and hist[-1] < 0 and hist[-2] < 0 and hist[-3] >= 0:
		return "pertes"
	# 0.10a23 : une marque en perte depuis le début ne voyait jamais l'alerte ; elle revient tous les quatre trimestres
	var suite := pertes_de_suite()
	if suite >= 4 and suite % 4 == 0:
		return "pertes"
	return ""


func important(r: Dictionary) -> bool:
	return raison(r) != ""


## Ce qui arrête « Un an » : une décision à prendre ou une urgence. Le reste (événement, lancement, recherche,
## concurrent, clients perdus, pertes) attend le journal de fin d'année.
const RAISONS_URGENTES := ["fin de partie", "premières ventes", "décision", "offre", "flotte", "finances"]


func urgent(r: Dictionary) -> bool:
	return raison(r) in RAISONS_URGENTES


## Ce qui arrête le temps qui passe (temps continu) : les urgences, et ce qui appelle une action de votre part.
## Un événement ou un modèle concurrent s'annonce sans arrêter le temps.
func a_traiter(r: Dictionary) -> bool:
	return raison(r) in RAISONS_URGENTES + ["assemblée", "palmarès", "votre entreprise", "pertes", "ventes en chute", "clients perdus", "grève", "distinction", "coup d'un concurrent"]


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
			"nouvelles": nouvelles, "fin": finie(), "premieres": _premieres_ventes(lignes),
			"assemblee": _assemblee(), "salon": world.salon.duplicate(true) if int(world.salon.get("t", -1)) == world.t - 1 else {}}


## 0.18a4 : ce que l'assemblée générale vient de verser aux actionnaires, {} les autres trimestres.
## 0.18a5 : l'assemblée se tient chaque décembre depuis 1961, même quand il n'y a rien à partager.
func _assemblee() -> Dictionary:
	var verse := float(joueur.last.get("dividende", 0.0))
	var pb: Dictionary = D.REGLES_010.get("bourse", {}) if world.regles_010() else {}
	if verse <= 0.0 and (not world.chaine or pb.is_empty() or world.end_t <= int(pb.get("demo_t", 44)) or world.t % 4 != 0 or world.t - 1 < int(pb.get("des_t", 44)) or joueur.capacity <= 0 or joueur.bankrupt):
		return {}
	var rg := rangs()
	var premier = world.active()[0]
	for c in world.active():
		if c.value() > premier.value():
			premier = c
	return {"verse": verse, "profit": float(joueur.last.get("profit", 0.0)), "flux": float(joueur.last.get("flow", 0.0)), "avant": joueur.cash + verse, "reste": joueur.cash,
			"an": D.START_YEAR + (world.t - 1) / 4, "annee": D.psum_last(joueur.profit_hist, 4), "dette": joueur.debt, "rang": int(rg.get(joueur.name, 9)), "tete": premier.name,
			"etudes": verse / maxf(1.0, joueur.active_models()[0].spec.dev_cost(world.t)) if not joueur.active_models().is_empty() else 0.0, "total": joueur.dividendes}


## 0.10a21 : le trimestre des toutes premières ventes de la marque (l'audit 0.10a20 : ce bilan-là doit toujours
## s'afficher, même en temps continu et même si une offre tombe le même trimestre).
func _premieres_ventes(lignes: Array) -> bool:
	var ce_trimestre := _livrees_flottes()
	for l in lignes:
		ce_trimestre += int(l["sold"])
	var depuis_toujours := 0
	for m in joueur.models:
		depuis_toujours += m.sold_total
	return ce_trimestre > 0 and depuis_toujours <= ce_trimestre


# ----------------------------------------------------------------------------- sauvegarde
func _sauver_dans(chemin: String) -> String:
	attendre_ecriture()
	return SV.save(world, chemin, _extra())


## Ce que l'interface ajoute au monde dans une sauvegarde.
func _extra() -> Dictionary:
	return {"joueur": world.companies.find(joueur), "historique": historique,
			"distinctions": distinctions, "etude": etude, "etude_date": etude_date, "parc": parc, "rapports_importants": rapports_importants, "difficulte": difficulte, "voix": voix,
			"teinte": teinte, "embleme": embleme, "lignes": lignes, "bilans": bilans, "guide_etape": guide_etape,
			"lecons": lecons, "lecons_vues": lecons_vues,
			"chantiers": {"debuts": chantiers_debuts, "besoin": croissance_besoin, "cap": cap_vue}, "journaux": journaux,
			"temps_jeu": temps_jeu, "livraisons": livraisons, "salons": salons, "fer": fer,
			"etat_bilan": etat_bilan, "causes": causes, "records": records, "defi": [defi, defi_fait, defi_acquis], "vus": vus}


# ----------------------------------------------------------------------------- gestionnaire de sauvegardes (0.10)
## Trois emplacements libres (le premier est l'ancienne « sauvegarde du joueur »), et, pour chaque partie (dossier
## propre : une nouvelle partie n'écrase jamais une autre), les quatre derniers trimestres et le début de chaque
## décennie. Chaque sauvegarde a sa fiche (.fiche.json) et, si l'on a pu la prendre, une vignette de la ville (.png).
const EMPLACEMENTS := 3
var vignette: Image = null           # la ville, prise par l'interface quand aucune fenêtre ne la cache


func fichier_emplacement(k: int) -> String:
	return FICHIER if k <= 1 else "user://motor_empire_sauvegarde_%d.json" % k


func dossier_partie() -> String:
	var nom := joueur.name.to_lower().validate_filename().replace(" ", "_") if joueur else "partie"
	return "user://parties/%s_%d" % [nom, world.seed if world else 0]


func _fiche() -> Dictionary:
	var rang := 1
	for c in world.companies:
		if c != null and c != joueur and not c.bankrupt and c.value() > joueur.value():
			rang += 1
	var vivants := world.companies.filter(func(c): return c != null and not c.bankrupt).size()
	return {"nom": joueur.name, "date": world.date(), "t": world.t, "tresorerie": joueur.cash, "valeur": joueur.value(),
			"rang": rang, "sur": vivants, "modeles": joueur.active_models().size(), "concessions": joueur.dealers.size() + joueur.annexes.size(),
			"capacite": joueur.capacity, "difficulte": difficulte, "quand": Time.get_datetime_string_from_system(false, true),
			"finie": finie(), "faillite": joueur.bankrupt, "couleur": couleur(joueur).to_html(false), "temps": temps_jeu}


## Sauvegarde avec sa fiche et sa vignette. Rend "" ou le message d'erreur.
func _sauver_fiche(chemin: String) -> String:
	attendre_ecriture()
	DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
	var err := _sauver_dans(chemin)
	if err != "":
		return err
	var f := FileAccess.open(chemin + ".fiche.json", FileAccess.WRITE)
	if f != null:
		f.store_string(JSON.stringify(_fiche()))
		f.close()
	if vignette != null:
		vignette.save_png(chemin + ".png")
	return ""


func sauver_emplacement(k: int) -> bool:
	if fer:
		message.emit("Carrière de fer : la partie n'a qu'une sauvegarde, automatique, à chaque trimestre.", false)
		return false
	var err := _sauver_fiche(fichier_emplacement(k))
	if err != "":
		message.emit(err, false)
		return false
	message.emit("Partie sauvegardée dans l'emplacement %d (%s)." % [k, world.date()], true)
	return true


static func fiche_de(chemin: String) -> Dictionary:
	if not FileAccess.file_exists(chemin):
		return {}
	var txt := FileAccess.get_file_as_string(chemin + ".fiche.json")
	var d = JSON.parse_string(txt) if txt != "" else null
	if d is Dictionary:
		return d
	return {"date": "?", "quand": Time.get_datetime_string_from_unix_time(FileAccess.get_modified_time(chemin), true)}


## 0.10a5 : copie une sauvegarde (avec sa fiche et sa vignette) dans le premier emplacement libre ; rend son numéro, 0 si
## tout est pris.
func copier_sauvegarde(chemin: String) -> int:
	attendre_ecriture()
	for k in range(1, EMPLACEMENTS + 1):
		var dst := fichier_emplacement(k)
		if FileAccess.file_exists(dst) or FileAccess.file_exists(dst + ".bak"):
			continue
		for suffixe in ["", ".fiche.json", ".png"]:
			if FileAccess.file_exists(chemin + suffixe):
				var src := FileAccess.get_file_as_bytes(chemin + suffixe)
				var f := FileAccess.open(dst + suffixe, FileAccess.WRITE)
				if f == null:
					return 0
				f.store_buffer(src)
				f.close()
		return k
	return 0


static func supprimer_sauvegarde(chemin: String) -> void:
	for suffixe in ["", ".bak", ".tmp", ".fiche.json", ".png"]:
		if FileAccess.file_exists(chemin + suffixe):
			DirAccess.remove_absolute(chemin + suffixe)


## Les sauvegardes automatiques d'une partie (dossier) : [[chemin, libellé]], les plus récentes d'abord.
static func automatiques(dossier: String) -> Array:
	var out := []
	var d := DirAccess.open(dossier)
	if d == null:
		return out
	for f in d.get_files():
		if f.ends_with(".json") and not f.ends_with(".fiche.json"):
			out.append(dossier + "/" + f)
	out.sort_custom(func(a, b): return FileAccess.get_modified_time(a) > FileAccess.get_modified_time(b))
	return out


static func parties() -> Array:
	var out := []
	var d := DirAccess.open("user://parties")
	if d == null:
		return out
	for x in d.get_directories():
		out.append("user://parties/" + x)
	out.sort_custom(func(a, b): return _dernier(a) > _dernier(b))
	return out


static func _dernier(dossier: String) -> int:
	var t := 0
	for f in automatiques(dossier):
		t = maxi(t, FileAccess.get_modified_time(f))
	return t


func sauver() -> bool:
	if fer:
		message.emit("Carrière de fer : la partie n'a qu'une sauvegarde, automatique, à chaque trimestre.", false)
		return false
	var err := _sauver_dans(FICHIER)
	if err != "":
		message.emit(err, false)
		return false
	message.emit("Partie sauvegardée (%s)." % world.date(), true)
	return true


## Sauvegarde automatique, sans rien dire : à chaque trimestre joué, et quand l'appli passe en arrière-plan ou que la
## tablette demande « retour ». Dans un fichier à part : « Sauver » et « Charger » gardent la sauvegarde du joueur.
## 0.10a18 : « en_fond » (le trimestre joué) : le texte est préparé une seule fois, ici, puis les fichiers sont
## écrits par une tâche de fond ; tout ce qui lit ou écrit une sauvegarde attend d'abord qu'elle ait fini.
func sauver_auto(en_fond := false) -> bool:
	if world == null or joueur == null or not fondee():
		return false
	attendre_ecriture()
	Profil.noter(self)   # 0.10a8 : le musée automobile, commun à toutes les parties
	if finie():          # faillite ou fin de période : jamais par-dessus le dernier état encore jouable
		return _sauver_fiche(dossier_partie() + "/fin.json") == ""
	# les quatre derniers trimestres de cette partie, et le début de chaque décennie (gardé pour toujours)
	var chemins := []
	if not fer:
		chemins.append(dossier_partie() + "/trimestre_%d.json" % (world.t % 4))
	# 0.10a4 : la première automatique de chaque décennie (la partie commence avant la première, au premier trimestre)
	var decennie := D.START_YEAR + (world.t / 40) * 10
	if not fer and not FileAccess.file_exists(dossier_partie() + "/decennie_%d.json" % decennie):
		chemins.append(dossier_partie() + "/decennie_%d.json" % decennie)
	chemins.append(FICHIER_AUTO)
	var texte := SV.texte(world, _extra())
	var fiche := JSON.stringify(_fiche())
	var png := vignette.save_png_to_buffer() if vignette != null else PackedByteArray()
	if en_fond:
		_ecriture = WorkerThreadPool.add_task(_ecrire_fiches.bind(texte, fiche, png, chemins), false, "sauvegarde automatique")
		return true
	return _ecrire_fiches(texte, fiche, png, chemins) == ""


var _ecriture := -1                  # tâche d'écriture de sauvegarde en cours (WorkerThreadPool), -1 sinon


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST or what == NOTIFICATION_PREDELETE or what == NOTIFICATION_APPLICATION_PAUSED \
			or what == NOTIFICATION_WM_GO_BACK_REQUEST:
		attendre_ecriture()           # la sauvegarde du dernier trimestre est sur le disque avant qu'on parte


## Attend la fin d'une sauvegarde automatique écrite en tâche de fond.
func attendre_ecriture() -> void:
	if _ecriture >= 0:
		WorkerThreadPool.wait_for_task_completion(_ecriture)
		_ecriture = -1


## Écrit une sauvegarde, sa fiche et sa vignette dans chaque fichier. Ne touche ni au monde ni à la scène.
func _ecrire_fiches(texte: String, fiche: String, png: PackedByteArray, chemins: Array) -> String:
	var err := ""
	for chemin: String in chemins:
		DirAccess.make_dir_recursive_absolute(chemin.get_base_dir())
		var e := SV.ecrire(texte, chemin)
		if e != "":
			err = e
			continue
		var f := FileAccess.open(chemin + ".fiche.json", FileAccess.WRITE)
		if f != null:
			f.store_string(fiche)
			f.close()
		if not png.is_empty():
			var fp := FileAccess.open(chemin + ".png", FileAccess.WRITE)
			if fp != null:
				fp.store_buffer(png)
				fp.close()
	return err


## La sauvegarde la plus récente, celle du joueur ou l'automatique (à égalité, celle du joueur).
func fichier_recent() -> String:
	attendre_ecriture()
	var meilleur := FICHIER
	var tm := FileAccess.get_modified_time(FICHIER) if FileAccess.file_exists(FICHIER) else -1
	for k in range(2, EMPLACEMENTS + 1):
		var f := fichier_emplacement(k)
		if FileAccess.file_exists(f) and FileAccess.get_modified_time(f) > tm:
			meilleur = f
			tm = FileAccess.get_modified_time(f)
	if FileAccess.file_exists(FICHIER_AUTO) and FileAccess.get_modified_time(FICHIER_AUTO) > tm:
		meilleur = FICHIER_AUTO
	return meilleur


## Vrai aussi quand seule la copie de secours reste : charger() sait la reprendre (0.8a13).
func sauvegarde_existe() -> bool:
	attendre_ecriture()
	return FileAccess.file_exists(FICHIER) or FileAccess.file_exists(FICHIER + ".bak") or FileAccess.file_exists(FICHIER_AUTO)


func sauvegarde_manuelle_existe() -> bool:
	return FileAccess.file_exists(FICHIER) or FileAccess.file_exists(FICHIER + ".bak")


func charger(chemin: String = FICHIER) -> bool:
	attendre_ecriture()
	var r := SV.load(chemin)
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
	E.poser_cote(world)
	historique = extra.get("historique", {})
	etude = extra.get("etude", [])
	etude_date = extra.get("etude_date", "")
	distinctions = extra.get("distinctions", {}) if extra.get("distinctions", {}) is Dictionary else {}
	parc = extra.get("parc", {})
	rapports_importants = extra.get("rapports_importants", false)
	voix = extra.get("voix", {})
	teinte = String(extra.get("teinte", "vert"))
	embleme = String(extra.get("embleme", "chouette"))
	lignes = extra.get("lignes", {}) if extra.get("lignes", {}) is Dictionary else {}
	_materiaux = {}
	guide_etape = int(extra.get("guide_etape", -1))
	lecons = bool(extra.get("lecons", false))
	lecons_vues = extra.get("lecons_vues", {}) if extra.get("lecons_vues", {}) is Dictionary else {}
	bilans = extra.get("bilans", {}) if extra.get("bilans", {}) is Dictionary else {}
	etat_bilan = extra.get("etat_bilan", {}) if extra.get("etat_bilan", {}) is Dictionary else {}
	causes = extra.get("causes", []) if extra.get("causes", []) is Array else []
	records = extra.get("records", {}) if extra.get("records", {}) is Dictionary else {}
	journaux = extra.get("journaux", []) if extra.get("journaux", []) is Array else []
	temps_jeu = float(extra.get("temps_jeu", 0.0))
	livraisons = {}
	var lv = extra.get("livraisons")
	if lv is Dictionary:
		for k in lv:                                      # 0.18a4 : les doublons « 24.0 » d'avant rejoignent « 24 »
			var cle := str(int(float(k)))
			if lv[k] is Dictionary and (not livraisons.has(cle) or int(lv[k].get("n", 0)) > int(livraisons[cle].get("n", 0))):
				livraisons[cle] = lv[k]
	salons = extra.get("salons", {}) if extra.get("salons", {}) is Dictionary else {}
	if world.chaine and joueur.stand_t < 0 and salons.get(str(D.START_YEAR + int(world.t / 4))) is Dictionary:
		joueur.stand_t = world.t                         # 0.18a4 : le stand retenu au printemps, avant que le moteur ne le note
	fer = bool(extra.get("fer", false))
	var ch = extra.get("chantiers")
	croissance_emplois = ch is Dictionary
	chantiers_debuts = []
	croissance_besoin = 0.0
	cap_vue = -1
	if ch is Dictionary:
		for x in ch.get("debuts", []):
			chantiers_debuts.append(int(x))
		croissance_besoin = float(ch.get("besoin", 0.0))
		cap_vue = int(ch.get("cap", -1))
	_migrer_lots(extra.get("lots", {}))
	for n in E.repair_lots(world):
		world.journal.append([world.date(), n])
		message.emit(n, false)
	var anciennes: bool = world.regles != "0.6" and world.regles != REGLES
	if anciennes:
		world.chron_t = -99       # la chronique (0.9e) se relit avec les nouvelles règles
		world.regles = REGLES     # les parties reprises reçoivent les offres (0.8), les coups bas (0.9), les halls (0.9b)
	if anciennes:
		for c in world.active():
			R.regler(world, c)
	else:
		R.reprendre(world)            # 0.18a4 : une partie relue continue exactement comme si on ne l'avait pas quittée
	vus = extra["vus"] if extra.get("vus") is Dictionary else {}
	var df = extra.get("defi", ["", "", 0])
	defi = String(df[0]) if df is Array and df.size() == 3 and not Defis.un(String(df[0])).is_empty() else ""
	defi_fait = String(df[1]) if defi != "" else ""
	defi_acquis = int(df[2]) if defi != "" else 0
	difficulte = extra.get("difficulte", "difficile" if is_equal_approx(joueur.cost_mult, 1.0) else "normal")
	if world.regles_010() and D.DIFFICULTES.has(difficulte):          # règles 0.10 : délai de faillite selon la difficulté
		joueur.delai_faillite = int(D.DIFFICULTES[difficulte].get("delai_faillite", 4))
	dernier_rapport = {}
	if not _silence:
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
	if c.over_limit >= 1 and not c.bankrupt:
		var delai: int = c.delai_faillite if world.regles_010() else 4
		out.append(["[b][color=#a33a2a]Dette au-delà de la ligne de crédit[/color][/b] depuis %d trimestre%s : la faillite tombe au %s." % [c.over_limit,
				"s" if c.over_limit > 1 else "", {1: "premier", 2: "deuxième", 3: "troisième", 4: "quatrième", 8: "huitième"}.get(delai, "%de" % delai)], -1, "crise"])
	var cf := Cf.du_moment(world, c)
	if not cf.is_empty():
		out.append(["[b][color=#a33a2a]%s[/color][/b] — une grande décision à prendre avant la fin du trimestre." % cf["titre"], -1, "carrefour"])
	if salon_ouvert():
		out.append(["[b]Salon de l'automobile[/b] — octobre, %s : %s" % ["porte de Versailles" if world.t >= 48 else "au Grand Palais", "votre stand vous attend." if a_un_stand() else
				"Montclair et Adler y exposent leurs nouveautés ; vous n'avez pas de stand cette année."], -1, "salon"])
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


## Décision permanente (outillage, savoir-faire, essai de presse), au plein tarif. Entre au journal comme une réponse.
func decider(kind: String, arg = null) -> Dictionary:
	var ordre := {"cmd": "decide", "kind": kind}
	if arg != null:
		ordre["arg"] = arg
	var r := commande(ordre)
	if r.get("ok", false):
		world.journal.append([world.date(), r["message"]])
	return r


## Coup bas contre un concurrent (règles 0.9) ; entre au journal.
func coup(kind: String, cible: T.Company) -> Dictionary:
	var r := commande({"cmd": "coup", "kind": kind, "target": cible.name}, false)
	if r.get("ok", false):
		world.journal.append([world.date(), _sans_balises(r["message"])])
		change.emit()
	else:
		message.emit(r.get("message", ""), false)
	return r


func _sans_balises(t: String) -> String:
	return t.replace("[b]", "").replace("[/b]", "")


## L'occasion en attente d'un personnage pour ce genre de décision (moins chère que la décision permanente), ou {}.
func occasion(type: String, arg = null) -> Dictionary:
	for o in O.pendantes(world, joueur):
		if o["type"] != type:
			continue
		if type == "transfert" and o.get("tech") != arg:
			continue
		if type == "essai" and o.get("modele") != arg:
			continue
		return o
	return {}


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
	return world.market.get(dkey, {}).get("n", world.acheteurs(D.DISTRICT[dkey]) * world.demand)


# ----------------------------------------------------------------------------- terrains de concession
## Terrains de concession d'un quartier, meilleure valeur d'abord ; 0.18a1 : ceux de la ville où l'on joue, et les îlots
## rachetés puis rasés.
func terrains_concession(q: String) -> Array:
	var ids: Array = D.LOTS_IN.get(q, []).duplicate()
	if world != null:
		for id in world.rases:
			if D.LOTS.has(id) and D.LOTS[id].district == q:
				ids.append(id)
	return ids.map(func(id): return D.LOTS[id].fiche)


## 0.16a4 : l'adresse d'une concession en trois mots. Le tableau disait « valeur 1,37 », un coefficient du moteur.
func adresse(id: String) -> String:
	if not D.LOTS.has(id):
		return ""
	var t: Dictionary = D.LOTS[id].fiche
	if t.get("face_mairie", false):
		return "face à la mairie"
	if t.get("face_mer", false):
		return "face à la mer"
	if t.get("sur_route", false):
		return "sur une route principale"
	return "à un carrefour" if t.get("angle", false) else "dans une rue du quartier"


## 0.18a1 : la ville où l'on joue, par son nom.
func nom_ville(cle: String = "?") -> String:
	var k: String = world.ville if cle == "?" and world != null else cle.trim_prefix("?")
	return String(D.VILLES.get(k if k != "" else "officielle", {}).get("nom", "La ville"))


## 0.18a1 : ce qui distingue une ville de la réserve : les quartiers qui ont nettement plus, ou moins, d'îlots que dans la ville
## d'origine. Leurs acheteurs suivent.
const PAYSAGES := {"cote": "Au bord de la mer. ", "riviere": "Une rivière coupe la ville en deux, les villas sur l'autre rive. ",
		"interieur": "Loin de la mer, des champs de tous les côtés. "}
const HABITATS := {"ouvrier": "cités ouvrières", "residentiel": "pavillons", "bourgeois": "villas bourgeoises", "centre": "immeubles du centre",
		"industriel": "ateliers et entrepôts", "touristique": "villas de villégiature"}

func phrase_ville(cle: String) -> String:
	if cle == "" or cle == "officielle":
		return "Celle de toutes les parties jusqu'ici, et celle des défis."
	var parts: Dictionary = D.VILLES.get(cle, {}).get("parts", {})
	var plus := []
	var moins := []
	for q in parts:
		var x := float(parts[q]) - 1.0
		if x >= 0.05:
			plus.append([x, "%s (+%d %%)" % [HABITATS[q], int(round(100.0 * x))]])
		elif x <= -0.05:
			moins.append([-x, "%s (−%d %%)" % [HABITATS[q], int(round(-100.0 * x))]])
	for l in [plus, moins]:
		l.sort_custom(func(a, b): return a[0] > b[0])
	var out := ""
	var lieu: String = PAYSAGES.get(D.paysage(cle), "")
	if not plus.is_empty():
		out = "Plus " + " et ".join(plus.slice(0, 2).map(func(x): return _de(x[1])))
	if not moins.is_empty():
		out += (" ; moins " if out != "" else "Moins ") + " et ".join(moins.slice(0, 2).map(func(x): return _de(x[1])))
	return lieu + (out if out != "" else "Autant de maisons de chaque sorte que dans la ville d'origine, mais ailleurs") + "."


static func _de(x: String) -> String:
	return ("d'" if x.left(1) in "aeiouéi" else "de ") + x


## 0.18a1 : une ville de la réserve au hasard, jamais celle qu'on vient d'avoir.
func tirer_ville(sauf: String = "", paysage: String = "") -> String:
	var l: Array = villes(paysage).filter(func(k): return k != sauf)
	return l[randi() % l.size()] if not l.is_empty() else ""


## 0.18a1 : les villes de la réserve d'un paysage, hors la ville d'origine.
func villes(paysage: String = "") -> Array:
	return D.VILLES.keys().filter(func(k): return k != "officielle" and (paysage == "" or D.VILLES[k]["paysage"] == paysage))


## 0.18a1 : hors de la ville d'origine, les trois terrains d'usine changent de main d'une partie à l'autre.
func terrains_des_usines() -> Dictionary:
	if world == null or world.ville == "":
		return {}
	var u := ["usine_joueur", "usine_rival", "usine_rival_2"]
	var r := RandomNumberGenerator.new()
	r.seed = hash("usines:%d" % world.seed)
	var reste := u.duplicate()
	var out := {}
	for k in u:
		out[k] = reste.pop_at(r.randi() % reste.size())
	return out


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
	var b: Dictionary = bilans.get(c.name, {})
	if int(b.get("t", -1)) == world.t:
		if b.has(q):
			return b[q]
		# ouverte depuis la clôture : elle n'a rien vendu au trimestre dernier
		return {"ventes": 0.0, "marque": float(b.get("marque", 0.0)), "quartiers": [], "nouvelle": true}
	var out := _attribution(c, q)
	out["estimation"] = true        # pas de bilan arrêté (ancienne sauvegarde) : calcul d'après le réseau d'aujourd'hui
	return out


## Ventes du dernier trimestre que le réseau de c amène à sa concession du quartier q : pour chaque quartier
## d'acheteurs, la concession de la marque qui les atteint le mieux.
func _attribution(c: T.Company, q: String) -> Dictionary:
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


## À la clôture du trimestre : ce que chaque concession a vendu, avec le réseau qui existait pendant ce trimestre.
## Ouvrir ou fermer une concession ensuite ne réécrit pas ce bilan (0.8a13).
func _clore_concessions() -> void:
	bilans = {}
	for c in world.companies:
		if c == null:
			continue
		var b := {"t": world.t, "marque": 0.0, "hors": 0.0}
		var attribue := 0.0
		for q in c.dealers:
			b[q] = _attribution(c, q)
			b["marque"] = b[q]["marque"]
			attribue += b[q]["ventes"]
			if world.reseau_actif() and c == joueur and not c.bankrupt:
				b[q]["bilan"] = R.bilan(world, c, q)     # règles 0.9b : ventes par modèle, marge et résultat de la concession
		b["hors"] = maxf(0.0, float(b["marque"]) - attribue)     # acheteurs venus sans concession de proximité
		bilans[c.name] = b


## Ventes au détail que personne n'amène à une concession de proximité (acheteurs des quartiers hors de portée).
func ventes_hors_reseau(c: T.Company) -> float:
	var b: Dictionary = bilans.get(c.name, {})
	return float(b.get("hors", 0.0)) if int(b.get("t", -1)) == world.t else 0.0


## Marge d'une voiture vendue en concession au dernier trimestre (les flottes ne comptent pas) : prix moins coût
## de fabrication, commission de vente et garantie.
func marge_detail(c: T.Company) -> float:
	var n: float = float(c.last.get("units", 0))
	if n <= 0.0:
		return 0.0
	return ((c.last.get("revenue", 0.0) - c.last.get("fleet_rev", 0.0) - c.last.get("export_rev", 0.0)) - (c.last.get("cogs", 0.0) - c.last.get("fleet_cogs", 0.0) - c.last.get("export_cogs", 0.0))
			- c.last.get("sales", 0.0) - (c.last.get("warranty", 0.0) - c.last.get("fleet_warranty", 0.0) - c.last.get("export_warranty", 0.0))) / n


## Programmes de recherche qui deviennent possibles ce trimestre (on peut s'y mettre un an avant l'année de la
## technologie) et que le joueur ne maîtrise pas : le bureau d'études le signale.
func nouveaux_programmes() -> Array:
	var out := []
	if world == null or joueur == null or world.t % 4 != 0 or world.t == 0:
		return out
	for tech in D.TECHS:
		if world.an_tech(tech.key) == world.year() + 1 and not joueur.techs.has(tech.key):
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


# ----------------------------------------------------------------------------- Salon de l'automobile (0.10a13)
## Le Salon ouvre en octobre : on le visite pendant le dernier trimestre de l'année.
func salon_ouvert() -> bool:
	return world != null and fondee() and not finie() and world.t % 4 == 3


## Le joueur a-t-il pris un grand stand cette année (offre « Salon » acceptée) ?
func a_un_stand() -> bool:
	return world != null and (salons.has(str(D.START_YEAR + int(world.t / 4))) or (joueur != null and joueur.stand_t >= 0 and joueur.stand_t / 4 == world.t / 4))

