## Chaque phrase relevée par outils/voix/textes.py a sa voix, et les messages du jeu la retrouvent.   godot --headless -s tests/voix.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()

func _essais() -> void:
	var total := 0.0
	var manque := 0
	for r in JSON.parse_string(FileAccess.get_file_as_string("res://outils/voix/textes.json")):
		var d := Voix.duree(r[1])
		total += d
		if d == 0.0:
			manque += 1
			print("ÉCHEC sans voix : ", r[1])
		if r[2] > 0.0 and d > r[2] + 1.6:       # l'écho peut finir sous la phrase suivante, pas les mots
			print("À ÉCOUTER, un peu longue : %.1f s pour %.1f s : %s" % [d, r[2], r[1]])
	print("%s %.0f secondes de voix" % ["OK" if manque == 0 else "ÉCHEC", total])
	var v := Voix.new()
	root.add_child(v)
	var m := FileAccess.get_file_as_string("res://scripts/main.gd")
	var c := RegEx.create_from_string("(Le Semeur|Les colons) : « [^»%]+ »")
	for r in c.search_all(m):
		var d := v.dire_message(r.get_string())
		print("%s message de %.1f s : %s" % ["OK" if d > 0.0 else "ÉCHEC", d, r.get_string().left(60)])
	for f in Histoire.PHASES.slice(0, 3):
		print("%s villages : %.1f s" % ["OK" if v.dire_message("Les villages : « %s »" % f.fait) > 0.0 else "ÉCHEC", Voix.duree(f.fait)])
	for g in ["les premiers colons", "un nouveau groupe de colons"]:
		print("%s arrivée : %s" % ["OK" if v.dire_message("Le Semeur : « L'air est respirable. Je réveille %s. » Une capsule" % g) > 0.0 else "ÉCHEC", g])
	Voix.actives = false
	print("%s voix coupées : silence" % ["OK" if v.dire_message("Le Semeur : « Ils rêvent de forêts. Certains sourient. Ne fais pas trop de bruit. »") == 0.0 else "ÉCHEC"])
	quit()
