# Les commerces qui se modernisent (0.14a3). Quatre commerces de 1950 — un café d'angle, une boulangerie, une
# épicerie, un atelier de mécanique (assets/batiments/equip_<nom>.png) — ont une seconde image, la même boutique en
# 1960 : devanture claire, enseigne au néon, antenne (equip_<nom>_1960.png, outils/epoque/batiments.py). Même
# emprise au sol : le jeu passe de l'une à l'autre l'année venue, et revient en arrière si la partie est reprise
# plus tôt. Pas un dessin de plus à l'écran.
extends RefCounted

const Ville = preload("res://ville/ville.gd")

## L'année où chacun refait sa devanture.
const DATES := {"atelier": 1955.0, "epicerie": 1956.0, "cafe": 1957.0, "boulangerie": 1958.0}

## 0.15a1 : et l'année où chacun la refait encore, pour son état de 1975 (equip_<nom>_1975.png) : store de toile et
## aluminium au café, façade carrelée à la boulangerie, supérette, garage à porte sectionnelle et pompe moderne.
const DATES_1975 := {"atelier": 1968.0, "epicerie": 1970.0, "cafe": 1972.0, "boulangerie": 1973.0}

var commerces: Array = []            # [dessin, nom, [images de 1950, 1960, 1975], [décalages de 1950, 1960, 1975]]
var modernises := 0                  # combien montrent leur état de 1960 ou de 1975 (contrôles)
var refaits := 0                     # combien montrent leur état de 1975
var _ville: Ville
var _vus := -1
var _annee := -1.0


func _init(ville: Ville) -> void:
	_ville = ville


func regler(annee: float) -> void:
	var n := _ville.objets.get_child_count()
	if n != _vus:                          # un îlot bâti, une partie reprise : on recense
		_vus = n
		_annee = -1.0
		commerces = commerces.filter(func(c): return is_instance_valid(c[0]))
		var connus := {}
		for c in commerces:
			connus[c[0].get_instance_id()] = true
		for sp in _ville.objets.get_children():
			if not (sp is Sprite2D) or sp.texture == null or connus.has(sp.get_instance_id()):
				continue
			var f: String = sp.texture.resource_path.get_file().get_basename()
			if not f.begins_with("equip_") or not DATES.has(f.substr(6)):
				continue
			var nom := f.substr(6)
			var d: Vector2 = Ville.EQUIPEMENTS[nom][0] - Ville.EQUIPEMENTS_1960[nom]
			var d2: Vector2 = Ville.EQUIPEMENTS[nom][0] - Ville.EQUIPEMENTS_1975[nom]
			commerces.append([sp, nom, [sp.texture, load("res://assets/batiments/equip_%s_1960.png" % nom),
					load("res://assets/batiments/equip_%s_1975.png" % nom)], [sp.offset, sp.offset + d, sp.offset + d2]])
	if is_equal_approx(annee, _annee):
		return
	_annee = annee
	modernises = 0
	refaits = 0
	for c in commerces:
		var sp: Sprite2D = c[0]
		if not is_instance_valid(sp):
			continue
		var etat := 2 if annee >= float(DATES_1975[c[1]]) else (1 if annee >= float(DATES[c[1]]) else 0)
		if etat >= 1:
			modernises += 1
		if etat == 2:
			refaits += 1
		if sp.texture != c[2][etat] and not sp.region_enabled:
			sp.texture = c[2][etat]
			sp.offset = c[3][etat]
			sp.set_meta("tex0", sp.texture)
			sp.set_meta("offset0", sp.offset)
			if _ville.echelles != null:
				_ville.echelles._matiere(sp)
