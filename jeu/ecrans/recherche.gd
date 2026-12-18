# Espace 5 — Recherche et brevets : budget, programme en cours, technologies et brevets déposés.
extends PanelContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")

const GENRES := {"passif": "Appliquée aux nouveaux modèles", "usine": "Profite à toute la gamme", "option": "Option au choix sur vos modèles"}

var liste: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", S.boite(S.PAPIER, S.BORD, 0, 0, 22))
	liste = U.vbox(12)
	add_child(U.defilant(liste))
	Jeu.change.connect(func(): if visible: rafraichir())


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	U.vider(liste)
	var c := Jeu.joueur
	var w := Jeu.world
	liste.add_child(U.titre("Recherche et brevets", 28, S.BORDEAUX))
	liste.add_child(U.texte("Le premier constructeur qui aboutit dépose un [b]brevet[/b] : %d trimestres d'exclusivité, puis les suivants paient une licence de %d %% jusqu'à %d trimestres. Une technologie que vous êtes seul à offrir attire les acheteurs." % [D.EXCLU_Q, int(D.LICENSE_RATE * 100), D.PATENT_Q], 16))
	var h := U.hbox(30)
	liste.add_child(h)
	var budget := U.vbox(6)
	budget.custom_minimum_size.x = 420
	budget.add_child(U.titre("Budget par trimestre", 19))
	var pas := U.hbox(6)
	for d in [-50000, -10000]:
		pas.add_child(U.bouton(Fmt.money_short(d), func(): Jeu.commande({"cmd": "set_rd_budget", "amount": maxf(0, c.rd_budget + d)}, false)))
	var l := U.label(Fmt.money(c.rd_budget), 21, S.ENCRE, 700)
	l.custom_minimum_size.x = 130
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pas.add_child(l)
	for d in [10000, 50000]:
		pas.add_child(U.bouton("+" + Fmt.money_short(d), func(): Jeu.commande({"cmd": "set_rd_budget", "amount": c.rd_budget + d}, false)))
	budget.add_child(pas)
	budget.add_child(U.texte("[i]Seul le programme en cours consomme le budget, dans la limite de ce qu'il reste à financer et de votre trésorerie.[/i]", 15))
	h.add_child(budget)
	var cours := U.vbox(6)
	cours.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cours.add_child(U.titre("Programme en cours", 19))
	if c.research:
		var t: D.Tech = D.TECH[c.research]
		var tt := E.tech_terms(w, c, c.research)
		var fait: float = c.rd_progress.get(c.research, 0.0)
		cours.add_child(U.label(t.name, 19, S.ENCRE, 700))
		cours.add_child(U.jauge(100.0 * fait / tt[1], S.VERT, -1, 520, 16))
		var reste := E.rd_remaining(w, c)
		var trimestres := int(ceil(reste / c.rd_budget)) if c.rd_budget > 0 else -1
		cours.add_child(U.texte("%s investis sur %s%s. %s" % [Fmt.money(fait), Fmt.money(tt[1]), " (licence comprise)" if tt[2] != null else "",
				("Encore %d trimestre(s) à ce rythme." % trimestres) if trimestres > 0 else "[color=#a33a2a]Aucun budget : le programme est à l'arrêt.[/color]"], 16))
		if t.year > w.year():
			cours.add_child(U.texte("[i]Disponible au plus tôt en %d, même financée avant.[/i]" % t.year, 15))
		cours.add_child(U.bouton("Suspendre le programme", func(): Jeu.commande({"cmd": "set_research", "tech": null})))
	else:
		cours.add_child(U.texte("Aucun programme. Choisissez une technologie ci-dessous.", 16))
	h.add_child(cours)
	liste.add_child(U.separateur())

	var g := U.grille(2)
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	for t in D.TECHS:
		g.add_child(_carte(t))
	liste.add_child(g)

	liste.add_child(U.separateur())
	liste.add_child(U.titre("Brevets déposés", 21))
	if w.patents.is_empty():
		liste.add_child(U.texte("Aucun brevet pour l'instant.", 16))
	for k in w.patents:
		var p: Dictionary = w.patents[k]
		var age: int = w.t - p["t"]
		var statut := "exclusivité encore %d trimestre(s)" % (D.EXCLU_Q - age) if age < D.EXCLU_Q else \
				("licence de %d %% encore %d trimestre(s)" % [int(D.LICENSE_RATE * 100), D.PATENT_Q - age] if age < D.PATENT_Q else "tombé dans le domaine public")
		var hh := U.hbox(8)
		hh.add_child(U.pastille(Jeu.couleur(p["holder"]), Jeu.initiale(p["holder"]), 20))
		hh.add_child(U.texte("[b]%s[/b] — %s, depuis %s : %s." % [D.TECH[k].name, p["holder"].name, _date(p["t"]), statut], 16))
		liste.add_child(hh)


func _date(t: int) -> String:
	return "T%d %d" % [t % 4 + 1, D.START_YEAR + t / 4]


func _carte(t: D.Tech) -> Control:
	var c := Jeu.joueur
	var w := Jeu.world
	var maitrise := c.techs.has(t.key)
	var p := U.panneau(Color("e9f0e6") if maitrise else S.PAPIER_CLAIR, 12)
	p.custom_minimum_size.x = 640
	var v := U.vbox(4)
	p.add_child(v)
	var h := U.hbox(8)
	var nom := U.titre(t.name, 18)
	nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(nom)
	h.add_child(U.label("dès %d" % t.year, 15, S.ENCRE_DOUCE, 600))
	v.add_child(h)
	v.add_child(U.texte("%s — [i]%s[/i]" % [Fmt.local(t.desc), GENRES.get(t.kind, "")], 15))
	var tt := E.tech_terms(w, c, t.key)
	var fait: float = c.rd_progress.get(t.key, 0.0)
	var bas := U.hbox(8)
	if maitrise:
		bas.add_child(U.label("Maîtrisée", 17, S.POSITIF, 700))
	elif not tt[0]:
		bas.add_child(U.label("Brevet de %s : exclusivité en cours" % tt[2].name, 16, S.NEGATIF, 600))
	else:
		var cout := "Coût : %s" % Fmt.money(tt[1]) + (" (licence de %s comprise)" % tt[2].name if tt[2] != null else "")
		if fait > 0:
			cout += " — déjà %s investis" % Fmt.money(fait)
		var cl := U.label(cout, 16)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bas.add_child(cl)
		if c.research == t.key:
			bas.add_child(U.label("En cours", 17, S.OR, 700))
		elif t.year > w.year() + 1:
			bas.add_child(U.label("Le bureau d'études pourra s'y mettre en %d" % (t.year - 1), 16, S.ENCRE_DOUCE))
		else:
			bas.add_child(U.bouton("Lancer ce programme", func(): Jeu.commande({"cmd": "set_research", "tech": t.key})))
	v.add_child(bas)
	if not maitrise:
		for x in Jeu.rivaux():
			if not x.bankrupt and x.techs.has(t.key):
				v.add_child(U.label("%s la maîtrise déjà." % x.name, 15, Jeu.couleur(x), 600))
	return p
