# Adler — prompts pour les vraies voitures (remplacent les Minerva repeintes)

Cinq prompts complets, un par carrosserie, à coller tels quels dans GPT. Une image par voiture : c'est ce que
demandent les outils qui tirent un modèle 3D d'une image. Ensuite, comme pour les Minerva : image → modèle 3D →
fichier .glb (en mètres, l'avant vers −X, le haut vers +Y si l'outil le permet), puis `outils/vehicules3d/rendre_vehicules.gd`
en tire les planches de sprites du jeu.

Identité commune : la marque de prestige du jeu, bleu nuit profond et ivoire, chromes, lignes longues et basses.
Aucun logo réel, aucune marque existante.

---

## 1. Adler Berline (prestige, 1950)

```
Image de référence pour la modélisation 3D d'une voiture de jeu vidéo de gestion. Sujet : une grande berline de prestige européenne fictive de 1950, quatre portes, d'une marque imaginaire ; aucun logo, aucun texte, aucune plaque lisible, aucun emblème de marque existante. Style : réalisme miniature, comme une maquette de collection au 1/43 photographiée en studio ; esthétique rétro des années 1950, couleurs naturelles et sobres ; aucun style cartoon, aucune proportion exagérée, aucun rendu jouet. Carrosserie : longue et basse pour l'époque, capot très allongé, calandre verticale chromée à fins barreaux, ailes avant galbées qui se prolongent dans les portières, phares ronds, pare-chocs chromés épais, enjoliveurs chromés et pneus à flancs blancs, lunette arrière en deux parties. Peinture bicolore : bleu nuit profond (#26345A) pour le bas et les ailes, ivoire pour le pavillon, finition laquée avec reflets doux. Dimensions réalistes : environ 4,8 m de long, 1,8 m de large, 1,55 m de haut. Cadrage : la voiture entière et seule, vue de trois quarts avant gauche, légèrement en plongée (environ 30 degrés), centrée avec une marge tout autour ; fond uni gris clair neutre ; ombre douce au sol ; éclairage de studio diffus venant du haut à gauche. Pas de personnage, pas de décor, pas de route, pas de reflet de photographe, pas de texte.
```

## 2. Adler Coupé (sport de luxe)

```
Image de référence pour la modélisation 3D d'une voiture de jeu vidéo de gestion. Sujet : un coupé sport de luxe européen fictif de 1950, deux portes, d'une marque imaginaire ; aucun logo, aucun texte, aucune plaque lisible, aucun emblème de marque existante. Style : réalisme miniature, comme une maquette de collection au 1/43 photographiée en studio ; esthétique rétro des années 1950, couleurs naturelles et sobres ; aucun style cartoon, aucune proportion exagérée, aucun rendu jouet. Carrosserie : profil fastback fluide, capot long et pavillon bas, calandre verticale chromée à fins barreaux, ailes avant galbées, phares ronds, pare-chocs chromés fins, roues à rayons chromés ou enjoliveurs chromés et pneus à flancs blancs, petite lunette arrière ovale. Peinture bicolore : bleu nuit profond (#26345A) pour la caisse, ivoire pour le pavillon, finition laquée avec reflets doux. Dimensions réalistes : environ 4,5 m de long, 1,75 m de large, 1,4 m de haut. Cadrage : la voiture entière et seule, vue de trois quarts avant gauche, légèrement en plongée (environ 30 degrés), centrée avec une marge tout autour ; fond uni gris clair neutre ; ombre douce au sol ; éclairage de studio diffus venant du haut à gauche. Pas de personnage, pas de décor, pas de route, pas de reflet de photographe, pas de texte.
```

## 3. Adler Break (break de luxe)

```
Image de référence pour la modélisation 3D d'une voiture de jeu vidéo de gestion. Sujet : un break de luxe européen fictif de 1950, quatre portes et hayon, d'une marque imaginaire ; aucun logo, aucun texte, aucune plaque lisible, aucun emblème de marque existante. Style : réalisme miniature, comme une maquette de collection au 1/43 photographiée en studio ; esthétique rétro des années 1950, couleurs naturelles et sobres ; aucun style cartoon, aucune proportion exagérée, aucun rendu jouet. Carrosserie : même avant que la berline de prestige de la marque (capot long, calandre verticale chromée à fins barreaux, ailes avant galbées, phares ronds), arrière allongé à pavillon prolongé, panneaux latéraux arrière en bois verni encadré, galerie de toit chromée discrète, pare-chocs chromés, enjoliveurs et pneus à flancs blancs. Peinture : bleu nuit profond (#26345A), pavillon ivoire, bois couleur miel, finition laquée avec reflets doux. Dimensions réalistes : environ 4,8 m de long, 1,8 m de large, 1,6 m de haut. Cadrage : la voiture entière et seule, vue de trois quarts avant gauche, légèrement en plongée (environ 30 degrés), centrée avec une marge tout autour ; fond uni gris clair neutre ; ombre douce au sol ; éclairage de studio diffus venant du haut à gauche. Pas de personnage, pas de décor, pas de route, pas de reflet de photographe, pas de texte.
```

## 4. Adler Citadine (petite voiture chic)

```
Image de référence pour la modélisation 3D d'une voiture de jeu vidéo de gestion. Sujet : une petite citadine chic européenne fictive de 1950, deux portes, d'une marque de prestige imaginaire ; aucun logo, aucun texte, aucune plaque lisible, aucun emblème de marque existante. Style : réalisme miniature, comme une maquette de collection au 1/43 photographiée en studio ; esthétique rétro des années 1950, couleurs naturelles et sobres ; aucun style cartoon, aucune proportion exagérée, aucun rendu jouet. Carrosserie : compacte mais soignée, capot court, petite calandre verticale chromée à fins barreaux reprenant celle des grandes voitures de la marque, ailes arrondies, phares ronds, pare-chocs chromés fins, enjoliveurs chromés et pneus à flancs blancs, toit arrondi. Peinture bicolore : bleu nuit profond (#26345A) pour la caisse, ivoire pour le toit, finition laquée avec reflets doux. Dimensions réalistes : environ 3,9 m de long, 1,55 m de large, 1,45 m de haut. Cadrage : la voiture entière et seule, vue de trois quarts avant gauche, légèrement en plongée (environ 30 degrés), centrée avec une marge tout autour ; fond uni gris clair neutre ; ombre douce au sol ; éclairage de studio diffus venant du haut à gauche. Pas de personnage, pas de décor, pas de route, pas de reflet de photographe, pas de texte.
```

## 5. Adler Utilitaire (fourgonnette de livraison élégante)

```
Image de référence pour la modélisation 3D d'un véhicule de jeu vidéo de gestion. Sujet : une fourgonnette de livraison élégante européenne fictive de 1950, d'une marque de prestige imaginaire, du genre qu'utilisent les boutiques de luxe ; aucun logo, aucun texte, aucune inscription publicitaire, aucune plaque lisible, aucun emblème de marque existante. Style : réalisme miniature, comme une maquette de collection au 1/43 photographiée en studio ; esthétique rétro des années 1950, couleurs naturelles et sobres ; aucun style cartoon, aucune proportion exagérée, aucun rendu jouet. Carrosserie : avant identique à celui de la berline de la marque (capot long, calandre verticale chromée à fins barreaux, ailes avant galbées, phares ronds), cabine deux places, caisse arrière fermée à flancs lisses sans vitres et deux portes arrière, pare-chocs chromés, enjoliveurs et pneus à flancs blancs. Peinture : bleu nuit profond (#26345A), filet ivoire le long de la caisse, finition laquée avec reflets doux. Dimensions réalistes : environ 4,5 m de long, 1,75 m de large, 1,85 m de haut. Cadrage : le véhicule entier et seul, vue de trois quarts avant gauche, légèrement en plongée (environ 30 degrés), centré avec une marge tout autour ; fond uni gris clair neutre ; ombre douce au sol ; éclairage de studio diffus venant du haut à gauche. Pas de personnage, pas de décor, pas de route, pas de reflet de photographe, pas de texte.
```
