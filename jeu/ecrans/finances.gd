# Espace 6 — Finances. 0.17a1 : trois onglets, un par question, au lieu d'une longue page — « Les comptes » (combien je gagne,
# et pourquoi), « La banque » (combien je dois, combien je peux emprunter : banque.gd), « Étude de marché » (quoi vendre, et
# les nouvelles : etude.gd). Les deux autres écrans héritent de celui-ci et ne changent que « partie ».
extends PanelContainer

const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")
const E = preload("res://moteur/moteur.gd")
const S = preload("res://jeu/style.gd")
const U = preload("res://jeu/ui.gd")
const Bq = preload("res://moteur/banques.gd")
const Fmt = preload("res://moteur/fmt.gd")
const G = preload("res://jeu/graphique.gd")
const P = preload("res://jeu/personnages.gd")

var partie := "comptes"            # « comptes », « banque » ou « etude »
var synthese: PanelContainer       # 0.16a4 : le diagnostic, avant les comptes
var cols: HBoxContainer
var gauche: VBoxContainer
var droite: VBoxContainer


func _ready() -> void:
	add_theme_stylebox_override("panel", S.vide(22))       # 0.11a3 : le papier est celui de la fenêtre
	var pile := U.vbox(14)
	add_child(pile)
	synthese = U.panneau(S.PAPIER, 14)
	pile.add_child(synthese)
	cols = U.hbox(28)
	cols.size_flags_vertical = Control.SIZE_EXPAND_FILL
	pile.add_child(cols)
	gauche = U.vbox(6)
	cols.add_child(U.defilant(_marge(gauche)))
	if partie == "etude":                                  # le tableau de l'étude veut toute la place
		cols.get_child(0).size_flags_stretch_ratio = 2.2
	else:
		gauche.custom_minimum_size.x = 500
		cols.get_child(0).custom_minimum_size.x = 540
		cols.get_child(0).size_flags_horizontal = Control.SIZE_FILL
	droite = U.vbox(12)
	cols.add_child(U.defilant(_marge(droite)))
	Jeu.change.connect(func(): if visible: rafraichir())


## Laisse la place de la barre de défilement à droite du contenu (les montants ne passent plus dessous).
func _marge(contenu: Control) -> MarginContainer:
	var m := MarginContainer.new()
	m.add_theme_constant_override("margin_right", 18)
	m.add_child(contenu)
	return m


## Cellule de tableau à largeur fixe, qui passe à la ligne au lieu d'élargir le tableau.
func _cellule(l: Label, largeur: float) -> Label:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = largeur
	return l


func rafraichir() -> void:
	if not Jeu.en_cours() or not is_inside_tree():
		return
	match partie:
		"banque":
			_synthese_banque()
			_banque()
		"etude":
			synthese.visible = false
			_etude()
			_nouvelles()
		_:
			_synthese()
			_gauche()
			_droite()


## 0.16a4 (audit d'ergonomie) : où en est l'entreprise et sur quoi agir, en une bande. Quatre chiffres, le banquier qui
## dit pourquoi, et trois chemins. Les comptes complets suivent, inchangés.
func _synthese() -> void:
	U.vider(synthese)
	var c := Jeu.joueur
	var l := c.last
	synthese.visible = l.has("revenue") and c.capacity > 0
	if not synthese.visible:
		return
	var h := U.hbox(18)
	synthese.add_child(h)
	var g := U.vbox(10)
	g.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	h.add_child(g)
	var be := E.break_even(Jeu.world, c)
	var profit: float = l["profit"]
	var ventes: int = int(l.get("units", 0)) + int(l.get("fleet_units", 0)) + int(l.get("export_units", 0))
	var seuil: int = int(ceil(be[2])) if be[1] > 0.0 and is_finite(be[2]) else -1
	var prevues: int = int(round(be[3]))
	var t := U.hbox(10)
	g.add_child(t)
	t.add_child(U.case_chiffre("Résultat du trimestre", Fmt.money(profit), "bénéfice" if profit >= 0.0 else "perte", S.POSITIF if profit >= 0.0 else S.NEGATIF))
	t.add_child(U.case_chiffre("Trésorerie", Fmt.money(c.cash), "en caisse" if c.debt <= 0.5 else "%s de dette" % Fmt.money(c.debt), S.ENCRE if c.cash >= 0.0 else S.NEGATIF))
	t.add_child(U.case_chiffre("Voitures vendues", str(ventes), "au dernier trimestre"))
	t.add_child(U.case_chiffre("Pour l'équilibre", str(seuil) if seuil >= 0 else "—", "voitures par trimestre"))
	var dit := ""
	if seuil < 0:
		dit = "« Aucune voiture ne rapporte de marge aujourd'hui : chaque vente nous coûte. Il faut revoir le prix ou la conception. »"
	elif profit < 0.0 and ventes < seuil:
		dit = "« Nos charges fixes, %s par trimestre, demandent %d voitures ; nous en avons vendu %d : [b]il en manque %d[/b]. Pour ce trimestre, j'en prévois %d. »" % [
				Fmt.money(be[0]), seuil, ventes, seuil - ventes, prevues]
	elif profit < 0.0:
		dit = "« Les ventes couvrent nos charges habituelles : [b]la perte vient d'une dépense du trimestre[/b]. Elle est dans les comptes, ci-dessous. »"
	elif ventes >= seuil:
		dit = "« L'équilibre est à %d voitures, nous en avons vendu %d : [b]%d d'avance[/b]. Pour ce trimestre, j'en prévois %d. »" % [seuil, ventes, ventes - seuil, prevues]
	else:
		dit = "« Le trimestre est bon, mais au rythme de nos charges il faudrait %d voitures pour s'y retrouver, et nous en avons vendu %d. »" % [seuil, ventes]
	g.add_child(P.parole("banquier", dit, 16, 62))
	var leviers := U.vbox(8)
	leviers.custom_minimum_size.x = 400
	h.add_child(leviers)
	var quartiers := D.DISTRICTS.size()
	for x in [["Examiner les concessions", "%d sur %d quartiers" % [c.dealers.size(), quartiers], "reseau"],
			["Examiner l'usine", "occupée à %d %%" % int(round(100.0 * float(l.get("util", 0.0)))), "production"],
			["Essayer un prix", "%s de marge par voiture" % Fmt.money(be[1]), "catalogue"]]:
		var b := U.bouton("%s\n%s" % [x[0], x[1]], func(): get_tree().call_group("principal", "aller", x[2]), "", 16)
		b.set_meta("levier", x[2])
		b.custom_minimum_size.y = 66
		leviers.add_child(b)


func _gauche() -> void:
	U.vider(gauche)
	var c := Jeu.joueur
	var l := c.last
	gauche.add_child(U.titre("Compte de résultat", 24, S.BORDEAUX))
	if not l.has("revenue"):
		gauche.add_child(U.texte("Il apparaîtra à la fin du premier trimestre.", 16))
	else:
		gauche.add_child(U.label("dernier trimestre", 15, S.ENCRE_DOUCE))
		var lignes := [["Chiffre d'affaires", l["revenue"]], ["Coût des voitures vendues", -l["cogs"]],
				["Frais de vente (13 %)", -l["sales"]], ["Garanties", -l["warranty"]], ["Usine", -l["factory"]],
				["Concessions", -l["dealers"]], ["Frais généraux", -l["overhead"]], ["Recherche", -l["rd"]],
				["Publicité", -l["ads"]], ["Stockage", -l["holding"]], ["Amortissements", -l["deprec"]]]
		var autres: float = l.get("disposal", 0.0) - l.get("study", 0.0) + l.get("licence", 0.0)
		if absf(autres) > 0.5:
			lignes.append(["Cessions, études, licences", autres])
		if l.get("penalty", 0.0) > 0.5:
			lignes.append(["Pénalités de livraison (flottes)", -l["penalty"]])
		if l.get("prime", 0.0) > 0.5:
			lignes.append(["Prime exceptionnelle au personnel", -l["prime"]])
		if l.get("transfert", 0.0) > 0.5:
			lignes.append(["Savoir-faire acheté (recherche)", -l["transfert"]])
		if l.get("outillage", 0.0) > 0.5:
			lignes.append(["Modernisation de l'outillage", -l["outillage"]])
		if l.get("carrefour", 0.0) > 0.5:
			lignes.append(["La grande décision du trimestre", -l["carrefour"]])
		if l.get("coups", 0.0) > 0.5:
			lignes.append(["Affaires réservées (sécurité, coups bas, amendes)", -l["coups"]])
		if l.get("essai", 0.0) > 0.5:
			lignes.append(["Essai de presse (réception de la rédaction)", -l["essai"]])
		if l.get("promotion", 0.0) > 0.5:
			lignes.append(["Salon et compétition", -l["promotion"]])
		if l.get("export_frais", 0.0) > 0.5:
			lignes.append(["Agences à l'étranger", -l["export_frais"]])
		if l.get("av_recette", 0.0) > 0.5 or l.get("av_couts", 0.0) > 0.5:
			lignes.append(["Ateliers : entretiens (%s), moins pièces, main-d'œuvre et frais" % Fmt.money(l["av_recette"]), l["av_recette"] - l["av_couts"]])
		lignes.append(["Intérêts", -l["interest"]])
		if l["tax"] > 0:
			lignes.append(["Impôt sur l'exercice précédent", -l["tax"]])
		for e in lignes:
			gauche.add_child(U.ligne(e[0], Fmt.money(e[1]), S.ENCRE if e[1] >= 0 else Color("7a4a3a"), 16))
			if e[0] == "Chiffre d'affaires" and l.get("fleet_rev", 0.0) > 0.5:
				gauche.add_child(U.ligne("    dont ventes aux flottes (sans commission)", Fmt.money(l["fleet_rev"]), S.ENCRE_DOUCE, 14))
			if e[0] == "Chiffre d'affaires" and l.get("export_rev", 0.0) > 0.5:
				gauche.add_child(U.ligne("    dont l'étranger (%d voitures, commission déduite)" % int(l.get("export_units", 0)), Fmt.money(l["export_rev"]), S.ENCRE_DOUCE, 14))
		gauche.add_child(U.separateur())
		gauche.add_child(U.ligne("Résultat net", Fmt.money(l["profit"]), S.POSITIF if l["profit"] >= 0 else S.NEGATIF, 19))
		var be := E.break_even(Jeu.world, c)
		if be[1] > 0 and is_finite(be[2]):
			gauche.add_child(U.texte("Point mort : environ [b]%d voitures[/b] par trimestre (charges fixes %s, marge moyenne %s par voiture)." % [int(ceil(be[2])), Fmt.money(be[0]), Fmt.money(be[1])], 15))
	_depuis_le_trimestre_dernier()


## Ce que l'entreprise possède et ce qu'elle vaut.
func _bilan() -> void:
	var c := Jeu.joueur
	droite.add_child(U.titre("Bilan", 22, S.BORDEAUX))
	var livres := 0.0
	var stocks := 0.0
	for m in c.models:
		if not m.retired:
			livres += m.book
			stocks += m.stock_value
	droite.add_child(U.ligne("Trésorerie", Fmt.money(c.cash), S.ENCRE, 16))
	droite.add_child(U.ligne("Usine", Fmt.money(c.factory_book), S.ENCRE, 16))
	droite.add_child(U.ligne("Concessions", Fmt.money(c.dealer_book), S.ENCRE, 16))
	droite.add_child(U.ligne("Études des modèles (non amorties)", Fmt.money(livres), S.ENCRE, 16))
	droite.add_child(U.ligne("Stocks", Fmt.money(stocks), S.ENCRE, 16))
	droite.add_child(U.ligne("Dette", Fmt.money(-c.debt), Color("7a4a3a"), 16))
	var prets := 0.0
	for pr in c.prets:
		prets += pr["restant"]
	if prets > 0.5:
		droite.add_child(U.ligne("Prêts à rembourser", Fmt.money(-prets), Color("7a4a3a"), 16))
	droite.add_child(U.separateur())
	if c.cote:                # 0.15a2, jeu complet : la valeur boursière, et ce que les actionnaires ont reçu
		var sv: float = c.survaleur()
		droite.add_child(U.ligne("Actif net", Fmt.money(c.value() - sv), S.ENCRE, 16))
		var lsv := U.ligne("Survaleur : %d années de bénéfice moyen" % int(c.cote_multiple), Fmt.money(sv), S.ENCRE, 16)
		lsv.set_meta("survaleur", true)
		droite.add_child(lsv)
		droite.add_child(U.ligne("Valeur boursière", Fmt.money(c.value()), S.ENCRE, 19))
		droite.add_child(U.texte("[color=#6b5d4f]La Bourse vous classe : ce que vous possédez, plus %d années du bénéfice moyen des trois dernières années, lissé sur un an.[/color]" % int(c.cote_multiple), 13))
		_assemblee(c)
	else:
		droite.add_child(U.ligne("Valeur de l'entreprise", Fmt.money(c.value()), S.ENCRE, 19))


## 0.18a4 (audit 0.18a3) : la prochaine assemblée des actionnaires, annoncée avant qu'elle ne prenne l'argent.
func _assemblee(c: T.Company) -> void:
	var dv := E.dividende_prevu(Jeu.world, c)
	if dv.is_empty() and c.dividendes <= 0.0:
		return
	var pn := U.panneau(S.PAPIER_CLAIR, 12)
	pn.set_meta("assemblee", true)
	var v := U.vbox(3)
	pn.add_child(v)
	droite.add_child(pn)
	v.add_child(U.titre("Les actionnaires", 20, S.BORDEAUX))
	if not dv.is_empty() and int(dv["dans"]) <= 3 and float(dv["verse"]) >= 100000.0:      # l'assemblée approche : en tête de colonne
		droite.move_child(pn, 0)
	if c.dividendes > 0.0:
		v.add_child(U.ligne("Reçu depuis 1961", Fmt.money(c.dividendes), S.ENCRE_DOUCE, 15))
	if dv.is_empty():
		return
	var an := D.START_YEAR + int(dv["t"]) / 4
	v.add_child(U.ligne("Prochaine assemblée", "décembre %d" % an, S.ENCRE, 16))
	v.add_child(U.ligne("Caisse prévue alors", Fmt.money(roundf(float(dv["caisse"]) / 1000.0) * 1000.0), S.ENCRE, 16))
	v.add_child(U.ligne("Votre réserve, qu'ils vous laissent", Fmt.money(roundf(float(dv["reserve"]) / 1000.0) * 1000.0), S.ENCRE, 16))
	v.add_child(U.ligne("Ils se partageront", Fmt.money(-float(dv["verse"])) if float(dv["verse"]) > 0.0 else "rien", S.NEGATIF if float(dv["verse"]) > 0.0 else S.POSITIF, 17))
	v.add_child(U.texte("[color=#6b5d4f]La règle, chaque décembre depuis 1961 : la moitié de ce qui dépasse la réserve (six trimestres de frais fixes, %s au moins), si vous n'avez pas de dette. Une usine, une étude ou une concession payée avant ne se partage pas.[/color]" % Fmt.money(float(D.REGLES_010["bourse"]["reserve_mini"])), 13))


## La banque : le découvert à gauche, les prêts des trois maisons à droite.
func _banque() -> void:
	U.vider(gauche)
	U.vider(droite)
	var c := Jeu.joueur
	gauche.add_child(U.titre("Le découvert", 24, S.BORDEAUX))
	var ligne := c.credit_line()
	gauche.add_child(U.ligne("Ligne de crédit", Fmt.money(ligne), S.ENCRE, 16))
	gauche.add_child(U.ligne("Encore disponible", Fmt.money(maxf(0, ligne - c.debt)), S.ENCRE, 16))
	gauche.add_child(U.texte("Intérêts : %s %% par trimestre, %s %% de plus sur ce qui dépasse la ligne. Quatre trimestres de suite au-delà de la ligne : faillite. La ligne grandit avec votre chiffre d'affaires." % [Fmt.fr(D.INTEREST * E.chronique(Jeu.world, "taux") * 100, 1), Fmt.fr(D.INTEREST_PENALTY * 100, 1)], 15))
	var h := U.hbox(6)
	for a in [100000, 500000]:
		var b := U.bouton("Emprunter " + Fmt.money_short(a), func(): Jeu.commande({"cmd": "borrow", "amount": minf(a, maxf(0, c.credit_line() - c.debt))}))
		b.disabled = c.credit_line() - c.debt < 1000
		h.add_child(b)
	var rb := U.bouton("Rembourser " + Fmt.money_short(minf(c.debt, 100000)) if c.debt > 0 else "Rembourser", func():
		Jeu.commande({"cmd": "borrow", "amount": -minf(100000.0, minf(c.debt, c.cash))}))
	rb.disabled = c.debt <= 0 or c.cash <= 0
	h.add_child(rb)
	gauche.add_child(h)
	if Jeu.world.chaine:
		_banques(c)


## 0.15a7 : les trois banques, leur taux, leur durée, leurs conditions (moteur/banques.gd).
func _banques(c: T.Company) -> void:
	droite.add_child(U.titre("Trois banques", 24, S.BORDEAUX))
	var cher: float = E.chronique(Jeu.world, "taux")
	if cher > 1.0:
		droite.add_child(U.texte("[color=#a33a2a]L'argent est cher : les nouveaux prêts et le découvert coûtent %d %% de plus en ce moment. Un prêt déjà signé garde son taux.[/color]" % int(round(100 * (cher - 1.0))), 15))
	for b in Bq.liste():
		var pn := U.panneau(S.PAPIER_CLAIR, 12)
		var v := U.vbox(6)
		pn.add_child(v)
		v.add_child(U.ligne(b["nom"], "%s %% par trimestre, %d ans" % [Fmt.fr(100.0 * Bq.taux(Jeu.world, b), 1), int(b["echeances"]) / 4], S.ENCRE if cher == 1.0 else S.NEGATIF, 17))
		v.add_child(U.texte("[color=#6b5d4f]%s[/color]" % b["mot"], 14))
		var en := Bq.pret(c, b["cle"])
		if not en.is_empty():
			v.add_child(U.ligne("Reste à rembourser", "%s en %d trimestres" % [Fmt.money(en["restant"]), int(en["reste"])], S.ENCRE, 15))
			var s := U.bouton("Solder maintenant", func(): Jeu.commande({"cmd": "banque_solder", "banque": b["cle"]}), "Vous économisez les intérêts qui restent.", 15)
			s.disabled = c.cash < float(en["restant"])
			s.set_meta("banque_solder", b["cle"])
			s.custom_minimum_size.y = 56
			v.add_child(s)
		else:
			var non := Bq.refus(c, b)
			if non != "":
				v.add_child(U.texte("[color=#a33a2a]%s[/color]" % non, 15))
			else:
				var pl := Bq.plafond(c, b)
				var h := U.hbox(8)
				var sommes := [floorf(pl / 2.0 / 50000.0) * 50000.0, pl] if pl >= 200000.0 else [pl]
				for x in sommes:
					var bt := U.bouton("Emprunter %s\n%s par trimestre pour commencer" % [Fmt.money_short(x), Fmt.money_short(Bq.echeance(b, x, cher))],
							func(): Jeu.commande({"cmd": "banque", "banque": b["cle"], "montant": x}), "%s d'intérêts en tout." % Fmt.money(Bq.interets(b, x, cher)), 15)
					bt.set_meta("banque", b["cle"])
					bt.size_flags_horizontal = Control.SIZE_EXPAND_FILL
					bt.custom_minimum_size.y = 62
					h.add_child(bt)
				v.add_child(h)
		droite.add_child(pn)


## 0.14a4 : ce qui a monté et ce qui a baissé depuis le trimestre dernier, poste par poste (la somme des lignes est
## l'écart entre les deux résultats), la cause retenue, et celles des trimestres précédents (jeu/explication.gd).
func _depuis_le_trimestre_dernier() -> void:
	var ex: Dictionary = Jeu.dernier_rapport.get("explication", {})
	if ex.is_empty() and Jeu.causes.is_empty():
		return
	gauche.add_child(U.espace(6))
	var t := U.titre("Depuis le trimestre dernier", 22, S.BORDEAUX)
	t.set_meta("pont", true)
	gauche.add_child(t)
	if not ex.is_empty():
		var d: float = ex["delta"]
		gauche.add_child(U.ligne("Résultat", "%s → %s" % [Fmt.money(ex["avant"]), Fmt.money(ex["apres"])], S.ENCRE, 16))
		if ex["stable"]:
			gauche.add_child(U.texte("Résultat stable : rien de marquant d'un trimestre à l'autre.", 15))
		elif not (ex["cause"] as Dictionary).is_empty():
			gauche.add_child(U.texte("[b]%s de %s.[/b] %s" % ["En hausse" if d > 0.0 else "En baisse", Fmt.money(absf(d)), ex["cause"]["texte"]], 15))
		var n := 0
		for p in ex["postes"]:
			if n >= 6 or absf(p[2]) < 500.0:
				break
			gauche.add_child(U.ligne(p[1], ("+" if p[2] > 0.0 else "") + Fmt.money(p[2]), S.POSITIF if p[2] > 0.0 else S.NEGATIF, 15))
			n += 1
		if n > 0:
			gauche.add_child(U.texte("[color=#6b5d4f]Un montant positif a fait monter le résultat ; un montant négatif l'a fait baisser.[/color]", 13))
	var passes: Array = Jeu.causes.slice(maxi(0, Jeu.causes.size() - 7), Jeu.causes.size())
	if not ex.is_empty() and not (ex.get("cause", {}) as Dictionary).is_empty() and not passes.is_empty():
		passes = passes.slice(0, passes.size() - 1)                 # la dernière est celle qu'on vient de lire
	if not passes.is_empty():
		gauche.add_child(U.label("les trimestres précédents", 15, S.ENCRE_DOUCE))
		passes.reverse()
		for x in passes:
			gauche.add_child(U.ligne("%s — %s" % [x[0], x[2]], ("+" if float(x[4]) > 0.0 else "") + Fmt.money(float(x[4])),
					S.POSITIF if float(x[4]) > 0.0 else S.NEGATIF, 15))


func _droite() -> void:
	U.vider(droite)
	var c := Jeu.joueur
	var gr := G.new()
	gr.custom_minimum_size = Vector2(0, 250)
	gr.titre = "Valeur de l'entreprise"
	gr.series = [[c.name, Jeu.historique.get(c.name, []), Jeu.couleur(c)]]
	for x in Jeu.rivaux():
		gr.series.append([x.name, Jeu.historique.get(x.name, []), Jeu.couleur(x)])
	gr.aligner_fin = true            # 0.15a3 : un concurrent arrivé en cours de partie commence à son arrivée
	var g2 := G.new()
	g2.custom_minimum_size = Vector2(0, 200)
	g2.titre = "Résultat net par trimestre"
	g2.barres = true
	g2.series = [[c.name, c.profit_hist, Jeu.couleur(c)]]
	droite.add_child(g2)
	droite.add_child(gr)             # 0.16a4 : son propre résultat d'abord, la course ensuite
	_bilan()


func _etude() -> void:
	U.vider(gauche)
	var c := Jeu.joueur
	gauche.add_child(U.titre("Étude de marché", 24, S.BORDEAUX))
	gauche.add_child(U.texte("Pour chaque carrosserie, la voiture que le marché récompenserait le mieux aujourd'hui, face aux gammes de vos concurrents. Elle coûte %s." % Fmt.money(D.STUDY_COST), 16))
	var b := U.bouton_fort("Commander une étude — %s" % Fmt.money(D.STUDY_COST), func(): Jeu.commande({"cmd": "market_study"}), S.VERT, 17)
	b.disabled = c.cash < D.STUDY_COST
	gauche.add_child(b)
	if not Jeu.etude.is_empty():
		gauche.add_child(U.label("Étude du %s" % Jeu.etude_date, 16, S.ENCRE_DOUCE, 600))
		if Jeu.etude[0].has("concessions") and Jeu.etude[0]["concessions"] != E.dealer_keys(c):
			gauche.add_child(U.texte("[color=#a33a2a]Vos concessions ont changé depuis cette étude : ses recettes et ses gains supposent l'ancien réseau.[/color]", 14))
		# largeurs fixées : le tableau tient dans la colonne quelle que soit la longueur des noms
		const LARGEURS := [96, 270, 76, 118, 120, 200]
		var t := U.grille(6)
		t.add_theme_constant_override("h_separation", 10)
		var entetes := ["Carrosserie", "Conception conseillée (vos concessions)", "Prix", "Meilleurs quartiers", "Marge du modèle, avant frais fixes", "En face chez les concurrents"]
		for i in entetes.size():
			t.add_child(_cellule(U.label(entetes[i], 15, S.ENCRE_DOUCE, 600), LARGEURS[i]))
		for row in Jeu.etude:
			t.add_child(_cellule(U.label(D.BODIES[row["body"]].name, 16, S.ENCRE, 600), LARGEURS[0]))
			var opts := ""
			if not row["options"].is_empty():
				opts = " + " + ", ".join(row["options"].map(func(o): return D.TECH[o].name.to_lower()))
			var cellule := U.vbox(2)
			cellule.custom_minimum_size.x = LARGEURS[1]
			cellule.add_child(_cellule(U.label("%s, %s%s" % [D.ENGINES[row["engine"]].name, D.FINISHES[row["finish"]].name.to_lower(), opts], 15), LARGEURS[1]))
			var pt: Dictionary = row.get("projet_tous", {})
			if not pt.is_empty() and row.get("reseau", "") == "local" and (pt["engine"] != row["engine"] or pt["finish"] != row["finish"]
					or pt["options"] != row["options"] or absf(pt["price"] - row["price"]) > 1.0):
				var o2 := ""
				if not pt["options"].is_empty():
					o2 = " + " + ", ".join(pt["options"].map(func(o): return D.TECH[o].name.to_lower()))
				cellule.add_child(U.texte("[color=#6b5d4f]Avec des concessions partout : %s, %s%s, %s → %s / trim.[/color]" % [D.ENGINES[pt["engine"]].name,
						D.FINISHES[pt["finish"]].name.to_lower(), o2, Fmt.money(pt["price"]), Fmt.money(pt["gain"])], 13, LARGEURS[1]))
			t.add_child(cellule)
			t.add_child(U.label(Fmt.money(row["price"]), 16))
			t.add_child(_cellule(U.label(", ".join(row["districts"].map(func(k): return D.DISTRICT[k].name)), 15), LARGEURS[3]))
			var gh = row["gain_here"]
			t.add_child(_cellule(U.label(("%s / trim." % Fmt.money(gh)) if gh != null else "—", 16, S.POSITIF if gh != null and gh > 0 else S.NEGATIF), LARGEURS[4]))
			var face: Array = row.get("rivals", [])
			if face.is_empty() and row["rival"] != null:
				face = [{"company": "", "name": row["rival"]["name"], "price": row["rival"]["price"]}]
			t.add_child(_cellule(U.label("\n".join(face.map(func(x): return "%s, %s" % [x["name"], Fmt.money(x["price"])])) if not face.is_empty() else "rien", 15), LARGEURS[5]))
		gauche.add_child(t)
		gauche.add_child(U.texte("[i]« Gain » : marge supplémentaire par trimestre de la conception conseillée, une fois la voiture rodée, avec vos concessions actuelles et après déduction de ce qu'elle prendrait à vos autres modèles. Quand un réseau couvrant tous les quartiers changerait la recette, elle est indiquée en dessous avec son propre gain. Le bouton « Appliquer ce réglage » de l'écran Conception reprend la conception conseillée pour vos concessions.[/i]", 14))


## Les nouvelles des derniers trimestres.
func _nouvelles() -> void:
	U.vider(droite)
	droite.add_child(U.titre("Les dernières nouvelles", 24, S.BORDEAUX))
	var j: Array = Jeu.world.journal
	var lignes := []
	for i in range(j.size() - 1, maxi(-1, j.size() - 40), -1):
		lignes.append("[color=#8c6a2a]%s[/color]  %s" % [j[i][0], j[i][1]])
	droite.add_child(U.texte("\n".join(lignes) if not lignes.is_empty() else "[i]Rien encore.[/i]", 15))


## La banque en quatre chiffres, et ce que le banquier en dit.
func _synthese_banque() -> void:
	U.vider(synthese)
	var c := Jeu.joueur
	synthese.visible = c.capacity > 0
	if not synthese.visible:
		return
	var g := U.vbox(10)
	synthese.add_child(g)
	var du := 0.0
	for x in c.prets:
		du += float(x["restant"])
	var libre: float = maxf(0.0, c.credit_line() - c.debt)
	var t := U.hbox(10)
	g.add_child(t)
	t.add_child(U.case_chiffre("Trésorerie", Fmt.money(c.cash), "en caisse", S.ENCRE if c.cash >= 0.0 else S.NEGATIF))
	t.add_child(U.case_chiffre("Découvert", Fmt.money(c.debt), "sur %s autorisés" % Fmt.money(c.credit_line()), S.ENCRE if c.debt <= c.credit_line() else S.NEGATIF))
	t.add_child(U.case_chiffre("Prêts à rembourser", Fmt.money(du), "%d en cours" % c.prets.size() if not c.prets.is_empty() else "aucun"))
	t.add_child(U.case_chiffre("Intérêts", Fmt.money(float(c.last.get("interest", 0.0))), "au dernier trimestre"))
	var dit := ""
	if c.debt > c.credit_line():
		dit = "« Vous dépassez votre ligne de crédit. Quatre trimestres comme cela, et je ne pourrai plus vous suivre : [b]remboursez d'abord[/b]. »"
	elif c.debt > 0.5 and c.cash > c.debt:
		dit = "« Vous avez de quoi effacer votre découvert : chaque trimestre d'attente vous coûte %s. »" % Fmt.money(c.debt * D.INTEREST * E.chronique(Jeu.world, "taux"))
	elif c.debt > 0.5:
		dit = "« Il vous reste %s de découvert possible. Pour une usine ou une nouvelle voiture, un prêt coûte moins cher. »" % Fmt.money(libre)
	else:
		dit = "« Vous ne devez rien au découvert, et %s restent à votre disposition si un coup dur arrive. »" % Fmt.money(libre)
	g.add_child(P.parole("banquier", dit, 16, 62))
