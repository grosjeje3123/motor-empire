extends Node2D
## Sol de la ville, dessiné dans le repère du plan (unité = côté d'îlot) ; le nœud porte la projection.
## 0.10a18 : les formes ne sont plus dessinées une à une (près de 4 000 appels de dessin à chaque image, ce qui
## étranglait les tablettes) : elles sont rangées une fois, dans l'ordre, dans un seul maillage que la carte graphique
## trace d'un coup. Le grain et la neige sont dans son shader. Les formes reprennent la géométrie du moteur
## (traits épais en quadrilatères, polylignes jointes sur la bissectrice, cercles à 64 côtés).

const V := preload("res://ville/ville.gd")

const HERBE := Color("8a9d6c")
const SOUS_BOIS := Color("6f8558")
const HAIE := Color("5f7650")
const COUR_FERME := Color("b3a27e")
const TROTTOIR := Color("c0b6a6")
const BORDURE := Color("dcd4c8")
const JOINT := Color("a89e8e")
const SOL_ILOT := Color("a2947c")
const COUR := Color("b2a68e")
const JARDIN_PRIVE := Color("86a066")
const PELOUSE := Color("7f9a62")
const ALLEE := Color("cdbf9c")
const PAVE := Color("8c8680")
const PAVE_JOINT := Color("7a746e")
const PLACE := Color("bdb3a0")
const BETON := Color("8e8c86")
const TERRE := Color("9a8a6c")
const CHAUSSEE := Color("666462")
const CHAUSSEE_ROUTE := Color("5e5c5a")
const RUELLE := Color("8a827a")
const CONTRE_ALLEE := Color("b9ad98")
const BANDE_VERTE := Color("7c9560")
const BAS_COTE := Color("9c9a7c")
const LIGNE := Color("d6d0c4")
const DIGUE := Color("d8cfbe")
const SABLE := Color("d6c896")
const SABLE_MOUILLE := Color("b9ad86")
const MER := Color("5f8c96")
const MER_LARGE := Color("5b8892")
const ECUME := Color("ced6d0")
const RIVIERE := Color("6a8f96")
const BERGE := Color("76885e")
const BALLAST := Color("8b8072")
const RAIL := Color("4a4644")
const TRAVERSE := Color("6b5a48")
const CHEMIN := Color("b7a37e")

const SHADER := """
shader_type canvas_item;
uniform sampler2D grain : repeat_enable, filter_linear_mipmap;
uniform float neige = 0.0;
uniform float froid = 0.0;
uniform sampler2DArray champs : repeat_enable, filter_linear_mipmap;
uniform ivec3 cultures = ivec3(2, 1, 2);
uniform float bitume = 0.0;                       // 0.15a7 : 0 en 1950 (rues pavées), 1 quand toutes sont goudronnées
uniform bool masque = false;                      // cuisson du masque : l'emplacement des cultures, sans dessin
void fragment() {
	vec4 c = COLOR;
	float genre = floor((UV.x + 500.0) / 1000.0); // 0 : grain ; 1 à 3 : cultures ; 4 à 7 : travaux ; -1 : trait
	if (masque) {
		// le vert dit où sont les rues pavées, et quand vient leur tour
		c = vec4(genre > 0.5 && genre < 3.5 ? genre / 3.0 : 0.0, genre > -0.5 && genre < 0.5 && UV.y > 2550.0 ? 0.25 + 0.75 * (1.0 - COLOR.a) / 0.8 : 0.0, 0.0, 1.0);
	} else if (genre > 0.5) {                     // 0.10a22 : textures de champs, selon la saison
		vec2 uv = vec2(UV.x - genre * 1000.0, UV.y);
		int g = int(genre + 0.5);
		int couche = g == 1 ? cultures.x : (g == 2 ? cultures.y : (g == 3 ? cultures.z : g - 4));
		c.rgb *= texture(champs, vec3(uv, float(couche))).rgb * (0.35 + 0.75 * texture(grain, uv * 0.31).r);
	} else if (genre > -0.5 && UV.y > 150.0) {    // 0.11a4 : sols de rue (macadam, pavés, dalles, terre battue)
		float rue = floor((UV.y + 150.0) / 300.0); // rangé dans les trois-centaines de l'UV vertical : 1 à 8
		vec2 uv = vec2(UV.x, UV.y - rue * 300.0);
		if (rue > 8.5) {                          // 0.15a7 : une rue pavée, que le goudron gagne par plaques quand vient son tour
			float tour = (1.0 - c.a) / 0.8;       // rangé dans la transparence de la couleur
			float a = smoothstep(tour * 0.86, tour * 0.86 + 0.14, bitume) * 1.3 - 0.15;
			float n = clamp((texture(grain, uv * 0.23).r - 0.74) / 0.24, 0.0, 1.0);
			float k = smoothstep(n - 0.07, n + 0.07, a);
			vec3 pave = c.rgb * texture(champs, vec3(uv, 5.0)).rgb;
			vec3 goudron = vec3(0.350, 0.334, 0.318) * texture(champs, vec3(uv * 0.3, 4.0)).rgb;
			c = vec4(mix(pave, goudron, k) * 1.67 * (0.93 + 0.13 * texture(grain, uv * 0.033 + vec2(0.37, 0.11)).r), 1.0);
		} else {
		// la texture est centrée sur 0,5 : elle module la couleur de la palette sans la changer. 1,67 et non 2 : le
		// grain ordinaire assombrit les surfaces de 13 % environ, et la ville doit garder sa clarté d'avant
		c.rgb *= texture(champs, vec3(uv, 3.0 + rue)).rgb * 1.67 * (0.93 + 0.13 * texture(grain, uv * 0.11 + vec2(0.37, 0.11)).r);
		}
	} else if (genre > -0.5) {
		// le grain des surfaces (les traits n'en ont pas) ; 0.11a1 : de larges nuances par-dessus, pour que le bitume,
		// les pelouses et les terrains ne soient plus d'une teinte parfaitement égale
		c.rgb *= texture(grain, UV).rgb * (0.885 + 0.15 * texture(grain, UV * 0.043 + vec2(0.37, 0.11)).r);
	}
	if (neige > 0.0 || froid > 0.0) {             // la neige d'hiver (jeu/saisons.gd, SHADER_SOL)
		float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		float k = min(0.94, neige * (0.42 + 0.5 * smoothstep(0.3, 0.6, lum)) + froid * 0.17);
		k *= 1.0 - smoothstep(0.03, 0.12, c.b - max(c.r, c.g));
		c.rgb = mix(c.rgb, vec3(0.93, 0.95, 0.99), k);
	}
	COLOR = c;
}
"""
## 0.10a22 : les champs. Trois cultures (une par lanière) changent de texture avec la saison ; les travaux des
## tracteurs prennent une couche fixe. Le genre est rangé dans les milliers de l'UV.
const COUCHES := ["labour", "ble_printemps", "ble_ete", "chaume"]
## 0.11a4 : les sols de rue, à la suite dans le même tableau de textures (couches 4 à 7). Images centrées sur 0,5
## (outils/rues/preparer.py). MAILLE_RUE : le côté d'un carreau de texture, en unités du plan (un îlot vaut 1).
const RUES := ["macadam", "paves", "dalles", "terre"]
const MACADAM := 1
const PAVES := 2
const DALLES := 3
const TERRE_BATTUE := 4
## 0.11a6 : les sols végétaux, à la suite (couches 8 à 11, outils/sols/preparer.py) : gazon tondu des parcs et des
## jardins, pré de la campagne, herbe rase des bas-côtés et des terrains vagues, terre nue des potagers.
const VEGETAL := ["gazon", "pre", "herbe_rase", "terre_nue"]
const GAZON := 5
const PRE := 6
const HERBE_RASE := 7
const TERRE_NUE := 8
## 0.15a7 : une rue de ville. Pavée en 1950, goudronnée plus tard, chacune à son tour (jeu/carte.gd, regler_bitume).
const RUE_PAVEE := 9
const PAVE_RUE := Color("7d756c")
const MAILLE_RUE := [1.0, 0.30, 0.23, 0.20, 0.30, 0.60, 0.90, 0.60, 0.50, 0.26]
const CULTURES := {"printemps": [1, 1, 0], "ete": [2, 1, 2], "automne": [3, 0, 1], "hiver": [0, 1, 3]}
const TEINTES_CULTURES := [Color(1, 1, 1), Color(0.93, 0.98, 0.9), Color(0.97, 0.94, 0.88)]
static var _champs: Texture2DArray
static var _moyennes: Array = []

const SANS_GRAIN := Vector2(-1000.0, -1000.0)
const COTES_CERCLE := 64

var ville: Node2D
var _grain: ImageTexture
var enneige := false                 # la neige est posée (jeu/saisons.gd)
var _maillage: ArrayMesh
var source: Node2D                   # la copie cuite en texture prend le maillage du sol de la ville
var _sv := PackedVector2Array()      # pendant l'enregistrement : sommets, couleurs, UV du grain, triangles
var _sc := PackedColorArray()
var _su := PackedVector2Array()
var _si := PackedInt32Array()


func _ready() -> void:
	_grain = _texture_grain()
	var m := ShaderMaterial.new()
	m.shader = Shader.new()
	m.shader.code = SHADER
	m.set_shader_parameter("grain", _grain)
	m.set_shader_parameter("champs", textures_champs())
	material = m


static func textures_champs() -> Texture2DArray:
	if _champs == null:
		var images: Array[Image] = []
		var chemins := []
		for n in COUCHES:
			chemins.append("res://assets/champs/%s.png" % n)
		for n in RUES:
			chemins.append("res://assets/rues/%s.png" % n)
		for n in VEGETAL:
			chemins.append("res://assets/sols/%s.png" % n)
		for ch in chemins:
			var im: Image = load(ch).get_image() if ResourceLoader.exists(ch) else null
			if im == null or im.is_empty():          # sans affichage (tests), les images n'existent pas
				im = Image.create(512, 512, false, Image.FORMAT_RGB8)
				im.fill(Color("a99a68") if "champs" in ch else Color(0.5, 0.5, 0.5))
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGB8)
			var petit: Image = im.duplicate()
			petit.resize(1, 1, Image.INTERPOLATE_TRILINEAR)
			_moyennes.append(petit.get_pixel(0, 0))
			im.generate_mipmaps()
			images.append(im)
		_champs = Texture2DArray.new()
		_champs.create_from_images(images)
	return _champs


static func cultures(saison: String) -> Array:
	return CULTURES.get(saison, CULTURES["ete"])


func regler_saison(saison: String) -> void:
	var c := cultures(saison)
	material.set_shader_parameter("cultures", Vector3i(c[0], c[1], c[2]))


## De loin, le sol est une image cuite en été : ce par quoi multiplier chaque culture pour la saison montrée.
static func rapports(saison: String) -> Array:
	textures_champs()
	var out := []
	for k in 3:
		var a: Color = _moyennes[cultures(saison)[k]]
		var b: Color = _moyennes[CULTURES["ete"][k]]
		out.append(Vector3(a.r / b.r, a.g / b.g, a.b / b.b))
	return out


## UV d'un point de champ : les rangs de la texture (à 45°) sont couchés dans le sens des cultures.
static func uv_champ(p: Vector2, centre: Vector2, dir: Vector2, genre: int) -> Vector2:
	var a := (p - centre).dot(dir) * 0.70711
	var b := (p - centre).dot(Vector2(-dir.y, dir.x)) * 0.70711
	return Vector2(a + b + 1000.0 * genre, b - a)


func regler_bitume(x: float) -> void:
	material.set_shader_parameter("bitume", x)


## La neige au sol, de 0 à 1 (et le grand froid de 1954, qui fait disparaître les rues).
func regler_neige(neige: float, froid: float) -> void:
	material.set_shader_parameter("neige", neige)
	material.set_shader_parameter("froid", froid)


## Le maillage du sol, enregistré à la première demande (la copie cuite en texture prend celui de la ville).
func maillage() -> ArrayMesh:
	if source != null:
		return source.maillage()
	if _maillage == null:
		_enregistrer()
	return _maillage


## Refait le maillage au prochain dessin (si le plan de la ville a changé).
func refaire() -> void:
	_maillage = null
	queue_redraw()


func _enregistrer() -> void:
	var debut := Time.get_ticks_usec()
	_sv = PackedVector2Array()
	_sc = PackedColorArray()
	_su = PackedVector2Array()
	_si = PackedInt32Array()
	if ville != null and not ville.carte.is_empty():
		_formes()
	_maillage = ArrayMesh.new()
	if not _si.is_empty():
		var tableaux := []
		tableaux.resize(Mesh.ARRAY_MAX)
		tableaux[Mesh.ARRAY_VERTEX] = _sv
		tableaux[Mesh.ARRAY_COLOR] = _sc
		tableaux[Mesh.ARRAY_TEX_UV] = _su
		tableaux[Mesh.ARRAY_INDEX] = _si
		_maillage.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tableaux)
	_maillage.set_meta("sommets", _sv.size())
	_maillage.set_meta("ms", (Time.get_ticks_usec() - debut) / 1000.0)
	_sv = PackedVector2Array()
	_sc = PackedColorArray()
	_su = PackedVector2Array()
	_si = PackedInt32Array()


# ----------------------------------------------------------------------------- formes rangées dans le maillage
func _sommets(points: PackedVector2Array, couleur: Color, uv: PackedVector2Array) -> int:
	var base := _sv.size()
	_sv.append_array(points)
	var n := points.size()
	var cols := PackedColorArray()
	cols.resize(n)
	cols.fill(couleur)
	_sc.append_array(cols)
	if uv.is_empty():
		var u := PackedVector2Array()
		u.resize(n)
		u.fill(SANS_GRAIN)
		_su.append_array(u)
	else:
		_su.append_array(uv)
	return base


func _d_poly(points: PackedVector2Array, couleur: Color, uv := PackedVector2Array(), texture: Texture2D = null) -> void:
	if points.size() < 3:
		return
	var idx := Geometry2D.triangulate_polygon(points)
	if idx.is_empty():
		return
	var base := _sommets(points, couleur, uv if texture != null else PackedVector2Array())
	for k in idx:
		_si.append(base + k)


func _quad(a: Vector2, b: Vector2, c: Vector2, d: Vector2, couleur: Color) -> void:
	var base := _sommets(PackedVector2Array([a, b, c, d]), couleur, PackedVector2Array())
	_si.append_array(PackedInt32Array([base, base + 1, base + 2, base, base + 2, base + 3]))


func _d_line(a: Vector2, b: Vector2, couleur: Color, w := 1.0) -> void:
	var t := (b - a).orthogonal().normalized() * w * 0.5
	_quad(a + t, b + t, b - t, a - t, couleur)


func _d_polyline(points: PackedVector2Array, couleur: Color, w := 1.0) -> void:
	var n := points.size()
	if n < 2:
		return
	var bords := PackedVector2Array()
	bords.resize(n * 2)
	var prec := Vector2.ZERO
	for i in n:
		var t: Vector2
		if i == n - 1:
			t = prec
		else:
			t = (points[i + 1] - points[i]).normalized().orthogonal()
			if i == 0:
				prec = t
		var tg := (t + prec).normalized() * w * 0.5
		bords[i * 2] = points[i] + tg
		bords[i * 2 + 1] = points[i] - tg
		prec = t
	var base := _sommets(bords, couleur, PackedVector2Array())
	for i in n - 1:
		var k := base + i * 2
		_si.append_array(PackedInt32Array([k, k + 2, k + 3, k, k + 3, k + 1]))


func _d_rect(r: Rect2, couleur: Color, plein := true, w := -1.0) -> void:
	if not plein and w >= 0.0 and (w >= r.size.x or w >= r.size.y):
		r = r.grow(0.5 * w)
		plein = true
	if plein:
		_quad(r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y), couleur)
		return
	var o := 0.5 * w
	for b in [Rect2(r.position + Vector2(-o, -o), Vector2(r.size.x + w, w)), Rect2(r.position + Vector2(r.size.x - o, o), Vector2(w, r.size.y - w)),
			Rect2(r.position + Vector2(-o, r.size.y - o), Vector2(r.size.x + w, w)), Rect2(r.position + Vector2(-o, o), Vector2(w, r.size.y - w))]:
		_quad(b.position, Vector2(b.end.x, b.position.y), b.end, Vector2(b.position.x, b.end.y), couleur)


func _d_circle(c: Vector2, rayon: float, couleur: Color) -> void:
	var pts := PackedVector2Array()
	pts.resize(COTES_CERCLE)
	for k in COTES_CERCLE:
		var a := TAU * k / COTES_CERCLE
		pts[k] = c + Vector2(cos(a), sin(a)) * rayon
	var base := _sommets(pts, couleur, PackedVector2Array())
	for k in range(1, COTES_CERCLE - 1):
		_si.append_array(PackedInt32Array([base, base + k, base + k + 1]))


## Texture de grain raccordable : nuances larges et grain fin, autour de 0,86.
func _texture_grain() -> ImageTexture:
	var n := 256
	var large := FastNoiseLite.new()
	large.seed = 1950
	large.frequency = 0.012
	var fin := FastNoiseLite.new()
	fin.seed = 1951
	fin.frequency = 0.11
	var a := large.get_seamless_image(n, n)
	var b := fin.get_seamless_image(n, n)
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	for y in n:
		for x in n:
			var v := 0.86 + (a.get_pixel(x, y).r - 0.5) * 0.18 + (b.get_pixel(x, y).r - 0.5) * 0.12 + rng.randf_range(-0.025, 0.025)
			img.set_pixel(x, y, Color(v, v, v))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


## `rue` (0.11a4) : 0 pour le grain ordinaire, sinon un sol de rue (MACADAM, PAVES, DALLES, TERRE_BATTUE) ou, depuis
## la 0.11a6, un sol végétal (GAZON, PRE, HERBE_RASE, TERRE_NUE).
func _poly(points: PackedVector2Array, couleur: Color, maille := 3.0, rue := 0) -> void:
	if points.size() < 3:
		return
	var uv := PackedVector2Array()
	if rue > 0:
		# l'UV reste petit (précision des tablettes) : on retire au polygone entier un nombre entier de carreaux
		var cote: float = MAILLE_RUE[rue]
		var base := (points[0] / cote / 64.0).floor() * 64.0
		for p in points:
			uv.append(p / cote - base + Vector2(0.0, 300.0 * rue))
	else:
		for p in points:
			uv.append(p / maille)
	_d_poly(points, couleur, uv, _grain)


func _rect(r: Rect2, couleur: Color, maille := 3.0, rue := 0) -> void:
	_poly(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)]), couleur, maille, rue)


func _terrain(a: Dictionary, marge := 0.0) -> Rect2:
	var u0 := V.bloc_u(a["i"])
	var v0 := V.bloc_v(a["j"])
	return Rect2(u0 - marge, v0 - marge, V.fin_u(a["i"], a["l"]) - u0 + 2.0 * marge, V.fin_v(a["j"], a["h"]) - v0 + 2.0 * marge)


func _case(x: int, y: int) -> Rect2:
	return Rect2(V.bloc_u(x), V.bloc_v(y), 1.0, 1.0)


func _trace_lisse(trace: Array, pas := 6) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var n := trace.size()
	for k in n - 1:
		var p0 := Vector2(trace[max(k - 1, 0)][0], trace[max(k - 1, 0)][1])
		var p1 := Vector2(trace[k][0], trace[k][1])
		var p2 := Vector2(trace[k + 1][0], trace[k + 1][1])
		var p3 := Vector2(trace[min(k + 2, n - 1)][0], trace[min(k + 2, n - 1)][1])
		for s in pas:
			var g := p1.cubic_interpolate(p2, p0, p3, float(s) / pas)
			pts.append(Vector2(V.axe_u(g.x), V.axe_v(g.y)))
	pts.append(Vector2(V.axe_u(trace[n - 1][0]), V.axe_v(trace[n - 1][1])))
	return pts


func _draw() -> void:
	if ville == null or ville.carte.is_empty():
		return
	draw_mesh(maillage(), null)


func _formes() -> void:
	var m := 0.6
	var tout := Rect2(-m, -m, V.axe_u(ville.gw) + 2.0 * m, V.axe_v(ville.gh) + 2.0 * m)
	_rect(tout, HERBE, 5.0, PRE)
	_campagne()
	_circuit()
	_eau(tout)
	_chemins()
	_parcelles()
	_voies()
	_routes_courbes()
	_ponts()
	_voie_ferree()


# ----------------------------------------------------------------------------- campagne
func _campagne() -> void:
	for a in ville.campagne + ville.terrains_usine.values():      # 0.15a5 : un terrain industriel est un champ tant qu'on n'y bâtit pas
		var i: int = a["i"]
		var j: int = a["j"]
		# contour passant par tous les nœuds du bord : deux champs voisins partagent exactement leur limite
		var poly := PackedVector2Array()
		for x in range(i, i + a["l"]):
			poly.append(ville.coin_champ(x, j))
		for y in range(j, j + a["h"]):
			poly.append(ville.coin_champ(i + a["l"], y))
		for x in range(i + a["l"], i, -1):
			poly.append(ville.coin_champ(x, j + a["h"]))
		for y in range(j + a["h"], j, -1):
			poly.append(ville.coin_champ(i, y))
		var var_: int = a["vis"] - 1
		var hach: int = absi((i * 73856093) ^ (j * 19349663))
		match a["sous_type"]:
			"bois":
				_poly(poly, SOUS_BOIS, 3.0, PRE)
			"ferme":
				_poly(poly, HERBE.darkened(0.03), 3.0, PRE)
				var c := Vector2(V.bloc_u(i) + 0.5, V.bloc_v(j) + 0.5)
				_poly(PackedVector2Array([c + Vector2(-0.42, -0.42), c + Vector2(0.42, -0.40), c + Vector2(0.40, 0.42), c + Vector2(-0.44, 0.40)]), COUR_FERME, 1.5, TERRE_BATTUE)
			"champ":
				# lanières de cultures, dans une direction propre à chaque champ (pas celle de la grille)
				var angle := float(hach % 628) / 100.0
				var dir := Vector2(cos(angle), sin(angle))
				var perp := Vector2(-dir.y, dir.x)
				var centre := Vector2.ZERO
				for p in poly:
					centre += p
				centre /= poly.size()
				var rayon := 0.0
				for p in poly:
					rayon = maxf(rayon, p.distance_to(centre))
				var bandes: int = 3 + (hach >> 4) % 4
				for k in bandes:
					var culture: int = (var_ + k + (hach >> 7) % 2) % 3
					var t0 := -rayon + 2.0 * rayon * k / bandes
					var t1 := -rayon + 2.0 * rayon * (k + 1) / bandes
					var bande := PackedVector2Array([centre + perp * t0 - dir * rayon, centre + perp * t1 - dir * rayon,
							centre + perp * t1 + dir * rayon, centre + perp * t0 + dir * rayon])
					for morceau in Geometry2D.intersect_polygons(poly, bande):
						var uv := PackedVector2Array()
						for p in morceau:
							uv.append(uv_champ(p, centre, dir, 1 + culture))
						_d_poly(morceau, TEINTES_CULTURES[culture], uv, _grain)
			"foire":                             # 0.18a2 : l'herbe usée du champ de foire
				var r: Rect2 = ville.champ_de_foire[0].merge(ville.champ_de_foire[1]).merge(ville.champ_de_foire[2]).grow(0.10)
				var c := Vector2(0.32, 0.32)
				_poly(PackedVector2Array([r.position + Vector2(c.x, 0), Vector2(r.end.x - c.x, r.position.y), Vector2(r.end.x, r.position.y + c.y), r.end - Vector2(0, c.y),
						r.end - Vector2(c.x, 0), Vector2(r.position.x + c.x, r.end.y), Vector2(r.position.x, r.end.y - c.y), r.position + Vector2(0, c.y)]), Color("a89d7c"), 1.5, HERBE_RASE)
			_:
				pass      # pré : l'herbe du fond
		# haie sur le pourtour
		var ferme := poly.duplicate()
		ferme.append(poly[0])
		_d_polyline(ferme, HAIE, 0.045)


# ----------------------------------------------------------------------------- circuit d'essai (0.10a12)
const PELOUSE_RASE := Color("86a266")
const BETON_PISTE := Color("d6cab6")
const JOINT_PISTE := Color("a99d8a")
const BORD_ROUGE := Color("b4523e")
const BORD_BLANC := Color("ece6da")


## Pelouse tondue en bandes, piste de béton clair aux bordures rouges et blanches dans les virages, joints de dilatation,
## damier de la ligne d'arrivée, allée du portail. Dessiné dans le repère du plan.
func _circuit() -> void:
	var c: Dictionary = ville.circuit
	if c.is_empty():
		return
	var r: Rect2 = c["rect"]
	_rect(r.grow(0.08), PELOUSE_RASE, 2.0, GAZON)
	# bandes de tonte, dans le sens de la grande ligne droite
	var selon_v: bool = c["selon_v"]
	var larg := 0.16
	var k := 0
	var x := r.position.x if not selon_v else r.position.y
	var fin := r.end.x if not selon_v else r.end.y
	while x < fin:
		if k % 2 == 1:
			var x2 := minf(x + larg, fin)
			_rect(Rect2(r.position.x, x, r.size.x, x2 - x) if selon_v else Rect2(x, r.position.y, x2 - x, r.size.y), PELOUSE_RASE.lightened(0.07), 2.0, GAZON)
		x += larg
		k += 1
	# allée du portail : du carrefour à la piste
	var al: Array = c["allee"]
	_ruban(PackedVector2Array([al[1], al[0]]), 0.17, BETON_PISTE.darkened(0.04), false)
	var ac: PackedVector2Array = c["acces"]
	if ac.size() >= 2:
		_ruban(ac, 0.2, BAS_COTE, false)
		_ruban(ac, 0.14, CHAUSSEE_ROUTE.lightened(0.12), false)
	# piste
	var p: PackedVector2Array = c["piste"]
	var w: float = V.PISTE_LARGEUR
	_ruban(p, w, BETON_PISTE, true)
	var n := p.size()
	var nor := []
	for i in n:
		var t := (p[(i + 1) % n] - p[(i - 1 + n) % n]).normalized()
		nor.append(Vector2(-t.y, t.x))
	var bords_e := PackedVector2Array()
	var bords_i := PackedVector2Array()
	for i in n + 1:
		bords_e.append(p[i % n] + nor[i % n] * w / 2.0)
		bords_i.append(p[i % n] - nor[i % n] * w / 2.0)
	_d_polyline(bords_e, JOINT_PISTE, 0.01)
	_d_polyline(bords_i, JOINT_PISTE, 0.01)
	for i in range(0, n, 3):
		_d_line(p[i] + nor[i] * w / 2.0, p[i] - nor[i] * w / 2.0, JOINT_PISTE, 0.005)
	# bordures dans les virages, des deux côtés
	var courbe: Array = c["courbe"]
	var kb := 0.04
	for i in n:
		var j := (i + 1) % n
		if not (courbe[i] or courbe[j]):
			continue
		var col := BORD_ROUGE if (i / 1) % 2 == 0 else BORD_BLANC
		for sgn in [1.0, -1.0]:
			var a0: Vector2 = p[i] + nor[i] * sgn * w / 2.0
			var a1: Vector2 = p[j] + nor[j] * sgn * w / 2.0
			var b0: Vector2 = p[i] + nor[i] * sgn * (w / 2.0 + kb)
			var b1: Vector2 = p[j] + nor[j] * sgn * (w / 2.0 + kb)
			_poly(PackedVector2Array([a0, a1, b1, b0]), col, 1.0)
	# damier de la ligne d'arrivée
	var arr: Array = c["arrivee"]
	var o: Vector2 = arr[0]
	var tg: Vector2 = Vector2(arr[1]).normalized()
	var nr := Vector2(-tg.y, tg.x)
	var cases := 8
	var cote := w / cases
	for ri in 2:
		for ci in cases:
			var q0 := o + nr * (-w / 2.0 + ci * cote) + tg * (ri - 1) * cote
			var q := PackedVector2Array([q0, q0 + nr * cote, q0 + nr * cote + tg * cote, q0 + tg * cote])
			_d_poly(q, Color("2e2c2a") if (ri + ci) % 2 == 0 else Color("f0ece4"))


## Une bande de largeur w le long d'un tracé (fermé ou non), en quadrilatères grainés.
func _ruban(p: PackedVector2Array, w: float, col: Color, ferme: bool) -> void:
	var n := p.size()
	if n < 2:
		return
	var nor := []
	for i in n:
		var av := p[(i + 1) % n] if (ferme or i < n - 1) else p[i]
		var ar := p[(i - 1 + n) % n] if (ferme or i > 0) else p[i]
		var t := (av - ar).normalized()
		nor.append(Vector2(-t.y, t.x))
	var fin := n if ferme else n - 1
	for i in fin:
		var j := (i + 1) % n
		var d := 0.003                     # léger recouvrement : pas de fente entre deux morceaux
		var ti := (p[j] - p[i]).normalized() * d
		_poly(PackedVector2Array([p[i] + nor[i] * w / 2.0 - ti, p[j] + nor[j] * w / 2.0 + ti, p[j] - nor[j] * w / 2.0 + ti,
				p[i] - nor[i] * w / 2.0 - ti]), col, 1.5)


func _chemins() -> void:
	for c in ville.chemins:
		var pts := PackedVector2Array()
		for k in 21:
			var t := k / 20.0
			pts.append(c[0].lerp(c[1], t).lerp(c[1].lerp(c[2], t), t))
		_d_polyline(pts, CHEMIN, 0.08)
		_d_polyline(pts, HERBE.lerp(CHEMIN, 0.5), 0.02)


# ----------------------------------------------------------------------------- eau
func _eau(tout: Rect2) -> void:
	for e in ville.carte["eau"]:
		var pts := _trace_lisse(e["trace"])
		if e["type"] == "mer":
			# la plage commence au pied de la digue de la promenade
			var vo := V.voie(false, ville.ligne_cote)
			var digue: float = V.axe_u(ville.ligne_cote) + vo["ecart"] / 2.0
			var cote := PackedVector2Array()
			for p in pts:
				cote.append(Vector2(maxf(p.x, digue + 0.50), p.y))
			for bande in [[-0.60, SABLE], [-0.08, SABLE_MOUILLE], [0.0, MER], [0.9, MER_LARGE]]:
				var poly := PackedVector2Array([Vector2(cote[0].x + bande[0], tout.position.y)])
				for p in cote:
					poly.append(p + Vector2(bande[0], 0))
				poly.append(Vector2(cote[cote.size() - 1].x + bande[0], tout.end.y))
				poly.append(Vector2(tout.end.x, tout.end.y))
				poly.append(Vector2(tout.end.x, tout.position.y))
				_poly(poly, bande[1], 2.0)
			for k in 3:
				var ligne := PackedVector2Array()
				for p in cote:
					ligne.append(p + Vector2(0.05 + 0.09 * k + 0.02 * sin(p.y * 9.0 + k * 2.0), 0))
				_d_polyline(ligne, Color(ECUME, 0.8 - 0.22 * k), 0.016)
		else:
			_d_polyline(pts, BERGE, 0.72)
			_d_polyline(pts, RIVIERE, 0.56)
			var reflet := PackedVector2Array()
			for p in pts:
				reflet.append(p + Vector2(0, -0.12))
			_d_polyline(reflet, Color(ECUME, 0.25), 0.02)
			_quais(pts)


const PIERRE := Color("cfc6b6")
const DEMI_RIVIERE := 0.28

## 0.18a2 : là où la ville borde la rivière, la berge est maçonnée : un quai dallé jusqu'à la rue, sa bordure de pierre et le
## mur qui descend dans l'eau (on ne voit que celui de la rive du fond).
func _quais(pts: PackedVector2Array) -> void:
	if pts[0].x > pts[pts.size() - 1].x:                # ville retournée : la rivière est décrite dans l'autre sens
		pts = pts.duplicate()
		pts.reverse()
	var j := floori(float(ville.carte["eau"][0]["trace"][0][1]))
	for q in ville.quais:
		var rive: float = q[0]
		var u0 := V.bloc_u(q[1]) - V.TROT
		var u1 := V.fin_u(q[1], q[2] - q[1]) + V.TROT
		var bord := PackedVector2Array()
		for u in [u0] + Array(pts).filter(func(p): return p.x > u0 and p.x < u1).map(func(p): return p.x) + [u1]:
			bord.append(Vector2(u, _v_riviere(pts, u) + rive * DEMI_RIVIERE))
		var rue: float = V.axe_v(j) + V.voie(true, j)["ecart"] / 2.0 if rive < 0.0 else V.axe_v(j + 1) - V.voie(true, j + 1)["ecart"] / 2.0
		var poly := bord.duplicate()
		poly.append(Vector2(u1, rue))
		poly.append(Vector2(u0, rue))
		_poly(poly, TROTTOIR.darkened(0.04), 1.0, DALLES)
		if rive < 0.0:                                  # le mur, puis son ombre sur l'eau
			for couche in [[0.030, PIERRE.darkened(0.38), 0.060], [0.075, Color(0.10, 0.16, 0.17, 0.35), 0.035]]:
				var l := PackedVector2Array()
				for p in bord:
					l.append(p + Vector2(0, couche[0]))
				_d_polyline(l, couche[1], couche[2])
		_d_polyline(bord, PIERRE, 0.040)


## Le fil de la rivière, toujours décrit de gauche à droite.
func cours(trace: Array) -> PackedVector2Array:
	var pts := _trace_lisse(trace)
	if pts[0].x > pts[pts.size() - 1].x:
		pts.reverse()
	return pts


func _v_riviere(pts: PackedVector2Array, u: float) -> float:
	for k in range(1, pts.size()):
		if pts[k].x >= u:
			var f := (u - pts[k - 1].x) / maxf(pts[k].x - pts[k - 1].x, 0.0001)
			return lerpf(pts[k - 1].y, pts[k].y, clampf(f, 0.0, 1.0))
	return pts[pts.size() - 1].y


## 0.18a2 : les ponts des rues de la ville : l'ombre du tablier sur l'eau, les parapets de pierre de part et d'autre.
func _ponts() -> void:
	for e in ville.carte["eau"]:
		if e["type"] == "mer":
			continue
		var pts := cours(e["trace"])
		var j := floori(float(e["trace"][0][1]))
		for v in ville.voies:
			var a: Vector2i = v["a"]
			var b: Vector2i = v["b"]
			if a.x != b.x or mini(a.y, b.y) != j:
				continue
			var vo := V.voie(false, a.x)
			var u: float = V.axe_u(a.x) + vo["decalage"]
			var m := _v_riviere(pts, u)
			var demi: float = vo["ecart"] / 2.0 - 0.01
			var h := DEMI_RIVIERE + 0.06
			_d_line(Vector2(u + demi + 0.07, m - DEMI_RIVIERE + 0.03), Vector2(u + demi + 0.07, m + DEMI_RIVIERE - 0.02), Color(0.08, 0.13, 0.14, 0.38), 0.10)
			for c in [-1.0, 1.0]:
				var bord: float = vo["chaussee"] / 2.0
				_rect(Rect2(u + (bord if c > 0.0 else -demi), m - h, demi - bord, 2.0 * h), TROTTOIR, 1.0, DALLES)
				_d_line(Vector2(u + c * demi, m - h - 0.02), Vector2(u + c * demi, m + h + 0.02), PIERRE, 0.034)
			_d_line(Vector2(u + demi + 0.028, m - DEMI_RIVIERE), Vector2(u + demi + 0.028, m + DEMI_RIVIERE), PIERRE.darkened(0.42), 0.026)


# ----------------------------------------------------------------------------- îlots et terrains
func _parcelles() -> void:
	for a in ville.parcelles:
		var t := _terrain(a, V.TROT)
		_rect(t, TROTTOIR, 1.0, DALLES)      # 0.11a4 : des dalles, à la place du quadrillage tracé
		_d_rect(t.grow(-0.008), BORDURE, false, 0.016)
		var r := _terrain(a)
		var usage: String = a.get("usage", "")
		var fam: String = a.get("famille", "")
		if usage == "concession":
			_pave(r, PAVE, PAVE_JOINT, 0.1)
		elif usage != "":
			_rect(r, BETON, 1.5)
		elif fam == "parc":
			_rect(r, PELOUSE, 2.0, GAZON)
			var c := r.get_center()
			_d_line(Vector2(r.position.x, c.y), Vector2(r.end.x, c.y), ALLEE, 0.07)
			_d_line(Vector2(c.x, r.position.y), Vector2(c.x, r.end.y), ALLEE, 0.07)
			_d_rect(r.grow(-0.06), ALLEE, false, 0.05)
			_d_circle(c, 0.22, ALLEE)
			_d_circle(c, 0.15, RIVIERE)
		elif fam in ["bourgeois", "touristique"]:
			_rect(r, JARDIN_PRIVE, 2.0, GAZON)
			_d_rect(r.grow(-0.02), HAIE, false, 0.035)
		elif fam == "centre":
			_rect(r, COUR, 1.5, TERRE_BATTUE)
		elif fam == "gare":
			_rect(r, BALLAST.lightened(0.15), 1.5)
		else:
			_rect(r, SOL_ILOT, 1.5, TERRE_BATTUE)
		# potagers des corons, entre les deux rangées de maisons
		for cx in range(a["i"], a["i"] + a["l"]):
			for cy in range(a["j"], a["j"] + a["h"]):
				if ville.potagers.has(Vector2i(cx, cy)):
					_potagers(ville.potagers[Vector2i(cx, cy)], _case(cx, cy), cx * 31 + cy * 17)
		# décors : îlots laissés sans bâtiment
		for cx in range(a["i"], a["i"] + a["l"]):
			for cy in range(a["j"], a["j"] + a["h"]):
				var d: String = ville.decors.get(Vector2i(cx, cy), "")
				if d != "":
					_decor(d, _case(cx, cy))
	for am in ville.amenagements:
		_amenagement(am[0], am[1], am[2])


## Une surface pavée. 0.11a4 : la texture de pavés, à la place d'un quadrillage tracé (`joint` et `pas` ne servent plus).
func _pave(r: Rect2, fond: Color, _joint: Color, _pas: float) -> void:
	_rect(r, fond, 1.0, PAVES)


func _decor(d: String, r: Rect2) -> void:
	match d:
		"place":
			_pave(r, PLACE, PLACE.darkened(0.12), 0.05)
			_d_rect(r.grow(-0.06), PLACE.darkened(0.2), false, 0.02)
			_d_circle(r.get_center() + Vector2(-0.22, -0.22), 0.07, PLACE.darkened(0.25))
		"eglise":
			_rect(r, PELOUSE, 1.5, GAZON)
		"square", "jardin":
			_rect(r, PELOUSE, 2.0, GAZON)
			var c := r.get_center()
			_d_line(r.position + Vector2(0.05, 0.05), r.end - Vector2(0.05, 0.05), ALLEE, 0.05)
			_d_line(Vector2(r.end.x - 0.05, r.position.y + 0.05), Vector2(r.position.x + 0.05, r.end.y - 0.05), ALLEE, 0.05)
			_d_circle(c, 0.12, ALLEE)
			if d == "jardin":
				for k in 4:
					_d_circle(c + Vector2(cos(k * PI / 2), sin(k * PI / 2)) * 0.25, 0.06, Color("c06a5a"))
			_d_rect(r.grow(-0.015), HAIE, false, 0.03)
		"jardins":
			_rect(r, TERRE, 1.5, TERRE_NUE)
			var couleurs := [Color("7c9a5a"), Color("8a6f52"), Color("98ad6a"), Color("6f8c52")]
			var n := 6
			for k in n:
				var bande := Rect2(r.position.x + 0.05, r.position.y + 0.05 + k * 0.9 / n, 0.9, 0.9 / n - 0.03)
				_rect(bande, couleurs[k % 4], 1.0, TERRE_NUE)
				for s in 4:
					var yy := bande.position.y + (s + 0.5) * bande.size.y / 4
					_d_line(Vector2(bande.position.x + 0.02, yy), Vector2(bande.end.x - 0.02, yy), couleurs[k % 4].darkened(0.15), 0.01)
		"terrain_vague":
			_rect(r, TERRE.lerp(HERBE, 0.35), 1.5, HERBE_RASE)
			for k in 7:
				var p := r.position + Vector2(fmod(k * 0.37, 0.9) + 0.05, fmod(k * 0.53, 0.9) + 0.05)
				_d_circle(p, 0.05 + 0.02 * (k % 3), HERBE.darkened(0.1))


# ----------------------------------------------------------------------------- voies
func _segment(v: Dictionary) -> Array:
	## [axe de la voie : début, fin, selon_u, k (ligne), données de la voie]
	var a: Vector2i = v["a"]
	var b: Vector2i = v["b"]
	if b.x < a.x or b.y < a.y:
		var t := a
		a = b
		b = t
	var selon_u := a.y == b.y
	var k := a.y if selon_u else a.x
	return [V.noeud(a), V.noeud(b), selon_u, k, V.voie(selon_u, k), a, b]


## Rectangle d'une voie : largeur w autour de son axe (décalé de d), prolongée aux deux bouts jusqu'au milieu
## du carrefour.
func _bande(s: Array, w: float, d: float) -> Rect2:
	var a: Vector2 = s[0]
	var b: Vector2 = s[1]
	var na: Vector2i = s[5]
	var nb: Vector2i = s[6]
	if s[2]:
		var ea: float = V.voie(false, na.x)["ecart"] / 2.0
		var eb: float = V.voie(false, nb.x)["ecart"] / 2.0
		return Rect2(a.x - ea, a.y + d - w / 2.0, b.x - a.x + ea + eb, w)
	var ea2: float = V.voie(true, na.y)["ecart"] / 2.0
	var eb2: float = V.voie(true, nb.y)["ecart"] / 2.0
	return Rect2(a.x + d - w / 2.0, a.y - ea2, w, b.y - a.y + ea2 + eb2)


func _voies() -> void:
	var segs := []
	for v in ville.voies:
		if ville.aretes_remplacees.has(V.cle_arete(v["a"], v["b"])):
			continue
		var s := _segment(v)
		s.append(ville.bordee(v))
		s.append(v["route"])
		segs.append(s)
	# 1. accotements : contre-allées, trottoirs, bas-côtés, digue
	for s in segs:
		var vo: Dictionary = s[4]
		var couleur := TROTTOIR
		match vo["type"]:
			"boulevard", "avenue":
				couleur = CONTRE_ALLEE
			"promenade":
				couleur = DIGUE
			"ruelle":
				couleur = RUELLE
			"rurale":
				couleur = BAS_COTE
		if not s[7]:
			couleur = BAS_COTE
		var matiere := 0
		if couleur == TROTTOIR or couleur == DIGUE:
			matiere = DALLES
		elif couleur == CONTRE_ALLEE or couleur == RUELLE:
			matiere = TERRE_BATTUE
		elif couleur == BAS_COTE:
			matiere = HERBE_RASE
		_rect(_bande(s, vo["ecart"], 0.0), couleur, 1.0, matiere)
		if vo["type"] == "boulevard" and s[7]:
			# bandes plantées de part et d'autre de la chaussée
			var off: float = (vo["chaussee"] / 2.0 + vo["ecart"] / 2.0) / 2.0
			_rect(_bande(s, 0.07, off), BANDE_VERTE, 1.0, GAZON)
			_rect(_bande(s, 0.07, -off), BANDE_VERTE, 1.0, GAZON)
	# 2. chaussées, les plus étroites d'abord ; les grandes voies passent par-dessus aux carrefours
	var ordre := ["ruelle", "rue", "rurale", "avenue", "promenade", "boulevard"]
	for typ in ordre:
		for s in segs:
			var vo: Dictionary = s[4]
			if vo["type"] != typ:
				continue
			var couleur := CHAUSSEE_ROUTE if s[8] else CHAUSSEE
			if typ == "ruelle":
				couleur = RUELLE.darkened(0.12)
			var matiere := PAVES if typ == "ruelle" else MACADAM
			if typ == "rue" and not s[8] and s[7]:
				matiere = RUE_PAVEE              # son tour vient tôt au centre, tard au bout de la ville
				var tour := clampf(0.18 + 0.055 * (s[0] as Vector2).distance_to(ville.coeur_du_plan()) + float(absi(hash([s[2], s[3], 1955])) % 100) / 400.0, 0.0, 1.0)
				couleur = Color(PAVE_RUE, 1.0 - 0.8 * tour)
			_rect(_bande(s, vo["chaussee"], vo["decalage"]), couleur, 0.6, matiere)
	# 3. marquage : ligne médiane des voies principales et bord de digue
	for s in segs:
		var vo: Dictionary = s[4]
		if s[8] and vo["type"] in ["boulevard", "avenue", "promenade", "rurale"]:
			var a: Vector2 = s[0]
			var b: Vector2 = s[1]
			var d := Vector2(0, vo["decalage"]) if s[2] else Vector2(vo["decalage"], 0)
			for k in range(1, 6):
				_d_line(a.lerp(b, (k + 0.2) / 7.0) + d, a.lerp(b, (k + 0.65) / 7.0) + d, LIGNE, 0.012)
		if vo["type"] == "promenade":
			var r := _bande(s, 0.035, vo["ecart"] / 2.0 - 0.018)
			_rect(r, DIGUE.darkened(0.25), 1.0)


func _routes_courbes() -> void:
	for rr in ville.routes_rurales:
		_d_polyline(rr, BAS_COTE, 0.28)
		_d_polyline(rr, CHAUSSEE_ROUTE, 0.17)
		var n: int = rr.size()
		for k in range(1, n - 1, 2):
			_d_line(rr[k].lerp(rr[k + 1], 0.2), rr[k].lerp(rr[k + 1], 0.75), LIGNE, 0.012)


func _voie_ferree() -> void:
	var traces: Array = [ville.rail] + ville.voies_gare
	for t in traces:
		if t.size() < 2:
			continue
		_d_polyline(t, BALLAST, 0.15)
	for t in traces:
		if t.size() < 2:
			continue
		# traverses
		for k in t.size() - 1:
			var a: Vector2 = t[k]
			var b: Vector2 = t[k + 1]
			var l := a.distance_to(b)
			var dir := (b - a) / maxf(l, 0.0001)
			var n := Vector2(-dir.y, dir.x)
			var s := 0.0
			while s < l:
				var p := a + dir * s
				_d_line(p - n * 0.06, p + n * 0.06, TRAVERSE, 0.018)
				s += 0.055
		for cote in [-0.032, 0.032]:
			var rails := PackedVector2Array()
			for k in t.size():
				var a: Vector2 = t[maxi(k - 1, 0)]
				var b: Vector2 = t[mini(k + 1, t.size() - 1)]
				var dir := (b - a).normalized()
				rails.append(t[k] + Vector2(-dir.y, dir.x) * cote)
			_d_polyline(rails, RAIL, 0.012)


## Jardins des corons : une bande de terre par maison, perpendiculaire aux rangées, avec planches de légumes,
## allée centrale et clôtures.
func _potagers(info: Array, case: Rect2, graine: int) -> void:
	var lr: Rect2 = info[0]
	var selon_u: bool = info[1]
	var j := Rect2(case.position + lr.position * case.size, lr.size * case.size)
	_rect(j, TERRE, 1.0, TERRE_NUE)
	var couleurs := [Color("7c9a5a"), Color("8a6f52"), Color("98ad6a"), Color("6f8c52"), Color("a39060")]
	var n := 7
	for k in n:
		var b: Rect2
		if selon_u:
			b = Rect2(j.position.x + k * j.size.x / n, j.position.y, j.size.x / n, j.size.y)
		else:
			b = Rect2(j.position.x, j.position.y + k * j.size.y / n, j.size.x, j.size.y / n)
		var m := b.grow(-0.012)
		var c: Color = couleurs[(graine + k * 3) % couleurs.size()]
		_rect(m, c, 1.0)
		# rangs de légumes
		for s in 5:
			if selon_u:
				var yy := m.position.y + (s + 0.5) * m.size.y / 5
				_d_line(Vector2(m.position.x + 0.01, yy), Vector2(m.end.x - 0.01, yy), c.darkened(0.18), 0.008)
			else:
				var xx := m.position.x + (s + 0.5) * m.size.x / 5
				_d_line(Vector2(xx, m.position.y + 0.01), Vector2(xx, m.end.y - 0.01), c.darkened(0.18), 0.008)
		_d_rect(b, HAIE.darkened(0.2), false, 0.006)


## Paysagisme et parkings : allées gravillonnées, pelouses tondues en bandes, parterres bordés de buis et
## fleuris, haies taillées, parvis pavés, parkings aux places tracées.
func _amenagement(type: String, r: Rect2, detail) -> void:
	match type:
		"pelouse":
			_rect(r, PELOUSE, 1.0, GAZON)
			var k := r.position.x + 0.05
			var clair := true
			while k < r.end.x:
				if clair:
					_rect(Rect2(k, r.position.y, minf(0.05, r.end.x - k), r.size.y), PELOUSE.lightened(0.06), 1.0)
				clair = not clair
				k += 0.05
		"allee":
			_rect(r, ALLEE, 1.0)
			_d_rect(r, ALLEE.darkened(0.12), false, 0.006)
		"parvis":
			_pave(r, PLACE, PLACE.darkened(0.10), 0.04)
			_d_rect(r, BORDURE, false, 0.01)
		"parterre":
			_rect(r, PELOUSE.darkened(0.04), 1.0, GAZON)
			_d_rect(r.grow(-0.012), HAIE.darkened(0.15), false, 0.022)
			var fleurs := [Color("b8463c"), Color("e8dcc0"), Color("d8a840"), Color("8a5a9a")]
			var c := r.get_center()
			var f := r.grow(-0.05)
			if f.size.x > 0.04 and f.size.y > 0.04:
				# broderie de buis : croix d'allées fines, rosace fleurie au centre, massifs aux angles
				_d_line(Vector2(f.position.x, c.y), Vector2(f.end.x, c.y), ALLEE, 0.012)
				_d_line(Vector2(c.x, f.position.y), Vector2(c.x, f.end.y), ALLEE, 0.012)
				var m := minf(f.size.x, f.size.y)
				_d_circle(c, m * 0.16, HAIE.darkened(0.15))
				_d_circle(c, m * 0.12, fleurs[0])
				_d_circle(c, m * 0.06, fleurs[1])
				for k in 4:
					var q := Vector2(f.position.x if k % 2 == 0 else f.end.x, f.position.y if k < 2 else f.end.y)
					var b := Rect2(q.lerp(c, 0.35) - Vector2(m, m) * 0.07, Vector2(m, m) * 0.14)
					_rect(b, fleurs[2 + k % 2].darkened(0.1), 1.0)
		"haie":
			_rect(r, HAIE.darkened(0.12), 1.0)
			_d_rect(r, HAIE.lightened(0.10), false, 0.004)
		"parking":
			_rect(r, CHAUSSEE.lightened(0.10), 1.0, MACADAM)
			_d_rect(r, BORDURE, false, 0.012)
			var selon_u: bool = detail["selon_u"]
			var l: float = detail["largeur"]
			var p: float = detail["profondeur"]
			for d0 in detail["rangees"]:
				var longueur := r.size.y if selon_u else r.size.x
				var n := int(floor((longueur - 0.02) / l))
				for k in n + 1:
					var t := 0.01 + k * l
					if selon_u:
						_d_line(r.position + Vector2(d0, t), r.position + Vector2(d0 + p, t), LIGNE, 0.007)
					else:
						_d_line(r.position + Vector2(t, d0), r.position + Vector2(t, d0 + p), LIGNE, 0.007)
