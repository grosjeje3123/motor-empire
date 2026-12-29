# Espace 4 — Production industrielle : l'usine, sa capacité et la fabrication de chaque modèle.
extends PanelContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Ex = preload("res://moteur/export.gd")
const Fmt = preload("res://moteur/fmt.gd")
const Us = preload("res://moteur/usine.gd")
const Chaine = preload("res://jeu/chaine.gd")
const O = preload("res://moteur/offres.gd")
const P = preload("res://jeu/personnages.gd")

var liste: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", S.vide(22))       # 0.11a3 : le papier est celui de la fenêtre
	liste = U.vbox(14)
	add_child(U.defilant(liste))
	Jeu.change.connect(func(): if visible: rafraichir())


## Quatre grands boutons (0.10) : chacun ouvre sa partie de l'usine, sous la chaîne et les chiffres du trimestre.
const SECTIONS := [["produire", "Production", "Ce que fabrique chaque modèle, en automatique ou à la main, et le parc des voitures neuves."],
		["chaine", "La chaîne", "Les cinq postes : qui retient les autres, les équipes, les machines, la cadence."],
		["usines", "Usines", "Agrandir l'usine, ou en bâtir une autre sur un terrain de la ville."],
		["moderniser", "Moderniser", "L'outillage : coût de revient plus bas, contre un chantier."],
		["agrandir", "Agrandir", "La capacité de l'usine : extension au trimestre suivant, ou vente de places."],
		["personnel", "Personnel", "Salaires, grèves, ce que dit le délégué."],
		["ateliers", "Ateliers", "Presses, peinture, piste d'essai, cantine, embranchement ferroviaire."]]
var section := "produire"


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	U.vider(liste)
	var c := Jeu.joueur
	var w := Jeu.world
	# 0.15a5 : les boutons d'abord ; l'atelier dessiné n'est là que pour ce qui s'y règle (produire, la chaîne)
	if not w.chaine and section in ["chaine", "usines"]:
		section = "produire"
	elif w.chaine and section == "agrandir":
		section = "usines"
	var units: Dictionary = Ex.demande(w, c)
	var prevu := 0.0
	for m in c.active_models():
		prevu += units.get(m, 0.0)
	var sel := U.hbox(10)
	for x in SECTIONS:
		if x[0] == "ateliers" and not w.regles_010():
			continue
		if x[0] in ["chaine", "usines"] and not w.chaine or x[0] == "agrandir" and w.chaine:
			continue                                 # 0.15a5 : « Usines » remplace « Agrandir » (anciennes sauvegardes : comme avant)
		var b := U.bouton(x[1], func(): section = x[0]; rafraichir(), x[2], 19)
		U.en_onglet(b, section == x[0])                # 0.16a4 : les mêmes onglets que les autres fenêtres
		b.custom_minimum_size = Vector2(160, 66)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sel.add_child(b)
	liste.add_child(sel)
	if section in ["produire", "chaine"] or not w.chaine:
		liste.add_child(_chaine(c, w))
	if section != "chaine":
		liste.add_child(_tableau(c, w, prevu))
	match section:
		"moderniser":
			_section_moderniser(c, w)
		"agrandir":
			_section_agrandir(c, w, prevu)
		"chaine":
			_section_chaine(c, w, units)
		"usines":
			_section_agrandir(c, w, prevu)
			_section_usines(c, w)
		"personnel":
			_section_personnel(c, w)
		"ateliers":
			_section_ateliers(c, w)
		_:
			_section_produire(c, w, units)


## Les chiffres du trimestre en grandes cases, et le directeur d'usine avec sa proposition du moment.
func _tableau(c: T.Company, w: T.World, prevu: float) -> Control:
	var h := U.hbox(14)
	var cases := U.hbox(10)
	var util: float = c.last.get("util", 0.0)
	var cout := 0.0
	var n := 0
	for m in c.active_models():
		cout += E.unit_cost(m.spec, c, w, m.cum_prod)
		n += 1
	var stock := 0
	for m in c.active_models():
		stock += m.stock
	var places := Us.places_parc(w, c) if w.chaine else 0
	var utile := E.capacite_utile(w, c, _volumes(c, w))
	for x in [["Capacité ce trimestre", "%d" % int(round(utile)) + ((" +%d" % c.pending_capacity) if c.pending_capacity else ""), "voitures par trimestre"],
			["Demande prévue", "%d" % int(round(prevu)), "voitures ce trimestre"],
			["Utilisation", "%d %%" % int(round(util * 100)), "au dernier trimestre"],
			["Coût de revient", Fmt.money(cout / maxi(1, n)) if n > 0 else "—", "moyen par voiture"],
			["En stock", "%d" % stock, "voitures" if places == 0 else "pour %d places de parc" % places]]:
		var p := U.panneau(S.PAPIER_CLAIR, 10)
		var v := U.vbox(0)
		p.add_child(v)
		v.add_child(U.label(x[0], 13, S.ENCRE_DOUCE, 600))
		v.add_child(U.titre(x[1], 24, S.NEGATIF if (x[0] == "Utilisation" and util > 0.97) or (x[0] == "En stock" and places > 0 and stock > places) else S.ENCRE))
		v.add_child(U.label(x[2], 12, S.ENCRE_DOUCE))
		p.custom_minimum_size.x = 150
		cases.add_child(p)
	h.add_child(cases)
	var prop := _proposition(c, w, prevu)
	var pv := U.vbox(6)
	pv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pv.add_child(P.parole("directeur_usine", "« %s »" % prop[0], 15, 64))
	if prop[1] != "":
		var b := U.bouton_fort(prop[1], prop[2], S.VERT, 16)
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		pv.add_child(b)
	h.add_child(pv)
	return h


## Ce que propose le directeur d'usine : [texte, bouton ("" si rien), action].
func _proposition(c: T.Company, w: T.World, prevu: float) -> Array:
	var util: float = c.last.get("util", 0.0)
	if c.pending_capacity > 0:
		return ["Le chantier d'agrandissement avance : %d places de plus au prochain trimestre." % c.pending_capacity, "", Callable()]
	if w.chaine:
		var trop := Us.debordement(w, c)
		if trop["n"] > 0:
			return ["Le parc déborde : %d voitures dorment dehors, et ça nous coûte %s ce trimestre. Il faut produire moins, vendre moins cher, ou agrandir le parc." % [trop["n"], Fmt.money(trop["cout"])], "Voir le parc", func(): section = "produire"; rafraichir()]
		var vol := _volumes(c, w)
		var g := Us.goulot(c, vol)
		if c.equipes.size() == 5 and Us.rendement(w, c, vol) < 0.95 * Us.cadence(c, "debit", 1.0) and g >= 0:
			return ["Le poste « %s » retient toute la chaîne : on ne sort que %d %% de ce que l'usine peut donner." % [_nom_poste(g), int(round(100 * Us.rendement(w, c, vol)))], "Régler la chaîne", func(): section = "chaine"; rafraichir()]
	if prevu * 1.1 > c.capacity:
		var n := 50 if prevu * 1.1 - c.capacity < 60 else 100
		if E.agrandissements_restants(w, c) > 0:
			n = clampi(int(ceil((prevu * 1.1 - c.capacity) / 100.0)) * 100, 100, E.pas_maxi_usine(w))
		if E.agrandissements_restants(w, c) == 0:
			if w.chaine:
				return ["Patron, la demande dépasse l'usine, et le terrain est plein. Il reste des terrains en ville pour en bâtir une autre.", "Voir les terrains", func(): section = "usines"; rafraichir()]
			return ["Patron, la demande dépasse l'usine, mais le terrain est plein : elle a fait tous ses agrandissements. Il faudra vendre un peu plus cher, ou racheter l'usine d'un concurrent.", "", Callable()]
		if n * D.CAPEX_UNIT <= c.cash:
			return ["Patron, avec %d voitures demandées l'usine ne suivra pas. Je peux lancer %d places de plus dès ce trimestre." % [int(round(prevu)), n],
					"Agrandir de %d places (%s)" % [n, Fmt.money(n * D.CAPEX_UNIT)], func(): Jeu.commande({"cmd": "change_capacity", "delta": n})]
		return ["La demande dépasse l'usine, mais la trésorerie ne permet pas d'agrandir : il faudra des clients patients.", "", Callable()]
	if w.offres_actives() and util > 0.85 and not O.permanente(w, c, "outillage").is_empty():
		return ["L'usine tourne bien. Si on modernisait l'outillage, chaque voiture nous coûterait moins cher.", "Voir la modernisation", func(): section = "moderniser"; rafraichir()]
	for i in c.models.size():
		var m: T.Model = c.models[i]
		if m.active() and not m.auto_prod and m.target + m.stock < 0.8 * float(Ex.demande(w, c).get(m, 0.0)):
			return ["La %s est réglée à la main, en dessous de la demande : en automatique, on n'en manquerait pas." % m.name,
					"Passer la %s en automatique" % m.name, func(): Jeu.commande({"cmd": "set_production", "model": i, "auto": true})]
	if util > 0.0 and util < 0.5 and c.capacity > 100:
		return ["L'usine tourne à moins de la moitié : ses frais fixes nous coûtent cher. On pourrait céder 50 places.",
				"Céder 50 places (récupère %s)" % Fmt.money(0.3 * 50 * D.CAPEX_UNIT), func(): Jeu.commande({"cmd": "change_capacity", "delta": -50})]
	if util <= 0.0:
		return ["La chaîne démarre : les premières voitures sortiront ce trimestre.", "", Callable()]
	return ["Tout tourne : %d %% de l'usine occupée au dernier trimestre." % int(round(util * 100)), "", Callable()]


# ----------------------------------------------------------------------------- la chaîne (0.15a5)
static func _nom_poste(i: int) -> String:
	return Us.p()["noms"][Us.POSTES[i]]


## Ce que l'usine va fabriquer : la demande prévue, ou l'objectif réglé à la main. Les postes sont jugés là-dessus.
func _volumes(c: T.Company, w: T.World) -> Dictionary:
	var units: Dictionary = Ex.demande(w, c)
	var out := {}
	for m in c.active_models():
		out[m] = float(units.get(m, 0.0)) if m.auto_prod else float(m.target)
	return out if D.psum(out.values()) > 0.0 else {}


func _section_chaine(c: T.Company, w: T.World, _units: Dictionary) -> void:
	var vol := _volumes(c, w)
	var debits := Us.debits(c, vol)
	var goulot := Us.goulot(c, vol)
	var parts := Us.repartition(c, vol)
	var a_la_main: bool = c.equipes.size() == 5
	var r := Us.rendement(w, c, vol)
	var tete := U.hbox(14)
	var t := U.titre("Cinq postes, %d équipes : le plus lent commande" % int(Us.p()["equipes"]), 22)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	var sortie := U.label("La chaîne sort %d voitures par trimestre (%d %%)" % [int(round(c.capacity * r)), int(round(100 * r))], 18, S.NEGATIF if r < 0.95 * Us.cadence(c, "debit", 1.0) else S.POSITIF, 700)
	sortie.set_meta("chaine_sortie", true)
	tete.add_child(sortie)
	liste.add_child(tete)
	liste.add_child(U.texte("Un utilitaire demande de la tôle et de la soudure, un coupé de la peinture et de la finition : quand la gamme change, le poste qui retient les autres change aussi.", 15))
	var h := U.hbox(12)
	liste.add_child(h)
	for i in 5:
		var pn := U.panneau(Color("f6dcd2") if i == goulot and a_la_main else S.PAPIER_CLAIR, 12)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pn.custom_minimum_size.x = 190
		pn.set_meta("poste", i)
		var v := U.vbox(6)
		pn.add_child(v)
		v.add_child(U.titre(_nom_poste(i), 18, S.NEGATIF if i == goulot and a_la_main else S.ENCRE))
		var d: float = debits[i] * (float(Us.p()["main"]) if a_la_main else 1.0)
		v.add_child(U.jauge(clampf(d * 66.0, 0.0, 100.0), S.NEGATIF if i == goulot and a_la_main else S.VERT, 66.0, 164, 14))
		v.add_child(U.label("débit %d %%" % int(round(100 * d)) + (" — il retient les autres" if i == goulot and a_la_main else ""), 14, S.NEGATIF if i == goulot and a_la_main else S.ENCRE_DOUCE))
		var e := U.hbox(6)
		var moins := U.bouton("−", _deplacer.bind(i, -1), "", 24)
		var plus := U.bouton("+", _deplacer.bind(i, 1), "", 24)
		for b in [moins, plus]:
			b.custom_minimum_size = Vector2(58, 58)
		moins.set_meta("equipe_moins", i)
		plus.set_meta("equipe_plus", i)
		var n := U.vbox(0)
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var nl := U.label(str(int(parts[i])) if a_la_main else Fmt.fr(parts[i], 1), 24, S.ENCRE, 700)
		nl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var ne := U.label("équipes", 12, S.ENCRE_DOUCE)
		ne.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		n.add_child(nl)
		n.add_child(ne)
		e.add_child(moins)
		e.add_child(n)
		e.add_child(plus)
		v.add_child(e)
		var cle: String = Us.POSTES[i]
		if c.machines.has(cle):
			v.add_child(U.texte("[color=#2f6b3a][b]%s[/b] : +%d %%[/color]" % [Us.p()["machines"][cle], int(round(100 * (float(Us.p()["machine"]["debit"]) - 1.0)))], 14))
		else:
			var prix := Us.prix_machine(w, c)
			var bm := U.bouton("%s\n%s" % [Us.p()["machines"][cle], Fmt.money(prix)], func(): Jeu.commande({"cmd": "chaine_machine", "poste": cle}), "Le poste va %d %% plus vite, pour toujours." % int(round(100 * (float(Us.p()["machine"]["debit"]) - 1.0))), 14)
			bm.custom_minimum_size = Vector2(0, 58)
			bm.set_meta("machine", cle)
			bm.disabled = prix > c.cash + maxf(0.0, c.credit_line() - c.debt)
			v.add_child(bm)
		h.add_child(pn)
	var bas := U.hbox(10)
	var lucien := P.nom("directeur_usine").get_slice(" ", 0)
	var auto := U.bouton_fort("%s répartit les équipes" % lucien, func(): Jeu.commande({"cmd": "chaine_equipes"}, false), S.VERT if not a_la_main else S.BARRE, 16)
	auto.set_meta("chaine_auto", true)
	var prop := U.bouton("Partir de sa proposition", func(): Jeu.commande({"cmd": "chaine_equipes", "equipes": Us.conseil(c, vol)}, false), "La meilleure répartition pour la gamme d'aujourd'hui ; à vous de la corriger quand elle changera.", 16)
	prop.set_meta("chaine_conseil", true)
	for b in [auto, prop]:
		b.custom_minimum_size.y = 58
		bas.add_child(b)
	bas.add_child(U.texte("[color=#6b5d4f]%s[/color]" % ("Réglée à la main, une chaîne équilibrée rend jusqu'à %d %% de mieux ; mal réglée, elle perd bien plus." % int(round(100 * (float(Us.p()["main"]) - 1.0))) if a_la_main
			else "%s suit la gamme tout seul et sort exactement la capacité. À la main, on peut faire un peu mieux… ou bien pire." % lucien), 15))
	bas.get_child(2).size_flags_horizontal = Control.SIZE_EXPAND_FILL
	liste.add_child(bas)
	liste.add_child(U.separateur())
	liste.add_child(U.titre("La cadence", 20))
	var hc := U.hbox(12)
	for x in [["douce", "10 % de voitures en moins, fiabilité +2, prestige +1. L'atelier est content."], ["", "Ni pressée, ni fignolée."], ["forcee", "12 % de voitures en plus, fiabilité −3, prestige −1. Le délégué viendra plus vite réclamer."]]:
		var nom: String = "Normale" if x[0] == "" else String(Us.p()["cadences"][x[0]]["nom"])
		var pn := U.vbox(4)
		pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var b := U.bouton_fort(nom, func(): Jeu.commande({"cmd": "chaine_cadence", "cadence": x[0]}, false), S.VERT if c.cadence == x[0] else S.BARRE, 17)
		b.custom_minimum_size.y = 58
		b.set_meta("cadence", x[0])
		pn.add_child(b)
		pn.add_child(U.texte(x[1], 14))
		hc.add_child(pn)
	liste.add_child(hc)


## Une équipe de plus à un poste, prise à celui qui a le plus d'avance ; une de moins, donnée au plus lent.
func _deplacer(i: int, sens: int) -> void:
	var c := Jeu.joueur
	var vol := _volumes(c, Jeu.world)
	var e: Array = c.equipes.duplicate() if c.equipes.size() == 5 else Us.conseil(c, vol)
	var essai := T.Company.new()
	essai.models = c.models
	essai.machines = c.machines
	essai.equipes = e
	var d := Us.debits(essai, vol)
	var autre := -1
	for k in 5:
		if k == i or (sens > 0 and e[k] <= 1):
			continue
		if autre < 0 or (d[k] > d[autre] if sens > 0 else d[k] < d[autre]):
			autre = k
	if autre < 0 or (sens < 0 and e[i] <= 1):
		return
	e[i] += sens
	e[autre] -= sens
	Jeu.commande({"cmd": "chaine_equipes", "equipes": e}, false)


# ----------------------------------------------------------------------------- le parc des voitures neuves (0.15a5)
func _parc(c: T.Company, w: T.World) -> void:
	if not w.chaine:
		return
	var places := Us.places_parc(w, c)
	var stock := Us.stock_total(c)
	var pn := U.panneau(S.PAPIER_CLAIR, 12)
	liste.add_child(pn)
	var h := U.hbox(18)
	pn.add_child(h)
	var dessin := _Parc.new()
	dessin.places = places
	dessin.stock = stock
	for m in c.active_models():
		if m.stock > 0:
			dessin.modeles.append([m.stock, Jeu.sprite_marque(c, m.spec.body, m)])
	dessin.set_meta("parc", true)
	dessin.garer()
	h.add_child(dessin)
	var v := U.vbox(6)
	v.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(v)
	v.add_child(U.titre("Le parc des voitures neuves", 20))
	v.add_child(U.ligne("Occupé", "%d voitures sur %d places" % [stock, places], S.NEGATIF if stock > places else S.ENCRE))
	var trop := Us.debordement(w, c)
	if trop["n"] > 0:
		v.add_child(U.texte("[color=#a33a2a][b]%d voitures dehors[/b] : %s ce trimestre, entre la location d'un terrain et la décote.[/color]" % [trop["n"], Fmt.money(trop["cout"])], 15))
	else:
		v.add_child(U.texte("Le parc grandit avec l'usine : %d %% de sa capacité. Une voiture qui n'y tient pas dort sur un terrain loué et perd de sa valeur." % int(round(100.0 * (float(Us.p()["parc"]["part"]) + float(Us.p()["parc"]["pas"]) * c.parc_plus))), 15))
	var b := U.hbox(8)
	var maxi_: int = int(Us.p()["parc"]["maxi"])
	var prix := Us.prix_parc(w, c)
	var ba := U.bouton_fort("Agrandir le parc : +%d places (%s)" % [int(D.rnd10(c.capacity * float(Us.p()["parc"]["pas"]))), Fmt.money(prix)] if c.parc_plus < maxi_ else "Le parc a pris toute la place", func(): Jeu.commande({"cmd": "parc_agrandir"}), S.VERT, 16)
	ba.disabled = c.parc_plus >= maxi_ or prix > c.cash + maxf(0.0, c.credit_line() - c.debt)
	ba.set_meta("parc_agrandir", true)
	var bg := U.bouton("Garnir le parc : %s" % ("oui" if c.lisser else "non"), func(): Jeu.commande({"cmd": "parc_garnir", "on": not c.lisser}, false), "Quand la demande faiblit, l'usine continue et remplit le parc ; il se videra au trimestre où elle ne suivra plus.", 16)
	bg.set_meta("parc_garnir", true)
	for x in [ba, bg]:
		x.custom_minimum_size.y = 58
		b.add_child(x)
	v.add_child(b)
	v.add_child(U.texte("[color=#6b5d4f]Garnir le parc : l'hiver, quand la demande faiblit, l'usine continue et stocke pour le printemps. Utile si elle manque de places aux beaux jours ; coûteux sinon.[/color]", 14))


## Le parc vu d'en haut : une place dessinée pour quelques vraies ; celles qui débordent sont au-delà de la clôture.
class _Parc extends Control:
	const U_ = preload("res://jeu/ui.gd")
	const COL := 10
	const RANGS := 3
	var places := 100
	var stock := 0
	var modeles: Array = []          # [nombre, chemin de l'image]

	func _ready() -> void:
		custom_minimum_size = Vector2(560, 190)
		size = custom_minimum_size
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	func _draw() -> void:
		var n := COL * RANGS
		var l := size.x / (COL + 2.4)
		var h := size.y / RANGS
		draw_rect(Rect2(0, 0, l * COL + 6, size.y), Color("8f8a80"))
		draw_rect(Rect2(l * COL + 14, 0, size.x - l * COL - 14, size.y), Color("9a8a68"))
		for r in RANGS:
			for k in COL + 1:
				draw_line(Vector2(3 + k * l, r * h + 6), Vector2(3 + k * l, r * h + h - 6), Color("e9e2d2"), 2.0)
		draw_rect(Rect2(1, 1, l * COL + 4, size.y - 2), Color("5a4a38"), false, 3.0)

	## Les voitures, posées une fois : le parc est redessiné à neuf à chaque visite de l'écran.
	func garer() -> void:
		var n := COL * RANGS
		var t := Vector2(560, 190)
		var l := t.x / (COL + 2.4)
		var h := t.y / RANGS
		var pleines := int(round(n * minf(1.0, float(stock) / maxf(1.0, places))))
		if stock > 0:
			pleines = maxi(1, pleines)
		var dehors := clampi(int(ceil(n * float(stock - places) / maxf(1.0, places))), 0, 6) if stock > places else 0
		var total := 0
		for m in modeles:
			total += int(m[0])
		var suite := []                    # chaque modèle à sa part du parc
		for m in modeles:
			for i in int(ceil((pleines + dehors) * float(m[0]) / maxf(1.0, total))):
				suite.append(m[1])
		for i in mini(suite.size(), pleines + dehors):
			var p := Vector2(3 + (i % COL) * l, (i / COL) * h) if i < pleines else Vector2(l * COL + 16 + ((i - pleines) % 2) * l * 1.05, ((i - pleines) / 2) * h)
			var c := Vector2(l * 1.16, l * 1.05)
			var at := AtlasTexture.new()
			at.atlas = load(suite[i])
			at.region = Rect2(34, 26, 320, 288)
			var r := TextureRect.new()
			r.texture = at
			r.material = Jeu.materiau_marque(Jeu.joueur, suite[i])
			r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			r.size = c
			r.position = p + Vector2(l, h) / 2.0 - c / 2.0
			r.mouse_filter = Control.MOUSE_FILTER_IGNORE
			r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			add_child(r)


# ----------------------------------------------------------------------------- les autres usines (0.15a5)
var _taille_site := {}               # terrain -> taille choisie


func _section_usines(c: T.Company, w: T.World) -> void:
	liste.add_child(U.separateur())
	liste.add_child(U.titre("Bâtir une autre usine", 22))
	liste.add_child(U.texte("Trois terrains en ville, à prendre avant les autres. Une usine réservée à une seule carrosserie la fabrique en série : %d %% moins cher." % int(round(100 * float(Us.p()["serie"]))), 15))
	var h := U.hbox(14)
	liste.add_child(h)
	for cle in Us.p()["sites"]:
		h.add_child(_carte_site(c, w, cle))


func _carte_site(c: T.Company, w: T.World, cle: String) -> Control:
	var s: Dictionary = Us.p()["sites"][cle]
	var pn := U.panneau(S.PAPIER_CLAIR, 12)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pn.custom_minimum_size.x = 330
	pn.set_meta("site", cle)
	var v := U.vbox(6)
	pn.add_child(v)
	var tete := U.hbox(8)
	var t := U.titre(s["nom"], 20)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tete.add_child(t)
	var voir := U.bouton("Voir", func(): get_tree().call_group("principal", "montrer_en_ville", "usine_site_" + cle), "Le terrain sur la carte", 14)
	voir.custom_minimum_size = Vector2(76, 48)
	tete.add_child(voir)
	v.add_child(tete)
	v.add_child(U.texte("%s. %s" % [String(s["ou"]).left(1).to_upper() + String(s["ou"]).substr(1), s["atout"]], 14))
	var qui := Us.occupant(w, cle)
	if qui == c:
		var u := Us.site(c, cle)
		v.add_child(U.ligne("Capacité", "%d voitures par trimestre" % int(u["places"]), S.ENCRE, 16))
		if int(u["reste"]) > 0:
			v.add_child(U.ligne("Chantier", "encore %d trimestre%s" % [int(u["reste"]), "s" if int(u["reste"]) > 1 else ""], S.POSITIF, 16))
			return pn
		v.add_child(U.label("Elle fabrique :", 14, S.ENCRE_DOUCE, 600))
		var g := GridContainer.new()
		g.columns = 2
		g.add_theme_constant_override("h_separation", 6)
		g.add_theme_constant_override("v_separation", 6)
		for corps in [""] + D.BODIES.keys():
			var b := U.bouton("Toute la gamme" if corps == "" else D.BODIES[corps].name, func(): Jeu.commande({"cmd": "usine_corps", "site": cle, "corps": corps}, false), "", 14)
			b.toggle_mode = true
			b.set_pressed_no_signal(String(u.get("corps", "")) == corps)
			b.custom_minimum_size = Vector2(148, 48)
			b.set_meta("usine_corps", [cle, corps])
			g.add_child(b)
		v.add_child(g)
		if String(u.get("corps", "")) != "" and E.replaced_by(c, u["corps"]) == null:
			v.add_child(U.texte("[color=#a33a2a]Aucune voiture de ce type en vente : cette usine ne sert à rien.[/color]", 14))
		var vente := U.bouton("Vendre cette usine", func(): Jeu.commande({"cmd": "usine_vendre", "site": cle}), "Récupère 30 % du prix. « Annuler » la reprend tant que le trimestre n'est pas joué.", 14)
		vente.custom_minimum_size.y = 48
		v.add_child(vente)
		return pn
	if qui != null:
		v.add_child(U.texte("[b]%s[/b] y a bâti son usine : %d voitures par trimestre." % [qui.name, int(Us.site(qui, cle)["places"])], 15))
		return pn
	var taille: int = int(_taille_site.get(cle, int(Us.p()["places"][0])))
	var ht := U.hbox(6)
	for n in Us.p()["places"]:
		var b := U.bouton("%d places" % int(n), func(): _taille_site[cle] = int(n); rafraichir(), "", 14)
		b.toggle_mode = true
		b.set_pressed_no_signal(int(n) == taille)
		b.custom_minimum_size = Vector2(98, 48)
		b.set_meta("site_taille", [cle, int(n)])
		ht.add_child(b)
	v.add_child(ht)
	var dv := Us.devis(w, c, cle, taille, E.part_ville(w, c))
	v.add_child(U.ligne("Terrain et usine", Fmt.money(dv["cout"]), S.ENCRE, 16))
	v.add_child(U.ligne("Chantier", "%d trimestres" % int(dv["delai"]), S.ENCRE, 16))
	v.add_child(U.ligne("Frais fixes", "+%s par trimestre" % Fmt.money(dv["frais"]), S.NEGATIF, 16))
	var trop_cher: bool = dv["possible"] and dv["cout"] > c.cash + maxf(0.0, c.credit_line() - c.debt)
	var bb := U.bouton_fort("Bâtir ici", func(): Jeu.commande({"cmd": "usine_batir", "site": cle, "places": taille}), S.VERT, 17)
	bb.set_meta("usine_batir", cle)
	bb.disabled = not dv["possible"] or trop_cher
	bb.custom_minimum_size.y = 58
	v.add_child(bb)
	if not dv["possible"]:
		v.add_child(U.texte("[color=#a33a2a]%s[/color]" % dv["raison"], 14))
	elif trop_cher:
		v.add_child(U.texte("[color=#a33a2a]Trésorerie et crédit insuffisants.[/color]", 14))
	return pn


func _section_agrandir(c: T.Company, w: T.World, prevu: float) -> void:
	var haut := U.hbox(24)
	liste.add_child(haut)
	var f := clampf(0.62 + 0.38 * (c.capacity - 100) / 200.0, 0.55, 1.2)
	haut.add_child(U.image("res://assets/plaques/usine.png", Vector2(250, 250) * (0.7 + 0.3 * f)))
	var info := U.vbox(6)
	info.custom_minimum_size.x = 500
	haut.add_child(info)
	info.add_child(U.titre("Votre usine", 22))
	info.add_child(U.ligne("Capacité", "%d voitures par trimestre" % (c.capacity - Us.places_sites(c))))
	if c.pending_capacity:
		info.add_child(U.ligne("Extension commandée", "+%d au prochain trimestre" % c.pending_capacity, S.POSITIF))
	var util: float = c.last.get("util", 0.0)
	info.add_child(U.ligne("Utilisation au dernier trimestre", "%d %%" % int(round(util * 100))))
	info.add_child(U.jauge(util * 100, S.NEGATIF if util > 0.97 else S.VERT, -1, 480, 14))
	info.add_child(U.ligne("Frais fixes de l'usine" if c.sites.is_empty() else "Frais fixes de toutes vos usines", "%s par trimestre" % Fmt.money(E.frais_usine(w, c))))
	info.add_child(U.ligne("Demande prévue ce trimestre", "%d voitures" % int(round(prevu))))
	if prevu * 1.1 > c.capacity:
		info.add_child(U.texte("[color=#a33a2a]La demande dépasse ce que l'usine peut fournir : des clients repartiront sans voiture.[/color]", 16))
	elif prevu < 0.5 * c.capacity:
		info.add_child(U.texte("[color=#8c6a2a]L'usine tourne à moins de la moitié de sa capacité : ses frais fixes pèsent sur vos comptes.[/color]", 16))
	info.add_child(U.separateur())
	info.add_child(U.titre("Agrandir ou réduire", 19))
	info.add_child(U.texte("Une extension coûte %s par voiture de capacité et sert au trimestre suivant : le chantier se voit sur la carte, et la ville bâtit des logements pour les ouvriers. Une réduction rapporte 30 %% du prix du neuf." % Fmt.money(D.CAPEX_UNIT), 16))
	# 0.10a21 : trois agrandissements au plus sur le terrain de l'usine (les concurrents aussi), puis boutons grisés
	var restants := E.agrandissements_restants(w, c)
	if restants >= 0:
		var faits: int = c.agrandissements
		info.add_child(U.ligne("Agrandissements", ("%d sur %d — le terrain est plein" % [faits, faits]) if restants == 0 else ("%d sur %d (encore %d possible%s)" % [faits, faits + restants, restants, "s" if restants > 1 else ""]),
				S.NEGATIF if restants == 0 else S.ENCRE))
		if w.chaine and w.complet():        # 0.16a1 : la commune en accorde d'autres avec les années
			var ps: Dictionary = D.REGLES_010.get("essor", {})
			var suite: Array = (ps.get("permis", []) as Array).filter(func(t): return int(t) > w.t)
			var trop: bool = w.t >= 40 and E.part_ville(w, c) > float(ps.get("permis_part", 1.0))
			info.add_child(U.texte("[color=#8c6a2a]%s[/color]" % (("Vous vendez plus de %d %% des voitures de la ville : la commune ne vous accorde pas les agrandissements qu'elle donne aux autres depuis 1960." % int(100 * float(ps["permis_part"]))) if trop
					else (("La commune en accordera un de plus à chacun en %d." % (D.START_YEAR + int(suite[0]) / 4)) if not suite.is_empty() else "")), 15))
	var b := U.hbox(8)
	# 0.10a21 : trois agrandissements au plus, donc des tranches qui comptent (règles plus anciennes : +50 ou +100)
	for n in ([100, 200, 300] if restants >= 0 else [50, 100]):
		var bt := U.bouton_fort("+%d (%s)" % [n, Fmt.money(n * D.CAPEX_UNIT)], func(): Jeu.commande({"cmd": "change_capacity", "delta": n}), S.VERT, 17)
		bt.disabled = n * D.CAPEX_UNIT > c.cash or restants == 0
		if restants == 0:
			bt.tooltip_text = "Le terrain de l'usine est plein : elle a fait tous ses agrandissements."
		b.add_child(bt)
	var red := U.bouton("−50 (récupère %s)" % Fmt.money(0.3 * 50 * D.CAPEX_UNIT), func(): Jeu.commande({"cmd": "change_capacity", "delta": -50}))
	red.disabled = c.capacity - Us.places_sites(c) - 50 < 50
	b.add_child(red)
	info.add_child(b)


## 0.15a3 (jeu complet) : le choix industriel de 1962 — moderniser l'usine, ou en construire une seconde ; un seul des
## deux, une fois pour toutes. Chaque carte dit ce que ça coûte, ce que ça change et, s'il y a lieu, pourquoi c'est refusé.
func _choix_industriel(c: T.Company, w: T.World) -> void:
	var p: Dictionary = D.REGLES_010.get("industrie", {})
	if not w.complet() or p.is_empty() or w.t < int(p["des_t"]) - 4:
		return
	var tt := U.titre("Le choix industriel", 22)
	tt.set_meta("industrie", true)
	liste.add_child(tt)
	if c.industrie != "":
		var nom: String = "L'usine modernisée" if c.industrie == "moderne" else "La seconde usine"
		liste.add_child(U.texte("[b]%s[/b] : %s" % [nom, ("encore %d trimestre%s de travaux." % [c.industrie_reste, "s" if c.industrie_reste > 1 else ""]) if c.industrie_reste > 0
				else ("assemblage −%d %%, frais fixes −%d %%." % [int(round(100 * (1.0 - float(p["moderne"]["main_oeuvre"])))), int(round(100 * (1.0 - float(p["moderne"]["fixe"]))))] if c.industrie == "moderne"
				else "%d voitures de plus par trimestre." % int(p["seconde"]["places"]))], 16))
		liste.add_child(U.separateur())
		return
	liste.add_child(U.texte("Rééquiper toute l'usine : un grand chantier, une fois pour toutes. Vos concurrents y pensent aussi." if w.chaine
			else "Un seul des deux chantiers, et c'est définitif. Vos concurrents font leur choix aussi.", 16))
	var h := U.hbox(16)
	liste.add_child(h)
	for quoi in (["moderne"] if w.chaine else ["moderne", "seconde"]):          # 0.15a5 : les autres usines se bâtissent sur les terrains de la carte
		var tm := E.industrie_termes(w, c, quoi)
		var pn := U.panneau(S.PAPIER_CLAIR, 12)
		pn.custom_minimum_size.x = 470
		var v := U.vbox(6)
		pn.add_child(v)
		v.add_child(U.titre(p[quoi]["nom"], 19))
		if quoi == "moderne":
			v.add_child(U.texte("Chaque voiture demande moins d'heures : assemblage −%d %%, frais fixes de l'usine −%d %%. La capacité ne change pas." % [
					int(round(100 * (1.0 - float(p["moderne"]["main_oeuvre"])))), int(round(100 * (1.0 - float(p["moderne"]["fixe"]))))], 15))
		else:
			v.add_child(U.texte("%d voitures de plus par trimestre, hors du terrain actuel, qui garde ses agrandissements. La préfecture la refuse à qui vend plus de %d %% des voitures de la ville (vous : %d %%)." % [
					int(p["seconde"]["places"]), int(round(100 * float(p["part_maxi"]))), int(round(100 * E.part_ville(w, c)))], 15))
		if tm.has("cout"):
			v.add_child(U.ligne("Coût", Fmt.money(tm["cout"]), S.ENCRE, 16))
			v.add_child(U.ligne("Travaux", "%d trimestres" % int(tm["delai"]) + (", %d %% de l'usine à l'arrêt" % int(round(100 * float(p["moderne"]["immobilise"]))) if quoi == "moderne" else ""), S.ENCRE, 16))
			v.add_child(U.ligne("Frais fixes", ("+" if tm["frais"] > 0.0 else "") + Fmt.money(tm["frais"]) + " par trimestre", S.NEGATIF if tm["frais"] > 0.0 else S.POSITIF, 16))
		var trop_cher: bool = tm["possible"] and tm["cout"] > c.cash + maxf(0.0, c.credit_line() - c.debt)
		var b := U.bouton_fort(p[quoi]["nom"], func(): Jeu.commande({"cmd": "industrie", "choix": quoi}); rafraichir(), S.VERT, 17)
		b.set_meta("industrie_choix", quoi)
		b.disabled = not tm["possible"] or trop_cher
		b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		v.add_child(b)
		if not tm["possible"]:
			v.add_child(U.texte("[color=#a33a2a]%s[/color]" % tm["raison"], 15))
		elif trop_cher:
			v.add_child(U.texte("[color=#a33a2a]Trésorerie et crédit insuffisants.[/color]", 15))
		h.add_child(pn)
	liste.add_child(U.separateur())


func _section_moderniser(c: T.Company, w: T.World) -> void:
	_choix_industriel(c, w)
	var haut := U.hbox(24)
	liste.add_child(haut)
	_decisions(haut, c, w)
	if not w.offres_actives():
		liste.add_child(U.texte("La modernisation de l'outillage n'existe pas dans cette partie.", 16))
	if c.chantier_t >= 0 and c.chantier_t == w.t - 1:
		liste.add_child(U.texte("[color=#6b5d4f]Chantier d'outillage au dernier trimestre : %d %% de l'usine était immobilisé.[/color]" % int(round(100 * c.chantier_part)), 15))
	if c.outillage_n > 0:
		var couvert := mini(c.outillage_cap, c.capacity)
		if couvert >= c.capacity:
			liste.add_child(U.texte("Outillage modernisé %d fois : coût de revient −%s %% sur toute l'usine." % [c.outillage_n, Fmt.fr(100.0 * (1.0 - c.outillage_eff()), 1)], 15))
		else:
			liste.add_child(U.texte("Outillage modernisé %d fois sur %d des %d places : coût de revient −%s %% (ce serait −%s %% avec toute l'usine équipée)." % [
					c.outillage_n, couvert, c.capacity, Fmt.fr(100.0 * (1.0 - c.outillage_eff()), 1), Fmt.fr(100.0 * (1.0 - c.outillage), 1)], 15))


## Règles 0.10 : les ateliers de l'usine, bâtis une fois chacun.
func _section_ateliers(c: T.Company, w: T.World) -> void:
	liste.add_child(P.parole("directeur_usine", "« Chaque atelier se paie une fois et sert pour toujours : à vous de choisir ce qui manque le plus à la maison. »", 15, 64))
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 16)
	grille.add_theme_constant_override("v_separation", 12)
	for k in D.REGLES_010["ateliers"]:
		if String(k).begins_with("doc"):
			continue
		var a: Dictionary = D.REGLES_010["ateliers"][k]
		var pn := U.panneau(S.PAPIER_CLAIR, 12)
		var v := U.vbox(6)
		pn.add_child(v)
		pn.custom_minimum_size.x = 470
		v.add_child(U.titre(a["nom"], 19))
		v.add_child(U.texte(a["effet"], 15))
		if c.ateliers.has(k):
			v.add_child(U.texte("[color=#2f6b3a][b]Bâti.[/b][/color]", 15))
		else:
			var prix := E.prix_atelier(w, k)
			var b := U.bouton_fort("Bâtir (%s)" % Fmt.money(prix), func(): Jeu.commande({"cmd": "build_workshop", "kind": k}), S.VERT, 16)
			b.disabled = prix > c.cash + maxf(0.0, c.credit_line() - c.debt) or c.capacity <= 0
			b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			v.add_child(b)
		grille.add_child(pn)
	liste.add_child(grille)


func _section_personnel(c: T.Company, w: T.World) -> void:
	var g := U.vbox(8)
	liste.add_child(g)
	g.add_child(U.ligne("Salaires", "indice %d (100 en 1950)" % int(round(100 * E.wage(w.t)))))
	g.add_child(U.ligne("Frais fixes de l'usine (personnel et entretien)", "%s par trimestre" % Fmt.money(E.frais_usine(w, c))))
	if c.greve_t >= 0 and c.greve_t == w.t - 1:
		g.add_child(U.texte("[color=#a33a2a]Grève au dernier trimestre : l'usine a perdu %d %% de sa capacité et autant du stock est resté bloqué.[/color]" % int(round(100 * float(D.OFFRES["revendication"]["greve"]))), 15))
	g.add_child(P.parole("delegue", "« %s »" % P.etat("delegue", Jeu), 15, 64))
	g.add_child(U.texte("[color=#6b5d4f]Quand l'usine tourne fort une année bénéficiaire, le délégué vient demander une prime : la refuser, c'est risquer la grève.[/color]", 14))


func _section_produire(c: T.Company, w: T.World, units: Dictionary) -> void:
	_parc(c, w)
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
	liste.add_child(U.texte("[i]Le coût unitaire baisse avec la production cumulée (apprentissage) et monte avec les salaires. Un stock coûte 2 % de sa valeur par trimestre.[/i]", 15))


## La chaîne animée : les modèles s'y suivent au prorata de ce que l'usine fabrique, à la cadence du trimestre.
func _chaine(c: T.Company, w: T.World) -> Control:
	var ch := Chaine.new()
	ch.couleur = Jeu.peinture()
	var file := []
	var series := []                 # 0.11a6 : la ligne de chaque voiture de la file (rendus 3D de profil)
	var total := 0.0
	var parts := []
	var units: Dictionary = Ex.demande(w, c)
	for m in c.active_models():
		var n: float = float(m.last.get("prod", 0)) if m.last.has("prod") else units.get(m, 0.0)
		if not m.auto_prod:
			n = maxf(n, float(m.target))
		parts.append([m.spec.body, maxf(n, 0.0), Jeu.marque_sprite(c, m)])
		total += maxf(n, 0.0)
	if total <= 0.0:
		for m in c.active_models():
			file.append(m.spec.body)
			series.append(Jeu.marque_sprite(c, m))
	else:
		# fabrication par séries : un modèle occupe toute la chaîne un moment (au moins six voitures de suite, assez
		# pour la remplir), puis le suivant ; la longueur des séries suit la production
		for p in parts:
			if p[1] <= 0.0:
				continue
			for k in maxi(6, int(round(24.0 * p[1] / total))):
				file.append(p[0])
				series.append(p[2])
	if file.is_empty():
		file = ["berline"]
		series = ["moderne"]
	ch.file = file
	ch.series = series
	if w.chaine and c.equipes.size() == 5:
		ch.goulot = Us.goulot(c, _volumes(c, w))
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
		# 0.16a4 : le trimestre en cours seulement ; l'utilisation du trimestre passé a sa case, en dessous
		ch.legende = "Ce trimestre : %d voitures prévues, pour %d places" % [int(round(total)), int(round(E.capacite_utile(w, c, _volumes(c, w))))]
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
			txt += " [color=#a33a2a]Trop tard pour s'y retrouver avant la fin de %d.[/color]" % Jeu.annee_fin()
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
