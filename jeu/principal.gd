# Écran principal : barre du haut, navigation entre les six espaces, fenêtres (fondation,
# rapport trimestriel, fin de partie) et messages.
extends Control

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Cf = preload("res://moteur/carrefours.gd")
const En = preload("res://moteur/encheres.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const P = preload("res://jeu/personnages.gd")
const O = preload("res://moteur/offres.gd")
const K = preload("res://moteur/coups.gd")
const R = preload("res://moteur/reseau.gd")
const Carte = preload("res://jeu/carte.gd")

const ECRANS := [
	["ville", "Ville", "res://jeu/ecrans/ville.gd"],
	["conception", "Dessiner une voiture", "res://jeu/ecrans/conception.gd"],
	["catalogue", "Catalogue et musée", "res://jeu/ecrans/catalogue.gd"],
	["production", "Production", "res://jeu/ecrans/production.gd"],
	["recherche", "Recherche", "res://jeu/ecrans/recherche.gd"],
	["finances", "Les comptes", "res://jeu/ecrans/finances.gd"],
	["banque", "La banque", "res://jeu/ecrans/banque.gd"],
	["etude", "Étude de marché", "res://jeu/ecrans/etude.gd"],
	["reseau", "Vos concessions", "res://jeu/ecrans/reseau.gd"],
	["publicite", "Publicité et image", "res://jeu/ecrans/publicite.gd"],
	["etranger", "À l'étranger", "res://jeu/ecrans/etranger.gd"],
	["concurrents", "Concurrents et ville", "res://jeu/ecrans/concurrents.gd"],
	["cap", "Votre cap", "res://jeu/ecrans/cap.gd"],
	["equipe", "Votre équipe", "res://jeu/ecrans/equipe.gd"],
]
## La ville reste à l'écran ; chaque bâtiment s'ouvre en fenêtre par-dessus, avec ses onglets.
## [clef, nom sur la barre, titre de la fenêtre, onglets (clefs d'ECRANS)]
## 0.12a1 : huit entrées sur la barre, dans l'ordre où l'on dirige — Ville, Direction, Études, Usine, Commerce,
## Catalogue, Finances, Journal. « Direction » réunit ce qui était épars : le cap de la carrière et le classement,
## l'équipe (c'était un bouton à part), les concurrents (c'était un onglet des concessions).
const FENETRES := [
	["direction", "Direction", "Direction %s", ["cap", "equipe", "concurrents"]],
	["etudes", "Études", "Bureau d'études", ["conception", "recherche"]],
	["usine", "Usine", "Usine %s", ["production"]],
	["reseau", "Commerce", "Commerce %s", ["reseau", "publicite", "etranger"]],
	["catalogue", "Catalogue", "Catalogue et musée", ["catalogue"]],
	["finances", "Finances", "Banque et comptes", ["finances", "banque", "etude"]],
]
## 0.12a1 : les quatre lectures de la carte. [clef, nom, explication]
## 0.14a1 (audit de la 0.13a1) : elles portent le nom de ce qu'on y lit — Ventes, Production, Parts de marché — et plus
## celui des services de la barre (Commerce était à la fois un bouton de la barre et une lecture de la carte).
const LECTURES := [
	["ville", "Vue normale", "La ville telle qu'elle est : les quartiers, les usines, les concessions."],
	["commerce", "Ventes", "Vos ventes quartier par quartier, vos concessions, les terrains à vendre."],
	["industrie", "Production", "Les usines : capacité, utilisation, ateliers, stock."],
	["concurrence", "Parts de marché", "Qui vend quoi dans chaque quartier, et qui tient chaque quartier."],
]

var barre: PanelContainer
var zone: Control
var ecrans := {}
var boutons_nav := {}             # barre des bâtiments : clef de fenêtre (ou « ville ») -> bouton
var courant := ""                 # écran affiché : « ville », ou l'onglet ouvert d'une fenêtre
var fenetre_ouverte := ""         # clef de FENETRES, ou "" quand on est dans la ville
var cadre: Control                # la fenêtre de bâtiment et son voile
var hote: Control                 # où se posent les écrans des onglets
var titre_cadre: Label
var sous_titre_cadre: Label
var pastille_cadre: Control
var onglets: HBoxContainer
var retour_ville: Button
var barre_bas: PanelContainer
var lectures: HBoxContainer       # 0.12a1 : les lectures de la carte, en haut de la ville
var boutons_lecture := {}
var cote: VBoxContainer           # à gauche de la ville : « À décider » et l'équipe
var cote_defile: ScrollContainer
var cote_replie: Button           # colonne repliée : un bouton qui dit ce qu'elle contient
var contemplation := false        # « Contempler » : la ville seule, sans interface
var _sortie_contemplation: Button
var _onglet_de := {}              # fenêtre -> dernier onglet ouvert
var bandeau_guide: PanelContainer  # première année guidée : l'étape en cours, sous la barre du haut
var _guide_vu := {}               # ce que le joueur a déjà fait pendant l'étape en cours (fenêtres ouvertes…)
var _guide_affiche := ""          # ce que le bandeau montre : numéro d'étape, ou « lecon:<id> »
var _lecon_cle := ""              # trimestre et nombre de leçons vues pour lesquels _lecon a été cherchée
var _lecon: Array = []            # leçon à donner : [id, personnage, titre, texte, [bouton, action]], ou []
var _guide_horloge := 0.0
var calque_fenetres: Control
var barre_annuler: PanelContainer     # 0.10a23 : « Annuler » la dernière dépense, une douzaine de secondes
var _fondu_annuler: Tween
var bulle: PanelContainer             # 0.10a23 : l'infobulle au doigt (appui long)
var _bulle_texte: RichTextLabel
var _appui_pos := Vector2.ZERO
var _appui_t := -1.0                  # secondes depuis que le doigt est posé ; -1 : pas d'appui
var _appui_montre := false
var toast: Label
var conseil: VBoxContainer
var cap: VBoxContainer            # 0.10a24 : le cap de carrière et les deux ambitions, dans la colonne de gauche
var _cap_panneau: PanelContainer
const Carriere = preload("res://jeu/carriere.gd")
const Defis = preload("res://jeu/defis.gd")
const Attention = preload("res://jeu/attention.gd")
const Avenir = preload("res://jeu/avenir.gd")
const Dc = preload("res://moteur/declin.gd")
const Rivaux = preload("res://jeu/rivaux.gd")
const Triomphes = preload("res://jeu/triomphes.gd")
const Sl = preload("res://moteur/salon.gd")
const Evenements = preload("res://jeu/evenements.gd")
var stats := {}
var bouton_suivant: Button
var boutons_vitesse: Array = []
const VITESSES := [["❚❚", "Pause (barre d'espace)"], ["▶", "Temps normal : un mois toutes les 8 secondes"],
		["▶▶", "Rapide : un mois toutes les 4 secondes"], ["▶▶▶", "Très rapide : un mois toutes les 1,5 seconde"]]
const SECONDES_MOIS := [0.0, 8.0, 4.0, 1.5]
## 0.11a5 : l'allure des passants, des voitures, du train… à chaque vitesse. Moins que le temps lui-même (×5 en très
## rapide) : au-delà, la rue devient illisible.
const ALLURES := [0.0, 1.0, 1.8, 3.0]
var ville_vive := false          # outils et tests : la ville s'anime même quand le temps est arrêté
const MOIS := ["Janvier", "Février", "Mars", "Avril", "Mai", "Juin", "Juillet", "Août", "Septembre", "Octobre", "Novembre", "Décembre"]
var vitesse := 0                 # 0 : pause ; 1 à 3 : le temps avance seul
var _vitesse_avant := 1          # reprise après la pause de la barre d'espace
var pause_de_reglage := false     # 0.10a21 : le temps s'est arrêté de lui-même pendant un réglage (bouton « Reprendre »)
var bouton_reprendre: Button
var mois := 0                    # mois écoulés dans le trimestre en cours (0 à 2) ; les comptes tombent au troisième
var _horloge := 0.0
var _en_continu := false         # le trimestre a été bouclé par le temps qui passe (pas par « Trimestre suivant »)
var bouton_annee: Button
var bouton_decision: Button
var decider: VBoxContainer          # panneau « À décider »
var _rafale := 0               # trimestres encore à jouer d'affilée (« Avancer d'un an »)
var _serie_annee := false      # la série en cours est « Un an » : seules les urgences l'arrêtent
var _serie: Array = []         # rapports des trimestres joués d'affilée, pour le journal de fin de série
var etape := "titre"           # titre, fondation_usine, fondation_quartiers, fondation_voiture, jeu


func _ready() -> void:
	add_to_group("principal")
	get_tree().node_added.connect(_laisser_defiler)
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
	bandeau_guide = PanelContainer.new()
	bandeau_guide.add_theme_stylebox_override("panel", S.boite(Color("f7ecd2"), S.OR, 2, 0, 10))
	bandeau_guide.visible = false
	racine.add_child(bandeau_guide)
	zone = Control.new()
	zone.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	zone.size_flags_vertical = Control.SIZE_EXPAND_FILL
	zone.clip_contents = true
	racine.add_child(zone)
	_cote()
	_cadre()
	_barre_bas()

	calque_fenetres = Control.new()
	calque_fenetres.set_anchors_preset(Control.PRESET_FULL_RECT)
	calque_fenetres.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(calque_fenetres)
	toast = U.label("", 18, S.PAPIER_CLAIR, 600)
	toast.add_theme_stylebox_override("normal", S.boite(Color(0.16, 0.13, 0.11, 0.92), S.OR, 1, 6, 14))
	toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
	toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
	toast.position.y = 88              # 0.16a4 : sous la barre du haut ; en bas, il recouvrait le grand bouton des fenêtres
	toast.visible = false
	toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(toast)

	barre_annuler = PanelContainer.new()
	barre_annuler.add_theme_stylebox_override("panel", S.boite(Color(0.16, 0.13, 0.11, 0.94), S.OR, 1, 8, 10))
	barre_annuler.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barre_annuler.grow_horizontal = Control.GROW_DIRECTION_BOTH
	barre_annuler.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barre_annuler.position.y -= 176
	barre_annuler.visible = false
	var ha := U.hbox(14)
	ha.add_child(U.label("Un toucher de trop ?", 17, S.PAPIER_CLAIR))
	ha.add_child(U.bouton_fort("Annuler cette dépense", annuler_depense, S.BORDEAUX, 18))
	barre_annuler.add_child(ha)
	add_child(barre_annuler)
	bandeau_ville = PanelContainer.new()
	bandeau_ville.add_theme_stylebox_override("panel", S.boite(Color(0.16, 0.13, 0.11, 0.94), S.OR, 1, 8, 10))
	bandeau_ville.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bandeau_ville.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bandeau_ville.position.y = 172
	bandeau_ville.visible = false
	add_child(bandeau_ville)
	bulle = PanelContainer.new()
	bulle.add_theme_stylebox_override("panel", S.boite(Color("fffaf0"), S.ENCRE_DOUCE, 2, 8, 16))
	bulle.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulle.visible = false
	bulle.z_index = 50
	_bulle_texte = U.texte("", 18, 460)
	_bulle_texte.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bulle.add_child(_bulle_texte)
	add_child(bulle)

	Jeu.change.connect(_maj)
	Jeu.message.connect(_message)
	Jeu.reglage.connect(func(): if fenetre_ouverte != "": pause_reglage())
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
		_regler_vitesse(0 if vitesse > 0 else maxi(1, _vitesse_avant))       # pause, ou reprise à la vitesse d'avant


# ----------------------------------------------------------------------------- barre du haut
func _barre() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(S.BARRE, Color("1f1915"), 0, 0, 14))
	var h := U.hbox(12)
	p.add_child(h)
	var marque := U.hbox(10)
	stats["pastille"] = U.pastille(S.COULEUR_JOUEUR, "M", 38)
	marque.add_child(stats["pastille"])
	var t := U.vbox(0)
	stats["nom"] = U.titre("Motor Empire", 22, S.PAPIER_CLAIR)
	t.add_child(stats["nom"])
	stats["sous"] = U.label("1950 – 1960", 14, Color("c9b994"))
	t.add_child(stats["sous"])
	marque.add_child(t)
	marque.custom_minimum_size.x = 220
	# 0.10a3 : la marque mène au bureau du président
	marque.mouse_filter = Control.MOUSE_FILTER_STOP
	marque.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	marque.tooltip_text = "Votre bureau : téléphone, journal, grand livre, carte de la ville, trophées…"
	marque.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT:
			bureau()
		elif ev is InputEventScreenTouch and ev.pressed:
			bureau())
	h.add_child(marque)
	var date := U.vbox(0)
	stats["date"] = U.titre("T1 1950", 30, Color("f3e3a6"))
	date.add_child(stats["date"])
	stats["reste"] = U.label("", 14, Color("c9b994"))
	date.add_child(stats["reste"])
	date.custom_minimum_size.x = 160
	h.add_child(date)
	# 0.10a23 : libellés courts et lisibles ; la dette ne s'affiche que s'il y en a, le concurrent s'il reste la place
	# 0.12a1 : barre allégée — la valeur de l'entreprise et celle du concurrent de tête laissent la place au classement
	# (un toucher ouvre la Direction, où tout le détail se trouve) ; « Contempler » a rejoint les lectures de la carte
	for k in [["cash", "Trésorerie"], ["debt", "Dette"], ["profit", "Résultat"], ["rang", "Classement"], ["value", "Valeur"], ["rival", "En tête"]]:
		var v := U.vbox(0)
		stats[k[0] + "_l"] = U.label(k[1], 14, Color("c9b994"))
		v.add_child(stats[k[0] + "_l"])
		stats[k[0]] = U.label("—", 21, S.PAPIER_CLAIR, 700)
		v.add_child(stats[k[0]])
		v.custom_minimum_size.x = 112
		stats[k[0] + "_col"] = v
		h.add_child(v)
	stats["profit_l"].tooltip_text = "Le résultat net du dernier trimestre."
	stats["value_l"].tooltip_text = "La valeur de l'entreprise : c'est elle qui vous classe face aux concurrents."
	stats["value_col"].visible = false
	stats["rival_col"].visible = false
	var col_rang: Control = stats["rang_col"]
	col_rang.mouse_filter = Control.MOUSE_FILTER_STOP
	col_rang.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	col_rang.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and ev.pressed):
			aller("cap"))
	h.add_child(U.etire())
	var options := U.bouton("☰", _options, "Sauvegarder, charger, son, saisons, guide, menu principal (touche Échap).", 17)
	options.custom_minimum_size = Vector2(84, 62)
	h.add_child(options)
	# le temps : pause et trois vitesses ; il avance mois par mois, les comptes tombent à la fin de chaque trimestre
	var temps := U.hbox(10)          # écartés : un doigt ne passe plus de la pause à la vitesse maximale
	bouton_reprendre = U.bouton_fort("Reprendre ▶", func(): _regler_vitesse(maxi(1, _vitesse_avant)), S.VERT, 17)
	bouton_reprendre.tooltip_text = "Le temps est arrêté : il reprend à la vitesse d'avant (barre d'espace)."
	bouton_reprendre.custom_minimum_size = Vector2(160, 62)
	bouton_reprendre.visible = false
	temps.add_child(bouton_reprendre)
	boutons_vitesse = []
	for k in VITESSES.size():
		var bv := U.bouton(VITESSES[k][0], _regler_vitesse.bind(k), VITESSES[k][1], 18)
		bv.toggle_mode = true
		bv.custom_minimum_size = Vector2(64, 62)
		if k == 0:
			bv.text = "❚❚  Pause"
			bv.custom_minimum_size.x = 160
		temps.add_child(bv)
		boutons_vitesse.append(bv)
	h.add_child(temps)
	# gardés pour les tests et les captures, plus dans la barre
	bouton_annee = U.bouton("Un an  ▶▶", _annee)
	bouton_decision = U.bouton("Décision  ▶|", _jusqua_decision)
	bouton_suivant = U.bouton_fort("Trimestre suivant  ▶", _suivant, S.BORDEAUX, 18)
	bouton_suivant.tooltip_text = "Termine le trimestre tout de suite : les comptes tombent. Barre d'espace : pause ou reprise du temps."
	bouton_suivant.custom_minimum_size = Vector2(200, 62)
	h.add_child(bouton_suivant)
	return p


func _maj() -> void:
	Jeu.mois = mois
	_interface_titre()
	_maj_cote()
	if not Jeu.en_cours():
		return
	var w := Jeu.world
	var c := Jeu.joueur
	stats["nom"].text = c.name if etape != "titre" else "Motor Empire"
	stats["sous"].text = "1950 – %d" % Jeu.annee_fin()
	stats["date"].text = "Faillite" if Jeu.en_faillite() else (_date_mois(w) if not Jeu.finie() else "Fin %d" % Jeu.annee_fin())
	var sais: String = Carte.saison_de(w)
	stats["reste"].text = ("%s · " % Carte.NOMS_SAISONS[sais] if sais != "" else "") + "trimestre %d sur %d" % [mini(w.t + 1, w.end_t), w.end_t]
	stats["pastille"].lettre = Jeu.initiale(c)
	stats["pastille"].couleur = Jeu.couleur(c) if etape != "titre" else S.COULEUR_JOUEUR
	stats["pastille"].embleme = Jeu.texture_embleme() if etape != "titre" else null
	stats["pastille"].queue_redraw()
	var j := etape == "jeu" or etape == "fin"
	stats["cash"].text = Fmt.money(c.cash) if j else "—"
	var prets := 0.0
	for pr_ in c.prets:
		prets += float(pr_["restant"])
	stats["debt"].text = Fmt.money(c.debt + prets) if j else "—"
	stats["debt_col"].visible = j and c.debt + prets > 0.0
	var pr: float = c.last.get("profit", 0.0)
	stats["profit"].text = (Fmt.money(pr) if c.last.has("profit") else "—") if j else "—"
	stats["profit"].add_theme_color_override("font_color", Color("9fd39a") if pr > 0 else (Color("f0a08f") if pr < 0 else S.PAPIER_CLAIR))
	stats["value"].text = Fmt.money(c.value()) if j else "—"
	var r := _meilleur_rival()
	stats["rival"].text = Fmt.money(r.value()) if (r and j) else "—"
	stats["rival_l"].text = r.name if (r and j) else "En tête"
	stats["rival_l"].tooltip_text = "Le concurrent le mieux valorisé."
	var rg := rang_joueur() if j else [0, 0]
	stats["rang"].text = ("%s sur %d" % [_rang_court(rg[0]), rg[1]]) if j and rg[1] > 0 else "—"
	stats["rang_col"].tooltip_text = ("Votre valeur : %s. %s : %s. Touchez pour ouvrir la Direction." % [Fmt.money(c.value()), r.name, Fmt.money(r.value())]) if (r and j) else ""
	bouton_suivant.disabled = not j or Jeu.finie()
	bouton_annee.disabled = bouton_suivant.disabled
	bouton_decision.disabled = bouton_suivant.disabled
	_maj_vitesses()
	_entete_cadre()
	_boutons_bas()
	_conseil()
	_decider()


# ----------------------------------------------------------------------------- première année guidée
## Le didacticiel : une suite d'étapes pendant la première année (1950). Chaque étape dit quoi faire, propose d'y
## aller, et se valide toute seule quand c'est fait ; on peut en passer une ou tout arrêter. Rien n'est bloqué :
## le joueur garde la main sur tout le reste. [personnage, titre, texte, [libellé du bouton, destination], condition]
func _etapes_guide() -> Array:
	var c := Jeu.joueur
	var w := Jeu.world
	var ville = ecrans.get("ville")
	var sel: String = ville.selection if ville != null else ""
	return [
		["maire", "Passer au trimestre suivant", "Votre voiture est en concession. Lancez le temps avec [b]▶[/b], en haut à droite : les mois passent, et à la fin du trimestre le moteur calcule les ventes quartier par quartier, face à Montclair et Adler, puis vous donne le bilan. Pressé ? [b]Trimestre suivant[/b] termine le trimestre tout de suite.",
				[], w.t >= 1],
		["directrice", "Lire le bilan : le catalogue", "Premier bilan. Dans le [b]Catalogue[/b] : les ventes de chaque voiture, sa marge, son stock, et son [b]prix[/b], qui vaut pour toutes vos concessions. Trop cher, on n'achète pas ; trop bas, vous ne gagnez rien.",
				["Ouvrir le catalogue", "catalogue"], _guide_vu.has("catalogue")],
		["banquier", "Lire le bilan : la banque", "Dans [b]Finances[/b], onglet [b]Les comptes[/b] : le compte de résultat, la trésorerie et le [b]point mort[/b], c'est-à-dire le nombre de ventes qui couvre vos charges fixes. Les premières années se jouent souvent à perte : surveillez la trésorerie.",
				["Ouvrir les finances", "finances"], _guide_vu.has("finances")],
		["maire", "La ville", "Voici la ville : six quartiers, six clientèles. [b]Touchez un quartier[/b] pour voir ses acheteurs, ce qu'ils attendent d'une voiture et qui leur en vend. Glissez pour vous déplacer, pincez ou tournez la molette pour zoomer.",
				[], D.DISTRICT.has(sel) or _guide_vu.has("quartier")],
		["concessionnaire", "Vos concessions", "Vos voitures se vendent dans vos concessions, à la couleur de votre marque. [b]Touchez l'une des vôtres[/b] sur la carte : sa vitrine, ce qu'elle vend, ce qu'elle coûte.",
				["Montrer ma concession", "guide:concession"], (sel.begins_with("lot:") and Jeu.occupant(sel.substr(4)) == c) or _guide_vu.has("concession")],
		["directeur_usine", "L'usine", "L'usine fabrique ce que vos concessions vendent. [b]Entrez-y[/b] : la chaîne, la production par modèle (en automatique, elle suit la demande), l'agrandissement. Une usine pleine laisse partir des clients ; une usine à moitié vide coûte ses frais fixes.",
				["Entrer dans l'usine", "usine"], _guide_vu.has("usine")],
		["ingenieur", "La recherche", "Sans recherche, vos concurrents déposeront les brevets avant vous. Au [b]bureau d'études[/b], onglet Recherche : [b]lancez un programme[/b] et donnez-lui un budget par trimestre.",
				["Ouvrir la recherche", "recherche"], c.research != null and c.rd_budget > 0],
		["directrice", "La publicité et le réseau", "On n'achète pas une marque qu'on ne connaît pas. Dans la fenêtre [b]Commerce[/b], onglet [b]Publicité et image[/b] : votre notoriété et le [b]budget de publicité[/b] ; l'autre onglet : vos points de vente.",
				["Régler la publicité", "publicite"], _guide_vu.has("reseau") or _guide_vu.has("publicite")],
		["maire", "Deuxième trimestre", "Ajustez ce que vous voulez (prix, publicité, recherche) : le temps s'est arrêté pour le bilan, [b]▶[/b] le relance.",
				[], w.t >= 2],
		["concessionnaire", "S'étendre : un terrain", "Chaque quartier où vous n'êtes pas est un marché presque perdu. [b]Touchez un terrain « À vendre »[/b] : son prix, les clients à sa portée, la prévision de ventes. Rien ne vous oblige à l'acheter tout de suite.",
				["Me montrer un terrain", "guide:terrain"], (sel.begins_with("lot:") and Jeu.occupant(sel.substr(4)) == null) or c.dealers.size() >= 3 or _guide_vu.has("terrain")],
		["ingenieur", "Une deuxième voiture", "Une seule voiture ne plaît pas à tout le monde. Au bureau d'études, onglet [b]Dessiner une voiture[/b] : à droite les choix (type, ligne, moteur, finition), à gauche la voiture, son prix et ce qu'elle rapportera. Son étude prend trois trimestres et coûte cher : à lancer quand la trésorerie le permet.",
				["Ouvrir la planche à dessin", "conception"], _guide_vu.has("conception")],
		["maire", "Troisième trimestre", "[b]▶[/b] quand vous êtes prêt ; [b]▶▶[/b] et [b]▶▶▶[/b] font passer les mois plus vite.",
				[], w.t >= 3],
		["journaliste", "Les occasions et les décisions", "De temps en temps, quelqu'un vient avec une [b]occasion[/b] (commande de flotte, terrain, devis d'outillage…) : elle s'affiche à gauche, « À décider », avec ses chiffres et son revers ; deux trimestres pour répondre. Moderniser l'outillage (usine), acheter un savoir-faire (recherche) ou faire essayer une voiture par la presse (catalogue) se décident aussi [b]à tout moment[/b], mais plus cher.",
				["J'ai compris", "guide:ok"], _guide_vu.has("ok")],
		["maire", "Aller plus vite", "Le temps s'arrête de lui-même quand quelque chose demande votre attention (une offre, un modèle prêt, des pertes) ; la barre d'espace le met en pause ou le relance. La [b]Direction[/b], en bas, réunit votre cap, votre équipe et vos concurrents ; le guide du joueur est dans le Menu. Bonne route : rendez-vous fin 1960.",
				["Terminer", "guide:fin"], _guide_vu.has("fin") or w.t >= 5],
	]


func _guide_demarrer() -> void:
	Jeu.guide_etape = 0 if Sons.guide else -1
	Jeu.lecons = Sons.guide
	Jeu.lecons_vues = {}
	_guide_vu = {}
	_guide_affiche = ""
	_lecon_cle = ""
	_guide_maj()


func _guide_arreter() -> void:
	Jeu.guide_etape = -1
	Jeu.lecons = false
	_guide_maj()


## Après la première année, le guide revient une fois pour chaque chose nouvelle, quand la partie y arrive : les coups
## bas (1952), un hall trop petit pour la gamme, un atelier qui se paierait, le service de sécurité quand on prend la
## tête. Une leçon à la fois ; cherchée une fois par trimestre.
func _lecon_en_cours() -> Array:
	var w := Jeu.world
	var c := Jeu.joueur
	if not Jeu.lecons or w == null or c == null or w.t < 6 or Jeu.finie() or c.bankrupt:
		return []
	var cle := "%d|%d" % [w.t, Jeu.lecons_vues.size()]
	if cle == _lecon_cle:
		return _lecon
	_lecon_cle = cle
	_lecon = []
	var vues: Dictionary = Jeu.lecons_vues
	var rival := _meilleur_rival()
	if w.coups_actifs() and w.t >= 8 and not vues.has("dossier") and rival != null:
		_lecon = ["dossier", "journaliste", "Tous les coups ne sont pas permis… mais ils se font",
				"Espionnage, débauchage d'un ingénieur, sabotage : vos concurrents s'y mettent, et vous le pouvez aussi. [b]Ouvrez le dossier d'un concurrent[/b] : ce qu'on sait de lui, et pour chaque coup son prix, ses chances et son risque. Un coup ne paie que bien visé.",
				["Ouvrir le dossier %s" % rival.name, "lecon:dossier"]]
		return _lecon
	if w.reseau_actif() and not vues.has("hall"):
		var n: int = c.active_models().size()
		for k in E.dealer_keys(c):
			if c.halls.has(k) and n > c.halls[k]["vitrine"].size():
				_lecon = ["hall", "concessionnaire", "Un hall trop petit pour la gamme",
						"Vous vendez %d modèles, mais le hall de la concession %s n'en expose que %d : les autres s'y commandent sur catalogue, à peu près deux fois moins. Dans [b]Gérer la concession[/b] : choisir ce qu'on expose, agrandir le hall, accorder une remise locale. Chaque réglage est chiffré avant d'être décidé." % [
						n, O.du(k), c.halls[k]["vitrine"].size()], ["Gérer la concession", "lecon:hall:" + k]]
				return _lecon
	if w.apres_vente_actif() and not vues.has("atelier"):
		var prix := R.cout_atelier(w)
		for k in E.dealer_keys(c):
			if c.halls.has(k) and not c.halls[k].get("atelier", false):
				var ch := R.chiffres_atelier(w, c, k)
				if float(ch["gain_terme"]) * float(D.APRES_VENTE["retour"]) > prix:
					_lecon = ["atelier", "concessionnaire", "Nos voitures s'entretiennent ailleurs",
							"%s voitures %s roulent autour de la concession %s, et leurs propriétaires vont chez des garagistes indépendants. Un [b]atelier[/b] les ferait revenir chez nous, et rassurerait les acheteurs. La fenêtre de la concession dit ce qu'il rapporterait aujourd'hui et dans deux ans." % [
							Fmt.entier(int(round(ch["parc"]))), c.name, O.du(k)], ["Voir ce qu'un atelier rapporterait", "lecon:atelier:" + k]]
					return _lecon
	if w.coups_actifs() and w.t >= 8 and not vues.has("securite") and not c.securite and rival != null and c.value() > rival.value():
		_lecon = ["securite", "banquier", "En tête, donc visé",
				"Vous voilà le constructeur le mieux valorisé de la ville : c'est vous que viseront les coups bas. Un [b]service de sécurité[/b] (Direction, onglet Concurrents et ville) les fait échouer bien plus souvent, pour %s par trimestre." % Fmt.money(K.cout_securite(w)),
				["Ouvrir les concessions", "lecon:securite"]]
	return _lecon


func _lecon_vue(id: String) -> void:
	Jeu.lecons_vues[id] = true
	_guide_maj()


func _guide_passer() -> void:
	if Jeu.guide_etape >= 0:
		Jeu.guide_etape += 1
		_guide_vu = {}
		_guide_maj()


func _guide_action(cible: String) -> void:
	var ville = ecrans.get("ville")
	match cible:
		"guide:concession":
			var q: String = Jeu.joueur.dealers[0] if not Jeu.joueur.dealers.is_empty() else ""
			if q != "":
				montrer_en_ville("lot:" + Jeu.lot_de(Jeu.joueur, q))
			_guide_vu["concession"] = true
		"guide:terrain":
			for d in D.DISTRICTS:
				if not Jeu.joueur.dealers.has(d.key) and not E.free_lots(Jeu.world, d.key).is_empty():
					montrer_en_ville("lot:" + String(E.free_lots(Jeu.world, d.key)[0]))
					break
			_guide_vu["terrain"] = true
		"guide:ok":
			_guide_vu["ok"] = true
		"guide:fin":
			_guide_vu["fin"] = true
		"lecon:dossier":
			Jeu.lecons_vues["dossier"] = true
			_dossier(_meilleur_rival())
		"lecon:securite":
			Jeu.lecons_vues["securite"] = true
			aller("concurrents")
		_:
			if cible.begins_with("lecon:"):          # lecon:hall:<quartier>, lecon:atelier:<quartier>
				var parts := cible.split(":")
				Jeu.lecons_vues[parts[1]] = true
				_concession(parts[2])
			else:
				aller(cible)
	if ville != null:
		_guide_maj()


## Fait avancer le didacticiel (étapes accomplies) et redessine le bandeau si l'étape a changé.
func _guide_maj() -> void:
	if bandeau_guide == null:
		return
	if Jeu.guide_etape >= 0 and etape == "jeu" and Jeu.en_cours() and not Jeu.finie():
		if fenetre_ouverte != "":
			_guide_vu[fenetre_ouverte] = true
			_guide_vu[courant] = true
		var etapes := _etapes_guide()
		while Jeu.guide_etape >= 0 and Jeu.guide_etape < etapes.size() and etapes[Jeu.guide_etape][4]:
			Jeu.guide_etape += 1
			_guide_vu = {}
			if fenetre_ouverte != "":
				pass                        # la fenêtre déjà ouverte ne valide pas l'étape suivante : il faudra y revenir
			etapes = _etapes_guide()
			Sons.jouer("valider", 0.5)
		if Jeu.guide_etape >= etapes.size() or Jeu.world.t >= 6:
			Jeu.guide_etape = -1            # terminé, ou la première année est passée depuis deux trimestres : le guide se retire
	var lecon: Array = _lecon_en_cours() if Jeu.guide_etape < 0 and etape == "jeu" and Jeu.en_cours() and fenetre_ouverte == "" else []
	var montrer: bool = (Jeu.guide_etape >= 0 or not lecon.is_empty()) and etape == "jeu" and not Jeu.finie()
	if bandeau_guide.visible != montrer:
		bandeau_guide.visible = montrer
	if not montrer:
		_guide_affiche = ""
		return
	var cle_aff: String = str(Jeu.guide_etape) if Jeu.guide_etape >= 0 else "lecon:" + String(lecon[0])
	if _guide_affiche == cle_aff:
		return
	_guide_affiche = cle_aff
	for ch in bandeau_guide.get_children():
		bandeau_guide.remove_child(ch)
		ch.queue_free()
	var etapes := _etapes_guide() if Jeu.guide_etape >= 0 else []
	# même bandeau pour une étape de la première année et pour une leçon : [personnage, titre, texte, [bouton, action]]
	var e: Array = etapes[Jeu.guide_etape] if Jeu.guide_etape >= 0 else [lecon[1], lecon[2], lecon[3], lecon[4]]
	var h := U.hbox(14)
	bandeau_guide.add_child(h)
	var cadre_p := PanelContainer.new()
	cadre_p.add_theme_stylebox_override("panel", S.boite(Color("fbf6ea"), S.BORD, 1, 2, 2))
	cadre_p.add_child(U.image(P.portrait(e[0]), Vector2(64, 64)))
	cadre_p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(cadre_p)
	var v := U.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var tete := U.hbox(10)
	tete.add_child(U.label(("PREMIÈRE ANNÉE · ÉTAPE %d SUR %d" % [Jeu.guide_etape + 1, etapes.size()]) if Jeu.guide_etape >= 0 else "À SAVOIR", 13, S.ENCRE_DOUCE, 700))
	tete.add_child(U.label("%s, %s" % [P.nom(e[0]), P.fonction(e[0]).to_lower()], 13, S.ENCRE_DOUCE))
	v.add_child(tete)
	v.add_child(U.titre(e[1], 20, S.BORDEAUX))
	var t := U.texte(e[2], 16)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(t)
	h.add_child(v)
	var boutons := U.vbox(6)
	boutons.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if not (e[3] as Array).is_empty():
		var b := U.bouton_fort(e[3][0], _guide_action.bind(e[3][1]), S.VERT, 17)
		b.custom_minimum_size.x = 250
		boutons.add_child(b)
	var bas := U.hbox(6)
	if Jeu.guide_etape >= 0:
		bas.add_child(U.bouton("Passer l'étape", _guide_passer, "", 14))
		bas.add_child(U.bouton("Arrêter le guide", _guide_arreter, "Vous le retrouverez à la prochaine nouvelle partie ; le guide du joueur reste dans le Menu.", 14))
	else:
		bas.add_child(U.bouton("J'ai compris", _lecon_vue.bind(String(lecon[0])), "", 14))
		bas.add_child(U.bouton("Ne plus rien m'expliquer", _guide_arreter, "Le guide du joueur reste dans le Menu.", 14))
	boutons.add_child(bas)
	h.add_child(boutons)


func _process(delta: float) -> void:
	if etape == "jeu" and Jeu.en_cours():
		Jeu.temps_jeu += delta
	_compteur_fps(delta)
	_appui_long(delta)
	_sonde_fps(delta)
	_interface_titre()
	_promenade(delta)
	bandeau_ville.visible = _en_ville != "" and _en_ville_t == Jeu.world.t and etape == "jeu" and not contemplation and calque_fenetres.get_child_count() == 0 and fenetre_ouverte == ""
	_temps(delta)
	if ecrans.has("ville") and ecrans["ville"].carte != null:
		var ct = ecrans["ville"].carte
		ct.allure = allure_ville()
		# 0.11a6 : la colonne de gauche cache un bout de carte : la vue d'ensemble et les étiquettes en tiennent compte
		var col := Rect2()
		if cote_defile != null and cote_defile.is_visible_in_tree():
			col = Rect2(cote_defile.global_position - ct.global_position, Vector2(cote_defile.size.x, minf(cote_defile.size.y, cote.size.y)))
		if col != ct.colonne:
			ct.colonne = col
			ct.calque.queue_redraw()
	if etape == "jeu" and Jeu.en_cours() and _evenement_vu != Jeu.world.t and calque_fenetres.get_child_count() == 0 and not contemplation and not Jeu.finie():
		_evenement_vu = Jeu.world.t        # 0.16a3 : la une du journal, une fois, quand la voie est libre
		if Jeu.world.chaine and Jeu.joueur.capacity > 0:
			var ev := Evenements.a_annoncer(Jeu.world, Jeu.vus)
			if not ev.is_empty():
				Jeu.vus["evt:" + ev["cle"]] = Jeu.world.t
				if Cf.du_moment(Jeu.world, Jeu.joueur).get("cle", "") != ev["cle"]:      # sinon la décision porte elle-même la une
					evenement(ev)
	if etape == "jeu" and Jeu.en_cours() and _carrefour_vu != Jeu.world.t and calque_fenetres.get_child_count() == 0 and not contemplation and not Jeu.finie() \
			and not Cf.du_moment(Jeu.world, Jeu.joueur).is_empty():
		_carrefour_vu = Jeu.world.t        # 0.15a6 : elle s'ouvre une fois, quand la voie est libre ; ensuite, la colonne de gauche la rappelle
		carrefour()
	if etape == "jeu" and Jeu.en_cours() and _rendez_vous_vu != Jeu.world.t and calque_fenetres.get_child_count() == 0 and not contemplation and not Jeu.finie():
		_rendez_vous_vu = Jeu.world.t      # 0.18a4 : le conseil de 1959 et de 1966 ; le Salon, quand on y tient un stand
		if Avenir.conseil_du_moment(Jeu.world, Jeu.joueur) and not Jeu.vus.has("conseil:%d" % Jeu.world.t):
			Jeu.vus["conseil:%d" % Jeu.world.t] = Jeu.world.t
			avenir(true)
		elif Sl.ouvert(Jeu.world) and Jeu.a_un_stand() and not Jeu.vus.has("salon_vu:%d" % Jeu.world.t):
			Jeu.vus["salon_vu:%d" % Jeu.world.t] = Jeu.world.t
			salon()
	if etape == "jeu" and Jeu.en_cours() and not Jeu.triomphe.is_empty() and calque_fenetres.get_child_count() == 0 and not contemplation and not Jeu.finie():
		var gloire: Dictionary = Jeu.triomphe       # 0.18a5 : une réussite à la une, quand plus rien d'autre n'attend
		Jeu.triomphe = {}
		if Jeu.world.t - int(gloire.get("t", 0)) <= 1:
			triomphe(gloire)
	if Jeu.guide_etape < 0 and not Jeu.lecons and not bandeau_guide.visible:
		return
	_guide_horloge += delta
	if _guide_horloge >= 0.3:
		_guide_horloge = 0.0
		_guide_maj()


# ----------------------------------------------------------------------------- la ville et ses fenêtres
## Colonne flottante, à gauche de la ville : les offres à décider, puis ce que dit l'équipe.
func _cote() -> void:
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.anchor_bottom = 1.0
	defile.offset_left = 12
	defile.offset_top = 12
	defile.offset_right = 12 + 330
	defile.offset_bottom = -106
	defile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	zone.add_child(defile)
	cote_defile = defile
	cote = U.vbox(10)
	cote.custom_minimum_size.x = 322
	cote.mouse_filter = Control.MOUSE_FILTER_IGNORE
	defile.add_child(cote)
	var dp := U.panneau(Color("f7ecd2"), 12)
	dp.add_theme_stylebox_override("panel", S.boite(Color("f7ecd2"), S.OR, 2, 8, 12))
	decider = U.vbox(6)
	dp.add_child(decider)
	cote.add_child(dp)
	dp.visible = false
	_cap_panneau = U.panneau(Color("f3ead6"), 12)
	_cap_panneau.add_theme_stylebox_override("panel", S.boite(Color(0.953, 0.918, 0.84, 0.97), S.BORDEAUX, 1, 8, 12))
	cap = U.vbox(4)
	_cap_panneau.add_child(cap)
	_cap_panneau.visible = false
	_cap_panneau.tooltip_text = "Touchez pour ouvrir votre vitrine : les étapes franchies et celles qui restent à conquérir."
	_cap_panneau.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_cap_panneau.gui_input.connect(func(ev):
		if (ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT) or (ev is InputEventScreenTouch and not ev.pressed):
			if not _appui_montre:
				vitrine())
	cote.add_child(_cap_panneau)
	var cp := U.panneau(Color("fbf6ea"), 12)
	cp.add_theme_stylebox_override("panel", S.boite(Color(0.984, 0.965, 0.918, 0.96), S.BORD, 1, 8, 12))
	conseil = U.vbox(6)
	cp.add_child(conseil)
	cote.add_child(cp)
	cote_replie = U.bouton("", func(): Sons.cote_ouvert = true; Sons.enregistrer(); _maj_cote(), "Afficher les conseils de l'équipe et les offres à décider.", 15)
	cote_replie.position = Vector2(12, 12)
	cote_replie.visible = false
	zone.add_child(cote_replie)


## La colonne de gauche, ouverte ou repliée en un bouton qui compte les offres et les conseils.
func _maj_cote() -> void:
	if cote_defile == null:
		return
	var en_jeu := etape == "jeu" and not contemplation
	cote_defile.visible = (Sons.cote_ouvert or etape != "jeu") and not contemplation and etape != "titre"
	cote_replie.visible = en_jeu and not Sons.cote_ouvert
	if not cote_replie.visible:
		return
	var att: Array = Attention.liste(Jeu) if Jeu.en_cours() and Jeu.joueur != null else []
	var graves: int = att.filter(func(x): return x["n"] == 2).size()
	cote_replie.text = ("%d à votre attention  ▸" % att.size()) if not att.is_empty() else "Courrier  ▸"
	cote_replie.add_theme_color_override("font_color", S.OR if graves > 0 else S.PAPIER_CLAIR)


## La fenêtre d'un bâtiment : un voile sur la ville (le toucher referme), un cadre, un titre, des onglets.
func _cadre() -> void:
	cadre = Control.new()
	cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
	cadre.visible = false
	zone.add_child(cadre)
	var voile := ColorRect.new()
	voile.color = Color(0.08, 0.07, 0.06, 0.45)
	voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	voile.gui_input.connect(func(ev):
		if ev is InputEventMouseButton and ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and etape in ["jeu", "fin"]:
			aller("ville"))
	cadre.add_child(voile)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.papier(0))
	p.set_anchors_preset(Control.PRESET_FULL_RECT)
	p.offset_left = 96
	p.offset_right = -96
	p.offset_top = 12
	p.offset_bottom = -112
	cadre.add_child(p)
	var v := U.vbox(0)
	p.add_child(v)
	var tete := PanelContainer.new()
	tete.add_theme_stylebox_override("panel", S.boite(Color("e8dfcb"), S.BORD, 0, 0, 12))
	v.add_child(tete)
	var h := U.hbox(12)
	tete.add_child(h)
	pastille_cadre = U.pastille(S.VERT, "", 40)
	h.add_child(pastille_cadre)
	var t := U.vbox(0)
	titre_cadre = U.titre("", 24)
	t.add_child(titre_cadre)
	sous_titre_cadre = U.label("", 15, S.ENCRE_DOUCE)
	t.add_child(sous_titre_cadre)
	h.add_child(t)
	h.add_child(U.espace(0, 20))
	onglets = U.hbox(6)
	onglets.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(onglets)
	h.add_child(U.etire())
	retour_ville = U.bouton_fort("Retour à la ville  ✕", aller.bind("ville"), S.BARRE, 17)
	retour_ville.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(retour_ville)
	hote = Control.new()
	hote.size_flags_vertical = Control.SIZE_EXPAND_FILL
	hote.clip_contents = true
	v.add_child(hote)


## Barre des bâtiments, en bas de la ville : on entre dans un bâtiment en le touchant ici ou sur la carte.
func _barre_bas() -> void:
	barre_bas = PanelContainer.new()
	barre_bas.add_theme_stylebox_override("panel", S.boite(Color(0.16, 0.14, 0.12, 0.92), Color("4a3d33"), 1, 10, 8))
	barre_bas.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	barre_bas.grow_horizontal = Control.GROW_DIRECTION_BOTH
	barre_bas.grow_vertical = Control.GROW_DIRECTION_BEGIN
	barre_bas.position.y = -8
	zone.add_child(barre_bas)
	var h := U.hbox(8)
	barre_bas.add_child(h)
	var liste := [["ville", "Ville"]]
	for f in FENETRES:
		liste.append([f[0], f[1]])
	liste.append(["journal", "Journal"])
	for e in liste:
		var cle: String = e[0]
		var b := Button.new()
		b.toggle_mode = cle != "journal"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(134, 84)
		b.pressed.connect(journal.bind(-1) if cle == "journal" else aller.bind(cle))
		var v := U.vbox(4)
		v.set_anchors_preset(Control.PRESET_FULL_RECT)
		v.alignment = BoxContainer.ALIGNMENT_CENTER
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var ic := U.image("res://assets/icones/%s.png" % cle, Vector2(38, 38), S.ENCRE)
		ic.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(ic)
		var l := U.label(e[1], 15, S.ENCRE, 700)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		v.add_child(l)
		b.add_child(v)
		h.add_child(b)
		boutons_nav[cle] = b
	_lectures()


## 0.12a1 : les lectures de la carte (Ville, Commerce, Industrie, Concurrence) et « Contempler », en haut de la ville,
## à droite de la colonne des conseils. La carte ne change pas : seules ses étiquettes disent autre chose.
func _lectures() -> void:
	lectures = U.hbox(8)
	lectures.position = Vector2(12 + 330 + 14, 12)
	zone.add_child(lectures)
	for l in LECTURES:
		var b := U.bouton(l[1], lire_carte.bind(l[0]), l[2], 16)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(150, 62)
		lectures.add_child(b)
		boutons_lecture[l[0]] = b
	stats["contempler"] = U.bouton("Contempler", contempler.bind(true), "Masquer toute l'interface pour regarder la ville vivre (Échap pour revenir).", 16)
	stats["contempler"].custom_minimum_size = Vector2(136, 62)
	lectures.add_child(stats["contempler"])
	_maj_lectures()


## Change la lecture de la carte.
func lire_carte(cle: String) -> void:
	var v = ecrans.get("ville")
	if v == null or v.carte == null:
		return
	v.carte.lecture = cle
	v.carte.calque.queue_redraw()
	_maj_lectures()


func _maj_lectures() -> void:
	if lectures == null:
		return
	var v = ecrans.get("ville")
	var courante: String = v.carte.lecture if v != null and v.carte != null else "ville"
	for k in boutons_lecture:
		boutons_lecture[k].set_pressed_no_signal(k == courante)
	lectures.visible = etape == "jeu" and Jeu.en_cours() and not contemplation and fenetre_ouverte == ""


## Fenêtre qui contient un écran : clef de FENETRES, ou "" pour la ville.
func _fenetre_de(nom: String) -> Array:
	for f in FENETRES:
		if f[0] == nom or nom in f[3]:
			return f
	return []


func _ecran(nom: String) -> Control:
	if not ecrans.has(nom):
		for e in ECRANS:
			if e[0] == nom:
				var n: Control = load(e[2]).new()
				n.set_anchors_preset(Control.PRESET_FULL_RECT)
				(zone if nom == "ville" else hote).add_child(n)
				if nom == "ville":
					zone.move_child(n, 0)
				ecrans[nom] = n
	return ecrans.get(nom)


## Va dans la ville (« ville »), ouvre la fenêtre d'un bâtiment (« usine », « etudes »…) ou directement un de
## ses onglets (« production », « recherche »…).
func aller(nom: String) -> void:
	if etape.begins_with("fondation") and not (nom == "ville" or (etape == "fondation_voiture" and nom == "conception")):
		_boutons_bas()
		return
	if etape == "titre" and nom != "ville":
		_boutons_bas()
		return
	_ecran("ville").visible = true
	var f := _fenetre_de(nom)
	if f.is_empty():
		nom = "ville"
		fenetre_ouverte = ""
		cadre.visible = false
	else:
		fenetre_ouverte = f[0]
		if nom == f[0] and nom != "finances":            # 0.17a1 : « Voir les comptes » mène aux comptes, pas au dernier onglet lu
			nom = _onglet_de.get(f[0], f[3][0])
		_onglet_de[f[0]] = nom
		for k in ecrans:
			if k != "ville":
				ecrans[k].visible = false
		cadre.visible = true
		_ecran(nom).visible = true
		if not Sons.coupe and courant != nom:
			Sons.jouer("papier", 0.5)
	courant = nom
	_entete_cadre()
	_boutons_bas()
	_maj_lectures()
	if ecrans[nom].has_method("rafraichir"):
		ecrans[nom].rafraichir()
	_conseil()


func _boutons_bas() -> void:
	for k in boutons_nav:
		if boutons_nav[k].toggle_mode:
			boutons_nav[k].set_pressed_no_signal(k == (fenetre_ouverte if fenetre_ouverte != "" else "ville"))
		boutons_nav[k].disabled = k != "ville" and etape != "jeu" and etape != "fin"
		boutons_nav[k].modulate.a = 0.45 if boutons_nav[k].disabled else 1.0


## Titre, sous-titre et onglets de la fenêtre ouverte.
func _entete_cadre() -> void:
	if fenetre_ouverte == "" or not Jeu.en_cours():
		return
	var f := _fenetre_de(fenetre_ouverte)
	var c := Jeu.joueur
	titre_cadre.text = String(f[2]) % c.name if "%s" in String(f[2]) else String(f[2])
	pastille_cadre.set("couleur", Jeu.couleur(c))
	pastille_cadre.set("embleme", Jeu.texture_embleme())
	pastille_cadre.queue_redraw()
	var sous := ""
	match fenetre_ouverte:
		"direction":
			var rg := rang_joueur()
			sous = "%s sur %d · valeur %s" % [_rang_court(rg[0]), rg[1], Fmt.money(c.value())]
		"usine":
			sous = "%d voitures par trimestre" % c.capacity + (" · utilisée à %d %%" % int(round(100 * c.last["util"])) if c.last.has("util") else "")
		"etudes":
			sous = "%s, %s" % [P.nom(P.pour_ecran("recherche")), P.fonction(P.pour_ecran("recherche")).to_lower()]
		"reseau":
			sous = "%d concession%s sur 6 quartiers · notoriété %d %%" % [c.dealers.size(), "s" if c.dealers.size() > 1 else "", int(round(c.awareness * 100))]
		"catalogue":
			sous = "%d modèle%s en vente" % [c.active_models().size(), "s" if c.active_models().size() > 1 else ""]
		"finances":
			sous = "%s, %s" % [P.nom(P.pour_ecran("finances")), P.fonction(P.pour_ecran("finances")).to_lower()]
	if etape == "fondation_voiture":
		sous = "Votre première voiture"
	sous_titre_cadre.text = sous
	U.vider(onglets)
	var noms := {}
	for e in ECRANS:
		noms[e[0]] = e[1]
	onglets.visible = f[3].size() > 1 and etape == "jeu"
	for k in f[3]:
		# 0.10a18 : des onglets qu'on voit (« Dessiner une voiture / Recherche » passaient pour des boutons parmi
		# d'autres) : plus grands, celui qui est ouvert en foncé, les autres en clair bordé
		var ouvert: bool = k == courant
		var b := U.bouton(noms[k], aller.bind(k), "", 19)
		b.toggle_mode = true
		b.set_pressed_no_signal(ouvert)
		b.custom_minimum_size = Vector2(220, 62)
		var st := S.boite(S.BARRE if ouvert else S.PAPIER_CLAIR, S.BARRE, 2, 8, 12)
		for etat in ["normal", "hover", "pressed", "hover_pressed", "focus"]:
			b.add_theme_stylebox_override(etat, st)
		var encre: Color = S.PAPIER_CLAIR if ouvert else S.BARRE
		for etat in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color"]:
			b.add_theme_color_override(etat, encre)
		onglets.add_child(b)
	retour_ville.visible = etape != "fondation_voiture"


## 0.15a5 : l'écran Usine, ouvert sur les terrains et les autres usines.
func ouvrir_usines() -> void:
	_ecran("production").section = "usines"
	aller("production")


## Referme la fenêtre ouverte et montre un quartier (« centre »), un terrain (« lot:<id> ») ou une usine dans la ville.
func montrer_en_ville(selection: String) -> void:
	aller("ville")
	var ville = ecrans["ville"]
	ville.selection = selection
	if selection.begins_with("lot:"):
		var a: Dictionary = ville.carte.ville.parcelle(selection.substr(4))
		if not a.is_empty():
			ville.carte.viser(ville.carte.ville.centre_parcelle(a), maxf(ville.carte.zoom, 0.3))
	elif D.DISTRICT.has(selection):
		ville.carte.viser_quartier(selection, maxf(ville.carte.zoom, 0.17))
	ville.rafraichir()


## 0.10a24 : le cap (la prochaine étape de carrière, avec où l'on en est) et deux ambitions facultatives.
func _maj_cap() -> void:
	if cap == null:
		return
	_cap_panneau.visible = etape == "jeu" and Jeu.en_cours() and Jeu.joueur != null and Jeu.joueur.capacity > 0
	if not _cap_panneau.visible:
		return
	U.vider(cap)
	if Jeu.defi != "":                   # 0.15a7 : le défi d'abord
		var df: Array = Defis.un(Jeu.defi)
		cap.add_child(U.label("VOTRE DÉFI", 15, S.BORDEAUX, 700))
		var td := U.titre(df[1], 19)
		td.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		cap.add_child(td)
		if Jeu.defi_fait != "":
			cap.add_child(U.texte("[color=#2f6146][b]Réussi[/b] au %s.[/color]" % Jeu.defi_fait, 16))
		else:
			cap.add_child(_ligne_objectif(df[3], Defis.mesure(Jeu), S.BORDEAUX))
			if Jeu.defi == "tete":
				cap.add_child(U.texte("[color=#2f6146]En tête aujourd'hui.[/color]" if Defis.mesure(Jeu)[0] == 1 else "[color=#a33a2a]Un concurrent vaut plus que vous.[/color]", 15))
		cap.add_child(U.separateur())
	var e: Dictionary = Carriere.etat(Jeu)
	var tete := U.hbox(6)
	var lt := U.label("VOTRE CAP", 15, S.BORDEAUX, 700)
	lt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(lt)
	var nb: Array = Carriere.nombre(Jeu)
	tete.add_child(U.label("%d sur %d" % [nb[0], Carriere.ETAPES.size()], 15, S.ENCRE_DOUCE))
	cap.add_child(tete)
	if e["cap"].is_empty():
		cap.add_child(U.titre("Toutes les étapes sont franchies", 18))
	else:
		var hc := U.hbox(8)
		var vc := U.vbox(2)
		vc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var tc := U.titre(e["cap"][1], 19)
		tc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		vc.add_child(tc)
		vc.add_child(_ligne_objectif(e["cap"][2], e["progres"], S.VERT))
		hc.add_child(vc)
		var oc := objet_vitrine(e["cap"][0], false, 62)
		oc.modulate.a = 0.4
		oc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hc.add_child(oc)
		cap.add_child(hc)


func _ligne_objectif(texte: String, m: Array, couleur: Color) -> Control:
	var v := U.vbox(2)
	var l := U.label(texte, 16)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(l)
	if int(m[1]) > 1:
		var h := U.hbox(8)
		var j := U.jauge(100.0 * clampf(float(m[0]) / float(m[1]), 0.0, 1.0), couleur, -1.0, 150, 10)
		j.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		j.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(j)
		h.add_child(U.label("%s / %s" % [Fmt.entier(mini(int(m[0]), int(m[1]))), Fmt.entier(int(m[1]))], 15, S.ENCRE_DOUCE, 600))
		v.add_child(h)
	return v


## L'objet d'une étape de carrière (0.11a2) : les images de GPT (assets/trophees, découpées par outils/trophees/
## preparer.py). Conquis, il est en couleurs ; à conquérir, il n'en reste que l'ombre.
func objet_vitrine(id: String, fait: bool, haut: float) -> Control:
	var ch := "res://assets/trophees/%s.png" % id
	if not ResourceLoader.exists(ch):
		var cp := _Coupe.new()
		cp.pleine = fait
		cp.custom_minimum_size = Vector2(haut * 0.87, haut)
		return cp
	var tr := U.image(ch, Vector2(haut * 1.06, haut), Color.WHITE if fait else Color(0.2, 0.16, 0.12, 0.22))
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tr.set_meta("objet", id)
	tr.set_meta("conquis", fait)
	return tr


## La vitrine du bureau : les étapes de carrière sur deux étagères, conquises ou à conquérir, et les ambitions atteintes.
func vitrine() -> void:
	fermer_fenetres()
	var v := U.vbox(8)
	var nb: Array = Carriere.nombre(Jeu)
	v.add_child(U.titre("Votre vitrine", 30, S.BORDEAUX))
	v.add_child(U.texte("[b]%d étape%s[/b] sur %d, et %d ambition%s sur %d. Rien de tout cela ne rapporte un franc : c'est l'histoire de votre marque." % [
			nb[0], "s" if nb[0] > 1 else "", Carriere.ETAPES.size(), nb[1], "s" if nb[1] > 1 else "", Carriere.AMBITIONS.size()], 17))
	var corps := U.vbox(8)
	var par_etagere := 4
	for rang in range(0, Carriere.ETAPES.size(), par_etagere):
		var objets := U.hbox(10)
		var legendes := U.hbox(10)
		for e in Carriere.ETAPES.slice(rang, rang + par_etagere):
			var fait: bool = Carriere.acquis(Jeu, e[0])
			var o := objet_vitrine(e[0], fait, 150)
			o.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			objets.add_child(o)
			var t := U.vbox(0)
			t.custom_minimum_size.x = 236
			t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			var tt := U.titre(e[1], 18, S.ENCRE if fait else S.ENCRE_DOUCE)
			tt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			tt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			t.add_child(tt)
			var l := U.label(("%s — %s" % [e[4], Jeu.distinctions[e[0]]]) if fait else e[2], 16, S.ENCRE if fait else S.ENCRE_DOUCE)
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			t.add_child(l)
			legendes.add_child(t)
		var etagere := U.vbox(-7)  # l'image garde une marge sous l'objet, pour son ombre : la planche remonte dessous
		etagere.add_child(objets)
		var planche := ColorRect.new()  # l'étagère : une planche de noyer, un filet clair sur le chant
		planche.color = Color("6b4a2f")
		planche.custom_minimum_size.y = 8
		planche.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var filet := ColorRect.new()
		filet.color = Color("9a7650")
		filet.set_anchors_preset(Control.PRESET_TOP_WIDE)
		filet.custom_minimum_size.y = 2
		filet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		planche.add_child(filet)
		planche.show_behind_parent = true
		etagere.add_child(planche)
		corps.add_child(etagere)
		corps.add_child(legendes)
		corps.add_child(U.espace(4))
	var faites: Array = Carriere.AMBITIONS.filter(func(a): return Carriere.acquis(Jeu, a[0]))
	if not faites.is_empty():
		corps.add_child(U.separateur())
		corps.add_child(U.texte("[b]Ambitions atteintes :[/b] " + " ; ".join(faites.map(func(a): return "%s (%s)" % [a[1], Jeu.distinctions[a[0]]])) + ".", 16))
	if Jeu.world.t >= 4:
		corps.add_child(U.separateur())
		var nt: int = Carriere.titres(Jeu).size()
		corps.add_child(U.texte("[b]Le palmarès de %d[/b], s'il était décerné aujourd'hui : %s sur %d. Il y a plus d'une façon de réussir sa carrière." % [
				D.START_YEAR + int(Jeu.world.end_t / 4) - 1, ("[b]%d titre%s pour vous[/b]" % [nt, "s" if nt > 1 else ""]) if nt > 0 else "aucun titre pour vous",
				Carriere.PALMARES.size()], 16))
		corps.add_child(tableau_palmares())
	v.add_child(_defilant(corps, size.y - 330.0))
	var hb := U.hbox(10)
	hb.add_child(U.bouton("Le musée des marques", musee, "Toutes vos marques, partie après partie.", 17))
	hb.add_child(U.etire())
	hb.add_child(U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 18))
	v.add_child(hb)
	fenetre(v, 1040)


## Le palmarès (0.11a3) : six titres, qui les tient, et où en est le joueur sur chacun.
func tableau_palmares() -> Control:
	var g := U.grille(3)
	g.add_theme_constant_override("h_separation", 22)
	g.add_theme_constant_override("v_separation", 8)
	var nom_joueur: String = Jeu.joueur.name
	for d in Carriere.palmares(Jeu):
		var a_moi: bool = d["joueur"]
		var vt := U.vbox(0)
		var t := U.titre(d["titre"], 18, S.VERT if a_moi else S.ENCRE)
		t.set_meta("titre_palmares", d["id"])
		t.set_meta("au_joueur", a_moi)
		vt.add_child(t)
		vt.add_child(U.label(d["critere"], 16, S.ENCRE_DOUCE))
		g.add_child(vt)
		var tenant: String = d["tenant"] if d["tenant"] != "" else "personne"
		if a_moi:
			tenant = "vous" + (", à égalité" if d["partage"] else "")
		g.add_child(U.label(tenant, 17, S.VERT if a_moi else S.ENCRE, 700))
		var moi := 0.0
		for r in d["rangs"]:
			if r[0] == nom_joueur:
				moi = r[1]
		var premier: float = d["rangs"][0][1] if not d["rangs"].is_empty() else 0.0
		var ecrit := func(x: float) -> String:
			return Fmt.money(x) if d["unite"] == "F" else ("%s %s" % [Fmt.fr(x, 1) if d["id"] == "prestige" else Fmt.entier(int(x)), d["unite"]])
		g.add_child(U.label(ecrit.call(moi) if a_moi else "%s — vous : %s" % [ecrit.call(premier), ecrit.call(moi)], 16, S.ENCRE_DOUCE))
	return g


## Une coupe : dorée quand l'étape est franchie, en creux sinon.
class _Coupe extends Control:
	var pleine := false

	func _draw() -> void:
		var w := size.x
		var h := size.y
		var col := Color("c9a227") if pleine else Color(0.55, 0.5, 0.42, 0.45)
		var bol := PackedVector2Array([Vector2(w * 0.2, h * 0.08), Vector2(w * 0.8, h * 0.08), Vector2(w * 0.72, h * 0.42),
				Vector2(w * 0.58, h * 0.55), Vector2(w * 0.42, h * 0.55), Vector2(w * 0.28, h * 0.42)])
		if pleine:
			draw_colored_polygon(bol, col)
			draw_rect(Rect2(w * 0.45, h * 0.55, w * 0.1, h * 0.2), col)
			draw_rect(Rect2(w * 0.28, h * 0.75, w * 0.44, h * 0.09), col)
			draw_rect(Rect2(w * 0.2, h * 0.84, w * 0.6, h * 0.1), Color("5a4630"))
			draw_arc(Vector2(w * 0.2, h * 0.24), w * 0.11, PI * 0.5, PI * 1.5, 12, col, 3.0, true)
			draw_arc(Vector2(w * 0.8, h * 0.24), w * 0.11, -PI * 0.5, PI * 0.5, 12, col, 3.0, true)
			draw_line(Vector2(w * 0.34, h * 0.16), Vector2(w * 0.38, h * 0.38), Color(1, 1, 1, 0.55), 3.0, true)
		else:
			bol.append(bol[0])
			draw_polyline(bol, col, 2.0, true)
			draw_rect(Rect2(w * 0.45, h * 0.55, w * 0.1, h * 0.2), col, false, 2.0)
			draw_rect(Rect2(w * 0.24, h * 0.75, w * 0.52, h * 0.18), col, false, 2.0)


func _conseil() -> void:
	_maj_cap()
	if conseil == null:
		return
	var c := Jeu.joueur
	var w := Jeu.world
	var lignes := []
	if etape == "titre":
		lignes.append(["Fondez votre constructeur en 1950 et faites mieux que %s d'ici à la fin de %d." % [Jeu.noms_rivaux(), Jeu.annee_fin()], ""])
	elif etape.begins_with("fondation"):
		lignes.append(["Suivez les étapes de la fondation. Rien n'est définitif : vous pourrez agrandir l'usine et ouvrir d'autres concessions.", ""])
	else:
		pass                             # 0.16a1 : en partie, tout est dans « À votre attention » (jeu/attention.gd)
	conseil.get_parent().visible = not lignes.is_empty()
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
	return P.parole(id, texte, taille, cote, largeur)


# ----------------------------------------------------------------------------- tour de jeu
func _suivant() -> void:
	if etape != "jeu" or Jeu.finie():
		return
	mois = 0
	_horloge = 0.0
	Jeu.trimestre_suivant()
	_maj()


## « Mars 1953 » : le mois en cours.
func _date_mois(w) -> String:
	return "%s %d" % [MOIS[(w.t % 4) * 3 + mini(mois, 2)], w.year()]


func _regler_vitesse(k: int) -> void:
	if vitesse > 0:
		_vitesse_avant = vitesse
	vitesse = k
	pause_de_reglage = false
	_horloge = 0.0
	if Sons.has_method("jouer"):
		Sons.jouer("papier", 0.3)
	_maj()


func _maj_vitesses() -> void:
	for k in boutons_vitesse.size():
		boutons_vitesse[k].disabled = bouton_suivant.disabled
		boutons_vitesse[k].set_pressed_no_signal(k == vitesse)
	if bouton_reprendre != null:
		# 0.16a4 : un seul bouton à la fois, celui qui change l'état — « Pause » quand le temps passe, « Reprendre » à l'arrêt
		bouton_reprendre.visible = vitesse == 0 and not bouton_suivant.disabled
		boutons_vitesse[0].visible = not bouton_reprendre.visible
		bouton_reprendre.text = "Reprendre " + VITESSES[clampi(_vitesse_avant, 1, 3)][0]


## 0.10a21 (audit 0.10a20) : un réglage en cours (brouillon du bureau d'études, prix, production, prêt…) met le
## temps en pause, pour qu'aucun trimestre ne passe pendant qu'on réfléchit ; « Reprendre » rend la vitesse d'avant.
## Si le temps était déjà arrêté, rien ne change.
func pause_reglage() -> void:
	if vitesse <= 0 or etape != "jeu" or Jeu.finie():
		return
	_vitesse_avant = vitesse
	vitesse = 0
	_horloge = 0.0
	pause_de_reglage = true
	_maj_vitesses()
	_message("En pause pendant le réglage : « Reprendre » relance le temps à la même vitesse.", true)


## L'allure de la ville : celle du temps. Arrêtée en pause et derrière une fenêtre, comme les mois ; vivante pendant
## la contemplation, le film de la ville, la fondation et après la fin de la partie.
func allure_ville() -> float:
	if ville_vive or contemplation or etape != "jeu" or Jeu.finie():
		return maxf(1.0, ALLURES[vitesse])
	return 0.0 if calque_fenetres.get_child_count() > 0 else ALLURES[vitesse]


## Le temps qui passe : arrêté par la pause, une fenêtre ouverte, la fondation ou la fin de partie.
func _temps(delta: float) -> void:
	if vitesse <= 0 or etape != "jeu" or Jeu.finie() or calque_fenetres.get_child_count() > 0:
		return
	_horloge += delta
	if _horloge < SECONDES_MOIS[vitesse]:
		return
	_horloge = 0.0
	mois += 1
	if mois >= 3:
		mois = 0
		_en_continu = true
		_prendre_vignette()
		Jeu.trimestre_suivant()
		_en_continu = false
		_maj()
	else:
		_maj_mois()             # 0.10a18 : un mois ne change que la date (le reste de l'interface suit le trimestre)


## La date et la saison seulement : ce qui change d'un mois à l'autre (refaire toute l'interface chaque mois donnait
## un à-coup sensible sur tablette, toutes les 1,5 s en vitesse rapide).
func _maj_mois() -> void:
	Jeu.mois = mois
	if not Jeu.en_cours() or Jeu.finie() or Jeu.en_faillite():
		_maj()
		return
	var w := Jeu.world
	stats["date"].text = _date_mois(w)
	var sais: String = Carte.saison_de(w)
	stats["reste"].text = ("%s · " % Carte.NOMS_SAISONS[sais] if sais != "" else "") + "trimestre %d sur %d" % [mini(w.t + 1, w.end_t), w.end_t]


## Joue jusqu'à quatre trimestres ; un rapport important arrête la série.
func _annee() -> void:
	_serie_annee = true
	_avancer(4)
	_serie_annee = false


## Jusqu'à la prochaine décision : comme « Un an », mais jusqu'à trois ans ; le rapport d'un trimestre qui
## compte (offre, lancement, recherche aboutie, clients perdus, pertes…) arrête la série.
func _jusqua_decision() -> void:
	_avancer(12)


func _avancer(n: int) -> void:
	if etape != "jeu" or Jeu.finie():
		return
	_rafale = n
	_serie = []
	while _rafale > 0 and not Jeu.finie() and calque_fenetres.get_child_count() == 0:
		_rafale -= 1
		Jeu.trimestre_suivant()
	_rafale = 0
	# « Un an » est allé au bout sans urgence : un seul journal pour l'année, avec toutes ses nouvelles
	if _serie_annee and _serie.size() > 1 and calque_fenetres.get_child_count() == 0:
		var garde := false
		for x in _serie:
			if Jeu.important(x) or not Jeu.rapports_importants:
				garde = true
		if garde:
			_rapport(_bilan_serie(_serie))
	_serie = []


## Le journal d'une série de trimestres : le tableau du dernier, les comptes et les ventes additionnés, toutes les
## nouvelles datées.
func _bilan_serie(serie: Array) -> Dictionary:
	var r: Dictionary = serie[-1].duplicate(true)
	r["periode"] = "%s au %s" % [serie[0]["date"], serie[-1]["date"]]
	for k in ["revenue", "profit", "units", "flottes", "rival_units", "rival_revenue"]:
		var s := 0.0
		for x in serie:
			s += float(x.get(k, 0))
		r[k] = int(s) if k in ["units", "flottes", "rival_units"] else s
	var tous := {}
	for x in serie:
		for v in x.get("rivaux", []):
			tous[v["name"]] = int(tous.get(v["name"], 0)) + int(v["units"])
	for v in r.get("rivaux", []):
		v["units"] = tous.get(v["name"], v["units"])
	var nouv := []
	for x in serie:
		for n in x["nouvelles"]:
			nouv.append("%s — %s" % [x["date"], n])
	r["nouvelles"] = nouv
	r["serie"] = true
	return r


func _message(t: String, ok: bool) -> void:
	toast.text = U.accorde(t)
	toast.add_theme_color_override("font_color", S.PAPIER_CLAIR if ok else Color("f6c7bb"))
	toast.visible = true
	toast.modulate.a = 1.0
	toast.reset_size()
	toast.position.x = (size.x - toast.size.x) / 2
	var tw := create_tween()
	tw.tween_interval(2.6)
	tw.tween_property(toast, "modulate:a", 0.0, 0.6)
	tw.tween_callback(func(): toast.visible = false)
	# une dépense vient de partir : de quoi la reprendre, une douzaine de secondes
	if _fondu_annuler != null and _fondu_annuler.is_valid():
		_fondu_annuler.kill()
	barre_annuler.visible = ok and not Jeu.annulable.is_empty() and etape == "jeu"
	if barre_annuler.visible:
		barre_annuler.modulate.a = 1.0
		_fondu_annuler = create_tween()
		_fondu_annuler.tween_interval(12.0)
		_fondu_annuler.tween_property(barre_annuler, "modulate:a", 0.0, 0.8)
		_fondu_annuler.tween_callback(func(): barre_annuler.visible = false)


## Rétablit la partie d'avant la dernière dépense, et rouvre l'écran où l'on était.
func annuler_depense() -> void:
	barre_annuler.visible = false
	var ou := courant
	var section := ""
	if ecrans.has("production") and is_instance_valid(ecrans["production"]):
		section = ecrans["production"].section
	fermer_fenetres()
	if not Jeu.annuler():
		_message("Il n'y a plus rien à annuler.", false)
		return
	_reconstruire_ecrans()
	aller("ville")                 # la ville d'abord, à sa taille : refaite sous une fenêtre, elle se cadrait mal
	if ou != "" and ou != "ville":
		await get_tree().process_frame
		await get_tree().process_frame
		aller(ou)
	if section != "" and ecrans.has("production"):
		ecrans["production"].section = section
		ecrans["production"].rafraichir()
	_maj()


## 0.10a23 : au doigt, les infobulles n'apparaissent pas. Un appui long (une demi-seconde sans bouger) montre celle de
## la commande sous le doigt ; en relâchant, la commande n'est pas déclenchée.
func _input(ev: InputEvent) -> void:
	if ev is InputEventScreenTouch and ev.index == 0:
		if ev.pressed:
			_appui_pos = ev.position
			_appui_t = 0.0
			_appui_montre = false
			bulle.visible = false
		else:
			_appui_t = -1.0
			if _appui_montre:
				create_tween().tween_callback(func(): bulle.visible = false).set_delay(2.5)
	elif ev is InputEventScreenDrag and _appui_t >= 0.0 and ev.position.distance_to(_appui_pos) > 18.0:
		_appui_t = -1.0
		bulle.visible = false
		_appui_montre = false
	elif ev is InputEventMouseButton and not ev.pressed and ev.button_index == MOUSE_BUTTON_LEFT and _appui_montre:
		# le relâchement qui suit une infobulle : on l'emmène hors de la commande, pour qu'elle ne parte pas
		_appui_montre = false
		get_viewport().set_input_as_handled()
		var m := InputEventMouseMotion.new()
		m.position = Vector2(-500, -500)
		m.global_position = m.position
		m.button_mask = MOUSE_BUTTON_MASK_LEFT
		get_viewport().push_input(m)
		var f := InputEventMouseButton.new()
		f.button_index = MOUSE_BUTTON_LEFT
		f.pressed = false
		f.position = m.position
		f.global_position = m.position
		get_viewport().push_input(f)


func _appui_long(delta: float) -> void:
	if _appui_t < 0.0 or _appui_montre:
		return
	_appui_t += delta
	if _appui_t < 0.5:
		return
	# ce qui est devant d'abord : une fenêtre par-dessus tout, sinon la fenêtre de bâtiment et les barres
	var racines: Array = [calque_fenetres] if calque_fenetres.get_child_count() > 0 else ([cadre, barre, barre_bas, bandeau_guide] if cadre.visible else [self])
	var texte := ""
	for rac in racines:
		texte = infobulle_sous(rac, _appui_pos)
		if texte != "":
			break
	if texte == "":
		_appui_t = -1.0
		return
	_appui_montre = true
	_bulle_texte.text = texte
	bulle.visible = true
	bulle.reset_size()
	await get_tree().process_frame
	bulle.reset_size()
	var ecran := get_viewport_rect().size
	bulle.position = Vector2(clampf(_appui_pos.x - bulle.size.x / 2.0, 12, ecran.x - bulle.size.x - 12),
			_appui_pos.y - bulle.size.y - 56 if _appui_pos.y - bulle.size.y - 56 > 12 else _appui_pos.y + 70)


## L'infobulle de la commande la plus en avant sous ce point (ou d'un de ses parents), "" s'il n'y en a pas.
func infobulle_sous(n: Node, pos: Vector2) -> String:
	if n is CanvasItem and not n.visible:
		return ""
	if n == bulle:
		return ""
	for i in range(n.get_child_count() - 1, -1, -1):
		var t := infobulle_sous(n.get_child(i), pos)
		if t != "":
			return t
	if n is Control and n.tooltip_text.strip_edges() != "" and (n.get_global_transform() * Rect2(Vector2.ZERO, n.size)).has_point(pos):
		return n.tooltip_text
	return ""


## Sur tablette : la partie est sauvegardée quand l'appli passe en arrière-plan (Android peut la fermer sans prévenir) ;
## « retour » ferme la fenêtre ouverte au lieu de quitter le jeu.
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if etape == "jeu":
			Jeu.sauver_auto()
	elif what == NOTIFICATION_WM_GO_BACK_REQUEST:
		if etape != "jeu":
			return
		Jeu.sauver_auto()
		if contemplation:
			contempler(false)
		elif calque_fenetres.get_child_count() > 0:
			fermer_fenetres()
		elif fenetre_ouverte != "":
			aller("ville")
		else:
			_options()


## `recent` : la sauvegarde la plus récente, automatique comprise (écran titre) ; sinon celle du joueur (« Charger »).
func _charger(recent: bool = false) -> void:
	_charger_fichier(Jeu.fichier_recent() if recent else Jeu.FICHIER)


func _charger_fichier(chemin: String) -> void:
	fermer_fenetres()
	vitesse = 0                  # une partie reprise attend qu'on relance le temps
	mois = 0
	_horloge = 0.0
	if Jeu.charger(chemin):
		etape = "jeu"
		_reconstruire_ecrans()
		aller("ville")
		_guide_vu = {}
		_guide_affiche = ""
		_maj()
		_guide_maj()


func _reconstruire_ecrans() -> void:
	for k in ecrans:
		ecrans[k].queue_free()
	ecrans = {}
	_en_ville = ""
	courant = ""
	fenetre_ouverte = ""
	_onglet_de = {}
	cadre.visible = false


# ----------------------------------------------------------------------------- fenêtres
func fermer_fenetres() -> void:
	for ch in calque_fenetres.get_children():
		calque_fenetres.remove_child(ch)
		ch.queue_free()
	calque_fenetres.mouse_filter = Control.MOUSE_FILTER_IGNORE


## 0.16a4 : le bouton qui referme est toujours au même endroit, en haut à droite, sur la ligne du titre, et toujours le
## même (papier clair, une croix). Les fenêtres l'écrivent en bas de leur contenu ; il est monté ici.
func _fermeture_en_haut(contenu: Control) -> void:
	if not contenu is VBoxContainer or contenu.get_child_count() < 2:
		return
	var b: Button = null
	for x in contenu.find_children("*", "Button", true, false):
		if x.text in ["Fermer", "Plus tard"]:
			b = x
	if b == null:
		return
	var rang := b.get_parent()
	rang.remove_child(b)
	if rang != contenu and rang.get_children().all(func(x): return not (x is Button or x is Label or x is RichTextLabel)):
		rang.visible = false                     # la rangée du bas n'avait que lui
	b.text += "  ✕"
	for k in ["normal", "hover", "pressed", "disabled"]:
		b.remove_theme_stylebox_override(k)
	for k in ["font_color", "font_hover_color", "font_pressed_color", "font_hover_pressed_color", "font_focus_color", "font_disabled_color"]:
		b.remove_theme_color_override(k)
	b.custom_minimum_size = Vector2(0, S.HAUT_BOUTON)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	b.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	b.set_meta("fermeture", true)
	var titre := contenu.get_child(0)
	if titre is HBoxContainer:
		if not titre.get_children().any(func(x): return x.size_flags_horizontal & Control.SIZE_EXPAND):
			titre.add_child(U.etire())
		titre.add_child(b)
		return
	contenu.remove_child(titre)
	var h := U.hbox(12)
	titre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(titre)
	h.add_child(b)
	contenu.add_child(h)
	contenu.move_child(h, 0)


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
	_fermeture_en_haut(contenu)
	var p := U.panneau(S.PAPIER, 26)
	p.add_theme_stylebox_override("panel", S.papier(26))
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
	var t := TextureRect.new()                  # 0.15a3 : l'emblème du jeu
	t.texture = load("res://assets/marque/motor_empire.png")
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.custom_minimum_size = Vector2(0, 230)
	t.set_meta("logo", true)
	v.add_child(t)
	var st := U.label("Constructeur automobile · 1950 – 1960, ou jusqu'en 1975", 20, S.ENCRE_DOUCE, 700)
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(st)
	v.add_child(U.separateur())
	v.add_child(U.texte("Au sortir de la guerre, la France veut des voitures. Fondez votre marque, dessinez vos modèles, " +
			"ouvrez vos concessions quartier par quartier et faites mieux que [b]Montclair[/b], le constructeur populaire déjà installé, " +
			"et [b]Adler[/b], la marque de prestige.", 18))
	v.add_child(U.espace(6))
	var b1 := U.bouton_fort("Nouvelle partie", _fonder, S.BORDEAUX, 22)
	b1.custom_minimum_size.y = 82
	v.add_child(b1)
	if etape_avant == "jeu":
		v.add_child(U.bouton("Revenir à la partie en cours", func(): etape = "jeu"; fermer_fenetres(); _maj(), "", 19))
	var b2 := U.bouton("Reprendre la partie sauvegardée", _charger.bind(true), "La plus récente : votre sauvegarde, ou la sauvegarde automatique faite à chaque trimestre.", 19)
	b2.disabled = not Jeu.sauvegarde_existe()
	v.add_child(b2)
	v.add_child(U.bouton("Toutes les sauvegardes…", _sauvegardes, "Vos trois emplacements, et pour chaque partie ses derniers trimestres et le début de chaque décennie.", 18))
	v.add_child(U.bouton("Musée automobile", musee, "Toutes vos marques, partie après partie : leurs voitures, leurs records, leurs unes.", 18))
	v.add_child(U.bouton("Options : son, saisons sur la ville", _options, "", 19))
	v.add_child(U.bouton("Guide du joueur", _guide, "", 18))
	v.add_child(U.bouton("Quitter", func(): get_tree().quit(), "", 19))
	# 0.10a13 : sur grand écran, le menu à gauche, la ville qui vit à droite
	fenetre(v, 620, false, Vector2(0.27, 0.5) if size.x >= 1500.0 else Vector2(0.5, 0.42))


# ----------------------------------------------------------------------------- écran d'accueil animé (0.10a13)
## Au menu principal, l'interface du jeu s'efface et la caméra se promène lentement dans la ville : le centre, la gare,
## le front de mer, les usines, le circuit d'essai… Elle s'éloigne un peu entre deux haltes, comme vue d'avion.
var _ui_titre := false
var _promenade_pts: Array = []
var _promenade_t := 0.0
const PROMENADE_ETAPE := 15.0       # secondes d'une halte à la suivante


func _interface_titre() -> void:
	var titre := etape == "titre"
	if (titre == _ui_titre and not titre) or barre == null:
		return
	_ui_titre = titre
	var montrer := not titre and not contemplation
	barre.visible = montrer
	barre_bas.visible = montrer
	_maj_lectures()                         # 0.16a3 : la barre Ville, Ventes, Production… restait derrière le menu
	var v = ecrans.get("ville")
	if v != null:
		for n in [v.nouvelles, v.legende]:
			if n != null:
				n.visible = montrer
		if v.carte != null and v.carte.calque != null:
			v.carte.calque.visible = not titre            # ni noms de quartiers ni étiquettes d'usines au menu
			# 0.16a3 : au menu, la ville est un décor ; la toucher n'ouvre rien et n'interrompt pas la promenade
			v.carte.mouse_filter = Control.MOUSE_FILTER_IGNORE if titre else Control.MOUSE_FILTER_STOP
			if titre:
				v.carte.oublier_doigts()
				v.selection = ""
				v.fiche.visible = false
	if not titre:
		_promenade_pts.clear()


func _promenade(delta: float) -> void:
	if etape != "titre" or not ecrans.has("ville"):
		return
	var carte = ecrans["ville"].carte
	if carte == null or carte.ville == null or carte.ville.carte.is_empty():
		return
	if _promenade_pts.is_empty():
		_promenade_pts = points_promenade(carte.ville)
		_promenade_t = 0.0
		if _promenade_pts.is_empty():
			return
	_promenade_t += delta
	var n := _promenade_pts.size()
	var k := int(_promenade_t / PROMENADE_ETAPE) % n
	var f := fmod(_promenade_t, PROMENADE_ETAPE) / PROMENADE_ETAPE
	var s := smoothstep(0.0, 1.0, clampf((f - 0.25) / 0.75, 0.0, 1.0))     # un quart du temps à l'arrêt, puis le vol
	var a: Array = _promenade_pts[k]
	var b: Array = _promenade_pts[(k + 1) % n]
	var p: Vector2 = Vector2(a[0]).lerp(b[0], s) + Vector2(sin(_promenade_t * 0.11), cos(_promenade_t * 0.09)) * 18.0
	var z: float = lerpf(a[1], b[1], s) * (1.0 - 0.35 * sin(PI * s))
	carte.viser(p, z * clampf(carte.size.x / 1920.0, 0.6, 1.4))


## Les haltes de la promenade : [point de la ville, zoom].
func points_promenade(ville) -> Array:
	var out := []
	for q in ["centre", "touristique", "bourgeois", "residentiel", "ouvrier"]:
		var c: Vector2 = ville.centre_quartier(q)
		if c != Vector2.ZERO:
			out.append([c, 0.42])
	for a in ville.parcelles:
		if a.get("famille", "") == "gare":
			out.insert(1, [ville.centre_parcelle(a), 0.48])
			break
	if ville.usines.has("usine_rival") and not ville.usines["usine_rival"].is_empty():
		out.insert(mini(3, out.size()), [ville.usines["usine_rival"][0][0].position + Vector2(0, -80), 0.4])
	if not ville.circuit.is_empty():
		var r: Rect2 = ville.circuit["rect"]
		out.insert(mini(4, out.size()), [ville.ecran(r.get_center().x, r.get_center().y), 0.36])
	return out


## Son et saisons, gardés d'une partie à l'autre (fenêtre Options).
func _reglages(v: VBoxContainer) -> void:
	var hs := U.hbox(8)
	hs.add_child(U.label("Son", 18, S.ENCRE_DOUCE))
	var niveau := U.label("", 18, S.ENCRE, 700)
	niveau.custom_minimum_size.x = 150
	niveau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dire := func(): niveau.text = "coupé" if Sons.coupe else "%d %%" % int(round(Sons.volume * 100))
	dire.call()
	var moins := U.bouton("−", func(): Sons.coupe = false; Sons.volume = Sons.volume - 0.1; Sons.enregistrer(); dire.call())
	var plus := U.bouton("+", func(): Sons.coupe = false; Sons.volume = Sons.volume + 0.1; Sons.enregistrer(); dire.call())
	moins.custom_minimum_size.x = 62
	plus.custom_minimum_size.x = 62
	hs.add_child(moins)
	hs.add_child(niveau)
	hs.add_child(plus)
	hs.add_child(U.bouton("Couper / remettre", func(): Sons.coupe = not Sons.coupe; Sons.enregistrer(); dire.call()))
	v.add_child(hs)
	var hm := U.hbox(8)                  # 0.15a7 : la musique a son propre volume
	hm.add_child(U.label("Musique", 18, S.ENCRE_DOUCE))
	var nm := U.label("", 18, S.ENCRE, 700)
	nm.custom_minimum_size.x = 150
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var dire_m := func(): nm.text = "aucune" if Sons.musique <= 0.001 else "%d %%" % int(round(Sons.musique * 100))
	dire_m.call()
	for pas in [-0.1, 0.1]:
		var bm := U.bouton("−" if pas < 0 else "+", func(): Sons.musique = snappedf(Sons.musique + pas, 0.1); Sons.enregistrer(); dire_m.call())
		bm.custom_minimum_size.x = 62
		bm.set_meta("musique", pas)
		hm.add_child(bm)
		if pas < 0:
			hm.add_child(nm)
	v.add_child(hm)
	var cs := CheckBox.new()
	cs.text = "Saisons sur la ville : lumière, pluie, neige, réverbères"
	cs.tooltip_text = "À décocher si la tablette peine à afficher la ville."
	cs.focus_mode = Control.FOCUS_NONE
	cs.button_pressed = Sons.saisons
	cs.toggled.connect(func(on): Sons.saisons = on; Sons.enregistrer(); _maj())
	v.add_child(cs)
	var co := CheckBox.new()                  # 0.14a2
	co.text = "Ombres : celles des bâtiments et des arbres, celles des nuages par beau temps"
	co.tooltip_text = "Les ombres s'allongent en hiver et pâlissent sous la pluie. Les voitures et les passants s'assombrissent en passant à l'ombre."
	co.focus_mode = Control.FOCUS_NONE
	co.button_pressed = Sons.ombres
	co.set_meta("option_ombres", true)
	co.toggled.connect(func(on): Sons.ombres = on; Sons.enregistrer())
	v.add_child(co)
	# 0.11a4 : les rendus de la ville, à comparer ; le changement est immédiat
	var Rendu := preload("res://jeu/rendu_ville.gd")
	var hr := U.hbox(10)
	hr.add_child(U.label("Rendu de la ville", 17, S.ENCRE, 600))
	var or_ := OptionButton.new()
	or_.focus_mode = Control.FOCUS_NONE
	or_.tooltip_text = "À l'essai : même ville, autre aspect. Les textes et les fenêtres restent nets."
	for k in Rendu.PROFILS:
		or_.add_item(Rendu.PROFILS[k]["nom"])
		or_.set_item_metadata(or_.item_count - 1, k)
		if k == Sons.rendu:
			or_.select(or_.item_count - 1)
	or_.item_selected.connect(func(i): Sons.rendu = or_.get_item_metadata(i); Sons.enregistrer())
	hr.add_child(or_)
	hr.add_child(U.label("Finesse", 17, S.ENCRE, 600))
	var of_ := OptionButton.new()
	of_.focus_mode = Control.FOCUS_NONE
	of_.tooltip_text = "Une ville dessinée moins finement soulage la carte graphique. L'interface reste en pleine résolution."
	for x in Rendu.FINESSES:
		of_.add_item("%d %%" % int(round(x * 100)))
		if is_equal_approx(x, Sons.finesse):
			of_.select(of_.item_count - 1)
	of_.item_selected.connect(func(i): Sons.finesse = Rendu.FINESSES[i]; Sons.enregistrer())
	hr.add_child(of_)
	v.add_child(hr)
	var cf := CheckBox.new()
	cf.text = "Afficher les images par seconde"
	cf.tooltip_text = "Un compteur en haut à droite, avec le temps de calcul, de dessin et de carte graphique : au-dessous de 30, la ville peine."
	cf.focus_mode = Control.FOCUS_NONE
	cf.button_pressed = Sons.fps
	cf.toggled.connect(func(on): Sons.fps = on; Sons.enregistrer())
	v.add_child(cf)
	var ce := CheckBox.new()
	ce.text = "Mode économie (tablettes modestes)"
	ce.tooltip_text = "Un passant sur deux, moins de voitures, ni halos de réverbères, ni teinte des arbres, ni neige sur les toits."
	ce.focus_mode = Control.FOCUS_NONE
	ce.button_pressed = Sons.economie
	ce.toggled.connect(func(on): Sons.economie = on; Sons.enregistrer())
	v.add_child(ce)
	var c30 := CheckBox.new()
	c30.text = "Images régulières : 30 par seconde"
	c30.tooltip_text = "Une cadence stable plutôt qu'une cadence haute qui varie ; la tablette chauffe moins. Conseillé sur tablette."
	c30.focus_mode = Control.FOCUS_NONE
	c30.button_pressed = Sons.cadence_30
	c30.toggled.connect(func(on): Sons.cadence_30 = on; Sons.regler_cadence(); Sons.enregistrer())
	v.add_child(c30)
	var cgt := CheckBox.new()
	cgt.text = "Grand texte (+15 %)" + ("" if etape == "titre" else " — au prochain lancement du jeu")
	cgt.tooltip_text = "Tous les textes un peu plus gros, pour lire la tablette posée sur les genoux."
	cgt.focus_mode = Control.FOCUS_NONE
	cgt.button_pressed = Sons.grand_texte
	cgt.toggled.connect(func(on):
		Sons.grand_texte = on
		Sons.enregistrer()
		if etape == "titre":          # à l'accueil, rien à perdre : l'interface se refait tout de suite
			S.echelle_texte = 1.15 if on else 1.0
			get_tree().reload_current_scene())
	v.add_child(cgt)


## Fenêtre Options : en partie, sauvegarder et charger ; partout, le son, les saisons, le guide ; puis le menu
## principal. Ouverte par le bouton de la barre, la touche Échap ou le bouton retour de la tablette.
func _options() -> void:
	_prendre_vignette()
	var en_partie := etape == "jeu"
	var v := U.vbox(12)
	v.add_child(U.titre("Options", 30, S.BORDEAUX))
	# 0.11a6 : le milieu défile — la fenêtre dépassait de l'écran (1 247 unités pour 1 200, et 1 080 sur PC)
	var corps := U.vbox(12)
	if en_partie:
		v.add_child(U.bouton_fort("Reprendre la partie", fermer_fenetres, S.VERT, 19))
		corps.add_child(U.titre("Partie", 20))
		var etat := U.label("", 15, S.ENCRE_DOUCE, 500)
		var sauve := U.bouton("Sauvegarder la partie", func():
			if Jeu.sauver():
				etat.text = "Partie sauvegardée : %s." % Jeu.world.date(), "Garde la partie dans votre sauvegarde ; une sauvegarde automatique est faite à chaque trimestre.", 18)
		corps.add_child(sauve)
		var charge := U.bouton("Charger votre sauvegarde", Callable(), "Reprend la partie telle que vous l'avez sauvegardée.", 18)
		charge.disabled = not Jeu.sauvegarde_manuelle_existe()
		var confirme := [false]
		charge.pressed.connect(func():
			if not confirme[0]:           # en deux temps : la partie en cours serait perdue
				confirme[0] = true
				charge.text = "Confirmer : la partie en cours sera remplacée"
				etat.text = "Ce qui n'est pas sauvegardé sera perdu."
				return
			_charger())
		corps.add_child(charge)
		corps.add_child(U.bouton("Toutes les sauvegardes…", _sauvegardes, "Trois emplacements, les derniers trimestres et le début de chaque décennie de chaque partie.", 18))
		corps.add_child(U.bouton("Musée automobile", musee, "Toutes vos marques, partie après partie : leurs voitures, leurs records, leurs unes.", 18))
		if Jeu.en_cours() and Jeu.fondee():
			corps.add_child(U.bouton("La ville au fil des ans", film_ville, "La ville depuis 1950 en une demi-minute : les îlots sortent de terre dans l'ordre où ils ont été bâtis.", 18))
		corps.add_child(etat)
	corps.add_child(U.titre("Son et affichage", 20))
	_reglages(corps)
	v.add_child(_defilant(corps, size.y - 400.0))
	v.add_child(U.separateur())
	var bas := U.hbox(10)
	if en_partie:
		bas.add_child(U.bouton("Guide du joueur", _guide, "", 17))
		bas.add_child(U.bouton("Menu principal", _ecran_titre, "Nouvelle partie, partie sauvegardée, quitter. La partie en cours reste ouverte.", 17))
		bas.add_child(U.bouton("Quitter le jeu", func(): Jeu.sauver_auto(); get_tree().quit(), "La partie est gardée dans la sauvegarde automatique.", 17))
	else:
		bas.add_child(U.bouton_fort("Retour au menu", _ecran_titre, S.VERT, 18))
	v.add_child(bas)
	fenetre(v, 620)


## Sur tablette ou navigateur, si la ville tourne à moins de 28 images par seconde en moyenne sur 20 secondes de jeu
## (fenêtres fermées), le mode économie est proposé, une seule fois.
const FPS_SEUIL := 28.0
var _sonde := [0.0, 0]


func _sonde_fps(delta: float) -> void:
	if Sons.economie or Sons.economie_proposee or not (OS.has_feature("mobile") or OS.has_feature("web")):
		return
	if etape != "jeu" or calque_fenetres.get_child_count() > 0 or bandeau_guide.visible:
		return
	_sonde[0] += minf(delta, 0.25)          # un à-coup de chargement ne compte pas pour plus d'un quart de seconde
	_sonde[1] += 1
	if _sonde[0] < 20.0:
		return
	var moyenne: float = _sonde[1] / _sonde[0]
	_sonde = [0.0, 0]
	if moyenne < FPS_SEUIL:
		proposer_economie(moyenne)


func proposer_economie(moyenne: float) -> void:
	Sons.economie_proposee = true
	Sons.enregistrer()
	var v := U.vbox(12)
	v.add_child(U.titre("La ville est un peu lourde", 26, S.BORDEAUX))
	v.add_child(U.label(("Cet appareil affiche environ %d images par seconde sur la ville. Le mode économie l'allège : un passant "
			+ "sur deux, moins de voitures, ni halos autour des réverbères, ni neige sur les toits. La partie n'y change "
			+ "rien, et le réglage reste dans les Options.") % int(round(moyenne)), 17, S.ENCRE, 520))
	var bas := U.hbox(10)
	bas.add_child(U.bouton_fort("Activer le mode économie", func(): Sons.economie = true; Sons.enregistrer(); fermer_fenetres(), S.VERT, 18))
	bas.add_child(U.bouton("Garder la ville complète", fermer_fenetres, "", 17))
	v.add_child(bas)
	fenetre(v, 580)


## Compteur d'images par seconde (Options) : en haut à droite, par-dessus tout, rafraîchi deux fois par seconde.
var compteur_fps: Label
var _fps_t := 0.0
var _images: Array = []            # durée des 240 dernières images


func _compteur_fps(delta: float) -> void:
	if compteur_fps == null:
		var c := CanvasLayer.new()
		c.layer = 100
		add_child(c)
		compteur_fps = Label.new()
		compteur_fps.add_theme_font_size_override("font_size", 18)
		compteur_fps.add_theme_color_override("font_color", Color("f3e3a6"))
		compteur_fps.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.85))
		compteur_fps.add_theme_constant_override("outline_size", 5)
		compteur_fps.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		compteur_fps.position = Vector2(-430, 70)
		compteur_fps.size = Vector2(420, 80)
		compteur_fps.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		compteur_fps.grow_horizontal = Control.GROW_DIRECTION_BEGIN      # 0.16a3 : la ligne longue sortait de l'écran
		compteur_fps.mouse_filter = Control.MOUSE_FILTER_IGNORE
		c.add_child(compteur_fps)
		compteur_fps.visible = false
	if compteur_fps.visible != Sons.fps:
		RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), Sons.fps)
	compteur_fps.visible = Sons.fps
	if not Sons.fps:
		return
	_fps_t += delta
	_images.append(delta)
	if _images.size() > 240:
		_images = _images.slice(-240)
	if _fps_t >= 0.5:
		_fps_t = 0.0
		var n := int(Engine.get_frames_per_second())
		# 0.11a4 : où passe le temps — calculs du jeu, préparation du dessin, carte graphique
		var vp := get_viewport().get_viewport_rid()
		var gpu := RenderingServer.viewport_get_measured_render_time_gpu(vp)
		var cpu := RenderingServer.viewport_get_measured_render_time_cpu(vp)
		var rv = ecrans["ville"].carte.rendu if ecrans.has("ville") else null
		if rv != null and rv.fenetre != null:          # la ville dans sa propre fenêtre de rendu : on ajoute sa part
			var v2: RID = rv.fenetre.get_viewport_rid()
			RenderingServer.viewport_set_measure_render_time(v2, true)
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(v2)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(v2)
		var tri := _images.duplicate()
		tri.sort()
		var p95: float = tri[int(tri.size() * 0.95)] * 1000.0 if tri.size() > 20 else 0.0
		var carte_z: float = ecrans["ville"].carte.zoom if ecrans.has("ville") else 0.0
		compteur_fps.text = "%d images/s · 95 %% sous %.0f ms\ncalcul %.1f ms · dessin %.1f ms · carte graphique %s\n%d appels · %d Mo vidéo · zoom %.2f" % [n, p95,
				Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, cpu,
				("%.1f ms" % gpu) if gpu > 0.0 else "non mesurée", int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)), int(Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0), carte_z]
		compteur_fps.add_theme_color_override("font_color", Color("f3e3a6") if n >= 30 else Color("ff9a7a"))


func _unhandled_input(ev: InputEvent) -> void:
	if ev.is_action_pressed("ui_cancel") and etape == "jeu":
		get_viewport().set_input_as_handled()
		if contemplation:
			contempler(false)
		elif calque_fenetres.get_child_count() > 0:
			fermer_fenetres()
		else:
			_options()


## Guide du joueur : ce que chaque espace permet, et les limites du jeu.
const GUIDE := [
	["Le principe", "Vous dirigez un constructeur automobile de 1950 à 1960 dans la démonstration, à 1975 dans le jeu complet, dans une ville de six quartiers, face à [b]Montclair[/b] (bleu, populaire) et [b]Adler[/b] (prune, prestige). Le jeu avance [b]trimestre par trimestre[/b] : vous réglez ce que vous voulez, puis « Trimestre suivant ». « Un an » joue quatre trimestres ; « Décision » avance jusqu'à ce que quelque chose demande votre attention. À la fin de la partie, on compare la [b]valeur des entreprises[/b], et un [b]palmarès[/b] de six titres est décerné (le plus de voitures vendues, de technologies, de concessions, la meilleure réputation, le plus de trimestres en bénéfice) : la vitrine du bureau dit à tout moment qui les tient. Une trésorerie à sec ne suffit pas à vous couler : le découvert devient une dette ; c'est [b]plusieurs trimestres de suite au-delà de votre ligne de crédit[/b] qui mènent à la faillite : quatre en normal, huit en facile, deux en difficile."],
	["La ville et la barre des bâtiments", "La ville reste toujours à l'écran. En bas, la [b]barre[/b] : Ville, Direction, Études, Usine, Commerce, Catalogue, Finances, Journal. En haut de la ville, quatre [b]lectures de la carte[/b] : Vue normale, Ventes, Production, Parts de marché. Chaque bâtiment s'ouvre en fenêtre par-dessus la ville ; « Retour à la ville », ou toucher la ville autour de la fenêtre, la referme. À gauche, vos affaires [b]à décider[/b] ; la flèche de l'en-tête range cette colonne dans un bouton qui les compte. En haut, « Journal » ouvre [b]L'Écho de l'Automobile[/b] (une une par trimestre, anciens numéros compris) et « Contempler » masque toute l'interface pour regarder la ville vivre."],
	["Dans la ville", "· Toucher un [b]quartier[/b] : ses acheteurs, ce qu'ils attendent d'une voiture, qui leur en vend.\n· Toucher un [b]terrain à vendre[/b] : son adresse, sa portée (les quartiers d'où l'on vient jusqu'à lui), son prix, la prévision de ventes ; vous y ouvrez une concession. \n· [b]Racheter un îlot de maisons[/b] : dans la fiche d'un quartier, « Choisir un îlot sur la carte » montre ceux qui peuvent laisser la place à une concession. C'est plus cher, et on démolit pendant un trimestre.\n· Toucher une [b]concession[/b] (la vôtre ou celle d'un concurrent) : ce qu'elle expose, ce qu'elle a vendu au dernier trimestre, ce qu'elle coûte ; vous pouvez fermer la vôtre. Une concession qui vient d'ouvrir donne son premier bilan au trimestre suivant.\n· Toucher votre [b]usine[/b] : on y entre, ou on monte au bureau d'études.\n· Les voitures qui roulent sont celles qui ont été vendues, à la couleur de leur marque : la rue montre qui gagne le quartier.\n· [b]La ville change de visage d'une partie à l'autre[/b] : ville ouvrière, ville de notables, station balnéaire… La carte reste la même, mais les quartiers n'ont pas le même nombre d'acheteurs ni tout à fait les mêmes moyens. La fenêtre de la fondation le dit, et la fiche de chaque quartier donne ses chiffres : la voiture et les adresses qui gagnaient la dernière fois ne sont pas forcément les bonnes."],
	["Votre marque", "À la fondation, vous choisissez un [b]nom[/b], une [b]couleur[/b] parmi huit teintes d'époque et un [b]emblème[/b]. La couleur est celle de vos voitures, de vos concessions et des drapeaux de votre usine ; elle ne change plus en cours de partie."],
	["L'usine", "En haut, [b]la chaîne[/b] : vos modèles y avancent de poste en poste, au rythme de la production. Par modèle : production [b]automatique[/b] (elle suit les ventes) ou [b]objectif[/b] fixé à la main ; le stock. Pour l'usine : [b]agrandir ou réduire[/b] la capacité (l'agrandissement arrive au trimestre suivant ; [b]trois agrandissements au plus[/b], de 100 à 300 places, pour vous comme pour les concurrents : ensuite le terrain est plein). Une usine pleine laisse partir des clients ; une usine à moitié vide coûte ses frais fixes."],
	["Le bureau d'études", "Deux onglets.\n· [b]Dessiner une voiture[/b] : type de carrosserie (berline, break, coupé, citadine, utilitaire), [b]ligne[/b] (Moderne ou Élégance : chacune sa silhouette ; selon les règles de la partie, elle change aussi les notes), moteur, finition, options, prix. Le développement prend plusieurs trimestres et coûte cher. Les notes (confort, fiabilité, économie, prestige, performances, utilité) sont celles que comparent les acheteurs de chaque quartier.\n· [b]Recherche[/b] : un budget par trimestre et un programme à la fois, rangés en trois sous-catégories — [b]Conception[/b] (vos prochaines voitures), [b]Fabrication[/b] (l'usine, toute la gamme), [b]Équipements[/b] (des options). Le premier à aboutir dépose un [b]brevet[/b] : six trimestres d'exclusivité, puis les suivants paient une licence."],
	["Commerce", "Votre marque (notoriété, réputation, image), le [b]budget de publicité[/b] et les campagnes, avec leur coût total et leur effet estimé (la [b]télévision[/b] s'ouvre à la réclame en octobre 1968, dans le jeu complet), le [b]tableau de vos concessions[/b] (ventes, résultat, hall, atelier), les quartiers où vous n'êtes pas, et ce que font vos concurrents."],
	["Catalogue et musée", "Toutes les voitures en vente, les vôtres et celles des concurrents, avec leurs notes et leurs prix ; et les modèles retirés. C'est ici qu'on change un [b]prix[/b], qu'on [b]modernise[/b] une voiture (retouche de style, autre moteur, autre finition) ou qu'on la [b]retire[/b]."],
	["Finances", "Trois onglets.\n· [b]Les comptes[/b] : en tête, le diagnostic — combien de voitures il faut vendre pour l'équilibre, combien il en manque, trois chemins pour agir. Dessous, le compte de résultat, ce qui a changé depuis le trimestre dernier, les courbes et ce que vaut l'entreprise.\n· [b]La banque[/b] : votre découvert, dans la limite de la ligne de crédit, et les prêts des trois banques.\n· [b]Étude de marché[/b] : pour chaque carrosserie, la voiture que vos quartiers récompenseraient le mieux ; et les nouvelles des derniers trimestres."],
	["Les interventions", "De temps en temps, un personnage vient vous proposer quelque chose : commande de flotte, prêt, modernisation de l'outillage, terrain cédé par la ville, transfert de technologie, match de presse, revendication du personnel. Chaque carte donne ses chiffres et son revers ; vous avez [b]deux trimestres[/b] pour répondre, et ne rien répondre vaut refus. Montclair et Adler reçoivent les mêmes offres."],
	["Les décisions permanentes", "Trois de ces interventions se décident aussi [b]à tout moment[/b], sans attendre qu'on vous les propose, mais plus cher :\n· [b]Moderniser l'outillage[/b] (fenêtre de l'usine) : coût de revient −4 % sur les places du moment, trois fois au plus ; 25 % de plus que le devis du directeur d'usine.\n· [b]Acheter un savoir-faire[/b] (bureau d'études, Recherche) : une technologie accessible et sans brevet, acquise sur-le-champ pour deux fois ce qui reste à financer (une fois et demie quand l'ingénieur le propose).\n· [b]Faire essayer une voiture par la presse[/b] (Catalogue) : le même match que celui de la journaliste, mais vous payez la réception, et une fois par an au plus.\nQuand une occasion est en attente, la fenêtre la rappelle : c'est la même décision, moins chère."],
	["Les concessions une par une", "Chaque quartier achète à votre concession [b]la plus proche[/b]. Dans la fenêtre [b]Commerce[/b] (ou sur la concession, dans la ville), « Gérer la concession » ouvre son bilan : ventes par modèle, marge, loyer, résultat.\n· [b]Le hall[/b] n'expose que deux modèles (trois sur un terrain en vue). Les autres s'y vendent sur catalogue, à peu près deux fois moins. Le concessionnaire expose de lui-même ce que ses acheteurs demandent le plus ; vous pouvez choisir à sa place — une berline chère dans le quartier bourgeois rapporte parfois plus que la voiture la plus demandée.\n· [b]Agrandir le hall[/b] : une place de plus, jusqu'à cinq. La fenêtre dit en combien de trimestres elle se paie.\n· [b]Remise locale[/b] : 3, 5, 8 ou 10 % sur tous les modèles, pour les acheteurs de cette concession seulement. Une remise attire moins qu'une baisse de prix affichée du même montant : elle sert à ajuster un quartier, pas à remplacer le bon prix. La fenêtre chiffre les ventes gagnées et la marge, avant de décider.\nSans rien régler, le réseau tourne : les halls sont tenus automatiquement, sans remise. Vos concurrents agrandissent leurs halls et règlent leurs remises une fois par an."],
	["Salon et rallye", "Deux occasions reviennent selon la saison. Au printemps ou à l'été, la directrice commerciale propose un [b]grand stand au Salon de l'automobile[/b] : la notoriété monte tout de suite, puis revient peu à peu vers son niveau habituel ; la carte chiffre ce que le stand rapporterait. En fin d'année, l'ingénieur en chef propose d'engager votre voiture la plus performante dans un [b]rallye[/b] : une victoire de classe fait connaître la marque et grandit sa réputation, un abandon sur panne l'abîme. Les chances sont sur la carte.\nLes occasions tournent : une famille déjà vue revient moins vite, pour laisser la place aux autres."],
	["Ateliers et après-vente", "Chaque voiture que vous vendez reste des années dans les rues. Une concession peut ouvrir un [b]atelier[/b] (fenêtre « Gérer la concession ») : les voitures de votre marque qui roulent dans ses quartiers y viennent à l'entretien, chaque trimestre.\n· Il coûte son prix d'ouverture et un loyer de mécaniciens : tant que peu de vos voitures roulent dans ces quartiers, il perd de l'argent. La fenêtre chiffre son résultat aujourd'hui et dans deux ans, au rythme de vos ventes.\n· Une marque qu'on peut faire réparer près de chez soi se vend mieux : l'atelier attire aussi des acheteurs.\n· [b]Tarif[/b] : modéré (plus de clients reviennent, plus d'acheteurs attirés), normal, ou élevé (chaque entretien rapporte plus, mais moins de clients reviennent).\nMontclair et Adler ouvrent leurs ateliers quand ils se paient, et règlent leur tarif chaque année."],
	["Les coups bas", "Depuis la [b]Direction[/b], onglet Concurrents et ville (ou l'usine d'un concurrent sur la carte), « Ouvrir son dossier » : ce qu'on sait de lui, et trois coups, un seul par trimestre.\n· [b]Espionnage[/b] : ses projets de modèles connus pendant un an, et une part de recherche copiée. Découvert : amende et réputation ternie.\n· [b]Débauchage[/b] : son programme de recherche recule, le vôtre avance. Rien d'illégal ; refusé, il reste les frais.\n· [b]Sabotage[/b] : son usine perd la moitié de sa capacité un trimestre et il paie la remise en état. Fait le plus mal à une usine qui tourne à plein : le dossier le dit. Le plus risqué : découvert, grosse amende et réputation en baisse.\nUn coup ne rapporte que bien visé : le dossier chiffre ce qu'il y a à gagner avant de payer.\nMontclair et Adler en usent aussi, surtout contre le constructeur le mieux valorisé. Un [b]service de sécurité[/b] (Direction, onglet Concurrents et ville) réduit leurs chances de plus de moitié."],
	["La première année guidée", "À la fondation, une case à cocher : pendant 1950, un bandeau sous la barre du haut vous dit quoi regarder, étape par étape (la ville, vos concessions, l'usine, la recherche, la publicité, le bilan, la banque, les terrains, une deuxième voiture, les occasions). Chaque étape se valide quand c'est fait ; on peut en passer une ou arrêter le guide."],
	["L'usine dans le détail", "· [b]La chaîne[/b] : cinq postes, trente équipes. Le poste le plus lent commande la cadence ; votre directeur les répartit, ou vous le faites. Une machine par poste, une cadence soignée ou forcée.\n· [b]Le parc des voitures neuves[/b] : 40 % de la capacité, agrandissable. Ce qui n'y tient pas se loue dehors et perd de sa valeur.\n· [b]Usines[/b] : trois autres terrains en ville, de 150 à 450 places, qu'on peut réserver à une carrosserie."],
	["Les grandes décisions", "Suez en 1956, l'autoroute en 1961, le rallye d'hiver en 1966, Mai 68, la sécurité en 1970, la colère des chaînes en 1971, le choc pétrolier en 1973, l'argent cher en 1974, vos vingt-cinq ans en 1975 : à chacune, trois conduites chiffrées, et vos concurrents choisissent aussi. Sans réponse avant la fin du trimestre, la plus prudente s'applique."],
	["À l'étranger", "Commerce, onglet [b]À l'étranger[/b]. Belgique (1951), Suisse (1952), Allemagne (1954), Italie (1956) : une agence, des frais fixes, une notoriété qui monte quand on livre. La ville est servie d'abord ; ce qui reste se partage entre les commandes. Chaque pays montre ce que vous y [b]vendriez[/b] et ce que l'usine peut y [b]livrer[/b] aujourd'hui. Dans le Marché commun, la douane baisse chaque année de 1959 à juillet 1968."],
	["Banques et enchères", "En plus de la ligne de crédit, [b]trois banques[/b] prêtent, chacune à son taux et à ses conditions (Finances). Un terrain qu'un concurrent veut aussi part [b]aux enchères[/b] : il suit jusqu'à un plafond que personne ne connaît."],
	["Les défis", "À la fondation, « Un défi court » : quatre parties de cinq à huit ans avec un seul but, rappelé dans la colonne de gauche."],
	["L'histoire à la une", "Suez, Mai 68, le choc pétrolier… Quand un événement compte, [b]L'Écho[/b] sort une édition spéciale : ce qui change dans le pays, ce que cela vous coûte ou vous rapporte ce trimestre, et ce que vivent vos concurrents. S'il y a une décision à prendre, elle est dessous."],
	["La ville en fête", "Tous les trois ou quatre ans, le Tour cycliste traverse la ville en juillet, sur un parcours à chaque fois différent. En août, d'autres années, un meeting aérien. Dans le jeu complet, d'autres rendez-vous : la [b]fête foraine[/b] en 1962, sur la digue ou au champ de foire, le [b]rallye d'hiver[/b] en 1966, la [b]flamme olympique[/b] en 1968, la [b]nuit de la Lune[/b] en juillet 1969, une [b]rue piétonne[/b] en 1972, et en 1975 le [b]défilé[/b] de toutes les voitures sorties de vos usines. Un bandeau propose d'aller voir ; vos comptes n'en dépendent pas."],
	["À votre attention", "À gauche, ce que le trimestre vous demande, du plus grave au plus léger : [b]rouge[/b] ce qui vous coûte de l'argent ou expire, [b]orange[/b] ce qui mérite un regard, [b]vert[/b] une occasion. La plus pressée est ouverte ; touchez une autre ligne pour l'ouvrir. Son bouton mène à la décision, et la ligne s'en va quand c'est réglé. « Vu » la met de côté pour un an et demi. [b]Tout le courrier[/b] montre le reste, avec le calendrier."],
	["Rien n'est joué", "À partir de 1953, les directions des autres constructeurs passent. Un premier de la classe [b]s'endort[/b] volontiers : il garde ses prix et ses vieux modèles. Un dernier change de patron et [b]ose[/b] : une nouveauté par an, plus de recherche et de publicité. Les nouvelles l'annoncent, et la fenêtre Concurrents le rappelle.\n· Une marque qui vend plus d'une voiture sur trois en ville finit par [b]lasser[/b] : il faut alors aller chercher des clients à l'étranger.\n· Une maison qui ne sert que deux ou trois quartiers et dont [b]la caisse dort[/b] tente une [b]percée[/b] : un quartier de plus et la voiture qu'il demande, ensemble, parce que l'un sans l'autre ne paie pas. Vos concurrents le font ; quand l'occasion existe pour vous, elle est dans « À votre attention ».\n· À partir de 1960, un [b]groupe étranger[/b] peut entrer au capital d'un concurrent que le premier a distancé : argent, méthodes, techniques. L'avance d'hier ne suffit plus.\n· En 1960, 1965 et 1971, la commune accorde à chaque constructeur [b]un agrandissement de plus[/b], sauf à qui tient déjà quatre dixièmes du marché."],
	["La grande panne", "Une fois par partie, une voiture vendue par milliers tombe en panne partout : c'est le [b]vice de série[/b]. Il frappe surtout celui qui vend beaucoup et met peu dans la recherche [b]au regard de ce qu'il pourrait y mettre[/b] ; une petite maison sans argent n'y est pour rien. La fenêtre Recherche montre votre risque, et les [b]essais d'endurance[/b] le font baisser.\n· Si cela vous arrive : [b]rappeler[/b] coûte cher et passe vite, [b]réparer en silence[/b] coûte moins mais finit parfois dans le journal, [b]nier[/b] ne coûte rien sur le moment.\n· Si cela arrive à un autre, ses clients et parfois un de ses agents changent de marque : c'est le moment de se montrer.\n· Avec les années, les acheteurs exigent des voitures plus [b]fiables[/b] : une gamme qui n'avance pas recule.\n· Il arrive aussi qu'un [b]patron[/b] concurrent se retrouve à la une pour de mauvaises raisons."],
	["Bon à savoir", "· Chaque partie neuve se joue dans une [b]ville tirée au sort[/b] : ses quartiers n'ont ni la même place ni la même taille, et les usines, toujours en périphérie, changent de main. À la fondation, on choisit son paysage (la côte, une rivière ou l'intérieur), on peut en tirer une autre ou reprendre la ville d'origine. Son visage (ce qu'aiment ses habitants) et les débuts de vos concurrents sont aussi tirés au sort.\n· L'emplacement de votre [b]première usine[/b] vient avec la ville ; les suivantes se choisissent.\n· Une seule voiture par carrosserie, cinq au plus ; une seule couleur par marque.\n· À l'étranger, vos concurrents de la ville ne se voient pas : ils comptent parmi les rivaux du pays.\n· Les montants sont en [b]francs[/b], à l'échelle du nouveau franc de 1960 pendant toute la partie : avant 1960, on comptait en anciens francs, cent fois plus (une petite voiture valait alors plus de 400 000 F).\n· Les bruits et la musique sont synthétisés."],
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


## 0.18a1 : une partie neuve se joue dans une ville tirée au sort parmi celles de la réserve ; on peut en changer.
var _ville_choisie := ""
var _ville_section: VBoxContainer


func _fonder() -> void:
	_fondation_usine(Jeu.tirer_ville(Jeu.world.ville if Jeu.world != null else "", _paysage))


## La ville de la partie : son plan, son nom, ce qui la distingue. Elle est bâtie à « Continuer » si on en a changé.
var _paysage := ""                  # 0.18a2 : côte, rivière, intérieur, ou au hasard ; gardé d'une partie à l'autre

func _montrer_ville() -> void:
	var v := _ville_section
	if v == null or not is_instance_valid(v):
		return
	U.vider(v)
	var defi: bool = Jeu.defi != ""
	var cle := "" if defi else _ville_choisie
	var h := U.hbox(18)
	v.add_child(h)
	var plan = preload("res://jeu/plan_ville.gd").new()
	plan.custom_minimum_size = Vector2(270, 152)
	plan.ville = cle
	plan.set_meta("plan_ville", cle)
	h.add_child(plan)
	var d := U.vbox(6)
	d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(d)
	d.add_child(U.titre(Jeu.nom_ville(cle), 22, S.BORDEAUX))
	d.add_child(U.texte(Jeu.phrase_ville(cle) + ("" if not defi else " Les défis s'y jouent toujours."), 16))
	d.add_child(U.texte("[color=#6b5d4f]Usines en noir, terrains de concession en blanc. Les usines sont toujours en périphérie.[/color]", 14))
	# 0.18a2 : le paysage voulu ; la ville est tirée parmi celles de ce paysage
	var hp := U.hbox(6)
	hp.set_meta("paysages", true)
	d.add_child(hp)
	for x in [["", "Au hasard"], ["cote", "Côte"], ["riviere", "Rivière"], ["interieur", "Intérieur"]]:
		var p: String = x[0]
		var bp := U.bouton(x[1], func():
			_paysage = p
			if _ville_choisie == "" or (p != "" and D.paysage(_ville_choisie) != p):
				_ville_choisie = Jeu.tirer_ville(_ville_choisie, p)
			_montrer_ville(), "", 16)
		bp.toggle_mode = true
		bp.set_pressed_no_signal(not defi and _ville_choisie != "" and _paysage == p)
		bp.disabled = defi
		bp.set_meta("paysage", p)
		hp.add_child(bp)
	var hb := U.hbox(8)
	d.add_child(hb)
	var b := U.bouton("Tirer une autre ville", func():
		_ville_choisie = Jeu.tirer_ville(_ville_choisie, _paysage)
		_montrer_ville())
	b.disabled = defi
	b.set_meta("autre_ville", true)
	hb.add_child(b)
	var b0 := U.bouton("La ville d'origine", func():
		_ville_choisie = ""
		_montrer_ville())
	b0.disabled = defi or _ville_choisie == ""
	b0.set_meta("ville_origine", true)
	hb.add_child(b0)


## « Continuer » : si l'on a changé de ville (ou pris un défi), la partie est refondée dans la bonne.
func _s_installer() -> void:
	var cle := "" if Jeu.defi != "" else _ville_choisie
	if Jeu.world.ville == cle:
		return
	var defi := Jeu.defi
	Jeu.nouvelle_partie(_nom_marque, -1, "", cle)
	if defi != "":
		Jeu.regler_defi(defi)
	_reconstruire_ecrans()


func _fondation_usine(ville: String = "") -> void:
	_ville_choisie = ville
	Jeu.nouvelle_partie(_nom_marque, -1, "", ville)
	_reconstruire_ecrans()
	etape = "fondation_usine"
	aller("ville")
	_maj()
	var v := U.vbox(12)
	v.add_child(U.titre("Fondez votre marque", 32, S.BORDEAUX))
	# 0.15a7 : la fenêtre défile si l'écran est trop court (défis ouverts, grand texte) ; « Continuer » reste visible
	var fen := v
	v = U.vbox(12)
	v.add_child(U.texte("Vous disposez de [b]%s[/b] pour l'usine, le développement de votre première voiture et les premiers mois d'exploitation. Vous choisirez vos quartiers, puis votre voiture, et l'usine à sa mesure." % Fmt.money(D.START_ENVELOPE), 18))
	# l'identité de la marque : nom, couleur, emblème — et ce que ça donne sur une voiture
	var ident := U.hbox(24)
	v.add_child(ident)
	var choix := U.vbox(8)
	choix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ident.add_child(choix)
	var apercu := U.vbox(2)
	apercu.custom_minimum_size.x = 250
	ident.add_child(apercu)
	var montrer := func():
		U.vider(apercu)
		var hp := U.hbox(10)
		hp.alignment = BoxContainer.ALIGNMENT_CENTER
		hp.add_child(Jeu.pastille(Jeu.joueur, 54))
		var np := U.titre(_nom_marque if _nom_marque != "" else "Votre marque", 24, Jeu.encre(Jeu.joueur))
		hp.add_child(np)
		apercu.add_child(hp)
		apercu.add_child(Jeu.image_voiture(Jeu.joueur, "berline", Vector2(250, 150)))
		_maj()
	var h := U.hbox(10)
	var ln := U.label("Nom", 18, S.ENCRE_DOUCE)
	ln.custom_minimum_size.x = 84
	h.add_child(ln)
	var nom := LineEdit.new()
	nom.text = _nom_marque
	nom.max_length = 18
	nom.custom_minimum_size.x = 260
	nom.text_changed.connect(func(s): _nom_marque = s.strip_edges(); montrer.call())
	h.add_child(nom)
	choix.add_child(h)
	var hc := U.hbox(6)
	var lc := U.label("Couleur", 18, S.ENCRE_DOUCE)
	lc.custom_minimum_size.x = 84
	hc.add_child(lc)
	var gc := ButtonGroup.new()
	var nom_teinte := U.label("", 16, S.ENCRE, 600)
	for t in Jeu.TEINTES:
		var cle: String = t[0]
		var bc := Button.new()
		bc.toggle_mode = true
		bc.button_group = gc
		bc.focus_mode = Control.FOCUS_NONE
		bc.custom_minimum_size = Vector2(62, 62)
		bc.tooltip_text = t[1]
		bc.button_pressed = cle == Jeu.teinte
		for etat in ["normal", "hover", "pressed"]:
			bc.add_theme_stylebox_override(etat, S.boite(Color(t[2]), S.ENCRE if etat == "pressed" else S.BORD, 4 if etat == "pressed" else 1, 23, 0))
		bc.pressed.connect(func():
			Jeu.teinte = cle
			Jeu._materiaux = {}
			nom_teinte.text = t[1]
			montrer.call())
		hc.add_child(bc)
		if cle == Jeu.teinte:
			nom_teinte.text = t[1]
	hc.add_child(nom_teinte)
	choix.add_child(hc)
	var he := U.hbox(6)
	var le := U.label("Emblème", 18, S.ENCRE_DOUCE)
	le.custom_minimum_size.x = 84
	he.add_child(le)
	var ge := ButtonGroup.new()
	for e in Jeu.EMBLEMES:
		var cle_e: String = e[0]
		var be := Button.new()
		be.toggle_mode = true
		be.button_group = ge
		be.focus_mode = Control.FOCUS_NONE
		be.custom_minimum_size = Vector2(62, 62)
		be.tooltip_text = e[1]
		be.button_pressed = cle_e == Jeu.embleme
		var ie := U.image("res://assets/emblemes/%s.png" % cle_e, Vector2(36, 36), S.ENCRE)
		ie.set_anchors_preset(Control.PRESET_FULL_RECT)
		ie.offset_left = 8
		ie.offset_top = 8
		ie.offset_right = -8
		ie.offset_bottom = -8
		ie.mouse_filter = Control.MOUSE_FILTER_IGNORE
		be.add_child(ie)
		be.pressed.connect(func(): Jeu.embleme = cle_e; montrer.call())
		he.add_child(be)
	choix.add_child(he)
	choix.add_child(U.texte("[color=#6b5d4f]Vos voitures, vos concessions et votre usine porteront cette couleur dans la ville. Montclair roule en bleu, Adler en prune.[/color]", 15))
	montrer.call()
	v.add_child(U.titre("La ville", 22))
	_ville_section = U.vbox(6)
	v.add_child(_ville_section)
	_montrer_ville()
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
		bd.custom_minimum_size = Vector2(170, 62)
		bd.button_pressed = k == Jeu.difficulte
		bd.pressed.connect(func():
			Jeu.regler_difficulte(k)
			aide.text = "[i]%s[/i]" % _desc_difficulte(k))
		hd.add_child(bd)
	v.add_child(hd)
	aide.text = "[i]%s[/i]" % _desc_difficulte(Jeu.difficulte)
	v.add_child(aide)
	# 0.15a1 : la durée — la démonstration s'arrête fin 1960, le jeu complet fin 1975
	v.add_child(U.titre("Durée", 22))
	var hf := U.hbox(10)
	var gf := ButtonGroup.new()
	var aide_f := U.texte("", 16)
	var textes_f := {Jeu.FIN: "[i]Onze années, de 1950 à la fin de 1960 : la partie équilibrée et vérifiée.[/i]",
			Jeu.FIN_COMPLET: "[i]Vingt-six années, jusqu'à la fin de 1975. La ville et les voitures changent d'époque ; de 1962 à 1973 arrivent cinq moteurs et sept techniques, puis la télévision, Mai 68, le choc pétrolier. Chaque année a son événement. Le classement se fait à la valeur boursière : ce que vous possédez, plus douze années de bénéfice moyen ; à partir de 1961, les actionnaires se partagent la caisse qui dort.[/i]"}
	var liste_defis := U.grille(2)
	liste_defis.add_theme_constant_override("h_separation", 10)
	liste_defis.add_theme_constant_override("v_separation", 8)
	liste_defis.visible = false
	var texte_defi := func(d: Array) -> String:
		var deja: Dictionary = Defis.reussis()
		return "[b]%s[/b]%s %s" % [d[3], " [color=#2f6146](déjà réussi : %s)[/color]" % deja[d[0]] if deja.has(d[0]) else "", d[4]]
	for an in [Jeu.FIN, Jeu.FIN_COMPLET]:
		var bf := Button.new()
		bf.text = "Démonstration : 1950 – %d" % an if an == Jeu.FIN else "Jeu complet : 1950 – %d" % an
		bf.toggle_mode = true
		bf.button_group = gf
		bf.focus_mode = Control.FOCUS_NONE
		bf.custom_minimum_size = Vector2(300, 62)
		bf.button_pressed = an == Jeu.fin_voulue
		bf.set_meta("duree", an)
		bf.pressed.connect(func():
			Jeu.regler_defi("")
			Jeu.regler_duree(an)
			_montrer_ville()
			liste_defis.visible = false
			aide_f.text = textes_f[an]
			_maj())
		hf.add_child(bf)
	var bdf := Button.new()              # 0.15a7 : une partie courte, avec un but
	bdf.text = "Un défi court"
	bdf.toggle_mode = true
	bdf.button_group = gf
	bdf.focus_mode = Control.FOCUS_NONE
	bdf.custom_minimum_size = Vector2(200, 62)
	bdf.set_meta("duree", 0)
	hf.add_child(bdf)
	var gdf := ButtonGroup.new()
	for d in Defis.DEFIS:
		var bx := Button.new()
		bx.text = "%s (%d)" % [d[1], d[2]]
		bx.toggle_mode = true
		bx.button_group = gdf
		bx.focus_mode = Control.FOCUS_NONE
		bx.custom_minimum_size = Vector2(415, 58)
		bx.set_meta("defi", d[0])
		bx.pressed.connect(func():
			Jeu.regler_defi(d[0])
			_montrer_ville()
			aide_f.text = texte_defi.call(d)
			_maj())
		liste_defis.add_child(bx)
	bdf.pressed.connect(func():
		liste_defis.visible = true
		liste_defis.get_child(0).button_pressed = true
		liste_defis.get_child(0).pressed.emit())
	v.add_child(hf)
	aide_f.text = textes_f.get(Jeu.fin_voulue, "")
	v.add_child(liste_defis)
	v.add_child(aide_f)
	var cg := CheckBox.new()
	cg.text = "Première année guidée : on m'explique quoi regarder, étape par étape"
	cg.focus_mode = Control.FOCUS_NONE
	cg.button_pressed = Sons.guide
	cg.toggled.connect(func(on): Sons.guide = on; Sons.enregistrer())
	v.add_child(cg)
	# 0.10a15 : carrière de fer
	var cf := CheckBox.new()
	cf.text = "Carrière de fer : une seule sauvegarde, automatique ; pas de retour en arrière après une erreur ou une faillite"
	cf.focus_mode = Control.FOCUS_NONE
	cf.button_pressed = Jeu.fer
	cf.toggled.connect(func(on): Jeu.fer = on)
	v.add_child(cf)
	var suite := U.bouton_fort("Continuer : choisir deux quartiers", func():
		if _nom_marque == "" or _nom_marque.to_lower() in ["montclair", "adler"]:
			_message("Choisissez un autre nom de marque.", false)
			return
		_s_installer()
		_fondation_quartiers(), S.VERT, 19)
	fen.add_child(_defilant(v, size.y - 250.0))
	fen.add_child(suite)
	fenetre(fen, 900)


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
	var info := U.texte("Touchez un quartier, puis un terrain [b]encadré de blanc[/b]. Il en faut deux, dans deux quartiers différents ; " +
			"%s par concession sont déjà prévus." % Fmt.money(D.DEALER_OPEN), 16, 560)
	v.add_child(info)
	var pv: String = Jeu.phrase_visage()   # 0.11a3 : la ville n'a pas le même visage d'une partie à l'autre
	if pv != "":
		var tv := U.texte((Jeu.nom_ville() + " — " if Jeu.world.ville != "" else "Cette fois-ci — ") + pv, 16, 560)
		tv.set_meta("visage", Jeu.world.visage)
		v.add_child(tv)
	var h := U.hbox(10)
	var choix := U.label("Aucun terrain choisi.", 17, S.ENCRE, 600)
	choix.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	choix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(choix)
	var ok := U.bouton_fort("Valider", func():
		var r := Jeu.commande({"cmd": "found", "capacity": _capacite, "dealers": ville.choisis.duplicate(), "lots": ville.lots_choisis.duplicate()}, false)
		if r["ok"]:
			ville.mode_fondation = false
			ville.carte.surlignes = []
			_fondation_voiture(), S.VERT, 18)
	ok.disabled = true
	h.add_child(ok)
	v.add_child(h)
	var compare := U.hbox(10)
	compare.set_meta("compare_quartiers", true)
	v.add_child(compare)
	v.move_child(compare, h.get_index())
	ville.fondation_change.connect(func(ch):
		U.vider(compare)
		for k in ch:
			compare.add_child(_quartier_en_bref(k))
		ok.disabled = ch.size() != 2
		var sup: float = ville.supplement_fondation()
		choix.text = ("Choisis : " + " et ".join(ch.map(func(k): return D.DISTRICT[k].name)) + (" — supplément %s" % Fmt.money(sup) if sup >= 1.0 else "")
				+ (". Encore un terrain, dans un autre quartier." if ch.size() == 1 else "")) if not ch.is_empty() else "Aucun terrain choisi.")
	var vue := U.bouton("Voir toute la ville", func(): ville.carte.ajuster(); ville.carte.calque.queue_redraw())
	v.add_child(vue)
	fenetre(v, 620, false, Vector2(0.42, 0.02))


## 0.16a4 : un quartier choisi, en quatre lignes, à côté de l'autre.
func _quartier_en_bref(k: String) -> Control:
	var d: D.District = D.DISTRICT[k]
	var w := Jeu.world
	var p := U.panneau(S.PAPIER_CLAIR, 10)
	p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := U.vbox(2)
	p.add_child(v)
	v.add_child(U.titre(d.name, 18))
	v.add_child(U.ligne("Acheteurs", "%s par trim." % Fmt.entier(w.acheteurs(d) * w.demand), S.ENCRE, 15))
	v.add_child(U.ligne("Prix normal", Fmt.money(w.budget_de(d)), S.ENCRE, 15))
	var poids := []
	for i in D.ATTRS.size():
		poids.append([w.poids_de(d)[i], String(D.ATTR_LABEL[D.ATTRS[i]]).to_lower()])
	poids.sort_custom(func(a, b): return a[0] > b[0])
	v.add_child(U.texte("Veulent : [b]%s[/b] et [b]%s[/b]" % [poids[0][1], poids[1][1]], 15))
	var la := []
	for r in Jeu.rivaux():
		if r.dealers.has(k):
			la.append(r.name)
	v.add_child(U.texte("En face : %s" % (", ".join(la) if not la.is_empty() else "personne"), 15))
	return p


## 0.14a1 : depuis le choix de la première voiture, revenir au choix des terrains en gardant celui du quartier
## `garder`. La partie n'a pas commencé : on la refonde à l'identique (même graine, même visage de ville, même
## marque), et le terrain gardé est déjà choisi.
func revoir_terrains(garder: String) -> void:
	if etape != "fondation_voiture" or not Jeu.en_cours():
		return
	var graine: int = Jeu.world.seed
	var visage: String = Jeu.world.visage
	var lot: String = Jeu.lot_de(Jeu.joueur, garder)
	Jeu.nouvelle_partie(_nom_marque, graine, visage, Jeu.world.ville)
	_reconstruire_ecrans()
	_fondation_quartiers()
	if lot != "":
		ecrans["ville"].choisir_terrain(lot)


func _fondation_voiture() -> void:
	etape = "fondation_voiture"
	fermer_fenetres()
	Jeu.commande({"cmd": "market_study", "free": true}, false)
	aller("conception")
	ecrans["conception"].premiere_voiture()
	_maj()


## 0.10a23 : la première voiture est dessinée ; reste à choisir l'usine à sa mesure. Lucien chiffre les trois tailles
## avec les ventes prévues et conseille celle qui rapporte le plus une fois la voiture rodée.
var _carte_usine := {}            # capacité -> bouton (tests et captures)

func fondation_dimension() -> void:
	var conc = ecrans["conception"]
	var donnees: Dictionary = conc.plans_usine(conc._spec())
	var conseil: Dictionary = donnees["conseil"]
	var choix := [int(conseil["cap"])]
	var v := U.vbox(12)
	v.add_child(U.titre("Dimensionnez votre usine", 30, S.BORDEAUX))
	var rode := int(round(conseil["rode"]))
	var phrase := "« Nous prévoyons de vendre [b]%d voitures par trimestre[/b] une fois la %s rodée. " % [rode, conc.nom if conc.nom.strip_edges() != "" else "voiture"]
	var autres: Array = donnees["plans"].filter(func(x): return x["cap"] != conseil["cap"])
	if conseil["cap"] < rode:
		phrase += "%s, avec ses %d places, laissera partir une partie des clients, mais c'est elle qui nous coûte le moins : je la conseille pour commencer, et nous agrandirons quand les comptes suivront. »" % [_art(conseil["nom"]), conseil["cap"]]
	else:
		var plus_grande: Array = autres.filter(func(x): return x["cap"] > conseil["cap"])
		phrase += "%s, avec ses %d places, suffit pour commencer%s »" % [_art(conseil["nom"]), conseil["cap"],
				(". Plus grand nous laisserait de quoi grandir, mais alourdirait nos charges de %s par trimestre." % Fmt.money(plus_grande[0]["fixes"] - conseil["fixes"])) if not plus_grande.is_empty() else "."]
	v.add_child(_parole("directeur_usine", phrase, 17, 72))
	var cartes := U.hbox(12)
	var groupe := ButtonGroup.new()
	_carte_usine = {}
	var lancer := U.bouton_fort("", Callable(), S.VERT, 21)
	var libelle := func():
		for pl in donnees["plans"]:
			if pl["cap"] == choix[0]:
				lancer.text = "Lancer la production — %s, %s de développement" % [pl["nom"].to_lower(), Fmt.money(pl["dev"])]
				lancer.disabled = pl["caisse"] < 0
	for pl in donnees["plans"]:
		var cap: int = pl["cap"]
		var b := Button.new()
		b.toggle_mode = true
		b.button_group = groupe
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(290, 286 + 230 * (S.echelle_texte - 1.0))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.button_pressed = cap == choix[0]
		b.pressed.connect(func(): choix[0] = cap; libelle.call())
		var cv := U.vbox(3)
		cv.set_anchors_preset(Control.PRESET_FULL_RECT)
		cv.offset_left = 14
		cv.offset_top = 10
		cv.offset_right = -12
		var tt := U.hbox(8)
		tt.add_child(U.titre(pl["nom"], 21))
		if cap == conseil["cap"]:
			var cons := U.label("conseillée", 16, S.POSITIF, 700)
			cons.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			cons.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
			tt.add_child(cons)
		cv.add_child(tt)
		cv.add_child(U.label("%d voitures par trimestre" % cap, 17, S.ENCRE, 600))
		cv.add_child(U.ligne("Coût", Fmt.money(cap * D.FOUNDING_UNIT), S.ENCRE, 16))
		cv.add_child(U.ligne("Frais fixes de l'usine", "%s / trim." % Fmt.money(cap * D.FACTORY_FIXED), S.ENCRE, 16))
		cv.add_child(U.ligne("Ventes servies", "%d sur %d" % [int(round(minf(pl["rode"], cap))), rode], S.ENCRE if cap >= rode else S.NEGATIF, 16))
		cv.add_child(U.ligne("Résultat au 1er trimestre", "≈ %s" % Fmt.money(pl["net1"]), S.POSITIF if pl["net1"] >= 0 else S.NEGATIF, 16))
		cv.add_child(U.ligne("Une fois rodée", "≈ %s" % Fmt.money(pl["net_rode"]), S.POSITIF if pl["net_rode"] >= 0 else S.NEGATIF, 16))
		cv.add_child(U.ligne("Trésorerie restante", Fmt.money(pl["caisse"]), S.ENCRE, 16))
		var u := U.label(pl["usage"], 16, S.ENCRE_DOUCE)
		u.autowrap_mode = TextServer.AUTOWRAP_WORD
		cv.add_child(u)
		_laisser_passer(cv)
		b.add_child(cv)
		cartes.add_child(b)
		_carte_usine[cap] = b
	v.add_child(cartes)
	v.add_child(U.texte("[color=#6b5d4f]Résultats estimés de l'entreprise entière, par trimestre, au prix choisi. Une usine s'agrandit ensuite trois fois au plus, et se réduit à perte.[/color]", 16))
	var h := U.hbox(10)
	var retour := U.bouton("Revenir à la voiture", fermer_fenetres, "", 18)
	retour.custom_minimum_size = Vector2(230, S.HAUT_FORT)
	h.add_child(retour)
	lancer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lancer.custom_minimum_size.y = 82
	lancer.pressed.connect(func():
		var r: Dictionary = Jeu.commande({"cmd": "resize_foundation", "capacity": choix[0]}, false)
		if not r["ok"]:
			_message(r["message"], false)
			return
		fermer_fenetres()
		conc._lancer())
	h.add_child(lancer)
	libelle.call()
	v.add_child(h)
	fenetre(v, 1000)


static func _art(nom: String) -> String:
	return ("L'" + nom.to_lower()) if nom.left(1).to_lower() in ["a", "e", "i", "o", "u"] else ("La " + nom.to_lower())


static func _laisser_passer(n: Control) -> void:
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for ch in n.get_children():
		if ch is Control:
			_laisser_passer(ch)


## Appelé par l'écran de conception quand la première voiture est lancée.
func debut_partie() -> void:
	etape = "jeu"
	fermer_fenetres()
	mois = 0
	_horloge = 0.0
	vitesse = 0 if Sons.guide else 1          # avec le guide, le temps attend qu'on le lance
	aller("ville")
	ecrans["ville"].selection = ""          # la ville dégagée pour commencer
	ecrans["ville"].rafraichir()
	_guide_demarrer()
	_maj()
	var v := U.vbox(10)
	v.add_child(U.titre("Votre marque est née", 28, S.BORDEAUX))
	v.add_child(_parole("maire", "« Bienvenue en ville, %s ! La commune compte sur vous : des usines qui embauchent et des voitures dans nos rues. Montclair et Adler ont pris de l'avance ; à vous de jouer. »" % Jeu.joueur.name, 17, 84))
	v.add_child(U.texte(("[b]%s[/b] est en concession. Il vous reste %s.\n\n" +
			"Le temps passe mois par mois ([b]▶[/b], [b]▶▶[/b], [b]▶▶▶[/b] en haut à droite ; barre d'espace pour la pause). Réglez à tout moment vos prix, votre production et votre recherche ; à la fin de chaque trimestre, le moteur calcule les ventes et le temps s'arrête si une décision vous attend. Il s'arrête aussi de lui-même pendant que vous réglez quelque chose (un prix, une voiture, un budget) : « Reprendre » le relance. " +
			"Le moteur calcule alors les ventes, quartier par quartier, face à Montclair et Adler.\n\n" +
			"Tout se trouve dans la [b]barre des bâtiments[/b], en bas : l'usine, le bureau d'études (pensez à y lancer un programme de recherche), vos concessions, le catalogue, la banque. Votre équipe vous parle en haut à gauche.")
			% [Jeu.joueur.active_models()[0].name, Fmt.money(Jeu.joueur.cash)], 18))
	if Sons.guide:
		v.add_child(U.texte("[color=#6b5d4f]La première année est [b]guidée[/b] : un bandeau, en haut, vous dit quoi regarder, étape par étape. Vous pouvez l'arrêter à tout moment.[/color]", 15))
	v.add_child(U.bouton_fort("C'est parti", fermer_fenetres, S.VERT, 19))
	fenetre(v, 640)


# --- rapport trimestriel
func _rapport(r: Dictionary) -> void:
	var important := Jeu.important(r)
	if r.get("serie", false):
		important = true             # le journal de fin d'année s'affiche toujours
	# le trimestre s'entend : la machine à écrire, puis la caisse (ou deux notes graves si l'on perd de l'argent),
	# et le téléphone quand quelqu'un a une offre à faire
	if _rafale <= 0 or important:
		Sons.jouer("trimestre", 0.8)
		Sons.jouer_dans("caisse" if r.get("profit", 0.0) >= 0 else "perte", 0.75, 0.8)
		if not O.pendantes(Jeu.world, Jeu.joueur).filter(func(o): return int(o.get("t", -9)) == Jeu.world.t).is_empty():
			Sons.jouer_dans("telephone", 1.7, 0.9)
	if _rafale > 0 and not r.get("serie", false):
		_serie.append(r)
	if _serie_annee and _rafale > 0 and not Jeu.urgent(r):           # « Un an » : seules les urgences interrompent l'année
		important = false
	if _en_continu and not Jeu.a_traiter(r):                         # le temps passe : il ne s'arrête que s'il y a à faire
		important = false
	if not important and (_rafale > 0 or _en_continu or Jeu.rapports_importants):
		var une := ""
		if not Jeu.journaux.is_empty() and Jeu.journaux[-1].get("joueur", false):
			une = " À la une : « %s »" % String(Jeu.journaux[-1].get("titre", "")).capitalize()
		# 0.14a4 : la ligne du trimestre dit aussi ce qui a fait bouger le résultat, et les records
		var ex_l: Dictionary = r.get("explication", {})
		if not ex_l.is_empty() and not (ex_l["cause"] as Dictionary).is_empty() and String(ex_l["cause"]["court"]) != "":
			une = " %s de %s : %s." % ["En hausse" if float(ex_l["delta"]) > 0.0 else "En baisse", Fmt.money(absf(float(ex_l["delta"]))), ex_l["cause"]["court"]]
		for rec in r.get("records", []):
			une += " ★ %s." % rec["titre"]
		_message("%s : %d voitures vendues, résultat %s.%s" % [r["date"], r["units"] + r.get("flottes", 0), Fmt.money(r["profit"]), une], true)
		return
	_rafale = 0
	var v := U.vbox(10)
	var entete := U.hbox()
	entete.add_child(U.titre(D.OFFRES["essai"]["journal"], 30, S.BORDEAUX))
	entete.add_child(U.etire())
	entete.add_child(U.label(("Bilan du %s" % r["periode"]) if r.has("periode") else ("Bilan du %s" % r["date"]), 18, S.ENCRE_DOUCE, 600))
	v.add_child(entete)
	v.add_child(U.separateur())
	var corps := U.vbox(10)
	v.add_child(_defilant(corps, size.y - 300))
	# 0.16a4 : ce qu'on veut savoir d'abord, en grand ; le reste vient dessous
	var gros := U.hbox(10)
	gros.set_meta("trois_chiffres", true)
	gros.add_child(U.case_chiffre("Résultat", Fmt.money(r["profit"]), "bénéfice" if r["profit"] >= 0 else "perte", S.POSITIF if r["profit"] >= 0 else S.NEGATIF))
	gros.add_child(U.case_chiffre("Vos ventes", "%d voitures" % (int(r["units"]) + int(r.get("flottes", 0))), ("dont %d aux flottes" % r["flottes"]) if r.get("flottes", 0) > 0 else Fmt.money(r["revenue"]) + " de recette"))
	gros.add_child(U.case_chiffre("Trésorerie", Fmt.money(r["cash"]), "en caisse", S.ENCRE if r["cash"] >= 0 else S.NEGATIF))
	corps.add_child(gros)
	_bilan_mouvement(r, corps)
	if r.get("premieres", false):
		_premier_bilan(r, corps)
	elif float(r.get("profit", 0.0)) < 0.0 and Jeu.pertes_de_suite() >= 2:
		_bilan_pertes(corps)
	_bilan_assemblee(r, corps)
	_bilan_salon(r, corps)
	# 0.10a24 : étapes de carrière et ambitions conquises ce trimestre
	for d in r.get("distinctions", []):
		if d["ambition"]:
			corps.add_child(U.texte("[color=#8a6d1a][b]Ambition atteinte :[/b][/color] %s." % d["titre"], 17))
		else:
			var ho := U.hbox(14)
			ho.add_child(objet_vitrine(d["id"], true, 132))
			var vo := U.vbox(6)
			vo.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			vo.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			vo.add_child(U.titre("%s — %s" % [d["titre"], d["objet"]], 20, S.BORDEAUX))
			vo.add_child(_parole(d["qui"], "« %s »" % d["mot"], 16, 72))
			ho.add_child(vo)
			corps.add_child(ho)
	for rec in r.get("records", []):               # 0.14a4 : les records de la maison
		var lr := U.texte("[color=#8a6d1a][b]★ %s.[/b][/color] %s" % [rec["titre"], rec["texte"]], 17)
		lr.set_meta("record", rec["cle"])
		corps.add_child(lr)
	if not (r.get("records", []) as Array).is_empty() and (r.get("distinctions", []) as Array).is_empty():
		corps.add_child(U.separateur())
	if not (r.get("distinctions", []) as Array).is_empty():
		var bvi := U.bouton("Voir la vitrine", vitrine, "", 16)
		bvi.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		corps.add_child(bvi)
		corps.add_child(U.separateur())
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
	if r.has("periode"):
		corps.add_child(U.texte("[i]Les ventes du tableau sont celles du dernier trimestre ; les comptes et les ventes ci-dessous couvrent toute la période.[/i]", 14))
	col.add_child(U.ligne("Chiffre d'affaires", Fmt.money(r["revenue"])))
	col.custom_minimum_size.x = 330
	h.add_child(col)
	var col2 := U.vbox(4)
	for x in r.get("rivaux", [{"name": "Montclair", "units": r["rival_units"], "bankrupt": false}]):
		col2.add_child(U.ligne("Ventes " + Jeu.de(x["name"]), "faillite" if x["bankrupt"] else "%d voitures" % x["units"]))
	col2.custom_minimum_size.x = 330
	h.add_child(col2)
	corps.add_child(h)
	_bilan_explique(r, corps)
	var voix: Array = P.paroles(r, Jeu)
	if not voix.is_empty():
		corps.add_child(U.separateur())
		var hv := U.hbox(24)
		for x in voix:
			var pv := _parole(x[0], ("« %s »" % x[1]) if not x[1].begins_with("«") else x[1], 16, 84, 300)
			pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			hv.add_child(pv)
		corps.add_child(hv)
	if not (r.get("rival_dit", {}) as Dictionary).is_empty():
		corps.add_child(U.separateur())
		corps.add_child(_parole_rival(r["rival_dit"]))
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
		for n in nouvelles.slice(0, 16 if r.has("periode") else 8):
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
	if not Jeu.journaux.is_empty():
		bas.add_child(U.bouton("Lire la une", journal, "« %s »" % String(Jeu.journaux[-1].get("titre", "")), 17))
	if not r["fin"] and Jeu.joueur != null and Jeu.joueur.over_limit >= 1:
		bas.add_child(U.bouton_fort("Réunion de crise…", _crise, S.BORDEAUX, 17))
	var b := U.bouton_fort("Continuer" if not r["fin"] else "Voir le bilan final", func():
		fermer_fenetres()
		if r["fin"]:
			_fin(), S.VERT, 19)
	b.custom_minimum_size.x = 260
	bas.add_child(b)
	v.add_child(U.separateur())
	v.add_child(bas)
	fenetre(v, 820)


## Ce que le banquier rapporte de l'assemblée : le versement, ou pourquoi il n'y en a pas, et l'humeur de la salle.
static func mot_assemblee(a: Dictionary) -> String:
	var verse := float(a["verse"])
	var an := int(a["an"])
	var somme := Fmt.money(verse)
	var t := ""
	if verse <= 0.0:
		if float(a["dette"]) > 0.0:
			t = ["La salle était fraîche. Tant que la maison doit %s à la banque, personne ne touche rien, et c'est moi qui ai dû le dire." % Fmt.money(a["dette"]),
				"On m'a demandé trois fois quand la dette serait remboursée. J'ai répondu : avant eux."][an % 2]
		elif float(a["annee"]) < 0.0:
			t = ["Une année en perte, pas de dividende. Un monsieur du troisième rang a demandé si l'on ne ferait pas mieux de vendre des bicyclettes.",
				"Ils ont écouté les comptes sans un mot. Le silence, chez des actionnaires, n'est jamais bon signe."][an % 2]
		else:
			t = ["Rien à partager : l'argent est dans l'usine et dans les voitures. Ils ont grogné, puis ils sont allés voir les prototypes.",
				"La caisse ne dépasse pas la réserve. J'ai montré les investissements de l'année : on a fini par applaudir, du bout des doigts."][an % 2]
	else:
		if an == 1961:
			t = "Dix ans qu'ils attendaient. Ils ont voté en quatre minutes : la moitié de ce qui dormait au-delà de la réserve, %s." % somme
		elif float(a["annee"]) < 0.0:
			t = "Une année en perte, et ils ont quand même voté %s. L'argent était là, m'ont-ils dit ; il n'avait qu'à servir." % somme
		else:
			t = ["Ils sont venus avec leurs épouses et repartis avec %s. Le buffet n'a pas suffi." % somme,
				"%s, à main levée, sans une question. C'est quand tout va bien qu'ils sont le plus rapides." % somme,
				"Le doyen a dormi pendant les comptes et s'est réveillé au mot dividende : %s." % somme][an % 3]
		if float(a["etudes"]) >= 1.0:
			t += " C'est le prix de %s." % ("l'étude d'une voiture neuve" if float(a["etudes"]) < 2.0 else "%d études de voitures neuves" % int(a["etudes"]))
	if int(a["rang"]) == 1:
		t += " On a levé son verre à la première maison de la ville."
	elif int(a["rang"]) <= 3 and verse > 0.0:
		t += " L'un d'eux a tout de même demandé ce que faisait %s de plus que nous." % a["tete"]
	return "« %s »" % t


## 0.18a4 (audit 0.18a3) : l'assemblée générale de décembre. La caisse baisse d'un coup alors que le trimestre est bon : le
## compte est posé, ligne à ligne, avant tout le reste.
func _bilan_assemblee(r: Dictionary, corps: VBoxContainer) -> void:
	var a: Dictionary = r.get("assemblee", {})
	if a.is_empty():
		return
	var pn := U.panneau(S.PAPIER_CLAIR, 14)
	pn.set_meta("assemblee", true)
	var v := U.vbox(4)
	pn.add_child(v)
	v.add_child(U.titre("L'assemblée des actionnaires%s" % (", décembre %d" % int(a["an"]) if a.has("an") else ""), 20, S.BORDEAUX))
	if a.has("an"):                       # 0.18a5 (audit 0.18a4) : un rendez-vous annuel, et quelqu'un pour en rendre compte
		var pa := Evenements.photo("assemblee")
		if pa != null:
			var ia := U.image(pa.resource_path, Vector2(0, 250))
			ia.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			v.add_child(ia)
		v.add_child(_parole("banquier", mot_assemblee(a), 16, 84))
		v.add_child(U.ligne("Résultat de l'année", Fmt.money(a["annee"]), S.POSITIF if a["annee"] >= 0 else S.NEGATIF, 16))
	else:
		v.add_child(U.ligne("Résultat du trimestre", Fmt.money(a["profit"]), S.POSITIF if a["profit"] >= 0 else S.NEGATIF, 16))
	if float(a["verse"]) <= 0.0:
		v.add_child(U.ligne("Versé aux actionnaires", "rien cette année", S.POSITIF, 17))
		v.add_child(U.ligne("En caisse", Fmt.money(a["reste"]), S.ENCRE, 17))
		corps.add_child(pn)
		return
	v.add_child(U.ligne("Caisse avant l'assemblée", Fmt.money(a["avant"]), S.ENCRE, 16))
	v.add_child(U.ligne("Versé aux actionnaires", Fmt.money(-float(a["verse"])), S.NEGATIF, 17))
	v.add_child(U.ligne("Il reste en caisse", Fmt.money(a["reste"]), S.ENCRE, 17))
	v.add_child(U.texte("[color=#6b5d4f]Chaque décembre, ils se partagent la moitié de la caisse au-delà de votre réserve. L'argent placé avant dans une usine, une étude ou une concession leur échappe ; la prochaine assemblée s'annonce dans Finances.[/color]", 14))
	corps.add_child(pn)


## 0.18a4 : le palmarès du Salon d'octobre, dans le bilan de fin d'année.
func _bilan_salon(r: Dictionary, corps: VBoxContainer) -> void:
	var s: Dictionary = r.get("salon", {})
	if s.is_empty() or (s.get("votes", []) as Array).is_empty() or r.has("periode") or not (s["votes"] as Array).any(func(v): return v["qui"] == Jeu.joueur.name):
		return
	var pn := U.panneau(S.PAPIER_CLAIR, 14)
	pn.set_meta("palmares", true)
	pn.add_child(_palmares(s))
	corps.add_child(pn)


## Les voix du public, une barre par marque, et les prix.
func _palmares(s: Dictionary) -> VBoxContainer:
	var v := U.vbox(6)
	v.add_child(U.titre("Le palmarès du Salon", 20, S.BORDEAUX))
	for x in s["votes"]:
		var c: T.Company = null
		for y in Jeu.world.companies:
			if y.name == x["qui"]:
				c = y
		var h := U.hbox(10)
		h.add_child(Jeu.pastille(c, 24))
		var nom := U.label(("Prototype " if x["proto"] else "") + _sans_marque(x["modele"], x["qui"]), 16, S.ENCRE, 700 if c == Jeu.joueur else 500)
		nom.custom_minimum_size.x = 190
		nom.clip_text = true
		h.add_child(nom)
		var b := ColorRect.new()
		b.color = Jeu.couleur(c)
		b.custom_minimum_size = Vector2(maxf(3.0, 150.0 * float(x["part"]) / maxf(0.01, float(s["votes"][0]["part"]))), 16)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
		h.add_child(U.label("%d %%" % int(round(100.0 * float(x["part"]))), 16, S.ENCRE, 600))
		v.add_child(h)
	if not (s["public"] as Dictionary).is_empty():
		v.add_child(U.texte("[color=#8a6d1a][b]★ Prix du public :[/b][/color] %s, %s. Un an de ventes portées par la foule." % [s["public"]["qui"], _sans_marque(s["public"]["modele"], s["public"]["qui"])], 16))
	if not (s["technique"] as Dictionary).is_empty():
		v.add_child(U.texte("[color=#4f6f86][b]★ Prix de la technique :[/b][/color] %s, %s." % [s["technique"]["qui"], _sans_marque(s["technique"]["modele"], s["technique"]["qui"])], 16))
	for x in s["bide"]:
		v.add_child(U.texte("[color=#a33a2a][b]La presse :[/b] « %s, %s ? À ce prix-là, on la regarde, on ne l'achète pas. »[/color]" % [x["qui"], _sans_marque(x["modele"], x["qui"])], 16))
	if int(s.get("plus", 0)) != 0 and s["votes"].any(func(x): return x["qui"] == Jeu.joueur.name):
		v.add_child(U.texte("Pour %s : [b]%s%d voitures[/b] au trimestre du Salon." % [Jeu.joueur.name, "+" if int(s["plus"]) > 0 else "−", absi(int(s["plus"]))], 16))
	return v


static func _sans_marque(modele: String, marque: String) -> String:
	return modele.substr(marque.length() + 1) if modele.begins_with(marque + " ") else modele


## 0.18a4 : un patron concurrent réagit (jeu/rivaux.gd) : son portrait s'il existe, sinon la pastille de sa marque.
func _parole_rival(x: Dictionary) -> Control:
	var c: T.Company = null
	for y in Jeu.world.companies:
		if y.name == x["qui"]:
			c = y
	var h := U.hbox(12)
	h.set_meta("rival_dit", x["qui"])
	var pr := Rivaux.cadre(c, 96, Jeu.couleur(c), x.get("ancien", false))
	if pr != null:
		h.add_child(pr)
	else:
		var p := Jeu.pastille(c, 52)
		p.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		h.add_child(p)
	var v := U.vbox(2)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	v.add_child(U.label(x["patron"], 16, Jeu.encre(c), 700))
	v.add_child(U.label(Rivaux.fonction(c), 14, S.ENCRE_DOUCE))
	v.add_child(U.texte("« %s »" % x["texte"], 16))
	h.add_child(v)
	return h


## 0.14a4 : ce qui a fait bouger le résultat depuis le trimestre dernier — une cause, celle qui pèse le plus, avec
## l'écran où l'on peut y faire quelque chose (jeu/explication.gd). Rien si le résultat est stable ou si c'est un
## bilan d'année (plusieurs trimestres d'un coup).
func _bilan_explique(r: Dictionary, corps: VBoxContainer) -> void:
	var ex: Dictionary = r.get("explication", {})
	if ex.is_empty() or r.has("periode"):
		return
	var bloc := U.vbox(6)
	bloc.set_meta("explication", true)
	var d: float = ex["delta"]
	if ex["stable"]:
		bloc.add_child(U.texte("[color=#6b5d4f]Résultat stable par rapport au trimestre dernier (%s).[/color]" % Fmt.money(ex["avant"]), 15))
		corps.add_child(bloc)
		return
	var cause: Dictionary = ex["cause"]
	var dit: bool = not (ex.get("mouvement", {}) as Dictionary).is_empty() and String(cause.get("cle", "")) == "volume"      # déjà expliqué en haut du bilan
	bloc.add_child(U.texte("[b]Par rapport au trimestre dernier : %s de %s.[/b] %s" % ["en hausse" if d > 0.0 else "en baisse", Fmt.money(absf(d)),
			"Surtout le nombre de voitures vendues." if dit else String(cause.get("texte", ""))], 16))
	var hb := U.hbox(10)
	if String(cause.get("ecran", "")) != "":
		var be := U.bouton(cause["bouton"], func(): fermer_fenetres(); aller(cause["ecran"]), "", 16)
		be.set_meta("cause_ecran", cause["ecran"])
		hb.add_child(be)
	var bc := U.bouton("Le détail, poste par poste", func(): fermer_fenetres(); aller("finances"), "Finances : ce qui a monté et ce qui a baissé depuis le trimestre dernier.", 16)
	hb.add_child(bc)
	bloc.add_child(hb)
	corps.add_child(U.separateur())
	corps.add_child(bloc)


## 0.18a5 (audit 0.18a4) : les ventes ont beaucoup bougé (un septième ou plus). De combien à combien, et pourquoi : jusqu'à trois causes,
## chacune avec sa part quand la prévision la mesure.
func _bilan_mouvement(r: Dictionary, corps: VBoxContainer) -> void:
	var m: Dictionary = (r.get("explication", {}) as Dictionary).get("mouvement", {})
	if m.is_empty() or r.has("periode") or (m["causes"] as Array).is_empty():
		return
	var monte: bool = int(m["a"]) > int(m["de"])
	var pn := U.panneau(S.PAPIER_CLAIR, 14)
	pn.set_meta("mouvement", true)
	var h := U.hbox(18)
	pn.add_child(h)
	var g := U.vbox(0)
	g.custom_minimum_size.x = 170
	g.add_child(U.label("Vos ventes", 15, S.ENCRE_DOUCE, 600))
	g.add_child(U.titre("%d → %d" % [int(m["de"]), int(m["a"])], 27, S.POSITIF if monte else S.NEGATIF))
	h.add_child(g)
	var v := U.vbox(5)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	var n := 0
	for x in m["causes"]:
		v.add_child(U.texte(("[b]%s[/b]" if n == 0 else "%s") % x[0], 16))
		n += 1
	var c0: Array = m["causes"][0]
	if String(c0[1]) != "":
		var b := U.bouton(c0[2], func(): fermer_fenetres(); aller(c0[1]), "", 15)
		b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		h.add_child(b)
	corps.add_child(pn)


## 0.10a23 : un résultat en rouge vient avec sa cause et un geste possible. Paul le dit dans le bilan lui-même
## (son conseil de la colonne de gauche est derrière la fenêtre), à partir du deuxième trimestre de pertes.
func _bilan_pertes(corps: VBoxContainer) -> void:
	var c := Jeu.joueur
	var be := E.break_even(Jeu.world, c)
	var n := Jeu.pertes_de_suite()
	var rang: String = {2: "Deuxième", 3: "Troisième", 4: "Quatrième", 5: "Cinquième", 6: "Sixième", 7: "Septième", 8: "Huitième"}.get(n, "%de" % n)
	var texte := "« %s trimestre de pertes de suite. " % rang
	if be[1] > 0 and is_finite(be[2]):
		texte += "Nos charges fixes, %s par trimestre, demandent environ [b]%d ventes[/b] ; nous en faisons %d. " % [Fmt.money(be[0]), int(ceil(be[2])), int(c.last.get("units", 0))]
	var util: float = c.last.get("util", 1.0)
	var hb := U.hbox(10)
	if util < 0.6 and c.capacity >= 100:
		texte += "L'usine ne tourne qu'à %d %% : en céder une partie allégerait les frais. »" % int(round(util * 100))
		hb.add_child(U.bouton("Voir l'usine", func(): fermer_fenetres(); aller("production"), "Capacité, utilisation et frais fixes.", 16))
	else:
		texte += "Il faut vendre davantage : une concession de plus, de la publicité, une deuxième voiture. »"
		hb.add_child(U.bouton("Voir les concessions", func(): fermer_fenetres(); aller("reseau"), "Vos concessions et les terrains à vendre.", 16))
	hb.add_child(U.bouton("Voir où passe l'argent", func(): fermer_fenetres(); aller("finances"), "Les comptes du trimestre, ligne par ligne.", 16))
	corps.add_child(_parole("banquier", texte, 16, 72))
	corps.add_child(hb)
	corps.add_child(U.separateur())


## 0.10a21 (audit 0.10a20) : le bilan des premières ventes arrête toujours le temps et dit en clair ce que
## le joueur doit réconcilier (ventes, résultat de l'entreprise, caisse), la cause principale et où agir.
func _premier_bilan(r: Dictionary, corps: VBoxContainer) -> void:
	if vitesse > 0:
		_vitesse_avant = vitesse
		vitesse = 0
		pause_de_reglage = true
		_maj_vitesses()
	var nom: String = r["lignes"][0]["name"] if not r["lignes"].is_empty() else "voiture"
	var ventes: int = int(r["units"]) + int(r.get("flottes", 0))
	var profit: float = r["profit"]
	var ecart: float = float(r["cash"]) - float(r.get("cash_avant", r["cash"]))
	var manquees := 0
	var stock := 0
	for l in r["lignes"]:
		manquees += int(l["missed"])
		stock += int(l["stock"])
	var texte := "« Votre %s a terminé son premier trimestre : %d voiture%s vendue%s. L'entreprise %s [b]%s[/b] ; il reste %s en caisse, soit %s de %s qu'au début du trimestre. " % [
			nom, ventes, "s" if ventes > 1 else "", "s" if ventes > 1 else "", "gagne" if profit >= 0 else "perd", Fmt.money(absf(profit)),
			Fmt.money(r["cash"]), Fmt.money(absf(ecart)), "plus" if ecart >= 0 else "moins"]
	var action := ""
	if manquees > maxi(5, ventes / 10):
		texte += "%d clients sont repartis sans voiture : l'usine est trop petite pour la demande. »" % manquees
		action = "production"
	elif stock > ventes and ventes > 0:
		texte += "%d voitures attendent en stock : le prix ou la production sont à revoir. »" % stock
		action = "catalogue"
	elif profit < 0:
		texte += "La marge des voitures vendues ne couvre pas encore les frais fixes (usine, bureaux, concessions, publicité, recherche) : c'est normal au démarrage, la voiture se rode et les ventes montent. Attendre est raisonnable. »"
	else:
		texte += "Le démarrage suit le plan : attendre est raisonnable. »"
	corps.add_child(_parole("directrice", texte, 16, 72))
	var hb := U.hbox(10)
	hb.add_child(U.bouton("Voir où passe l'argent", func(): fermer_fenetres(); aller("finances"), "Les comptes du trimestre, ligne par ligne.", 16))
	hb.add_child(U.bouton("Examiner le prix", func(): fermer_fenetres(); aller("catalogue"), "Le catalogue : prix, stock et ventes de chaque modèle.", 16))
	if action == "production":
		hb.add_child(U.bouton("Voir l'usine", func(): fermer_fenetres(); aller("usine"), "Capacité et agrandissement.", 16))
	corps.add_child(hb)
	corps.add_child(U.texte("[color=#6b5d4f]Le temps est en pause pour ce premier bilan ; « Reprendre », en haut à droite, le relance à la même vitesse.[/color]" if pause_de_reglage else "", 14))
	corps.add_child(U.separateur())


## Zone défilante pour le corps d'une fenêtre : elle prend la hauteur de son contenu, au plus hmax, et défile
## (molette ou doigt) au-delà ; l'en-tête et les boutons restent en place.
## 0.16a3 : le doigt fait défiler où qu'il se pose. Dans une zone qui défile, textes, cadres et boutons retenaient le
## glissement : seuls les vides entre eux répondaient. Ils le laissent maintenant passer ; un bouton touché sans glisser
## agit comme avant, un bouton sur lequel on glisse ne part pas. Curseurs, champs et listes gardent leur geste.
func _laisser_defiler(n: Node) -> void:
	if not n is Control:
		return
	if n is ScrollContainer:
		n.scroll_deadzone = maxi(n.scroll_deadzone, 14)
	if n.mouse_filter != Control.MOUSE_FILTER_STOP or n is Range or n is LineEdit or n is TextEdit or n is ItemList or n is Tree:
		return
	var p := n.get_parent()
	while p is Control:
		if p is ScrollContainer:
			n.mouse_filter = Control.MOUSE_FILTER_PASS
			return
		p = p.get_parent()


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
	var items: Array = Attention.liste(Jeu) if etape == "jeu" and Jeu.en_cours() else []
	decider.get_parent().visible = etape == "jeu"
	if etape != "jeu":
		return
	# 0.16a4 (audit d'ergonomie) : une seule affaire développée, la plus pressée ; les autres en une ligne, qu'un toucher
	# développe à son tour. La ville reprend la place, et l'on voit quoi faire d'abord.
	var tete := U.hbox(6)
	var tt := U.titre("À votre attention", 19, S.BORDEAUX)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tete.add_child(tt)
	var rep := U.bouton("‹", func(): Sons.cote_ouvert = false; Sons.enregistrer(); _maj_cote(), "Replier : plus de place pour la ville ; vos affaires restent à un toucher.", 26)
	rep.set_meta("replier", true)
	rep.custom_minimum_size = Vector2(62, 52)
	tete.add_child(rep)
	decider.add_child(tete)
	if items.is_empty() and Jeu.world.t == 0 and not Jeu.joueur.active_models().is_empty():
		decider.add_child(U.texte("[b]Votre première voiture est en vente ![/b]\nLa [b]%s[/b] est dans vos concessions. Ses premières ventes tombent à la fin du trimestre." % Jeu.joueur.active_models()[0].name, 16))
		var bv := U.bouton_fort("Découvrir mes ventes  ▶", _suivant, S.VERT, 16)
		bv.set_meta("premieres_ventes", true)
		decider.add_child(bv)
		decider.add_child(U.bouton("Voir mon usine", aller.bind("production"), "", 16))
	elif items.is_empty():
		decider.add_child(U.texte("Rien ne presse : le trimestre peut passer.", 16))
	if _att_t != Jeu.world.t:                    # nouveau trimestre : la plus pressée de nouveau
		_att_ouverte = ""
	if not items.is_empty() and not items.slice(0, 5).any(func(x): return x["cle"] == _att_ouverte):
		_att_ouverte = items[0]["cle"]
	for it in items.slice(0, 5):
		if it["cle"] == _att_ouverte:
			decider.add_child(_ligne_attention(it, 16))
		else:
			decider.add_child(_ligne_repliee(it))
	decider.add_child(U.bouton("Tout le courrier%s" % (" (+%d)" % (items.size() - 5) if items.size() > 5 else ""), _agenda, "Tout ce qui attend, et le calendrier : modèles à l'étude, prêts, livraisons.", 16))


var _att_ouverte := ""             # l'affaire développée dans la colonne
var _att_t := -1                   # le trimestre où le joueur l'a choisie lui-même


## Une affaire en une ligne : sa pastille, trois mots, un chevron. La toucher la développe.
func _ligne_repliee(it: Dictionary) -> Control:
	var b := U.bouton("", func(): _att_ouverte = it["cle"]; _att_t = Jeu.world.t; _decider(), "", 16)
	b.set_meta("attention_ligne", it["cle"])
	b.custom_minimum_size.y = 54
	var h := U.hbox(8)
	h.set_anchors_preset(Control.PRESET_FULL_RECT)
	h.offset_left = 10
	h.offset_right = -12
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_pastille_attention(it["n"], Control.SIZE_SHRINK_CENTER))
	var l := U.label(it["c"], 16, S.ENCRE, 600)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	h.add_child(l)
	h.add_child(U.label("›", 22, S.ENCRE_DOUCE, 700))
	for x in h.get_children():
		x.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(h)
	return b


func _pastille_attention(n: int, place: int) -> Panel:
	var pt := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = COULEUR_ATTENTION[n]
	sb.set_corner_radius_all(7)
	pt.add_theme_stylebox_override("panel", sb)
	pt.custom_minimum_size = Vector2(13, 13)
	pt.size_flags_vertical = place
	pt.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return pt


const COULEUR_ATTENTION := [Color("3f7d54"), Color("d08a2a"), Color("b23a2c")]


## Une ligne « À votre attention » : une pastille, la phrase, le bouton qui mène à la décision, et « Vu » si rien ne presse.
func _ligne_attention(it: Dictionary, taille: int, large: bool = false) -> Control:
	var v := U.vbox(4)
	var h := U.hbox(8)
	var pt := _pastille_attention(it["n"], Control.SIZE_SHRINK_BEGIN)
	h.add_child(pt)
	var chiffres: Array = it.get("d", []) if not large else []
	var t := U.texte(it["t"] if chiffres.is_empty() else "[b]Vous perdez de l'argent[/b]", taille)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(t)
	v.add_child(h)
	for x in chiffres:
		v.add_child(U.ligne(x[0], x[1], S.NEGATIF if x == chiffres[-1] else S.ENCRE, taille))
	var hb := U.hbox(6)
	var agir := func(): _faire(it["f"])
	var b := U.bouton_fort(it["b"], agir, S.VERT, taille + 1) if it["n"] == 2 else U.bouton(it["b"], agir, "", taille + 1)
	b.set_meta("attention", it["cle"])
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hb.add_child(b)
	if it["n"] < 2:
		var x := U.bouton("Vu", func():
			Jeu.vus[it["cle"]] = Jeu.world.t
			_decider()
			_maj_cote()
			if calque_fenetres.get_child_count() > 0:
				_agenda(), "Ne plus me le montrer pendant un an et demi.", taille)
		x.set_meta("vu", it["cle"])
		x.custom_minimum_size.x = 54
		hb.add_child(x)
	if large:                      # au bureau : le bouton au bout de la ligne
		t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pt.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		b.size_flags_horizontal = Control.SIZE_FILL
		b.custom_minimum_size.x = 210
		h.add_child(hb)
	else:
		v.add_child(hb)
	return v


## Mène à la décision d'une ligne « À votre attention ».
func _faire(f: Array) -> void:
	match f[0]:
		"crise": _crise()
		"carrefour": carrefour()
		"salon": salon()
		"offre": _fenetre_offre(O.trouver(Jeu.world, Jeu.joueur, int(f[1])))
		"enchere": enchere(f[1])
		"percee": percee()
		"avenir": avenir()
		"projet":                          # 0.18a4 : la carrosserie qui manque, ouverte au bureau d'études
			var cp: Dictionary = Dc.carrosserie_de_plus(Jeu.world, Jeu.joueur)
			fermer_fenetres()
			aller("conception")
			if not cp.is_empty():
				ecrans["conception"].preparer(cp["spec"], float(cp["prix"]))
		"usine": _usine_section(f[1])
		"ecran": _vers(f[1])
		"commande":
			Jeu.commande(f[1])
			if calque_fenetres.get_child_count() > 0:
				_agenda()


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
			if o.has("exigences"):
				# règles 0.10 : le cahier des charges de l'institution
				var mf = E.fleet_model(c, o["body"])
				var sc: Dictionary = E.scores(mf.spec, c, w, mf.q_mature) if mf != null else {}
				var lignes_c := []
				for k in o["exigences"]:
					lignes_c.append("%s %d%s" % [O.NOTES.get(k, k), int(o["exigences"][k]), (" (la vôtre : %d)" % int(sc[k])) if sc.has(k) else ""])
				details.append("[b]Cahier des charges[/b] : %s. Honorée, la commande vaut à la marque deux points de réputation." % ", ".join(lignes_c))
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
		"rachat":
			parole = "« %s a déposé le bilan. Le liquidateur vend ce qui reste : ses terrains de concession et une partie de ses machines, à prix de liquidation. Si nous ne prenons pas, d'autres le feront. »" % o["de"]
			var noms := (o["lots"] as Array).map(func(x): return D.DISTRICT[x[0]].name + (" (un deuxième terrain)" if c.dealers.has(x[0]) else ""))
			if not noms.is_empty():
				details.append("Terrains de concession : [b]%s[/b], ouverts aussitôt à vos couleurs." % ", ".join(noms))
			if int(o["capacite"]) > 0:
				details.append("[b]%d places d'usine[/b] de plus, livrées au trimestre suivant." % int(o["capacite"]))
			details.append("Prix : [b]%s[/b], pour une valeur à neuf d'environ %s." % [Fmt.money(o["prix"]), Fmt.money(ch.get("valeur", 0.0))])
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
		"salon":
			parole = "« Le Salon de l'automobile ouvre en octobre. Avec un grand stand (%s), tout le pays verrait nos voitures%s. »" % [
					Fmt.money(o["cout"]), (", et la %s y ferait ses débuts" % o["nouveaute"]) if String(o.get("nouveaute", "")) != "" else ""]
			details.append("Notoriété : [b]+%d points[/b] dès ce trimestre (de %d %% à %d %%). Puis l'effet s'estompe : elle revient vers son niveau habituel, d'un quart de l'écart chaque trimestre." % [
					int(round(100.0 * ch.get("bonus", 0.0))), int(round(100.0 * ch.get("notoriete", 0.0))), int(round(100.0 * ch.get("apres", 0.0)))])
			if ch.get("gain", 0.0) >= float(o["cout"]):
				details.append("Tant que l'effet dure, environ [b]%s[/b] de marge en plus, pour %s de stand." % [Fmt.money(round(ch["gain"] / 1000.0) * 1000.0), Fmt.money(o["cout"])])
			else:
				details.append("[color=#a33a2a]Tant que l'effet dure, environ %s de marge en plus, pour %s de stand : il ne se paierait pas (marque déjà connue, marges faibles ou usine pleine).[/color]" % [
						Fmt.money(round(ch.get("gain", 0.0) / 1000.0) * 1000.0), Fmt.money(o["cout"])])
			details.append("[color=#6b5d4f]Le stand est payé avec les frais du trimestre.[/color]")
		"rallye":
			parole = "« Le %s se court cet hiver. J'aimerais y engager la %s, notre voiture la plus vive. Engagement, préparation, assistance : %s. »" % [o["epreuve"], o["modele"], Fmt.money(o["cout"])]
			var pr_r: Dictionary = D.OFFRES["rallye"]
			details.append("Victoire de classe : [b]%d %%[/b] — notoriété +%d points, réputation +%d. À l'arrivée sans victoire : %d %% — notoriété +%s point. Abandon sur panne : [b]%d %%[/b] — réputation −%d." % [
					int(round(100.0 * ch.get("p_victoire", 0.0))), int(round(100.0 * float(pr_r["victoire_notoriete"]))), int(pr_r["victoire_reputation"]),
					int(round(100.0 * ch.get("p_arrivee", 0.0))), Fmt.fr(100.0 * float(pr_r["arrivee_notoriete"]), 1),
					int(round(100.0 * ch.get("p_abandon", 0.0))), int(pr_r["abandon"])])
			details.append("Une victoire vaudrait environ [b]%s[/b] de marge, tant que la notoriété reste au-dessus de son niveau habituel." % Fmt.money(round(ch.get("gain_victoire", 0.0) / 1000.0) * 1000.0))
			details.append("[color=#6b5d4f]Les chances de victoire tiennent aux performances de la voiture face à la plus performante %s ; le risque d'abandon, à sa fiabilité. L'engagement est payé avec les frais du trimestre.[/color]" % Fmt.de(String(o.get("rival", "des concurrents"))))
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
	v.add_child(_parole(P.qui_offre(o, w), parole, 16, 84, largeur))
	var bandeau := _chiffres_offre(o, ch)
	if bandeau != null:
		v.add_child(bandeau)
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


## 0.16a4 : les chiffres d'une offre, avant le détail : ce qu'on paie, ce qui reste en caisse, ce que ça rapporte.
func _chiffres_offre(o: Dictionary, ch: Dictionary) -> Control:
	if o["type"] == "flotte":
		if not ch.get("possible", false):
			return null
		var hf := U.hbox(8)
		hf.add_child(U.case_chiffre("La commande", "%d voitures" % int(o["qte"]), "à %s pièce" % Fmt.money(o["prix"]), S.ENCRE, 21))
		hf.add_child(U.case_chiffre("Marge totale", Fmt.money(ch["total"]), "%s par voiture" % Fmt.money(ch["marge"]), S.POSITIF if ch["total"] > 0 else S.NEGATIF, 21))
		hf.add_child(U.case_chiffre("À livrer en", "%d trimestres" % int(o["delai"]), "environ %d par trimestre" % int(ch["par_trimestre"]), S.ENCRE, 21))
		return hf
	var prix: float = float(o.get("prix", o.get("cout", o.get("prime", 0.0)))) if not o["type"] in ["pret", "essai"] else 0.0
	if prix <= 0.0:
		return null
	var h := U.hbox(8)
	h.set_meta("chiffres_offre", o["type"])
	h.add_child(U.case_chiffre("À payer", Fmt.money(prix), ("au lieu de %s" % Fmt.money(o["prix_normal"])) if o.has("prix_normal") else "", S.ENCRE, 21))
	var reste: float = Jeu.joueur.cash - prix
	h.add_child(U.case_chiffre("Il vous restera", Fmt.money(reste), "en caisse", S.ENCRE if reste >= 0.0 else S.NEGATIF, 21))
	if o["type"] == "terrain" and ch.get("libre", false):
		var m: float = ch["marge"]
		h.add_child(U.case_chiffre("Remboursé en", ("%d trimestres" % int(ceil(prix / m))) if m > 0.0 else "jamais", "à %s de marge par trimestre" % Fmt.money(round(m / 1000.0) * 1000.0), S.POSITIF if m > 0.0 else S.NEGATIF, 21))
	return h


# ----------------------------------------------------------------------------- ce qui se passe en ville (0.16a3)
## Ce qu'annonce le bandeau, et son bouton.
const EN_VILLE := {"tour": ["Le Tour traverse la ville", "Suivre la course"], "meeting": ["Meeting aérien au-dessus de la ville", "Aller voir"],
		"rallye": ["Le rallye d'hiver traverse la ville", "Suivre la course"], "flamme": ["La flamme olympique traverse la ville", "L'accompagner"],
		"defile": ["Vingt-cinq ans d'automobile défilent en ville", "Suivre le défilé"], "foraine": ["La fête foraine est ouverte sur la digue", "Aller voir"],
		"lune": ["Cette nuit, des hommes marchent sur la Lune", "Voir la ville"], "pietonne": ["Une rue du centre est rendue aux piétons", "Aller voir"]}
var bandeau_ville: PanelContainer
var _en_ville := ""
var _en_ville_t := -1             # le trimestre du bandeau : passé celui-ci, il ne s'affiche plus


## Le Tour ou le meeting commence (quoi), ou s'achève (« ») : un bandeau propose d'aller voir.
func _evenement_en_ville(quoi: String) -> void:
	_en_ville = quoi
	_en_ville_t = Jeu.world.t if Jeu.world != null else -1
	U.vider(bandeau_ville)
	if quoi != "":
		var h := U.hbox(14)
		var ph := Evenements.photo(quoi)
		if ph != null:
			var img := TextureRect.new()
			img.texture = ph
			img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			img.custom_minimum_size = Vector2(114, 76)
			h.add_child(img)
		h.add_child(U.label(D.local(EN_VILLE[quoi][0]), 18, S.PAPIER_CLAIR, 600))
		h.add_child(U.bouton_fort(EN_VILLE[quoi][1], func():
			aller("ville")
			ecrans["ville"].selection = ""            # la fiche du quartier cacherait le spectacle
			ecrans["ville"].rafraichir()
			var carte = ecrans["ville"].carte
			bandeau_ville.visible = false
			if _en_ville == "meeting":
				carte.voir_le_meeting()
			elif _en_ville in ["foraine", "lune", "pietonne"]:
				carte.voir_la_fete(_en_ville)
			else:
				carte.accompagner_le_tour()
			_en_ville = "", S.VERT, 17))
		h.add_child(U.bouton("✕", func(): bandeau_ville.visible = false; _en_ville = "", "Ne plus afficher ce bandeau.", 17))
		bandeau_ville.add_child(h)
		Sons.jouer("papier", 0.5)
	bandeau_ville.reset_size()


# ----------------------------------------------------------------------------- la réclame à la télévision (0.17a1)
## Le poste et le spot du joueur, avec la voiture qu'il vend le mieux.
func spot_tele() -> void:
	var l: Array = Jeu.joueur.active_models()
	if l.is_empty():
		return
	l.sort_custom(func(a, b): return int(a.last.get("sold", 0)) > int(b.last.get("sold", 0)))
	var v := U.vbox(10)
	v.add_child(U.titre("Trente secondes, avant le journal", 26, S.BORDEAUX))
	var h := U.hbox(0)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(preload("res://jeu/spot_tele.gd").new(l[0]))
	v.add_child(h)
	v.add_child(_parole("publicitaire", "« Une route, une voiture, votre nom. À cette heure-là, tout le pays est à table et regarde. »", 16, 60, 760))
	var bas := U.hbox(12)
	bas.add_child(U.etire())
	var f := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 18)
	f.custom_minimum_size.x = 200
	bas.add_child(f)
	v.add_child(bas)
	fenetre(v, 820)


# ----------------------------------------------------------------------------- l'histoire à la une (0.16a3)
var _evenement_vu := -1


## Le haut d'une page de L'Écho : manchette, gros titre, photo légendée, article, et ce que ça change (pays, joueur).
func _une(e: Dictionary, large: float) -> VBoxContainer:
	var tx: Dictionary = Evenements.page(e, Jeu.joueur)
	var noir := Color("1f1a16")
	var v := U.vbox(6)
	var tete := U.hbox(10)
	var nj := U.titre(D.OFFRES["essai"]["journal"].to_upper(), 24, noir)
	nj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(nj)
	tete.add_child(U.label("Édition spéciale · %s" % _date_mois(Jeu.world), 16, S.ENCRE_DOUCE, 600))
	v.add_child(tete)
	v.add_child(_filet(3))
	var gt := U.titre(String(tx["titre"]), 42, noir)
	gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gt.custom_minimum_size.x = large - 80.0
	v.add_child(gt)
	v.add_child(U.texte("[i]%s[/i]" % tx["chapeau"], 20))
	v.add_child(_filet(1))
	var h := U.hbox(20)
	v.add_child(h)
	var ph := Evenements.photo(e["cle"])
	if ph != null:
		var colp := U.vbox(4)
		var cadre := PanelContainer.new()
		cadre.add_theme_stylebox_override("panel", S.boite(Color("e9e1cd"), Color("3a332c"), 1, 0, 6))
		var img := TextureRect.new()
		img.texture = ph
		img.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		img.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		img.custom_minimum_size = Vector2(large * 0.40, large * 0.262)
		img.set_meta("photo", e["cle"])
		cadre.add_child(img)
		colp.add_child(cadre)
		colp.add_child(U.texte("[i]%s[/i]" % Evenements.legende(e["cle"]), 14, large * 0.40))
		h.add_child(colp)
	var col := U.vbox(8)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col)
	col.add_child(U.texte(String(tx["article"]), 17))
	if e.has("qui") and e["qui"] != Jeu.joueur and Rivaux.EN_CRISE.get(e["cle"], {}).has(e["qui"].name):      # 0.18a5 : le patron en cause, et ce qu'il en dit
		col.add_child(_parole_rival({"qui": e["qui"].name, "patron": Rivaux.nom(e["qui"], true), "texte": Rivaux.EN_CRISE[e["cle"]][e["qui"].name], "ancien": true}))
	var cq := Evenements.consequences(Jeu.world, Jeu.joueur, e)
	var deux: BoxContainer = U.hbox(20)
	if ph != null:
		deux = U.vbox(8)
	col.add_child(deux)
	for bloc in [["Dans le pays", cq["pays"]], ["Pour %s" % Jeu.joueur.name, cq["vous"]], ["Chez vos concurrents", cq["eux"]]]:
		if (bloc[1] as Array).is_empty():
			continue
		var b := U.vbox(2)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_child(U.titre(bloc[0], 18, S.BORDEAUX))
		for x in bloc[1]:
			b.add_child(U.ligne(x[0], x[1], {"bien": S.POSITIF, "mal": S.NEGATIF}.get(x[2], S.ENCRE), 16))
		deux.add_child(b)
	return v


func _feuille(contenu: Control) -> PanelContainer:
	var f := PanelContainer.new()
	f.add_theme_stylebox_override("panel", S.boite(Color("f4eddc"), Color("3a332c"), 2, 2, 22))
	f.add_child(contenu)
	return f


## Un événement de l'histoire, en une. Chaque conseil a son bouton.
func evenement(e: Dictionary) -> void:
	var large := minf(size.x - 60.0, 1180.0)
	var tout := U.vbox(10)
	tout.add_child(_defilant(_feuille(_une(e, large)), size.y - 220.0))
	for cs in Evenements.page(e, Jeu.joueur)["conseils"]:
		var hc := U.hbox(12)
		var tc := U.texte(String(cs[0]), 17)
		tc.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		hc.add_child(tc)
		var ou: String = cs[1]
		hc.add_child(U.bouton(String(cs[2]), func():
			fermer_fenetres()
			if ou == "usines":
				_usine_section("usines")
			else:
				aller(ou), "", 17))
		tout.add_child(hc)
	var bas := U.hbox(12)
	bas.add_child(U.etire())
	var f := U.bouton_fort("Continuer", fermer_fenetres, S.VERT, 18)
	f.custom_minimum_size.x = 220
	bas.add_child(f)
	tout.add_child(bas)
	Sons.jouer("papier", 0.8)
	fenetre(tout, large)


## 0.18a5 : une réussite, en une (jeu/triomphes.gd) : la voiture en photo, les chiffres, et ce qu'en dit celui qu'on a battu.
func triomphe(x: Dictionary) -> void:
	var large := minf(size.x - 60.0, 1180.0)
	var noir := Color("1f1a16")
	var v := U.vbox(6)
	v.set_meta("triomphe", x["cle"])
	var tete := U.hbox(10)
	var nj := U.titre(D.OFFRES["essai"]["journal"].to_upper(), 24, noir)
	nj.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(nj)
	tete.add_child(U.label("Édition spéciale · %s" % _date_mois(Jeu.world), 16, S.ENCRE_DOUCE, 600))
	v.add_child(tete)
	v.add_child(_filet(3))
	var gt := U.titre(String(x["titre"]), 42, noir)
	gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gt.custom_minimum_size.x = large - 80.0
	v.add_child(gt)
	v.add_child(U.texte("[i]%s[/i]" % x["chapeau"], 20))
	v.add_child(_filet(1))
	var h := U.hbox(22)
	v.add_child(h)
	var r: T.Company = null
	for c in Jeu.world.companies:
		if c.name == x["rival"]:
			r = c
	var m: T.Model = null
	for y in Jeu.joueur.models:
		if y.name == x["modele"]:
			m = y
	var colp := U.vbox(4)
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", S.boite(Color("e9e1cd"), Color("3a332c"), 1, 0, 6))
	var cote := Vector2(large * 0.40, large * 0.262)
	var sujet: String = String(x["cle"]).split(":")[0]
	var rep := Evenements.photo("triomphe_" + sujet)
	if rep != null:
		var tr := U.image(rep.resource_path, cote)
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		cadre.add_child(tr)
	elif m != null:
		var ph := Control.new()
		ph.custom_minimum_size = cote
		ph.clip_contents = true
		ph.draw.connect(func():             # un fond de studio : le mur, le sol, l'ombre sous la voiture
			ph.draw_polygon([Vector2.ZERO, Vector2(cote.x, 0), Vector2(cote.x, cote.y * 0.66), Vector2(0, cote.y * 0.66)], [Color("cfc4ab"), Color("bfb296"), Color("a89a7d"), Color("b9ac8f")])
			ph.draw_polygon([Vector2(0, cote.y * 0.66), Vector2(cote.x, cote.y * 0.66), cote, Vector2(0, cote.y)], [Color("94866b"), Color("8a7c62"), Color("75694f"), Color("7f7257")])
			for k in 6:
				ph.draw_set_transform(Vector2(cote.x * 0.5, cote.y * 0.80), 0.0, Vector2(1.0, 0.20))
				ph.draw_circle(Vector2.ZERO, cote.x * (0.38 - 0.025 * k), Color(0.12, 0.09, 0.06, 0.07))
			ph.draw_set_transform(Vector2.ZERO))
		var im := Jeu.image_voiture(Jeu.joueur, m.spec.body, Vector2(cote.x * 0.86, cote.y * 0.98), m)
		im.position = Vector2(cote.x * 0.07, 0)
		im.size = Vector2(cote.x * 0.86, cote.y * 0.98)
		ph.add_child(im)
		cadre.add_child(ph)
	elif r != null and Rivaux.portrait(r) != "":
		var im2 := U.image(Rivaux.portrait(r), Vector2(cote.x * 0.72, cote.x * 0.72))
		cadre.add_child(im2)
	if cadre.get_child_count() > 0:
		colp.add_child(cadre)
		colp.add_child(U.texte("[i]%s[/i]" % (Triomphes.LEGENDES.get(sujet, x["legende"]) if rep != null else x["legende"]), 14, large * 0.40 if m != null or rep != null else large * 0.30))
		h.add_child(colp)
	var col := U.vbox(10)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(col)
	col.add_child(U.texte(String(x["article"]), 17))
	var b := U.vbox(2)
	for l in x["chiffres"]:
		b.add_child(U.ligne(l[0], l[1], S.ENCRE, 16))
	col.add_child(b)
	if r != null and String(x["mot_rival"]) != "":
		col.add_child(_filet(1))
		if m != null or rep != null:
			col.add_child(_parole_rival({"qui": r.name, "patron": Rivaux.nom(r), "texte": x["mot_rival"]}))
		else:                                # son portrait est déjà la photo de la page
			col.add_child(U.texte("« %s »" % x["mot_rival"], 20))
	var tout := U.vbox(10)
	tout.add_child(_defilant(_feuille(v), size.y - 260.0))
	tout.add_child(_parole(x["qui"], "« %s »" % x["mot"], 17, 84, large - 130.0))
	var bas := U.hbox(12)
	bas.add_child(U.etire())
	if String(x.get("ecran", "")) != "":
		bas.add_child(U.bouton(x["bouton"], func(): fermer_fenetres(); aller(x["ecran"]), "", 17))
	var f := U.bouton_fort("Continuer", fermer_fenetres, S.VERT, 18)
	f.custom_minimum_size.x = 220
	bas.add_child(f)
	tout.add_child(bas)
	Sons.jouer("papier", 0.8)
	Sons.jouer_dans("caisse", 0.6, 0.6)
	fenetre(tout, large)


# ----------------------------------------------------------------------------- les grandes décisions (0.15a6)
var _carrefour_vu := -1
var _rendez_vous_vu := -1


## Ce qu'un effet change, en clair. compte : l'entreprise, pour chiffrer la demande.
func _effet_carrefour(e: Dictionary) -> String:
	var v := float(e["val"])
	var quand := ""
	if int(e.get("de", 0)) > 1:
		quand += ", dans %d trimestres" % int(e["de"])
	if int(e.get("duree", 999)) == 1:
		quand += ", ce trimestre"
	elif int(e.get("duree", 999)) < 999:
		quand += ", pendant %d trimestres" % int(e["duree"])
	elif not e.has("de"):
		quand += ", pour toujours"
	match String(e["quoi"]):
		"salaire": return "Salaires +%d %%%s" % [int(round(100 * (v - 1.0))), quand]
		"greve": return "Un tiers seulement de la grève"
		"capacite": return "Usine à %d %%%s" % [int(round(100 * v)), quand]
		"fixe": return "Frais fixes de l'usine −%d %%%s" % [int(round(100 * (1.0 - v))), quand]
		"eco": return "Économie +%d sur toute la gamme%s" % [int(v), quand]
		"fiab": return "Fiabilité +%d%s" % [int(v), quand]
		"prestige": return "Prestige +%d%s" % [int(v), quand]
		"perf": return "Performances +%d sur toute la gamme%s" % [int(v), quand]
		"confort": return "Confort +%d sur toute la gamme%s" % [int(v), quand]
		"voiture": return "Chaque voiture coûte %s de plus" % Fmt.money(v * E.wage(Jeu.world.t))
		"geste": return "%s %% du prix laissés au client%s" % [Fmt.fr(100 * v, 1), quand]
		"attrait":
			var c := Jeu.joueur
			var avant: float = D.psum(E.forecast(Jeu.world, c)[0].values())
			var cf0: Dictionary = c.cf.duplicate()
			c.cf["attrait"] = float(c.cf.get("attrait", 0.0)) + v
			var apres: float = D.psum(E.forecast(Jeu.world, c)[0].values())
			c.cf = cf0
			return "Demande %s%d %%%s" % ["+" if apres >= avant else "−", int(round(100 * absf(apres / maxf(1.0, avant) - 1.0))), quand]
	return ""


func carrefour() -> void:
	var f := Cf.du_moment(Jeu.world, Jeu.joueur)
	if f.is_empty() or etape != "jeu":
		return
	var c := Jeu.joueur
	var large := minf(size.x - 60.0, 1320.0)
	var tout := U.vbox(10)
	var v := U.vbox(12)
	tout.add_child(_defilant(v, size.y - 190.0))
	var ev := Evenements.trouver(Jeu.world, f["cle"])
	if not ev.is_empty():                       # 0.16a3 : la une d'abord, la décision dessous
		v.add_child(_feuille(_une(ev, large)))
	var haut := U.hbox(12)
	var t := U.titre("Que faites-vous ?", 26, S.BORDEAUX)
	haut.add_child(t)
	haut.add_child(U.etire())
	haut.add_child(U.label("%s — %s" % [f["titre"], P.nom(String(f["qui"]))], 17, S.ENCRE_DOUCE, 600))
	v.add_child(haut)
	var h := U.hbox(14)
	v.add_child(h)
	for o in f["options"]:
		var pn := U.panneau(S.PAPIER_CLAIR, 14)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pv := U.vbox(8)
		pn.add_child(pv)
		pv.add_child(U.titre(o["nom"], 21))
		pv.add_child(U.texte(o["texte"], 16))
		var prix := Cf.cout(Jeu.world, c, o)
		if prix > 0.0:
			pv.add_child(U.ligne("Dépense", Fmt.money(prix), S.NEGATIF, 16))
		if o.has("reputation"):
			var rp := int(o["reputation"])
			pv.add_child(U.texte("· Réputation %s%d" % ["+" if rp > 0 else "−", absi(rp)], 15))
		if Jeu.world.strike < 1.0 and not (o["effets"] as Array).any(func(e): return e["quoi"] == "greve"):
			pv.add_child(U.texte("· La grève arrête %d %% de l'usine ce trimestre" % int(round(100 * (1.0 - Jeu.world.strike))), 15))
		var demande := []                         # 0.18a3 : une demande qui remonte par paliers se lit sur une ligne
		for e in o["effets"]:
			if e["quoi"] == "attrait" and f["cle"] == "vice":
				demande.append([_effet_carrefour({"quoi": "attrait", "val": e["val"]}).trim_prefix("Demande ").get_slice(",", 0), int(e["duree"])])
			else:
				pv.add_child(U.texte("· " + _effet_carrefour(e), 15))
		if not demande.is_empty():
			var mots := []
			for x in demande:
				mots.append("%s pendant %s" % [x[0], "%d trimestres" % x[1] if x[1] < 8 else ("%d ans" % roundi(x[1] / 4.0))])
			pv.add_child(U.texte("· Demande " + ", puis ".join(mots), 15))
		for n in o.get("notes", []):              # 0.18a3
			pv.add_child(U.texte("· " + String(n), 15))
		if (o["effets"] as Array).is_empty():
			pv.add_child(U.texte("· Rien ne change", 15))
		pv.add_child(U.etire())
		pv.get_child(-1).size_flags_vertical = Control.SIZE_EXPAND_FILL
		var b := U.bouton_fort("Choisir", func():
			var r: Dictionary = Jeu.commande({"cmd": "carrefour", "choix": o["cle"]})
			if r["ok"]:
				fermer_fenetres(), S.VERT, 18)
		b.custom_minimum_size.y = 62
		b.set_meta("carrefour", o["cle"])
		b.disabled = prix > c.cash + maxf(0.0, c.credit_line() - c.debt)
		if b.disabled:
			pv.add_child(U.texte("[color=#a33a2a]Trésorerie et crédit insuffisants.[/color]", 14))
		pv.add_child(b)
		h.add_child(pn)
	var bas := U.hbox(12)
	var defaut: Dictionary = Cf.option(f["cle"], f["defaut"])
	var info := U.texte("[color=#6b5d4f]%sSans réponse avant la fin du trimestre : « %s ».[/color]" % ["" if f["cle"] == "vice" else "Vos concurrents choisissent aussi. ", defaut["nom"]], 15)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(info)
	var plus := U.bouton("Y réfléchir", fermer_fenetres, "La colonne de gauche vous le rappellera.", 17)
	plus.custom_minimum_size = Vector2(180, 58)
	bas.add_child(plus)
	tout.add_child(bas)
	fenetre(tout, large)


# ----------------------------------------------------------------------------- les enchères (0.15a7)
var _mise := 0.0                 # la dernière mise du joueur, et celle du concurrent (0 : il s'est retiré)
var _contre := 0.0

## Un terrain que deux constructeurs veulent : le concurrent suit, ou se retire. Rien n'est payé avant l'adjudication.
## 0.16a5 : la percée, chiffres en main : le quartier, la voiture qu'il demande, ce que les deux rapportent ensemble. Le
## joueur achète le terrain et dessine la voiture lui-même ; la fenêtre ouvre l'un et prépare l'autre.
## 0.18a4 : ce que la gamme vendra dans les cinq ans, et pourquoi (jeu/avenir.gd).
func avenir(conseil := false) -> void:
	if not Jeu.en_cours() or not Jeu.fondee():
		return
	var large := minf(size.x - 60.0, 1160.0)
	var tout := U.vbox(12)
	tout.add_child(_defilant(Avenir.contenu(self, conseil, large - 60.0), size.y - 200.0))
	var bas := U.hbox(12)
	bas.add_child(U.bouton("Voir la recherche", func(): fermer_fenetres(); aller("recherche"), "", 17))
	bas.add_child(U.bouton("Comparer avec les concurrents", func(): fermer_fenetres(); aller("concurrents"), "", 17))
	bas.add_child(U.etire())
	var f := U.bouton_fort("Continuer" if conseil else "Fermer", fermer_fenetres, S.VERT, 18)
	f.custom_minimum_size.x = 200
	bas.add_child(f)
	tout.add_child(bas)
	fenetre(tout, large)


func percee() -> void:
	var x: Dictionary = Attention.percee(Jeu.world, Jeu.joueur)
	if x.is_empty():
		return
	var spec: T.Spec = x["spec"]
	var ou: String = D.DISTRICT[x["q"]].name
	var rv := En.rival(Jeu.world, Jeu.joueur, x["lot"])        # un concurrent veut aussi ce terrain : il part aux enchères
	var v := U.vbox(12)
	v.add_child(U.titre("Une percée : %s" % ou, 28, S.BORDEAUX))
	v.add_child(_parole("directrice", "« Une concession %s ne se paierait pas avec nos voitures d'aujourd'hui, et %s ne se vendrait pas sans elle. Ensemble, si. %s ; la voiture suivra en trois trimestres. »" % [
			O.dans(x["q"]), String(D.REGLES_010["suiveurs"]["noms"].get(spec.body, "une voiture")),
			"Le terrain d'abord, avant qu'un autre le prenne" if rv.is_empty() else "%s veut aussi ce terrain : il faudra enchérir" % rv["qui"].name], 16, 84, 700))
	var h := U.hbox(12)
	var img := U.image(Jeu.image_catalogue(spec.body), Vector2(230, 140))
	h.add_child(img)
	var g := U.vbox(4)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	g.add_child(U.ligne("La voiture", "%s, %s" % [D.BODIES[spec.body].name, D.ENGINES[spec.engine].name]))
	g.add_child(U.ligne("Son prix de vente", Fmt.money(x["prix"])))
	g.add_child(U.ligne("Le terrain", "%s, %s" % [Fmt.money(x["terrain"]), Jeu.adresse(x["lot"])]))
	g.add_child(U.ligne("L'étude", Fmt.money(x["dev"])))
	if int(x["places"]) > 0:
		g.add_child(U.ligne("L'usine", "%d places de plus, %s" % [int(x["places"]), Fmt.money(x["usine"])]))
	h.add_child(g)
	v.add_child(h)
	var t := U.hbox(8)
	t.add_child(U.case_chiffre("En tout", Fmt.money(float(x["terrain"]) + float(x["dev"]) + float(x["usine"])), "terrain, étude et usine" if int(x["places"]) > 0 else "terrain et étude", S.ENCRE, 21))
	t.add_child(U.case_chiffre("Et cela rapporte", Fmt.money(roundf(float(x["gain"]) / 1000.0) * 1000.0), "par trimestre, frais payés", S.POSITIF, 21))
	t.add_child(U.case_chiffre("Remboursé en", "%d trimestres" % int(x["retour"]), "après la sortie de la voiture", S.ENCRE, 21))
	v.add_child(t)
	v.add_child(U.texte("[color=#6b5d4f]Prévision d'une voiture rodée, face aux gammes d'aujourd'hui. L'usine s'agrandit depuis sa fenêtre, quand la voiture approche.[/color]", 15))
	var bas := U.hbox(10)
	for b in [U.bouton("Voir le terrain", func(): fermer_fenetres(); montrer_en_ville("lot:" + String(x["lot"])), "", 17),
			U.bouton("Préparer la voiture", func(): fermer_fenetres(); aller("conception"); ecrans["conception"].preparer(spec, float(x["prix"])), "Le bureau d'études ouvre ce projet ; vous le changez comme vous voulez.", 17)]:
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bas.add_child(b)
	var ok := U.bouton_fort("Acheter le terrain et préparer la voiture" if rv.is_empty() else "Participer aux enchères", func():
		fermer_fenetres()
		if not rv.is_empty():
			enchere(x["lot"])
		elif Jeu.ouvrir_sur(x["lot"], x["q"]).get("ok", false):
			aller("conception")
			ecrans["conception"].preparer(spec, float(x["prix"])), S.VERT, 17)
	ok.set_meta("percee", x["q"])
	ok.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(ok)
	v.add_child(bas)
	v.add_child(U.bouton("Plus tard", fermer_fenetres, "L'idée reste dans votre courrier.", 16))
	fenetre(v, 860)


func enchere(lot: String) -> void:
	_mise = 0.0
	_contre = E.prix_terrain(Jeu.world, Jeu.joueur, lot)
	_salle(lot)


## « 7 trimestres », « 3 ans », « 4 ans et demi ».
static func _duree(trimestres: float) -> String:
	var n := int(ceil(trimestres))
	if n < 8:
		return "%d trimestre%s" % [n, "s" if n > 1 else ""]
	return "%d ans%s" % [n / 4, " et demi" if n % 4 >= 2 else ""]


func _salle(lot: String) -> void:
	var c := Jeu.joueur
	var r := En.rival(Jeu.world, c, lot)
	if r.is_empty():
		fermer_fenetres()
		return
	var qui: T.Company = r["qui"]
	var affiche: float = r["prix"]
	var q: String = D.LOTS[lot].district
	var v := U.vbox(12)
	v.add_child(U.titre("La salle des ventes", 32, S.BORDEAUX))
	v.add_child(U.texte("Quartier [b]%s[/b], %s. La commune en demandait %s ; [b]%s[/b] le veut aussi." % [D.DISTRICT[q].name, "un terrain en vitrine" if D.LOTS[lot].vitrine else "un terrain à bâtir", Fmt.money(affiche), qui.name], 17, 620))
	var h := U.hbox(14)
	for x in [[c, _mise, "Vous"], [qui, _contre if _mise > 0.0 else affiche, qui.name]]:
		var pn := U.panneau(S.PAPIER_CLAIR, 14)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var pv := U.vbox(6)
		pn.add_child(pv)
		var hh := U.hbox(8)
		hh.add_child(Jeu.pastille(x[0], 30))
		hh.add_child(U.label(x[2], 18, Jeu.encre(x[0]), 700))
		pv.add_child(hh)
		var somme: String = "—" if x[1] <= 0.0 else Fmt.money(x[1])
		if x[0] == qui and _mise > 0.0 and _contre <= 0.0:
			somme = "se retire"
		pv.add_child(U.label(somme, 28, S.ENCRE, 700))
		h.add_child(pn)
	v.add_child(h)
	var bas := U.hbox(12)
	if _mise > 0.0 and _contre <= 0.0:
		v.add_child(U.texte("[b]Adjugé.[/b] %s repose son chapeau : le terrain est à vous pour %s, soit %d %% de plus que le prix affiché." % [qui.name, Fmt.money(_mise), int(round(100.0 * (_mise / affiche - 1.0)))], 17, 620))
		var b := U.bouton_fort("Signer et ouvrir — %s" % Fmt.money(_mise), func():
			var rr: Dictionary = Jeu.commande({"cmd": "dealer_open", "district": q, "lot": lot, "mise": _mise})
			if rr["ok"]:
				fermer_fenetres(), S.VERT, 18)
		b.set_meta("enchere", "signer")
		b.custom_minimum_size.y = 62
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bas.add_child(b)
	else:
		var suite: float = En.arrondi(_contre * (1.0 + float(En.p()["pas"])))
		var pv2: Dictionary = Jeu.prevision_concession(q, lot)
		var mg: float = pv2.get("marge", 0.0)
		v.add_child(U.texte("Cette concession vous %s environ [b]%s par trimestre[/b]%s. Personne ne sait jusqu'où %s ira ; il vous reste %s." % [
				"rapporterait" if mg >= 0.0 else "coûterait", Fmt.money(absf(mg)), "" if mg >= 0.0 else " avec votre gamme actuelle", qui.name, Fmt.money(c.cash)], 16, 620))
		# 0.16a1 : ce que vaut une mise de plus
		v.add_child(U.ligne("En caisse, une fois payé %s" % Fmt.money(suite), Fmt.money(c.cash - suite), S.ENCRE if c.cash - suite > 200000.0 else S.NEGATIF, 16))
		v.add_child(U.ligne("Le terrain se rembourse en", "jamais, à ce compte" if mg <= 0.0 else _duree(suite / mg), S.ENCRE if mg > 0.0 else S.NEGATIF, 16))
		var pq := E.dealer_forecast(Jeu.world, qui, q, lot)
		var tot_q: float = D.psum(Jeu.ventes_quartier(q).values())
		var pr: float = pq["possibles"]
		v.add_child(U.ligne("Si %s l'emporte" % qui.name, "%d ventes par trimestre pour lui, environ %d %% du quartier" % [int(round(pr)), int(round(100.0 * pr / maxf(1.0, tot_q + 0.5 * pr)))] if pr >= 1.0
				else ("il prend la place, sans vendre plus : son usine est pleine" if pq["clients"] >= 1.0 else "il prend la place, sans y vendre beaucoup"), S.ENCRE, 16))
		var m := U.bouton_fort("Monter à %s" % Fmt.money(suite), func():
			_mise = suite
			_contre = En.riposte(r, suite)
			_salle(lot), S.VERT, 18)
		m.set_meta("enchere", "monter")
		m.custom_minimum_size.y = 62
		m.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		m.disabled = suite > c.cash
		bas.add_child(m)
	var l := U.bouton("Le lui laisser", func():
		var rr: Dictionary = Jeu.commande({"cmd": "enchere_ceder", "lot": lot, "mise": _mise})
		if rr["ok"]:
			fermer_fenetres(), "%s achète le terrain et y ouvre une concession." % qui.name, 17)
	l.set_meta("enchere", "ceder")
	l.custom_minimum_size = Vector2(190, 62)
	bas.add_child(l)
	if _mise <= 0.0:                 # tant qu'on n'a pas levé la main, on peut quitter la salle
		var f := U.bouton("Sortir", fermer_fenetres, "Rien n'est joué : le terrain reste à vendre.", 17)
		f.set_meta("enchere", "sortir")
		f.custom_minimum_size = Vector2(120, 62)
		bas.add_child(f)
	v.add_child(bas)
	fenetre(v, 700)


func _fenetre_offre(o: Dictionary) -> void:
	if o.is_empty():
		return
	var v := U.vbox(12)
	v.add_child(U.titre("Une offre à étudier", 28, S.BORDEAUX))
	v.add_child(_carte_offre(o, 640))
	var b := U.bouton("Plus tard", fermer_fenetres, "L'offre reste dans votre courrier.", 16)
	v.add_child(b)
	fenetre(v, 760)


## Dossier d'un concurrent (règles 0.9) : ce qu'on sait de lui, et les trois coups bas qu'on peut tenter.
## 0.16a3 : refait pour la tablette. Tout tient sans défiler : une ligne de chiffres, puis trois cartes côte à côte (chance,
## risque, gain, prix) ; en haut, on passe d'un concurrent à l'autre.
func _dossier(r: T.Company) -> void:
	if r == null or not Jeu.world.coups_actifs() or etape != "jeu":
		return
	var w := Jeu.world
	var c := Jeu.joueur
	var large := minf(size.x - 60.0, 1360.0)
	var v := U.vbox(12)
	var tete := U.hbox(10)
	var pr := Rivaux.cadre(r, 92, Jeu.couleur(r))
	tete.add_child(pr if pr != null else Jeu.pastille(r, 40))
	var tn := U.vbox(0)
	tn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tn.add_child(U.titre("Dossier %s" % r.name, 28, Jeu.encre(r)))
	if pr != null:
		tn.add_child(U.label("%s, %s" % [Rivaux.nom(r), Rivaux.fonction(r).left(1).to_lower() + Rivaux.fonction(r).substr(1)], 17, S.ENCRE_DOUCE))
	tete.add_child(tn)
	for autre in Jeu.rivaux():
		if autre != r and not autre.bankrupt:
			tete.add_child(U.bouton(autre.name, _dossier.bind(autre), "Passer au dossier %s." % Jeu.de(autre.name), 17))
	tete.add_child(U.bouton("Fermer  ✕", fermer_fenetres, "", 17))
	v.add_child(tete)
	var corps := U.vbox(12)
	v.add_child(_defilant(corps, size.y - 200))
	var chiffres := U.hbox(12)
	for x in [["Valeur", Fmt.money(r.value())], ["Usine", "%d par trimestre" % r.capacity], ["Notoriété", "%d %%" % int(round(r.awareness * 100))],
			["Réputation", "%d / 100" % int(round(r.reputation))]]:
		var cc := U.vbox(0)
		cc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cc.add_child(U.label(x[0], 15, S.ENCRE_DOUCE))
		cc.add_child(U.label(x[1], 20, S.ENCRE, 600))
		chiffres.add_child(cc)
	corps.add_child(chiffres)
	var noms := []
	for m in r.active_models():
		noms.append("%s (%s)" % [m.name, Fmt.money(m.price)])
	var su := "[b]Gamme :[/b] " + (", ".join(noms) if not noms.is_empty() else "aucun modèle")
	su += "\n[b]Recherche :[/b] " + (D.TECH[r.research].name if r.research != null else "aucun programme en cours")
	if r.ai_mem.has("alliance_t"):                 # 0.16a5
		su += "\n[b]Allié[/b] à %s depuis %d : ses méthodes abaissent son coût de revient de 6 %%." % [r.ai_mem.get("alliance", "un groupe étranger"), D.START_YEAR + int(r.ai_mem["alliance_t"]) / 4]
	if K.voit_projets(w, c, r):
		var projets := []
		for m in r.in_dev():
			projets.append("%s, %s, prix visé %s, dans %d trimestre%s" % [m.name, m.spec.label(), Fmt.money(m.price), m.dev_left, "s" if m.dev_left > 1 else ""])
		su += "\n[b]Projets (notre informateur, jusqu'au %s) :[/b] %s" % [Jeu.date_t(int(c.espions[r.name])), " ; ".join(projets) if not projets.is_empty() else "aucun modèle à l'étude"]
	else:
		su += "      [color=#6b5d4f][b]Projets :[/b] inconnus, un espion nous les dirait.[/color]"
	corps.add_child(U.texte(su, 16))
	corps.add_child(U.separateur())
	var ligne := U.hbox(12)
	ligne.add_child(U.titre("Les coups bas", 22, S.BORDEAUX))
	var regle := U.texte("Un seul coup par trimestre." + (" [color=#a33a2a]Son service de sécurité veille : moins de chances, plus de risques.[/color]" if r.securite else "")
			+ (" Le nôtre nous protège des leurs." if c.securite else ""), 16)
	regle.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	ligne.add_child(regle)
	corps.add_child(ligne)
	var cartes := U.hbox(14)
	cartes.set_meta("coups_bas", true)
	for type in K.TYPES:
		cartes.add_child(_carte_coup(type, r))
	corps.add_child(cartes)
	corps.add_child(U.texte("[color=#6b5d4f]L'issue est tirée une fois pour toutes : recharger la partie n'y change rien. Pour vous protéger des leurs : Direction, « Engager un service de sécurité ».[/color]", 14))
	fenetre(v, large)


## Un coup bas, en une carte : ce qu'on gagne, la chance et le risque en grand, le prix sur le bouton.
func _carte_coup(type: String, r: T.Company) -> Control:
	var ch := K.chiffres(Jeu.world, Jeu.joueur, type, r)
	var pc := U.panneau(S.PAPIER_CLAIR, 14)
	pc.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pc.size_flags_stretch_ratio = 1.0
	var cv := U.vbox(8)
	pc.add_child(cv)
	cv.add_child(U.titre(K.NOMS[type], 21))
	var gain := ""
	var rate := ""
	match type:
		"espionnage":
			gain = "Ses projets de modèles, connus pendant un an"
			gain += (", et [b]%s[/b] de recherche gagnés sur %s." % [Fmt.money(ch["gain"]), D.TECH[ch["tech"]].name.to_lower()]) if ch.get("tech", "") != "" else ". Côté technique, il n'a rien que nous n'ayons déjà."
		"debauchage":
			gain = "Un de ses ingénieurs passe chez nous. Sa recherche recule"
			gain += (" de %s" % Fmt.money(ch["recul"])) if ch.get("recul", 0.0) > 0 else ""
			gain += (", la nôtre avance de [b]%s[/b]." % Fmt.money(ch["elan"])) if ch.get("elan", 0.0) > 0 else ". [color=#a33a2a]Nous n'avons aucun programme à lui confier.[/color]"
			rate = "S'il refuse : %s de frais. Rien d'illégal." % Fmt.money(ch.get("frais_echec", 0.0))
		"sabotage":
			gain = "Son usine perd [b]%d %%[/b] de sa capacité ce trimestre, et %s de réparations." % [int(round(100 * ch.get("part", 0.0))), Fmt.money(ch.get("reparation", 0.0))]
			if int(ch.get("perte", 0)) > 0:
				gain += " Environ [b]%d voitures[/b] de moins pour lui." % int(ch["perte"])
			else:
				gain += " [color=#a33a2a]Elle ne tourne qu'à %d %% : il rattrapera sa production.[/color]" % int(round(100 * ch.get("util", 0.0)))
	if ch.get("decouvert", 0.0) > 0:
		rate = "Si on nous découvre : %s d'amende et %d points de réputation." % [Fmt.money(ch.get("amende", 0.0)), int(ch.get("reputation", 0.0))]
	var hc := U.hbox(10)
	for x in [["Chance", ch.get("reussite", 0.0), S.POSITIF], ["Risque", ch.get("decouvert", 0.0), S.NEGATIF]]:
		var b := U.vbox(0)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_child(U.label(x[0], 15, S.ENCRE_DOUCE))
		b.add_child(U.label("%d %%" % int(round(100 * float(x[1]))) if float(x[1]) > 0 else "aucun", 28, x[2] if float(x[1]) > 0 else S.ENCRE_DOUCE, 700))
		hc.add_child(b)
	cv.add_child(hc)
	cv.add_child(U.texte(gain, 16))
	if rate != "":
		cv.add_child(U.texte("[color=#6b5d4f]%s[/color]" % rate, 15))
	var vide := Control.new()
	vide.size_flags_vertical = Control.SIZE_EXPAND_FILL       # les trois boutons sur la même ligne, en bas
	cv.add_child(vide)
	if not ch.get("possible", false):
		cv.add_child(U.texte("[color=#a33a2a]%s[/color]" % ch.get("raison", ""), 15))
	var bt := U.bouton_fort("Tenter — %s" % Fmt.money(ch.get("cout", 0.0)), func(): _tenter(type, r), S.BARRE, 18)
	bt.disabled = not ch.get("possible", false)
	cv.add_child(bt)
	return pc


func _tenter(type: String, r: T.Company) -> void:
	var res: Dictionary = Jeu.coup(type, r)
	if not res.get("ok", false):
		return
	Sons.jouer("tampon" if res.get("reussi", false) and not res.get("decouvert", false) else "froisse", 0.8)
	var v := U.vbox(12)
	v.add_child(U.titre(K.NOMS[type], 26, S.BORDEAUX))
	v.add_child(U.texte(res["message"], 18))
	v.add_child(U.texte("[color=#6b5d4f]Dépense du trimestre : %s.[/color]" % Fmt.money(res.get("cout", 0.0)), 15))
	var h := U.hbox(10)
	h.add_child(U.bouton("Rouvrir le dossier", func(): _dossier(r), "", 16))
	h.add_child(U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17))
	v.add_child(h)
	fenetre(v, 640)


## Une concession du joueur (règles 0.9b) : son bilan, son hall, sa remise. Chaque réglage est chiffré avant d'être
## décidé : prévision du trimestre avec et sans, sur tout le réseau.
func _concession(k: String) -> void:
	var w := Jeu.world
	var c := Jeu.joueur
	if etape != "jeu" or w == null or not w.reseau_actif() or not c.dealers.has(k):
		return
	R.regler(w, c)
	var h: Dictionary = c.halls[k]
	var d: D.District = D.DISTRICT[k]
	var v := U.vbox(10)
	var tete := U.hbox(10)
	tete.add_child(Jeu.pastille(c, 40))
	tete.add_child(U.titre("Concession — %s" % d.name, 28, Jeu.encre(c)))
	v.add_child(tete)
	var corps := U.vbox(10)
	v.add_child(_defilant(corps, size.y - 300))
	var servis := []
	for q in R.quartiers(c, k):
		servis.append(q.name)
	corps.add_child(U.texte("[color=#6b5d4f]Ses acheteurs : %s. Elle est pour eux votre concession la plus proche.[/color]" % (", ".join(servis) if not servis.is_empty() else "personne pour l'instant, une autre de vos concessions porte mieux partout"), 15))

	# --- le dernier trimestre
	var vc: Dictionary = Jeu.ventes_concession(c, k)
	var bl: Dictionary = vc.get("bilan", {})
	var ici := {}
	if vc.get("nouvelle", false) or bl.is_empty():
		corps.add_child(U.texte("[i]Premier bilan au prochain trimestre.[/i]", 15))
	else:
		ici = bl.get("ventes", {})
		var infos := U.hbox(30)
		var g := U.vbox(2)
		g.custom_minimum_size.x = 400
		g.add_child(U.ligne("Ventes du dernier trimestre", "%d voitures" % int(round(bl["total"]))))
		g.add_child(U.ligne("Recette", Fmt.money(bl["recette"])))
		g.add_child(U.ligne("Marge de ses ventes", Fmt.money(bl["marge"])))
		g.add_child(U.ligne("Loyer et personnel", "− " + Fmt.money(bl["frais"])))
		if bl.has("atelier"):
			var ra: float = bl["atelier"]["resultat"]
			g.add_child(U.ligne("Atelier", ("+" if ra >= 0 else "− ") + Fmt.money(absf(ra))))
		g.add_child(U.ligne("Résultat de la concession", ("+" if bl["resultat"] >= 0 else "") + Fmt.money(bl["resultat"]), S.POSITIF if bl["resultat"] >= 0 else S.NEGATIF))
		infos.add_child(g)
		var dr := U.vbox(2)
		dr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		dr.add_child(U.label("Par modèle", 15, S.ENCRE_DOUCE))
		for nom in ici:
			dr.add_child(U.ligne(nom, "%d" % int(round(ici[nom]))))
		if ici.is_empty():
			dr.add_child(U.texte("[i]Aucune vente.[/i]", 15))
		infos.add_child(dr)
		corps.add_child(infos)
	corps.add_child(U.separateur())

	# --- le hall
	var modeles: Array = c.active_models()
	var places := int(h["places"])
	var ht := U.hbox(10)
	var tt := U.titre("Le hall — %d place%s" % [places, "s" if places > 1 else ""], 21, S.BORDEAUX)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ht.add_child(tt)
	var ca := CheckBox.new()
	ca.text = "Tenu automatiquement"
	ca.tooltip_text = "Le concessionnaire expose ce que ses acheteurs demandent le plus. Décochez pour choisir vous-même."
	ca.focus_mode = Control.FOCUS_NONE
	ca.button_pressed = h["auto"]
	ca.toggled.connect(func(on):
		if on:
			Jeu.commande({"cmd": "set_showroom", "district": k})
		else:
			_exposer(k, h["vitrine"].duplicate())
		_concession(k))
	ht.add_child(ca)
	corps.add_child(ht)
	corps.add_child(U.texte("[color=#6b5d4f]Un modèle exposé se vend à plein. Les autres se commandent [b]sur catalogue[/b] : auprès des acheteurs de cette concession, ils se vendent à peu près deux fois moins.[/color]", 14))
	var plein: bool = h["vitrine"].size() >= places
	for m in modeles:
		var au_hall: bool = h["vitrine"].has(m.base_name)
		var lm := U.hbox(12)
		lm.add_child(Jeu.image_voiture(c, m.spec.body, Vector2(96, 66), m))
		var nm := U.vbox(0)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nm.add_child(U.label(m.name, 17, S.ENCRE, 600))
		var prix := Fmt.money(m.price * (1.0 - float(h["remise"])))
		nm.add_child(U.label("%s · %s ici%s" % [D.BODIES[m.spec.body].name, prix, (" · %d vendues" % int(round(ici[m.name]))) if ici.has(m.name) else ""], 14, S.ENCRE_DOUCE))
		lm.add_child(nm)
		lm.add_child(U.label("Au hall" if au_hall else "Sur catalogue", 16, S.POSITIF if au_hall else S.ENCRE_DOUCE, 600))
		var noms: Array = h["vitrine"].duplicate()
		if au_hall:
			noms.erase(m.base_name)
			lm.add_child(U.bouton("Retirer", func(): _exposer(k, noms); _concession(k), "Le modèle ne se vendra plus ici que sur catalogue.", 15))
		else:
			noms.append(m.base_name)
			var be := U.bouton("Exposer", func(): _exposer(k, noms); _concession(k), "", 15)
			be.disabled = plein
			be.tooltip_text = "Le hall est plein : retirez un modèle ou agrandissez." if plein else "Le modèle prend une place du hall."
			lm.add_child(be)
		corps.add_child(lm)
	if modeles.is_empty():
		corps.add_child(U.texte("[i]Aucune voiture en vente pour l'instant.[/i]", 15))
	var prev: Array = E.forecast(w, c)
	var txt_prev := "Prévision du trimestre, tout le réseau : [b]%d voitures[/b], marge de [b]%s[/b]." % [int(round(D.psum(prev[0].values()))), Fmt.money(prev[1])]
	if not h["auto"]:
		var ea := R.effet(w, c, k, {"auto": true})
		if absf(ea["marge"]) >= 1.0:
			txt_prev += " Tenu automatiquement, ce hall donnerait %s de marge." % _ecart(ea["marge"])
		else:
			txt_prev += " Le hall automatique ne ferait pas mieux."
	corps.add_child(U.texte(txt_prev, 15))
	var cout := R.cout_agrandir(w, c, k)
	var pa := U.hbox(10)
	if cout < 0:
		pa.add_child(U.texte("[color=#6b5d4f]Ce hall est au plus grand : %d places.[/color]" % places, 15))
	else:
		var eg := R.effet(w, c, k, {"places": places + 1})
		var ba := U.bouton_fort("Agrandir le hall — %s" % Fmt.money(cout), func(): Jeu.commande({"cmd": "enlarge_hall", "district": k}); _concession(k), S.BARRE, 16)
		ba.disabled = c.cash < cout
		pa.add_child(ba)
		var ta := ""
		if modeles.size() <= places:
			ta = "[color=#6b5d4f]Toute votre gamme y est déjà exposée : une place de plus ne servirait qu'à un prochain modèle.[/color]"
		elif eg["marge"] > 1.0 and cout / eg["marge"] <= 24.0:
			ta = "Une place de plus : %s voitures et %s de marge par trimestre, soit le prix rentré en [b]%d trimestres[/b] environ." % [_ecart_n(eg["ventes"]), _ecart(eg["marge"]), int(ceil(cout / eg["marge"]))]
		elif eg["marge"] > 1.0:
			ta = "[color=#a33a2a]Une place de plus : %s voitures et %s de marge par trimestre. Il faudrait plus de six ans pour rentrer dans son prix.[/color]" % [_ecart_n(eg["ventes"]), _ecart(eg["marge"])]
		else:
			ta = "[color=#a33a2a]Une place de plus : %s voitures et %s de marge par trimestre. Elle ne se paierait pas.[/color]" % [_ecart_n(eg["ventes"]), _ecart(eg["marge"])]
		var la := U.texte(ta, 15)
		la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pa.add_child(la)
	corps.add_child(pa)
	corps.add_child(U.separateur())

	# --- l'atelier (règles 0.9c)
	if w.apres_vente_actif():
		_section_atelier(corps, k)
		corps.add_child(U.separateur())

	# --- la remise locale
	corps.add_child(U.titre("Remise locale", 21, S.BORDEAUX))
	corps.add_child(U.texte("[color=#6b5d4f]Sur tous les modèles, pour les acheteurs de cette concession seulement. Votre recette par voiture baisse d'autant ; mais une remise se sait moins qu'un prix affiché, elle attire moins qu'une baisse de prix égale. Elle ne paie que là où l'on regarde de près au prix.[/color]", 14))
	var hr := U.hbox(8)
	var actuel: float = float(h["remise"])
	for x in D.RESEAU["remises"]:
		var taux := float(x)
		var er := R.effet(w, c, k, {"remise": taux})
		var cr := U.vbox(2)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var choisi := absf(taux - actuel) < 1e-6
		var br := U.bouton_fort("%d %%" % int(round(100 * taux)) if taux > 0 else "Aucune", func(): Jeu.commande({"cmd": "set_discount", "district": k, "rate": taux}); _concession(k), S.VERT if choisi else S.BARRE, 17)
		br.disabled = choisi
		cr.add_child(br)
		if choisi:
			cr.add_child(U.label("en vigueur", 13, S.ENCRE_DOUCE))
		else:
			cr.add_child(U.label("%s voitures" % _ecart_n(er["ventes"]), 13, S.ENCRE_DOUCE))
			cr.add_child(U.label("%s de marge" % _ecart(er["marge"]), 13, S.POSITIF if er["marge"] > 0 else S.NEGATIF))
		hr.add_child(cr)
	corps.add_child(hr)
	corps.add_child(U.texte("[color=#6b5d4f]Écarts prévus sur un trimestre, par rapport au réglage en vigueur, usine et stocks supposés suivre.[/color]", 13))
	var pied := U.hbox(10)
	pied.add_child(U.bouton("Voir dans la ville", func(): fermer_fenetres(); montrer_en_ville("lot:" + Jeu.lot_de(c, k)), "", 16))
	pied.add_child(U.etire())
	pied.add_child(U.bouton("Fermer", fermer_fenetres, "", 16))
	v.add_child(pied)
	fenetre(v, 980)


## Section « Atelier et après-vente » de la fenêtre d'une concession : sans atelier, ce qu'il rapporterait (aujourd'hui,
## à terme, et par les acheteurs qu'il attire) ; avec, son dernier trimestre, son tarif chiffré, sa fermeture.
func _section_atelier(corps: VBoxContainer, k: String) -> void:
	var w := Jeu.world
	var c := Jeu.joueur
	var h: Dictionary = c.halls[k]
	var P: Dictionary = D.APRES_VENTE
	corps.add_child(U.titre("Atelier et après-vente", 21, S.BORDEAUX))
	var parc: float = E.atelier(w, c, k)["parc"]
	if not h.get("atelier", false):
		var ch := R.chiffres_atelier(w, c, k)
		corps.add_child(U.texte("[b]%s voitures %s[/b] roulent dans les quartiers de cette concession. Sans atelier, leurs propriétaires les font entretenir chez des garagistes indépendants." % [Fmt.entier(int(round(parc))), c.name], 15))
		var g := U.vbox(2)
		g.add_child(U.ligne("Atelier aujourd'hui (tarif normal)", "%d entretiens, %s par trimestre" % [int(round(ch["maintenant"]["entretiens"])), _ecart(ch["maintenant"]["resultat"])],
				S.POSITIF if ch["maintenant"]["resultat"] >= 0 else S.NEGATIF))
		g.add_child(U.ligne("Dans %d trimestres, au rythme des ventes" % int(ch["terme_q"]), "%s voitures, %s par trimestre" % [Fmt.entier(int(round(ch["parc_terme"]))), _ecart(ch["terme"]["resultat"])],
				S.POSITIF if ch["terme"]["resultat"] >= 0 else S.NEGATIF))
		g.add_child(U.ligne("Acheteurs attirés par l'atelier", "%s voitures, %s de marge par trimestre" % [_ecart_n(ch["ventes"]), _ecart(ch["ventes_marge"])]))
		corps.add_child(g)
		var pa := U.hbox(10)
		var bo := U.bouton_fort("Ouvrir un atelier — %s" % Fmt.money(ch["prix"]), func(): Jeu.commande({"cmd": "open_garage", "district": k}); _concession(k), S.BARRE, 16)
		bo.disabled = c.cash < ch["prix"]
		pa.add_child(bo)
		var gt: float = ch["gain_terme"]
		var ta := ""
		if gt > 1.0:
			ta = "À terme, l'atelier rapporterait %s par trimestre, ventes comprises : son prix rentré en [b]%d trimestres[/b] environ." % [_ecart(gt), int(ceil(ch["prix"] / gt))]
		else:
			ta = "[color=#a33a2a]À terme, %s par trimestre, ventes comprises : pas encore assez de voitures %s dans ces quartiers pour le faire vivre.[/color]" % [_ecart(gt), c.name]
		var la := U.texte(ta, 15)
		la.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pa.add_child(la)
		corps.add_child(pa)
		return
	var a: Dictionary = c.last.get("ateliers", {}).get(k, {})
	if a.is_empty():
		corps.add_child(U.texte("[i]Atelier ouvert : premier bilan au prochain trimestre. %s voitures %s roulent dans ses quartiers.[/i]" % [Fmt.entier(int(round(parc))), c.name], 15))
	else:
		var g := U.vbox(2)
		g.custom_minimum_size.x = 520
		g.add_child(U.label("Le dernier trimestre", 15, S.ENCRE_DOUCE))
		g.add_child(U.ligne("Voitures %s dans ses quartiers" % c.name, Fmt.entier(int(round(a["parc"])))))
		g.add_child(U.ligne("Entretiens", Fmt.entier(int(round(a["entretiens"])))))
		g.add_child(U.ligne("Recette", Fmt.money(a["recette"])))
		g.add_child(U.ligne("Pièces et main-d'œuvre", "− " + Fmt.money(a["couts"])))
		g.add_child(U.ligne("Loyer de l'atelier et mécaniciens", "− " + Fmt.money(a["frais"])))
		g.add_child(U.ligne("Résultat de l'atelier", _ecart(a["resultat"]), S.POSITIF if a["resultat"] >= 0 else S.NEGATIF))
		corps.add_child(g)
	corps.add_child(U.texte("[color=#6b5d4f]Le tarif décide qui revient et ce que rapporte chaque visite. [b]Modéré[/b] : plus de propriétaires reviennent, et un atelier bon marché attire les acheteurs. [b]Élevé[/b] : chaque entretien rapporte plus, mais moins de clients reviennent et l'atelier n'attire presque plus personne.[/color]", 14))
	var hr := U.hbox(8)
	for tf in D.TARIFS_ATELIER:
		var choisi: bool = h["tarif"] == tf
		var cr := U.vbox(2)
		cr.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nom_tf: String = P["tarifs"][tf]["nom"]
		var br := U.bouton_fort(nom_tf, func(): Jeu.commande({"cmd": "set_garage_tariff", "district": k, "tariff": tf}); _concession(k), S.VERT if choisi else S.BARRE, 17)
		br.disabled = choisi
		cr.add_child(br)
		if choisi:
			cr.add_child(U.label("en vigueur", 13, S.ENCRE_DOUCE))
		else:
			var e := R.effet(w, c, k, {"tarif": tf})
			cr.add_child(U.label("%s voitures vendues" % _ecart_n(e["ventes"]), 13, S.ENCRE_DOUCE))
			cr.add_child(U.label("%s au trimestre" % _ecart(e["marge"]), 13, S.POSITIF if e["marge"] > 0 else S.NEGATIF))
		hr.add_child(cr)
	corps.add_child(hr)
	corps.add_child(U.texte("[color=#6b5d4f]Écarts prévus sur un trimestre, ventes et atelier ensemble, par rapport au tarif en vigueur.[/color]", 13))
	var perte: float = minf(c.dealer_book, float(h.get("atelier_prix", 0.0)) * pow(1.0 - D.DEPREC_RATE, maxi(0, w.t - int(h.get("atelier_t", w.t)))))
	var bf := U.bouton("Fermer l'atelier", func(): Jeu.commande({"cmd": "close_garage", "district": k}); _concession(k),
			"Sa valeur comptable restante (%s) serait perdue ; les acheteurs attirés aussi." % Fmt.money(perte), 15)
	bf.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	corps.add_child(bf)


## Tient le hall à la main avec ces modèles (noms d'origine).
func _exposer(k: String, noms: Array) -> void:
	var c := Jeu.joueur
	var rangs := []
	for nom in noms:
		for i in c.models.size():
			if c.models[i].base_name == nom and c.models[i].active():
				rangs.append(i)
	Jeu.commande({"cmd": "set_showroom", "district": k, "models": rangs})


func _ecart(x: float) -> String:
	return ("+" if x >= 0 else "− ") + Fmt.money(absf(x))


func _ecart_n(x: float) -> String:
	var n := int(round(x))
	return ("+%d" % n) if n >= 0 else ("−%d" % -n)


## Toute l'équipe : ce que chacun dirait si on venait le voir maintenant.
func _annuaire() -> void:
	var v := U.vbox(12)
	v.add_child(U.titre("Votre équipe et la ville", 28, S.BORDEAUX))
	v.add_child(U.texte("[i]Ce que chacun vous dirait aujourd'hui, d'après la situation de l'entreprise et de la ville.[/i]", 15))
	v.add_child(_defilant(corps_annuaire(), size.y - 280))
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 18)
	b.custom_minimum_size.x = 220
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, 1000)


## Ceux qui travaillent pour vous, vos conseils, ceux de la ville : ce que chacun dirait aujourd'hui. Sert à la fenêtre
## de l'équipe et, depuis la 0.12a1, à l'onglet « Votre équipe » de la Direction (`colonnes` : portraits par rangée).
func corps_annuaire(colonnes := 2) -> Control:
	var corps := U.vbox(14)
	# ceux qui travaillent pour vous, puis ceux de la ville, qui ne sont pas à vos ordres
	for groupe in [["Votre équipe", P.presents(P.EQUIPE, Jeu.world)], ["Vos conseils", P.presents(P.CONSEILS, Jeu.world)], ["En ville", P.VILLE]]:
		if groupe[1].is_empty():
			continue
		corps.add_child(U.titre(groupe[0], 21))
		var grille := GridContainer.new()
		grille.columns = colonnes
		grille.add_theme_constant_override("h_separation", 26)
		grille.add_theme_constant_override("v_separation", 16)
		for id in groupe[1]:
			var pv := _parole(id, P.etat(id, Jeu), 15, 72, 390)
			pv.custom_minimum_size.x = 470
			# 0.10a3 : où le trouver en ville (le pilote : au circuit d'essai, que montre sa fenêtre)
			if _lieu(id) != null or id == "pilote":
				var cv := U.vbox(4)
				cv.add_child(pv)
				# 0.10a12 : le circuit d'essai est en ville (sinon, faute de place sur la carte, la fenêtre du pilote)
				var en_ville := _lieu(id) != null
				var bl := U.bouton("→ " + P.LIEUX[id] + (", en ville" if en_ville else ""),
						voir_lieu.bind(id) if en_ville else interlocuteur.bind(id), "", 14)
				bl.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
				cv.add_child(bl)
				grille.add_child(cv)
			else:
				grille.add_child(pv)
		corps.add_child(grille)
	return corps


## Le rang du joueur parmi les constructeurs encore debout, par la valeur de l'entreprise : [rang, nombre].
func rang_joueur() -> Array:
	if not Jeu.en_cours() or Jeu.joueur == null:
		return [0, 0]
	var moi: float = Jeu.joueur.value()
	var rang := 1
	var n := 0
	for c in Jeu.world.companies:
		if c == null or c.bankrupt or c.capacity <= 0:
			continue
		n += 1
		if c != Jeu.joueur and c.value() > moi:
			rang += 1
	return [rang, maxi(n, 1)]


func _rang_court(n: int) -> String:
	return "1er" if n == 1 else "%de" % n


# ----------------------------------------------------------------------------- les interlocuteurs en ville (0.10a3)
## Un interlocuteur chez lui : son bâtiment, ce qu'il dit de la situation, ses propositions (acceptables d'un clic),
## et ce qu'on vient faire chez lui. On y entre en touchant son bâtiment dans la ville (ville/ville.gd, LIEUX).
func interlocuteur(id: String) -> void:
	if etape != "jeu" or not Jeu.en_cours() or not P.LISTE.has(id):
		return
	var w := Jeu.world
	var v := U.vbox(12)
	var tete := U.hbox(20)
	var chemin := "res://assets/lieux/%s.png" % id
	if id == "maire":
		chemin = "res://assets/batiments/mairie.png"
	elif id == "banquier":
		chemin = "res://assets/batiments/banque.png"
	if ResourceLoader.exists(chemin):
		var img := U.image(chemin, Vector2(230, 250) if id == "pilote" else Vector2(190, 250))
		img.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
		tete.add_child(img)
	var droite := U.vbox(10)
	droite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	droite.add_child(U.titre(P.LIEUX.get(id, P.fonction(id)), 30, S.BORDEAUX))
	droite.add_child(_parole(id, P.etat(id, Jeu), 16, 84, 560))
	tete.add_child(droite)
	v.add_child(tete)
	for o in Jeu.offres():
		if P.qui_offre(o, w) == id:
			v.add_child(U.separateur())
			v.add_child(U.titre("Sa proposition", 19))
			v.add_child(_carte_offre(o, 760))
	v.add_child(U.separateur())
	var actions := HFlowContainer.new()
	actions.add_theme_constant_override("h_separation", 10)
	actions.add_theme_constant_override("v_separation", 8)
	for a in actions_lieu(id):
		actions.add_child(U.bouton(a[0], a[1], a[2], 16))
	v.add_child(actions)
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	b.custom_minimum_size.x = 200
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, 880)


## Le bâtiment d'un interlocuteur dans la ville, ou null.
func _lieu(id: String) -> Sprite2D:
	if not ecrans.has("ville") or not P.LIEUX.has(id):
		return null
	return ecrans["ville"].carte.ville.lieux.get(id)


## Montre en ville le bâtiment d'un interlocuteur : la vue s'y centre et il s'éclaire trois fois.
func voir_lieu(id: String) -> void:
	var sp := _lieu(id)
	if sp == null:
		return
	_vers("ville")
	ecrans["ville"].carte.viser(sp.position + Vector2(0, -120), 0.55)
	if not sp.has_meta("teinte"):
		sp.set_meta("teinte", sp.modulate)
	var base: Color = sp.get_meta("teinte")
	var tw := create_tween()
	for k in 3:
		tw.tween_property(sp, "modulate", base * Color(1.35, 1.3, 1.15), 0.3)
		tw.tween_property(sp, "modulate", base, 0.3)


## Ce qu'on vient faire chez un interlocuteur : [libellé, action, bulle d'aide].
func actions_lieu(id: String) -> Array:
	var w := Jeu.world
	var out := []
	match id:
		"maire":
			out.append(["Terrains à vendre et concessions", _vers.bind("reseau"), "Ouvrir une concession sur un terrain libre ; la visite au maire."])
		"banquier":
			out.append(["Entrer à la banque", _vers.bind("finances"), "Comptes, prêts, ligne de crédit."])
			out.append(["Les échéances", _agenda, "Prêts, offres, modèles et recherche : ce qui tombe bientôt."])
			if Jeu.joueur.over_limit >= 1 or Jeu.joueur.debt > 0.8 * Jeu.joueur.credit_line():
				out.append(["Réunion de crise…", _crise, "Ce qui peut encore ramener la dette sous la ligne de crédit, chiffré."])
		"publicitaire":
			out.append(["Campagnes et budget de réclame", _vers.bind("publicite"), "Affiches, journal, lancement d'un modèle : chaque campagne est chiffrée avant d'être signée."])
			out.append(["Lire le dernier numéro", journal.bind(-1), "Ce que la presse dit de la marque."])
		"avocat":
			out.append(["Brevets et recherche", _vers.bind("recherche"), "Brevets déposés, licences, programme en cours."])
		"detective":
			if w.coups_actifs():
				for r in Jeu.rivaux():
					if not r.bankrupt:
						out.append(["Dossier %s…" % r.name, _dossier.bind(r), "Ce qu'on sait de lui, et ce qu'on peut tenter contre lui."])
			out.append(["Service de sécurité", _vers.bind("concurrents"), "Protéger l'usine et le bureau d'études de leurs coups."])
		"journaliste":
			out.append(["Lire le dernier numéro", journal.bind(-1), "L'Écho de l'Automobile, et ses anciens numéros."])
			out.append(["Commander un essai comparatif", _vers.bind("catalogue"), "Un match de presse face à la plus vendue des concurrentes (fenêtre Catalogue)."])
		"delegue":
			out.append(["Le personnel de l'usine", func(): _usine_section("personnel"), "Effectifs, cadence, salaires."])
		"pilote":
			out.append(["La gamme et le musée", _vers.bind("catalogue"), "Les voitures à engager en course, et celles d'hier."])
	out.append(["Toute l'équipe", _annuaire, "Ce que chacun vous dirait aujourd'hui."])
	return out


## Ferme la fenêtre ouverte par-dessus la ville, puis ouvre l'écran demandé.
func _vers(nom: String) -> void:
	fermer_fenetres()
	aller(nom)


func _usine_section(sec: String) -> void:
	_vers("usine")
	var u = ecrans.get("production")
	if u != null and "section" in u:
		u.section = sec
		u.rafraichir()


## Le calendrier du bureau : ce qui tombe bientôt (Jeu.echeances), chaque ligne menant à sa fenêtre.
func _agenda() -> void:
	if etape != "jeu" or not Jeu.en_cours():
		return
	var v := U.vbox(10)
	v.add_child(U.titre("Votre courrier", 28, S.BORDEAUX))
	var att: Array = Attention.liste(Jeu, true)
	if att.is_empty():
		v.add_child(U.texte("Rien ne presse : le trimestre peut passer.", 17))
	for it in att:
		v.add_child(_ligne_attention(it, 16, true))
	v.add_child(U.separateur())
	v.add_child(U.titre("Le calendrier", 22, S.BORDEAUX))
	v.add_child(U.texte("[i]%s. Les comptes du trimestre tombent à la fin de %s.[/i]" % [_date_mois(Jeu.world),
			MOIS[(Jeu.world.t % 4) * 3 + 2].to_lower()], 16))
	var items: Array = Jeu.echeances().filter(func(x): return x[1] < 0 and not x[2] in ["crise", "carrefour", "salon"])      # dites au-dessus
	if items.is_empty():
		v.add_child(U.texte("Rien d'inscrit : ni offre à étudier, ni modèle à l'étude, ni prêt en cours.", 16))
	for it in items:
		var h := U.hbox(12)
		var t := U.texte(it[0], 16)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(t)
		if it[1] >= 0:
			var o := O.trouver(Jeu.world, Jeu.joueur, it[1])
			h.add_child(U.bouton("Étudier l'offre", func(): _fenetre_offre(o), "", 15))
		elif it[2] == "crise":
			h.add_child(U.bouton_fort("Réunion de crise…", _crise, S.BORDEAUX, 15))
		elif it[2] == "carrefour":
			h.add_child(U.bouton_fort("Décider…", carrefour, S.BORDEAUX, 15))
		elif it[2] == "salon":
			h.add_child(U.bouton_fort("Visiter le Salon", salon, S.BORDEAUX, 15))
		elif it[2] != "":
			var e: String = it[2]
			h.add_child(U.bouton("→ " + _nom_ecran(e), func(): _vers(e), "", 15))
		v.add_child(h)
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, 820)


# ----------------------------------------------------------------------------- Salon de l'automobile (0.10a13)
## Le Salon, en octobre au Grand Palais : un stand par marque, ses voitures les plus récentes, le prototype du joueur
## s'il a pris un grand stand (offre « Salon » acceptée), et ce qu'en dit la presse. Les rivaux exposent chaque année.
const SALON_IMAGE := "res://assets/salon/salon.png"
const QUALITES := {"perf": "la plus vive", "prestige": "la plus élégante", "confort": "la plus confortable",
		"eco": "la plus sobre", "utilite": "la plus pratique", "fiab": "la plus robuste"}


## Ce qu'une marque expose : [modèle, prototype ?], le prototype d'abord (joueur seulement), puis les plus récents.
func exposes(c: T.Company) -> Array:
	var out := []
	if c == Jeu.joueur:
		if not Jeu.a_un_stand():
			return out
		for m in c.in_dev():
			out.append([m, true])
	var actifs: Array = c.active_models()
	actifs.sort_custom(func(x, y): return x.launch_t > y.launch_t)
	for m in actifs:
		out.append([m, false])
	# 0.18a4 : le jour du concours, la vedette d'abord, même à l'état de prototype : c'est elle que le public vient voir
	var v: T.Model = null
	for x in Sl.palmares(Jeu.world).get("votes", []):
		if x["qui"] == c.name:
			for m in c.models:
				if m.name == x["modele"] and not m.retired:
					v = m
	if v == null and c != Jeu.joueur and Sl.ouvert(Jeu.world):
		v = Sl.vedette(Jeu.world, c)
	if v != null:
		out = [[v, v.dev_left > 0]] + out.filter(func(x): return x[0] != v)
	return out.slice(0, 3)


## « la Familiale », « l'Adler Coupé 1 » : le nom complet (marque comprise une seule fois), avec son article.
static func _la_voiture(c: T.Company, m: T.Model, majuscule := false) -> String:
	var nom: String = m.name if m.name.begins_with(c.name) else "%s %s" % [c.name, m.name]
	if "aeiouyéèêâh".contains(nom.left(1).to_lower()):
		return ("L'" if majuscule else "l'") + nom
	return ("La " if majuscule else "la ") + nom


## La qualité qui ressort d'un modèle : [clé, note] (la meilleure de ses notes).
func _qualite(c: T.Company, m: T.Model) -> Array:
	var sc := E.scores(m.spec, c, Jeu.world, m.q_mature)
	var best := "perf"
	for k in QUALITES:
		if float(sc[k]) > float(sc[best]):
			best = k
	return [best, float(sc[best]), sc]


## Ce que dit la presse du Salon : la vedette (la meilleure note de toutes les voitures exposées), puis un mot par stand.
func echos_salon() -> Array:
	var lignes := []
	var vedette := []
	var note_max := -1.0
	for c in Jeu.world.active():
		for e in exposes(c):
			var q := _qualite(c, e[0])
			var total: float = 0.0
			for k in QUALITES:
				total += float(q[2][k])
			if total > note_max:
				note_max = total
				vedette = [c, e[0], e[1]]
	var concours := Sl.ouvert(Jeu.world) or not Sl.palmares(Jeu.world).is_empty()
	if Sl.ouvert(Jeu.world):                  # 0.18a4 : avant le vote, ce que disent les premiers visiteurs (le hasard du samedi reste à venir)
		var favorite := []
		for c in Jeu.world.active():
			if c != Jeu.joueur:
				var m := Sl.vedette(Jeu.world, c)
				if m != null and (favorite.is_empty() or Sl.note(Jeu.world, c, m) > favorite[0]):
					favorite = [Sl.note(Jeu.world, c, m), c, m]
		if not favorite.is_empty():
			lignes.append("[b]La voiture à battre :[/b] %s, %sla plus regardée depuis l'ouverture." % [_la_voiture(favorite[1], favorite[2]), "encore à l'état de prototype, " if favorite[2].dev_left > 0 else ""])
	elif not concours and not vedette.is_empty():
		var nom: String = ("le prototype de " + _la_voiture(vedette[0], vedette[1])) if vedette[2] else _la_voiture(vedette[0], vedette[1])
		lignes.append("[b]La vedette du Salon :[/b] %s, devant laquelle la foule se presse." % nom)
	for c in Jeu.world.active():
		var ex := exposes(c)
		if ex.is_empty():
			if c == Jeu.joueur:
				if not concours:
					lignes.append("[i]Pas de stand %s cette année : la directrice commerciale le proposera au printemps.[/i]" % Jeu.de(c.name))
			continue
		var e: Array = ex[0]
		var q := _qualite(c, e[0])
		var quoi: String = ("le prototype de " + _la_voiture(c, e[0])) if e[1] else _la_voiture(c, e[0])
		lignes.append("[b]%s[/b] — %s, %s du stand, selon %s." % [c.name, quoi, QUALITES[q[0]],
				["les connaisseurs", "L'Écho de l'Automobile", "les visiteurs"][absi(hash(c.name + e[0].name)) % 3]])
	return lignes


func salon() -> void:
	if not Jeu.en_cours() or not Jeu.fondee():
		return
	var w := Jeu.world
	var v := U.vbox(12)
	var tete := U.hbox(14)
	var tt := U.titre("Le Salon de l'automobile", 30, S.BORDEAUX)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(tt)
	tete.add_child(U.label("%s, octobre %d" % ["Porte de Versailles" if D.START_YEAR + int(w.t / 4) >= 1962 else "Grand Palais", D.START_YEAR + int(w.t / 4)], 18, S.ENCRE_DOUCE))
	v.add_child(tete)
	var ordre: Array = [Jeu.joueur]
	for c in w.active():
		if c != Jeu.joueur:
			ordre.append(c)
	if ResourceLoader.exists(SALON_IMAGE):
		_salon_illustre(v, ordre)
		return
	var stands := U.hbox(16)
	stands.alignment = BoxContainer.ALIGNMENT_CENTER
	for c in ordre:
		var col := U.vbox(8)
		col.custom_minimum_size.x = 330
		var h := U.hbox(8)
		h.add_child(Jeu.pastille(c, 30))
		h.add_child(U.titre(c.name, 22, Jeu.couleur(c)))
		col.add_child(h)
		var ex := exposes(c)
		if ex.is_empty():
			col.add_child(U.texte("[i]Pas de stand cette année.[/i]" if c == Jeu.joueur else "[i]Rien de neuf à montrer.[/i]", 16))
		for e in ex:
			var m: T.Model = e[0]
			col.add_child(_photo_presse(c, m.spec.body, m, Vector2(300, 150)))
			col.add_child(U.texte(("[b]Prototype[/b] — %s, sortie prévue en %d" % [_la_voiture(c, m), D.START_YEAR + int(Jeu.sortie_prevue(m) / 4)]) if e[1]
					else "%s (%s, %s)" % [_la_voiture(c, m, true), D.BODIES[m.spec.body].name.to_lower(), Fmt.money(m.price)], 15))
		stands.add_child(col)
	var defile := ScrollContainer.new()
	defile.custom_minimum_size = Vector2(1060, minf(size.y - 380.0, 560.0))
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.add_child(stands)
	v.add_child(defile)
	v.add_child(U.separateur())
	v.add_child(U.titre("Ce qu'en dit la presse", 20))
	for l in echos_salon():
		v.add_child(U.texte(l, 16))
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, 1120)


## 0.18a4 : le concours (moteur/salon.gd). Sans stand, on peut encore en prendre un ; avec, on choisit sa vedette et le
## public vote ; ensuite, le palmarès.
func _concours(v: VBoxContainer) -> void:
	var w := Jeu.world
	var c := Jeu.joueur
	var fini := Sl.palmares(w)
	if not fini.is_empty():
		v.add_child(_palmares(fini))
		v.add_child(U.separateur())
		return
	if not Sl.ouvert(w):
		return
	if not Jeu.a_un_stand():
		var prix := Sl.prix_stand(w)
		v.add_child(_parole("publicitaire", "« Le public vote samedi. Il reste un grand stand, et nous n'y sommes pas. Avec une nouveauté à montrer, cela vaut le prix ; avec une vieille voiture, moins. »", 16, 66, 300))
		var b := U.bouton_fort("Prendre un stand : %s" % Fmt.money(prix), func():
			if Jeu.commande({"cmd": "salon_stand"})["ok"]:
				fermer_fenetres()
				salon(), S.VERT, 17)
		b.set_meta("salon_stand", true)
		b.disabled = Sl.candidates(c).is_empty() or c.cash + maxf(0.0, c.credit_line() - c.debt) < prix
		v.add_child(b)
		v.add_child(U.separateur())
		return
	v.add_child(U.titre("Quelle voiture présenter ?", 20, S.BORDEAUX))
	v.add_child(U.texte("Le public aime les nouveautés, et regarde le prix. Son prix vaut un an de ventes.", 15))
	for m in Sl.candidates(c).slice(0, 4):
		var ref := Sl.prix_des_autres(w, c, m)
		var mots := []
		mots.append("prototype" if m.dev_left > 0 else ("nouveauté" if Sl.neuve(m) else ("en vente depuis %d ans" % (m.q_on_sale / 4) if m.q_on_sale >= 8 else "en vente depuis peu")))
		if ref > 0.0:
			var e := int(round(100.0 * (m.price / ref - 1.0)))
			mots.append("%d %% %s que les autres" % [absi(e), "plus chère" if e > 0 else "moins chère"] if absi(e) >= 4 else "au prix des autres")
		var b := U.bouton("%s\n%s" % [m.name, ", ".join(mots)], func():
			if Jeu.commande({"cmd": "salon_vedette", "model": c.models.find(m)})["ok"]:
				Sons.jouer("papier", 0.9)
				fermer_fenetres()
				salon(), "", 17)
		b.set_meta("salon_vedette", m.name)
		b.custom_minimum_size.y = 64
		v.add_child(b)
		if Sl.hors_de_prix(w, c, m):
			v.add_child(U.texte("[color=#a33a2a]À ce prix, la presse ne la ratera pas.[/color]", 15))
	v.add_child(U.separateur())


## Le Grand Palais illustré à gauche, les stands et la presse à droite.
func _salon_illustre(v: VBoxContainer, ordre: Array) -> void:
	var liste := []
	for c in ordre:
		var ex := exposes(c)
		if ex.is_empty():
			liste.append({})
			continue
		var m: T.Model = ex[0][0]
		var chemin := Jeu.sprite_voiture(c, m.spec.body, m)
		liste.append({"nom": c.name, "couleur": Jeu.couleur(c), "chemin": chemin,
				"materiau": Jeu.materiau_marque(c, chemin),
				"fiche": ("Prototype de " if ex[0][1] else "") + _la_voiture(c, m) + (", sortie prévue en %d" % (D.START_YEAR + int(Jeu.sortie_prevue(m) / 4)) if ex[0][1] else "")})
	# sans grand stand du joueur, le stand de devant revient au quatrième exposant (Bellandi, règles 0.10)
	if liste[0].is_empty() and liste.size() > 3 and not liste[3].is_empty():
		liste[0] = liste[3]
	var h := U.hbox(20)
	var vue = preload("res://jeu/salon_vue.gd").new(liste, clampf(size.y - 260.0, 420.0, 800.0), D.START_YEAR + int(Jeu.world.t / 4))
	h.add_child(vue)
	var droite := U.vbox(10)
	droite.custom_minimum_size.x = 400
	_concours(droite)
	for c in ordre:
		var ex := exposes(c)
		var t := U.hbox(8)
		t.add_child(Jeu.pastille(c, 26))
		t.add_child(U.titre(c.name, 20, Jeu.couleur(c)))
		droite.add_child(t)
		if ex.is_empty():
			droite.add_child(U.texte("[i]Pas de stand cette année.[/i]" if c == Jeu.joueur else "[i]Rien de neuf à montrer.[/i]", 15))
		for e in ex:
			var m: T.Model = e[0]
			droite.add_child(U.texte(("[b]Prototype[/b] — %s, sortie prévue en %d" % [_la_voiture(c, m), D.START_YEAR + int(Jeu.sortie_prevue(m) / 4)]) if e[1]
					else "%s (%s, %s)" % [_la_voiture(c, m, true), D.BODIES[m.spec.body].name.to_lower(), Fmt.money(m.price)], 15))
	droite.add_child(U.separateur())
	droite.add_child(U.titre("Ce qu'en dit la presse", 19))
	for l in echos_salon():
		droite.add_child(U.texte(l, 15))
	var defile := ScrollContainer.new()
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	defile.custom_minimum_size = Vector2(410, vue.custom_minimum_size.y)
	defile.add_child(droite)
	h.add_child(defile)
	v.add_child(h)
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, vue.custom_minimum_size.x + 470.0)


## 0.10a13 : le bureau évolue avec l'entreprise : les débuts (petite entreprise qui démarre), la prospérité (le dessin
## d'origine), les années 1960 (rénové). Une variante absente des fichiers retombe sur le dessin d'origine.
const BUREAUX := {"debuts": "res://assets/bureau/bureau_debuts.png", "prosperite": "res://assets/bureau/bureau.png",
		"annees_60": "res://assets/bureau/bureau_1960.png", "annees_70": "res://assets/bureau/bureau_1972.png"}
## Zones propres à une variante, si GPT y a déplacé des objets (sinon, celles de ZONES_BUREAU).
const ZONES_VARIANTES := {"res://assets/bureau/bureau_1972.png": [
	["fenetre_usine", Rect2(140, 0, 333, 424), "La fenêtre : l'usine"],
	["trophees", Rect2(538, 38, 256, 420), "La vitrine des trophées : le musée de toutes vos marques"],
	["carte", Rect2(832, 6, 594, 392), "La carte de la ville : le registre de vos établissements"],
	["dossiers", Rect2(1450, 60, 214, 462), "Les dossiers : projets au bureau d'études"],
	["telephone", Rect2(335, 480, 272, 104), "Le téléphone : votre équipe"],
	["journal", Rect2(323, 586, 316, 98), "Le journal : L'Écho de l'Automobile"],
	["comptes", Rect2(638, 520, 458, 98), "Le grand livre : comptes et banque"],
	["calendrier", Rect2(1184, 484, 130, 106), "Le calendrier : les échéances"],
	["cendrier", Rect2(1244, 604, 118, 62), "Le cendrier"],
	["miniature_bleue", Rect2(571, 654, 202, 80), "La miniature bleue : Montclair"],
	["miniature_bordeaux", Rect2(804, 654, 200, 80), "La miniature bordeaux : Adler"],
	["miniature_verte", Rect2(1036, 654, 206, 80), "La miniature verte : votre gamme"],
]}


## L'étape du bureau : les débuts tant que l'entreprise a vendu peu de voitures et vaut peu ; les années 1960 pour
## une marque installée ; la prospérité entre les deux.
static func etape_bureau(c: T.Company, w: T.World) -> String:
	var annee: int = D.START_YEAR + int(w.t / 4)
	var vendues := 0
	for m in c.models:
		vendues += m.sold_total
	if annee >= 1970 and vendues >= 4000:            # 0.16a2
		return "annees_70"
	if annee >= 1960 and vendues >= 4000:
		return "annees_60"
	if vendues < 2500 and c.value() < 5000000.0:
		return "debuts"
	return "prosperite"


func image_bureau() -> String:
	var ch: String = BUREAUX[etape_bureau(Jeu.joueur, Jeu.world)]
	return ch if ResourceLoader.exists(ch) else BUREAUX["prosperite"]


## Le bureau du président (0.10a3) : l'illustration de GPT et ses objets (zones de GPT, outils/batiments/interlocuteurs/
## zones_gpt.json). Chaque objet mène à sa fenêtre ; au survol, il s'éclaire et son nom s'affiche dessous.
const ZONES_BUREAU := [
	["fenetre_usine", Rect2(150, 0, 323, 424), "La fenêtre : l'usine"],
	["trophees", Rect2(548, 35, 221, 423), "La vitrine des trophées : le musée de toutes vos marques"],
	["carte", Rect2(850, 0, 505, 370), "La carte de la ville : le registre de vos établissements"],
	["dossiers", Rect2(1407, 64, 259, 437), "Les dossiers : projets au bureau d'études"],
	["telephone", Rect2(345, 468, 204, 121), "Le téléphone : votre équipe"],
	["journal", Rect2(325, 590, 278, 100), "Le journal : L'Écho de l'Automobile"],
	["comptes", Rect2(652, 509, 441, 115), "Le grand livre : comptes et banque"],
	["calendrier", Rect2(1180, 471, 150, 119), "Le calendrier : les échéances"],
	["cendrier", Rect2(1233, 595, 140, 80), "Le cendrier"],
	["miniature_bleue", Rect2(605, 657, 189, 95), "La miniature bleue : Montclair"],
	["miniature_bordeaux", Rect2(802, 654, 196, 98), "La miniature bordeaux : Adler"],
	["miniature_verte", Rect2(1024, 654, 183, 98), "La miniature verte : votre gamme"],
]


func bureau() -> void:
	if etape != "jeu" or not Jeu.en_cours() or Jeu.joueur == null:
		return
	var c := Jeu.joueur
	var v := U.vbox(8)
	var tete := U.hbox(14)
	tete.add_child(Jeu.pastille(c, 40))
	var tt := U.titre("Le bureau du président", 28, S.BORDEAUX)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(tt)
	tete.add_child(U.label("%s · %s" % [c.name, _date_mois(Jeu.world)], 17, S.ENCRE_DOUCE))
	v.add_child(tete)
	var chemin_bureau := image_bureau()
	var tex: Texture2D = load(chemin_bureau)
	var largeur := minf(size.x - 120.0, 1480.0)
	var hauteur := minf(size.y - 230.0, largeur * tex.get_height() / tex.get_width())
	var f := hauteur / tex.get_height()
	largeur = tex.get_width() * f
	var plan := Control.new()
	plan.custom_minimum_size = Vector2(largeur, hauteur)
	plan.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var fond := TextureRect.new()
	fond.texture = tex
	fond.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	fond.stretch_mode = TextureRect.STRETCH_SCALE
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plan.add_child(fond)
	var legende := U.label("Touchez un objet.", 17, S.ENCRE_DOUCE, 600)
	legende.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var vide := StyleBoxEmpty.new()
	var lumiere := StyleBoxFlat.new()
	lumiere.bg_color = Color(1.0, 0.93, 0.7, 0.13)
	lumiere.border_color = Color("e2c178")
	lumiere.set_border_width_all(3)
	lumiere.set_corner_radius_all(6)
	var etiquettes := []                # 0.16a4 : au doigt, rien ne disait quels objets répondent
	for z in ZONES_VARIANTES.get(chemin_bureau, ZONES_BUREAU):
		var bt := Button.new()
		bt.flat = true
		bt.focus_mode = Control.FOCUS_NONE
		bt.position = z[1].position * f
		bt.size = z[1].size * f
		bt.tooltip_text = z[2]
		bt.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for st in ["normal", "focus", "disabled"]:
			bt.add_theme_stylebox_override(st, vide)
		for st in ["hover", "pressed"]:
			bt.add_theme_stylebox_override(st, lumiere)
		bt.set_meta("objet", z[0])
		var nom: String = z[2]
		bt.mouse_entered.connect(func(): legende.text = nom)
		bt.mouse_exited.connect(func(): legende.text = "Touchez un objet.")
		var et := U.label(nom.get_slice(" :", 0).get_slice(" (", 0), 15, S.PAPIER_CLAIR, 600)
		et.add_theme_stylebox_override("normal", S.boite(Color(0.16, 0.13, 0.11, 0.9), S.OR, 1, 5, 7))
		et.mouse_filter = Control.MOUSE_FILTER_IGNORE
		et.visible = false
		etiquettes.append([bt, et])
		bt.pressed.connect(objet_bureau.bind(z[0]))
		plan.add_child(bt)
	for x in etiquettes:
		plan.add_child(x[1])
	v.add_child(plan)
	var bas := U.hbox(12)
	legende.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bas.add_child(legende)
	var voir := U.bouton("Voir les objets", Callable(), "Entoure et nomme tout ce qu'on peut toucher.", 16)
	voir.toggle_mode = true
	voir.set_meta("voir_objets", true)
	voir.toggled.connect(func(on):
		var occupe: Array[Rect2] = []
		for x in etiquettes:
			x[0].add_theme_stylebox_override("normal", lumiere if on else vide)
			x[1].visible = on
			if not on:
				continue
			x[1].reset_size()
			var ou: Vector2 = x[0].position + Vector2((x[0].size.x - x[1].size.x) / 2.0, (x[0].size.y - x[1].size.y) / 2.0)
			ou = ou.clamp(Vector2.ZERO, plan.size - x[1].size)
			for essai in 8:                      # deux étiquettes ne se recouvrent pas : la seconde descend
				var re := Rect2(ou, x[1].size)
				if not occupe.any(func(z): return z.intersects(re)):
					break
				ou.y = minf(ou.y + x[1].size.y * 0.6, plan.size.y - x[1].size.y)
			x[1].position = ou
			occupe.append(Rect2(ou, x[1].size)))
	bas.add_child(voir)
	v.add_child(bas)
	var b := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	b.custom_minimum_size.x = 200
	b.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(b)
	fenetre(v, largeur + 20.0)


## Ce que fait chaque objet du bureau.
func objet_bureau(objet: String) -> void:
	var w := Jeu.world
	var rival := func(nom: String):
		for r in Jeu.rivaux():
			if r.name == nom and not r.bankrupt:
				return r
		return null
	match objet:
		"fenetre_usine":
			_vers("usine")
		"trophees":
			vitrine()
		"carte":
			registre()
		"dossiers":
			_vers("etudes")
		"telephone":
			_annuaire()
		"journal":
			journal(-1)
		"comptes":
			_vers("finances")
		"calendrier":
			_agenda()
		"cendrier":
			_message("Le cendrier est vide : le banquier ne supporte pas l'odeur du tabac.", true)
		"miniature_bleue", "miniature_bordeaux":
			var r = rival.call("Montclair" if objet == "miniature_bleue" else "Adler")
			if r != null and w.coups_actifs():
				_dossier(r)
			else:
				_vers("catalogue")
		"miniature_verte":
			_vers("catalogue")


# ----------------------------------------------------------------------------- crise financière et faillite (0.10a4)
## Réunion de crise : le banquier dit où l'on en est, chacun propose ce qui peut encore ramener la dette sous la ligne
## de crédit, chiffré et décidé d'un clic. Rien de nouveau dans le moteur : ce sont des ordres qui existent déjà
## (rembourser, revendre de la capacité, fermer une concession, couper la recherche ou la réclame).
func _crise() -> void:
	if etape != "jeu" or not Jeu.en_cours() or Jeu.joueur == null or Jeu.finie():
		return
	var c := Jeu.joueur
	var w := Jeu.world
	var v := U.vbox(10)
	var tete := U.hbox(12)
	var tt := U.titre("Réunion de crise", 30, S.BORDEAUX)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(tt)
	tete.add_child(U.label(_date_mois(w), 17, S.ENCRE_DOUCE))
	v.add_child(tete)
	var corps := U.vbox(12)
	var ch := chiffres_crise()
	var delai: int = c.delai_faillite if w.regles_010() else 4
	var reste := delai - c.over_limit
	var t := "Votre dette ([b]%s[/b]) %s votre ligne de crédit ([b]%s[/b])" % [Fmt.money(c.debt),
			"dépasse de [b]%s[/b]" % Fmt.money(ch["exces"]) if ch["exces"] > 0 else "reste sous", Fmt.money(ch["plafond"])]
	if c.over_limit >= 1:
		t += ". [color=#a33a2a]C'est le %s trimestre de suite au-delà : %s.[/color]" % ["premier" if c.over_limit == 1 else "%de" % c.over_limit,
				"si la dette dépasse encore au prochain bilan, c'est la faillite" if reste <= 1 else "la faillite tombe au %s" % _ordinal(delai)]
	else:
		t += "."
	t += " Au rythme du dernier trimestre (résultat %s), la ligne serait d'environ %s au prochain bilan" % [Fmt.money(ch["resultat"]), Fmt.money(ch["plafond_suivant"])]
	if ch["decouvert"] > 0:
		t += ", et la trésorerie ne suffirait pas : environ [b]%s[/b] de découvert passeraient en dette." % Fmt.money(ch["decouvert"])
	else:
		t += " ; la trésorerie (%s) suffit à payer le trimestre." % Fmt.money(c.cash)
	if ch["manque"] > 0:
		t += " [b]Pour passer sous le plafond au prochain bilan, il faut trouver environ %s.[/b]" % Fmt.money(ch["manque"])
	else:
		t += " [b]À ce rythme, la dette repasse sous le plafond au prochain bilan, et le compteur repart de zéro.[/b]"
	corps.add_child(_parole("banquier", t, 16, 72, 0))
	corps.add_child(U.separateur())
	corps.add_child(U.titre("Ce qui peut encore la sauver", 21))
	var remedes := remedes_crise()
	if remedes.is_empty():
		corps.add_child(U.texte("[i]Plus rien à vendre ni à couper : il faut vendre davantage de voitures (prix, réclame, concessions).[/i]", 16))
	for x in remedes:
		var pc := U.panneau(S.PAPIER_CLAIR, 12)
		var cv := U.vbox(6)
		pc.add_child(cv)
		cv.add_child(_parole(x["qui"], x["texte"], 15, 56, 0))
		var hb := U.hbox(10)
		hb.add_child(U.etire())
		var b := U.bouton_fort(x["bouton"], func():
			var rep_ := Jeu.commande(x["ordre"])
			if rep_.get("ok", false):
				_maj()
				_crise(), S.BARRE, 16)
		hb.add_child(b)
		cv.add_child(hb)
		corps.add_child(pc)
	corps.add_child(_parole("avocat", "« Le tribunal ne regarde que la clôture des comptes : une dette au-delà de la ligne %s trimestre%s de suite, et la maison est liquidée. Une seule clôture sous le plafond remet le compteur à zéro. »" % [
			{1: "un", 2: "deux", 3: "trois", 4: "quatre", 6: "six", 8: "huit"}.get(delai, str(delai)), "s" if delai > 1 else ""], 15, 56, 0))
	v.add_child(_defilant(corps, size.y - 300))
	var bf := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	bf.custom_minimum_size.x = 200
	bf.size_flags_horizontal = Control.SIZE_SHRINK_END
	v.add_child(bf)
	fenetre(v, 900)


## Les chiffres de la crise : dépassement aujourd'hui, ligne et dette prévues au prochain bilan au rythme du dernier
## trimestre, et ce qu'il faut trouver pour passer sous le plafond.
func chiffres_crise() -> Dictionary:
	var c := Jeu.joueur
	var rev: Array = c.revenue_hist
	var dernier_ca: float = float(rev[-1]) if not rev.is_empty() else 0.0
	var plafond := c.credit_line()
	var plafond_suivant := D.CREDIT_BASE + D.CREDIT_REVENUE * (D.psum_last(rev, 3) + dernier_ca)
	var resultat: float = float(c.last.get("profit", 0.0))
	var decouvert := maxf(0.0, -(c.cash + resultat))
	var manque := maxf(0.0, c.debt + decouvert - plafond_suivant)
	return {"plafond": plafond, "exces": c.debt - plafond, "plafond_suivant": plafond_suivant, "resultat": resultat,
			"decouvert": decouvert, "manque": manque}


## Les remèdes chiffrés : {qui, texte, bouton, ordre}.
func remedes_crise() -> Array:
	var c := Jeu.joueur
	var w := Jeu.world
	var out := []
	var ch := chiffres_crise()
	# rembourser avec la trésorerie, en gardant de quoi payer le trimestre s'il est en perte
	var dispo := minf(c.debt, c.cash + minf(ch["resultat"], 0.0))
	var a := floorf(minf(dispo, maxf(ch["manque"], ch["exces"]) if maxf(ch["manque"], ch["exces"]) > 0 else dispo) / 1000.0) * 1000.0
	if a >= 1000.0 and c.debt > 0:
		out.append({"qui": "banquier", "texte": "Rembourser [b]%s[/b] tout de suite avec la trésorerie, en gardant de quoi payer le trimestre%s." % [Fmt.money(a),
				(" (environ %s de perte)" % Fmt.money(-ch["resultat"])) if ch["resultat"] < 0 else ""],
				"bouton": "Rembourser %s" % Fmt.money(a), "ordre": {"cmd": "borrow", "amount": -a}})
	# revendre l'usine qui ne sert pas, à 30 % du neuf
	var util: float = float(c.last.get("util", 1.0))
	var inutiles := int(floor(c.capacity * (1.0 - util) / 10.0)) * 10
	inutiles = mini(inutiles, c.capacity - 50)
	if inutiles >= 20:
		var produit := 0.3 * inutiles * D.CAPEX_UNIT
		out.append({"qui": "directeur_usine", "texte": "L'usine n'a tourné qu'à %d %% : revendre les [b]%d places[/b] qui ne servent pas rapporte [b]%s[/b] tout de suite (30 %% du prix du neuf) et allège les frais fixes. Il faudra racheter du neuf pour repartir." % [int(round(util * 100)), inutiles, Fmt.money(produit)],
				"bouton": "Revendre %d places (+%s)" % [inutiles, Fmt.money(produit)], "ordre": {"cmd": "change_capacity", "delta": -inutiles}})
	# fermer la concession qui perd le plus
	if w.reseau_actif() and c.dealers.size() > 1:
		var pire := ""
		var perte := 0.0
		for k in c.dealers:
			if c.halls.has(k):
				var bl := R.bilan(w, c, k)
				if float(bl["resultat"]) < perte:
					perte = float(bl["resultat"])
					pire = k
		if pire != "":
			out.append({"qui": "concessionnaire", "texte": "La concession de [b]%s[/b] a perdu [b]%s[/b] au dernier trimestre, loyer et personnel compris. La fermer arrête la perte ; ses clients iront ailleurs, peut-être chez nos concurrents." % [D.DISTRICT[pire].name, Fmt.money(-perte)],
					"bouton": "Fermer la concession de %s" % D.DISTRICT[pire].name, "ordre": {"cmd": "dealer_close", "district": pire}})
	if c.rd_budget > 0:
		out.append({"qui": "ingenieur", "texte": "Suspendre le budget de recherche économise [b]%s[/b] par trimestre. Le programme s'arrête où il en est ; un concurrent peut déposer le brevet avant nous. Pour un trimestre ou deux seulement : sans recherche, nos voitures vieillissent et l'on ne remonte plus." % Fmt.money(c.rd_budget),
				"bouton": "Suspendre la recherche (−%s par trim.)" % Fmt.money(c.rd_budget), "ordre": {"cmd": "set_rd_budget", "amount": 0}})
	if c.ad_budget > 0:
		out.append({"qui": "publicitaire" if P.present("publicitaire", w) else "directrice", "texte": "Couper le budget de réclame économise [b]%s[/b] par trimestre ; la notoriété de la marque s'érodera lentement." % Fmt.money(c.ad_budget),
				"bouton": "Couper la réclame (−%s par trim.)" % Fmt.money(c.ad_budget), "ordre": {"cmd": "set_ad_budget", "amount": 0}})
	if E.sauvetage_possible(w, c):
		# règles 0.10 : le prêt de sauvetage, une fois par partie
		var ps: Dictionary = D.REGLES_010["sauvetage"]
		var montant := E.montant_sauvetage(c)
		out.append({"qui": "banquier", "texte": "En dernier recours, la banque peut transformer le dépassement en [b]prêt de sauvetage[/b] : %s sur %d trimestres, à %s %% par trimestre. Le compteur de la faillite repart de zéro, mais la presse en parlera (réputation −%d) et la banque ne le fera qu'une fois." % [
				Fmt.money(montant), int(ps["echeances"]), Fmt.fr(100.0 * float(ps["taux"]), 1), int(ps["reputation"])],
				"bouton": "Prêt de sauvetage (%s)" % Fmt.money(montant), "ordre": {"cmd": "rescue_loan"}})
	return out


## Ce que change la difficulté : le coût de revient, et (règles 0.10) le délai avant la faillite.
static func _desc_difficulte(k: String) -> String:
	var dd: Dictionary = D.DIFFICULTES.get(k, {})
	var t: String = dd.get("desc", "")
	if dd.has("delai_faillite"):
		var n := int(dd["delai_faillite"])
		t += " Faillite après %d trimestre%s de suite au-delà de la ligne de crédit." % [n, "s" if n > 1 else ""]
	return t


## « deuxième », « quatrième », « huitième »…
static func _ordinal(n: int) -> String:
	return {1: "premier", 2: "deuxième", 3: "troisième", 4: "quatrième", 5: "cinquième", 6: "sixième", 7: "septième", 8: "huitième"}.get(n, "%de" % n)


## La faillite (0.10a4) : la une de L'Écho de l'Automobile, le bilan de carrière, et de quoi reprendre au dernier état
## encore jouable (les automatiques de la partie : la sauvegarde de fin ne les écrase jamais).
func _faillite() -> void:
	var c := Jeu.joueur
	var w := Jeu.world
	var rival := _meilleur_rival()
	var v := U.vbox(10)
	var tete := U.titre(D.OFFRES["essai"]["journal"].to_upper(), 34, Color("1f1a16"))
	tete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tete)
	var sous := U.label("Édition spéciale — %s" % Jeu.dernier_rapport.get("date", w.date()), 15, S.ENCRE_DOUCE)
	sous.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sous)
	v.add_child(_filet(3))
	var gros := U.titre("%s DÉPOSE LE BILAN" % c.name.to_upper(), 40, S.BORDEAUX)
	gros.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gros.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	v.add_child(gros)
	var vendues := 0
	var meilleur = null
	for m in c.models:
		vendues += m.sold_total
		if meilleur == null or m.sold_total > meilleur.sold_total:
			meilleur = m
	var ans := w.t / 4.0
	var duree := ("%d trimestres" % w.t) if w.t < 4 else (("%s ans" % Fmt.fr(ans, 0 if is_equal_approx(ans, floorf(ans)) else 1)) if ans >= 2.0 else "un peu plus d'un an")
	var chapeau := "Après %s d'activité et %s voitures vendues, le constructeur nordiste ferme ses portes." % [duree, Fmt.entier(vendues)]
	if rival != null:
		chapeau += " %s envisagerait la reprise du site industriel." % rival.name
	var ch := U.texte("[center][i]%s[/i][/center]" % chapeau, 18)
	v.add_child(ch)
	var milieu := U.hbox(24)
	if meilleur != null:
		var cadre := PanelContainer.new()
		cadre.add_theme_stylebox_override("panel", S.boite(Color("e9e1cd"), Color("3a332c"), 1, 0, 6))
		var img := _photo_presse(c, meilleur.spec.body, meilleur, Vector2(420, 250))
		if _mat_photo == null:
			var sh := Shader.new()
			sh.code = SHADER_PHOTO
			_mat_photo = ShaderMaterial.new()
			_mat_photo.shader = sh
		img.material = _mat_photo
		cadre.add_child(img)
		var colp := U.vbox(4)
		colp.add_child(cadre)
		colp.add_child(U.texte("[i]La %s, le modèle le plus vendu de la marque.[/i]" % meilleur.name, 14))
		milieu.add_child(colp)
	var bilan := U.vbox(3)
	bilan.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	bilan.add_child(U.titre("Le bilan d'une carrière", 21))
	var hist: Array = Jeu.historique.get(c.name, [])
	var plus_haut := 0.0
	for x in hist:
		plus_haut = maxf(plus_haut, float(x))
	var brevets := 0
	for k in w.patents:
		if w.patents[k].get("holder") == c:
			brevets += 1
	bilan.add_child(U.ligne("Années d'activité", duree))
	bilan.add_child(U.ligne("Voitures vendues", Fmt.entier(vendues)))
	if meilleur != null:
		bilan.add_child(U.ligne("Modèle le plus vendu", "%s (%s)" % [meilleur.name, Fmt.entier(meilleur.sold_total)]))
	bilan.add_child(U.ligne("Modèles lancés", str(c.models.size())))
	if plus_haut > 0:
		bilan.add_child(U.ligne("Valeur la plus haute", Fmt.money(plus_haut)))
	bilan.add_child(U.ligne("Brevets déposés", str(brevets)))
	var delai_f: int = c.delai_faillite if w.regles_010() else 4
	bilan.add_child(U.texte("[color=#a33a2a]Cause : une dette de %s, au-delà de la ligne de crédit (%s) %s trimestre%s de suite.[/color]" % [Fmt.money(c.debt), Fmt.money(c.credit_line()),
			{1: "un", 2: "deux", 3: "trois", 4: "quatre", 6: "six", 8: "huit"}.get(delai_f, str(delai_f)), "s" if delai_f > 1 else ""], 15))
	milieu.add_child(bilan)
	v.add_child(milieu)
	v.add_child(_filet(1))
	# reprendre : le dernier trimestre encore jouable, un an plus tôt, le début de la décennie
	var h := HFlowContainer.new()
	h.add_theme_constant_override("h_separation", 10)
	h.add_theme_constant_override("v_separation", 8)
	var autos := Jeu.automatiques(Jeu.dossier_partie()).filter(func(f): return f.get_file().begins_with("trimestre_"))
	if Jeu.fer:
		autos = []                     # 0.10a15 : carrière de fer, pas de retour en arrière
		v.add_child(U.texte("[center][i]Carrière de fer : pas de retour en arrière. La marque entre au musée telle qu'elle a fini.[/i][/center]", 16))
	if not autos.is_empty():
		var dernier: String = autos[0]
		h.add_child(U.bouton_fort("Reprendre au trimestre précédent", func(): _charger_fichier(dernier), S.BORDEAUX, 17))
		if autos.size() >= 2:
			var ancien: String = autos[-1]
			h.add_child(U.bouton("Reprendre un an plus tôt", func(): _charger_fichier(ancien), "", 17))
	var decennie := Jeu.dossier_partie() + "/decennie_%d.json" % D.START_YEAR
	if FileAccess.file_exists(decennie) and not Jeu.fer:
		h.add_child(U.bouton("Reprendre en %s" % String(Jeu.fiche_de(decennie).get("date", str(D.START_YEAR))), func(): _charger_fichier(decennie),
				"Le début de la partie : la première sauvegarde automatique de la décennie.", 17))
	h.add_child(U.bouton("Voir la ville", fermer_fenetres, "", 17))
	h.add_child(U.bouton("La ville au fil des ans", film_ville, "Les îlots sortent de terre dans l'ordre où ils ont été bâtis.", 17))
	h.add_child(U.bouton_fort("Nouvelle partie", _fonder, S.VERT, 17))
	v.add_child(h)
	fenetre(v, 980)


# ----------------------------------------------------------------------------- registre des établissements (0.10a5)
## Tout ce que la marque possède en ville, et les adresses de ceux qu'on y rencontre : chaque ligne se montre sur la
## carte ou s'ouvre. (Car Tycoon : avec la croissance, on ne retrouvait plus ses propriétés.)
func registre() -> void:
	if etape != "jeu" or not Jeu.en_cours() or Jeu.joueur == null:
		return
	var c := Jeu.joueur
	var w := Jeu.world
	var v := U.vbox(10)
	v.add_child(U.titre("Registre des établissements", 30, S.BORDEAUX))
	var corps := U.vbox(8)
	var ligne := func(titre: String, detail: String, boutons: Array) -> void:
		var pc := U.panneau(S.PAPIER_CLAIR, 10)
		var h := U.hbox(12)
		pc.add_child(h)
		var g := U.vbox(2)
		g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		g.add_child(U.label(titre, 17, S.ENCRE, 700))
		if detail != "":
			g.add_child(U.texte(detail, 14))
		h.add_child(g)
		for b in boutons:
			h.add_child(U.bouton(b[0], b[1], "", 15))
		corps.add_child(pc)
	corps.add_child(U.titre("L'usine", 20))
	var util: float = float(c.last.get("util", 0.0))
	var detail_u := "%d voitures par trimestre, %d %% occupée au dernier trimestre" % [c.capacity, int(round(util * 100))]
	if c.pending_capacity > 0:
		detail_u += " ; agrandissement en chantier : +%d au prochain trimestre" % c.pending_capacity
	ligne.call("Usine %s" % c.name, detail_u + ".", [["Voir en ville", _voir_usine], ["Entrer", _vers.bind("usine")]])
	corps.add_child(U.titre("Les concessions (%d)" % (c.dealers.size() + c.annexes.size()), 20))
	if c.dealers.is_empty():
		corps.add_child(U.texte("[i]Aucune concession.[/i]", 15))
	for k in c.dealers:
		var lot: String = String(c.lots.get(k, ""))
		var d := ""
		if w.reseau_actif() and c.halls.has(k):
			var bl := R.bilan(w, c, k)
			d = "%d voitures vendues au dernier trimestre, résultat %s%s" % [int(round(float(bl["total"]))), ("+" if float(bl["resultat"]) >= 0 else ""), Fmt.money(float(bl["resultat"]))]
			d += " ; hall de %d places%s" % [int(c.halls[k].get("places", 0)), ", atelier" if c.halls[k].get("atelier", false) else ""]
			d += "."
		var bs := []
		if lot != "":
			bs.append(["Voir en ville", func(): fermer_fenetres(); montrer_en_ville("lot:" + lot)])
		if w.reseau_actif() and c.halls.has(k):
			bs.append(["Gérer…", _concession.bind(k)])
		ligne.call("Concession — %s" % D.DISTRICT[k].name, d, bs)
	for a in c.annexes:
		var lot_a: String = String(a["lot"])
		ligne.call("Annexe — %s" % D.DISTRICT[a["q"]].name, "Une concession de plus dans le quartier.", [["Voir en ville", func(): fermer_fenetres(); montrer_en_ville("lot:" + lot_a)]])
	corps.add_child(U.titre("En ville", 20))
	for id in P.LIEUX:
		if _lieu(id) != null:
			ligne.call("%s — %s" % [P.LIEUX[id], P.nom(id)], P.fonction(id), [["Voir en ville", voir_lieu.bind(id)], ["Entrer", interlocuteur.bind(id)]])
	v.add_child(_defilant(corps, size.y - 260))
	var bas := U.hbox(10)
	bas.add_child(U.bouton("Fenêtre Concessions", _vers.bind("reseau"), "", 16))
	bas.add_child(U.etire())
	var bf := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 17)
	bf.custom_minimum_size.x = 200
	bas.add_child(bf)
	v.add_child(bas)
	fenetre(v, 900)


func _voir_usine() -> void:
	_vers("ville")
	var carte = ecrans["ville"].carte
	for a in carte.ville.parcelles:
		if a.get("usage", "") == "usine_joueur":
			carte.viser(carte.ville.centre_parcelle(a), 0.4)
			ecrans["ville"].selection = "usine_joueur"
			ecrans["ville"].rafraichir()
			return


# ----------------------------------------------------------------------------- musée automobile (0.10a8)
## Toutes les marques du joueur, partie après partie (jeu/profil.gd) : les records, puis chaque marque avec sa couleur,
## son histoire, ses voitures (à sa couleur) et ses unes mémorables.
var _mat_musee := {}


func musee() -> void:
	if Jeu.en_cours() and Jeu.fondee():
		Jeu.Profil.noter(Jeu)                  # la partie en cours, à jour
	var depuis_titre := etape == "titre"
	var v := U.vbox(10)
	var tete := U.hbox(12)
	var tt := U.titre("Musée automobile", 32, S.BORDEAUX)
	tt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(tt)
	tete.add_child(U.label("Toutes vos marques, partie après partie", 16, S.ENCRE_DOUCE))
	v.add_child(tete)
	var corps := U.vbox(12)
	var parties: Array = Jeu.Profil.parties()
	if parties.is_empty():
		corps.add_child(U.texte("[i]Le musée attend votre première marque : il se remplit à chaque trimestre joué.[/i]", 17))
	else:
		var rec := GridContainer.new()
		rec.columns = 2
		rec.add_theme_constant_override("h_separation", 40)
		for r in Jeu.Profil.records():
			var val := ""
			match r[0]:
				"La marque la mieux valorisée":
					val = Fmt.money(float(r[1]))
				"La plus longue histoire":
					val = "%s ans" % Fmt.fr(int(r[1]) / 4.0, 1)
				_:
					val = "%s voitures" % Fmt.entier(int(r[1]))
			var g := U.vbox(0)
			g.add_child(U.label(r[0], 14, S.ENCRE_DOUCE))
			g.add_child(U.label("%s — %s" % [val, r[2]], 18, S.ENCRE, 700))
			rec.add_child(g)
		corps.add_child(U.titre("Les records", 21))
		corps.add_child(rec)
		corps.add_child(U.separateur())
	for e in parties:
		corps.add_child(_vitrine_marque(e))
	v.add_child(_defilant(corps, size.y - 230))
	var bas := U.hbox(10)
	if Jeu.en_cours() and Jeu.fondee() and etape == "jeu" and P.present("pilote", Jeu.world):
		bas.add_child(U.bouton("Le circuit d'essai", interlocuteur.bind("pilote"), "Pierre Lambert, pilote d'essai : rallyes et mise au point.", 16))
	bas.add_child(U.etire())
	var bf := U.bouton_fort("Fermer", _ecran_titre if depuis_titre else fermer_fenetres, S.VERT, 17)
	bf.custom_minimum_size.x = 200
	bas.add_child(bf)
	v.add_child(bas)
	fenetre(v, 1000)


## Une marque au musée : sa pastille, son histoire, ses voitures et ses unes.
func _vitrine_marque(e: Dictionary) -> Control:
	var pc := U.panneau(S.PAPIER_CLAIR, 12)
	var v := U.vbox(8)
	pc.add_child(v)
	var h := U.hbox(12)
	var coul := Color(String(e.get("couleur", "2f5d46")))
	var nom := String(e.get("nom", "?"))
	h.add_child(U.pastille(coul, nom.left(1).to_upper(), 40))
	var t := U.vbox(0)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.add_child(U.titre(nom, 24, coul.darkened(0.2) if coul.get_luminance() > 0.6 else coul))
	var statut: String = {"faillite": "faillite au %s", "finie": "partie finie au %s", "en cours": "en cours, au %s"}.get(String(e.get("statut", "")), "%s") % String(e.get("date", "?"))
	t.add_child(U.label("Fondée en %d · %s" % [D.START_YEAR, statut], 15, S.NEGATIF if e.get("statut") == "faillite" else S.ENCRE_DOUCE))
	h.add_child(t)
	var chiffres := U.vbox(0)
	chiffres.add_child(U.label("Valeur la plus haute : %s" % Fmt.money(float(e.get("valeur_max", 0.0))), 15))
	chiffres.add_child(U.label("%s voitures vendues" % Fmt.entier(int(e.get("vendues", 0))), 15))
	h.add_child(chiffres)
	v.add_child(h)
	var mods: Array = e.get("modeles", [])
	if not mods.is_empty():
		var flux := HFlowContainer.new()
		flux.add_theme_constant_override("h_separation", 12)
		flux.add_theme_constant_override("v_separation", 8)
		var tries := mods.duplicate()
		tries.sort_custom(func(a, b): return int(a.get("vendues", 0)) > int(b.get("vendues", 0)))
		for m in tries.slice(0, 8):
			var c := U.vbox(0)
			var chemin := "res://assets/voitures_marque/%s%s_%s.png" % [Jeu.serie_ligne(String(m.get("ligne", "a"))), String(m.get("style", "")),
					String(m.get("corps", "berline"))]
			if ResourceLoader.exists(chemin):
				var img := U.image(chemin, Vector2(130, 92))
				var at := AtlasTexture.new()
				at.atlas = img.texture
				at.region = Rect2(34, 26, 320, 288)
				img.texture = at
				img.material = _materiau_musee(String(e.get("peinture", "1f4f36")))
				c.add_child(img)
			var l := U.label("%s\n%d · %s ex." % [String(m.get("nom", "")), int(m.get("annee", D.START_YEAR)), Fmt.entier(int(m.get("vendues", 0)))], 13, S.ENCRE)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.custom_minimum_size.x = 130
			c.add_child(l)
			for et in m.get("etiquettes", []):
				var le := U.label(String(et), 12, S.NEGATIF if String(et) == "Échec commercial" else Color("8a6a1f"), 700)
				le.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				le.custom_minimum_size.x = 130
				le.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
				c.add_child(le)
			flux.add_child(c)
		v.add_child(flux)
	var unes: Array = e.get("unes", [])
	if not unes.is_empty():
		var lignes := []
		for u in unes.slice(maxi(0, unes.size() - 3)):
			lignes.append("%s — « %s »" % [String(u.get("date", "")), String(u.get("titre", ""))])
		v.add_child(U.texte("[i]À la une : %s[/i]" % " ; ".join(lignes), 14))
	return pc


## Repeint les rendus verts à la couleur d'une ancienne marque (même réglage que Jeu.materiau_peinture).
func _materiau_musee(hex: String) -> Material:
	if not _mat_musee.has(hex):
		var m := ShaderMaterial.new()
		m.shader = load("res://jeu/peinture.gdshader")
		m.set_shader_parameter("teinte_source", 0.4132)
		m.set_shader_parameter("valeur_source", 0.31)
		var p := Color(hex)
		m.set_shader_parameter("cible", Vector3(p.r, p.g, p.b))
		_mat_musee[hex] = m
	return _mat_musee[hex]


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
	if c.bankrupt:
		_faillite()
		return
	var r := _meilleur_rival()
	var v := U.vbox(12)
	var corps := U.vbox(10)
	var gagne := not c.bankrupt and (r == null or c.value() > r.value())
	var autres := []
	for x in Jeu.rivaux():
		autres.append("%s vaut [b]%s[/b]" % [x.name, "zéro (faillite)" if x.bankrupt else Fmt.money(x.value())])
	var phrase_rivaux := " ; ".join(autres)
	if c.bankrupt:
		v.add_child(U.titre("Faillite au %s" % Jeu.dernier_rapport.get("date", Jeu.world.date()), 32, S.BORDEAUX))
		var delai_fin: int = c.delai_faillite if Jeu.world.regles_010() else 4
		v.add_child(U.texte(("Votre dette est restée " + {1: "un", 2: "deux", 3: "trois", 4: "quatre", 6: "six", 8: "huit"}.get(delai_fin, str(delai_fin)) + (" trimestres" if delai_fin > 1 else " trimestre") + " de suite au-delà de votre ligne de crédit : les banques ont fermé les comptes de [b]%s[/b]. " +
				"%s.\n\nLa prochaine fois, surveillez le conseiller et la ligne de crédit (Finances), et réduisez les frais fixes avant que la trésorerie ne s'épuise.")
				% [c.name, phrase_rivaux], 18))
	else:
		v.add_child(U.titre("Fin %d : le bilan" % Jeu.annee_fin(), 32, S.BORDEAUX))
		if Jeu.defi != "":
			var df: Array = Defis.un(Jeu.defi)
			var md: Array = Defis.mesure(Jeu)
			corps.add_child(U.titre("Défi réussi : %s" % df[1] if Jeu.defi_fait != "" else "Défi manqué : %s" % df[1], 26, S.POSITIF if Jeu.defi_fait != "" else S.NEGATIF))
			corps.add_child(U.texte("%s %s" % [df[3], ("C'est fait, au %s." % Jeu.defi_fait) if Jeu.defi_fait != "" else ("Vous en étiez à %s sur %s." % [Fmt.entier(int(md[0])), Fmt.entier(int(md[1]))] if int(md[1]) > 1 else "Un concurrent finit devant vous.")], 18))
		var mes_titres: Array = Carriere.titres(Jeu)
		var suite := "Vous finissez en tête : bravo." if gagne else "%s reste le premier constructeur de la ville." % (r.name if r else "")
		if mes_titres.size() > (1 if gagne else 0):
			suite += " Vous repartez avec [b]%d titre%s[/b] sur %d au palmarès." % [mes_titres.size(), "s" if mes_titres.size() > 1 else "", Carriere.PALMARES.size()]
		elif not gagne:
			suite += " Aucun titre au palmarès cette fois-ci : il y en a six, et un seul récompense la valeur."
		corps.add_child(U.texte("[b]%s[/b] vaut [b]%s[/b] ; %s.\n%s" % [c.name, Fmt.money(c.value()), phrase_rivaux, suite], 19))
		corps.add_child(U.titre("Le palmarès de %d" % Jeu.annee_fin(), 22, S.BORDEAUX))
		corps.add_child(tableau_palmares())
	var G = load("res://jeu/graphique.gd")
	var gr: Control = G.new()
	gr.custom_minimum_size = Vector2(700, 240)
	gr.series = [[c.name, Jeu.historique.get(c.name, []), Jeu.couleur(c)]]
	for x in Jeu.rivaux():
		gr.series.append([x.name, Jeu.historique.get(x.name, []), Jeu.couleur(x)])
	gr.titre = "Valeur de l'entreprise"
	gr.aligner_fin = true                 # Bellandi arrive en 1958 : sa courbe commence en 1958, pas en 1950
	corps.add_child(gr)
	var vendues := 0
	for m in c.models:
		vendues += m.sold_total
	corps.add_child(U.ligne("Voitures vendues" + ("" if c.bankrupt else " en %d ans" % (Jeu.annee_fin() - D.START_YEAR + 1)), Fmt.entier(vendues)))
	# 0.10a24 : une fin de partie se mesure aussi au chemin parcouru, pas seulement au rang
	var nbd: Array = Carriere.nombre(Jeu)
	var franchies: Array = Carriere.ETAPES.filter(func(x): return Carriere.acquis(Jeu, x[0])).map(func(x): return x[1])
	corps.add_child(U.ligne("Étapes de carrière", "%d sur %d" % [nbd[0], Carriere.ETAPES.size()]))
	if not franchies.is_empty():
		var rangee := U.hbox(4)
		for x in Carriere.ETAPES:
			if Carriere.acquis(Jeu, x[0]):
				rangee.add_child(objet_vitrine(x[0], true, 66))
		corps.add_child(rangee)
		corps.add_child(U.texte("[color=#6b5d4f]%s.[/color]" % ", ".join(franchies), 16))
	corps.add_child(U.ligne("Ambitions atteintes", "%d sur %d" % [nbd[1], Carriere.AMBITIONS.size()]))
	corps.add_child(U.ligne("Modèles lancés", str(c.models.size())))
	v.add_child(_defilant(corps, size.y - 330.0))
	var h := U.hbox(10)
	h.add_child(U.bouton("Voir la partie", fermer_fenetres))
	h.add_child(U.bouton("La ville au fil des ans", film_ville, "Les îlots sortent de terre dans l'ordre où ils ont été bâtis.", 17))
	h.add_child(U.bouton_fort("Nouvelle partie", _fonder, S.BORDEAUX))
	v.add_child(h)
	fenetre(v, 980)


# ----------------------------------------------------------------------------- L'Écho de l'Automobile (0.10)
## Photographie de presse : la voiture en noir et blanc légèrement sépia, un peu de grain.
const SHADER_PHOTO := """
shader_type canvas_item;
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.30, 0.59, 0.11));
	g = mix(0.5, g, 0.92);
	float grain = fract(sin(dot(UV * 900.0, vec2(12.9898, 78.233))) * 43758.5453) * 0.05 - 0.025;
	COLOR = vec4(vec3(g + grain) * vec3(1.06, 0.99, 0.86), c.a);
}
"""
var _mat_photo: ShaderMaterial


## Ouvre le numéro i des archives (le dernier par défaut).
func journal(i: int = -1) -> void:
	var nums: Array = Jeu.journaux
	if nums.is_empty():
		_message("Le premier numéro de %s paraîtra à la fin du trimestre." % D.OFFRES["essai"]["journal"], true)
		return
	if i < 0 or i >= nums.size():
		i = nums.size() - 1
	var j: Dictionary = nums[i]
	fermer_fenetres()
	var feuille := PanelContainer.new()
	feuille.add_theme_stylebox_override("panel", S.boite(Color("f4eddc"), Color("3a332c"), 2, 2, 22))
	var v := U.vbox(8)
	feuille.add_child(v)
	# manchette
	var tete := U.titre(D.OFFRES["essai"]["journal"].to_upper(), 46, Color("1f1a16"))
	tete.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tete)
	var ligne := U.hbox(10)
	ligne.add_child(U.label("N° %d" % int(j.get("n", 1)), 15, S.ENCRE_DOUCE, 600))
	ligne.add_child(U.etire())
	ligne.add_child(U.label("Le journal des automobilistes du Nord — %s — 20 F" % j.get("date", ""), 15, S.ENCRE_DOUCE, 600))
	ligne.add_child(U.etire())
	ligne.add_child(U.label("Trimestriel", 15, S.ENCRE_DOUCE, 600))
	v.add_child(ligne)
	v.add_child(_filet(3))
	# gros titre
	var gt := U.titre(String(j.get("titre", "")), 40, Color("1f1a16"))
	gt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	gt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	gt.custom_minimum_size.x = 980
	v.add_child(gt)
	var ch := U.texte("[center][i]%s[/i][/center]" % String(j.get("chapeau", "")), 19, 980)
	v.add_child(ch)
	v.add_child(_filet(1))
	# photo et brèves
	var milieu := U.hbox(22)
	var colp := U.vbox(4)
	var ph: Dictionary = j.get("photo", {})
	var cph = _entreprise(String(ph.get("entreprise", "")))
	if cph != null:
		var cadre := PanelContainer.new()
		cadre.add_theme_stylebox_override("panel", S.boite(Color("e9e1cd"), Color("3a332c"), 1, 0, 6))
		var img := _photo_presse(cph, String(ph.get("carrosserie", "berline")), _modele(cph, String(ph.get("modele", ""))), Vector2(500, 290))
		if _mat_photo == null:
			var sh := Shader.new()
			sh.code = SHADER_PHOTO
			_mat_photo = ShaderMaterial.new()
			_mat_photo.shader = sh
		img.material = _mat_photo
		cadre.add_child(img)
		colp.add_child(cadre)
		colp.add_child(U.texte("[i]%s[/i]" % (String(j.get("legende", "")) if String(j.get("legende", "")) != "" else "La %s %s." % [cph.name, String(ph.get("modele", ""))]), 14, 500))
	milieu.add_child(colp)
	var colb := U.vbox(10)
	colb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for b in j.get("breves", []):
		var bt := U.titre(String(b.get("titre", "")), 19, Color("1f1a16"))
		bt.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		bt.custom_minimum_size.x = 440
		colb.add_child(bt)
		colb.add_child(U.texte(String(b.get("texte", "")), 15, 440))
		colb.add_child(_filet(1))
	milieu.add_child(colb)
	v.add_child(milieu)
	v.add_child(_filet(2))
	# réclame et classement
	var bas := U.hbox(22)
	var rc: Dictionary = j.get("reclame", {})
	var crc = _entreprise(String(rc.get("entreprise", "")))
	if crc != null:
		var pub := PanelContainer.new()
		pub.add_theme_stylebox_override("panel", S.boite(Color("fbf6ea"), Jeu.couleur(crc), 3, 0, 10))
		var hp := U.hbox(12)
		pub.add_child(hp)
		hp.add_child(Jeu.image_voiture(crc, String(rc.get("carrosserie", "berline")), Vector2(220, 120), _modele(crc, String(rc.get("modele", "")))))
		var vp := U.vbox(2)
		var nom_pub := String(rc.get("modele", ""))
		vp.add_child(U.titre((nom_pub if nom_pub.begins_with(crc.name) else "%s %s" % [crc.name, nom_pub]).to_upper(), 22, Jeu.couleur(crc)))
		vp.add_child(U.texte("[i]%s[/i]" % String(rc.get("slogan", "")), 16, 260))
		vp.add_child(U.label("à partir de %s" % Fmt.money(float(rc.get("prix", 0.0))), 18, S.ENCRE, 700))
		vp.add_child(U.label("Chez votre concessionnaire %s" % crc.name, 13, S.ENCRE_DOUCE, 500))
		hp.add_child(vp)
		pub.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bas.add_child(pub)
	var cl := U.vbox(3)
	cl.add_child(U.titre("Les ventes du trimestre", 18, Color("1f1a16")))
	var total: int = maxi(1, int(j.get("total", 0)))
	var rang := 0
	for x in j.get("ventes", []):
		rang += 1
		var hx := U.hbox(8)
		hx.add_child(U.label("%d." % rang, 15, S.ENCRE_DOUCE, 600))
		var nm := U.label(String(x[0]), 16, S.ENCRE, 700 if String(x[0]) == Jeu.joueur.name else 500)
		nm.custom_minimum_size.x = 120
		hx.add_child(nm)
		hx.add_child(U.label("faillite" if x[2] else "%d voitures · %d %%" % [int(x[1]), int(round(100.0 * int(x[1]) / total))], 15))
		cl.add_child(hx)
	cl.custom_minimum_size.x = 330
	bas.add_child(cl)
	v.add_child(bas)
	# navigation dans les archives
	var nav := U.hbox(12)
	var prec := U.bouton("‹ Numéro précédent", journal.bind(i - 1), "", 16)
	prec.disabled = i <= 0
	nav.add_child(prec)
	var suiv := U.bouton("Numéro suivant ›", journal.bind(i + 1), "", 16)
	suiv.disabled = i >= nums.size() - 1
	nav.add_child(suiv)
	nav.add_child(U.etire())
	var f := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 18)
	f.custom_minimum_size.x = 180
	nav.add_child(f)
	var tout := U.vbox(10)
	tout.add_child(_defilant(feuille, size.y - 200))
	tout.add_child(nav)
	fenetre(tout, 1060)


## La voiture en grand pour la une : une vue de trois quarts de la planche 3D (16 directions), recadrée serrée.
func _photo_presse(c, body: String, m, taille: Vector2) -> TextureRect:
	var chemin: String = Jeu.sprite_marque(c, body, m)
	var nom := chemin.get_file().get_basename()
	var gv := Jeu.grande_vue(nom, 5)                   # trois quarts avant
	if gv.is_empty():
		return Jeu.image_voiture(c, body, taille, m)
	var cadre: Rect2 = gv["case"]
	var at := AtlasTexture.new()
	at.atlas = gv["tex"]
	var mx := cadre.size.x * 0.19
	var my := cadre.size.x * 0.27
	at.region = Rect2(cadre.position.x + mx, cadre.position.y + my, cadre.size.x - 2 * mx, cadre.size.y - 2 * my)
	# 0.10a2 : cadre mesuré sur la planche (outils/vehicules3d/cadres_presse.py), ailerons et pavillons compris
	var cadres: Dictionary = preload("res://jeu/cadres_presse.gd").CADRES
	if cadres.has(nom):
		at.region = cadres[nom]
	var tr := TextureRect.new()
	tr.texture = at
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.custom_minimum_size = taille
	if c != Jeu.joueur:
		var mat: Material = Jeu.materiau_marque(c, chemin)        # règles 0.10 : Bellandi en rouge
		if mat != null:
			tr.material = mat
	return tr


func _filet(ep: int) -> Control:
	var r := ColorRect.new()
	r.color = Color("3a332c")
	r.custom_minimum_size = Vector2(0, ep)
	return r


func _entreprise(nom: String):
	if Jeu.world == null:
		return null
	for c in Jeu.world.companies:
		if c != null and c.name == nom:
			return c
	return null


func _modele(c, nom: String):
	for m in c.models:
		if m.name == nom:
			return m
	return null


# ----------------------------------------------------------------------------- « Contempler » (0.10)
## La ville seule : barres, colonne, nouvelles et légende disparaissent ; le temps continue. Un bouton discret,
## Échap ou « retour » ramènent l'interface.
func contempler(oui: bool, force := false) -> void:
	if oui and not force and (etape != "jeu" or calque_fenetres.get_child_count() > 0):
		return
	if not oui and _film != null and _film.is_valid():
		_film.kill()
		_film_fini(false)
	contemplation = oui
	barre.visible = not oui
	barre_bas.visible = not oui
	if oui:
		bandeau_guide.visible = false
	var v = ecrans.get("ville")
	if v != null:
		for n in [v.nouvelles, v.legende]:
			if n != null:
				n.visible = not oui
		if oui and v.fiche != null:
			v.fiche.visible = false
	if _sortie_contemplation == null:
		_sortie_contemplation = U.bouton("✕  Revenir", contempler.bind(false), "Retrouver l'interface (Échap).", 15)
		_sortie_contemplation.modulate = Color(1, 1, 1, 0.75)
		_sortie_contemplation.set_anchors_preset(Control.PRESET_TOP_RIGHT)
		_sortie_contemplation.position = Vector2(-150, 14)
		var c := CanvasLayer.new()
		c.layer = 90
		add_child(c)
		c.add_child(_sortie_contemplation)
	_sortie_contemplation.visible = oui
	_maj_cote()
	_maj_lectures()


# ----------------------------------------------------------------------------- le film de la ville (0.10a6)
## La ville depuis 1950, en une demi-minute au plus : les îlots sortent de terre dans l'ordre où ils ont été bâtis
## (jeu/croissance.gd rejoue sa propre histoire), l'année en grand. Interface masquée ; « Revenir » l'arrête.
var _film: Tween
var _film_annee: Label
var _film_vitesse := 0


func film_ville() -> void:
	if not Jeu.en_cours() or not Jeu.fondee() or not ecrans.has("ville"):
		return
	var carte = ecrans["ville"].carte
	var cr = carte._croissance
	if cr == null:
		return
	fermer_fenetres()
	if fenetre_ouverte != "":
		aller("ville")
	_film_vitesse = vitesse
	vitesse = 0
	contempler(true, true)
	var r: Rect2 = carte.ville.emprise_ville().grow(820.0)          # un îlot et un peu plus autour de la ville
	var z := clampf(minf(carte.size.x / r.size.x, carte.size.y / r.size.y), 0.06, 0.35)
	carte.viser(r.get_center(), z)
	if _film_annee == null:
		_film_annee = U.titre("", 72, S.PAPIER_CLAIR)
		_film_annee.add_theme_color_override("font_outline_color", Color(0.12, 0.1, 0.08, 0.85))
		_film_annee.add_theme_constant_override("outline_size", 14)
		_film_annee.position = Vector2(48, 24)
		_sortie_contemplation.get_parent().add_child(_film_annee)
	_film_annee.visible = true
	var fin_tau: float = float(Jeu.world.t) + float(mois) / 3.0
	cr.tau_force = 0.0
	_film_annee.text = str(D.START_YEAR)
	_film = create_tween()
	_film.tween_method(func(x: float):
		cr.tau_force = x
		_film_annee.text = str(D.START_YEAR + int(x / 4.0)), 0.0, fin_tau, clampf(fin_tau * 0.7, 8.0, 30.0))
	_film.tween_interval(1.5)
	_film.tween_callback(_film_fini.bind(true))


func _film_fini(rendre := true) -> void:
	if ecrans.has("ville") and ecrans["ville"].carte._croissance != null:
		ecrans["ville"].carte._croissance.tau_force = -1.0
	if _film_annee != null:
		_film_annee.visible = false
	vitesse = _film_vitesse
	if rendre:
		contempler(false)
	if etape == "fin":
		_fin()                         # le bilan de la partie revient


# ----------------------------------------------------------------------------- sauvegardes (0.10)
## La ville en petit, pour la fiche des sauvegardes : prise quand aucune fenêtre ne la cache.
func _prendre_vignette() -> void:
	if etape != "jeu" or calque_fenetres.get_child_count() > 0 or fenetre_ouverte != "" or DisplayServer.get_name() == "headless":
		return
	# 0.10a18 : sur tablette, relire l'image de l'écran fige la carte graphique un instant : une vignette par an suffit
	# (les sauvegardes d'un trimestre à l'autre gardent celle de l'année)
	if OS.has_feature("mobile") and Jeu.vignette != null and Jeu.world.t % 4 != 3:
		return
	var img := get_viewport().get_texture().get_image()
	if img == null or img.is_empty():
		return
	img.resize(384, int(384.0 * img.get_height() / img.get_width()), Image.INTERPOLATE_BILINEAR)
	Jeu.vignette = img


## Gestionnaire de sauvegardes : trois emplacements, puis les automatiques de la partie en cours et des autres parties.
func _sauvegardes() -> void:
	Jeu.attendre_ecriture()
	var en_partie := etape == "jeu" and Jeu.en_cours() and Jeu.fondee()
	fermer_fenetres()
	var v := U.vbox(12)
	v.add_child(U.titre("Sauvegardes", 30, S.BORDEAUX))
	var corps := U.vbox(12)
	corps.add_child(U.titre("Vos emplacements", 20))
	for k in range(1, Jeu.EMPLACEMENTS + 1):
		corps.add_child(_fiche_sauvegarde(Jeu.fichier_emplacement(k), "Emplacement %d" % k, en_partie, k))
	if en_partie:
		var auto: Array = Jeu.automatiques(Jeu.dossier_partie())
		if not auto.is_empty():
			corps.add_child(U.titre("Cette partie : sauvegardes automatiques", 20))
			corps.add_child(U.texte("[color=#6b5d4f]Les quatre derniers trimestres, et le début de chaque décennie (gardé pour toujours). Une faillite ou une fin de partie ne remplace jamais le dernier état jouable.[/color]", 14))
			for f in auto:
				corps.add_child(_fiche_sauvegarde(f, _libelle_auto(f), false, 0))
	var autres: Array = Jeu.parties().filter(func(d): return not en_partie or d != Jeu.dossier_partie())
	if not autres.is_empty():
		corps.add_child(U.titre("Autres parties", 20))
		for d in autres.slice(0, 6):
			var a: Array = Jeu.automatiques(d).filter(func(f): return not f.ends_with("/fin.json"))
			if not a.is_empty():
				corps.add_child(_fiche_sauvegarde(a[0], "Dernier trimestre joué", false, 0))
	v.add_child(_defilant(corps, size.y - 240))
	var bas := U.hbox(10)
	bas.add_child(U.etire())
	var f := U.bouton_fort("Fermer", fermer_fenetres, S.VERT, 18)
	f.custom_minimum_size.x = 200
	bas.add_child(f)
	v.add_child(bas)
	fenetre(v, 880)


func _libelle_auto(f: String) -> String:
	var n := f.get_file().get_basename()
	if n.begins_with("decennie_"):
		return "Début de la décennie %s" % n.trim_prefix("decennie_")
	if n == "fin":
		return "Fin de la partie"
	return "Trimestre récent"


## Une fiche : vignette, ce qu'on sait de la partie, et les boutons (sauvegarder ici, charger, supprimer).
func _fiche_sauvegarde(chemin: String, libelle: String, peut_sauver: bool, emplacement: int) -> Control:
	var p := U.panneau(S.PAPIER_CLAIR, 10)
	var h := U.hbox(14)
	p.add_child(h)
	var existe := FileAccess.file_exists(chemin) or FileAccess.file_exists(chemin + ".bak")
	var fi: Dictionary = Jeu.fiche_de(chemin) if existe else {}
	var cadre := PanelContainer.new()
	cadre.add_theme_stylebox_override("panel", S.boite(Color("d8ceb8"), S.BORD, 1, 2, 0))
	cadre.custom_minimum_size = Vector2(192, 108)
	if existe and FileAccess.file_exists(chemin + ".png"):
		var img := Image.load_from_file(ProjectSettings.globalize_path(chemin + ".png"))
		if img != null and not img.is_empty():
			var tr := TextureRect.new()
			tr.texture = ImageTexture.create_from_image(img)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
			tr.custom_minimum_size = Vector2(192, 108)
			cadre.add_child(tr)
	h.add_child(cadre)
	var info := U.vbox(2)
	info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	info.add_child(U.label(libelle, 14, S.ENCRE_DOUCE, 600))
	if not existe:
		info.add_child(U.label("Vide", 18, S.ENCRE_DOUCE, 500))
	else:
		info.add_child(U.titre("%s — %s" % [String(fi.get("nom", "Partie")), String(fi.get("date", "?"))], 19))
		if fi.has("valeur"):
			info.add_child(U.label("Valeur %s · trésorerie %s · %s sur %d" % [Fmt.money(float(fi["valeur"])), Fmt.money(float(fi.get("tresorerie", 0.0))),
					"1er" if int(fi.get("rang", 1)) == 1 else "%de" % int(fi.get("rang", 1)), int(fi.get("sur", 3))], 14))
			info.add_child(U.label("%d modèle%s · %d concession%s · usine de %d voitures · %s" % [int(fi.get("modeles", 0)), "s" if int(fi.get("modeles", 0)) > 1 else "",
					int(fi.get("concessions", 0)), "s" if int(fi.get("concessions", 0)) > 1 else "", int(fi.get("capacite", 0)), String(fi.get("difficulte", "normal"))], 14, S.ENCRE_DOUCE))
		if fi.get("faillite", false):
			info.add_child(U.label("Faillite", 14, S.NEGATIF, 700))
		var duree := ""
		if float(fi.get("temps", 0.0)) >= 60.0:
			var mn := int(float(fi["temps"]) / 60.0)
			duree = " · %s de jeu" % (("%d h %02d" % [mn / 60, mn % 60]) if mn >= 60 else "%d min" % mn)
		info.add_child(U.label("Enregistrée le %s%s" % [String(fi.get("quand", "?")).replace("T", " à ").left(22), duree], 13, S.ENCRE_DOUCE))
	h.add_child(info)
	var bt := U.vbox(6)
	if peut_sauver:
		var conf := [not existe]
		var bs := U.bouton("Sauvegarder ici" if not existe else "Remplacer", Callable(), "", 15)
		bs.pressed.connect(func():
			if not conf[0]:
				conf[0] = true
				bs.text = "Confirmer : remplacer"
				return
			_prendre_vignette()
			if Jeu.sauver_emplacement(emplacement):
				_sauvegardes())
		bt.add_child(bs)
	if existe:
		var conf_c := [etape != "jeu"]
		var bc := U.bouton("Charger", Callable(), "", 15)
		bc.pressed.connect(func():
			if not conf_c[0]:
				conf_c[0] = true
				bc.text = "Confirmer : quitter la partie"
				return
			_charger_fichier(chemin))
		bt.add_child(bc)
		# 0.10a5 : garder une automatique dans un emplacement, ou partir d'une copie pour essayer autre chose
		var libre := range(1, Jeu.EMPLACEMENTS + 1).any(func(k): return not FileAccess.file_exists(Jeu.fichier_emplacement(k)))
		var bcp := U.bouton("Copier dans un emplacement" if emplacement == 0 else "Dupliquer", func():
			if Jeu.copier_sauvegarde(chemin) > 0:
				_sauvegardes(), "Une copie dans le premier emplacement libre : de quoi essayer une autre stratégie." if libre else "Aucun emplacement libre.", 14)
		bcp.disabled = not libre
		bt.add_child(bcp)
		if emplacement > 0:
			var conf_s := [false]
			var bd := U.bouton("Supprimer", Callable(), "", 14)
			bd.pressed.connect(func():
				if not conf_s[0]:
					conf_s[0] = true
					bd.text = "Confirmer la suppression"
					return
				Jeu.supprimer_sauvegarde(chemin)
				_sauvegardes())
			bt.add_child(bd)
	h.add_child(bt)
	return p
