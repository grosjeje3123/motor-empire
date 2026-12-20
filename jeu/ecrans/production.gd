# Espace 4 — Production industrielle : l'usine, sa capacité et la fabrication de chaque modèle.
extends PanelContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Chaine = preload("res://jeu/chaine.gd")
const O = preload("res://moteur/offres.gd")
const P = preload("res://jeu/personnages.gd")

var liste: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", S.boite(S.PAPIER, S.BORD, 0, 0, 22))
	liste = U.vbox(14)
	add_child(U.defilant(liste))
	Jeu.change.connect(func(): if visible: rafraichir())


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	U.vider(liste)
	var c := Jeu.joueur
	var w := Jeu.world
	liste.add_child(U.titre("La chaîne, ce trimestre", 22, S.BORDEAUX))
	liste.add_child(_chaine(c, w))
	var haut := U.hbox(24)
	liste.add_child(haut)
	# l'usine
	var f := clampf(0.62 + 0.38 * (c.capacity - 100) / 200.0, 0.55, 1.2)
	var img := U.image("res://assets/plaques/usine.png", Vector2(250, 250) * (0.7 + 0.3 * f))
	haut.add_child(img)
	var info := U.vbox(6)
	info.custom_minimum_size.x = 500
	haut.add_child(info)
	info.add_child(U.titre("Votre usine", 22))
	info.add_child(U.ligne("Capacité", "%d voitures par trimestre" % c.capacity))
	if c.pending_capacity:
		info.add_child(U.ligne("Extension commandée", "+%d au prochain trimestre" % c.pending_capacity, S.POSITIF))
	var util: float = c.last.get("util", 0.0)
	info.add_child(U.ligne("Utilisation au dernier trimestre", "%d %%" % int(round(util * 100))))
	info.add_child(U.jauge(util * 100, S.NEGATIF if util > 0.97 else S.VERT, -1, 480, 14))
	info.add_child(U.ligne("Frais fixes de l'usine", "%s par trimestre" % Fmt.money(c.capacity * D.FACTORY_FIXED * E.wage(w.t))))
	var units: Dictionary = E.forecast(w, c)[0]
	var prevu := 0.0
	for m in c.active_models():
		prevu += units.get(m, 0.0)
	info.add_child(U.ligne("Demande prévue ce trimestre", "%d voitures" % int(round(prevu))))
	if prevu * 1.1 > c.capacity:
		info.add_child(U.texte("[color=#a33a2a]La demande dépasse ce que l'usine peut fournir : des clients repartiront sans voiture.[/color]", 16))
	elif prevu < 0.5 * c.capacity:
		info.add_child(U.texte("[color=#8c6a2a]L'usine tourne à moins de la moitié de sa capacité : ses frais fixes pèsent sur vos comptes.[/color]", 16))
	info.add_child(U.separateur())
	info.add_child(U.titre("Agrandir ou réduire", 19))
	info.add_child(U.texte("Une extension coûte %s par voiture de capacité et sert au trimestre suivant. Une réduction rapporte 30 %% du prix du neuf." % Fmt.money(D.CAPEX_UNIT), 16))
	var b := U.hbox(8)
	for n in [50, 100]:
		var bt := U.bouton_fort("+%d (%s)" % [n, Fmt.money(n * D.CAPEX_UNIT)], func(): Jeu.commande({"cmd": "change_capacity", "delta": n}), S.VERT, 17)
		bt.disabled = n * D.CAPEX_UNIT > c.cash
		b.add_child(bt)
	var red := U.bouton("−50 (récupère %s)" % Fmt.money(0.3 * 50 * D.CAPEX_UNIT), func(): Jeu.commande({"cmd": "change_capacity", "delta": -50}))
	red.disabled = c.capacity - 50 < 50
	b.add_child(red)
	info.add_child(b)

	_decisions(haut, c, w)

	liste.add_child(U.separateur())
	liste.add_child(U.titre("Fabrication par modèle", 22))
	liste.add_child(U.texte("En [b]automatique[/b], l'usine fabrique la demande prévue plus 25 % de marge de sécurité, moins le stock. " +
			"En [b]manuel[/b], vous fixez la quantité. Si l'usine ne suffit pas, chaque modèle est réduit dans la même proportion.", 16))
	var g := U.grille(9)
	for e in ["Modèle", "Mode", "Objectif", "Produites", "Vendues", "Manquées", "Stock", "Coût unitaire", "Valeur du stock"]:
		g.add_child(U.label(e, 15, S.ENCRE_DOUCE, 600))
	for i in c.models.size():
		var m: T.Model = c.models[i]
		if not m.active():
			continue
		g.add_child(U.label(m.name, 17, S.ENCRE, 600))
		var mode := U.bouton("Automatique" if m.auto_prod else "Manuel", func():
			if m.auto_prod:
				Jeu.commande({"cmd": "set_production", "model": i, "auto": false, "target": maxi(m.target, int(round(units.get(m, 0.0))))}, false)
			else:
				Jeu.commande({"cmd": "set_production", "model": i, "auto": true}, false))
		mode.custom_minimum_size.x = 130
		g.add_child(mode)
		var obj := U.hbox(2)
		if m.auto_prod:
			obj.add_child(U.label("selon la demande", 15, S.ENCRE_DOUCE))
		else:
			obj.add_child(U.bouton("−10", func(): Jeu.commande({"cmd": "set_production", "model": i, "auto": false, "target": maxi(0, m.target - 10)}, false)))
			var l := U.label(str(m.target), 18, S.ENCRE, 700)
			l.custom_minimum_size.x = 50
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			obj.add_child(l)
			obj.add_child(U.bouton("+10", func(): Jeu.commande({"cmd": "set_production", "model": i, "auto": false, "target": m.target + 10}, false)))
		g.add_child(obj)
		g.add_child(U.label(str(m.last.get("prod", 0)), 17))
		g.add_child(U.label(str(m.last.get("sold", 0)) + ((" (+%d flotte)" % m.last["flotte"]) if m.last.get("flotte", 0) > 0 else ""), 17))
		g.add_child(U.label(str(m.last.get("missed", 0)), 17, S.NEGATIF if m.last.get("missed", 0) > 0 else S.ENCRE))
		g.add_child(U.label(str(m.stock), 17))
		g.add_child(U.label(Fmt.money(E.unit_cost(m.spec, c, w, m.cum_prod)), 17))
		g.add_child(U.label(Fmt.money(m.stock_value), 17))
	liste.add_child(g)
	for k in c.contrats:
		var mf = E.fleet_model(c, k["body"])
		var du := E.fleet_due(k, w.t)
		liste.add_child(U.texte("[b]Commande de flotte[/b] pour %s : %d %s sur %d livrés, échéance %s. Ce trimestre : [b]%d à livrer[/b]%s, pris sur la production avant les ventes en concession%s." % [k["client"],
				int(k["livre"]), D.BODIES[k["body"]].name.to_lower() + "s", int(k["qte"]), Jeu.date_t(int(k["fin_t"])), du,
				(" par la %s" % mf.name) if mf != null else "",
				" (en automatique, l'objectif en tient compte ; en manuel, prévoyez-les)" if mf != null else " — [color=#a33a2a]aucun modèle de cette carrosserie en vente : pénalité à l'échéance[/color]"], 15))
	if c.greve_t >= 0 and c.greve_t == w.t - 1:
		liste.add_child(U.texte("[color=#a33a2a]Grève au dernier trimestre : l'usine a perdu %d %% de sa capacité et autant du stock est resté bloqué.[/color]" % int(round(100 * float(D.OFFRES["revendication"]["greve"]))), 15))
	if c.chantier_t >= 0 and c.chantier_t == w.t - 1:
		liste.add_child(U.texte("[color=#6b5d4f]Chantier d'outillage au dernier trimestre : %d %% de l'usine était immobilisé.[/color]" % int(round(100 * c.chantier_part)), 15))
	if c.outillage_n > 0:
		var couvert := mini(c.outillage_cap, c.capacity)
		if couvert >= c.capacity:
			liste.add_child(U.texte("Outillage modernisé %d fois : coût de revient −%s %% sur toute l'usine." % [c.outillage_n, Fmt.fr(100.0 * (1.0 - c.outillage_eff()), 1)], 15))
		else:
			liste.add_child(U.texte("Outillage modernisé %d fois sur %d des %d places : coût de revient −%s %% (ce serait −%s %% avec toute l'usine équipée)." % [
					c.outillage_n, couvert, c.capacity, Fmt.fr(100.0 * (1.0 - c.outillage_eff()), 1), Fmt.fr(100.0 * (1.0 - c.outillage), 1)], 15))
	liste.add_child(U.texte("[i]Le coût unitaire baisse avec la production cumulée (apprentissage) et monte avec les salaires. Un stock coûte 2 % de sa valeur par trimestre.[/i]", 15))


## La chaîne animée : les modèles s'y suivent au prorata de ce que l'usine fabrique, à la cadence du trimestre.
func _chaine(c: T.Company, w: T.World) -> Control:
	var ch := Chaine.new()
	ch.couleur = Jeu.peinture()
	var file := []
	var total := 0.0
	var parts := []
	var units: Dictionary = E.forecast(w, c)[0]
	for m in c.active_models():
		var n: float = float(m.last.get("prod", 0)) if m.last.has("prod") else units.get(m, 0.0)
		if not m.auto_prod:
			n = maxf(n, float(m.target))
		parts.append([m.spec.body, maxf(n, 0.0)])
		total += maxf(n, 0.0)
	if total <= 0.0:
		for m in c.active_models():
			file.append(m.spec.body)
	else:
		# douze voitures qui se suivent, réparties comme la production
		for p in parts:
			for k in int(round(12.0 * p[1] / total)):
				file.append(p[0])
		var melange := []
		var types := {}
		for b in file:
			types[b] = types.get(b, 0) + 1
		while not types.is_empty():                 # on alterne les types plutôt que de les grouper
			for b in types.keys():
				melange.append(b)
				types[b] -= 1
				if types[b] <= 0:
					types.erase(b)
		file = melange
	if file.is_empty():
		file = ["berline"]
	ch.file = file
	var util: float = c.last.get("util", 0.6) if c.last.has("util") else 0.6
	ch.cadence = clampf(util, 0.0, 1.0) if not c.active_models().is_empty() else 0.0
	if c.active_models().is_empty():
		ch.arret = "Aucun modèle en fabrication"
	elif c.greve_t >= 0 and c.greve_t == w.t - 1:
		ch.arret = "Grève au dernier trimestre"
		ch.cadence *= 0.5
		ch.greve = true
	elif c.chantier_t >= 0 and c.chantier_t == w.t:
		ch.arret = "Chantier d'outillage : une partie de la chaîne est arrêtée"
		ch.cadence *= 1.0 - c.chantier_part
	if total > 0.0:
		ch.legende = "%d voitures ce trimestre · usine à %d %%" % [int(round(total)), int(round(100.0 * util))]
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", S.boite(Color("4b4640"), Color("2e2b28"), 2, 6, 4))
	ch.clip_contents = true
	cadre.add_child(ch)
	return cadre



## Décisions de l'usine, possibles à tout moment (0.8a15) : moderniser l'outillage au plein tarif. Si le directeur
## d'usine a un devis en attente, il est rappelé ici : c'est la même modernisation, moins chère.
func _decisions(haut: HBoxContainer, c: T.Company, w: T.World) -> void:
	if not w.offres_actives():
		return
	var p := U.panneau(S.PAPIER_CLAIR, 14)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var v := U.vbox(6)
	p.add_child(v)
	haut.add_child(p)
	v.add_child(U.label("DÉCISIONS DE L'USINE, POSSIBLES À TOUT MOMENT", 14, S.ENCRE_DOUCE, 700))
	var o := O.permanente(w, c, "outillage")
	if o.is_empty():
		v.add_child(U.titre("Moderniser l'outillage", 20))
		v.add_child(U.texte(O.refus_permanente(w, c, "outillage"), 15))
		return
	var ch := O.chiffres(w, c, o)
	var tete := U.hbox(10)
	var t := U.titre("Étendre l'outillage aux nouvelles lignes" if o.get("extension", false) else "Moderniser l'outillage", 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	tete.add_child(U.label(Fmt.money(o["cout"]), 20, S.ENCRE, 700))
	v.add_child(tete)
	var txt := "Coût de revient [b]−%s %%[/b] sur l'ensemble de l'usine (%d places équipées sur %d). " % [Fmt.fr(100.0 * ch.get("baisse", 0.0), 1), int(ch.get("places", c.capacity)), c.capacity]
	var part: int = int(round(100.0 * ch.get("chantier", 0.0)))
	if part > 0:
		txt += "Le chantier arrête %d %% de l'usine ce trimestre" % part
		txt += (" : environ %s de marge perdue. " % Fmt.money(round(ch["perte"] / 1000.0) * 1000.0)) if ch.get("perte", 0.0) > 1000.0 else " ; votre stock suffit à servir les clients. "
	if ch.get("economie", 0.0) > 0 and is_finite(ch.get("retour", INF)):
		var reste: int = w.end_t - w.t
		var retour: int = int(ceil(ch["retour"]))
		txt += "Environ %s d'économie par trimestre : remboursé en [b]%d trimestres[/b] ; il en reste %d." % [Fmt.money(round(ch["economie"] / 100.0) * 100.0), retour, reste]
		if retour > reste:
			txt += " [color=#a33a2a]Trop tard pour s'y retrouver avant la fin de 1960.[/color]"
	else:
		txt += "Au rythme actuel de l'usine, l'économie est trop faible pour rembourser la dépense."
	v.add_child(U.texte(txt, 15))
	var occ: Dictionary = Jeu.occasion("outillage")
	var boutons := U.hbox(8)
	if not occ.is_empty():
		v.add_child(U.texte("[color=#8c6a2a][b]Occasion.[/b] %s a un devis à [b]%s[/b], valable jusqu'au %s.[/color]" % [P.nom("directeur_usine"), Fmt.money(occ["cout"]), Jeu.date_t(int(occ["expire"]))], 15))
		boutons.add_child(U.bouton_fort("Étudier son devis", func(): get_tree().call_group("principal", "_fenetre_offre", occ), S.VERT, 16))
	var b := U.bouton("Moderniser au plein tarif — %s" % Fmt.money(o["cout"]) if not occ.is_empty() else "Moderniser — %s" % Fmt.money(o["cout"]), func(): Jeu.decider("outillage"), "Le directeur d'usine propose parfois la même modernisation un tiers moins cher, quand l'usine tourne à plein.", 16)
	b.disabled = not ch.get("possible", false)
	boutons.add_child(b)
	v.add_child(boutons)
	if not ch.get("possible", false):
		v.add_child(U.texte("[color=#a33a2a]Financement insuffisant (trésorerie et crédit disponible).[/color]", 14))
	v.add_child(U.texte("[color=#6b5d4f]Trois modernisations au plus (%d faite%s). Quand l'usine tourne à plein deux trimestres de suite, %s vient proposer la même, 20 %% moins cher.[/color]" % [c.outillage_n, "s" if c.outillage_n > 1 else "", P.nom("directeur_usine")], 13))
