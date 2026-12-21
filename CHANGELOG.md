# Journal des versions

## Lot 1 (en cours)
- **Écran de jeu épuré** (demande du patron humain) : plus de panneau permanent. La **tablette** (Tab) montre la sève et
  pose puits et arroseurs. Le **QG**, à la capsule (E), vend les améliorations et mesure la planète : le pourcentage
  n'est relevé qu'à chaque visite, avec le progrès depuis la précédente. En jeu, il ne reste que la jauge d'eau.
- **Planète ronde** : un globe de 393 216 cases (environ 1 885 m de tour) remplace la carte plate de 40 × 40. Relief,
  rochers, horizon courbe ; la molette recule jusqu'à voir toute la planète depuis l'espace.
- L'eau compte : le réservoir de Pousse se vide, on le remplit à la capsule ou à un puits que l'on creuse sur place.
- L'herbe pousse en 100 secondes environ après l'arrosage. Brins qui ondulent au vent, fleurs.
- 8 améliorations (jet, réservoir, largeur, vitesse, herbe plus riche, puits, arroseurs, portée des arroseurs). Les
  puits et les arroseurs se posent là où se trouve Pousse.
- Rythme mesuré par le joueur robot : voir la pull request.
- Les parties de l'ancienne carte plate ne sont pas reprises (nouvelle sauvegarde).
- Première base : planète Cendre 40 × 40 en 3D, robot Pousse qui suit la souris, arrosoir (maintenir le clic),
  la cendre devient terre puis herbe, sève produite par l'herbe, 4 améliorations (arrosoir plus large, plus d'eau,
  herbe plus riche, arroseur automatique), jauge « planète vivante », ciel qui passe du gris au bleu, sauvegarde
  automatique et gains hors ligne (12 h au plus), joueur robot (`tests/robot.gd`).
- Capture d'écran automatique (`godot --rendering-driver opengl3 -- capture fichier.png`, dans xvfb), brins d'herbe
  invisibles sur la cendre, capsule-base du Semeur (réservoir, établi, antenne) et message d'introduction.
