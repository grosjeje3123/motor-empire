# Audit de la 0.11a5 (23 décembre 2026)

Document complet : https://claude.ai/artifact/5pXKYeoH8D99e9WH3Dezfx
Outils : `outils/audit_011a5.gd` (pause | vues | fenetres | banc), `tests/diag_auto.gd` (palmarès ajouté),
`outils/audit_ergonomie.gd`, `tests/test_rue.gd`.

Défauts relevés, par gravité :
- Haute : la fenêtre Options en partie fait 1 247 unités de haut (écran 1 200 ; dépasse de 23, 44 en Grand texte, 83 en 1080).
- Haute : le visage de la ville fait la difficulté (54 carrières automatiques : premier 10/10 en ville de familles, 7/8 en
  ville ouvrière, 1/8 notables, balnéaire, artisans, 0/6 commerce et référence).
- Moyenne : 3 coups de concurrents en onze ans face à un joueur prudent (7 face à un expansionniste) ; pluie et neige en
  pause ; chaîne de l'usine en aplats ; étiquette d'usine sous la colonne de gauche ; bandeau des nouvelles coupé.
- Basse : « Tout tourne : 0 % » ; sept rendus dans la liste ; cathodique illisible en vue d'ensemble ; le recensement ne
  visite pas les Options en partie.

Mesures : 21 tests de calcul et scénarios de référence conformes ; appels de dessin 623 (ville entière), 1 345 au zoom 0,35 ;
11 passants touchés en deux minutes (633 avant) ; 0 commande sous 7 mm sur 179.
