# Espace 1 — Ville et implantation commerciale : la carte, les quartiers, les concessions.
extends HBoxContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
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


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	var gauche := U.vbox(0)
	gauche.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	add_child(gauche)
	carte = Carte.new()
	carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	carte.size_flags_vertical = Control.SIZE_EXPAND_FILL
	gauche.add_child(carte)
	var pb := PanelContainer.new()
	pb.add_theme_stylebox_override("panel", S.boite(Color("2a2420"), Color("4a3d33"), 1, 0, 12))
	bandeau = U.texte("", 16)
	bandeau.add_theme_color_override("default_color", S.PAPIER_FONCE)
	bandeau.custom_minimum_size.y = 74
	pb.add_child(bandeau)
	gauche.add_child(pb)

	var droite := PanelContainer.new()
	droite.add_theme_stylebox_override("panel", S.boite(S.PAPIER, S.BORD, 0, 0, 18))
	droite.custom_minimum_size.x = 410
	add_child(droite)
	panneau = U.vbox(10)
	droite.add_child(U.defilant(panneau))

	carte.quartier_choisi.connect(_quartier)
	carte.usine_choisie.connect(func(u): selection = u; rafraichir())
	carte.vide_choisi.connect(func(): selection = ""; rafraichir())
	carte.lot_choisi.connect(_lot_choisi)
	Jeu.change.connect(rafraichir)
	rafraichir()


func _quartier(k: String) -> void:
	if mode_fondation and carte.zoom < 0.15:
		carte.viser_quartier(k, 0.17)       # on s'approche : les terrains du quartier deviennent faciles à toucher
	selection = k
	rafraichir()


## Fondation : choisit (ou retire) un terrain libre. Un terrain par quartier, deux quartiers.
func choisir_terrain(id: String) -> void:
	var q: String = carte.ville.parcelle(id).get("quartier", "")
	if q == "" or Jeu.occupant(id) != null:
		return
	if lots_choisis.get(q, "") == id:
		lots_choisis.erase(q)
		choisis.erase(q)
	else:
		if not lots_choisis.has(q) and choisis.size() >= 2:
			lots_choisis.erase(choisis.pop_front())
		lots_choisis[q] = id
		if not choisis.has(q):
			choisis.append(q)
	carte.lots_fondation = choisis.map(func(k): return lots_choisis[k])
	carte.surlignes = choisis.duplicate()
	fondation_change.emit(choisis)
	selection = q
	rafraichir()


## Supplément à payer à la fondation pour les terrains choisis (au-delà d'une concession ordinaire).
func supplement_fondation() -> float:
	var s := 0.0
	for q in lots_choisis:
		if D.LOTS.has(lots_choisis[q]):
			s += maxf(0.0, D.LOTS[lots_choisis[q]].cost - D.DEALER_OPEN)
	return s


func rafraichir() -> void:
	if not is_inside_tree() or not Jeu.en_cours():
		return
	_bandeau()
	U.vider(panneau)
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
	for i in range(maxi(0, j.size() - 3), j.size()):
		lignes.append("[color=#b08a3e]%s[/color]  %s" % [j[i][0], j[i][1]])
	if lignes.is_empty():
		lignes.append("[i]Les nouvelles du marché automobile s'afficheront ici à chaque trimestre.[/i]")
	bandeau.text = "\n".join(lignes)


# ----------------------------------------------------------------------------- vue d'ensemble de la marque
func _marque() -> void:
	var c := Jeu.joueur
	panneau.add_child(U.titre("La ville", 26))
	panneau.add_child(U.texte("Six quartiers, six clientèles. Cliquez sur un quartier pour voir ce que veulent ses habitants, " +
			"qui leur vend des voitures et ce que rapporterait une concession. Glissez pour déplacer la carte, molette pour zoomer.", 16))
	panneau.add_child(U.separateur())
	if not Jeu.fondee():
		return
	panneau.add_child(U.titre("Votre marque", 21))
	panneau.add_child(_note("Notoriété", c.awareness * 100, "Part des acheteurs qui connaissent votre marque. La publicité et les concessions la font monter."))
	panneau.add_child(_note("Réputation", c.reputation, "Elle suit la fiabilité des voitures vendues."))
	var img := "populaire" if c.image < 0.85 else ("haut de gamme" if c.image > 1.25 else "milieu de gamme")
	panneau.add_child(U.ligne("Image de marque", img))
	panneau.add_child(U.ligne("Concessions", "%d sur 6 quartiers" % c.dealers.size()))
	panneau.add_child(U.separateur())
	panneau.add_child(U.titre("Publicité", 19))
	panneau.add_child(U.texte("Budget par trimestre. Il entretient la notoriété : sans publicité, elle retombe peu à peu.", 15))
	panneau.add_child(_pas_a_pas(c.ad_budget, 5000, 0, 400000, func(v): Jeu.commande({"cmd": "set_ad_budget", "amount": v}, false)))
	for r in Jeu.rivaux():
		panneau.add_child(U.separateur())
		var h := U.hbox(8)
		h.add_child(U.pastille(Jeu.couleur(r), Jeu.initiale(r), 24))
		h.add_child(U.titre("Concurrent : " + r.name, 19, Jeu.couleur(r)))
		panneau.add_child(h)
		if r.bankrupt:
			panneau.add_child(U.texte("[i]En faillite : ses terrains sont de nouveau à vendre.[/i]", 15))
			continue
		panneau.add_child(U.texte("[color=#6b5d4f][i]%s[/i][/color]" % PROFILS.get(r.name, ""), 14))
		panneau.add_child(U.ligne("Notoriété", "%d %%" % int(round(r.awareness * 100))))
		panneau.add_child(U.ligne("Concessions", ", ".join(E.dealer_keys(r).map(func(k): return D.DISTRICT[k].name))))
		var noms := []
		for m in r.active_models():
			noms.append("%s (%s)" % [m.name, Fmt.money(m.price)])
		panneau.add_child(U.texte("[b]Gamme :[/b] " + (", ".join(noms) if not noms.is_empty() else "aucun modèle"), 15))


func _note(nom: String, v: float, aide: String) -> Control:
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


func _pas_a_pas(valeur: float, pas: float, mini: float, maxi: float, appliquer: Callable) -> Control:
	var h := U.hbox(6)
	var moins := U.bouton("−", func(): appliquer.call(maxf(mini, valeur - pas)))
	var plus := U.bouton("+", func(): appliquer.call(minf(maxi, valeur + pas)))
	moins.custom_minimum_size.x = 44
	plus.custom_minimum_size.x = 44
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
	panneau.add_child(U.titre("Quartier " + d.name.to_lower(), 26))
	panneau.add_child(U.texte("[i]%s[/i]" % PORTRAITS.get(k, ""), 16))
	panneau.add_child(U.ligne("Acheteurs de voiture neuve", "%s par trimestre" % Fmt.entier(d.buyers(w.t) * w.demand)))
	panneau.add_child(U.ligne("Prix qu'ils jugent normal", Fmt.money(d.budget(w.t))))
	panneau.add_child(U.separateur())
	panneau.add_child(U.titre("Ce qui compte pour eux", 18))
	var poids := []
	for i in D.ATTRS.size():
		poids.append([d.w[i], D.ATTR_LABEL[D.ATTRS[i]]])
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
			h.add_child(U.pastille(Jeu.couleur(comp), Jeu.initiale(comp), 20))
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
		h.add_child(U.pastille(Jeu.couleur(comp), Jeu.initiale(comp), 20))
		h.add_child(U.label(comp.name + (" : présente" if comp.dealers.has(k) else " : absente"), 17))
		panneau.add_child(h)
	if Jeu.fondee() and not mode_fondation:
		var frais := E.dealer_fixed(d, w.t)
		if c.dealers.has(k):
			panneau.add_child(U.texte("Votre concession coûte environ [b]%s[/b] par trimestre (loyer et personnel)." % Fmt.money(frais), 16))
			var id_c: String = c.lots.get(k, "")
			if id_c != "":
				panneau.add_child(U.bouton("Voir votre concession", func(): selection = "lot:" + id_c; rafraichir()))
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
		return
	panneau.add_child(U.texte("[color=#6b5d4f]Touchez un terrain sur la carte ou dans cette liste. Chaque adresse a sa portée et son prix.[/color]", 14))
	var c := Jeu.joueur
	for t in libres:
		var id: String = t["id"]
		var a: Dictionary = carte.ville.parcelle(id)
		var boite := U.panneau(S.PAPIER_CLAIR if lots_choisis.get(k, "") != id else Color("f3e3a6"), 10)
		var v := U.vbox(4)
		boite.add_child(v)
		var atouts := []
		for cle in ATOUTS:
			if a.get(cle, false):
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
			var extra: float = maxf(0.0, D.LOTS[id].cost - D.DEALER_OPEN) if D.LOTS.has(id) else 0.0
			var prix := U.label("Compris dans la fondation" if extra < 1.0 else "Supplément : " + Fmt.money(extra), 15, S.ENCRE if extra < 1.0 else S.BORDEAUX, 600)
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
			var b := U.bouton("Ouvrir ici", func():
				var r := Jeu.ouvrir_sur(id, k)
				if r.get("ok", false):
					selection = "lot:" + id
					rafraichir())
			b.disabled = c.cash < pv.get("prix", 0.0)
			h.add_child(b)
		h.add_child(U.bouton("Voir", func(): carte.viser(carte.ville.centre_parcelle(a), maxf(carte.zoom, 0.3)); selection = "lot:" + id if not mode_fondation else selection; rafraichir()))
		v.add_child(h)
		panneau.add_child(boite)


# ----------------------------------------------------------------------------- une usine
func _usine(usage: String) -> void:
	var c: T.Company = Jeu.entreprise_usine(usage)
	if c == null:
		return
	var du_joueur := c == Jeu.joueur
	panneau.add_child(U.titre(("Votre usine" if du_joueur else "Usine " + c.name), 26, Jeu.couleur(c)))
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
		panneau.add_child(U.texte("La production, les stocks et l'agrandissement de l'usine se règlent dans l'onglet [b]Production[/b].", 16))
		var b := U.bouton("Ouvrir la production", func(): get_tree().call_group("principal", "aller", "production"))
		panneau.add_child(b)
	else:
		panneau.add_child(U.texte("%s produit pour sa propre gamme. Une usine qui grandit annonce souvent de nouveaux modèles." % c.name, 16))


# ----------------------------------------------------------------------------- un terrain de concession
func _lot_choisi(id: String) -> void:
	if mode_fondation and Jeu.occupant(id) == null:
		choisir_terrain(id)
		return
	selection = "lot:" + id
	rafraichir()


const ATOUTS := {"sur_route": "Sur une route principale", "angle": "À un carrefour ou à l'angle du quartier",
		"face_mairie": "Face à la mairie", "face_mer": "Face à la mer"}


func _nom_terrain(id: String) -> String:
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
	for m in modeles:
		var h := U.hbox(10)
		h.add_child(U.image(Jeu.sprite_marque(occ, m.spec.body), Vector2(150, 104)))
		var v := U.vbox(0)
		v.add_child(U.label(m.name, 17, S.ENCRE, 600))
		var detail := "%s · %s" % [D.BODIES[m.spec.body].name, Fmt.money(m.price)]
		v.add_child(U.label(detail, 15, S.ENCRE_DOUCE))
		if m.last.has("sold"):
			v.add_child(U.label("%d vendues au dernier trimestre%s" % [int(m.last.get("sold", 0)), " (toutes concessions)" if occ.dealers.size() > 1 else ""], 14, S.ENCRE_DOUCE))
		h.add_child(v)
		panneau.add_child(h)
	panneau.add_child(U.separateur())
	var vc: Dictionary = Jeu.ventes_concession(occ, k)
	if vc["marque"] > 0.5:
		panneau.add_child(U.titre("Ventes du dernier trimestre", 18))
		panneau.add_child(U.ligne("Par cette concession", "%d voitures" % int(round(vc["ventes"]))))
		panneau.add_child(U.ligne("Toute la marque", "%d voitures" % int(round(vc["marque"]))))
		if not vc["quartiers"].is_empty():
			panneau.add_child(U.texte("[color=#6b5d4f]Elle est la concession %s la plus proche pour : %s.[/color]" % [occ.name,
					", ".join(vc["quartiers"].map(func(q): return D.DISTRICT[q].name))], 14))
		panneau.add_child(U.separateur())
	var frais := E.dealer_fixed(d, w.t)
	panneau.add_child(U.ligne("Loyer et personnel", "%s par trimestre" % Fmt.money(frais)))
	if a_moi:
		if vc["marque"] > 0.5 and occ.last.get("units", 0) > 0:
			var marge_u: float = (occ.last.get("revenue", 0.0) - occ.last.get("cogs", 0.0) - occ.last.get("sales", 0.0) - occ.last.get("warranty", 0.0)) / maxf(1.0, Jeu.ventes_totales(occ))
			var net: float = vc["ventes"] * marge_u - frais
			panneau.add_child(U.ligne("Marge de ses ventes, frais déduits", ("+" if net >= 0 else "") + Fmt.money(net), S.POSITIF if net >= 0 else S.NEGATIF))
		if not mode_fondation and Jeu.fondee():
			panneau.add_child(U.bouton("Fermer la concession", func():
				var r := Jeu.commande({"cmd": "dealer_close", "district": k})
				if r.get("ok", false):
					selection = k
					rafraichir(), "Sa valeur comptable restante est perdue."))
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
	panneau.add_child(U.titre("Terrain à vendre" if occ == null else "Concession " + occ.name, 26, S.ENCRE if occ == null else Jeu.couleur(occ)))
	panneau.add_child(U.ligne("Quartier", d.name))
	var atouts := []
	for cle in ATOUTS:
		if a.get(cle, false):
			atouts.append(ATOUTS[cle])
	atouts.append("À %s de la mairie" % ("%d îlots" % int(round(a.get("distance_centre", 0.0))) if a.get("distance_centre", 0.0) >= 1.5 else "deux pas"))
	panneau.add_child(U.texte("[b]Emplacement :[/b]\n· " + "\n· ".join(atouts), 16))
	if D.LOTS.has(id):
		var l = D.LOTS[id]
		panneau.add_child(U.ligne("Prix du terrain et de la concession", Fmt.money(l.cost)))
		panneau.add_child(U.titre("Clients à portée", 18))
		panneau.add_child(U.texte("[color=#6b5d4f]Part des acheteurs de chaque quartier qui peuvent venir jusqu'à cette concession (s'ils connaissent la marque). Un bon emplacement attire aussi les quartiers voisins ; le centre-ville attire un peu tout le monde.[/color]", 14))
		panneau.add_child(_portee(id))
		if l.vitrine:
			panneau.add_child(U.texte("[b]Vitrine :[/b] une concession %s fait connaître la marque dans toute la ville (notoriété +%d points visés)." % [_nom_terrain(id), int(round(100 * D.LOT_VITRINE))], 15))
	panneau.add_child(U.separateur())
	if occ != null:
		_concession(id, k, occ)
		return
	if mode_fondation:
		var choisi: bool = lots_choisis.get(k, "") == id
		panneau.add_child(U.bouton_fort("Retirer ce terrain" if choisi else "Choisir ce terrain", func(): choisir_terrain(id), S.VERT))
		return
	if not Jeu.fondee():
		return
	if c.dealers.has(k):
		panneau.add_child(U.texte("Vous avez déjà une concession dans ce quartier (%s) : une seule par quartier." % _nom_terrain(c.lots.get(k, "")), 16))
		return
	var pv: Dictionary = Jeu.prevision_concession(k, id)
	_texte_prevision(pv)
	var b := U.bouton_fort("Ouvrir une concession ici — " + Fmt.money(pv["prix"]), func():
			var r := Jeu.ouvrir_sur(id, k)
			if r.get("ok", false):
				selection = k
				rafraichir(), S.VERT)
	b.disabled = c.cash < pv["prix"]
	panneau.add_child(b)
	panneau.add_child(U.bouton("Voir la fiche du quartier", func(): selection = k; rafraichir()))
