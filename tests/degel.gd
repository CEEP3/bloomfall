## Une glace qui cède sous les pieds de Pousse, dans une vraie partie.   godot --headless -s tests/degel.gd -- --essai=lacs
extends SceneTree

func _init() -> void: _essais.call_deferred()

func dors(s: float) -> void: await create_timer(s).timeout
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _essais() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await dors(3.0)
	var j = current_scene
	j._choix_accueil("continuer")
	await dors(6.0)
	j = current_scene
	j.recit.passer()
	await dors(1.0)
	for n in 20:
		if j.recit.actif:
			j.recit.passer()
			await dors(0.5)
	var l: Dictionary = Essai.plus_proche_lac()
	var num: int = Globe.bassins.lacs.find(l)
	var c: Vector3 = l.fosses[0][0]
	dit(j.eco.lacs[num] == 0 and Globe.rive(j.ici) > -6.0 and Globe.fond(j.ici) == 0.0, "partie d'essai au bord du lac gelé (rive à %.1f m, %d ouverts)" % [-Globe.rive(j.ici), j.eco.lacs.count(1)])
	j._deplacer(c)
	await dors(0.5)
	dit(absf(j.pousse.position.length() - Globe.RAYON - l.niveau) < 0.3, "Pousse marche sur la glace")
	j._acheter("balise")
	var haut := 0.0
	for n in 40:
		await dors(0.05)
		haut = maxf(haut, j.en_l_air)
	dit(haut > 0.4 and j.en_l_air == 0.0, "la glace cède : Pousse tombe de %.1f m, sans à-coup" % haut)
	dit(j._dans_l_eau and absf(j.pousse.position.length() - (Globe.RAYON + l.niveau - Equipier.tirant(-1))) < 0.2, "il flotte")
	var b: Vector3 = j.eco.balises[-1]
	var pose := false
	for n in j.constructions.get_children():
		pose = pose or n.position.distance_to(Globe.pose(b, 0.25)) < 0.05
	dit(pose and b.distance_to(c) < 0.01, "la balise flotte au même endroit")
	for n in 240:
		await dors(0.5)
		if j.eco.lac_libre(num):
			break
	dit(j.eco.lac_libre(num) and l.fosses.all(func(f): return Globe.fond(f[0]) > 0.4), "tout le lac a fondu de lui-même")
	# Un véhicule à roues reste au bord, l'aéroglisseur traverse.
	j.eco.achetes = 10
	for k in [4, 8]:
		j._deplacer(Globe.au_sec(c, 4.0))
		j.eco.conduire(k)
		j.eco.reserve = j.eco.capacite()
		j.avant = (c - j.ici * j.ici.dot(c)).normalized()
		var e := InputEventKey.new()
		e.physical_keycode = KEY_W
		e.keycode = KEY_W
		e.pressed = true
		Input.parse_input_event(e)
		var fond := 0.0
		for n in 60:
			await dors(0.05)
			fond = maxf(fond, Globe.fond(j.ici))
		e = e.duplicate()
		e.pressed = false
		Input.parse_input_event(e)
		await dors(0.2)
		dit((fond < 0.7) == (k == 4), "%s : %.1f m d'eau sous lui au plus" % [Economie.VEHICULES[k].nom, fond])
	var sauve: Dictionary = j.eco.sauver(j.ici)
	var e2 := Economie.new()
	e2.charger(sauve)
	dit(e2.lacs[num] == 1, "sauvé et rechargé : le lac est là")
	quit()
