# Trois banques (0.15a7, regles_010.banques) : la ligne de crédit reste au jour le jour ; chacune prête en plus une somme,
# à son taux, sur sa durée, à ses conditions. Un seul prêt en cours par banque. Actif quand World.chaine est vrai.
extends RefCounted

const E = preload("res://moteur/moteur.gd")
const D = preload("res://moteur/D.gd")
const T = preload("res://moteur/types.gd")


static func liste() -> Array:
	return D.REGLES_010.get("banques", {}).get("liste", [])


static func une(cle: String) -> Dictionary:
	for b in liste():
		if b["cle"] == cle:
			return b
	return {}


static func pret(comp: T.Company, cle: String) -> Dictionary:
	for x in comp.prets:
		if String(x.get("banque", "")) == cle:
			return x
	return {}


## Le plus que cette banque prête aujourd'hui, arrondi au-dessous à 50 000 F.
static func plafond(comp: T.Company, b: Dictionary) -> float:
	return floorf((float(b["base"]) + float(b["part_ca"]) * D.psum_last(comp.revenue_hist, 4)) / 50000.0) * 50000.0


## Pourquoi elle refuse, ou "".
static func refus(comp: T.Company, b: Dictionary) -> String:
	if not pret(comp, b["cle"]).is_empty():
		return "Votre prêt en cours d'abord."
	if comp.reputation < float(b.get("reputation", 0.0)):
		return "Elle attend une réputation de %d." % int(b["reputation"])
	var n := int(b.get("benefices", 0))
	if n > 0:
		if comp.profit_hist.size() < n:
			return "Elle veut voir une année entière de comptes."
		if D.psum_last(comp.profit_hist, n) <= 0.0:
			return "Elle attend une année de bénéfices."
	if b.get("sans_decouvert", false) and comp.debt > comp.credit_line():
		return "Vous dépassez déjà votre ligne de crédit."
	if plafond(comp, b) < 50000.0:
		return "Rien à prêter pour l'instant."
	return ""


## 0.17a1 : le taux du jour ; il monte quand l'État serre le crédit (1974). Un prêt signé garde le sien.
static func taux(world: T.World, b: Dictionary) -> float:
	return float(b["taux"]) * E.chronique(world, "taux")


## Intérêts versés en tout pour une somme empruntée (le capital se rembourse à parts égales).
static func interets(b: Dictionary, montant: float, cherte: float = 1.0) -> float:
	var n := int(b["echeances"])
	return montant * float(b["taux"]) * cherte * (n + 1) / 2.0


static func echeance(b: Dictionary, montant: float, cherte: float = 1.0) -> float:
	return montant / int(b["echeances"]) + montant * float(b["taux"]) * cherte
