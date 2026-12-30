# Bloomfall

Jeu incrémental en 3D : reverdir une planète morte, d'abord à la main, puis avec des machines, et enfin avec des
colons. Studio CEEP3, moteur Godot 4.8. Proposition et fiche : dépôt Studio (`jeux/bloomfall.md`).

## Jouer
- Version web : <https://serveur.tail43c9a7.ts.net/bloomfall/> (après fusion sur `main`).
- Windows : `Bloomfall-Installer.exe` sur la même adresse (icône sur le bureau, menu Démarrer, désinstallation ; sans droits
  administrateur ; `outils/installateur/`). `Bloomfall.exe`, le jeu seul sans installation, reste à la même adresse.

## Fabriquer (serveur CEEP3)
```sh
docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless --import
docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless --export-release "Web" build/web/index.html
docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/robot.gd   # joueur robot
```

## Organisation
- `scripts/globe.gd` : la géométrie de la planète (cases, distances, déplacements) et son relief (`MONTS` : les montagnes).
- `donnees/bassins.res` : la forme des lacs, tirée des plaques de glace. À refaire seulement si la glace, les montagnes ou les rochers changent : mode d'emploi en tête de `outils/lacs.py`.
- `scripts/economie.gd` : toute la logique (sans affichage), utilisée aussi par le joueur robot.
- `scripts/planete.gd` : le sol, l'herbe, les fleurs et les rochers (`shaders/`).
- `scripts/rendu.gd` : ce qui embellit l'image (relief, ciel qui éclaire, miroir, rais, pétales, flou, couleurs), selon la qualité.
- `scripts/main.gd` : caméra, ciel, robot Pousse, constructions et interface.
- Capture d'écran : `xvfb-run -a godot --rendering-driver opengl3 --path . -- capture image.png [recul]`
  (recul 18 = près de Pousse, 900 = depuis l'espace).
- Ressources extérieures : uniquement CC0, listées dans `CREDITS.md`.

## Jouer à plusieurs
`serveur/equipage.js` (Node, une seule dépendance : `ws`) relie les joueurs par code et passe leurs messages ; il ne garde rien.
Dans le conteneur, Caddy lui confie `/equipage`. La planète vit chez l'hôte (`scripts/equipage.gd`) ; les invités en ont une copie
que l'hôte corrige en continu. Essai automatique avec trois copies du jeu : `tests/equipe.gd`.

Essais sans écran : `tests/robot.gd` (une partie complète), `tests/population.gd` (les colons), `tests/commandes.gd` (les commandes), `tests/arcade.gd` (les quatre jeux),
`tests/jardin.gd` (la carte postale du jardin : `-- /cap/x.png` pour en enregistrer l'image).

## Jardins des amis (compte joueur du studio)
Le jeu se connecte au compte joueur commun du studio (PocketBase du serveur, `scripts/compte.gd`) et y range la carte postale du
jardin. Code serveur : `serveur/pb_migrations/1796800000_bloomfall_jardins.js` (collection fermée `bloomfall_jardins`, une carte par
compte) et `serveur/pb_hooks/bloomfall*.js` (routes `/api/bloomfall/…` : envoyer_carte, ma_carte, amis, jardin, ajouter_ami,
retirer_ami, offrir, ouvrir_cadeaux ; on ne voit la carte que des joueurs qui nous ont ajouté comme ami).
Cadeaux entre amis (`scripts/cadeaux.gd`, collection fermée `bloomfall_cadeaux` de
`serveur/pb_migrations/1796900000_bloomfall_cadeaux.js`) : graines rares, coup d'arrosoir ou bouture d'une espèce plantée (`bouture_0` à `bouture_4`, l'échange d'espèces du lot 2), un par ami toutes les 20 heures, seulement à qui nous a ajouté. Le déployeur du serveur les copie dans PocketBase
après fusion. Essais contre un PocketBase **d'essai** (port 8190) : `serveur/outils/essai-jardins.mjs`,
`serveur/outils/essai-cadeaux.mjs` et `tests/compte.gd` ; logique des cadeaux seule : `tests/cadeaux.gd`.

Écran des amis de bout en bout, contre un PocketBase d'essai (jamais celui du serveur) : `tests/amis.gd`.

Essayer sans tout rejouer : `?essai=colons` à l'adresse d'une préversion (ou `-- --essai=colons`) ouvre une partie à part, juste avant
l'arrivée des colons ; `?essai=villages`, juste avant la cendre profonde ; `?essai=montagnes` et `?essai=lacs`, au pied d'un massif et au bord d'un lac encore gelé (`scripts/essai.gd`).
Mesurer la durée du jeu : `tests/robot.gd -- fin` joue jusqu'à l'Arbre-Monde (environ 4 h de jeu, 5 min d'essai).

## Publier une version
Changer `config/version` dans `project.godot` à chaque mise à jour visible : le jeu compare ce numéro à `version.json` (fait par le
Dockerfile) et prévient les joueurs. La musique se refait avec `outils/musique/faire.sh`.
