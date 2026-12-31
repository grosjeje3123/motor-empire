# 0.18a3 : après un vice de série, les voitures en panne font la queue devant les concessions de la marque, capot fumant,
# pendant un an (moteur/crises.gd). Pure affaire d'image. La carte les ajoute à ses voitures garées (carte._garer).
extends RefCounted

const Ville = preload("res://ville/ville.gd")
const Cr = preload("res://moteur/crises.gd")
const T = preload("res://moteur/types.gd")
const DUREE := 4                     # trimestres
const PAR_CONCESSION := 7

var fumantes: Array = []             # [sprite, prochaine bouffée]
var _r := RandomNumberGenerator.new()


static func en_panne(w: T.World, c: T.Company) -> Dictionary:
	if w == null or c == null or c.bankrupt or not w.chaine:
		return {}
	var v := Cr.de_type(c, "vice")
	if v.is_empty() or w.t - int(v["t"]) >= DUREE and (not v.has("su") or w.t - int(v["su"]) >= DUREE / 2):
		return {}
	return v


## Les voitures en attente, dans la cour de chaque concession de la marque. Rend les sprites posés.
func poser(carte, w: T.World) -> Array:
	fumantes.clear()
	var out := []
	for c in w.companies:
		var v := en_panne(w, c)
		if v.is_empty():
			continue
		var m = null
		for x in c.models:
			if x.name == v["modele"]:
				m = x
		var chemin: String = Jeu.sprite_marque(c, String(v["corps"]), m)
		if chemin == "":
			continue
		var ids: Array = c.lots.values()
		for a in c.annexes:
			ids.append(a["lot"])
		for id in ids:
			var a: Dictionary = carte.ville.parcelle(id)
			if a.is_empty():
				continue
			_r.seed = hash([id, int(v["t"])])
			# dans la cour, le long des deux trottoirs que l'on voit : quatre vers +u, trois vers +v
			var u0 := Ville.bloc_u(a["i"])
			var v0 := Ville.bloc_v(a["j"])
			var u1 := Ville.fin_u(a["i"], a["l"])
			var v1 := Ville.fin_v(a["j"], a["h"])
			for k in PAR_CONCESSION:
				var file: bool = k < 4
				var sp: Sprite2D = carte._sprite_vehicule(chemin)
				carte._peindre(sp, chemin, c)
				if sp.hframes > 1:
					sp.frame = 0 if file else 4
				var ecart := _r.randf_range(-0.012, 0.012)
				sp.position = Ville.ecran(u0 + 0.13 + 0.205 * k + ecart, v1 - 0.085) if file else Ville.ecran(u1 - 0.085, v0 + 0.14 + 0.205 * (k - 4) + ecart)
				sp.set_meta("panne", c.name)
				sp.set_meta("capot", Ville.ecran(0.055, 0.0) if file else Ville.ecran(0.0, 0.055))
				carte.ville.objets.add_child(sp)
				out.append(sp)
				if k % 2 == 0:
					fumantes.append([sp, _r.randf() * 0.4])
	return out


func avancer(delta: float, incidents) -> void:
	if fumantes.is_empty() or incidents == null:
		return
	for f in fumantes:
		if not is_instance_valid(f[0]):
			continue
		f[1] -= delta
		if f[1] <= 0.0:
			f[1] = _r.randf_range(0.16, 0.42)
			incidents.emettre(f[0].position + f[0].get_meta("capot") + Vector2(_r.randf_range(-3, 3), -13), Color(0.93, 0.93, 0.91, 0.55), _r.randf_range(4.0, 7.0), 2.2, Vector2(_r.randf_range(2, 9), -24))
