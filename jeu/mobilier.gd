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
}

var sprites: Array = []
var compte := {}                     # type -> nombre posé (pour les contrôles)
var visibles := true
var _ville: Ville


func _init(ville: Ville) -> void:
	_ville = ville
	_reverberes()
	_digue()
	_places()
	_carrefours()


## Montre ou masque le mobilier selon le zoom.
func regler(zoom: float) -> void:
	var voir := zoom >= ZOOM_MINI
	if voir == visibles:
		return
	visibles = voir
	for sp in sprites:
		sp.visible = voir


## Pose un objet, le pied au point p du plan. miroir : le dessin retourné (un banc le long de v au lieu de u).
func _poser(nom: String, p: Vector2, miroir := false) -> void:
	var pied := Ville.ecran(p.x, p.y)
	var garde: String = _ville._courante
	_ville._courante = ""
	var sp: Sprite2D = _ville._image("res://assets/mobilier/%s.png" % nom, pied, pied, PIEDS[nom], ECHELLE, miroir)
	_ville._courante = garde
	sprites.append(sp)
	compte[nom] = compte.get(nom, 0) + 1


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
		if not _ville.bordee(v):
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
			_poser("reverbere", p)


## Front de mer : réverbères au bord de la digue, bancs tournés vers le large.
func _digue() -> void:
	for r: Rect2 in _ville.digues:
		var v := r.position.y + 0.20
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
			_poser("boite_lettres", coin + Vector2(1.0 + 0.025, -0.025))
		elif q == "ouvrier" and h % 4 == 2:
			_poser("fontaine", coin + Vector2(-0.025, 1.0 + 0.025))
