## Joueur robot : simule une partie sans écran et affiche le temps pour chaque étape.
## docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/robot.gd
extends SceneTree

func _init() -> void:
	var eco := Economie.new()
	var t := 0.0
	var pas := 0.5
	var paliers := [0.05, 0.1, 0.2, 0.3]
	var cx := 2.0
	var cy := 2.0
	while t < 4.0 * 3600.0 and paliers.size() > 0:
		# Le robot arrose la case grise la plus proche en balayant la grille.
		var i := _case_grise(eco, cx, cy)
		var but := Vector2((i % Economie.TAILLE) + 0.5, (i / Economie.TAILLE) + 0.5)
		var pos := Vector2(cx, cy).move_toward(but, 4.0 * pas)   # un joueur bouge la souris à 4 cases/s
		cx = pos.x
		cy = pos.y
		eco.arroser(cx, cy, eco.rayon_arrosoir(), eco.debit(), pas)
		eco.avancer(pas)
		for id in ["arroseur", "rendement", "debit", "rayon"]:
			while eco.acheter(id):
				pass
		t += pas
		if eco.planete_vivante() >= paliers[0]:
			print("Planète vivante %d %% en %d min (sève/s %.1f, niveaux %s)" % [int(paliers[0] * 100), int(t / 60.0), eco.production(), eco.niveaux])
			paliers.pop_front()
	if paliers.size() > 0:
		print("Pas atteint en 4 h : %d %%" % int(eco.planete_vivante() * 100))
	quit()

func _case_grise(eco: Economie, cx: float, cy: float) -> int:
	var meilleur := 0
	var dmin := INF
	for i in eco.vie.size():
		if eco.vie[i] < 1.0:
			var d := Vector2(i % Economie.TAILLE, i / Economie.TAILLE).distance_squared_to(Vector2(cx, cy))
			if d < dmin:
				dmin = d
				meilleur = i
	return meilleur
