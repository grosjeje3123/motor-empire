# Espace 2 — Conception automobile : carrosserie, moteur, finition, options et prix,
# avec la fiche technique et les prévisions de vente calculées par le moteur.
extends HBoxContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Cr = preload("res://moteur/crises.gd")
const Dc = preload("res://moteur/declin.gd")
const E = preload("res://moteur/moteur.gd")
const C = preload("res://moteur/commandes.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const P = preload("res://jeu/personnages.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Projets = preload("res://jeu/projets.gd")

const NOMS := {"citadine": "Junior", "berline": "Berline", "break": "Familiale", "coupe": "Grand Sport", "utilitaire": "Fourgonnette"}
const GENERATIONS := ["I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"]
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
var releve := ""                   # 0.18a5 : la voiture que le joueur a demandé de remplacer (« L'avenir de la gamme », « Gamme »)

## 0.16a5 : la première voiture se fait en deux temps. D'abord un projet, parmi deux fiches chiffrées ou « autre chose » ;
## ensuite seulement le dessin, avec toute la place. Le joueur peut revenir aux projets tant que la partie n'a pas commencé.
var dessine := false              # première voiture : le projet est choisi, on dessine
var etape_projets: PanelContainer
var zones: Array = []             # les deux colonnes du dessin

## 0.10a22 (audit 0.10a20) : deux zones. À gauche, fixes : la voiture, son prix, les conséquences et le lancement.
## À droite, un seul panneau défile : les choix (lignes entières à toucher), puis la fiche et l'étude.
const LARGEUR_FIXE := 940.0
const SECTIONS := [["carrosserie", "Carrosserie"], ["ligne", "Ligne"], ["moteur", "Moteur"], ["finition", "Finition"], ["options", "Options"], ["essais", "Essais"], ["fiche", "Fiche et étude"]]

var choix: VBoxContainer          # à droite : ce qui défile
var defile: ScrollContainer
var voiture: VBoxContainer        # à gauche : l'image
var consequences: VBoxContainer
var pied: VBoxContainer           # le bouton de lancement, toujours visible
var bandeau: HBoxContainer        # 0.18a5 : « Nouvelle génération : remplacera la Junior »
var champ_nom: LineEdit
var champ_prix: LineEdit
var etiquette: Label
var reperes := {}                 # section -> son titre, pour y aller d'un geste
var _saisie: Timer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	var pf := _colonne(LARGEUR_FIXE, S.PAPIER_CLAIR)
	var v := U.vbox(9)
	pf.add_child(v)
	add_child(pf)
	var h := U.hbox(12)
	champ_nom = LineEdit.new()
	champ_nom.add_theme_font_override("font", S.police("Bitter", 700))
	champ_nom.add_theme_font_size_override("font_size", 26)
	champ_nom.custom_minimum_size = Vector2(380, 62)
	champ_nom.max_length = 28
	champ_nom.text_changed.connect(func(t): nom = t; _nom_touche = true; _pause())
	h.add_child(champ_nom)
	etiquette = U.label("", 17, S.ENCRE_DOUCE)
	etiquette.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etiquette.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(etiquette)
	v.add_child(h)
	var pb := PanelContainer.new()
	pb.add_theme_stylebox_override("panel", S.boite(Color("f3e2cf"), S.BORDEAUX, 1, 4, 9))
	pb.visible = false
	bandeau = U.hbox(10)
	pb.add_child(bandeau)
	v.add_child(pb)
	voiture = U.vbox(0)
	voiture.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(voiture)
	v.add_child(_rang_prix())
	consequences = U.vbox(7)
	v.add_child(consequences)
	pied = U.vbox(6)
	v.add_child(pied)

	var pd := _colonne(0, S.PAPIER_FONCE)
	pd.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var vd := U.vbox(10)
	pd.add_child(vd)
	var hs := U.hbox(6)
	for x in SECTIONS:
		var bs := U.bouton(x[1], aller_a.bind(x[0]), "", 16)
		bs.custom_minimum_size.y = 62
		bs.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hs.add_child(bs)
	vd.add_child(hs)
	choix = U.vbox(8)
	var mc := MarginContainer.new()       # la barre de défilement ne touche pas les lignes
	mc.add_theme_constant_override("margin_right", 14)
	choix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mc.add_child(choix)
	defile = U.defilant(mc)
	defile.scroll_deadzone = 14          # un doigt qui tremble touche ; un doigt qui glisse fait défiler
	vd.add_child(defile)
	add_child(pd)
	zones = [pf, pd]
	etape_projets = _colonne(0, S.PAPIER_CLAIR)
	etape_projets.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	etape_projets.visible = false
	add_child(etape_projets)
	_saisie = Timer.new()                # prix tapé au clavier : les prévisions suivent dès qu'on s'arrête d'écrire
	_saisie.one_shot = true
	_saisie.wait_time = 0.5
	_saisie.timeout.connect(func(): _pause(); _consequences(_spec()))
	add_child(_saisie)
	Jeu.change.connect(func(): if visible: rafraichir())
	nom = NOMS[body]


func _rang_prix() -> Control:
	var h := U.hbox(6)
	h.add_child(U.titre("Prix", 20))
	for d in [-500, -100]:
		h.add_child(_bouton_prix(d))
	champ_prix = LineEdit.new()
	champ_prix.alignment = HORIZONTAL_ALIGNMENT_CENTER
	champ_prix.custom_minimum_size = Vector2(130, 60)
	champ_prix.virtual_keyboard_type = LineEdit.KEYBOARD_TYPE_NUMBER
	champ_prix.add_theme_font_size_override("font_size", 24)
	champ_prix.text_changed.connect(func(t):
		var x := _lire_prix(t)
		if x >= 100:
			prix = x
			_saisie.start())
	champ_prix.text_submitted.connect(func(_t): champ_prix.release_focus(); _modifie())
	h.add_child(champ_prix)
	for d in [100, 500]:
		h.add_child(_bouton_prix(d))
	var bm := U.bouton("Prix le plus rentable", func(): prix = _meilleur_prix(_spec()); _modifie(),
			"Cherche le prix qui maximise la marge totale du trimestre, d'après le modèle de marché.", 17)
	bm.custom_minimum_size.y = 60
	bm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(bm)
	return h


func _bouton_prix(d: int) -> Button:
	var b := U.bouton(("+%d" if d > 0 else "%d") % d, func(): prix = clampf(prix + d, 100, 1000000); _modifie(), "", 18)
	b.custom_minimum_size = Vector2(82, 60)
	return b


static func _lire_prix(t: String) -> float:
	var chiffres := ""
	for ch in t:
		if ch >= "0" and ch <= "9":
			chiffres += ch
	return minf(1000000.0, chiffres.to_float())


## Amène une section du panneau de droite en haut de la vue.
func aller_a(cle: String) -> void:
	var n: Control = reperes.get(cle)
	if n != null and is_instance_valid(n):
		create_tween().tween_property(defile, "scroll_vertical", int(n.position.y), 0.2)


func _colonne(largeur: float, fond: Color) -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(fond, S.BORD, 0, 0, 18))
	p.custom_minimum_size.x = largeur
	return p


## Mode fondation : la première voiture sort tout de suite ; on part de la suggestion de l'étude gratuite.
func premiere_voiture() -> void:
	premiere = true
	dessine = false
	projets = projets_depart()
	if not projets.is_empty():
		_appliquer_etude(projets[0]["ligne"])
	else:
		var best = null
		for r in Jeu.etude:
			if best == null or (r["gain_here"] if r["gain_here"] != null else -INF) > (best["gain_here"] if best["gain_here"] != null else -INF):
				best = r
		if best:
			_appliquer_etude(best)
	rafraichir()


## 0.10a24 (audits) : deux projets de départ, pour que le premier choix soit celui du joueur. Le premier est le plus
## rentable une fois rodé, usine conseillée comprise. Le second est la meilleure autre carrosserie qui fait mieux que
## lui sur un point au moins — plus de clients, ou moins d'argent engagé — et jamais une fausse alternative : s'il
## n'y en a pas, un seul projet est proposé. Chaque projet : {"ligne" (de l'étude), "plan" (usine conseillée), "mot"}.
var projets: Array = []

func projets_depart() -> Array:
	return Projets.projets_depart(Jeu.world, Jeu.joueur, Jeu.etude, ligne)


## 0.16a5 : ouvre le bureau d'études sur un projet déjà chiffré (la percée).
func preparer(spec: T.Spec, au_prix: float) -> void:
	body = spec.body
	engine = spec.engine
	finish = spec.finish
	options = spec.options.duplicate()
	ligne = spec.ligne if spec.ligne != "" else ligne
	prix = au_prix
	releve = ""
	_nom_touche = false
	nom = _nom_libre(NOMS[body])
	_modifie()


## 0.18a5 (audit 0.18a4) : « Dessiner sa remplaçante » ouvre le bureau d'études sur la voiture à remplacer, telle qu'elle est :
## carrosserie, moteur, finition, équipements, ligne et prix. Elle prend le nom de la génération suivante. Tout peut changer.
func remplacer(m: T.Model) -> void:
	body = m.spec.body
	engine = m.spec.engine
	finish = m.spec.finish
	options = m.spec.options.duplicate()
	ligne = m.spec.ligne if m.spec.ligne != "" else String(Jeu.lignes.get(m.base_name if m.base_name != "" else m.name, ligne))
	prix = m.price
	releve = m.name
	_nom_touche = false
	nom = _nom_du_projet()
	_modifie()


## Le nom proposé : celui de la carrosserie, ou la génération suivante de la voiture à remplacer (« Junior » → « Junior II »).
func _nom_du_projet() -> String:
	var m = _a_remplacer()
	if m == null:
		return _nom_libre(NOMS[body])
	var mots: PackedStringArray = String(m.base_name if m.base_name != "" else m.name).split(" ")
	var rang := 1
	if mots.size() > 1 and GENERATIONS.has(mots[-1]):
		rang = GENERATIONS.find(mots[-1]) + 1
		mots.remove_at(mots.size() - 1)
	elif not String(mots[-1]).is_valid_int():
		rang = maxi(1, m.generation)            # restylée, la Junior s'appelle déjà « Junior II »
	var base := " ".join(mots)
	var pris: Array = Jeu.joueur.models.map(func(x): return x.name) + Jeu.joueur.models.map(func(x): return x.base_name)
	for k in range(rang, GENERATIONS.size()):
		if not pris.has("%s %s" % [base, GENERATIONS[k]]):
			return "%s %s" % [base, GENERATIONS[k]]
	return _nom_libre(NOMS[body])


## La voiture à remplacer, tant que le projet garde sa carrosserie ; null sinon.
func _a_remplacer():
	if releve == "" or premiere or Jeu.joueur == null:
		return null
	for m in Jeu.joueur.active_models():
		if m.name == releve:
			return m if m.spec.body == body else null
	releve = ""
	return null


## Le bandeau qui reste en haut du dessin : ce que deviendra la voiture d'aujourd'hui.
func _maj_bandeau() -> void:
	U.vider(bandeau)
	bandeau.get_parent().visible = false
	if premiere or not Jeu.joueur.in_dev().is_empty():
		return
	var m = _a_remplacer()
	if m == null and releve != "":
		for x in Jeu.joueur.active_models():
			if x.name == releve:
				bandeau.add_child(_bandeau_texte("[b]Autre carrosserie : la %s restera en vente.[/b] Pour la remplacer, le projet doit garder sa carrosserie (%s)." % [x.name, D.BODIES[x.spec.body].name.to_lower()], x))
				var b := U.bouton("Revenir à la remplaçante", remplacer.bind(x), "", 15)
				b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
				bandeau.add_child(b)
				bandeau.get_parent().visible = true
		return
	if m == null:
		m = E.replaced_by(Jeu.joueur, body)
		if m == null:
			return
	var suite: String = "Même voiture pour l'instant : changez ce qui a vieilli." if _identique(m) else "Elle la remplace le jour de sa sortie ; d'ici là, la %s reste en vente." % m.name
	if m.spec.body != body:
		suite = "Votre gamme est complète : la plus ancienne lui laisse sa place."
	bandeau.add_child(_bandeau_texte("[b]Nouvelle génération : remplacera la %s.[/b] %s" % [m.name, suite], m))
	bandeau.get_parent().visible = true


func _identique(m: T.Model) -> bool:
	return m.spec.engine == engine and m.spec.finish == finish and D.ordered_options(m.spec.options) == D.ordered_options(options)


func _bandeau_texte(t: String, m: T.Model) -> Control:
	var tx := U.texte("[color=#7a2a2a]%s[/color]" % t, 16)
	tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tx.set_meta("remplacera", m.name)
	return tx


## 0.16a5 : passe au dessin, ou revient aux projets.
func dessiner(oui: bool = true) -> void:
	dessine = oui
	rafraichir()
	if oui:
		defile.scroll_vertical = 0


## « Berline », puis « Berline II » si une Berline est déjà au catalogue : deux voitures ne portent pas le même nom.
func _nom_libre(n: String) -> String:
	if Jeu.joueur == null:
		return n
	var pris: Array = Jeu.joueur.models.filter(func(m): return not m.retired).map(func(m): return m.name)
	if not pris.has(n):
		return n
	for x in ["II", "III", "IV", "V", "VI", "VII", "VIII", "IX"]:
		if not pris.has("%s %s" % [n, x]):
			return "%s %s" % [n, x]
	return n


## La première étape : les projets de l'étude côte à côte, puis « autre chose ». Un toucher suffit pour choisir.
func _etape_projets() -> void:
	U.vider(etape_projets)
	var v := U.vbox(16)
	etape_projets.add_child(U.defilant(v))
	v.add_child(U.titre("Par quelle voiture commencer ?", 30, S.BORDEAUX))
	v.add_child(P.parole("ingenieur", "« J'ai étudié votre clientèle. %s Choisissez, puis nous la dessinerons ensemble : tout pourra encore changer. »" % (
			"Voici les deux voitures qu'elle achèterait le mieux." if projets.size() > 1 else "Voici la voiture qu'elle achèterait le mieux."), 17, 72))
	var h := U.hbox(18)
	h.set_meta("projets", projets.size())
	for pr in projets:
		h.add_child(_carte_projet(pr))
	h.add_child(_carte_libre())
	v.add_child(h)
	if not projets.is_empty():
		v.add_child(_revoir_terrains(not projets[0].get("equilibre", true), float(projets[0]["plan"]["net_rode"])))


func _carte_projet(pr: Dictionary) -> Control:
	var r: Dictionary = pr["ligne"]
	var pl: Dictionary = pr["plan"]
	var p := U.panneau(S.PAPIER, 18)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := U.vbox(8)
	p.add_child(v)
	var img := U.image(Jeu.image_catalogue(r["body"]), Vector2(0, 190 if get_viewport_rect().size.y > 1150.0 * S.echelle_texte else 120))        # écran 16/9 : tout tient sans défiler
	v.add_child(img)
	v.add_child(U.titre(D.BODIES[r["body"]].name, 26))
	v.add_child(U.label("%s · %s" % [D.ENGINES[r["engine"]].name, D.FINISHES[r["finish"]].name.to_lower()], 17, S.ENCRE_DOUCE))
	# 0.14a1 : vert seulement si le projet tient l'équilibre une fois rodé
	var lm := U.label(pr["mot"], 17, S.POSITIF if pr.get("equilibre", true) else S.NEGATIF, 700)
	lm.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lm.custom_minimum_size.y = 54
	lm.set_meta("mot_projet", pr.get("equilibre", true))
	v.add_child(lm)
	v.add_child(U.separateur())
	for x in [["Prix de vente", Fmt.money(r["price"]), S.ENCRE], ["Ventes, une fois rodée", "%d par trimestre" % int(round(pl["rode"])), S.ENCRE],
			["Résultat, une fois rodée", "≈ %s" % Fmt.money(pl["net_rode"]), S.POSITIF if pl["net_rode"] >= 0 else S.NEGATIF],
			["Usine conseillée", "%s, %d places" % [pl["nom"], pl["cap"]], S.ENCRE], ["Il vous restera", Fmt.money(pl["caisse"]), S.ENCRE]]:
		v.add_child(U.ligne(x[0], x[1], x[2], 17))
	v.add_child(U.etire())
	var b := U.bouton_fort("Choisir %s" % ARTICLES.get(r["body"], "cette voiture"), func(): _appliquer_etude(r); dessiner(), S.VERT, 19)
	b.set_meta("choisir_projet", r["body"])
	v.add_child(b)
	return p


const ARTICLES := {"citadine": "la citadine", "berline": "la berline", "break": "le break", "coupe": "le coupé", "utilitaire": "l'utilitaire"}


## Le troisième choix : une autre carrosserie, que l'étude ne conseille pas.
func _carte_libre() -> Control:
	var p := U.panneau(S.PAPIER_CLAIR, 18)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p.size_flags_stretch_ratio = 0.8
	var v := U.vbox(8)
	p.add_child(v)
	v.add_child(U.titre("Autre chose", 26))
	v.add_child(U.texte("Une idée à vous ? Prenez une autre carrosserie. L'étude ne vous la conseille pas en premier ; les prévisions, elles, vous diront tout.", 17))
	var etudies: Array = projets.map(func(x): return x["ligne"]["body"])
	for r in Jeu.etude:
		if etudies.has(r["body"]):
			continue
		var b := _touche(Vector2(0, 84), false, func(): _appliquer_etude(r); dessiner())
		b.toggle_mode = false
		b.set_meta("choisir_projet", r["body"])
		var h := U.hbox(12)
		h.set_anchors_preset(Control.PRESET_FULL_RECT)
		h.offset_left = 12
		h.offset_right = -12
		h.add_child(U.image(Jeu.image_catalogue(r["body"]), Vector2(110, 64)))
		var net: float = plans_usine(E.make_spec(r["body"], r["engine"], r["finish"], D.ordered_options(r["options"]), Jeu.joueur.passive_techs(),
				ligne if Jeu.world.lignes_actives() else ""), float(r["price"]))["conseil"]["net_rode"]
		var vl := U.vbox(0)
		vl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		vl.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		vl.add_child(U.titre(D.BODIES[r["body"]].name, 19))
		vl.add_child(U.label("≈ %s par trimestre" % Fmt.money(net), 16, S.POSITIF if net >= 0.0 else S.NEGATIF, 600))
		h.add_child(vl)
		var lp := U.label(Fmt.money(r["price"]), 17, S.ENCRE_DOUCE, 600)
		lp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(lp)
		b.add_child(h)
		_transparent(h)
		v.add_child(b)
	v.add_child(U.etire())
	return p


## 0.14a1 (audit de la 0.13a1) : le joueur choisissait ses deux terrains avant de voir ce qu'ils valaient. Ici, au
## moment où l'étude chiffre les projets, il peut encore changer l'un des deux en gardant l'autre ; et si aucun projet
## ne tient l'équilibre, c'est dit en rouge, avec le montant.
func _revoir_terrains(alerte: bool, meilleur: float) -> Control:
	var v := U.vbox(6)
	var c := Jeu.joueur
	if alerte:
		var t := U.texte("[color=#a33a2a][b]Avec ces deux terrains, aucune des voitures étudiées n'atteint l'équilibre une fois rodée[/b] : la meilleure perd encore %s par trimestre. " % Fmt.money(-meilleur)
				+ "Vous pouvez tenter quand même — un autre prix, une autre usine, la publicité — ou changer un terrain.[/color]", 16)
		t.set_meta("alerte_equilibre", true)
		v.add_child(t)
	else:
		v.add_child(U.label("Vos deux terrains ne vous conviennent plus ? Il est encore temps d'en changer un.", 15, S.ENCRE_DOUCE))
	var h := U.hbox(8)
	for q in c.dealers:
		var autre: Array = c.dealers.filter(func(x): return x != q)
		if autre.is_empty():
			continue
		var b := U.bouton("Changer le terrain « %s »" % D.DISTRICT[q].name, func(): get_tree().call_group("principal", "revoir_terrains", autre[0]),
				"Revient au choix des terrains en gardant « %s ». Rien n'est perdu : la partie n'a pas commencé." % D.DISTRICT[autre[0]].name, 15)
		b.custom_minimum_size.y = 60
		b.mouse_filter = Control.MOUSE_FILTER_PASS
		b.set_meta("changer_terrain", q)
		h.add_child(b)
	v.add_child(h)
	return v


func _appliquer_etude(r: Dictionary) -> void:
	body = r["body"]
	engine = r["engine"]
	finish = r["finish"]
	options = r["options"].duplicate()
	prix = r["price"]
	if not _nom_touche:
		nom = _nom_libre(NOMS[body])


## 0.10a21 (audit 0.10a20) : un réglage du brouillon met le temps en pause (le joueur reprend quand il veut).
func _modifie() -> void:
	_pause()
	rafraichir()


func _pause() -> void:
	var p := get_tree().get_first_node_in_group("principal") if is_inside_tree() else null
	if p != null and p.has_method("pause_reglage"):
		p.pause_reglage()


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	_saisie.stop()
	_valider_choix()
	var choisir: bool = premiere and not dessine
	etape_projets.visible = choisir
	for z in zones:
		z.visible = not choisir
	if choisir:
		_etape_projets()
	if not premiere and not _nom_touche:
		nom = _nom_du_projet()                # une voiture de ce nom roule déjà : le projet prend le suivant
	var spec := _spec()
	if champ_nom.text != nom:
		champ_nom.text = nom
	champ_prix.text = Fmt.entier(prix)
	etiquette.text = ("Nouveau projet · " if not premiere else "Votre première voiture · ") + spec.label()
	_maj_bandeau()
	_voiture()
	_consequences(spec)
	var y := defile.scroll_vertical
	_choix(spec)
	_garder_defilement(y)


## Le contenu vient d'être refait : la position de lecture reste la même.
func _garder_defilement(y: int) -> void:
	for i in 2:
		await get_tree().process_frame
		if not is_inside_tree():
			return
		defile.scroll_vertical = y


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
	if not b.engines.has(engine) or w.an_moteur(engine) > w.year():
		for e in b.engines:
			if w.an_moteur(e) <= w.year():
				engine = e
				break
	var dispo := Jeu.joueur.options_available()
	options = options.filter(func(o): return dispo.has(o) and D.option_convient(body, o))


# ----------------------------------------------------------------------------- à droite : les choix
func _section(cle: String, texte: String) -> void:
	if choix.get_child_count() > 0:
		choix.add_child(U.espace(6))
	var t := U.titre(texte, 20, S.BORDEAUX)
	choix.add_child(t)
	reperes[cle] = t


## Une carte ou une ligne entière à toucher. PASS : le doigt qui glisse dessus fait défiler le panneau.
func _touche(taille: Vector2, actif: bool, action: Callable) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.button_pressed = actif
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_PASS
	b.custom_minimum_size = taille
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.pressed.connect(action)
	return b


func _rang(texte: String, detail: String, valeur: String, actif: bool, action: Callable, plusieurs := false) -> Button:
	var b := _touche(Vector2(0, 66), actif, action)
	var m := MarginContainer.new()
	m.set_anchors_preset(Control.PRESET_FULL_RECT)
	for k in ["margin_left", "margin_right"]:
		m.add_theme_constant_override(k, 16)
	var h := U.hbox(14)
	m.add_child(h)
	var rep := _Repere.new()
	rep.actif = actif
	rep.carre = plusieurs
	rep.custom_minimum_size = Vector2(26, 26)
	rep.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(rep)
	var v := U.vbox(0)
	v.alignment = BoxContainer.ALIGNMENT_CENTER
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(U.label(texte, 18, S.ENCRE, 600))
	if detail != "":
		var d := U.label(detail, 15, S.ENCRE_DOUCE)
		d.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		v.add_child(d)
	h.add_child(v)
	h.add_child(U.label(valeur, 18, S.ENCRE, 600))
	b.add_child(m)
	_transparent(m)
	return b


## Le contenu d'un bouton laisse passer le toucher.
static func _transparent(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in n.get_children():
		if ch is Control:
			_transparent(ch)


func _choix(spec: T.Spec) -> void:
	U.vider(choix)
	reperes.clear()
	var w := Jeu.world
	if premiere:
		var hp := U.hbox(12)
		var br := U.bouton("‹  Revoir les projets", func(): dessiner(false), "Les projets chiffrés par l'étude, et vos deux terrains. Rien n'est perdu : la partie n'a pas commencé.", 16)
		br.set_meta("revoir_projets", true)
		hp.add_child(br)
		var tp := U.texte("Changez ce que vous voulez : elle sort [b]dès ce trimestre[/b], sans délai d'étude.", 16)
		tp.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hp.add_child(tp)
		choix.add_child(hp)
	_section("carrosserie", "Carrosserie")
	var g := U.hbox(6)
	for k in D.BODIES:
		var bt := _touche(Vector2(0, 116), k == body, func():
			body = k
			if not _nom_touche:
				nom = _nom_libre(NOMS[k]) if premiere else _nom_du_projet()
			_modifie())
		var v := U.vbox(2)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(U.image(Jeu.image_catalogue(k), Vector2(120, 70)))
		var l := U.label(D.BODIES[k].name, 16, S.ENCRE, 600)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(l)
		bt.add_child(v)
		_transparent(v)
		g.add_child(bt)
	choix.add_child(g)
	choix.add_child(U.texte("[color=#6b5d4f]%s[/color]" % _resume_carrosserie(body), 15))

	# deux lignes par type de voiture : la silhouette qu'on verra dans les rues, à la couleur de la marque
	_section("ligne", "Ligne")
	var compte: bool = w.lignes_actives()
	if compte:
		choix.add_child(P.parole("styliste", "« La ligne Moderne est logeable et pratique : les familles et les artisans l'aiment. La ligne Élégance, %s, flatte la clientèle aisée mais demande un peu plus de main-d'œuvre. »"
				% ("quatre phares et toit de vinyle noir" if Jeu.style_projet() == "70" else "deux tons et pavillon ivoire"), 15, 56))
	var hl := U.hbox(6)
	for l in Jeu.LIGNES:
		var bl := _touche(Vector2(0, (176 if compte else 150) + 110 * (S.echelle_texte - 1.0)), l[0] == ligne, func(): ligne = l[0]; _modifie())
		var vl := U.vbox(0)
		vl.set_anchors_preset(Control.PRESET_FULL_RECT)
		vl.alignment = BoxContainer.ALIGNMENT_CENTER
		vl.add_child(Jeu.image_voiture(Jeu.joueur, body, Vector2(200, 108), null, l[0]))
		var ll := U.label(l[1], 17, S.ENCRE, 600)
		ll.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		vl.add_child(ll)
		if compte:
			var el := U.label(effets_ligne(l[0]), 14, S.ENCRE_DOUCE, 500)
			el.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			el.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			vl.add_child(el)
		bl.add_child(vl)
		_transparent(vl)
		hl.add_child(bl)
	choix.add_child(hl)

	_section("moteur", "Moteur")
	var ecartes := false
	for k in D.ENGINES:
		var e: D.EngineDef = D.ENGINES[k]
		if not D.BODIES[body].engines.has(k):
			ecartes = ecartes or w.an_moteur(k) <= w.year()
			continue
		if w.an_moteur(k) > w.year() + 2:          # pas d'annonce des années à l'avance
			continue
		var r := _rang(e.name, "%d ch · fiabilité %d" % [int(round(e.power * 1.36)), int(e.fiab)], Fmt.money(e.cost) if e.year <= w.year() else "en %d" % e.year,
				k == engine, func(): engine = k; _modifie())
		if e.year > w.year():
			r.disabled = true
			r.get_child(0).modulate.a = 0.5
		choix.add_child(r)
	if ecartes:
		choix.add_child(U.texte("[color=#6b5d4f]Les autres moteurs ne conviennent pas à cette carrosserie.[/color]", 15))

	_section("finition", "Finition")
	for k in D.FINISHES:
		var f: D.Finish = D.FINISHES[k]
		choix.add_child(_rang(f.name, "", Fmt.money(f.cost), k == finish, func(): finish = k; _modifie()))

	_section("options", "Options")
	var dispo_opt := Jeu.joueur.options_available()
	if dispo_opt.is_empty():
		choix.add_child(U.texte("[i]Aucune option maîtrisée : c'est la recherche qui en ouvre.[/i]", 16))
	for o in dispo_opt:
		if not D.option_convient(body, o):
			continue
		choix.add_child(_rang(D.TECH[o].name, Fmt.local(D.TECH[o].desc), "+" + Fmt.money(D.OPTION_COST[o]), options.has(o), func():
			if options.has(o):
				options.erase(o)
			else:
				options.append(o)
			_modifie(), true))
	_essais()
	_fiche(spec)


func _resume_carrosserie(k: String) -> String:
	var b: D.Body = D.BODIES[k]
	var exig := []
	for a in D.SEGMENT_EXPECT[k]:
		exig.append("%s %d" % [D.ATTR_LABEL[a].to_lower(), int(E.segment_expected(k, a, Jeu.world.t))])
	return "%s : %d kg à vide, confort %d, utilité %d, prestige %d.\nLes acheteurs attendent : %s." % [b.name, int(b.mass), int(b.confort), int(b.utilite), int(b.prestige), ", ".join(exig)]


# ----------------------------------------------------------------------------- les essais (0.18a5)
## Audit 0.18a4 : « rendre les risques de panne et les essais beaucoup plus visibles avant la crise ». Les essais d'endurance se
## règlent là où l'on dessine la voiture, avec ce qu'ils coûtent et le risque que court la maison.
func _essais() -> void:
	var w := Jeu.world
	var c := Jeu.joueur
	if premiere or Cr.p(w).is_empty():
		return
	_section("essais", "Essais avant la vente")
	for k in 3:
		var q: Dictionary = Cr.p(w)["endurance"][Cr.NIVEAUX[k]]
		var n: int = k
		var b := _rang(q["nom"], ["Rien n'est vérifié avant la vente.", "Quelques voitures roulent jusqu'à l'usure.", "Chaque modèle roule des mois : +%d de fiabilité." % int(Cr.p(w)["endurance"]["pousses"]["fiab"])][k],
				"rien" if k == 0 else Fmt.money_short(Cr.cout_endurance(w, c, k)) + " / trim.", c.endurance == k, func(): Jeu.commande({"cmd": "set_endurance", "niveau": n}, false))
		b.set_meta("essais", k)
		choix.add_child(b)
	var r: Array = Cr.risque(w, c)
	if r[0] != "" and Cr.en_vue(w):
		var t := U.texte("Ce réglage vaut pour toute la gamme. [b]Risque d'une panne en série : [color=#%s]%s[/color].[/b] %s" % [{"faible": "2f6b45", "moyen": "8a6a1f", "élevé": "a33a2a"}[r[0]], r[0],
				{"faible": "La recherche et les essais suivent vos ventes.", "moyen": "Des essais poussés le diviseraient par trois environ." if c.endurance < 2 else "Un peu plus de recherche le ferait descendre.", "élevé": "Beaucoup de voitures vendues, peu de recherche : si une pièce lâche, elle lâchera partout."}[r[0]]], 16)
		t.set_meta("risque_essais", r[0])
		choix.add_child(t)
	else:
		choix.add_child(U.texte("[color=#6b5d4f]Ce réglage vaut pour toute la gamme.[/color]", 15))


# ----------------------------------------------------------------------------- à droite, en bas : fiche, rivaux, étude
func _fiche(spec: T.Spec) -> void:
	var w := Jeu.world
	var c := Jeu.joueur
	_section("fiche", "Fiche technique et étude")
	var h := U.hbox(30)
	var a := U.vbox(4)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	a.add_child(U.ligne("Puissance", "%d ch" % int(round(spec.power * 1.36))))
	a.add_child(U.ligne("Masse", "%d kg" % int(round(spec.mass))))
	a.add_child(U.ligne("Vitesse maximale", "%d km/h" % int(round(spec.vmax))))
	a.add_child(U.ligne("0 à 100 km/h", ("%d s" % int(round(spec.t0100))) if is_finite(spec.t0100) else "n'y arrive pas"))
	a.add_child(U.ligne("Consommation", "%s L/100 km" % Fmt.fr(spec.conso, 1)))
	h.add_child(a)
	var b := U.vbox(4)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_child(U.ligne("Coût de revient", Fmt.money(E.unit_cost(spec, c, w))))
	b.add_child(U.ligne("Frais de vente et garantie", Fmt.money(prix * D.SALES_RATE + E.warranty_cost(spec, c))))
	b.add_child(U.ligne("Coût de développement", Fmt.money(spec.dev_cost(w.t))))
	b.add_child(U.ligne("Délai", "immédiat" if premiere else "%d trimestres" % D.DEV_QUARTERS))
	h.add_child(b)
	choix.add_child(h)

	var en_face := false
	for r in Jeu.rivaux():
		if r.bankrupt:
			continue
		var leur := Jeu.modele_actif_par_carrosserie(r, body)
		if leur:
			en_face = true
			var sr := E.scores(leur.spec, r, w, leur.q_mature)
			choix.add_child(U.texte(("[b]Face à elle : %s[/b] %s, %s — %d ch, %d km/h, %s L/100 km, confort %d, fiabilité %d.")
					% [leur.name, Jeu.de(r.name), Fmt.money(leur.price), int(round(leur.spec.power * 1.36)), int(round(leur.spec.vmax)),
					Fmt.fr(leur.spec.conso, 1), int(sr["confort"]), int(sr["fiab"])], 16))
	if not en_face:
		choix.add_child(U.texte("[b]Aucun concurrent n'a de %s au catalogue.[/b] Le segment est libre." % D.BODIES[body].name.to_lower(), 16))

	# 0.14a1 : l'étude de marché se commande aussi d'ici (elle n'était que dans les Finances), avec sa date
	if not premiere:
		var he := U.hbox(10)
		var le := U.label(("Étude de marché du %s." % Jeu.etude_date) if Jeu.etude_date != "" else "Aucune étude de marché récente.", 16, S.ENCRE_DOUCE, 600)
		le.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		he.add_child(le)
		var be := U.bouton("Commander une étude — %s" % Fmt.money(D.STUDY_COST), func():
			if Jeu.commande({"cmd": "market_study"})["ok"]:
				_modifie(), "Pour chaque carrosserie, la voiture que le marché récompenserait le mieux aujourd'hui, face aux gammes de vos concurrents.", 15)
		be.disabled = c.cash < D.STUDY_COST
		be.custom_minimum_size.y = 60
		be.mouse_filter = Control.MOUSE_FILTER_PASS
		be.set_meta("commander_etude", true)
		he.add_child(be)
		choix.add_child(he)
	var e := _ligne_etude()
	if not e.is_empty():
		var local: bool = e.get("reseau", "local") == "local"
		var gain_etude = e["gain_here"] if local else e.get("gain_everywhere")
		choix.add_child(U.texte("[b]L'étude de marché (%s)[/b] conseille pour ce segment, %s : %s, %s, %s%s." % [Jeu.etude_date,
				"avec vos concessions d'alors" if local else "pour des concessions dans tous les quartiers",
				D.ENGINES[e["engine"]].name, D.FINISHES[e["finish"]].name.to_lower(), Fmt.money(e["price"]),
				(" (marge du modèle une fois rodé : %s par trimestre, avant les frais fixes de l'entreprise)" % Fmt.money(gain_etude)) if gain_etude != null else ""], 16))
		if e.has("concessions") and e["concessions"] != E.dealer_keys(c):
			choix.add_child(U.texte("[color=#a33a2a]Vos concessions ont changé depuis cette étude : ses chiffres ne sont plus à jour. Les prévisions à gauche, elles, le sont.[/color]", 15))
		var ba := U.bouton("Appliquer ce réglage", func(): _appliquer_etude(e); _modifie())
		ba.custom_minimum_size.y = 60
		ba.mouse_filter = Control.MOUSE_FILTER_PASS
		choix.add_child(ba)
	choix.add_child(U.texte("[i]Prévisions au prix indiqué, face aux gammes actuelles de vos concurrents ; la marge supplémentaire est celle d'une voiture rodée. Elles ne tiennent pas compte de la taille de l'usine.[/i]", 14))
	choix.add_child(U.espace(10))


# ----------------------------------------------------------------------------- à gauche : la voiture et ses conséquences
func _voiture() -> void:
	U.vider(voiture)
	var nom_3d := "%s%s_%s" % [Jeu.serie_ligne(ligne), Jeu.style_projet(), body]
	var gv := Jeu.grande_vue(nom_3d, 5)
	var img: Control
	if not gv.is_empty():
		# 0.10 : rendu 3D de la carrosserie ; 0.10a18 : vue fixe de trois quarts avant (la rotation, à 16 positions,
		# saccadait et n'était pas belle)
		var tour := _Tourniquet.new()
		tour.texture = gv["tex"]
		tour.cadre = gv["case"]
		tour.serre = preload("res://jeu/cadres_presse.gd").CADRES.get(nom_3d, Rect2())      # 0.15a4 : grande vue, cadrée au plus juste
		tour.material = Jeu.materiau_peinture(nom_3d)
		img = tour
	else:
		img = Jeu.image_voiture(Jeu.joueur, body, Vector2(0, 110), null, ligne)
	img.custom_minimum_size = Vector2(0, 110)      # elle prend toute la hauteur que les chiffres lui laissent
	img.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	img.size_flags_vertical = Control.SIZE_EXPAND_FILL
	voiture.add_child(img)


## 0.10a23 : ce que donnerait chaque taille d'usine avec la voiture dessinée, et celle que Lucien conseille (le
## meilleur résultat une fois la voiture rodée ; à égalité, la plus petite). {"plans": [...], "conseil": plan}
func plans_usine(spec: T.Spec, au_prix: float = -1.0) -> Dictionary:
	return Projets.plans_usine(Jeu.world, Jeu.joueur, spec, au_prix if au_prix >= 0.0 else prix)


func _alerte(texte: String, couleur := "a33a2a") -> void:
	consequences.add_child(U.texte("[color=#%s]%s[/color]" % [couleur, texte], 15))


func _consequences(spec: T.Spec) -> void:
	U.vider(consequences)
	U.vider(pied)
	var w := Jeu.world
	var c := Jeu.joueur
	# ce qu'en penseront les acheteurs : six notes, sur trois colonnes
	consequences.add_child(U.separateur())
	var g := U.grille(3)
	g.add_theme_constant_override("h_separation", 26)
	g.add_theme_constant_override("v_separation", 4)
	var sc := E.scores(spec, c, w, 8)
	var exig: Dictionary = D.SEGMENT_EXPECT[body]
	for n in NOTES:
		var rep := -1.0
		if exig.has(n[0]):
			rep = E.segment_expected(body, n[0], w.t)
		elif n[0] == "confort" or n[0] == "perf":
			rep = E.expected(n[0], w.t)
		if rep < 1.0:
			rep = -1.0
		var v: float = sc[n[0]]
		var hh := U.hbox(8)
		hh.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var l := U.label(n[1], 16, S.ENCRE_DOUCE)
		l.custom_minimum_size.x = 104
		hh.add_child(l)
		var j := U.jauge(v, S.VERT if (rep < 0 or v >= rep) else S.NEGATIF, rep, 110, 12)
		j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hh.add_child(j)
		var ln := U.label(str(int(round(v))), 16, S.ENCRE, 600)
		ln.custom_minimum_size.x = 24
		hh.add_child(ln)
		g.add_child(hh)
	consequences.add_child(g)
	var gaps := E.segment_gaps(spec, c, w)
	if gaps.is_empty():
		_alerte("Elle répond aux exigences de sa catégorie (trait rouge : ce que les acheteurs attendent).", "2f6b3a")
	else:
		var t := []
		for gp in gaps:
			t.append("%s %d au lieu de %d" % [D.ATTR_LABEL[gp[0]].to_lower(), int(gp[1]), int(ceil(gp[2]))])
		_alerte("En dessous des attentes de la catégorie : %s. Les ventes en pâtiront." % ", ".join(t))
	consequences.add_child(U.separateur())

	var marge := prix * (1 - D.SALES_RATE) - E.unit_cost(spec, c, w) - E.warranty_cost(spec, c)
	var remplace = E.replaced_by(c, body)
	var exclude := [remplace] if remplace != null else []
	var base: Array = E.forecast(w, c)
	var avec: Array = E.forecast(w, c, null, null, [[spec, prix]], exclude)
	var debut: float = E.forecast(w, c, null, null, [[spec, prix]], exclude, 0)[0].get("x0", 0.0)
	var unites: float = avec[0].get("x0", 0.0)
	var gain: float = avec[1] - base[1]
	var dev := spec.dev_cost(w.t)
	var h := U.hbox(30)
	var a := U.vbox(3)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var b := U.vbox(3)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	h.add_child(b)
	consequences.add_child(h)
	a.add_child(U.ligne("Marge par voiture", Fmt.money(marge), S.POSITIF if marge > 0 else S.NEGATIF))
	if premiere:
		# 0.10a21 : la marge d'une voiture n'est pas le résultat de l'entreprise. 0.10a23 : l'usine se choisit après
		# la voiture ; les chiffres sont ceux de l'usine conseillée pour ce projet.
		var plan: Dictionary = plans_usine(spec)["conseil"]
		a.add_child(U.ligne("Ventes prévues, une fois rodée", "%d par trimestre" % int(round(unites))))
		a.add_child(U.ligne("Usine conseillée", "%s · %d places" % [plan["nom"], plan["cap"]]))
		b.add_child(U.ligne("Frais fixes de l'entreprise", "%s / trim." % Fmt.money(plan["fixes"])))
		b.add_child(U.ligne("Résultat de l'entreprise au 1er trimestre", "≈ %s" % Fmt.money(plan["net1"]), S.POSITIF if plan["net1"] >= 0 else S.NEGATIF))
		b.add_child(U.ligne("Trésorerie après lancement", Fmt.money(plan["caisse"])))
		if plan["net1"] < 0 and marge > 0:
			_alerte("Les frais fixes dépassent la marge des premières ventes : il faut environ [b]%d voitures par trimestre[/b] pour équilibrer les comptes." % int(ceil(plan["fixes"] / marge)), "6b5d4f")
	else:
		a.add_child(U.ligne("Ventes prévues, une fois rodée", "%d par trimestre" % int(round(unites))))
		a.add_child(U.ligne("Au premier trimestre", "%d" % int(round(debut))))
		var pj: Dictionary = Dc.projet(w, c, spec, prix, exclude) if w.chaine and not c.dealers.is_empty() else {}
		if not pj.is_empty():            # 0.18a4 : en moyenne sur trois ans, l'ancienne perdant ses clients entre-temps
			gain = pj["gain"]
		var lg := U.ligne("Marge en plus, moyenne sur 3 ans" if w.chaine else "Marge supplémentaire", "%s / trim." % Fmt.money(gain), S.POSITIF if gain > 0 else S.NEGATIF)
		lg.tooltip_text = "Par rapport à ne rien faire : la gamme d'aujourd'hui aurait vieilli pendant ce temps." if w.chaine else ""
		b.add_child(lg)
		b.add_child(U.ligne("Développement remboursé en", ("%d trimestres" % int(ceil(dev / gain))) if gain > 0 else "jamais", S.ENCRE if gain > 0 else S.NEGATIF))
		b.add_child(U.ligne("Trésorerie actuelle", Fmt.money(c.cash)))
		_duree(spec, exclude, pj)
		_doute = Projets.doute(w, dev, gain)
		if _doute != "":
			_alerte("[b]%s[/b]" % _doute)
	var top := []
	var parts: Dictionary = avec[2].get("x0", {})
	var ds := D.DISTRICTS.duplicate()
	ds.sort_custom(func(x, y): return parts.get(x.key, 0.0) * w.acheteurs(x) > parts.get(y.key, 0.0) * w.acheteurs(y))
	for d in ds.slice(0, 3):
		var nd := int(round(parts.get(d.key, 0.0) * w.acheteurs(d) * w.demand))
		if nd > 0:
			top.append("%s (%d)" % [d.name, nd])
	if not top.is_empty():
		_alerte("Surtout dans les quartiers : " + ", ".join(top), "6b5d4f")
	if unites > 0 and c.capacity > 0 and not premiere:
		var deja := 0.0
		for m in c.active_models():
			if m != remplace:
				deja += base[0].get(m, 0.0)
		if (deja + unites) * 1.1 > c.capacity:
			_alerte("Votre usine (%d par trimestre) sera trop petite pour toute la gamme." % c.capacity)
	if remplace != null:
		if not bandeau.get_parent().visible:              # 0.18a5 : le bandeau du haut le dit déjà
			_alerte("Remplacera la [b]%s[/b] à son lancement (une voiture par carrosserie, %d au plus)." % [remplace.name, maxi(D.MAX_MODELS, Jeu.joueur.gamme)], "8c2f2f")
		# une commande de flotte en cours sur cette carrosserie sera reprise par la nouvelle voiture, au prix convenu
		for k in c.contrats:
			if k["body"] == body and int(k["fin_t"]) >= w.t + D.DEV_QUARTERS:
				_alerte("Commande de flotte en cours pour %s : cette voiture en livrera la fin au prix convenu de %s pièce, pour un coût de revient d'environ %s." % [
						k["client"], Fmt.money(k["prix"]), Fmt.money(E.unit_cost(spec, c, w, 0))])

	var financement := C.financing(c)
	var bt := U.bouton_fort("Continuer : dimensionner l'usine" if premiere else ("Lancer l'étude — %s, prête dans %d trimestres" % [Fmt.money(dev), D.DEV_QUARTERS]),
			(func(): get_tree().call_group("principal", "fondation_dimension")) if premiere else (_lancer if _doute == "" else _confirmer.bind(dev, gain, remplace)), S.VERT if premiere or _doute == "" else S.BARRE, 21)
	bt.custom_minimum_size.y = 66
	if not c.in_dev().is_empty() and not premiere:
		bt.disabled = true
		bt.text = "Un modèle est déjà à l'étude : un seul à la fois"
	elif dev > financement:
		bt.disabled = true
		bt.text = "Financement insuffisant : il faut %s, vous disposez de %s" % [Fmt.money(dev), Fmt.money(financement)]
	pied.add_child(bt)


## 0.18a4 : la meilleure voiture d'aujourd'hui n'est pas toujours celle qui dure. En 1960, une citadine économique se vend
## mieux qu'une Standard ; trois ans plus tard elle a perdu la moitié de ses clients, l'autre un quart (moteur/declin.gd).
func _duree(spec: T.Spec, exclude: Array, pj: Dictionary) -> void:
	_durable_n += 1
	if pj.is_empty() or pj["v0"] < 5.0:
		return
	if pj["perte"] < 0.2:
		_alerte("[b]Elle durera :[/b] environ %d ventes par trimestre dans trois ans." % int(round(pj["v3"])), "2f6b3a")
	else:
		var ph := Dc.phrase(pj)
		_alerte("[b]Dans trois ans : environ %d ventes au lieu de %d.[/b]%s" % [int(round(pj["v3"])), int(round(pj["v0"])), (" " + ph.left(1).to_upper() + ph.substr(1) + ".") if ph != "" else " Les concurrents auront avancé."],
				"a33a2a" if pj["perte"] >= 0.35 else "8a6a1f")
	consequences.get_child(-1).set_meta("duree", true)
	# le choix qui durerait mieux demande une dizaine de prévisions : on le cherche quand la main s'est posée
	_durable_place = U.vbox(0)
	consequences.add_child(_durable_place)
	get_tree().create_timer(0.35).timeout.connect(_durable.bind(_durable_n, spec, exclude))


var _durable_n := 0
var _durable_place = null            # où viendra le bouton ; refait à chaque changement


func _durable(n: int, spec: T.Spec, exclude: Array) -> void:
	if n != _durable_n or not is_instance_valid(_durable_place) or not is_visible_in_tree():
		return
	var mieux := Dc.plus_durable(Jeu.world, Jeu.joueur, spec, prix, exclude)
	if mieux.is_empty():
		return
	var quoi: String = ("Essayer en finition %s" % D.FINISHES[mieux["finish"]].name) if mieux["finish"] != spec.finish else "Essayer avec le moteur %s" % D.ENGINES[mieux["engine"]].name
	var b := U.bouton("%s, à %s : %d ventes dans trois ans" % [quoi, Fmt.money(mieux["prix"]), int(round(mieux["ventes"]))], func():
		finish = mieux["finish"]
		engine = mieux["engine"]
		prix = mieux["prix"]
		_modifie(), "Au même taux de marge, elle rapporterait environ %s de plus par trimestre en moyenne sur trois ans." % Fmt.money(roundf(float(mieux["gain"]) / 1000.0) * 1000.0), 16)
	b.set_meta("plus_durable", true)
	b.custom_minimum_size.y = 52
	_durable_place.add_child(b)


var _doute := ""                   # 0.16a4 : ce qui rend l'étude difficile à rentabiliser ("" : rien)


## 0.16a4 : une étude qui ne se remboursera pas demande confirmation, chiffres en main. Le joueur reste libre.
func _confirmer(dev: float, gain: float, remplace) -> void:
	var v := U.vbox(12)
	v.add_child(U.titre("Une étude qui ne se rembourse pas", 26, S.BORDEAUX))
	v.add_child(P.parole("banquier", "« %s Vous pouvez avoir vos raisons : occuper un marché, préparer la suite. Mais regardez les chiffres. »" % _doute, 16, 72))
	var h := U.hbox(8)
	h.add_child(U.case_chiffre("L'étude coûte", Fmt.money(dev), "prête dans %d trimestres" % D.DEV_QUARTERS, S.ENCRE, 21))
	h.add_child(U.case_chiffre("Elle rapporterait", Fmt.money(gain), "de marge en plus par trimestre", S.POSITIF if gain > 0.0 else S.NEGATIF, 21))
	h.add_child(U.case_chiffre("Il vous restera", Fmt.money(Jeu.joueur.cash - dev), "en caisse", S.ENCRE if Jeu.joueur.cash >= dev else S.NEGATIF, 21))
	v.add_child(h)
	if remplace != null:
		v.add_child(U.texte("Elle remplacera la [b]%s[/b], déjà en vente. Un restylage, au Catalogue, coûte bien moins cher." % remplace.name, 16))
	var bas := U.hbox(10)
	var non := U.bouton("Modifier le projet", func(): get_tree().call_group("principal", "fermer_fenetres"), "", 17)
	non.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(non)
	var oui := U.bouton_fort("Lancer quand même", func():
		get_tree().call_group("principal", "fermer_fenetres")
		_lancer(), S.BORDEAUX, 17)
	oui.set_meta("lancer_quand_meme", true)
	oui.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(oui)
	v.add_child(bas)
	get_tree().call_group("principal", "fenetre", v, 760)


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
	if r["ok"]:
		_nom_touche = false                   # le projet suivant reçoit un nom à lui
		releve = ""
	if r["ok"] and premiere:
		premiere = false
		dessine = false
		get_tree().call_group("principal", "debut_partie")


## Repère de choix : rond (un seul choix) ou carré (plusieurs), plein quand il est retenu.
class _Repere extends Control:
	var actif := false
	var carre := false

	func _draw() -> void:
		var r := size.x / 2.0
		if carre:
			draw_rect(Rect2(Vector2.ONE, size - Vector2(2, 2)), S.ENCRE_DOUCE, false, 2.0)
			if actif:
				draw_rect(Rect2(Vector2(6, 6), size - Vector2(12, 12)), S.VERT)
		else:
			draw_arc(size / 2, r - 1.5, 0, TAU, 32, S.ENCRE_DOUCE, 2.0, true)
			if actif:
				draw_circle(size / 2, r - 6.0, S.VERT)


## Une des 16 vues de la planche 3D (4 × 4), fixe depuis la 0.10a18 (elle tournait seule et au doigt).
class _Tourniquet extends Control:
	var texture: Texture2D
	var serre := Rect2()              # ce qu'on en montre, s'il est mesuré
	var cadre := Rect2()              # la case de la vue de trois quarts avant, vers le bas à gauche, comme le catalogue

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		if texture == null:
			return
		var cote := cadre.size.x
		# la voiture entière, au plus large (coupé et berline étaient rognés) : elles tiennent entre 0,16 et 0,84
		var src := Rect2(cadre.position.x + 0.13 * cote, cadre.position.y + 0.28 * cote, cote * 0.74, cote * 0.42)
		if serre.has_area():
			src = serre
		var k := minf(size.x / src.size.x, size.y / src.size.y)
		var dst := Rect2((size - src.size * k) / 2.0, src.size * k)
		draw_texture_rect_region(texture, dst, src)
