# Motor Empire — vision à long terme et feuille de route

Notes du 20 décembre 2026, d'après les échanges avec Jérôme et les propositions relayées de GPT. Rien de ce qui
suit n'est décidé au-delà de la démo et de la 0.10 : c'est la direction, pour que chaque choix technique la garde
possible.

## Périmètre commercial envisagé

*Revu le 31 décembre 2026 avec Jérôme : le jeu de base s'arrête en 1975 et compte trois paysages ; deux extensions couvrent la suite.*

| Produit | Contenu | Prix envisagé |
|---|---|---:|
| Démo | 1950–1960 | gratuit |
| Jeu de base | 1950–1975 ; villes tirées au sort sur trois paysages : côte (0.18a1), rivière et intérieur (0.18a2) | à revoir |
| Extension « Mondialisation » | 1976–1999 : usines à l'étranger, plateformes communes, rachat de concurrents, normes ; une usine qui ferme change son quartier | 6,99 € |
| Extension « Électrification » | 2000–2030 : batteries dont le prix baisse, bornes, aides publiques, nouveaux rivaux sans passé, usine de moteurs à reconvertir ; la loi change en cours de route | 6,99 € |

Chaque extension se commence à sa propre date, sans rejouer depuis 1950. Pas d'extension le jour de la sortie. Les autres pays
(tous les dessins à refaire) sont écartés.

L'essentiel de l'effort va à la période du jeu de base : c'est l'esprit de Car Tycoon et de l'esthétique de maquette miniature.
Prix : positionnement à revoir au moment de la sortie.

## Trois modes

- **Histoire d'un constructeur** : campagne en chapitres (I Reconstruction 1950–59, II Trente Glorieuses 1960–69,
  III Chocs pétroliers 1970–79, IV Bataille mondiale 1980–89, puis V à VIII dans les extensions). Une dynastie :
  le fondateur en 1950, la deuxième génération en 1975, la troisième en 2000 ; les personnages vieillissent, les
  anciens modèles rejoignent le musée. Chaque décennie atteinte se débloque en partie libre.
- **Partie libre** : ville (Côte d'Opale, bassin minier, métropole lilloise, grand port, ville frontalière), époque
  (états historiques de chaque ville, que la croissance urbaine fait ensuite évoluer), profil de départ, réglages.
- **Défis historiques** : scénarios de 20 à 90 minutes, médailles bronze, argent, or.

Contre la monotonie d'une longue campagne : la nature des décisions change (concevoir une voiture → gérer une
gamme → piloter des marques ; une concession → un réseau → des marchés) et la délégation devient indispensable.

## Ce que cela impose dès maintenant

- **Contenus rangés par époque** dans les données (véhicules et carrosseries, technologies, bâtiments et mobilier,
  personnages et portraits, événements, réglementations, paramètres économiques, scénarios), pour qu'une extension
  ajoute des fichiers sans toucher au jeu de base.
- **Sauvegardes compatibles** d'une version à l'autre (déjà la règle : `world.regles`, scénarios de référence).
- **Ville vivante** : croissance urbaine (0.9a9) liée à l'emploi, chantiers d'un an, états historiques prédéfinis
  par carte ; timelapse de la ville en fin de partie.

## Prochaine version : 0.10, l'ergonomie

Retrouver la simplicité de manipulation de Car Tycoon (la ville comme interface) avec la profondeur du moteur.

1. Ville quasi plein écran : colonne de gauche repliée en portrait et bulle, journal à la demande, bouton
   « Contempler ».
2. Un bâtiment par interlocuteur, avec sa petite fenêtre (personnage, 3 à 5 actions, propositions acceptables d'un
   clic) : mairie, agence de réclame, cabinet d'avocat, agence de détective, circuit d'essai, journal, syndicats.
3. Registre des établissements, avec « Voir sur la carte ».
4. Fenêtre d'usine : Produire, Moderniser, Agrandir, Personnel, avec les propositions du directeur d'usine.
5. Conception visuelle : grande voiture qu'on fait tourner (rendus 3D en 16 directions), couleurs, variantes,
   indicateurs simples, fiche technique en second plan.
6. Bureau du PDG illustré, objets cliquables (téléphone, journal, calendrier, grand livre, miniatures, carte
   murale, dossiers, trophées), qui évolue avec la réussite et les décennies.

Pour plus tard : écran d'accueil animé, musée commun à toutes les parties, timelapse de fin de partie, voitures
qu'on touche pour connaître marque, modèle et année.

## Faire vivre l'histoire de sa marque (idées retenues, avec ce qui existe déjà)

| Idée | Ce qui existe | Ce qu'il faudrait |
|---|---|---|
| Presse illustrée (« L'Écho de l'Automobile ») | journaliste, match de presse, chronique, gros titres (scandales) | une une par trimestre : titre, photo de la voiture du joueur, réclames des concurrents, résultats ; archives |
| Modèles mythiques | catalogue et musée, ventes cumulées, rallyes | étiquettes au musée (succès, icône sportive, fiabilité, échec, collection), séries anniversaire |
| Contrats institutionnels | commandes de flotte (maire, directrice) | cahiers des charges (Poste, taxis, police…), véhicules livrés visibles en ville avec leur livrée |
| Salon de l'automobile | offre « Salon » (grand stand) | scène dédiée : stand, modèles exposés, prototype, stands concurrents, réactions de la presse |
| Prototypes et concept-cars | — | prototype avant industrialisation : salon, essais, presse, abandon ou production |
| Usine modulaire | trois stades visibles, chantiers d'agrandissement | ateliers choisis (emboutissage, peinture, piste d'essai, cantine, embranchement ferroviaire…) |
| Concurrents qui ont une histoire | Montclair (prix), Adler (prestige) | renouvellement : faillites, fusions, rachats, nouveaux venus (Bellandi, Kingsley, Hoshida, Nordwerk) |
| Personnalité de la marque | réputation, image de marque | plusieurs axes (populaire, sportive, innovante, robuste…), marque secondaire |
| Profils de départ, histoire variable, uchronie | événements historiques datés (chronique) | réglages de partie libre |
| Multijoueur asynchrone | moteur par trimestre, déterministe | plus tard : à tour de rôle sur un même appareil d'abord |
| Extensions géographiques | — | après les décennies : American Dream, Rising Sun, Bella Italia… |

Principe directeur : chaque grande décision économique produit, autant que possible, une conséquence visible dans
la ville.

Ordre proposé : 0.10 ergonomie et presse illustrée (toutes deux de l'interface, sur des données qui existent) ;
0.11 contrats institutionnels visibles et modèles mythiques ; ensuite salon et prototypes.

## Sauvegardes, progression, faillite (proposition relayée, 20 décembre)

- Distinguer la sauvegarde d'une partie, la progression du joueur (décennies, cartes, scénarios, médailles,
  records, musée commun) et la faillite de l'entreprise.
- Gestionnaire de sauvegardes en fiches (miniature de la ville, date, trésorerie, valeur, classement, temps de
  jeu) : manuelles libres, automatiques tournantes par entreprise (4 trimestrielles, 3 annuelles), permanentes de
  début de décennie ou de chapitre, « suspendre et quitter ». Une nouvelle partie n'écrase jamais une campagne.
- Crise financière en étapes avec les personnages (fait en 0.9a9 : le compte à rebours du banquier) ; plus tard :
  restrictions bancaires, réunion de crise (banquier, avocat, directeur d'usine) avec ventes d'actifs, prêt de
  sauvetage, aide publique ; écran de faillite avec une de journal et bilan de carrière.
- Difficulté : délai avant faillite 8 / 4 / 2 trimestres ; mode « carrière de fer » (une seule sauvegarde, pas de
  retour) ; en partie libre, continuer après une faillite en reprenant une autre entreprise.
- Fait en 0.9a9 : l'automatique ne remplace plus le dernier état jouable par l'état final.
