## Les calculs de la planète coûtent-ils trop cher à une image ?   godot --headless -s tests/lenteur.gd -- --essai=villages
extends SceneTree

func _init() -> void:
	var u := Time.get_ticks_usec()
	var d := Essai.partie()
	print("préparer la partie d'essai : %d ms" % ((Time.get_ticks_usec() - u) / 1000))
	d.heure = Time.get_unix_time_from_system()
	var e := Economie.new()
	e.charger(d)
	mesurer(e, "avant")
	e._somme_vie = maxf(e._somme_vie, 0.4505 * Globe.CASES)
	u = Time.get_ticks_usec()
	e._montrer_profonde()
	print("la cendre profonde apparaît : %d ms, %.1f %%" % [(Time.get_ticks_usec() - u) / 1000, e.part_profonde() * 100.0])
	mesurer(e, "après")
	quit()

func mesurer(e: Economie, quand: String) -> void:
	var pire := 0
	var total := 0
	for k in 6000:
		var u := Time.get_ticks_usec()
		e._tic(0.1)
		u = Time.get_ticks_usec() - u
		pire = maxi(pire, u)
		total += u
	print("%s : un dixième de seconde de jeu coûte %.2f ms en moyenne, %.1f ms au pire" % [quand, total / 6000000.0, pire / 1000.0])
