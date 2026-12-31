# Chantiers des constructions décidées par les constructeurs (0.9a9), d'après les planches GPT :
# - une concession qui ouvre est en travaux jusqu'à la fin du trimestre : terre et palissade sur le terrain, le
#   bâtiment qui monte, baraque, bétonnière, briques et ouvriers ; enseigne, drapeau et vitrine à la fin ;
# - une usine dont l'agrandissement est commandé (capacité livrée au trimestre suivant) a sa grue, ses accessoires,
#   et les halles du stade suivant qui montent mois après mois.
# Pure affaire d'image : le moteur compte la concession ouverte et la capacité livrée comme avant.
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const T = preload("res://moteur/types.gd")

var croissance                       # jeu/croissance.gd : textures et pose des accessoires
var concessions := {}                # id du terrain -> {"t", "sp", "decor", "cle"}
var usines := {}                     # usage -> {"decor", "modules", "cle"}
var demolitions := {}                # 0.18a1 : id de l'îlot qu'on rase -> [accessoires]
var _connues := {}                   # terrains déjà vus occupés (au chargement : pas de chantier)
var _pret := false
var _monde = null                    # la partie suivie : une autre partie repart sans chantier
var _ville: Ville


func _init(ville: Ville, cr) -> void:
	_ville = ville
	croissance = cr


func remettre() -> void:
	for id in concessions.keys():
		_finir_concession(id)
	for id in demolitions.keys():
		_finir_demolition(id)
	for u in usines.keys():
		_finir_usine(u)
	_connues.clear()
	_pret = false


## Appelé par la carte après chaque rafraîchissement : la liste des concessions posées (id -> Sprite2D).
func noter_concessions(posees: Dictionary) -> void:
	var w = Jeu.world
	if w == null:
		return
	if w != _monde:
		remettre()
		_monde = w
	var a_raser := {}
	for c in w.companies:
		if c != null and not c.bankrupt:
			for x in c.rachats:
				a_raser[x["lot"]] = true
	for id in a_raser:
		if not demolitions.has(id) and not _ville.parcelle(id).is_empty():
			demolitions[id] = _decor_demolition(id)
	for id in demolitions.keys():
		if not a_raser.has(id):
			_finir_demolition(id)
	for u in usines.values():
		u["cle"] = -1                                    # la carte vient de régler les usines : on reprend la main
	for id in posees:
		if not _connues.has(id):
			if _pret and not concessions.has(id):
				concessions[id] = {"t": w.t, "sp": posees[id], "decor": _decor_concession(id), "cle": -1}
		elif concessions.has(id) and concessions[id]["sp"] != posees[id]:
			concessions[id]["sp"] = posees[id]          # redessinée (vedette, teinte) : le chantier continue dessus
			concessions[id]["cle"] = -1
		if _pret and posees[id].get_meta("epoque", 1950) == 1973 and int(_connues.get(id, 1973)) < 1973 and not concessions.has(id):
			concessions[id] = {"t": w.t, "sp": posees[id], "decor": _decor_concession(id), "cle": -1}      # 0.16a2 : on reconstruit
		_connues[id] = posees[id].get_meta("epoque", 1950)
	for id in _connues.keys():
		if not posees.has(id):
			_connues.erase(id)
			if concessions.has(id):
				_finir_concession(id)
	_pret = true
	croissance.sol.queue_redraw()


func _decor_concession(id: String) -> Array:
	var a: Dictionary = _ville.parcelle(id)
	var c := Vector2(a["i"], a["j"])
	var r := RandomNumberGenerator.new()
	r.seed = hash([id, "chantier"])
	var d := []
	for x in [["baraque", Vector2(0.22, 0.30)], ["betonniere", Vector2(0.78, 0.40)], ["briques", Vector2(0.30, 0.78)], ["ouvriers", Vector2(0.70, 0.84)]]:
		var acc: Array = croissance.ACCESSOIRES[x[0]]
		d.append(croissance._poser(croissance._texture(acc[0]), c + x[1], acc[1] * 0.9, r.randf() < 0.5))
	return d


## 0.18a1 : l'îlot racheté, le trimestre où on le rase : terre retournée, palissade, gravats, baraque et ouvriers.
func _decor_demolition(id: String) -> Array:
	var a: Dictionary = _ville.parcelle(id)
	var c := Vector2(a["i"], a["j"])
	var r := RandomNumberGenerator.new()
	r.seed = hash([id, "demolition"])
	var d := []
	for x in [["baraque", Vector2(0.24, 0.24)], ["briques", Vector2(0.62, 0.34)], ["briques", Vector2(0.40, 0.56)], ["poutrelles", Vector2(0.72, 0.62)],
			["briques", Vector2(0.28, 0.80)], ["brouette", Vector2(0.55, 0.78)], ["ouvriers", Vector2(0.80, 0.86)]]:
		var acc: Array = croissance.ACCESSOIRES[x[0]]
		d.append(croissance._poser(croissance._texture(acc[0]), c + x[1] + Vector2(r.randf_range(-0.04, 0.04), r.randf_range(-0.03, 0.03)), acc[1], r.randf() < 0.5))
	return d


func _finir_demolition(id: String) -> void:
	for d in demolitions[id]:
		if is_instance_valid(d):
			d.queue_free()
	demolitions.erase(id)
	croissance.sol.queue_redraw()


func _finir_concession(id: String) -> void:
	var ch: Dictionary = concessions[id]
	for d in ch["decor"]:
		if is_instance_valid(d):
			d.queue_free()
	var sp = ch["sp"]
	if is_instance_valid(sp):
		_monter(sp, 1.0)
		for n in sp.get_children():
			n.visible = true
	concessions.erase(id)
	croissance.sol.queue_redraw()


## Terrains en travaux, pour le sol (jeu/croissance.gd les peint en terre, palissade autour).
func terrains() -> Array:
	var out := []
	for id in concessions.keys() + demolitions.keys():
		var a: Dictionary = _ville.parcelle(id)
		out.append(Vector2i(a["i"], a["j"]))
	return out


func avancer(delta: float) -> void:
	var w = Jeu.world
	if w == null or not Jeu.fondee():
		return
	var mois: int = Jeu.mois
	for id in concessions.keys():
		var ch: Dictionary = concessions[id]
		if w.t != int(ch["t"]):
			_finir_concession(id)
			continue
		var cle := mois
		if ch["cle"] == cle or not is_instance_valid(ch["sp"]):
			continue
		ch["cle"] = cle
		var sp: Sprite2D = ch["sp"]
		for n in sp.get_children():
			n.visible = false                            # enseigne, drapeau, voiture en vitrine : à l'ouverture
		_monter(sp, 0.25 + 0.3 * mois)
	_usines(w, mois)


## Usines : chantier tant qu'une capacité est en commande ; les modules du stade à venir montent avec les mois.
func _usines(w, mois: int) -> void:
	for usage in Ville.USAGES_USINE:
		var c: T.Company = Jeu.entreprise_usine(usage)
		var en_cours: bool = c != null and not c.bankrupt and c.capacity > 0 and c.pending_capacity > 0
		if not en_cours:
			if usines.has(usage):
				_finir_usine(usage)
			continue
		var stade := _stade(c.capacity)
		var futur := _stade(c.capacity + c.pending_capacity)
		if not usines.has(usage):
			usines[usage] = {"decor": _decor_usine(usage), "modules": [], "cle": -1}
		var u: Dictionary = usines[usage]
		var cle: int = int(w.t) * 3 + mois
		if u["cle"] == cle:
			continue
		u["cle"] = cle
		u["modules"] = []
		for m in _ville.usines.get(usage, []):
			var sp: Sprite2D = m[0]
			if futur > stade and futur in m[1] and not stade in m[1]:
				sp.visible = true
				sp.modulate = Color.WHITE
				_monter(sp, 0.2 + 0.3 * mois)
				u["modules"].append(sp)


static func _stade(cap: int) -> int:
	return 1 if cap <= 150 else (2 if cap <= 300 else 3)


func _decor_usine(usage: String) -> Array:
	var a = null
	for p in _ville.parcelles:
		if p.get("usage", "") == usage:
			a = p
	if a == null:
		return []
	var c := Vector2(a["i"], a["j"])
	var l: float = a["l"]
	var h: float = a["h"]
	var d := []
	var g: Sprite2D = croissance._poser(croissance._texture("acc_1_1"), c + Vector2(l * 0.80, h * 0.72), 0.0, true)      # dans la cour, au bout de la halle
	g.offset = -croissance.GRUE_PIED
	g.scale = Vector2.ONE * 1.1 * Ville.L / 388.0
	d.append(g)
	for x in [["baraque", Vector2(0.20, 0.88)], ["poutrelles", Vector2(0.55, 0.80)], ["betonniere", Vector2(0.80, 0.62)], ["ouvriers", Vector2(0.40, 0.92)]]:
		var acc: Array = croissance.ACCESSOIRES[x[0]]
		d.append(croissance._poser(croissance._texture(acc[0]), c + Vector2(l * x[1].x, h * x[1].y), acc[1], false))
	return d


func _finir_usine(usage: String) -> void:
	var u: Dictionary = usines[usage]
	for d in u["decor"]:
		if is_instance_valid(d):
			d.queue_free()
	for sp in u["modules"]:
		if is_instance_valid(sp):
			_monter(sp, 1.0)
	usines.erase(usage)
	var c: T.Company = Jeu.entreprise_usine(usage)
	var cap: int = c.capacity if c and not c.bankrupt else 0
	_ville.regler_usine(usage, 0.80 if cap <= 150 else (0.90 if cap <= 300 else 1.0), cap > 0)


## Un dessin qui monte par le bas : p = part visible (1 : entier, rendu à l'identique).
static func _monter(sp: Sprite2D, p: float) -> void:
	if not sp.has_meta("offset0_ch"):
		sp.set_meta("offset0_ch", sp.offset)
	var off0: Vector2 = sp.get_meta("offset0_ch")
	if p >= 1.0:
		sp.region_enabled = false
		sp.offset = off0
		sp.self_modulate = sp.get_meta("teinte", Color.WHITE)
		return
	var h: float = sp.texture.get_height()
	sp.region_enabled = true
	sp.region_rect = Rect2(0, h * (1.0 - p), sp.texture.get_width(), h * p)
	sp.offset = off0 + Vector2(0, h * (1.0 - p))
	sp.self_modulate = Color(0.86, 0.82, 0.76)
