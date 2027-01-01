# Espace 3 — Catalogue et musée : la gamme en vente, les prix, les modernisations,
# la gamme du concurrent et l'histoire de chaque modèle.
extends PanelContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const O = preload("res://moteur/offres.gd")
const K = preload("res://moteur/coups.gd")
const P = preload("res://jeu/personnages.gd")
const Dc = preload("res://moteur/declin.gd")

var liste: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", S.vide(22))       # 0.11a3 : le papier est celui de la fenêtre
	liste = U.vbox(14)
	add_child(U.defilant(liste))
	Jeu.change.connect(func(): if visible: rafraichir())


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	U.vider(liste)
	var c := Jeu.joueur
	var w := Jeu.world
	var tete := U.hbox(12)
	var tc := U.titre("Votre catalogue", 28, S.BORDEAUX)
	tc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(tc)
	if w.chaine and not c.active_models().is_empty():
		var ba := U.bouton("L'avenir de la gamme…", func(): _principal().avenir(), "Ce que chaque voiture vendra dans les cinq ans, et pourquoi.", 17)
		ba.set_meta("avenir", true)
		tete.add_child(ba)
	liste.add_child(tete)
	var vivants := 0
	for i in c.models.size():
		var m: T.Model = c.models[i]
		if m.retired:
			continue
		vivants += 1
		liste.add_child(_carte_modele(i, m))
	if vivants == 0:
		liste.add_child(U.texte("Aucun modèle pour l'instant.", 17))
	liste.add_child(U.texte("[i]Une seule voiture par carrosserie et %d au plus : un nouveau modèle remplace celui de même carrosserie à son lancement.[/i]" % maxi(D.MAX_MODELS, Jeu.joueur.gamme), 15))

	for r in Jeu.rivaux():
		liste.add_child(U.separateur())
		var h := U.hbox(10)
		h.add_child(Jeu.pastille(r, 28))
		h.add_child(U.titre("La gamme " + Jeu.de(r.name), 24, Jeu.encre(r)))
		liste.add_child(h)
		if r.bankrupt:
			liste.add_child(U.texte("[i]%s a fait faillite.[/i]" % r.name, 16))
			continue
		var g := HFlowContainer.new()
		g.add_theme_constant_override("h_separation", 14)
		g.add_theme_constant_override("v_separation", 14)
		for m in r.active_models():
			g.add_child(_carte_rival(r, m))
		for m in r.in_dev():
			if K.voit_projets(Jeu.world, Jeu.joueur, r):
				# espionnage réussi : on sait ce qui se prépare
				g.add_child(U.texte("[b]À l'étude chez %s (source : notre informateur)[/b]\n%s, %s\nprix visé %s, en concession dans %d trimestre%s." % [r.name, m.name, m.spec.label(),
						Fmt.money(m.price), m.dev_left, "s" if m.dev_left > 1 else ""], 16, 300))
			else:
				g.add_child(U.texte("[b]Un nouveau modèle est à l'étude chez %s.[/b]\nOn n'en sait pas plus." % r.name, 16, 240))
		liste.add_child(g)

	liste.add_child(U.separateur())
	liste.add_child(U.titre("Le musée", 24, S.BORDEAUX))
	liste.add_child(U.texte("Chaque version de chaque modèle, de son lancement à son retrait.", 16))
	var t := U.grille(7)
	for e in ["Modèle", "Version", "Sortie", "Prix de lancement", "Vendues", "Chiffre d'affaires", "Bénéfice du modèle"]:
		t.add_child(U.label(e, 15, S.ENCRE_DOUCE, 600))
	for m in c.models:
		if m.versions.is_empty():
			continue
		var benef: float = m.revenue_total - m.cost_total
		for k in m.versions.size():
			var v: Dictionary = m.versions[k]
			var fin: int = m.versions[k + 1]["sold0"] if k + 1 < m.versions.size() else m.sold_total
			t.add_child(U.label(m.base_name if k == 0 else "", 16, S.ENCRE, 600))
			t.add_child(U.label("%s — %s" % [v["name"], v["label"]], 15))
			t.add_child(U.label(_date(v["t"]), 16))
			t.add_child(U.label(Fmt.money(v["price"]), 16))
			t.add_child(U.label(Fmt.entier(fin - v["sold0"]), 16))
			t.add_child(U.label(Fmt.money(m.revenue_total) if k == 0 else "", 16))
			var bl := U.label(Fmt.money(benef) if k == 0 else "", 16, S.POSITIF if benef >= 0 else S.NEGATIF, 600)
			t.add_child(bl)
		if m.retired:
			for x in 7:
				t.add_child(U.label("    retiré du catalogue" if x == 1 else "", 14, S.ENCRE_DOUCE))
	liste.add_child(t)


func _date(t: int) -> String:
	return "T%d %d" % [t % 4 + 1, D.START_YEAR + t / 4]


func _carte_modele(i: int, m: T.Model) -> Control:
	var c := Jeu.joueur
	var w := Jeu.world
	var p := U.panneau(S.PAPIER_CLAIR, 14)
	var h := U.hbox(18)
	p.add_child(h)
	var img := Jeu.image_voiture(c, m.spec.body, Vector2(270, 180), m)
	h.add_child(img)
	var info := U.vbox(4)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(info)
	var tt := U.hbox(10)
	tt.add_child(U.titre(m.name, 24))
	tt.add_child(U.label(m.spec.label(), 15, S.ENCRE_DOUCE))
	info.add_child(tt)
	var etat := ""
	if m.dev_left > 0:
		etat = "[color=#b08a3e][b]À l'étude[/b][/color] : arrive en concession dans %d trimestre(s)." % m.dev_left
		if m.replaces != null:
			etat += " Il remplacera la %s." % m.replaces.name
	else:
		etat = "En vente depuis %s (%d ans)." % [_date(m.launch_t), m.q_on_sale / 4]
		if m.pending:
			etat += " [color=#b08a3e][b]%s en cours[/b][/color] : nouvelle version dans %d trimestre(s)." % [
					"Restylage" if m.pending["restyle"] else "Changement de moteur", m.pending["left"]]
	info.add_child(U.texte(etat, 16))
	if w.regles_010() and m.dev_left == 0 and m.serie_t >= 0 and w.t - m.serie_t < int(D.REGLES_010["serie"]["duree"]):
		info.add_child(U.texte("[color=#8a6a1f][b]Série anniversaire[/b][/color] : encore %d trimestre(s) d'attrait en plus." % (int(D.REGLES_010["serie"]["duree"]) - (w.t - m.serie_t)), 15))
	if w.regles_010() and m.dev_left > 0 and not m.retired:
		# règles 0.10 : un prototype s'abandonne (le modèle qu'il devait remplacer reste)
		var ha := U.hbox(8)
		var ba := U.bouton("Abandonner le prototype…", _abandonner.bind(i))
		ba.tooltip_text = "Le bureau d'études rend %s." % Fmt.money(E.remboursement_abandon(m))
		ha.add_child(ba)
		info.add_child(ha)
	# 0.10a8 : ce que l'histoire retient du modèle
	var ets: Array = Jeu.etiquettes_modele(c, m)
	if not ets.is_empty():
		var noms := []
		for x in ets:
			noms.append("[color=%s][b]%s[/b][/color]" % ["#8a6a1f" if x[1] else "#a33a2a", x[0]])
		info.add_child(U.texte("★ " + " · ".join(noms), 15))
	if m.dev_left == 0:
		var stats := U.hbox(26)
		var ventes := U.vbox(2)
		ventes.add_child(U.ligne("Vendues au dernier trimestre", str(m.last.get("sold", 0))))
		ventes.add_child(U.ligne("Clients repartis sans voiture", str(m.last.get("missed", 0)), S.NEGATIF if m.last.get("missed", 0) > 0 else S.ENCRE))
		ventes.add_child(U.ligne("En stock", str(m.stock)))
		if Jeu.world.reseau_actif() and m.active() and not c.halls.is_empty():
			# règles 0.9b : dans quels halls la voiture est exposée (ailleurs, elle se vend sur catalogue)
			var halls := []
			for k in E.dealer_keys(c):
				if c.halls.has(k) and c.halls[k]["vitrine"].has(m.base_name):
					halls.append(D.DISTRICT[k].name)
			var partout: bool = halls.size() == c.dealers.size()
			ventes.add_child(U.ligne("Exposée", "dans tous vos halls" if partout else (", ".join(halls) if not halls.is_empty() else "nulle part : sur catalogue"),
					S.ENCRE if partout else S.NEGATIF))
			if m.last.get("remise", 0.0) > 0.0:
				ventes.add_child(U.ligne("Remise moyenne accordée", "%.1f %%" % (100.0 * float(m.last["remise"]))))
		ventes.add_child(U.ligne("Vendues depuis le lancement", Fmt.entier(m.sold_total)))
		ventes.custom_minimum_size.x = 360
		stats.add_child(ventes)
		var eco := U.vbox(2)
		var cout := E.unit_cost(m.spec, c, w, m.cum_prod)
		var marge := E.unit_margin(m.price, m.spec, c, w, m.cum_prod, m.q_mature)
		eco.add_child(U.ligne("Coût de revient", Fmt.money(cout)))
		eco.add_child(U.ligne("Marge par voiture", Fmt.money(marge), S.POSITIF if marge > 0 else S.NEGATIF))
		var sc := E.scores(m.spec, c, w, m.q_mature)
		eco.add_child(U.ligne("Confort / fiabilité / économie", "%d / %d / %d" % [int(sc["confort"]), int(sc["fiab"]), int(sc["eco"])]))
		if w.chaine and m.active():             # 0.18a4 : ce qu'elle vendra dans deux ans, et pourquoi
			for x in Dc.gamme_memo(w, c):
				if x["m"] == m and x["perte"] >= 0.08:
					var ta := U.texte("[color=%s]Dans deux ans : %d ventes au lieu de %d. %s.[/color]" % ["#a33a2a" if x["perte"] >= 0.22 else "#8a6a1f", int(round(x["ventes"][2])), int(round(x["ventes"][0])),
							Dc.phrase(x).left(1).to_upper() + Dc.phrase(x).substr(1)], 15)
					ta.set_meta("declin", m.name)
					eco.add_child(ta)
		elif m.q_style >= 16:
			eco.add_child(U.texte("[color=#a33a2a]Sa ligne vieillit (%d ans) : les acheteurs s'en lassent.[/color]" % (m.q_style / 4), 15))
		eco.custom_minimum_size.x = 360
		stats.add_child(eco)
		info.add_child(stats)
		# prix et actions
		info.add_child(_prix(i, m))
		var act := U.hbox(6)
		var mod := U.bouton("Moderniser…", _moderniser.bind(i))
		mod.disabled = m.pending != null
		act.add_child(mod)
		act.add_child(U.bouton("Retirer…", _retirer.bind(i)))
		if w.regles_010() and m.serie_t < 0:
			# règles 0.10 : série anniversaire d'un modèle qui a fait carrière
			var bs := U.bouton("Série anniversaire…", _serie.bind(i))
			var refus := E.serie_impossible(w, c, m)
			bs.disabled = refus != ""
			bs.tooltip_text = refus if refus != "" else "Une édition numérotée : %s, un an d'attrait en plus." % Fmt.money(E.cout_serie(w))
			act.add_child(bs)
		if w.offres_actives():
			# décision permanente : faire essayer la voiture par la presse (ou l'invitation de la journaliste, gratuite)
			var occ: Dictionary = Jeu.occasion("essai", m.name)
			if not occ.is_empty():
				act.add_child(U.bouton_fort("Match de presse : invitation en attente", func(): _principal()._fenetre_offre(occ), S.VERT, 16))
			else:
				var be := U.bouton("Essai de presse…", _essai.bind(i))
				var essai := O.permanente(w, c, "essai", m.name)
				be.disabled = essai.is_empty()
				be.tooltip_text = O.refus_permanente(w, c, "essai", m.name) if essai.is_empty() else "Faire comparer la %s à sa concurrente par %s." % [m.name, D.OFFRES["essai"]["journal"]]
				act.add_child(be)
		info.add_child(act)
	return p


# ----------------------------------------------------------------------------- essayer un prix (0.16a4)
## Les prix à l'essai : nom d'origine du modèle -> [prix, trimestre]. Rien ne change en vente avant « Appliquer ».
var essais := {}


func _prix_essaye(m: T.Model) -> float:
	var x: Array = essais.get(m.base_name, [])
	return float(x[0]) if not x.is_empty() and x[1] == Jeu.world.t else m.price


func _essayer(m: T.Model, p: float) -> void:
	p = maxf(100.0, p)
	if absf(p - m.price) < 0.5:
		essais.erase(m.base_name)
	else:
		essais[m.base_name] = [p, Jeu.world.t]
	Jeu.reglage.emit()                  # le temps s'arrête, comme pour tout réglage
	rafraichir()


## Ce que donnerait la gamme avec ce modèle à ce prix : [voitures de ce modèle, marge par voiture, marge de la gamme].
func _au_prix(m: T.Model, p: float) -> Array:
	var c := Jeu.joueur
	var f: Array = E.forecast(Jeu.world, c, {m: p})
	return [f[0].get(m, 0.0), E.unit_margin(p, m.spec, c, Jeu.world, m.cum_prod, m.q_mature), f[1]]


## Le prix qui rapporte le plus à la gamme entière ce trimestre, à 100 F près.
func _prix_conseille(m: T.Model) -> float:
	var c := Jeu.joueur
	var cout := E.unit_cost(m.spec, c, Jeu.world, m.cum_prod)
	var mieux := roundf(m.price / 100.0) * 100.0
	var g: float = _au_prix(m, mieux)[2]
	for pas in [500.0, 100.0]:
		var de: float = ceilf(cout * 1.1 / 500.0) * 500.0 if pas > 400.0 else mieux - 400.0
		var a: float = cout * 3.5 if pas > 400.0 else mieux + 400.0
		var p := de
		while p <= a:
			var x: float = _au_prix(m, p)[2]
			if x > g + 1.0:
				g = x
				mieux = p
			p += pas
	return mieux


## Le prix d'une voiture, et ce qu'un autre donnerait, avant de l'afficher dans les concessions.
func _prix(i: int, m: T.Model) -> Control:
	var v := U.vbox(8)
	var p := _prix_essaye(m)
	var change: bool = absf(p - m.price) >= 0.5
	var act := U.hbox(6)
	act.add_child(U.label("Prix", 17, S.ENCRE_DOUCE))
	for d in [-500, -100]:
		act.add_child(U.bouton("−%d" % -d, _essayer.bind(m, p + d)))
	var pl := U.label(Fmt.money(p), 23, S.BORDEAUX if change else S.ENCRE, 700)
	pl.custom_minimum_size.x = 124
	pl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pl.set_meta("prix_essaye", m.base_name)
	act.add_child(pl)
	for d in [100, 500]:
		act.add_child(U.bouton("+%d" % d, _essayer.bind(m, p + d)))
	act.add_child(U.bouton("Prix conseillé", func(): _essayer(m, _prix_conseille(m)), "Le prix qui rapporterait le plus à votre gamme ce trimestre. À vous de décider.", 16))
	if change:
		act.add_child(U.bouton("Annuler", func(): _essayer(m, m.price), "Revenir au prix affiché en concession.", 16))
		var ok := U.bouton_fort("Appliquer %s" % Fmt.money(p), func():
			essais.erase(m.base_name)
			Jeu.commande({"cmd": "set_price", "model": i, "price": p}, false), S.VERT, 17)
		ok.custom_minimum_size.y = S.HAUT_BOUTON
		ok.set_meta("appliquer_prix", m.base_name)
		act.add_child(ok)
	v.add_child(act)
	var avant := _au_prix(m, m.price)
	var apres := _au_prix(m, p) if change else avant
	var t := U.grille(4 if change else 2)
	t.add_theme_constant_override("h_separation", 26)
	if change:
		for x in ["", "Aujourd'hui", "À l'essai", "Écart"]:
			t.add_child(U.label(x, 15, S.ENCRE_DOUCE, 600))
	for x in [["Ventes prévues ce trimestre", avant[0], apres[0], false], ["Marge par voiture", avant[1], apres[1], true], ["Marge de toute la gamme", avant[2], apres[2], true]]:
		if not change and x[0] != "Ventes prévues ce trimestre":
			continue
		var ecrire := func(n: float) -> String: return Fmt.money(n) if x[3] else "%d voitures" % int(round(n))
		t.add_child(U.label(x[0], 16, S.ENCRE_DOUCE))
		t.add_child(U.label(ecrire.call(x[1]), 16, S.ENCRE, 600))
		if change:
			var e: float = x[2] - x[1]
			t.add_child(U.label(ecrire.call(x[2]), 16, S.ENCRE, 700))
			t.add_child(U.label(("+" if e > 0.0 else "") + (Fmt.money(e) if x[3] else "%d" % int(round(e))), 16, S.POSITIF if e > 0.0 else (S.NEGATIF if e < 0.0 else S.ENCRE), 700))
	v.add_child(t)
	if change:
		v.add_child(U.texte("[color=#6b5d4f]Prévision face aux voitures d'aujourd'hui, si l'usine suit. Rien ne change en concession avant « Appliquer ».[/color]", 15))
	return v


func _carte_rival(r: T.Company, m: T.Model) -> Control:
	var p := U.panneau(Color("eef1f5") if r.name != "Adler" else Color("f3edf1"), 12)
	var v := U.vbox(2)
	p.add_child(v)
	v.add_child(U.image(Jeu.sprite_voiture(r, m.spec.body), Vector2(230, 170)))
	v.add_child(U.titre(m.name, 18, Jeu.encre(r)))
	v.add_child(U.label(m.spec.label(), 14, S.ENCRE_DOUCE))
	v.add_child(U.ligne("Prix", Fmt.money(m.price), S.ENCRE, 16))
	v.add_child(U.ligne("Vendues (dernier trim.)", str(m.last.get("sold", 0)), S.ENCRE, 16))
	v.add_child(U.ligne("Puissance / vitesse", "%d ch / %d km/h" % [int(round(m.spec.power * 1.36)), int(round(m.spec.vmax))], S.ENCRE, 16))
	v.add_child(U.ligne("Consommation", "%s L/100" % Fmt.fr(m.spec.conso, 1), S.ENCRE, 16))
	# les mêmes notes que pour vos voitures : ce que la presse et les acheteurs comparent
	var sc := E.scores(m.spec, r, Jeu.world, m.q_mature)
	v.add_child(U.ligne("Confort / fiab. / éco.", "%d / %d / %d" % [int(sc["confort"]), int(sc["fiab"]), int(sc["eco"])], S.ENCRE, 16))
	p.custom_minimum_size.x = 260
	return p


func _principal():
	return get_tree().get_first_node_in_group("principal")


func _retirer(i: int) -> void:
	var m: T.Model = Jeu.joueur.models[i]
	var v := U.vbox(12)
	v.add_child(U.titre("Retirer la %s ?" % m.name, 24, S.BORDEAUX))
	v.add_child(U.texte("Ses %d voitures en stock seront soldées à 60 %% de leur coût, et ce qui reste de son développement (%s) sera passé en perte." % [m.stock, Fmt.money(m.book)], 17))
	for k in Jeu.joueur.contrats:
		if E.fleet_model(Jeu.joueur, k["body"]) != m:
			continue
		var reste: int = int(k["qte"]) - int(k["livre"])
		var relais = null
		for x in Jeu.joueur.active_models():
			if x != m and x.spec.body == k["body"] and (relais == null or x.launch_t >= relais.launch_t):
				relais = x
		if relais != null:
			v.add_child(U.texte("Elle livre la commande de flotte pour %s (%d voitures restantes) : la [b]%s[/b] prendra le relais." % [k["client"], reste, relais.name], 16))
		else:
			v.add_child(U.texte("[color=#a33a2a]Elle livre la commande de flotte pour %s (%d voitures restantes). Sans autre %s en vente, la pénalité tombera à l'échéance.[/color]" % [k["client"], reste, D.BODIES[k["body"]].name.to_lower()], 16))
	var h := U.hbox(10)
	h.add_child(U.bouton("Annuler", func(): _principal().fermer_fenetres()))
	h.add_child(U.bouton_fort("Retirer du catalogue", func():
		_principal().fermer_fenetres()
		Jeu.commande({"cmd": "retire", "model": i}), S.BORDEAUX))
	v.add_child(h)
	_principal().fenetre(v, 560)


## Règles 0.10 : série anniversaire.
func _serie(i: int) -> void:
	var m: T.Model = Jeu.joueur.models[i]
	var p: Dictionary = D.REGLES_010["serie"]
	var v := U.vbox(12)
	v.add_child(U.titre("Une série anniversaire pour la %s ?" % m.name, 24, S.BORDEAUX))
	v.add_child(_principal()._parole("publicitaire" if P.present("publicitaire", Jeu.world) else "directrice",
			"« %d ans de carrière et %s voitures vendues : la %s mérite son édition numérotée. Une teinte à part, une sellerie, une plaque au tableau de bord, et de la réclame pour le dire. Les clients fidèles en redemandent. »" % [
			m.q_on_sale / 4, Fmt.entier(m.sold_total), m.name], 16, 84, 520))
	v.add_child(U.texte("Coût : [b]%s[/b], une seule fois pour ce modèle. Pendant [b]%d trimestres[/b], la %s attire environ %d %% d'acheteurs de plus à prix égal, et la notoriété de la marque gagne %d points." % [
			Fmt.money(E.cout_serie(Jeu.world)), int(p["duree"]), m.name, int(round((exp(float(p["attrait"])) - 1.0) * 100.0)), int(round(float(p["notoriete"]) * 100.0))], 16))
	var h := U.hbox(10)
	h.add_child(U.bouton("Pas maintenant", func(): _principal().fermer_fenetres()))
	h.add_child(U.bouton_fort("Lancer la série anniversaire", func():
		_principal().fermer_fenetres()
		Jeu.commande({"cmd": "anniversary", "model": i}), S.VERT))
	v.add_child(h)
	_principal().fenetre(v, 600)


## Règles 0.10 : abandonner un prototype.
func _abandonner(i: int) -> void:
	var m: T.Model = Jeu.joueur.models[i]
	var v := U.vbox(12)
	v.add_child(U.titre("Abandonner le prototype de la %s ?" % m.name, 24, S.BORDEAUX))
	var rendu := E.remboursement_abandon(m)
	var t := "Le développement a coûté %s. Le bureau d'études en rend [b]%s[/b] (la moitié de ce qui restait à faire) ; le reste est perdu." % [Fmt.money(m.dev_cost), Fmt.money(rendu)]
	if m.replaces != null and not m.replaces.retired:
		t += " La [b]%s[/b], qu'il devait remplacer, reste au catalogue." % m.replaces.name
	v.add_child(_principal()._parole("ingenieur", "« Si la presse ou le marché n'en veulent pas, mieux vaut s'arrêter maintenant que lancer un échec. »", 16, 84, 520))
	v.add_child(U.texte(t, 16))
	var h := U.hbox(10)
	h.add_child(U.bouton("Continuer le développement", func(): _principal().fermer_fenetres()))
	h.add_child(U.bouton_fort("Abandonner le prototype", func():
		_principal().fermer_fenetres()
		Jeu.commande({"cmd": "abandon_dev", "model": i}), S.BORDEAUX))
	v.add_child(h)
	_principal().fenetre(v, 600)


## Essai de presse demandé par la marque (0.8a15) : même match que celui que propose parfois la journaliste, mais on
## paie la réception de la rédaction, et pas plus d'une fois par an.
func _essai(i: int) -> void:
	var m: T.Model = Jeu.joueur.models[i]
	var w := Jeu.world
	var o := O.permanente(w, Jeu.joueur, "essai", m.name)
	if o.is_empty():
		Jeu.message.emit(O.refus_permanente(w, Jeu.joueur, "essai", m.name), false)
		return
	var ch := O.chiffres(w, Jeu.joueur, o)
	var pts := int(D.OFFRES["essai"]["points"])
	var v := U.vbox(12)
	v.add_child(U.titre("Faire essayer la %s par la presse" % m.name, 24, S.BORDEAUX))
	v.add_child(_principal()._parole("journaliste", "« Vous m'invitez ? Entendu. Je mettrai votre %s (%s) face à %s (%s), et j'écrirai ce que j'en pense. »" % [
			m.name, Fmt.money(o["prix"]), O.voiture(o["rival_modele"], o["rival"]), Fmt.money(o["rival_prix"])], 16, 84, 520))
	v.add_child(U.texte("La rédaction note comme les acheteurs : qualités, réputation, prix. Elle vous donne [b]%s[/b]%s.\n· Gagné : la réputation de la marque monte de [b]%d points[/b].\n· Perdu : elle baisse d'autant.\nRecevoir la rédaction coûte [b]%s[/b]. Elle ne reviendra pas avant un an." % [
			ch["pronostic"], {"favori": " : votre voiture est la mieux notée", "outsider": " : la voiture adverse est mieux notée", "serré": " : les deux voitures se valent"}.get(ch["pronostic"], ""),
			pts, Fmt.money(o["cout"])], 16))
	v.add_child(U.texte("[color=#6b5d4f]Quand %s vous invite d'elle-même, le match est gratuit.[/color]" % P.nom("journaliste"), 14))
	var h := U.hbox(10)
	h.add_child(U.bouton("Plus tard", func(): _principal().fermer_fenetres()))
	var b := U.bouton_fort("Inviter la journaliste — %s" % Fmt.money(o["cout"]), func():
		_principal().fermer_fenetres()
		Jeu.decider("essai", m.name), S.VERT)
	b.disabled = not ch.get("possible", false)
	h.add_child(b)
	v.add_child(h)
	_principal().fenetre(v, 680)


## 0.15a4 : restyler une voiture d'une autre époque lui donne la silhouette du moment (deux trimestres de travaux).
static func _effet_restylage(m: T.Model) -> String:
	var apres: String = Jeu.style_a(Jeu.world.t + 2)
	if apres != Jeu.style_de(m):
		return "elle prend la ligne des années %s" % ("soixante" if apres == "60" else "soixante-dix")
	return "la ligne redevient neuve"


# --- modernisation : restylage et/ou nouveau moteur
var _mod := {}


## conseil : le réglage proposé par « L'avenir de la gamme » (moteur/declin.gd, modernisation), ou {}.
func _moderniser(i: int, conseil: Dictionary = {}) -> void:
	var m: T.Model = Jeu.joueur.models[i]
	_mod = {"i": i, "restyle": m.generation < D.MAX_GENERATIONS, "engine": conseil.get("engine", ""), "finish": conseil.get("finish", m.spec.finish),
			"options": m.spec.options.duplicate(), "price": conseil.get("prix", m.price)}
	_fenetre_mod()


func _fenetre_mod() -> void:
	var c := Jeu.joueur
	var w := Jeu.world
	var m: T.Model = c.models[_mod["i"]]
	var v := U.vbox(8)
	v.add_child(U.titre("Moderniser la %s" % m.name, 26, S.BORDEAUX))
	v.add_child(U.texte("La version actuelle reste en vente pendant les travaux. Restylage : nouvelle ligne, finition et options, en 2 trimestres. Nouveau moteur : 1 trimestre.", 16))
	var cr := CheckBox.new()
	cr.text = "Restylage (%s)" % ("déjà fait deux fois" if m.generation >= D.MAX_GENERATIONS else _effet_restylage(m))
	cr.button_pressed = _mod["restyle"]
	cr.disabled = m.generation >= D.MAX_GENERATIONS
	cr.focus_mode = Control.FOCUS_NONE
	cr.toggled.connect(func(on): _mod["restyle"] = on; _fenetre_mod())
	v.add_child(cr)
	var h := U.hbox(10)
	h.add_child(U.label("Moteur", 17, S.ENCRE_DOUCE))
	var ob := OptionButton.new()
	ob.focus_mode = Control.FOCUS_NONE
	ob.add_item("Garder le %s" % D.ENGINES[m.spec.engine].name)
	ob.set_item_metadata(0, "")
	var sel := 0
	for k in D.BODIES[m.spec.body].engines:
		if k == m.spec.engine or w.an_moteur(k) > w.year():
			continue
		ob.add_item("%s — %d ch" % [D.ENGINES[k].name, int(round(D.ENGINES[k].power * 1.36))])
		ob.set_item_metadata(ob.item_count - 1, k)
		if k == _mod["engine"]:
			sel = ob.item_count - 1
	ob.select(sel)
	ob.item_selected.connect(func(idx): _mod["engine"] = ob.get_item_metadata(idx); _fenetre_mod())
	h.add_child(ob)
	v.add_child(h)
	if _mod["restyle"]:
		var hf := U.hbox(10)
		hf.add_child(U.label("Finition", 17, S.ENCRE_DOUCE))
		for k in D.FINISHES:
			var cb := CheckBox.new()
			cb.focus_mode = Control.FOCUS_NONE
			cb.text = D.FINISHES[k].name
			cb.button_pressed = k == _mod["finish"]
			cb.pressed.connect(func(): _mod["finish"] = k; _fenetre_mod())
			hf.add_child(cb)
		v.add_child(hf)
	var dispo := c.options_available().filter(func(o): return D.option_convient(m.spec.body, o))
	if not dispo.is_empty():
		var ho := U.hbox(10)
		ho.add_child(U.label("Options", 17, S.ENCRE_DOUCE))
		for o in dispo:
			var cb := CheckBox.new()
			cb.focus_mode = Control.FOCUS_NONE
			cb.text = D.TECH[o].name
			cb.button_pressed = _mod["options"].has(o)
			cb.toggled.connect(func(on):
				if on and not _mod["options"].has(o):
					_mod["options"].append(o)
				elif not on:
					_mod["options"].erase(o)
				_fenetre_mod())
			ho.add_child(cb)
		v.add_child(ho)
	var hp := U.hbox(6)
	hp.add_child(U.label("Prix de la nouvelle version", 17, S.ENCRE_DOUCE))
	for d in [-500, -100, 100, 500]:
		hp.add_child(U.bouton(("+%d" % d) if d > 0 else str(d), func(): _mod["price"] = maxf(100, _mod["price"] + d); _fenetre_mod()))
	hp.add_child(U.label(Fmt.money(_mod["price"]), 19, S.ENCRE, 700))
	v.add_child(hp)
	v.add_child(U.separateur())

	var eng = _mod["engine"] if _mod["engine"] != "" else null
	var fin = _mod["finish"] if _mod["restyle"] else null
	var r := C.modernized_spec(w, c, m, _mod["restyle"], eng, fin, D.ordered_options(_mod["options"]))
	var ok := r[1] == null
	if not ok:
		v.add_child(U.texte("[color=#a33a2a]%s[/color]" % r[1], 16))
	else:
		var spec: T.Spec = r[0]
		var cout := E.modernize_cost(w, spec, _mod["restyle"], eng != null)
		var base: float = E.forecast(w, c)[1]
		var nq: int = 0 if _mod["restyle"] else m.q_style
		var new: float = E.forecast(w, c, null, null, [[spec, _mod["price"], m.cum_prod, nq]], [m])[1]
		var sc0 := E.scores(m.spec, c, w)
		var sc1 := E.scores(spec, c, w)
		v.add_child(U.texte("Nouvelle version : [b]%s[/b] — %d ch, %d km/h, %s L/100, confort %d (au lieu de %d), prestige %d (au lieu de %d)." % [
				spec.label(), int(round(spec.power * 1.36)), int(round(spec.vmax)), Fmt.fr(spec.conso, 1),
				int(sc1["confort"]), int(sc0["confort"]), int(sc1["prestige"]), int(sc0["prestige"])], 16))
		v.add_child(U.ligne("Coût des travaux", Fmt.money(cout)))
		v.add_child(U.ligne("Marge supplémentaire attendue", "%s / trim." % Fmt.money(new - base), S.POSITIF if new > base else S.NEGATIF))
		v.add_child(U.texte("[i]À l'échéance, les voitures de l'ancienne version encore en stock sont soldées à 60 % de leur coût.[/i]", 15))
	var hb := U.hbox(10)
	hb.add_child(U.bouton("Annuler", func(): _principal().fermer_fenetres()))
	var go := U.bouton_fort("Lancer les travaux", func():
		var ordre := {"cmd": "modernize_model", "model": _mod["i"], "restyle": _mod["restyle"],
				"options": D.ordered_options(_mod["options"]), "price": _mod["price"]}
		if eng != null:
			ordre["engine"] = eng
		if _mod["restyle"]:
			ordre["finish"] = _mod["finish"]
		var res := Jeu.commande(ordre)
		if res["ok"]:
			_principal().fermer_fenetres(), S.VERT)
	go.disabled = not ok
	hb.add_child(go)
	v.add_child(hb)
	_principal().fenetre(v, 820)
