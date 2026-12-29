## Les lacs : bien placés, la glace qui fond en gardant sa forme, l'eau pour Pousse et les drones, les canards, la sauvegarde.
## godot --headless -s tests/lacs.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()

func _dire(ok: bool, quoi: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", quoi])

func _essais() -> void:
	var e := Economie.new()
	var o := Economie.BASE
	_dire(hash(e.histoire.vestiges) == 2043590931, "les vestiges n'ont pas bougé")
	var lacs: Array = Globe.bassins.lacs
	var nb := 0
	var eau := 0
	for i in Globe.CASES:
		var r := Globe.rive_case(i)
		eau += int(r > 0.0)
	for k in lacs.size():
		var l: Dictionary = lacs[k]
		var c: Vector3 = l.centre
		var ok := true
		var bas := 99.0
		var haut := -99.0
		for f in l.fosses:
			ok = ok and Globe.lac_pres(f[0]) == k and absf(Globe.rive(f[0]) - f[1]) < 2.5 and l.niveau - Globe.hauteur(f[0]) > 0.4 and Globe.fond(f[0]) == 0.0 and absf(Globe.surface(f[0]) - l.niveau) < 0.01 and e.terrain_en(f[0]) == Economie.GLACE
			var q := Globe.au_sec(f[0], 2.0)
			var h := Globe.hauteur(q) - float(l.niveau)
			bas = minf(bas, h)
			haut = maxf(haut, h)
			ok = ok and Globe.rive(q) < -1.0 and Globe.montagne(q) < 1.0
		ok = ok and bas > -0.4 and haut < 1.6 and not l.fosses.is_empty()
		ok = ok and not Array(e.rochers).any(func(r): return Globe.rive(r) > -3.0) and not e.histoire.vestiges.any(func(v): return Globe.rive(v) > -20.0) and not e.arche.lieux.any(func(v): return Globe.rive(v.d) > -2.0)
		nb += int(ok)
		if not ok:
			print("   lac %d à %.0f m : rive de %.2f à %.2f" % [k, Globe.distance(o, c), bas, haut])
	_dire(nb == lacs.size(), "%d lacs bien creusés sur %d ; %.1f %% de la planète" % [nb, lacs.size(), eau * 100.0 / Globe.CASES])
	# La glace cède sous une balise, puis fond de proche en proche.
	var num := range(lacs.size()).filter(func(k): return lacs[k].etendue > 40.0)[0] as int
	var l: Dictionary = lacs[num]
	var c: Vector3 = l.fosses[0][0]
	e.puits.append(Globe.avancer(c, Globe.tangente(c), 4.0))
	e.balises.append(c)
	e._degeler(c)
	var vie := e._somme_vie
	_dire(e.lacs[num] == 1 and e.lacs.count(1) == 1 and e.lacs_neufs == [num] and Globe.fond(c) > 0.6, "une balise : l'eau apparaît (%.1f m), un seul lac entamé, %d blocs encore gelés sur %d" % [Globe.fond(c), e._fontes[num].size(), Globe.bassins.blocs[num].size()])
	_dire(Globe.rive(e.puits[0]) < -2.0 and e.deplaces.size() == 1 and e.balises[0] == c, "le puits est sur la rive, la balise flotte")
	var s := 0.0
	while e._fontes.has(num) and s < 400.0:
		e.avancer(0.5)
		s += 0.5
	var reste := 0
	for b in Globe.bassins.blocs[num]:
		reste += int(e.terrain[b] == Economie.GLACE)
	_dire(e.lac_libre(num) and reste == 0 and s > 20.0 and s < 200.0 and e._somme_vie > vie, "tout le lac a fondu en %.0f s (%.0f m²)" % [s, l.aire])
	_dire(e.lacs.count(1) == 1, "les autres sont toujours gelés")
	_dire(l.fosses.all(func(f): return Globe.fond(f[0]) > 0.4) and Globe.fond(Globe.au_sec(c, 2.0)) <= 0.05, "de l'eau partout, la rive est au sec")
	# Pousse et les drones y boivent.
	var bord := Globe.au_sec(c, 3.0)
	e.reserve = 0.0
	e.remplir(bord, 1.0)
	_dire(e.reserve > 5.0, "Pousse remplit son réservoir depuis la rive")
	e.puits.clear()
	e.reserve = 0.0
	e.remplir(Globe.au_sec(c, 14.0), 1.0)
	_dire(e.reserve == 0.0, "… mais pas de trop loin")
	var p := Planete.new()
	root.add_child(p)
	var debut := Time.get_ticks_msec()
	p.preparer(e)
	print("planète préparée en %d ms" % (Time.get_ticks_msec() - debut))
	debut = Time.get_ticks_usec()
	for n in 100:
		p.lacs.animer(0.06, c, true)
	print("lacs animés : %.2f ms par image" % ((Time.get_ticks_usec() - debut) / 100000.0))
	e.drones.clear()
	e._nouveau_drone()
	var v: Dictionary = e.drones[0]
	v.ici = Globe.avancer(c, Globe.tangente(c), 60.0)
	v.charge = 1
	var bu := Vector3.ZERO
	for n in 2000:
		e._piloter(0, 0.1)
		if v.etat == "boit":
			bu = v.ici
		elif bu != Vector3.ZERO:
			break
	_dire(bu != Vector3.ZERO and Globe.fond(bu) > 0.1 and v.charge == Economie.CHARGE_DRONE and not v.soif, "un drone à sec va boire au lac, puis repart plein")
	debut = Time.get_ticks_usec()
	for n in 1000:
		e.eau_proche(Globe.avancer(c, Globe.tangente(c), n * 0.3))
	print("point d'eau le plus proche : %.3f ms" % ((Time.get_ticks_usec() - debut) / 1e6))
	# Les canards sur l'eau, les autres au sec.
	for k in 8:
		e.arche.etats[k].etat = Arche.LIBRE
	e.vie.fill(1.0)
	var f := Faune.new()
	root.add_child(f)
	f.preparer(e, p)
	var hors := 0
	var noyes := 0
	for n in 3000:
		f.animer(bord, true, 0.05)
		for k in [3, 4, 5, 6]:
			for b in f._betes[k]:
				if k == 4 and Globe.fond(b.d) < 0.1:
					hors += 1
				elif k != 4 and Globe.fond(b.d) > 0.3:
					noyes += 1
	_dire(f._betes[4].size() >= 6 and hors == 0 and noyes == 0, "%d canards, tous sur l'eau ; les autres bêtes restent au sec (%d, %d)" % [f._betes[4].size(), hors, noyes])
	_dire(e.arche.habitat(4)[1], "les canards demandent un lac dégelé")
	# Rien ne se bâtit dessus, et la partie rechargée retrouve son lac.
	_dire(not e.terrain_libre(bord, 2.0) and not e.terrain_libre(c, 1.0) and e.refus_plante(0, c) != "", "on ne bâtit ni ne plante sur un lac, gelé ou non")
	e = Economie.new()
	_dire(Globe.gele.count(0) == 0, "une partie neuve : tous les lacs sont gelés")
	e._degeler(c)
	for n in 20:
		e.avancer(0.5)
	var geles := Globe.gele.count(0)
	var sauve := e.sauver(bord)
	var e2 := Economie.new()
	e2.charger(sauve)
	_dire(e2.lacs == e.lacs and Globe.gele.count(0) >= geles and e2.lacs_neufs.is_empty(), "partie rechargée à mi-dégel : %d blocs fondus, %d avant" % [Globe.gele.count(0), geles])
	# Un invité reçoit le terrain de l'hôte.
	e = Economie.new()
	e.suit = true
	for b in Globe.bassins.blocs[num]:
		e.terrain[b] = 0
	e._surveiller_lacs(0.8)
	_dire(e.lacs[num] == 1 and Globe.fond(c) > 0.6 and e.lacs_neufs == [num], "chez un invité, le même lac s'ouvre")
	# Un ancien village tout près : il n'y a pas de lac là.
	var e3 := Economie.new()
	e3.colonies.append(Globe.au_sec(c, 12.0))
	e3._fonder()
	sauve = e3.sauver(bord)
	e3 = Economie.new()
	e3.charger(sauve)
	_dire(e3.lacs[num] == 2 and Globe.rive(c) < -30.0 and absf(Globe.hauteur(c) - Globe.ondulation(c) - Globe.montagne(c)) < 0.01, "un village d'autrefois au bord de la glace n'est jamais inondé")
	# Toute la planète d'un coup.
	var t := Time.get_ticks_msec()
	e3 = Economie.new()
	e3.vie.fill(1.0)
	var toute := e3.sauver(bord)
	e3 = Economie.new()
	e3.charger(toute)
	print("tous les lacs ouverts au chargement : %d, en %d ms" % [e3.lacs.count(1), Time.get_ticks_msec() - t])
	t = Time.get_ticks_msec()
	var p2 := Planete.new()
	p2.depart = Economie.BASE
	p2.preparer(e3)
	print("planète préparée en %d ms" % (Time.get_ticks_msec() - t))
	var u := 0
	while not p2._chantiers.is_empty() and u < 9000:
		p2._affiner()
		u += 1
	print("détails des lacs lointains : %d images de plus" % u)
	var tri := 0
	for x in p2._tuiles:
		if x[1] is MeshInstance3D and x[1].get_child(0).mesh:
			tri += x[1].get_child(0).mesh.surface_get_array_index_len(0) / 3
	print("nappes : %d triangles pour toute la planète" % tri)
	p2.free()
	quit()
