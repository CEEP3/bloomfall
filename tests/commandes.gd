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

func tape(k: Key) -> void:
	touche(k, true)
	await dors(0.2)
	touche(k, false)
	await dors(0.2)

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
	touche(KEY_Q, true)
	await dors(0.5)
	dit(j.force_jet > 0.5, "A (à gauche de Z) : l'eau coule aussi")
	touche(KEY_Q, false)
	await dors(0.6)
	touche(KEY_SPACE, true)
	var haut := 0.0
	for n in 12:
		await dors(0.03)
		haut = maxf(haut, j.en_l_air)
	touche(KEY_SPACE, false)
	var coule: bool = j.force_jet > 0.1
	await dors(1.4)
	dit(haut > 0.7 and haut < 1.5 and j.en_l_air == 0.0 and not coule, "Espace : un saut de %.1f m, et Pousse retombe" % haut)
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
	j.tablette.visible = false
	# Une touche par sorte d'action : C les rochers, T la parole, F les véhicules, E entrer.
	j.premiere = false
	j.ici = Globe.avancer(j.eco.rochers[0], Globe.tangente(j.eco.rochers[0]), 4.0)
	await dors(0.4)
	await tape(KEY_E)
	var rien: bool = j.effort < 0.0
	j.qg.visible = false
	await tape(KEY_C)
	dit(rien and j.effort >= 0.0 and j.btn_rocher.text.ends_with("(C)"), "C casse le rocher, E n'y touche plus")
	await dors(5.0)
	j.eco.colonies.append(Globe.avancer(Economie.BASE, Vector3.LEFT, 120.0))
	j.eco._fonder()
	j.planete.colonies_posees = 1            # la capsule a fini d'atterrir
	j.ici = Globe.avancer(j.eco.villages[0].centre, Globe.tangente(j.eco.villages[0].centre), 6.0)
	await dors(2.5)
	var texte: String = j.btn_village.text
	await tape(KEY_T)
	var parle: bool = j.village.visible
	await tape(KEY_T)
	dit(parle and not j.village.visible and texte.ends_with("(T)"), "T : parler au village, puis refermer (« %s »)" % texte)
	j.eco.garage = true
	j.eco.achetes = 3
	j.ici = Economie.lieu_garage()
	await dors(0.4)
	await tape(KEY_E)
	var dedans: bool = j.garage.visible
	j._ouvrir_fiche("1")
	await dors(0.3)
	await tape(KEY_F)
	var roule: bool = j.eco.vehicule == 1 and not j.garage.visible
	await dors(1.2)
	await tape(KEY_F)
	dit(dedans and roule and j.eco.vehicule < 0, "E entre au garage, F prend le volant, F descend")
	Reglages.touches = {"avancer": [KEY_T, "T"]}
	Reglages._eviter_les_doublons()
	dit(Reglages.touche_de("parler") == KEY_X and Reglages.touche_de("casser") == KEY_C, "une touche déjà choisie par le joueur n'est pas reprise (parler : %s)" % Reglages.nom_de("parler"))
	Reglages.touches.clear()
	# Les réglages.
	touche(KEY_ESCAPE, true)
	await dors(0.2)
	dit(j.reglages.visible and j.reglages._pages.Pause.visible, "Échap : le menu de pause")
	j.reglages._montrer("Commandes")
	j.reglages._capture = "avancer"
	touche(KEY_T, true)
	touche(KEY_T, false)
	await dors(0.1)
	j.reglages.fermer()
	var ou: Vector3 = j.ici
	touche(KEY_W, true)
	await dors(0.4)
	touche(KEY_W, false)
	var ancienne := Globe.distance(ou, j.ici)
	touche(KEY_T, true)
	await dors(0.4)
	touche(KEY_T, false)
	dit(ancienne < 0.01 and Globe.distance(ou, j.ici) > 0.5, "touche changée : T avance (%.1f m), l'ancienne ne fait plus rien" % Globe.distance(ou, j.ici))
	j.reglages._capture = "saluer"
	j.reglages.visible = true
	touche(KEY_E, true)
	touche(KEY_E, false)
	await dors(0.1)
	dit(Reglages.traduire(KEY_G) == KEY_E and Reglages.traduire(KEY_E) == KEY_G and Reglages.lettres("Entrer (E)") == "Entrer (G)", "touche déjà prise : les deux s'échangent, et les boutons suivent")
	Reglages.touches.clear()
	Reglages.pistes.Musique = [false, 1.0]
	Reglages.pistes.Voix = [true, 0.5]
	j.reglages._change("souris", 2.0)
	dit(AudioServer.is_bus_mute(AudioServer.get_bus_index("Musique")) and AudioServer.get_bus_volume_db(AudioServer.get_bus_index("Voix")) < -8.0, "musique coupée, voix à moitié")
	Reglages._lu = false
	Reglages.v = Reglages.DEFAUTS.duplicate()
	Reglages.charger()
	dit(not Reglages.pistes.Musique[0] and Reglages.pistes.Voix[1] == 0.5 and Reglages.v.souris == 2.0, "réglages gardés sur le disque")
	for id in ["Son", "Image", "Commandes", "Jeu"]:
		j.reglages._montrer(id)
		j.reglages._remettre()
	dit(Reglages.v == Reglages.DEFAUTS and Reglages.pistes.Musique == [true, 1.0], "tout se remet comme au début")
	j.reglages.fermer()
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
