# 0.18a4 : « L'avenir de la gamme » (audit 0.18a3 : préparer les années 1960, prévoir l'obsolescence et en dire les causes).
# Pour chaque voiture en vente : les ventes attendues dans les cinq ans, ce qui les fera baisser, et le geste qui y répond,
# chiffré. Deux fois par partie complète (printemps 1959, printemps 1966), Madeleine réunit le conseil : la même fenêtre s'ouvre
# seule, avec ce que l'époque va demander et ce qui est déjà prêt. Calculs : moteur/declin.gd.
extends RefCounted

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const Dc = preload("res://moteur/declin.gd")
const Cr = preload("res://moteur/crises.gd")
const C = preload("res://moteur/commandes.gd")
const Fmt = preload("res://moteur/fmt.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")

const CONSEILS := [37, 65]           # trimestres où le conseil se réunit de lui-même (jeu complet), sans autre événement ce jour-là


static func conseil_du_moment(w: T.World, c: T.Company) -> bool:
	return w.chaine and w.complet() and w.t in CONSEILS and not c.active_models().is_empty()


## principal : la fenêtre principale du jeu (elle ouvre les écrans). conseil : la réunion de 1959 ou de 1966.
static func contenu(principal, conseil: bool, large: float) -> VBoxContainer:
	var w: T.World = Jeu.world
	var c: T.Company = Jeu.joueur
	var l := Dc.gamme_memo(w, c)
	var v := U.vbox(12)
	var dix: int = 60 if w.t < 52 else 70
	v.add_child(U.titre("Conseil de direction : préparer les années %d" % dix if conseil else "L'avenir de la gamme", 28, S.BORDEAUX))
	v.add_child(principal._parole("directrice", _mot(w, c, l, conseil), 16, 84, large - 130.0))
	var eq := _equilibre(w, c, l)
	for k in l.size():
		v.add_child(_voiture(principal, w, c, l[k], k, eq))
	if l.is_empty():
		v.add_child(U.texte("Aucune voiture en vente pour l'instant.", 16))
	# 0.18a5 (audit 0.18a4) : dire ce que la prévision compte, et ce qu'elle ne compte pas
	var an1 := int(round(100.0 * (Dc.croissance(w, 4) - 1.0)))
	var note := U.texte("[color=#6b5d4f][b]Barre pleine :[/b] les ventes par trimestre à marché égal, avec vos prix d'aujourd'hui. Elles baissent avec l'âge de la voiture%s. [b]Contour :[/b] les mêmes avec la croissance habituelle de la ville, environ %d %% par an.%s Une crise, l'essence chère ou un nouveau concurrent changeraient ces chiffres.[/color]" % [
			" et ce que les concurrents prennent d'habitude à une gamme qui ne bouge pas" if Dc.concurrence(w, 4) < 1.0 else "", an1,
			" [b]Trait rouge :[/b] les ventes qu'il lui faut pour payer sa part des frais de la maison." if eq > 0.0 else ""], 15)
	note.set_meta("avenir_note", true)
	v.add_child(note)
	if conseil:
		v.add_child(U.separateur())
		v.add_child(_epoque(principal, w, c))
	return v


static func _mot(w: T.World, c: T.Company, l: Array, conseil: bool) -> String:
	if l.is_empty():
		return "« Nous n'avons rien à vendre : commençons par là. »"
	var avant := 0.0
	var apres := 0.0
	for x in l:
		avant += x["ventes"][0]
		apres += x["ventes"][2]
	var baisse := int(round(100.0 * (1.0 - apres / maxf(1.0, avant))))
	var pire: Dictionary = l[0]
	var t := "« "
	if conseil:
		t += "Les bonnes années font oublier l'âge de nos voitures, et les acheteurs deviennent plus difficiles chaque saison. " if w.t < 52 else "Les modèles durent moins longtemps qu'avant. "
	if baisse >= 12:
		t += "Si nous ne changeons rien, nous vendrons %d voitures par trimestre dans deux ans, au lieu de %d. " % [int(round(apres)), int(round(avant))]
		t += "C'est %s qui m'inquiète : %s." % [("l'" if "aeiouéèêh".contains(pire["m"].name.left(1).to_lower()) else "la ") + pire["m"].name, Dc.phrase(pire)]
		t += " Une remplaçante demande trois trimestres d'étude : c'est maintenant qu'on la lance. »" if not pire["releve"] else " Sa remplaçante est en route, tenons le calendrier. »"
	elif baisse >= 4:
		t += "La gamme tient encore : %d voitures par trimestre dans deux ans, contre %d aujourd'hui. Gardons une étude d'avance. »" % [int(round(apres)), int(round(avant))]
	else:
		t += "La gamme est jeune : rien ne presse de ce côté-là. »"
	return t


## Le seuil d'équilibre, en part des ventes d'aujourd'hui : 0,8 veut dire que la maison couvre ses frais avec 80 % de ses ventes.
## 0 s'il n'apprend rien : trop loin des ventes, ou hors d'atteinte.
static func _equilibre(w: T.World, c: T.Company, l: Array) -> float:
	if l.is_empty() or c.capacity <= 0:
		return 0.0
	var be := E.break_even(w, c)
	if not is_finite(be[2]) or float(be[3]) < 1.0:
		return 0.0
	var part: float = float(be[2]) / float(be[3])
	return part if part >= 0.35 and part <= 1.6 else 0.0


static func _voiture(principal, w: T.World, c: T.Company, x: Dictionary, rang: int, eq: float = 0.0) -> Control:
	var m: T.Model = x["m"]
	var pn := U.panneau(S.PAPIER_CLAIR, 12)
	pn.set_meta("avenir", m.name)
	var h := U.hbox(16)
	pn.add_child(h)
	h.add_child(Jeu.image_voiture(c, m.spec.body, Vector2(150, 104), m))
	var g := U.vbox(4)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(g)
	var p := int(round(100.0 * float(x["perte"])))
	var tete := U.hbox(10)
	tete.add_child(U.titre(m.name, 21))
	tete.add_child(U.label("−%d %% en deux ans, à marché égal" % p if p >= 3 else "stable", 16, S.NEGATIF if p >= 22 else (Color("a8741f") if p >= 10 else S.POSITIF), 700))
	g.add_child(tete)
	var t := ""
	if p >= 3 and not (x["causes"] as Array).is_empty():
		t = Dc.phrase(x, 3)
		t = t.left(1).to_upper() + t.substr(1) + "."
	if int(x["avant"]) > 0 and not x["releve"]:
		t += " [b]À renouveler avant %d.[/b]" % int(x["avant"])
	elif t == "":
		t = "Rien ne la menace d'ici là."
	g.add_child(U.texte(t, 16))
	var act := U.hbox(8)
	act.custom_minimum_size.y = 62
	if x["releve"]:
		var r = c.in_dev().filter(func(y): return y.replaces == m or y.spec.body == m.spec.body)[0]
		act.add_child(U.texte("[color=#2f6b45][b]Sa remplaçante, la %s, sort dans %d trimestre%s.[/b][/color]" % [r.name, r.dev_left, "s" if r.dev_left > 1 else ""], 16))
	elif m.pending != null:
		act.add_child(U.texte("[color=#2f6b45][b]%s en cours, encore %d trimestre%s.[/b][/color]" % ["Restylage" if m.pending["restyle"] else "Nouveau moteur", int(m.pending["left"]), "s" if int(m.pending["left"]) > 1 else ""], 16))
	else:
		var i: int = c.models.find(m)
		_proposer.call_deferred(principal, act, m, i, rang)
		var b3 := U.bouton("Dessiner sa remplaçante", func():
			principal.fermer_fenetres()
			principal.aller("conception")
			principal.ecrans["conception"].remplacer(m), "Le bureau d'études s'ouvre sur cette voiture, telle qu'elle est : changez-en ce que vous voulez. La nouvelle prend sa place à sa sortie.", 16)
		b3.set_meta("avenir_remplacer", m.name)
		act.add_child(b3)
	g.add_child(act)
	var gr := _Barres.new()
	gr.valeurs = x["ventes"]
	gr.an = w.year()
	gr.avant = int(x["avant"])
	gr.seuil = eq * float(x["ventes"][0])
	for a in (x["ventes"] as Array).size():
		gr.croissance.append(Dc.croissance(w, 4 * a))
	gr.custom_minimum_size = Vector2(320, 136)
	gr.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	h.add_child(gr)
	return pn


## La modernisation qui se rembourse, cherchée une voiture par image : la fenêtre s'ouvre tout de suite, les boutons suivent.
static func _proposer(principal, act: Container, m: T.Model, i: int, rang: int) -> void:
	for _k in 2 + 2 * rang:
		if not is_instance_valid(act) or not act.is_inside_tree():
			return
		await act.get_tree().process_frame
	if not is_instance_valid(act) or not Jeu.joueur.active_models().has(m):
		return
	var mo := Dc.modernisation(Jeu.world, Jeu.joueur, m)
	if mo.is_empty():
		return
	var quoi := []
	if mo["finish"] != m.spec.finish:
		quoi.append("finition %s" % D.FINISHES[mo["finish"]].name)
	if mo["engine"] != "":
		quoi.append(D.ENGINES[mo["engine"]].name)
	var b := U.bouton("%s, %s\n%d ventes dans deux ans au lieu de %d" % ["Moderniser : " + ", ".join(quoi) if not quoi.is_empty() else "Restyler la ligne", Fmt.money_short(mo["cout"]), int(round(mo["ventes"])), int(round(mo["sans"]))], func():
		principal.fermer_fenetres()
		principal.aller("catalogue")
		principal.ecrans["catalogue"]._moderniser(i, mo), "Le tiers environ du prix d'une remplaçante, deux trimestres de travaux. La fenêtre s'ouvre avec ce réglage ; vous le changez comme vous voulez.", 16)
	b.set_meta("avenir_restyle", m.name)
	b.custom_minimum_size.y = 62
	act.add_child(b)
	act.move_child(b, 0)


## Ce que l'époque va demander (les règles du marché, en clair), et ce qui est déjà prêt.
static func _epoque(principal, w: T.World, c: T.Company) -> Control:
	var h := U.hbox(28)
	var a := U.vbox(4)
	a.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(a)
	var dans := mini(D.N_QUARTERS, w.t + 24)
	var an := D.START_YEAR + dans / 4
	a.add_child(U.titre("Ce que l'acheteur trouvera normal", 19, S.BORDEAUX))
	var g := U.grille(4)
	g.add_theme_constant_override("h_separation", 20)
	for x in ["", "Aujourd'hui", "En %d" % an, "Votre meilleure"]:
		g.add_child(U.label(x, 15, S.ENCRE_DOUCE, 600))
	for k in [["Confort", "confort"], ["Performances", "perf"], ["Fiabilité", "fiab"]]:
		var auj: float = Cr.fiab_attendue(w) if k[1] == "fiab" else E.expected(k[1], w.t)
		var dem: float = Cr.fiab_attendue(w, dans) if k[1] == "fiab" else E.expected(k[1], dans)
		var mieux := 0.0
		for m in c.active_models() + c.in_dev():
			mieux = maxf(mieux, float(E.scores(m.spec, c, w)[k[1]]))
		g.add_child(U.label(k[0], 16, S.ENCRE, 600))
		g.add_child(U.label("%d" % int(round(auj)) if auj > 0.0 else "peu regardant", 16))
		g.add_child(U.label("%d" % int(round(dem)), 16, S.ENCRE, 700))
		g.add_child(U.label("%d" % int(round(mieux)), 16, S.POSITIF if mieux >= dem else S.NEGATIF, 700))
	a.add_child(g)
	_taille(w, c, a)
	if w.t < 44:
		a.add_child(U.texte("[color=#6b5d4f]À partir de décembre 1961, les actionnaires se partageront la moitié de la caisse qui dort au-delà d'une réserve. L'argent investi avant leur échappe.[/color]", 15))
	var b := U.vbox(6)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(b)
	b.add_child(U.titre("Sommes-nous prêts ?", 19, S.BORDEAUX))
	var neuve: bool = not c.in_dev().is_empty() or c.active_models().any(func(m): return m.launch_t >= w.t - 6 and w.t >= 8)
	for x in [[neuve, "Une voiture nouvelle, sortie depuis peu ou à l'étude", "conception", "Dessiner"],
			[c.research != null and c.rd_budget > 0.0, "Un programme de recherche financé", "recherche", "Choisir"],
			[c.active_models().size() >= 4, "Au moins quatre voitures au catalogue", "conception", "Dessiner"],
			[c.ad_budget > 0.0 or not c.campagnes.is_empty(), "Une réclame régulière", "publicite", "Ouvrir"],
			[c.endurance >= 1, "Des essais d'endurance avant la vente", "recherche", "Régler"],
			[float(c.last.get("util", 0.0)) < 0.93 or c.pending_capacity > 0, "De la place à l'usine pour la suivante", "production", "Agrandir"]]:
		var l := U.hbox(10)
		l.set_meta("pret", x[0])
		l.add_child(U.label("✓" if x[0] else "○", 20, S.POSITIF if x[0] else S.NEGATIF, 700))
		var tx := U.texte(x[1], 16)
		tx.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		tx.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		l.add_child(tx)
		if not x[0]:
			var ou: String = x[2]
			l.add_child(U.bouton(x[3], func(): principal.fermer_fenetres(); principal.aller(ou), "", 15))
		b.add_child(l)
	return h


## La taille : une étude coûte le même prix à tous, et se paie sur les voitures vendues. C'est ce qui emporte les petites maisons
## dans les années 1960, et le jeu ne le disait pas.
static func _taille(w: T.World, c: T.Company, v: VBoxContainer) -> void:
	var gros: T.Company = null
	for x in w.active():
		if x != c and x.capacity > 0 and not x.ai_mem.get("importateur", false) and (gros == null or int(x.last.get("units", 0)) > int(gros.last.get("units", 0))):
			gros = x
	if gros == null or c.active_models().is_empty():
		return
	v.add_child(U.espace(4))
	v.add_child(U.titre("Notre taille, face à %s" % gros.name, 19, S.BORDEAUX))
	var etude: float = c.active_models()[0].spec.dev_cost(w.t)
	var g := U.grille(3)
	g.add_theme_constant_override("h_separation", 20)
	for x in ["", c.name, gros.name]:
		g.add_child(U.label(x, 15, S.ENCRE_DOUCE, 600))
	var an := func(x: T.Company) -> float: return maxf(1.0, D.psum_last(x.units_hist, 4))
	var moins: bool = an.call(c) < 0.6 * an.call(gros)
	for l in [["Voitures au catalogue", "%d" % c.active_models().size(), "%d" % gros.active_models().size(), c.active_models().size() < gros.active_models().size()],
			["Places d'usine", "%d" % c.capacity, "%d" % gros.capacity, c.capacity < 0.6 * gros.capacity],
			["Ventes de l'année", "%d" % int(an.call(c)), "%d" % int(an.call(gros)), moins],
			["Une étude, par voiture vendue dans l'année", Fmt.money(etude / an.call(c)), Fmt.money(etude / an.call(gros)), moins]]:
		g.add_child(U.label(l[0], 16, S.ENCRE, 600))
		g.add_child(U.label(l[1], 16, S.NEGATIF if l[3] else S.POSITIF, 700))
		g.add_child(U.label(l[2], 16))
	v.add_child(g)
	if moins:
		v.add_child(U.texte("Une étude coûte le même prix à tous : vendre plus, c'est la payer moins cher par voiture. À cette taille, les années %d seront difficiles ; il faut grandir, ou vendre plus cher que les autres." % (60 if w.t < 52 else 70), 15))


## Les ventes attendues, une barre par année ; en rouge à partir de l'année où la voiture est à renouveler. 0.18a5 : le contour
## ajoute la croissance habituelle de la ville, le trait rouge est le seuil d'équilibre.
class _Barres:
	extends Control
	var valeurs: Array = []
	var an := 1950
	var avant := 0
	var croissance: Array = []
	var seuil := 0.0

	func _draw() -> void:
		var f := S.police("SourceSans3", 600)
		var haut := 1.0
		for i in valeurs.size():
			haut = maxf(haut, float(valeurs[i]) * (float(croissance[i]) if i < croissance.size() else 1.0))
		haut = maxf(haut, seuil * 1.04)
		var n := valeurs.size()
		var pas := size.x / maxi(1, n)
		var bas := size.y - 18.0
		for i in n:
			var hb: float = (bas - 18.0) * float(valeurs[i]) / haut
			var r := Rect2(pas * i + 5.0, bas - hb, pas - 10.0, hb)
			var col := Color("8fa08a") if i == 0 else (Color("b5604e") if avant > 0 and an + i >= avant else Color("c9b184"))
			draw_rect(r, col)
			var t := "%d" % int(round(valeurs[i]))
			var y := r.position.y - 4
			if i > 0 and i < croissance.size() and float(croissance[i]) > 1.005:
				var hc: float = hb * float(croissance[i])
				draw_rect(Rect2(r.position.x + 0.75, bas - hc, r.size.x - 1.5, hc - hb), Color(col, 0.28))
				draw_rect(Rect2(r.position.x + 0.75, bas - hc, r.size.x - 1.5, hc), Color(col.darkened(0.25), 0.9), false, 1.5)
				var tc := "%d" % int(round(float(valeurs[i]) * float(croissance[i])))
				draw_string(f, Vector2(r.get_center().x - f.get_string_size(tc, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2, bas - hc - 4), tc, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, S.ENCRE_DOUCE)
				y = r.position.y + 15          # le chiffre à marché égal reste dans sa barre
			draw_string(f, Vector2(r.get_center().x - f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14).x / 2, y), t, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, S.ENCRE)
			var a := "%d" % (an + i)
			draw_string(f, Vector2(r.get_center().x - f.get_string_size(a, HORIZONTAL_ALIGNMENT_LEFT, -1, 13).x / 2, size.y - 3), a, HORIZONTAL_ALIGNMENT_LEFT, -1, 13, S.ENCRE_DOUCE)
		draw_line(Vector2(0, bas), Vector2(size.x, bas), S.BORD, 1.5)
		if seuil > 0.0:
			var ys: float = bas - (bas - 18.0) * seuil / haut
			draw_dashed_line(Vector2(0, ys), Vector2(size.x, ys), S.NEGATIF, 2.0, 7.0)
