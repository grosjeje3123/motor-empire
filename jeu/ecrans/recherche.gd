# Espace 5 — Recherche et brevets : budget, programme en cours, technologies et brevets déposés.
extends PanelContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const O = preload("res://moteur/offres.gd")
const P = preload("res://jeu/personnages.gd")
const Cr = preload("res://moteur/crises.gd")

const GENRES := {"passif": "Appliquée aux nouveaux modèles", "usine": "Profite à toute la gamme", "option": "Option au choix sur vos modèles"}

## Les trois familles de programmes (D.Tech.kind) : clef, nom, ce qu'elles apportent.
const CATEGORIES := [
	["passif", "Conception", "Ce qui améliore toutes vos prochaines voitures."],
	["usine", "Fabrication", "Ce qui change l'usine : coûts et fiabilité de toute la gamme."],
	["option", "Équipements", "Des options à proposer sur vos voitures."],
]

var liste: VBoxContainer
var categorie := ""              # sous-catégorie affichée ("" : celle du programme en cours)


func _ready() -> void:
	add_theme_stylebox_override("panel", S.vide(22))       # 0.11a3 : le papier est celui de la fenêtre
	liste = U.vbox(12)
	add_child(U.defilant(liste))
	Jeu.change.connect(func(): if visible: rafraichir())


## 0.18a3 : les essais d'endurance, et ce qu'on risque à économiser sur la recherche (moteur/crises.gd).
func _endurance(w: T.World, c: T.Company) -> void:
	var q := Cr.p(w)
	if q.is_empty():
		return
	var pn := U.panneau(S.PAPIER_CLAIR, 12)
	pn.set_meta("endurance", true)
	liste.add_child(pn)
	var h := U.hbox(24)
	pn.add_child(h)
	var g := U.vbox(6)
	g.custom_minimum_size.x = 560
	h.add_child(g)
	g.add_child(U.titre("Essais d'endurance", 19))
	var hb := U.hbox(6)
	g.add_child(hb)
	for k in 3:
		var n: int = k
		var b := U.bouton("%s\n%s" % [["Aucun", "Courants", "Poussés"][k], Fmt.money_short(Cr.cout_endurance(w, c, k)) + " / trim." if k > 0 else "rien à payer"], func(): Jeu.commande({"cmd": "set_endurance", "niveau": n}, false), "", 16)
		b.toggle_mode = true
		b.set_pressed_no_signal(c.endurance == k)
		b.custom_minimum_size = Vector2(176, 62)
		b.set_meta("essais", k)
		hb.add_child(b)
	g.add_child(U.texte(["Rien n'est vérifié avant la vente.", "Quelques voitures roulent jusqu'à l'usure.", "Chaque modèle roule des mois : +%d de fiabilité sur toute la gamme." % int(q["endurance"]["pousses"]["fiab"])][c.endurance], 15))
	var d := U.vbox(4)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(d)
	var r: Array = Cr.risque(w, c)
	if r[0] == "":
		d.add_child(U.texte("[i]La grande panne de ces années-là est passée. Les essais comptent toujours pour la fiabilité.[/i]", 15))
		return
	var hr := U.hbox(10)
	hr.add_child(U.titre("Risque d'un vice de série", 19))
	var mot := U.titre(r[0], 21, {"faible": S.POSITIF, "moyen": S.OR, "élevé": S.NEGATIF}[r[0]])
	mot.set_meta("risque", r[0])
	hr.add_child(mot)
	d.add_child(hr)
	var ef := Cr.effort(w, c)
	d.add_child(U.ligne("Recherche et essais, sur trois ans", "%d %% de vos moyens" % int(round(100.0 * float(ef["part"]))), S.ENCRE, 16))
	d.add_child(U.ligne("À l'abri à partir de", "%d %%" % int(round(100.0 * float(q["vice"]["effort_sur"]))), S.ENCRE_DOUCE, 16))
	d.add_child(U.texte("[i]Un constructeur sera frappé entre %d et %d, le plus souvent un gros vendeur qui économise. Vos moyens : la recherche, les bénéfices et l'argent qui dort en caisse.[/i]" % [D.START_YEAR + int(Cr.fenetre(w)[0]) / 4, D.START_YEAR + int(Cr.fenetre(w)[1]) / 4], 14))


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	U.vider(liste)
	var c := Jeu.joueur
	var w := Jeu.world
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
	_endurance(w, c)
	liste.add_child(U.separateur())

	# sous-catégories : on choisit à gauche, les programmes de la catégorie s'affichent à droite
	if categorie == "":
		categorie = D.TECH[c.research].kind if c.research else "passif"
		var neufs: Array = Jeu.nouveaux_programmes()
		if not neufs.is_empty():
			categorie = neufs[0].kind
	var corps := U.hbox(20)
	liste.add_child(corps)
	var menu := U.vbox(8)
	menu.custom_minimum_size.x = 330
	menu.add_child(U.label("SOUS-CATÉGORIES", 14, S.ENCRE_DOUCE, 700))
	for cat in CATEGORIES:
		var total := 0
		var acquis := 0
		var possibles := 0
		for t in D.TECHS:
			if t.kind != cat[0] or not _en_vue(t, c, w):
				continue
			total += 1
			if c.techs.has(t.key):
				acquis += 1
			elif t.year <= w.year() + 1 and E.tech_terms(w, c, t.key)[0]:
				possibles += 1
		var b := Button.new()
		b.toggle_mode = true
		b.focus_mode = Control.FOCUS_NONE
		b.button_pressed = cat[0] == categorie
		b.custom_minimum_size = Vector2(330, 128 + 190 * (S.echelle_texte - 1.0))
		b.pressed.connect(func(): categorie = cat[0]; rafraichir())
		var bv := U.vbox(2)
		bv.set_anchors_preset(Control.PRESET_FULL_RECT)
		bv.offset_left = 14
		bv.offset_top = 8
		bv.offset_right = -10
		bv.add_child(U.titre(cat[1], 20))
		if total == 0:
			bv.add_child(U.label("Rien encore en vue", 15, S.ENCRE_DOUCE, 600))
		else:
			bv.add_child(U.label("%d maîtrisée%s sur %d" % [acquis, "s" if acquis > 1 else "", total] + (" · %d possible%s" % [possibles, "s" if possibles > 1 else ""] if possibles > 0 else ""), 15, S.POSITIF if possibles > 0 else S.ENCRE_DOUCE, 600))
		var ch := U.label(cat[2], 14, S.ENCRE_DOUCE)
		ch.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bv.add_child(ch)
		for x in bv.get_children():
			x.mouse_filter = Control.MOUSE_FILTER_IGNORE
		bv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(bv)
		menu.add_child(b)
	corps.add_child(menu)
	var g := U.vbox(12)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for cat in CATEGORIES:
		if cat[0] == categorie:
			g.add_child(U.titre(cat[1], 22, S.BORDEAUX))
			g.add_child(U.texte("[i]%s[/i]" % cat[2], 15))
	var plus_tard := 0
	for t in D.TECHS:
		if t.kind == categorie:
			if _en_vue(t, c, w):
				g.add_child(_carte(t))
			elif w.an_tech(t.key) < 9999:
				plus_tard += 1
	if plus_tard > 0:
		g.add_child(U.texte("[i][color=#6b5d4f]D'autres programmes apparaîtront au fil des années, à mesure que la technique avance.[/color][/i]", 15))
	corps.add_child(g)
	if w.labos_actifs():                    # 0.16a4 : le programme d'abord, les équipes en plus ensuite
		_equipes(c, w)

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
		hh.add_child(Jeu.pastille(p["holder"], 20))
		hh.add_child(U.texte("[b]%s[/b] — %s, depuis %s : %s." % [D.TECH[k].name, p["holder"].name, _date(p["t"]), statut], 16))
		liste.add_child(hh)


## Règles 0.9g : les équipes d'ingénieurs en plus, chacune sur son programme, avec son budget.
func _equipes(c: T.Company, w: T.World) -> void:
	liste.add_child(U.separateur())
	var salaire: float = E.salaire_labo(w)
	var t0 := U.hbox(12)
	t0.add_child(U.titre("Équipes en plus", 19))
	t0.add_child(U.texte("[color=#6b5d4f]Chacune mène un programme de front, avec son budget, et coûte %s de salaires par trimestre, même sans programme.[/color]" % Fmt.money(salaire), 14))
	liste.add_child(t0)
	for i in c.labos.size():
		var l: Dictionary = c.labos[i]
		var p := U.panneau(S.PAPIER_CLAIR, 10)
		var v := U.vbox(6)
		p.add_child(v)
		var h := U.hbox(10)
		h.add_child(U.titre("Équipe %d" % (i + 2), 17))
		var ob := OptionButton.new()
		ob.focus_mode = Control.FOCUS_NONE
		ob.add_item("Sans programme")
		ob.set_item_metadata(0, "")
		for t in D.TECHS:
			if c.techs.has(t.key) or t.year > w.year() + 1 or not E.tech_terms(w, c, t.key)[0]:
				continue
			if c.research == t.key or c.labos.any(func(x): return x != l and x["tech"] == t.key):
				continue
			ob.add_item(t.name)
			ob.set_item_metadata(ob.item_count - 1, t.key)
			if t.key == l["tech"]:
				ob.select(ob.item_count - 1)
		ob.item_selected.connect(func(k): Jeu.commande({"cmd": "lab_set", "index": i, "tech": ob.get_item_metadata(k)}); rafraichir())
		h.add_child(ob)
		h.add_child(U.etire())
		for d in [-10000, 10000, 50000]:
			h.add_child(U.bouton(("+" if d > 0 else "") + Fmt.money_short(d), func(): Jeu.commande({"cmd": "lab_set", "index": i, "budget": maxf(0.0, float(l["budget"]) + d)}, false); rafraichir(), "", 14))
		h.add_child(U.label(Fmt.money(float(l["budget"])) + " / trim.", 16, S.ENCRE, 700))
		h.add_child(U.bouton("Dissoudre", func(): Jeu.commande({"cmd": "lab_fire", "index": i}); rafraichir(), "Ce qu'elle a investi reste acquis.", 14))
		v.add_child(h)
		if l["tech"] != "":
			var tt := E.tech_terms(w, c, l["tech"])
			var fait: float = c.rd_progress.get(l["tech"], 0.0)
			v.add_child(U.jauge(100.0 * fait / maxf(1.0, tt[1]), S.VERT, -1, 520, 12))
			var reste := E.reste_programme(w, c, l["tech"])
			var n := int(ceil(reste / float(l["budget"]))) if float(l["budget"]) > 0 else -1
			v.add_child(U.label("%s investis sur %s · %s" % [Fmt.money(fait), Fmt.money(tt[1]), ("encore %d trimestre(s) à ce rythme" % n) if n > 0 else "aucun budget : à l'arrêt"], 14, S.ENCRE_DOUCE))
		liste.add_child(p)
	if c.labos.size() < int(D.EQUIPES_RD.get("max", 2)):
		var be := U.bouton("Embaucher une équipe d'ingénieurs — %s par trimestre" % Fmt.money(salaire), func(): Jeu.commande({"cmd": "lab_hire"}); rafraichir(), "", 16)
		be.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		liste.add_child(be)


## 0.10a18 : un programme ne se montre qu'à l'approche de son année (au plus deux ans avant), ou s'il est déjà maîtrisé,
## commencé ou breveté : en 1950, on ne voit pas encore ce que le bureau d'études pourra faire en 1959.
const AVANCE_VUE := 2


func _en_vue(t: D.Tech, c: T.Company, w: T.World) -> bool:
	return w.an_tech(t.key) <= w.year() + AVANCE_VUE or c.techs.has(t.key) or c.research == t.key \
			or c.rd_progress.get(t.key, 0.0) > 0.0 or w.patents.has(t.key)


func _date(t: int) -> String:
	return "T%d %d" % [t % 4 + 1, D.START_YEAR + t / 4]


func _carte(t: D.Tech) -> Control:
	var c := Jeu.joueur
	var w := Jeu.world
	var maitrise := c.techs.has(t.key)
	var p := U.panneau(Color("e9f0e6") if maitrise else S.PAPIER_CLAIR, 12)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
		bas.add_child(U.label("Brevet %s : exclusivité en cours" % Fmt.de(tt[2].name), 16, S.NEGATIF, 600))
	else:
		var cout := "Coût : %s" % Fmt.money(tt[1]) + (" (licence %s comprise)" % Fmt.de(tt[2].name) if tt[2] != null else "")
		if fait > 0:
			cout += " — déjà %s investis" % Fmt.money(fait)
		if c.rd_budget > 0 and c.research != t.key:       # 0.16a4 : la durée, au budget d'aujourd'hui
			var nq := int(ceil(maxf(0.0, tt[1] - fait) / c.rd_budget))
			cout += " · environ %d trimestre%s à %s" % [nq, "s" if nq > 1 else "", Fmt.money_short(c.rd_budget)]
		var cl := U.label(cout, 16)
		cl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bas.add_child(cl)
		if c.research == t.key:
			bas.add_child(U.label("En cours", 17, S.OR, 700))
		elif t.year > w.year() + 1:
			bas.add_child(U.label("Le bureau d'études pourra s'y mettre en %d" % (t.year - 1), 16, S.ENCRE_DOUCE))
		elif c.labos.any(func(x): return x["tech"] == t.key):
			bas.add_child(U.label("En cours (équipe %d)" % (c.labos.map(func(x): return x["tech"]).find(t.key) + 2), 17, S.OR, 700))
		else:
			var lancer := func(): Jeu.commande({"cmd": "set_research", "tech": t.key})
			bas.add_child(U.bouton_fort("Lancer ce programme", lancer, S.VERT, 17) if c.research == null else U.bouton("Lancer ce programme", lancer))
			for i in c.labos.size():                 # règles 0.9g : ou le confier à une équipe en plus
				if c.labos[i]["tech"] == "":
					bas.add_child(U.bouton("Équipe %d" % (i + 2), func(): Jeu.commande({"cmd": "lab_set", "index": i, "tech": t.key}); rafraichir(), "Confier ce programme à l'équipe %d" % (i + 2), 15))
	v.add_child(bas)
	# décision permanente : acheter le savoir-faire tout de suite, au double de ce qui reste à financer
	if not maitrise and tt[0] and w.offres_actives():
		var achat := O.permanente(w, c, "transfert", t.key)
		var occ: Dictionary = Jeu.occasion("transfert", t.key)
		if not achat.is_empty() or not occ.is_empty():
			var ha := U.hbox(8)
			var la := U.texte("[color=#6b5d4f]Ou l'acquérir tout de suite auprès d'un constructeur étranger%s.[/color]" % (", avec le brevet si vous êtes le premier" if not w.patents.has(t.key) else ""), 14)
			la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			ha.add_child(la)
			if not occ.is_empty():
				ha.add_child(U.bouton_fort("Occasion : %s — étudier" % Fmt.money(occ["prix"]), func(): get_tree().call_group("principal", "_fenetre_offre", occ), S.VERT, 15))
			if not achat.is_empty():
				var ba := U.bouton("Acheter le savoir-faire — %s" % Fmt.money(achat["prix"]), func(): Jeu.decider("transfert", t.key),
						"Deux fois ce qui reste à financer. %s propose parfois le programme en cours à une fois et demie." % P.nom("ingenieur"), 15)
				ba.disabled = not O.chiffres(w, c, achat).get("possible", false)
				ha.add_child(ba)
			v.add_child(ha)
	if not maitrise:
		for x in Jeu.rivaux():
			if not x.bankrupt and x.techs.has(t.key):
				v.add_child(U.label("%s la maîtrise déjà." % x.name, 15, Jeu.encre(x), 600))
	return p
