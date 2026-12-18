# Mise en forme des nombres à la française (textes du moteur et interface).
extends RefCounted


static func groupe(n: int) -> String:
	var s := str(absi(n))
	var out := ""
	while s.length() > 3:
		out = " " + s.right(3) + out
		s = s.left(s.length() - 3)
	return ("-" if n < 0 else "") + s + out


static func money(x: float) -> String:
	var n := int(round(x))
	if n == 0:
		return "0 €"
	return groupe(n) + " €"


## Montant court : 1,25 M€, 350 k€, 900 €.
static func money_short(x: float) -> String:
	var a := absf(x)
	if a >= 1e6:
		return fr(x / 1e6, 2) + " M€"
	if a >= 1e4:
		return groupe(int(round(x / 1e3))) + " k€"
	return money(x)


static func fr(x: float, nd: int = 1) -> String:
	return (("%." + str(nd) + "f") % x).replace(".", ",")


static func entier(x: float) -> String:
	return groupe(int(round(x)))
