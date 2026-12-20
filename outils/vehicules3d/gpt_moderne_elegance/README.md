# Motor Empire — Moderne et Élégance

Les deux séries comprennent chacune une citadine, une berline, un break, un coupé et un utilitaire. Les noms techniques n’ont pas d’accents. Les formes sont des interprétations de la planche, avec des faces arrière et des dimensions estimées. Les vitres et l’ouverture de toit sont opaques. La galerie et les éléments de carrosserie sont fixes.

## Catalogue autonome

Importer project.godot dans Godot 4.8, attendre l’import puis lancer avec F5. Flèches ou liste pour sélectionner, glisser à la souris pour tourner, molette pour zoomer. Les captures des aperçus proviennent de Blender.

## Dans le jeu

Copier glb/ dans res://assets/vehicules/ et peinture.gd dans res://assets/vehicules/. Ne pas écraser le project.godot du jeu. Exemple dans un Node3D après import :

```gdscript
const Peinture = preload("res://assets/vehicules/peinture.gd")

func _ready():
    var voiture = preload("res://assets/vehicules/glb/elegance_break.glb").instantiate()
    add_child(voiture)
    Peinture.teinter(voiture, Color("#682933"))
    Peinture.teinter(voiture, Color("#f4e3bf"), true)
```

Unités en mètres. Avant vers −X, verticale +Y, axe des essieux Z, origine au sol. Pivots Roue_AV_G, Roue_AV_D, Roue_AR_G et Roue_AR_D. Le matériau Tôle peinte commande la teinte principale. Pavillon ivoire est indépendant pour Élégance. Les dimensions du manifeste sont ordonnées longueur, largeur, hauteur.

Ni collision, ni animation intégrée, ni intégration automatique au configurateur. Prévoir des sprites ou des versions simplifiées pour une circulation dense.

## Contrôles à la racine du catalogue

```sh
godot --headless --import
godot --headless --script test_godot.gd
godot --headless --script test_catalogue.gd
```

Le pack complet ajoute blender/ avec les sources éditables, apercus/ et le générateur adapté de la flotte 1950. Pour régénérer un modèle dans une copie du pack, utiliser Blender 4.3.2 avec la commande suivante. Elle remplace le GLB, le fichier Blender et l’aperçu concernés.

```sh
blender -b -P generer.py -- moderne_break
```
