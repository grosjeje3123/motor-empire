# Environnement sonore : quatre ambiances en boucle mélangées selon ce que montre la carte (ville, bord de mer,
# usines, campagne), et les effets courts de l'interface. Chargé au démarrage (autoload « Sons »).
# Les sons sont synthétisés par outils/sons/generer_sons.py.
extends Node

const DOSSIER := "res://assets/sons/"
const AMBIANCES := ["ville", "mer", "usine", "campagne"]
const REGLAGES := "user://motor_empire_reglages.cfg"

var volume := 0.7:                 # 0 à 1
	set(v):
		volume = clampf(v, 0.0, 1.0)
		_appliquer()
var coupe := false:
	set(v):
		coupe = v
		_appliquer()

## 0.15a7 : la musique (outils/sons/generer_musique.py), un morceau par époque, qui joue puis laisse la ville parler.
const MUSIQUES := [[1950, "musique_1950"], [1960, "musique_1960"], [1968, "musique_1970"]]
const SILENCE := Vector2(35.0, 80.0)      # secondes de répit entre deux passages
var musique := 0.4:                # 0 à 1 ; 0 : pas de musique
	set(v):
		musique = clampf(v, 0.0, 1.0)
		_repit = minf(_repit, 0.5)
var _lecteur: AudioStreamPlayer
var _morceau := ""
var _repit := 3.0

var _amb := {}                     # nom -> AudioStreamPlayer
var _cible := {}                   # nom -> volume visé (0 à 1)
var _niveau := {}                  # nom -> volume courant
var _voix: Array = []              # lecteurs des effets
var _flux := {}
var _suivante := 0
var _dernier := {}                 # effet -> instant du dernier départ (ms), contre les rafales
var _horloge := 0.0


## Réglage gardé avec ceux du son : la première année d'une nouvelle partie est-elle guidée ?
var guide := true
## Saisons sur la ville : lumière, pluie, neige, réverbères allumés (0.9a5). À couper si la tablette peine.
var saisons := true
## Ombres portées des bâtiments et des arbres, ombres des nuages par beau temps (0.14a2).
var ombres := true
var economie := false            # mode économie : moins de passants et de voitures, effets de saison allégés
var economie_proposee := false    # déjà proposé une fois, sur un appareil qui peinait
# 0.10a18 : 30 images par seconde au plus. Une cadence régulière plutôt qu'une cadence haute qui varie (et la tablette
# chauffe moins, donc ne ralentit pas d'elle-même au bout d'un quart d'heure). Par défaut sur tablette.
var cadence_30 := OS.has_feature("mobile")
var grand_texte := OS.has_feature("mobile")      # 0.10a23 : textes agrandis de 15 % (par défaut sur tablette)
var cote_ouvert := true             # colonne des conseils et des offres, à gauche de la ville (0.10 : repliable)
var rendu := "original"          # rendu de la ville (jeu/rendu_ville.gd, PROFILS)
var finesse := 1.0               # finesse du dessin de la ville : 1, 0.83, 0.75, 0.67 ou 0.5
var fps := false                 # affiche les images par seconde dans un coin (pour juger la fluidité sur tablette)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	var cf := ConfigFile.new()
	if cf.load(REGLAGES) == OK:
		volume = float(cf.get_value("son", "volume", 0.7))
		coupe = bool(cf.get_value("son", "coupe", false))
		musique = float(cf.get_value("son", "musique", 0.4))
		guide = bool(cf.get_value("jeu", "guide", true))
		saisons = bool(cf.get_value("jeu", "saisons", true))
		ombres = bool(cf.get_value("jeu", "ombres", true))
		fps = bool(cf.get_value("jeu", "fps", false))
		rendu = String(cf.get_value("jeu", "rendu", "original"))
		finesse = float(cf.get_value("jeu", "finesse", 1.0))
		cote_ouvert = bool(cf.get_value("jeu", "cote_ouvert", true))
		economie = bool(cf.get_value("jeu", "economie", false))
		economie_proposee = bool(cf.get_value("jeu", "economie_proposee", false))
		cadence_30 = bool(cf.get_value("jeu", "cadence_30", OS.has_feature("mobile")))
		grand_texte = bool(cf.get_value("jeu", "grand_texte", OS.has_feature("mobile")))
	load("res://jeu/style.gd").echelle_texte = 1.15 if grand_texte else 1.0
	regler_cadence()
	for nom in AMBIANCES:
		var p := AudioStreamPlayer.new()
		var s = _charger("ambiance_" + nom)
		if s is AudioStreamOggVorbis:
			s.loop = true
		p.stream = s
		p.volume_db = -80.0
		add_child(p)
		_amb[nom] = p
		_cible[nom] = 0.0
		_niveau[nom] = 0.0
	_lecteur = AudioStreamPlayer.new()
	add_child(_lecteur)
	for i in 6:
		var p := AudioStreamPlayer.new()
		add_child(p)
		_voix.append(p)
	# tout bouton de l'interface fait entendre un clic, y compris ceux créés plus tard
	get_tree().node_added.connect(_sur_noeud)
	_appliquer()


func _charger(nom: String):
	if not _flux.has(nom):
		var chemin := DOSSIER + nom + ".ogg"
		_flux[nom] = load(chemin) if ResourceLoader.exists(chemin) else null
	return _flux[nom]


func _sur_noeud(n: Node) -> void:
	if n is BaseButton:
		(n as BaseButton).pressed.connect(jouer.bind("clic", 0.7))


func _appliquer() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_mute(bus, coupe)
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(0.0001, volume)))


func enregistrer() -> void:
	var cf := ConfigFile.new()
	cf.set_value("son", "volume", volume)
	cf.set_value("son", "coupe", coupe)
	cf.set_value("son", "musique", musique)
	cf.set_value("jeu", "guide", guide)
	cf.set_value("jeu", "saisons", saisons)
	cf.set_value("jeu", "ombres", ombres)
	cf.set_value("jeu", "fps", fps)
	cf.set_value("jeu", "rendu", rendu)
	cf.set_value("jeu", "finesse", finesse)
	cf.set_value("jeu", "cote_ouvert", cote_ouvert)
	cf.set_value("jeu", "economie", economie)
	cf.set_value("jeu", "economie_proposee", economie_proposee)
	cf.set_value("jeu", "cadence_30", cadence_30)
	cf.set_value("jeu", "grand_texte", grand_texte)
	cf.save(REGLAGES)


func regler_cadence() -> void:
	Engine.max_fps = 30 if cadence_30 else 0


## Joue un effet court. « force » de 0 à 1.
func jouer(nom: String, force: float = 1.0) -> void:
	var s = _charger(nom)
	if s == null:
		return
	var maintenant := Time.get_ticks_msec()
	if maintenant - int(_dernier.get(nom, -1000)) < 60:
		return                     # le même effet deux fois dans le même instant : une seule fois
	_dernier[nom] = maintenant
	var p: AudioStreamPlayer = _voix[_suivante]
	_suivante = (_suivante + 1) % _voix.size()
	p.stream = s
	p.volume_db = linear_to_db(clampf(force, 0.05, 1.5))
	p.play()


## Effet joué un peu plus tard (le téléphone après la caisse, par exemple).
func jouer_dans(nom: String, delai: float, force: float = 1.0) -> void:
	get_tree().create_timer(delai).timeout.connect(jouer.bind(nom, force))


## Son d'une commande du joueur, selon ce qu'elle fait et si elle a réussi.
func commande(ordre: Dictionary, reponse: Dictionary) -> void:
	if not reponse.get("ok", false):
		jouer("erreur")
		return
	match ordre.get("cmd", ""):
		"found", "dealer_open":
			jouer("chantier")
		"change_capacity":
			jouer("chantier" if int(ordre.get("delta", 0)) > 0 else "valider")
		"design_model", "modernize_model":
			jouer("klaxon", 0.8)
		"offer_accept":
			jouer("tampon")
		"offer_decline":
			jouer("froisse")
		"borrow", "market_study", "dealer_close", "retire":
			jouer("valider")


func _process(delta: float) -> void:
	_horloge -= delta
	if _horloge <= 0.0:
		_horloge = 0.2
		_melanger()
	_jouer_musique(delta)
	for nom in AMBIANCES:
		var p: AudioStreamPlayer = _amb[nom]
		if p.stream == null:
			continue
		_niveau[nom] = move_toward(_niveau[nom], _cible[nom], delta * 0.6)
		if _niveau[nom] > 0.004:
			if not p.playing:
				p.play(randf() * 20.0)
			p.volume_db = linear_to_db(_niveau[nom])
		elif p.playing:
			p.stop()


## Le morceau de l'époque : celui de l'année en cours, ou de 1950 à l'écran d'accueil.
func morceau_du_moment() -> String:
	var an := 1950
	var jeu := get_node_or_null("/root/Jeu")
	if jeu != null and jeu.world != null:
		an = jeu.world.year()
	var nom := ""
	for m in MUSIQUES:
		if an >= int(m[0]):
			nom = m[1]
	return nom


func _jouer_musique(delta: float) -> void:
	if _lecteur.playing:
		if musique <= 0.0:
			_lecteur.stop()
			_repit = 1.0
			return
		_lecteur.volume_db = move_toward(_lecteur.volume_db, linear_to_db(musique), delta * 30.0)
		return
	_repit -= delta
	if _repit > 0.0 or musique <= 0.0 or coupe:
		return
	_morceau = morceau_du_moment()
	var s = _charger(_morceau)
	if s != null:
		_lecteur.stream = s
		_lecteur.volume_db = linear_to_db(musique) - 18.0      # il entre doucement
		_lecteur.play()
	_repit = randf_range(SILENCE.x, SILENCE.y)


## Volume visé de chaque ambiance, d'après ce que la carte montre : plus on s'approche d'un lieu, plus on l'entend.
func _melanger() -> void:
	for nom in AMBIANCES:
		_cible[nom] = 0.0
	var carte = get_tree().get_first_node_in_group("carte")
	if carte == null or not is_instance_valid(carte) or carte.ville == null:
		return
	# dans la fenêtre d'un bâtiment : la ville par la fenêtre du bureau ; à l'usine, on entend l'atelier
	var principal = get_tree().get_first_node_in_group("principal")
	var dedans: String = principal.fenetre_ouverte if principal != null and "fenetre_ouverte" in principal else ""
	var dehors: bool = carte.is_visible_in_tree() and dedans == ""
	var presence := 1.0 if dehors else 0.3
	var z: float = carte.zoom
	var pres := clampf((z - 0.05) / 0.4, 0.0, 1.0)                   # 0 : vue d'ensemble ; 1 : au ras des toits
	var centre: Vector2 = carte.vers_monde(carte.size / 2.0)
	var portee: float = carte.ville.L * (5.0 - 2.5 * pres)
	var prox := {}
	for q in carte.ville.QUARTIERS:
		var d: float = centre.distance_to(carte.ville.centre_quartier(q))
		prox[q] = exp(-pow(d / portee, 2.0))
	var urbain: float = maxf(maxf(prox.get("centre", 0.0), prox.get("ouvrier", 0.0)), maxf(prox.get("residentiel", 0.0), prox.get("bourgeois", 0.0)))
	urbain = maxf(urbain, 0.6 * prox.get("touristique", 0.0))
	var partout := 0.0
	for q in prox:
		partout = maxf(partout, prox[q])
	_cible["ville"] = presence * urbain * (0.45 + 0.55 * pres)
	_cible["mer"] = presence * prox.get("touristique", 0.0) * (0.35 + 0.65 * pres) * 0.9 if carte.ville.ligne_cote >= 0 else 0.0
	_cible["usine"] = presence * prox.get("industriel", 0.0) * (0.3 + 0.7 * pres) * 0.85
	_cible["campagne"] = presence * clampf(1.0 - partout * (0.5 + 0.5 * pres), 0.0, 1.0) * 0.7
	if not dehors:
		_cible["mer"] = 0.0
		_cible["campagne"] = 0.0
	if dedans == "usine":
		_cible["usine"] = 0.7
