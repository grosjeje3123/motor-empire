# Motor Empire · 0.10a20
## Audit de l’ergonomie et du plaisir de jeu sur tablette

**Mon verdict.** La ville donne envie de regarder. La première voiture doit donner envie de décider. Aujourd’hui, le jeu peut choisir pour moi la voiture, son moteur, sa finition et son prix, puis me demander de visiter cinq rubriques avant de voir ce que ça donne. J’inverserais les priorités. Je veux pouvoir dire « j’ai pris le risque de vendre plus cher dans ce quartier » puis découvrir si j’avais raison.

**Décision de production.** Garder la ville, les métiers, le catalogue, les personnages et le musée. Consacrer la prochaine itération au premier lancement, au contrôle du temps et à la lisibilité des conséquences. Attendre les essais humains avant d’étendre le catalogue d’événements ou de modifier l’économie.

### Portée des observations

J’ai examiné les ressources et scripts exportés de MotorEmpire_0.10a20.apk. Le format compilé n’étant pas directement compatible avec le lecteur disponible, j’ai reconstitué les scripts et exécuté le projet sous Godot 4.8 sans affichage. Les essais utilisent des appels aux écrans, des signaux de boutons et des commandes moteur. Les repères de lignes renvoient à cette reconstruction. Les captures fournies renseignent la direction artistique et peuvent appartenir à des versions antérieures.

J’ai pu mesurer des parcours, des états d’interface et des résultats économiques. Je n’ai pas installé l’APK sur Android. La précision au doigt, le rendu des polices, les effets sonores, la fluidité et le plaisir ressenti restent à tester. Les durées proposées pour un débutant sont des objectifs. Les résultats d’une partie automatisée ne mesurent ni la difficulté moyenne ni la fréquence générale des événements.

## 1 · Les quinze premières minutes que je viserais

| Moment visé | Ce que le joueur devrait pouvoir raconter | Modification proposée |
|---|---|---|
| 0–2 min | « J’ai créé ma marque et choisi mes premiers clients. » | Présélectionner deux implantations explicables et afficher leur coût total. Garder la carte libre et la capacité modifiable. |
| 2–5 min | « J’ai choisi cette voiture parce que… » | Présenter deux projets crédibles avec silhouette, prix, clientèle, volume et risque. Laisser ouvrir tous les réglages. |
| 5–7 min | « Voici ce que j’ai vendu et pourquoi je gagne ou perds. » | Garantir un premier arrêt, même en vitesse maximale. Afficher une photo du modèle, les ventes, le résultat de la société et la principale surprise. |
| 7–10 min | « J’ai changé quelque chose. » | Ouvrir depuis le bilan la bonne commande avec son effet estimé. Garder la possibilité de ne rien changer. |
| 10–15 min | « Je sais déjà ce que je vais tenter l’an prochain. » | Montrer l’effet du choix et un prochain enjeu daté, comme le Salon, un brevet disputé ou un terrain. |

**Friction observée.** Le guide « Première année » démarre après la fondation et la première conception. Il demande ensuite de découvrir quartier, concession, usine, recherche et publicité avant l’invitation à avancer. Une personne peut ignorer le guide. Celle qui le suit consciencieusement risque d’associer le jeu à une tournée des menus. Plusieurs validations mesurent une visite d’écran. Le guide peut disparaître dès que le compteur atteint six trimestres.

**À conserver.** L’étude offerte réduit la peur de mal démarrer. Les personnages donnent un interlocuteur à chaque métier. Je confierais le premier arbitrage à Madeleine, le diagnostic de capacité à Lucien et la question du financement à Paul, uniquement quand elle se pose. Les autres leçons restent accessibles depuis les écrans concernés.

**Détail à corriger.** Dans l’essai, sélectionner Résidentiel, Ouvrier puis Centre retire Résidentiel automatiquement. Sur un écran tactile, afficher les deux sélections en permanence. À la troisième, demander « Quel terrain remplacer ? » avec les deux noms et Annuler. Proposer Annuler aussi après un remplacement.

Repères — jeu/principal.gd, _etapes_guide et _guide_maj · jeu/ecrans/ville.gd vers 137 · jeu/ecrans/conception.gd vers 62.

## 2 · Le point critique de confiance

J’ai lancé quinze entreprises sur la même carte, graine 7, une par combinaison de deux quartiers parmi six. Capacité de 200, premier terrain libre de chaque quartier, étude gratuite, meilleur gain local, lancement immédiat et un trimestre sans intervention supplémentaire. Le test isole le départ. Un joueur suivant les leçons de publicité et de recherche peut obtenir d’autres comptes.

| Réseau | Projet retenu | Gain local de l’étude par trimestre | Résultat de la société au T1 |
|---|---|---:|---:|
| Ouvrier et résidentiel | Citadine | +191 245 F | −24 798 F |
| Ouvrier et touristique | Coupé | +111 621 F | −105 924 F |
| Résidentiel et industriel | Citadine | +212 488 F | +480 F |
| Bourgeois et touristique | Coupé | +271 678 F | +59 942 F |

**Huit pertes sur quinze malgré quinze gains locaux positifs.** Ce sont deux grandeurs différentes. L’étude estime la contribution commerciale d’un projet. Le compte du premier trimestre porte sur toute l’entreprise. La conception distingue déjà le démarrage du régime de croisière, signale les limites de capacité et affiche une marge unitaire. En bas, le terme « gain prévu » peut encore faire croire que la société gagnera cette somme. L’essai ne décompose pas l’écart causal poste par poste.

Dans le premier cas, la trésorerie après lancement passe de 2 626 400 à 2 591 110 F. Le joueur a donc trois chiffres à réconcilier, une contribution estimée de +191 245 F, un résultat de −24 798 F et une variation de caisse de −35 290 F. C’est le meilleur cas pour tester le nouveau bilan.

**Avant validation**, réserver trois lignes fixes à « Ventes au lancement / capacité », « Résultat estimé de l’entreprise au premier trimestre » et « Trésorerie après lancement ». Reléguer « Contribution du modèle une fois rodé » au détail. Si une projection nette fiable manque, afficher les charges fixes et le seuil de rentabilité avec les hypothèses, sans inventer un net. Calculer toute projection avec une copie de l’état économique, sans faire avancer les rivaux ni consommer le hasard de la partie.

**Au retour**, montrer prévu et réalisé sur la même période. Exemple de texte fondé sur cet essai :

> Votre citadine a terminé son premier trimestre. L’entreprise perd 24 798 F. Il reste 2 591 110 F en caisse, soit 35 290 F de moins depuis le lancement.
>
> Voir où passe l’argent · Examiner le prix · Continuer

Compléter par la cause principale réellement calculée. Si des clients ont été perdus par saturation, ouvrir l’usine. Si les invendus montent, ouvrir prix et stock. Si le démarrage est conforme au plan, dire qu’attendre est raisonnable. Ne pas inciter systématiquement à dépenser.

**Renouvellement.** Neuf citadines et six coupés, dont les cinq départs avec le quartier bourgeois. Aucune berline, aucun break, aucun utilitaire en tête. Les cinq départs bourgeois finissent positifs, contre deux sur dix sans ce quartier. Le coupé ouvrier et touristique connaît pourtant la perte la plus lourde. On ne peut pas attribuer ce résultat à la seule carrosserie. Le réseau, les prix et les coûts varient ensemble.

Comparer le projet recommandé au meilleur projet d’une autre carrosserie selon un second objectif, par exemple préserver de la trésorerie ou remplir l’usine. Afficher le sacrifice consenti. Ne jamais fabriquer une fausse alternative dominée sur tous les critères. Avant de toucher aux prix, répéter sur plusieurs graines, terrains, capacités et horizons de quatre et douze trimestres, avec une stratégie de suivi identique.

Repères — moteur/commandes.gd, étude vers 880–912 · jeu/ecrans/conception.gd, 379–430 · quartiers.csv.

## 3 · Redonner la maîtrise du temps

**Essai accéléré.** Après lancement d’une citadine à 4 190 F, j’ai placé le guide à l’étape d’avancement et simulé les impulsions de vitesse maximale. Une offre a ouvert une fenêtre au premier bilan. Après sa fermeture, les trimestres 2, 3 et 4 sont passés avec le bureau d’études ouvert et le guide toujours en attente du catalogue. Ce parcours reproduit le comportement du temps, sans mesurer la vitesse d’un lecteur.

Les trois vitesses correspondent à environ 24, 12 et 4,5 secondes par trimestre sans interruption. Une fenêtre modale bloque le temps. Une page de travail ordinaire peut le laisser courir. Le guide évoque un temps arrêté au bilan alors que le mode continu filtre les arrêts.

| Situation | Comportement proposé |
|---|---|
| Ville, observation, consultation du catalogue | Garder la vitesse et rendre la date bien visible. |
| Édition d’un prix, d’un modèle ou d’un prêt | Pause automatique dès la modification, mention « En pause pendant le réglage ». |
| Validation ou abandon | Proposer de reprendre la vitesse précédente. Si le joueur était en pause, le rester. |
| Première vente guidée | Arrêt assuré et bilan conservé, y compris si une offre tombe le même trimestre. |
| Offre à échéance ou aggravation du découvert | Arrêter avant perte du choix. Garder la date limite près de l’action. |

**Recette.** En vitesse maximale, modifier le prix, attendre l’équivalent de deux trimestres, ouvrir une aide et la fermer. La date et le brouillon doivent rester stables. Tester aussi le retour Android, une mise en veille, le retour en jeu et l’ouverture de deux fenêtres imbriquées.

Repères — jeu/principal.gd, _temps, _suivant et filtrage vers 1625 · jeu/jeu.gd, raison et a_traiter · rythme.log.

## 4 · La répétition se joue entre deux décisions

Une partie menée jusqu’à fin 1960 par les méthodes de l’interface a parcouru 44 trimestres. Fondation résidentielle et ouvrière, berline économique à 5 600 F, recherche à 80 000 F, publicité à 15 000 F, agrandissements conditionnels, aucune nouvelle gamme. Le scénario sollicite tous les bilans manuels. Les réponses aux offres sont pseudo-aléatoires. C’est volontairement une stratégie peu active.

| Premier motif détecté par le jeu | Trimestres |
|---|---:|
| Aucun | 27 |
| Offre | 8 |
| Finances | 6 |
| Nouveau modèle concurrent | 1 |
| Événement historique | 1 |
| Fin de partie | 1 |

La fonction renvoie un seul motif par trimestre. Les 27 sans motif peuvent contenir des nouvelles et des choix volontaires. Le plus long intervalle sans motif dure cinq trimestres consécutifs. À l’inverse, les huit derniers tours enchaînent six motifs financiers, une offre et la fin. Sur cette même trace, 15 motifs remplissent le filtre d’arrêt du mode continu. C’est un reclassement de la trace manuelle, pas une deuxième carrière.

Les huit offres couvrent quatre familles, trois Salons, deux terrains, deux flottes et un rallye. Cinq acceptations, trois refus. Ce relevé ne renseigne pas sur les offres qui auraient été disponibles avec d’autres conditions. Atteindre 1960 sans renouveler la berline ne signifie pas gagner. Cela pose une bonne question pour un test humain : quand le joueur a-t-il compris qu’il fallait préparer la relève et combien de temps avait-il encore pour agir ?

**La règle que j’appliquerais.** Un trimestre calme doit pouvoir se lire depuis la ville. Un trimestre dangereux doit présenter une décision utile. Un trimestre exceptionnel mérite qu’on se souvienne de lui.

- **Routine.** Afficher dans le bandeau la tendance des ventes, le résultat et le prochain jalon. Laisser le bilan complet à un geste et garder le mode manuel détaillé.
- **Alerte récurrente.** À la première dégradation, Paul expose le risque et deux actions chiffrées. Ensuite, garder le compte à rebours visible et rouvrir au franchissement d’un seuil ou à la dernière chance. Le délai dépend des règles de difficulté et des dépassements consécutifs du plafond. Une perte trimestrielle isolée ne suffit pas à caractériser une faillite.
- **Mémoire.** Après un refus de flotte, montrer qui l’a finalement obtenue si le moteur le sait. Au Salon suivant, faire revenir la voiture présentée l’année précédente avec ses ventes. Au musée, rapprocher une décision de sa conséquence. Utiliser les faits enregistrés et réserver les liens de causalité aux effets calculés.

**Le meilleur levier pour éviter le défaut que tu reproches à Car Tycoon** est de faire évoluer la question que le joueur se pose. Au départ, qui achètera ma première auto ? Ensuite, dois-je investir dans un deuxième modèle ou produire davantage le premier ? À l’arrivée d’un rival, quel quartier suis-je prêt à défendre ? En fin de partie, que restera-t-il de ma marque ? Ces questions peuvent émerger des systèmes existants sans imposer une crise annuelle.

## 5 · Bellandi, un moment de jeu à récupérer

**Anomalie reproduite dans le projet reconstitué.** Au 33e trimestre, le nombre de constructeurs passe de trois à quatre. Le tableau des modèles en vente a été préparé avant l’avancement. Bellandi est ajouté pendant celui-ci. La mise à jour du parc parcourt ensuite les quatre sociétés et cherche l’élément d’indice 3 dans un tableau de trois éléments. Godot signale une erreur dans _maj_parc. La partie continue jusqu’au bilan final. La mise à jour du parc est interrompue pour ce tour. Je n’ai pas établi de corruption des comptes ou de plantage Android.

**Correction à confirmer dans les sources.** Préparer l’état de référence après l’entrée des concurrents et avant les ventes, ou indexer les contributions par identifiant stable avec une règle explicite pour le premier tour. Éviter de seulement ignorer l’indice manquant. Vérifier les totaux de parc par quartier avec et sans entrant, y compris après sauvegarde juste avant l’entrée. Faire échouer le test dès qu’une erreur de script est détectée, même si les assertions de fin passent.

**Occasion ludique.** La trace du tour 33 n’a aucun motif d’arrêt. Une nouvelle peut rester dans le journal. Le Salon dessiné prévoit trois emplacements, ce qui ne permet pas de représenter simultanément les quatre marques si le joueur expose. Garder la composition et permettre de changer le rival affiché. Mettre l’entrant en avant la première année.

> Bellandi entre en ville. Quel modèle de votre gamme se retrouve face à lui ?
>
> Comparer les modèles · Voir ses concessions · Continuer

Si les gammes ne se concurrencent pas encore, le dire. Faire de cet instant une information stratégique, sans imposer un malus.

Repères — jeu/jeu.gd, 500–582 · moteur/commandes.gd vers 135 · moteur/ia.gd vers 670 · jeu/principal.gd vers 2526 et 2641 · jeu/salon_vue.gd · parcours.log.

## 6 · Ergonomie tactile et charme de la maquette

La barre des métiers visible sur les captures donne des repères simples. La ville sert de raccourci spatial, le catalogue de repère par voiture et les personnages d’entrée par problème. C’est l’esprit que je garderais des menus que tu aimais. Un même réglage doit rester accessible par ces différents chemins et revenir au contexte d’origine.

**Mesure simulée en 1 280 × 800.** Le canevas logique observé vaut 1 920 × 1 200. Les équivalents ci-dessous sont des projections, sans conversion en millimètres ni mesure de la zone réellement touchée.

| Contrôle | Hauteur logique | Hauteur projetée |
|---|---:|---:|
| Choix du moteur et plusieurs cases à cocher | 25 | 17 px |
| Choisir un terrain dans la liste | 42 | 28 px |
| Continuer après création de marque | 48 | 32 px |
| Lancer la production | 52 | 35 px |

Les tailles de texte de 14 à 17 unités correspondent à environ 9 à 11 pixels de corps projeté. Le problème prioritaire est de sélectionner précisément une ligne en faisant défiler une colonne. La résolution seule ne suffit pas à juger le confort physique.

**Bureau d’études.** Les trois colonnes à défilement indépendant rendent possibles beaucoup de réglages. Sur tablette, essayer deux zones. À gauche, la voiture, le prix et les conséquences restent fixes. À droite, un seul panneau défile entre carrosserie, moteur, finition et options. Garder le lancement et son coût visibles. Rendre la ligne entière tactile, essayer 60 à 66 unités logiques de hauteur puis mesurer les erreurs. Afficher coût et fiabilité au toucher, sans dépendre d’une infobulle au survol. Conserver la position de défilement lors du recalcul.

**Ville.** En observation, réduire les étiquettes à la demande. En recherche de terrain, montrer uniquement les parcelles pertinentes et le coût. En crise, mettre en évidence l’usine ou la concession à examiner. Conserver un bouton de retour au quartier précédent. Laisser trains, météo et circulation vivre sans exiger d’action supplémentaire.

**Salon et musée.** Les captures montrent des voitures relativement petites et beaucoup d’espace libre quand le catalogue est court. Donner la place centrale à une voiture sélectionnée et à sa rivale immédiate. Comparer prix et deux qualités distinctives, puis autoriser le détail. Conserver les records des marques disparues. Une faillite devient plus intéressante si le joueur peut retrouver son meilleur modèle et comprendre le tournant de la partie.

**Sauvegardes.** Quatre reprises ont retrouvé le même compteur trimestriel. Ce contrôle ne prouve pas l’identité de toutes les données. Vérifier ensuite une reprise avec offre imminente, modèle en développement et dépassement de crédit. Montrer marque, période, trésorerie et prochaine échéance avant chargement. Après reprise, proposer de revenir à la décision en cours.

## 7 · Ordre de livraison proposé

| Priorité | Travail | Condition pour clôturer |
|---|---|---|
| P0 | Entrée de Bellandi | Passage à quatre sans erreur de script, parc réconcilié par quartier. |
| P0 | Pauses et premier bilan | Aucun trimestre perdu en édition ou pendant la lecture guidée, y compris offre simultanée. |
| P1 | Étude et premier résultat | Un débutant peut expliquer le signe du résultat et distinguer la caisse de la marge. |
| P1 | Toucher et navigation | Un novice change le moteur, revient en arrière et retrouve son prix sans aide. |
| P1 | Premier choix et rythme | Deux stratégies explicables, bilan calme facultatif, urgence persistante visible. |
| P2 | Salon, rival et musée | Le joueur peut raconter une décision et en retrouver la trace à la fin. |

### Essai humain à faire avant une nouvelle vague de contenu

Six personnes suffisent pour une première recherche de problèmes, sans prétention statistique. Recruter deux amateurs de gestion à l’ancienne, deux joueurs occasionnels sur tablette et deux habitués des simulations économiques. Observer sans expliquer pendant quinze minutes sur l’appareil cible. Comparer ensuite avec une sauvegarde de milieu de partie et une de 1957. Ne pas imposer de réfléchir à voix haute pendant une séquence chronométrée.

1. « Fonde ta marque et essaie de vendre une première voiture. » Noter le temps jusqu’à la vente, les retours involontaires et le premier choix que le joueur s’attribue.
2. « Comment va ton entreprise ? Montre-moi ce qui te le fait dire. » Relever toute confusion entre marge, résultat et trésorerie, sans souffler les mots.
3. « Compare deux moteurs et reviens à ton premier réglage. » Compter les mauvaises sélections, défilements involontaires et passages de date inattendus.
4. « Tu peux continuer comme tu veux. » Observer si le joueur revient de lui-même à la ville, modifie une stratégie ou ferme les bilans machinalement.
5. Avec une sauvegarde avancée, demander « Qu’est-ce qui a changé sur ce marché ? » Écouter si le joueur identifie l’entrée du rival et une réponse possible.
6. Laisser la possibilité réelle d’arrêter. Demander ensuite « Qu’aurais-tu eu envie de faire au prochain trimestre ? » et « À quel moment as-tu eu envie d’accélérer ? »

**Seuils de décision proposés**, à ajuster après la première séance. Viser cinq personnes sur six capables de vendre sans aide et d’expliquer leur résultat, aucune perte de réglage ou d’échéance par surprise, quatre sur six capables de citer une prochaine décision spontanée. Si les débutants réussissent mais que les habitués se contentent de valider la recommandation, travailler les arbitrages. Si les joueurs ont un plan et peinent à l’exécuter, travailler les commandes. Si tout fonctionne et qu’ils ne souhaitent pas continuer, travailler le renouvellement.

**Mon critère pour la prochaine démo.** À la fermeture du premier bilan, le joueur doit avoir une raison personnelle de jouer le trimestre suivant.

---

## Suivi (Claude)

| Priorité | Travail | État |
|---|---|---|
| P0 | Entrée de Bellandi | 0.10a21 : parc réconcilié, test d'interface. |
| P0 | Pauses et premier bilan | 0.10a21 : pause pendant un réglage, « Reprendre », premier bilan assuré. |
| P1 | Étude et premier résultat | 0.10a21 : trois lignes fixes au bureau d'études, bilan de Madeleine. Reste : « prévu et réalisé » côte à côte. |
| P1 | Toucher et navigation | 0.10a22 : bureau d'études en deux zones, lignes de 66 unités. Reste : les autres écrans, et l'essai sur tablette. |
| P1 | Premier choix et rythme | À faire : deux projets de départ, bandeau de routine, alerte récurrente. |
| P2 | Salon, rival et musée | À faire. |
| — | Fondation, troisième quartier | 0.10a21 : « Quel terrain remplacer ? ». |
