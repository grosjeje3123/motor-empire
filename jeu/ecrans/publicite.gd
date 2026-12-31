# Fenêtre « Concessions », onglet « Publicité et image » (0.10a18 : séparé de la liste des concessions, où la
# publicité se perdait sous le portrait de la marque) : le budget de publicité en premier, les campagnes, puis ce que
# la ville pense de la marque.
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
	centre = _colonne(0, S.PAPIER_CLAIR)
	gauche = _colonne(470, S.PAPIER)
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
	_publicite()
	_image()


func _publicite() -> void:
	U.vider(centre)
	var c := Jeu.joueur
	centre.add_child(U.titre("Publicité", 26))
	var bp := U.panneau(S.PAPIER, 14)
	var vb := U.vbox(8)
	bp.add_child(vb)
	var hb := U.hbox(16)
	var tb := U.vbox(4)
	tb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tb.add_child(U.titre("Budget de publicité, par trimestre", 19))
	tb.add_child(U.texte("Il entretient la notoriété : sans publicité, elle retombe peu à peu. Il compte dans les charges de chaque trimestre.", 15))
	hb.add_child(tb)
	var pas := V._pas_a_pas(c.ad_budget, 5000, 0, 400000, func(v): Jeu.commande({"cmd": "set_ad_budget", "amount": v}, false))
	pas.custom_minimum_size.x = 380
	hb.add_child(pas)
	vb.add_child(hb)
	vb.add_child(V._note("Notoriété", c.awareness * 100, "Part des acheteurs qui connaissent votre marque. La publicité et les concessions la font monter."))
	centre.add_child(bp)
	var w := Jeu.world
	if w.campagnes_actives():
		_campagnes(c)
	else:
		centre.add_child(U.texte("[color=#6b5d4f]Les prix se règlent dans le [b]Catalogue[/b].[/color]", 15))


func _image() -> void:
	U.vider(gauche)
	var c := Jeu.joueur
	var h := U.hbox(10)
	h.add_child(Jeu.pastille(c, 44))
	h.add_child(U.titre("Image de " + c.name, 24, Jeu.encre(c)))
	gauche.add_child(h)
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
		ht.add_child(U.jauge(float(t[1]), Color("8a6a1f"), -1, 260, 10))
		gauche.add_child(ht)
	gauche.add_child(U.separateur())
	gauche.add_child(U.texte("[color=#6b5d4f]Les prix se règlent dans le [b]Catalogue[/b] : un prix vaut pour toutes vos concessions" + (", chacune pouvant accorder sa remise.[/color]" if Jeu.world.reseau_actif() else ".[/color]"), 15))
	gauche.add_child(U.bouton("Ouvrir le catalogue", func(): get_tree().call_group("principal", "aller", "catalogue"), "", 16))


## 0.16a4 : [ventes en plus, marge en plus] par trimestre si la campagne tournait aujourd'hui. Le calcul du moteur, avec et
## sans elle ; rien n'est changé.
func _effet(c: T.Company, type: String, cible: String) -> Array:
	var avant: Array = E.forecast(Jeu.world, c)
	c.campagnes.append({"type": type, "cible": cible, "reste": 1})
	var apres: Array = E.forecast(Jeu.world, c)
	c.campagnes.pop_back()
	return [D.psum(apres[0].values()) - D.psum(avant[0].values()), apres[1] - avant[1]]


## Règles 0.9g : les campagnes en cours, puis celles qu'on peut lancer (cible, durée, coût).
func _campagnes(c: T.Company) -> void:
	var w := Jeu.world
	centre.add_child(U.titre("Campagnes", 22))
	centre.add_child(P.parole("publicitaire", "« Une affiche fait connaître la marque dans toute la ville ; le journal touche les quartiers aisés ; pour un nouveau modèle, rien ne vaut un lancement. Je vous dis ce que chaque campagne rapporterait avant que vous signiez. »", 14, 52))
	if c.campagnes.is_empty():
		centre.add_child(U.texte("[color=#6b5d4f]Aucune campagne en cours. Une campagne s'ajoute au budget de publicité, pour un à quatre trimestres.[/color]", 14))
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
		if x["type"] == "television":
			h.add_child(U.bouton("Voir le spot", func(): get_tree().call_group("principal", "spot_tele"), "", 14))
		h.add_child(U.bouton("Arrêter", func(): Jeu.commande({"cmd": "campaign_stop", "index": i}); rafraichir(), "", 14))
		centre.add_child(h)
	centre.add_child(U.titre("Lancer une campagne", 19))
	var grille := GridContainer.new()                    # deux campagnes par rangée : moins à faire défiler
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 12)
	grille.add_theme_constant_override("v_separation", 12)
	centre.add_child(grille)
	for type in D.CAMPAGNES:
		var p: Dictionary = D.CAMPAGNES[type]
		if p.get("complet", false) and not w.suite_active():
			continue
		var boite := U.panneau(S.PAPIER, 10)
		boite.size_flags_horizontal = Control.SIZE_EXPAND_FILL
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
			grille.add_child(boite)
			continue
		if w.t < int(p.get("des_t", 0)):
			v.add_child(U.label("Pas avant octobre %d." % (D.START_YEAR + int(p["des_t"]) / 4), 14, S.ENCRE_DOUCE))
			grille.add_child(boite)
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
				rafraichir()
				if type == "television":
					get_tree().call_group("principal", "spot_tele"), "", 15)
		b.disabled = String(p["cible"]) != "aucune" and cible.item_count == 0
		h.add_child(b)
		v.add_child(h)
		# 0.16a4 : ce qu'on engage en tout, et ce que la campagne ferait vendre
		var bilan := U.texte("", 15)
		bilan.set_meta("campagne", type)
		var chiffrer := func(_k = 0):
			var n: int = duree.selected + 1
			var ef := _effet(c, type, cible.get_item_metadata(cible.selected) if cible.item_count > 0 else "")
			var net: float = ef[1] - float(p["cout"])
			bilan.text = "En tout : [b]%s[/b]. %s" % [Fmt.money(n * float(p["cout"])),
					("Environ %d vente%s de plus par trimestre, soit [color=%s][b]%s[/b][/color] une fois la campagne payée." % [int(round(ef[0])), "s" if ef[0] >= 1.5 else "", "#2f6b3a" if net >= 0.0 else "#a33a2a", ("+" if net > 0.0 else "") + Fmt.money(net)]) if ef[0] >= 0.5
					else "Peu de ventes tout de suite : elle travaille la notoriété."]
			if float(p.get("notoriete", 0.0)) > 0.0:
				bilan.text += " Notoriété : +%d point%s visés." % [int(round(100.0 * float(p["notoriete"]))), "s" if float(p["notoriete"]) >= 0.015 else ""]
		chiffrer.call()
		duree.item_selected.connect(chiffrer)
		cible.item_selected.connect(chiffrer)
		v.add_child(bilan)
		grille.add_child(boite)


