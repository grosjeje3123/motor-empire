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
	gauche.add_child(U.bouton("Ouvrir le catalogue", func(): get_tree().call_group("principal", "aller", "catalogue"), "", 16))


func _voir(selection: String) -> void:
	get_tree().call_group("principal", "montrer_en_ville", selection)


func _reseau() -> void:
	U.vider(centre)
	var c := Jeu.joueur
	var w := Jeu.world
	centre.add_child(U.titre("Vos concessions", 26))
	centre.add_child(U.texte(("Une concession par quartier, et d'autres si un terrain s'y libère. " if w.annexes_actives() else "Une concession par quartier. ") + "Chacune vend aussi aux quartiers voisins que son emplacement lui amène" + (", n'expose que ce que son hall peut contenir et peut accorder sa remise." if w.reseau_actif() else "."), 15))
	var total := 0.0
	for k in c.dealers:
		var d: D.District = D.DISTRICT[k]
		var id: String = Jeu.lot_de(c, k)
		var p := U.panneau(S.PAPIER, 12)
		var v := U.vbox(4)
		p.add_child(v)
		var h := U.hbox(10)
		h.add_child(U.titre(d.name, 20))
		h.add_child(U.label(V._nom_terrain(id), 15, S.ENCRE_DOUCE))
		h.add_child(U.etire())
		h.add_child(U.bouton("Voir dans la ville", _voir.bind("lot:" + id), "", 15))
		v.add_child(h)
		for a in c.annexes:                            # règles 0.9g : les concessions en plus du quartier
			if a["q"] == k:
				var ha := U.hbox(10)
				ha.add_child(U.label("   + concession en plus : " + V._nom_terrain(a["lot"]), 15, S.ENCRE_DOUCE))
				ha.add_child(U.etire())
				ha.add_child(U.bouton("Voir", _voir.bind("lot:" + a["lot"]), "", 14))
				v.add_child(ha)
		var vc: Dictionary = Jeu.ventes_concession(c, k)
		var frais := E.dealer_fixed(d, w.t)
		total += frais
		var bl: Dictionary = vc.get("bilan", {})
		if w.reseau_actif() and c.halls.has(k):
			# règles 0.9b : bilan exact de la concession, son hall, sa remise
			var hl: Dictionary = c.halls[k]
			if vc.get("nouvelle", false) or bl.is_empty():
				v.add_child(U.ligne("Ventes", "premier bilan au prochain trimestre"))
			else:
				v.add_child(U.ligne("Ventes du dernier trimestre", "%d voitures sur %d" % [int(round(bl["total"])), int(round(vc["marque"]))]))
				v.add_child(U.ligne("Résultat, loyer et personnel déduits", ("+" if bl["resultat"] >= 0 else "") + Fmt.money(bl["resultat"]), S.POSITIF if bl["resultat"] >= 0 else S.NEGATIF))
			var n_modeles: int = c.active_models().size()
			var exposes: Array = R.exposes(c, k).map(func(m): return m.name)
			var hall: String = ", ".join(exposes) if not exposes.is_empty() else "vide"
			v.add_child(U.ligne("Hall de %d places%s" % [int(hl["places"]), "" if hl["auto"] else " (tenu à la main)"], hall,
					S.NEGATIF if n_modeles > hl["vitrine"].size() else S.ENCRE))
			if n_modeles > hl["vitrine"].size():
				v.add_child(U.texte("[color=#a33a2a]%d modèle%s sur catalogue seulement.[/color]" % [n_modeles - hl["vitrine"].size(), "s" if n_modeles - hl["vitrine"].size() > 1 else ""], 14))
			v.add_child(U.ligne("Remise locale", ("%d %%" % int(round(100 * float(hl["remise"])))) if float(hl["remise"]) > 0 else "aucune"))
			if w.apres_vente_actif():
				var at: Dictionary = c.last.get("ateliers", {}).get(k, {})
				if hl.get("atelier", false):
					var txt_at := "ouvert, tarif %s" % String(D.APRES_VENTE["tarifs"][hl["tarif"]]["nom"]).to_lower()
					if not at.is_empty():
						txt_at += " ; %s au dernier trimestre" % (("+" if at["resultat"] >= 0 else "− ") + Fmt.money(absf(at["resultat"])))
					v.add_child(U.ligne("Atelier", txt_at))
				else:
					v.add_child(U.ligne("Atelier", "aucun ; %s voitures %s dans ses quartiers" % [Fmt.entier(int(round(E.atelier(w, c, k)["parc"]))), c.name], S.ENCRE_DOUCE))
			var hg := U.hbox(10)
			hg.add_child(U.label("Loyer et personnel : %s par trimestre" % Fmt.money(frais), 15, S.ENCRE_DOUCE))
			hg.add_child(U.etire())
			hg.add_child(U.bouton_fort("Gérer la concession…", func(): get_tree().call_group("principal", "_concession", k), S.BARRE, 15))
			v.add_child(hg)
			centre.add_child(p)
			continue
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
			h.add_child(U.label(d.name, 17, S.ENCRE, 600))
			h.add_child(U.label("%d terrain%s à vendre" % [n, "s" if n > 1 else ""] if n > 0 else "aucun terrain libre", 15, S.ENCRE_DOUCE))
			h.add_child(U.etire())
			h.add_child(U.bouton("Chercher un terrain", _voir.bind(d.key), "", 15))
			centre.add_child(h)


