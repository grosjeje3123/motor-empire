# Circulation en ville : trajets continus dans le réseau des rues, virages arrondis aux carrefours, voie de
# droite, ralentissement dans les virages, distance de sécurité avec la voiture de devant et priorité à la
# voiture déjà engagée dans un carrefour.
#
# Les dessins de voitures sont vus de trois quarts avant : une voiture ne peut rouler que vers le bas de l'écran
# (+u ou +v). Les trajets avancent donc de carrefour en carrefour en tournant d'un axe à l'autre, mais jamais
# en remontant. Quand on aura des vues arrière (ou des rendus 3D), il suffira d'ouvrir les deux autres sens.
extends RefCounted

const Ville = preload("res://ville/ville.gd")

const ACCEL := 0.55                 # côtés d'îlot par seconde²
const FREIN := 1.6
const RAYON := 0.10                 # rayon des virages
const ECART := 0.245                # distance de sécurité (centre à centre) entre deux voitures (4,4 m, grossies de 1,42)
const DEMI := 0.112                 # demi-longueur d'une voiture ; les autres véhicules portent la leur (« demi »)
const ZONE := 0.16                  # rayon d'un carrefour pour la priorité

var voies_par_noeud := {}
var en_ville := {}                  # "a|b" -> true : rues bordées par la ville (les trajets n'en sortent pas)
var effacees := 0                   # voitures disparues (impasse), pour les contrôles
var rangees := 0                    # voitures retirées d'un bouchon après PATIENCE secondes d'arrêt, pour les contrôles
const PATIENCE := 12.0
const DEPART := 0.035               # à chaque prolongement de trajet, part des voitures qui décident de quitter la ville
var sorties: Array = []             # [{"noeud": Vector2i, "trace": tracé de la route, du bord de la carte vers la ville}]
var sortie_atteinte := Callable()   # appelé quand une voiture arrive à une sortie : (voiture, indice de la sortie)
var sorties_prises := 0             # voitures parties par une route de sortie, pour les contrôles
var entrees := 0                    # voitures arrivées par une route
var passants := {}                  # passants sur la chaussée, par case (jeu/pietons.gd les tient à jour)
var passage = null                  # jeu/passage_niveau.gd : barrières baissées, on s'arrête
var fermes := {}                    # 0.16a3 : carrefours fermés au passage du Tour (jeu/tour.gd) : nœud -> true
var interdites := {}                # 0.17a1 : rues rendues aux piétons (jeu/fetes.gd) : clé de voie -> true
var ombre := Callable()             # 0.14a2 : (point du plan) -> 0 à 1, l'ombre portée à cet endroit (ville/ville.gd)
var arrets := 0                     # pas où une voiture a cédé à un passant, pour les contrôles
var autos: Array = []               # toutes les voitures, tous quartiers confondus
var rng := RandomNumberGenerator.new()


func _init(par_noeud: Dictionary, rues: Dictionary) -> void:
	voies_par_noeud = par_noeud
	for q in rues:
		for v in rues[q]:
			en_ville[_cle(v["a"], v["b"])] = true
	rng.seed = 1951


static func _cle(a: Vector2i, b: Vector2i) -> String:
	if b.x < a.x or (b.x == a.x and b.y < a.y):
		return "%d,%d|%d,%d" % [b.x, b.y, a.x, a.y]
	return "%d,%d|%d,%d" % [a.x, a.y, b.x, b.y]


func a_voie(a: Vector2i, b: Vector2i) -> bool:
	if not en_ville.has(_cle(a, b)) or interdites.has(_cle(a, b)):
		return false
	if not fermes.is_empty() and (fermes.has(a) or fermes.has(b)):
		return false                     # la rue est barrée : on n'y entre pas, on n'en traverse pas le carrefour
	for v in voies_par_noeud.get(a, []):
		if (v["a"] == a and v["b"] == b) or (v["a"] == b and v["b"] == a):
			return true
	return false


## Décalage de la voie de droite pour une rue parcourue dans la direction d (l'une des quatre), sur la ligne du
## nœud n : centre de la chaussée, puis un quart de chaussée vers la droite du sens de marche.
static func voie_droite(d: Vector2i, n: Vector2i) -> Vector2:
	var selon_u := d.x != 0
	var vo := Ville.voie(selon_u, n.y if selon_u else n.x)
	var axe := Vector2(0, 1) if selon_u else Vector2(1, 0)
	var droite := Vector2(-d.y, d.x)                 # repère du plan : x = u, y = v, même sens qu'à l'écran
	return axe * float(vo["decalage"]) + droite * float(vo["chaussee"]) / 4.0


## Trajet depuis une rue : on remonte un peu en amont, puis on descend de carrefour en carrefour, tout droit le
## plus souvent, en tournant parfois. Rend {pts, cum, noeuds} ou {} si le trajet est trop court.
func trajet(v: Dictionary, omni := false) -> Dictionary:
	var a: Vector2i = v["a"]
	var b: Vector2i = v["b"]
	# dessins vus de face seulement : on roule vers le bas de l'écran ; modèles 3D (16 vues) : dans les deux sens
	if (b.x < a.x or b.y < a.y) != (omni and rng.randf() < 0.5):
		var t := a
		a = b
		b = t
	var d := b - a
	if rng.randf() < 0.5 and a_voie(a - d, a):
		a -= d
	var noeuds: Array = [a]
	var dirs: Array = []
	_avancer_chemin(noeuds, dirs, d, omni, rng.randi_range(3, 6))
	if dirs.size() < 2:
		return {}
	var tr := _polyligne(noeuds, dirs)
	tr["noeuds"] = noeuds
	tr["dirs"] = dirs
	return tr


## Prolonge le chemin depuis son dernier nœud, de carrefour en carrefour (tout droit le plus souvent, en tournant
## parfois ; demi-tour seulement dans une impasse, et seulement pour les véhicules vus sous tous les angles).
func _avancer_chemin(noeuds: Array, dirs: Array, dir: Vector2i, omni: bool, etapes: int) -> void:
	var n: Vector2i = noeuds[-1]
	for etape in etapes:
		var options := []
		var possibles := [dir, Vector2i(dir.y, dir.x)]
		if omni:
			possibles = [dir, Vector2i(dir.y, -dir.x), Vector2i(-dir.y, dir.x)]
		for o in possibles:
			if a_voie(n, n + o):
				options.append(o)
		if options.is_empty() and omni and a_voie(n, n - dir) and dirs.size() > 0:
			options.append(-dir)
		if options.is_empty():
			break
		var o: Vector2i = options[0]
		if options.size() > 1 and rng.randf() < (0.30 if o == dir else 0.5):
			o = options[rng.randi_range(1, options.size() - 1)]
		dirs.append(o)
		n += o
		noeuds.append(n)
		dir = o


## Polyligne d'un chemin : voie de droite, virages en arc (courbe de Bézier autour du coin).
func _polyligne(noeuds: Array, dirs: Array) -> Dictionary:
	var pts := PackedVector2Array()
	var marques: Array = []          # [indice du point, nœud, tout droit ?] pour chaque carrefour traversé
	pts.append(Ville.noeud(noeuds[0]) + voie_droite(dirs[0], noeuds[0]))
	for i in range(1, dirs.size()):
		var nd: Vector2i = noeuds[i]
		var din: Vector2i = dirs[i - 1]
		var dout: Vector2i = dirs[i]
		var centre := Ville.noeud(nd)
		if din == dout:
			marques.append([pts.size(), nd, true])
			pts.append(centre + voie_droite(din, nd))
			continue
		var coin := centre + voie_droite(din, nd) + voie_droite(dout, nd)
		var p0 := coin - Vector2(din) * RAYON
		var p2 := coin + Vector2(dout) * RAYON
		if din == -dout:
			# demi-tour : boucle par le carrefour
			p0 = centre + voie_droite(din, nd) - Vector2(din) * 0.02
			p2 = centre + voie_droite(dout, nd) + Vector2(dout) * 0.02
			coin = centre + Vector2(din) * 0.10
		marques.append([pts.size() + 3, nd, false])
		for k in 7:
			var t := k / 6.0
			pts.append(p0.lerp(coin, t).lerp(coin.lerp(p2, t), t))
	pts.append(Ville.noeud(noeuds[-1]) + voie_droite(dirs[-1], noeuds[-1]))
	var cum := PackedFloat32Array([0.0])
	for k in range(1, pts.size()):
		cum.append(cum[k - 1] + pts[k].distance_to(pts[k - 1]))
	var carrefours: Array = []
	for m in marques:
		carrefours.append({"s": cum[m[0]], "p": Ville.noeud(m[1]), "droit": m[2], "n": m[1]})
	return {"pts": pts, "cum": cum, "carrefours": carrefours}


## Avant d'arriver au bout de son chemin, la voiture le prolonge : on refait la polyligne à partir de l'avant-dernier
## nœud (le tronçon où elle roule, identique dans l'ancienne et la nouvelle) et on la replace dessus.
func prolonger(a: Dictionary) -> bool:
	var noeuds: Array = [a["noeuds"][-2], a["noeuds"][-1]]
	var dirs: Array = [a["dirs"][-1]]
	_avancer_chemin(noeuds, dirs, dirs[0], a["omni"], rng.randi_range(3, 6))
	if dirs.size() < 2:
		return false
	var tr := _polyligne(noeuds, dirs)
	var d: Vector2 = Vector2(dirs[0])
	var s0: float = (a["p"] - tr["pts"][0]).dot(d)
	if s0 < 0.0 or s0 > tr["cum"][1]:
		return false
	a["pts"] = tr["pts"]
	a["cum"] = tr["cum"]
	a["carrefours"] = tr["carrefours"]
	a["noeuds"] = noeuds
	a["dirs"] = dirs
	a["s"] = s0
	return true


## Lance une voiture sur un trajet tiré depuis la rue v. Rend false si la place de départ est prise.
func lancer(v: Dictionary, sp: Sprite2D, q: String, omni := false, vu := Rect2()) -> bool:
	if not interdites.is_empty() and interdites.has(_cle(v["a"], v["b"])):
		return false
	if not fermes.is_empty() and (fermes.has(v["a"]) or fermes.has(v["b"])):
		return false
	var tr := trajet(v, omni)
	if tr.is_empty():
		return false
	var depart: Vector2 = tr["pts"][0]
	# on ne fait pas naître une voiture sous les yeux du joueur
	if vu.has_area() and vu.grow(40.0).has_point(Ville.ecran(depart.x, depart.y)):
		return false
	for o in autos:
		if o["p"].distance_to(depart) < ECART * 1.2:
			return false
	tr["sp"] = sp
	tr["q"] = q
	tr["omni"] = omni
	if sp.has_meta("deux_roues"):       # 0.14a3 : deux vues seulement (voir _placer) — à savoir avant la première pose
		tr["deux"] = true
	tr["s"] = 0.0
	tr["v"] = 0.0
	tr["vmax"] = 0.32 * rng.randf_range(0.85, 1.15)
	tr["p"] = depart
	tr["dir"] = (tr["pts"][1] - tr["pts"][0]).normalized()
	autos.append(tr)
	_placer(tr)
	return true


## Plus court chemin de carrefour en carrefour, de depart à cible, sans commencer par revenir vers « interdit »
## (le carrefour d'où l'on vient). Rend la liste des nœuds, depart compris, ou [] s'il n'y en a pas.
func chemin(depart: Vector2i, interdit: Vector2i, cible: Vector2i) -> Array:
	if depart == cible:
		return [depart]
	var origine := {depart: depart}
	var file: Array = [depart]
	var tete := 0
	while tete < file.size():
		var n: Vector2i = file[tete]
		tete += 1
		for o in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
			var m: Vector2i = n + o
			if origine.has(m) or not a_voie(n, m) or (n == depart and m == interdit):
				continue
			origine[m] = n
			if m == cible:
				var out: Array = [m]
				while out[0] != depart:
					out.push_front(origine[out[0]])
				return out
			file.append(m)
	return []


## La voiture quitte la ville : son trajet est refait jusqu'à la sortie la plus proche (route nationale).
func vers_sortie(a: Dictionary) -> bool:
	var n0: Vector2i = a["noeuds"][-1]
	var avant: Vector2i = a["noeuds"][-2]
	var meilleur: Array = []
	var k_m := -1
	for k in sorties.size():
		var c := chemin(n0, avant, sorties[k]["noeud"])
		if c.is_empty():
			c = chemin(n0, Vector2i(-99, -99), sorties[k]["noeud"])
		if not c.is_empty() and (k_m < 0 or c.size() < meilleur.size()):
			meilleur = c
			k_m = k
	if k_m < 0:
		return false
	if meilleur.size() >= 2:
		var noeuds: Array = [avant] + meilleur
		var dirs: Array = []
		for i in range(1, noeuds.size()):
			dirs.append(noeuds[i] - noeuds[i - 1])
		var tr := _polyligne(noeuds, dirs)
		var d: Vector2 = Vector2(dirs[0])
		var s0: float = (a["p"] - tr["pts"][0]).dot(d)
		if s0 < 0.0 or s0 > tr["cum"][1]:
			return false
		a["pts"] = tr["pts"]
		a["cum"] = tr["cum"]
		a["carrefours"] = tr["carrefours"]
		a["noeuds"] = noeuds
		a["dirs"] = dirs
		a["s"] = s0
	a["vers_sortie"] = k_m
	return true


## Une voiture arrive par la route k et entre en ville : « depuis » est sa position (repère du plan), pour un
## raccord sans saut. Rend false si la rue est prise.
func entrer(k: int, sp: Sprite2D, q: String, depuis: Vector2) -> bool:
	var n: Vector2i = sorties[k]["noeud"]
	var options: Array = []
	for o in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if a_voie(n, n + o):
			options.append(o)
	if options.is_empty():
		return false
	var d: Vector2i = options[rng.randi_range(0, options.size() - 1)]
	var noeuds: Array = [n, n + d]
	var dirs: Array = [d]
	_avancer_chemin(noeuds, dirs, d, true, rng.randi_range(3, 6))
	if dirs.size() < 2:
		return false
	var tr := _polyligne(noeuds, dirs)
	var depart: Vector2 = tr["pts"][0]
	for o in autos:
		if o["p"].distance_to(depart) < ECART:
			return false
	tr["noeuds"] = noeuds
	tr["dirs"] = dirs
	tr["sp"] = sp
	tr["q"] = q
	tr["omni"] = true
	tr["s"] = 0.0
	tr["v"] = 0.3
	tr["vmax"] = 0.32 * rng.randf_range(0.85, 1.15)
	tr["p"] = depart
	tr["dir"] = Vector2(d)
	tr["debut"] = false                # elle arrive en roulant : pas d'apparition en fondu
	tr["decal"] = depuis - depart
	autos.append(tr)
	_placer(tr)
	entrees += 1
	return true


static func _demi(a: Dictionary) -> float:
	if not a.has("demi"):
		a["demi"] = float(a["sp"].get_meta("demi", DEMI)) if is_instance_valid(a.get("sp")) else DEMI
	return a["demi"]


## Quand le parc d'un quartier baisse, les voitures en trop quittent la ville par la route (ou, sans route de
## sortie, finissent leur chemin et s'effacent).
func reduire(q: String, maxi: int) -> void:
	var n := 0
	for a in autos:
		if a["q"] == q and not a.get("partir", false) and not a.get("sortir", false) and not a.has("vers_sortie"):
			n += 1
			if n > maxi:
				if sorties.is_empty():
					a["partir"] = true
				else:
					a["sortir"] = true


## 0.15a4 : les plus anciennes voitures de la rue s'en vont, d'autres prendront leur place : sans cela, un quartier plein
## gardait pour toujours les silhouettes de ses débuts.
func renouveler(q: String, combien: int) -> int:
	var n := 0
	for a in autos:
		if n >= combien:
			break
		if a["q"] == q and not a.get("partir", false) and not a.get("sortir", false) and not a.has("vers_sortie"):
			a["partir" if sorties.is_empty() else "sortir"] = true
			n += 1
	return n


## Voitures du quartier qui y restent (celles qui s'en vont ne comptent plus).
func nombre(q: String) -> int:
	var n := 0
	for a in autos:
		if a["q"] == q and not a.get("partir", false) and not a.get("sortir", false) and not a.has("vers_sortie"):
			n += 1
	return n


## Les voitures ne regardent que leurs voisines : la ville est découpée en cases de CASE côté d'îlot, et chaque
## voiture ne compare sa position qu'à celles des neuf cases autour d'elle (0.8a14 ; avant, toutes contre toutes).
## CASE couvre la plus longue portée utile : la distance de sécurité (ECART × 1,6) et un carrefour vu de 0,26 + ZONE.
const CASE := 0.5
var _grille := {}


func _ranger() -> void:
	_grille.clear()
	for a in autos:
		var p: Vector2 = a["p"]
		var cle := Vector2i(floori(p.x / CASE), floori(p.y / CASE))
		a["case"] = cle
		var l = _grille.get(cle)
		if l == null:
			_grille[cle] = [a]
		else:
			l.append(a)


func _voisines(a: Dictionary) -> Array:
	var c: Vector2i = a["case"]
	var out: Array = []
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var l = _grille.get(Vector2i(c.x + dx, c.y + dy))
			if l != null:
				out.append_array(l)
	return out


## 0.10a18 : avec « vu » (le rectangle visible, en pixels de la ville), chaque voiture ne fait son pas complet
## (priorités, distances, fins de trajet) qu'une image sur deux, sur le temps écoulé depuis le précédent : une moitié
## des voitures aux images paires, l'autre aux impaires, pour que chaque image coûte autant (0.10a18b : avant, toutes
## à la même image, et les images alternaient lourdes et légères). Entre deux pas, une voiture à l'écran avance
## seulement à sa vitesse du moment, sans toucher à l'état de la circulation.
var _tour := 0
var _horloge := 0.0
var _moitie := 0                  # pour répartir les voitures entre images paires et impaires


func avancer(delta: float, vu := Rect2()) -> void:
	_horloge += delta
	_tour += 1
	if vu.size == Vector2.ZERO:
		_pas(delta, -1)
		return
	var parite := _tour % 2
	_pas(0.0, parite)
	for a in autos:
		if int(a.get("moitie", 0)) == parite or a.has("finie") or a.has("fondu"):
			continue
		var sp: Sprite2D = a["sp"]
		if vu.has_point(sp.position):
			var cum: PackedFloat32Array = a["cum"]
			_placer(a, minf(float(a["s"]) + float(a["v"]) * (_horloge - float(a.get("maj", _horloge))), cum[-1]))


## Un pas pour les voitures de cette moitié (-1 : toutes, avec ce delta) ; sinon chacune sur son propre temps écoulé.
func _pas(delta_tous: float, parite: int) -> void:
	_ranger()
	for i in range(autos.size() - 1, -1, -1):
		var a: Dictionary = autos[i]
		if not a.has("moitie"):
			a["moitie"] = _moitie
			_moitie = 1 - _moitie
			a["maj"] = _horloge - delta_tous
		var delta: float = delta_tous
		if parite >= 0:
			if int(a["moitie"]) != parite:
				continue
			delta = _horloge - float(a["maj"])
		a["maj"] = _horloge
		var cum: PackedFloat32Array = a["cum"]
		var total: float = cum[-1]
		var s: float = a["s"]
		var cible: float = a["vmax"]
		var ap: Vector2 = a["p"]
		var adir: Vector2 = a["dir"]
		var proches: Array = _voisines(a)
		# ralentir avant un virage
		for c in a["carrefours"]:
			var dn: float = c["s"] - s
			if not c["droit"] and dn > -0.12 and dn < 0.30:
				cible = minf(cible, a["vmax"] * 0.5)
			# priorité : une voiture qui coupe notre route est déjà dans le carrefour
			# (on ne cède que si l'autre est plus engagé que soi ; après 3 s d'attente, on passe : pas d'interblocage)
			if dn > 0.04 and dn < 0.26 and a.get("attente", 0.0) < 3.0:
				var cp: Vector2 = c["p"]
				var moi: float = ap.distance_to(cp)
				for o in proches:
					if o == a or o.has("finie"):
						continue
					var lui: float = (o["p"] as Vector2).distance_to(cp)
					if lui < ZONE and lui < moi and absf((o["dir"] as Vector2).dot(adir)) < 0.5:
						cible = 0.0
			# on ne s'engage pas dans un carrefour dont la sortie est prise : une voiture arrêtée juste après, sur notre
			# file, nous laisserait en travers et bloquerait la rue transversale (c'est ainsi que naissent les bouchons)
			if dn > 0.04 and dn < 0.26:
				var apres: Array = _sur_trajet(a, c["s"] + 0.27)
				for o in proches:
					if o == a or o.has("finie") or o["v"] > 0.03:
						continue
					if (o["p"] as Vector2).distance_to(apres[0]) < 0.12 and (o["dir"] as Vector2).dot(apres[1]) > 0.7:
						cible = 0.0
		# distance de sécurité : seulement derrière une voiture qui roule dans le même sens, sur la même file
		for o in proches:
			if o == a or o.has("finie"):
				continue
			if (o["dir"] as Vector2).dot(adir) < 0.7:
				continue
			var rel: Vector2 = (o["p"] as Vector2) - ap
			var devant := rel.dot(adir)
			# 0.15a4 : pare-chocs contre pare-chocs, chacun avec sa longueur (avant, une file se chevauchait à moitié)
			var e: float = _demi(a) + _demi(o) + 0.012
			if devant > 0.0 and devant < e * 1.6 and absf(rel.cross(adir)) < 0.035:
				cible = minf(cible, a["vmax"] * clampf((devant - e) / (e * 0.5), 0.0, 1.0))
		# 0.11a5 : un passant sur la chaussée, devant soi le long du trajet (virages compris) : on ralentit, on s'arrête
		if not passants.is_empty() and _passant_devant(a, s):
			cible = 0.0
			arrets += 1
		var au_passage := false            # attendre un train n'est pas un bouchon : la file ne se range pas
		if passage != null and passage.ferme:
			var dl: Vector2 = passage.lieu - ap
			au_passage = dl.length() < 2.2
			if absf(adir.y) > 0.8 and absf(dl.x) < 0.25:
				var devant_p: float = dl.y * signf(adir.y)
				if devant_p > 0.19 and devant_p < 0.36:
					cible = 0.0
				elif devant_p >= 0.36 and devant_p < 0.55:
					cible = minf(cible, a["vmax"] * 0.45)
		if not fermes.is_empty() and not a.has("dedans"):      # 0.16a3 : arrêté à la barrière, la file attend la fin du passage
			for c in a["carrefours"]:
				var db: float = c["s"] - s
				if db > 0.0 and fermes.has(c.get("n")):
					if db < 0.24 and _horloge - _ferme_t < 3.0:
						a["dedans"] = true       # déjà engagé quand la barrière tombe : il dégage
					elif db < 0.40:
						cible = 0.0
					elif db < 0.62:
						cible = minf(cible, a["vmax"] * 0.45)
					au_passage = au_passage or db < 1.7
					break
		a["attente"] = (a.get("attente", 0.0) + delta) if cible < 0.01 and not au_passage else 0.0
		# dernier recours : une voiture immobile depuis longtemps (rues saturées) se range et disparaît en fondu
		if a["attente"] > PATIENCE and not a.has("fondu"):
			a["fondu"] = 1.0
		if a.has("fondu"):
			a["fondu"] -= delta
			if a["fondu"] <= 0.0:
				autos.remove_at(i)
				a["finie"] = true
				rangees += 1
				a["sp"].queue_free()
				continue
		var v: float = a["v"]
		v = v + clampf(cible - v, -FREIN * delta, ACCEL * delta)
		a["v"] = v
		s += v * delta
		a["s"] = s
		if total - s < 0.45 and not a.get("partir", false) and not a.has("vers_sortie"):
			# au bout de son trajet : le plus souvent elle continue en ville ; parfois (ou si son quartier a trop
			# de voitures) elle prend la route de la sortie la plus proche
			var fait := false
			if not sorties.is_empty() and (a.get("sortir", false) or rng.randf() < DEPART):
				fait = vers_sortie(a)
				a["sortir"] = false
			if not fait:
				fait = prolonger(a)
			if fait:
				cum = a["cum"]
				total = cum[-1]
				s = a["s"]
			else:
				a["partir"] = true            # impasse : elle s'efface au bout
		if s >= total:
			autos.remove_at(i)
			a["finie"] = true                 # encore dans la grille jusqu'au prochain pas : les autres l'ignorent
			if a.has("vers_sortie") and sortie_atteinte.is_valid():
				sorties_prises += 1
				sortie_atteinte.call(a, a["vers_sortie"])      # elle continue sur la route, hors de la ville
			else:
				effacees += 1
				a["sp"].queue_free()
			continue
		_placer(a)


## Un passant est-il sur le trajet, assez près pour devoir s'arrêter ? On ne freine pas pour qui est déjà derrière
## le pare-chocs : la voiture dégage.
func _passant_devant(a: Dictionary, s: float) -> bool:
	var ap: Vector2 = a["p"]
	var pres := PackedVector2Array()
	var c := Vector2i(floori(ap.x / CASE), floori(ap.y / CASE))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var l = passants.get(Vector2i(c.x + dx, c.y + dy))
			if l != null:
				for q in l:
					if ap.distance_squared_to(q) < 0.0784:      # 0,28
						pres.append(q)
	if pres.is_empty():
		return false
	for k in 5:
		var ici: Vector2 = _sur_trajet(a, s + 0.10 + 0.035 * k)[0]
		for q in pres:
			if ici.distance_squared_to(q) < 0.0025:            # 0,05 : la largeur d'une voiture, et un peu
				return true
	return false


## Une voiture qui roule va-t-elle passer juste devant ce passant, qui avance dans la direction d ?
func voiture_devant(p: Vector2, d: Vector2) -> bool:
	var q := p + d * 0.045
	var c := Vector2i(floori(q.x / CASE), floori(q.y / CASE))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var l = _grille.get(Vector2i(c.x + dx, c.y + dy))
			if l == null:
				continue
			for o in l:
				if o.has("finie") or float(o["v"]) < 0.02:
					continue
				var dir: Vector2 = o["dir"]
				var rel: Vector2 = q - (o["p"] as Vector2)
				var devant := rel.dot(dir)
				if devant > -0.09 and devant < 0.12 and absf(rel.cross(dir)) < 0.045 and absf((p - (o["p"] as Vector2)).cross(dir)) > 0.03:
					return true
	return false


## 0.16a3 : le Tour passe. Les rues dont les deux bouts sont dans « noeuds » se vident, les voitures des rues voisines
## s'arrêtent aux barrières. Un tableau vide rouvre tout.
var _ferme_t := -99.0

func fermer(noeuds: Array) -> void:
	_ferme_t = _horloge
	fermes.clear()
	for n in noeuds:
		fermes[n] = true
	for a in autos:
		a.erase("dedans")


## 0.17a1 : une rue rendue aux piétons (ses deux carrefours), ou [] : tout est rouvert. Celles qui y roulent finissent.
func interdire(rue: Array) -> void:
	interdites.clear()
	if rue.size() == 2:
		interdites[_cle(rue[0], rue[1])] = true


## Les voitures encore sur la course quand elle arrive se rangent. sur : (point du plan) -> bool. Rend leur nombre.
func degager(sur: Callable) -> int:
	var n := 0
	for a in autos:
		if not a.has("fondu") and not a.has("finie") and sur.call(a["p"]):
			a["fondu"] = 0.8
			n += 1
	return n


## Un passant peut-il traverser de a à b ? Non si une voiture qui roule va couper son chemin bientôt, ou s'y trouve.
func voie_libre(a: Vector2, b: Vector2) -> bool:
	var m := (a + b) / 2.0
	var demi := a.distance_to(b) / 2.0 + 0.04
	var t := (b - a).normalized()
	var c := Vector2i(floori(m.x / CASE), floori(m.y / CASE))
	for dx in range(-1, 2):
		for dy in range(-1, 2):
			var l = _grille.get(Vector2i(c.x + dx, c.y + dy))
			if l == null:
				continue
			for o in l:
				if o.has("finie"):
					continue
				var rel: Vector2 = m - (o["p"] as Vector2)
				var dir: Vector2 = o["dir"]
				if absf(rel.dot(t)) > demi + 0.05:
					continue                                     # elle roule dans une autre rue
				var devant := rel.dot(Vector2(-t.y, t.x) * signf(dir.dot(Vector2(-t.y, t.x)) + 0.001))
				if absf(devant) < 0.13 or (devant > 0.0 and devant < 0.42 and float(o["v"]) > 0.02):
					return false
	return true


## Point et direction du trajet d'une voiture à l'abscisse s (bornée à la fin du trajet).
func _sur_trajet(a: Dictionary, s: float) -> Array:
	var pts: PackedVector2Array = a["pts"]
	var cum: PackedFloat32Array = a["cum"]
	s = minf(s, cum[-1])
	var k := clampi(cum.bsearch(s), 1, pts.size() - 1)
	var l := cum[k] - cum[k - 1]
	var t := 0.0 if l <= 0.0 else (s - cum[k - 1]) / l
	var d := (pts[k] - pts[k - 1]).normalized()
	return [pts[k - 1].lerp(pts[k], t), d if d != Vector2.ZERO else a["dir"]]


## Pose la voiture à l'abscisse de son trajet. « affiche » >= 0 : seulement le dessin, à cette abscisse (image
## d'entre-deux), sans changer sa position pour la circulation.
func _placer(a: Dictionary, affiche := -1.0) -> void:
	var pts: PackedVector2Array = a["pts"]
	var cum: PackedFloat32Array = a["cum"]
	var plein := affiche < 0.0
	var s: float = a["s"] if plein else affiche
	var k := cum.bsearch(s)
	k = clampi(k, 1, pts.size() - 1)
	var l := cum[k] - cum[k - 1]
	var t := 0.0 if l <= 0.0 else (s - cum[k - 1]) / l
	var p := pts[k - 1].lerp(pts[k], t)
	var d := (pts[k] - pts[k - 1]).normalized()
	var dir: Vector2 = d if d != Vector2.ZERO else a["dir"]
	if plein:
		a["p"] = p
		a["dir"] = dir
	var sp: Sprite2D = a["sp"]
	var vu := p
	if a.has("decal"):                 # voiture arrivée par la route : son écart de départ se résorbe en roulant
		var f: float = 1.0 - s / 0.6
		if f > 0.0:
			vu += a["decal"] * f
		elif plein:
			a.erase("decal")
	sp.position = Ville.ecran(vu.x, vu.y)
	if ombre.is_valid():                # 0.14a2 : la voiture s'assombrit en passant à l'ombre d'un bâtiment
		var o: float = lerpf(a.get("ombre", 0.0), ombre.call(vu), 0.35)
		if absf(o - a.get("ombre", 0.0)) > 0.004:
			a["ombre"] = o
			var c := 1.0 - 0.27 * o
			sp.modulate = Color(c, c, minf(1.0, c + 0.03 * o), sp.modulate.a)
	if a.has("deux"):                  # 0.14a3 : deux-roues, deux vues — il vient vers nous (+u, +v) ou il s'éloigne
		sp.frame = 0 if dir.x + dir.y > 0.0 else 1
		sp.flip_h = absf(dir.x) > absf(dir.y)
	elif a["omni"]:
		sp.frame = posmod(int(round(atan2(dir.y, dir.x) / (TAU / 16.0))), 16)
	else:
		sp.flip_h = absf(dir.x) > absf(dir.y)
	var total: float = cum[-1]
	# apparition en fondu au départ ; disparition seulement pour une voiture qui s'en va (impasse, surnombre)
	a["age"] = a.get("age", 0.0)
	var entree := clampf(s / 0.2, 0.0, 1.0) if a.get("debut", true) else 1.0
	if s > 0.2 and plein:
		a["debut"] = false
	var sortie := clampf((total - s) / 0.25, 0.0, 1.0) if a.get("partir", false) else 1.0
	sp.modulate.a = minf(minf(entree, sortie), a.get("fondu", 1.0))
