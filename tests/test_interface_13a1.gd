# 0.13a1 (sous xvfb-run, 1920 × 1200) : le temps qui passe dans la ville — le calendrier d'époque, les voitures
# d'avant-guerre en circulation et sur les parkings, les antennes de télévision qui gagnent les toits.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")
const Epoque = preload("res://jeu/epoque.gd")

var echecs := 0
var p
var jeu


func _initialize() -> void:
	_essai.call_deferred()


func _verifier(cond: bool, quoi: String) -> void:
	print(("  ok      " if cond else "  ÉCHEC   ") + quoi)
	if not cond:
		echecs += 1


func _attendre(n: int = 5) -> void:
	for i in n:
		await process_frame


func _essai() -> void:
	print("Le calendrier d'époque")
	_verifier(Epoque.valeur("antennes", 1950.0) == 0.0 and absf(Epoque.valeur("antennes", 1960.0) - 0.40) < 1e-6 and Epoque.valeur("antennes", 1990.0) == Epoque.valeur("antennes", 1975.0)
			and Epoque.valeur("antennes", 1975.0) > Epoque.valeur("antennes", 1960.0)
			and Epoque.valeur("antennes", 1940.0) == 0.0, "tenu avant 1950 et après 1975 (0.15a1 : le calendrier va jusqu'en 1975)")
	_verifier(absf(Epoque.valeur("antennes", 1954.0) - 0.09) < 1e-6 and absf(Epoque.valeur("anciennes", 1952.0) - 0.245) < 1e-6, "interpolé entre deux années (1954 : %.2f)" % Epoque.valeur("antennes", 1954.0))
	var mono := true
	for a in range(1950, 1960):
		for m in 4:
			var x := float(a) + m / 4.0
			if Epoque.valeur("antennes", x + 0.25) < Epoque.valeur("antennes", x) or Epoque.valeur("anciennes", x + 0.25) > Epoque.valeur("anciennes", x) \
					or Epoque.valeur("garees_anciennes", x + 0.25) > Epoque.valeur("garees_anciennes", x):
				mono = false
	_verifier(mono, "de trimestre en trimestre : toujours plus d'antennes, toujours moins de voitures d'avant-guerre")

	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._fondation_quartiers()
	var ecran = p.ecrans["ville"]
	ecran.choisir_terrain(E.free_lots(jeu.world, "centre")[0])
	ecran.choisir_terrain(E.free_lots(jeu.world, "residentiel")[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ecran.choisis.duplicate(), "lots": ecran.lots_choisis.duplicate()})
	ecran.mode_fondation = false
	jeu.commande({"cmd": "design_model", "name": "Familiale", "body": "break", "engine": "4s", "finish": "eco", "price": 6040, "immediate": true})
	p.debut_partie()
	p.fermer_fenetres()
	p.vitesse = 0
	var carte = ecran.carte
	await _attendre(20)

	print("Les antennes de télévision")
	var ant = carte._antennes
	_verifier(ant.toits.size() > 300 and ant.poses() == 0 and absf(carte.annee_montree() - 1950.0) < 0.3, "en 1950, aucune antenne (%d toits qui peuvent en porter)" % ant.toits.size())
	var bases := {}
	for t in ant.toits:
		bases[t["sp"].get_instance_id()] = [t["sp"].texture.resource_path, t["sp"].offset]
	var suite := []
	for t in [8, 20, 28, 40]:
		jeu.world.t = t
		jeu.mois = 0
		await _attendre(4)
		suite.append(ant.poses())
	var n: int = ant.toits.size()
	_verifier(suite[0] < suite[1] and suite[1] < suite[2] and suite[2] < suite[3] and absf(float(suite[3]) / n - 0.40) < 0.06 and absf(float(suite[1]) / n - 0.13) < 0.05,
			"elles gagnent les toits : %s sur %d en 1952, 1955, 1957 et 1960" % [str(suite), n])
	var bien := true
	for t in ant.toits:
		var sp: Sprite2D = t["sp"]
		var b: Array = bases[sp.get_instance_id()]
		if t["pose"]:
			if not sp.texture.resource_path.begins_with("res://assets/batiments_tv/") or sp.offset != b[1] - Vector2(0, ant.MARGE) or sp.get_meta("image_loin", "") != b[0] \
					or sp.texture.get_height() != load(b[0]).get_height() + int(ant.MARGE):
				bien = false
		elif sp.texture.resource_path != b[0] or sp.offset != b[1]:
			bien = false
	_verifier(bien, "un toit équipé : la même image avec son antenne, remontée d'autant ; de loin, l'atlas garde l'image d'origine")
	carte.viser_quartier("centre", 0.3)
	await _attendre(10)
	var loin_ok: bool = carte.ville.echelles.loin if "echelles" in carte.ville else true
	_verifier(loin_ok, "de loin, la ville passe toujours par l'atlas")
	jeu.world.t = 0
	await _attendre(4)
	var pas_revenus := 0
	var inconnus := 0
	for t in ant.toits:
		if not bases.has(t["sp"].get_instance_id()):
			inconnus += 1
		elif t["sp"].texture.resource_path != bases[t["sp"].get_instance_id()][0] or t["sp"].offset != bases[t["sp"].get_instance_id()][1] or t["sp"].has_meta("image_loin"):
			pas_revenus += 1
	_verifier(ant.poses() == 0 and pas_revenus == 0, "une partie reprise plus tôt : les antennes disparaissent, les images reviennent à leur place (%d encore posées, %d pas revenues, %d nouveaux toits, part %.3f, année %.2f)" % [
			ant.poses(), pas_revenus, inconnus, ant.part, carte.annee_montree()])

	print("Les voitures d'avant-guerre")
	var v50 := 0
	var v55 := 0
	var v60 := 0
	for q in carte._rues:
		v50 += carte.anciennes_du_quartier(q, 1950.0)
		v55 += carte.anciennes_du_quartier(q, 1955.0)
		v60 += carte.anciennes_du_quartier(q, 1960.0)
	_verifier(v50 > 2 * v55 - 6 and v55 > 2 * v60 and v60 >= 1 and v50 >= 40, "en circulation dans la ville : %d en 1950, %d en 1955, %d en 1960" % [v50, v55, v60])
	carte.viser_quartier("centre", 0.6)
	await create_timer(40.0).timeout
	var vieilles := 0
	var autres := 0
	var fiche := ""
	for a in carte._circulation.autos:
		if not is_instance_valid(a["sp"]):
			continue
		if a["sp"].has_meta("ancienne"):
			vieilles += 1
			fiche = String(a["sp"].get_meta("fiche", ""))
			if a["sp"].material == null or not ResourceLoader.exists("res://assets/voitures3d/ancienne_berline.png") or a["sp"].hframes != 4:
				autres = -1000
		else:
			autres += 1
	_verifier(vieilles >= 15 and autres >= 0 and "avant-guerre" in fiche, "après quarante secondes de 1950 : %d voitures d'avant-guerre dans les rues, %d autres (%s)" % [vieilles, autres, fiche])
	var garees_v := 0
	for sp in carte._garees:
		if is_instance_valid(sp) and sp.has_meta("ancienne"):
			garees_v += 1
	_verifier(carte._garees.size() > 0 and garees_v * 2 >= carte._garees.size(), "sur les parkings de 1950 : %d d'avant-guerre sur %d voitures garées" % [garees_v, carte._garees.size()])

	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(1 if echecs else 0)
