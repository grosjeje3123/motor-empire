# 0.17a1 (sous xvfb-run) : une partie complète, de 1950 à la fin de 1975, dans l'interface : la maison du joueur est tenue par
# le moteur (IA.ai_decide), les grandes décisions sont prises au bouton, chaque mois la ville vit quelques secondes, on
# sauve et on reprend en route. On y compte ce que la suite de la chronique montre vraiment. Code de sortie : nombre d'échecs.
extends SceneTree

const D = preload("res://moteur/D.gd")
const E = preload("res://moteur/moteur.gd")
const IA = preload("res://moteur/ia.gd")
const Cf = preload("res://moteur/carrefours.gd")

var echecs := 0
var p
var jeu
var hasard := RandomNumberGenerator.new()
var vus := {}                        # ce que le bandeau a annoncé
var unes := {}                       # les unes ouvertes d'elles-mêmes
var choix := {}
var decors := {}


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 2) -> void:
	for i in n:
		await process_frame


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


## Lit ce qui s'est ouvert, tranche s'il faut trancher, referme.
func _lire() -> void:
	for tour in 4:
		await _attendre(2)
		for i in _avec_meta(p.calque_fenetres, "photo"):
			unes[i.get_meta("photo")] = true
		var b := _avec_meta(p.calque_fenetres, "carrefour").filter(func(x): return not x.disabled)
		if not b.is_empty():
			var cle: String = Cf.du_moment(jeu.world, jeu.joueur).get("cle", "")
			var x: Button = b[hasard.randi_range(0, b.size() - 1)]
			choix[cle] = x.get_meta("carrefour")
			x.pressed.emit()
		else:
			p.fermer_fenetres()


func _essai() -> void:
	hasard.seed = 1975
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	jeu.regler_duree(1975)
	p._fondation_usine()
	await _attendre()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	ville.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	ville.choisir_terrain(E.free_lots(jeu.world, "ouvrier")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
	ville.mode_fondation = false
	ville.carte.surlignes = []
	jeu.commande({"cmd": "design_model", "name": "Aronde", "body": "citadine", "engine": "4s", "finish": "eco", "price": 4600, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	jeu.rapports_importants = true
	jeu.joueur.cost_mult = 0.93
	jeu.joueur.cash += 1000000.0
	_verifier(jeu.world.suite_active() and jeu.annee_fin() == 1975, "partie fondée jusqu'en 1975")
	var repris := 0
	var n := 0
	var memoire := {}
	while not jeu.finie() and n < 110:
		n += 1
		for m in 3:
			p.vitesse = 0
			p.mois = m
			jeu.mois = m
			await _lire()
			var carte = p.ecrans["ville"].carte
			for s in 12:
				carte._process(0.25)
			for d in carte.decors:
				decors[d] = true
			if p._en_ville != "":
				vus[p._en_ville] = true
			await _attendre(1)
		jeu.joueur.ai_mem = memoire
		IA.ai_decide(jeu.world, jeu.joueur)
		memoire = jeu.joueur.ai_mem
		p._suivant()
		await _attendre(3)
		p.fermer_fenetres()                    # le rapport du trimestre
		await _lire()                          # puis la une et la décision du suivant
		if n % 8 == 0:
			for e in p.ECRANS:
				p.aller(e[0])
				await _attendre(1)
			p.aller("ville")
			p.fermer_fenetres()
		if n % 24 == 10:
			var t: int = jeu.world.t
			var valeur: float = jeu.joueur.value()
			jeu.sauver()
			p._charger()
			await _attendre(4)
			if jeu.world.t == t and absf(jeu.joueur.value() - valeur) < 1.0 and jeu.world.suite_active():
				repris += 1
		if n % 8 == 0:
			print("    ", jeu.world.date(), " : ", ", ".join(jeu.world.companies.map(func(c): return "%s %s" % [c.name, "—" if c.bankrupt else str(int(c.value() / 1000000.0)) + " MF"])))
	_verifier(jeu.finie() and jeu.world.t >= 103, "la partie va jusqu'à la fin de 1975 (%s)" % jeu.world.date())
	_verifier(repris == 4, "%d reprises de sauvegarde en route" % repris)
	print("    bandeaux : ", vus.keys(), "\n    décors : ", decors.keys(), "\n    unes : ", unes.keys(), "\n    choix : ", choix)
	for x in ["foraine", "rallye", "flamme", "lune", "pietonne", "defile"]:
		_verifier(vus.has(x) and (decors.has(x)), "« %s » s'est montré en ville" % x)
	for x in ["suez", "autoroute", "rallye", "mai68", "securite", "os", "petrole", "credit", "jubile"]:
		_verifier(choix.has(x), "la décision « %s » a été prise à l'écran" % x)
	p.fermer_fenetres()
	p._fin()
	await _attendre(4)
	_verifier(p.calque_fenetres.get_child_count() > 0 or p.etape == "fin", "le bilan s'ouvre")
	if not OS.get_cmdline_user_args().is_empty():
		await _attendre(20)
		root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/fin_1975.png")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
