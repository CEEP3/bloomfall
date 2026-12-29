## Range le travail de outils/lacs.py dans donnees/bassins.res.   godot --headless -s outils/lacs_ranger.gd -- /dossier
extends SceneTree

func _init() -> void:
	var ou: String = OS.get_cmdline_user_args()[0]
	var t := FileAccess.get_file_as_bytes(ou + "/lacs.bin").to_float32_array()
	@warning_ignore("integer_division")
	var n := t.size() / 3
	var g := PackedFloat32Array()
	var r := PackedFloat32Array()
	var b := Bassins.new()
	g.resize(n)
	r.resize(n)
	b.numero.resize(n)
	for k in n:
		g[k] = t[k * 3]
		r[k] = t[k * 3 + 1] if t[k * 3 + 2] > 0.0 else -31.0
		b.numero[k] = int(t[k * 3 + 2])
	b.gain = g.to_byte_array()
	b.rive = r.to_byte_array()
	for l in JSON.parse_string(FileAccess.get_file_as_string(ou + "/lacs.json")):
		b.lacs.append({"centre": Vector3(l.centre[0], l.centre[1], l.centre[2]), "etendue": l.etendue, "niveau": l.niveau, "aire": l.aire,
			"fosses": l.fosses.map(func(f): return [Vector3(f[0], f[1], f[2]).normalized(), f[3]])})
	const M := 258
	var voulus := []
	for l in b.lacs:
		voulus.append({})
	for i in 393216:
		@warning_ignore("integer_division")
		var k := ((i >> 16) * M + (i >> 8 & 255) + 1) * M + (i & 255) + 1
		if b.numero[k] > 0 and r[k] > -8.0:
			var p := ((i >> 10) << 6) | ((i >> 2) & 63)
			if not voulus.any(func(v): return v.has(p)):
				voulus[b.numero[k] - 1][p] = false
			if r[k] > -1.5:
				for v in voulus:
					if v.has(p):
						v[p] = true
	for v in voulus:
		var coeur: Array = v.keys().filter(func(p): return v[p])
		b.pleins.append(coeur.size())
		b.blocs.append(PackedInt32Array(coeur + v.keys().filter(func(p): return not v[p])))
	DirAccess.make_dir_absolute("res://donnees")
	print(ResourceSaver.save(b, "res://donnees/bassins.res", ResourceSaver.FLAG_COMPRESS), " ", b.lacs.size())
	quit()
