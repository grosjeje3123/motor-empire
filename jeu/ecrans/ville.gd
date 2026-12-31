# La ville, en plein écran : la carte, et une fiche flottante pour ce qu'on y touche (quartier, terrain,
# concession, usine). Les bâtiments du joueur s'ouvrent en fenêtres (jeu/principal.gd).
extends Control

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const Us = preload("res://moteur/usine.gd")
const En = preload("res://moteur/encheres.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Carte = preload("res://jeu/carte.gd")

const PORTRAITS := {
	"ouvrier": "Ouvriers des usines voisines. Petit budget : ils veulent une voiture sobre et solide.",
	"residentiel": "Employés et familles des pavillons. Ils cherchent une voiture fiable et logeable, à prix raisonnable.",
	"bourgeois": "Notables et cadres. Ils paient pour le confort, le prestige et la marque.",
	"centre": "Commerçants et professions libérales du centre. Un peu de tout, sans excès.",
	"industriel": "Artisans, livreurs, petites entreprises. L'utilité et la robustesse d'abord.",
	"touristique": "Villégiature et clientèle aisée de passage. Le plaisir de conduire et l'élégance.",
}

const PROFILS := {
	"Montclair": "Le constructeur populaire déjà installé : des volumes, des prix serrés, un réseau dans les quartiers ouvriers.",
	"Adler": "Le constructeur de prestige : des voitures chères et soignées, beaucoup de recherche, une clientèle aisée.",
	"Bellandi": "L'importateur italien : des coupés et des berlines de sport, peu de volume, des quartiers aisés.",
	"Kessler": "L'importateur allemand, arrivé en 1968 avec la fin des droits de douane : des voitures populaires, solides et bien équipées.",
}

var carte: Carte
var panneau: VBoxContainer
var bandeau: RichTextLabel
var selection := ""            # quartier, usage d'usine ("usine_joueur"...), "lot:<id>" ou ""
## Fondation : choix des deux premiers terrains de concession, un par quartier.
var mode_fondation := false:
	set(v):
		mode_fondation = v
		if carte != null:
			carte.fondation = v
			if not v:
				carte.lots_fondation = []
			carte.calque.queue_redraw()
signal fondation_change(choisis: Array)
var choisis: Array = []          # quartiers choisis, dans l'ordre
var lots_choisis := {}           # quartier -> terrain choisi


var fiche: PanelContainer          # fiche flottante, à droite : visible quand quelque chose est sélectionné
var nouvelles: PanelContainer      # les dernières nouvelles, en bas à gauche
var legende: PanelContainer


func _ready() -> void:
	carte = Carte.new()
	carte.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(carte)

	nouvelles = PanelContainer.new()
	nouvelles.add_theme_stylebox_override("panel", S.boite(Color(0.16, 0.14, 0.12, 0.88), Color("4a3d33"), 1, 6, 10))
	bandeau = U.texte("", 15)
	bandeau.add_theme_color_override("default_color", S.PAPIER_FONCE)
	# 0.11a6 : une seule ligne, centrée au-dessus de la barre des bâtiments. En bas à gauche, le bandeau était coincé
	# entre la colonne et la barre, et ses phrases coupées.
	bandeau.fit_content = false
	bandeau.autowrap_mode = TextServer.AUTOWRAP_OFF
	bandeau.scroll_active = false
	bandeau.clip_contents = true
	bandeau.custom_minimum_size = Vector2(0, 26)
	nouvelles.clip_contents = true
	nouvelles.add_child(bandeau)
	nouvelles.anchor_left = 0.5
	nouvelles.anchor_right = 0.5
	nouvelles.anchor_top = 1.0
	nouvelles.anchor_bottom = 1.0
	nouvelles.offset_left = -565
	nouvelles.offset_right = 565
	nouvelles.offset_top = -158
	nouvelles.offset_bottom = -112
	nouvelles.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bandeau.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(nouvelles)

	legende = PanelContainer.new()
	legende.add_theme_stylebox_override("panel", S.boite(Color(0.16, 0.14, 0.12, 0.88), Color("4a3d33"), 1, 6, 10))
	legende.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	legende.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	legende.grow_vertical = Control.GROW_DIRECTION_BEGIN
	legende.position = Vector2(-12, -12)
	legende.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(legende)

	fiche = PanelContainer.new()
	fiche.add_theme_stylebox_override("panel", S.papier(16))
	fiche.anchor_left = 1.0
	fiche.anchor_right = 1.0
	fiche.anchor_top = 0.0
	fiche.anchor_bottom = 1.0
	fiche.offset_left = -432
	fiche.offset_right = -12
	fiche.offset_top = 12
	fiche.offset_bottom = -116        # 0.16a4 : au-dessus de la barre des bâtiments, qui recouvrait le bas de la fiche
	fiche.grow_horizontal = Control.GROW_DIRECTION_BEGIN       # une fiche plus large que prévu s'étend vers la carte, pas hors de l'écran
	add_child(fiche)
	var pile := U.vbox(6)
	fiche.add_child(pile)
	var tete := U.hbox(6)
	tete.add_child(U.etire())
	var fermer := U.bouton("Fermer  ✕", func(): selection = ""; rafraichir(), "", 15)
	tete.add_child(fermer)
	pile.add_child(tete)
	panneau = U.vbox(10)
	var defile := U.defilant(panneau)
	defile.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(defile)

	carte.quartier_choisi.connect(_quartier)
	carte.usine_choisie.connect(func(u): selection = u; rafraichir())
	carte.vide_choisi.connect(func(): selection = ""; rafraichir())
	carte.lot_choisi.connect(_lot_choisi)
	carte.interlocuteur_choisi.connect(func(id): get_tree().call_group("principal", "interlocuteur", id))
	carte.evenement_en_ville.connect(func(quoi): get_tree().call_group("principal", "_evenement_en_ville", quoi))
	carte.voiture_choisie.connect(func(fiche): get_tree().call_group("principal", "_message", fiche, true))
	Jeu.change.connect(rafraichir)
	rafraichir()


## Les trois marques et leur couleur, rappelées au coin de la carte.
func _legende() -> void:
	for ch in legende.get_children():
		legende.remove_child(ch)
		ch.queue_free()
	var h := U.hbox(14)
	for c in Jeu.world.companies:
		if c == null or (c == Jeu.joueur and not Jeu.fondee() and not mode_fondation):
			continue
		var l := U.hbox(6)
		l.add_child(Jeu.pastille(c, 20))
		var nom := U.label(c.name + (" (faillite)" if c.bankrupt else ""), 15, S.PAPIER_FONCE, 600)
		l.add_child(nom)
		h.add_child(l)
	legende.add_child(h)


func _quartier(k: String) -> void:
	if mode_fondation and carte.zoom < 0.15:
		carte.viser_quartier(k, 0.17)       # on s'approche : les terrains du quartier deviennent faciles à toucher
	selection = k
	rafraichir()


## Fondation : choisit (ou retire) un terrain libre. Un terrain par quartier, deux quartiers. Un troisième
## quartier demande lequel remplacer (0.10a21, audit 0.10a20 : le premier choix disparaissait sans prévenir).
func choisir_terrain(id: String, remplace := "") -> void:
	var q: String = carte.ville.parcelle(id).get("quartier", "")
	if q == "" or Jeu.occupant(id) != null:
		return
	if lots_choisis.get(q, "") == id:
		lots_choisis.erase(q)
		choisis.erase(q)
	else:
		if not lots_choisis.has(q) and choisis.size() >= 2:
			if remplace == "" or not choisis.has(remplace):
				_demander_remplacement(id, q)
				return
			lots_choisis.erase(remplace)
			choisis.erase(remplace)
		lots_choisis[q] = id
		if not choisis.has(q):
			choisis.append(q)
	carte.lots_fondation = choisis.map(func(k): return lots_choisis[k])
	carte.surlignes = choisis.duplicate()
	fondation_change.emit(choisis)
	selection = q
	rafraichir()


var _remplacement: Control = null


func _demander_remplacement(id: String, q: String) -> void:
	if is_instance_valid(_remplacement):
		_remplacement.queue_free()
	# petite fenêtre posée sur la ville (la fenêtre de fondation, elle, reste ouverte)
	var pan := U.panneau(S.PAPIER, 22)
	pan.add_theme_stylebox_override("panel", S.papier(22))
	var v := U.vbox(12)
	v.add_child(U.titre("Quel terrain remplacer ?", 22, S.BORDEAUX))
	v.add_child(U.texte("Vous fondez avec deux concessions. Le terrain choisi dans le quartier [b]%s[/b] prendra la place de :" % D.DISTRICT[q].name, 16, 480))
	var h := U.hbox(10)
	for k in choisis.duplicate():
		var kk: String = k
		var b := U.bouton_fort(D.DISTRICT[kk].name, func(): pan.queue_free(); choisir_terrain(id, kk), S.VERT, 18)
		b.custom_minimum_size = Vector2(220, 60)
		h.add_child(b)
	v.add_child(h)
	var an := U.bouton("Annuler", pan.queue_free, "Garder les deux terrains déjà choisis.", 17)
	an.custom_minimum_size = Vector2(160, 62)
	v.add_child(an)
	pan.add_child(v)
	add_child(pan)
	_remplacement = pan
	await get_tree().process_frame
	if is_instance_valid(pan):
		pan.reset_size()
		pan.position = (size - pan.size) * 0.5


## Supplément à payer à la fondation pour les terrains choisis (au-delà d'une concession ordinaire).
func supplement_fondation() -> float:
	var s := 0.0
	for q in lots_choisis:
		if D.LOTS.has(lots_choisis[q]):
			s += E.lot_supplement(Jeu.world, lots_choisis[q])
	return s


func rafraichir() -> void:
	if not is_inside_tree() or not Jeu.en_cours():
		return
	_bandeau()
	_legende()
	U.vider(panneau)
	fiche.visible = selection != "" or mode_fondation
	if carte.rachat != "" and selection != carte.rachat and not selection.begins_with("lot:"):
		carte.rachat = ""
	if selection.begins_with("usine_"):
		_usine(selection)
	elif selection.begins_with("lot:"):
		_terrain(selection.substr(4))
	elif selection != "":
		_detail_quartier(selection)
	else:
		_marque()
	if selection.begins_with("lot:"):
		carte.lot_choix = selection.substr(4)
		carte.choix = carte.ville.parcelle(carte.lot_choix).get("quartier", "")
	else:
		carte.lot_choix = ""
		carte.choix = selection if not selection.begins_with("usine") else ""
	carte.calque.queue_redraw()


func _bandeau() -> void:
	var j: Array = Jeu.world.journal
	var lignes := []
	for i in range(j.size() - 1, maxi(0, j.size() - 3) - 1, -1):        # la plus récente d'abord ; la suite au Journal
		lignes.append("[color=#b08a3e]%s[/color]  %s" % [j[i][0], j[i][1]])
	if lignes.is_empty():
		lignes.append("[i]Les nouvelles du marché automobile s'afficheront ici à chaque trimestre.[/i]")
	bandeau.text = U.accorde("     ·     ".join(lignes))


# ----------------------------------------------------------------------------- vue d'ensemble de la marque
func _marque() -> void:
	panneau.add_child(U.titre("La ville", 26))
	panneau.add_child(U.texte("Six quartiers, six clientèles. Touchez un quartier pour voir ce que veulent ses habitants, " +
			"qui leur vend des voitures et ce que rapporterait une concession. Glissez pour déplacer la carte, pincez ou tournez la molette pour zoomer.", 16))


static func _note(nom: String, v: float, aide: String) -> Control:
	var b := U.vbox(2)
	var h := U.hbox()
	var l := U.label(nom, 17, S.ENCRE_DOUCE)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(l)
	h.add_child(U.label("%d / 100" % int(round(v)), 17, S.ENCRE, 600))
	b.add_child(h)
	var j := U.jauge(v, S.VERT, -1, 360, 10)
	b.add_child(j)
	b.tooltip_text = aide
	return b


static func _pas_a_pas(valeur: float, pas: float, mini: float, maxi: float, appliquer: Callable) -> Control:
	var h := U.hbox(6)
	var moins := U.bouton("−", func(): appliquer.call(maxf(mini, valeur - pas)))
	var plus := U.bouton("+", func(): appliquer.call(minf(maxi, valeur + pas)))
	moins.custom_minimum_size.x = 62
	plus.custom_minimum_size.x = 62
	var l := U.label(Fmt.money(valeur), 20, S.ENCRE, 700)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(moins)
	h.add_child(l)
	h.add_child(plus)
	return h


# ----------------------------------------------------------------------------- un quartier
func _detail_quartier(k: String) -> void:
	var d: D.District = D.DISTRICT[k]
	var w := Jeu.world
	var c := Jeu.joueur
	if carte.rachat == k and not mode_fondation:         # 0.18a1 : on cherche un îlot à racheter ; la fiche ne dit que ça
		var ids: Array = E.rachetables(w, k)
		var prix: Array = ids.map(func(id): return E.prix_terrain(w, c, id))
		panneau.add_child(U.titre("Choisir un îlot", 26))
		panneau.add_child(U.texte("[b]Touchez un îlot encadré d'orange[/b] sur la carte : sa fiche dit ce qu'il coûte et ce qu'il rapporterait.", 18))
		panneau.add_child(U.texte("%d îlots du quartier %s peuvent laisser la place à une concession, de %s à %s. On rase les maisons ce trimestre, la concession ouvre au suivant." % [ids.size(), d.name.to_lower(), Fmt.money(prix.min()), Fmt.money(prix.max())], 16))
		panneau.add_child(U.bouton("Ne plus chercher", func(): carte.rachat = ""; rafraichir()))
		return
	panneau.add_child(U.titre("Quartier " + d.name.to_lower(), 26))
	panneau.add_child(U.texte("[i]%s[/i]" % PORTRAITS.get(k, ""), 16))
	panneau.add_child(U.ligne("Acheteurs de voiture neuve", "%s par trimestre" % Fmt.entier(w.acheteurs(d) * w.demand)))
	panneau.add_child(U.ligne("Prix qu'ils jugent normal", Fmt.money(w.budget_de(d))))
	panneau.add_child(U.separateur())
	panneau.add_child(U.titre("Ce qui compte pour eux", 18))
	var poids := []
	for i in D.ATTRS.size():
		poids.append([Jeu.world.poids_de(d)[i], D.ATTR_LABEL[D.ATTRS[i]]])
	poids.sort_custom(func(a, b): return a[0] > b[0])
	for p in poids:
		var h := U.hbox(8)
		var l := U.label(p[1], 16, S.ENCRE_DOUCE)
		l.custom_minimum_size.x = 120
		h.add_child(l)
		h.add_child(U.jauge(100.0 * p[0] / 2.0, S.OR, -1, 220, 10))
		panneau.add_child(h)
	var sens := "très sensibles" if d.beta >= 6 else ("sensibles" if d.beta >= 4 else "peu sensibles")
	panneau.add_child(U.texte("Ils sont [b]%s[/b] au prix." % sens, 16))
	panneau.add_child(U.separateur())

	var mk: Dictionary = w.market.get(k, {})
	if mk.has("n"):
		panneau.add_child(U.titre("Ventes du dernier trimestre", 18))
		for comp in w.companies:
			var h := U.hbox(8)
			h.add_child(Jeu.pastille(comp, 20))
			var l := U.label(comp.name, 17)
			l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(l)
			h.add_child(U.label("%d voitures" % int(round(mk.get(comp.name, 0.0))), 17, S.ENCRE, 600))
			panneau.add_child(h)
		panneau.add_child(U.separateur())

	var parc := Jeu.parc_quartier(k)
	var roulent := 0.0
	for comp in w.companies:
		roulent += parc.get(comp.name, 0.0)
	if roulent >= 1:
		var morceaux := []
		for comp in w.companies:
			morceaux.append("%s %s" % [comp.name, Fmt.entier(parc.get(comp.name, 0.0))])
		panneau.add_child(U.texte("[color=#6b5d4f]En circulation dans le quartier :[/color] " + " · ".join(morceaux), 16))
		panneau.add_child(U.separateur())

	panneau.add_child(U.titre("Concessions", 18))
	for comp in w.companies:
		var h := U.hbox(8)
		h.add_child(Jeu.pastille(comp, 20))
		h.add_child(U.label(comp.name + (" : présente" if comp.dealers.has(k) else " : absente"), 17))
		panneau.add_child(h)
	if Jeu.fondee() and not mode_fondation:
		var frais := E.dealer_fixed(d, w.t)
		if c.dealers.has(k):
			panneau.add_child(U.texte("Votre concession coûte environ [b]%s[/b] par trimestre (loyer et personnel)." % Fmt.money(frais), 16))
			var id_c: String = c.lots.get(k, "")
			if id_c != "":
				panneau.add_child(U.bouton("Voir votre concession", func(): selection = "lot:" + id_c; rafraichir()))
			if w.annexes_actives():                    # règles 0.9g : on peut en ouvrir une autre sur un terrain libre
				_liste_terrains(k)
		else:
			_liste_terrains(k)
	elif mode_fondation:
		_liste_terrains(k)


## Les terrains à vendre du quartier, du meilleur au moins bon : chacun avec son adresse, son prix et son bouton.
func _liste_terrains(k: String) -> void:
	var libres: Array = Jeu.terrains_concession(k).filter(func(t): return Jeu.occupant(t["id"]) == null)
	panneau.add_child(U.separateur())
	panneau.add_child(U.titre("Terrains à vendre", 18))
	if libres.is_empty():
		panneau.add_child(U.texte("[b]Plus aucun terrain libre dans ce quartier.[/b] Un terrain se libère quand un concurrent ferme sa concession ou fait faillite.", 16))
		_rachat(k)
		return
	panneau.add_child(U.texte("[color=#6b5d4f]Touchez un terrain sur la carte ou dans cette liste. Chaque adresse a sa portée et son prix.[/color]", 14))
	var c := Jeu.joueur
	for t in libres:
		var id: String = t["id"]
		var a: Dictionary = carte.ville.parcelle(id)
		var fi: Dictionary = D.LOTS[id].fiche if D.LOTS.has(id) else a
		var boite := U.panneau(S.PAPIER_CLAIR if lots_choisis.get(k, "") != id else Color("f3e3a6"), 10)
		var v := U.vbox(4)
		boite.add_child(v)
		var atouts := []
		for cle in ATOUTS:
			if fi.get(cle, false):
				atouts.append(ATOUTS[cle])
		if atouts.is_empty():
			atouts.append("Dans une rue du quartier")
		v.add_child(U.label(" · ".join(atouts), 16, S.ENCRE, 600))
		if D.LOTS.has(id):
			var l = D.LOTS[id]
			var portee := "%d %% du quartier à portée" % int(round(100 * l.reach.get(k, 0.0)))
			var voisins := 0
			for dk in l.reach:
				if dk != k and l.reach[dk] >= 0.2:
					voisins += 1
			if voisins > 0:
				portee += ", et %d quartier%s voisin%s" % [voisins, "s" if voisins > 1 else "", "s" if voisins > 1 else ""]
			v.add_child(U.label(portee, 15, S.ENCRE_DOUCE))
			if l.vitrine:
				v.add_child(U.label("Vitrine : fait connaître la marque dans toute la ville", 15, S.VERT, 600))
		var h := U.hbox(8)
		if mode_fondation:
			var extra: float = E.lot_supplement(Jeu.world, id) if D.LOTS.has(id) else 0.0
			var prix := U.label("Supplément : " + Fmt.money(extra) if extra >= 1.0 else ("Moins cher : %s rendus" % Fmt.money(-extra) if extra <= -1.0 else "Compris dans la fondation"),
					15, S.BORDEAUX if extra >= 1.0 else (S.VERT if extra <= -1.0 else S.ENCRE), 600)
			prix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(prix)
			var choisi: bool = lots_choisis.get(k, "") == id
			h.add_child(U.bouton("Retirer" if choisi else "Choisir", func(): choisir_terrain(id)))
		else:
			var pv: Dictionary = Jeu.prevision_concession(k, id)
			var gm: float = pv.get("marge", 0.0)
			var prev := U.label("+%d clients, %s%s par trimestre" % [int(round(pv.get("clients", 0.0))), "+" if gm >= 0 else "", Fmt.money(gm)], 15,
					S.POSITIF if gm >= 0 else S.NEGATIF, 600)
			v.add_child(prev)
			var prix := U.label(Fmt.money(pv.get("prix", 0.0)), 16, S.ENCRE, 700)
			prix.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			h.add_child(prix)
			var rv := En.rival(Jeu.world, c, id)
			var b := U.bouton("Ouvrir ici" if rv.is_empty() else "Enchérir", func():
				if not rv.is_empty():
					get_tree().call_group("principal", "enchere", id)
					return
				var r := Jeu.ouvrir_sur(id, k)
				if r.get("ok", false):
					selection = "lot:" + id
					rafraichir())
			b.disabled = c.cash < pv.get("prix", 0.0)
			h.add_child(b)
		h.add_child(U.bouton("Voir", func(): carte.viser(carte.ville.centre_parcelle(a), maxf(carte.zoom, 0.3)); selection = "lot:" + id if not mode_fondation else selection; rafraichir()))
		v.add_child(h)
		panneau.add_child(boite)
	if not mode_fondation:
		_rachat(k)


## 0.18a1 : s'installer ailleurs que sur les terrains à vendre. Les îlots de maisons du quartier se rachètent, plus cher,
## avec un trimestre de démolition ; on les choisit sur la carte.
func _rachat(k: String) -> void:
	var ids: Array = E.rachetables(Jeu.world, k)
	if ids.is_empty() or not Jeu.fondee():
		return
	panneau.add_child(U.separateur())
	panneau.add_child(U.titre("Ou racheter un îlot de maisons", 18))
	var en_cours: Array = Jeu.joueur.rachats
	if not en_cours.is_empty():
		panneau.add_child(U.texte("Vous démolissez déjà un îlot %s : un seul à la fois." % Jeu.O.dans(en_cours[0]["q"]), 16))
		return
	var prix: Array = ids.map(func(id): return E.prix_terrain(Jeu.world, Jeu.joueur, id))
	panneau.add_child(U.texte("[b]%d îlots[/b] de ce quartier peuvent laisser la place à une concession, de %s à %s. On rase les maisons ce trimestre, la concession ouvre au suivant." % [ids.size(), Fmt.money(prix.min()), Fmt.money(prix.max())], 16))
	var b := U.bouton_fort("Choisir un îlot sur la carte", chercher_ilot.bind(k), S.VERT, 17)
	b.set_meta("rachat", k)
	panneau.add_child(b)


## Montre les îlots à racheter du quartier, la carte cadrée dessus.
func chercher_ilot(k: String) -> void:
	selection = k
	carte.choix = k
	carte.lot_choix = ""
	carte.rachat = k
	carte.viser_quartier(k, clampf(carte.zoom, 0.24, 0.4))
	carte.calque.queue_redraw()
	rafraichir()



# ----------------------------------------------------------------------------- un terrain industriel (0.15a5)
func _terrain_industriel(cle: String, c: T.Company) -> void:
	var s: Dictionary = Us.p()["sites"][cle]
	panneau.add_child(U.titre(s["nom"], 26, Jeu.encre(c) if c != null else S.BORDEAUX))
	panneau.add_child(U.texte("Terrain industriel %s." % s["ou"], 16))
	var ouvrir := func():
		get_tree().call_group("principal", "ouvrir_usines")
	if c == null:
		panneau.add_child(U.texte(s["atout"], 16))
		panneau.add_child(U.ligne("Terrain", Fmt.money(Us.devis(Jeu.world, Jeu.joueur, cle, int(Us.p()["places"][0]), 0.0)["terrain"])))
		panneau.add_child(U.bouton_fort("Bâtir une usine ici…", ouvrir, S.VERT, 18))
		return
	var u := Us.site(c, cle)
	panneau.add_child(U.ligne("Usine %s" % Jeu.de(c.name), "%d voitures par trimestre" % int(u["places"])))
	if int(u["reste"]) > 0:
		panneau.add_child(U.ligne("Chantier", "encore %d trimestre%s" % [int(u["reste"]), "s" if int(u["reste"]) > 1 else ""]))
	if c == Jeu.joueur:
		panneau.add_child(U.ligne("Elle fabrique", D.BODIES[u["corps"]].name if String(u.get("corps", "")) != "" else "toute la gamme"))
		panneau.add_child(U.bouton_fort("Régler cette usine…", ouvrir, S.VERT, 18))


# ----------------------------------------------------------------------------- une usine
func _usine(usage: String) -> void:
	var c: T.Company = Jeu.entreprise_usine(usage)
	if usage.begins_with("usine_site_"):
		if Jeu.world.chaine:
			_terrain_industriel(usage.substr(11), c)
		return
	if c == null:
		return
	var du_joueur := c == Jeu.joueur
	panneau.add_child(U.titre(("Votre usine" if du_joueur else "Usine " + c.name), 26, Jeu.encre(c)))
	if c.capacity == 0:
		panneau.add_child(U.texte("Le terrain attend votre usine : vous la choisirez à la fondation." if du_joueur else "Terrain industriel inoccupé.", 16))
		return
	if c.bankrupt:
		panneau.add_child(U.texte("%s a fait faillite : l'usine est à l'arrêt." % c.name, 16))
		return
	panneau.add_child(U.ligne("Capacité", "%d voitures par trimestre" % c.capacity))
	if c.last.has("util"):
		panneau.add_child(U.ligne("Utilisation au dernier trimestre", "%d %%" % int(round(100 * c.last["util"]))))
	if du_joueur:
		if c.pending_capacity:
			panneau.add_child(U.ligne("Extension en cours", "+%d au prochain trimestre" % c.pending_capacity, S.POSITIF))
		panneau.add_child(U.texte("La chaîne, la production, les stocks et l'agrandissement se règlent à l'intérieur. Le [b]bureau d'études[/b] est dans le même bâtiment : on y dessine les voitures et on y mène la recherche.", 16))
		var b := U.bouton_fort("Entrer dans l'usine", func(): get_tree().call_group("principal", "aller", "usine"), S.VERT, 18)
		panneau.add_child(b)
		panneau.add_child(U.bouton("Monter au bureau d'études", func(): get_tree().call_group("principal", "aller", "etudes"), "", 17))
	else:
		panneau.add_child(U.texte("%s produit pour sa propre gamme. Une usine qui grandit annonce souvent de nouveaux modèles." % c.name, 16))
		if Jeu.world.coups_actifs() and Jeu.fondee():
			panneau.add_child(U.bouton("Ouvrir le dossier %s…" % Jeu.de(c.name), func(): get_tree().call_group("principal", "_dossier", c), "Ce qu'on sait de lui, et ce qu'on peut tenter contre lui.", 16))


# ----------------------------------------------------------------------------- un terrain de concession
func _lot_choisi(id: String) -> void:
	if mode_fondation and Jeu.occupant(id) == null:
		choisir_terrain(id)
		return
	selection = "lot:" + id
	rafraichir()


const ATOUTS := {"sur_route": "Sur une route principale", "angle": "À un carrefour ou à l'angle du quartier",
		"face_mairie": "Face à la mairie", "face_mer": "Face à la mer"}


static func _nom_terrain(id: String) -> String:
	if not D.LOTS.has(id):
		return id
	var l = D.LOTS[id]
	if l.vitrine:
		return "face à la mer" if l.district == "touristique" else "face à la mairie"
	return "valeur %s" % String.num(l.valeur, 2).replace(".", ",")


## Part des clients atteints par un terrain, quartier par quartier.
func _portee(id: String) -> Control:
	var v := U.vbox(4)
	var l = D.LOTS[id]
	var lignes := []
	for d in D.DISTRICTS:
		var r: float = l.reach.get(d.key, 0.0)
		if r >= 0.005:
			lignes.append([r, d])
	lignes.sort_custom(func(a, b): return a[0] > b[0])
	for x in lignes:
		var h := U.hbox(8)
		var lab := U.label(x[1].name, 16, S.ENCRE if x[1].key == l.district else S.ENCRE_DOUCE)
		lab.custom_minimum_size.x = 120
		h.add_child(lab)
		h.add_child(U.jauge(100.0 * x[0], S.OR if x[1].key == l.district else S.VERT, -1, 170, 10))
		h.add_child(U.label("%d %%" % int(round(100 * x[0])), 15, S.ENCRE_DOUCE))
		v.add_child(h)
	return v


func _texte_prevision(pv: Dictionary) -> void:
	var gm: float = pv["marge"]
	panneau.add_child(U.texte(("Ouvrir ici coûte [b]%s[/b], puis environ [b]%s[/b] par trimestre.\n" +
			"Avec votre gamme actuelle : [b]+%d clients[/b] par trimestre, soit [b]%s[/b] de marge nette par trimestre.")
			% [Fmt.money(pv["prix"]), Fmt.money(pv["frais"]), int(round(pv["clients"])), ("+" if gm >= 0 else "") + Fmt.money(gm)], 16))
	if pv["clients"] > 0 and pv["possibles"] < pv["clients"] - 0.5:
		panneau.add_child(U.texte("[color=#a33a2a]Votre usine (%d par trimestre) ne pourrait en servir que %d de plus : la marge ci-dessus en tient compte. Agrandissez-la pour profiter de toute la concession.[/color]"
				% [int(pv["usine"]), int(round(pv["possibles"]))], 15))


## Fiche d'une concession : ce qu'elle expose, ce qu'elle vend, ce qu'elle coûte.
func _concession(id: String, k: String, occ: T.Company) -> void:
	var w := Jeu.world
	var d: D.District = D.DISTRICT[k]
	var a_moi := occ == Jeu.joueur
	panneau.add_child(U.titre("En vitrine", 18))
	var modeles: Array = occ.active_models()
	if modeles.is_empty():
		panneau.add_child(U.texte("[i]Aucune voiture en vente pour l'instant.[/i]", 15))
	# règles 0.9b : le hall n'expose qu'une partie de la gamme, à son prix
	var hall = occ.halls.get(k) if w.reseau_actif() else null
	var catalogue := []
	for m in modeles:
		if hall != null and not hall["vitrine"].has(m.base_name):
			catalogue.append(m.name)
			continue
		var h := U.hbox(10)
		h.add_child(Jeu.image_voiture(occ, m.spec.body, Vector2(150, 104), m))
		var v := U.vbox(0)
		v.add_child(U.label(m.name, 17, S.ENCRE, 600))
		var detail := "%s · %s" % [D.BODIES[m.spec.body].name, Fmt.money(m.price * (1.0 - (float(hall["remise"]) if hall != null else 0.0)))]
		if hall != null and float(hall["remise"]) > 0:
			detail += " (remise de %d %%)" % int(round(100 * float(hall["remise"])))
		v.add_child(U.label(detail, 15, S.ENCRE_DOUCE))
		if m.last.has("sold"):
			v.add_child(U.label("%d vendues au dernier trimestre%s" % [int(m.last.get("sold", 0)), " (toutes concessions)" if occ.dealers.size() > 1 else ""], 14, S.ENCRE_DOUCE))
		h.add_child(v)
		panneau.add_child(h)
	if not catalogue.is_empty():
		panneau.add_child(U.texte("[color=#6b5d4f]Sur catalogue seulement (le hall n'a que %d places) : %s.[/color]" % [int(hall["places"]), ", ".join(catalogue)], 14))
	if hall != null and w.apres_vente_actif():
		if hall.get("atelier", false):
			panneau.add_child(U.texte("[b]Atelier[/b] : entretien des voitures %s, tarif %s." % [occ.name, String(D.APRES_VENTE["tarifs"][hall["tarif"]]["nom"]).to_lower()], 15))
		else:
			panneau.add_child(U.texte("[color=#6b5d4f]Pas d'atelier : les voitures %s s'entretiennent chez des garagistes indépendants.[/color]" % occ.name, 14))
	if a_moi and hall != null and not mode_fondation and Jeu.fondee():
		panneau.add_child(U.bouton_fort("Gérer la concession…", func(): get_tree().call_group("principal", "_concession", k), S.BARRE, 16))
	panneau.add_child(U.separateur())
	var vc: Dictionary = Jeu.ventes_concession(occ, k)
	if vc.get("nouvelle", false):
		panneau.add_child(U.titre("Ventes", 18))
		panneau.add_child(U.texte("Ouverte ce trimestre : [b]premier bilan au prochain trimestre[/b].", 15))
		panneau.add_child(U.separateur())
	elif vc["marque"] > 0.5:
		panneau.add_child(U.titre("Ventes du dernier trimestre" + (" (estimation)" if vc.get("estimation", false) else ""), 18))
		panneau.add_child(U.ligne("Par cette concession", "%d voitures" % int(round(vc["ventes"]))))
		panneau.add_child(U.ligne("Toute la marque, en concession", "%d voitures" % int(round(vc["marque"]))))
		if not vc["quartiers"].is_empty():
			panneau.add_child(U.texte("[color=#6b5d4f]Elle était la concession %s la plus proche pour : %s.[/color]" % [occ.name,
					", ".join(vc["quartiers"].map(func(q): return D.DISTRICT[q].name))], 14))
		var hors: float = Jeu.ventes_hors_reseau(occ)
		if hors >= 0.5:
			panneau.add_child(U.texte("[color=#6b5d4f]%d autres voitures ont été achetées par des clients qu'aucune concession %s n'atteint de près.[/color]" % [int(round(hors)), occ.name], 14))
		panneau.add_child(U.separateur())
	var frais := E.dealer_fixed(d, w.t)
	panneau.add_child(U.ligne("Loyer et personnel", "%s par trimestre" % Fmt.money(frais)))
	if a_moi:
		if vc.has("bilan") and not vc.get("nouvelle", false):
			var res: float = vc["bilan"]["resultat"]
			panneau.add_child(U.ligne("Résultat de la concession", ("+" if res >= 0 else "") + Fmt.money(res), S.POSITIF if res >= 0 else S.NEGATIF))
		elif vc["marque"] > 0.5 and occ.last.get("units", 0) > 0 and not vc.get("nouvelle", false):
			var net: float = vc["ventes"] * Jeu.marge_detail(occ) - frais
			panneau.add_child(U.ligne("Marge estimée de ses ventes, frais déduits", ("+" if net >= 0 else "") + Fmt.money(net), S.POSITIF if net >= 0 else S.NEGATIF))
			panneau.add_child(U.texte("[color=#6b5d4f]Estimation : ses ventes à la marge moyenne d'une voiture vendue en concession (les flottes ne comptent pas).[/color]", 13))
		if not mode_fondation and Jeu.fondee():
			var annexe := occ.annexes.any(func(x): return x["lot"] == id)
			panneau.add_child(U.bouton("Fermer cette concession" if annexe else "Fermer la concession", func():
				var r := Jeu.commande({"cmd": "annex_close", "lot": id} if annexe else {"cmd": "dealer_close", "district": k})
				if r.get("ok", false):
					selection = k
					rafraichir(), "Sa valeur comptable restante est perdue." + ("" if annexe or occ.annexes.filter(func(x): return x["q"] == k).is_empty() else " Les autres concessions du quartier ferment avec elle.")))
	else:
		panneau.add_child(U.texte("[color=#6b5d4f]Concession d'un concurrent : son terrain ne se libère que s'il la ferme ou fait faillite.[/color]", 14))
	panneau.add_child(U.bouton("Voir la fiche du quartier", func(): selection = k; rafraichir()))


func _terrain(id: String) -> void:
	var a: Dictionary = carte.ville.parcelle(id)
	if a.is_empty():
		return
	var k: String = a["quartier"]
	var d: D.District = D.DISTRICT[k]
	var c := Jeu.joueur
	var occ := Jeu.occupant(id)
	var fi: Dictionary = D.LOTS[id].fiche if D.LOTS.has(id) else a
	var maisons: bool = E.a_raser(Jeu.world, id)
	var demolit: bool = occ != null and occ.rachats.any(func(x): return x["lot"] == id)
	panneau.add_child(U.titre(("Îlot de maisons" if maisons else "Terrain à vendre") if occ == null else ("Démolition — " if demolit else "Concession ") + occ.name, 26, S.ENCRE if occ == null else Jeu.encre(occ)))
	panneau.add_child(U.ligne("Quartier", d.name))
	var atouts := []
	for cle in ATOUTS:
		if fi.get(cle, false):
			atouts.append(ATOUTS[cle])
	atouts.append("À %s de la mairie" % ("%d îlots" % int(round(fi.get("distance_centre", 0.0))) if fi.get("distance_centre", 0.0) >= 1.5 else "deux pas"))
	panneau.add_child(U.texte("[b]Emplacement :[/b]\n· " + "\n· ".join(atouts), 16))
	if D.LOTS.has(id):
		var l = D.LOTS[id]
		if not demolit:
			panneau.add_child(U.ligne("Terrain, maisons, démolition et concession" if maisons else "Prix du terrain et de la concession", Fmt.money(E.dealer_cost(Jeu.world, id))))
		panneau.add_child(U.titre("Clients à portée", 18))
		panneau.add_child(U.texte("[color=#6b5d4f]Part des acheteurs de chaque quartier qui peuvent venir jusqu'à cette concession (s'ils connaissent la marque). Un bon emplacement attire aussi les quartiers voisins ; le centre-ville attire un peu tout le monde.[/color]", 14))
		panneau.add_child(_portee(id))
		if l.vitrine:
			panneau.add_child(U.texte("[b]Vitrine :[/b] une concession %s fait connaître la marque dans toute la ville (notoriété +%d points visés)." % [_nom_terrain(id), int(round(100 * D.LOT_VITRINE))], 15))
	panneau.add_child(U.separateur())
	if demolit:
		panneau.add_child(U.texte("[b]On rase les maisons ce trimestre.[/b] La concession ouvre au trimestre prochain.", 17))
		panneau.add_child(U.bouton("Voir la fiche du quartier", func(): selection = k; rafraichir()))
		return
	if occ != null:
		_concession(id, k, occ)
		return
	if mode_fondation:
		var choisi: bool = lots_choisis.get(k, "") == id
		panneau.add_child(U.bouton_fort("Retirer ce terrain" if choisi else "Choisir ce terrain", func(): choisir_terrain(id), S.VERT))
		return
	if not Jeu.fondee():
		return
	var deuxieme: bool = c.dealers.has(k)
	if deuxieme and not Jeu.world.annexes_actives():
		panneau.add_child(U.texte("Vous avez déjà une concession dans ce quartier (%s) : une seule par quartier." % Jeu.adresse(c.lots.get(k, "")), 16))
		return
	if deuxieme:
		panneau.add_child(U.texte("[color=#6b5d4f]Vous avez déjà une concession dans ce quartier (%s). Une deuxième n'y attire pas plus de clients que la mieux placée des deux : elle agrandit le hall du quartier (plus de modèles exposés) et porte vers les quartiers voisins. Ses frais sont ceux d'une concession.[/color]" % Jeu.adresse(c.lots.get(k, "")), 15))
	var pv: Dictionary = Jeu.prevision_concession(k, id)
	_texte_prevision(pv)
	var rv := En.rival(Jeu.world, c, id)
	if not rv.is_empty():
		panneau.add_child(U.texte("[color=#8c2f2f][b]%s veut aussi ce terrain[/b] : il part aux enchères.[/color]" % rv["qui"].name, 16))
	if maisons and not c.rachats.is_empty():
		panneau.add_child(U.texte("[color=#a33a2a]Vous démolissez déjà un îlot : un seul à la fois.[/color]", 16))
	var b := U.bouton_fort("Racheter et raser — " + Fmt.money(pv["prix"]) if maisons else ("Enchérir à partir de " if not rv.is_empty() else ("Ouvrir une deuxième concession ici — " if deuxieme else "Ouvrir une concession ici — ")) + Fmt.money(pv["prix"]), func():
			if not rv.is_empty():
				get_tree().call_group("principal", "enchere", id)
				return
			var r := Jeu.ouvrir_sur(id, k)
			if r.get("ok", false):
				carte.rachat = ""
				selection = k if not maisons else "lot:" + id
				rafraichir(), S.VERT)
	b.disabled = c.cash < pv["prix"] or (maisons and not c.rachats.is_empty())
	panneau.add_child(b)
	panneau.add_child(U.bouton("Voir la fiche du quartier", func(): selection = k; rafraichir()))
