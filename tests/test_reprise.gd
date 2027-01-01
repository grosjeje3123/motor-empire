# 0.18a4 : reprendre une partie ne change rien. À chaque trimestre, la partie est écrite, relue dans un second « Jeu », puis
# les deux avancent d'un trimestre : tout ce que la sauvegarde retient doit être pareil, au franc près.
#   godot --headless --path . --script res://tests/test_reprise.gd [-- <graine> <ville> <année de fin>]
# Signalé par l'audit 0.18a3 : au chargement, les vitrines des concurrents étaient regarnies un trimestre trop tôt.
extends SceneTree
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const C = preload("res://moteur/commandes.gd")
const SV = preload("res://moteur/sauvegarde.gd")
const R = preload("res://moteur/reseau.gd")
const Diag = preload("res://tests/diag_suiveurs.gd")
const FICHIER := "user://essai_reprise.json"
var echecs := 0


func _verifier(ok: bool, quoi: String) -> void:
	print(("  ok  " if ok else "  ÉCHEC  ") + quoi)
	echecs += 0 if ok else 1


## Les chemins où deux parties diffèrent (les six premiers).
func _ecarts(a, b, ou: String, out: Array) -> void:
	if out.size() >= 6:
		return
	if a is Dictionary and b is Dictionary:
		for k in a:
			if not b.has(k):
				out.append("%s.%s en moins" % [ou, k])
			else:
				_ecarts(a[k], b[k], "%s.%s" % [ou, k], out)
		for k in b:
			if not a.has(k):
				out.append("%s.%s en plus" % [ou, k])
	elif a is Array and b is Array:
		if a.size() != b.size():
			out.append("%s : %d puis %d" % [ou, a.size(), b.size()])
			return
		for i in a.size():
			_ecarts(a[i], b[i], "%s[%d]" % [ou, i], out)
	elif a is float and b is float:                  # l'écriture en décimal arrondit au quinzième chiffre : sans effet
		if absf(a - b) > 1e-9 * maxf(1.0, maxf(absf(a), absf(b))):
			out.append("%s : %s puis %s" % [ou, a, b])
	elif a != b:
		out.append("%s : %s puis %s" % [ou, str(a).left(50), str(b).left(50)])


func _photo(jeu) -> Dictionary:
	var x: Dictionary = jeu._extra()
	x.erase("temps_jeu")
	if x["etat_bilan"].has("quartiers"):             # un ensemble : la sauvegarde le range dans l'ordre alphabétique
		x["etat_bilan"] = x["etat_bilan"].duplicate()
		x["etat_bilan"]["quartiers"] = (x["etat_bilan"]["quartiers"] as Array).duplicate()
		x["etat_bilan"]["quartiers"].sort()
	return JSON.parse_string(SV.texte(jeu.world, x))


func _initialize() -> void:
	_essais.call_deferred()


func _essais() -> void:
	var j = root.get_node("Jeu")
	var k = load("res://jeu/jeu.gd").new()
	root.add_child(k)
	j._silence = true
	k._silence = true
	var a := OS.get_cmdline_user_args()
	var parties := [[7, "", 1975, "berline"], [404864, "cote_02", 1975, "citadine"], [31, "riviere_01", 1975, "break"], [12, "", 1960, "coupe"], [21, "interieur_02", 1975, "berline", "humain"]]
	if a.size() > 0:
		parties = [[int(a[0]), a[1] if a.size() > 1 else "", int(a[2]) if a.size() > 2 else 1975, "citadine"]]
	for p in parties:
		var ville: String = p[1] if D.VILLES.has(p[1]) else ""
		j.fin_voulue = p[2]
		j.nouvelle_partie("Minerva", p[0], "", ville)
		j.joueur.gamme = 0
		j.joueur.is_ai = true                       # le joueur est tenu par l'automate, comme dans diag_carrieres
		Diag._ouvrir(j.world, j.joueur, p[3])
		j.world.set_meta("joueur_auto", true)
		var humain: bool = p.size() > 4                  # un joueur qui laisse aller et accepte toutes les offres
		if humain:
			j.joueur.is_ai = false
			j.joueur.gamme = int(D.REGLES_010["gamme"])
		for c in j.world.active():
			R.regler(j.world, c)                    # ce que fait la fondation
		var n := 0
		var faux := 0
		while not j.finie() and j.world.t < j.world.end_t:
			j.attendre_ecriture()
			if humain:
				for o in j.offres():
					j.repondre(int(o["id"]), true)
			SV.ecrire(SV.texte(j.world, j._extra()), FICHIER)
			if not k.charger(FICHIER):
				_verifier(false, "graine %d, trimestre %d : la partie ne se recharge pas" % [p[0], j.world.t])
				break
			k.world.set_meta("joueur_auto", true)
			var d0 := []
			_ecarts(_photo(j), _photo(k), "", d0)
			j.trimestre_suivant()
			k.attendre_ecriture()
			k.trimestre_suivant()
			k.attendre_ecriture()
			var d1 := []
			_ecarts(_photo(j), _photo(k), "", d1)
			n += 1
			if not d0.is_empty() or not d1.is_empty():
				faux += 1
				if faux <= 4:
					print("    t=%d  au chargement : %s\n         au trimestre suivant : %s" % [j.world.t - 1, d0, d1])
		_verifier(faux == 0 and n >= (20 if humain else 40), "graine %d, %s, jusqu'en %d : %d trimestres repris, %d différents" % [p[0], ville if ville != "" else "ville d'origine", p[2], n, faux])

	print("Les anciennes sauvegardes")
	j.nouvelle_partie("Minerva", 7)
	j.joueur.is_ai = true
	Diag._ouvrir(j.world, j.joueur, "berline")
	for _i in 9:
		j.trimestre_suivant()
	j.attendre_ecriture()
	var doc: Dictionary = JSON.parse_string(SV.texte(j.world, j._extra()))
	for cd in doc["monde"]["companies"]:
		cd.erase("halls")
	SV.ecrire(JSON.stringify(doc, "", false, true), FICHIER)
	_verifier(k.charger(FICHIER) and k.world.active().all(func(c): return c.halls.size() == c.dealers.size() and c.halls.values().all(func(h): return not h["vitrine"].is_empty() and h.has("atelier"))), "sans halls dans le fichier, ils sont reconstruits et garnis")
	doc = JSON.parse_string(SV.texte(j.world, j._extra()))
	var q0: String = doc["monde"]["companies"][1]["halls"].keys()[0]
	doc["monde"]["companies"][1]["halls"][q0]["vitrine"] = ["Une voiture inconnue"]
	SV.ecrire(JSON.stringify(doc, "", false, true), FICHIER)
	_verifier(k.charger(FICHIER) and not k.world.companies[1].halls[q0]["vitrine"].has("Une voiture inconnue") and not k.world.companies[1].halls[q0]["vitrine"].is_empty(), "une vitrine abîmée est regarnie")
	j.attendre_ecriture()
	k.attendre_ecriture()
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(0 if echecs == 0 else 1)
