## Les commandes, sans écran : la marche, la vue qui tourne, la première personne, et la cendre épaisse.
##   godot --headless -s tests/commandes.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()

func touche(k: Key, oui: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = k
	e.keycode = k
	e.pressed = oui
	Input.parse_input_event(e)

func clic(oui: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = oui
	e.position = Vector2(400, 300)
	Input.parse_input_event(e)

func dors(s: float) -> void: await create_timer(s).timeout
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _essais() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await dors(1.5)
	var j = current_scene
	j.accueil.choisi.emit("neuve")
	await dors(0.5)
	j.recit.passer()
	await dors(0.5)
	j._utiliser_pont("porte")
	await dors(3.0)
	j = current_scene
	dit(j.accueil.visible, "du pont, la porte ramène à l'accueil")
	j.accueil.choisi.emit("neuve")
	await dors(0.5)
	j.recit.passer()
	await dors(0.5)
	j._utiliser_pont("capsule")
	await dors(5.0)
	j.recit.passer()
	await dors(2.0)
	j.ici = Globe.avancer(Economie.BASE, Vector3(1, 0, 0.4), 60.0)
	await dors(0.2)
	for f in [[KEY_W, "Z (avancer)"], [KEY_D, "D (droite)"], [KEY_A, "Q (gauche)"]]:
		var d: Vector3 = j.ici
		var a: Vector3 = j.avant
		touche(f[0], true)
		await dors(0.6)
		touche(f[0], false)
		var tourne := rad_to_deg(a.signed_angle_to(j.avant, j.ici))
		dit(Globe.distance(d, j.ici) > 1.0 and (absf(tourne) < 2.0 if f[0] == KEY_W else (tourne < -20.0 if f[0] == KEY_D else tourne > 20.0)), "%s : %.1f m, la vue tourne de %.0f degrés" % [f[1], Globe.distance(d, j.ici), tourne])
		await dors(0.2)
	var ici: Vector3 = j.ici
	clic(true)
	await dors(0.1)
	clic(false)
	dit(j.souris_prise, "premier clic : la souris tient la vue")
	clic(true)
	await dors(0.6)
	dit(j.force_jet > 0.5 and Globe.distance(ici, j.ici) < 0.05, "clic : l'eau coule, et Pousse ne bouge pas (%.2f m)" % Globe.distance(ici, j.ici))
	clic(false)
	var a2: Vector3 = j.avant
	j._tourner_vue(Vector2(300, 0))
	dit(a2.angle_to(j.avant) > 0.5, "souris : la vue tourne")
	if DisplayServer.get_name() != "headless":       # avec xvfb-run : la vraie capture de la souris
		clic(true)
		await dors(0.1)
		clic(false)
		await dors(0.3)
		var a4: Vector3 = j.avant
		for k in 10:
			var e := InputEventMouseMotion.new()
			e.relative = Vector2(30, 0)
			e.position = Vector2(400, 300)
			Input.parse_input_event(e)
		await dors(0.2)
		dit(a4.angle_to(j.avant) > 0.5, "souris capturée (%d) : dix petits gestes tournent la vue de %.0f degrés" % [Input.mouse_mode, rad_to_deg(a4.angle_to(j.avant))])
	touche(KEY_V, true)
	await dors(0.3)
	dit(j._en_premiere() and not j.pousse.visible and j._lance_vue.visible, "V : première personne")
	var a3: Vector3 = j.avant
	touche(KEY_D, true)
	await dors(0.5)
	touche(KEY_D, false)
	dit(absf(rad_to_deg(a3.angle_to(j.avant))) < 5.0, "première personne : D fait un pas de côté, la souris garde la vue")
	touche(KEY_TAB, true)
	await dors(0.3)
	dit(j.tablette.visible and not j._jouable(), "Tab : la souris est libre pour la tablette")
	var e: Economie = j.eco
	for debit in [0, 6, 12]:             # combien de secondes sur place avant que tout soit bu
		e.niveaux.debit = debit
		var t := {}
		for sol in [0, Economie.EPAISSE]:
			var d := Vector3.ZERO
			for k in e.terrain.size():
				d = Economie._centre_bloc(k)
				if Globe.distance(d, Economie.BASE) > 90.0 and Globe.autour(d, 3.0).keys().all(func(i): return e.terrain[Economie.bloc_de(i)] == sol and e.vie[i] + e.eau[i] == 0.0):
					break
			t[sol] = 0.0
			while e.vie[Globe.case_de(d)] + e.eau[Globe.case_de(d)] < 0.99 and t[sol] < 30.0:
				e.verser(d, 2.2, e.debit() * 0.05, false, false)
				t[sol] += 0.05
		dit(t[1] >= t[0] * 2.6 and t[1] >= 0.5 and t[1] < 4.6, "arrosoir niveau %d : cendre normale %.1f s, cendre épaisse %.1f s" % [debit, t[0], t[1]])
	quit()
