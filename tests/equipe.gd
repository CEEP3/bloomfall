## Deux copies du jeu jouent ensemble, sans écran, et comparent leurs planètes.
##   node serveur/equipage.js &   puis : godot --headless -s tests/equipe.gd -- hote|invite --serveur=ws://127.0.0.1:9000/ --code=/tmp/code
extends SceneTree

var role := ""
var fichier := ""

func _init() -> void:
	for a in OS.get_cmdline_user_args():
		if a in ["hote", "invite", "retard"]:
			role = a
		if a.begins_with("--code="):
			fichier = a.substr(7)
	_jouer.call_deferred()

func dors(s: float) -> void:
	await create_timer(s).timeout

func dit(t: String) -> void:
	print("[%s %5.1f] %s" % [role, Time.get_ticks_msec() / 1000.0, t])

func etat(j) -> String:
	var e: Economie = j.eco
	return "vie %.4f %% sève %.0f puits %d arroseurs %d garage %s véh %d modules %d plantes %d colonies %d villages %s drones %d casses %d arche %s postes %s, eau %d, bonheur %s, découvertes %s, événement %d, réserver %s, profonde %.2f" % [e.planete_vivante() * 100.0, e.seve, e.puits.size(), e.arroseurs.size(), e.garage, e.achetes, e.modules, e.plantes.size(), e.colonies.size(), e.villages.map(func(v): return [v.habitants, v.champs.size(), v.cabanes.size()]), e.drones.size(), e.casses.count(1), e.arche.etats.map(func(s): return s.etat), e.villages.map(func(v): return [v.postes, v.auto]), e.eau_a_boire, e.villages.map(func(v): return roundi(v.bonheur / 5.0) * 5), e.societe.faites, e.societe.evenement, e.reserver, e.part_profonde() * 100.0]

func attendre(quoi: Callable, sec := 40.0) -> bool:
	while sec > 0.0 and not quoi.call():
		await dors(0.1)
		sec -= 0.1
	return sec > 0.0

## Les deux se retrouvent à la salle : l'hôte joue contre un colon, l'invité prend sa place, puis une course ensemble.
func _arcade(j, q: Equipage) -> void:
	var e: Economie = j.eco
	if role == "hote":
		e.pieces = 23
		for f in [["salle", []], ["jeu", ["hockey"]], ["jeu", ["course"]]]:
			j._faire(f[0], f[1], func(ok): dit("%s : %s" % [f, ok]))
	await attendre(func(): return e.salle and e.jeux.size() == 2, 25.0)
	j.salle.entrer(0, 0, [])
	await dors(1.0 if role == "hote" else 3.0)
	j.salle.utiliser("hockey")
	var h: Hockey = j.salle.jeux.hockey
	await dors(3.0 if role == "hote" else 1.0)
	h._mener(h.cote(), Vector2(0.1, 0.7 if h.cote() == 0 else -0.7), 1.0, 9.0)
	await dors(1.0)
	dit("hockey : maître %d, rival %d, je suis du côté %d, palet %s, l'autre visible %s" % [h.maitre, h.rival, h.cote(), h.p.snapped(Vector2.ONE * 0.1), j.equipiers.values().map(func(x): return x.visible)])
	await dors(1.0)
	j.salle.arreter()
	await dors(1.0 if role == "hote" else 2.2)
	j.salle.utiliser("course")
	await dors(4.0)
	var c: Course = j.salle.jeux.course
	dit("course : maître %d, coureurs %s, départ dans %.1f s" % [c.maitre, c.autos.map(func(a): return [a.qui, a.nom]), -c.temps])
	await dors(1.0)
	j.salle.quitter()

func _jouer() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await dors(3.0)
	var j = current_scene
	var q: Equipage = j.equipage
	q.nom = role.capitalize()
	q.couleur = ["hote", "invite", "retard"].find(role)
	j.accueil.prenom.text = q.nom
	if role == "hote":
		j.accueil._clic("creer")
		dit("sur le pont : %s, code %s" % [await attendre(func(): return j.pont.ouverte), q.code])
		FileAccess.open(fichier, FileAccess.WRITE).store_string(q.code)
		await attendre(func(): return q.gens.size() == 2)
		dit("équipage : %s" % str(q.gens))
		await dors(1.0)
		j._utiliser_pont("capsule")
	else:
		await attendre(func(): return FileAccess.file_exists(fichier), 60.0)
		if role == "retard":
			await dors(38.0)
		j.accueil.code.text = FileAccess.get_file_as_string(fichier)
		j.accueil._clic("rejoindre")
		if role == "invite":
			dit("sur le pont : %s, équipage %s" % [await attendre(func(): return j.pont.ouverte), str(q.gens)])
			await dors(0.6)
			dit("je vois %d équipier(s), visible : %s" % [j.equipiers.size(), j.equipiers.values().map(func(e): return e.visible)])
	dit("en jeu : %s" % await attendre(func(): return q.en_jeu and q.jeu != null and q.jeu != j, 60.0))
	j = q.jeu
	await dors(1.0)
	dit("scène : %s" % j.recit.actif)
	j.recit.passer()
	await dors(1.0)
	var e: Economie = j.eco
	if role == "hote":
		e.seve = 5e7
		e.total_seve = 5e7
		for k in 300:
			e.verser(Globe.avancer(Economie.BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 3.0 * sqrt(k)), 6.0, 3.0, false, false)
		for k in 10:
			e._grand_pas(20.0)
		j._faire("garage", [], func(ok): dit("garage : %s" % ok))
		j._faire("module", [], func(ok): dit("serre : %s" % ok))
		j._faire("module", [], func(ok): dit("centrale : %s" % ok))
		for k in 3:
			j._faire("acheter", ["drone", j.ici], func(ok): dit("drone : %s" % ok))
		for k in 4:
			e.arche.etats[k].etat = Arche.LIBRE
		j._faire("arche", [], func(ok): dit("arche : %s" % ok))
		e.colonies.append(e._lieu_colonie())
		e._fonder()
		e.societe.savoir = 50.0
		e.societe.evenement = 0
		e.societe.attente = 400.0
		await dors(12.0)
		dit("métier vu : %d, %s" % [e.villages[0].metier, etat(j)])
		j.saluer()
		e.nourriture = 5000.0
		e.bois = 900.0
		e.pierre = 900.0
		for k in 300:
			e.villages[0].vivre(2.0)
		var vraie := e._somme_vie
		e._somme_vie = 0.46 * Globe.CASES    # le temps de faire apparaître la cendre profonde
		e._montrer_profonde()
		e._somme_vie = vraie
	else:
		await dors(5.0)
		dit("reçu : " + etat(j))
		if role == "invite":
			j.ici = Globe.avancer(Economie.BASE, Vector3(1, 0, 0.3), 30.0)
			j._acheter("arroseur")
			j._planter(1)
			j._faire("acheter", ["balise", Globe.bassins.lacs[0].fosses[0][0]], func(ok): dit("balise sur la glace d'un lac : %s" % ok))
			j._faire("vehicule", [], func(ok): dit("trottinette : %s, achetés %d" % [ok, e.achetes]))
			j._faire("metier", [0, 0], func(ok): dit("métier : %s" % ok))
			j._faire("affecter", [0, 0, -1], func(ok): dit("un agriculteur de moins : %s" % ok))
			j._faire("affecter", [0, 3, 1], func(ok): dit("un puisatier de plus : %s" % ok))
			j._faire("reveiller", [0, 1], func(ok): dit("un colon réveillé : %s" % ok))
			j._faire("affecter", [0, 9, 1], func(ok): dit("métier inconnu : %s" % ok))
			j._faire("etudier", ["irrigation"], func(ok): dit("découverte : %s" % ok))
			j._faire("repondre", [1], func(ok): dit("réponse aux voyageurs : %s" % ok))
			j._faire("reserver", [true], func(ok): dit("garder pour le jardin : %s" % ok))
			j._faire("casser", [0], func(r): dit("rocher : %s" % str(r)))
			for k in 40:                     # verser de l'eau à 60 m, là où l'hôte n'est pas
				e.reserve = 50.0
				e.arroser(Globe.avancer(Economie.BASE, Vector3(0, 0, -1), 80.0 + k * 0.2), 0.3)
				await dors(0.05)
	if role != "retard":
		await _arcade(j, q)
	await dors((60.0 if role == "hote" else 57.0) - Time.get_ticks_msec() / 1000.0 if role != "retard" else 4.0)
	var autres := q.places.keys()
	dit("équipiers dehors : %s" % str(autres.map(func(id): return [q.prenom(id), j.equipiers[id].visible if j.equipiers.has(id) else null])))
	dit("FIN " + etat(j))
	var loin := Globe.avancer(Economie.BASE, Vector3(0, 0, -1), 84.0)
	dit("herbe versée par l'invité : %.2f + %.2f" % [e.vie[Globe.case_de(loin)], e.eau[Globe.case_de(loin)]])
	dit("lacs %s, blocs fondus %d, balise %s" % [Array(e.lacs), Globe.gele.count(0), e.balises])
	dit("empreinte du sol %d" % hash(e.terrain))
	if role == "hote":
		j._sauver()
		dit("sauvegardes : équipe %s, solo %s" % [FileAccess.file_exists(j.CHEMIN_EQUIPE), FileAccess.file_exists(j.CHEMIN)])
		await dors(5.0)
		j._retour_accueil()
		await dors(2.0)
		dit("retour à l'accueil : %s" % current_scene.accueil.visible)
	elif role == "invite":
		await dors(14.0)
		dit("après le départ de l'hôte : accueil %s, « %s », sauvegardes %s %s" % [current_scene.accueil.visible, current_scene.accueil.etat.text, FileAccess.file_exists(j.CHEMIN_EQUIPE) if is_instance_valid(j) else FileAccess.file_exists("user://sauvegarde2.equipe.dat"), FileAccess.file_exists("user://sauvegarde2.dat")])
	quit()
