# Espace 2 — Conception automobile : carrosserie, moteur, finition, options et prix,
# avec la fiche technique et les prévisions de vente calculées par le moteur.
extends HBoxContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const P = preload("res://jeu/personnages.gd")
const Fmt = preload("res://moteur/fmt.gd")

const NOMS := {"citadine": "Junior", "berline": "Berline", "break": "Familiale", "coupe": "Grand Sport", "utilitaire": "Fourgonnette"}
const NOTES := [["eco", "Économie"], ["fiab", "Fiabilité"], ["confort", "Confort"], ["perf", "Performances"], ["prestige", "Prestige"], ["utilite", "Utilité"]]

var body := "berline"
var engine := "4m"
var finish := "std"
var options: Array = []
var prix := 6500.0
var nom := ""
var premiere := false
var ligne := "a"                 # ligne de carrosserie (Jeu.LIGNES) : habillage, sans effet sur les notes
var _nom_touche := false

var gauche: VBoxContainer
var centre: VBoxContainer
var droite: VBoxContainer
var champ_nom: LineEdit
var champ_prix: LineEdit


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	var pg := _colonne(440, S.PAPIER_FONCE)
	gauche = U.vbox(8)
	pg.add_child(U.defilant(gauche))
	add_child(pg)
	var pc := _colonne(0, S.PAPIER_CLAIR)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	centre = U.vbox(8)
	pc.add_child(U.defilant(centre))
	add_child(pc)
	var pd := _colonne(430, S.PAPIER)
	droite = U.vbox(8)
	pd.add_child(U.defilant(droite))
	add_child(pd)
	Jeu.change.connect(func(): if visible: rafraichir())
	nom = NOMS[body]


func _colonne(largeur: float, fond: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(fond, S.BORD, 0, 0, 18))
	p.custom_minimum_size.x = largeur
	return p


## Mode fondation : la première voiture sort tout de suite ; on part de la suggestion de l'étude gratuite.
func premiere_voiture() -> void:
	premiere = true
	var best = null
	for r in Jeu.etude:
		if best == null or (r["gain_here"] if r["gain_here"] != null else -INF) > (best["gain_here"] if best["gain_here"] != null else -INF):
			best = r
	if best:
		_appliquer_etude(best)
	rafraichir()


func _appliquer_etude(r: Dictionary) -> void:
	body = r["body"]
	engine = r["engine"]
	finish = r["finish"]
	options = r["options"].duplicate()
	prix = r["price"]
	if not _nom_touche:
		nom = NOMS[body]


## 0.10a21 (audit 0.10a20) : un réglage du brouillon met le temps en pause (le joueur reprend quand il veut).
func _modifie() -> void:
	var p := get_tree().get_first_node_in_group("principal") if is_inside_tree() else null
	if p != null and p.has_method("pause_reglage"):
		p.pause_reglage()
	rafraichir()


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	_valider_choix()
	var spec := _spec()
	_gauche()
	_centre(spec)
	_droite(spec)


func _spec() -> T.Spec:
	return E.make_spec(body, engine, finish, D.ordered_options(options), Jeu.joueur.passive_techs(), ligne if Jeu.world.lignes_actives() else "")


## Ce que la ligne change, en clair (règles 0.9g) : « Utilité +5 · Prestige −5 · Main-d'œuvre −5 % ».
static func effets_ligne(l: String) -> String:
	var e: Dictionary = D.LIGNES.get(l, {})
	var out := []
	for k in [["utilite", "Utilité"], ["confort", "Confort"], ["prestige", "Prestige"]]:
		var v := int(e.get(k[0], 0))
		if v != 0:
			out.append("%s %s%d" % [k[1], "+" if v > 0 else "−", absi(v)])
	var cda := float(e.get("cda", 1.0))
	if cda < 0.999:
		out.append("Cx −%d %%" % int(round(100 * (1.0 - cda))))
	var mo := float(e.get("labor", 1.0))
	if absf(mo - 1.0) > 0.001:
		out.append("main-d'œuvre %s%d %%" % ["+" if mo > 1 else "−", int(round(100 * absf(mo - 1.0)))])
	return " · ".join(out)


func _valider_choix() -> void:
	var w := Jeu.world
	var b: D.Body = D.BODIES[body]
	if not b.engines.has(engine) or D.ENGINES[engine].year > w.year():
		for e in b.engines:
			if D.ENGINES[e].year <= w.year():
				engine = e
				break
	var dispo := Jeu.joueur.options_available()
	options = options.filter(func(o): return dispo.has(o))


# ----------------------------------------------------------------------------- colonne de gauche : les choix
func _gauche() -> void:
	U.vider(gauche)
	var w := Jeu.world
	gauche.add_child(U.titre("Votre première voiture" if premiere else "Nouveau modèle", 24, S.BORDEAUX))
	if premiere:
		gauche.add_child(U.texte("Elle sort [b]dès ce trimestre[/b], sans délai d'étude. Le réglage proposé vient de l'étude de marché offerte à la fondation.", 15))
	gauche.add_child(U.titre("Carrosserie", 18))
	var g := U.grille(3)
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	for k in D.BODIES:
		var bt := Button.new()
		bt.toggle_mode = true
		bt.button_pressed = k == body
		bt.focus_mode = Control.FOCUS_NONE
		bt.custom_minimum_size = Vector2(128, 96)
		bt.tooltip_text = _resume_carrosserie(k)
		var v := U.vbox(0)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var img := U.image("res://assets/catalogue/%s.png" % k, Vector2(120, 64))
		img.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(img)
		var l := U.label(D.BODIES[k].name, 15, S.ENCRE, 600)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		bt.add_child(v)
		bt.pressed.connect(func():
			body = k
			if not _nom_touche:
				nom = NOMS[k]
			_modifie())
		g.add_child(bt)
	gauche.add_child(g)

	# deux lignes par type de voiture : la silhouette qu'on verra dans les rues, à la couleur de la marque
	gauche.add_child(U.titre("Ligne", 18))
	if Jeu.world.lignes_actives():
		gauche.add_child(P.parole("styliste", "« La ligne Moderne est logeable et pratique : les familles et les artisans l'aiment. La ligne Élégance, deux tons et pavillon ivoire, flatte la clientèle aisée mais demande un peu plus de main-d'œuvre. »", 14, 52))
	var hl := U.hbox(6)
	for l in Jeu.LIGNES:
		var bl := Button.new()
		bl.toggle_mode = true
		bl.button_pressed = l[0] == ligne
		bl.focus_mode = Control.FOCUS_NONE
		bl.custom_minimum_size = Vector2(195, 172 if Jeu.world.lignes_actives() else 128)
		var compte: bool = Jeu.world.lignes_actives()
		bl.tooltip_text = l[2] + (" " + effets_ligne(l[0]) + "." if compte else " Affaire de goût : les notes de la voiture ne changent pas.")
		var vl := U.vbox(0)
		vl.set_anchors_preset(Control.PRESET_FULL_RECT)
		vl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var il := Jeu.image_voiture(Jeu.joueur, body, Vector2(180, 98), null, l[0])
		il.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vl.add_child(il)
		var ll := U.label(l[1], 15, S.ENCRE, 600)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ll.mouse_filter = Control.MOUSE_FILTER_IGNORE
		vl.add_child(ll)
		if compte:
			var el := U.label(effets_ligne(l[0]), 12, S.ENCRE_DOUCE, 500)
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			el.custom_minimum_size.x = 185
			el.mouse_filter = Control.MOUSE_FILTER_IGNORE
			vl.add_child(el)
		bl.add_child(vl)
		bl.pressed.connect(func(): ligne = l[0]; _modifie())
		hl.add_child(bl)
	gauche.add_child(hl)

	gauche.add_child(U.titre("Moteur", 18))
	for k in D.ENGINES:
		var e: D.EngineDef = D.ENGINES[k]
		var cb := CheckBox.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.text = "%s — %d ch" % [e.name, int(round(e.power * 1.36))]
		cb.button_pressed = k == engine
		var tient: bool = D.BODIES[body].engines.has(k)
		var dispo := e.year <= w.year()
		cb.disabled = not (tient and dispo)
		if not tient:
			cb.tooltip_text = "Ne tient pas sous le capot de cette carrosserie."
			cb.text += "  (trop gros)" if e.power > 40 else "  (inadapté)"
		elif not dispo:
			cb.text += "  (en %d)" % e.year
		else:
			cb.tooltip_text = "Fiabilité %d, coût %s" % [int(e.fiab), Fmt.money(e.cost)]
		cb.pressed.connect(func(): engine = k; _modifie())
		gauche.add_child(cb)

	gauche.add_child(U.titre("Finition", 18))
	for k in D.FINISHES:
		var f: D.Finish = D.FINISHES[k]
		var cb := CheckBox.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.text = "%s — %s" % [f.name, Fmt.money(f.cost)]
		cb.button_pressed = k == finish
		cb.pressed.connect(func(): finish = k; _modifie())
		gauche.add_child(cb)

	gauche.add_child(U.titre("Options", 18))
	var dispo_opt := Jeu.joueur.options_available()
	if dispo_opt.is_empty():
		gauche.add_child(U.texte("[i]Aucune option maîtrisée. La recherche ouvre la suspension indépendante, les freins à disque, l'injection et la sécurité passive.[/i]", 15))
	for o in dispo_opt:
		var cb := CheckBox.new()
		cb.focus_mode = Control.FOCUS_NONE
		cb.text = "%s (+%s)" % [D.TECH[o].name, Fmt.money(D.OPTION_COST[o])]
		cb.button_pressed = options.has(o)
		cb.tooltip_text = Fmt.local(D.TECH[o].desc)
		cb.toggled.connect(func(on):
			if on and not options.has(o):
				options.append(o)
			elif not on:
				options.erase(o)
			_modifie())
		gauche.add_child(cb)


func _resume_carrosserie(k: String) -> String:
	var b: D.Body = D.BODIES[k]
	var exig := []
	for a in D.SEGMENT_EXPECT[k]:
		exig.append("%s %d" % [D.ATTR_LABEL[a].to_lower(), int(E.segment_expected(k, a, Jeu.world.t))])
	return "%s : %d kg à vide, confort %d, utilité %d, prestige %d.\nLes acheteurs attendent : %s." % [b.name, int(b.mass), int(b.confort), int(b.utilite), int(b.prestige), ", ".join(exig)]


# ----------------------------------------------------------------------------- centre : la voiture et sa fiche
func _centre(spec: T.Spec) -> void:
	U.vider(centre)
	var w := Jeu.world
	var h := U.hbox(10)
	champ_nom = LineEdit.new()
	champ_nom.text = nom
	champ_nom.add_theme_font_override("font", S.police("Bitter", 700))
	champ_nom.add_theme_font_size_override("font_size", 26)
	champ_nom.custom_minimum_size.x = 380
	champ_nom.max_length = 28
	champ_nom.text_changed.connect(func(s): nom = s; _nom_touche = true)
	h.add_child(champ_nom)
	h.add_child(U.label(spec.label(), 16, S.ENCRE_DOUCE))
	centre.add_child(h)
	var chemin_3d := "res://assets/voitures3d/%s_%s.png" % [Jeu.serie_ligne(ligne), body]
	if ResourceLoader.exists(chemin_3d):
		# 0.10 : rendu 3D de la carrosserie ; 0.10a18 : vue fixe de trois quarts avant (la rotation, à 16 positions,
		# saccadait et n'était pas belle)
		var tour := _Tourniquet.new()
		tour.texture = load(chemin_3d)
		tour.material = Jeu.materiau_peinture(chemin_3d.replace("voitures3d", "voitures"))
		tour.custom_minimum_size = Vector2(0, 330)
		tour.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		centre.add_child(tour)
	else:
		var img := Jeu.image_voiture(Jeu.joueur, body, Vector2(0, 330), null, ligne)
		img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		centre.add_child(img)

	var fiche := U.hbox(30)
	var a := U.vbox(4)
	a.custom_minimum_size.x = 300
	a.add_child(U.titre("Fiche technique", 18))
	a.add_child(U.ligne("Puissance", "%d ch" % int(round(spec.power * 1.36))))
	a.add_child(U.ligne("Masse", "%d kg" % int(round(spec.mass))))
	a.add_child(U.ligne("Vitesse maximale", "%d km/h" % int(round(spec.vmax))))
	a.add_child(U.ligne("0 à 100 km/h", ("%d s" % int(round(spec.t0100))) if is_finite(spec.t0100) else "n'y arrive pas"))
	a.add_child(U.ligne("Consommation", "%s L/100 km" % Fmt.fr(spec.conso, 1)))
	fiche.add_child(a)
	var b := U.vbox(5)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(U.titre("Ce qu'en penseront les acheteurs", 18))
	var sc := E.scores(spec, Jeu.joueur, w, 8)
	var exig: Dictionary = D.SEGMENT_EXPECT[body]
	for n in NOTES:
		var hh := U.hbox(8)
		var l := U.label(n[1], 16, S.ENCRE_DOUCE)
		l.custom_minimum_size.x = 112
		hh.add_child(l)
		var rep := -1.0
		if exig.has(n[0]):
			rep = E.segment_expected(body, n[0], w.t)
		elif n[0] == "confort" or n[0] == "perf":
			rep = E.expected(n[0], w.t)
		if rep < 1.0:
			rep = -1.0
		var v: float = sc[n[0]]
		var col := S.VERT if (rep < 0 or v >= rep) else S.NEGATIF
		hh.add_child(U.jauge(v, col, rep, 260, 12))
		hh.add_child(U.label(str(int(round(v))), 16, S.ENCRE, 600))
		b.add_child(hh)
	var gaps := E.segment_gaps(spec, Jeu.joueur, w)
	if gaps.is_empty():
		b.add_child(U.texte("[color=#2f6b3a]Elle répond aux exigences de sa catégorie.[/color]", 15))
	else:
		var t := []
		for gp in gaps:
			t.append("%s %d au lieu de %d" % [D.ATTR_LABEL[gp[0]].to_lower(), int(gp[1]), int(ceil(gp[2]))])
		b.add_child(U.texte("[color=#a33a2a]En dessous des attentes de la catégorie : %s. Les ventes en pâtiront.[/color]" % ", ".join(t), 15))
	b.add_child(U.texte("[i]Le trait rouge marque ce que les acheteurs attendent cette année.[/i]", 14))
	fiche.add_child(b)
	centre.add_child(fiche)

	var en_face := false
	for r in Jeu.rivaux():
		if r.bankrupt:
			continue
		var leur := Jeu.modele_actif_par_carrosserie(r, body)
		if leur:
			en_face = true
			var sr := E.scores(leur.spec, r, w, leur.q_mature)
			centre.add_child(U.texte(("[b]Face à elle : %s[/b] %s, %s — %d ch, %d km/h, %s L/100 km, confort %d, fiabilité %d.")
					% [leur.name, Jeu.de(r.name), Fmt.money(leur.price), int(round(leur.spec.power * 1.36)), int(round(leur.spec.vmax)),
					Fmt.fr(leur.spec.conso, 1), int(sr["confort"]), int(sr["fiab"])], 16))
	if not en_face:
		centre.add_child(U.texte("[b]Aucun concurrent n'a de %s au catalogue.[/b] Le segment est libre." % D.BODIES[body].name.to_lower(), 16))


# ----------------------------------------------------------------------------- droite : le projet et ses chiffres
func _droite(spec: T.Spec) -> void:
	U.vider(droite)
	var w := Jeu.world
	var c := Jeu.joueur
	droite.add_child(U.titre("Le projet", 24, S.BORDEAUX))
	droite.add_child(U.titre("Prix de vente", 18))
	var h := U.hbox(4)
	for d in [-500, -100]:
		h.add_child(U.bouton(("%d" % d), func(): prix = maxf(100, prix + d); _modifie()))
	champ_prix = LineEdit.new()
	champ_prix.text = Fmt.entier(prix)
	champ_prix.alignment = HORIZONTAL_ALIGNMENT_CENTER
	champ_prix.custom_minimum_size.x = 110
	champ_prix.add_theme_font_size_override("font_size", 20)
	champ_prix.text_submitted.connect(func(s):
		var v: float = String(s).replace(" ", "").replace("€", "").replace(Fmt.symbole, "").to_float()
		if v >= 100:
			prix = v
		_modifie())
	h.add_child(champ_prix)
	for d in [100, 500]:
		h.add_child(U.bouton(("+%d" % d), func(): prix = minf(1000000, prix + d); _modifie()))
	droite.add_child(h)
	droite.add_child(U.bouton("Proposer le prix le plus rentable", func(): prix = _meilleur_prix(spec); _modifie(),
			"Cherche le prix qui maximise la marge totale du trimestre, d'après le modèle de marché."))

	var cout := E.unit_cost(spec, c, w)
	var garantie := E.warranty_cost(spec, c)
	var marge := prix * (1 - D.SALES_RATE) - cout - garantie
	var remplace = E.replaced_by(c, body)
	var exclude := [remplace] if remplace != null else []
	var base: Array = E.forecast(w, c)
	var avec: Array = E.forecast(w, c, null, null, [[spec, prix]], exclude)
	var unites: float = avec[0].get("x0", 0.0)
	var gain: float = avec[1] - base[1]
	var dev := spec.dev_cost(w.t)
	droite.add_child(U.separateur())
	droite.add_child(U.ligne("Coût de revient", Fmt.money(cout)))
	droite.add_child(U.ligne("Frais de vente et garantie", Fmt.money(prix * D.SALES_RATE + garantie)))
	droite.add_child(U.ligne("Marge par voiture", Fmt.money(marge), S.POSITIF if marge > 0 else S.NEGATIF))
	var debut: Array = E.forecast(w, c, null, null, [[spec, prix]], exclude, 0)
	droite.add_child(U.ligne("Ventes prévues, une fois rodée", "%d par trimestre" % int(round(unites))))
	droite.add_child(U.ligne("Au premier trimestre (défauts de jeunesse)", "%d" % int(round(debut[0].get("x0", 0.0))), S.ENCRE_DOUCE))
	var top := []
	var parts: Dictionary = avec[2].get("x0", {})
	var ds := D.DISTRICTS.duplicate()
	ds.sort_custom(func(a, b): return parts.get(a.key, 0.0) * a.buyers(w.t) > parts.get(b.key, 0.0) * b.buyers(w.t))
	for d in ds.slice(0, 3):
		if parts.get(d.key, 0.0) > 0:
			top.append("%s (%d)" % [d.name, int(round(parts[d.key] * d.buyers(w.t) * w.demand))])
	if not top.is_empty():
		droite.add_child(U.texte("[color=#6b5d4f]Surtout dans les quartiers :[/color] " + ", ".join(top), 15))
	if unites > 0 and c.capacity > 0:
		var deja := 0.0
		for m in c.active_models():
			if m != remplace:
				deja += base[0].get(m, 0.0)
		if (deja + unites) * 1.1 > c.capacity:
			droite.add_child(U.texte("[color=#a33a2a]Votre usine (%d par trimestre) sera trop petite pour toute la gamme.[/color]" % c.capacity, 15))
	droite.add_child(U.separateur())
	droite.add_child(U.ligne("Coût de développement", Fmt.money(dev)))
	droite.add_child(U.ligne("Délai", "immédiat" if premiere else "%d trimestres" % D.DEV_QUARTERS))
	if premiere:
		# 0.10a21 (audit 0.10a20) : la marge d'une voiture n'est pas le résultat de l'entreprise ; trois lignes fixes
		# pour le premier trimestre, au prix indiqué et dans la limite de l'usine
		var ventes1: float = minf(debut[0].get("x0", 0.0), float(c.capacity))
		var fixes: float = E.fixed_charges(w, c) + minf(dev, dev / D.DEV_AMORT_Q)
		var net1: float = ventes1 * marge - fixes
		droite.add_child(U.ligne("Ventes au lancement / usine", "%d / %d" % [int(round(ventes1)), c.capacity]))
		droite.add_child(U.ligne("Frais fixes de l'entreprise", "%s / trim." % Fmt.money(fixes), S.ENCRE_DOUCE))
		droite.add_child(U.ligne("Résultat de l'entreprise au 1er trimestre", "environ %s" % Fmt.money(net1), S.POSITIF if net1 >= 0 else S.NEGATIF))
		droite.add_child(U.ligne("Trésorerie après lancement", Fmt.money(c.cash - dev)))
		if net1 < 0 and marge > 0:
			droite.add_child(U.texte("[color=#6b5d4f]Les frais fixes (usine, bureaux, concessions, publicité, recherche) dépassent la marge des premières ventes : il faut environ [b]%d voitures par trimestre[/b] pour équilibrer les comptes.[/color]" % int(ceil(fixes / marge)), 14))
	if not premiere:
		droite.add_child(U.ligne("Marge supplémentaire", "%s / trim." % Fmt.money(gain), S.POSITIF if gain > 0 else S.NEGATIF))
		if gain > 0:
			droite.add_child(U.ligne("Développement remboursé en", "%d trimestres" % int(ceil(dev / gain))))
	if remplace != null:
		droite.add_child(U.texte("[color=#8c2f2f]Remplacera la [b]%s[/b] à son lancement[/color] (une voiture par carrosserie, %d au plus)." % [remplace.name, D.MAX_MODELS], 15))
		# une commande de flotte en cours sur cette carrosserie sera reprise par la nouvelle voiture, au prix convenu
		for k in c.contrats:
			if k["body"] == body and int(k["fin_t"]) >= w.t + D.DEV_QUARTERS:
				var cout_n: float = E.unit_cost(spec, c, w, 0)
				droite.add_child(U.texte("[color=#a33a2a]Commande de flotte en cours pour %s : cette voiture en livrera la fin au prix convenu de %s pièce, pour un coût de revient d'environ %s.[/color]" % [
						k["client"], Fmt.money(k["prix"]), Fmt.money(cout_n)], 15))
	droite.add_child(U.texte("[i]Prévisions au prix indiqué, face aux gammes actuelles de vos concurrents ; la marge supplémentaire est celle d'une voiture rodée. Elles ne tiennent pas compte de la taille de l'usine.[/i]", 14))

	var etude := _ligne_etude()
	if not etude.is_empty():
		droite.add_child(U.separateur())
		var e: Dictionary = etude
		var reseau := "avec vos concessions d'alors" if e.get("reseau", "local") == "local" else "pour des concessions dans tous les quartiers"
		var gain_etude = e["gain_here"] if e.get("reseau", "local") == "local" else e.get("gain_everywhere")
		droite.add_child(U.texte("[b]L'étude de marché (%s)[/b] conseille pour ce segment, %s : %s, %s, %s%s." % [Jeu.etude_date, reseau,
				D.ENGINES[e["engine"]].name, D.FINISHES[e["finish"]].name.to_lower(), Fmt.money(e["price"]),
				(" (marge du modèle une fois rodé : %s par trimestre, avant les frais fixes de l'entreprise)" % Fmt.money(gain_etude)) if gain_etude != null else ""], 15))
		if e.has("concessions") and e["concessions"] != E.dealer_keys(c):
			droite.add_child(U.texte("[color=#a33a2a]Vos concessions ont changé depuis cette étude : ses chiffres ne sont plus à jour. Les prévisions ci-dessus, elles, le sont.[/color]", 14))
		droite.add_child(U.bouton("Appliquer ce réglage", func(): _appliquer_etude(e); _modifie()))

	droite.add_child(U.espace(8))
	var financement := C.financing(c)
	var en_cours := not c.in_dev().is_empty()
	var txt := ("Lancer la production — %s" if premiere else "Lancer l'étude — %s") % Fmt.money(dev)
	var bt := U.bouton_fort(txt, _lancer, S.VERT, 19)
	bt.custom_minimum_size.y = 52
	if en_cours and not premiere:
		bt.disabled = true
		droite.add_child(U.texte("[color=#a33a2a]Un modèle est déjà à l'étude : un seul à la fois.[/color]", 15))
	elif dev > financement:
		bt.disabled = true
		droite.add_child(U.texte("[color=#a33a2a]Financement insuffisant (trésorerie et crédit : %s).[/color]" % Fmt.money(financement), 15))
	droite.add_child(bt)


func _ligne_etude() -> Dictionary:
	for r in Jeu.etude:
		if r["body"] == body:
			return r
	return {}


func _meilleur_prix(spec: T.Spec) -> float:
	var remplace = E.replaced_by(Jeu.joueur, body)
	return E.best_price(Jeu.world, Jeu.joueur, spec, null, [remplace] if remplace != null else [], prix)[0]


func _lancer() -> void:
	var r := Jeu.commande({"cmd": "design_model", "name": nom.strip_edges() if nom.strip_edges() != "" else NOMS[body],
			"body": body, "engine": engine, "finish": finish, "price": prix, "options": D.ordered_options(options),
			"immediate": premiere}.merged({"ligne": ligne} if Jeu.world.lignes_actives() else {}))
	if r["ok"]:
		var m: T.Model = Jeu.joueur.models[int(r["model"])]
		Jeu.lignes[m.base_name if m.base_name != "" else m.name] = ligne
		Jeu.change.emit()
	if r["ok"] and premiere:
		premiere = false
		get_tree().call_group("principal", "debut_partie")


## Une des 16 vues de la planche 3D (4 × 4), fixe depuis la 0.10a18 (elle tournait seule et au doigt).
class _Tourniquet extends Control:
	var texture: Texture2D
	var vue := 6                      # trois quarts avant, vers le bas à gauche, comme le catalogue

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		if texture == null:
			return
		var cote := texture.get_width() / 4.0
		var marge := cote * 0.22                       # la voiture occupe le milieu de chaque case
		var src := Rect2((vue % 4) * cote + marge, (vue / 4) * cote + marge, cote - 2 * marge, cote - 2 * marge)
		var h := size.y
		var dst := Rect2((size.x - h) / 2.0, 0, h, h)
		draw_texture_rect_region(texture, dst, src)
