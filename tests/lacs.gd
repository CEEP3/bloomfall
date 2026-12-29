## Les lacs : bien placés, la glace qui cède, l'eau pour Pousse et les drones, les canards, la sauvegarde.   godot --headless -s tests/lacs.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()

func _dire(ok: bool, quoi: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", quoi])

func _essais() -> void:
	var e := Economie.new()
	var o := Economie.BASE
	_dire(hash(e.histoire.vestiges) == 2043590931, "les vestiges n'ont pas bougé")
	for k in Globe.LACS.size():
		var l: Array = Globe.LACS[k]
		var c: Vector3 = l[0]
		var moyenne := 0.0
		var bas := 99.0
		var haut := -99.0
		var ok := e.terrain_en(c) == Economie.GLACE and not e._fondu(k)
		for j in 24:
			var q := Globe.rive(l, Globe.avancer(c, Globe.tangente(c).rotated(c, j * TAU / 24.0), 5.0), 2.0)
			var h := Globe.hauteur(q)
			moyenne += h / 24.0
			bas = minf(bas, h)
			haut = maxf(haut, h)
			ok = ok and Globe.montagne(Globe.avancer(c, Globe.tangente(c).rotated(c, j * TAU / 24.0), l[1] * 1.2 + 10.0)) <= 0.0
		ok = ok and not Array(e.rochers).any(func(r): return Globe.distance(r, c) < l[1] * 1.2 + 2.0) and not e.histoire.vestiges.any(func(v): return Globe.distance(v, c) < l[1] + 22.0) and not e.arche.lieux.any(func(v): return Globe.distance(v.d, c) < l[1] * 1.2)
		for j in k:
			ok = ok and Globe.distance(c, Globe.LACS[j][0]) > 70.0
		_dire(ok and absf(moyenne - l[2]) < 0.9, "lac %d à %.0f m : rayon %.0f, eau à %.2f, rive de %.2f à %.2f (moyenne %.2f)" % [k, Globe.distance(o, c), l[1], l[2], bas, haut, moyenne])
	# La glace cède sous une balise.
	var c: Vector3 = Globe.LACS[0][0]
	var avant := Globe.hauteur(c)
	e.puits.append(Globe.avancer(c, Globe.tangente(c), 4.0))
	e._degeler(Globe.avancer(c, Globe.tangente(c), 12.0))
	var vie := e._somme_vie
	for n in 30:
		e.avancer(0.1)
	e.avancer(3.0)
	_dire(e.lacs[0] == 1 and e.lacs.count(1) == 1 and e.lacs_neufs == [0], "une balise à 12 m du milieu : le lac s'ouvre, et lui seul")
	_dire(e._somme_vie > vie + 120.0 and Globe.distance(e.puits[0], c) > Globe.LACS[0][1] * 0.8 and e.deplaces.size() >= 1, "l'eau compte comme vivante, le puits est sur la rive")
	var p := Planete.new()
	root.add_child(p)
	e.lacs_neufs.clear()
	var debut := Time.get_ticks_msec()
	p.preparer(e)
	print("planète préparée sans lac en %d ms" % (Time.get_ticks_msec() - debut))
	e.lacs_neufs.append(0)
	var images := 0
	var pire := 0
	while images < 2000 and Globe.ouverts.is_empty():
		var u := Time.get_ticks_usec()
		p._creuser()
		pire = maxi(pire, Time.get_ticks_usec() - u)
		images += 1
	var creux := avant - Globe.hauteur(c)
	_dire(Globe.ouverts.size() == 1 and creux > 1.2, "cuvette creusée en %d images (la plus longue : %.1f ms), profonde de %.1f m" % [images, pire / 1000.0, creux])
	var l: Array = Globe.ouverts[0]
	_dire(Globe.fond(c) < 0.05, "d'abord vide…")
	for n in 200:
		p.lacs.animer(0.1, c, true)
	_dire(absf(l[4] - l[2]) < 0.01 and Globe.fond(c) > 1.2 and Globe.fond(Globe.rive(l, Globe.avancer(c, Globe.tangente(c), 3.0), 1.5)) <= 0.0, "… puis pleine : %.1f m d'eau au milieu, la rive est au sec" % Globe.fond(c))
	# Pousse et les drones y boivent.
	var bord := Globe.rive(Globe.LACS[0], Economie.BASE, 3.0)
	e.reserve = 0.0
	e.remplir(bord, 1.0)
	_dire(e.reserve > 5.0, "Pousse remplit son réservoir depuis la rive")
	e.drones.clear()
	e.puits.clear()
	e._nouveau_drone()
	var v: Dictionary = e.drones[0]
	v.ici = Globe.avancer(c, Globe.tangente(c), 40.0)
	v.charge = 1
	var bu := Vector3.ZERO
	for n in 2000:
		e._piloter(0, 0.1)
		if v.etat == "boit":
			bu = v.ici
		elif bu != Vector3.ZERO:
			break
	_dire(bu != Vector3.ZERO and not Globe.lac_en(bu, 0.5).is_empty() and v.charge == Economie.CHARGE_DRONE and not v.soif, "un drone à sec va boire au lac, puis repart plein")
	# Les canards sur l'eau, les autres au sec.
	for k in 8:
		e.arche.etats[k].etat = Arche.LIBRE
	e.vie.fill(1.0)
	var f := Faune.new()
	root.add_child(f)
	f.preparer(e, p)
	var ici := Globe.rive(l, Economie.BASE, 4.0)
	var hors := 0
	var noyes := 0
	for n in 3000:
		f.animer(ici, true, 0.05)
		for k in [3, 4, 5, 6]:
			for b in f._betes[k]:
				if k == 4 and Globe.fond(b.d) < 0.1:
					hors += 1
				elif k != 4 and Globe.fond(b.d) > 0.3:
					noyes += 1
	_dire(f._betes[4].size() >= 6 and hors == 0 and noyes == 0, "%d canards, tous sur l'eau ; les autres bêtes restent au sec (%d, %d)" % [f._betes[4].size(), hors, noyes])
	_dire(e.arche.habitat(4)[1], "les canards demandent un lac dégelé")
	# Rien ne se bâtit dessus, et la partie rechargée retrouve son lac.
	_dire(not e.terrain_libre(bord, 1.0) and not e.terrain_libre(c, 1.0) and e.refus_plante(0, c) != "", "on ne bâtit ni ne plante sur un lac, gelé ou non")
	var e2 := Economie.new()
	_dire(Globe.ouverts.is_empty(), "une partie neuve : tous les lacs sont gelés")
	var sauve := e.sauver(ici)
	e2.charger(sauve)
	_dire(e2.lacs == e.lacs or e2.lacs.count(1) > 0, "partie rechargée : %d lacs ouverts" % e2.lacs.count(1))
	# Un ancien village tout près : sa glace ne bouge pas.
	var e3 := Economie.new()
	e3.colonies.append(Globe.avancer(Globe.LACS[1][0], Globe.tangente(Globe.LACS[1][0]), 25.0))
	e3._fonder()
	e3.ouvrir_lac(1)
	_dire(e3.lacs[1] == 2, "un village au bord de la glace n'est jamais inondé")
	# Toute la planète d'un coup.
	var t := Time.get_ticks_msec()
	e3 = Economie.new()
	e3.vie.fill(1.0)
	var toute := e3.sauver(ici)
	e3 = Economie.new()
	e3.charger(toute)
	print("tous les lacs ouverts au chargement : %d, en %d ms" % [e3.lacs.count(1), Time.get_ticks_msec() - t])
	t = Time.get_ticks_msec()
	var p2 := Planete.new()
	p2.depart = Economie.BASE
	p2.preparer(e3)
	print("planète préparée avec %d lacs en %d ms" % [Globe.ouverts.size(), Time.get_ticks_msec() - t])
	var u := 0
	while not p2._chantiers.is_empty() and u < 9000:
		p2._creuser()
		u += 1
	print("détails des lacs lointains : %d images de plus" % u)
	p2.free()
	quit()
