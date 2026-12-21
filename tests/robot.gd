## Joueur robot : simule une partie sans écran et affiche le temps de chaque étape.
## docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/robot.gd
## Il marche en spirale autour de la base, retourne à l'eau quand il est à sec, et achète dès qu'il peut.
extends SceneTree

const DUREE := 2.0 * 3600.0

func _init() -> void:
	var globe_ok := _verifier_globe()
	var eco := Economie.new()
	var ici := Economie.BASE
	var t := 0.0
	var pas := 0.25
	var angle := 0.0
	var ecart := 3.0
	var retour := false
	var releve := 600.0
	var achats := 0
	while t < DUREE:
		var but := _spirale(ecart, angle)
		if eco.reserve <= 0.01:
			retour = true
		if retour:
			but = eco.eau_proche(ici)
			eco.remplir(ici, pas)
			if eco.reserve >= eco.capacite() * 0.99:
				retour = false
		var reste := Globe.distance(ici, but)
		var m := minf(eco.vitesse() * pas, reste)
		if reste > 0.01:
			ici = Globe.avancer(ici, (but - ici * ici.dot(but)).normalized(), m)
		if not retour and reste < 1.0:
			# Il ralentit s'il le faut pour que la terre boive assez.
			eco.arroser(ici, pas)
			var allure := minf(eco.vitesse(), eco.rayon_arrosoir() * 1.6 * eco.debit())
			angle += allure * pas / ecart
			if angle > TAU:
				angle -= TAU
				ecart += eco.rayon_arrosoir() * 1.6
		eco.avancer(pas)
		for id in ["portee", "rendement", "rayon", "debit", "reservoir", "vitesse"]:
			if eco.acheter(id, ici):
				achats += 1
		if Globe.distance(ici, eco.eau_proche(ici)) > 25.0 and eco.acheter("puits", ici):
			achats += 1
		var libre := true
		for a in eco.arroseurs:
			if Globe.distance(a, ici) < eco.portee_arroseur() * 1.7:
				libre = false
		if libre and not retour and eco.acheter("arroseur", ici):
			achats += 1
		t += pas
		if t >= releve:
			print("%3d min : planète %.2f %%, %d cases vertes, %.1f sève/s, %d achats %s" % [int(t / 60.0),
				eco.planete_vivante() * 100.0, eco.cases_vertes(), eco.production(), achats, eco.niveaux])
			releve += 600.0
	quit(0 if globe_ok else 1)

func _spirale(ecart: float, angle: float) -> Vector3:
	return Globe.avancer(Economie.BASE, Vector3(cos(angle), 0, sin(angle)), ecart)

## Chaque case retrouve son propre numéro, et les zones ne font pas de trou aux bords des faces.
func _verifier_globe() -> bool:
	var ok := true
	for i in range(0, Globe.CASES, 37):
		if Globe.case_de(Globe.centre(i)) != i:
			ok = false
	for d in [Vector3(1, 1, 0.1).normalized(), Vector3(1, 1, 1).normalized()]:
		var z := Globe.autour(d, 10.0)
		for i in z:
			if absf(Globe.distance(d, Globe.centre(i)) - z[i]) > 2.5:
				ok = false
		if z.size() < 80:
			ok = false
	# Une sauvegarde rechargée redonne la même planète.
	var a := Economie.new()
	for k in 40:
		a.arroser(Economie.BASE, 0.25)
		a.avancer(0.25)
	var b := Economie.new()
	b.charger(a.sauver(Economie.BASE))
	if absf(a.planete_vivante() - b.planete_vivante()) > 1e-6 or a.planete_vivante() <= 0.0:
		ok = false
	print("Vérifications du globe et de la sauvegarde : ", "OK" if ok else "ÉCHEC")
	return ok
