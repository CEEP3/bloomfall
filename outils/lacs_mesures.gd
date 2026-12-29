## Relevé du sol pour outils/lacs.py : pour chaque case (et une rangée de plus autour de chaque face), la direction, la hauteur, la glace, et la place à laisser libre.
##   godot --headless -s outils/lacs_mesures.gd -- /dossier
extends SceneTree

func _init() -> void:
	var e := Economie.new()
	var n := Globe.N + 2
	var t := PackedFloat32Array()
	t.resize(6 * n * n * 6)
	var k := 0
	var bruit := FastNoiseLite.new()
	bruit.seed = 314
	bruit.frequency = 0.045
	bruit.fractal_octaves = 3
	for f in 6:
		for y in n:
			for x in n:
				var d := Globe.direction(f, (x - 0.5) / Globe.N * 2.0 - 1.0, (y - 0.5) / Globe.N * 2.0 - 1.0)
				var libre := 1.0
				if Globe._brute(d) > 0.0 or Globe.distance(d, Economie.BASE) < 100.0:
					libre = 0.0
				for v in e.histoire.vestiges:
					if Globe.distance(d, v) < 26.0:
						libre = 0.0
				for v in e.rochers:
					if Globe.distance(d, v) < 9.0:
						libre = 0.0
				for v in e.arche.lieux:
					if Globe.distance(d, v.d) < 6.0:
						libre = 0.0
				for v in [d.x, d.y, d.z, Globe.ondulation(d), (1.0 if e.terrain_en(d) == Economie.GLACE else 0.0) + 2.0 * libre, bruit.get_noise_3dv(d * Globe.RAYON)]:
					t[k] = v
					k += 1
	var fic := FileAccess.open(OS.get_cmdline_user_args()[0] + "/sol.bin", FileAccess.WRITE)
	fic.store_buffer(t.to_byte_array())
	quit()
