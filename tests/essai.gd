## La partie d'essai s'ouvre-t-elle bien, colons compris ?   godot --headless -s tests/essai.gd -- --essai=colons
extends SceneTree

func _init() -> void: _jouer.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _jouer() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(4.0).timeout
	var j = current_scene
	dit(j.partie_en_cours() and FileAccess.file_exists(j.CHEMIN + ".essai") and not FileAccess.file_exists(j.CHEMIN), "une partie à part")
	j._choix_accueil("continuer")
	await create_timer(12.0).timeout
	var e: Economie = j.eco
	dit(e.villages.size() == 1, "planète à %.1f %%, %d village, %d plantes, %d puits, %.0f sève/s" % [e.planete_vivante() * 100.0, e.villages.size(), e.plantes.size(), e.puits.size(), e.production()])
	j.registre.visible = true
	j._deplier(0)
	j._afficher_registre()
	e.faire("equilibrer", [0])
	j._afficher_registre()
	dit(j._souci() != "" and e.villages[0].postes.max() > 0, "registre : « %s »" % j._souci())
	j._sauver()
	quit()
