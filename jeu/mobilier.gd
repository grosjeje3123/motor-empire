# Mobilier urbain : réverbères le long des rues et de la digue, bancs sur les places, les squares, les parvis et le
# front de mer, boîtes aux lettres, colonnes d'affichage, bornes-fontaines. Dessins : outils/mobilier/generer.py.
# Posés une fois, d'après la carte (rien n'est tiré au hasard à l'exécution) ; masqués de loin, comme les piétons :
# à cette distance ils seraient plus petits qu'un pixel et coûteraient pour rien.
extends RefCounted

const Ville = preload("res://ville/ville.gd")

const ZOOM_MINI := 0.2
const ECHELLE := 0.5                 # les dessins sont au double de leur taille d'affichage
## Le pied de chaque objet dans son dessin.
const PIEDS := {
	"reverbere": Vector2(67.8, 265.2),
	"banc_face": Vector2(39.1, 57.5),
	"banc_dos": Vector2(39.1, 57.5),
	"boite_lettres": Vector2(28.7, 82.6),
	"colonne": Vector2(75.6, 202.6),
	"fontaine": Vector2(39.1, 82.6),
	# 0.14a3 : le mobilier par époque (planche de GPT, outils/epoque/decouper.py)
	"reverbere_ancien": Vector2(30.0, 248.9),
	"reverbere_moderne": Vector2(19.0, 275.9),
	"feu_tricolore": Vector2(20.5, 218.0),
	"panneau_ancien": Vector2(63.5, 194.9),
	"sens_interdit": Vector2(28.5, 179.4),
	"abribus": Vector2(39.0, 194.9),
	"cabine": Vector2(57.0, 202.6),
	"pompe_ancienne": Vector2(35.5, 171.7),
	"pompe_moderne": Vector2(41.0, 144.7),
	"vespasienne": Vector2(61.5, 191.0),
	"kiosque": Vector2(82.0, 229.6),
	"horloge": Vector2(36.5, 248.9),
	"poteau_bois": Vector2(71.0, 330.0),
	"poteau_beton": Vector2(64.0, 330.0),
	"poubelle": Vector2(26.5, 75.2),
	"panneau_affichage": Vector2(19.5, 218.0),
	# 0.15a1 : le mobilier de 1960–1975 (planche de GPT, outils/epoque/decouper.py … 70)
	"reverbere_crosse": Vector2(29.0, 302.9),
	"reverbere_boule": Vector2(33.5, 218.0),
	"feu_potence": Vector2(26.5, 248.9),
	"panneau_limitation": Vector2(43.5, 187.1),
	"panneau_cedez": Vector2(52.5, 179.4),
	"parcmetre": Vector2(20.5, 117.7),
	"cabine_alu": Vector2(58.5, 202.6),
	"abribus_70": Vector2(217.5, 194.9),
	"boite_jaune": Vector2(32.0, 121.5),
	"corbeille": Vector2(30.0, 86.8),
	"banc_beton": Vector2(91.0, 82.9),
	"panneau_4x3": Vector2(103.5, 218.0),
	"pompe_70": Vector2(57.0, 148.5),
	"borne_incendie": Vector2(21.5, 71.3),
	"jardiniere": Vector2(72.0, 71.3),
	"transformateur": Vector2(61.0, 129.2),
}
## 0.14a3 : l'année où le premier réverbère d'un quartier est remplacé par un réverbère moderne à crosse ; les autres
## suivent sur trois ans, dans un ordre fixé par leur place. Le centre d'abord, les corons en dernier.
const MODERNISATION := {"centre": 1955.0, "touristique": 1956.0, "bourgeois": 1957.0, "residentiel": 1957.5, "industriel": 1958.0, "ouvrier": 1958.5}
## La lanterne du réverbère moderne, depuis son pied, à l'écran.
const TETE_MODERNE := Vector2(55.5, -121.8)

## 0.15a1 : l'année où un quartier commence à recevoir les grands mâts à crosse d'acier (un réverbère sur deux,
## étalés sur quatre ans) ; le mât est plus haut, sa lanterne plus loin au-dessus de la chaussée.
const CROSSE := {"centre": 1964.0, "industriel": 1965.0, "touristique": 1966.0, "bourgeois": 1967.0, "residentiel": 1968.0, "ouvrier": 1969.0}
const TETE_CROSSE := Vector2(70.0, -141.5)

## 0.15a7 : les réclames en ville (outils/epoque/reclames.py). Celles de 1950 laissent la place, entre 1955 et 1960, à
## celles des appareils et des vacances. _u : le long d'une rue qui descend vers la droite ; _v : l'autre sens.
const RECLAMES := [["verlune", "blanciel", "chicoree", "velorive"], ["ondelys", "telenord", "frilene", "vacances"]]
const PIED_RECLAME := Vector2(48.5, 208.0)

var sprites: Array = []
var crosses: Array = []              # réverbère par réverbère : l'année de son mât à crosse (INF : il n'en reçoit pas)
var _a_crosse: Array = []            # réverbère par réverbère : mât à crosse posé ?
var reverberes: Array = []           # les seuls réverbères, pour les allumer à la mauvaise saison
var halos: Array = []                # lueur de la lanterne et flaque de lumière au sol, créées au premier allumage
var allumes := false
var _etat: Array = []                # réverbère par réverbère : allumé ?
var _file: Array = []                # réverbères qui restent à basculer
var compte := {}                     # type -> nombre posé (pour les contrôles)
var visibles := true
var economie := false               # pas de halos autour des réverbères
var _ville: Ville
var annee := -1.0                    # l'année montrée (vieillir)
var dates: Array = []                # [dessin, de, à] : le mobilier qui arrive ou qui s'en va avec les années
var modernes: Array = []             # réverbère par réverbère : l'année de son remplacement
var _est_moderne: Array = []         # réverbère par réverbère : remplacé ?
var _quartier := ""                  # quartier du réverbère qu'on pose


func _init(ville: Ville) -> void:
	_ville = ville
	_reverberes()
	_digue()
	_places()
	_carrefours()
	_epoque()
	_est_moderne.resize(reverberes.size())
	_est_moderne.fill(false)
	_a_crosse.resize(reverberes.size())
	_a_crosse.fill(false)
	vieillir(1950.0)


## Montre ou masque le mobilier selon le zoom.
func regler(zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI
	if voir == visibles:
		return
	visibles = voir
	for sp in sprites:
		sp.visible = voir and sp.get_meta("present", true)
	for i in halos.size():
		halos[i].visible = voir and _etat[i / 2] and not economie


func economiser(oui: bool) -> void:
	if oui == economie:
		return
	economie = oui
	for i in halos.size():
		halos[i].visible = visibles and _etat[i / 2] and not economie


## Les réverbères s'allument et s'éteignent l'un après l'autre, en cinq secondes, pas tous ensemble.
func avancer(delta: float) -> void:
	if _file.is_empty():
		return
	if halos.is_empty():                 # jamais allumés : rien à éteindre
		_file.clear()
		return
	var n := maxi(1, int(ceil(reverberes.size() * delta / 5.0)))
	for k in mini(n, _file.size()):
		var i: int = _file.pop_back()
		_etat[i] = allumes
		for h in [halos[2 * i], halos[2 * i + 1]]:
			h.visible = visibles and allumes and not economie


var _mat_lueur: CanvasItemMaterial
var _sur_neige := false

## 0.17a1 : sur la neige, la lumière ajoutée saturait en disques blancs. La lueur s'y mélange au lieu de s'ajouter : la
## neige se teinte de jaune au pied des réverbères.
func enneiger(oui: bool) -> void:
	if oui == _sur_neige or halos.is_empty():
		return
	_sur_neige = oui
	for h in halos:
		h.material = null if oui else _mat_lueur
		h.modulate.a = (0.62 if oui else 1.0) if h.has_meta("lueur") else (0.55 if oui else 0.32)


## Allume ou éteint les réverbères (automne et hiver). Les lueurs sont des dessins ajoutés à la lumière de la scène,
## rangés en profondeur avec leur réverbère : un immeuble placé devant les cache.
func allumer(oui: bool) -> void:
	if oui == allumes:
		return
	allumes = oui
	if oui and halos.is_empty():
		var g := Gradient.new()
		g.set_color(0, Color(1.0, 0.86, 0.55, 0.85))
		g.set_color(1, Color(1.0, 0.78, 0.42, 0.0))
		var tex := GradientTexture2D.new()
		tex.gradient = g
		tex.fill = GradientTexture2D.FILL_RADIAL
		tex.fill_from = Vector2(0.5, 0.5)
		tex.fill_to = Vector2(1.0, 0.5)
		tex.width = 96
		tex.height = 96
		var mat := CanvasItemMaterial.new()
		mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		_mat_lueur = mat
		# la même lueur en image : elle a sa place dans l'atlas de la vue lointaine
		var lueur: Texture2D = load("res://assets/mobilier/lueur.png") if ResourceLoader.exists("res://assets/mobilier/lueur.png") else null
		# 0.10a18 : les flaques de lumière au pied des réverbères vont sur une couche du sol, sous les objets : mêmes
		# texture et matériau, à la suite, la carte graphique les trace d'un coup (rangées en profondeur, chacune coûtait
		# un appel de dessin). Les lueurs des lanternes restent rangées avec leur réverbère, qu'un immeuble devant cache.
		var couche := Node2D.new()
		couche.name = "LueursAuSol"
		_ville.add_child(couche)
		_ville.move_child(couche, _ville.objets.get_index())
		for sp in reverberes:
			# la lanterne est à 113 unités au-dessus du pied ; la flaque de lumière, au pied, aplatie par la perspective
			for forme in [[Vector2(0.5, -113.5), Vector2(0.95, 0.95), 1.0], [Vector2(0.0, -4.0), Vector2(2.6, 1.3), 0.32]]:
				var h := Sprite2D.new()
				h.texture = lueur if lueur != null else tex
				h.material = mat
				if forme[2] >= 1.0:
					h.set_meta("lueur", true)    # 0.11a6 : de loin, la lanterne passe par l'atlas commun (ville/echelles.gd)
				h.scale = forme[1]
				h.position = sp.position + Vector2(0, 0.1)
				h.offset = (forme[0] - Vector2(0, 0.1)) / forme[1]
				h.modulate = Color(1, 1, 1, forme[2])
				h.visible = false
				if forme[2] < 1.0:
					couche.add_child(h)
				else:
					sp.get_parent().add_child(h)
				halos.append(h)
		_etat.resize(reverberes.size())
		_etat.fill(false)
		for i in reverberes.size():
			if _est_moderne[i]:
				_placer_halo(i)
	# l'ordre d'allumage : tiré une fois pour toutes (le même à chaque partie)
	_file = range(reverberes.size())
	var r := RandomNumberGenerator.new()
	r.seed = 1951
	for i in range(_file.size() - 1, 0, -1):
		var j := r.randi_range(0, i)
		var t: int = _file[i]
		_file[i] = _file[j]
		_file[j] = t


## Pose un objet, le pied au point p du plan. miroir : le dessin retourné (un banc le long de v au lieu de u).
## « de », « a » (0.14a3) : l'objet n'est là que de l'année « de » à l'année « a ».
func _poser(nom: String, p: Vector2, miroir := false, de := 0.0, a := 9999.0) -> void:
	var pied := Ville.ecran(p.x, p.y)
	var garde: String = _ville._courante
	_ville._courante = ""
	var sp: Sprite2D = _ville._image("res://assets/mobilier/%s.png" % nom, pied, pied, PIEDS.get(nom, PIED_RECLAME), ECHELLE, miroir)
	_ville._courante = garde
	sprites.append(sp)
	if de > 0.0 or a < 9999.0:
		dates.append([sp, de, a])
	if nom == "reverbere":
		reverberes.append(sp)
		# l'année de son remplacement : celle de son quartier, plus jusqu'à trois ans selon sa place
		var h := absi(int(p.x * 9176.0) * 73856093 ^ int(p.y * 9176.0) * 19349663)
		modernes.append(float(MODERNISATION.get(_quartier, 1957.0)) + 3.0 * float(h % 100) / 100.0)
		crosses.append(float(CROSSE.get(_quartier, 1967.0)) + 4.0 * float((h / 100) % 100) / 100.0 if (h / 7) % 2 == 0 else INF)
	compte[nom] = compte.get(nom, 0) + 1


# ----------------------------------------------------------------------------- le mobilier par époque (0.14a3)
## Met le mobilier à l'année : ce qui n'existe pas encore ou plus est caché, les réverbères dont l'heure est venue
## deviennent des réverbères modernes (et inversement si la partie est reprise plus tôt).
func vieillir(an: float) -> void:
	if is_equal_approx(an, annee):
		return
	annee = an
	for d in dates:
		var sp: Sprite2D = d[0]
		var present: bool = an >= float(d[1]) and an < float(d[2])
		sp.set_meta("present", present)
		sp.visible = visibles and present
	for i in reverberes.size():
		var veut: bool = an >= float(modernes[i])
		var crosse: bool = an >= float(crosses[i])
		if veut == _est_moderne[i] and crosse == _a_crosse[i]:
			continue
		_est_moderne[i] = veut
		_a_crosse[i] = crosse
		var sp: Sprite2D = reverberes[i]
		var nom := "reverbere_crosse" if crosse else ("reverbere_moderne" if veut else "reverbere")
		sp.texture = load("res://assets/mobilier/%s.png" % nom)
		sp.offset = -PIEDS[nom]
		if _ville.echelles != null:
			_ville.echelles._matiere(sp)
		_placer_halo(i)


## Nombre de réverbères modernes (pour les contrôles).
func compte_modernes() -> int:
	return _est_moderne.count(true)


## Nombre de mâts à crosse des années 60 (pour les contrôles).
func compte_crosses() -> int:
	return _a_crosse.count(true)


## La lueur d'un réverbère suit sa lanterne : en haut du fût, ou au bout de la crosse du réverbère moderne.
func _placer_halo(i: int) -> void:
	if halos.size() <= 2 * i + 1:
		return
	var h: Sprite2D = halos[2 * i]
	var lanterne: Vector2 = TETE_CROSSE if _a_crosse[i] else (TETE_MODERNE if _est_moderne[i] else Vector2(0.5, -113.5))
	h.offset = (lanterne - Vector2(0, 0.1)) / h.scale
	var sol: Sprite2D = halos[2 * i + 1]
	sol.offset = (Vector2(lanterne.x * 0.8 if _est_moderne[i] or _a_crosse[i] else 0.0, -4.0) - Vector2(0, 0.1)) / sol.scale


## Les réclames : au fond des terrains à vendre, des places et des squares, le long du trottoir, face à qui regarde la
## ville. Ailleurs, les immeubles d'en face les cacheraient.
func _reclames() -> void:
	for c: Vector2i in _ville.urbain:
		var a: Dictionary = _ville.urbain[c]
		var d: String = _ville.decors.get(c, "")
		if not (a.get("usage", "") == "concession" or d in ["place", "square", "jardin", "terrain_vague"]):
			continue
		var h := absi((c.x * 49979687) ^ (c.y * 19349663)) / 3
		var coin := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y))
		for x in [["u", Vector2(0.30 + 0.1 * float(h % 5), -0.03), 0], ["v", Vector2(-0.03, 0.30 + 0.1 * float(h / 5 % 5)), 1]]:
			if (h / 7 + int(x[2])) % 3 == 0:
				continue                         # un côté sur trois reste nu
			var change := 1955.0 + float((h / 11 + 2 * int(x[2])) % 6)
			_poser("reclame_%s_%s" % [RECLAMES[0][(h / 13 + int(x[2])) % 4], x[0]], coin + x[1], false, 0.0, change)
			_poser("reclame_%s_%s" % [RECLAMES[1][(h / 17 + int(x[2])) % 4], x[0]], coin + x[1], false, change)


## Ce que la décennie ajoute et retire aux coins des pâtés de maisons : feux tricolores au centre (1955), cabines
## téléphoniques (1956), abribus (1958), sens interdits (1953) ; les vespasiennes disparaissent (1957), les vieilles
## flèches émaillées aussi (1958). Une horloge et une corbeille sur la place, un kiosque à journaux sur les parvis,
## une pompe à essence devant l'atelier de mécanique : à bras jusqu'en 1955, électrique ensuite.
func _epoque() -> void:
	_reclames()
	for c: Vector2i in _ville.urbain:
		var a: Dictionary = _ville.urbain[c]
		if a.has("usage") or _ville.decors.has(c):
			continue
		var q: String = a.get("quartier", "")
		var h := absi((c.x * 83492791) ^ (c.y * 49979687))
		var coin := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y))
		if q == "centre" and h % 4 == 0:
			_poser("feu_tricolore", coin + Vector2(-0.03, 1.03), false, 1955.0)
		elif q in ["centre", "touristique", "residentiel", "bourgeois"] and h % 7 == 1:
			_poser("cabine", coin + Vector2(0.10, 1.035), false, 1956.0, 1970.0)
			_poser("cabine_alu", coin + Vector2(0.10, 1.035), false, 1970.0)
		elif q != "industriel" and h % 6 == 2:
			_poser("abribus", coin + Vector2(0.52, 1.04), false, 1958.0, 1968.0)
			_poser("abribus_70", coin + Vector2(0.52, 1.04), false, 1968.0)
		elif q in ["centre", "ouvrier"] and h % 9 == 3:
			_poser("vespasienne", coin + Vector2(0.24, 1.04), false, 0.0, 1957.0)
		elif h % 8 == 4:
			_poser("sens_interdit", coin + Vector2(1.03, -0.03), false, 1953.0)
		elif h % 10 == 5:
			_poser("panneau_ancien", coin + Vector2(-0.03, -0.03), false, 0.0, 1958.0)
		# 0.15a1 : ce que les années 60 et 70 ajoutent — un second tirage, indépendant du premier, pour que ces objets
		# s'ajoutent à ceux de la décennie précédente au lieu de les remplacer
		var h2 := absi((c.x * 19349663) ^ (c.y * 83492791))
		if q in ["centre", "bourgeois"] and h2 % 5 == 0:
			_poser("feu_potence", coin + Vector2(1.03, 1.03), false, 1964.0)
		elif h2 % 8 == 1:
			_poser("panneau_limitation", coin + Vector2(1.03, 0.20), false, 1962.0)
		elif h2 % 9 == 2:
			_poser("panneau_cedez", coin + Vector2(0.20, -0.03), false, 1963.0)
		elif q in ["ouvrier", "industriel", "residentiel"] and h2 % 10 == 3:
			_poser("panneau_4x3", coin + Vector2(0.30, -0.04), false, 1964.0)
		elif q in ["residentiel", "ouvrier", "bourgeois"] and h2 % 11 == 4:
			_poser("transformateur", coin + Vector2(1.035, 0.70), false, 1963.0)
		elif h2 % 7 == 5:
			_poser("borne_incendie", coin + Vector2(1.03, 0.45), false, 1961.0)
		if q == "centre" and h2 % 3 == 1:
			for k in 3:
				_poser("parcmetre", coin + Vector2(0.28 + 0.07 * k, 1.03), false, 1968.0)
		if q in ["centre", "touristique"] and h2 % 4 == 3:
			_poser("jardiniere", coin + Vector2(0.80, 1.035), false, 1970.0)
			_poser("corbeille", coin + Vector2(0.90, 1.03), false, 1965.0)
	for c: Vector2i in _ville.decors:
		var o := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y))
		if _ville.decors[c] == "place":
			_poser("horloge", o + Vector2(0.76, 0.70))
			_poser("poubelle", o + Vector2(0.90, 0.66), false, 0.0, 1965.0)
			_poser("corbeille", o + Vector2(0.90, 0.66), false, 1965.0)
			_poser("reverbere_boule", o + Vector2(0.24, 0.30), false, 1970.0)
			_poser("reverbere_boule", o + Vector2(0.70, 0.24), false, 1970.0)
			_poser("banc_beton", o + Vector2(0.30, 0.42), false, 1966.0)
	for am in _ville.amenagements:
		if am[0] == "parvis" and (am[1] as Rect2).size.x > 0.5:
			var r: Rect2 = am[1]
			_poser("kiosque", r.position + r.size * Vector2(0.30, 0.55))
	for c: Vector2i in _ville.equip_cases:
		if _ville.equip_cases[c] == "atelier":
			var o := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y)) + Vector2(0.80, 1.035)
			_poser("pompe_ancienne", o, false, 0.0, 1955.0)
			_poser("pompe_moderne", o, false, 1955.0, 1968.0)       # 0.15a1 : le garage de 1968 a sa pompe dans son dessin


## Banc le long de u (il regarde vers +v, ou vers -v si de_dos) ou le long de v (miroir : il regarde vers +u / -u).
## p : le milieu du banc.
func _banc(p: Vector2, selon_v: bool, de_dos: bool) -> void:
	# le dessin part d'un bout du banc (1,9 m de long, soit 0,069 côté d'îlot) : on recule d'une demi-longueur
	var demi := 0.5 * 1.9 * 1.4 / Ville.BLOC_M
	var depart := p - (Vector2(0, demi) if selon_v else Vector2(demi, 0))
	_poser("banc_dos" if de_dos else "banc_face", depart, selon_v)


## Un réverbère par pâté de maisons et par trottoir, en quinconce d'un côté à l'autre de la rue.
func _reverberes() -> void:
	for v in _ville.voies:
		if not _ville.bordee(v) or _ville.interne(v):       # pas de réverbère sous l'usine Adler (0.10a18)
			continue
		var a: Vector2i = v["a"]
		var b: Vector2i = v["b"]
		if b.x < a.x or b.y < a.y:
			var t := a
			a = b
			b = t
		var selon_u := a.y == b.y
		var k := a.y if selon_u else a.x
		var vo := Ville.voie(selon_u, k)
		if vo["type"] in ["ruelle", "promenade", "rurale"]:
			continue
		var pa := Ville.noeud(a)
		var pb := Ville.noeud(b)
		for cote in [-1, 1]:
			var c := Vector2i(a.x, k - 1 if cote < 0 else k) if selon_u else Vector2i(k - 1 if cote < 0 else k, a.y)
			if not _ville.urbain.has(c):
				continue
			var d: float = vo["decalage"] + cote * (vo["ecart"] / 2.0 + 0.010)
			var p := pa.lerp(pb, 0.32 if cote < 0 else 0.68) + (Vector2(0, d) if selon_u else Vector2(d, 0))
			_quartier = String(_ville.urbain[c].get("quartier", ""))
			_poser("reverbere", p)


## Front de mer : réverbères au bord de la digue, bancs tournés vers le large.
func _digue() -> void:
	for r: Rect2 in _ville.digues:
		var v := r.position.y + 0.20
		_quartier = "touristique"
		while v < r.end.y:
			_poser("reverbere", Vector2(r.end.x - 0.03, v))
			v += 0.55
		v = r.position.y + 0.475
		while v < r.end.y - 0.1:
			_banc(Vector2(r.position.x + 0.02, v), true, false)
			v += 0.55


## Places, squares, jardins et parvis : des bancs, et sur la place du marché une colonne d'affichage.
func _places() -> void:
	for c: Vector2i in _ville.decors:
		var o := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y))
		match _ville.decors[c]:
			"place":
				_banc(o + Vector2(0.30, 0.05), false, false)
				_banc(o + Vector2(0.72, 0.05), false, false)
				_banc(o + Vector2(0.05, 0.30), true, false)
				_poser("colonne", o + Vector2(0.86, 0.62))
				_poser("boite_lettres", o + Vector2(0.97, 0.06))
			"square":
				_banc(o + Vector2(0.28, 0.08), false, false)
				_banc(o + Vector2(0.68, 0.08), false, false)
				_banc(o + Vector2(0.08, 0.34), true, false)
				_banc(o + Vector2(0.08, 0.70), true, false)
				_poser("fontaine", o + Vector2(0.50, 0.52))
			"jardin":
				_banc(o + Vector2(0.50, 0.10), false, false)
	for am in _ville.amenagements:
		if am[0] != "parvis":
			continue
		var r: Rect2 = am[1]
		if r.size.x >= r.size.y and r.size.x > 0.5:
			# parvis allongé selon u, devant une façade : deux bancs adossés au bâtiment
			_banc(Vector2(r.position.x + r.size.x * 0.14, r.position.y + 0.025), false, false)
			_banc(Vector2(r.position.x + r.size.x * 0.86, r.position.y + 0.025), false, false)
		elif r.size.y > 0.5:
			_banc(Vector2(r.position.x + 0.025, r.position.y + r.size.y * 0.14), true, false)
			_banc(Vector2(r.position.x + 0.025, r.position.y + r.size.y * 0.86), true, false)


## Aux coins de certains pâtés de maisons : boîte aux lettres, colonne d'affichage (centre et bord de mer),
## borne-fontaine (quartier ouvrier). Le choix dépend de la case, pas du hasard : la ville est la même à chaque partie.
func _carrefours() -> void:
	for c: Vector2i in _ville.urbain:
		var a: Dictionary = _ville.urbain[c]
		if a.has("usage") or _ville.decors.has(c):
			continue
		var q: String = a.get("quartier", "")
		var h := absi((c.x * 73856093) ^ (c.y * 19349663))
		var coin := Vector2(Ville.bloc_u(c.x), Ville.bloc_v(c.y))
		if q in ["centre", "touristique"] and h % 6 == 0:
			_poser("colonne", coin + Vector2(1.0 + 0.03, 1.0 + 0.03))
		elif q != "industriel" and h % 5 == 1:
			_poser("boite_lettres", coin + Vector2(1.0 + 0.025, -0.025), false, 0.0, 1962.0)
			_poser("boite_jaune", coin + Vector2(1.0 + 0.025, -0.025), false, 1962.0)      # 0.15a1 : les boîtes passent au jaune
		elif q == "ouvrier" and h % 4 == 2:
			_poser("fontaine", coin + Vector2(-0.025, 1.0 + 0.025))
