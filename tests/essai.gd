## La partie d'essai s'ouvre-t-elle bien, colons compris ?   godot --headless -s tests/essai.gd -- --essai=colons
extends SceneTree

func _init() -> void: _jouer.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _jouer() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(4.0).timeout
	var j = current_scene
	dit(j.partie_en_cours() and FileAccess.file_exists(j._seul()) and j._seul() != j.CHEMIN and not FileAccess.file_exists(j.CHEMIN), "une partie à part")
	j._choix_accueil("continuer")
	await create_timer(12.0).timeout
	var e: Economie = j.eco
	dit(e.villages.size() == (3 if Essai.sorte() == "villages" else 1), "planète à %.1f %%, %d village, %d plantes, %d puits, %.0f sève/s" % [e.planete_vivante() * 100.0, e.villages.size(), e.plantes.size(), e.puits.size(), e.production()])
	j.registre.visible = true
	j._deplier(0)
	j._afficher_registre()
	e.faire("equilibrer", [0])
	j._afficher_registre()
	dit(j._souci() != "" and e.villages[0].postes.max() > 0, "registre : « %s »" % j._souci())
	if Essai.sorte() == "villages":
		e._somme_vie = maxf(e._somme_vie, 0.451 * Globe.CASES)
		await create_timer(3.0).timeout
		dit(e.part_profonde() > 0.05, "la cendre profonde se montre : %.1f %%" % (e.part_profonde() * 100.0))
		j._page_registre(1)
		j._afficher_registre()
		j._etudier("irrigation")
		dit(e.societe.sait("irrigation"), "une découverte : %s" % j.lbl_savoir.text)
		e.societe.attente = 0.0
		await create_timer(2.0).timeout
		j._afficher_registre()
		dit(j.avis.visible and e.societe.evenement == 0, "un événement : %s, %s" % [j.lbl_avis[0].text, e.population()])
		var avant := e.population()
		j._repondre(1)
		dit(e.population() == avant + 6 and e.societe.evenement < 0, "six voyageurs accueillis")
	j._sauver()
	quit()
