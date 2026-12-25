# 0.15a2, sans affichage : la valeur boursière et les actionnaires (bloc « bourse » de regles_010, moteur/types.gd
# survaleur, moteur/moteur.gd). Dans le jeu complet la valeur compte une survaleur et la caisse qui dort part aux
# actionnaires à chaque fin d'année depuis 1961 ; rien de tout cela dans la démonstration ni dans les règles d'avant.
# Code de sortie : 0 si tout est bon.
extends SceneTree

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const C = preload("res://moteur/commandes.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const SV = preload("res://moteur/sauvegarde.gd")

var echecs := 0


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _comptable(c: T.Company) -> float:
	var v: float = c.cash - c.debt + c.factory_book + c.dealer_book
	for m in c.models:
		if not m.retired:
			v += m.book + m.stock_value
	for p in c.prets:
		v -= p["restant"]
	return v


func _initialize() -> void:
	D.charger()
	var p: Dictionary = D.REGLES_010.get("bourse", {})
	_verifier(not p.is_empty() and int(p["demo_t"]) == 44 and int(p["des_t"]) >= 44 and float(p["multiple"]) > 0.0, "les réglages de la Bourse sont dans regles_010, et rien ne commence avant la fin de la démonstration")

	print("La démonstration (1950–1960) : rien ne change")
	var demo: T.World = IA.new_world(31, true, null, false, 1960, true, "0.10")
	for t in 12:
		C.advance(demo)
	var sans := true
	for c in demo.companies:
		if c.cote or c.survaleur() != 0.0 or c.dividendes != 0.0 or absf(c.value() - _comptable(c)) > 1.0:
			sans = false
	_verifier(sans, "après trois ans : pas de cote, pas de survaleur, pas de dividende ; la valeur est l'actif net comptable")

	print("Le jeu complet (1950–1975)")
	var w: T.World = IA.new_world(31, true, null, false, 1975, true, "0.10")
	for t in 12:
		C.advance(w)
	var m: T.Company = w.companies[1]
	# 0.15a4 : la moyenne, sur les quatre dernières fins de trimestre, du bénéfice annuel moyen de douze trimestres
	var somme := 0.0
	var nh: int = m.profit_hist.size()
	for recul in 4:
		for i in 12:
			var k: int = nh - 1 - recul - i
			if k >= 0:
				somme += float(m.profit_hist[k]) / 4.0
	var attendu: float = maxf(0.0, float(p["multiple"]) * somme * 4.0 / 12.0)
	_verifier(m.cote and absf(m.survaleur() - attendu) < 1.0 and absf(m.value() - _comptable(m) - attendu) < 1.0,
			"la valeur boursière de %s : actif net %d F plus %d années du bénéfice moyen de trois ans, soit %d F de survaleur" % [m.name, int(_comptable(m)), int(p["multiple"]), int(attendu)])
	var perdant := T.Company.new("Essai", true)
	perdant.cote = true
	perdant.profit_hist = [-50000.0, -80000.0, -20000.0, -10000.0]
	_verifier(perdant.survaleur() == 0.0, "une entreprise en perte n'a pas de survaleur : jamais négative")
	perdant.profit_hist = [100000.0, 100000.0]
	_verifier(absf(perdant.survaleur() - perdant.cote_multiple * 100000.0 * (0.25 + 0.5) * 4.0 / 12.0) < 1.0, "une entreprise jeune se fait sa cote peu à peu : deux bons trimestres ne valent pas douze ans de bénéfices")
	perdant.profit_hist = []
	for i in 20:
		perdant.profit_hist.append(-300000.0 if i % 4 == 0 else 300000.0)
	var sv0: float = perdant.survaleur()
	var bouge := 0.0
	for i in range(20, 28):
		perdant.profit_hist.append(-300000.0 if i % 4 == 0 else 300000.0)
		bouge = maxf(bouge, absf(perdant.survaleur() - sv0))
	_verifier(bouge < 1.0 and absf(sv0 - perdant.cote_multiple * 600000.0) < 1.0, "un hiver en perte, comme chaque année, ne fait pas bouger la cote")
	perdant.profit_hist.append(-900000.0)
	_verifier(absf(perdant.survaleur() - sv0) < sv0 * 0.1, "un très mauvais trimestre la fait baisser peu à peu, pas d'un coup")
	_verifier(m.dividendes == 0.0, "aucun dividende avant 1961")
	# on saute en 1961 avec une caisse qui dort
	w.t = int(p["des_t"]) + 2
	m.cash = 20000000.0
	m.debt = 0.0
	C.advance(w)                 # trimestre 46 : pas une fin d'année
	_verifier(m.dividendes == 0.0, "en cours d'année, rien n'est versé")
	var avant: float = m.cash
	C.advance(w)                 # trimestre 47 : fin d'année
	var verse: float = m.dividendes
	_verifier(verse > 0.0 and float(m.last.get("dividende", 0.0)) == verse and verse < 0.5 * avant + 2000000.0 and fmod(verse, 1000.0) == 0.0,
			"fin 1961 : %s verse %d F à ses actionnaires (caisse avant le trimestre : %d F)" % [m.name, int(verse), int(avant)])
	var fixes: float = float(m.last.get("factory", 0.0)) + float(m.last.get("dealers", 0.0)) + float(m.last.get("overhead", 0.0)) + float(m.last.get("rd", 0.0)) + float(m.last.get("ads", 0.0))
	var reserve: float = maxf(float(p["reserve_mini"]), float(p["reserve_trimestres"]) * fixes)
	_verifier(m.cash >= reserve - 1.0 and absf((m.cash + verse - reserve) * float(p["part"]) - verse) < 1001.0,
			"c'est la moitié de ce qui dépassait la réserve (%d F : %d trimestres de frais fixes) ; il lui reste %d F" % [int(reserve), int(p["reserve_trimestres"]), int(m.cash)])
	# une entreprise endettée ne verse rien
	var a: T.Company = w.companies[2]
	a.cash = 20000000.0
	a.debt = 60000000.0          # même après ce qu'il rembourse dans le trimestre, il reste endetté
	var deja: float = a.dividendes
	w.t = int(p["des_t"]) + 7
	C.advance(w)
	_verifier(a.dividendes == deja and a.debt > 0.0, "une entreprise endettée ne verse rien")
	print("Sauvegarde et règles d'avant")
	var lu: Array = SV.world_from_dict(JSON.parse_string(JSON.stringify(SV.world_to_dict(w))))
	var wl: T.World = lu[0] if lu.size() > 0 and lu[0] is T.World else null
	_verifier(wl != null and absf(wl.companies[1].dividendes - m.dividendes) < 1.0 and m.dividendes >= verse, "les dividendes versés sont gardés dans la sauvegarde")
	if wl != null:
		E.poser_cote(wl)
		_verifier(wl.companies[1].cote and wl.companies[1].survaleur() > 0.0, "la partie relue retrouve sa cote dès le chargement (E.poser_cote)")
	var vieux: T.World = IA.new_world(31, true, null, false, 1975, true, "0.9g")
	for t in 6:
		C.advance(vieux)
	var rien := true
	for c in vieux.companies:
		if c.cote or c.dividendes != 0.0:
			rien = false
	_verifier(rien, "règles 0.9g jusqu'en 1975 : ni cote ni dividende")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
