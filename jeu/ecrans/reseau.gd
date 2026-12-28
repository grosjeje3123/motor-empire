# Fenêtre « Concessions », onglet « Vos concessions » : le réseau du joueur, quartier par quartier.
# 0.10a18 : la publicité, l'image de la marque et les concurrents ont leurs onglets (publicite.gd, concurrents.gd).
extends HBoxContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const P = preload("res://jeu/personnages.gd")
const Fmt = preload("res://moteur/fmt.gd")
const V = preload("res://jeu/ecrans/ville.gd")
const K = preload("res://moteur/coups.gd")
const R = preload("res://moteur/reseau.gd")

var gauche: VBoxContainer
var centre: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	gauche = _colonne(400, S.PAPIER)
	centre = _colonne(0, S.PAPIER_CLAIR)
	Jeu.change.connect(rafraichir)
	rafraichir()


func _colonne(largeur: float, fond: Color) -> VBoxContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(fond, S.BORD, 0, 0, 18))
	if largeur > 0:
		p.custom_minimum_size.x = largeur
	else:
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := U.vbox(10)
	p.add_child(U.defilant(v))
	add_child(p)
	return v


func rafraichir() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not Jeu.en_cours():
		return
	_marque()
	_reseau()


## Colonne de gauche : la marque en bref, et les raccourcis vers ce qui se règle ailleurs.
func _marque() -> void:
	U.vider(gauche)
	var c := Jeu.joueur
	var h := U.hbox(10)
	h.add_child(Jeu.pastille(c, 44))
	h.add_child(U.titre(c.name, 28, Jeu.encre(c)))
	gauche.add_child(h)
	gauche.add_child(V._note("Notoriété", c.awareness * 100, "Part des acheteurs qui connaissent votre marque. La publicité et les concessions la font monter."))
	gauche.add_child(U.ligne("Publicité", ("%s par trimestre" % Fmt.money(c.ad_budget)) if c.ad_budget > 0 else "aucune", S.ENCRE if c.ad_budget > 0 else S.NEGATIF))
	if not c.campagnes.is_empty():
		gauche.add_child(U.ligne("Campagnes en cours", str(c.campagnes.size())))
	gauche.add_child(U.bouton_fort("Régler la publicité  →", func(): get_tree().call_group("principal", "aller", "publicite"), S.VERT, 16))
	gauche.add_child(U.separateur())
	# 0.10a5 : tout ce qu'on possède en ville, sur une page
	gauche.add_child(U.bouton("Registre des établissements…", func(): get_tree().call_group("principal", "registre"), "Usine, concessions, annexes, et les adresses de vos interlocuteurs : chacun se montre sur la carte.", 15))
	gauche.add_child(U.texte("[color=#6b5d4f]Les prix se règlent dans le [b]Catalogue[/b] : un prix vaut pour toutes vos concessions" + (", chacune pouvant accorder sa remise.[/color]" if Jeu.world.reseau_actif() else ".[/color]"), 15))
	gauche.add_child(U.bouton("Prix de vente", func(): get_tree().call_group("principal", "aller", "catalogue"), "", 16))


func _voir(selection: String) -> void:
	get_tree().call_group("principal", "montrer_en_ville", selection)


func _reseau() -> void:
	U.vider(centre)
	var c := Jeu.joueur
	var w := Jeu.world
	centre.add_child(U.titre("Vos concessions", 26))
	centre.add_child(U.texte(("Une concession par quartier, d'autres si un terrain s'y libère. " if w.annexes_actives() else "Une concession par quartier. ") + "Chacune vend aussi aux quartiers voisins que son emplacement lui amène.", 15))
	if w.reseau_actif() and not c.halls.is_empty():
		_tableau(c, w)
	var total := 0.0
	for k in c.dealers:
		if w.reseau_actif() and c.halls.has(k):
			continue                                # 0.16a4 : dans le tableau
		var d: D.District = D.DISTRICT[k]
		var id: String = Jeu.lot_de(c, k)
		var p := U.panneau(S.PAPIER, 12)
		var v := U.vbox(4)
		p.add_child(v)
		var h := U.hbox(10)
		h.add_child(U.titre(d.name, 20))
		h.add_child(U.label(Jeu.adresse(id), 15, S.ENCRE_DOUCE))
		h.add_child(U.etire())
		h.add_child(U.bouton("Voir dans la ville", _voir.bind("lot:" + id), "", 15))
		v.add_child(h)
		for a in c.annexes:                            # règles 0.9g : les concessions en plus du quartier
			if a["q"] == k:
				var ha := U.hbox(10)
				ha.add_child(U.label("   + concession en plus : " + Jeu.adresse(a["lot"]), 15, S.ENCRE_DOUCE))
				ha.add_child(U.etire())
				ha.add_child(U.bouton("Voir", _voir.bind("lot:" + a["lot"]), "", 14))
				v.add_child(ha)
		var vc: Dictionary = Jeu.ventes_concession(c, k)
		var frais := E.dealer_fixed(d, w.t)
		total += frais
		var bl: Dictionary = vc.get("bilan", {})
		if vc.get("nouvelle", false):
			v.add_child(U.ligne("Ventes", "premier bilan au prochain trimestre"))
		elif vc["marque"] > 0.5:
			v.add_child(U.ligne("Ventes du dernier trimestre" + (" (estimation)" if vc.get("estimation", false) else ""), "%d voitures sur %d" % [int(round(vc["ventes"])), int(round(vc["marque"]))]))
			if c.last.get("units", 0) > 0:
				var net: float = vc["ventes"] * Jeu.marge_detail(c) - frais
				v.add_child(U.ligne("Marge estimée, frais déduits", ("+" if net >= 0 else "") + Fmt.money(net), S.POSITIF if net >= 0 else S.NEGATIF))
		v.add_child(U.ligne("Loyer et personnel", "%s par trimestre" % Fmt.money(frais)))
		centre.add_child(p)
	if c.dealers.is_empty():
		centre.add_child(U.texte("[i]Aucune concession pour l'instant.[/i]", 16))
	var libres := []
	for d in D.DISTRICTS:
		if not c.dealers.has(d.key):
			libres.append(d)
	if not libres.is_empty():
		centre.add_child(U.separateur())
		centre.add_child(U.titre("Quartiers sans concession", 20))
		for d in libres:
			var h := U.hbox(10)
			var n: int = E.free_lots(w, d.key).size()
			for x in [[U.label(d.name, 17, S.ENCRE, 600), 190], [U.label("%d terrain%s à vendre" % [n, "s" if n > 1 else ""] if n > 0 else "aucun terrain libre", 16, S.ENCRE_DOUCE), 200]]:
				x[0].custom_minimum_size.x = x[1]
				h.add_child(x[0])
			h.add_child(U.bouton("Chercher un terrain", _voir.bind(d.key), "", 15))
			centre.add_child(h)


# ----------------------------------------------------------------------------- le tableau des concessions (0.16a4)
## Une ligne par concession, les mêmes colonnes pour toutes : on compare d'un coup d'œil. En bas, les ventes que les
## concessions n'expliquent pas (acheteurs hors de portée, flottes, étranger), et le total, qui est celui du catalogue.
const LARGEURS := [190, 82, 208, 178, 78, 176, 196]


func _case(contenu: Control, i: int, droite := false) -> Control:
	contenu.custom_minimum_size.x = LARGEURS[i]
	contenu.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	if contenu is Label:
		contenu.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		contenu.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if droite else HORIZONTAL_ALIGNMENT_LEFT
	return contenu


func _deux(haut: String, bas: String, i: int, couleur: Color = S.ENCRE, droite := false) -> Control:
	var v := U.vbox(0)
	var a := U.label(haut, 17, couleur, 700)
	var b := U.label(bas, 15, S.ENCRE_DOUCE)
	for l in [a, b]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if droite else HORIZONTAL_ALIGNMENT_LEFT
	v.add_child(a)
	if bas != "":
		v.add_child(b)
	return _case(v, i)


## Les ventes de chaque concession, en voitures entières. Le moteur les partage en fractions ; arrondies une à une, elles
## pouvaient dépasser d'une voiture le total de la marque : la moins proche de son arrondi rend alors la sienne.
func _ventes_entieres(c: T.Company) -> Dictionary:
	var out := {}
	var reste := {}
	var somme := 0
	for k in c.dealers:
		var bl: Dictionary = Jeu.ventes_concession(c, k).get("bilan", {})
		var x: float = float(bl.get("total", 0.0))
		out[k] = int(round(x))
		reste[k] = float(out[k]) - x
		somme += out[k]
	while somme > int(round(float(c.last.get("units", 0)))) and somme > 0:
		var pire := ""
		for k in out:
			if out[k] > 0 and (pire == "" or reste[k] > reste[pire]):
				pire = k
		if pire == "":
			break
		out[pire] -= 1
		reste[pire] -= 1.0
		somme -= 1
	return out


func _tableau(c: T.Company, w: T.World) -> void:
	var tete := U.hbox(18)
	var noms := ["Concession", "Ventes", "Résultat", "Hall", "Remise", "Atelier" if w.apres_vente_actif() else "", ""]
	for i in noms.size():
		tete.add_child(_case(U.label(noms[i], 15, S.ENCRE_DOUCE, 600), i, i in [1, 2]))
	var mt := MarginContainer.new()
	mt.add_theme_constant_override("margin_left", 13)
	mt.add_child(tete)
	centre.add_child(mt)
	var n_modeles: int = c.active_models().size()
	var vendues := _ventes_entieres(c)
	var servies := 0
	var bilan_fait := false
	for k in c.dealers:
		if not c.halls.has(k):
			continue
		var d: D.District = D.DISTRICT[k]
		var id: String = Jeu.lot_de(c, k)
		var hl: Dictionary = c.halls[k]
		var vc: Dictionary = Jeu.ventes_concession(c, k)
		var bl: Dictionary = vc.get("bilan", {})
		var frais := E.dealer_fixed(d, w.t)
		var p := U.panneau(S.PAPIER, 12)
		p.set_meta("concession", k)
		var h := U.hbox(18)
		p.add_child(h)
		var annexes: Array = c.annexes.filter(func(a): return a["q"] == k)
		h.add_child(_deux(d.name, Jeu.adresse(id) + ("" if annexes.is_empty() else " ; et %s" % ", ".join(annexes.map(func(a): return Jeu.adresse(a["lot"])))), 0))
		if vc.get("nouvelle", false) or bl.is_empty():
			h.add_child(_deux("—", "premier bilan au prochain trimestre", 1, S.ENCRE, true))
			h.add_child(_deux("—", "%s de loyer et personnel" % Fmt.money(frais), 2, S.ENCRE, true))
		else:
			bilan_fait = true
			servies += int(vendues[k])
			p.set_meta("vendues", int(vendues[k]))
			h.add_child(_deux("%d" % int(vendues[k]), "voitures", 1, S.ENCRE, true))
			h.add_child(_deux(("+" if bl["resultat"] >= 0 else "") + Fmt.money(bl["resultat"]), "après %s de loyer et personnel" % Fmt.money(frais), 2, S.POSITIF if bl["resultat"] >= 0 else S.NEGATIF, true))
		var absents: int = n_modeles - (hl["vitrine"] as Array).size()
		var exposes: Array = R.exposes(c, k).map(func(m): return m.name)
		h.add_child(_deux(", ".join(exposes) if not exposes.is_empty() else "vide", ("%d modèle%s sur catalogue seulement" % [absents, "s" if absents > 1 else ""]) if absents > 0
				else "%d places%s" % [int(hl["places"]), "" if hl["auto"] else ", tenu à la main"], 3, S.NEGATIF if absents > 0 else S.ENCRE))
		h.add_child(_case(U.label(("%d %%" % int(round(100 * float(hl["remise"])))) if float(hl["remise"]) > 0 else "aucune", 16), 4))
		if w.apres_vente_actif():
			var at: Dictionary = c.last.get("ateliers", {}).get(k, {})
			if hl.get("atelier", false):
				h.add_child(_deux("ouvert", ("tarif %s" % String(D.APRES_VENTE["tarifs"][hl["tarif"]]["nom"]).to_lower()) + ("" if at.is_empty() else ", %s" % (("+" if at["resultat"] >= 0 else "") + Fmt.money(at["resultat"]))), 5))
			else:
				h.add_child(_deux("aucun", "%s voitures %s autour" % [Fmt.entier(int(round(E.atelier(w, c, k)["parc"]))), c.name], 5, S.ENCRE_DOUCE))
		else:
			h.add_child(_case(Control.new(), 5))
		var hb := U.hbox(8)
		hb.add_child(U.bouton("Voir", _voir.bind("lot:" + id), "La montrer dans la ville.", 16))
		var bg := U.bouton_fort("Gérer…", func(): get_tree().call_group("principal", "_concession", k), S.BARRE, 16)
		bg.custom_minimum_size = Vector2(120, S.HAUT_BOUTON)
		hb.add_child(bg)
		h.add_child(_case(hb, 6))
		centre.add_child(p)
	if not bilan_fait:
		return
	var autres := []
	var detail: float = float(c.last.get("units", 0))
	var ailleurs: int = int(round(detail)) - servies
	if ailleurs > 0:
		autres.append("%d à des acheteurs venus de quartiers sans concession" % ailleurs)
	if int(c.last.get("fleet_units", 0)) > 0:
		autres.append("%d aux flottes" % int(c.last["fleet_units"]))
	if int(c.last.get("export_units", 0)) > 0:
		autres.append("%d à l'étranger" % int(c.last["export_units"]))
	var tout: int = int(round(detail)) + int(c.last.get("fleet_units", 0)) + int(c.last.get("export_units", 0))
	var lt := U.texte("[b]%d voitures vendues[/b] au dernier trimestre : %d par vos concessions%s." % [tout, servies, "" if autres.is_empty() else ", " + ", ".join(autres)], 16)
	lt.set_meta("ventes_reconciliees", tout)
	centre.add_child(lt)
