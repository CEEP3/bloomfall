## Les montagnes : à leur place, praticables, loin de ce qui existait déjà.   godot --headless -s tests/relief.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()

func _dire(ok: bool, quoi: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", quoi])

func _essais() -> void:
	var eco := Economie.new()
	var o := Economie.BASE
	_dire(eco.histoire.vestiges.all(func(v): return Globe._brute(v) == 0.0), "aucun vestige sous une montagne")
	var plat := true
	for k in 200:
		plat = plat and Globe._brute(Globe.avancer(o, Vector3.RIGHT.rotated(o, k * 2.4), 38.0 * sqrt(k / 200.0))) == 0.0
	_dire(plat, "le camp reste plat")
	for m in Globe.MONTS:
		var haut := 0.0
		var raide := 0.0
		for k in 1500:
			var d := Globe.avancer(m[0], Globe.tangente(m[0]).rotated(m[0], k * 2.39996), m[1] * sqrt(k / 1500.0))
			haut = maxf(haut, Globe.montagne(d))
			raide = maxf(raide, Globe.pente(d))
		_dire(haut > m[2] * 0.6 and raide < 2.6, "montagne à %.0f m du QG : %.0f m de haut, pente la plus raide %.2f" % [Globe.distance(o, m[0]), haut, raide])
	# Un village d'une ancienne partie, en plein sur la montagne : le sol y reste comme avant.
	var c: Vector3 = Globe.MONTS[0][0]
	var avant := Globe.hauteur(c) - Globe.montagne(c)
	eco.colonies.append(c)
	_dire(eco.garder_plat() and is_equal_approx(Globe.hauteur(c), avant), "un ancien village garde son sol")
	_dire(Globe.montagne(Globe.avancer(c, Globe.tangente(c), 60.0)) > 1.0, "la montagne reprend plus loin")
	eco.colonies.clear()
	_dire(eco.garder_plat() and Globe.plats.is_empty(), "une partie neuve a toutes ses montagnes")
	# Les nouveaux villages se posent au pied, jamais dessus.
	eco.vie.fill(1.0)
	var bon := true
	for k in 14:
		var d := eco._lieu_colonie()
		if d == Vector3.ZERO:
			break
		eco.colonies.append(d)
		bon = bon and Globe._brute(d) <= 0.5
	_dire(bon and eco.colonies.size() > 8 and not eco.garder_plat(), "%d nouveaux villages, tous sur du plat" % eco.colonies.size())
	# Une vieille partie couverte de villages, posés sans rien savoir des montagnes : pas de falaise à leur porte.
	eco.colonies.clear()
	var r := 24.0
	while r < 450.0 and eco.colonies.size() < Economie.MAX_COLONIES:
		for j in 12:
			var d := Globe.avancer(o, Vector3.RIGHT.rotated(o, j * TAU / 12.0 + r), r)
			if not eco.au_centre(d, 10.0) and not eco.histoire.occupe(d, 24.0) and eco.colonies.all(func(q): return Globe.distance(d, q) > 55.0) and eco.colonies.size() < Economie.MAX_COLONIES:
				eco.colonies.append(d)
		r += 7.0
	eco.garder_plat()
	var pire := 0.0
	for q in Globe.plats:
		for k in 40:
			pire = maxf(pire, Globe.pente(Globe.avancer(q, Globe.tangente(q).rotated(q, k * 2.4), 30.0 * sqrt(k / 40.0))))
	print("%d villages, dont %d sur une montagne, pente la plus raide à moins de 30 m : %.2f" % [eco.colonies.size(), Globe.plats.size(), pire])
	_dire(pire < 0.6, "les anciens villages restent habitables")
	for m in Globe.MONTS.slice(0, 3):
		var haut := 0.0
		for k in 1500:
			haut = maxf(haut, Globe.montagne(Globe.avancer(m[0], Globe.tangente(m[0]).rotated(m[0], k * 2.39996), m[1] * sqrt(k / 1500.0))))
		print("   montagne restante : %.0f m" % haut)
	eco.colonies.clear()
	eco.garder_plat()
	var t := Time.get_ticks_usec()
	for k in 20000:
		Globe.hauteur(Vector3(sin(k), cos(k), sin(k * 1.7)).normalized())
	print("hauteur : %.2f µs" % ((Time.get_ticks_usec() - t) / 20000.0))
	var pl := Planete.new()
	t = Time.get_ticks_msec()
	pl.eco = eco
	pl.preparer(eco)
	print("planète préparée en %d ms" % (Time.get_ticks_msec() - t))
	pl.free()
	quit()
