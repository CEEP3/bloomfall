## Mesure le coût des calculs du jeu (en millisecondes), sans écran.
extends SceneTree

func _init() -> void:
	var eco := Economie.new()
	eco.niveaux.rayon = 2
	for k in 400:
		eco.reserve = 30.0
		eco.arroser(Globe.avancer(Economie.BASE, Vector3(cos(k * 0.61), 0, sin(k * 0.61)), 1.1 * sqrt(k)), 1.0)
	for k in 30:
		eco.seve = 1e12
		eco.acheter("arroseur", Globe.avancer(Economie.BASE, Vector3(cos(k), 0, sin(k)), 40.0 + 6.0 * k))
	eco.niveaux.portee = 4
	eco.seve = 1e12
	eco.acheter("portee")
	for k in 40:
		eco.avancer(0.25)
	var pire := 0.0
	var total := 0
	for k in 300:
		var t := Time.get_ticks_usec()
		eco.avancer(1.0 / 60.0)
		t = Time.get_ticks_usec() - t
		total += t
		pire = maxf(pire, t / 1000.0)
	print("logique, 30 arroseurs : moyenne %.2f ms par image, pire %.1f ms" % [total / 300000.0, pire])
	var u := Time.get_ticks_usec()
	eco.arroser(Economie.BASE, 0.016)
	print("arroser : %.2f ms" % ((Time.get_ticks_usec() - u) / 1000.0))
	u = Time.get_ticks_usec()
	eco.sauver(Economie.BASE)
	print("sauver : %.1f ms" % ((Time.get_ticks_usec() - u) / 1000.0))
	for k in 600:
		eco.plantes.append({"e": k % 5, "d": Globe.avancer(Economie.BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 5.0 * sqrt(k)), "age": 500.0, "cadeau": true})
	u = Time.get_ticks_usec()
	for e in 5:
		eco.places_foret(e, Economie.BASE)
	print("tablette, places pour 5 forêts, 600 plantes : %.1f ms" % ((Time.get_ticks_usec() - u) / 1000.0))
	var pl := Planete.new()
	pl.preparer(eco)
	pl._centre = Economie.BASE
	u = Time.get_ticks_usec()
	pl._montrer_plantes(1.0)
	print("replacer 600 plantes : %.1f ms" % ((Time.get_ticks_usec() - u) / 1000.0))
	pl.free()
	u = Time.get_ticks_usec()
	var s := Sons.new()
	s._ready()
	print("fabriquer les sons : %.0f ms" % ((Time.get_ticks_usec() - u) / 1000.0))
	s.free()
	var p := Planete.new()
	p.eco = eco
	if true:
		p.mesurer_herbe()
	p.free()
	quit()
