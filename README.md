# Motor Empire — 1950-1960 (démonstration) et 1950-1975 (jeu complet), Godot 4.4, version 0.18-alpha6

Jeu de gestion de constructeur automobile, successeur spirituel de *Car Tycoon*.
Wild Minerva Studio, nom de travail.

## Lancer le jeu

**Version Windows** (si elle accompagne ce dossier) : décompresser, puis double-cliquer
sur `MotorEmpire.exe`. Rien à installer.

**Depuis le projet Godot** :

1. Télécharger Godot **4.4.1** « Standard » (pas la version .NET) sur godotengine.org.
   C'est un simple exécutable, sans installation. Une autre version de Godot peut ouvrir le projet,
   mais les tests et les résultats de référence ont été établis avec la 4.4.1.
2. Lancer Godot, cliquer sur **Importer**, choisir le fichier `project.godot` de ce dossier,
   puis **Importer et modifier**. La première ouverture importe et compresse les images : quelques minutes.
3. Appuyer sur **F5** (ou le triangle en haut à droite) pour jouer.

La sauvegarde est écrite dans le dossier utilisateur de Godot
(`%APPDATA%\Godot\app_userdata\Motor Empire\` sous Windows). Une sauvegarde 0.7 se reprend aux règles 0.8
(les offres apparaissent à partir du trimestre suivant) ; une sauvegarde 0.6 reçoit d'abord ses terrains.

**Android (tablette)** : le préréglage d'export « Android » est prêt (arm64, paysage, plein écran,
tablettes seulement, identifiant `com.wildminerva.motorempire`). Il faut le SDK Android et les modèles
d'export Android de Godot 4.4.1 sur le poste qui exporte : Projet → Exporter → Android → Exporter le projet.
Pour publier sur Google Play, la cible Android 16 (API 36) demandera l'export Gradle ou un Godot plus récent.

## Jouer

- **La ville d'abord** : la ville reste en plein écran. En bas, huit entrées : Ville, Direction (cap, équipe, concurrents),
  Études (dessiner une voiture, recherche), Usine, Commerce (concessions, publicité, étranger), Catalogue (prix, restylages),
  Finances (comptes, banque, étude de marché), Journal. À gauche, « À votre attention » : la décision la plus pressée, développée, et les autres en une ligne.
- **Fondation** : nom de la marque, **couleur** (huit teintes d'époque) et **emblème**, **difficulté** et durée, puis **deux terrains précis** pour les
  concessions, dans deux quartiers différents (un toucher sur un quartier s'en approche et liste ses terrains ;
  un toucher sur un terrain encadré le choisit), puis la première voiture en deux étapes (un projet chiffré, puis le dessin),
  et l'usine à sa mesure.
- **Difficulté** : votre usine neuve produit 12 % (facile), 7 % (normal) ou 0 % (difficile) moins cher que
  celles des concurrents. C'est le seul effet du niveau.
- **Trois constructeurs** : vous, **Montclair** (populaire, déjà installé, volumes et prix serrés) et
  **Adler** (prestige, voitures chères, beaucoup de recherche). Ils s'installent avant vous.
- **Chaque trimestre** : réglez prix, production, recherche, publicité, puis
  **Trimestre suivant** (ou la barre d'espace). Un rapport résume les ventes et les nouvelles.
- **Carte** : molette pour zoomer, clic glissé pour déplacer ; sur tablette, glisser à un doigt et pincer à
  deux doigts. Clic sur un quartier pour ses clients et ses terrains à vendre, sur un terrain « À vendre » pour sa
  portée et son prix, sur une **concession** (la vôtre ou celle d'un concurrent) pour sa fiche : voitures en
  vitrine, ventes, frais, fermeture ; sur une usine pour sa capacité.
- **Couleurs de marque** : celle que vous avez choisie pour vous (vert anglais par défaut), bleu pour Montclair, prune pour Adler. Chaque concession porte sa
  couleur (bandeau, enseigne au nom de la marque, drapeau, liseré au sol), chaque usine aussi (liseré, drapeaux,
  étiquette), et chaque voiture vendue roule à la couleur de sa marque, dans les proportions des ventes. En vue
  d'ensemble, un point de couleur double chaque voiture : la rue montre qui gagne le quartier.
- **Lignes, campagnes, équipes, enveloppe** (0.9a8) : deux lignes de carrosserie qui comptent, campagnes de publicité au choix, équipes de recherche en parallèle, enveloppe au maire ; tracteurs dans les champs.
- **Plusieurs concessions par quartier** (0.9a8) : tout terrain à vendre peut recevoir une concession ; la deuxième agrandit le hall et porte vers les voisins.
- **Prix des terrains** (0.9a7) : ils suivent le quartier (bourgeois et centre chers, ouvrier et industriel bon marché) et la proximité de la mairie.
- **La suite de la chronique** (0.17a1, jeu complet) : un événement par année de 1961 à 1975 — l'autoroute, la fête foraine, l'hiver du siècle, la
  quatrième semaine, la ruée vers la campagne, le rallye d'hiver, la télévision en couleur, la flamme, la Lune, la dévaluation, la colère des
  chaînes, une rue piétonne, la vitesse limitée, l'argent cher, le défilé des vingt-cinq ans. Cinq portent une décision. Réclame à la télévision
  à partir d'octobre 1968.
- **La chronique** (0.9a6) : un événement par année de 1950 à 1960, qui se voit en ville (rues pavoisées, meeting aérien, piquets de grève, hiver
  terrible, plage bondée, rues vidées par le rationnement, course cycliste) ou pèse sur les comptes (acier, grèves, demande, fiabilité).
- **Saisons** (0.9a5) : un trimestre, une saison — lumière d'été, pluie d'automne (flaques, parapluies), neige d'hiver qui tient au sol et sur les toits,
  réverbères allumés à la mauvaise saison ; bateaux au large, avion de tourisme par beau temps. Réglage à l'écran titre.
- **Offres variées, concurrents à égalité, guide prolongé** (0.9a4) : Salon de l'automobile et rallye, familles d'offres qui
  tournent ; les concurrents modernisent leur outillage, font essayer leurs voitures et engagent un service de sécurité ;
  après la première année, le guide revient une fois pour chaque nouveauté (coups bas, hall, atelier, sécurité).
- **Ateliers et après-vente** (0.9a3) : les voitures vendues restent en circulation ; une concession peut ouvrir un atelier
  où elles viennent à l'entretien (recette, pièces, mécaniciens), qui attire aussi les acheteurs. Trois tarifs. Ouverture
  chiffrée aujourd'hui et à terme ; les concurrents ouvrent les leurs.
- **Concessions une par une** (0.9a2) : chaque quartier achète à la concession la plus proche ; son hall n'expose que deux ou
  trois modèles (les autres se vendent sur catalogue, moins bien), s'agrandit, et la concession peut accorder une remise
  locale. Chaque réglage est chiffré avant d'être décidé. Sans rien régler, les halls sont tenus automatiquement.
- **Coups bas** (0.9a1) : espionnage, débauchage d'un ingénieur, sabotage, depuis le dossier d'un concurrent ; chacun a
  son prix, ses chances et son risque d'être découvert. Les concurrents en usent aussi ; un service de sécurité en protège.
- **Décisions permanentes** (0.8a15) : moderniser l'outillage (usine), acheter un savoir-faire (recherche), faire essayer
  une voiture par la presse (catalogue) se décident à tout moment, au plein tarif ; les occasions des personnages
  restent moins chères.
- **Première année guidée** (0.8a15) : un bandeau, étape par étape, pendant 1950 ; case à cocher à la fondation.
- **Ville vivante** (0.8a14) : réverbères, bancs, boîtes aux lettres, colonnes d'affichage et bornes-fontaines, visibles
  de près ; un cimetière à la lisière ; des rues presque deux fois plus fréquentées, sans embouteillage (une voiture
  ne s'engage pas dans un carrefour dont la sortie est prise).
- **Circulation** : les voitures ne s'effacent plus sur place. Celles qui quittent la ville rejoignent la route
  nationale par le plus court chemin et roulent jusqu'au bord de la carte ; d'autres arrivent par la même route
  et entrent dans les rues (environ une toutes les cinq secondes dans chaque sens).
- **Sons** : quatre ambiances se mêlent selon ce que montre la carte (ville, bord de mer, usines, campagne), et
  l'interface a ses bruits (machine à écrire et caisse du trimestre, téléphone d'une offre, tampon, chantier,
  klaxon d'une nouvelle voiture). Volume et coupure dans le **Menu**. Tous les sons sont synthétisés
  (`outils/sons/generer_sons.py`), la musique aussi.
- **Monnaie** : le jeu compte en **francs** (« F »), à l'échelle du nouveau franc de 1960 pendant toute la partie
  (avant 1960, les prix réels étaient en anciens francs, cent fois plus grands). Le moteur seul, pour les tests et
  les scénarios de référence, écrit toujours « € » (`Fmt.symbole`).
- **Guide du joueur** (dans le Menu) : ce que chaque espace permet, et ce que la démonstration ne fait pas.
- **Emplacements** : 18 terrains de concession, une concession par quartier et par marque. Chaque terrain a
  un prix (selon sa valeur), une portée (de 85 à 100 % de son quartier, plus une part des quartiers voisins ;
  le centre-ville attire un peu tout le monde) et parfois une vitrine (face à la mairie ou à la mer : la
  marque se fait mieux connaître). Il n'y a pas de meilleur terrain absolu : tout dépend des voitures vendues.
- **Votre équipe** (en bas à gauche) : huit personnages (maire, banquier, directrice commerciale, ingénieur
  en chef, directeur d'usine, concessionnaire, journaliste, délégué du personnel). Ils signalent ce qui coince
  et commentent le trimestre dans le rapport, uniquement quand il y a du nouveau ; **Toute l'équipe** montre
  à la demande ce que chacun dirait aujourd'hui. Ils informent et conseillent ; certains vous apportent
  aussi des offres (ci-dessous). Ils ne décident jamais à votre place.
- **Offres ponctuelles** (0.8) : de temps en temps, une proposition arrive avec le rapport du trimestre et
  attend votre réponse deux trimestres, après quoi elle expire. Sept familles, chacune avec ses chiffres
  (marge, coût, délai, risque) et son revers :
  - **commande de flotte** (la commune, une coopérative, des taxis…) : un lot de voitures d'une carrosserie
    que vous vendez déjà, à prix ferme et sans commission de concession, livrable en trois trimestres. Les
    voitures sont prises sur la production avant les ventes en concession : si l'usine est pleine, elles
    manquent à vos clients. Voitures non livrées à l'échéance : pénalité, plafonnée. Si une voiture qui la
    remplace sort pendant la commande, c'est elle qui livre le reste, au prix convenu : la carte le dit et le
    compte. Une commande déclinée ou laissée sans réponse part chez le concurrent qui vend le plus de cette
    carrosserie, sans jamais dépasser le prix d'origine (et inversement : une commande qu'un concurrent ne
    peut pas prendre peut vous arriver). À la fin, le journal annonce la marge réalisée ;
  - **prêt d'agrandissement** (le banquier, quand l'usine tourne à 90 % au moins, que des clients repartent sans
    voiture et que la trésorerie ne couvre pas largement l'agrandissement) : l'agrandissement est payé par un prêt à taux réduit, remboursé en douze
    trimestres ;
  - **modernisation de l'outillage** (le directeur d'usine, après deux trimestres à plein régime) : une dépense
    d'usine qui baisse le coût de revient de 4 % (trois fois au plus) sur les places d'usine du moment. Le
    chantier immobilise un quart de l'usine jusqu'à la fin du trimestre : avec un stock maigre, des clients
    repartent sans voiture, et la carte chiffre cette perte. Si l'usine s'agrandit ensuite, le gain se dilue
    jusqu'à ce que l'outillage soit étendu aux nouvelles lignes, ce que le directeur propose alors ;
  - **terrain cédé par la ville** (le maire) : la ville vous cède, à 80 % de son prix, le meilleur terrain libre
    d'un quartier qu'elle veut animer, où vous n'avez pas de concession. Ce n'est pas forcément un bon quartier
    pour vos voitures : la carte donne la prévision de ventes et de marge. Accepter ouvre la concession tout de
    suite, avec ses frais trimestriels ;
  - **transfert de technologie** (l'ingénieur en chef, à partir de 1952) : un constructeur étranger vous cède son
    savoir-faire sur la technologie que vous cherchez, pour 150 % de ce qu'il reste à financer ; vous l'avez
    tout de suite, avec le brevet si personne ne l'a déposé. La carte signale les concurrents qui y travaillent ;
  - **match de presse** (la journaliste de L'Écho de l'Automobile, quand vous avez une voiture récente face à
    la plus vendue des concurrentes de même carrosserie) : la rédaction a essayé les deux voitures au trimestre
    écoulé et annonce son pronostic (favori, serré, outsider). Elle juge comme les acheteurs : confort,
    fiabilité, économie, réputation, prix ; changer un prix après coup n'y change rien. Gagné, la réputation de
    la marque monte de 5 points ; perdu, elle baisse d'autant. Vos concurrents décident sur le même pronostic ;
  - **revendication du personnel** (le délégué du personnel, quand l'usine tourne à plein et que l'année a été
    bénéficiaire) : une prime exceptionnelle à verser ce trimestre. Refusée ou laissée sans réponse, elle fait
    courir un risque de grève (35 %) : pendant un trimestre, l'usine perd 40 % de sa capacité et 40 % du stock
    reste bloqué. La carte chiffre les ventes que vous manqueriez avec votre stock du moment, et le coût moyen
    d'un refus.
  Montclair et Adler reçoivent les mêmes offres et y répondent selon leur intérêt.
- **À décider / Échéances** (à gauche) : les offres en attente, avec un bouton pour les étudier, puis ce qui
  arrive bientôt : livraisons de flotte, lancements, modernisations, recherche, prêts.
- **Un an ▶▶** joue quatre trimestres d'affilée et s'arrête dès qu'un trimestre compte : offre à étudier
  (ou à son dernier délai), nouvelle qui vous concerne, modèle lancé par un concurrent, crise, clients qui
  commencent à repartir sans voiture, passage durable en perte, commande de flotte échue. **Décision ▶|**
  fait de même jusqu'à trois ans d'affilée : il avance jusqu'à la prochaine décision. Le rapport trimestriel
  peut aussi ne s'ouvrir que dans ces cas.
- **Étude de marché** : pour chaque carrosserie, la conception que le marché récompenserait le mieux
  **avec vos concessions actuelles**, et son gain ; quand un réseau couvrant tous les quartiers changerait
  la recette, elle est indiquée à part avec son propre gain.
- **Fin** : fin 1960 (démonstration) ou fin 1975 (jeu complet), ou faillite (dette au-delà de la ligne de crédit quatre trimestres de
  suite) ; bilan et comparaison avec Montclair et Adler. Plus aucun ordre n'est accepté ensuite.

## Organisation du projet

| Dossier | Contenu |
|---|---|
| `moteur/` | Le moteur économique : `donnees.json` (règles et paramètres), `D.gd` (données, terrains lus sur la carte), `types.gd` (fiche, modèle, entreprise, monde), `moteur.gd` (physique, marché, terrains, flottes et prêts, comptabilité, trimestre), `offres.gd` (offres ponctuelles, décisions permanentes), `coups.gd` (coups bas, règles 0.9), `reseau.gd` (concessions une par une, règles 0.9b ; ateliers, règles 0.9c), `ia.gd` (Montclair, Adler, stratégies types), `commandes.gd` (ordres du joueur), `sauvegarde.gd`, `scenarios.gd`. Aucun affichage. |
| `jeu/` | L'interface : `jeu.gd` (état partagé, seul point d'accès au moteur), `principal.gd` (barre du haut, ville et fenêtres des bâtiments, fondation, rapports, offres, échéances, équipe, bilan), `personnages.gd` (paroles des huit personnages), `carte.gd` (la ville), `ecrans/` (la ville et le contenu des fenêtres), `chaine.gd` (la chaîne de montage animée), `peinture.gdshader` (voitures repeintes à la couleur de la marque), `style.gd` et `ui.gd`, `graphique.gd`, `capture.gd` (partie automatique photographiée). |
| `ville/` | Rendu de la ville ; `ville/cartes/` : la ville d'origine (`officielle.json`, voir `docs/CARTE_OFFICIELLE.md`), la réserve de villes tirées au sort et leur fiche commune `index.json` (voir `docs/VILLES.md`). |
| `assets/` | Bâtiments, voitures (2D et planches 3D), piétons, portraits, polices libres (licences OFL jointes). |
| `reference/` | Les vingt-sept scénarios de référence et leurs résultats attendus (voir plus bas). |
| `tests/` | Vérifications automatiques ; `lancer_tests.sh` les exécute toutes. |
| `outils/` | Générateur de villes, découpe des planches, rendu des voitures 3D (non exportés avec le jeu). |
| `docs/MOTEUR.md` | Conventions et règles du moteur, y compris les règles 0.7 (sections 13 à 15) et 0.8 (section 16). |
| `docs/NOTES_0.8.md` | Résumé de la 0.8 pour la relecture : les sept familles d'offres, points à surveiller, questions pour la session de test. |
| `docs/PROMPTS_ADLER.md` | Prompts complets pour les vraies voitures d'Adler (une image par carrosserie, à convertir en modèles 3D). |

Les règles du jeu sont dans `moteur/donnees.json` et le moteur ; l'interface ne fait que lire
l'état et passer des commandes (`Jeu.commande({...})`).

## Vérifications

Depuis ce dossier, sous Linux ou macOS, avec l'exécutable de Godot dans `GODOT` (sinon `godot`) :

    GODOT=/chemin/vers/godot tests/lancer_tests.sh

Le lanceur utilise un dossier de données isolé (aucune sauvegarde personnelle n'est touchée), coupe tout
test qui ne répond plus et donne un code de sortie non nul si un test échoue. Il exécute :

- `verifier.gd` : les **vingt-sept scénarios de référence** (deux en règles 0.9g depuis la 0.9a8, deux en règles 0.9f depuis la 0.9a7, deux en règles 0.9e depuis la 0.9a6, deux en règles 0.9d depuis la 0.9a4 ; treize jusqu'aux règles 0.8, deux en règles 0.9 depuis la 0.9a1, deux en règles 0.9b depuis la 0.9a2, deux en règles 0.9c depuis la 0.9a3). Les sept scénarios historiques (règles 0.6, deux
  constructeurs) concordent avec l'ancien moteur Python au centime près. Les trois scénarios à trois
  constructeurs (règles 0.7) et les trois scénarios avec offres (règles 0.8 : joueur scripté qui accepte
  tout, qui refuse tout, partie entre IA jusqu'en 1975) ont pour référence le moteur Godot lui-même : ils
  détectent les régressions, ils ne prouvent pas que l'économie est juste. Il contrôle aussi, hors règles 0.6,
  que chaque concession a son terrain ;
- `test_sauvegarde.gd` : sauvegarde puis reprise, même fin de partie ;
- `test_migration_07.gd` et `test_reparation_07.gd` : reprise d'une sauvegarde 0.6, et réparation des
  sauvegardes 0.7 abîmées (concession sans terrain, terrain en double, mauvais quartier, quartier plein) ;
- `test_etude.gd` : la conception conseillée par l'étude est bien celle dont le gain est affiché ;
- `test_repli.gd` : repli forcé d'une IA en difficulté (fermeture, pas d'expansion, comptes) ;
- `test_offres.gd` : offres ponctuelles (conditions d'apparition, aucune offre ne crée de valeur à
  l'acceptation, livraisons et pénalité plafonnée, échéancier du prêt, expiration, une seule offre à la fois,
  réponses des IA, commande déclinée transmise à un concurrent, revendication et grève, sauvegarde et reprise
  en cours de contrat) ;
- `test_pincer.gd` (avec affichage : sur l'écran s'il y en a un, sous `xvfb-run` sinon, et à défaut sans affichage avec `--headless`) : gestes tactiles sur la carte ;
- `test_offres_ui.gd` (avec affichage) : l'interface des offres, clic par clic (panneau, fenêtre, rapport,
  refus motivé, retrait d'un modèle qui livre une flotte, cartes de chaque personnage, reprise d'une sauvegarde,
  bouton « Décision ») ;
- `test_corrections_08a8.gd` : un contrôle par défaut relevé dans les audits de la 0.8a7 (match et prix,
  transfert puis recherche suspendue, flotte transmise A → B → C avec sauvegarde entre deux refus, successeur
  en cours de commande, fin de partie, grève et stock, outillage et capacité, noms en double, sauvegardes
  incomplètes, écriture sans risque, flux de trésorerie, tirages), les réglages de la 0.8a9 (chantier
  d'outillage, dépense du trimestre) et les défauts relevés par l'audit de l'APK 0.8a9 (devis d'outillage
  périmé, grève après la fin, ventes aux flottes, offres sauvegardées) ;
- `test_ville_ui.gd` (avec affichage) : choix des terrains à la fondation, clic sur une concession et sa fiche,
  couleurs de marque (concessions, usines, voitures), dix minutes de circulation avec entrées et sorties par la
  route, avis du bureau d'études, mélange des ambiances, guide ;
- `test_partie_ui.gd` (avec affichage) : une partie entière jouée par l'interface, réponses au hasard, visites
  de tous les écrans, sauvegardes et reprises, jusqu'au bilan.

Un test qui écrit une erreur de script dans son journal compte comme un échec, même s'il va au bout.

`tests/equilibrage.gd` (banc d'équilibrage), `tests/diag_politiques.gd` (valeur des réponses aux offres : tout accepter, tout refuser, hasard, suivre les cartes, famille par famille), `tests/diag_07.gd`, `tests/diag_offres.gd` et `tests/diag_offres_banc.gd` (diagnostics) sont
des outils, pas des tests.
Une partie complète photographiée : `godot --path . -- --capture=/chemin/dossier`.

## Limites connues

- **Pas encore de test par de vrais joueurs** : les parties automatiques mesurent la difficulté relative,
  pas le plaisir de jeu. Le jeu n'a jamais tourné sur une vraie tablette.
- Les montants s'affichent en francs, mais ce n'est pas une économie historique reconstituée.
- Godot relit mal les très petits nombres d'une sauvegarde : la partie reprise suit l'originale
  au centime près, mais pas au dernier chiffre décimal.
- Hors mode déterministe, le hasard de Godot n'est pas celui de Python : seuls les scénarios
  déterministes se comparent entre les deux moteurs.
- Les deux lignes de carrosserie du joueur (Moderne et Élégance, clefs « a » et « b » du moteur) ont chacune leurs
  modèles 3D depuis la 0.10a2 ; elles comptent dans les notes en règles 0.9g et plus récentes.
- La nouvelle interface (0.8a13) n'a été vue que sur des captures en 1920 × 1080 : ni au doigt, ni sur tablette.
- Les voitures d'Adler sont provisoires (modèles Minerva repeints en bleu nuit).
- Les offres de la 0.8 ont été réglées sur des parties automatiques (`tests/diag_politiques.gd` : suivre les
  cartes y fait mieux que tout accepter, tout refuser ou répondre au hasard), pas encore par de vrais joueurs.
  Deux familles restent peu discriminantes : la modernisation de l'outillage est bonne dès qu'on peut la payer,
  et le prêt d'agrandissement n'apparaît presque jamais chez un joueur automatique.
- Les noms Minerva, Adler et Montclair ont existé dans l'automobile, et « L'Écho de l'Automobile » est un nom
  de journal provisoire : tous restent à vérifier (INPI, EUIPO) avant toute publication.
- Sur une tablette de 1280 × 800, l'interface tient mais le texte est petit (tout est dessiné pour un écran de
  1920 × 1080 au moins puis réduit) ; les tablettes récentes (1920 × 1200 et plus) n'ont pas ce souci.

## Essai de ville générée

Scène séparée, sans lien avec la partie : elle dessine une ville lue dans un fichier JSON du générateur de villes
(`outils/generateur_ville/`) avec les tuiles du jeu.

```
godot --path . res://ville/essai_ville.tscn                  # carte officielle
godot --path . res://ville/essai_ville.tscn -- --carte=v5_riviere_7
```

Glisser pour déplacer, molette pour zoomer, touche N pour les noms.
Audit du générateur et revues : `docs/AUDIT_GENERATEUR_V3.md`, `docs/REVUE_GENERATEUR_V4.md`, `docs/REVUE_GENERATEUR_V5.md`.
