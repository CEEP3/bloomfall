# Bloomfall

Jeu incrémental en 3D : reverdir une planète morte, d'abord à la main, puis avec des machines, et enfin avec des
colons. Studio CEEP3, moteur Godot 4.8. Proposition et fiche : dépôt Studio (`jeux/bloomfall.md`).

## Jouer
- Version web : <https://serveur.tail43c9a7.ts.net/bloomfall/> (après fusion sur `main`).
- Windows : `Bloomfall.exe` sur la même adresse (un seul fichier).

## Fabriquer (serveur CEEP3)
```sh
docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless --import
docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless --export-release "Web" build/web/index.html
docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/robot.gd   # joueur robot
```

## Organisation
- `scripts/economie.gd` : toute la logique (sans affichage), utilisée aussi par le joueur robot.
- `scripts/main.gd` : la 3D, le robot Pousse et l'interface.
- Ressources extérieures : uniquement CC0, listées dans `CREDITS.md`.
