# Mise en forme des nombres à la française (textes du moteur et interface).
extends RefCounted


static func groupe(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = liant + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


## Symbole monétaire. Le moteur seul (tests, scénarios de référence, comparaison avec le moteur Python) écrit « € » ;
## le jeu affiche des francs (« F », posé par jeu/jeu.gd au démarrage). Les montants sont à l'échelle du nouveau
## franc de 1960 pendant toute la partie : en anciens francs, tout serait cent fois plus grand.
static var symbole := "€"
## 0.16a4 : l'espace dans les nombres. Le jeu le rend insécable (« 88 444 F » ne se coupe plus en fin de ligne) ; le moteur
## seul garde l'espace ordinaire de ses textes de référence.
static var liant := " "


static func money(x: float) -> String:
	var n := int(round(x))
	if n == 0:
		return "0" + liant + symbole
	return groupe(n) + liant + symbole


## Montant court : 1,25 M€, 350 k€, 900 € (ou MF, kF, F).
static func money_short(x: float) -> String:
	var a := absf(x)
	if a >= 1e6:
		return fr(x / 1e6, 2) + liant + "M" + symbole
	if a >= 1e4:
		return groupe(int(round(x / 1e3))) + liant + "k" + symbole
	return money(x)


## Un texte des données ou d'une ancienne sauvegarde, écrit en euros, dans la monnaie affichée.
static func local(texte: String) -> String:
	return texte if symbole == "€" else texte.replace("€", symbole)


static func fr(x: float, nd: int = 1) -> String:
	return (("%." + str(nd) + "f") % x).replace(".", ",")


static func entier(x: float) -> String:
	return groupe(int(round(x)))


## « de Montclair », « d'Adler » : la préposition élidée devant une voyelle.
static func de(nom: String) -> String:
	return ("d'" if nom.left(1).to_lower() in ["a", "e", "i", "o", "u", "y", "é", "è", "â", "ê", "î", "ô", "û", "h"] else "de ") + nom
