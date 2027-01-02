# Motor Empire 0.8 et 0.9 — notes pour la relecture et la session de test

État au 1er janvier 2027, version 0.18-alpha6. Le détail des règles est dans `docs/MOTEUR.md`, sections 16 à 42.

## Ce que la 0.8 ajoute

Des **offres ponctuelles**, apportées par les personnages, chacune avec ses chiffres et son revers. Une offre
arrive avec le rapport du trimestre, reste deux trimestres, puis expire. Au plus une offre en attente par
entreprise ; Montclair et Adler reçoivent les mêmes et répondent selon leur intérêt. Environ dix offres par
partie de onze ans.

| Famille | Personnage | Quand | Revers |
|---|---|---|---|
| Commande de flotte | maire (commune) ou directrice commerciale | modèle utilitaire, berline ou break qui se vend | remise de 8 à 18 % ; voitures prises avant les concessions ; pénalité plafonnée si non livrées ; déclinée, elle part chez un concurrent |
| Prêt d'agrandissement | banquier | usine à 90 %, clients perdus, trésorerie courte | 12 échéances à 1 % par trimestre |
| Modernisation de l'outillage | directeur d'usine | deux trimestres à 85 % ou plus | dépense du trimestre ; chantier : un quart de l'usine arrêté ce trimestre ; −4 % de coût de revient sur les places du moment, trois fois au plus ; à étendre après un agrandissement |
| Terrain cédé par la ville | maire | un quartier que la ville veut animer, où l'on n'a pas de concession | 80 % du prix, mais le quartier n'est pas choisi pour vous, et la concession a ses frais fixes ; la carte donne la prévision du jour et celle à terme |
| Transfert de technologie | ingénieur en chef | à partir de 1952, recherche en cours sans brevet | 150 % de ce qui reste à financer ; acquis tout de suite |
| Match de presse (L'Écho de l'Automobile) | journaliste | voiture récente face à la plus vendue des concurrentes | ±5 points de réputation ; pronostic affiché (favori, serré, outsider) |
| Revendication du personnel | délégué du personnel | usine à 80 %, année bénéficiaire | prime ; refusée, 35 % de risque de grève (−40 % de capacité et 40 % du stock bloqué pendant un trimestre) |

## Ce que la 0.18a5 et la 0.18a6 apportent : comprendre, prévenir, savourer

Réponse à l'audit GPT de la 0.18a4. La 0.18a6 corrige deux défauts trouvés dans la 0.18a5 en la faisant jouer seule pendant des dizaines
de parties : la page d'une voiture qui fait carrière revenait après chaque restylage, et le nom proposé pour la remplaçante d'une
voiture restylée pouvait déjà être pris.

**Deux défauts corrigés.**
- « Dessiner sa remplaçante » ouvre le bureau d'études sur la voiture à remplacer : carrosserie, moteur, finition, équipements, ligne et
  prix. Elle prend le nom de la génération suivante (Junior II), et un bandeau rappelle qui elle remplacera. Tout reste modifiable.
- Le banquier ne dit plus que la caisse est « descendue » quand elle monte. Il compare les trois dernières clôtures, et explique qu'une
  perte comptable peut venir des amortissements.

**Pourquoi les ventes ont bougé.** Au-delà de 15 % d'écart, le bilan montre en haut « 123 → 79 » et jusqu'à trois causes chiffrées : une
panne, un agent parti, un prix changé, un concurrent, le Salon, la réclame. Trois clients sur dix de moins arrêtent le temps.

**La panne se voit venir.** Le risque s'affiche dès « moyen » dans « À votre attention », avec un bouton pour passer aux essais poussés ;
l'ingénieur prévient une fois par an ; les essais se règlent aussi au bureau d'études. Le jour de la panne, la page dit le risque couru,
la part de recherche et celle qu'il fallait. Un petit changement de prix ne déplace presque plus la crise d'un constructeur à l'autre.

**L'avenir de la gamme** précise que la prévision est « à marché égal », ajoute en contour la croissance habituelle de la ville (environ
6 % par an) et trace le seuil d'équilibre.

**L'assemblée des actionnaires** se tient chaque décembre à partir de 1961, qu'il y ait un versement ou non. Le banquier en rend compte.

**Les patrons ont un visage** : huit portraits, dans Direction, les dossiers, les bilans et les unes. Après un scandale, c'est le
successeur qu'on voit.

**Les réussites ont leur une** : un concurrent dépassé ou tombé, la première place, un succès dès la sortie, une voiture qui fait
carrière, ses adieux, les clients revenus après une panne, la fin des pertes. Chacune se raconte une fois.

**Tenir et gagner jusqu'en 1975 : 60 parties simulées, difficulté normale.**

| Qui joue | Parties | Tiennent jusqu'en 1975 | Finissent premières | Rang moyen |
|---|---|---|---|---|
| Joueur appliqué : suit les conseils, renouvelle, cherche, fait rouler ses voitures | 24 | 24 | 1 | 3,3 sur 4,4 |
| Le même, qui emprunte en plus | 6 | 6 | 1 | 3,7 sur 4,3 |
| Le même, qui ouvre en plus des agences à l'étranger | 6 | 5 | 0 | 3,6 sur 4,6 |
| L'automate des concurrents, à la place du joueur | 24 | 23 | 8 | 1,9 sur 4,1 |

- Une maison bien tenue survit ; elle gagne rarement. L'automate gagne une partie sur trois, à peu près sa part à quatre constructeurs.
- La différence se fait avant 1957. Dans la même ville (graine 4), l'automate a en 1956 une usine de 422 places et 6 concessions, et vend
  471 voitures par trimestre ; le joueur appliqué en est à 250 places, 4 concessions et 246 voitures.
- Couper la recherche quand les comptes sont mauvais coûte cher : 5 faillites sur les 11 premières parties, jouées avec cette habitude,
  contre 1 sur 36 sans elle. La première série a été interrompue, c'est donc un ordre de grandeur. Le jeu le dit maintenant dans la
  réunion de crise, et rappelle une recherche laissée sans budget.
- La panne en série a frappé le joueur appliqué dans 3 parties sur 24, l'automate dans 8.
- Six parties ne suffisent pas à juger l'emprunt et l'étranger : les écarts d'une ville à l'autre sont trop grands.

## Ce que la 0.18a4 apporte : voir venir les années 60

Réponse à l'audit GPT de la 0.18a3 (568 trimestres simulés, deux campagnes longues).

**Une partie rechargée continue à l'identique.** Recharger regarnissait les vitrines des concurrents un trimestre trop tôt, et la suite
changeait. Corrigé, avec un essai qui recharge la partie à chaque trimestre jusqu'en 1975 et compare tout. Il a trouvé deux autres
défauts, corrigés : les voitures de flotte roulaient en double après un rechargement, et une très vieille sauvegarde ne s'ouvrait plus.

**L'avenir de la gamme** (Catalogue, et « À votre attention »). Pour chaque voiture, les ventes attendues sur cinq ans, les causes de la
baisse (ligne démodée, confort, performances, fiabilité, sécurité) et les gestes qui y répondent, chiffrés : moderniser, ou dessiner la
remplaçante. La prévision compte aussi ce que les concurrents prennent d'ordinaire à une gamme qui ne bouge pas.

**Le conseil de direction**, au printemps 1959 puis au printemps 1966, dans la partie longue. La même fenêtre s'ouvre seule, avec ce que l'acheteur
trouvera normal six ans plus tard, votre taille face au plus gros concurrent (et ce que coûte une étude par voiture vendue), et une
liste de ce qui est prêt ou non.

**Au bureau d'études**
- L'écran dit ce que la voiture vendra dans trois ans, et propose le moteur ou la finition qui dure mieux. Fin 1961, une citadine
  Économique perd 42 % de ses clients en trois ans, une Standard 25 %.
- Le remboursement d'une étude se calcule sur trois ans, en comptant les clients que l'ancienne voiture aurait perdus. Avant, l'écran
  pouvait dire « jamais remboursée » d'une remplaçante nécessaire.
- Quand la caisse dort, le jeu propose la carrosserie qui manque, avec son gain et son délai de remboursement.

**Les actionnaires préviennent.** Finances annonce la prochaine assemblée de décembre (caisse prévue, réserve, somme versée), « À votre
attention » le dit dès le printemps, et le bilan de décembre pose le compte ligne à ligne. La règle n'a pas changé.

**Le Salon se joue.** Chaque octobre à partir de 1951, vous présentez une voiture et le public vote.
- Prix du public : un an de ventes en hausse d'environ un quart pour la voiture primée. Prix de la technique : un effet plus faible, et
  de la réputation. Une nouveauté trop chère se fait railler par la presse.
- On peut prendre son stand en octobre, sans attendre l'offre du printemps. Un prototype peut concourir.
- Les concurrents concourent aux mêmes règles et gagnent souvent.

**Les patrons d'en face parlent.** Édouard Montclair, Ernest Adler, Aldo Bellandi et Werner Kessler réagissent quand vous les dépassez, ouvrez
dans leur quartier, baissez un prix ou tombez en panne. Une dizaine de phrases par partie ; elles ne changent rien aux comptes.

**La carte.** Les noms cherchent une place qui ne cache ni concession ni usine voisine. Bellandi passe au jaune si vous roulez en rouge,
Kessler au bleu ciel si vous roulez en ocre.

**Peut-on tenir jusqu'en 1975 ?** Oui, en difficulté normale, à condition de se servir des écrans. Un joueur simulé qui renouvelle sa
gamme, agrandit, cherche et fait de la réclame a tenu dans les 6 villes essayées, avec ou sans les nouveaux conseils. En les suivant, il
vend 27 % de voitures de plus en 1968 et 49 % de plus en 1974, et finit un rang plus haut en moyenne. Il ne termine jamais premier.
L'automate qui conduit les concurrents, mis à sa place, gagne une partie sur trois. La campagne passive de l'audit fait toujours
faillite en 1967.

**Équilibre** (24 carrières automatiques jusqu'en 1975, mêmes villes et mêmes graines qu'en 0.18a3)

| | 0.18a3 | 0.18a4 | Cible |
|---|---|---|---|
| Parties où la tête change après 1962 | 67 % | 79 % | 75 % |
| Changements durables de premier, par partie | 2,2 | 2,6 | 2 à 5 |
| Premier en 1955 et encore en 1975 | 46 % | 54 % | 40 à 60 % |
| Dernier en 1955, premier en 1975 | 8 % | 21 % | 10 à 20 % |
| Constructeurs en vie en 1975 | 4,0 | 3,9 | 3 à 5 |
| Premier en 1975 : Minerva / Adler / Montclair | 16 / 7 / 1 | 8 / 11 / 5 | partagé |

Seule nouveauté de la 0.18a4 qui agisse sur les concurrents, le Salon fait tourner les premières places.

## Ce que la 0.18a3 apporte : des crises qui font basculer le classement

**Le vice de série, une fois par partie.** Entre 1961 et 1969 (1955 à 1958 dans la partie courte), une voiture vendue par milliers
tombe en panne partout.
- **Qui** : surtout celui qui vend beaucoup et met peu en recherche au regard de ce qu'il pourrait y mettre (bénéfices et argent qui
  dort en caisse compris). Une maison au bord de la faillite est épargnée. Si tout le monde fait ce qu'il faut, personne n'est frappé
  cette année-là, et le tirage se refait un an plus tard.
- **Le voir venir** : la fenêtre Recherche affiche le risque (faible, moyen, élevé), et « À votre attention » prévient quand il est élevé.
- **Essais d'endurance** (Recherche) : aucun, courants ou poussés. Poussés, ils coûtent 1,8 % des ventes, divisent le risque par trois
  environ et donnent 2 points de fiabilité à toute la gamme.
- **Si c'est vous** : rappeler toutes les voitures, réparer en silence (une chance sur deux que L'Écho l'apprenne) ou nier.
- **Si c'est un autre** : ses clients cherchent une autre marque. Le mieux placé de ses rivaux, vous compris, reçoit un agrandissement
  d'usine de plus ; si c'est un concurrent, ses actionnaires lui remettent aussi de l'argent. Un de ses agents peut changer d'enseigne, et on le voit en ville.
- **En ville** : les voitures en panne font la queue, capot fumant, dans la cour de ses concessions pendant un an.

**Le scandale du patron**, chez un concurrent, dans deux parties sur trois. Une photo au casino, une démission, trois trimestres sans
tête, puis un successeur pressé de faire ses preuves. Adler, qui vit de son image, y perd plus que les autres.

**La fiabilité compte davantage avec les années.** À partir de 1961, les acheteurs jugent normale une fiabilité de 80, puis de 93 en
1975. En dessous, la demande baisse.

**Équilibre** (36 carrières automatiques jusqu'en 1975, les mêmes villes et les mêmes graines qu'en 0.18a2)

| | 0.18a2 | 0.18a3 | Cible |
|---|---|---|---|
| Parties où la tête change après 1962 | 45 % | 70 % | 75 % |
| Changements durables de premier, par partie | 2,0 | 2,5 | 2 à 5 |
| Premier en 1955 et encore en 1975 | 50 % | 44 % | 40 à 60 % |
| Dernier en 1955, premier en 1975 | 25 % | 19 % | 10 à 20 % |
| Constructeurs en vie en 1975 | 3,8 | 4,0 | 3 à 5 |

Le vice de série a frappé le premier 26 fois, le deuxième 6 fois, le troisième 2 fois ; deux parties y ont échappé. Le premier frappé a
perdu sa place dans les quatre ans 25 fois sur 26, et l'a retrouvée en 1975 17 fois : on tombe, on peut revenir.

Fichiers : `moteur/crises.gd`, `regles_010.crises`, `jeu/pannes.gd`, `jeu/evenements.gd`, `jeu/ecrans/recherche.gd`. Essais :
`tests/test_crises.gd`, `tests/test_interface_18a3.gd`.

## Ce que la 0.18a2 apporte : la rivière et l'intérieur

**Trois paysages.** À la fondation, on choisit Côte, Rivière, Intérieur, ou « Au hasard ». « Tirer une autre ville » reste dans le
paysage choisi, et le choix est gardé pour la partie suivante. Quarante et une villes en tout : vingt et une sur la côte (dont la ville
d'origine), dix sur une rivière, dix à l'intérieur.

**Ville de rivière.** La rivière la traverse de part en part.
- Usines, cités ouvrières et centre d'un côté ; villas, parc et une partie des pavillons sur l'autre rive.
- Des quais de pierre plantés d'arbres là où la ville borde l'eau, des ponts à parapets, des péniches : deux descendent le courant et
  passent sous les ponts, une ou deux restent à quai.

**Ville de l'intérieur.** Des champs de tous les côtés.
- Un peu plus petite que les autres : 45 à 54 îlots de maisons à racheter, contre 56 à 70 sur une rivière et 54 à 76 sur la côte.

**Ce qui remplace la mer**
- Le casino et les grands hôtels sont face au grand parc du quartier touristique.
- La fête foraine s'installe dans un pré au bord de la ville. Le rallye, la flamme et le défilé passent sur les quais, ou
  dans la grande rue d'une ville de l'intérieur ; le carnaval prend une grande rue dans les deux cas.
- Les annonces, les pages de L'Écho, leurs photos vues d'avion et les noms des terrains d'usine sont ceux du paysage : « Route du Pont »
  ou « Route Nationale » au lieu de « Route de la Mer ».
- Aucun terrain n'y est « face à la mer » : la mairie est la seule vue qui compte.

**Équilibre** (72 carrières automatiques, 1950–1975, dans les villes tirées au sort)

| | Côte (36) | Rivière (18) | Intérieur (18) | Ensemble | Cible |
|---|---|---|---|---|---|
| Premier en 1955 et encore en 1975 | 50 % | 61 % | 61 % | 56 % | 40 à 60 % |
| Dernier en 1955, premier en 1975 | 25 % | 17 % | 6 % | 18 % | 10 à 20 % |
| Changements durables de premier (moyenne) | 2,0 | 2,0 | 2,3 | 2,1 | 2 à 5 |
| Constructeurs en vie en 1975 | 3,8 | 3,7 | 3,7 | 3,8 | 3 à 5 |
| Avance du premier sur le deuxième | × 1,9 | × 1,7 | × 1,6 | | |

Dix-huit carrières ne suffisent pas pour distinguer 50 % de 61 % : rien ne montre qu'un paysage soit plus facile qu'un autre.

Fichiers : `ville/ville.gd` (quais, champ de foire, rues de fête, hôtels), `ville/sol.gd` (`_quais`, `_ponts`), `jeu/peniches.gd`,
`moteur/D.gd` (`local`), `outils/peniche/`. Essais : `tests/test_interface_18a2.gd`.

## Ce que la 0.18a1 apporte : une autre ville à chaque partie, et des concessions où l'on veut

**Vingt villes côtières en plus de la ville d'origine.** « Nouvelle partie » en tire une au sort. À la fondation, un plan, un
nom et une phrase disent ce qui la distingue ; on peut en tirer une autre, ou reprendre la ville d'origine.
- **Disposition** : chaque ville a ses rues, ses quartiers, sa gare et ses champs. Une sur deux est retournée (le sud au nord).
- **Quantité** : chaque quartier a de 20 % d'îlots en moins à 20 % en plus que dans la ville d'origine. Ses acheteurs suivent ;
  le total de la ville, lui, ne change pas.
- **Usines** : toujours en périphérie. Les trois terrains changent de main d'une partie à l'autre.
- **Terrains de concession** : 17 à 20 par ville, deux au moins par quartier.
- Les défis se jouent toujours dans la ville d'origine. La sauvegarde retient la ville.

**Racheter un îlot de maisons.** Dans la fiche d'un quartier, « Choisir un îlot sur la carte » encadre d'orange ceux qui peuvent
laisser la place à une concession : 54 à 76 par ville de la côte, en plus des terrains à vendre (58 dans la ville d'origine).
- Prix : celui d'un terrain au même endroit, plus la moitié pour les maisons, plus 30 000 F de démolition.
- On rase pendant le trimestre, la concession ouvre au suivant. Un seul chantier de ce genre à la fois.
- L'îlot reste ensuite un terrain : on le retrouve à vendre si la concession ferme.
- Vos concurrents le font aussi, quand un quartier n'a plus de terrain libre.
- Église, mairie, école, banque, cinéma, commerces et bâtiments de vos interlocuteurs ne se rachètent pas.

L'équilibre mesuré est dans le tableau de la 0.18a2, ci-dessus.

Fichiers : `outils/villes/` (tirage, contrôle, choix), `ville/cartes/`, `jeu/plan_ville.gd`, `moteur/D.gd` (`charger_ville`),
`moteur/moteur.gd` (`racheter`), `ville/ville.gd` (`raser`). Essais : `tests/test_villes.gd`, `tests/test_interface_18a1.gd`.

## Ce que la 0.17a1 apporte : les années 1961 à 1975 ont enfin leurs événements

Dans le jeu complet, chaque année a maintenant son événement, comme de 1950 à 1960. La mention « en chantier » disparaît.
Tout vaut dans les parties jusqu'en 1975 commencées depuis la 0.15a5 ; la démonstration 1950–1960 ne change pas.

**Quinze événements, avec leur page de L'Écho**

| Année | Événement | Ce que ça change |
|---|---|---|
| 1961 | L'autoroute arrive | performances + 15 % pendant un an ; **décision** |
| 1962 | La fête foraine | en ville |
| 1963 | L'hiver du siècle | − 7 % d'acheteurs ce trimestre ; ville sous la neige |
| 1964 | La quatrième semaine de congés | + 3 % d'acheteurs ; plage bondée tous les étés |
| 1965 | La ruée vers la campagne | côté pratique + 15 % pendant un an |
| 1966 | Le rallye d'hiver | performances et prestige + 10 % ; en ville ; **décision** |
| 1967 | La télévision en couleur | prestige + 10 % pendant un an |
| 1968 | La flamme olympique (puis Mai 68) | en ville |
| 1969 | La Lune, puis le franc dévalué | en ville ; nos voitures − 11 % à l'étranger jusqu'à fin 1970 |
| 1970 | La sécurité à la une (déjà là) | **décision** |
| 1971 | La colère des chaînes | usines à 85 % ; piquets ; **décision** |
| 1972 | Une rue rendue aux piétons | en ville, pour toujours |
| 1973 | Vitesse limitée, ceinture obligatoire (puis le choc pétrolier) | performances − 20 %, fiabilité + 10 % ; rues vides l'hiver |
| 1974 | L'argent cher | découvert et nouveaux prêts + 40 % pendant un an ; **décision** |
| 1975 | Les vingt-cinq ans | en ville ; **décision** |

« Performances + 15 % » : leur poids dans le choix des acheteurs. La page chiffre l'effet pour vous et vos concurrents.

**Ce qui se voit en ville**
- **La fête foraine** sur la digue, du printemps à la rentrée : grande roue qui tourne, manège, chaises volantes, autos tamponneuses, baraques, ballons.
- **Le rallye**, **la flamme** et **le défilé** passent sur le front de mer : rues barrées, foule, bandeau « Suivre ». Le défilé
  montre les voitures que les usines de la ville ont vraiment sorties depuis 1950, de la plus ancienne à la plus récente.
- **La nuit de la Lune** : la ville s'assombrit, les réverbères s'allument, chaque fenêtre luit du bleu d'un téléviseur.
- **La rue piétonne** : dalles, jardinières, terrasses ; les voitures n'y passent plus.

**Neuf grandes décisions** au lieu de quatre : l'autoroute, le rallye, la colère des chaînes, l'argent cher et les vingt-cinq ans
s'ajoutent à Suez, Mai 68, la sécurité et le choc pétrolier.

**La réclame à la télévision**, à partir d'octobre 1968 : 110 000 F par trimestre, notoriété + 14 points visés. Chère : il faut
vendre beaucoup pour la payer, et la fenêtre le chiffre. Le spot se regarde, avec votre voiture. Les concurrents y vont aussi
quand elle se paie.

**Finances en trois onglets**, au lieu d'une longue page :
- **Les comptes** : le diagnostic, le compte de résultat, ce qui a changé, les courbes et le bilan.
- **La banque** : trésorerie, découvert, prêts et intérêts en quatre chiffres, puis le découvert et les trois banques.
- **Étude de marché** : le tableau de l'étude, et les nouvelles des derniers trimestres.

**Équilibre** (36 carrières automatiques, 1950–1975)

| | 0.16a5 | 0.17a1 | Cible |
|---|---|---|---|
| Premier en 1955 et encore en 1975 | 58 % | 53 % | 40 à 60 % |
| Dernier en 1955, premier en 1975 | 8 % | 8 % | 10 à 20 % |
| Changements durables de premier | 2,1 | 2,1 | 2 à 5 |
| Constructeurs en vie en 1975 | 3,7 | 3,6 | 3 à 5 |
| Avance du premier sur le deuxième | × 1,83 | × 1,76 | |

Aussi : le banquier n'appelle plus à la prudence quand la demande s'emballe (1963) ; une erreur dans le film « La ville au fil
des ans » (des antennes ne suivaient plus) est corrigée ; l'hiver, les réverbères ne font plus de disques blancs sur la neige.

Les photos des unes sont pour l'instant des vues d'avion prises dans la ville du jeu ; huit pages n'en ont pas. Prompts prêts :
`docs/PROMPTS_PRESSE_0.17.md`.

Fichiers : `jeu/ecrans/finances.gd`, `banque.gd`, `etude.gd`, `moteur/donnees.json` (`regles_010.chronique_suite`, `carrefours`, `campagnes.television`), `jeu/fetes.gd`,
`jeu/spot_tele.gd`, `jeu/tour.gd`, `jeu/evenements.gd`, `outils/foraine/`, `outils/presse/ville.py`, `tests/test_suite.gd`,
`tests/test_interface_17a1.gd`, `tests/test_partie_1975.gd`.

## Ce que la 0.16a5 apporte : la première voiture, le coupé, un classement plus disputé

**La première voiture en deux étapes**
- D'abord **le projet** : les deux que l'étude conseille pour vos quartiers, en image, avec prix, ventes, résultat, usine et
  argent restant ; à côté, les autres carrosseries. Ensuite seulement **le dessin**, avec tous les réglages. On revient aux
  projets quand on veut.
- Un projet ne porte plus le nom d'une voiture en vente : « Nouveau projet · Grand Sport II », et le catalogue garde « Grand Sport ».

**La ville**
- **Parts de marché** : une barre en couleurs sous le nom du quartier, avec le premier et sa part. Les étiquettes voisines
  (Bourgeois et Touristique) ne se touchent plus.
- Dans cette lecture, les usines disent leur part des ventes de la ville.

**Le coupé en première voiture**
- Le défaut : un quartier populaire ne se rembourse qu'avec une voiture populaire, et l'inverse aussi. Les deux étaient
  chiffrés séparément : une maison de luxe restait dix ans à deux concessions et 160 places, des millions en caisse.
- **La percée** : à partir de 1953, avec de l'argent d'avance et moins de cinq concessions, le jeu chiffre ensemble le terrain,
  la voiture et les places d'usine. Si le tout se rembourse, la directrice commerciale vous le propose dans « À votre
  attention ». Rien ne se fait sans vous. Les concurrents en font aussi, et la presse le dit.

**Le classement**
- **Un groupe étranger** entre au capital d'un concurrent historique distancé, à partir de 1960 : argent, méthodes, techniques.
- **Bellandi et Kessler** ont une filiale d'importateur, avec des agents : frais plus légers. Bellandi faisait
  faillite dans trois parties sur quatre.
- À partir de 1960, tous les constructeurs ont droit au même nombre de modèles que vous.

Mesuré sur des carrières entières (1950–1975), toutes jouées par le programme, vous compris :

| | 0.16a4 (33 parties) | 0.16a5 (36 parties) | Cible |
|---|---|---|---|
| Premier en 1955 et encore en 1975 | 61 % | 58 % | 40 à 60 % |
| Dernier en 1955, premier en 1975 | 18 % | 8 % | 10 à 20 % |
| Changements durables de premier | 1,6 | 2,1 | 2 à 5 |
| Constructeurs en vie en 1975 | 3,4 | 3,7 | 3 à 5 |
| Avance du premier sur le deuxième | × 2,55 | × 1,83 | |
| Coupé en première voiture : parties gagnées | 0 sur 6 | 3 sur 6 | |
| Coupé en première voiture : rang moyen | 2,8 | 1,5 | |
| Faillites de Bellandi | 25 sur 33 | 8 sur 36 | |

Un point reste sous sa cible : le dernier de 1955 ne gagne plus qu'une fois sur douze.

## Ce que la 0.16a4 apporte : l'audit d'ergonomie de GPT

Vingt points examinés, un par un, dans le jeu et pas seulement sur les captures.

**La ville**
- **À votre attention** : une seule affaire développée, la plus pressée ; les autres en une ligne, qu'un toucher ouvre. Un
  déficit s'y lit en trois chiffres : ventes prévues, ventes pour l'équilibre, combien il en manque. Le repli est dans l'en-tête.
- **Premier trimestre** : « Votre première voiture est en vente ! », avec le chemin vers ses ventes.
- **Un seul bouton pour le temps** : « Pause » quand il passe, « Reprendre » à l'arrêt.
- La fiche d'un quartier ne passe plus sous la barre du bas ; la lecture « Ville » s'appelle « Vue normale ».
- **Choix des deux quartiers** : les deux choisis côte à côte (acheteurs, prix, goûts, concurrents), texte raccourci.

**Décider**
- **Essayer un prix** (Catalogue) : ventes, marge par voiture et marge de la gamme, aujourd'hui et à l'essai. Rien ne change
  avant « Appliquer ». « Prix conseillé » cherche celui qui rapporte le plus à la gamme.
- **Une étude qui ne se rembourserait pas** avant la fin de la partie le dit et demande confirmation, sans l'interdire.
- **Offres** : à payer, ce qui restera, remboursé en combien de trimestres (terrains) ; commande de flotte chiffrée en tête.
- **Campagnes** : coût total de la durée choisie, ventes et marge en plus, calculées par le moteur avec et sans elle.
- **Recherche** : durée de chaque programme au budget d'aujourd'hui ; les équipes en plus passent après les programmes.

**Comprendre**
- **Finances** : une bande de diagnostic (résultat, trésorerie, ventes, équilibre), le banquier qui dit pourquoi, trois chemins.
- **Concessions** en tableau, et le compte des ventes enfin complet : par les concessions, venues de quartiers sans concession,
  flottes, étranger.
- **Usine** : le bandeau de la chaîne ne parle que du trimestre en cours ; l'utilisation est celle du trimestre passé.
- **Rapport trimestriel** : résultat, ventes et trésorerie en grand, d'abord.

**Voir et toucher**
- **Fermer** est toujours en haut à droite, avec le même bouton. Les messages s'affichent en haut : en bas, ils pouvaient
  recouvrir le grand bouton d'une fenêtre.
- L'italique sortait à la graisse la plus maigre : gris pâle, illisible. Corrigé partout. Cases à cocher deux fois plus grandes.
- Montants insécables (« 88 444 F » ne se coupe plus) ; « l'Aronde » et non « la Aronde ».
- **Concurrents** : leurs voitures en image, avec prix et ventes. **Votre cap** : les trophées gagnés. **Bureau** : « Voir les objets ».

**Défauts corrigés** : l'alerte de pertes donnait la marge d'une voiture à la place des ventes prévues ; le bandeau du Tour
restait après son trimestre.

**Écarté ou remis à plus tard** : le message « usine achetée » sur la première voiture n'existe pas en partie (il venait du
script de captures) ; « bureau des alertes » contre « bureau du président » est réglé par « Votre courrier » ; la refonte de
l'écran de la première voiture en deux étapes attend un essai avec de vrais débutants.

Essai : `tests/test_interface_16a4.gd`. Captures d'un parcours : `outils/captures_ux.gd`. Aucune règle du moteur n'a changé.

## Ce que la 0.16a3 apporte : les retours du 28 décembre

Essai du joueur sur tablette (0.16a2) : le dézoom est bon. Ses remarques, dans l'ordre :

- **L'accueil** : la ville derrière le menu n'est plus qu'un décor. La toucher n'ouvre plus de fiche, et la barre « Ville,
  Ventes, Production… » ne reste plus affichée au retour d'une partie.
- **Le doigt fait défiler partout.** Dans toutes les fenêtres, textes, cadres et boutons retenaient le glissement : seuls les
  vides répondaient. Réglé d'un coup (`jeu/principal.gd`, `_laisser_defiler`).
- **Le dossier d'un concurrent** : les trois coups bas côte à côte, chance et risque en grand, sans rien faire défiler, même
  en grand texte. On passe d'un concurrent à l'autre en haut.
- **L'histoire à la une** : quatorze événements en édition spéciale de L'Écho, photo, article, conséquences pour le pays, pour
  le joueur et pour ses concurrents, chiffrées par le moteur (`jeu/evenements.gd`). La décision, s'il y en a une, est dans la
  même page. Aucun effet n'a changé.
- **Le Tour traverse la ville** (`jeu/tour.gd`) : en juillet, tous les trois ou quatre ans, parcours différent à chaque fois.
  Les rues ferment, les voitures attendent aux barrières ou font le tour, jusqu'à 800 spectateurs, la caravane, l'échappée,
  un peloton de 45 coureurs. Bandeau « Suivre la course ».
- **Le meeting aérien** (`jeu/meeting.gd`) : en août, d'autres années que le Tour, cinq numéros, avec les avions de l'époque.
  Les mêmes avions servent au 14 Juillet.

Images de GPT : `outils/presse`, `outils/deux_roues_tour`. Avions vus sous 16 angles : `outils/vehicules3d/avion.gd`.
Essais : `tests/test_interface_16a3.gd`, `tests/test_evenements.gd`, `tests/test_tour.gd`.

## Ce que la 0.16a2 apporte : les années 1960 et 1970 en images

Images de GPT, découpées et calées ici. Affaire de dessin seulement : aucune règle ne change.

- **Les concessions** : modernisées entre 1963 et 1967, reconstruites entre 1971 et 1974 (un trimestre de chantier), chacune
  à sa date. Bandeau, enseigne et plateau prennent la couleur de la marque.
- **L'usine** : bardage clair, sheds vitrés, bureaux de verre, chaufferie au fioul, cheminée d'acier. Dès la fin des travaux
  pour qui a choisi de moderniser en 1962 ; entre 1968 et 1971 pour les autres ; à partir de 1965 pour les usines bâties
  ailleurs.
- **Le bureau du président** : une quatrième étape, à partir de 1970, pour une marque installée (4 000 voitures vendues).
- **Le Salon de l'automobile** : porte de Versailles à partir de 1962, comme en vrai.

Fichiers : `outils/batiments/concessions/decouper.py`, `outils/batiments/usine_70/decouper.py`, `ville/ville.gd`
(`CONC_EPOQUES`, `USINE_70`, `moderniser_usine`), `jeu/carte.gd` (`epoque_concession`, `usine_moderne`), `jeu/salon_vue.gd`,
`jeu/principal.gd` (`ZONES_VARIANTES`). Essai : `tests/test_interface_16a2.gd`.

## Ce que la 0.16a1 apporte : un classement qui bouge, un bureau, des exportations justes

Réponse à l'audit de la 0.15a7. Les règles valent dans les parties neuves ; les parties en cours gardent les leurs.

**Les remontées.** Cause trouvée : dès 1959, les usines des concurrents étaient à leur taille limite et vendaient le même
nombre de voitures seize ans de suite. Cinq règles : un agrandissement de plus en 1960, 1965 et 1971 (sauf au-delà de 40 % de
la ville) ; les concurrents bâtissent aussi sur les terrains de la carte ; ils suivent un segment qui rapporte en trois
trimestres ; une marque qui dépasse 35 % des ventes de la ville lasse ; les directions changent, un premier s'endort, un
dernier ose. Les nouvelles et la fenêtre Concurrents le disent.

Mesure : carrières automatiques jusqu'en 1975, cinq ouvertures, sept villes (14 avant, 100 après).

| | Visé par l'audit | 0.15a7 | 0.16a1 |
|---|---|---|---|
| Premier fin 1955, encore premier fin 1975 | 40 à 60 % | 79 % | 55 % |
| Dernier fin 1955, premier fin 1975 | 10 à 20 % | 7 % | 18 % |
| Changements durables de premier | 2 à 5 | 1,0 | 1,5 |
| Constructeurs en vie en 1975 | 3 à 5 | 3,8 | 3,5 |
| Trimestres seul sur sa carrosserie (médiane) | 2 à 5 | 8 | 5 |

Reste : le premier change trop peu (une carrière sur cinq n'en voit aucun). L'ouverture compte encore : la citadine finit
première 17 fois sur 20, le coupé 2 fois sur 20. La citadine ne donne pourtant pas une avance immédiate : dans plusieurs
carrières elle reste derrière jusqu'en 1961 ; elle grandit mieux ensuite. Le joueur automatique ne s'endort jamais et produit
7 % moins cher que ses concurrents : un vrai joueur aura d'autres résultats.

**Le bureau du directeur.** « À votre attention », à gauche : rouge, orange, vert, avec le bouton qui mène à la décision ; la
ligne part quand c'est réglé, « Vu » la met de côté un an et demi. La fenêtre du bureau montre tout, et le calendrier.

**À l'étranger.** L'audit avait raison : des voitures restaient au parc pendant que des clients attendaient. Partage au plus
fort reste, vérifié sur 3 000 cas tirés au sort. Chaque pays montre la demande et ce que l'usine peut livrer.

**Aux enchères** : la caisse après l'achat, le temps de remboursement, ce que le concurrent y vendrait.

**Prévisions, vérifiées** (quatre parties, 1950–1960, `tests/diag_previsions.gd`) : la demande annoncée en ville est juste à 15 %
près 93 fois sur cent (médiane 1,01) ; à l'étranger la moyenne est juste (1,04) mais un trimestre donné varie davantage
(57 fois sur cent à 15 % près), car il s'agit de petits nombres.

**Vue lointaine.** Les images les plus lentes ne venaient pas des points de la circulation : à chaque voiture qui partait, le
jeu recomptait les antennes et les vitrines de toute la ville, et relisait les images du train. Temps du script, image la plus
lente sur cent, sur la machine d'essai : 13 → 1,5 ms de très loin, 21 → 9 ms de loin. Les réclames ont rejoint l'image
commune de la vue lointaine. Non mesuré sur la tablette.

Tests : `tests/test_interface_16a1.gd`, `tests/test_exterieur.gd`. Mesures : `tests/diag_carrieres.gd`,
`outils/mesures/carrieres.py`, `outils/mesures/banc_images.gd`.

## Ce que la 0.15a7 apporte : l'étranger, les banques, les enchères, les défis, la musique

Tout ce qui suit vaut dans les parties neuves du joueur (`World.chaine`), démonstration comprise. Les parties
commencées avant la 0.15a5 continuent avec leurs anciennes règles.

**À l'étranger** (Commerce, troisième onglet). Quatre pays s'ouvrent : Belgique 1951, Suisse 1952, Allemagne 1954,
Italie 1956. Une agence coûte de 180 000 à 350 000 F, puis des frais fixes ; la notoriété part de 20 % et gagne sept
points par trimestre bien livré. L'étranger est servi sur ce que la ville laisse au parc. L'importateur garde 15 %, le
client paie la douane et 4 % de transport. Les droits baissent chaque année de 1959 à juillet 1968 entre les Six, pas en
Suisse. Mesure sur quatre parties automatiques jusqu'en 1960, avec et sans : valeur finale −4 %, +6 %, +8 %, +23 %.

**Trois banques** (Finances). Banque des Flandres (1,2 % par trimestre, 3 ans, réputation de 45), Caisse des industriels
(0,9 %, 6 ans, une année de bénéfices), Comptoir Wallet (3 %, 2 ans, sans condition). Un prêt à la fois chez chacune.

**La salle des ventes.** Un terrain sur trois ou quatre est aussi voulu par un concurrent absent du quartier : il part aux
enchères, de 8 % en 8 %, jusqu'à un plafond caché (1,05 à 1,7 fois le prix). On peut le lui laisser, et il s'y installe.

**Cinq voitures au catalogue**, une par carrosserie (quatre avant).

**Quatre défis courts**, choisis à la fondation : être premier fin 1954 ; 6 000 citadines avant fin 1955 ; 2 000 voitures à
l'étranger avant fin 1957 ; partir avec les trois quarts de l'argent et valoir 6 millions fin 1956. Les buts sont réglés
sur ce que fait le joueur automatique (`tests/diag_defis.gd`) ; personne ne les a encore joués à la main.

**Musique.** Trois morceaux originaux, écrits note à note et synthétisés (`outils/sons/generer_musique.py`) : une valse
musette (années cinquante), une bossa (à partir de 1960), une ballade au piano électrique (à partir de 1968). Chacun joue
une fois, puis 35 à 80 secondes de répit. Volume à part dans les options. Justesse et niveau mesurés, jamais écoutés.

**Rues et réclames.** Les rues sont pavées en 1950, puis goudronnées une à une de 1953 à 1967, le centre d'abord, par
plaques pendant les travaux. Les huit réclames de la planche de GPT sont en ville, au fond des terrains et des places ;
celles des années cinquante laissent la place à la radio, à la télévision, au réfrigérateur et aux vacances.

**Corrigé.** La série anniversaire était payée deux fois (tout de suite, puis avec les frais du trimestre).

Tests : `tests/test_exterieur.gd`, `tests/test_interface_15a7.gd`. Vues : `outils/vues_rues.gd`.

## Ce que la 0.15a6 apporte : quatre grandes décisions, des villes qui n'ont pas les mêmes goûts

**Les grandes décisions.** Suez (T4 1956), Mai 68 (T2 1968), la sécurité (T1 1970), le choc pétrolier (T4 1973). Une
fenêtre s'ouvre, trois conduites, chacune chiffrée ; les concurrents choisissent aussi et les nouvelles le disent. Sans
réponse, la conduite prudente s'applique à la fin du trimestre. Les deux dernières et Mai 68 : jeu complet seulement.

**Des goûts plus marqués selon la ville.** La meilleure première voiture change : coupé ou berline chez les notables,
utilitaire dans la ville d'ateliers, coupé à la mer, citadine dans la ville ouvrière, break dans la ville de familles.
Mesure sur douze carrières automatiques jusqu'en 1975, avant et après : le rang moyen du joueur ne bouge pas (2,9 puis 2,8),
mais tout se joue à la première voiture. Une ouverture populaire bien choisie finit première avec deux fois la valeur du
deuxième ; une ouverture sur le coupé finit troisième ou quatrième. C'était déjà vrai en 0.15a4. Repris en 0.16a1.

**En ville**, autobus, camions et camionnettes de 1965–1975 remplacent peu à peu ceux de 1950 (1963 à 1972).
**Bellandi et Kessler** reçoivent de l'argent frais de leur maison mère, trois et deux fois au plus.

## Ce que la 0.15a5 apporte : l'usine

**La chaîne de montage.** Cinq postes, trente équipes ; le plus lent commande. Le directeur les répartit seul, ou le
joueur ; bien réglée à la main, la chaîne sort 8 % de mieux. Une machine par poste, trois cadences.
**Le parc des voitures neuves** : des places à proportion de la capacité (40 %, puis +20 % par agrandissement). Ce qui
déborde coûte une location et une décote. « Garnir le parc » produit l'hiver pour vendre au printemps.
**D'autres usines** : trois terrains (Les Corons, la Route de la Mer, Le Terril), de 150 à 450 places, une grue pendant
les travaux, une carrosserie réservée si l'on veut.

## Ce que la 0.15a4 apporte : les voitures de 1960–1975, l'échelle, des ouvertures au sort

**Silhouettes (jeu complet).** Quarante carrosseries 3D nouvelles : quatre séries (Moderne, Élégance, Montclair, Adler),
cinq types de voiture, deux époques. Une voiture garde la silhouette de l'année où elle est sortie, ou de son dernier
restylage : 1950 jusqu'à la fin de 1960, années soixante de 1961 à 1969, années soixante-dix ensuite. On les voit dans
les rues, sur les parkings, en vitrine, à la chaîne de l'usine, au Salon, à la une et au musée. Restyler une vieille
voiture lui donne la ligne du moment ; la fenêtre de modernisation le dit. Les voitures garées prennent aussi les
couleurs de leur époque, et une voiture sur huit quitte la rue chaque trimestre pour laisser la place aux nouvelles.
La démonstration ne voit rien de tout cela.

- Modèles : `outils/vehicules3d/epoque/generer.py` (Blender en module Python). Rendus : `rendre_epoque.sh`,
  `rendre_1950.sh`, `rendre_chaine_epoque.sh`.
- Planches des rues à 62 px/m au lieu de 82 (la ville en montre 44 au plus) : presque moitié moins de mémoire par
  planche, y compris pour les voitures de 1950. Les écrans prennent leurs grandes vues dans `assets/voitures_grandes`.
- Écran Études : dix dessins de GPT (1965 et 1974), découpés par `outils/epoque/voitures_catalogue.py`.

**Une seule échelle pour les véhicules.** Les voitures étaient grossies de 1,94 et les camions de 0,97 : un autobus de
8,50 m paraissait plus court qu'une berline. Tout ce qui roule est maintenant grossi de 1,42, comme les passants
(`Ville.echelle_vehicule`). Une voiture tient dans sa place de parking et dans sa file ; dans une queue, la distance suit la
longueur des deux véhicules (avant, ils se chevauchaient).

**Ouvertures tirées au sort.** À chaque nouvelle partie, les quartiers, les terrains et la première voiture de
Montclair et d'Adler sont tirés au sort parmi les choix qui rapportent au moins 75 % du meilleur (85 % pour le terrain).
La même graine redonne la même partie. `IA.setup_ai`, `regles_010.depart`, `tests/test_ouvertures.gd`. Sur les mêmes
quatorze carrières automatiques jusqu'en 1975, Montclair finit premier 5 fois au lieu de 8, Adler 7, le joueur 2. En
contrepartie, un concurrent historique fait faillite dans deux carrières (aucune avant), et Bellandi survit 3 fois au
lieu de 8.

**Valeur boursière lissée.** La cote multipliait par douze ans une moyenne faite, au début, sur un ou deux trimestres :
un seul bon trimestre ajoutait plus de deux millions. Elle suit maintenant la moyenne de trois ans, lissée sur quatre
trimestres ; les saisons s'annulent et un accident se paie peu à peu (`types.gd`, `survaleur`). Reste la baisse de
chaque fin d'année, quand les actionnaires sont payés.

**Icône** : l'écusson de GPT, en icône d'application Android (adaptative) et de fenêtre (`outils/marque/icones.py`).

**Corrigé** : un prototype annonçait comme date de sortie l'année de son dessin.

Fichiers : `jeu/jeu.gd` (`style_a`, `date_style`, `grande_vue`), `jeu/carte.gd`, `jeu/circulation.gd`, `ville/ville.gd`,
`moteur/ia.gd`, `moteur/types.gd`, `tests/test_interface_15a4.gd`, `tests/test_ouvertures.gd`.

## Ce que la 0.15a3 apporte : le contenu des années 1960–1975

Tout ce qui suit est réservé au jeu complet ; la démonstration 1950–1960 ne change pas, sauf l'écran d'accueil et le
Salon.

### Du nouveau à concevoir et à chercher

- **Cinq moteurs** : 1,1 L alu (1962), 1,6 L double arbre pour berlines et coupés (1965), Diesel 2,0 L (1967), V6
  2,6 L (1970), 1,0 L économe (1972).
- **Sept techniques** : traction avant (1962), boîte automatique (1963), hayon (1964), soudage automatisé (1968),
  traitement anticorrosion (1970), cinq vitesses (1971), allumage électronique (1973). Le hayon ne se propose que sur
  une citadine ou une berline, la boîte automatique que sur une berline, un break ou un coupé.

### Une clientèle sportive

De 1959 à 1968, les coupés rapides trouvent de plus en plus d'amateurs, surtout dans les quartiers bourgeois et
touristique. Le choc pétrolier de 1973 les refroidit.

### Le choix industriel de 1962

Usine → Moderniser. Un seul des deux chantiers, définitivement :

- **Moderniser l'usine** : 2 000 F par place, un an de travaux avec un quart de l'usine à l'arrêt, puis assemblage
  −15 % et frais fixes −10 %. Presque gratuit pour qui a des places libres, cher pour qui tourne à plein.
- **Construire une seconde usine** : 300 voitures de plus par trimestre, 1,2 MF, six trimestres. La préfecture la
  refuse à qui vend plus de 35 % des voitures de la ville.

L'annonce de 1962 arrête le temps ; « Annuler » reprend un choix fait trop vite. Les concurrents choisissent aussi.

### Bellandi et Kessler, importateurs

- **Bellandi** ne paie plus que sa part du développement et un dépôt au lieu d'une usine, et commande plus de voitures
  quand la demande monte. Il peut encore faire faillite.
- **Kessler**, constructeur allemand de voitures populaires, s'installe au troisième trimestre 1968, quand tombent les
  droits de douane du Marché commun. Ses voitures sont orange.

### Effet mesuré (quatorze carrières automatiques de 26 ans : graines 31 à 34, sept villes)

| | 0.15a2 | 0.15a3 |
|---|---|---|
| Le premier change après 1960 | 4 sur 14 | 6 sur 14 |
| Montclair finit premier | 11 sur 14 | 8 sur 14 |
| Bellandi survit jusqu'en 1975 | 0 sur 14 | 8 sur 14 |
| Écart moyen entre le premier et le deuxième | 1,5 fois | 1,7 fois |

**Ce que cela ne règle pas.** Dans les villes populaires (ouvrière, ateliers, commerce), Montclair reste premier de
1950 à 1975. Kessler y devient le deuxième vendeur (2 100 à 2 400 voitures par an en 1974–1975, contre 3 200 et plus
pour Montclair), mais il arrive trop tard pour le dépasser. L'écart moyen ne se resserre pas : quand Adler prend la
tête, il la prend largement. Les carrosseries gardent leur dessin des années 50.

### Aussi

- **Écran d'accueil** : l'emblème « Motor Empire » remplace le titre écrit.
- **Salon de l'automobile** : les voitures ne tournent plus, elles sont posées de trois quarts avant.
- **Finances** : la courbe de valeur d'un concurrent arrivé en cours de partie commence à son arrivée.
- **Concurrents** : une ligne de présentation pour Bellandi et Kessler.

Fichiers : `moteur/donnees.json` (blocs `complet`, `sport`, `industrie`, `kessler`), `moteur/D.gd`, `types.gd`,
`moteur.gd`, `ia.gd`, `commandes.gd`, `sauvegarde.gd`, `jeu/ecrans/production.gd`, `jeu/salon_vue.gd`,
`jeu/principal.gd`, `assets/marque/motor_empire.png`, `tests/test_complet.gd`, `tests/test_interface_15a3.gd`.

## Ce que la 0.15a2 apporte : la Bourse, pour que le classement se rejoue après 1960

Réponse au constat principal de l'audit de la 0.15a1 : dans six carrières de 104 trimestres, le premier de 1955
l'était encore en 1975. La démonstration 1950–1960 ne change pas.

### Le diagnostic

La valeur qui classait les constructeurs était leur actif net comptable, c'est-à-dire la somme de leurs bénéfices
depuis 1950. Une avance prise tôt ne pouvait donc plus se perdre, quoi qu'il arrive ensuite. Or il se passait
quelque chose : sur les mêmes six carrières, le constructeur qui gagne le plus d'argent dans l'année change deux à
huit fois après 1965, et Adler finit souvent les années 70 devant Montclair. Le classement ne le montrait pas, et
Montclair terminait assis sur 40 à 63 MF de caisse inutile.

### Ce qui change dans le jeu complet

- **Valeur boursière.** La valeur d'un constructeur est son actif net plus douze années de son bénéfice annuel
  moyen des trois dernières années (jamais négatif). Classement, palmarès et bilan final suivent.
- **Actionnaires.** À chaque fin d'année depuis 1961, un constructeur sans dette verse à ses actionnaires la
  moitié de la caisse qui dépasse sa réserve (six trimestres de frais fixes, au moins 2,5 MF). Pour vous comme pour
  les concurrents ; une nouvelle vous le dit (« Vos actionnaires se partagent… »).
- **Où le lire.** Finances : actif net, survaleur, valeur boursière, total versé aux actionnaires. Direction : la
  règle du classement. Fondation : le texte du jeu complet l'annonce.

### Effet mesuré (six carrières automatiques, graines 31 et 32, référence, notables, ateliers)

| | Avant | Après |
|---|---|---|
| Écart final entre le premier et le deuxième | 1,5 à 2,8 fois | 1,0 à 1,8 fois |
| Carrières où le premier change après 1960 | 0 sur 6 | 2 sur 6 (quatre et sept changements) |
| Caisse finale de Montclair | 40 à 63 MF | il a versé 35 à 56 MF à ses actionnaires |

**Ce que cela ne règle pas.** Dans quatre carrières sur six, Montclair reste premier de 1950 à 1975 : il y gagne
réellement plus que les autres chaque année (810 voitures par trimestre sur le marché le plus large). La Bourse
rend visibles les retournements qui existent ; elle n'en crée pas. Les créer demande du contenu : générations de
voitures, technologies et moteurs après 1966, choix industriels de 1962, concurrents étrangers des années 70.

### Bellandi : le diagnostic, sans correctif

Tracé trimestre par trimestre (`tests/diag_bellandi.gd`) : il vend 18 à 32 coupés par trimestre à 10 300 F, soit
45 000 à 85 000 F de marge, pour 250 000 F de frais fixes (concessions, frais généraux, amortissement du modèle).
Il perd 200 000 F par trimestre dès son arrivée et n'a jamais de quoi lancer sa deuxième voiture. J'ai essayé de
lui retirer l'usine et de lui donner une marque déjà connue : la demande monte à 25 voitures, la perte reste. Je
n'ai pas gardé cet essai. Son problème n'est pas un réglage : le marché n'a pas de clientèle prête à payer cher une
voiture de sport, et c'est à créer avec les nouvelles catégories.

### Aussi

- L'écran d'accueil annonce les deux durées, « en chantier » pour 1975.
- Les dates des commerces des années 60 sont des dates « à partir de » : le chantier attend qu'un îlot se bâtisse.

Fichiers : `moteur/types.gd`, `moteur/moteur.gd`, `moteur/sauvegarde.gd`, `moteur/donnees.json` (bloc `bourse`),
`jeu/jeu.gd`, `jeu/ecrans/finances.gd`, `jeu/ecrans/cap.gd`, `jeu/principal.gd`, `tests/test_bourse.gd`,
`tests/diag_bellandi.gd`, `docs/MOTEUR.md` section 30.

## Ce que la 0.15a1 apporte : le jeu complet s'ouvre jusqu'en 1975

Première étape de l'extension à 1975. La démonstration 1950–1960 ne change pas : c'est toujours la durée par
défaut, et tout ce qui suit ne se voit qu'après 1960.

### La durée se choisit à la fondation

Dans « Fondez votre marque », sous la difficulté : **Démonstration : 1950 – 1960** (onze années, la partie
équilibrée et vérifiée) ou **Jeu complet : 1950 – 1975** (vingt-six années, 104 trimestres, **en chantier**).
L'en-tête, le bilan final (« Fin 1975 : le bilan », « Le palmarès de 1975 »), l'avertissement de l'usine et le
nombre d'années du bilan suivent la durée de la partie, qui est gardée dans la sauvegarde. Le moteur calculait
déjà jusqu'en 1975 ; il n'a pas été touché.

Au passage, dans le graphique de valeur du bilan final, la courbe d'un concurrent arrivé en cours de partie
(Bellandi, 1958) commence à son année d'arrivée ; elle partait de 1950.

### La ville des années 60 et 70 (six planches de GPT)

- **Immeubles** (`outils/epoque/batiments.py`) : barre de cinq niveaux, tour de neuf niveaux, résidence à balcons
  filants, immeuble de bureaux à mur-rideau, petit immeuble à commerces. Les îlots du centre et des quartiers
  ouvriers bâtis à partir de 1962 les reçoivent ; la barre, profonde, ne se pose que dans les cités.
- **Commerces et services nouveaux**, un par îlot neuf, une fois chacun : supermarché (1962), collège (1963), agence
  bancaire (1964), station-service à grand auvent (1965), pharmacie (1966), maison des jeunes (1968).
- **Les quatre boutiques de 1950 en 1975** : même emprise au sol que leurs états de 1950 et de 1960, elles refont
  leur devanture une seconde fois — garage (1968), supérette (1970), café (1972), boulangerie (1973).
- **Mobilier** (seize objets) : boîtes aux lettres jaunes (1962), panneaux de limitation et de priorité (1962–1963),
  bornes d'incendie, transformateurs, feux sur potence (1964), panneaux d'affichage, corbeilles (1965), parcmètres
  au centre (1968), abribus neufs (1968), cabines en aluminium (1970), jardinières et lampadaires à boule sur la
  place (1970). Un réverbère sur deux devient un grand mât à crosse d'acier, quartier par quartier de 1964 à 1973.
- **Deux-roues** (huit sujets, deux vues chacun) : cyclomoteurs, scooter des années 60, vélo de course, triporteur à
  moteur (1961), facteur à cyclomoteur (1964), moto et mini-vélo (1968). La charrette, le triporteur à pédales et le
  facteur à vélo disparaissent ; les deux-roues passent de 16 % de la circulation en 1960 à 8 % en 1975.
- **Calendrier d'époque** prolongé : antennes sur 94 % des toits en 1975, plus de voitures d'avant-guerre après
  1965, parkings plus pleins.

Planches rangées mais pas dans le jeu : le pavillon des années 70 (les pavillons sont des îlots entiers), la pompe
à essence et le banc de béton n'ont qu'un emplacement, sur la place. Les nouveaux immeubles n'ont pas d'étapes de
chantier (ils montent par le bas, comme ceux de la 0.14a3).

### Ce que montrent les premières carrières de 25 ans

Six carrières automatiques jusqu'en 1975 (graines 31 et 32 ; ville de référence, notables, ateliers), sans erreur du
moteur, et une partie jouée de bout en bout dans l'interface par le joueur automatique (104 trimestres) :

- Bellandi fait faillite dans les six.
- Montclair plafonne à 810 voitures par trimestre et finit avec 40 à 63 MF de caisse dont il ne fait rien ; les
  Montclair et Adler s'arrêtent à quatre ou cinq concessions sur six quartiers.
- Après 1965, plus rien de neuf à inventer : la dernière technologie date de 1966, le dernier moteur de 1953, et
  il n'y a que cinq carrosseries.
- Le joueur automatique finit deuxième ou troisième, avec 9 à 28 MF.

Autrement dit : la partie longue **fonctionne** mais elle est **plate** après 1960–1965. Le contenu (technologies,
moteurs, carrosseries, événements, nouveaux concurrents, plafonds) et l'équilibre des quinze dernières années sont
l'objet de la prochaine version. Les voitures de la circulation gardent aussi leur ligne des années 50.

Fichiers : `jeu/jeu.gd` (`fin_voulue`, `regler_duree`, `annee_fin`), `jeu/principal.gd`, `ville/ville.gd`,
`jeu/croissance.gd`, `jeu/vieillir.gd`, `jeu/mobilier.gd`, `jeu/carte.gd`, `jeu/epoque.gd`, `jeu/graphique.gd`,
`outils/epoque/decouper.py` (… 70), `outils/epoque/batiments.py`, `outils/vues_015a1.gd`,
`tests/test_interface_15a1.gd`.

## Ce que la 0.14a4 apporte : le bilan expliqué, les records, les concurrents qui suivent

Fin de la 0.14, d'après les points restants de l'audit de la 0.13a1.

### Le bilan expliqué

D'un trimestre à l'autre le résultat bouge ; le jeu dit maintenant de combien et pourquoi. `jeu/explication.gd`
compare la clôture du trimestre à la précédente :

- **Le pont.** L'écart entre les deux résultats est réparti poste par poste : nombre de voitures vendues, marge par
  voiture, usine, concessions, frais généraux, recherche, publicité, stockage, amortissements, intérêts, impôt,
  dépenses exceptionnelles, après-vente. La somme des postes est l'écart, au franc près (vérifié à chaque trimestre
  d'une partie de trois ans).
- **Une cause.** Le poste qui pèse le plus dans le sens du mouvement est retenu, et le jeu ne dit que ce que les
  chiffres montrent : prix changé par vous, voiture arrivée ou retirée, concession ouverte ou fermée, usine pleine
  et stock vide, modèle concurrent arrivé sur la même carrosserie ou prix baissé en face, conjoncture, aléa du
  marché (le tirage du trimestre dans vos quartiers, de −6 à +6 %), usine agrandie, impôt de l'année compté d'un
  coup au premier trimestre, dépense ponctuelle. Quand rien ne ressort, il le dit (« sans cause isolée »).
- **Un geste.** Quand on peut y faire quelque chose, un bouton mène au bon écran (usine, catalogue, concessions,
  concurrents, comptes). L'aléa, la conjoncture et l'impôt passé n'ont pas de bouton.
- **Stable.** Sous 5 000 F ou 2 % du chiffre d'affaires d'écart, le résultat est dit stable et rien n'est expliqué.

Où le lire : dans la fenêtre du bilan (« Par rapport au trimestre dernier : en baisse de 70 000 F. L'usine est passée
de 150 à 250 voitures… ») ; dans la ligne du trimestre quand le temps passe sans s'arrêter (« En baisse de
70 000 F : usine agrandie. ») ; dans Finances, sous le compte de résultat, « Depuis le trimestre dernier » : les six
postes les plus lourds et les causes des six trimestres précédents. Le bilan expliqué n'arrête jamais le temps à lui
seul. La clôture, l'historique des causes (40 trimestres) et les records partent dans la sauvegarde ; une partie
d'avant la 0.14a4 retrouve l'explication dès son deuxième trimestre joué.

### Les records de la maison

- Record de ventes et record de résultat d'un trimestre, annoncés avec l'ancien record ; jamais la première année
  (tout y est record), et une fois par an au plus pour chacun.
- Premier vendeur de la ville : la première fois que vous vendez plus de voitures en un trimestre que chacun de vos
  concurrents. La voiture la plus vendue de la ville : la première fois qu'un de vos modèles passe devant tous les
  leurs.

Ils s'affichent en tête du bilan (★), dans la ligne du trimestre et dans le journal. Ils ne remplacent ni les étapes
de carrière ni la vitrine.

### Les concurrents suivent le joueur sur un segment qui rapporte

Règle du moteur (règles 0.10, `docs/MOTEUR.md` section 29). Une carrosserie que vous êtes seul à vendre et qui vous
rapporte 150 000 F de marge par trimestre ne reste plus sans réponse : le concurrent le mieux placé — celui qui
partage le plus de quartiers avec vous — met en chantier une voiture de cette carrosserie dès que son dernier modèle
a six trimestres (au lieu de huit), et la nouvelle l'annonce : « Adler met en chantier une berline : votre succès
sur ce marché n'est pas passé inaperçu. » Les autres lui laissent deux trimestres chacun. Cette nouvelle arrête le
temps qui passe, comme les autres coups des concurrents : la voiture arrive trois trimestres plus tard.

Mesure (`tests/diag_suiveurs.gd` : joueur automatique ouvrant avec une carrosserie imposée, graines 31 et 32, ville
de référence, notables, balnéaire, ateliers ; 40 carrières avant, 40 avec un délai de quatre trimestres, 12 avec le
délai retenu de six) :

| Ouverture | Trimestres seul sur le segment, avant | Avec la règle | Qui répond |
|---|---|---|---|
| Berline | 10 | 8 | Adler (beaux quartiers) |
| Break | 10 à 18 | 8 | Adler, ou Montclair dans la ville d'ateliers |
| Utilitaire | 18 à 44 (toute la partie dans deux villes) | 8 à 9 | Montclair ou Adler selon les quartiers |
| Citadine, coupé | 0 ou 1 | inchangé | déjà disputés |

Sur les 12 carrières au délai retenu, la valeur finale du joueur passe de 8,62 à 8,33 MF en moyenne (−3 %), son
rang ne change dans aucune, aucune faillite. Avec un délai de quatre trimestres la baisse était de 8 % : le pionnier
garde donc deux ans d'avance.
Sur les 42 carrières habituelles (`tests/diag_auto.gd` : sept villes, deux styles de joueur, graines 31 à 33),
11 changent de rang ou de plus de 0,3 MF, dans les deux sens ; la valeur moyenne du joueur automatique reste à
6,7 MF, une faillite avant comme après, deux premières places avant comme après.

**Ce que cela ne règle pas.** La citadine reste l'ouverture la plus sûre dans la ville de référence et la ville
d'ateliers (12,6 et 9,8 MF contre 5 à 7 pour les autres carrosseries, hors break dans les ateliers), parce que
Montclair, privé de ses citadines, ne grandit pas (2,5 à 4 MF au lieu de 16 à 21). Diversifier les ouvertures
demande maintenant de renforcer les goûts des villes, ce que cette règle rend possible sans monopole ; ce réglage
n'est pas fait.

Fichiers : `jeu/explication.gd`, `moteur/ia.gd`, `moteur/donnees.json` (bloc `suiveurs`), `tests/test_suiveurs.gd`,
`tests/test_interface_14a4.gd`, `tests/diag_suiveurs.gd`.

## Ce que la 0.14a3 apporte : la décennie qui passe

Neuf planches de GPT (`outils/epoque/planches`), découpées et branchées sur le calendrier d'époque. La ville de 1960
n'est plus celle de 1950 avec des antennes : son mobilier, ses boutiques, ses rues et ses quartiers neufs ont changé.
Rien ne touche à l'économie ni au moteur.

**Le mobilier par époque** (`jeu/mobilier.gd`, `vieillir`). Chaque objet peut n'exister qu'entre deux années ; une
partie reprise plus tôt remet tout en arrière.

| Quoi | Quand |
|---|---|
| Réverbères modernes à crosse, à la place des lanternes | le centre à partir de 1955, puis le bord de mer (1956), les quartiers bourgeois et résidentiel (1957), la zone industrielle (1958), les corons (1958,5) ; chaque quartier s'étale sur trois ans. 7 sur 404 à l'été 1955, 326 en 1960 |
| Sens interdits (7) | 1953 |
| Feux tricolores au centre (4) | 1955 |
| Cabines téléphoniques (7) | 1956 |
| Abribus (15) | 1958 |
| Vespasiennes (4) | jusqu'en 1957 |
| Flèches émaillées (7) | jusqu'en 1958 |
| Pompe à essence devant l'atelier de mécanique | à bras jusqu'en 1955, électrique ensuite |
| Horloge et corbeille sur la place, kiosques à journaux sur les parvis (4) | toute la décennie |

La lueur d'un réverbère moderne suit sa lanterne, au bout de la crosse.

**Quatre commerces refont leur devanture** (`jeu/vieillir.gd`). Un café d'angle, une boulangerie, une épicerie et
un atelier de mécanique tiennent l'angle de quatre îlots de corons (la rangée de maisons leur cède la place). Chacun
a deux images de même emprise : bois peint et store en 1950, devanture claire et néon en 1960. L'atelier change en
1955, l'épicerie en 1956, le café en 1957, la boulangerie en 1958.

**Les deux-roues** (`jeu/carte.gd`, `DEUX_ROUES`). Cyclistes, facteur, triporteur, charrette du charbonnier,
vélomoteur, scooter : huit sujets, chacun en deux vues (de trois quarts avant, de trois quarts arrière ; retournées,
elles font les quatre sens de la rue). Ils roulent avec les voitures, plus lentement, et prennent leur place dans le
plafond de circulation : pas un véhicule de plus à dessiner. Un véhicule sur quatre en 1950, un sur six en 1960 ; le
vélomoteur arrive en 1953, le scooter en 1956, la charrette disparaît et le triporteur se fait rare. Relevé en 1950 :
26 deux-roues sur 120 véhicules.

**Les îlots bâtis en cours de partie ont l'âge de leur année** (`jeu/croissance.gd`, `ville/ville.gd`).
- Six immeubles neufs (Reconstruction en brique et béton, logements sociaux à toit plat, barres à balcons) et deux
  immeubles d'angle. Un îlot du centre bâti à partir de 1952 en est fait.
- Un îlot ouvrier bâti à partir de 1954 n'est plus un îlot de corons : c'est une cité de logements, deux rangées
  d'immeubles et des jardins entre les deux.
- Sept commerces et services nouveaux, un par îlot neuf, chacun à partir de son année : cinéma (1953), groupe
  scolaire (1954), magasin de radio et de télévision (1955), bureau de poste (1956), café-tabac (1957),
  station-service moderne (1957), libre-service (1958).

**La découpe** (`outils/epoque/decouper.py`, `outils/epoque/batiments.py`). Détourage sur le fond gris, fond retiré
à travers les roues et les vitres ; les morceaux vont à la case où tombe leur centre. Pour les bâtiments, le coin
avant et les deux lignes de sol sont mesurés automatiquement, puis chaque face est ramenée à la pente de la ville ;
les toits plats ont leur propre pièce, sans quoi ils se plient le long de l'arête du coin. Les paires de 1950 et
de 1960 reçoivent la même transformation. L'atlas de la vue lointaine passe de 112 à 153 images (4096 × 2324 au
lieu de 2048 × 3964) ; les toits neufs sont dans `toits.json`, donc dans les ombres.

Ce qui est découpé mais pas encore dans le jeu : les affiches et les enseignes (il leur faut des murs et des
panneaux où les poser), les quatre chaussées (les rues ne changent pas encore de revêtement), les poteaux
électriques (les routes de campagne sont des courbes redessinées, pas la grille des rues), le panneau d'affichage,
les deux pavillons modernes (le quartier résidentiel est dessiné par îlot entier) et le second groupe scolaire.
Les immeubles neufs n'ont ni antenne ni planches de chantier à eux : ils montent par le bas.

Outil : `outils/vues_014a3.gd`. Test : `tests/test_interface_14a3.gd`.

## Ce que la 0.14a2 apporte : les ombres

Jusqu'ici la ville n'avait que des ombres de contact, et, dans les rendus rétro seulement, une ombre courte dont la
longueur ne dépendait pas de la hauteur du bâtiment. Cette version donne à la ville de vraies ombres portées, dans
tous les rendus, sans rien changer à l'économie ni au moteur.

**Chaque bâtiment jette l'ombre de sa hauteur** (`ville/ville.gd`, `outils/ombres/toits.py`). Un outil relève une
fois pour toutes la ligne du toit des 84 images de bâtiments (`assets/batiments/toits.json`, 9 ko). À la pose, le
bâtiment est découpé en six bandes au plus, de hauteurs à peu près égales : l'ombre garde la forme du toit — le
pignon d'un coron, le beffroi de la mairie, la flèche de l'église (nef à 163 pixels, clocher à 494), la cheminée de
l'usine. Les arbres jettent l'ombre de leur couronne, les concessions celle de leur hall.

**Une seule image pour toute la ville.** Les 952 ombres sont cuites dans une texture (3050 × 2547 points, un octet
par point, environ 10 Mo en mémoire vidéo), dans le repère du plan comme le sol : deux ombres qui se recouvrent
n'en font qu'une, les bords sont adoucis par le filtrage, et l'écran n'a qu'un dessin de plus à faire. Le
déplacement de l'ombre est fait par la carte graphique : changer de saison ne refait aucun maillage. Mesuré ici
(deux cœurs, sans carte graphique) : 14 ms pour mailler toute la ville une fois, 45 ms par cuisson. On recuit quand
un îlot est fini de bâtir, quand une usine change de stade (son groupe d'ombres à elle : la cheminée au deuxième, la
chaufferie et le pont roulant au troisième), quand une concession ouvre ou ferme, et à chaque saison. Un îlot en
chantier, un atelier pas encore bâti, une usine montrée en transparence ne jettent pas d'ombre. Pendant le film de
la ville, une cuisson au plus toutes les 1,2 seconde.

**Le soleil des saisons** (`jeu/carte.gd`, `SOLEILS`). La lumière des dessins vient du haut à gauche : l'ombre part
vers la droite, un peu vers le bas.

| Saison | Longueur de l'ombre (pour une hauteur de 1) | Opacité | Sol à l'ombre | Ombres de nuages |
|---|---|---|---|---|
| Printemps | 1,0 | 0,44 | 8,0 % de la carte | oui |
| Été | 0,6 | 0,50 | 6,7 % | oui |
| Automne (pluie) | 1,2 | 0,22 | — | non |
| Hiver (neige) | 1,6 | 0,28, bleue | 9,8 % | non |

Sous la pluie et la neige le ciel est couvert : l'ombre pâlit, en fondu, sans disparaître (la ville garde son
relief). Le vrai soleil de midi à Lille en décembre donnerait une ombre de plus de trois fois la hauteur : les rues
seraient noires, on s'arrête à 1,6.

**Voitures et passants à l'ombre.** La même carte, en petit, dit si un point du plan est à l'ombre
(`ville.ombre_au_plan`). Une voiture qui longe une façade s'assombrit (jusqu'à 27 %), un passant aussi (30 %), et
retrouve sa couleur au soleil ; les voitures garées prennent l'ombre de leur place.

**Les ombres des nuages** (`jeu/nuages.gd`). Au printemps et en été, de grandes ombres douces glissent sur la
ville, toits compris, poussées vers la droite comme les fumées. Un dessin de plus, par-dessus la ville. Elles
s'arrêtent en pause ; rien en automne ni en hiver, ni en mode économie.

**Le réglage « Ombres »** (Options) coupe les ombres portées et celles des nuages ; les ombres de contact restent.
Les profils de rendu n'ont plus d'avis là-dessus : les ombres sont les mêmes dans les quatre.

Ce que cette version ne fait pas : une ombre ne tombe que sur le sol, pas sur les murs ni les toits d'en face ; les
pavillons du quartier résidentiel, dessinés par îlot entier, n'en ont pas ; les voitures et les passants n'en
jettent pas (les voitures ont celle de leur dessin) ; quatre bâtiments sur dix sont des images retournées, éclairées
de l'autre côté — c'était déjà le cas, l'ombre le souligne un peu ; le coût sur la tablette n'est pas mesuré.

Un piège de Godot 4.4 trouvé en route (rendu Compatibility) : un shader posé sur un dessin avant d'avoir son code
n'est jamais appliqué, sans message. Il faut donner le code au shader, le shader à la matière, puis la matière au
dessin.

Outil : `outils/vues_ombres.gd` (le même cadrage aux quatre saisons, avec et sans). Test :
`tests/test_interface_14a2.gd`.

## Ce que la 0.14a1 apporte : des conseils honnêtes à la fondation, et une mesure des ouvertures

Première version de la 0.14, consacrée au plaisir de gestion (audit de la 0.13a1). Elle traite ce qui trompait le
joueur à la fondation et les anomalies relevées ; le bilan trimestriel expliqué et les moments de satisfaction
restent à faire (la 0.14a2 a été prise par les ombres).

**L'accroche des projets de départ** (`jeu/projets.gd`, `jeu/ecrans/conception.gd`). Le premier projet portait « Le
plus rentable » en vert, même quand il perdait de l'argent. Il porte maintenant « Meilleur résultat estimé après
rodage » si son résultat rodé est positif ; sinon « Aucun projet proposé à l'équilibre : celui-ci perd le moins », en
rouge, avec une alerte au-dessus des choix (« Avec ces deux terrains, aucune des voitures étudiées n'atteint
l'équilibre une fois rodée : la meilleure perd encore 11 455 F par trimestre »). Le second projet garde son avantage
chiffré (« Plus de clients : 24 ventes de plus, pour 20 130 F de moins par trimestre »). Chaque carte prend la
hauteur de son contenu.

**Changer un terrain avant de lancer.** Sous les projets, deux boutons : « Changer le terrain « Ouvrier » » et
« Changer le terrain « Résidentiel » ». La partie est refondée dans la même ville (même graine, même visage), on
revient au choix des terrains et celui qu'on garde est déjà choisi. Seulement avant le lancement de la première
voiture.

**L'étude de marché depuis le bureau d'études.** Elle ne se commandait que dans les Finances. Le bureau d'études
affiche la date de la dernière (« Étude de marché du T1 1950 ») et un bouton « Commander une étude — 30 000 F ».

**Les lectures de la carte** portent le nom de ce qu'on y lit : Ville, Ventes, Production, Parts de marché (avant :
Commerce, Industrie, Concurrence, qui étaient aussi des noms de fenêtres).

**La rue.** En mode économie, les voitures d'avant-guerre gardaient leur quota entier dans un plafond réduit : elles
prenaient les deux tiers des rues. La réduction porte maintenant sur les deux populations (25 % d'anciennes en 1950
dans les deux modes, mesuré sur les quotas des six quartiers). La berline de 1936 a sa fiche (elle partageait
l'image de celle de 1938 et n'était jamais tirée). Pendant le film de la ville, la circulation et les parkings
suivent l'année du film : les rues se vident au début, les voitures des constructeurs se multiplient avec les îlots.
`carte.compte_circulation()` sépare les voitures en route (d'avant-guerre, de marque, de la ville) de celles qui
sortent ; `carte.quota_circulation()` donne ce que chaque quartier vise.

### La mesure des ouvertures, et ce qu'elle a donné

L'audit disait : le coupé gagne avec le quartier bourgeois, la citadine partout ailleurs, et ce sont toujours les
mêmes sept paires de terrains qui gagnent de l'argent. `tests/diag_ouvertures.gd` le mesure : pour chaque paire de
quartiers, il fonde, prend le premier projet proposé avec son usine conseillée, joue huit trimestres sans rien
toucher, puis recommence avec le second projet (ajouter `projets` pour ne lister que les projets, sans jouer).

Sur la 0.13a1, graines 7 et 23, sept villes, 210 ouvertures :

| Ville | Premier projet (sur 30) | Ouvertures bénéficiaires en 1950 |
|---|---|---|
| Référence | citadine 20, coupé 10 | 14 |
| Ouvrière | citadine 22, coupé 8 | 7 |
| Notables | citadine 15, coupé 13, berline 2 | 16 |
| Commerce | citadine 20, coupé 9, berline 1 | 15 |
| Balnéaire | citadine 14, coupé 15, berline 1 | 20 |
| Familles | citadine 21, coupé 9 | 16 |
| Ateliers | citadine 21, coupé 8, berline 1 | 15 |

L'audit a raison, visages compris : ils changent le volume et la difficulté, pas la voiture. Le break et
l'utilitaire ne sont jamais proposés en premier. Le second projet fait mieux que le premier sur deux ans dans la
moitié des duels.

**Les goûts de la ville** (`World.poids`, `World.poids_de`, `IA.donner_visage`, « gouts » dans
`moteur/donnees.json`). Un visage peut maintenant déplacer les six poids avec lesquels un quartier juge une voiture.
Fixés à la création de la partie, écrits dans la sauvegarde seulement s'il y en a : la ville de référence, les
scénarios de référence et les parties de la 0.13 gardent les poids d'origine, au chiffre près. La fondation le dit
(« Les artisans veulent du volume : l'utilité compte bien plus dans les quartiers industriel et ouvrier, et au
centre ») et la fiche de chaque quartier montre ses poids du jour.

Essayés forts (jusqu'à +1,6 sur l'utilité), ils font ce qu'on attend d'eux à la fondation : en ville de familles, le
break devient le premier projet dans 5 ouvertures sur 15 et rapporte 240 000 à 534 000 F en deux ans. Mais les
carrières automatiques (`tests/diag_auto.gd`, graines 31 à 33, deux styles de joueur) basculent :

| Ville | Avant : rangs, valeur finale | Goûts forts |
|---|---|---|
| Familles | 2 à 4, de −0,2 à 9,2 MF | 1er six fois sur six, 13,3 à 16,6 MF ; Montclair tombe de 19 à 7 MF |
| Commerce | 2 à 3, de 5,1 à 8,1 MF | 1er six fois sur six, 11,6 à 17,5 MF ; Montclair à 7 MF |

La raison : le joueur se retrouve seul sur un segment que la ville réclame, et aucun concurrent ne vient l'y
rejoindre. Affaiblis ou compensés par moins d'acheteurs, les goûts de ces deux villes donnent des carrières en tout
ou rien (5 MF ou 11 MF selon la graine) pendant que le break cesse d'être le meilleur départ.

Ce qui est livré : des goûts dans les trois villes où les carrières ne bougent pas.

| Ville | Goûts | Premier projet, graine 7 (sur 15) : avant → après | Carrières : avant → après |
|---|---|---|---|
| Notables | confort et prestige au centre et en résidentiel, l'économie un peu moins | citadine 7, coupé 7, berline 1 → citadine 6, coupé 7, berline 2 | rangs 2, 3, 2, 3, 1, 2 → 2, 3, 2, 1, 3, 1 ; 9,4 à 12,9 MF → 10,2 à 12,7 |
| Balnéaire | performances et prestige jusqu'au centre et en résidentiel | citadine 6, coupé 8, berline 1 → citadine 6, coupé 9 | rangs 2, 3, 2, 1, 3, 3 → 2, 3, 3, 3, 3, 2 ; 6,9 à 10,1 MF → 7,0 à 10,1 |
| Ateliers | utilité en industriel, en ouvrier et au centre | citadine 11, coupé 4 → citadine 7, coupé 4, utilitaire 3, berline 1 | rangs 2, 2, 2, 3, 2, faillite → 2, 3, 2, 2, 2, faillite ; 4,6 à 7,8 MF → 4,9 à 7,8 |

La ville ouvrière, la ville de commerce et la ville de familles sont celles de la 0.13, sans goûts.

**Le point 3 du P0 de l'audit n'est donc pas réglé.** Six ouvertures sur 45 changent de premier projet dans les
trois villes retouchées, aucune dans les quatre autres. Et là où le premier projet est maintenant une berline ou un
utilitaire (six ouvertures), il ne fait mieux sur deux ans que la citadine proposée en second que trois fois. La
citadine et le coupé restent le bon départ presque partout.
Pour aller plus loin sans rendre la partie trop facile, il faut que les concurrents suivent le joueur sur un segment
qui rapporte ; c'est une règle du moteur à écrire et à mesurer, pas un réglage.

Fichiers : `jeu/projets.gd`, `tests/diag_ouvertures.gd`, `tests/test_interface_14a1.gd`, et les goûts dans
`tests/test_regles_010.gd`.

## Ce que la 0.13a1 apporte : le temps qui passe dans la ville

La rue de 1960 ressemblait à celle de 1950. Cette version fait vieillir la décennie de la démo, sans rien changer à
l'économie ni au moteur.

**Un calendrier d'époque** (`jeu/epoque.gd`) : une table par année, interpolée entre deux dates, que lisent la carte
et les toits. C'est là que se prolongera la partie après 1960 : il suffira d'ajouter des années et des colonnes.

| Année | Toits à antenne | Voitures d'avant-guerre en circulation (part du plafond du quartier) | Part d'avant-guerre sur les parkings |
|---|---|---|---|
| 1950 | 0 % | 30 % | 85 % |
| 1953 | 5 % | 21 % | 55 % |
| 1955 | 13 % | 14 % | 35 % |
| 1957 | 24 % | 8 % | 20 % |
| 1960 | 40 % | 3 % | 8 % |

**Les voitures d'avant-guerre** (`outils/vehicules3d/ancienne.gd`, `rendre_anciennes.sh`). Deux modèles 3D construits
par le code, comme le tracteur : une berline à ailes séparées et marchepieds, une petite populaire. Rendues en 16
directions, repeintes aux teintes d'avant 1940 (noir, gris, bleu nuit, bordeaux). Elles n'appartiennent à aucun
constructeur du jeu ; on peut les toucher dans la rue (« Berline d'avant-guerre (1938) »). En 1950 elles font
l'essentiel de la circulation, y compris avant les premières ventes ; en 1960 il en reste une par quartier. Mesuré
sur la carte officielle : 65 dans la ville en 1950, 30 en 1955, 6 en 1960.

**Les antennes de télévision** (`outils/epoque/antennes.py`, `jeu/antennes.gd`). Chaque maison ou immeuble d'habitation
(35 images : corons, centre-ville, villas) a une seconde image, la même avec son râteau sur le toit
(`assets/batiments_tv`). Au fil des années, les toits passent de l'une à l'autre, dans un ordre fixé par
l'emplacement du bâtiment : 13 toits sur 532 en 1952, 77 en 1955, 125 en 1957, 208 en 1960. Pas un dessin de plus à
l'écran. De loin, l'atlas garde l'image sans antenne. Une partie reprise plus tôt les fait disparaître ; le film de
la ville les fait pousser avec les îlots.

Ce que cette version ne fait pas encore : les passants, les vitrines, les enseignes et les réverbères ne changent
pas ; les voitures d'avant-guerre n'ont pas de son à elles ; rien n'existe après 1960.

Outils : `outils/vues_epoque.gd` (la même rue en 1950, 1955 et 1960). Test : `tests/test_interface_13a1.gd`.

## Ce que la 0.12a1 apporte : la barre regroupée et les lectures de la carte

Aucune mécanique nouvelle, aucun changement du moteur : cette version range l'interface.

**Huit entrées, dans l'ordre où l'on dirige** (`FENETRES` dans `jeu/principal.gd`) : Ville, Direction, Études,
Usine, Commerce, Catalogue, Finances, Journal.
- **Direction** est nouvelle et réunit ce qui était épars. Onglet « Votre cap » (`jeu/ecrans/cap.gd`) : la prochaine
  étape de carrière, les ambitions, les étapes franchies, le classement des constructeurs par valeur et le palmarès.
  Onglet « Votre équipe » (`jeu/ecrans/equipe.gd`) : l'annuaire, qui était un bouton à part de la barre. Onglet
  « Concurrents et ville » : il était rangé dans les concessions.
- **Commerce** (ex-Concessions) garde deux onglets : vos concessions, publicité et image.
- **Études** (ex-Bureau d'études) et **Finances** (ex-Banque) changent de nom sur la barre ; leurs fenêtres sont
  les mêmes.
- Le guide du joueur, la première année guidée et les répliques des personnages nomment les nouvelles entrées.

**Barre du haut allégée.** La valeur de l'entreprise et celle du concurrent de tête laissent la place à une seule
case, « Classement » (« 2e sur 3 ») ; la toucher ouvre la Direction, où se trouve le détail. « Contempler » quitte
la barre et rejoint les lectures de la carte.

**Quatre lectures de la carte** (`LECTURES`, `lire_carte()` ; `lecture` dans `jeu/carte.gd`), en haut de la ville,
à droite de la colonne des conseils. La ville dessinée ne change pas : seul le calque des étiquettes dit autre
chose.

| Lecture | Quartiers | Usines | Concessions | Contours |
|---|---|---|---|---|
| Ville | le nom seul | le nom seul | toutes | aucun |
| Commerce | vos ventes et votre part de marché, « sans concession ici » | cachées | les vôtres ; celles des autres en petit | du rouge au vert selon votre part (vert à 40 %), terrains à vendre encadrés partout |
| Industrie | cachés | capacité, ateliers ; la vôtre avec son utilisation et son stock | cachées | aucun |
| Concurrence | la part de chaque marque | capacité | toutes | à la couleur de la marque en tête |

Les chiffres sont ceux du marché du dernier trimestre (`world.market`). La lecture « Ville » est donc plus dépouillée
qu'avant : les parts de marché qu'on lisait sous chaque nom de quartier sont passées en lecture « Concurrence ».

Outils : `outils/vues_012.gd` (captures). Test : `tests/test_interface_12a1.gd`.

## Ce que la 0.11a7 apporte : les ouvriers de la chaîne

La chaîne de l'usine retrouve ses ouvriers, en figurines de profil détourées d'une planche de GPT
(`outils/usine/decouper_ouvriers.py`, `assets/usine/ouvriers.png`). Ils se tiennent devant le convoyeur et les voitures
passent derrière eux (`ouvriers()` dans `jeu/chaine.gd`) :
- emboutissage : un ouvrier apporte une tôle ;
- soudure : deux soudeurs face à face, les étincelles au bout de leurs pinces ;
- peinture : le peintre fait l'arrière puis l'avant, le nuage sort de sa buse ;
- moteur et roues : le monteur serre la roue arrière (sa clé tombe sur l'essieu de chaque modèle), un ouvrier se
  penche sur la roue avant ;
- finition : le contrôleur note, un ouvrier regarde les phares.

En grève, trois ouvriers tiennent le piquet devant la presse ; chaîne arrêtée, un ouvrier attend à chaque poste.
Le pneu que tenait le monteur sur la planche est retiré : c'est la roue de la voiture qu'il serre. Le huitième
personnage de la planche (l'ouvrier en marche) n'est pas encore utilisé. Les figurines ne bougent pas.

## Ce que la 0.11a6 apporte : les corrections de l'audit, et trois planches d'images

Aucune mécanique nouvelle. Cette version reprend un à un les défauts du résumé `docs/AUDIT_011a5.md`, puis pose
les trois planches de GPT reçues le 24 décembre (arbres, atelier de l'usine, sols végétaux).

**Arbres** (`outils/arbres/decouper.py`, planche gardée dans `outils/arbres`). Les six arbres dessinés par le code
(des boules vertes) laissent la place à six essences détourées de la planche, dans le même gabarit de 200 × 260
pixels : tilleul, platane, marronnier, peuplier, pommier, bouleau. Chaque lieu a les siennes (`ESSENCES` dans
`ville/ville.gd`) : platanes le long des boulevards et sur la place, tilleuls le long des avenues, pommiers au fond
des jardins ouvriers. Les arbustes sont un massif de la planche. Les trois bosquets de la campagne sont recomposés
avec ces arbres. Le tirage ne change pas : la ville reste la même, seules les images changent. L'ombre du dessin
est retirée (le jeu pose la sienne), et le feuillage est ramené à la clarté des anciens arbres, que le shader des
saisons suppose. La haie de la planche est détourée mais pas encore posée en ville (`outils/arbres/haie.png`).

**Sols végétaux** (`outils/sols/preparer.py`, `assets/sols`). Quatre textures raccordables, ramenées à une moyenne
de 0,5 comme les sols de rue : gazon (parcs, jardins, bandes des boulevards, stade), pré (campagne, sous-bois,
fermes), herbe rase (bas-côtés, terrains vagues), terre nue (potagers). Elles modulent la couleur de la palette
sans la remplacer : les saisons et la neige passent comme avant.

**Chaîne de l'usine** (`jeu/chaine.gd`, réécrite). Le décor est l'image de l'atelier, recadrée sur les cinq postes
(`assets/usine/atelier.png`) ; les voitures sont les dix modèles 3D du joueur rendus de profil
(`outils/vehicules3d/rendre_chaine.sh`) : caisse en blanc à l'emboutissage et à la soudure, peinture qui la
recouvre au troisième poste, roues au quatrième, phares à la finition. La peinture de la marque est posée en
addition sur un rendu noir : une planche par modèle sert les huit teintes. Les deux lignes (Moderne, Élégance)
ont chacune leurs rendus. La chaîne est plus haute (sa hauteur suit sa largeur : 383 unités sur la tablette au
lieu de 250). **Les ouvriers dessinés au trait ont disparu** : ils juraient sur ce décor ; il faudra une planche
d'ouvriers de profil pour les remettre. Le moteur suspendu du décor ne descend pas.

**Écrans.**
- La fenêtre **Options en cours de partie** tient dans l'écran : le titre, « Reprendre la partie » et la rangée du bas
  restent fixes, le milieu défile. Mesuré : 0 unité de dépassement en 1920 × 1200 et en 1920 × 1080, Grand texte compris
  (elle dépassait de 23, 44 et 83 unités).
- Le **fil des nouvelles** tient sur une ligne, centrée au-dessus de la barre des bâtiments ; la nouvelle la plus
  récente vient en premier. Il ne passe plus sous la colonne de gauche.
- La **vue d'ensemble** cadre la ville dans la zone libre, à droite de la colonne « Votre cap » ; une étiquette de
  quartier ou d'usine qui tomberait sous la colonne glisse à sa droite.
- **Pause** : la pluie et la neige s'arrêtent avec le reste (le shader de météo suit l'horloge de la ville et non plus
  celle de l'écran), et elles suivent la vitesse choisie.
- Usine au premier trimestre : le directeur dit « La chaîne démarre : les premières voitures sortiront ce
  trimestre. » au lieu de commenter une utilisation de 0 %.
- **Rendu de la ville** : il reste quatre profils — Original, Miniature, Cathodique doux, Cathodique marqué. Les trois
  « rétro » intermédiaires, qu'on ne distinguait pas sur la tablette, sont retirés. En cathodique, la trame s'affine
  quand on dézoome (720 lignes sous le zoom 0,2 au lieu de 480) : la vue d'ensemble ne s'empâte plus.

**Fluidité au zoom intermédiaire.** L'atlas de la vue lointaine (`ville/echelles.gd`) reçoit aussi les piétons, le
mobilier de rue et la lueur des réverbères (`outils/atlas/generer.py`, troisième zone « nu », sans neige). Appels de
dessin, rendu Original, sur le banc de l'audit (`outils/audit_011a5.gd banc`) : 552 au zoom 0,35 (1 345 avant, le
pire cas relevé) et 602 au zoom 0,22 (1 051 avant). Le plus lourd est maintenant le zoom 0,60, où l'atlas ne sert
pas : 972 appels, comme avant. En rendu Miniature, 1 075 au zoom 0,35 (1 582 avant).

**Villes.** Les visages qui donnaient la victoire d'avance sont adoucis, et la fondation annonce ce que vaut le
terrain : favorable, équilibré ou rude (`terrain` dans `moteur/donnees.json`, sans effet sur le calcul).
Mesure : 42 carrières automatiques (`tests/diag_auto.gd`, sept villes, deux styles, graines 31 à 33).

| Ville | Avant (0.11a5) | Après | Terrain affiché |
|---|---|---|---|
| Ville de familles | première 10 fois sur 10 | rangs 2, 3, 3, 2, 2, 4 | équilibré |
| Ville ouvrière | première 7 fois sur 8 | rangs 2, 3, 2, 3, 4, 2 | rude |
| Ville d'artisans | première 1 fois sur 8 | rangs 2, 2, 2, 3, 2 et une faillite | équilibré |
| Ville de notables | première 1 fois sur 8 | rangs 2, 3, 2, 3, 1, 2 | favorable |
| Station balnéaire | première 1 fois sur 8 | rangs 2, 3, 2, 1, 3, 3 | favorable |
| Ville de commerce | jamais première | rangs 2, 3, 2, 2, 2, 2 | équilibré |

Limite connue : le joueur automatique réagit par seuils. Entre + 12 % et + 15 % d'acheteurs dans le quartier
résidentiel, la ville de familles passe de « rang 2 ou 3 » à « première à tous les coups » ; il n'y a pas de réglage
intermédiaire stable. La ville ouvrière est devenue la plus dure des six (valeur finale d'environ 4,4 MF pour un
joueur prudent, contre 6,4 MF dans la ville de référence). Ces chiffres valent pour un automate, pas pour un humain.

**Concurrents.** Montclair ne restait pas les bras croisés que face à un joueur expansionniste. Deux déclencheurs
de plus (`moteur/caracteres.gd`, `caracteres.montclair` dans les données) :
- « seuil » 0,75 : il baisse son prix dès que la voiture du joueur atteint les trois quarts des ventes de la sienne
  deux trimestres de suite, sans attendre d'être devancé ;
- « recul » 0,08 : il défend aussi une voiture dont les ventes reculent d'au moins 8 % deux trimestres de suite,
  si le joueur vend la même carrosserie.

Mesure face à un joueur prudent : Montclair agit dans 13 carrières sur 21 (3 sur 21 avec le seul seuil). Le total
médian reste de 3 coups par partie (7 face à un expansionniste). **Bellandi reste inactif face à un joueur
prudent** (0 coup sur 21 carrières) : il n'ouvre « en face » que dans un quartier du joueur où il n'est pas déjà,
et un joueur à deux concessions ne lui en laisse pas. Non corrigé dans cette version.

## Ce que la 0.11a5 ajoute : une rue qui se tient, un écran cathodique, des bâtiments qui ont vécu

- **Le temps et la ville.** En pause, ou derrière une fenêtre, passants, voitures, train et tracteurs s'arrêtent ; aux
  vitesses rapides ils s'animent plus vite (`ALLURES` : 1, 1,8 et 3 fois). « Contempler » et le film gardent une ville
  vivante. `ville_vive` (outils, tests) l'anime même en pause.
- **Voitures et passants se voient** (`jeu/pietons.gd`, `jeu/circulation.gd`). Les passants coupaient les carrefours par
  le milieu et y faisaient leurs pauses ; ils vont maintenant de coin en coin, attendent que la voie soit libre, et les
  voitures cèdent à ceux qui traversent. Mesuré sur deux minutes (`tests/test_rue.gd`) : 633 passants traversés avant,
  une quinzaine au plus maintenant ; 2 % des voitures à l'arrêt.
- **Passage à niveau** (`jeu/passage_niveau.gd`) devant la gare : barrières, madriers, maison du garde-barrière. La rame
  perd une voiture : à quai, la dernière restait en travers du boulevard.
- **Tracteur en 3D** (`outils/vehicules3d/tracteur.gd`, `rendre_tracteurs.sh`), seize directions, charrue ou
  moissonneuse-lieuse, gris ou rouge, avec de vrais demi-tours.
- **Rendus.** Deux profils « Écran cathodique » (doux, marqué) : lignes de balayage, phosphores, halo. Les gros pixels
  ont une taille d'écran (480 lignes) et non plus deux points, invisibles sur la dalle de la tablette.
- **Patine des bâtiments** (`outils/patine/salir.py`, originaux dans `outils/patine/originaux`) : pieds de murs, coulures,
  suie, tuiles inégales ; le liseré clair du découpage disparaît. Vaut pour tous les rendus.

## Ce que la 0.11a4 ajoute : les sols de rue

La planche de GPT (`outils/rues/Sols_rue_1955.png` : macadam, pavés, dalles de trottoir, terre battue) est découpée
par `outils/rues/preparer.py` en quatre textures raccordables de 512 pixels (`assets/rues/`), centrées sur 0,5 : le
shader du sol les multiplie par la couleur de la surface, qui garde donc sa teinte de la palette, la neige et les
saisons. Elles sont rangées à la suite des textures de champs (couches 4 à 7 du même tableau).

- **Macadam** : les chaussées (rues, avenues, boulevards, routes droites) et les parkings.
- **Pavés** : les ruelles, les places et les terrains de concession.
- **Dalles** : les trottoirs des îlots et des rues, la digue ; le quadrillage tracé à la main disparaît.
- **Terre battue** : les cours du centre, le sol des îlots d'habitation, les contre-allées, les cours de ferme.

Les routes courbes de campagne restent des traits unis. De loin, le sol reste une image cuite une fois : aucun coût
de plus. De près, une lecture de texture remplace celle du grain. La clarté d'ensemble de la ville est celle d'avant
(comparée sur captures). Aucune règle ne change.

Reste à faire avec une image de GPT : les arbres.

**La ville à deux échelles** (`ville/echelles.gd`, `assets/atlas/`, `outils/atlas/generer.py`). De loin, les 96 dessins
fixes passent par un atlas commun demi-taille, avec une seule matière et leur teinte dans la commande de dessin : ils
se dessinent par paquets. Mesuré (`outils/banc_zoom.gd`, appels de dessin par image, avant puis après) : ville entière
2 040 puis 519 ; zoom 0,16 : 2 700 puis 805 ; zoom 0,22 : 2 542 puis 1 110 ; de près, inchangé. Les teintes de la
0.11a1 interdisaient tout regroupement. L'image est la même, neige et feuillages compris (`tests/test_echelles.gd`).
**Quand une image de `assets/batiments`, `campagne` ou `ilots` change, relancer `outils/atlas/generer.py`.**

Et aussi : passants à partir du zoom 0,24 (0,16 avant) ; guirlandes masquées de loin ; volumes et grillages figés en
maillages ; voitures vues de loin sur leur propre calque, douze fois par seconde (les étiquettes ne sont redessinées que
si la vue ou l'économie change) ; dézoom arrêté à 80 % de la vue d'ensemble ; chaîne de l'usine : décor dessiné une
fois, voitures 24 fois par seconde. Le compteur des options donne calcul, dessin, carte graphique et 95e centile.

**Rendus de la ville, à l'essai** (`jeu/rendu_ville.gd`, Options). Original (par défaut), Rétro léger, intermédiaire,
intégral, miniature ; et une finesse de 100 à 50 %. La ville seule passe par une fenêtre de rendu, l'interface reste
nette. La grille de pixels est accrochée à la ville. Le profil miniature ajoute couleurs, grain fixe et ombres portées.

## Ce que la 0.11a3 ajoute : un palmarès, des villes qui changent, des ombres et du papier

**Le palmarès de fin de carrière** (`jeu/carriere.gd`, `PALMARES`). Six titres, chacun au constructeur qui fait le
mieux sur un critère : Premier constructeur de la ville (valeur), Constructeur populaire (voitures vendues), Grand
prix de l'innovation (technologies maîtrisées), Marque de prestige (réputation), Premier réseau de la ville
(concessions), Maison solide (trimestres en bénéfice). L'écran de fin les décerne ; la vitrine du bureau dit à tout
moment, à partir de 1951, qui les tient et où en est le joueur ; le musée garde les titres de chaque partie finie.
Finir deuxième par la valeur n'empêche plus de repartir avec des titres.

**Le visage de la ville** (`IA.donner_visage`, bloc `visages` de `regles_010`). Chaque partie ordinaire tire un visage
parmi six : ville ouvrière, ville de notables, ville de commerce, station balnéaire, ville de familles, ville
d'artisans. Le visage grossit ou réduit des quartiers (de −30 % à +95 % d'acheteurs) et déplace un peu le prix qu'on y
juge normal ; le nombre total d'acheteurs de la ville ne change pas. La carte reste la même. La fenêtre « Vos deux
premières concessions » l'annonce, la fiche de chaque quartier donne ses chiffres, et les concurrents s'installent
dans cette ville-là. Mesuré sur la graine 7 (`tests/diag_departs.gd -- visages 7`) : le meilleur départ que donne
l'étude de marché est un coupé de luxe dans les beaux quartiers pour la ville de référence, les notables, le commerce
et la station balnéaire, et une citadine économique en quartier résidentiel pour la ville ouvrière, les familles et
les artisans. Une partie lancée avec une graine imposée (tests, outils) et les scénarios de référence gardent la ville
d'avant ; une sauvegarde sans visage n'a aucun champ de plus.

**Les coups des concurrents, réglés.** Aucun coup avant le septième trimestre (`des_t`) : Adler recrutait son ingénieur
dès le deuxième trimestre de 1950. Montclair ne baisse pas plus de deux fois le prix d'un même modèle (`par_modele`).
Mesuré avec un joueur automatique (`tests/diag_auto.gd`, six graines, villes variées, joueur expansionniste) : cinq à
neuf coups par carrière en tout — Montclair 0 à 5 (avant le plafond par modèle), Adler 1 à 2, Bellandi 2.

**Ce que disent les mesures d'équilibre** (même outil, coûts du mode Normal) : un joueur automatique prudent finit à
6 MF contre 16 à 18 MF pour Montclair, comme en 0.10a22 ; un joueur automatique qui s'étend comme Montclair finit à
7 MF contre 9 à 13 MF sur la ville de référence, et premier dans trois villes variées sur six (une quasi-faillite dans
une autre). « L'empire » est donc à portée d'un joueur qui investit, pas d'un joueur prudent. Rien n'a été changé à
l'équilibre économique.

**Patine, sans nouvelle image.**
- *Ombres de contact* (`ville/ville.gd`, `poser_ombres`) : sous chaque bâtiment dont on connaît le pied et sous chaque
  arbre, une ombre douce, décalée vers la droite. Un seul maillage pour toute la ville, donc un seul appel de dessin ;
  un îlot bâti en cours de partie reçoit la sienne à la fin du chantier.
- *Papier* (`assets/interface/papier.png`, fait par `outils/papier/generer.py`) : les fenêtres, les fenêtres de
  bâtiment et les fiches de la ville sont en carton crème marbré et grenu, au lieu d'un aplat.

Restent à faire avec des images de GPT : les arbres, les textures de chaussée et de trottoir.

## Ce que la 0.11a2 ajoute : les objets de la vitrine

Les huit étapes de carrière ont maintenant leur objet, d'après la planche de GPT (`outils/trophees/Trophees_1955.png`,
découpée par `outils/trophees/preparer.py` vers `assets/trophees/`) : la une encadrée, la lettre du banquier, la photo
de la millième voiture, le plan de la ville et ses fanions, le brevet, la coupe du Salon, la photo de la visite du
préfet, les clés de la ville.

- **La vitrine** (fenêtre « Votre vitrine », depuis la vitrine du bureau ou le panneau « Votre cap ») : deux étagères
  de quatre objets. Un objet conquis est en couleurs, avec sa date ; un objet à conquérir n'est qu'une ombre, avec ce
  qu'il faut faire pour l'obtenir.
- **Le bilan** du trimestre où une étape est franchie montre l'objet à côté du mot du personnage.
- **Le panneau « Votre cap »** montre l'ombre du prochain objet.
- **L'écran de fin** aligne les objets conquis.

Les illustrations du bureau (débuts, prospérité, années 1960) ne changent pas : leur vitrine peinte se remplit déjà
d'une étape à l'autre. Aucune règle ne change ; les sauvegardes de la 0.11a1 se rechargent telles quelles.

## Ce que la 0.11a1 ajoute : des concurrents qui réagissent, et un début de patine

**Caractères des concurrents** (`moteur/caracteres.gd`, bloc « caracteres » de `regles_010`). Chaque constructeur a
un coup qui lui ressemble, déclenché par ce que fait le joueur et suivi d'effets économiques réels ; rien n'est tiré
au sort, et sans joueur humain il ne se passe rien.

- **Montclair, l'industriel établi.** Une de ses voitures se vend moins que celle du joueur dans la même carrosserie,
  deux trimestres de suite : il en baisse le prix de 8 % (jamais sous son prix de revient majoré de 8 %), au plus une
  fois tous les deux ans.
- **Adler, le technicien.** Le joueur cherche la même technologie que lui, ou en maîtrise davantage : il recrute un
  ingénieur réputé (150 000 F) et gagne la moitié du chemin qui lui restait, au plus une fois tous les trois ans.
- **Bellandi, le challenger.** Il ouvre une concession dans le quartier le plus peuplé où le joueur est installé et
  où lui ne l'est pas, s'il y reste un terrain, au plus une fois tous les deux ans.

Chaque coup est annoncé dans les nouvelles du trimestre et arrête le temps (`raison` : « coup d'un concurrent »).
Les règles plus anciennes (scénarios de référence) ne changent pas.

**Patine, première touche** (texte de direction artistique de GPT du 22 décembre) : de larges nuances de teinte sur
le bitume, les pelouses et les terrains (shader du sol) ; chaque bâtiment tiré d'une même image reçoit une teinte un
peu différente, toujours la même au même endroit (`teinte`, ±3 % de clarté, un rien plus chaud ou plus froid). Aucun
appel de dessin de plus. Les arbres, les trottoirs, les ombres de contact et le papier des fenêtres demandent des
images : à suivre.

Tests : contrôles ajoutés à `tests/test_regles_010.gd`.

## Ce que la 0.10a24 ajoute : un cap, des ambitions, un premier choix

Suite des audits (Claude et GPT, 22 décembre) : donner un but au trimestre ordinaire sans en faire un jeu à missions.
Rien ne change dans le moteur : tout est constat sur la partie (`jeu/carriere.gd`).

**Le cap de carrière.** Huit étapes, de « Les débuts » (100 voitures vendues) à « L'empire » (constructeur le mieux
valorisé), en passant par le premier trimestre bénéficiaire, la millième voiture, la troisième concession, le premier
brevet, la vedette du Salon et l'usine de 500 places. La colonne de gauche montre la prochaine à conquérir, avec où
l'on en est ; chacune est acquise dès que sa condition est remplie, dans n'importe quel ordre. Un personnage la salue
dans le bilan, le temps s'arrête pour cela (`raison` : « distinction »), et elle entre au journal.

**Deux ambitions facultatives** à la fois, parmi sept (deuxième voiture, quatre trimestres sans perte, commande de
flotte, notoriété de 80 %, un million de bénéfices cumulés, 5 000 voitures, six quartiers).

**La vitrine.** Les trophées du bureau ouvrent « Votre vitrine » : étapes franchies (avec leur date) et à conquérir,
ambitions atteintes ; le musée des marques reste à un bouton. Le bilan de fin de partie compte les étapes et les
ambitions, en plus du rang. Rien de tout cela ne rapporte un franc. Sauvegardé dans `distinctions`.

**Deux projets de départ.** Le bureau d'études propose, pour la première voiture, le projet le plus rentable (usine
conseillée comprise) et, s'il existe, la meilleure autre carrosserie qui fait mieux sur un point — plus de clients
(+15 % de ventes) ou moins d'argent engagé (50 000 F de plus en caisse) — pour 80 000 F de moins par trimestre au
plus. Ce que coûte le second est écrit sur sa carte. Aucune fausse alternative : sinon, un seul projet.

**Le guide commence par lancer le temps.** Quatre étapes avant la première vente (marque, quartiers, voiture, usine),
puis ▶ et le premier bilan ; la ville, les concessions, l'usine, la recherche et la publicité viennent après.

Test : `tests/test_interface_10a24.gd`.

## Ce que la 0.10a23 ajoute : le confort de jeu

Suite de l'audit d'ergonomie de la 0.10a22 (`docs/AUDIT_ERGONOMIE_010a22.md`) et de sa relecture par GPT. Aucune
règle économique ne change ; une seule commande s'ajoute au moteur (`resize_foundation`).

**Toucher.** Sur la tablette, une unité du jeu vaut 0,122 mm. Les boutons ordinaires font 62 unités de haut et de
large au moins (7,6 mm), les boutons d'action 70 (8,6 mm) : `S.HAUT_BOUTON`, `S.HAUT_FORT`, posés par `U.bouton` et
`U.bouton_fort`. Cases à cocher, menus déroulants (et leurs lignes de liste) et champs de saisie suivent par le thème.
Boutons de vitesse écartés. Recensement (`outils/audit_ergonomie.gd`) : 155 commandes sur 186 sous 7 mm avant, 0 sur
172 après.

**Lecture.** Aucun texte sous 16 unités (2 mm) : `S.corps()`. Réglage « Grand texte » (+15 %, `S.echelle_texte`),
activé par défaut sur tablette : tout le texte passe à 2,2 mm au moins. L'outil d'audit signale maintenant les textes
qui sortent de leur cadre et les commandes hors de l'écran ; il n'en reste aucun aux deux tailles.

**Barre du haut.** Libellés courts (« Résultat », « Valeur », « Dette »), la dette seulement s'il y en a, le concurrent
en tête seulement s'il reste la place : la barre ne déborde plus, « Reprendre » compris.

**Fondation : la voiture d'abord, l'usine ensuite.** Marque, quartiers, étude, première voiture, puis « Dimensionnez
votre usine » : Lucien chiffre les trois tailles avec les ventes prévues (ventes servies, résultat du premier
trimestre et une fois rodée, trésorerie restante) et conseille celle qui rapporte le plus. Avec l'usine par défaut,
2 départs sur 15 gagnaient de l'argent la première année ; 7 avec l'atelier. Le bureau d'études affiche « Usine
conseillée » et calcule ses prévisions avec elle.

**Annuler une dépense.** Après un agrandissement, une embauche, une étude, un atelier, une campagne, un programme,
une mise à l'étude, un retrait…, un bandeau « Annuler cette dépense » reste douze secondes. La partie d'avant est
rétablie, tant qu'aucune autre commande n'a été passée (`Jeu.annuler`, `Jeu.ANNULABLES`).

**Infobulles au doigt.** Un appui long (une demi-seconde) montre l'infobulle de la commande sous le doigt ; en
relâchant, la commande ne part pas.

**Pertes.** L'alerte arrête le temps au 4e, 8e, 12e… trimestre de pertes de suite (une marque en perte depuis le début
ne la voyait jamais). Dès le deuxième, Paul dit dans le bilan combien de ventes il faut, et propose un écran où agir.

**Corrections.** La fumée des usines ne passe plus par-dessus les fenêtres. Une partie rechargée en cours de jeu
(ou une dépense annulée) retrouve sa ville bien cadrée : elle restait au zoom minimal, sans bâtiments. Le fil des
nouvelles n'est plus coupé par la barre des métiers. Les étiquettes de quartier évitent les pastilles des concessions.
Le guide décrit le nouveau bureau d'études. La Banque parle de « marge du modèle, avant frais fixes ».

Test : `tests/test_interface_10a23.gd`.

## Ce que la 0.10a22 ajoute : le bureau d'études pour le doigt

Suite de l'audit 0.10a20 (« Toucher et navigation », P1). `jeu/ecrans/conception.gd` passe de trois colonnes
défilantes à deux zones :

- **À gauche, rien ne défile** : nom, voiture, prix, six notes des acheteurs, conséquences chiffrées, alertes et
  bouton de lancement. La voiture prend la hauteur que les chiffres lui laissent.
- **À droite, un seul panneau défile** : carrosserie, ligne, moteur, finition, options, puis fiche technique,
  rivaux et étude. Six raccourcis en haut mènent à chaque section.
- **Lignes entières à toucher**, 66 unités de haut (25 auparavant) ; puissance, fiabilité et coût du moteur sont
  écrits, sans infobulle. Glisser le doigt sur une ligne fait défiler sans choisir ; la position est gardée après
  un choix. Boutons de prix de 60 unités, clavier numérique, et le prix tapé compte sans valider.
- Les moteurs inadaptés à la carrosserie ne sont plus listés, ni ceux à plus de deux ans.
- La voiture est montrée entière (coupé et berline étaient rognés).

**Champs en images.** Les quatre textures de GPT (labour, blé de printemps, blé mûr, chaume) remplacent les aplats
et les traits de `ville/sol.gd`. `outils/champs/preparer.py` les réduit à 512 px et rapproche leurs teintes de la
ville. Chaque lanière a sa culture, qui change avec la saison (`CULTURES`) : vert et labours au printemps, blé doré
l'été, chaumes et labours l'automne, sous la neige l'hiver. Les rangs suivent le sens du champ. Tout reste dans le
maillage unique du sol (aucun appel de dessin de plus) ; de loin, un masque des cultures reteinte l'image cuite sans
la recuire. Les tracteurs posent les mêmes textures, coupées net au bord des haies ; ils
travaillaient depuis la 0.9a8 à l'extérieur de leur champ (découpe inversée), c'est corrigé. Captures :
`outils/vues_champs.gd`.

Test : `tests/test_interface_10a22.gd` (événements tactiles simulés ; captures avec un dossier en argument).
Aucun changement du moteur de jeu.

## Ce que la 0.10a21 ajoute : l'usine a des limites, et le temps attend le joueur

**Trois agrandissements d'usine au plus**, pour le joueur comme pour les concurrents (règles 0.10, bloc « usine »
de `donnees.json`). Chaque agrandissement est une vraie tranche : +100, +200 ou +300 places. L'écran de l'usine
affiche « Agrandissements : n sur 3 » ; au troisième, les boutons sont grisés (« le terrain est plein »), Lucien
le dit dans sa proposition et la banque ne propose plus de financer un agrandissement. Réduire reste possible et
ne rend pas d'agrandissement ; racheter l'usine d'un concurrent n'en compte pas. Un concurrent qui s'agrandit
prend au moins 60 % de sa capacité d'un coup : Montclair finit 1960 vers 810 places (910 auparavant, sans
limite). Les règles plus anciennes (scénarios de référence) ne changent pas. Nouveau champ de sauvegarde
`agrandissements`, écrit seulement s'il est non nul.

Ensuite, les premiers points de l'audit 0.10a20 (ergonomie et plaisir de jeu) :

- **Entrée de Bellandi (P0).** Le parc roulant était mis à jour avec la liste des modèles en vente préparée avant
  le trimestre ; Bellandi, ajouté pendant celui-ci, faisait lire une case de trop et la mise à jour s'interrompait
  ce trimestre-là. Ses premières ventes entrent désormais dans le parc.
- **Pause pendant un réglage (P0).** Toucher au brouillon du bureau d'études, ou passer une commande dans une
  fenêtre de bâtiment (prix, production, budgets, prêt…), arrête le temps s'il courait. Un bouton vert
  « Reprendre ▶▶ » apparaît à côté des vitesses et relance à la vitesse d'avant. Depuis la ville, rien ne change.
- **Premier bilan assuré (P0).** Le trimestre des toutes premières ventes arrête toujours le temps, même en vitesse
  maximale et même si une offre tombe le même trimestre. Madeleine y réconcilie les trois chiffres : ventes,
  résultat de l'entreprise, caisse par rapport au début du trimestre, puis la cause principale (clients perdus,
  stock, frais fixes au démarrage) et des boutons « Voir où passe l'argent », « Examiner le prix », « Voir l'usine ».
- **Étude et premier résultat (P1).** Pour la première voiture, le bureau d'études affiche « Ventes au lancement /
  usine », « Frais fixes de l'entreprise », « Résultat de l'entreprise au 1er trimestre (environ) » et
  « Trésorerie après lancement », plus le nombre de voitures nécessaire pour équilibrer. L'étude parle de
  « marge du modèle une fois rodé, avant les frais fixes » au lieu de « gain prévu ».
- **Fondation.** Toucher un troisième quartier ne retire plus le premier sans prévenir : « Quel terrain
  remplacer ? », avec les deux noms et Annuler.

Test : `tests/test_interface_10a21.gd` ; contrôles moteur ajoutés à `tests/test_regles_010.gd` ; diagnostic
`tests/diag_usine.gd` (taille des usines en 1960).

## Ce que la 0.10a20 ajoute : le train et les tracteurs en images

- **Le train** : une 141 R noire aux roues rouges, son tender et trois voitures SNCF vertes, d'après la planche de
  GPT. Vu de l'avant quand il entre en gare, de l'arrière quand il repart (les feux rouges sur la dernière voiture
  seulement), retourné selon le sens de la voie ; la fumée sort de la cheminée. Les véhicules sont plus longs
  qu'avant (la rame fait trois îlots), tampons contre tampons.
- **Les tracteurs** : un Ferguson TE20, le « petit gris », avec sa charrue au printemps et à l'automne, sa
  moissonneuse-lieuse en été, vu de l'avant ou de l'arrière selon le sens du sillon.
- Outil : `outils/vehicules/decouper.py` découpe une planche GPT sur fond gris (fond retiré même dégradé, trous du
  rabatteur rouverts, liseré gris ôté), redresse chaque engin sur l'axe isométrique du jeu par un cisaillement vertical
  (les verticales restent droites) et note l'ancre au milieu de la voie (`outils/vehicules/reperes.json`).

## Ce que la 0.10a19 ajoute : chaque événement allégé, une cadence régulière, et les retours du test sur tablette

**Fluidité, événement par événement** (mesuré sur PC, zoom moyen, là où l'événement se voit ; appels de dessin par
image, avant → après) :
- été en ville (guirlandes du 14 Juillet, fanions de la fête de 1950) : 5 880 → 1 270 ;
- le défilé du 14 Juillet (la Patrouille et ses fumées tricolores) : plus de 2 000 traits par image, recalculés en
  script, → 9 polygones ; un point de fumée tous les douze centièmes de seconde au lieu d'un par image ;
- automne (les flaques le long des caniveaux, des milliers de ronds) : 6 220 → 1 270 ;
- la plage (serviettes, parasols, nageurs, redessinés à chaque image) : 3 130 → 430 ; les nageurs flottent dans un
  shader ;
- la plage bondée de 1956 : 4 320 → 410 ; la course cycliste de 1960 : 4 680 → 570 ;
- les champs labourés et moissonnés : 1 450 → une poignée (un maillage par champ, refait quand une bande finit).
- Outil : `ville/dessin_fige.gd`, une base pour les décors vectoriels (formes rangées une fois dans un maillage) ;
  `outils/profil_evenements.gd` mesure chaque événement.

**Régularité**
- Option « Images régulières : 30 par seconde », cochée d'office sur tablette : une cadence stable plutôt qu'une
  cadence haute qui varie, et la tablette chauffe moins.
- La sauvegarde automatique de chaque trimestre s'écrit en tâche de fond (deux fichiers, leur fiche et leur vignette :
  50 ms de travail en moins à chaque fin de trimestre sur PC, le triple sur tablette).
- Un mois qui passe ne refait plus toute l'interface, seulement la date (15 ms de moins toutes les 1,5 s en vitesse
  rapide) ; la vignette de la ville n'est relue qu'une fois par an sur tablette.
- La circulation répartit ses voitures entre images paires et impaires : chaque image coûte autant.

**Retours du test**
- Écran de démarrage : le logo de Wild Minerva Studio (la chouette et le nom, d'après le site du studio) remplace
  celui de Godot.
- Bureau d'études : la voiture ne tourne plus, vue fixe de trois quarts avant.
- Recherche : un programme ne se montre qu'à deux ans de son année (en 1950, on ne voit plus ce qui viendra en 1959) ;
  une ligne dit que d'autres viendront.
- Fenêtre Concessions en trois onglets : « Vos concessions », « Publicité et image » (le budget de publicité en
  premier, puis les campagnes, deux par rangée), « Concurrents et ville » (les concurrents côte à côte, le service de
  sécurité, le maire). La colonne des concessions rappelle le budget et mène à la publicité d'un bouton.
- Les onglets des fenêtres sont plus grands, celui qui est ouvert en foncé (« Dessiner une voiture / Recherche » ne se
  voyaient pas).
- Passants et voitures le long des façades : les bâtiments sont rangés en profondeur par le centre de leur emprise
  au sol, et non plus par leur coin avant (un passant plus près d'un coin latéral que du coin avant passait derrière
  la façade qu'il longeait).
- Parkings : six voitures sur dix ont une couleur d'époque (noir, gris, beige, vert sombre, bordeaux…) ; au parking de
  la gare, tout était bleu Montclair.
- Commandes des administrations : chacune à son tour, un trimestre tous les trois ans (deux commandes d'EDF à quelques
  trimestres d'écart, c'était trop).

## Ce que la 0.10a18 ajoute : la ville allégée pour les tablettes, des passants qui ne traversent plus les murs

Mesures sur PC (même partie, zoom moyen sur le centre, en hiver) : de 5 540 à 1 100 appels de dessin par image en
mode complet, 870 en mode économie ; le travail des scripts de la carte passe de 8,1 à 5,3 ms par image (3,5 ms en
mode économie). Rien ne change dans la partie : le moteur n'est pas touché.

- **Le sol de la ville en un seul maillage** : il était redessiné forme par forme, près de 4 000 appels de dessin à
  chaque image, ce qui étranglait le pilote graphique des tablettes. Ses formes sont maintenant rangées une fois, au
  chargement (50 000 sommets, une quarantaine de millisecondes), dans un maillage que la carte graphique trace d'un
  coup ; le grain et la neige sont dans son shader. Le rendu est identique à l'œil (moins de 0,3 % de pixels différents,
  comparé à quatre zooms et sous la neige).
- **Neige et pluie calculées par la carte graphique** : les 460 flocons (920 pendant le grand froid de 1954) et les
  330 gouttes étaient recalculés et redessinés un par un à chaque image, autant d'appels de dessin. Ils forment un
  seul MultiMesh que la carte graphique fait tomber, osciller et reboucler : un appel, aucun calcul côté script.
- **Neige sur les toits et les arbres** : deux lectures de texture par pixel au lieu de cinq.
- **Lueurs des réverbères** : les flaques de lumière au pied des réverbères passent sur une couche du sol, tracées
  d'un coup (chacune coûtait un appel de dessin).
- **Passants et voitures** : un passant hors de l'écran n'avance qu'une image sur huit ; la circulation fait son
  calcul complet (priorités, distances) une image sur deux et, entre les deux, avance seulement les voitures visibles.
- **Passants dans les bâtiments**, trois causes corrigées :
  - sur la place du marché, les flâneurs traversaient la halle (et la colonne d'affichage, les arbres) : ils les
    contournent ;
  - le long de la promenade du bord de mer, les passants côté ville marchaient à un tiers d'îlot dans les hôtels
    (le décalage de la chaussée s'appliquait aussi au trottoir) ;
  - sous l'usine Adler (deux cases sur deux), les rues intérieures restaient ouvertes aux passants et aux voitures,
    qui traversaient l'usine ; elles sont fermées (et n'ont plus de réverbères).
- Outils : `outils/profil_ville.gd` (temps par morceau de la carte, appels de dessin par famille de dessins),
  `outils/vues_sol.gd` (le sol seul, pour comparer deux rendus), `outils/diag_flaneurs.gd` (passants dans les murs).

## Ce que la 0.10a17 ajoute : Bellandi, le nouveau venu, et le rachat d'un concurrent (règles 0.10)

- **Bellandi**, constructeur italien de voitures de sport, arrive en janvier 1958 comme importateur : pas d'usine
  en ville (Montclair et Adler gardent les leurs), deux concessions dans les quartiers aisés (bourgeois et
  touristique), une gamme de luxe (coupé six cylindres en 1958, berline en 1960, puis V8 dans le
  jeu complet), un coût de revient majoré de 6 % pour le transport depuis l'Italie, et pas d'ateliers d'usine. Sa
  couleur est le rouge : vitrines, voitures dans les rues, photos de presse, Salon, légende et dossiers. Le journal
  annonce son arrivée. Il se bat sur le terrain d'Adler : dans la partie d'essai, les deux se partagent le quartier
  bourgeois six mois après son arrivée.
- **Rachat d'un concurrent en faillite** : le trimestre qui suit la faillite, l'avocat propose de racheter ce qui
  reste — ses terrains de concession encore libres à moitié prix, et 60 % de son usine à 30 % du prix du neuf
  (places livrées au trimestre suivant). Deux trimestres pour répondre, comme les autres offres. Les terrains
  ouvrent aussitôt aux couleurs du joueur.
- Au Salon, Bellandi a sa ligne dans la colonne et peut être la vedette ; l'illustration du Grand Palais n'a que
  trois estrades, il n'y monte que si le joueur n'expose pas.

## Ce que la 0.10a16 ajoute : commandes des institutions, ateliers de l'usine (règles 0.10)

- **Commandes des institutions, sur cahier des charges** : les PTT (utilitaire : fiabilité 80, économie 50), la
  gendarmerie (berline : performances 55, fiabilité 75), la préfecture (berline : confort 70, prestige 60), les taxis
  de la ville (berline : confort 50, économie 55), Électricité de France (break : fiabilité 78, utilité 75). Une
  commande sur deux à peu près vient d'une institution quand la voiture qui livrerait tient le cahier des charges :
  plus grande (45 % des ventes sur le délai, 30 à 220 voitures), mieux payée (94 à 100 % du prix net), et la
  réputation gagne deux points quand elle est honorée. Une voiture pas encore mise au point (défauts de jeunesse) ne
  passe pas : la fenêtre dit quelles notes manquent. Les voitures livrées roulent en ville aux couleurs de
  l'institution (vert des PTT, bleu nuit de la gendarmerie, noir de la préfecture, gris bleu d'EDF).
- **Ateliers de l'usine** (Usine → Ateliers) : presses d'emboutissage (coût de revient −3 %), atelier de peinture au
  four (prestige +4), piste d'essai de l'usine (fiabilité +4), cantine et vestiaires (une revendication sur deux n'a
  pas lieu), embranchement ferroviaire (coût de revient −2 %). Une fois chacun, prix indexés, immobilisés avec
  l'usine. La cantine se voit dans la cour de l'usine ; l'étiquette de l'usine compte ses ateliers. Les concurrents
  s'équipent aussi, un atelier par an au plus quand leur trésorerie le permet (Adler commence par la peinture,
  Montclair par les presses).

## Ce que la 0.10a15 ajoute : les règles 0.10 (prototypes, séries anniversaire, faillite selon la difficulté)

Premières idées retenues avec GPT qui touchent au moteur. Elles forment les **règles 0.10** (`world.regles_010()`) :
les parties neuves et reprises les reçoivent ; les scénarios de référence des règles précédentes restent identiques
(vérificateur : tout conforme) et les sauvegardes des anciennes règles n'ont aucun champ de plus.

- **Prototypes** : un modèle en développement s'abandonne au catalogue (« Abandonner le prototype… ») : le bureau
  d'études rend la moitié de ce qui restait du coût de développement, et le modèle qu'il devait remplacer reste au
  catalogue. Au Salon, un prototype compte comme une nouveauté pour le grand stand (notoriété en plus).
- **Séries anniversaire** : un modèle d'au moins trois ans de carrière et 1 500 voitures vendues peut recevoir une
  fois son édition numérotée (40 000 F, indexés) : pendant quatre trimestres, il attire environ 20 % d'acheteurs de
  plus à prix égal ; la notoriété de la marque gagne deux points. Le catalogue rappelle les trimestres qui restent.
- **Faillite selon la difficulté** : huit trimestres de suite au-delà de la ligne de crédit en facile, quatre en
  normal, deux en difficile (les concurrents : quatre). Le banquier, la réunion de crise, l'avocat, le calendrier et
  la page de faillite disent le bon délai ; le choix de la difficulté l'annonce.
- **Prêt de sauvetage** : une fois par partie, quand la dette dépasse la ligne, la réunion de crise propose de
  transformer le dépassement (× 1,15) en prêt de seize trimestres à 2,5 % par trimestre ; le compteur de la faillite
  repart de zéro, la réputation perd quatre points.
- **Carrière de fer** (option à la fondation) : une seule sauvegarde, automatique ; ni sauvegarde à la main, ni
  trimestres tournants, ni début de décennie ; après une faillite, pas de « Reprendre ».

Fichiers : moteur (types, moteur, commandes, offres, sauvegarde, D, donnees.json : « regles_010 »), jeu/jeu.gd,
jeu/principal.gd, jeu/personnages.gd, jeu/ecrans/catalogue.gd. Tests : tests/test_regles_010.gd,
tests/test_interface_10a15.gd.

## Ce que la 0.10a14 ajoute : le Grand Palais illustré, les bureaux de GPT

- **Le Salon illustré** (planche GPT, assets/salon/salon.png ; repères dans outils/batiments/salon/reperes_gpt.json) :
  sous la verrière du Grand Palais, trois stands. Sur la grande estrade de chacun, la voiture vedette de la marque
  tourne lentement sur elle-même (rendus 3D en 16 directions, à la couleur de la marque) ; le nom de la marque est
  peint sur le panneau du fond, au-dessus d'un bandeau à sa couleur. Le stand de devant est celui du joueur (son
  prototype s'il en a un), vide s'il n'a pas pris le grand stand ; puis Montclair et Adler. À droite, ce que chaque
  marque expose et ce qu'en dit la presse. Au survol d'une voiture, son nom.
- **Les bureaux de GPT** : « les débuts » (murs défraîchis, vitrine presque vide, un petit atelier par la fenêtre) et
  « les années 1960 » (teck, interphone, vitrine pleine, grande usine et parking de voitures neuves par la fenêtre).
  Les objets sont restés à leur place : les mêmes zones se touchent dans les trois bureaux.
- **Plus léger** : les grandes illustrations (bureaux, Salon) sont compressées avec pertes à l'import (qualité 0,85) :
  le bureau d'origine passe de 2,8 Mo à 0,5 Mo dans le jeu.

## Ce que la 0.10a13 ajoute : l'écran d'accueil animé, le Salon de l'automobile, le bureau qui évolue

- **Écran d'accueil animé** : au menu principal, l'interface du jeu s'efface (barres, conseils, nouvelles, légende,
  noms des quartiers) et la caméra se promène lentement dans la ville : le centre, la gare, le front de mer, l'usine
  Montclair, le circuit d'essai, les quartiers d'habitation. Une halte de quelques secondes, puis elle s'élève un peu
  et file vers la suivante. Sur grand écran, le menu passe à gauche pour laisser voir la ville. En partie, tout revient.
- **Le Salon de l'automobile** (octobre, Grand Palais) : pendant le dernier trimestre de l'année, le calendrier
  propose « Visiter le Salon ». Un stand par marque avec ses voitures les plus récentes ; les concurrents exposent
  chaque année, le joueur seulement s'il a pris le grand stand proposé par la directrice commerciale (offre
  « Salon »), et alors son prototype en développement trône au premier rang. La presse désigne la vedette du Salon
  (la voiture la mieux notée de toutes) et dit un mot de chaque stand (la plus vive, la plus élégante, la plus
  sobre…). Les stands pris sont gardés dans la sauvegarde. En attendant l'illustration du Grand Palais (prompt GPT
  envoyé), les stands sont présentés en colonnes, avec les photos de presse des voitures.
- **Le bureau du président évolue** : les débuts (moins de 2 500 voitures vendues et une entreprise qui vaut encore
  peu), la prospérité (le dessin actuel), les années 1960 (marque installée, à partir de 1960). Les deux nouvelles
  images sont demandées à GPT (prompts envoyés) ; tant qu'elles manquent, le dessin actuel reste.

Fichiers : jeu/principal.gd (accueil, Salon, bureau), jeu/jeu.gd (stands du Salon, échéance). Test :
tests/test_interface_10a13.gd. Captures : outils/vues_accueil.gd, outils/vues_salon.gd.

## Ce que la 0.10a12 ajoute : le circuit d'essai, à la lisière de la ville

Le circuit dessiné par GPT tenait sur un îlot : trop juste. Il prend maintenant six îlots (deux sur trois).

- **Où** : sur une grande parcelle de campagne en lisière de la ville, au plus près de la zone industrielle, à l'écart
  des routes, du rail et des chemins de ferme, et près d'une rue. La parcelle quitte la campagne : ni labours, ni
  chantiers de la ville dessus. Sur la carte officielle, il est juste derrière les usines.
- **Le terrain**, redessiné par le jeu (ville/sol.gd) : pelouse tondue en bandes, anneau de béton clair aux bordures
  rouges et blanches dans les virages, joints de dilatation, damier de la ligne d'arrivée, allée du portail et chemin
  d'accès jusqu'à la rue la plus proche. Rien au milieu de l'anneau : le routier sinueux essayé d'abord a été retiré.
- **Les bâtiments** de la planche GPT (outils/batiments/circuit/decouper.py : détourés et redressés à l'angle de la
  ville) : trois tribunes couvertes le long de la grande ligne droite, la tour de chronométrage sur la ligne
  d'arrivée, le portail en fer forgé au coin avant ; grillage vert tout autour (ville/grillage.gd), une rangée
  d'arbres au fond.
- **Les voitures d'essai** : les prototypes du joueur (modèles en développement) tournent sur l'anneau, plus vite
  dans les lignes droites ; à défaut, ses modèles les plus récents (deux voitures au plus).
  Touchées de près, elles disent ce qu'elles sont (« Prototype de la Ville en essais, sortie prévue en 1951 »).
- **Les imprévus** : de temps en temps, une voiture d'essai tombe en panne (le moteur tousse, elle se range au bord
  de la piste et fume, l'équipe s'en occupe, elle repart) ou part en tête-à-queue dans un virage (elle tourne sur
  elle-même dans l'herbe en soulevant de la poussière, puis reprend la piste). Plus la voiture est fiable, plus c'est
  rare : un prototype pas encore mis au point casse plus souvent (entre une demi-minute et deux minutes par voiture).
- **Les coups bas se voient en ville** (règles 0.9, rien de changé au moteur) : une usine sabotée ce trimestre ou le
  précédent brûle encore (flammes, fumée noire, ouvriers qui regardent) ; un concurrent qui a réussi à espionner le
  joueur a son homme en imperméable devant le grillage du circuit, qui photographie les prototypes (éclairs de
  flash). Touché de près, il dit qui l'envoie.
- **Le pilote** reçoit au circuit : toucher la tour, une tribune ou le portail ouvre sa fenêtre, et l'équipe a un
  bouton « → Circuit d'essai, en ville ».

Fichiers : ville/grillage.gd, jeu/incidents_circuit.gd, jeu/coups_ville.gd. Test : tests/test_interface_10a12.gd.
Captures : outils/vues_circuit.gd.

## Ce que la 0.10a11 ajoute : équipements de quartier, chantiers de villas, travaux de voirie

Les planches GPT de la ville vivante (prompts du 20 décembre au soir).

- **Équipements de quartier** : cinéma Art déco, kiosque à journaux, caserne de pompiers, école communale avec sa
  cour, garage indépendant, station-service. Redressés à l'angle de la ville (outils/batiments/equipements/
  redresser.py ; le kiosque, octogonal, seulement détouré) et posés à des angles d'îlots du centre restés libres,
  jamais voisins entre eux : cinéma et kiosque près de la mairie, caserne ensuite, école et garage du côté des
  quartiers d'habitation, station-service au bord du centre. La même carte les met toujours aux mêmes endroits.
- **Chantiers des villas et du grand hôtel** : les villas bourgeoises et balnéaires qui sortent de terre passent par
  trois étapes (fondations, murs et échafaudages, charpente), le grand hôtel aussi (béton, ossature, façades) ;
  chaque étape se cale sur le coin avant et la largeur des façades du dessin fini (ancrages de GPT).
- **Travaux de voirie** : autour de chaque nouvel îlot en chantier, la rue qu'on trace : rouleau compresseur,
  barrière, pavés, brasero, cabane de cantonnier ; ils s'en vont quand l'îlot est fini.

Captures : outils/vues_equipements.gd, outils/vues_chantiers_villas.gd.

## Ce que la 0.10a10 ajoute : porte-voitures, piquet de grève, personnalité de la marque

- **Porte-voitures** (modèle 3D de GPT, outils/vehicules3d/modeles/porte_voitures.glb, rendu en 16 directions à
  41 px/m pour alléger la planche) : les voitures neuves arrivent par camion dans les quartiers où le joueur a une
  concession, d'autant plus souvent que l'usine tourne ; la cabine est à la couleur de la marque, le chargement garde
  ses couleurs. On le touche : « Porte-voitures Minerva : des voitures neuves pour ses concessions ».
- **Piquet de grève** (planche GPT, outils/batiments/greve/decouper.py) : pendant une grève de l'usine du joueur (le
  trimestre de la grève et le suivant) et pendant les mouvements sociaux de la chronique, des grévistes se tiennent
  devant l'usine avec pancartes, drapeau, banderole et brasero (jeu/greve.gd).
- **Personnalité de la marque** (texte de GPT) : sept traits de 0 à 100 lus dans ce que la marque a fait
  (populaire, prestigieuse, sportive, innovante, robuste, familiale, sociale), et « la marque passe pour … et … »
  dans la fenêtre Concessions. Un portrait pour l'instant : le moteur n'en tient pas compte.

## Ce que la 0.10a9 ajoute : les flottes se voient en ville

Les contrats de flotte (« contrats institutionnels » de GPT) laissent leurs voitures en ville : chaque voiture livrée
par le joueur roule, se gare et passe sur les routes de campagne à la livrée de son client, dans ses quartiers, et y
reste après la fin du contrat. Toucher une de ces voitures dit ce qu'elle est (« Taxi de la ville — Minerva
Familiale, livrée en 1953 »).

| Client | Livrée | Quartiers |
|---|---|---|
| La commune | bleu de service | toute la ville |
| Les taxis de la ville | noir | centre, front de mer, quartier bourgeois |
| Une compagnie d'assurances | gris | centre, quartier bourgeois |
| Une coopérative agricole | vert olive | quartiers industriel et ouvrier |
| Une entreprise de la région | bordeaux | quartier industriel, centre |
| Un réseau de représentants de commerce | beige | toute la ville |

Les livraisons sont notées à chaque trimestre et gardées avec la partie ; le moteur n'est pas touché.

Test : tests/test_interface_10a9.gd.

## Ce que la 0.10a8 ajoute : le musée automobile, commun à toutes les parties

Première pièce de la « progression du joueur » proposée par GPT : ce qu'on garde d'une partie à l'autre, même après
une faillite. Chaque partie laisse sa marque au musée (user://profil.json, mis à jour à chaque sauvegarde automatique,
jamais effacé par une nouvelle partie) : sa couleur, sa période, son état (en cours, finie, faillite), sa valeur la
plus haute, ses voitures vendues, ses modèles (à sa couleur, du plus vendu au moins vendu) et ses unes mémorables
(lancements, rallyes, prise de la tête des ventes, brevets…). En tête, les records : la marque la mieux valorisée, le
plus de voitures vendues, la plus longue histoire, le modèle le plus vendu.

On y entre par l'écran titre, le menu ☰ et la vitrine des trophées du bureau du président (le circuit d'essai du
pilote s'ouvre depuis le musée). Le moteur n'en sait rien.

**Ce que l'histoire retient d'un modèle** (les « modèles mythiques » de GPT), tiré des chiffres de la partie et
affiché au catalogue et au musée : le succès de l'époque (la voiture la plus vendue de la ville, 1 500 au moins),
succès populaire (2 500 au moins), icône sportive (victoires de classe en rallye), référence de fiabilité (85 et
plus), longue carrière (six ans en vente), voiture de collection (coupé cher vendu à moins de 1 500 en deux ans),
échec commercial (en perte après deux ans).

Test : tests/test_interface_10a8.gd ; capture : outils/vues_musee.gd.

## Ce que la 0.10a7 ajoute : la fumée des usines

Les cheminées des usines (stades 2 et 3) fument à la mesure de ce que chaque usine a produit au dernier trimestre :
une usine pleine fume épais, une usine à moitié vide fume peu, une usine arrêtée ou en faillite ne fume plus, et la
grève éclaircit la fumée de l'usine du joueur. Suie sombre à la sortie du fût, qui pâlit et s'étale en montant ;
deux fois moins de bouffées en mode économie ; rien en vue d'ensemble (jeu/fumees.gd, capture outils/vues_fumees.gd).

## Ce que la 0.10a6 ajoute : le film de la ville

Le timelapse proposé par GPT (récompense de fin de partie) : « La ville au fil des ans » rejoue la croissance de la
ville depuis 1950, en une demi-minute au plus (0,7 seconde par trimestre, 8 secondes au moins). Les îlots sortent de
terre dans l'ordre où ils ont été bâtis, l'année s'affiche en grand, l'interface est masquée et le temps arrêté ;
« Revenir » (ou Échap) l'arrête, et tout revient : la ville d'aujourd'hui, l'interface, la vitesse du temps, et le
bilan quand la partie est finie. On le lance depuis le bilan de fin, la page de faillite et le menu ☰.

Le film rejoue la croissance (jeu/croissance.gd, date imposée) ; les concessions et l'usine restent dans leur état
d'aujourd'hui.

Test : tests/test_interface_10a6.gd ; captures : outils/vues_film.gd.

## Ce que la 0.10a5 ajoute : le registre des établissements, des fiches de sauvegarde plus complètes

- **Registre des établissements** (point 3 de la 0.10) : l'usine (capacité, occupation, agrandissement en cours),
  chaque concession et annexe (ventes et résultat du dernier trimestre, hall, atelier), et les adresses des
  interlocuteurs. Chaque ligne se montre sur la carte (« Voir en ville ») ou s'ouvre (« Entrer », « Gérer… »).
  On l'ouvre par la carte murale du bureau du président et par la fenêtre Concessions.
- **Fiches de sauvegarde** : le temps de jeu (« 2 h 14 de jeu »), gardé avec la partie ; « Dupliquer » un
  emplacement et « Copier dans un emplacement » une automatique (le premier emplacement libre), pour garder un état
  ou essayer une autre stratégie.

- **Les voitures qu'on touche** (texte de GPT sur la ville vivante) : toucher une voiture de marque dans la rue (vue
  assez rapprochée) affiche ce qu'elle est : « Minerva Familiale, sortie en 1950 (break) », et « plus au catalogue »
  pour les anciens modèles qui roulent encore.

Test : tests/test_interface_10a5.gd ; capture : outils/vues_registre.gd.

## Ce que la 0.10a4 ajoute : la crise financière mise en scène, et une vraie page de faillite

D'après le texte de GPT sur les sauvegardes et la faillite (docs/VISION.md). La règle ne change pas (faillite quand la
dette dépasse la ligne de crédit à quatre clôtures de suite ; une clôture sous le plafond remet le compteur à zéro) ;
le moteur n'est pas touché : tout passe par des ordres qui existaient déjà.

**La réunion de crise** (banquier, directeur d'usine, concessionnaire, ingénieur, publicitaire, avocat). Elle s'ouvre
dès le premier trimestre au-delà du plafond : bouton du rapport du trimestre, échéance en tête de la colonne et du
calendrier, et chez le banquier (aussi quand la dette approche du plafond).
- Le banquier chiffre la situation : dette, ligne de crédit, dépassement, trimestre du compteur ; la ligne et le
  découvert prévus au prochain bilan au rythme du dernier trimestre ; ce qu'il faut trouver pour passer sous le
  plafond.
- Les remèdes, chacun chiffré et décidé d'un clic (la réunion se rouvre à jour) : rembourser avec la trésorerie en
  gardant de quoi payer le trimestre ; revendre les places d'usine qui ne servent pas (30 % du neuf) ; fermer la
  concession qui perd le plus ; suspendre la recherche ; couper la réclame.
- Piège évité : une trésorerie positive ne protège pas d'une dette au-delà du plafond ; la réunion propose de
  rembourser.

**La faillite.** Une édition spéciale de L'Écho de l'Automobile : « MINERVA DÉPOSE LE BILAN », la durée et les voitures
vendues, le concurrent qui reprendrait l'usine, la photo du modèle le plus vendu. Le bilan d'une carrière (années,
voitures, modèle le plus vendu, modèles lancés, valeur la plus haute, brevets, cause). Puis : reprendre au trimestre
précédent (la dernière chance), un an plus tôt, au début de la partie, voir la ville, nouvelle partie. La sauvegarde
de fin ne remplace jamais ces automatiques.

**Sauvegardes de décennie.** La première automatique de chaque décennie est gardée (avant, celle de 1950 n'existait
jamais : la partie commence avant la première automatique).

Test : tests/test_interface_10a4.gd ; captures : outils/vues_crise.gd.

## Ce que la 0.10a3 ajoute : la ville comme interface (bâtiments des interlocuteurs, bureau du président)

D'après l'échange avec GPT sur Car Tycoon (docs/VISION.md, points 2 et 6 de la 0.10).

**Les bâtiments des interlocuteurs.** Les cinq bâtiments de la planche de GPT (agence de réclame, cabinet d'avocat,
agence de détective au-dessus d'un café, siège de L'Écho de l'Automobile, maison des syndicats) sont redressés à
l'angle de la ville (outils/batiments/interlocuteurs/redresser.py : chaque face ramenée à la pente de la ville, la
face de côté élargie pour donner de la profondeur) et posés à l'angle avant d'un îlot du centre, à la place d'un
café ou d'un immeuble d'angle. L'avocat est au plus près de la mairie, le journal et l'agence ensuite, le détective
au plus loin, les syndicats du côté du quartier ouvrier ; deux bâtiments ne sont jamais voisins, et la même carte
les met toujours aux mêmes endroits. La mairie (le maire) et les banques d'angle (le banquier) s'ouvrent aussi.

- Toucher un bâtiment ouvre la fenêtre de son interlocuteur : l'image du bâtiment, son portrait et ce qu'il dit de
  la situation, ses propositions en attente (acceptables tout de suite), et ce qu'on vient faire chez lui :
  campagnes de réclame ; brevets ; dossiers de Montclair et d'Adler et service de sécurité ; dernier numéro et
  essai comparatif ; personnel de l'usine ; terrains et concessions ; banque et échéances.
- Au survol (souris), le bâtiment s'éclaire et son nom s'affiche en bulle.
- La fenêtre Équipe dit où trouver chacun : « → Agence de réclame, en ville » centre la vue sur le bâtiment et le fait
  clignoter. Le pilote n'a pas encore de bâtiment en ville (l'image du circuit de GPT est une vignette vue de face,
  qui ne se pose pas sur la carte) : son circuit s'ouvre par l'Équipe et par la vitrine des trophées.
- Pendant la fondation, les bâtiments ne s'ouvrent pas (on choisit ses terrains).

**Le bureau du président.** On y entre en touchant sa marque, en haut à gauche. L'illustration de GPT avec ses douze
objets (zones de GPT) ; au survol, l'objet s'éclaire et son nom s'affiche dessous.

| Objet | Ouvre |
|---|---|
| Fenêtre sur l'usine | l'usine |
| Vitrine des trophées | le circuit d'essai du pilote (rallyes) |
| Carte de la ville | terrains et concessions |
| Dossiers | le bureau d'études (projets en cours) |
| Téléphone | l'équipe |
| Journal | L'Écho de l'Automobile |
| Grand livre | la banque |
| Calendrier | les échéances (offres, flottes, modèles à l'étude, modernisations, recherche, prêts), chacune avec sa fenêtre |
| Miniatures bleue et bordeaux | les dossiers de Montclair et d'Adler |
| Miniature verte | le catalogue |
| Cendrier | une remarque |

Test : tests/test_interface_10a3.gd ; captures : outils/vues_lieux.gd.

## Ce que la 0.10a2 ajoute : deux vraies lignes de carrosserie

Les dix modèles 3D de GPT (séries « moderne » et « élégance », Blender, livrés en GLB avec leurs sources) deviennent
les deux lignes du joueur. Les clefs du moteur ne changent pas (« a » et « b », donnees.json « lignes ») ; seuls le
nom affiché et la silhouette changent. Les parties en cours gardent leurs choix et prennent les nouvelles images.

| Ligne | Moteur | Silhouette |
|---|---|---|
| Ligne Moderne | « a » (ex-ronde) : utilité +4, confort +2, prestige −4 | citadine à toit ouvrant, berline à ailerons, break à galerie, coupé fastback, fourgon haut |
| Ligne Élégance | « b » (ex-basse) : utilité −4, prestige +5, Cx −7 %, main-d'œuvre +4 % | deux tons à pavillon ivoire : citadine, berline deux volumes, break à toit vitré, coupé à hardtop, fourgon à tôle ondulée |

- Les mêmes modèles du début à la fin : plateau tournant de la conception, boutons de ligne, rues et parkings
  (planches 16 directions à 82 px/m), vitrines des concessions, catalogue et photo de la une.
- Peinture : la caisse prend la couleur de la marque, le pavillon ivoire de l'Élégance reste ivoire (avec la teinte
  Ivoire, la voiture devient unie).
- Montclair et Adler gardent leurs voitures : les voitures du joueur se reconnaissent aussi à leur forme.
- Photo de la une : cadre mesuré sur chaque planche (outils/vehicules3d/cadres_presse.py), ailerons et pavillons
  compris ; la légende ne répète plus le nom de la marque.
- Outils : outils/vehicules3d/rendre_lignes.sh (rendu des vingt images), modèles dans outils/vehicules3d/modeles,
  générateur et manifeste de GPT dans outils/vehicules3d/gpt_moderne_elegance (les fichiers .blend restent hors du dépôt).

## Ce que la 0.10a1 ajoute : l'ergonomie (premier lot) et la presse

D'après les échanges avec GPT (docs/VISION.md) : rendre la manipulation aussi agréable que le résultat des calculs.

**L'Écho de l'Automobile.** Une une par trimestre (bouton « Journal » de la barre des bâtiments, et « Lire la une »
dans le bilan) : gros titre tiré des événements (faillite, scandale, rallye, prise de la tête des ventes, nouveau
modèle, concession ouverte, brevet, grève, crise historique, ventes qui s'envolent ou qui chutent, la ville qui sort
de terre…), photo de presse de la voiture concernée, brèves, réclame d'un concurrent, classement des ventes. Le même
genre de titre ne revient pas deux fois de suite. Les numéros sont gardés dans la sauvegarde et se feuillettent.

**La ville presque plein écran.** La colonne des conseils et des offres se replie en un bouton qui compte les offres
à décider (réglage gardé). « Contempler » masque toute l'interface ; Échap, « retour » ou le bouton discret la
ramènent. Le bouton Options devient « ☰ ».

**Gestionnaire de sauvegardes** (Options, et écran titre : « Toutes les sauvegardes… »). Trois emplacements libres,
chacun avec sa fiche (marque, date, valeur, trésorerie, classement, modèles, concessions, usine, difficulté, date
d'enregistrement) et une vignette de la ville ; remplacer, charger, supprimer, avec confirmation. Chaque partie a son
propre dossier : les quatre derniers trimestres et le début de chaque décennie (gardé pour toujours) ; une nouvelle
partie n'écrase jamais une autre. L'état final (faillite, fin) va à part. « Reprendre » prend la plus récente.

**La conception tourne.** La voiture du bureau d'études tourne sur elle-même (rendus 3D en 16 directions), et on
la fait pivoter du doigt ou à la souris.

**La fenêtre de l'usine.** Les chiffres du trimestre en grandes cases (capacité, demande prévue, utilisation, coût de
revient, stock), Lucien Carpentier et sa proposition du moment, acceptable d'un clic (agrandir quand la demande
dépasse l'usine, moderniser, repasser un modèle en automatique, céder des places quand l'usine tourne à moitié),
puis quatre grands boutons : Produire, Moderniser, Agrandir, Personnel.

## Ce que la 0.9a9 corrige et ajoute : l'audit de la 0.9a7, la vie de la ville, le mode économie

Toujours les règles 0.9g, complétées ; les scénarios de référence 0.9g ont été régénérés, les plus anciens sont
inchangés.

**Les quatre défauts de l'audit de la 0.9a7, confirmés puis corrigés** (test `test_audit_a7.gd`, d'après les
scripts de l'audit) :

- *Match de presse* : la rédaction note les deux voitures au prix du dernier trimestre terminé. Baisser son prix le
  temps de commander l'essai ne change plus rien (avant : 39 % de chances à 6 040 F, 95 % à 1 040 F).
- *Débauchage* : notre programme ne recule plus jamais. Déjà au-delà du plafond de 95 %, il garde son avancement, et
  le message dit ce qu'il gagne vraiment (avant : 495 000 → 475 000).
- *Fermer une concession* ferme d'abord son atelier, qui sort du bilan pour sa propre valeur : la valeur de
  l'entreprise ne dépend plus de l'ordre des clics (avant : 25 000 F d'écart).
- *Outillage* : une seule modernisation par trimestre, offre ou décision (avant : trois le même trimestre).
- *Valeur des terrains* (recommandation de l'audit) : chaque terrain de concession garde au bilan son propre prix,
  amorti comme le reste. Avant, fermer une concession retirait la moyenne de toutes : ouvrir un terrain bon marché
  puis fermer un terrain cher gonflait la valeur de l'entreprise (centre à 349 000 F, industriel à 106 000 F).
- La police Inter manquante de la chaîne de montage est remplacée par Source Sans 3, embarquée.

**Production par séries.** Sur la chaîne de l'écran Production, un modèle remplit la ligne plusieurs voitures de
suite, au prorata de sa part de la production, au lieu d'alterner voiture par voiture.

**Un peu de hasard dans le prix des terrains.** Chaque partie tire un écart de ±8 % par quartier et de ±12 % par
terrain autour du prix calculé (quartier, valeur, proximité de la mairie). La même partie garde les mêmes prix.

**Le calendrier de la ville** (saisons affichées) : carnaval en janvier (fanfare et parapluies), muguet en mai,
défilé aérien du 14 Juillet, braderie en août, sapin, Père Noël et guirlandes en décembre.

**Le train de la gare.** Un train à vapeur arrive, reste à quai, repart ; un autre entre en gare à son tour.

**Cinq nouveaux personnages** (portraits GPT ; celui du préfet est rangé pour le jeu complet) :

- *Victor Lenoir, détective privé* (règles 0.9) : présente les coups bas dans le dossier d'un concurrent, fait le
  point sur la sécurité et les informateurs, commente les coups subis ou découverts, prévient quand on devient la
  cible (constructeur le mieux valorisé sans service de sécurité).
- *Odette Marchal, publicitaire* (0.9g) : notoriété, budget et campagnes ; parle dans les Campagnes ; apporte l'offre
  du Salon de l'automobile.
- *Armand Bertin, chef du style* (0.9g) : lignes de la gamme, âge des dessins (restylage conseillé à trois ans) ;
  conseille dans la Conception.
- *Me Étienne Vandamme, avocat* (0.9) : brevets, enveloppe au maire en cours ; commente les scandales.
- *Pierre Lambert, pilote d'essai* (0.8) : apporte les rallyes et commente victoire ou abandon.

La fenêtre « Votre équipe et la ville » a trois groupes : l'équipe (salariés), « Vos conseils » (détective,
publicitaire, avocat, payés à l'affaire) et la ville.

**La ville grandit.** Dès 1951, des parcelles de campagne qui touchent les quartiers d'habitation deviennent des
îlots : un an de chantier (rue et trottoir neufs, terre retournée, palissade, grue à tour qui pivote, bâtiments qui
montent de mois en mois), puis l'îlot apparaît dans le style du quartier voisin (corons, pavillons, immeubles,
villas). Un chantier par an jusqu'en 1955, deux jusqu'en 1960, trois ensuite : une quinzaine d'îlots neufs sur la
démo, une soixantaine d'ici 1975. Le calendrier est tiré par partie ; les tracteurs ne labourent plus les champs
entamés. Pure affaire d'image pour l'instant : le moteur et les terrains de concession ne changent pas. Dessins :
planches de chantier GPT (`assets/chantier`) : quatre étapes pour les corons, trois pour les immeubles du centre
(alignées sur la maison ou l'immeuble qu'elles remplacent), quatre pour l'îlot de pavillons (même cadre que l'îlot
fini) ; grue à tour, baraque, bétonnière, briques, poutrelles, brouette et ouvriers sur les autres chantiers ; les
villas montent par le bas.

**La ville suit l'emploi.** Le rythme des îlots neufs n'est plus un calendrier fixe : un fond selon l'époque
(un demi-îlot par an jusqu'en 1955, un jusqu'en 1960, un et demi ensuite) plus un îlot pour 80 places d'usine
gagnées dans la ville (agrandissements commandés compris) ; une usine qui ferme ou vend de la capacité freine la
suite. Une quinzaine d'îlots neufs sur la démo avec une croissance industrielle ordinaire. Les débuts de chantier
sont gardés dans la sauvegarde ; une partie reprise d'avant garde le calendrier fixe.

**Chantiers des constructeurs.** Une concession qui ouvre (la vôtre ou celle d'un concurrent) est en travaux
jusqu'à la fin du trimestre : terrain en terre et palissade, bâtiment qui monte, baraque, bétonnière, briques et
ouvriers ; enseigne, drapeau et voiture en vitrine à l'achèvement. Une usine dont l'agrandissement est commandé a
sa grue, ses accessoires et les halles du stade suivant qui montent jusqu'à la livraison. Le moteur compte la
concession ouverte et la capacité livrée comme avant : c'est l'image qui suit.

**Faillite : le banquier compte les trimestres.** Dès que la dette dépasse la ligne de crédit, Paul Duhamel prévient
à chaque clôture (alerte, mise sous surveillance, dernier trimestre), avec le montant à faire rentrer et le nombre de
trimestres restants ; sa fiche dans « Votre équipe » le rappelle. La sauvegarde automatique ne remplace plus jamais
le dernier état jouable par une faillite ou une fin de partie : l'état final va dans un fichier à part.

**Voitures à l'échelle.** Voitures, camions et autobus sont réduits d'un tiers environ (×0,62) pour aller avec
la taille des maisons ; la distance de sécurité de la circulation suit (0,30 → 0,21 côté d'îlot).

**Mode économie** (Options) : un passant sur deux, environ moitié moins de voitures, pas de halo autour des
réverbères, pas de teinte de saison sur les arbres ni de neige sur les toits. Pour les tablettes modestes. Sur
tablette, si la ville tourne sous 28 images par seconde en moyenne pendant 20 secondes, le jeu le propose une fois.

## Ce que la 0.9a8 ajoute : concessions, lignes, campagnes, équipes, enveloppe, tracteurs

Règles 0.9g. Une partie reprise passe aux nouvelles règles ; rien n'est refait pour les trimestres déjà joués.

**Plusieurs concessions dans un même quartier** (règles 0.9g). Tout terrain à vendre peut recevoir une concession,
même dans un quartier où l'on en a déjà une. Une deuxième n'y attire pas plus de clients que la mieux placée des deux
(la portée la plus forte l'emporte, elle ne s'additionne pas) : elle agrandit le hall du quartier (2 places, 3 sur un
terrain en vue), porte vers les quartiers voisins, fait connaître la marque comme une concession, et coûte son terrain
et des frais fixes de concession. Elle se ferme seule depuis son panneau ; fermer la concession principale ferme aussi
celles du quartier. Les concurrents n'en ouvrent pas encore.

**Les deux lignes de carrosserie comptent** (règles 0.9g). Au dessin, la ligne n'est plus un simple habillage :

| Ligne | Utilité | Confort | Prestige | Cx | Main-d'œuvre |
|---|---|---|---|---|---|
| Ronde | +4 | +2 | −4 | — | — |
| Basse | −4 | — | +5 | −7 % | +4 % |

Pour l'acheteur, à prix égal, une berline basse vaut environ 400 F de plus dans les quartiers bourgeois et
touristique, et 200 F de moins dans les quartiers industriel et résidentiel ; pour un utilitaire, la ronde l'emporte
partout. Adler dessine en ligne basse, Montclair en ligne ronde. Les images des deux lignes restent provisoires en
attendant les dessins de GPT (une silhouette vraiment différente par ligne). Mesure (36 parties automatiques 1950–1960, mêmes graines) : valeur du joueur 4,85 M en règles 0.9f,
5,12 M en 0.9g ; concurrents 15,07 M puis 15,49 M. Un premier réglage (ronde à +5 d'utilité et −5 % de main-d'œuvre)
faisait de la ronde un gain gratuit (+25 % pour le joueur) : la ronde n'a plus d'avantage de coût, et les écarts ont
été réduits.

**Campagnes de publicité** (règles 0.9g), dans la fenêtre Concessions, de 1 à 4 trimestres, payées avec la publicité :

| Campagne | Coût par trimestre | Effet |
|---|---|---|
| Affiches en ville | 12 000 F | notoriété ; des affiches à vos couleurs dans les rues |
| Annonces dans *L'Écho de l'Automobile* | 20 000 F | un modèle attire davantage dans les quartiers bourgeois, touristique et le centre |
| Réclame à la radio (dès 1953) | 22 000 F | notoriété, et un peu d'attrait pour toutes vos voitures ; des affiches en ville |
| Portes ouvertes en concession | 15 000 F | toutes vos voitures attirent davantage dans un quartier ; fanions et chevalet devant la concession |
| Offre de lancement (un trimestre) | 25 000 F | un modèle attire partout |

Mesure (4 parties types, résultat cumulé sur un an, avec et sans) : affiches +4 400 F, annonces +3 100 F, portes
ouvertes −2 200 F, offre de lancement +13 000 F en moyenne, avec des parties gagnantes et d'autres perdantes : ce
sont des paris, pas des évidences. La radio est à peu près neutre sur trois trimestres (la mesure sur un an est
brouillée par d'autres décisions du joueur automatique).

**Équipes de recherche** (règles 0.9g), au bureau d'études, onglet Recherche : jusqu'à deux équipes en plus de la
première, 12 000 F de salaires par trimestre chacune (indexés), même sans programme. Chacune mène son programme avec
son budget ; deux équipes ne peuvent pas mener le même. Sur chaque carte de programme, « Équipe 2 » ou « Équipe 3 »
le confie à une équipe libre ; une équipe dont le programme aboutit est libérée.

**L'enveloppe au maire** (règles 0.9g), dans la fenêtre Concessions : 40 000 F, une fois par an au plus. Pendant
quatre trimestres, terrains de la commune moins chers de 20 % et loyers des concessions allégés de 25 %. Chaque
trimestre, 12 chances sur 100 que la presse l'apprenne : amende de 100 000 F, réputation −6, et la faveur s'arrête
(12 scandales sur 40 enveloppes dans le test). Elle ne paie vraiment que si l'on achète des terrains dans l'année.

**Les travaux des champs.** Six tracteurs font des allers-retours dans les champs autour de la ville, dans le sens
des cultures : labour au printemps et à l'automne (terre brune et sillons derrière eux), moisson l'été (chaume clair et
bottes de paille). L'hiver, ils restent à la ferme. Ils ne se voient que d'assez près.

## Ce que la 0.9a7 ajoute : le prix des terrains, les Options, la chaîne de montage

**Le prix des terrains suit le quartier** (règles 0.9f). Avant, il suivait la seule visibilité du terrain, si bien que
les terrains bourgeois étaient les moins chers de la ville et ceux du quartier industriel parmi les plus chers. Le prix
d'un terrain (concession comprise) vaut maintenant 180 000 F × le coefficient du quartier × la racine de sa visibilité
rapportée à 1,6 × un bonus de proximité de la mairie (jusqu'à +25 % à côté, nul à 8 îlots et plus).

| Quartier | Coefficient | Prix moyen avant | Prix moyen maintenant |
|---|---|---|---|
| Bourgeois | 1,35 | 146 000 F | 225 500 F |
| Centre-ville | 1,20 | 214 000 F | 275 000 F (323 000 F face à la mairie) |
| Touristique | 1,15 | 213 667 F | 224 667 F |
| Résidentiel | 0,95 | 151 000 F | 168 000 F |
| Ouvrier | 0,70 | 160 667 F | 122 667 F |
| Industriel | 0,60 | 192 667 F | 111 333 F |

- À la fondation, l'enveloppe couvre toujours une concession ordinaire (180 000 F) par quartier : un terrain plus
  cher se paie en supplément, et désormais un terrain moins cher **rend la différence** en trésorerie.
- Mesure (36 parties automatiques 1950–1960, mêmes graines) : valeur du joueur 4,84 M en règles 0.9e, 4,85 M en
  0.9f ; concurrents 14,95 M puis 15,07 M. Le changement ne déséquilibre pas la partie.

**Options.** Les boutons Sauver, Charger et Menu de la barre du haut laissent place à un seul bouton « Options »,
qui ouvre aussi par la touche Échap, ou par le bouton retour de la tablette quand aucune fenêtre n'est ouverte. On y
trouve : reprendre, sauvegarder (confirmé dans la fenêtre), charger sa sauvegarde (en deux temps, la partie en cours
serait perdue), le son, les saisons, le compteur d'images par seconde, le guide, le menu principal et quitter
(après une sauvegarde automatique). L'écran titre renvoie aux mêmes options pour le son et l'affichage.

**Le temps passe mois par mois.** Les boutons « Un an » et « Décision » laissent place à une pause et à trois
vitesses (un mois toutes les 8 s, 4 s ou 1,5 s) ; la date se lit au mois (« Mars 1953 »). Les comptes tombent à la fin
de chaque trimestre, comme avant : le moteur et l'équilibre ne changent pas. Le temps s'arrête de lui-même quand une
fenêtre est ouverte, et le journal du trimestre ne s'ouvre (et n'arrête le temps) que s'il y a quelque chose à faire :
une offre à étudier, un modèle lancé ou une recherche aboutie, des pertes, des clients perdus, une grève, la trésorerie
ou la fin de partie. Le reste s'annonce dans une bulle sans arrêter le temps. La barre d'espace met en pause et relance
à la vitesse d'avant ; « Trimestre suivant » termine le trimestre tout de suite. Avec le guide, le temps attend qu'on
le lance ; sans le guide, il part dès la fondation. Une partie rechargée repart en pause, au premier mois du trimestre.

**« Votre équipe et la ville ».** La fenêtre Équipe sépare ceux qui travaillent pour vous (directrice commerciale,
ingénieur, directeur d'usine, concessionnaire, délégué du personnel) de ceux de la ville (maire, banquier, journaliste).

**Compteur d'images par seconde** (Options) : en haut à droite, rafraîchi deux fois par seconde, en rouge sous 30.

**La chaîne de montage** (fenêtre Usine) devient une chaîne à postes : les voitures avancent d'un poste, s'arrêtent,
et l'on voit chaque opération se faire sur la voiture devant le poste — la presse frappe la tôle, le pavillon descend
et se soude sous les étincelles, la peinture recouvre la caisse d'arrière en avant, le palan descend le moteur puis les
roues sont montées, la finition pose vitres et chromes et essaie les phares, puis la voiture sort. Un ouvrier ou deux
par poste, qui travaillent au rythme de la chaîne ; la cadence suit l'usage de l'usine ; la production du trimestre est
écrite en haut à droite. En grève, les postes sont vides et les ouvriers attendent au bout de la chaîne, pancarte levée.

## Ce que la 0.9a6 ajoute : la chronique, un événement par année

Règles 0.9e. Chaque année de 1950 à 1960 a son événement : il se voit en ville, ou il pèse sur les comptes, ou les
deux. Il est annoncé dans les nouvelles du trimestre où il commence. Les effets valent pour les trois constructeurs.

| Année | Événement | En ville | Dans les comptes |
|---|---|---|---|
| 1950, été | Fête de la Reconstruction (inventée) | guirlandes tricolores en travers des rues du centre et de la promenade | — |
| 1951, hiver et printemps | Guerre de Corée | — | matières premières +3 % pendant deux trimestres |
| 1952, été | Meeting aérien (inventé) | des patrouilles de trois avions passent au-dessus du centre | — |
| 1953, été | Grèves d'août | un piquet et ses banderoles devant chaque usine en service | usines aux trois quarts ce trimestre |
| 1954, hiver | Hiver terrible | neige deux fois plus drue, couche épaisse sur les toits, mer prise au bord | 7 % d'acheteurs en moins ce trimestre |
| 1955, été → 1956, printemps | Drame en course | — | pas de rallye proposé ; la fiabilité pèse 25 % de plus chez l'acheteur |
| 1956, été | Troisième semaine de congés payés | plage bondée, cet été-là et tous les suivants | 4 % d'acheteurs en plus ce trimestre |
| 1957, hiver et printemps | Essence rationnée (Suez, déjà dans le moteur) | six voitures sur dix quittent les rues | (essence +25 %, comme avant) |
| 1958 | Ralentissement (déjà dans le moteur) | — | 10 % d'acheteurs en moins toute l'année |
| 1959 | Marché commun | — | 3 % d'acheteurs en moins toute l'année (premières importées) |
| 1960, été | Grande course cycliste (inventée) | fanions, spectateurs le long de la promenade, le peloton qui passe | — |

- Trois événements sont inventés pour la ville (1950, 1952, 1960) ; les autres viennent de l'histoire de ces années.
- **Mesure** (36 parties automatiques 1950–1960, mêmes graines) : valeur du joueur 5,00 M en règles 0.9d, 4,84 M
  en 0.9e ; concurrents 14,76 M puis 14,95 M à deux. Le joueur automatique y perd 3 %, les
  concurrents y gagnent 1 %. Avec l'acier à +5 % sur trois trimestres, essayé d'abord, il perdait 8 % (4,60 M) et les
  concurrents gagnaient 4 % (15,30 M) : un surcoût en 1951, quand l'entreprise est encore fragile, se paie dix ans.
  D'où le réglage retenu ; sans aucun effet sur l'acier, la mesure donne 4,88 M et 14,95 M.
- Les décors ne se voient que d'assez près, comme les passants. Rien n'a été vu sur tablette.
- Une partie commencée avant la 0.9a6 passe aux règles 0.9e à la reprise : les événements des années à venir s'y
  produiront, rien n'est refait pour les années déjà jouées.

## Ce que la 0.9a5 ajoute : les saisons

Un trimestre, une saison ; rien ne change dans les règles ni dans les comptes.

| Trimestre | Saison | Lumière | Météo | Réverbères |
|---|---|---|---|---|
| T1 (janvier–mars) | Hiver | froide, un peu sombre | neige, qui tient au sol et sur les toits ; feuillages ternes | allumés |
| T2 (avril–juin) | Printemps | normale | feuillages vert tendre, un arbre sur sept en fleurs | éteints |
| T3 (juillet–septembre) | Été | plus vive, plus chaude | la plage : serviettes, parasols, nageurs | éteints |
| T4 (octobre–décembre) | Automne | grise | pluie, flaques, parapluies ; feuillages jaunes, orange et rouille | allumés |

- La saison est écrite sous la date (« Été · trimestre 3 sur 44 »). Le passage d'une saison à l'autre se fait en fondu.
- Les réverbères allumés ont une lueur à la lanterne et une flaque de lumière au pied ; un immeuble placé devant les
  cache. Comme le reste du mobilier, ils ne se voient qu'assez près.
- **Réglage** : case « Saisons sur la ville » à l'écran titre (Menu), à décocher si la tablette peine.
- **Transitions** (0.9a5c, allongées) : tout change en fondu au passage du trimestre, mais pas d'un seul bloc. La
  lumière et la météo en cinq secondes ; la neige, les flaques et la plage en sept ; les feuillages en seize,
  **arbre après arbre** (chaque arbre a son rang, et sa teinte dans la palette de la saison) ; les réverbères
  s'allument et les parapluies s'ouvrent **l'un après l'autre**, en cinq secondes. Un trimestre reste une saison
  entière : pas de mi-saison.
- **La mer bouge** (0.9a5c) : des vagues avancent vers la plage, blanchissent et meurent sur la rive, l'écume va et
  vient sur le sable mouillé, de petites crêtes paraissent au large. La mer est plus forte en automne et en hiver.
- **Au large et dans le ciel** : un chalutier longe la côte toute l'année, deux voiliers à la belle saison ; par beau
  temps (printemps, été), un petit avion de tourisme traverse le ciel de temps en temps, son ombre sur la ville.
  Dessinés en vecteurs : plus simples que les dessins de la ville.
- **La neige tient** : le sol blanchit (moins sur la chaussée, pas sur la mer), et une couche blanche suit le haut
  de chaque toit, de chaque arbre et du mobilier. Elle arrive et fond en deux secondes et demie au changement de
  trimestre. **Les flaques** d'automne sont posées le long des caniveaux, les mêmes d'une année à l'autre.
- Limites : la neige des toits suit la silhouette du dessin (une bande en haut), pas la pente réelle du toit ; pas
  d'arbres nus en hiver (il faudrait d'autres dessins) ; la météo est la même à chaque automne et à chaque hiver.
  Rien n'a été vu sur tablette : les lueurs des réverbères (800 dessins ajoutés à la lumière) et la neige des toits
  (un calcul de plus par dessin, en hiver) sont les deux points à surveiller pour la fluidité.

## Ce que la 0.9a4b ajoute : pour le test sur tablette

- **Sauvegarde automatique** à chaque trimestre joué, et quand l'appli passe en arrière-plan ou que la tablette
  demande « retour » (fichier à part : « Sauver » et « Charger » gardent la sauvegarde du joueur). À l'écran titre,
  « Reprendre la partie sauvegardée » reprend la plus récente des deux. Avant, quitter l'appli sans avoir touché
  « Sauver » perdait la partie.
- **Le bouton « retour » d'Android ne quitte plus le jeu** : il ferme la fenêtre ouverte, puis revient à la ville.
- Rien d'autre ne change : mêmes règles 0.9d, mêmes vingt et un scénarios.
- **À savoir** : chaque APK construit par GitHub est signé avec une clé de test neuve. Android refuse donc de
  l'installer par-dessus une version précédente : il faut désinstaller l'ancienne d'abord (ce qui efface sa sauvegarde).

## Ce que la 0.9a4 ajoute : offres variées, concurrents à égalité, guide prolongé

**Nouvelles règles « 0.9d »** : parties neuves et reprises. Les dix-neuf scénarios de référence antérieurs sont
identiques ; deux scénarios 0.9d s'y ajoutent (`trio_variete_1950_1960`, `ia_trio_variete_1950_1975`), soit vingt et un.

- **Deux familles d'offres nouvelles.** Au printemps ou à l'été, la directrice commerciale propose un **grand stand au
  Salon de l'automobile** (60 000 F en 1950) : notoriété +4 points tout de suite (+6 avec un modèle de moins d'un an),
  qui revient ensuite vers son niveau habituel ; la carte chiffre la marge gagnée tant que l'effet dure. En fin
  d'année, l'ingénieur en chef propose un **rallye** (45 000 F) pour la voiture la plus performante : victoire de
  classe (notoriété +5, réputation +4), arrivée sans victoire (notoriété +1,5) ou abandon sur panne (réputation −3),
  avec les chances sur la carte — performances contre le plateau, fiabilité contre la panne.
- **Les offres tournent** : une famille déjà proposée attend deux puis trois fois plus longtemps, et celles qu'on a le
  moins vues passent d'abord.
- **Concurrents à égalité** : ils modernisent leur outillage au plein tarif quand il se rembourse, demandent un essai
  de presse quand ils sont favoris, répondent au Salon et au rallye ; le mieux valorisé engage un service de sécurité.
- **Le guide revient après la première année**, une fois pour chaque nouveauté et seulement quand la partie y arrive :
  les coups bas (1952), un hall trop petit pour la gamme, un atelier qui se paierait, le service de sécurité quand on
  prend la tête. Chaque leçon a son bouton qui ouvre la bonne fenêtre ; « Ne plus rien m'expliquer » les arrête.
- Compte de résultat : ligne « Salon et compétition ».

### Mesure (parties automatiques, `tests/diag_variete.gd`)

Dix-huit parties jusqu'en 1960 ; le joueur automatique répond aux offres et prend les mêmes décisions qu'un concurrent.

| | Règles 0.9c | Règles 0.9d |
|---|---|---|
| Offres faites au joueur par partie | 10,1 | 10,0 |
| Familles différentes vues dans une partie | 5,2 | 7,1 |
| La famille la plus fréquente revient | 3,3 fois | 2,2 fois |
| Valeur du joueur automatique | 5,29 M€ | 5,04 M€ |
| Valeur des deux concurrents ensemble | 13,91 M€ | 14,74 M€ |

- **Les concurrents gagnent environ 6 %** avec l'outillage et les essais de presse ; la partie est un peu plus dure.
- **Salon, rallye, rotation et sécurité sont neutres pour l'équilibre** : sans les décisions permanentes, 5,30 et
  13,91 M€, comme en 0.9c. Les concurrents prennent le stand 48 fois sur 51, le rallye une fois sur deux.
- **Le savoir-faire au double tarif est écarté pour les concurrents** : avec lui, ils tombaient à 12,1 M€ à deux.
  Pour le joueur, la décision existe toujours, et la mesure dit qu'elle se paie cher.
- Limites : le Salon et le rallye n'ont pas été mesurés du côté du joueur (accepter ou non) ; aucune partie jouée à
  la main.

## Ce que la 0.9a3 ajoute : ateliers et après-vente

Troisième volet de la 0.9. **Nouvelles règles « 0.9c »** : parties neuves et reprises. Les dix-sept scénarios de
référence (règles 0.6 à 0.9b) sont identiques ; deux scénarios 0.9c s'y ajoutent (`trio_atelier_1950_1960`,
`ia_trio_atelier_1950_1975`), soit dix-neuf.

- **Le parc** : chaque marque tient le compte de ses voitures en circulation, quartier par quartier. Chaque trimestre,
  3 % quittent la route, les ventes du trimestre s'ajoutent.
- **L'atelier** d'une concession (fenêtre « Gérer la concession ») : 50 000 F à l'ouverture (1950), 5 000 F par
  trimestre de loyer et de mécaniciens. Les voitures de la marque qui roulent dans les quartiers que sert la concession
  y viennent à l'entretien : 14 F de recette par visite à tarif normal (1950, indexé), dont 60 % de pièces et de
  main-d'œuvre.
- **Il attire aussi des acheteurs** : une marque qu'on peut faire réparer près de chez soi se vend un peu mieux dans
  ces quartiers.
- **Trois tarifs** : modéré (80 % du parc revient, visite à 85 %, attrait × 1,5), normal (65 %), élevé (40 %, visite à
  130 %, attrait × 0,5).
- **Tout est chiffré** avant d'ouvrir : résultat de l'atelier aujourd'hui, dans deux ans au rythme des ventes, et les
  acheteurs attirés ; puis bilan de chaque trimestre et chaque tarif chiffré. Fermer un atelier fait perdre sa valeur
  comptable restante.
- **Les concurrents** ouvrent au plus un atelier par an, quand il se rembourse en deux ans à terme, et règlent leur
  tarif chaque année. Sur la carte, une **clé** à côté de la pastille d'une concession signale son atelier.
- Compte de résultat : une ligne « Ateliers ». Le concessionnaire signale un parc important sans atelier.

### Mesure (parties automatiques, `tests/diag_atelier.gd`)

Dix-huit parties jusqu'en 1960 (neuf jusqu'en 1970), joueur automatique du banc, qui n'ouvre aucun atelier de
lui-même ; par-dessus, la politique étudiée. Valeur d'entreprise en fin de partie.

| Comparaison | Jusqu'en 1960 | Jusqu'en 1970 |
|---|---|---|
| Règles 0.9b → 0.9c, joueur sans atelier | joueur 5,20 → 5,13 M€ ; concurrents 13,68 → 14,07 M€ | joueur 20,70 → 20,16 M€ ; concurrents 19,33 → 21,82 M€ |
| Ateliers comme les concurrents (quand ils se paient) | +165 k€ ; 14 parties meilleures, 3 moins bonnes, 1 égale ; 1,6 atelier | +3,1 M€ ; 9 meilleures sur 9 ; 5 ateliers |
| Un atelier partout dès 1952 | −70 k€ ; 10 meilleures, 8 moins bonnes ; 5,1 ateliers, −246 k€ de résultat d'atelier cumulé | non mesuré |

- **Sur la démo (1950–1960), l'atelier est un placement de moyen terme** : ouvert là où le parc le fait vivre, il
  rapporte un peu ; ouvert partout trop tôt, il perd de l'argent. La décision est d'abord une question de moment.
- **Sur vingt ans, c'est une rente** : jusqu'en 1970, les ateliers rapportent 15 % de valeur en plus, et la marque
  qui n'en ouvre pas perd du terrain face aux concurrents qui en ont. À revoir quand la partie complète dépassera 1960.
- Premier réglage (attrait 0,08, entretien 20 F) : +674 k€ et 18 parties gagnées sur 18 dès 1960, +5,5 M€ jusqu'en
  1970 et +6 M€ pour les concurrents : beaucoup trop fort, d'où les valeurs actuelles.
- Limites : écarts bruités, aucune partie jouée à la main ; la politique « fiche » (suivre la fiche de la fenêtre) n'a
  été mesurée qu'avec le premier réglage.

## Ce que la 0.9a2 ajoute : les concessions une par une

Deuxième volet de la 0.9 (reste l'après-vente). **Nouvelles règles « 0.9b »** : les parties neuves s'y jouent, les
sauvegardes antérieures y passent à la reprise. Les quinze scénarios de référence (règles 0.6 à 0.9) sont
identiques ; deux scénarios 0.9b s'y ajoutent (`trio_reseau_1950_1960`, `ia_trio_reseau_1950_1975`), soit dix-sept.

- **Chaque quartier achète à la concession la plus proche** (celle dont le terrain y porte le mieux). Le bilan d'une
  concession devient exact : ventes par modèle, recette, marge, loyer et personnel, résultat.
- **Le hall** n'expose que deux modèles, trois sur un terrain en vue. Les autres s'y vendent **sur catalogue** : leur
  attrait est multiplié par 0,45 auprès des acheteurs de cette concession. Par défaut le hall est tenu
  automatiquement (ce que ses acheteurs demandent le plus) ; on peut choisir à la main.
- **Agrandir le hall** : une place de plus pour 60 000, 110 000 puis 180 000 F (1950), jusqu'à cinq places.
- **Remise locale** : 3, 5, 8 ou 10 % sur tous les modèles, pour les acheteurs de la concession. La recette baisse
  d'autant ; pour l'acheteur, elle ne pèse que 60 % d'une baisse de prix affichée équivalente.
- **Tout est chiffré avant d'être décidé** : la fenêtre « Gérer la concession » (depuis la fenêtre Concessions ou la
  fiche de la concession dans la ville) donne, pour chaque taux de remise et pour la place de plus, les ventes et la
  marge prévues du trimestre, et compare un hall tenu à la main au hall automatique.
- **Les concurrents** tiennent leurs halls en automatique, agrandissent quand le gain prévu sur huit trimestres couvre
  le prix, et règlent une fois par an la remise de chaque concession au taux que la prévision dit le plus rentable.
- Le catalogue dit où chaque voiture est exposée ; le concessionnaire signale un hall trop petit pour la gamme.

### Mesure (parties automatiques, `tests/diag_reseau.gd`)

Dix-huit parties (trois stratégies, six graines), joueur automatique du banc, 1950–1960, valeur d'entreprise fin 1960.

| Comparaison | Résultat |
|---|---|
| Règles 0.9 → 0.9b, joueur sans remise | joueur 5,00 → 5,10 M€ ; les deux concurrents ensemble 13,90 → 13,65 M€ |
| Places ajoutées par le joueur automatique (même règle que les concurrents) | 1,9 par partie |
| Remise réglée chaque année au taux de la fiche | +375 k€ en moyenne ; 10 parties meilleures, 7 moins bonnes, 1 égale ; aucune remise dans 91 % des cas |
| Hall choisi chaque année d'après la prévision, au lieu du hall automatique | +17 k€ ; 6 meilleures, 5 moins bonnes, 7 égales |

- **La remise est un réglage d'appoint.** La fiche la déconseille neuf fois sur dix ; là où elle la conseille, le gain
  moyen est positif mais le bilan des parties est partagé. Avant réglage (remise aussi visible qu'un prix affiché, et
  les concurrents n'en usant pas), suivre la fiche rapportait +1,39 M€ et gagnait 17 parties sur 18 : c'était une
  manœuvre obligée, d'où le coefficient 0,6 et les remises des concurrents.
- **Choisir soi-même les modèles exposés ne rapporte presque rien de plus que le hall automatique.** Le hall compte
  par sa taille (agrandir ou non, la fenêtre dit le délai de retour), très peu par ce qu'on y met.
- **L'équilibre général ne bouge pas** : l'écart entre 0.9 et 0.9b est dans le bruit du banc.
- Limites : le joueur automatique agrandit ses halls comme un concurrent ; l'effet d'un joueur qui n'agrandirait jamais
  n'est pas mesuré. Les écarts de valeur sont bruités (voir la mesure des coups bas). Rien n'a été joué à la main.

## Ce que la 0.9a1 ajoute : les coups bas

Premier volet de la 0.9 (viendront ensuite les concessions gérées une par une, puis l'après-vente). **Nouvelles
règles « 0.9 »** : les parties neuves s'y jouent, les sauvegardes 0.8 y passent à la reprise. Les treize scénarios
de référence (règles 0.6, 0.7, 0.8) sont identiques ; deux scénarios 0.9 s'y ajoutent (`trio_coups_1950_1960`,
`ia_trio_coups_1950_1975`), soit quinze.

Depuis la fenêtre Concessions, ou en touchant l'usine d'un concurrent : **« Ouvrir son dossier »**. Le dossier donne
ce qu'on sait de lui (valeur, usine, gamme, recherche, projets si un espion les a vus) et trois coups, un seul par
trimestre, le même contre la même cible une fois par an au plus. Coûts indexés sur les salaires.

| Coup | Prix (1950) | Réussite | Réussi | Découvert |
|---|---|---|---|---|
| Espionnage industriel | 50 000 F | 70 % | projets de modèles du concurrent connus un an (dossier et catalogue) ; 35 % du coût d'une technologie qu'il maîtrise ou cherche, copiés — notre programme en cours d'abord, s'il le connaît | 20 % : amende de deux fois le prix, réputation −3 |
| Débauchage d'un ingénieur | 100 000 F | 60 % | son programme de recherche recule de 30 % de son coût, le nôtre avance de 25 % | jamais (rien d'illégal) ; refusé, il reste 30 % de la prime |
| Sabotage de l'usine | 80 000 F | 60 % | son usine perd la moitié de sa capacité ce trimestre et paie la remise en état (1 500 F par place arrêtée) | 30 % : 150 000 F d'amende, réputation −4 |

- **Le dossier chiffre le coup avant de payer** : la recherche à gagner, le retard infligé, et pour le sabotage le nombre
  de voitures que le concurrent perdrait vraiment — une usine qui ne tourne pas à plein rattrape sans rien perdre, et
  le dossier le dit en rouge.
- **Service de sécurité** (fenêtre Concessions, 6 000 F par trimestre) : les coups contre vous n'ont plus que 40 % de
  leurs chances et sont découverts deux fois plus souvent.
- **Les concurrents en usent aussi** : à partir de 1952, chacun a 6 % de chance par trimestre de tenter un coup, six
  fois sur dix contre le constructeur le mieux valorisé, sinon contre un autre. Ils ne paient jamais un coup qui ne
  rapporterait rien. Vous apprenez un débauchage ou un sabotage réussi ; un espionnage resté secret ne se voit pas.
  Ils n'engagent pas de service de sécurité.
- L'issue est tirée d'après la partie, le trimestre, l'auteur et la cible : recharger ne la change pas.
- La dépense (prix, amende, sécurité) est au compte de résultat : « Affaires réservées ».
- **Outillage au plein tarif : 150 % du devis en règles 0.9** (125 % en 0.8), l'avantage mesuré en 0.8a15 étant trop net.

### Mesure (parties automatiques, `tests/diag_coups.gd`)

Dix-huit parties (trois stratégies, six graines), joueur automatique du banc, 1950–1960. Compte direct par coup tenté
(réussi ou non), coup « visé » : tenté seulement là où le dossier annonce un gain.

| Coup visé | Coups par partie | Dépensé par coup (prix, frais, amendes) | Obtenu par coup |
|---|---|---|---|
| Espionnage (la cible connaît notre programme en cours) | 7,4 | 79 k€ | 130 k€ de recherche copiée |
| Débauchage (deux programmes en cours) | 10,4 | 79 k€ | 81 k€ de recherche gagnée, 89 k€ de retard chez lui |
| Sabotage (usine qui tourne à plein) | 12,7 | 127 k€ | chez lui : 164 k€ de réparations et 65 voitures perdues |

- **En valeur d'entreprise fin 1960, aucune de ces politiques ne paie** : −0,56 M€ (espionnage), −0,59 M€ (débauchage),
  −2,1 M€ (sabotage) par rapport à la même partie sans coup. Le joueur automatique tente un coup dès qu'il est
  possible, sept à treize fois en dix ans ; la recherche gagnée n'est pas de l'argent dans ses mains (il ne réduit pas
  son budget), les amendes et la réputation perdue en sont. Un coup est un outil pour un moment précis, pas une rente.
- **Le sabotage coûte à son auteur à peu près ce qu'il coûte à la victime.** C'est une arme pour départager une course
  en tête, jamais un placement. Avant correction, il ne coûtait presque rien à la victime (elle rattrapait sa
  production sur son stock) : d'où la remise en état à sa charge.
- **Service de sécurité** : −34 k€ en dix ans (9 parties meilleures, 9 moins bonnes), pour 1,2 coup tenté contre le
  joueur par partie. Une assurance à peu près à son prix pour un constructeur qui n'est pas en tête ; elle vaut
  davantage en tête, où les coups se concentrent.
- **Règles 0.9 contre 0.8, sans rien faire** : 5,00 M€ en moyenne contre 5,61. L'écart tient à deux parties sur dix-huit
  où le joueur automatique s'effondre (relevé partie par partie avec un réglage intermédiaire) ; les autres bougent de
  ±0,3 M€. Les coups entre concurrents rendent les parties plus heurtées ; à surveiller en jeu réel.
- **Outillage à 150 %** (`diag_decisions.gd regles=0.9`) : en suivant la fiche, 2,3 modernisations par partie au lieu de
  4,2, et 7 parties meilleures, 5 moins bonnes, 6 égales (13, 4, 1 à 125 %). L'écart moyen reste positif (+0,8 M€) mais
  il est porté par quelques parties : non concluant sur dix-huit.
- Limites : les chiffres d'espionnage et de débauchage datent d'avant les deux derniers réglages (cible des
  concurrents, remise en état), qui ne changent pas leur compte par coup. Le joueur automatique lance aussi, comme
  un concurrent, ses propres coups au hasard : les écarts de valeur sont donc bruités. Rien n'a été joué à la main.

## Ce que la 0.8a15 change : décisions permanentes et première année guidée

**Règles** : trois commandes nouvelles pour le joueur (`decide`), tarifs dans `donnees.json` (`offres.permanent`).
Les treize scénarios de référence restent identiques : les concurrents n'utilisent pas ces décisions, et aucun
scénario ne les joue.

### Décisions permanentes

Ce que trois personnages proposent parfois se décide aussi à tout moment, depuis les fenêtres, au plein tarif.
Mêmes effets, mêmes contrôles et même confirmation que l'occasion ; quand une occasion est en attente, la fenêtre
la rappelle (« Occasion »), puisqu'elle est moins chère.

| Décision | Où | Plein tarif | L'occasion du personnage |
|---|---|---|---|
| Moderniser l'outillage (ou l'étendre aux places ajoutées) | Usine | 125 % du devis : 1 500 F par place, indexé sur les salaires | devis du directeur d'usine, quand l'usine tourne à 85 % deux trimestres de suite |
| Acheter un savoir-faire | Bureau d'études, Recherche | 200 % de ce qui reste à financer ; toute technologie accessible et sans brevet, à partir de 1952 | 150 %, sur le seul programme en cours |
| Faire essayer une voiture par la presse | Catalogue | 20 000 F (indexé), une fois par an au plus | gratuit, quand la journaliste invite |

La carte de l'usine donne la baisse réelle, les places couvertes, le chantier, le délai de remboursement et les
trimestres qui restent ; elle dit quand il est trop tard pour s'y retrouver.

### Première année guidée

Une case à la fondation (retenue d'une partie à l'autre). Pendant 1950, un bandeau sous la barre du haut donne
l'étape en cours : quatorze étapes — la ville, vos concessions, l'usine, la recherche, la publicité, le premier
trimestre, le catalogue, la banque, les terrains, une deuxième voiture, les occasions et les décisions, les boutons
« Un an » et « Décision ». Chaque étape propose d'y aller et se valide quand c'est fait ; on peut en passer une ou
arrêter le guide ; ignoré, il se retire de lui-même au T3 1951. Rien n'est bloqué. L'étape en cours est sauvegardée.

### Mesure (parties automatiques, `tests/diag_decisions.gd`)

Dix-huit parties (six graines, trois profils de joueur automatique), valeur de l'entreprise fin 1960 comparée à la
même partie sans décision permanente (5,61 M€ en moyenne). Les offres des personnages sont laissées à la logique des IA.

| Politique | Écart moyen | Mieux / pire / égal | Décisions par partie |
|---|---|---|---|
| outillage dès 1952, sans regarder la carte | −120 k€ | 11 / 4 / 3 | 0,8 |
| outillage quand la carte annonce un remboursement en moins de la moitié du temps restant | **+621 k€** | 13 / 4 / 1 | 4,2 |
| outillage dès qu'on peut le payer | +144 k€ | 10 / 8 / 0 | 8,3 |
| acheter chaque savoir-faire dès qu'on a 500 k€ de marge | +159 k€ | 13 / 5 / 0 | 4,6 |
| essai de presse quand on est favori | +275 k€ | 8 / 6 / 4 | 4,6 |
| essai de presse chaque année, quel que soit le pronostic | −60 k€ | 9 / 9 / 0 | 9,0 |

Lecture : lire la carte paie, décider à l'aveugle non — c'est le but. Mais **l'outillage suivi à la carte vaut
environ 11 % de valeur en plus**, et les concurrents n'ont pas ces décisions : c'est un avantage net pour un joueur
attentif. Deux réglages possibles si c'est trop : relever le plein tarif (150 % au lieu de 125 %), ou donner les
décisions permanentes aux IA (les trois scénarios de référence 0.8 seraient alors à régénérer). Dix-huit parties
seulement : les écarts de moins de 200 k€ ne sont pas sûrs.

## Ce que la 0.8a14 change : la ville vivante

Aucune règle ne change (treize scénarios de référence identiques) ; tout est affichage.

- **Mobilier urbain** (`jeu/mobilier.gd`, dessins `outils/mobilier/generer.py`) : 412 réverbères (un par pâté de
  maisons et par trottoir, en quinconce ; d'autres le long de la digue), 30 bancs (place du marché, squares, jardins,
  parvis, front de mer tournés vers le large), 17 boîtes aux lettres bleues (elles ne deviennent jaunes qu'en 1962),
  7 colonnes d'affichage au centre et au bord de mer, 9 bornes-fontaines au quartier ouvrier et dans les squares.
  Posé d'après la carte, sans hasard : la ville est la même à chaque partie. Masqué en vue d'ensemble (zoom < 0,2),
  comme les piétons.
- **Circulation plus dense et sans bouchons** :
  - chaque voiture ne se compare plus qu'aux voitures des cases voisines (avant : toutes contre toutes) ;
  - plafonds relevés : 50 voitures au centre, 36 par quartier, au plus 0,75 voiture par rue (le petit quartier
    bourgeois n'en reçoit donc que 20), contre 24 et 18 ;
  - une voiture **ne s'engage plus dans un carrefour dont la sortie est prise** : c'est ce qui formait des
    embouteillages qui ne se défaisaient jamais (la mesure en a trouvé aussi avec les anciens plafonds) ;
  - dernier recours : une voiture immobile depuis douze secondes se range et s'efface.
- **Cimetière** : le dessin fourni (îlot entier) est détouré, redressé à la projection du jeu
  (`outils/batiments/cimetiere/decoupe.py`) et posé à la lisière de la ville, sur le champ le plus proche du centre.

Mesures (`tests/diag_circulation.gd`, même partie, T1 1956, douze minutes de circulation simulée, machine de
développement) :

| | voitures en ville | à l'arrêt | pas de circulation |
|---|---|---|---|
| 0.8a13 | 138 | 9 à 19 % selon le quartier, bouchons durables | 5,6 ms |
| 0.8a14 | 236 | 2 à 3 % (les priorités aux carrefours) | 2,7 ms |

Six à huit voitures retirées par le dernier recours en douze minutes. Le temps par image sur tablette n'a pas été
mesuré : ces chiffres viennent d'un ordinateur, sans carte graphique.

## Ce que la 0.8a13 change

Première des trois livraisons de l'interface « la ville d'abord », plus les corrections de l'audit de l'APK 0.8a12
par GPT. **Aucune règle ne change** : les treize scénarios de référence sont identiques.

### Interface

- **La ville en plein écran**, toujours visible. Plus de colonne de navigation : une **barre des bâtiments** en bas
  (Ville, Usine, Bureau d'études, Concessions, Catalogue, Banque, Équipe). À gauche, flottants, les offres à décider
  et ce que dit l'équipe ; en bas à gauche, les dernières nouvelles ; en bas à droite, les trois marques.
- **Chaque bâtiment s'ouvre en fenêtre** par-dessus la ville, avec son titre, ses onglets et « Retour à la ville »
  (toucher la ville autour de la fenêtre la referme aussi). Une fenêtre rouvre sur son dernier onglet.
- **Usine** : en haut, **la chaîne animée**, en coupe — tôles, emboutissage, soudure, peinture, pose du moteur,
  finition. Les modèles s'y suivent au prorata de ce que l'usine fabrique, à la couleur de la marque, à la cadence
  du dernier trimestre ; une grève ou un chantier d'outillage s'y lit. Dessous : capacité, agrandissement,
  fabrication par modèle (comme avant).
- **Bureau d'études** : deux onglets. « Dessiner une voiture » (l'ancienne Conception) et « Recherche », rangée en
  trois **sous-catégories** : Conception (ce qui améliore les prochaines voitures), Fabrication (l'usine, toute la
  gamme), Équipements (les options).
- **Concessions** : la marque (notoriété, réputation, image), le budget de publicité, la liste des concessions avec
  ventes et marge estimée, les quartiers sans concession (« Chercher un terrain » ramène à la ville), les concurrents.
- **Dans la ville**, la fiche d'un quartier, d'un terrain, d'une concession ou d'une usine flotte à droite et se
  referme ; toucher son usine propose d'y entrer ou de monter au bureau d'études.
- **Couleur et emblème à la fondation** : huit teintes d'époque (vert anglais, rouge vermillon, ivoire, noir, gris
  perle, jaune ocre, vert canard, brun tabac ; ni le bleu de Montclair ni le prune d'Adler) et huit emblèmes
  (chouette, écu, laurier, engrenage, soleil levant, tour, ancre, rose des vents). La couleur est celle des
  voitures, des concessions, des drapeaux de l'usine, des points sur la carte et des graphiques. Les voitures sont
  repeintes à l'affichage (`jeu/peinture.gdshader`) : aucune image ajoutée.
- **Ligne de carrosserie** : deux silhouettes par type de voiture (« ronde » et « basse »), choisies à la
  conception. Habillage seulement : les notes et les ventes n'en dépendent pas. Ce sont les deux jeux de modèles 3D
  existants ; ils se ressemblent beaucoup. Une troisième ligne vraiment différente demande de nouveaux modèles.

### Corrections de l'audit (APK 0.8a12)

- **Ventes d'une concession** : le bilan de chaque concession est **arrêté à la clôture du trimestre** et
  sauvegardé. Ouvrir ou fermer une concession ensuite ne réécrit plus le trimestre écoulé ; une concession neuve
  affiche « premier bilan au prochain trimestre ». La marge est calculée sur les ventes en concession seules (les
  flottes en sortent) et annoncée comme une estimation ; les achats de clients qu'aucune concession n'atteint de
  près sont comptés à part.
- **Outillage** : la confirmation et le journal donnent la baisse réelle sur l'ensemble de l'usine et les places
  couvertes (« sur 200 des 400 places… −2 % »). Un ancien devis sans périmètre, repris d'une sauvegarde, s'arrête
  à la capacité de l'usine au moment de la reprise.
- **Copie de secours** : « Reprendre la partie sauvegardée » est proposé dès que la copie de secours existe, même
  si le fichier principal a disparu.
- **Sauvegarde** : un match de presse sans son personnage ni le prix de la voiture adverse est refusé.
- **Guide** : la faillite vient de quatre trimestres de suite au-delà de la ligne de crédit, pas d'une trésorerie
  à sec.

### Ce qui n'est pas fait dans cette livraison

- Les **décisions permanentes** et le **didacticiel guidé** : faits dans la 0.8a15.
- Mobilier urbain, circulation plus dense, cimetière : faits dans la 0.8a14.
- La **diversité des décisions** relevée par l'audit (cinq familles sur sept jamais vues dans une partie scriptée) :
  version suivante. Rien n'a été remesuré : les fréquences sont celles de la 0.8a9.

## Ce que la 0.8a12 change

- **Francs** : tous les montants s'affichent en francs (« F », « kF », « MF »), à l'échelle du nouveau franc de 1960.
  Affichage seulement : aucune règle ni aucun chiffre ne change, et les scénarios de référence, écrits par le moteur
  seul, restent en « € ». Le journal d'une ancienne sauvegarde est converti à la reprise.

## Ce que la 0.8a11 apporte (premiers retours de jeu sur tablette)

Aucune règle ne change : les treize scénarios de référence et les mesures restent ceux de la 0.8a9.

- **Emplacement précis** : à la fondation, on choisit les deux terrains eux-mêmes (plus « le meilleur terrain du
  quartier ») ; ensuite, chaque quartier liste ses terrains avec prévision et bouton « Ouvrir ici ».
- **Fiche de concession** : un toucher sur une concession, la sienne ou celle d'un concurrent, montre ses voitures
  en vitrine, ses ventes du trimestre (celles des quartiers dont elle est la mieux placée), ses frais, sa marge,
  et permet de fermer la sienne.
- **Couleurs de marque** : vert, bleu, prune. Concessions (bandeau, enseigne au nom de la marque, drapeau, liseré),
  usines (liseré, drapeaux, étiquette pleine) et voitures (les quinze modèles rendus à la couleur de leur marque ;
  les voitures d'Adler étaient du bleu de Montclair). En vue d'ensemble, un point de couleur par voiture.
- **Circulation** : un peu plus de voitures et de passants ; les voitures quittent la ville par la route nationale
  (plus court chemin jusqu'à la sortie, puis la route jusqu'au bord de la carte) et y entrent de même, au lieu de
  s'effacer sur place. Mesure : en dix minutes, 124 départs et 91 arrivées par la route, 91 voitures au plus en ville.
- **Sons** : ambiances de ville, de mer, d'usine et de campagne mélangées selon la vue ; bruits d'interface.
  Synthétisés, sans écoute possible de mon côté : niveaux et timbres à juger à l'oreille.
- **Bureau d'études** : plus de « Trop tôt » ; chaque programme à venir donne son année, et l'ingénieur en chef
  prévient le trimestre où un programme devient possible.
- **Guide du joueur** dans le Menu : possibilités de chaque espace et limites de la démonstration.

À venir (0.8a12, après maquette) : la ville en plein écran et la gestion par bâtiment, à la manière de Car Tycoon ;
les décisions toujours possibles depuis les fenêtres (outillage, savoir-faire, essai de presse), les interventions
restant des occasions à meilleur prix ; un didacticiel guidé. Le catalogue garde pour l'instant ses dessins aux
couleurs d'origine pour Minerva et Montclair : seules la rue, les vitrines et les fiches sont à la couleur de la marque.

## Ce que la 0.8a10 corrige (audit de l'APK 0.8a9 par GPT)

- **Devis d'outillage périmé** : un devis pour 200 places, accepté après avoir agrandi l'usine à 400, équipait
  les 400 pour le prix de 200. Il n'équipe plus que les places du devis ; les autres restent à équiper.
- **Grève après la fin** : une revendication du T3 1960 laissée sans réponse faisait tomber sa grève après la
  dernière année. Elle n'est plus proposée si tard.
- **Ventes aux flottes** : comptées par le moteur, et additionnées partout (notification, ventes des concurrents),
  même pour un modèle retiré dans le trimestre.
- **Sauvegardes** : champs de chaque offre contrôlés ; sauvegarde abîmée → reprise de la précédente, avec un message.

Les treize scénarios de référence et les mesures de la 0.8a9 restent valables : aucun de ces cas ne s'y présentait.

## Ce que la 0.8a9 règle

- **Outillage** : c'était la seule offre toujours bonne, parce que la dépense s'ajoutait à la valeur de l'usine et
  ne coûtait que son amortissement. C'est maintenant une dépense du trimestre ; le chantier arrête un quart de
  l'usine jusqu'à la fin du trimestre, et la carte chiffre les ventes perdues (elle les surestime d'un tiers
  environ : 121 k€ annoncés pour 89 k€ réels sur 7 usines chargées). Elle rappelle aussi le temps qui reste.
  Règle de l'IA : accepter si la dépense se rembourse dans la première moitié du temps qui reste. Moderniser en
  1951 rapporte jusqu'à 2,5 M€ en 1960 ; moderniser en 1957 fait perdre jusqu'à 0,6 M€.
- **Carte du maire** : une seconde prévision, « à terme », compte la notoriété qu'apporte une concession de plus
  (+5 points visés, davantage en vitrine), dans tous les quartiers. Le cas relevé par GPT (Innovant, graine 1125)
  s'explique : −2 k€ par trimestre aujourd'hui, +16 k€ à terme.
- **Prêt du banquier** : seuils assouplis (usine à 90 % au lieu de 95, moins de clients perdus, trésorerie plus
  large). Il reste rare chez un joueur automatique, qui agrandit l'usine de lui-même.
- **Scénario de référence « tout accepter »** : Minerva finit à 5,72 M€ au lieu de 6,37 ; ses deux
  modernisations (1956, 1959) arrivent trop tard pour se rembourser, ce qui est l'effet recherché.

## Ce que la 0.8a8 a corrigé (audits de la 0.8a7)

Les deux audits de la 0.8a7 (GPT ; Claude Fable) concluaient que tout accepter faisait mieux que choisir, et
relevaient des failles. Chaque correction a son contrôle dans `tests/test_corrections_08a8.gd`.

- **Match de presse** : notes et prix figés à l'arrivée de l'offre, verdict indépendant du moment de la réponse ;
  baisser un prix après coup ne sert plus à rien. Le joueur voit un pronostic, et l'IA décide sur ce même
  pronostic (elle connaissait les notes). Journal renommé : « Le Moniteur Automobile » existe en Belgique.
- **Transfert** : la technologie est acquise à l'acceptation ; on ne peut plus la payer puis la perdre en
  suspendant le programme.
- **Flotte** : une commande transmise d'un constructeur à l'autre ne dépasse plus le prix d'origine ; si une
  voiture de remplacement sort pendant la commande, la carte le compte et le jeu l'annonce ; la marge réalisée
  est donnée à la fin.
- **Grève** : elle bloque aussi 40 % du stock (un stock plein annulait presque toute la perte), et la carte
  chiffre la perte avec le stock du moment : 137 k€ annoncés pour 136 k€ réels sur 11 situations.
- **Outillage** : le gain ne suit plus les agrandissements ; il faut étendre l'outillage aux nouvelles places.
- **Terrain** : remise ramenée à 20 % ; la ville choisit le quartier, bon ou non pour vous.
- **Prime** : 100 € par place d'usine au lieu de 180 (elle valait en médiane le double du coût moyen d'un refus).
- **Fin de partie** : plus d'offre sans deux trimestres pour répondre ; pas d'investissement proposé la dernière année.
- **Divers** : noms de modèles en double refusés, sauvegarde contrôlée avant lecture et écrite sans risque
  (copie `.bak`), flux de trésorerie avec le capital des prêts, « Vos ventes … dont N aux flottes », « Dette et
  prêts », écran Finances qui tient en 1920 × 1080, lanceur de tests utilisable sans écran ni xvfb.

## Mesures (parties automatiques 1950–1960, difficulté normale, 0.8a9)

Banc `tests/diag_politiques.gd` : le joueur automatique (cinq profils × dix graines) répond à ses offres selon
une politique. Valeur finale moyenne et rangs sur 50 parties :

| Politique | Valeur moyenne | 1er / 2e / 3e | 0.8a8 | 0.8a7 |
|---|---|---|---|---|
| Suivre les chiffres des cartes | 6,62 M€ | 10 / 29 / 11 | 6,56 | 6,79 |
| IA du jeu | 6,36 M€ | 6 / 31 / 13 | 6,35 | 6,25 |
| Hasard | 5,75 M€ | 10 / 16 / 24 (une faillite) | 5,80 | 6,29 |
| Tout refuser | 5,60 M€ | 0 / 14 / 36 | 5,58 | 5,61 |
| Tout accepter | 5,27 M€ | 12 / 24 / 14 | 5,53 | 6,78 |

Suivre les cartes fait mieux que les quatre autres (contre l'IA du jeu : mieux dans 22 parties, moins bien dans
13, pareil dans 15). Tout accepter reste le pari le plus risqué : des premières places, mais des effondrements.

Famille par famille (24 parties, profils Généraliste, Innovant et Populaire ; écart moyen avec l'IA du jeu,
puis parties meilleures / moins bonnes / inchangées) :

| Famille | Toujours oui | Toujours non | Suivre la carte |
|---|---|---|---|
| Flotte | −52 k€ (4 / 2 / 18) | −290 k€ (5 / 19 / 0) | |
| Outillage | −100 k€ (2 / 9 / 13) | −220 k€ (0 / 4 / 20) | ±0 (la règle de l'IA) |
| Terrain | −583 k€ (11 / 13 / 0) | −64 k€ (1 / 4 / 19) | +416 k€ (13 / 3 / 8) |
| Transfert | +56 k€ (6 / 5 / 13) | −750 k€ (3 / 12 / 9) | |
| Match | −98 k€ (8 / 13 / 3) | −56 k€ (2 / 9 / 13) | |
| Revendication | −13 k€ (6 / 15 / 3) | +4 k€ (3 / 2 / 19) | |
| Prêt | ±0 (aucune offre de plus) | −7 k€ (0 / 1 / 23) | |

Aucune famille n'est plus bonne ou mauvaise à tous les coups. Deux restent penchées : refuser un transfert est
presque toujours une erreur (l'IA en accepte trois sur quatre), et refuser une commande de flotte coûte dans
19 parties sur 24 même si l'accepter n'est pas toujours mieux. Match : 53 % de victoires en acceptant tout.
Payer la prime est moins bon dans 15 parties sur 21 où la réponse change : la grève reste un risque
modéré, ce qui convient à une revendication qu'on peut raisonnablement refuser.

## Points à surveiller

- **Outillage** : la carte surestime d'un tiers les ventes perdues pendant le chantier, ce qui rend l'IA et le
  joueur attentif un peu trop prudents. À corriger si les joueurs trouvent la modernisation trop rarement rentable.
- **Prêt du banquier** : 10 offres en 50 parties quand on accepte tout, presque aucune autrement. À mesurer avec
  un joueur humain, qui se met plus souvent à court de trésorerie.
- **Terrain** : la prévision « à terme » suppose la publicité du moment inchangée, et toutes deux supposent les
  voitures d'aujourd'hui. Accepter tous les terrains reste ruineux pour le profil Innovant.
- **IA et terrains** : l'IA n'accepte presque aucun terrain (4 sur 132). Un joueur qui lit la carte prend donc
  un avantage sur elle ; rendre l'IA plus hardie renforcerait d'abord Montclair, déjà en tête dans deux parties
  sur trois.
- **Fréquence et répétitivité** (relevé par GPT) : une partie de onze ans ne voit souvent que quatre commandes de
  flotte et trois terrains. Environ une offre par an et par famille active : à juger en session de jeu avant
  d'étendre la campagne jusqu'en 1975. Une offre laissée sans réponse interrompt deux fois (à son arrivée, puis
  au dernier délai).
- **Scénario « tout refuser »** : le joueur scripté n'avait plus la trésorerie de son agrandissement de 1955 ; il
  le redemande deux trimestres plus tard (`ordres_plus`). Fin 1960 : 5,43 M€, contre 5,72 en acceptant tout et
  6,09 en règles 0.7.
- **Noms** : Minerva, Adler et Montclair ont existé dans l'automobile ; « L'Écho de l'Automobile » est
  provisoire (deux recherches sur le web n'ont trouvé aucun journal de ce nom, ce qui ne vaut pas vérification).

## Questions pour la session de test (1950–1960, normal)

1. Les offres arrivent-elles trop souvent, pas assez, au bon moment ?
2. Les cartes donnent-elles assez d'éléments pour décider sans calculatrice ?
3. Une décision a-t-elle semblé évidente à chaque fois (signe qu'il faut rééquilibrer) ?
4. Le pronostic du match (favori, serré, outsider) paraît-il juste après coup ?
5. Le banquier vous a-t-il proposé un prêt, et à un moment utile ?
6. Le bouton « Décision ▶| » s'arrête-t-il au bon moment ?
7. Sur tablette : lisibilité des cartes et taille des boutons Accepter / Décliner.

## Vérifications

`tests/lancer_tests.sh` : treize vérifications, dont treize scénarios de référence (sept historiques 0.6 identiques
au moteur Python, trois 0.7 inchangés, trois 0.8 régénérés), les offres (`test_offres.gd`), les corrections de la
0.8a8 à 0.8a10 (`test_corrections_08a8.gd`), l'interface des offres clic par clic (`test_offres_ui.gd`) et une partie
entière jouée par l'interface avec des réponses au hasard (`test_partie_ui.gd`).
La 0.9a4 ajoute `test_variete.gd` (Salon, rallye, rotation, concurrents) et `test_interface_094.gd` (leçons du guide,
cartes du Salon et du rallye). La 0.9a3 ajoute `test_apres_vente.gd` (parc, atelier, comptes, tarifs, fermeture, sauvegarde, concurrents) et
`test_interface_093.gd` (section atelier, fenêtre Concessions, carte, compte de résultat). La 0.9a2 ajoute `test_reseau.gd` (moteur : halls, catalogue, remise, agrandissement, bilan, sauvegarde, concurrents) et
`test_interface_092.gd` (fenêtre Concessions, « Gérer la concession », fiche dans la ville). La 0.9a1 ajoute `test_coups.gd` (moteur : issues, coûts, délais, sécurité, concurrents) et `test_interface_09.gd`
(dossier, coups, sécurité). La 0.8a15 ajoute `test_decisions.gd` (moteur : tarifs, effets, délais, refus) et `test_interface_15.gd` (bandeau du guide
étape par étape, décisions depuis les fenêtres). La 0.8a13 ajoute `test_interface_13.gd` : ville en plein écran, barre et fenêtres des bâtiments, chaîne, sous-catégories,
couleur, emblème, ligne de carrosserie, bilan des concessions arrêté à la clôture, copie de secours au menu.
