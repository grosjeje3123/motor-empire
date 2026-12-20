# 0.10a10 : la grève se voit devant l'usine (texte de GPT sur la ville vivante) : quand l'usine du joueur est en grève
# (le trimestre de la grève et le suivant) ou pendant un mouvement social, un piquet se tient sur le trottoir devant
# la grille : grévistes, banderole, brasero, pancartes (planche GPT, outils/batiments/greve/decouper.py).
extends RefCounted

const Ville = preload("res://ville/ville.gd")

## Ancre (milieu du pied, pixels de l'image), échelle (pixels de la ville par pixel de l'image).
const ELEMENTS := {
	"greviste_pancarte": [Vector2(89, 419), 0.165],
	"greviste_bras_croises": [Vector2(60, 325), 0.165],
	"greviste_drapeau": [Vector2(111, 421), 0.165],
	"grevistes_mains": [Vector2(123, 333), 0.165],
	"brasero": [Vector2(81, 346), 0.09],
	"banderole": [Vector2(182, 360), 0.2],
	"palette": [Vector2(184, 293), 0.08],
	"pancarte": [Vector2(111, 361), 0.15],
}
## Le piquet le long de la façade avant gauche de la parcelle (u depuis son coin avant, v au-delà de la clôture).
const PIQUET := [["palette", -0.90, 0.05], ["brasero", -0.78, 0.10], ["grevistes_mains", -0.70, 0.06], ["banderole", -0.56, 0.03],
		["greviste_pancarte", -0.42, 0.06], ["greviste_drapeau", -0.32, 0.05], ["greviste_bras_croises", -0.22, 0.07], ["pancarte", -0.12, 0.03]]

var ville: Ville
var _sprites: Array = []
var _actif := false
var _attente := 0.0


func _init(v: Ville) -> void:
	ville = v


static func en_greve() -> bool:
	if not Jeu.fondee() or Jeu.finie():
		return false
	var c = Jeu.joueur
	var w = Jeu.world
	return (c.greve_t >= 0 and w.t - c.greve_t <= 1) or w.strike < 1.0


func avancer(delta: float) -> void:
	_attente -= delta
	if _attente > 0.0:
		return
	_attente = 1.0
	var veut := en_greve()
	if veut == _actif:
		return
	_actif = veut
	for sp in _sprites:
		if is_instance_valid(sp):
			sp.queue_free()
	_sprites.clear()
	if not veut:
		return
	for a in ville.parcelles:
		if a.get("usage", "") != "usine_joueur":
			continue
		var fu := Ville.fin_u(a["i"], a["l"])
		var fv := Ville.fin_v(a["j"], a["h"])
		for x in PIQUET:
			var e: Array = ELEMENTS[x[0]]
			var sp := Sprite2D.new()
			sp.texture = load("res://assets/greve/%s.png" % x[0])
			sp.centered = false
			sp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			sp.scale = Vector2.ONE * float(e[1])
			sp.offset = -e[0]
			sp.position = Ville.ecran(fu + float(x[1]), fv + float(x[2]))
			sp.set_meta("greve", true)
			ville.objets.add_child(sp)
			_sprites.append(sp)
