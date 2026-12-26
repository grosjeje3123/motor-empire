# Fenêtre « Commerce », onglet « À l'étranger » (0.15a7) : un pays par carte — ce qu'on y aime, ce que la douane y coûte,
# ce que votre gamme y vendrait, puis ce que l'agence a rapporté (moteur/export.gd).
extends MarginContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Ex = preload("res://moteur/export.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Fmt = preload("res://moteur/fmt.gd")

## Drapeaux : [bandes debout ?, couleurs] ; la Suisse a sa croix.
const DRAPEAUX := {"belgique": [true, ["1d1a17", "e0b73a", "b23a32"]], "allemagne": [false, ["1d1a17", "b23a32", "e0b73a"]],
		"italie": [true, ["2f7a4a", "f2ead8", "b23a32"]], "suisse": [true, ["b23a32"]]}
const GOUTS := {"eco": "l'économie", "fiab": "la fiabilité", "confort": "le confort", "perf": "les performances", "prestige": "le prestige", "utilite": "l'utilité"}

var corps: VBoxContainer


func _ready() -> void:
	corps = U.vbox(12)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", S.boite(S.PAPIER, S.BORD, 0, 0, 18))
	p.add_child(U.defilant(corps))
	add_child(p)
	Jeu.change.connect(rafraichir)
	rafraichir()


static func drapeau(cle: String, l: float = 66.0, h: float = 44.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(l, h)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var d: Array = DRAPEAUX.get(cle, [true, ["8c6a2a"]])
	var n: int = d[1].size()
	for i in n:
		var r := ColorRect.new()
		r.color = Color(d[1][i])
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.size = Vector2(l / n, h) if d[0] else Vector2(l, h / n)
		r.position = Vector2(l / n * i, 0) if d[0] else Vector2(0, h / n * i)
		c.add_child(r)
	if cle == "suisse":
		for t in [Vector2(h * 0.62, h * 0.2), Vector2(h * 0.2, h * 0.62)]:
			var x := ColorRect.new()
			x.color = Color("f2ead8")
			x.size = t
			x.position = (Vector2(l, h) - t) / 2.0
			c.add_child(x)
	return c


func rafraichir() -> void:
	if not is_inside_tree() or not is_visible_in_tree() or not Jeu.en_cours():
		return
	U.vider(corps)
	var w := Jeu.world
	var c := Jeu.joueur
	corps.add_child(U.titre("Vendre à l'étranger", 26))
	if not Ex.actif(w):
		corps.add_child(U.texte("L'étranger s'ouvre dans les parties commencées avec cette version.", 17))
		return
	var tot: int = int(c.last.get("export_units", 0))
	corps.add_child(U.texte(("Une agence fait connaître la marque dans son pays, un peu plus chaque trimestre où elle a de quoi livrer. [b]La ville est servie d'abord[/b] : l'étranger prend ce qui reste au parc. "
			+ "L'importateur garde %d %% du prix ; le client paie en plus la douane et le transport.") % int(round(100 * float(Ex.p()["commission"])))
			+ (" Au dernier trimestre : [b]%d voitures[/b] parties, %s reçus." % [tot, Fmt.money(c.last.get("export_rev", 0.0))] if tot > 0 else ""), 16))
	if w.t < int(Ex.p()["union_fin_t"]):
		corps.add_child(U.texte("[color=#8c6a2a][b]Marché commun :[/b] %s[/color]" % ("les droits de douane entre les Six baisseront chaque année à partir de 1959." if w.t < int(Ex.p()["union_debut_t"])
				else "les droits de douane entre les Six baissent chaque année ; ils disparaîtront en juillet 1968."), 16))
	var g := U.grille(2)
	g.add_theme_constant_override("h_separation", 14)
	g.add_theme_constant_override("v_separation", 14)
	corps.add_child(g)
	for x in Ex.pays():
		g.add_child(_carte(w, c, x))


func _carte(w: T.World, c: T.Company, x: Dictionary) -> Control:
	var pn := U.panneau(S.PAPIER_CLAIR, 14)
	pn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pn.size_flags_vertical = Control.SIZE_EXPAND_FILL
	var v := U.vbox(7)
	pn.add_child(v)
	var h := U.hbox(12)
	h.add_child(drapeau(x["cle"]))
	var tv := U.vbox(0)
	tv.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tv.add_child(U.titre(x["nom"], 23))
	var t2 := U.vbox(0)
	tv.add_child(t2)
	h.add_child(tv)
	v.add_child(h)
	v.add_child(U.texte("[color=#6b5d4f]%s[/color]" % x["mot"], 15))
	if not Ex.ouvert(w, x):
		v.add_child(U.texte("S'ouvre aux constructeurs français en [b]%d[/b]." % (1950 + int(x["des_t"]) / 4), 16))
		return pn
	var d := Ex.quartier(x)
	var aime: Array = GOUTS.keys()
	aime.sort_custom(func(a, b): return float(x["poids"][a]) > float(x["poids"][b]))
	v.add_child(U.ligne("On y regarde d'abord", "%s, %s" % [GOUTS[aime[0]], GOUTS[aime[1]]], S.ENCRE, 16))
	v.add_child(U.ligne("Acheteurs, et prix qu'ils jugent normal", "%d par trimestre, %s" % [int(round(d.buyers(w.t))), Fmt.money(d.budget(w.t))], S.ENCRE, 16))
	var dr := Ex.droit(x, w.t)
	v.add_child(U.ligne("Droit de douane", "aucun" if dr < 0.0005 else "%s %%" % Fmt.fr(100 * dr, 0 if dr >= 0.1 else 1), S.POSITIF if dr < 0.0005 else S.ENCRE, 16))
	if c.export.has(x["cle"]):
		var ag: Dictionary = c.export[x["cle"]]
		var hn := U.hbox(10)
		var ln := U.label("Notoriété là-bas", 16)
		ln.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		hn.add_child(ln)
		hn.add_child(U.jauge(100.0 * float(ag["noto"]), S.VERT, -1.0, 200, 12))
		hn.add_child(U.label("%d %%" % int(round(100 * float(ag["noto"]))), 16, S.ENCRE, 600))
		v.add_child(hn)
		var b: Dictionary = c.last.get("export_pays", {}).get(x["cle"], {})
		if b.is_empty():
			v.add_child(U.texte("L'agence vient d'ouvrir : premières livraisons à la fin du trimestre.", 15))
		else:
			var net: float = float(b["marge"]) - Ex.fixe(w, x)
			v.add_child(U.ligne("Dernier trimestre", "%d voitures, %s%s" % [int(b["n"]), "+" if net >= 0 else "", Fmt.money(net)], S.POSITIF if net >= 0 else S.NEGATIF, 16))
			if int(b["manque"]) > 0:
				v.add_child(U.texte("[color=#a33a2a]%d commandes non servies : le parc était vide.[/color]" % int(b["manque"]), 15))
			v.add_child(U.ligne("Depuis l'ouverture", "%d voitures, %s" % [int(ag["vendues"]), Fmt.money(ag["marge"])], S.ENCRE_DOUCE, 15))
		_par_modele(v, Ex.commandes_pays(w, c, x), "Commandes attendues ce trimestre")
		var lv := Ex.livrables(w, c, x)
		_deux_estimations(v, lv, "Ce trimestre")
		_adapter(v, c, lv)
		v.add_child(_pousse())
		var f := U.bouton("Fermer l'agence", func(): Jeu.commande({"cmd": "agence_fermer", "pays": x["cle"]}), "La marque y sera vite oubliée.", 15)
		f.set_meta("agence_fermer", x["cle"])
		f.custom_minimum_size.y = 56
		v.add_child(f)
		return pn
	var debut := Ex.livrables(w, c, x)
	var plein := Ex.livrables(w, c, x, 1.0)
	_par_modele(v, Ex.commandes_pays(w, c, x, 1.0), "Votre gamme, une fois la marque connue")
	_deux_estimations(v, debut, "Au début")
	_deux_estimations(v, plein, "Marque connue (trois ans)")
	_adapter(v, c, plein)
	v.add_child(_pousse())
	var prix := Ex.prix_agence(w, x)
	var o := U.bouton_fort("Ouvrir une agence à %s — %s" % [x["ville"], Fmt.money(prix)], func(): Jeu.commande({"cmd": "agence_ouvrir", "pays": x["cle"]}), S.VERT, 16)
	o.set_meta("agence_ouvrir", x["cle"])
	o.custom_minimum_size.y = 60
	o.disabled = c.cash < prix or c.active_models().is_empty()
	v.add_child(o)
	return pn


## 0.16a1 : ce que le pays achèterait, et ce que l'usine peut vraiment y envoyer une fois la ville servie.
func _deux_estimations(v: VBoxContainer, r: Dictionary, quand: String) -> void:
	var n := int(round(r["n"]))
	var d := int(round(r["demande"]))
	var plus: String = "+" if r["marge"] >= 0.0 else ""
	if r["frein"] == "":
		v.add_child(U.ligne(quand, "%d voitures, %s%s par trimestre" % [d, plus, Fmt.money(r["marge"])], S.POSITIF if r["marge"] >= 0.0 else S.NEGATIF, 16))
		return
	v.add_child(U.ligne(quand + ", demande", "%d voitures, %s%s" % [d, "+" if r["marge_demande"] >= 0.0 else "", Fmt.money(r["marge_demande"])], S.ENCRE_DOUCE, 15))
	v.add_child(U.ligne("… livrables aujourd'hui", "%d voitures, %s%s" % [n, plus, Fmt.money(r["marge"])], S.POSITIF if r["marge"] >= 0.0 else S.NEGATIF, 16))


## Ce qui empêche de livrer, et le bouton qui y remédie.
func _adapter(v: VBoxContainer, c: T.Company, r: Dictionary) -> void:
	if r["frein"] == "":
		return
	var manuel: bool = r["frein"] == "manuel"
	v.add_child(U.texte("[color=#a33a2a]%s[/color]" % ("Une production fixée à la main ne laisse rien pour ce pays." if manuel else "L'usine n'a pas de quoi servir la ville et ce pays."), 15))
	var b := U.bouton("Produire à la demande" if manuel else "Adapter la production", func():
		if manuel:
			for i in c.models.size():
				if c.models[i].active() and not c.models[i].auto_prod:
					Jeu.commande({"cmd": "set_production", "model": i, "auto": true})
		else:
			get_tree().call_group("principal", "_usine_section", "usines"), "Toutes les voitures passent en production automatique." if manuel else "Agrandir l'usine, ou en bâtir une autre.", 15)
	b.set_meta("adapter", r["frein"])
	b.custom_minimum_size.y = 56
	v.add_child(b)


func _pousse() -> Control:
	var e := U.espace(2)
	e.size_flags_vertical = Control.SIZE_EXPAND_FILL
	return e


func _par_modele(v: VBoxContainer, c: Dictionary, titre: String) -> void:
	var out := []
	for m in c:
		if c[m] >= 0.5:
			out.append("%s %d" % [m.name, int(round(c[m]))])
	v.add_child(U.texte("%s : %s." % [titre, "[b]" + "[/b], [b]".join(out) + "[/b]" if not out.is_empty() else "aucune voiture n'y plairait à ce prix"], 15))
