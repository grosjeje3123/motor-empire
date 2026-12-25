# 0.14a4 (sous xvfb-run, 1920 × 1200) : le bilan expliqué (jeu/explication.gd) — le pont entre deux résultats tombe
# juste, une cause est retenue et mène au bon écran, la ligne du trimestre la dit, Finances la détaille — et les
# records de la maison. D'abord sur des comptes fabriqués, puis sur une vraie partie de trois ans.
extends SceneTree

const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const D = preload("res://moteur/D.gd")
const S = preload("res://jeu/style.gd")
const X = preload("res://jeu/explication.gd")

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


func _photo(nom: String) -> void:
	if OS.get_cmdline_user_args().is_empty():
		return
	await _attendre(12)
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + "/" + nom + ".png")


func _textes(n: Node, out: Array = []) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	if n is Label:
		out.append(n.text)
	elif n is RichTextLabel:
		out.append(n.get_parsed_text())
	elif n is Button:
		out.append(n.text)
	for ch in n.get_children():
		_textes(ch, out)
	return " ".join(out)


func _avec_meta(n: Node, cle: String, out: Array = []) -> Array:
	if n.has_meta(cle):
		out.append(n)
	for ch in n.get_children():
		_avec_meta(ch, cle, out)
	return out


## Une clôture fabriquée : 100 voitures à 10 000 F, 200 000 F de frais d'usine, etc.
func _cloture(t: int, plus := {}, modele := {}, autre := {}) -> Dictionary:
	var l := {"revenue": 1000000.0, "units": 100, "cogs": 600000.0, "sales": 130000.0, "warranty": 20000.0, "factory": 120000.0,
			"dealers": 40000.0, "overhead": 30000.0, "rd": 20000.0, "ads": 15000.0, "holding": 0.0, "deprec": 25000.0, "interest": 0.0,
			"tax": 0.0, "disposal": 0.0, "study": 0.0, "licence": 0.0}
	l.merge(plus, true)
	l["profit"] = l["revenue"] - l["cogs"] - l["sales"] - l["warranty"] - l["factory"] - l["dealers"] - l["overhead"] - l["rd"] - l["ads"] \
			- l["holding"] - l["deprec"] - l["interest"] - l["tax"] - float(l.get("prime", 0.0)) - float(l.get("study", 0.0))
	var m := {"prix": 10000.0, "sold": int(l["units"]), "missed": 0, "stock": 20, "q": 12, "style": 12, "corps": "berline", "par_quartier": {"bourgeois": int(l["units"])}}
	m.merge(modele, true)
	var e := {"t": t, "date": "", "last": l, "modeles": {"Première": m}, "rivaux": {}, "quartiers": ["bourgeois"], "capacite": 150,
			"conjoncture": 1.0, "alea": 1.0, "units": int(l["units"]), "dette": 0.0}
	e.merge(autre, true)
	return e


func _somme(ex: Dictionary) -> float:
	var s := 0.0
	for x in ex["postes"]:
		s += x[2]
	return s


func _essai() -> void:
	if OS.get_cmdline_user_args().size() > 1:
		S.echelle_texte = float(OS.get_cmdline_user_args()[1])
	D.charger()
	print("Le pont entre deux résultats, sur des comptes fabriqués")
	var a := _cloture(8)
	_verifier(X.comparer(a, _cloture(10)).is_empty() and X.comparer({}, a).is_empty(), "deux clôtures qui ne se suivent pas ne se comparent pas")
	var stable: Dictionary = X.comparer(a, _cloture(9, {"ads": 16000.0}))
	_verifier(X.comparer(a, _cloture(9, {"ads": 30000.0}))["stable"] and not X.comparer(a, _cloture(9, {"ads": 40000.0}))["stable"],
			"le seuil suit la taille de la maison : 2 % du chiffre d'affaires (ici 20 000 F)")
	_verifier(stable["stable"] and (stable["cause"] as Dictionary).is_empty() and is_equal_approx(stable["delta"], -1000.0), "mille francs d'écart : résultat stable, aucune cause avancée")
	var impot: Dictionary = X.comparer(a, _cloture(9, {"tax": 90000.0, "factory": 125000.0}))
	_verifier(impot["cause"]["cle"] == "impot" and "chaque premier trimestre" in impot["cause"]["texte"] and absf(_somme(impot) - impot["delta"]) < 1.0,
			"l'impôt de l'année : c'est la cause retenue, et le pont tombe juste (%d F)" % int(impot["delta"]))
	var retour: Dictionary = X.comparer(_cloture(9, {"tax": 90000.0}), _cloture(10))
	_verifier(retour["cause"]["cle"] == "impot" and retour["delta"] > 0.0 and "Pas d'impôt" in retour["cause"]["texte"] and retour["cause"]["ecran"] == "", "le trimestre d'après : hausse expliquée par l'impôt passé, sans bouton")
	var usine: Dictionary = X.comparer(a, _cloture(9, {"factory": 190000.0}, {}, {"capacite": 250}))
	_verifier(usine["cause"]["cle"] == "usine" and "de 150 à 250" in usine["cause"]["texte"] and usine["cause"]["ecran"] == "production" and usine["cause"]["bouton"] == "Voir l'usine",
			"usine agrandie : « %s »" % usine["cause"]["texte"])
	var prix: Dictionary = X.comparer(a, _cloture(9, {"revenue": 1620000.0, "units": 180, "cogs": 1080000.0, "sales": 210600.0, "warranty": 36000.0}, {"prix": 9000.0}))
	_verifier(prix["cause"]["cle"] == "volume" and prix["delta"] > 0.0 and "baissé le prix de la Première de 10 %" in prix["cause"]["texte"] and prix["cause"]["ecran"] == "catalogue" and absf(_somme(prix) - prix["delta"]) < 1.0,
			"prix baissé, ventes en forte hausse : « %s »" % prix["cause"]["texte"])
	var rabais: Dictionary = X.comparer(a, _cloture(9, {"revenue": 1170000.0, "units": 130, "cogs": 780000.0, "sales": 152100.0, "warranty": 26000.0}, {"prix": 9000.0}))
	_verifier(rabais["cause"]["cle"] == "marge" and rabais["delta"] < 0.0 and "baissé de 10 %, retire environ" in rabais["cause"]["texte"] and absf(_somme(rabais) - rabais["delta"]) < 1.0,
			"prix baissé, ventes en hausse trop faible : la baisse coûte plus qu'elle ne rapporte, et c'est dit (« %s »)" % rabais["cause"]["texte"])
	var moins := {"revenue": 700000.0, "units": 70, "cogs": 420000.0, "sales": 91000.0, "warranty": 14000.0}
	var rival: Dictionary = X.comparer(a, _cloture(9, moins, {}, {"rivaux": {"Adler|Baronne": {"qui": "Adler", "nom": "Baronne", "prix": 15000.0, "sold": 40, "corps": "berline"}}}))
	_verifier(rival["cause"]["cle"] == "volume" and "La Baronne d'Adler est arrivée en face de votre Première" in rival["cause"]["texte"] and rival["cause"]["ecran"] == "concurrents",
			"une berline concurrente arrive : « %s »" % rival["cause"]["texte"])
	var autre_corps: Dictionary = X.comparer(a, _cloture(9, moins, {}, {"rivaux": {"Adler|Flèche": {"qui": "Adler", "nom": "Flèche", "prix": 15000.0, "sold": 40, "corps": "coupe"}}}))
	_verifier(not "Flèche" in autre_corps["cause"]["texte"], "un coupé concurrent n'explique pas la baisse d'une berline")
	var pleine: Dictionary = X.comparer(_cloture(8, {}, {"stock": 30}), _cloture(9, moins, {"missed": 45, "stock": 0}))
	_verifier("L'usine a atteint sa capacité et le stock est vide : 45 clients" in pleine["cause"]["texte"] and pleine["cause"]["ecran"] == "production", "usine pleine et stock vide : « %s »" % pleine["cause"]["texte"])
	var calme: Dictionary = X.comparer(a, _cloture(9, moins, {}, {"alea": 0.95}))
	_verifier("aléa du marché" in calme["cause"]["texte"] and calme["cause"]["ecran"] == "", "trimestre calme : c'est dit, sans bouton (« %s »)" % calme["cause"]["court"])
	var crise: Dictionary = X.comparer(a, _cloture(9, moins, {}, {"conjoncture": 0.9}))
	_verifier("La conjoncture se dégrade : 10 % d'acheteurs de moins" in crise["cause"]["texte"], "conjoncture : « %s »" % crise["cause"]["texte"])
	var agence: Dictionary = X.comparer(a, _cloture(9, {"revenue": 1300000.0, "units": 130, "cogs": 780000.0, "sales": 169000.0, "warranty": 26000.0, "dealers": 70000.0},
			{"par_quartier": {"bourgeois": 100, "centre": 30}}, {"quartiers": ["bourgeois", "centre"]}))
	_verifier(agence["cause"]["cle"] == "volume" and "a vendu 30 voitures dès ce trimestre" in agence["cause"]["texte"] and agence["cause"]["ecran"] == "reseau", "concession ouverte : « %s »" % agence["cause"]["texte"])
	var prime: Dictionary = X.comparer(a, _cloture(9, {"prime": 60000.0}))
	_verifier(prime["cause"]["cle"] == "exceptionnel" and "prime au personnel" in prime["cause"]["texte"], "dépense ponctuelle : « %s »" % prime["cause"]["texte"])
	# après une sauvegarde, les nombres reviennent en flottants : même résultat
	var relu: Dictionary = X.comparer(JSON.parse_string(JSON.stringify(a)), _cloture(9, {"factory": 190000.0}, {}, {"capacite": 250}))
	_verifier(relu["cause"]["texte"] == usine["cause"]["texte"], "une clôture relue d'une sauvegarde se compare de la même façon")

	print("Les records, sur des clôtures fabriquées")
	p = load("res://jeu/principal.tscn").instantiate()
	root.add_child(p)
	p.ville_vive = true
	jeu = root.get_node("Jeu")
	root.get_node("Sons").guide = false
	await _attendre(30)
	p.fermer_fenetres()
	p._fondation_usine()
	jeu.nouvelle_partie("Minerva", 7)
	p._reconstruire_ecrans()
	p._fondation_quartiers()
	var ville = p.ecrans["ville"]
	for q in ["residentiel", "bourgeois"]:
		ville.choisir_terrain(E.free_lots(jeu.world, q)[0])
	jeu.commande({"cmd": "found", "capacity": 200, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
	ville.mode_fondation = false
	p._fondation_voiture()
	await _attendre(10)
	var conc = p.ecrans["conception"]
	var pr0: Dictionary = conc.projets[0]
	jeu.commande({"cmd": "resize_foundation", "capacity": int(pr0["plan"]["cap"])}, false)
	var ligne: Dictionary = pr0["ligne"]
	jeu.commande({"cmd": "design_model", "name": "Première", "body": ligne["body"], "engine": ligne["engine"], "finish": ligne["finish"],
			"options": ligne["options"], "price": ligne["price"], "immediate": true}, false)
	p.fermer_fenetres()
	p.etape = "jeu"
	p.aller("ville")
	await _attendre(10)
	var rm := {}
	var r1: Array = X.records(jeu, _cloture(2, {"units": 100}), rm)
	var r2: Array = X.records(jeu, _cloture(3, {"units": 120, "revenue": 1200000.0}), rm)
	_verifier(r1.filter(func(x): return x["cle"] == "ventes").is_empty() and r2.filter(func(x): return x["cle"] == "ventes").is_empty() and int(rm["ventes"][0]) == 120,
			"la première année, tout est record : rien n'est annoncé, mais c'est noté")
	var r3: Array = X.records(jeu, _cloture(7, {"units": 140, "revenue": 1400000.0}), rm)
	_verifier(r3.filter(func(x): return x["cle"] == "ventes").size() == 1 and "140 voitures" in r3.filter(func(x): return x["cle"] == "ventes")[0]["texte"] and "120" in r3.filter(func(x): return x["cle"] == "ventes")[0]["texte"],
			"ensuite, un record de ventes s'annonce avec l'ancien")
	var r4: Array = X.records(jeu, _cloture(8, {"units": 150, "revenue": 1500000.0}), rm)
	var r5: Array = X.records(jeu, _cloture(11, {"units": 160, "revenue": 1600000.0}), rm)
	_verifier(r4.filter(func(x): return x["cle"] == "ventes").is_empty() and r5.filter(func(x): return x["cle"] == "ventes").size() == 1 and int(rm["ventes"][0]) == 160,
			"pas plus d'une annonce par an, même si chaque trimestre fait mieux")

	print("Une vraie partie : trois ans")
	var justes := true
	var avec_cause := 0
	var ecrans_connus := true
	var annonces := []
	var precedent: float = 0.0
	for t in 12:
		jeu.trimestre_suivant()
		await _attendre(2)
		p.fermer_fenetres()
		var ex: Dictionary = jeu.dernier_rapport.get("explication", {})
		if t == 0:
			_verifier(ex.is_empty(), "le premier trimestre n'a rien à quoi se comparer")
		else:
			if ex.is_empty() or absf(_somme(ex) - ex["delta"]) > 1.0 or absf(ex["delta"] - (float(jeu.joueur.profit_hist[-1]) - precedent)) > 1.0:
				justes = false
			if not ex.is_empty() and not (ex["cause"] as Dictionary).is_empty():
				avec_cause += 1
				if ex["cause"]["ecran"] != "" and p._fenetre_de(ex["cause"]["ecran"]).is_empty():
					ecrans_connus = false
				print("        %s : %+d F — %s" % [jeu.dernier_rapport["date"], int(ex["delta"]), ex["cause"]["texte"]])
			elif not ex.is_empty():
				print("        %s : %+d F (résultat %d F, %d voitures) — stable" % [jeu.dernier_rapport["date"], int(ex["delta"]), int(ex["apres"]), int(jeu.dernier_rapport["units"])])
		precedent = float(jeu.joueur.profit_hist[-1])
		for rec in jeu.dernier_rapport.get("records", []):
			annonces.append([jeu.world.t, rec["cle"]])
	_verifier(justes, "à chaque trimestre, la somme des postes est l'écart entre les deux résultats, au franc près")
	_verifier(avec_cause >= 5 and avec_cause == jeu.causes.size() and ecrans_connus, "une cause retenue %d trimestres sur 11, gardée dans l'historique ; chaque bouton mène à un écran qui existe" % avec_cause)
	_verifier(annonces.filter(func(x): return x[1] in ["ventes", "resultat"] and x[0] <= 5).is_empty(), "aucun record de ventes ou de résultat annoncé la première année (%s)" % str(annonces))

	print("La fenêtre du bilan, la ligne du trimestre, Finances")
	# on rejoue un trimestre en agrandissant l'usine : la cause doit se lire dans la fenêtre
	var rp: Dictionary = jeu.dernier_rapport.duplicate()
	rp["explication"] = X.comparer(_cloture(8), _cloture(9, {"factory": 190000.0}, {}, {"capacite": 250}))
	rp["records"] = [{"cle": "ventes", "titre": "Record de ventes", "texte": "140 voitures vendues en un trimestre : la maison n'avait jamais fait mieux (120 jusqu'ici)."}]
	rp["premieres"] = false
	jeu.rapports_importants = false
	p._rafale = 0
	p._en_continu = false
	p._rapport(rp)
	await _attendre(8)
	var tf := _textes(p.calque_fenetres)
	var blocs: Array = _avec_meta(p.calque_fenetres, "explication")
	_verifier(blocs.size() == 1 and "Par rapport au trimestre dernier : en baisse de" in tf and "L'usine est passée de 150 à 250" in tf, "la fenêtre du bilan dit de combien le résultat a bougé et pourquoi")
	var bcause: Array = _avec_meta(p.calque_fenetres, "cause_ecran")
	_verifier(bcause.size() == 1 and bcause[0].text == "Voir l'usine" and bcause[0].size.y >= 57.0, "un bouton mène au bon écran (« %s », %d de haut)" % [bcause[0].text if not bcause.is_empty() else "?", int(bcause[0].size.y) if not bcause.is_empty() else 0])
	_verifier(_avec_meta(p.calque_fenetres, "record").size() == 1 and "★ Record de ventes" in tf, "le record est en tête du bilan")
	await _photo("1_bilan_explique")
	if not bcause.is_empty():
		bcause[0].pressed.emit()
	await _attendre(8)
	_verifier(p.courant == "production", "le bouton ouvre l'usine")
	p.aller("ville")
	await _attendre()
	# stable : une ligne discrète, pas de bouton
	rp["explication"] = X.comparer(_cloture(8), _cloture(9, {"ads": 16000.0}))
	rp["records"] = []
	p._rapport(rp)
	await _attendre(8)
	_verifier("Résultat stable par rapport au trimestre dernier" in _textes(p.calque_fenetres) and _avec_meta(p.calque_fenetres, "cause_ecran").is_empty(), "résultat stable : une ligne, sans bouton")
	p.fermer_fenetres()
	# la ligne du trimestre, quand le temps passe sans s'arrêter
	rp["explication"] = X.comparer(_cloture(8), _cloture(9, {"factory": 190000.0}, {}, {"capacite": 250}))
	rp["records"] = [{"cle": "ventes", "titre": "Record de ventes", "texte": ""}]
	rp["nouvelles"] = []
	rp["distinctions"] = []
	rp["manque_nouveau"] = false
	jeu.rapports_importants = true
	jeu.world.offres.clear()
	if jeu.raison(rp) == "":
		p._rapport(rp)
		await _attendre(4)
		_verifier(p.toast.visible and "En baisse de" in p.toast.text and "usine agrandie" in p.toast.text and "★ Record de ventes" in p.toast.text
				and p.calque_fenetres.get_child_count() == 0 or not ("Bilan du" in _textes(p.calque_fenetres)), "sans s'arrêter : la ligne du trimestre dit la cause et le record (« %s »)" % p.toast.text)
		await _photo("2_ligne_du_trimestre")
	else:
		_verifier(false, "le trimestre d'essai ne devait pas arrêter le temps (%s)" % jeu.raison(rp))
	jeu.rapports_importants = false
	rp["nouvelles"] = ["Adler met en chantier une berline : votre succès sur ce marché n'est pas passé inaperçu."]
	_verifier(jeu.raison(rp) == "coup d'un concurrent" and jeu.a_traiter(rp), "un concurrent qui vous suit sur un segment arrête le temps : vous avez quelques trimestres pour vous y préparer")
	rp["nouvelles"] = []
	# Finances
	jeu.dernier_rapport["explication"] = X.comparer(_cloture(8), _cloture(9, {"factory": 190000.0, "tax": 30000.0, "ads": 25000.0}, {}, {"capacite": 250}))
	p.aller("finances")
	await _attendre(10)
	var fin = p.ecrans["finances"]
	fin.rafraichir()
	await _attendre(6)
	var tfin := _textes(fin)
	_verifier(_avec_meta(fin, "pont").size() == 1 and "Depuis le trimestre dernier" in tfin and "Usine" in tfin and "Impôt sur les bénéfices" in tfin and "les trimestres précédents" in tfin,
			"Finances : le détail poste par poste, et les causes des trimestres précédents")
	await _photo("3_finances")
	p.aller("ville")

	print("Sauvegarde")
	var causes_avant: int = jeu.causes.size()
	var t_avant: int = int(jeu.etat_bilan.get("t", -1))
	var extra: Dictionary = jeu._extra()
	_verifier(extra.has("etat_bilan") and extra.has("causes") and extra.has("records"), "la clôture, les causes et les records partent dans la sauvegarde")
	var chemin := "user://essai_14a4.json"
	jeu._sauver_dans(chemin)
	jeu.attendre_ecriture()
	jeu.nouvelle_partie("Autre", 3)
	_verifier(jeu.causes.is_empty() and jeu.etat_bilan.is_empty() and jeu.records.is_empty(), "une nouvelle partie repart de zéro")
	var ok: bool = jeu.charger(chemin) if jeu.has_method("charger") else false
	await _attendre(5)
	_verifier(ok and jeu.causes.size() == causes_avant and int(jeu.etat_bilan.get("t", -1)) == t_avant, "la partie relue retrouve ses causes et sa dernière clôture")
	if ok:
		jeu.trimestre_suivant()
		await _attendre(3)
		p.fermer_fenetres()
		var exr: Dictionary = jeu.dernier_rapport.get("explication", {})
		_verifier(not exr.is_empty() and absf(_somme(exr) - exr["delta"]) < 1.0, "et le trimestre joué après le chargement est expliqué lui aussi")
	print("TOUT BON" if echecs == 0 else "%d ÉCHEC(S)" % echecs)
	quit(echecs)
