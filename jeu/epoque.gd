# Le calendrier d'époque (0.13a1) : ce qui change à vue d'œil dans la ville entre 1950 et 1960, sans rien changer à
# l'économie. Une seule table, par année, lue par la carte (jeu/carte.gd) et par les toits (jeu/antennes.gd) ; les
# valeurs entre deux années sont interpolées. C'est aussi là que se prolongera la partie après 1960 : il suffira
# d'ajouter des années et des colonnes.
#
#   antennes          part des toits d'habitation qui portent une antenne de télévision (l'émetteur de Lille ouvre
#                     en 1950 : la région s'équipe plus tôt que le reste du pays)
#   anciennes         voitures d'avant-guerre en circulation, en part du plafond de voitures de chaque quartier
#   garees_anciennes  part des voitures garées qui sont d'avant-guerre
#   garees            parkings occupés au moins à cette part, même avant les premières ventes des constructeurs
extends RefCounted

const D = preload("res://moteur/D.gd")

const CALENDRIER := {
	1950: {"antennes": 0.00, "anciennes": 0.30, "garees_anciennes": 0.85, "garees": 0.18, "deux_roues": 0.24},
	1951: {"antennes": 0.01, "anciennes": 0.28, "garees_anciennes": 0.75, "garees": 0.20, "deux_roues": 0.24},
	1953: {"antennes": 0.05, "anciennes": 0.21, "garees_anciennes": 0.55, "garees": 0.24, "deux_roues": 0.22},
	1955: {"antennes": 0.13, "anciennes": 0.14, "garees_anciennes": 0.35, "garees": 0.28, "deux_roues": 0.20},
	1957: {"antennes": 0.24, "anciennes": 0.08, "garees_anciennes": 0.20, "garees": 0.32, "deux_roues": 0.18},
	1960: {"antennes": 0.40, "anciennes": 0.03, "garees_anciennes": 0.08, "garees": 0.36, "deux_roues": 0.16},
	# 0.15a1 : le jeu complet va jusqu'en 1975 — la télévision partout, les voitures d'avant-guerre disparues, des
	# parkings pleins, et les deux-roues qui cèdent la rue aux autos (ce sont des cyclomoteurs plus que des vélos)
	1965: {"antennes": 0.68, "anciennes": 0.00, "garees_anciennes": 0.02, "garees": 0.46, "deux_roues": 0.13},
	1970: {"antennes": 0.86, "anciennes": 0.00, "garees_anciennes": 0.00, "garees": 0.56, "deux_roues": 0.10},
	1975: {"antennes": 0.94, "anciennes": 0.00, "garees_anciennes": 0.00, "garees": 0.64, "deux_roues": 0.08},
}


## L'année, avec sa fraction : 1953,5 au milieu de 1953.
static func annee_de(world, mois: int = 0) -> float:
	if world == null:
		return float(D.START_YEAR)
	return float(D.START_YEAR) + (float(world.t) + float(mois) / 3.0) / 4.0


## La valeur d'une colonne du calendrier à une date donnée (interpolée ; tenue avant la première et après la dernière).
static func valeur(cle: String, annee: float) -> float:
	var annees: Array = CALENDRIER.keys()
	annees.sort()
	if annee <= float(annees[0]):
		return float(CALENDRIER[annees[0]].get(cle, 0.0))
	for i in range(1, annees.size()):
		if annee <= float(annees[i]):
			var a: float = float(CALENDRIER[annees[i - 1]].get(cle, 0.0))
			var b: float = float(CALENDRIER[annees[i]].get(cle, 0.0))
			return lerpf(a, b, (annee - float(annees[i - 1])) / (float(annees[i]) - float(annees[i - 1])))
	return float(CALENDRIER[annees[-1]].get(cle, 0.0))
