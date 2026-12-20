# Fenêtre « Concessions » : la marque (notoriété, réputation, publicité), le réseau du joueur, celui des concurrents.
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
var droite: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	gauche = _colonne(430, S.PAPIER)
	centre = _colonne(0, S.PAPIER_CLAIR)
	droite = _colonne(470, S.PAPIER)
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
	_concurrents()


func _marque() -> void:
	U.vider(gauche)
	var c := Jeu.joueur
	var h := U.hbox(10)
	h.add_child(Jeu.pastille(c, 44))
	h.add_child(U.titre(c.name, 28, Jeu.encre(c)))
	gauche.add_child(h)
	# 0.10a5 : tout ce qu'on possède en ville, sur une page
	gauche.add_child(U.bouton("Registre des établissements…", func(): get_tree().call_group("principal", "registre"), "Usine, concessions, annexes, et les adresses de vos interlocuteurs : chacun se montre sur la carte.", 15))
	gauche.add_child(V._note("Notoriété", c.awareness * 100, "Part des acheteurs qui connaissent votre marque. La publicité et les concessions la font monter."))
	gauche.add_child(V._note("Réputation", c.reputation, "Elle suit la fiabilité des voitures vendues."))
	var img := "populaire" if c.image < 0.85 else ("haut de gamme" if c.image > 1.25 else "milieu de gamme")
	gauche.add_child(U.ligne("Image de marque", img))
	# 0.10a9 : la personnalité de la marque, lue dans ce qu'elle a fait (un portrait, sans effet sur les ventes)
	var traits: Array = Jeu.personnalite(c)
	var forts := traits.duplicate()
	forts.sort_custom(func(a, b): return a[1] > b[1])
	gauche.add_child(U.texte("La marque passe pour [b]%s[/b] et [b]%s[/b]." % [String(forts[0][0]).to_lower(), String(forts[1][0]).to_lower()], 15))
	for t in traits:
		var ht := U.hbox(8)
		var lt := U.label(t[0], 14, S.ENCRE_DOUCE)
		lt.custom_minimum_size.x = 110
		ht.add_child(lt)
		ht.add_child(U.jauge(float(t[1]), Color("8a6a1f"), -1, 220, 10))
		gauche.add_child(ht)
	gauche.add_child(U.separateur())
	gauche.add_child(U.titre("Publicité", 21))
	gauche.add_child(U.texte("Budget par trimestre. Il entretient la notoriété : sans publicité, elle retombe peu à peu.", 15))
	gauche.add_child(V._pas_a_pas(c.ad_budget, 5000, 0, 400000, func(v): Jeu.commande({"cmd": "set_ad_budget", "amount": v}, false)))
	if Jeu.world.campagnes_actives():
		_campagnes(c)
	if Jeu.world.pot_de_vin_actif():
		_maire(c)
	if Jeu.world.coups_actifs():
		gauche.add_child(U.separateur())
		gauche.add_child(U.titre("Service de sécurité", 21))
		gauche.add_child(U.texte("Gardiens, coffres, enquêtes à l'embauche : les coups bas de vos concurrents réussissent bien moins souvent (quatre fois sur dix de leurs chances) et sont deux fois plus souvent découverts. Ils visent surtout le constructeur le mieux valorisé : à engager quand vous prenez la tête. [b]%s par trimestre.[/b]" % Fmt.money(K.cout_securite(Jeu.world)), 15))
		var cs := CheckBox.new()
		cs.text = "Service engagé" if c.securite else "Engager un service de sécurité"
		cs.focus_mode = Control.FOCUS_NONE
		cs.button_pressed = c.securite
		cs.add_theme_font_size_override("font_size", 17)
		cs.toggled.connect(func(on): Jeu.commande({"cmd": "set_security", "on": on}))
		gauche.add_child(cs)
	gauche.add_child(U.separateur())
	gauche.add_child(U.texte("[color=#6b5d4f]Les prix se règlent dans le [b]Catalogue[/b] : un prix vaut pour toutes vos concessions" + (", chacune pouvant accorder sa remise.[/color]" if Jeu.world.reseau_actif() else ".[/color]"), 15))
	gauche.add_child(U.bouton("Ouvrir le catalogue", func(): get_tree().call_group("principal", "aller", "catalogue"), "", 16))


## Règles 0.9g : l'enveloppe au maire.
func _maire(c: T.Company) -> void:
	var w := Jeu.world
	var p := D.POT_DE_VIN
	gauche.add_child(U.separateur())
	gauche.add_child(U.titre("Le maire", 21))
	if E.en_faveur(w, c):
		gauche.add_child(U.texte("Jacques Morel vous est acquis jusqu'à la fin du %s : terrains de la commune [b]−%d %%[/b], loyers des concessions [b]−%d %%[/b]. Chaque trimestre, la presse peut l'apprendre (%d chances sur 100) : amende de %s, réputation en baisse, et la faveur s'arrête." % [
				"T%d %d" % [c.faveur_t % 4 + 1, 1950 + c.faveur_t / 4], int(round(100 * float(p["remise_terrain"]))), int(round(100 * float(p["remise_frais"]))), int(round(100 * float(p["scandale"]))), Fmt.money(float(p["amende"]))], 15))
		return
	gauche.add_child(U.texte("Une enveloppe de [b]%s[/b], et la mairie vous facilite la vie pendant %d trimestres : terrains de la commune moins chers de %d %%, loyers des concessions allégés de %d %%. Chaque trimestre, %d chances sur 100 que la presse l'apprenne : amende de %s, réputation en baisse, fin de la faveur." % [
			Fmt.money(float(p["cout"])), int(p["duree"]), int(round(100 * float(p["remise_terrain"]))), int(round(100 * float(p["remise_frais"]))), int(round(100 * float(p["scandale"]))), Fmt.money(float(p["amende"]))], 15))
	var b := U.bouton("Glisser une enveloppe au maire — " + Fmt.money(float(p["cout"])), func():
		if Jeu.commande({"cmd": "bribe"})["ok"]:
			rafraichir(), "", 16)
	b.disabled = w.t - c.enveloppe_t < int(p.get("delai", 4))
	if b.disabled:
		b.tooltip_text = "Le maire ne veut pas vous revoir avant un an."
	gauche.add_child(b)


## Règles 0.9g : les campagnes en cours, puis celles qu'on peut lancer (cible, durée, coût).
func _campagnes(c: T.Company) -> void:
	var w := Jeu.world
	gauche.add_child(U.separateur())
	gauche.add_child(U.titre("Campagnes", 21))
	gauche.add_child(P.parole("publicitaire", "« Une affiche fait connaître la marque dans toute la ville ; le journal touche les quartiers aisés ; pour un nouveau modèle, rien ne vaut un lancement. Je vous dis ce que chaque campagne rapporterait avant que vous signiez. »", 14, 52))
	if c.campagnes.is_empty():
		gauche.add_child(U.texte("[color=#6b5d4f]Aucune campagne en cours. Une campagne s'ajoute au budget ci-dessus, pour un à quatre trimestres.[/color]", 14))
	for i in c.campagnes.size():
		var x: Dictionary = c.campagnes[i]
		var p: Dictionary = D.CAMPAGNES[x["type"]]
		var h := U.hbox(8)
		var t := String(p["nom"])
		if x["cible"] != "":
			t += " — " + (D.DISTRICT[x["cible"]].name if D.DISTRICT.has(x["cible"]) else x["cible"])
		var l := U.label("%s · encore %d trim. · %s" % [t, int(x["reste"]), Fmt.money(float(p["cout"]))], 15, S.ENCRE, 600)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(l)
		h.add_child(U.bouton("Arrêter", func(): Jeu.commande({"cmd": "campaign_stop", "index": i}); rafraichir(), "", 14))
		gauche.add_child(h)
	gauche.add_child(U.titre("Lancer une campagne", 17))
	for type in D.CAMPAGNES:
		var p: Dictionary = D.CAMPAGNES[type]
		var boite := U.panneau(S.PAPIER_CLAIR, 8)
		var v := U.vbox(4)
		boite.add_child(v)
		var hh := U.hbox(8)
		var nom := U.label(String(p["nom"]), 16, S.ENCRE, 700)
		nom.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		nom.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		hh.add_child(nom)
		hh.add_child(U.label(Fmt.money(float(p["cout"])) + " / trim.", 15, S.ENCRE_DOUCE, 600))
		v.add_child(hh)
		v.add_child(U.texte("[color=#6b5d4f]%s[/color]" % p["texte"], 13))
		if w.year() < int(p.get("annee", 0)):
			v.add_child(U.label("Pas avant %d." % int(p["annee"]), 14, S.ENCRE_DOUCE))
			gauche.add_child(boite)
			continue
		var h := U.hbox(6)
		var cible := OptionButton.new()
		cible.focus_mode = Control.FOCUS_NONE
		match String(p["cible"]):
			"modele":
				for m in c.active_models():
					cible.add_item(m.name)
					cible.set_item_metadata(cible.item_count - 1, m.base_name)
			"quartier":
				for k in E.dealer_keys(c):
					cible.add_item(D.DISTRICT[k].name)
					cible.set_item_metadata(cible.item_count - 1, k)
		if cible.item_count > 0:
			h.add_child(cible)
		var duree := OptionButton.new()
		duree.focus_mode = Control.FOCUS_NONE
		for n in range(1, int(p.get("duree_max", 4)) + 1):
			duree.add_item("%d trim." % n)
		duree.select(duree.item_count - 1)
		h.add_child(duree)
		h.add_child(U.etire())
		var b := U.bouton("Lancer", func():
			var o := {"cmd": "campaign_start", "type": type, "duree": duree.selected + 1}
			if cible.item_count > 0:
				o["cible"] = cible.get_item_metadata(cible.selected)
			if Jeu.commande(o)["ok"]:
				rafraichir(), "", 15)
		b.disabled = String(p["cible"]) != "aucune" and cible.item_count == 0
		h.add_child(b)
		v.add_child(h)
		gauche.add_child(boite)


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


func _concurrents() -> void:
	U.vider(droite)
	droite.add_child(U.titre("Vos concurrents", 24))
	for r in Jeu.rivaux():
		var h := U.hbox(8)
		h.add_child(Jeu.pastille(r, 26))
		h.add_child(U.titre(r.name, 20, Jeu.encre(r)))
		droite.add_child(h)
		if r.bankrupt:
			droite.add_child(U.texte("[i]En faillite : ses terrains sont de nouveau à vendre.[/i]", 15))
			droite.add_child(U.separateur())
			continue
		droite.add_child(U.texte("[color=#6b5d4f][i]%s[/i][/color]" % V.PROFILS.get(r.name, ""), 14))
		droite.add_child(U.ligne("Notoriété", "%d %%" % int(round(r.awareness * 100))))
		droite.add_child(U.texte("[b]Concessions :[/b] " + ", ".join(E.dealer_keys(r).map(func(k): return D.DISTRICT[k].name)), 15))
		var noms := []
		for m in r.active_models():
			noms.append("%s (%s)" % [m.name, Fmt.money(m.price)])
		droite.add_child(U.texte("[b]Gamme :[/b] " + (", ".join(noms) if not noms.is_empty() else "aucun modèle"), 15))
		if Jeu.world.coups_actifs():
			droite.add_child(U.bouton("Ouvrir son dossier…", func(): get_tree().call_group("principal", "_dossier", r), "Ce qu'on sait de lui, et ce qu'on peut tenter contre lui.", 15))
		droite.add_child(U.separateur())
