# Fenêtre « Concessions », onglet « Concurrents et ville » (0.10a18) : les constructeurs d'en face, côte à côte ; et ce
# qui se joue en ville hors des halls d'exposition (le service de sécurité, le maire).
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
const Rivaux = preload("res://jeu/rivaux.gd")

var centre: VBoxContainer
var droite: VBoxContainer


func _ready() -> void:
	add_theme_constant_override("separation", 0)
	centre = _colonne(0, S.PAPIER_CLAIR)
	droite = _colonne(520, S.PAPIER)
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
	_concurrents()
	_ville()


func _concurrents() -> void:
	U.vider(centre)
	centre.add_child(U.titre("Vos concurrents", 26))
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 14)
	grille.add_theme_constant_override("v_separation", 14)
	centre.add_child(grille)
	for r in Jeu.rivaux():
		var carte := U.panneau(S.PAPIER, 12)
		carte.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var v := U.vbox(6)
		carte.add_child(v)
		grille.add_child(carte)
		var h := U.hbox(12)
		var tete := Rivaux.cadre(r, 84, Jeu.couleur(r))        # 0.18a5 : on sait à qui l'on a affaire
		h.add_child(tete if tete != null else Jeu.pastille(r, 30))
		var qui := U.vbox(0)
		qui.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		qui.add_child(U.titre(r.name, 21, Jeu.encre(r)))
		if tete != null:
			qui.add_child(U.label(Rivaux.nom(r), 17, S.ENCRE, 600))
			qui.add_child(U.label(Rivaux.fonction(r), 15, S.ENCRE_DOUCE))
		h.add_child(qui)
		v.add_child(h)
		if r.bankrupt:
			v.add_child(U.texte("[i]En faillite : ses terrains sont de nouveau à vendre.[/i]", 15))
			continue
		v.add_child(U.texte("[color=#6b5d4f][i]%s[/i][/color]" % V.PROFILS.get(r.name, ""), 14))
		var forme: String = r.ai_mem.get("forme", "") if Jeu.world.chaine and Jeu.world.t < int(r.ai_mem.get("forme_fin", 0)) else ""
		if forme != "":                # 0.16a1 : une direction endormie laisse une ouverture ; un nouveau patron presse le pas
			v.add_child(U.ligne("Direction", "se repose sur ses lauriers" if forme == "endormi" else "nouveau patron, pressé", S.POSITIF if forme == "endormi" else S.NEGATIF))
		for x in r.crises:                # 0.18a3
			var an: int = D.START_YEAR + int(x["t"]) / 4
			if x["type"] == "vice":
				var mot: String = {"rappel": "tout rappelé", "silence": "réparé en silence", "nier": "nié"}.get(r.carrefours.get("vice", ""), "pas encore de réponse")
				v.add_child(U.ligne("Vice de série", "%s, %d : %s" % [x["modele"], an, "réparé en silence, et L'Écho l'a su" if x.has("su") else mot], S.POSITIF))
			elif Jeu.world.t < int(x["t"]) + 8:
				v.add_child(U.ligne("Scandale", "le patron a démissionné en %d" % an, S.POSITIF))
		if r.ai_mem.has("alliance_t"):
			v.add_child(U.ligne("Allié", "à %s, depuis %d" % [r.ai_mem.get("alliance", "un groupe étranger"), D.START_YEAR + int(r.ai_mem["alliance_t"]) / 4], S.NEGATIF))
		v.add_child(U.ligne("Notoriété", "%d %%" % int(round(r.awareness * 100))))
		v.add_child(U.texte("[b]Concessions :[/b] " + ", ".join(E.dealer_keys(r).map(func(k): return D.DISTRICT[k].name)), 15))
		var gamme := HFlowContainer.new()          # 0.16a4 : ses voitures, pas leur liste
		gamme.add_theme_constant_override("h_separation", 10)
		gamme.add_theme_constant_override("v_separation", 10)
		for m in r.active_models():
			var pm := U.panneau(S.PAPIER_CLAIR, 8)
			pm.set_meta("voiture_rivale", m.name)
			var vm := U.vbox(0)
			pm.add_child(vm)
			vm.add_child(U.image(Jeu.sprite_voiture(r, m.spec.body), Vector2(176, 112)))
			vm.add_child(U.label(m.name.trim_prefix(r.name + " "), 16, Jeu.encre(r), 700))
			vm.add_child(U.label(Fmt.money(m.price), 16, S.ENCRE, 600))
			vm.add_child(U.label("%d vendues" % int(m.last.get("sold", 0)), 15, S.ENCRE_DOUCE))
			gamme.add_child(pm)
		if r.active_models().is_empty():
			v.add_child(U.texte("[b]Gamme :[/b] aucun modèle en vente", 15))
		v.add_child(gamme)
		if Jeu.world.coups_actifs():
			v.add_child(U.bouton("Ouvrir son dossier…", func(): get_tree().call_group("principal", "_dossier", r), "Ce qu'on sait de lui, et ce qu'on peut tenter contre lui.", 15))


func _ville() -> void:
	U.vider(droite)
	var c := Jeu.joueur
	var w := Jeu.world
	droite.get_parent().get_parent().visible = w.coups_actifs() or w.pot_de_vin_actif()
	droite.add_child(U.titre("En ville", 24))
	if w.coups_actifs():
		droite.add_child(U.titre("Service de sécurité", 20))
		droite.add_child(U.texte("Gardiens, coffres, enquêtes à l'embauche : les coups bas de vos concurrents réussissent bien moins souvent (quatre fois sur dix de leurs chances) et sont deux fois plus souvent découverts. Ils visent surtout le constructeur le mieux valorisé : à engager quand vous prenez la tête. [b]%s par trimestre.[/b]" % Fmt.money(K.cout_securite(w)), 15))
		var cs := CheckBox.new()
		cs.text = "Service engagé" if c.securite else "Engager un service de sécurité"
		cs.focus_mode = Control.FOCUS_NONE
		cs.button_pressed = c.securite
		cs.add_theme_font_size_override("font_size", 17)
		cs.toggled.connect(func(on): Jeu.commande({"cmd": "set_security", "on": on}))
		droite.add_child(cs)
	if w.pot_de_vin_actif():
		_maire(c)


## Règles 0.9g : l'enveloppe au maire.
func _maire(c: T.Company) -> void:
	var w := Jeu.world
	var p := D.POT_DE_VIN
	droite.add_child(U.separateur())
	droite.add_child(U.titre("Le maire", 21))
	if E.en_faveur(w, c):
		droite.add_child(U.texte("Jacques Morel vous est acquis jusqu'à la fin du %s : terrains de la commune [b]−%d %%[/b], loyers des concessions [b]−%d %%[/b]. Chaque trimestre, la presse peut l'apprendre (%d chances sur 100) : amende de %s, réputation en baisse, et la faveur s'arrête." % [
				"T%d %d" % [c.faveur_t % 4 + 1, 1950 + c.faveur_t / 4], int(round(100 * float(p["remise_terrain"]))), int(round(100 * float(p["remise_frais"]))), int(round(100 * float(p["scandale"]))), Fmt.money(float(p["amende"]))], 15))
		return
	droite.add_child(U.texte("Une enveloppe de [b]%s[/b], et la mairie vous facilite la vie pendant %d trimestres : terrains de la commune moins chers de %d %%, loyers des concessions allégés de %d %%. Chaque trimestre, %d chances sur 100 que la presse l'apprenne : amende de %s, réputation en baisse, fin de la faveur." % [
			Fmt.money(float(p["cout"])), int(p["duree"]), int(round(100 * float(p["remise_terrain"]))), int(round(100 * float(p["remise_frais"]))), int(round(100 * float(p["scandale"]))), Fmt.money(float(p["amende"]))], 15))
	var b := U.bouton("Glisser une enveloppe au maire — " + Fmt.money(float(p["cout"])), func():
		if Jeu.commande({"cmd": "bribe"})["ok"]:
			rafraichir(), "", 16)
	b.disabled = w.t - c.enveloppe_t < int(p.get("delai", 4))
	if b.disabled:
		b.tooltip_text = "Le maire ne veut pas vous revoir avant un an."
	droite.add_child(b)


