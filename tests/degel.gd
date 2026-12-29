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
	var c: Vector3 = Globe.LACS[0][0]
	for n in 20:
		if j.recit.actif:
			j.recit.passer()
			await dors(0.5)
	dit(j.eco.lacs.count(1) <= 1 and j.eco.lacs[0] == 0 and Globe.distance(j.ici, c) < 30.0, "partie d'essai au bord du lac gelé (%d ouverts)" % j.eco.lacs.count(1))
	j.ici = Globe.avancer(c, Globe.tangente(c), 2.0)
	await dors(0.5)
	j._acheter("balise")
	var haut := 0.0
	var bas := 9.0
	for n in 120:
		await dors(0.1)
		if not Globe.ouverts.is_empty():
			haut = maxf(haut, j.en_l_air)
			bas = minf(bas, Globe.ouverts[0][4])
	var l: Array = Globe.ouverts[0]
	dit(haut > 0.8 and j.en_l_air == 0.0, "la glace cède : Pousse tombe de %.1f m au plus, sans à-coup" % haut)
	dit(j._dans_l_eau and absf(j.pousse.position.length() - (Globe.RAYON + l[4] - Equipier.tirant(-1))) < 0.2, "l'eau est montée de %.1f m, il flotte" % (l[4] - bas))
	var b: Vector3 = j.eco.balises[-1]
	var pose := false
	for n in j.constructions.get_children():
		pose = pose or n.position.distance_to(Globe.point(b)) < 0.05
	dit(Globe.fond(b) <= 0.0 and pose, "la balise est sur la rive, son modèle aussi")
	# Un véhicule à roues reste au bord, l'aéroglisseur traverse.
	j.eco.achetes = 10
	for k in [4, 8]:
		j._deplacer(Globe.rive(l, Economie.BASE, 4.0))
		j.eco.conduire(k)
		j.eco.reserve = j.eco.capacite()
		j.avant = (c - j.ici * j.ici.dot(c)).normalized()
		var e := InputEventKey.new()
		e.physical_keycode = KEY_W
		e.keycode = KEY_W
		e.pressed = true
		Input.parse_input_event(e)
		var fond := 0.0
		for n in 20:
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
	dit(e2.lacs[0] == 1, "sauvé et rechargé : le lac est là")
	quit()
