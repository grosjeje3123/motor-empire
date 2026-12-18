# Écran principal : barre du haut, navigation entre les six espaces, fenêtres (fondation,
# rapport trimestriel, fin de partie) et messages.
extends Control

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const P = preload("res://jeu/personnages.gd")
const O = preload("res://moteur/offres.gd")

const ECRANS := [
	["ville", "Ville", "res://jeu/ecrans/ville.gd"],
	["conception", "Conception", "res://jeu/ecrans/conception.gd"],
	["catalogue", "Catalogue et musée", "res://jeu/ecrans/catalogue.gd"],
	["production", "Production", "res://jeu/ecrans/production.gd"],
	["recherche", "Recherche", "res://jeu/ecrans/recherche.gd"],
	["finances", "Finances et études", "res://jeu/ecrans/finances.gd"],
]

var barre: PanelContainer
var corps: HBoxContainer
var nav: VBoxContainer
var zone: Control
var ecrans := {}
var boutons_nav := {}
var courant := ""
var calque_fenetres: Control
var toast: Label
var conseil: VBoxContainer
var stats := {}
var bouton_suivant: Button
var bouton_annee: Button
var bouton_decision: Button
var decider: VBoxContainer          # panneau « À décider »
var _rafale := 0               # trimestres encore à jouer d'affilée (« Avancer d'un an »)
var etape := "titre"           # titre, fondation_usine, fondation_quartiers, fondation_voiture, jeu


func _ready() -> void:
	add_to_group("principal")
	theme = S.theme()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var fond := ColorRect.new()
	fond.color = S.FOND_CARTE
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(fond)
	var racine := U.vbox(0)
	racine.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(racine)
	barre = _barre()
	racine.add_child(barre)
	corps = U.hbox(0)
	corps.size_flags_vertical = Control.SIZE_EXPAND_FILL
	racine.add_child(corps)
	corps.add_child(_navigation())
	zone = Control.new()
	zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zone.clip_contents = true
	corps.add_child(zone)

	calque_fenetres = Control.new()
	calque_fenetres.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque_fenetres.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(calque_fenetres)
	toast = U.label("", 18, S.PAPIER_CLAIR, 600)
	toast.add_theme_stylebox_override("normal", S.boite(Color(0.16, 0.13, 0.11, 0.92), S.OR, 1, 6, 14))
	toast.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	toast.position.y -= 110
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)

	Jeu.change.connect(_maj)
	Jeu.message.connect(_message)
	Jeu.trimestre_joue.connect(_rapport)
	Jeu.partie_finie.connect(_fin)

	# une partie de démonstration tourne derrière l'écran titre (les concurrents seuls)
	Jeu.nouvelle_partie("Minerva", 1950)
	aller("ville")
	_ecran_titre()
	_maj()
	if OS.get_cmdline_user_args().size() > 0 and OS.get_cmdline_user_args()[0].begins_with("--capture"):
		var cap = load("res://jeu/capture.gd").new()
		add_child(cap)
		cap.demarrer(self, OS.get_cmdline_user_args()[0].get_slice("=", 1))


func _unhandled_key_input(ev: InputEvent) -> void:
	if ev.pressed and not ev.echo and ev.keycode == KEY_SPACE and etape == "jeu" and calque_fenetres.get_child_count() == 0:
		_suivant()


# ----------------------------------------------------------------------------- barre du haut
func _barre() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(S.BARRE, Color("1f1915"), 0, 0, 14))
	var h := U.hbox(16)
	p.add_child(h)
	var marque := U.hbox(10)
	stats["pastille"] = U.pastille(S.COULEUR_JOUEUR, "M", 34)
	marque.add_child(stats["pastille"])
	var t := U.vbox(0)
	stats["nom"] = U.titre("Motor Empire", 22, S.PAPIER_CLAIR)
	t.add_child(stats["nom"])
	stats["sous"] = U.label("1950 – 1960", 14, Color("c9b994"))
	t.add_child(stats["sous"])
	marque.add_child(t)
	marque.custom_minimum_size.x = 220
	h.add_child(marque)
	var date := U.vbox(0)
	stats["date"] = U.titre("T1 1950", 30, Color("f3e3a6"))
	date.add_child(stats["date"])
	stats["reste"] = U.label("", 14, Color("c9b994"))
	date.add_child(stats["reste"])
	date.custom_minimum_size.x = 160
	h.add_child(date)
	for k in [["cash", "Trésorerie"], ["debt", "Dette et prêts"], ["profit", "Résultat du trimestre"], ["value", "Valeur de l'entreprise"], ["rival", "Concurrent en tête"]]:
		var v := U.vbox(0)
		stats[k[0] + "_l"] = U.label(k[1], 14, Color("c9b994"))
		v.add_child(stats[k[0] + "_l"])
		stats[k[0]] = U.label("—", 21, S.PAPIER_CLAIR, 700)
		v.add_child(stats[k[0]])
		v.custom_minimum_size.x = 128
		h.add_child(v)
	h.add_child(U.etire())
	var menu := U.hbox(6)
	menu.add_child(U.bouton("Sauver", func(): Jeu.sauver(), "Sauvegarde la partie en cours."))
	menu.add_child(U.bouton("Charger", _charger, "Reprend la dernière sauvegarde."))
	menu.add_child(U.bouton("Menu", _ecran_titre))
	h.add_child(menu)
	bouton_annee = U.bouton("Un an  ▶▶", _annee, "Joue quatre trimestres d'affilée ; s'arrête dès qu'un trimestre mérite votre attention.", 17)
	bouton_annee.custom_minimum_size = Vector2(110, 50)
	h.add_child(bouton_annee)
	bouton_decision = U.bouton("Décision  ▶|", _jusqua_decision, "Joue les trimestres jusqu'à ce qu'une décision vous attende : offre à étudier, modèle lancé, recherche aboutie, clients perdus, pertes, nouveau modèle concurrent… (trois ans au plus).", 17)
	bouton_decision.custom_minimum_size = Vector2(120, 50)
	h.add_child(bouton_decision)
	bouton_suivant = U.bouton_fort("Trimestre suivant  ▶", _suivant, S.BORDEAUX, 20)
	bouton_suivant.tooltip_text = "Raccourci : barre d'espace"
	bouton_suivant.custom_minimum_size = Vector2(210, 50)
	h.add_child(bouton_suivant)
	return p


func _maj() -> void:
	if not Jeu.en_cours():
		return
	var w := Jeu.world
	var c := Jeu.joueur
	stats["nom"].text = c.name if etape != "titre" else "Motor Empire"
	stats["date"].text = "Faillite" if Jeu.en_faillite() else (w.date() if not Jeu.finie() else "Fin 1960")
	stats["reste"].text = "trimestre %d sur %d" % [mini(w.t + 1, w.end_t), w.end_t]
	stats["pastille"].lettre = Jeu.initiale(c)
	stats["pastille"].queue_redraw()
	var j := etape == "jeu" or etape == "fin"
	stats["cash"].text = Fmt.money(c.cash) if j else "—"
	var prets := 0.0
	for pr_ in c.prets:
		prets += float(pr_["restant"])
	stats["debt"].text = Fmt.money(c.debt + prets) if j else "—"
	var pr: float = c.last.get("profit", 0.0)
	stats["profit"].text = (Fmt.money(pr) if c.last.has("profit") else "—") if j else "—"
	stats["profit"].add_theme_color_override("font_color", Color("9fd39a") if pr > 0 else (Color("f0a08f") if pr < 0 else S.PAPIER_CLAIR))
	stats["value"].text = Fmt.money(c.value()) if j else "—"
	var r := _meilleur_rival()
	stats["rival"].text = Fmt.money(r.value()) if (r and j) else "—"
	stats["rival_l"].text = ("Valeur " + Jeu.de(r.name)) if (r and j) else "Concurrent en tête"
	stats["rival_l"].tooltip_text = "Le concurrent le mieux valorisé."
	bouton_suivant.disabled = not j or Jeu.finie()
	bouton_annee.disabled = bouton_suivant.disabled
	bouton_decision.disabled = bouton_suivant.disabled
	_conseil()
	_decider()


# ----------------------------------------------------------------------------- navigation
func _navigation() -> Control:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(Color("e8dfcb"), S.BORD, 0, 0, 12))
	p.custom_minimum_size.x = 236
	nav = U.vbox(6)
	p.add_child(nav)
	for e in ECRANS:
		var b := U.bouton(e[1], aller.bind(e[0]), "", 18)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.toggle_mode = true
		b.custom_minimum_size.y = 46
		nav.add_child(b)
		boutons_nav[e[0]] = b
	nav.add_child(U.espace(10))
	# sous les boutons : « À décider » puis l'équipe, dans une zone qui défile si la place manque
	var bas := ScrollContainer.new()
	bas.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	bas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var pile := U.vbox(10)
	pile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(pile)
	nav.add_child(bas)
	var dp := U.panneau(Color("f7ecd2"), 12)
	decider = U.vbox(6)
	dp.add_child(decider)
	pile.add_child(dp)
	dp.visible = false
	var cp := U.panneau(Color("fbf6ea"), 12)
	var cv := U.vbox(4)
	cv.add_child(U.titre("Votre équipe", 17, S.BORDEAUX))
	conseil = U.vbox(6)
	cv.add_child(conseil)
	cv.add_child(U.bouton("Toute l'équipe", _annuaire, "", 15))
	cp.add_child(cv)
	pile.add_child(cp)
	return p


func aller(nom: String) -> void:
	if etape.begins_with("fondation") and not (nom == "ville" or (etape == "fondation_voiture" and nom == "conception")):
		return
	for k in ecrans:
		ecrans[k].visible = false
	if not ecrans.has(nom):
		for e in ECRANS:
			if e[0] == nom:
				var scr = load(e[2])
				var n: Control = scr.new()
				n.set_anchors_preset(Control.PRESET_FULL_RECT)
				zone.add_child(n)
				ecrans[nom] = n
	ecrans[nom].visible = true
	courant = nom
	for k in boutons_nav:
		boutons_nav[k].set_pressed_no_signal(k == nom)
	if ecrans[nom].has_method("rafraichir"):
		ecrans[nom].rafraichir()
	_conseil()


func _conseil() -> void:
	if conseil == null:
		return
	var c := Jeu.joueur
	var w := Jeu.world
	var lignes := []
	if etape == "titre":
		lignes.append(["Fondez votre constructeur en 1950 et faites mieux que %s d'ici à la fin de 1960." % Jeu.noms_rivaux(), ""])
	elif etape.begins_with("fondation"):
		lignes.append(["Suivez les étapes de la fondation. Rien n'est définitif : vous pourrez agrandir l'usine et ouvrir d'autres concessions.", ""])
	else:
		if c.last.has("profit") and c.last["profit"] < 0:
			var be := E.break_even(w, c)
			if be[1] > 0 and is_finite(be[2]):
				lignes.append(["Vous perdez de l'argent : vos charges fixes (%s par trimestre) demandent environ [b]%d ventes[/b] ; vous en prévoyez %d. Vendez plus (concessions, publicité, nouveau modèle) ou réduisez les frais." % [Fmt.money(be[0]), int(ceil(be[2])), int(round(be[3]))], "finances"])
		var manque := 0
		for m in c.active_models():
			manque += m.last.get("missed", 0)
		if c.last.get("util", 0.0) > 0.97 and manque > 0:
			lignes.append(["Votre usine tourne à plein et [b]%d clients[/b] sont repartis sans voiture : agrandissez-la." % manque, "production"])
		for m in c.active_models():
			if m.stock > 2.5 * maxf(1.0, m.last.get("sold", 0)) and m.stock > 40:
				lignes.append(["Les [b]%s[/b] s'accumulent en stock (%d) : baissez le prix ou passez en production manuelle." % [m.name, m.stock], "production"])
				break
		var neufs: Array = Jeu.nouveaux_programmes()
		if not neufs.is_empty():
			lignes.push_front(["Le bureau d'études peut maintenant travailler sur [b]%s[/b]." % ", ".join(neufs.map(func(x): return x.name)), "recherche"])
		if c.research == null and c.rd_budget > 0:
			lignes.append(["Votre budget de recherche ne finance aucun programme : choisissez-en un.", "recherche"])
		if c.rd_budget == 0 and w.t >= 2:
			lignes.append(["Aucune recherche en cours : vos concurrents finiront par déposer les brevets avant vous.", "recherche"])
		if c.debt > c.credit_line():
			lignes.append(["[color=#a33a2a][b]Dette au-delà de votre ligne de crédit[/b][/color] : quatre trimestres ainsi et c'est la faillite.", "finances"])
		for m in c.active_models():
			if m.q_style >= 24 and not m.pending and m.generation < D.MAX_GENERATIONS:
				lignes.append(["La [b]%s[/b] a six ans : un restylage la remettrait au goût du jour." % m.name, "catalogue"])
				break
		if c.active_models().size() == 1 and c.in_dev().is_empty() and w.t >= 4:
			lignes.append(["Une seule voiture au catalogue : une deuxième carrosserie toucherait d'autres clientèles.", "conception"])
		if lignes.is_empty():
			lignes.append(["Tout va bien. Comparez vos ventes à celles de %s quartier par quartier sur la carte." % Jeu.noms_rivaux(), ""])
	U.vider(conseil)
	var noms := {}
	for e in ECRANS:
		noms[e[0]] = e[1]
	for l in lignes.slice(0, 2):
		var qui: String = "maire" if etape == "titre" or etape.begins_with("fondation") else P.pour_ecran(l[1])
		conseil.add_child(_parole(qui, l[0], 15, 54))
		if l[1] != "" and etape == "jeu" and l[1] != courant:
			var b := U.bouton("→ " + noms[l[1]], aller.bind(l[1]), "", 15)
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			conseil.add_child(b)


## Un personnage qui parle : portrait, nom et fonction, puis son texte (BBCode).
func _parole(id: String, texte: String, taille: int = 16, cote: float = 72, largeur: float = 0.0) -> Control:
	var h := U.hbox(10)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", S.boite(Color("fbf6ea"), S.BORD, 1, 2, 2))
	cadre.add_child(U.image(P.portrait(id), Vector2(cote, cote)))
	cadre.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	h.add_child(cadre)
	var v := U.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(U.label(P.nom(id), taille, S.ENCRE, 700))
	v.add_child(U.label(P.fonction(id), taille - 2, S.ENCRE_DOUCE))
	var t := U.texte(texte, taille, largeur)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	if cote < 60:
		# colonne étroite (le panneau de l'équipe) : portrait et nom sur une ligne, le texte dessous
		v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		var pile := U.vbox(4)
		pile.add_child(h)
		pile.add_child(t)
		return pile
	v.add_child(t)
	return h


# ----------------------------------------------------------------------------- tour de jeu
func _suivant() -> void:
	if etape != "jeu" or Jeu.finie():
		return
	Jeu.trimestre_suivant()


## Joue jusqu'à quatre trimestres ; un rapport important arrête la série.
func _annee() -> void:
	_avancer(4)


## Jusqu'à la prochaine décision : comme « Un an », mais jusqu'à trois ans ; le rapport d'un trimestre qui
## compte (offre, lancement, recherche aboutie, clients perdus, pertes…) arrête la série.
func _jusqua_decision() -> void:
	_avancer(12)


func _avancer(n: int) -> void:
	if etape != "jeu" or Jeu.finie():
		return
	_rafale = n
	while _rafale > 0 and not Jeu.finie() and calque_fenetres.get_child_count() == 0:
		_rafale -= 1
		Jeu.trimestre_suivant()
	_rafale = 0


func _message(t: String, ok: bool) -> void:
	toast.text = t
	toast.add_theme_color_override("font_color", S.PAPIER_CLAIR if ok else Color("f6c7bb"))
	toast.visible = true
	toast.modulate.a = 1.0
	toast.reset_size()
	toast.position.x = (size.x - toast.size.x) / 2
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): toast.visible = false)


func _charger() -> void:
	fermer_fenetres()
	if Jeu.charger():
		etape = "jeu"
		_reconstruire_ecrans()
		aller("ville")
		_maj()


func _reconstruire_ecrans() -> void:
	for k in ecrans:
		ecrans[k].queue_free()
	ecrans = {}
	courant = ""


# ----------------------------------------------------------------------------- fenêtres
func fermer_fenetres() -> void:
	for ch in calque_fenetres.get_children():
		calque_fenetres.remove_child(ch)
		ch.queue_free()
	calque_fenetres.mouse_filter = Control.MOUSE_FILTER_IGNORE


## Ouvre une fenêtre centrée, sur un voile qui bloque le reste de l'écran.
func fenetre(contenu: Control, largeur: float = 760, voile: bool = true, ancre := Vector2(0.5, 0.5)) -> PanelContainer:
	if toast != null:
		toast.visible = false      # la bulle du trimestre précédent ne recouvre pas la fenêtre
	fermer_fenetres()
	Sons.jouer("papier", 0.7)
	if voile:
		var v := ColorRect.new()
		v.color = Color(0.08, 0.07, 0.06, 0.55)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		calque_fenetres.add_child(v)
		calque_fenetres.mouse_filter = Control.MOUSE_FILTER_STOP
	var p := U.panneau(S.PAPIER, 26)
	p.add_theme_stylebox_override("panel", S.boite(S.PAPIER, S.OR, 2, 8, 26))
	p.custom_minimum_size.x = largeur
	p.add_child(contenu)
	calque_fenetres.add_child(p)
	await get_tree().process_frame
	if not is_instance_valid(p) or not p.is_inside_tree():
		return p                   # fenêtre déjà refermée (deux fenêtres dans la même image)
	p.reset_size()
	p.position = (size - p.size) * ancre
	return p


var _etape_menu := "titre"


func _ecran_titre() -> void:
	if etape != "titre":
		_etape_menu = etape        # d'où l'on vient : le guide et les réglages ramènent ici sans le perdre
	var etape_avant := _etape_menu
	etape = "titre"
	_maj()
	var v := U.vbox(14)
	var t := U.titre("MOTOR EMPIRE", 54, S.BORDEAUX)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(t)
	var st := U.label("Constructeur automobile, 1950 – 1960", 22, S.ENCRE_DOUCE, 500)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	v.add_child(U.separateur())
	v.add_child(U.texte("Au sortir de la guerre, la France veut des voitures. Fondez votre marque, dessinez vos modèles, " +
			"ouvrez vos concessions quartier par quartier et faites mieux que [b]Montclair[/b], le constructeur populaire déjà installé, " +
			"et [b]Adler[/b], la marque de prestige.", 18))
	v.add_child(U.espace(6))
	var b1 := U.bouton_fort("Nouvelle partie", _fondation_usine, S.BORDEAUX, 22)
	b1.custom_minimum_size.y = 54
	v.add_child(b1)
	if etape_avant == "jeu":
		v.add_child(U.bouton("Revenir à la partie en cours", func(): etape = "jeu"; fermer_fenetres(); _maj(), "", 19))
	var b2 := U.bouton("Reprendre la partie sauvegardée", _charger, "", 19)
	b2.disabled = not Jeu.sauvegarde_existe()
	v.add_child(b2)
	v.add_child(U.bouton("Guide du joueur : ce qu'on peut faire, et ce que la démonstration ne fait pas", _guide, "", 18))
	# son : volume et coupure, gardés d'une partie à l'autre
	var hs := U.hbox(8)
	hs.add_child(U.label("Son", 18, S.ENCRE_DOUCE))
	var niveau := U.label("", 18, S.ENCRE, 700)
	niveau.custom_minimum_size.x = 150
	niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dire := func(): niveau.text = "coupé" if Sons.coupe else "%d %%" % int(round(Sons.volume * 100))
	dire.call()
	var moins := U.bouton("−", func(): Sons.coupe = false; Sons.volume = Sons.volume - 0.1; Sons.enregistrer(); dire.call())
	var plus := U.bouton("+", func(): Sons.coupe = false; Sons.volume = Sons.volume + 0.1; Sons.enregistrer(); dire.call())
	moins.custom_minimum_size.x = 50
	plus.custom_minimum_size.x = 50
	hs.add_child(moins)
	hs.add_child(niveau)
	hs.add_child(plus)
	hs.add_child(U.bouton("Couper / remettre", func(): Sons.coupe = not Sons.coupe; Sons.enregistrer(); dire.call()))
	v.add_child(hs)
	v.add_child(U.bouton("Quitter", func(): get_tree().quit(), "", 19))
	fenetre(v, 620, false, Vector2(0.5, 0.42))


## Guide du joueur : ce que chaque espace permet, et ce que la démonstration ne fait pas (encore).
const GUIDE := [
	["Le principe", "Vous dirigez un constructeur automobile de 1950 à 1960, dans une ville de six quartiers, face à [b]Montclair[/b] (bleu, populaire) et [b]Adler[/b] (prune, prestige). Le jeu avance [b]trimestre par trimestre[/b] : vous réglez ce que vous voulez, puis « Trimestre suivant ». « Un an » joue quatre trimestres ; « Décision » avance jusqu'à ce que quelque chose demande votre attention. À la fin de 1960, on compare la [b]valeur des entreprises[/b]. Une trésorerie à sec mène à la faillite."],
	["La ville", "· Toucher un [b]quartier[/b] : ses acheteurs, ce qu'ils attendent d'une voiture, qui leur en vend.\n· Toucher un [b]terrain à vendre[/b] : son adresse, sa portée (les quartiers d'où l'on vient jusqu'à lui), son prix, la prévision de ventes ; vous y ouvrez une concession. Une seule concession par quartier et par marque.\n· Toucher une [b]concession[/b] (la vôtre ou celle d'un concurrent) : ce qu'elle expose, ce qu'elle vend, ce qu'elle coûte ; vous pouvez fermer la vôtre.\n· Toucher une [b]usine[/b] : sa capacité et son taux d'utilisation.\n· Sans rien de sélectionné : votre marque (notoriété, réputation, image) et le [b]budget de publicité[/b].\n· Les voitures qui roulent sont celles qui ont été vendues, à la couleur de leur marque : la rue montre qui gagne le quartier."],
	["Conception", "Vous dessinez une voiture : [b]carrosserie[/b] (berline, break, coupé, citadine, utilitaire), [b]moteur[/b], [b]finition[/b], [b]options[/b], [b]prix[/b]. Le développement prend plusieurs trimestres et coûte cher. Une voiture vieillit : vous pouvez la [b]moderniser[/b] (retouche de style, autre moteur, autre finition) ou la [b]retirer[/b]. Les notes (confort, fiabilité, économie, prestige, performances, utilité) sont celles que comparent les acheteurs de chaque quartier."],
	["Catalogue et musée", "Toutes les voitures en vente, les vôtres et celles des concurrents, avec leurs notes et leurs prix ; et les modèles retirés."],
	["Production", "Par modèle : production [b]automatique[/b] (elle suit les ventes) ou [b]objectif[/b] fixé à la main ; le stock. Pour l'usine : [b]agrandir ou réduire[/b] la capacité (l'agrandissement arrive au trimestre suivant). Une usine pleine laisse partir des clients ; une usine à moitié vide coûte ses frais fixes."],
	["Recherche", "Un [b]budget[/b] par trimestre et un [b]programme[/b] à la fois. Une technologie aboutie améliore vos prochaines voitures ; le premier à aboutir dépose un [b]brevet[/b] (six trimestres d'exclusivité, puis les suivants paient une licence)."],
	["Finances et études", "Le compte de résultat, la trésorerie, la valeur de l'entreprise et son historique. Vous pouvez [b]emprunter[/b] (dans la limite de votre crédit) et commander une [b]étude de marché[/b] qui chiffre ce que chaque quartier pense de chaque voiture."],
	["Les interventions", "De temps en temps, un personnage vient vous proposer quelque chose : commande de flotte, prêt, modernisation de l'outillage, terrain cédé par la ville, transfert de technologie, match de presse, revendication du personnel. Chaque carte donne ses chiffres et son revers ; vous avez [b]deux trimestres[/b] pour répondre, et ne rien répondre vaut refus. Montclair et Adler reçoivent les mêmes offres."],
	["Ce que la démonstration ne fait pas encore", "· Une seule ville et onze années (1950–1960) ; deux concurrents.\n· L'[b]emplacement de l'usine[/b] est imposé ; seules les concessions se placent.\n· Pas d'atelier de réparation ni de service après-vente à gérer : la fiabilité joue sur la réputation et les frais de garantie, sans bâtiment.\n· Moderniser l'outillage, acheter un savoir-faire ou passer un essai de presse ne se décident [b]que lorsqu'un personnage le propose[/b] (prévu : ces décisions depuis les fenêtres de l'usine et de la recherche).\n· Les prix sont les mêmes dans toutes vos concessions ; pas de remises ni de promotions.\n· Pas de gestion du personnel au-delà des revendications ; pas d'exportation, de compétition ni de bourse.\n· L'apparence d'une voiture dépend de sa seule carrosserie ; sa couleur est celle de la marque.\n· Les montants sont en [b]francs[/b], à l'échelle du nouveau franc de 1960 pendant toute la partie : avant 1960, on comptait en anciens francs, cent fois plus (une petite voiture valait alors plus de 400 000 F).\n· Une seule sauvegarde (plus sa copie de secours).\n· Les sons sont synthétisés ; pas encore de musique.\n· Pas encore de didacticiel guidé : ce guide en tient lieu."],
]


func _guide() -> void:
	var v := U.vbox(10)
	v.add_child(U.titre("Guide du joueur", 30, S.BORDEAUX))
	var corps := U.vbox(12)
	for sec in GUIDE:
		corps.add_child(U.titre(sec[0], 21))
		corps.add_child(U.texte(sec[1], 17))
	v.add_child(_defilant(corps, size.y - 260))
	var h := U.hbox(10)
	h.add_child(U.bouton_fort("Retour au menu", _ecran_titre, S.VERT, 18))
	v.add_child(h)
	fenetre(v, 900)


# --- fondation : usine, puis deux quartiers, puis première voiture
var _nom_marque := "Minerva"
var _capacite := 200


func _fondation_usine() -> void:
	Jeu.nouvelle_partie(_nom_marque)
	_reconstruire_ecrans()
	etape = "fondation_usine"
	aller("ville")
	_maj()
	var v := U.vbox(12)
	v.add_child(U.titre("Fondez votre marque", 32, S.BORDEAUX))
	v.add_child(U.texte("Vous disposez de [b]%s[/b] pour l'usine, le développement de votre première voiture et les premiers mois d'exploitation." % Fmt.money(D.START_ENVELOPE), 18))
	var h := U.hbox(10)
	h.add_child(U.label("Nom de la marque", 18, S.ENCRE_DOUCE))
	var nom := LineEdit.new()
	nom.text = _nom_marque
	nom.max_length = 18
	nom.custom_minimum_size.x = 260
	nom.text_changed.connect(func(s): _nom_marque = s.strip_edges())
	h.add_child(nom)
	v.add_child(h)
	v.add_child(U.titre("Choisissez votre usine", 22))
	var cartes := U.hbox(12)
	var groupe := ButtonGroup.new()
	for tier in D.FACTORY_TIERS:
		var cap: int = tier[1]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = groupe
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(250, 150)
		b.button_pressed = cap == _capacite
		b.pressed.connect(func(): _capacite = cap)
		var cv := U.vbox(2)
		cv.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 14
		cv.offset_top = 10
		cv.offset_right = -10
		cv.add_child(U.titre(tier[0], 20))
		cv.add_child(U.label("%d voitures par trimestre" % cap, 17, S.ENCRE, 600))
		cv.add_child(U.label("Coût : %s" % Fmt.money(cap * D.FOUNDING_UNIT), 16, S.ENCRE_DOUCE))
		cv.add_child(U.label("Frais fixes : %s / trim." % Fmt.money(cap * D.FACTORY_FIXED), 16, S.ENCRE_DOUCE))
		var u := U.label(tier[2], 15, S.ENCRE_DOUCE)
		u.autowrap_mode = TextServer.AUTOWRAP_WORD
		cv.add_child(u)
		for ch in cv.get_children():
			ch.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(cv)
		cartes.add_child(b)
	v.add_child(cartes)
	v.add_child(U.texte("[i]Conseil : une usine trop grande coûte cher à faire tourner à vide ; une usine trop petite laisse partir des clients. Vous pourrez l'agrandir ou la réduire.[/i]", 16))
	v.add_child(U.titre("Difficulté", 22))
	var hd := U.hbox(10)
	var gd := ButtonGroup.new()
	var aide := U.texte("", 16)
	for k in ["facile", "normal", "difficile"]:
		var dd: Dictionary = D.DIFFICULTES.get(k, {})
		var bd := Button.new()
		bd.text = dd.get("nom", k)
		bd.toggle_mode = true
		bd.button_group = gd
		bd.focus_mode = Control.FOCUS_NONE
		bd.custom_minimum_size = Vector2(150, 44)
		bd.button_pressed = k == Jeu.difficulte
		bd.pressed.connect(func():
			Jeu.regler_difficulte(k)
			aide.text = "[i]%s[/i]" % dd.get("desc", ""))
		hd.add_child(bd)
	v.add_child(hd)
	aide.text = "[i]%s[/i]" % D.DIFFICULTES.get(Jeu.difficulte, {}).get("desc", "")
	v.add_child(aide)
	var suite := U.bouton_fort("Continuer : choisir deux quartiers", func():
		if _nom_marque == "" or _nom_marque.to_lower() in ["montclair", "adler"]:
			_message("Choisissez un autre nom de marque.", false)
			return
		_fondation_quartiers(), S.VERT, 19)
	v.add_child(suite)
	fenetre(v, 840)


func _fondation_quartiers() -> void:
	Jeu.joueur.name = _nom_marque
	Jeu.historique = {}
	for c in Jeu.world.companies:
		Jeu.historique[c.name] = []
	etape = "fondation_quartiers"
	fermer_fenetres()
	aller("ville")
	var ville = ecrans["ville"]
	ville.mode_fondation = true
	ville.choisis = []
	ville.lots_choisis = {}
	ville.carte.surlignes = []
	ville.selection = ""
	ville.rafraichir()
	_maj()
	var v := U.vbox(8)
	v.add_child(U.titre("Vos deux premières concessions", 22, S.BORDEAUX))
	var info := U.texte("Choisissez [b]deux terrains[/b], dans deux quartiers différents : touchez un quartier pour vous en approcher, puis un terrain encadré de blanc " +
			"(ou la liste à droite). La fondation paie %s par concession ; une meilleure adresse se paie en supplément. " % Fmt.money(D.DEALER_OPEN) +
			"Montclair (bleu) et Adler (prune) ont déjà pris leurs terrains.", 16, 560)
	v.add_child(info)
	var h := U.hbox(10)
	var choix := U.label("Aucun terrain choisi.", 17, S.ENCRE, 600)
	choix.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(choix)
	var ok := U.bouton_fort("Valider", func():
		var r := Jeu.commande({"cmd": "found", "capacity": _capacite, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()})
		if r["ok"]:
			ville.mode_fondation = false
			ville.carte.surlignes = []
			_fondation_voiture(), S.VERT, 18)
	ok.disabled = true
	h.add_child(ok)
	v.add_child(h)
	ville.fondation_change.connect(func(ch):
		ok.disabled = ch.size() != 2
		var sup: float = ville.supplement_fondation()
		choix.text = ("Choisis : " + " et ".join(ch.map(func(k): return D.DISTRICT[k].name)) + (" — supplément %s" % Fmt.money(sup) if sup >= 1.0 else "")
				+ (". Encore un terrain, dans un autre quartier." if ch.size() == 1 else "")) if not ch.is_empty() else "Aucun terrain choisi.")
	var vue := U.bouton("Voir toute la ville", func(): ville.carte.ajuster(); ville.carte.calque.queue_redraw())
	v.add_child(vue)
	fenetre(v, 620, false, Vector2(0.42, 0.02))


func _fondation_voiture() -> void:
	etape = "fondation_voiture"
	fermer_fenetres()
	Jeu.commande({"cmd": "market_study", "free": true}, false)
	aller("conception")
	ecrans["conception"].premiere_voiture()
	_maj()


## Appelé par l'écran de conception quand la première voiture est lancée.
func debut_partie() -> void:
	etape = "jeu"
	fermer_fenetres()
	aller("ville")
	_maj()
	var v := U.vbox(10)
	v.add_child(U.titre("Votre marque est née", 28, S.BORDEAUX))
	v.add_child(_parole("maire", "« Bienvenue en ville, %s ! La commune compte sur vous : des usines qui embauchent et des voitures dans nos rues. Montclair et Adler ont pris de l'avance ; à vous de jouer. »" % Jeu.joueur.name, 17, 84))
	v.add_child(U.texte(("[b]%s[/b] est en concession. Il vous reste %s.\n\n" +
			"Chaque trimestre : réglez vos prix, votre production et votre recherche, puis cliquez sur [b]Trimestre suivant[/b]. " +
			"Le moteur calcule alors les ventes, quartier par quartier, face à Montclair et Adler.\n\n" +
			"Pensez à lancer un programme de recherche (onglet Recherche) et à surveiller le conseiller, en bas à gauche.")
			% [Jeu.joueur.active_models()[0].name, Fmt.money(Jeu.joueur.cash)], 18))
	v.add_child(U.bouton_fort("C'est parti", fermer_fenetres, S.VERT, 19))
	fenetre(v, 640)


# --- rapport trimestriel
func _rapport(r: Dictionary) -> void:
	var important := Jeu.important(r)
	# le trimestre s'entend : la machine à écrire, puis la caisse (ou deux notes graves si l'on perd de l'argent),
	# et le téléphone quand quelqu'un a une offre à faire
	if _rafale <= 0 or important:
		Sons.jouer("trimestre", 0.8)
		Sons.jouer_dans("caisse" if r.get("profit", 0.0) >= 0 else "perte", 0.75, 0.8)
		if not O.pendantes(Jeu.world, Jeu.joueur).filter(func(o): return int(o.get("t", -9)) == Jeu.world.t).is_empty():
			Sons.jouer_dans("telephone", 1.7, 0.9)
	if not important and (_rafale > 0 or Jeu.rapports_importants):
		_message("%s : %d voitures vendues, résultat %s." % [r["date"], r["units"] + r.get("flottes", 0), Fmt.money(r["profit"])], true)
		return
	_rafale = 0
	var v := U.vbox(10)
	var entete := U.hbox()
	entete.add_child(U.titre(D.OFFRES["essai"]["journal"], 30, S.BORDEAUX))
	entete.add_child(U.etire())
	entete.add_child(U.label("Bilan du %s" % r["date"], 18, S.ENCRE_DOUCE, 600))
	v.add_child(entete)
	v.add_child(U.separateur())
	var corps := U.vbox(10)
	v.add_child(_defilant(corps, size.y - 300))
	var g := U.grille(6)
	for t in ["Modèle", "Produites", "Vendues", "Manquées", "En stock", "Prix"]:
		g.add_child(U.label(t, 15, S.ENCRE_DOUCE, 600))
	for l in r["lignes"]:
		g.add_child(U.label(l["name"], 17, S.ENCRE, 600))
		g.add_child(U.label(str(l["prod"]), 17))
		g.add_child(U.label(str(l["sold"]) + ((" (+%d flotte)" % l["flotte"]) if l.get("flotte", 0) > 0 else ""), 17, S.ENCRE, 700))
		g.add_child(U.label(str(l["missed"]), 17, S.NEGATIF if l["missed"] > 0 else S.ENCRE))
		g.add_child(U.label(str(l["stock"]), 17))
		g.add_child(U.label(Fmt.money(l["price"]), 17))
	corps.add_child(g)
	corps.add_child(U.separateur())
	var h := U.hbox(30)
	var col := U.vbox(4)
	col.add_child(U.ligne("Chiffre d'affaires", Fmt.money(r["revenue"])))
	col.add_child(U.ligne("Résultat", Fmt.money(r["profit"]), S.POSITIF if r["profit"] >= 0 else S.NEGATIF))
	col.add_child(U.ligne("Trésorerie", Fmt.money(r["cash"])))
	col.custom_minimum_size.x = 330
	h.add_child(col)
	var col2 := U.vbox(4)
	col2.add_child(U.ligne("Vos ventes", ("%d voitures, dont %d aux flottes" % [r["units"] + r["flottes"], r["flottes"]]) if r.get("flottes", 0) > 0 else "%d voitures" % r["units"]))
	for x in r.get("rivaux", [{"name": "Montclair", "units": r["rival_units"], "bankrupt": false}]):
		col2.add_child(U.ligne("Ventes " + Jeu.de(x["name"]), "faillite" if x["bankrupt"] else "%d voitures" % x["units"]))
	col2.custom_minimum_size.x = 330
	h.add_child(col2)
	corps.add_child(h)
	var voix: Array = P.paroles(r, Jeu)
	if not voix.is_empty():
		corps.add_child(U.separateur())
		var hv := U.hbox(24)
		for x in voix:
			var pv := _parole(x[0], ("« %s »" % x[1]) if not x[1].begins_with("«") else x[1], 16, 84, 300)
			pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hv.add_child(pv)
		corps.add_child(hv)
	var a_decider := Jeu.offres()
	if not a_decider.is_empty():
		corps.add_child(U.separateur())
		corps.add_child(U.titre("À décider", 19, S.BORDEAUX))
		for o in a_decider:
			corps.add_child(_carte_offre(o, 640))
	var nouvelles: Array = r["nouvelles"].filter(func(n): return not String(n).begins_with("Offre à étudier"))
	if not nouvelles.is_empty():
		corps.add_child(U.separateur())
		corps.add_child(U.titre("Nouvelles", 19))
		var txt := []
		for n in nouvelles.slice(0, 8):
			txt.append("• " + n)
		var nv := U.texte("\n".join(txt), 16)
		corps.add_child(nv)
	var bas := U.hbox(14)
	var cb := CheckBox.new()
	cb.text = "Ne m'interrompre que pour les trimestres importants"
	cb.tooltip_text = "Nouvelles qui vous concernent, modèle lancé par un concurrent, brevet, crise, clients perdus, passage en perte."
	cb.focus_mode = Control.FOCUS_NONE
	cb.button_pressed = Jeu.rapports_importants
	cb.toggled.connect(func(on): Jeu.rapports_importants = on)
	cb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(cb)
	var b := U.bouton_fort("Continuer" if not r["fin"] else "Voir le bilan final", func():
		fermer_fenetres()
		if r["fin"]:
			_fin(), S.VERT, 19)
	b.custom_minimum_size.x = 260
	bas.add_child(b)
	v.add_child(U.separateur())
	v.add_child(bas)
	fenetre(v, 820)


## Zone défilante pour le corps d'une fenêtre : elle prend la hauteur de son contenu, au plus hmax, et défile
## (molette ou doigt) au-delà ; l'en-tête et les boutons restent en place.
func _defilant(corps: Control, hmax: float) -> ScrollContainer:
	var sc := ScrollContainer.new()
	sc.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	corps.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sc.add_child(corps)
	sc.ready.connect(func(): _ajuster_defilant(sc, corps, maxf(hmax, 240.0)))
	return sc


func _ajuster_defilant(sc: ScrollContainer, corps: Control, hmax: float) -> void:
	for i in 2:      # le texte enrichi ne connaît sa hauteur qu'une fois mis en page
		await get_tree().process_frame
	if not is_instance_valid(sc):
		return
	sc.custom_minimum_size.y = minf(corps.get_combined_minimum_size().y, hmax)
	var p := sc.get_parent()
	while p != null and not (p is PanelContainer and p.get_parent() == calque_fenetres):
		p = p.get_parent()
	if p != null:
		p.reset_size()
		p.position = (size - p.size) * 0.5


## « À décider » : les offres en attente (avec un bouton pour répondre) et les échéances qui approchent.
func _decider() -> void:
	if decider == null:
		return
	U.vider(decider)
	var items: Array = Jeu.echeances() if etape == "jeu" else []
	decider.get_parent().visible = not items.is_empty()
	if items.is_empty():
		return
	decider.add_child(U.titre("À décider" if items[0][1] >= 0 else "Échéances", 17, S.BORDEAUX))
	for it in items.slice(0, 3):
		decider.add_child(U.texte(it[0], 14))
		if it[1] >= 0:
			var o := O.trouver(Jeu.world, Jeu.joueur, it[1])
			decider.add_child(U.bouton("Étudier l'offre", func(): _fenetre_offre(o), "", 15))
		elif it[2] != "":
			var e: String = it[2]
			decider.add_child(U.bouton("→ " + _nom_ecran(e), func(): aller(e), "", 14))
	if items.size() > 3:
		var reste := items.size() - 3
		decider.add_child(U.label("… et %d autre%s échéance%s" % [reste, "s" if reste > 1 else "", "s" if reste > 1 else ""], 13, S.ENCRE_DOUCE))


func _nom_ecran(e: String) -> String:
	for x in ECRANS:
		if x[0] == e:
			return x[1]
	return e


## Carte d'une offre : le personnage qui la porte, les chiffres, et les boutons de réponse. Après la réponse,
## les boutons laissent la place au résultat.
func _carte_offre(o: Dictionary, largeur: float = 0.0) -> Control:
	var w := Jeu.world
	var c := Jeu.joueur
	var ch := O.chiffres(w, c, o)
	var v := U.vbox(8)
	var parole := ""
	var details := []
	match o["type"]:
		"flotte":
			var corps: String = D.BODIES[o["body"]].name.to_lower() + "s"
			if o["client"] == "la commune":
				parole = "« La commune veut renouveler ses véhicules de service : %d %s à %s pièce, livrés en %d trimestres. Votre maison nous intéresse. »" % [int(o["qte"]), corps, Fmt.money(o["prix"]), int(o["delai"])]
			else:
				var pluriel: bool = String(o["client"]).begins_with("les ")
				parole = "« %s %s renouveler %s parc : %d %s à %s pièce, à livrer en %d trimestres. C'est une commande ferme. »" % [O._maj(o["client"]),
						"veulent" if pluriel else "veut", "leur" if pluriel else "son", int(o["qte"]), corps, Fmt.money(o["prix"]), int(o["delai"])]
			if ch.get("possible", false):
				details.append("Livrées par votre [b]%s[/b], environ %d par trimestre, prises sur la production avant les ventes en concession." % [ch["modele"], ch["par_trimestre"]])
				details.append("Marge par voiture livrée : [b]%s[/b] (contre %s au détail, après la commission de concession). Sur la commande : [b]%s[/b]." % [Fmt.money(ch["marge"]), Fmt.money(ch["marge_detail"]), Fmt.money(ch["total"])])
				if ch.has("successeur"):
					details.append("[color=#a33a2a]Attention : la %s remplacera la %s avant la fin de la commande et livrera les %d dernières voitures au même prix, soit %s de marge chacune. Le total ci-dessus en tient compte.[/color]" % [
							ch["successeur"], ch["modele"], ch["n_successeur"], Fmt.money(ch["marge_successeur"])])
				if ch["util"] >= 0.9:
					details.append("[color=#a33a2a]Votre usine tourne à %d %% : ces voitures manqueront à vos concessions, sauf si vous l'agrandissez.[/color]" % int(round(100 * ch["util"])))
				else:
					details.append("Votre usine tourne à %d %% : elle a de quoi les produire en plus." % int(round(100 * ch["util"])))
				details.append("[color=#6b5d4f]Voitures non livrées à l'échéance : %d %% du prix chacune, au plus %d %% de la commande.[/color]" % [int(round(100 * D.OFFRES["flotte"]["penalite"])), int(round(100 * D.OFFRES["flotte"]["penalite_plafond"]))])
		"pret":
			parole = "« Votre usine est pleine et des clients repartent sans voiture. La banque peut financer %d places de plus (%s) : prêt à %s %% par trimestre, remboursé en %d trimestres. »" % [int(o["places"]), Fmt.money(o["montant"]), Fmt.fr(100.0 * o["taux"], 1), int(o["echeances"])]
			details.append("L'agrandissement est commandé dès l'acceptation et l'usine grandit au trimestre suivant. Première échéance : environ [b]%s[/b] (capital et intérêts), puis un peu moins chaque trimestre ; intérêts sur toute la durée : [b]%s[/b]." % [Fmt.money(ch.get("echeance", 0.0)), Fmt.money(ch.get("interets", 0.0))])
			details.append("[color=#6b5d4f]À comparer : le découvert coûte %s %% par trimestre.[/color]" % Fmt.fr(D.INTEREST * 100, 1))
		"outillage":
			if o.get("extension", false):
				parole = "« Depuis l'agrandissement, %d places tournent encore avec l'ancien outillage. Pour %s, on les met au niveau du reste de l'usine : le coût de revient baisserait de %s %%. »" % [
						int(o["places"]), Fmt.money(o["cout"]), Fmt.fr(100.0 * ch.get("baisse", 0.0), 1)]
			else:
				parole = "« L'usine tourne à plein régime depuis deux trimestres. En modernisant l'outillage (%s), on baisserait le coût de revient de %s %% sur l'usine d'aujourd'hui. »" % [
						Fmt.money(o["cout"]), Fmt.fr(100.0 * ch.get("baisse", 0.0), 1)]
			var part_ch: int = int(round(100.0 * ch.get("chantier", 0.0)))
			if part_ch > 0:
				if ch.get("perte", 0.0) > 1000.0:
					details.append("Le chantier immobilise [b]%d %%[/b] de l'usine jusqu'à la fin du trimestre : avec votre stock et vos ventes actuels, environ %d %% des ventes seraient manquées, soit à peu près [b]%s[/b] de marge perdue." % [
							part_ch, int(round(100.0 * ch["part_perdue"])), Fmt.money(round(ch["perte"] / 1000.0) * 1000.0)])
				else:
					details.append("Le chantier immobilise [b]%d %%[/b] de l'usine jusqu'à la fin du trimestre ; votre stock suffit à servir les clients d'ici là." % part_ch)
			if ch.get("economie", 0.0) > 0:
				details.append("Au rythme actuel : environ [b]%s[/b] d'économie par trimestre, soit la dépense%s remboursée en [b]%d trimestres[/b] environ. Il reste %d trimestres avant la fin de la partie." % [
						Fmt.money(round(ch["economie"] / 100.0) * 100.0), " et le chantier" if ch.get("perte", 0.0) > 1000.0 else "", int(ceil(ch["retour"])), Jeu.world.end_t - Jeu.world.t])
			var couvertes: int = int(ch.get("places", c.capacity))
			if couvertes < c.capacity:
				details.append("[color=#a33a2a]Le devis porte sur %d places ; l'usine en compte maintenant %d : les %d autres resteront à équiper.[/color]" % [couvertes, c.capacity, c.capacity - couvertes])
			else:
				details.append("[color=#6b5d4f]Le gain vaut pour les %d places d'aujourd'hui : si l'usine s'agrandit, les nouvelles lignes devront être équipées à leur tour.[/color]" % couvertes)
			if not o.get("extension", false):
				details.append("[color=#6b5d4f]Modernisation n° %d sur %d. La dépense entre dans les frais du trimestre : elle n'ajoute rien à la valeur de l'usine.[/color]" % [c.outillage_n + 1, int(D.OFFRES["outillage"]["maxi"])])
		"transfert":
			var nom_tech: String = D.TECH[o["tech"]].name.to_lower()
			parole = "« Un constructeur étranger nous propose son savoir-faire : %s. Nous l'aurions tout de suite, pour %s. »" % [nom_tech, Fmt.money(o["prix"])]
			if ch.get("reste", 0.0) > 0:
				var n = ch["trimestres"]
				details.append("Seuls, il nous reste %s à financer, soit %s au budget de recherche actuel." % [Fmt.money(ch["reste"]),
						("environ %d trimestres" % int(n)) if is_finite(n) else "un temps indéfini (aucun budget)"])
			var rivaux: Array = o.get("rivaux", [])
			if not rivaux.is_empty():
				details.append("[color=#a33a2a]On dit que %s y travaille aussi : le premier arrivé dépose le brevet (%d trimestres d'exclusivité, puis licence).[/color]" % [" et ".join(rivaux), D.EXCLU_Q])
			details.append("[color=#6b5d4f]La technologie est acquise dès l'acceptation (et le brevet, si personne ne l'a déposé) ; le prix est payé avec les frais du trimestre.[/color]")
		"essai":
			var pr: String = ch.get("pronostic", "serré")
			parole = "« %s prépare un match : votre %s (%s) contre %s (%s). Nous avons essayé les deux le trimestre dernier. %s Vous nous confiez une voiture pour les photos ? »" % [
					D.OFFRES["essai"]["journal"], o["modele"], Fmt.money(o.get("prix", 0.0)), O.voiture(o["rival_modele"], o["rival"]), Fmt.money(o["rival_prix"]),
					{"favori": "Entre nous, la vôtre part favorite.", "outsider": "Entre nous, la vôtre part outsider.", "serré": "Entre nous, ce sera serré."}[pr]]
			details.append("Pronostic de la rédaction : [b]%s[/b], soit environ %d chances sur 10 de l'emporter. Gagné, la réputation de la marque monte de %d points ; perdu, elle baisse d'autant. L'effet s'estompe peu à peu (de moitié en un an et demi environ)." % [
					pr, int(round(10 * ch.get("proba", 0.5))), int(D.OFFRES["essai"]["points"])])
			details.append("[color=#6b5d4f]La rédaction juge comme les acheteurs : confort, fiabilité, économie, réputation de la marque et prix. Les essais sont faits aux prix du trimestre écoulé : changer un prix maintenant n'y change rien. Les deux voitures sont au catalogue.[/color]")
		"terrain":
			parole = "« La ville veut voir du commerce %s. Je peux vous céder %s pour %s au lieu de %s, si vous y ouvrez une concession maintenant. »" % [
					O.dans(o["district"]), O.nom_terrain(o).replace("son meilleur", "notre meilleur"), Fmt.money(o["prix"]), Fmt.money(o["prix_normal"])]
			if ch.get("libre", false):
				details.append("Prévision : environ %d clients de plus par trimestre, dont %d que l'usine peut servir, soit [b]%s[/b] de marge par trimestre après les frais de la concession (%s par trimestre)." % [
						int(round(ch["clients"])), int(round(ch["possibles"])), Fmt.money(round(ch["marge"] / 1000.0) * 1000.0), Fmt.money(ch["frais"])])
				if ch["marge"] <= 0:
					details.append("[color=#a33a2a]À ce jour, la concession ne couvrirait pas ses frais.[/color]")
				if ch.get("notoriete", 0.0) > 0.005 and ch.get("possibles_terme", 0.0) < 0.5:
					details.append("À terme, une concession de plus fait connaître la marque (notoriété +%d points) ; mais l'usine tourne déjà à plein : ce gain ne servirait qu'avec une usine plus grande." % int(round(100.0 * ch["notoriete"])))
				elif ch.get("notoriete", 0.0) > 0.005 and absf(ch["marge_terme"] - ch["marge"]) >= 1000.0:
					details.append("À terme, une concession de plus fait connaître la marque (notoriété +%d points, en un an environ), dans tous les quartiers : la marge passerait alors à environ [b]%s[/b] par trimestre%s." % [
							int(round(100.0 * ch["notoriete"])), Fmt.money(round(ch["marge_terme"] / 1000.0) * 1000.0),
							(", dont %d clients que l'usine peut servir" % int(round(ch["possibles_terme"]))) if ch["possibles_terme"] < ch["clients_terme"] - 0.5 else ""])
				details.append("[color=#6b5d4f]Prévision faite avec vos voitures d'aujourd'hui : une nouvelle voiture la changera.[/color]")
			details.append("[color=#6b5d4f]Décliner ne change rien : le terrain reste à vendre, au prix normal.[/color]")
		"revendication":
			parole = "« La maison gagne de l'argent et les ateliers tournent à plein. Le personnel demande une prime exceptionnelle de %s. Je vous le dis franchement : sans un geste de la direction, je ne réponds pas des ateliers. »" % Fmt.money(o["prime"])
			details.append("Accordée, la prime est versée ce trimestre et entre dans ses frais.")
			var g := int(round(100 * float(D.OFFRES["revendication"]["greve"])))
			if ch.get("part_perdue", 0.0) > 0.005:
				details.append("Refusée, ou laissée sans réponse : environ [b]%d %%[/b] de risque de grève. Pendant un trimestre, l'usine perdrait %d %% de sa capacité et %d %% du stock resterait bloqué ; avec votre stock et vos ventes actuels, environ %d %% des ventes seraient manquées, soit à peu près [b]%s[/b] de marge perdue." % [
						int(round(100 * ch.get("risque", 0.0))), g, g, int(round(100 * ch.get("part_perdue", 0.0))), Fmt.money(round(ch.get("perte", 0.0) / 1000.0) * 1000.0)])
			else:
				details.append("Refusée, ou laissée sans réponse : environ [b]%d %%[/b] de risque de grève. Pendant un trimestre, l'usine perdrait %d %% de sa capacité et %d %% du stock resterait bloqué ; avec votre stock et vos ventes actuels, vous pourriez encore servir vos clients." % [
						int(round(100 * ch.get("risque", 0.0))), g, g])
			details.append("[color=#6b5d4f]En moyenne, refuser coûte environ %s ; mais ce n'est qu'une moyenne, et une usine plus chargée ou un stock plus bas la feraient monter.[/color]" % Fmt.money(round(ch.get("esperance", 0.0) / 1000.0) * 1000.0))
	if o["type"] == "flotte" and not (o.get("de", []) as Array).is_empty():
		details.push_front("[i]Commande d'abord proposée à %s, qui n'y a pas donné suite.[/i]" % " puis à ".join(o["de"]))
	v.add_child(_parole(o["qui"], parole, 16, 84, largeur))
	if not details.is_empty():
		v.add_child(U.texte("\n".join(details), 15, largeur))
	var reste := O.tours_restants(w, o)
	var bas := U.hbox(10)
	var etat := U.texte("[i]%s[/i]" % ("Dernier trimestre pour répondre." if reste <= 1 else "Vous avez deux trimestres pour répondre."), 14)
	etat.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(etat)
	var oui := U.bouton_fort("Accepter", func(): pass, S.VERT, 17)
	var non := U.bouton("Décliner", func(): pass, "", 17)
	oui.custom_minimum_size.x = 160
	non.custom_minimum_size.x = 140
	var refus := O.impossible(w, c, o)
	oui.disabled = refus != ""
	if refus != "":
		oui.tooltip_text = refus
		etat.text = "[i]%s[/i] [color=#a33a2a]%s[/color]" % ["Dernier trimestre pour répondre." if reste <= 1 else "Vous avez deux trimestres pour répondre.", refus]
	var repondre := func(accepte: bool):
		var r := Jeu.repondre(int(o["id"]), accepte)
		oui.visible = false
		non.visible = false
		etat.text = ("[b]%s[/b]" % r["message"]) if r.get("ok", false) else ("[color=#a33a2a]%s[/color]" % r["message"])
		_maj()
	oui.pressed.connect(func(): repondre.call(true))
	non.pressed.connect(func(): repondre.call(false))
	bas.add_child(non)
	bas.add_child(oui)
	v.add_child(bas)
	return v


func _fenetre_offre(o: Dictionary) -> void:
	if o.is_empty():
		return
	var v := U.vbox(12)
	v.add_child(U.titre("Une offre à étudier", 28, S.BORDEAUX))
	v.add_child(_carte_offre(o, 640))
	var b := U.bouton("Fermer", fermer_fenetres, "", 16)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, 760)


## Toute l'équipe : ce que chacun dirait si on venait le voir maintenant.
func _annuaire() -> void:
	var v := U.vbox(12)
	v.add_child(U.titre("Votre équipe", 28, S.BORDEAUX))
	v.add_child(U.texte("[i]Ce que chacun vous dirait aujourd'hui, d'après la situation de l'entreprise et de la ville.[/i]", 15))
	var corps := GridContainer.new()
	corps.columns = 2
	corps.add_theme_constant_override("h_separation", 26)
	corps.add_theme_constant_override("v_separation", 16)
	for id in P.ORDRE:
		var pv := _parole(id, P.etat(id, Jeu), 15, 72, 390)
		pv.custom_minimum_size.x = 470
		corps.add_child(pv)
	v.add_child(_defilant(corps, size.y - 280))
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 18)
	b.custom_minimum_size.x = 220
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, 1000)


## Le concurrent le mieux valorisé (hors faillite).
func _meilleur_rival() -> T.Company:
	var best: T.Company = null
	for x in Jeu.rivaux():
		if not x.bankrupt and (best == null or x.value() > best.value()):
			best = x
	return best


func _fin() -> void:
	if not Jeu.finie() or calque_fenetres.get_child_count() > 0:
		return
	etape = "fin"
	_maj()
	var c := Jeu.joueur
	var r := _meilleur_rival()
	var v := U.vbox(12)
	var gagne := not c.bankrupt and (r == null or c.value() > r.value())
	var autres := []
	for x in Jeu.rivaux():
		autres.append("%s vaut [b]%s[/b]" % [x.name, "zéro (faillite)" if x.bankrupt else Fmt.money(x.value())])
	var phrase_rivaux := " ; ".join(autres)
	if c.bankrupt:
		v.add_child(U.titre("Faillite au %s" % Jeu.dernier_rapport.get("date", Jeu.world.date()), 32, S.BORDEAUX))
		v.add_child(U.texte(("Votre dette est restée quatre trimestres de suite au-delà de votre ligne de crédit : les banques ont fermé les comptes de [b]%s[/b]. " +
				"%s.\n\nLa prochaine fois, surveillez le conseiller et la ligne de crédit (Finances), et réduisez les frais fixes avant que la trésorerie ne s'épuise.")
				% [c.name, phrase_rivaux], 18))
	else:
		v.add_child(U.titre("Fin 1960 : le bilan", 32, S.BORDEAUX))
		v.add_child(U.texte(("[b]%s[/b] vaut [b]%s[/b] ; %s.\n" +
				("Vous finissez en tête : bravo." if gagne else "%s garde l'avantage cette fois-ci." % (r.name if r else "")))
				% [c.name, Fmt.money(c.value()), phrase_rivaux], 19))
	var G = load("res://jeu/graphique.gd")
	var gr: Control = G.new()
	gr.custom_minimum_size = Vector2(700, 260)
	gr.series = [[c.name, Jeu.historique.get(c.name, []), S.COULEUR_JOUEUR]]
	for x in Jeu.rivaux():
		gr.series.append([x.name, Jeu.historique.get(x.name, []), Jeu.couleur(x)])
	gr.titre = "Valeur de l'entreprise"
	v.add_child(gr)
	var vendues := 0
	for m in c.models:
		vendues += m.sold_total
	v.add_child(U.ligne("Voitures vendues" + ("" if c.bankrupt else " en onze ans"), Fmt.entier(vendues)))
	v.add_child(U.ligne("Modèles lancés", str(c.models.size())))
	var h := U.hbox(10)
	h.add_child(U.bouton("Voir la partie", fermer_fenetres))
	h.add_child(U.bouton_fort("Nouvelle partie", _fondation_usine, S.BORDEAUX))
	v.add_child(h)
	fenetre(v, 780)
