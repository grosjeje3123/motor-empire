# Carte de la ville : la ville officielle (ville/cartes/officielle.json) dessinée par ville/ville.gd,
# avec par-dessus ce qui vient de la partie : concessions, usines, circulation, noms et sélection.
# Unités du monde : pixels des dessins d'îlots (un îlot fait ville.L = 685 de large).
extends Control

const D = preload("res://moteur/D.gd")
const P = preload("res://jeu/personnages.gd")
const T = preload("res://moteur/types.gd")
const S = preload("res://jeu/style.gd")
const Ville = preload("res://ville/ville.gd")
const Moteur = preload("res://moteur/moteur.gd")
const Us = preload("res://moteur/usine.gd")
const Epoque = preload("res://jeu/epoque.gd")

signal quartier_choisi(key: String)
signal usine_choisie(usage: String)
signal lot_choisi(id: String)
signal vide_choisi
signal interlocuteur_choisi(id: String)
signal evenement_en_ville(quoi: String)     # 0.16a3 : « tour » ou « meeting » commence, « » : c'est fini
signal voiture_choisie(fiche: String)       # 0.10a5 : une voiture qu'on touche dans la rue (marque, modèle, année)     # 0.10a3 : bâtiment d'un interlocuteur (agence, cabinet, journal, mairie...)

const ZOOM_MIN := 0.025
const ZOOM_MAX := 1.1
## Voitures en circulation, au plus : par quartier (le centre est plus animé ; un petit quartier en reçoit moins :
## « par_rue » voitures par rue) et dans toute la ville.
## (réglables : tests/diag_circulation.gd les fait varier pour mesurer les bouchons)
var densite := {"base": 10, "racine": 1.3, "centre": 50, "quartier": 36, "par_rue": 0.75}
const AUTOS_MAXI := 280
const VITESSE := 0.32               # voitures : côtés d'îlot par seconde

var monde := Node2D.new()
var ville: Ville
var calque := _Calque.new()
var _points := _Points.new()         # 0.11a4 : les voitures vues de loin ont leur propre calque, sous les étiquettes
var rendu                            # 0.11a4 : le rendu de la ville (jeu/rendu_ville.gd), à comparer dans les options
var _passage                         # jeu/passage_niveau.gd
var colonne := Rect2()              # 0.11a6 : la colonne de gauche de l'interface, en coordonnées de la carte (vide : repliée)
var allure := 1.0                    # 0.11a5 : vitesse des animations de la ville (0 : tout s'arrête) ; réglée par principal.gd
var zoom := 0.1
## 0.12a1 : la lecture de la carte — « ville » (les noms seulement), « commerce » (vos ventes par quartier, vos
## concessions, les terrains à vendre), « industrie » (les usines), « concurrence » (les parts de chacun, qui tient quoi).
## Seul le calque des étiquettes en dépend : la ville dessinée ne change pas.
var lecture := "ville"
var survol := ""                   # quartier, usage d'usine ("usine_joueur"...), "lot:<id>" ou ""
var choix := ""                    # quartier sélectionné
var lot_choix := ""                # terrain sélectionné
var surlignes: Array = []          # quartiers mis en évidence (fondation)
var montrer_circulation := true
var _concessions := {}             # id du terrain -> Sprite2D
var _tex := {}
var _images := {}                  # texture -> Image, pour savoir si le pointeur touche un dessin
var _bords := {}                   # quartier -> [[a, b], ...] segments du contour, repère du plan
var _rues := {}                    # quartier -> voies qui le bordent
var _voies_par_noeud := {}         # Vector2i -> voies qui en partent
var _autos := {}                   # quartier -> [{sprite, chemin, t, longueur}]
var _attente := {}
var _rural_prevu: Array = []       # 0.16a1 : la prochaine voiture de campagne, le temps que sa planche soit lue
var _ruraux: Array = []            # voitures sur les routes de campagne redessinées
var _attente_rurale := 1.0
var _glisse := false
var _depart_glisse := Vector2.ZERO
var _doigts := {}                 # écran tactile : index du doigt -> position (pincer pour zoomer)
var _rng := RandomNumberGenerator.new()
var _garees: Array = []             # voitures garées sur les parkings de la ville
var _circulation                    # jeu/circulation.gd : trajets, virages, priorités
var _pietons                        # jeu/pietons.gd : promeneurs sur les trottoirs
var _mobilier                       # jeu/mobilier.gd : réverbères, bancs, boîtes aux lettres…
var meteo                           # jeu/meteo.gd : pluie et neige, par-dessus la ville
var _sol_saison                     # jeu/saisons.gd : neige qui tient, flaques
var _large                          # jeu/large.gd : bateaux au large, avion de tourisme
var _plage                          # jeu/plage.gd : serviettes, parasols et baigneurs, l'été
var saison := ""                    # saison montrée : "", "hiver", "printemps", "ete", "automne"
var decors: Array = []              # décors de la chronique montrés (règles 0.9e)
var _chronique                      # jeu/chronique.gd : guirlandes, piquets de grève, course cycliste
var _publicite                      # jeu/publicite.gd : affiches et portes ouvertes des campagnes du joueur
var _tracteurs                      # jeu/tracteurs.gd : labours et moissons dans les champs
var _greve                          # jeu/greve.gd : le piquet de grève devant l'usine du joueur (0.10a10)
var _fumees                         # jeu/fumees.gd : la fumée des cheminées d'usine, à la mesure de la production (0.10a6)
var _essais: Array = []             # 0.10a12 : voitures d'essai au circuit [{sp, trace, cumul, longueur, s, v, vc, decal}]
var _essais_cle := ""
var _incidents                      # jeu/incidents_circuit.gd : fumée des pannes, poussière des tête-à-queue
var _coups                          # jeu/coups_ville.gd : usine sabotée en feu, espion devant le circuit
var _croissance                     # jeu/croissance.gd : la ville s'étend sur la campagne, un an de chantier par îlot
var _antennes                       # jeu/antennes.gd : les antennes de télévision gagnent les toits (0.13a1)
var _an_film := -1                  # l'année que montre le film de la ville (-1 : pas de film)
var _usines_ville                   # jeu/usines_ville.gd : les autres usines et les voitures neuves dans les cours (0.15a5)
var _pannes                         # jeu/pannes.gd : la queue des voitures en panne (0.18a3)
var _chantiers                      # jeu/chantiers.gd : concessions qui ouvrent, usines qui s'agrandissent
var tour                             # jeu/tour.gd : le Tour traverse la ville
var meeting                          # jeu/meeting.gd : le meeting aérien de la fin de l'été
var suivre := false                  # la vue accompagne la course, jusqu'à ce que le joueur bouge la carte
var _calendrier                     # jeu/calendrier.gd : 14 Juillet, Noël, carnaval, braderie, muguet
var _train                          # jeu/train.gd : le train de la gare
var _economie := false              # mode économie appliqué
var _vieillir                       # jeu/vieillir.gd : les commerces qui refont leur devanture (0.14a3)
var _nuages                         # jeu/nuages.gd : les ombres des nuages, par beau temps (0.14a2)
var _ombres_on := true              # réglage « Ombres » appliqué
var _soleil_vu := "?"               # saison pour laquelle le soleil est réglé
var _force_ombres := 0.42           # opacité montrée des ombres portées : elle suit le temps qu'il fait, en fondu
var _pub_t := 0.0
var _trafic := 1.0                  # part de la circulation qui roule (essence rationnée : 0,4)
var _fondu_saison: Tween
## Un trimestre, une saison : lumière de la ville, météo, réverbères. T1 hiver, T2 printemps, T3 été, T4 automne.
const SAISONS := ["hiver", "printemps", "ete", "automne"]
const NOMS_SAISONS := {"hiver": "Hiver", "printemps": "Printemps", "ete": "Été", "automne": "Automne"}
const LUMIERES := {"": Color(1, 1, 1), "printemps": Color(1, 1, 1), "ete": Color(1.08, 1.05, 0.97),
		"automne": Color(0.83, 0.84, 0.88), "hiver": Color(0.84, 0.88, 0.98)}
const METEOS := {"automne": "pluie", "hiver": "neige"}
var _essai_3d := OS.get_cmdline_user_args().has("--berlines")
var fondation := false             # fondation : tous les terrains libres sont montrés
var lots_fondation: Array = []     # terrains choisis à la fondation
var _batie_pour := ""               # 0.18a1 : la ville que montre cette carte
var rachat := ""                    # 0.18a1 : le quartier où l'on cherche un îlot de maisons à racheter ("" : aucun)
var _liseres: Node2D               # liseré à la couleur de la marque autour des concessions et des usines
var _drapeaux: Node2D              # drapeaux des usines
var _cle_marques := ""
const SEUIL_POINTS := 0.2          # en dessous de ce zoom, chaque voiture en circulation est doublée d'un point de couleur
var _utilisateur := false          # le joueur a déplacé ou zoomé la carte : on ne recadre plus


func _ready() -> void:
	add_to_group("carte")
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_rng.seed = 1950
	add_child(monde)
	ville = Ville.new()
	ville.demo = false
	monde.add_child(ville)
	_batie_pour = Jeu.world.ville if Jeu.en_cours() else ""
	var pb: Array = ville.charger(D.fichier_ville(Jeu.world.ville if Jeu.en_cours() else ""), Jeu.terrains_des_usines())
	if not pb.is_empty():
		push_error("Carte illisible : %s" % ", ".join(pb))
	_preparer()
	_circulation = preload("res://jeu/circulation.gd").new(_voies_par_noeud, _rues)
	_sorties()
	var lieux: Array = []
	for am in ville.amenagements:
		if am[0] == "parvis":
			lieux.append(am[1])
	for cc in ville.decors:
		if ville.decors[cc] == "place":
			lieux.append(Rect2(Ville.bloc_u(cc.x) + 0.05, Ville.bloc_v(cc.y) + 0.05, 0.9, 0.65))
	for d in ville.digues:
		lieux.append(d)
	_pietons = preload("res://jeu/pietons.gd").new(_rues, ville.objets, lieux, ville.obstacles)
	_pietons.circulation = _circulation
	_circulation.ombre = ville.ombre_au_plan           # 0.14a2 : voitures et passants s'assombrissent à l'ombre
	_pietons.ombre = ville.ombre_au_plan
	ville.ombres_cuites.connect(_ombrer_garees)
	_circulation.passants = _pietons._engages
	_mobilier = preload("res://jeu/mobilier.gd").new(ville)
	_mobilier.regler(zoom)
	_sol_saison = preload("res://jeu/saisons.gd").new(ville)
	_large = preload("res://jeu/large.gd").new(ville)
	_plage = preload("res://jeu/plage.gd").new(ville)
	_chronique = preload("res://jeu/chronique.gd").new(ville, _rues, _pietons.textures)
	_chronique.pietons = _pietons                 # 0.17a1
	_chronique.circulation = _circulation
	_publicite = preload("res://jeu/publicite.gd").new(ville, _rues)
	_tracteurs = preload("res://jeu/tracteurs.gd").new(ville)
	_croissance = preload("res://jeu/croissance.gd").new(ville)
	_croissance.tracteurs = _tracteurs
	_chantiers = preload("res://jeu/chantiers.gd").new(ville, _croissance)
	_croissance.chantiers = _chantiers
	_pannes = preload("res://jeu/pannes.gd").new()
	_antennes = preload("res://jeu/antennes.gd").new(ville)
	_calendrier = preload("res://jeu/calendrier.gd").new(ville, _rues, _pietons.textures)
	tour = preload("res://jeu/tour.gd").new(ville, _circulation, _pietons.textures)
	meeting = preload("res://jeu/meeting.gd").new()
	meeting.visible = false
	ville.add_child(meeting)                 # après les objets : au-dessus de tout
	_train = preload("res://jeu/train.gd").new(ville)
	_passage = preload("res://jeu/passage_niveau.gd").new(ville, _train)
	_circulation.passage = _passage
	_fumees = preload("res://jeu/fumees.gd").new(ville)
	_greve = preload("res://jeu/greve.gd").new(ville)
	meteo = preload("res://jeu/meteo.gd").new()
	meteo.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(meteo)
	_points.carte = self
	_points.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_points.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_points)
	calque.carte = self
	calque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	calque.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(calque)
	resized.connect(_sur_redimension)
	visibility_changed.connect(func(): if is_visible_in_tree(): _sur_redimension())
	Jeu.change.connect(rafraichir)
	rafraichir()
	rendu = preload("res://jeu/rendu_ville.gd").new(self)
	rendu.regler(Sons.rendu, Sons.finesse)
	_premier_cadrage()


## 0.10a23 : une carte refaite en cours de partie (partie rechargée, dépense annulée) naît à sa taille définitive et
## ne reçoit donc aucun « resized » : elle restait au zoom minimal, sans bâtiments. On la cadre une fois posée.
func _premier_cadrage() -> void:
	for i in 3:
		await get_tree().process_frame
		if not is_inside_tree():
			return
	_sur_redimension()


func _sur_redimension() -> void:
	if not _utilisateur and size.x > 50 and size.y > 50:
		ajuster()
	calque.queue_redraw()


## Routes par lesquelles on entre en ville et on en sort : chaque route de campagne aboutit à un carrefour de la
## ville. Les voitures qui partent la prennent jusqu'au bord de la carte ; d'autres arrivent par elle.
func _sorties() -> void:
	for trace: PackedVector2Array in ville.routes_rurales:
		var bout: Vector2 = trace[-1]
		var proche := Vector2i(-99, -99)
		var dmin := 0.6
		for n: Vector2i in _voies_par_noeud:
			var d: float = Ville.noeud(n).distance_to(bout)
			if d >= dmin:
				continue
			for o in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
				if _circulation.a_voie(n, n + o):
					dmin = d
					proche = n
					break
		if proche == Vector2i(-99, -99):
			continue
		var q := ""
		for k in _rues:
			for v in _rues[k]:
				if v["a"] == proche or v["b"] == proche:
					q = k
		_circulation.sorties.append({"noeud": proche, "trace": trace, "q": q})
	_circulation.sortie_atteinte = _quitter_la_ville


## Une voiture de la ville arrive à une sortie : elle continue sur la route jusqu'au bord de la carte.
func _quitter_la_ville(a: Dictionary, k: int) -> void:
	var trace: PackedVector2Array = _circulation.sorties[k]["trace"].duplicate()
	trace.reverse()                    # de la ville vers le bord
	var longueur := 0.0
	for i in range(1, trace.size()):
		longueur += trace[i].distance_to(trace[i - 1])
	var dir := (trace[1] - trace[0]).normalized()
	var depart := trace[0] + Vector2(-dir.y, dir.x) * 0.04
	_ruraux.append({"sprite": a["sp"], "trace": trace, "s": 0.0, "longueur": longueur, "plein": true, "decal": a["p"] - depart})


## Tire un véhicule dans une flotte, au prorata des poids : [chemin de texture, couleur de la marque ou null].
func _tirer(flotte: Array) -> Array:
	var poids := 0.0
	for f in flotte:
		poids += f[1]
	var r := _rng.randf() * poids
	for f in flotte:
		r -= f[1]
		if r <= 0:
			return [f[0], f[2], f[4] if f.size() > 4 else null]
	return [flotte[0][0], flotte[0][2], flotte[0][4] if flotte[0].size() > 4 else null]


# ----------------------------------------------------------------------------- préparation
## Contours des quartiers et rues de chacun, calculés une fois depuis la carte.
func _preparer() -> void:
	for q in Ville.QUARTIERS:
		_bords[q] = []
		_rues[q] = []
		_autos[q] = []
		_attente[q] = _rng.randf_range(0.0, 1.5)
	for c in ville.urbain:
		var q: String = ville.urbain[c]["quartier"]
		var x0 := Ville.bloc_u(c.x) - Ville.TROT
		var y0 := Ville.bloc_v(c.y) - Ville.TROT
		var x1 := Ville.bloc_u(c.x) + 1.0 + Ville.TROT
		var y1 := Ville.bloc_v(c.y) + 1.0 + Ville.TROT
		for cote in [[Vector2i(-1, 0), Vector2(x0, y0), Vector2(x0, y1)], [Vector2i(1, 0), Vector2(x1, y0), Vector2(x1, y1)],
				[Vector2i(0, -1), Vector2(x0, y0), Vector2(x1, y0)], [Vector2i(0, 1), Vector2(x0, y1), Vector2(x1, y1)]]:
			var voisin: Dictionary = ville.urbain.get(c + cote[0], {})
			if voisin.is_empty() or voisin["quartier"] != q:
				_bords[q].append([cote[1], cote[2]])
	for v in ville.voies:
		if ville.interne(v):              # sous un bâtiment de plusieurs cases : ni passants ni voitures (0.10a18)
			continue
		for n in [v["a"], v["b"]]:
			var l: Array = _voies_par_noeud.get(n, [])
			l.append(v)
			_voies_par_noeud[n] = l
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		var cotes: Array
		if a.x == b.x:
			cotes = [Vector2i(a.x - 1, mini(a.y, b.y)), Vector2i(a.x, mini(a.y, b.y))]
		else:
			cotes = [Vector2i(mini(a.x, b.x), a.y - 1), Vector2i(mini(a.x, b.x), a.y)]
		var qs := {}
		for c in cotes:
			if ville.urbain.has(c):
				qs[ville.urbain[c]["quartier"]] = true
		for q in qs:
			_rues[q].append(v)


func _texture(chemin: String) -> Texture2D:
	if not _tex.has(chemin):
		_tex[chemin] = ResourceLoader.load_threaded_get(chemin) if _demandes.has(chemin) else load(chemin)
		_demandes.erase(chemin)
	return _tex[chemin]


## 0.16a1 : la planche d'un véhicule (jusqu'à 2 048 pixels de côté) se lit en tâche de fond : lue d'un coup, elle bloquait
## l'image. Vrai quand elle est prête ; sinon la voiture sortira au tour suivant.
var _demandes := {}

func _prete(chemin: String) -> bool:
	var f := "res://assets/voitures3d/" + chemin.get_file()
	if not ResourceLoader.exists(f):
		f = chemin
	if _tex.has(f):
		return true
	if not _demandes.has(f):
		if ResourceLoader.load_threaded_request(f) == OK:
			_demandes[f] = true
			return false
		return true
	return ResourceLoader.load_threaded_get_status(f) != ResourceLoader.THREAD_LOAD_IN_PROGRESS


## 0.16a1 : une fois par an, les planches que plus personne ne montre quittent la mémoire (17 Mo pièce, avec leurs réductions).
var _menage := -1

func _liberer_textures() -> void:
	if _menage == Jeu.world.t / 4:
		return
	_menage = Jeu.world.t / 4
	for f in _tex.keys():
		if String(f).begins_with("res://assets/voitures3d/") and _tex[f] != null and _tex[f].get_reference_count() <= 1:
			_tex.erase(f)


## Modèle exposé en vitrine : le plus vendu du dernier trimestre, sinon le plus récent.
func _vedette(c: T.Company) -> T.Model:
	var best: T.Model = null
	for m in c.active_models():
		if best == null or m.last.get("sold", 0) > best.last.get("sold", 0) \
				or (m.last.get("sold", 0) == best.last.get("sold", 0) and m.launch_t > best.launch_t):
			best = m
	return best


## 0.16a2 : l'âge du dessin d'une concession. Chacune est modernisée entre 1963 et 1967, puis reconstruite entre 1971 et
## 1974, à une date qui lui est propre : la ville ne change pas d'un coup. Affaire d'image seule, le moteur n'en sait rien.
static func epoque_concession(id: String, t: int) -> int:
	var h: int = absi(hash([id, "epoque"]))
	if t >= (1971 - D.START_YEAR) * 4 + h % 14:
		return 1973
	if t >= (1963 - D.START_YEAR) * 4 + (h / 14) % 18:
		return 1965
	return 1950


## 0.16a2 : l'usine a-t-elle ses bâtiments modernes ? Dès la fin des travaux pour qui a choisi de moderniser en 1962 ;
## à partir de 1965 pour celles bâties ailleurs ; entre 1968 et 1971 pour les autres.
static func usine_moderne(c: T.Company, usage: String, t: int) -> bool:
	if c == null:
		return false
	if usage.begins_with("usine_site_"):
		return t >= (1965 - D.START_YEAR) * 4 + absi(hash([usage, "epoque"])) % 8
	if c.industrie == "moderne" and c.industrie_reste == 0:
		return true
	return t >= (1968 - D.START_YEAR) * 4 + absi(hash([usage, "epoque"])) % 14


func rafraichir() -> void:
	_points.queue_redraw()
	if not Jeu.en_cours() or Jeu.world.ville != _batie_pour:      # 0.18a1 : une partie d'une autre ville commence ; cette carte-ci s'en va
		return
	for id in ville.rases.keys():                        # 0.18a1 : les îlots rachetés et rasés
		if not Jeu.world.rases.has(id):
			ville.relever(id)
	for id in Jeu.world.rases:
		ville.raser(id)
	# concessions : une par entreprise et par quartier, sur le terrain qu'elle occupe
	var voulues := {}
	for c in Jeu.world.companies:
		if c == null or c.bankrupt:
			continue
		var ids := []
		for q in c.dealers:
			ids.append(Jeu.lot_de(c, q))
		for a in c.annexes:                              # règles 0.9g : les concessions en plus
			ids.append(a["lot"])
		for id in ids:
			if id != "":
				var m := _vedette(c)
				voulues[id] = [c, Jeu.sprite_marque(c, m.spec.body, m) if m else ""]
	for id in _concessions.keys():
		var sp: Sprite2D = _concessions[id]
		if not voulues.has(id) or sp.get_meta("cle", "") != "%s|%s|%s|%d" % [voulues[id][0].name, voulues[id][1], Jeu.teinte, epoque_concession(id, Jeu.world.t)]:
			sp.queue_free()
			_concessions.erase(id)
	for id in voulues:
		if _concessions.has(id):
			continue
		var c: T.Company = voulues[id][0]
		var chemin: String = voulues[id][1]
		var sp := ville.poser_concession(ville.parcelle(id), Jeu.couleur(c), c.name, _texture(chemin) if chemin != "" else null, epoque_concession(id, Jeu.world.t))
		sp.set_meta("epoque", epoque_concession(id, Jeu.world.t))
		sp.set_meta("cle", "%s|%s|%s|%d" % [c.name, chemin, Jeu.teinte, sp.get_meta("epoque")])
		if chemin != "" and sp.get_child_count() > 0 and Jeu.materiau_marque(c, chemin) != null:
			sp.get_child(0).material = Jeu.materiau_marque(c, chemin)      # la voiture en vitrine, à la couleur de la marque
		_concessions[id] = sp
	_marquer(voulues)
	# usines : trois stades selon la capacité ; terrain vide tant qu'il n'y a pas d'usine
	for usage in Ville.USAGES_USINE:
		var c: T.Company = Jeu.entreprise_usine(usage)
		var cap: int = c.capacity - Us.places_sites(c) if c and not c.bankrupt else 0
		var f := 0.80 if cap <= 150 else (0.90 if cap <= 300 else 1.0)
		ville.regler_usine(usage, f, cap > 0)
		ville.regler_ateliers(usage, c.ateliers if c and not c.bankrupt and cap > 0 else [])
	if _usines_ville == null:
		_usines_ville = preload("res://jeu/usines_ville.gd").new(ville, _croissance)
	_usines_ville.regler()
	for usage in usages_usine():
		ville.moderniser_usine(usage, usine_moderne(Jeu.entreprise_usine(usage), usage, Jeu.world.t))
	_chantiers.noter_concessions(_concessions)
	_garer()
	calque.queue_redraw()


## Les usages d'usine de la carte : ceux d'origine, puis les terrains où quelqu'un a bâti (0.15a5).
func usages_usine() -> Array:
	var out: Array = Ville.USAGES_USINE.duplicate()
	for cle in ville.terrains_usine:
		if Jeu.entreprise_usine("usine_site_" + cle) != null:
			out.append("usine_site_" + cle)
	return out


func parcelle_usine(usage: String) -> Dictionary:
	if usage.begins_with("usine_site_"):
		return ville.terrains_usine.get(usage.substr(11), {})
	for t in ville.parcelles:
		if t.get("usage", "") == usage:
			return t
	return {}


## Couleur des marques sur la carte : un liseré au sol autour de chaque concession et de chaque usine, et deux
## drapeaux à l'entrée des usines. Refait seulement quand les implantations changent.
func _marquer(concessions: Dictionary) -> void:
	var cle := Jeu.teinte + ";"
	var marques: Array = []            # [parcelle, couleur, est une usine]
	for id in concessions:
		var c: T.Company = concessions[id][0]
		marques.append([ville.parcelle(id), Jeu.couleur(c), false])
		cle += "%s:%s;" % [id, c.name]
	for usage in usages_usine():
		var c: T.Company = Jeu.entreprise_usine(usage)
		if c == null or c.bankrupt or c.capacity <= 0:
			continue
		var t := parcelle_usine(usage)
		if not t.is_empty():
			marques.append([t, Jeu.couleur(c), true])
			cle += "%s:%s;" % [usage, c.name]
	if cle == _cle_marques and _liseres != null:
		return
	_cle_marques = cle
	if _liseres == null:
		_liseres = Node2D.new()
		ville.add_child(_liseres)
		ville.move_child(_liseres, ville.objets.get_index())
		_drapeaux = Node2D.new()
		ville.add_child(_drapeaux)
	for n in _liseres.get_children() + _drapeaux.get_children():
		n.queue_free()
	for mq in marques:
		var a: Dictionary = mq[0]
		if a.is_empty():
			continue
		var col: Color = mq[1]
		var vif := Color(minf(1.0, col.r * 1.35), minf(1.0, col.g * 1.35), minf(1.0, col.b * 1.35))
		var u0: float = Ville.bloc_u(a["i"]) - Ville.TROT * 0.5
		var v0: float = Ville.bloc_v(a["j"]) - Ville.TROT * 0.5
		var u1: float = Ville.fin_u(a["i"], a["l"]) + Ville.TROT * 0.5
		var v1: float = Ville.fin_v(a["j"], a["h"]) + Ville.TROT * 0.5
		var l := Line2D.new()
		l.points = PackedVector2Array([Ville.ecran(u0, v0), Ville.ecran(u1, v0), Ville.ecran(u1, v1), Ville.ecran(u0, v1)])
		l.closed = true
		l.width = Ville.L * (0.04 if mq[2] else 0.035)
		l.default_color = Color(vif, 0.92)
		l.joint_mode = Line2D.LINE_JOINT_ROUND
		l.antialiased = true
		_liseres.add_child(l)
		if mq[2]:
			for coin in [Ville.ecran(u1, v0), Ville.ecran(u0, v1)]:
				_drapeaux.add_child(_drapeau(coin, vif, Ville.L * 0.34))


func _drapeau(pied: Vector2, couleur: Color, hauteur: float) -> Node2D:
	var n := Node2D.new()
	n.position = pied
	var mat := Polygon2D.new()
	var e := hauteur * 0.012
	mat.polygon = PackedVector2Array([Vector2(-e, 0), Vector2(e, 0), Vector2(e * 0.7, -hauteur), Vector2(-e * 0.7, -hauteur)])
	mat.color = Color("3d3a36")
	n.add_child(mat)
	var w := hauteur * 0.52
	var h := hauteur * 0.30
	var d := Polygon2D.new()
	d.polygon = PackedVector2Array([Vector2(0, -hauteur), Vector2(w * 0.5, -hauteur - h * 0.12), Vector2(w, -hauteur + h * 0.05),
			Vector2(w * 0.94, -hauteur + h), Vector2(w * 0.5, -hauteur + h * 0.86), Vector2(0, -hauteur + h * 1.05)])
	d.color = couleur
	n.add_child(d)
	var pli := Polygon2D.new()
	pli.polygon = PackedVector2Array([Vector2(w * 0.5, -hauteur - h * 0.12), Vector2(w, -hauteur + h * 0.05),
			Vector2(w * 0.94, -hauteur + h), Vector2(w * 0.5, -hauteur + h * 0.86)])
	pli.color = Color(0, 0, 0, 0.16)
	n.add_child(pli)
	return n


## Parkings : chaque place est occupée ou non, par une voiture tirée du parc roulant du quartier (comme la
## circulation). Plus le parc est grand, plus les parkings sont pleins ; vides avant les premières ventes.
func _garer() -> void:
	for sp in _garees:
		if is_instance_valid(sp):
			sp.queue_free()
	_garees.clear()
	var r := RandomNumberGenerator.new()
	var film: bool = _croissance != null and _croissance.tau_force >= 0.0
	r.seed = 7919 + (int(_croissance.tau_force) if film else Jeu.world.t)       # mêmes voitures garées tant que le trimestre ne change pas
	var an_g := annee_montree() if film else Epoque.annee_de(Jeu.world)       # 0.14a1 : pendant le film, l'année du film
	var av_g := avancement_film()
	var flottes := {}
	for s in ville.stationnements:
		if not ville.rases.is_empty() and ville.rases.has(ville.parcelle_au_sol(Ville.ecran(s["p"].x, s["p"].y)).get("id", "")):
			continue
		var q: String = s["q"]
		if not flottes.has(q):
			var fl := _flotte(q)
			var poids := 0.0
			for f in fl:
				poids += f[1]
			flottes[q] = [fl, poids]
		var fl: Array = flottes[q][0]
		var poids: float = flottes[q][1]
		# 0.13a1 : des voitures d'avant-guerre sur les parkings, même avant les premières ventes
		var vieille: bool = r.randf() < Epoque.valeur("garees_anciennes", an_g) or fl.is_empty() or poids <= 0.0
		var taux := clampf(0.2 + poids * av_g / 600.0, 0.2, 0.85) if not Jeu.parc.get(q, {}).is_empty() else 0.15
		if r.randf() > maxf(taux, Epoque.valeur("garees", an_g)):
			continue
		if vieille:
			var cv := _ancienne(r)
			var spv := _sprite_vehicule(cv)
			_habiller_ancienne(spv, cv, r)
			if spv.hframes > 1:
				spv.frame = (0 if s["flip"] else 4) + (8 if r.randf() < 0.5 else 0)
			else:
				spv.flip_h = s["flip"]
			spv.position = Ville.ecran(s["p"].x, s["p"].y)
			ville.objets.add_child(spv)
			_garees.append(spv)
			continue
		var t := r.randf() * poids
		var chemin: String = fl[0][0]
		var marque = fl[0][2]
		var livree_g = fl[0][4] if fl[0].size() > 4 else null
		for f in fl:
			t -= f[1]
			if t <= 0:
				chemin = f[0]
				marque = f[2]
				livree_g = f[4] if f.size() > 4 else null
				break
		var sp := _sprite_vehicule(chemin)
		_peindre(sp, chemin, marque)
		if livree_g != null:
			sp.material = Jeu.materiau_couleur(livree_g)
		elif r.randf() < 0.6:
			# 0.10a18 : sur les parkings, la plupart des voitures ont une couleur d'époque (noir, gris, beige…) : les
			# couleurs des marques restent dans les rues et les vitrines (au parking de la gare, tout était bleu Montclair)
			var teintes: Array = TEINTES_70 if "70_" in chemin.get_file() else (TEINTES_60 if "60_" in chemin.get_file() else TEINTES_EPOQUE)
			var m := _teinte_epoque(chemin, teintes[r.randi_range(0, teintes.size() - 1)])
			if m != null:
				sp.material = m
		if sp.hframes > 1:
			# garée en épi, nez vers l'allée : un des deux sens de la rangée, au hasard
			var d := (0 if s["flip"] else 4) + (8 if r.randf() < 0.5 else 0)
			sp.frame = d
		else:
			sp.flip_h = s["flip"]
		sp.position = Ville.ecran(s["p"].x, s["p"].y)
		ville.objets.add_child(sp)
		_garees.append(sp)
	if _pannes != null and Jeu.world != null and not film:
		_garees.append_array(_pannes.poser(self, Jeu.world))         # 0.18a3
	_ombrer_garees()


# ----------------------------------------------------------------------------- caméra
## Le zoom le plus lointain : la ville entière occupe encore 80 % de l'écran (0.11a4 ; 0,025 avant, quel que soit
## l'écran — cinq fois plus loin que nécessaire).
func zoom_mini() -> float:
	var r: Rect2 = ville.emprise_ville()
	if r.size.x <= 0.0 or size.x < 100.0 or size.y < 100.0:
		return ZOOM_MIN
	var libre := maxf(size.x - (colonne.end.x if colonne.size.x > 0.0 else 0.0), 200.0)
	return maxf(ZOOM_MIN, minf(libre / r.size.x, size.y / r.size.y) * 0.8)


func ajuster() -> void:
	var r: Rect2 = ville.emprise_ville()
	var marge := colonne.end.x if colonne.size.x > 0.0 else 0.0     # la ville se cadre dans ce que la colonne laisse voir
	var libre := maxf(size.x - marge, 200.0)
	zoom = clampf(minf(libre / r.size.x, size.y / r.size.y) * 0.98, ZOOM_MIN, ZOOM_MAX)
	monde.scale = Vector2.ONE * zoom
	monde.position = Vector2(marge + libre / 2.0, size.y / 2.0) - r.get_center() * zoom
	ville.regler_detail(zoom)
	calque.queue_redraw()


## Centre la vue sur un point du monde, au zoom donné.
func viser(p: Vector2, z: float) -> void:
	_utilisateur = true
	zoom = clampf(z, zoom_mini(), ZOOM_MAX)
	monde.scale = Vector2.ONE * zoom
	monde.position = size / 2 - p * zoom
	ville.regler_detail(zoom)
	calque.queue_redraw()


func viser_quartier(q: String, z: float) -> void:
	viser(ville.centre_quartier(q), z)


func vers_ecran(p: Vector2) -> Vector2:
	return monde.position + p * zoom


func vers_monde(p: Vector2) -> Vector2:
	return (p - monde.position) / zoom


## Point du plan (unités d'îlot) vers l'écran.
func plan_vers_ecran(p: Vector2) -> Vector2:
	return vers_ecran(Ville.ecran(p.x, p.y))


## 0.16a1 : la vue se déplace. Les étiquettes suivent d'un bloc ; elles ne sont redessinées que dix fois par seconde (celles
## qui passent sous la colonne de gauche ou entrent par un bord), et une dernière fois à l'arrêt.
var _calque_du := false
var _calque_t := 0.0

func glisser(d: Vector2) -> void:
	monde.position += d
	calque.position += d
	_calque_du = true


func _etiquettes(delta: float) -> void:
	_calque_t += delta
	if _calque_du and _calque_t >= 0.1:
		_calque_du = false
		_calque_t = 0.0
		calque.queue_redraw()


func _zoomer(facteur: float, autour: Vector2) -> void:
	_utilisateur = true
	var avant := vers_monde(autour)
	zoom = clampf(zoom * facteur, zoom_mini(), ZOOM_MAX)
	monde.scale = Vector2.ONE * zoom
	monde.position = autour - avant * zoom
	ville.regler_detail(zoom)
	calque.queue_redraw()


## Plus rien sous le doigt : ni survol, ni pincement en cours, ni quartier choisi (retour au menu).
func oublier_doigts() -> void:
	_doigts.clear()
	_glisse = false
	_surligner(survol, false)
	survol = ""
	tooltip_text = ""
	choix = ""
	lot_choix = ""


func _gui_input(ev: InputEvent) -> void:
	# tablette : deux doigts pincent pour zoomer (un doigt glisse et touche comme la souris)
	if ev is InputEventScreenTouch:
		if ev.pressed:
			_doigts[ev.index] = ev.position
		else:
			_doigts.erase(ev.index)
		if _doigts.size() >= 2:
			_glisse = true          # pas de clic à la fin d'un pincement
		return
	if ev is InputEventScreenDrag:
		if _doigts.size() >= 2 and _doigts.has(ev.index):
			var autres: Array = _doigts.keys().filter(func(i): return i != ev.index)
			var fixe: Vector2 = _doigts[autres[0]]
			var avant: float = fixe.distance_to(_doigts[ev.index])
			_doigts[ev.index] = ev.position
			var apres: float = fixe.distance_to(ev.position)
			if avant > 10.0:
				_zoomer(apres / avant, (fixe + ev.position) / 2.0)
			accept_event()
		elif _doigts.has(ev.index):
			_doigts[ev.index] = ev.position
		return
	if ev is InputEventMouseButton:
		if ev.button_index == MOUSE_BUTTON_WHEEL_UP and ev.pressed:
			_zoomer(1.12, ev.position)
			accept_event()
		elif ev.button_index == MOUSE_BUTTON_WHEEL_DOWN and ev.pressed:
			_zoomer(1 / 1.12, ev.position)
			accept_event()
		elif ev.button_index in [MOUSE_BUTTON_LEFT, MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE]:
			if ev.pressed:
				_depart_glisse = ev.position
				_glisse = false
			elif ev.button_index == MOUSE_BUTTON_LEFT and not _glisse:
				cliquer(ev.position)
			accept_event()
	elif ev is InputEventMagnifyGesture:
		_zoomer(ev.factor, ev.position)
	elif ev is InputEventPanGesture:
		_utilisateur = true
		glisser(-ev.delta * 12.0)
	elif ev is InputEventMouseMotion:
		if ev.button_mask != 0 and _doigts.size() >= 2:
			pass                    # le pincement s'en charge
		elif ev.button_mask != 0:
			if _glisse or ev.position.distance_to(_depart_glisse) > 6:
				_glisse = true
				suivre = false
				_utilisateur = true
				glisser(ev.relative)
		else:
			var s := _touche(ev.position)
			if s != survol:
				_surligner(survol, false)
				_surligner(s, true)
				survol = s
				calque.queue_redraw()


# ----------------------------------------------------------------------------- ce que touche le pointeur
## Bâtiment d'interlocuteur survolé : un peu plus clair, et son nom en bulle d'aide.
func _surligner(s: String, oui: bool) -> void:
	if not s.begins_with("perso:"):
		if oui:
			tooltip_text = ""
		return
	var id := s.substr(6)
	var sp: Sprite2D = ville.lieux.get(id)
	if sp == null:
		return
	if not sp.has_meta("teinte"):
		sp.set_meta("teinte", sp.modulate)
	var base: Color = sp.get_meta("teinte")
	sp.modulate = base * Color(1.14, 1.12, 1.06) if oui else base
	if oui:
		tooltip_text = "%s — %s, %s" % [P.LIEUX.get(id, ""), P.nom(id), P.fonction(id).to_lower()]


func _alpha(sp: Sprite2D, global: Vector2) -> float:
	var local: Vector2 = sp.get_global_transform().affine_inverse() * global
	var r := sp.get_rect()
	if not r.has_point(local):
		return 0.0
	if not _images.has(sp.texture):
		_images[sp.texture] = sp.texture.get_image()
	var img: Image = _images[sp.texture]
	var t := local - r.position
	if sp.flip_h:
		t.x = r.size.x - 1.0 - t.x
	var px := Vector2i(clampi(int(t.x), 0, img.get_width() - 1), clampi(int(t.y), 0, img.get_height() - 1))
	return img.get_pixelv(px).a


## Ce qui se trouve sous le pointeur : clé de quartier, usage d'usine (« usine_joueur »...), « lot:<id> » ou "".
func _touche(p: Vector2) -> String:
	var g := monde.get_global_transform() * vers_monde(p)
	# d'abord les dessins (du plus proche au plus lointain), puis le sol
	var dessins: Array = []
	for n in ville.objets.get_children():
		if n is Sprite2D and n.has_meta("parcelle"):
			dessins.append(n)
	dessins.sort_custom(func(a, b): return a.position.y > b.position.y)
	var parcelle := {}
	for sp in dessins:
		if _alpha(sp, g) > 0.5:
			if sp.has_meta("interlocuteur") and Jeu.fondee() and not Jeu.finie():
				return "perso:" + String(sp.get_meta("interlocuteur"))
			parcelle = ville.parcelle(sp.get_meta("parcelle"))
			break
	if parcelle.is_empty():
		parcelle = ville.parcelle_au_sol(vers_monde(p))
	if parcelle.is_empty():
		return ""
	var usage: String = parcelle.get("usage", "")
	if usage in Ville.USAGES_USINE:
		return usage if Jeu.en_cours() and Jeu.entreprise_usine(usage) != null else parcelle["quartier"]
	if usage.begins_with("usine_site_"):
		return usage if Jeu.en_cours() and Jeu.world.chaine and Jeu.fondee() else parcelle["quartier"]
	if usage == "concession" and Jeu.en_cours():
		return "lot:" + parcelle["id"]       # terrain à vendre ou concession : dans les deux cas, sa fiche
	# 0.18a1 : un îlot rasé est un terrain ; un îlot bâti se choisit quand on cherche où en racheter un
	if usage == "" and Jeu.en_cours() and (Jeu.world.rases.has(parcelle["id"]) or (rachat == parcelle["quartier"] and Moteur.rachetables(Jeu.world, rachat).has(parcelle["id"]))):
		return "lot:" + parcelle["id"]
	return parcelle["quartier"]


func cliquer(p: Vector2) -> void:
	# 0.10a5 : une voiture de marque sous le doigt (assez près pour être visée) dit ce qu'elle est
	if zoom >= 0.25:
		var m := vers_monde(p)
		var proche = null
		var dmin := Ville.L * 0.05
		for a in _circulation.autos:
			if not is_instance_valid(a["sp"]):
				continue
			var sp: Sprite2D = a["sp"]
			if sp.has_meta("fiche") and String(sp.get_meta("fiche")) != "":
				var d := (sp.position + Vector2(0, -Ville.L * 0.02)).distance_to(m)
				if d < dmin:
					dmin = d
					proche = sp
		var reperes: Array = _essais.map(func(x): return x["sp"]) + (_coups.fiches() if _coups != null else [])
		for sp in reperes:
			if is_instance_valid(sp):
				var d: float = (sp.position + Vector2(0, -Ville.L * 0.02)).distance_to(m)
				if d < dmin:
					dmin = d
					proche = sp
		if proche != null:
			voiture_choisie.emit(String(proche.get_meta("fiche")))
			return
	var s := _touche(p)
	lot_choix = ""
	if not s.begins_with("lot:") and s != rachat:
		rachat = ""
	if s.begins_with("perso:"):
		interlocuteur_choisi.emit(s.substr(6))
	elif s.begins_with("usine_"):
		choix = ""
		usine_choisie.emit(s)
	elif s.begins_with("lot:"):
		lot_choix = s.substr(4)
		choix = ville.parcelle(lot_choix)["quartier"]
		lot_choisi.emit(lot_choix)
	elif s != "":
		choix = s
		quartier_choisi.emit(s)
	else:
		choix = ""
		vide_choisi.emit()
	calque.queue_redraw()


# ----------------------------------------------------------------------------- ombres (0.14a2)
## Le soleil de chaque saison : longueur de l'ombre pour une hauteur de 1, opacité, teinte, opacité des ombres de
## nuages. Le soleil du Nord à midi : haut en été (l'ombre fait 0,6 fois la hauteur), plus bas au printemps (1) et
## en automne (1,2), rasant en hiver (1,6 ; le vrai, à Lille, donnerait plus de 3 : les rues seraient noires). Sous
## la pluie et la neige le ciel est couvert : l'ombre pâlit sans disparaître (la ville garde son relief) et les
## nuages ne se détachent plus ; en hiver elle est bleue sur la neige.
const SOLEILS := {
	"": [0.95, 0.44, Color(0.06, 0.07, 0.13), 0.14],
	"printemps": [1.0, 0.44, Color(0.06, 0.07, 0.13), 0.16],
	"ete": [0.6, 0.50, Color(0.07, 0.06, 0.11), 0.18],
	"automne": [1.2, 0.22, Color(0.07, 0.08, 0.12), 0.0],
	"hiver": [1.6, 0.28, Color(0.10, 0.17, 0.36), 0.0],
}


## Règle le soleil sur la saison montrée et fait suivre l'opacité des ombres, en fondu ; applique le réglage « Ombres ».
func _soleil(delta: float) -> void:
	if _nuages == null:
		_nuages = preload("res://jeu/nuages.gd").new()
		ville.add_child(_nuages)
		_nuages.couvrir(ville.emprise().grow(400.0))
	var d: Array = SOLEILS.get(saison, SOLEILS[""])
	if Sons.ombres != _ombres_on or _soleil_vu == "?":
		_ombres_on = Sons.ombres
		ville.montrer_ombres_portees(_ombres_on)
		if _soleil_vu == "?":
			_force_ombres = d[1]
		_soleil_vu = "??"
	if saison != _soleil_vu:
		_soleil_vu = saison
		ville.regler_soleil(d[0], _force_ombres, d[2])
	if _force_ombres != d[1]:
		_force_ombres = move_toward(_force_ombres, d[1], delta * 0.05)
		ville.regler_soleil(d[0], _force_ombres, d[2])
	ville.intervalle_ombres = 1.2 if _croissance != null and _croissance.tau_force >= 0.0 else 0.0     # le film de la ville
	_nuages.allure = allure
	_nuages.regler(d[3] if _ombres_on and not Sons.economie else 0.0)
	_nuages.avancer(delta)


## Les voitures garées prennent l'ombre de l'endroit où elles sont (à chaque cuisson des ombres, et quand on les gare).
func _ombrer_garees() -> void:
	for sp in _garees:
		if is_instance_valid(sp):
			var c: float = 1.0 - 0.27 * ville.ombre_au_plan(Ville.plan(sp.position))
			sp.modulate = Color(c, c, minf(1.0, c + 0.02), sp.modulate.a)


# ----------------------------------------------------------------------------- circulation
## La saison du trimestre en cours, ou "" (pas de partie fondée, réglage coupé).
static func saison_de(w) -> String:
	if w == null or not Sons.saisons or not Jeu.fondee():
		return ""
	return SAISONS[w.t % 4]


## Ce que la chronique (règles 0.9e) montre en ville ce trimestre : « pavoise », « meeting », « greve »…
static func decors_de(w) -> Array:
	if w == null or not Jeu.fondee():
		return []
	return Moteur.decors(w)


func _regler_saison() -> void:
	var s := saison_de(Jeu.world)
	var dec := decors_de(Jeu.world)
	if s == saison and dec == decors:
		return
	saison = s
	decors = dec
	var grand_froid: bool = dec.has("grand_froid")
	meteo.regler(METEOS.get(s, ""), grand_froid and s == "hiver")
	_mobilier.allumer(s == "automne" or s == "hiver")
	_mobilier.enneiger(s == "hiver")
	_sol_saison.regler(s, self, grand_froid)
	_pietons.abriter(s == "automne")
	_large.regler(s, dec)
	_plage.regler(s, self, dec.has("foule_plage"))
	_tracteurs.regler(s)
	_trafic = 0.4 if dec.has("rationnement") else 1.0           # essence rationnée : les voitures en trop quittent la ville
	_chronique.usines_en_greve = []
	for usage in Ville.USAGES_USINE:
		var c: T.Company = Jeu.entreprise_usine(usage)
		if c and not c.bankrupt and c.capacity > 0:
			_chronique.usines_en_greve.append(usage)
	_chronique.regler(dec, self)
	if _fondu_saison != null and _fondu_saison.is_valid():
		_fondu_saison.kill()
	_fondu_saison = create_tween()
	_fondu_saison.tween_property(monde, "modulate", LUMIERES[s], 5.0)


var _pas_loin := 0.0                 # temps écoulé depuis le dernier pas de la circulation vue de loin
var _de_loin := false

## Les voitures dont le point dit tout n'ont plus à être dessinées dessous.
func _voir_autos(oui: bool) -> void:
	for a in _circulation.autos:
		if is_instance_valid(a["sp"]) and a["sp"].has_meta("marque"):
			a["sp"].visible = oui
	for r in _ruraux:
		if is_instance_valid(r["sprite"]) and r["sprite"].has_meta("marque"):
			r["sprite"].visible = oui


func _process(delta: float) -> void:
	if rendu != null:
		rendu.regler(Sons.rendu, Sons.finesse)
	ville.regler_detail(zoom)
	_regler_saison()
	_sol_saison.regler_bitume(annee_montree())
	if Jeu.en_cours():
		_liberer_textures()
	if not Jeu.en_cours() or not montrer_circulation or not is_visible_in_tree():
		return
	# 0.11a5 : la ville suit le temps du jeu — arrêtée en pause, plus vive aux vitesses rapides. Le pas reste borné :
	# à grande vitesse sur une tablette lente, les voitures ne doivent pas sauter un carrefour.
	var delta_reel := delta
	delta = delta * allure if allure <= 1.0 else minf(delta * allure, maxf(delta, 0.12))
	var vu := Rect2(-monde.position / zoom, size / zoom).grow(160.0)     # ce qui est à l'écran, en pixels de la ville
	# 0.16a1 : de loin, une voiture est un point de couleur. La circulation avance alors par douzièmes de seconde, et le
	# calque des points glisse avec la vue au lieu d'être redessiné à chaque mouvement.
	_etiquettes(delta_reel)
	var loin: bool = zoom < SEUIL_POINTS
	_pas_loin += delta
	if loin != _de_loin:
		_de_loin = loin
		_voir_autos(not loin)
		_points.queue_redraw()
	if not loin:
		_circulation.avancer(_pas_loin, vu)
		_pas_loin = 0.0
	elif _pas_loin >= 1.0 / 12.0:
		_circulation.avancer(minf(_pas_loin, 0.12))
		_pas_loin = 0.0
		_points.queue_redraw()
	_points.suivre()
	_pietons.avancer(delta, zoom, vu)
	_large.avancer(delta, zoom)
	_plage.avancer(delta, zoom)
	_chronique.avancer(delta, zoom)
	_tracteurs.avancer(delta, zoom)
	_croissance.avancer(delta, zoom)
	# 0.14a1 : le film de la ville vide les rues en commençant (les voitures de 1960 n'ont rien à faire en 1950) et
	# refait les parkings à chaque année qu'il traverse ; à la fin, la circulation et les parkings du jour reviennent
	var an_film := int(annee_montree()) if _croissance.tau_force >= 0.0 else -1
	if an_film != _an_film:
		if _an_film < 0 or an_film < 0:
			for q in _rues:
				_circulation.reduire(q, 0)
		_an_film = an_film
		if Jeu.en_cours() and Jeu.fondee():
			_garer()
	_antennes.regler(Epoque.valeur("antennes", annee_montree()) if Jeu.fondee() else 0.0)
	# 0.14a3 : le mobilier et les commerces prennent l'âge de l'année montrée
	var an_v: float = snappedf(annee_montree(), 0.25) if Jeu.fondee() else 1950.0
	_mobilier.vieillir(an_v)
	if _vieillir == null:
		_vieillir = preload("res://jeu/vieillir.gd").new(ville)
	_vieillir.regler(an_v)
	_chantiers.avancer(delta)
	if _incidents == null and not _pannes.fumantes.is_empty():
		_incidents = preload("res://jeu/incidents_circuit.gd").new(ville)
	_pannes.avancer(delta, _incidents)
	if Jeu.en_cours() and Jeu.fondee() and Sons.saisons and _nuit_t < 0.0:
		_calendrier.regler(Jeu.mois_annee(), self)
	else:
		_calendrier.regler(-1, self)
	_calendrier.annee = int(annee_montree())
	_calendrier.avancer(delta, zoom)
	_le_tour(delta, delta_reel)
	_train.avancer(delta, zoom)
	_passage.avancer(delta, _train, zoom)
	meteo.allure = allure
	if is_instance_valid(_fumees):
		_fumees.avancer(delta, zoom)
	_greve.avancer(delta)
	_soleil(delta)
	if Sons.economie != _economie:
		_economie = Sons.economie
		_pietons.economiser(_economie)
		_mobilier.economiser(_economie)
		_sol_saison.economiser(_economie)
	_pub_t += delta
	if _pub_t > 0.5 and Jeu.en_cours() and Jeu.fondee() and Jeu.world.campagnes_actives():
		_pub_t = 0.0
		var lots := {}
		for q in Jeu.joueur.dealers:
			lots[q] = Jeu.lot_de(Jeu.joueur, q)
		_publicite.regler(Jeu.joueur.campagnes, Jeu.couleur(Jeu.joueur), Jeu.initiale(Jeu.joueur), lots, self)
	_publicite.avancer(zoom)
	_mobilier.regler(zoom)
	_mobilier.avancer(delta)
	for q in _autos:
		_circuler(q, delta)
	_circuler_campagne(delta)
	_rouler_essais(delta)
	if _coups == null:
		_coups = preload("res://jeu/coups_ville.gd").new(ville)
	_coups.avancer(delta, zoom)


## [chemin de texture, poids] des voitures qu'on croise dans le quartier : le parc roulant de chaque
## modèle, anciens modèles compris ; avant les premières ventes, la gamme en concession.
func _flotte(k: String) -> Array:
	var out := []
	var parc: Dictionary = Jeu.parc.get(k, {})
	if not parc.is_empty():
		for key in parc:
			var ij: PackedStringArray = key.split("|")
			var c: T.Company = Jeu.world.companies[int(ij[0])]
			var m: T.Model = c.models[int(ij[1])]
			out.append([Jeu.sprite_voiture(c, m.spec.body, m), parc[key], Jeu.couleur(c), _fiche_voiture(c, m)])
		_flottes(k, out)
		return out
	var mk: Dictionary = Jeu.world.market.get(k, {})
	for c in Jeu.world.companies:
		if c == null or c.bankrupt:
			continue
		var modeles: Array = c.active_models()
		if modeles.is_empty():
			continue
		var part: float = mk.get(c.name, 0.0) if mk.has("n") else (1.0 if not c.dealers.is_empty() else 0.0)
		var total := 0.0
		for m in modeles:
			total += m.last.get("sold", 0)
		for m in modeles:
			var w: float = (m.last.get("sold", 0) / total) if total > 0 else 1.0 / modeles.size()
			if part * w > 0:
				out.append([Jeu.sprite_voiture(c, m.spec.body, m), part * w, Jeu.couleur(c), _fiche_voiture(c, m)])
	return out


## 0.10a9 : les voitures livrées aux flottes du joueur, à la livrée de leur client (5e champ : la couleur de la livrée).
func _flottes(k: String, out: Array) -> void:
	if not Jeu.fondee():
		return
	for f in Jeu.flottes_du_quartier(k):
		out.append([Jeu.sprite_voiture(Jeu.joueur, f[0].spec.body, f[0]), f[1], f[2], f[3], f[2]])


## Un porte-voitures du joueur dans ce quartier ? Seulement là où il a une concession, d'autant plus souvent que
## l'usine tourne (occupation du dernier trimestre).
func _porte_voitures(q: String) -> bool:
	if not Jeu.fondee() or Jeu.finie() or not q in Jeu.joueur.dealers:
		return false
	var util := clampf(float(Jeu.joueur.last.get("util", 0.0)) * 1.5, 0.0, 1.0)
	return _rng.randf() < 0.025 * util


## Ce qu'on lit d'une voiture qu'on touche : « Minerva Familiale, sortie en 1951 (break) ».
static func _fiche_voiture(c: T.Company, m: T.Model) -> String:
	var nom := m.name if m.name.begins_with(c.name) else "%s %s" % [c.name, m.name]
	return "%s, sortie en %d (%s)%s" % [nom, D.START_YEAR + int(m.launch_t / 4), D.BODIES[m.spec.body].name.to_lower(),
			"" if not m.retired else " — plus au catalogue"]


## Véhicules de ville par quartier (planche des utilitaires) : ils ne sont pas vendus par les constructeurs du jeu.
const UTILITAIRES := {
	"centre": ["camionnette", "fourgonnette", "camion_brasserie", "camion_laitier", "triporteur", "autobus"],
	"ouvrier": ["camionnette", "camion_laitier", "triporteur", "autobus", "camion_brasserie"],
	"industriel": ["camion_plateau", "camion_citerne", "camionnette", "camion_plateau"],
	"residentiel": ["camion_laitier", "fourgonnette", "camionnette"],
	"bourgeois": ["fourgonnette", "camion_laitier"],
	"touristique": ["autobus", "camion_brasserie", "fourgonnette"],
}


## 0.15a6 (jeu complet) : ceux des années soixante-dix (outils/vehicules3d/epoque/generer_camions.py) prennent la place des
## anciens entre 1963 et 1972.
const UTILITAIRES_70 := {
	"centre": ["camionnette70", "camion70_fourgon", "camionnette70", "autobus70"],
	"ouvrier": ["camionnette70", "camion70_fourgon", "autobus70"],
	"industriel": ["camion70_plateau", "camion70_citerne", "camion70_fourgon", "camion70_plateau"],
	"residentiel": ["camionnette70", "camion70_fourgon"],
	"bourgeois": ["camionnette70"],
	"touristique": ["autobus70", "camion70_fourgon", "camionnette70"],
	"route": ["camion70_plateau", "camion70_citerne", "camion70_fourgon", "autobus70"],
}


func _moderne() -> bool:
	return Jeu.en_cours() and Jeu.world.complet() and _rng.randf() < clampf((annee_montree() - 1963.0) / 9.0, 0.0, 1.0)


func _utilitaire(q: String) -> String:
	var l: Array = (UTILITAIRES_70 if _moderne() else UTILITAIRES).get(q, UTILITAIRES["centre"])
	return "res://assets/vehicules/%s.png" % l[_rng.randi_range(0, l.size() - 1)]


## Le plus grand nombre de voitures des constructeurs qu'un quartier fait rouler.
func plafond_autos(q: String) -> int:
	return mini(densite["centre"] if q == "centre" else densite["quartier"], int(_rues[q].size() * densite["par_rue"]))


## Les voitures d'avant-guerre qui roulent dans un quartier à une date donnée (0.13a1, jeu/epoque.gd).
func anciennes_du_quartier(q: String, annee: float) -> int:
	return int(round(plafond_autos(q) * Epoque.valeur("anciennes", annee)))


## Combien de véhicules un quartier fait rouler en ce moment ("maxi", anciennes comprises) et combien d'entre eux
## sont des voitures d'avant-guerre ("vieilles"), selon le poids de sa flotte, l'année montrée, le film de la ville
## et le rationnement (mode économie). Lu par _circuler et par les tests.
func quota_circulation(q: String, poids: float) -> Dictionary:
	# 0.8a14 : des rues plus pleines (la circulation ne compare plus chaque voiture qu'à ses voisines)
	var plafond := plafond_autos(q)
	var maxi := clampi(int(densite["base"]) + int(sqrt(poids) * densite["racine"]), mini(int(densite["base"]), plafond), plafond) if not Jeu.parc.get(q, {}).is_empty() else 8
	# 0.14a1 : pendant le film de la ville, la circulation suit l'année du film (les voitures des constructeurs se
	# multiplient avec elle), comme les îlots et les antennes
	var an := annee_montree()
	if _croissance != null and _croissance.tau_force >= 0.0:
		maxi = int(round(lerpf(8.0, float(maxi), avancement_film())))
	# 0.13a1 : les voitures d'avant-guerre, qui roulent encore en 1950 et que la décennie fait disparaître
	var vieilles := anciennes_du_quartier(q, an)
	var part := _trafic * (0.55 if Sons.economie else 1.0)          # rationnement, mode économie
	if part < 1.0:
		# 0.14a1 (audit de la 0.13a1) : la réduction porte sur les deux populations. Avant, le quota d'anciennes restait
		# entier dans un plafond réduit : en mode économie, elles prenaient les deux tiers des rues
		vieilles = int(round(vieilles * part))
		maxi = clampi(int(maxi * part), 3, maxi)
	maxi += vieilles
	return {"maxi": maxi, "vieilles": vieilles}


func _circuler(q: String, delta: float) -> void:
	_attente[q] -= delta
	if _attente[q] > 0 or _rues[q].is_empty():
		return
	var flotte := _flotte(q)
	var poids := 0.0
	for f in flotte:
		poids += f[1]
	var quota := quota_circulation(q, poids)
	var maxi: int = quota["maxi"]
	var vieilles: int = quota["vieilles"]
	_attente[q] = _rng.randf_range(0.4, 1.2) * 4.0 / maxi
	_circulation.reduire(q, maxi)
	if Jeu.world.complet() and Jeu.world.t >= 44 and int(_renouvele.get(q, -1)) != Jeu.world.t:
		_renouvele[q] = Jeu.world.t                # 0.15a4 : une voiture sur huit par trimestre, la rue rajeunit en deux ans
		_circulation.renouveler(q, int(ceil(maxi / 8.0)))
	var n: int = _circulation.nombre(q)
	# véhicules de ville (livraisons, autobus) : hors marché, une part de la circulation, et un peu de vie
	# même avant les premières ventes
	var chemin := ""
	var marque = null                  # couleur de la marque, pour les voitures des constructeurs
	var fiche := ""
	var livree = null
	var ancienne := false
	var deux := ""                     # 0.14a3 : un deux-roues ou un attelage (DEUX_ROUES) au lieu d'une voiture
	var an_c := annee_montree()
	if poids <= 0:
		if n >= 2 + vieilles:
			return
		if _rng.randf() < 0.35:
			deux = _deux_roues(q, an_c)
		ancienne = deux == "" and _rng.randf() < float(vieilles) / float(vieilles + 2)
		chemin = _utilitaire(q)
	elif n >= maxi:
		return
	elif _rng.randf() < Epoque.valeur("deux_roues", an_c):
		deux = _deux_roues(q, an_c)
	elif _rng.randf() < float(vieilles) / maxf(1.0, float(maxi)):
		ancienne = true
	elif _porte_voitures(q):
		# 0.10a10 : les voitures neuves arrivent aux concessions par camion, à la couleur de la marque
		chemin = "res://assets/vehicules/porte_voitures.png"
		marque = Jeu.couleur(Jeu.joueur)
		fiche = "Porte-voitures %s : des voitures neuves pour ses concessions" % Jeu.joueur.name
	elif _rng.randf() < 0.15:
		chemin = _utilitaire(q)
	else:
		var r := _rng.randf() * poids
		chemin = flotte[0][0]
		marque = flotte[0][2]
		fiche = flotte[0][3]
		livree = flotte[0][4] if flotte[0].size() > 4 else null
		for f in flotte:
			r -= f[1]
			if r <= 0:
				chemin = f[0]
				marque = f[2]
				fiche = f[3]
				livree = f[4] if f.size() > 4 else null
				break
	# rue de départ tirée au hasard, les routes principales deux fois plus souvent
	var rues: Array = _rues[q]
	var v: Dictionary = rues[_rng.randi_range(0, rues.size() - 1)]
	if not v["route"] and _rng.randf() < 0.5:
		v = rues[_rng.randi_range(0, rues.size() - 1)]
	if _essai_3d and _rng.randf() < 0.5:
		chemin = "res://assets/voitures/minerva_berline.png"      # film d'essai : beaucoup de berlines 3D
	if ancienne:
		chemin = _ancienne(_rng)
		marque = null
	if deux == "" and not _prete(chemin):
		_attente[q] = 0.1
		return
	var sp := _sprite_deux_roues(deux) if deux != "" else _sprite_vehicule(chemin)
	sp.modulate.a = 0.0
	if ancienne:
		_habiller_ancienne(sp, chemin, _rng)
	if marque != null and not _essai_3d:
		sp.set_meta("marque", marque)
		sp.set_meta("fiche", fiche)
		_peindre(sp, chemin, marque)
		if livree != null:
			sp.set_meta("livree", true)
			sp.material = Jeu.materiau_couleur(livree)
	ville.objets.add_child(sp)
	var vu := Rect2()
	if zoom >= 0.3:
		vu = Rect2(-monde.position / zoom, size / zoom)
	if deux != "":
		if _circulation.lancer(v, sp, q, true, vu):          # tous les trajets lui sont ouverts : il a une vue de dos
			var a: Dictionary = _circulation.autos[-1]
			a["deux"] = true
			a["vmax"] = float(a["vmax"]) * float(DEUX_ROUES[deux][3])
		else:
			sp.queue_free()
		return
	if not _circulation.lancer(v, sp, q, sp.hframes > 1, vu):
		sp.queue_free()


# ----------------------------------------------------------------------------- deux-roues (0.14a3)
## Les deux-roues et les petits attelages de la rue (planche de GPT, outils/epoque/decouper.py) : nom -> [largeur
## d'une vue, pied dans la vue, ce qu'on lit en le touchant, allure par rapport à une voiture]. Deux vues par
## image : de trois quarts avant, de trois quarts arrière ; les deux autres directions sont les mêmes retournées.
const DEUX_ROUES := {
	"cycliste": [108, Vector2(54.0, 152.8), "Un cycliste", 0.42],
	"cycliste_femme": [108, Vector2(54.0, 152.8), "Une cycliste, son panier au guidon", 0.38],
	"cycliste_ouvrier": [108, Vector2(54.0, 152.8), "Un ouvrier à vélo, sa musette en bandoulière", 0.42],
	"facteur": [116, Vector2(58.0, 152.8), "Le facteur en tournée", 0.36],
	"velomoteur": [102, Vector2(51.0, 152.8), "Un vélomoteur : le moteur est sur la roue avant", 0.6],
	"scooter": [103, Vector2(51.5, 145.6), "Un scooter", 0.8],
	"triporteur": [133, Vector2(66.5, 149.2), "Un triporteur de livraison", 0.34],
	"charrette": [205, Vector2(102.5, 174.4), "Le charbonnier et sa charrette", 0.26],
	# 0.15a1 : ceux de 1960–1975 (planche de GPT, outils/epoque/decouper.py … 70)
	"solex": [88, Vector2(44.0, 152.8), "Un cyclomoteur noir, le moteur sur la roue avant", 0.6],
	"mobylette": [91, Vector2(45.5, 152.8), "Un jeune sur son cyclomoteur bleu", 0.7],
	"scooter_60": [90, Vector2(45.0, 145.6), "Un scooter des années soixante", 0.8],
	"moto": [108, Vector2(54.0, 149.2), "Une grosse moto, casque bol et blouson de cuir", 1.0],
	"velo_course": [82, Vector2(41.0, 145.6), "Un coureur à l'entraînement", 0.55],
	"mini_velo": [75, Vector2(37.5, 145.6), "Un mini-vélo pliant, la mode des années soixante-dix", 0.38],
	"facteur_mobylette": [106, Vector2(53.0, 152.8), "Le facteur, passé au cyclomoteur", 0.6],
	"triporteur_moteur": [132, Vector2(66.0, 152.8), "Un triporteur à moteur", 0.5],
}
## Ce qu'on croise selon l'année : [nom, poids en 1950, poids en 1960, première année]. La charrette et le triporteur
## s'effacent, le vélomoteur (1953) et le scooter (1956) arrivent.
## 0.15a1 : cinquième nombre, le poids en 1975 (interpolé de 1960 à 1975).
const DEUX_ROUES_EPOQUE := [["cycliste", 3.0, 2.2, 0, 1.0], ["cycliste_femme", 2.2, 1.8, 0, 0.6], ["cycliste_ouvrier", 3.0, 2.0, 0, 0.5],
		["facteur", 0.8, 0.8, 0, 0.0], ["triporteur", 1.6, 0.4, 0, 0.0], ["charrette", 1.3, 0.0, 0, 0.0],
		["velomoteur", 0.0, 3.0, 1953, 0.4], ["scooter", 0.0, 2.2, 1956, 0.5],
		["solex", 0.0, 0.0, 1961, 2.0], ["mobylette", 0.0, 0.0, 1961, 3.2], ["scooter_60", 0.0, 0.0, 1961, 1.4],
		["moto", 0.0, 0.0, 1968, 1.6], ["velo_course", 0.0, 0.0, 1961, 0.8], ["mini_velo", 0.0, 0.0, 1968, 1.4],
		["facteur_mobylette", 0.0, 0.0, 1964, 0.8], ["triporteur_moteur", 0.0, 0.0, 1961, 0.5]]


## Tire un deux-roues pour ce quartier et cette année.
func _deux_roues(q: String, an: float) -> String:
	var t := clampf((an - 1950.0) / 10.0, 0.0, 1.0)
	var noms := []
	var poids := []
	var total := 0.0
	for d in DEUX_ROUES_EPOQUE:
		if an < float(d[3]):
			continue
		var p: float = lerpf(d[1], d[2], t)
		if an > 1960.0:
			p = lerpf(d[2], d[4], clampf((an - 1960.0) / 15.0, 0.0, 1.0))
		if d[0] == "cycliste_ouvrier" and not q in ["ouvrier", "industriel"]:
			p *= 0.3
		elif d[0] in ["scooter", "scooter_60", "moto"] and q in ["ouvrier", "industriel"]:
			p *= 0.4
		elif d[0] == "charrette" and q in ["bourgeois", "touristique"]:
			p *= 0.3
		if p > 0.0:
			noms.append(d[0])
			poids.append(p)
			total += p
	var r := _rng.randf() * total
	for i in noms.size():
		r -= poids[i]
		if r <= 0.0:
			return noms[i]
	return noms[-1] if not noms.is_empty() else ""


func _sprite_deux_roues(nom: String) -> Sprite2D:
	var d: Array = DEUX_ROUES[nom]
	var sp := Sprite2D.new()
	sp.texture = _texture("res://assets/deux_roues/%s.png" % nom)
	sp.hframes = 2
	sp.centered = false
	sp.offset = -(d[1] as Vector2)
	sp.scale = Vector2.ONE * 0.5
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	sp.set_meta("deux_roues", nom)
	sp.set_meta("fiche", d[2])
	return sp


## Les voitures du joueur sortent des planches vertes (lignes Moderne et Élégance) et sont repeintes à sa couleur.
func _peindre(sp: Sprite2D, chemin: String, marque) -> void:
	if marque is Color and Jeu.joueur != null and marque == Jeu.couleur(Jeu.joueur):
		sp.material = Jeu.materiau_peinture(chemin)
	elif marque is Color and marque in Jeu.couleurs_venues().values() and _famille(chemin) in ["elegance", "moderne"]:
		sp.material = Jeu.materiau_couleur(marque)          # règles 0.10 : Bellandi, en rouge


## 0.13a1 : les voitures d'avant-guerre (outils/vehicules3d/ancienne.gd) : une berline à ailes séparées, une petite
## populaire. Elles n'appartiennent à aucun constructeur du jeu ; leurs teintes sont celles d'avant 1940, sombres.
const ANCIENNES := [["ancienne_berline", "Berline d'avant-guerre (1938) : elle roule toujours"], ["ancienne_berline", "Berline d'avant-guerre (1936)"],
		["ancienne_populaire", "Petite voiture populaire d'avant-guerre (1939)"]]
const TEINTES_ANCIENNES := [Color("1e1f22"), Color("1e1f22"), Color("2a2c30"), Color("2a2c30"), Color("4b4f54"), Color("23324f"), Color("5b2a2a"),
		Color("2f4a3a"), Color("6b5d49")]


## 0.16a3 : le Tour, en juillet des années prévues pour cette partie. Lancé une fois, il va à son terme.
func _le_tour(delta: float, delta_reel: float) -> void:
	if tour.actif() and (not Jeu.fondee() or _croissance.tau_force >= 0.0):
		tour.arreter()
		suivre = false
		evenement_en_ville.emit("")
	elif not tour.actif() and Jeu.fondee() and _croissance.tau_force < 0.0 and Jeu.mois_annee() == 6 and tour.annee != Jeu.world.year() \
			and tour.annees(Jeu.world.seed).has(Jeu.world.year()):
		tour.annee = Jeu.world.year()
		if tour.lancer(Jeu.world.seed, Jeu.world.year(), _vehicule_du_tour):
			evenement_en_ville.emit("tour")
	if meeting.actif() and (not Jeu.fondee() or _croissance.tau_force >= 0.0):
		meeting.arreter()
		evenement_en_ville.emit("")
	elif not meeting.actif() and not tour.actif() and Jeu.fondee() and _croissance.tau_force < 0.0 and Jeu.mois_annee() == 7 \
			and meeting.annee != Jeu.world.year() and meeting.annees(Jeu.world.seed, tour.annees(Jeu.world.seed)).has(Jeu.world.year()):
		meeting.lancer(Jeu.world.year(), Ville.plan(ville.centre_quartier("centre")))
		evenement_en_ville.emit("meeting")
	if meeting.actif():
		meeting.avancer(delta)
		if not meeting.actif():
			evenement_en_ville.emit("")
	_la_lune(delta)
	_les_corteges()
	if not tour.actif():
		return
	tour.avancer(delta, zoom)
	if not tour.actif():
		suivre = false
		evenement_en_ville.emit("")
	elif suivre and tour.phase != "fin":
		var ecart: Vector2 = size / 2.0 - (monde.position + tour.a_suivre() * zoom)
		if ecart.length() > 1.0:
			glisser(ecart * minf(1.0, delta_reel * 3.0))


## 0.17a1 : les cortèges de la chronique (E.decors) : décor -> mois où il part (0 : janvier). Un trimestre ne dure que vingt-quatre
## secondes à la vitesse normale : il part au début, et un cortège d'avant encore en route lui laisse la place.
const CORTEGES := {"rallye": 0, "flamme": 0, "defile": 3}
var _corteges_vus := {}


## Le décor s'installe-t-il ce trimestre (et non une année plus tard, partie rechargée) ?
func _debute(g: String) -> bool:
	return Moteur.chroniques(Jeu.world).any(func(h): return h[5] == g and h[0] == Jeu.world.t)


## 0.17a1 : aller voir la fête foraine, la rue piétonne ou la nuit de la Lune.
func voir_la_fete(quoi: String) -> void:
	var f = _chronique.fetes
	match quoi:
		"foraine": viser(Ville.ecran(f.lieu_foraine.x, f.lieu_foraine.y) - Vector2(0, 150), 0.62)
		"pietonne": viser(Ville.ecran(f.lieu_pietonne.x, f.lieu_pietonne.y), 0.85)
		_:
			var c: Vector2 = Ville.plan(ville.centre_quartier("centre"))
			viser(Ville.ecran(c.x, c.y), 0.42)


## Un décor qui s'installe se signale une fois par le même bandeau que le Tour.
const ANNONCES := {"foraine": 3, "pietonne": 3}      # décor -> mois


## 0.17a1 : la nuit du 20 au 21 juillet 1969. La ville s'assombrit, les rues se vident, les postes luisent aux fenêtres.
const NUIT_DUREE := 18.0
var _nuit := 0.0                     # 0 : le jour, 1 : la nuit
var _nuit_t := -1.0                  # temps passé dans la nuit ; -1 : elle n'a pas lieu
var _lueurs: Node2D
var _jour := Color.WHITE             # la lumière du moment où elle a commencé


func _la_lune(delta: float) -> void:
	if _nuit_t < 0.0:
		if decors.has("lune") and Jeu.fondee() and _croissance.tau_force < 0.0 and Jeu.mois_annee() == 6 and int(_corteges_vus.get("lune", 0)) != Jeu.world.year():
			_corteges_vus["lune"] = Jeu.world.year()
			_nuit_t = 0.0
			_jour = monde.modulate
			if _fondu_saison != null and _fondu_saison.is_valid():
				_fondu_saison.kill()               # la nuit prend la main sur la lumière
			_lueurs = _chronique.fetes.lueurs(_antennes.toits, _chronique.fetes.NUIT)
			_lueurs.self_modulate.a = 0.0
			ville.add_child(_lueurs)
			_mobilier.allumer(true)
			var clair: Color = _chronique.fetes.NUIT
			for h in _mobilier.halos:                  # la nuit teinte la ville, pas ses lanternes
				var fort: float = 0.9 if h.has_meta("lueur") else 0.42
				h.modulate = Color(fort / clair.r, fort / clair.g, fort / clair.b, h.modulate.a)
			evenement_en_ville.emit("lune")
		return
	_nuit_t += delta
	var fini: bool = _nuit_t > NUIT_DUREE or not decors.has("lune") or not Jeu.fondee() or _croissance.tau_force >= 0.0
	_nuit = move_toward(_nuit, 0.0 if fini else 1.0, delta / 4.0)
	_jour = _jour.lerp(LUMIERES[saison], minf(1.0, delta))
	monde.modulate = _jour.lerp(_chronique.fetes.NUIT, smoothstep(0.0, 1.0, _nuit))
	_lueurs.self_modulate.a = smoothstep(0.35, 1.0, _nuit)
	if fini and _nuit <= 0.0:
		_nuit_t = -1.0
		monde.modulate = LUMIERES[saison]
		_lueurs.queue_free()
		_lueurs = null
		for h in _mobilier.halos:
			h.modulate = Color(1, 1, 1, h.modulate.a)
		_mobilier.allumer(saison == "automne" or saison == "hiver")
		evenement_en_ville.emit("")


func _les_corteges() -> void:
	if Jeu.fondee() and _croissance.tau_force < 0.0:
		for g in ANNONCES:
			if decors.has(g) and Jeu.mois_annee() >= ANNONCES[g] and not _corteges_vus.has(g) and _debute(g):
				_corteges_vus[g] = Jeu.world.year()
				evenement_en_ville.emit(g)
	if not Jeu.fondee() or _croissance.tau_force >= 0.0:
		return
	for g in CORTEGES:
		if decors.has(g) and Jeu.mois_annee() >= CORTEGES[g] and int(_corteges_vus.get(g, 0)) != Jeu.world.year():
			_corteges_vus[g] = Jeu.world.year()
			tour.arreter()
			meeting.arreter()
			suivre = false
			_file_defile = []
			if tour.lancer(Jeu.world.seed, Jeu.world.year(), _vehicule_du_tour, g):
				evenement_en_ville.emit(g)
				return


## Les voitures du défilé : ce que les usines de la ville ont sorti depuis 1950, dans l'ordre, vingt-six au plus. Une partie
## qui a peu produit complète avec les modèles que ses constructeurs dessinaient ces années-là.
var _file_defile: Array = []


func _voitures_du_defile() -> Array:
	var l := []
	for c in Jeu.world.companies:
		if not Moteur.importateur(Jeu.world, c).is_empty():
			continue
		for m in c.models:
			if m.launch_t <= Jeu.world.t and m.dev_left <= 0:
				l.append([m.launch_t, c, m, m.spec.body])
	l.sort_custom(func(a, b): return a[0] < b[0])
	if l.size() > 26:
		var choix := []
		for k in 26:
			choix.append(l[k * (l.size() - 1) / 25])
		l = choix
	return l


func voir_le_meeting() -> void:
	var c := Ville.ecran(meeting.centre.x, meeting.centre.y)
	viser(c - Vector2(0, 260), clampf(size.x / 1920.0, 0.6, 1.4) * 0.36)


func accompagner_le_tour() -> void:
	if tour.actif():
		viser(tour.a_suivre(), 0.62)
		suivre = true


## Les véhicules du Tour : la voiture du directeur de course est la dernière-née du joueur, à sa couleur.
func _vehicule_du_tour(quoi: String) -> Sprite2D:
	var sp: Sprite2D
	if ":" in quoi:                          # 0.17a1 : « rallye:3 », « defile:12 »
		return _voiture_du_cortege(quoi.get_slice(":", 0), int(quoi.get_slice(":", 1)))
	match quoi:
		"moto":
			sp = _sprite_deux_roues("moto" if annee_montree() >= 1963.0 else "velomoteur")
			sp.set_meta("fiche", "Un motard du Tour ouvre la route" if tour.genre == "tour" else "Un motard ouvre la route")
		_:
			var c := Jeu.joueur
			var l: Array = c.active_models()
			var m = l[-1] if not l.is_empty() else null
			var chemin := Jeu.sprite_voiture(c, m.spec.body if m != null else "berline", m)
			sp = _sprite_vehicule(chemin)
			_peindre(sp, chemin, Jeu.couleur(c))
			sp.set_meta("fiche", "La voiture du directeur de course : une %s" % c.name)
	if sp.hframes == 1:
		sp.queue_free()
		return null
	return sp


## 0.17a1 : la k-ième voiture du rallye ou du défilé, à la couleur de sa marque ; null s'il n'y en a pas.
func _voiture_du_cortege(quoi: String, k: int) -> Sprite2D:
	var c: T.Company
	var m: T.Model
	if quoi == "defile":
		if _file_defile.is_empty():
			_file_defile = _voitures_du_defile()
		if k >= _file_defile.size():
			return null
		c = _file_defile[k][1]
		m = _file_defile[k][2]
	else:
		var l := []                              # les plus rapides de chaque marque, à tour de rôle
		for x in Jeu.world.active():
			var ms: Array = x.active_models().filter(func(a): return a.spec.body != "utilitaire")
			ms.sort_custom(func(a, b): return a.spec.perf > b.spec.perf)
			for i in mini(3, ms.size()):
				l.append([i, x, ms[i]])
		if l.is_empty():
			return null
		l.sort_custom(func(a, b): return a[0] < b[0])
		c = l[k % l.size()][1]
		m = l[k % l.size()][2]
	var chemin := Jeu.sprite_voiture(c, m.spec.body, m)
	var sp := _sprite_vehicule(chemin)
	_peindre(sp, chemin, Jeu.couleur(c))
	sp.set_meta("fiche", ("%s, sortie en %d" % [m.name, D.START_YEAR + m.launch_t / 4]) if quoi == "defile" else "Au rallye d'hiver : %s" % m.name)
	if sp.hframes == 1:
		sp.queue_free()
		return null
	return sp


## L'année que la ville montre : celle de la partie, ou celle du film de la ville quand il se joue.
func annee_montree() -> float:
	if _croissance != null and _croissance.tau_force >= 0.0:
		return float(D.START_YEAR) + _croissance.tau_force / 4.0
	return Epoque.annee_de(Jeu.world, Jeu.mois) if Jeu.en_cours() else float(D.START_YEAR)


## Où en est le film de la ville, de 0 (1950) à 1 (la date de la partie).
func avancement_film() -> float:
	if _croissance == null or _croissance.tau_force < 0.0 or not Jeu.en_cours():
		return 1.0
	return clampf(_croissance.tau_force / maxf(1.0, float(Jeu.world.t) + float(Jeu.mois) / 3.0), 0.0, 1.0)


func _ancienne(r: RandomNumberGenerator) -> String:
	return "res://assets/voitures/%s.png" % ANCIENNES[r.randi_range(0, ANCIENNES.size() - 1)][0]


func _habiller_ancienne(sp: Sprite2D, chemin: String, r: RandomNumberGenerator) -> void:
	sp.material = _teinte_epoque(chemin, TEINTES_ANCIENNES[r.randi_range(0, TEINTES_ANCIENNES.size() - 1)])
	sp.set_meta("ancienne", true)
	# 0.14a1 : deux fiches partagent l'image de la berline ; la première l'emportait toujours (jamais de « 1936 »)
	var fiches: Array = ANCIENNES.filter(func(a): return a[0] == chemin.get_file().get_basename())
	if not fiches.is_empty():
		sp.set_meta("fiche", fiches[r.randi_range(0, fiches.size() - 1)][1])


## Ce qui roule, compté à part (0.14a1, pour les mesures) : les voitures qui restent dans leur quartier (« actifs »),
## celles qui s'en vont (« sortants », encore à l'écran), et parmi les actives les voitures des constructeurs, celles
## d'avant-guerre et les véhicules de ville.
func compte_circulation() -> Dictionary:
	var out := {"actifs": 0, "sortants": 0, "marque": 0, "anciennes": 0, "ville": 0}
	for a in _circulation.autos:
		if not is_instance_valid(a["sp"]):
			continue
		if a.get("partir", false) or a.get("sortir", false) or a.has("vers_sortie"):
			out["sortants"] += 1
			continue
		out["actifs"] += 1
		if a["sp"].has_meta("ancienne"):
			out["anciennes"] += 1
		elif a["sp"].has_meta("marque"):
			out["marque"] += 1
		else:
			out["ville"] += 1
	return out


## Couleurs de carrosserie des années cinquante, pour les voitures garées.
const TEINTES_EPOQUE := [Color("1e1f22"), Color("2a2c30"), Color("5d6166"), Color("8c8f91"), Color("c8bea5"), Color("e6dcc4"),
		Color("2f4a3a"), Color("5b2a2a"), Color("23324f"), Color("7a6a4f"), Color("9fb3b9")]
## 0.15a4 : les années soixante s'éclaircissent, les années soixante-dix osent l'orange, le vert et le jaune.
const TEINTES_60 := [Color("2a2c30"), Color("8c8f91"), Color("e6dcc4"), Color("e9e6dc"), Color("7fa6bf"), Color("4f7f8c"), Color("b7a98a"),
		Color("8a2f2a"), Color("3f5f4a"), Color("23324f"), Color("c9b98f")]
const TEINTES_70 := [Color("cf6a24"), Color("d0a02a"), Color("6f7a34"), Color("7a4a2a"), Color("e9e6dc"), Color("a9adb0"), Color("a8322a"),
		Color("4f7f3a"), Color("3f74a3"), Color("c8b48a"), Color("33363a")]
const SOURCES_PEINTURE := {"montclair": [0.6034, 0.486], "adler": [0.91, 0.404], "moderne": [0.4132, 0.31], "elegance": [0.4132, 0.31],
		"minerva": [0.4132, 0.31], "ancienne": [0.4132, 0.31]}
var _mat_epoque := {}
var _renouvele := {}                 # quartier -> trimestre du dernier renouvellement des voitures de la rue


## La série d'une planche, sans son époque : « moderne » pour moderne60_berline.png.
static func _famille(chemin: String) -> String:
	return chemin.get_file().get_slice("_", 0).rstrip("0123456789")


## Repeint une voiture (rendu 3D ou dessin) dans une couleur donnée, quelle que soit la teinte de sa planche.
func _teinte_epoque(chemin: String, col: Color) -> Material:
	var famille := _famille(chemin)
	if not SOURCES_PEINTURE.has(famille):
		return null
	var cle := famille + col.to_html(false)
	if not _mat_epoque.has(cle):
		var m := ShaderMaterial.new()
		m.shader = load("res://jeu/peinture.gdshader")
		m.set_shader_parameter("teinte_source", SOURCES_PEINTURE[famille][0])
		m.set_shader_parameter("valeur_source", SOURCES_PEINTURE[famille][1])
		m.set_shader_parameter("cible", Vector3(col.r, col.g, col.b))
		_mat_epoque[cle] = m
	return _mat_epoque[cle]


## Longueur des véhicules qui ne font pas celle d'une voiture (mètres) : la distance de sécurité en dépend.
const LONGUEURS := {"autobus": 8.5, "camion_brasserie": 6.4, "camion_citerne": 6.5, "camion_laitier": 6.2, "camion_plateau": 6.3,
		"porte_voitures": 11.0, "triporteur": 2.8, "autobus70": 9.6, "camion70_plateau": 7.4, "camion70_citerne": 7.4, "camion70_fourgon": 7.4, "camionnette70": 5.1}


## Sprite d'un véhicule : rendu 3D en 16 directions s'il existe (assets/voitures3d/), sinon le dessin vu de l'avant.
func _sprite_vehicule(chemin: String) -> Sprite2D:
	var sp := Sprite2D.new()
	var rendu := "res://assets/voitures3d/" + chemin.get_file()
	sp.scale = Vector2.ONE * Ville.VOITURE
	if ResourceLoader.exists(rendu):
		sp.texture = _texture(rendu)
		sp.hframes = 4
		sp.vframes = 4
		var nom := chemin.get_file().get_basename()
		var px := 41.0                 # camions, autobus, fourgonnettes, porte-voitures : planches à 41 px/m
		if nom.begins_with("ancienne_"):
			px = 56.0                  # 0.13a1 : les voitures d'avant-guerre
		elif SOURCES_PEINTURE.has(_famille(chemin)):
			px = 62.0                  # 0.15a4 : les voitures des constructeurs
		sp.scale = Vector2.ONE * Ville.echelle_vehicule(px)
		sp.set_meta("demi", float(LONGUEURS.get(nom, 4.4)) * Ville.GROSSI / 56.0)      # sa demi-longueur, en côtés d'îlot
	else:
		sp.texture = _texture(chemin)
	sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return sp


## Routes de sortie redessinées en courbe : quelques voitures, toujours dans le sens qui descend à l'écran.
func _circuler_campagne(delta: float) -> void:
	for i in range(_ruraux.size() - 1, -1, -1):
		var a: Dictionary = _ruraux[i]
		a["s"] += delta * VITESSE * 1.5
		var sp: Sprite2D = a["sprite"]
		if a["s"] >= a["longueur"]:
			_ruraux.remove_at(i)
			# arrivée en ville : la voiture continue dans les rues (si la place est libre)
			if not (a.has("entre") and _circulation.autos.size() < AUTOS_MAXI
					and _circulation.entrer(a["entre"], sp, _circulation.sorties[a["entre"]]["q"], a.get("vu", a["trace"][-1]))):
				sp.queue_free()
			continue
		var t: PackedVector2Array = a["trace"]
		var reste: float = a["s"]
		for k in range(1, t.size()):
			var l := t[k].distance_to(t[k - 1])
			if reste <= l or k == t.size() - 1:
				var dir := (t[k] - t[k - 1]).normalized()
				var p := t[k - 1] + dir * minf(reste, l) + Vector2(-dir.y, dir.x) * 0.04
				if a.has("decal"):         # voiture sortie de la ville : son écart de départ se résorbe en roulant
					p += a["decal"] * maxf(0.0, 1.0 - a["s"] / 0.6)
				a["vu"] = p
				sp.position = Ville.ecran(p.x, p.y)
				if sp.has_meta("deux_roues"):          # 0.14a3 : deux vues, comme en ville (jeu/circulation.gd)
					sp.frame = 0 if dir.x + dir.y > 0.0 else 1
					sp.flip_h = absf(dir.x) > absf(dir.y)
				elif sp.hframes > 1:
					sp.frame = posmod(int(round(atan2(dir.y, dir.x) / (TAU / 16.0))), 16)
				else:
					sp.flip_h = Ville.ecran(dir.x, dir.y).x > 0
				break
			reste -= l
		# fondu au bord de la carte seulement : pas à la jonction avec la ville
		var debut: float = 1.0 if a.get("plein", false) else a["s"] / 0.4
		var fin: float = 1.0 if a.has("entre") else (a["longueur"] - a["s"]) / 0.4
		sp.modulate.a = clampf(minf(debut, fin), 0.0, 1.0)
	_attente_rurale -= delta
	var venus := 0
	for a in _ruraux:
		if not a.get("plein", false):
			venus += 1
	if _attente_rurale > 0 or ville.routes_rurales.is_empty() or venus >= 9:
		return
	_attente_rurale = _rng.randf_range(1.6, 4.0)
	var flotte := []
	for q in Ville.QUARTIERS:
		flotte += _flotte(q)
	if flotte.is_empty():
		return
	var k_route := _rng.randi_range(0, ville.routes_rurales.size() - 1)
	var trace: PackedVector2Array = ville.routes_rurales[k_route]
	var longueur := 0.0
	for k in range(1, trace.size()):
		longueur += trace[k].distance_to(trace[k - 1])
	if _rural_prevu.is_empty():
		var tire_: Array = _tirer(flotte)      # au prorata du parc : les marques qui vendent le plus se voient le plus
		_rural_prevu = [tire_, tire_[0], tire_[1]]
		if _rng.randf() < 0.3:
			_rural_prevu[1] = "res://assets/vehicules/%s.png" % (UTILITAIRES_70["route"] if _moderne() else ["camion_plateau", "camion_citerne", "camion_laitier", "autobus"])[_rng.randi_range(0, 3)]
			_rural_prevu[2] = null
	if not _prete(_rural_prevu[1]):            # 0.16a1 : elle partira dès que sa planche sera lue
		_attente_rurale = 0.15
		return
	var tire: Array = _rural_prevu[0]
	var chemin_r: String = _rural_prevu[1]
	var marque = _rural_prevu[2]
	_rural_prevu = []
	var sp := _sprite_vehicule(chemin_r)
	var vers_ville := true                   # les tracés vont du bord de la carte vers la ville
	if sp.hframes == 1 and Ville.ecran(trace[0].x, trace[0].y).y > Ville.ecran(trace[-1].x, trace[-1].y).y:
		trace = trace.duplicate()
		trace.reverse()
		vers_ville = false
	elif sp.hframes > 1 and _rng.randf() < 0.35:
		trace = trace.duplicate()
		trace.reverse()                      # véhicule 3D : dans les deux sens
		vers_ville = false
	sp.modulate.a = 0.0
	if marque != null:
		sp.set_meta("marque", marque)
		_peindre(sp, chemin_r, marque)
		if tire[2] != null and chemin_r == tire[0]:
			sp.material = Jeu.materiau_couleur(tire[2])
	ville.objets.add_child(sp)
	var rural := {"sprite": sp, "trace": trace, "s": 0.0, "longueur": longueur}
	if vers_ville and sp.hframes > 1:
		for i in _circulation.sorties.size():
			if _circulation.sorties[i]["trace"] == ville.routes_rurales[k_route]:
				rural["entre"] = i           # elle entrera en ville au bout de la route
	_ruraux.append(rural)


# ----------------------------------------------------------------------------- calque : la circulation vue de loin
class _Points:
	extends Control
	var carte
	var dessins := 0                   # pour les tests
	var nombre := 0                    # points au dernier dessin
	var _ref := Vector3(0, 0, 1)       # la vue au dernier dessin : position, zoom
	static var _pastille: ImageTexture

	## Une pastille blanche, teintée à chaque emploi : tous les points partent en un seul appel de dessin.
	static func pastille() -> ImageTexture:
		if _pastille == null:
			var im := Image.create(32, 32, true, Image.FORMAT_RGBA8)
			for y in 32:
				for x in 32:
					im.set_pixel(x, y, Color(1, 1, 1, clampf(15.5 - Vector2(x - 15.5, y - 15.5).length(), 0.0, 1.0)))
			im.generate_mipmaps()
			_pastille = ImageTexture.create_from_image(im)
		return _pastille

	## Entre deux dessins, le calque suit la carte.
	func suivre() -> void:
		var k: float = carte.zoom / _ref.z
		scale = Vector2(k, k)
		position = carte.monde.position - Vector2(_ref.x, _ref.y) * k

	func _draw() -> void:
		if carte == null or not Jeu.en_cours():
			return
		dessins += 1
		nombre = 0
		var z: float = carte.zoom
		_ref = Vector3(carte.monde.position.x, carte.monde.position.y, z)
		suivre()
		# vue d'ensemble : un point à la couleur de la marque sur chaque voiture en circulation
		if z >= carte.SEUIL_POINTS or not carte.montrer_circulation:
			return
		var rp := clampf(2.2 + 9.0 * z, 2.6, 4.2)
		var cadre: Rect2 = Rect2(Vector2.ZERO, carte.size).grow(60.0)
		var ou := []
		for auto in carte._circulation.autos:
			ou.append(auto["sp"])
		for rural in carte._ruraux:
			ou.append(rural["sprite"])
		var tex := pastille()
		var grand := Vector2.ONE * (rp + 1.7) * 2.0
		var petit := Vector2.ONE * (rp + 0.5) * 2.0
		for sp in ou:
			if not is_instance_valid(sp) or not sp.has_meta("marque"):
				continue
			sp.visible = false
			var p: Vector2 = carte.vers_ecran(sp.position)
			if sp.modulate.a < 0.5 or not cadre.has_point(p):
				continue
			nombre += 1
			draw_texture_rect(tex, Rect2(p - grand / 2.0, grand), false, Color(0.97, 0.95, 0.9, 0.9))
			draw_texture_rect(tex, Rect2(p - petit / 2.0, petit), false, sp.get_meta("marque"))


# ----------------------------------------------------------------------------- calque : noms, pastilles, sélection
class _Calque:
	extends Control
	var carte
	var dessins := 0                   # pour les tests
	var cadres := {}                # 0.18a4 : nom écrit -> son cadre à l'écran, et les terrains que les noms évitent (essais)
	var genes := {}
	var ecrits: Array = []             # les étiquettes du dernier dessin : [ligne 1, ligne 2] (pour les tests)

	func _draw() -> void:
		if carte == null or not Jeu.en_cours():
			return
		dessins += 1
		position = Vector2.ZERO           # 0.16a1 : il avait glissé avec la vue (glisser)
		ecrits = []
		cadres = {}
		var f := S.police("Bitter", 700)
		var f2 := S.police("SourceSans3", 600)
		var z: float = carte.zoom
		var lisible := clampf(z / 0.09, 0.75, 1.5)
		var lecture: String = carte.lecture if not carte.fondation else "ville"
		# contours : sélection, survol, fondation ; et, selon la lecture, la part du joueur ou la marque en tête
		for q in carte._bords:
			var col := Color.TRANSPARENT
			var epais := 0.0
			if lecture == "commerce" and D.DISTRICT.has(q):
				var part := _part_joueur(q)
				col = Color(0.5, 0.5, 0.5, 0.8) if part < 0.0 else Color("b0281c").lerp(Color("2f8a4e"), clampf(part / 0.4, 0.0, 1.0))
				epais = 3.5
			elif lecture == "concurrence" and D.DISTRICT.has(q):
				var tete = _en_tete(q)
				col = Jeu.couleur(tete) if tete != null else Color(1, 1, 1, 0.45)
				epais = 3.5
			if q == carte.choix:
				col = S.OR
				epais = 3.5
			elif carte.surlignes.has(q) and epais <= 0.0:
				col = Color("f3e3a6")
				epais = 3.0
			elif q == carte.survol and epais <= 0.0:
				col = Color(1, 1, 1, 0.55)
				epais = 2.0
			if epais > 0:
				# en lecture « commerce » ou « concurrence », un liseré clair sous la couleur : elle se lit sur les toits
				var lisere: bool = lecture in ["commerce", "concurrence"] and D.DISTRICT.has(q) and q != carte.choix
				for s in carte._bords[q]:
					if lisere:
						draw_line(carte.plan_vers_ecran(s[0]), carte.plan_vers_ecran(s[1]), Color(0.98, 0.96, 0.92, 0.75), epais + 3.0, true)
					draw_line(carte.plan_vers_ecran(s[0]), carte.plan_vers_ecran(s[1]), col, epais, true)
		# terrains libres du quartier choisi (ou survolé) : « à vendre »
		if carte.choix != "":
			for t in Jeu.terrains_concession(carte.choix):
				if Jeu.occupant(t["id"]) != null:
					continue
				var a: Dictionary = carte.ville.parcelle(t["id"])
				_cadre_terrain(a, S.OR if t["id"] == carte.lot_choix else Color(1, 1, 1, 0.85), 3.0 if t["id"] == carte.lot_choix else 2.0)
				_etiquette(carte.vers_ecran(carte.ville.centre_parcelle(a)) - Vector2(0, 8), "À vendre", "", f2, f2, int(13 * lisible), 0, Color("fbf6ea"), S.OR)
		# 0.18a1 : les îlots de maisons qu'on peut racheter, quand on en cherche un
		if carte.rachat != "":
			for id in Moteur.rachetables(Jeu.world, carte.rachat):
				_cadre_terrain(carte.ville.parcelle(id), S.OR if id == carte.lot_choix else Color("f0a860"), 3.5 if id == carte.lot_choix else 2.0)
		# lecture « commerce » : tous les terrains à vendre sont encadrés, pas seulement ceux du quartier choisi
		if lecture == "commerce":
			for q in Ville.QUARTIERS:
				if q == carte.choix:
					continue
				for t in Jeu.terrains_concession(q):
					if Jeu.occupant(t["id"]) == null:
						_cadre_terrain(carte.ville.parcelle(t["id"]), Color(1, 1, 1, 0.8), 2.0)
		# fondation : tous les terrains libres sont montrés, ceux qu'on a choisis en or
		if carte.fondation:
			for q in Ville.QUARTIERS:
				for t in Jeu.terrains_concession(q):
					if Jeu.occupant(t["id"]) != null or carte.lots_fondation.has(t["id"]) or q == carte.choix:
						continue
					_cadre_terrain(carte.ville.parcelle(t["id"]), Color(1, 1, 1, 0.8), 2.0)
			for k in carte.lots_fondation.size():
				var a: Dictionary = carte.ville.parcelle(carte.lots_fondation[k])
				_cadre_terrain(a, S.OR, 4.0)
				_etiquette(carte.vers_ecran(carte.ville.centre_parcelle(a)) - Vector2(0, 8), "Votre choix n° %d" % (k + 1), "", f2, f2,
						int(14 * lisible), 0, S.OR, S.ENCRE, [], S.ENCRE)
		if carte.survol.begins_with("lot:"):
			_cadre_terrain(carte.ville.parcelle(carte.survol.substr(4)), Color(1, 1, 1, 0.9), 2.0)
		if carte.lot_choix != "" and carte.choix == "":
			_cadre_terrain(carte.ville.parcelle(carte.lot_choix), S.OR, 3.0)
		# noms des quartiers et des usines, sans chevauchement ; 0.10a23 : ils évitent aussi les pastilles des
		# concessions (elles recouvraient leur texte), et passent devant les points de la circulation
		var poses: Array = []
		for id in carte._concessions:
			if Jeu.occupant(id) == null or lecture == "industrie" or (lecture == "commerce" and Jeu.occupant(id) != Jeu.joueur):
				continue
			var pc: Vector2 = carte.vers_ecran(carte.ville.centre_parcelle(carte.ville.parcelle(id)) - Vector2(0, Ville.L * 0.42))
			var rc := clampf(11 * lisible, 8, 18) + 3.0
			poses.append(Rect2(pc - Vector2(rc, rc), Vector2(rc, rc) * 2.0))
		# 0.18a4 (audit 0.18a3) : à quatre constructeurs, les noms tombaient sur les concessions et sur l'usine d'à côté. Une
		# étiquette cherche maintenant autour d'elle la place qui cache le moins ces terrains-là.
		var gene := {}
		for id in carte._concessions:
			if Jeu.occupant(id) != null and lecture != "industrie":
				gene[id] = _emprise(carte.ville.parcelle(id), 0.35)
		for usage in carte.usages_usine():
			if Jeu.entreprise_usine(usage) != null:
				gene[usage] = _emprise(carte.parcelle_usine(usage), 0.2)
		genes = gene
		for q in Ville.QUARTIERS:
			if lecture == "industrie":
				break
			var p: Vector2 = carte.vers_ecran(carte.ville.centre_quartier(q))
			var fond := S.PAPIER if q != carte.survol else Color("fbf6ea")
			# la ville : le nom seul ; le commerce : vos ventes ; la concurrence : les parts de chacun
			var detail := "" if lecture == "ville" else (_ventes(q) if lecture == "commerce" else _parts_bref(q))
			var barre: Array = _parts_barre(q) if lecture == "concurrence" else []
			poses.append(_etiquette(p, D.DISTRICT[q].name.to_upper(), detail, f, f2, int(15 * lisible * S.echelle_texte), int(14 * lisible * S.echelle_texte),
					fond, S.OR if q == carte.choix else S.BORD, poses, S.ENCRE, S.ENCRE_DOUCE, barre, gene.values()))
		# 0.15a5 : les terrains industriels à prendre, en lecture « industrie »
		if lecture == "industrie" and Jeu.world.chaine and Jeu.fondee():
			for cle in carte.ville.terrains_usine:
				if Us.occupant(Jeu.world, cle) == null:
					var pt: Vector2 = carte.vers_ecran(carte.ville.centre_parcelle(carte.ville.terrains_usine[cle]))
					poses.append(_etiquette(pt, String(Us.p()["sites"][cle]["nom"]).to_upper(), "terrain industriel à vendre", f, f2, int(15 * lisible * S.echelle_texte), int(14 * lisible * S.echelle_texte),
							S.PAPIER if "usine_site_" + cle != carte.survol else Color("fbf6ea"), S.BORD, poses))
		for usage in carte.usages_usine():
			var c = Jeu.entreprise_usine(usage)
			if c == null or lecture == "commerce":
				continue
			var a: Dictionary = carte.parcelle_usine(usage)
			var p: Vector2 = carte.vers_ecran(carte.ville.centre_parcelle(a) + Vector2(0, Ville.L * 0.45))
			var nom: String = ("USINE %s" % c.name.to_upper()) if c.capacity > 0 else "TERRAIN INDUSTRIEL"
			var l2 := ("%d voitures par trimestre" % (c.capacity - Us.places_sites(c))) if c.capacity > 0 else "usine à construire"
			if usage.begins_with("usine_site_"):
				var su: Dictionary = Us.site(c, usage.substr(11))
				nom = "%s · %s" % [c.name.to_upper(), String(Us.p()["sites"][usage.substr(11)]["nom"]).to_upper()]
				l2 = ("%d voitures par trimestre" % int(su["places"])) if int(su["reste"]) == 0 else "en chantier, encore %d trimestre%s" % [int(su["reste"]), "s" if int(su["reste"]) > 1 else ""]
				if lecture in ["ville", "concurrence"]:
					l2 = ""
				var cs: Color = Jeu.couleur(c)
				poses.append(_etiquette(p, nom, l2, f, f2, int(15 * lisible * S.echelle_texte), int(14 * lisible * S.echelle_texte),
						cs.lightened(0.12) if usage == carte.survol else cs, S.PAPIER_CLAIR, poses, Jeu.texte_sur(cs), Jeu.texte_sur(cs).lerp(cs, 0.15), [], _sauf(gene, usage)))
				continue
			if c.capacity > 0 and not c.ateliers.is_empty():         # règles 0.10 : les ateliers de l'usine
				l2 += " · %d atelier%s" % [c.ateliers.size(), "s" if c.ateliers.size() > 1 else ""]
			if lecture == "ville" and c.capacity > 0:
				l2 = ""                                              # 0.12a1 : en lecture « ville », le nom suffit
			elif lecture == "concurrence" and c.capacity > 0:        # 0.16a5 : ici on lit des parts, pas des capacités
				var pv := _part_ville(c)
				l2 = "%d %% des ventes de la ville" % int(round(100.0 * pv)) if pv >= 0.0 else ""
			elif lecture == "industrie" and c == Jeu.joueur and c.capacity > 0:
				if c.last.has("util"):
					l2 += " · utilisée à %d %%" % int(round(100.0 * float(c.last["util"])))
				var stock := 0
				for m in c.active_models():
					stock += int(m.stock)
				l2 += " · %d en stock" % stock
			# étiquette pleine, à la couleur de la marque
			var col_u: Color = Jeu.couleur(c)
			poses.append(_etiquette(p, nom, l2, f, f2, int(15 * lisible * S.echelle_texte), int(14 * lisible * S.echelle_texte),
					col_u.lightened(0.12) if usage == carte.survol else col_u, S.PAPIER_CLAIR, poses, Jeu.texte_sur(col_u), Jeu.texte_sur(col_u).lerp(col_u, 0.15), [], _sauf(gene, usage)))
		# pastilles des concessions (aucune en lecture « industrie » ; en « commerce », celles des autres s'effacent)
		for id in carte._concessions:
			var c: T.Company = Jeu.occupant(id)
			if c == null or lecture == "industrie":
				continue
			var p: Vector2 = carte.vers_ecran(carte.ville.centre_parcelle(carte.ville.parcelle(id)) - Vector2(0, Ville.L * 0.42))
			var rr := clampf(11 * lisible, 8, 18)
			if lecture == "commerce" and c != Jeu.joueur:
				var cc: Color = Jeu.couleur(c)
				draw_circle(p, rr * 0.55, Color(cc.r, cc.g, cc.b, 0.55))
				continue
			draw_circle(p, rr, Jeu.couleur(c))
			draw_arc(p, rr, 0, TAU, 24, S.PAPIER_CLAIR, 2.0, true)
			var lettre: String = Jeu.initiale(c)
			var lfs := int(rr * (1.15 if lettre.length() < 2 else 0.9))
			var lw := f.get_string_size(lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs).x
			draw_string(f, p + Vector2(-lw / 2, lfs * 0.36), lettre, HORIZONTAL_ALIGNMENT_LEFT, -1, lfs, Jeu.texte_sur(Jeu.couleur(c)))
			# règles 0.9c : une clé plate à côté de la pastille quand la concession a son atelier
			if D.LOTS.has(id) and c.halls.get(D.LOTS[id].district, {}).get("atelier", false):
				_cle(p + Vector2(rr * 1.45, rr * 0.55), rr * 0.72)

	## Pastille « atelier » : une clé plate sur un rond sombre.
	func _cle(p: Vector2, r: float) -> void:
		draw_circle(p, r + 1.2, S.PAPIER_CLAIR)
		draw_circle(p, r, Color("3b342c"))
		var a := p + Vector2(-0.5, 0.5) * r
		var b := p + Vector2(0.22, -0.22) * r
		draw_line(a, b, S.PAPIER_CLAIR, maxf(1.5, r * 0.26), true)
		draw_arc(b + Vector2(0.14, -0.14) * r, r * 0.3, deg_to_rad(80), deg_to_rad(370), 14, S.PAPIER_CLAIR, maxf(1.2, r * 0.2), true)

	func _cadre_terrain(a: Dictionary, col: Color, epais: float) -> void:
		if a.is_empty():
			return
		var u0: float = Ville.bloc_u(a["i"])
		var v0: float = Ville.bloc_v(a["j"])
		var u1: float = Ville.fin_u(a["i"], a["l"])
		var v1: float = Ville.fin_v(a["j"], a["h"])
		var pts := PackedVector2Array()
		for p in [Vector2(u0, v0), Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1), Vector2(u0, v0)]:
			pts.append(carte.plan_vers_ecran(p))
		draw_polyline(pts, col, epais, true)

	## Le cadre à l'écran de ce qu'il ne faut pas cacher d'un terrain : son losange rogné, et un peu de la hauteur du bâtiment.
	func _emprise(a: Dictionary, haut: float) -> Rect2:
		if a.is_empty():
			return Rect2()
		var u0: float = Ville.bloc_u(a["i"])
		var v0: float = Ville.bloc_v(a["j"])
		var u1: float = Ville.fin_u(a["i"], a["l"])
		var v1: float = Ville.fin_v(a["j"], a["h"])
		var r := Rect2(carte.plan_vers_ecran(Vector2(u0, v0)), Vector2.ZERO)
		for p in [Vector2(u1, v0), Vector2(u1, v1), Vector2(u0, v1)]:
			r = r.expand(carte.plan_vers_ecran(p))
		var m := Vector2(r.size.x * 0.16, r.size.y * 0.16)
		r = Rect2(r.position + m, r.size - m * 2.0)
		return r.grow_side(SIDE_TOP, r.size.y * haut)

	func _sauf(gene: Dictionary, cle: String) -> Array:
		var out := []
		for k in gene:
			if k != cle:
				out.append(gene[k])
		if gene.has(cle):                  # sa propre usine : le bas peut porter le nom, les toits restent visibles
			var r: Rect2 = gene[cle]
			out.append(Rect2(r.position, Vector2(r.size.x, r.size.y * 0.6)))
		return out

	## La place, autour de r, qui ne touche aucune étiquette posée et cache le moins de terrains gênants ; à égalité, la plus
	## proche, et plutôt dessous. Tout se déplace avec la carte : l'étiquette ne saute pas quand on glisse la vue.
	func _placer(r: Rect2, poses: Array, gene: Array) -> Rect2:
		var mieux := r
		var note := INF
		for dy in [0.0, 1.0, -1.0, 2.0, -2.0, 3.0, -3.0, 4.0]:
			for dx in [0.0, 0.3, -0.3, 0.6, -0.6, 0.9, -0.9]:
				var e := Rect2(r.position + Vector2(dx * r.size.x, dy * r.size.y * 0.85), r.size)
				var n: float = Vector2(dx * r.size.x, dy * r.size.y * (0.85 if dy >= 0.0 else 1.0)).length()
				if n >= note:
					continue
				if poses.any(func(x): return e.grow(5).intersects(x)) or (carte.colonne.size.x > 0.0 and e.intersects(carte.colonne)):
					continue
				for g: Rect2 in gene:
					var c := e.intersection(g)
					n += 600.0 * c.get_area() / maxf(1.0, g.get_area())
				if n < note:
					note = n
					mieux = e
		return mieux

	## Étiquette centrée sous p ; descend tant qu'elle chevauche une étiquette déjà posée. Renvoie son cadre.
	func _etiquette(p: Vector2, l1: String, l2: String, f: Font, f2: Font, fs: int, fs2: int, fond: Color, bord: Color,
			poses: Array = [], encre: Color = S.ENCRE, encre2: Color = S.ENCRE_DOUCE, barre: Array = [], gene: Array = []) -> Rect2:
		ecrits.append([l1, l2])
		var w := f.get_string_size(l1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs).x
		var w2 := f2.get_string_size(l2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2).x if l2 != "" else 0.0
		var lw := maxf(w, w2) + 20
		var hb: float = maxf(6.0, fs * 0.5) if not barre.is_empty() else 0.0
		if hb > 0.0:
			lw = maxf(lw, fs * 9.0)
		var lh := fs + 10 + (fs2 + 4 if l2 != "" else 0) + (hb + 6.0 if hb > 0.0 else 0.0)
		var col: Rect2 = carte.colonne           # une étiquette qui tomberait sous la colonne de gauche glisse à sa droite
		if col.size.x > 0.0 and p.y > col.position.y - lh and p.y < col.end.y + lh and p.x - lw / 2 < col.end.x + 6.0 and p.x + lw / 2 > col.position.x:
			p.x = col.end.x + 8.0 + lw / 2
		var r := Rect2(p.x - lw / 2, p.y - lh / 2, lw, lh)
		if not gene.is_empty():
			r = _placer(r, poses, gene)
		var libre := false
		while not libre:
			libre = true
			for autre: Rect2 in poses:
				if r.grow(5).intersects(autre):          # 0.16a5 : un peu d'air entre deux étiquettes
					r.position.y = autre.end.y + 8
					libre = false
		cadres[l1] = r
		draw_rect(r, fond)
		draw_rect(r, bord, false, 1.5)
		draw_string(f, Vector2(r.get_center().x - w / 2, r.position.y + fs + 2), l1, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, encre)
		if l2 != "":
			draw_string(f2, Vector2(r.get_center().x - w2 / 2, r.position.y + fs + 5 + fs2), l2, HORIZONTAL_ALIGNMENT_LEFT, -1, fs2, encre2)
		if hb > 0.0:                             # 0.16a5 : les parts en une barre, aux couleurs des marques
			var x := r.position.x + 10.0
			var y := r.end.y - hb - 6.0
			for m in barre:
				var l: float = (r.size.x - 20.0) * float(m[1])
				draw_rect(Rect2(x, y, l, hb), m[0])
				x += l
			draw_rect(Rect2(r.position.x + 10.0, y, r.size.x - 20.0, hb), S.ENCRE_DOUCE, false, 1.0)
		return r

	## Part du joueur dans les ventes du quartier au dernier trimestre (-1 : aucune vente connue).
	func _part_joueur(k: String) -> float:
		var mk: Dictionary = Jeu.world.market.get(k, {})
		var total := 0.0
		for c in Jeu.world.companies:
			if c != null:
				total += mk.get(c.name, 0.0)
		if total <= 0.0 or Jeu.joueur == null:
			return -1.0
		return float(mk.get(Jeu.joueur.name, 0.0)) / total

	## Le constructeur qui vend le plus dans le quartier (null : aucune vente connue).
	func _en_tete(k: String):
		var mk: Dictionary = Jeu.world.market.get(k, {})
		var tete = null
		var mieux := 0.0
		for c in Jeu.world.companies:
			if c != null and float(mk.get(c.name, 0.0)) > mieux:
				mieux = float(mk.get(c.name, 0.0))
				tete = c
		return tete

	## Lecture « commerce » : ce que le joueur vend dans le quartier, sur combien d'acheteurs.
	func _ventes(k: String) -> String:
		var mk: Dictionary = Jeu.world.market.get(k, {})
		if not mk.has("n") or Jeu.joueur == null:
			return "pas encore de ventes"
		var part := _part_joueur(k)
		var ici: String = "" if Jeu.joueur.dealers.has(k) else " · sans concession ici"
		if part < 0.0:
			return "aucune vente" + ici
		var n := int(round(mk.get(Jeu.joueur.name, 0.0)))
		return "vous : %d vente%s · %d %% du marché%s" % [n, "s" if n > 1 else "", int(round(100.0 * part)), ici]

	## 0.16a5 : le premier du quartier et vous, le reste est dans la barre.
	func _parts_bref(k: String) -> String:
		var mk: Dictionary = Jeu.world.market.get(k, {})
		if not mk.has("n"):
			return ""
		var tete = null
		for m in _parts_barre(k):
			if tete == null or m[1] > tete[1]:
				tete = m
		if tete == null:
			return "aucune vente"
		var moi := maxf(0.0, _part_joueur(k))
		if tete[2] == Jeu.joueur.name:
			return "vous menez : %d %%" % int(round(100.0 * tete[1]))
		return "%s %d %% · vous %d %%" % [tete[2], int(round(100.0 * tete[1])), int(round(100.0 * moi))]

	## [couleur, part, nom] de chacun dans les ventes du quartier au dernier trimestre.
	func _parts_barre(k: String) -> Array:
		var mk: Dictionary = Jeu.world.market.get(k, {})
		var total := 0.0
		for c in Jeu.world.companies:
			if c != null:
				total += mk.get(c.name, 0.0)
		var out := []
		if total > 0.0:
			for c in Jeu.world.companies:
				if c != null and mk.get(c.name, 0.0) > 0.0:
					out.append([Jeu.couleur(c), mk[c.name] / total, c.name])
		return out

	## Part d'une marque dans les ventes de toute la ville au dernier trimestre (-1 : aucune vente connue).
	func _part_ville(c) -> float:
		var a := 0.0
		var total := 0.0
		for k in Jeu.world.market:
			for x in Jeu.world.companies:
				if x != null:
					var n: float = Jeu.world.market[k].get(x.name, 0.0)
					total += n
					if x == c:
						a += n
		return a / total if total > 0.0 else -1.0


# ----------------------------------------------------------------------------- circuit d'essai (0.10a12)
## Au circuit d'essai, les prototypes du joueur (modèles en développement) tournent sur l'anneau, plus vite dans les
## lignes droites ; à défaut, ses modèles les plus récents (deux voitures au plus). De temps en temps, un imprévu :
## panne de moteur (la voiture se range au bord et fume, puis repart) ou tête-à-queue dans un virage (elle tourne
## sur elle-même dans l'herbe, soulève de la poussière, puis reprend la piste). Plus la voiture est fiable, plus c'est
## rare : un prototype, pas encore mis au point, casse plus souvent.
func _rouler_essais(delta: float) -> void:
	if ville.circuit.is_empty() or not Jeu.fondee() or Jeu.joueur == null:
		if not _essais.is_empty():
			_vider_essais()
		return
	if _incidents == null:
		_incidents = preload("res://jeu/incidents_circuit.gd").new(ville)
	var modeles := _modeles_essai()
	var cle := "%s|%s" % [Jeu.teinte, ",".join(modeles.map(func(x): return x[0].name + str(x[1])))]
	if cle != _essais_cle:
		_vider_essais()
		_essais_cle = cle
		var places := [["piste", 0.95, -0.045, 0.0], ["piste", 0.8, 0.045, 0.5]]
		var trace: PackedVector2Array = ville.circuit["piste"]
		var cumul := PackedFloat32Array([0.0])
		for i in trace.size():
			cumul.append(cumul[-1] + trace[i].distance_to(trace[(i + 1) % trace.size()]))
		for k in mini(modeles.size(), places.size()):
			var m: T.Model = modeles[k][0]
			var pl: Array = places[k]
			var chemin := Jeu.sprite_voiture(Jeu.joueur, m.spec.body, m)
			var sp := _sprite_vehicule(chemin)
			sp.set_meta("marque", Jeu.couleur(Jeu.joueur))
			var an := D.START_YEAR + int(Jeu.sortie_prevue(m) / 4)
			var fiche: String = ("Prototype de la %s en essais, sortie prévue en %d" % [m.name, an]) if modeles[k][1] \
					else ("Essais au circuit : " + _fiche_voiture(Jeu.joueur, m))
			sp.set_meta("fiche", fiche)
			_peindre(sp, chemin, Jeu.couleur(Jeu.joueur))
			ville.objets.add_child(sp)
			var fiab: float = Moteur.scores(m.spec, Jeu.joueur, Jeu.world, m.q_mature)["fiab"]
			var a := {"sp": sp, "trace": trace, "cumul": cumul, "longueur": cumul[-1], "s": cumul[-1] * pl[3],
					"v": pl[1], "vc": pl[1], "decal0": pl[2], "decal": pl[2], "etat": "roule", "fiab": fiab,
					"fiche": fiche, "nom": m.name, "spin": 0.0, "fumee": 0.0}
			a["minuteur"] = _delai_incident(a)
			_essais.append(a)
	var courbe: Array = ville.circuit["courbe"]
	var centre: Vector2 = Rect2(ville.circuit["rect"]).get_center()
	var w: float = Ville.PISTE_LARGEUR
	for a in _essais:
		if not is_instance_valid(a["sp"]):
			continue
		var sp: Sprite2D = a["sp"]
		var t: PackedVector2Array = a["trace"]
		var cu: PackedFloat32Array = a["cumul"]
		var n := t.size()
		var k := clampi(cu.bsearch(a["s"]) - 1, 0, n - 1)
		var d0 := (t[(k + 1) % n] - t[k]).normalized()
		var normale := Vector2(-d0.y, d0.x)
		var dehors: float = 1.0 if (t[k] - centre).dot(normale) > 0.0 else -1.0
		var vise: float = a["v"] * (0.62 if courbe[k] else 1.0)
		var decal_vise: float = a["decal0"]
		var reac := 1.5
		match String(a["etat"]):
			"roule":
				a["minuteur"] -= delta
				if a["minuteur"] <= 0.0:
					provoquer_incident(a, "tete" if courbe[k] and _rng.randf() < 0.6 else "panne")
			"ralentit":
				vise = 0.0
				reac = 1.2
				decal_vise = dehors * (w / 2.0 + 0.09)
				if a["vc"] < 0.03:
					a["etat"] = "arret"
					a["vc"] = 0.0
					a["minuteur"] = _rng.randf_range(9.0, 14.0)
					sp.set_meta("fiche", "%s : panne de moteur, l'équipe du circuit s'en occupe" % a["nom"])
			"tete":
				vise = 0.0
				reac = 2.4
				decal_vise = dehors * (w / 2.0 + 0.15)
				a["minuteur"] -= delta
				a["spin"] += delta * TAU * 1.6 * clampf(a["vc"] / 0.4 + 0.3, 0.3, 1.3)
				a["fumee"] -= delta
				if a["fumee"] <= 0.0 and a["vc"] > 0.05:
					a["fumee"] = 0.05
					_incidents.emettre(sp.position + Vector2(_rng.randf_range(-14, 14), -4), Color(0.66, 0.58, 0.44, 0.75),
							_rng.randf_range(8.0, 13.0), 1.4, Vector2(_rng.randf_range(-10, 10), -12))
				if a["minuteur"] <= 0.0:
					a["etat"] = "arret"
					a["vc"] = 0.0
					a["minuteur"] = _rng.randf_range(4.0, 6.0)
			"arret":
				vise = 0.0
				a["vc"] = 0.0
				decal_vise = a["decal"]
				a["minuteur"] -= delta
				a["fumee"] -= delta
				if a.get("panne", false) and a["fumee"] <= 0.0 and a["minuteur"] > 1.5:
					a["fumee"] = 0.08
					var av := Ville.ecran(d0.x, d0.y).normalized()
					_incidents.emettre(sp.position + av * 16.0 + Vector2(_rng.randf_range(-3, 3), -16), Color(0.22, 0.21, 0.2, 0.75),
							_rng.randf_range(6.0, 9.0), 3.0, Vector2(10, -30))
				if a["minuteur"] <= 0.0:
					a["etat"] = "repart"
			"repart":
				vise = minf(vise, 0.45)
				a["spin"] = lerpf(a["spin"], round(a["spin"] / TAU) * TAU, clampf(delta * 3.0, 0.0, 1.0))
				if absf(a["decal"] - a["decal0"]) < 0.01:
					a["etat"] = "roule"
					a["spin"] = 0.0
					a["panne"] = false
					a["minuteur"] = _delai_incident(a)
					sp.set_meta("fiche", a["fiche"])
		a["vc"] = lerpf(a["vc"], vise, clampf(delta * reac, 0.0, 1.0))
		a["decal"] = lerpf(a["decal"], decal_vise, clampf(delta * (1.6 if a["etat"] != "repart" else 0.9), 0.0, 1.0))
		a["s"] = fposmod(a["s"] + delta * a["vc"], a["longueur"])
		k = clampi(cu.bsearch(a["s"]) - 1, 0, n - 1)
		var p0 := t[k]
		var p1 := t[(k + 1) % n]
		var l := maxf(cu[k + 1] - cu[k], 1e-4)
		var dir := (p1 - p0).normalized()
		var f: float = (float(a["s"]) - cu[k]) / l
		var decal: float = a["decal"]
		var p := p0.lerp(p1, f) + Vector2(-dir.y, dir.x) * decal
		sp.position = Ville.ecran(p.x, p.y)
		var cap: float = atan2(dir.y, dir.x) + float(a["spin"])
		if sp.hframes > 1:
			sp.frame = posmod(int(round(cap / (TAU / 16.0))), 16)
		else:
			sp.flip_h = Ville.ecran(cos(cap), sin(cap)).x > 0
	_incidents.avancer(delta)


## Secondes avant le prochain imprévu d'une voiture d'essai : de 30 s à peine (voiture fragile) à deux minutes.
func _delai_incident(a: Dictionary) -> float:
	return _rng.randf_range(0.6, 1.4) * (25.0 + 0.95 * clampf(float(a["fiab"]), 0.0, 100.0))


## Déclenche un imprévu (« panne » ou « tete ») sur une voiture d'essai ; aussi pour les essais et les captures.
func provoquer_incident(a: Dictionary, quoi: String) -> void:
	var sp: Sprite2D = a["sp"]
	if quoi == "panne":
		a["etat"] = "ralentit"
		a["panne"] = true
		sp.set_meta("fiche", "%s : le moteur tousse, la voiture se range" % a["nom"])
	else:
		a["etat"] = "tete"
		a["panne"] = false
		a["minuteur"] = 1.5
		sp.set_meta("fiche", "%s : tête-à-queue dans le virage, plus de peur que de mal" % a["nom"])


## [modèle, prototype ?] : d'abord ceux en développement, puis les plus récents au catalogue.
func _modeles_essai() -> Array:
	var out := []
	for m in Jeu.joueur.in_dev():
		out.append([m, true])
	var actifs: Array = Jeu.joueur.active_models()
	actifs.sort_custom(func(x, y): return x.launch_t > y.launch_t)
	for m in actifs:
		out.append([m, false])
	return out.slice(0, 2)


func _vider_essais() -> void:
	for a in _essais:
		if is_instance_valid(a["sp"]):
			a["sp"].queue_free()
	_essais.clear()
	_essais_cle = ""

