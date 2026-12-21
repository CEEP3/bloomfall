## Photographie des modèles en studio : godot -s outils/vitrine.gd -- image.png nuit(0-1) angle modele1 modele2…
extends SceneTree
func _initialize() -> void:
	var q := OS.get_cmdline_user_args()
	var r := Node3D.new()
	root.add_child(r)
	var noms := q.slice(3)
	var large := 15.0 if noms[0].begins_with("qg") else 12.0 if noms[0].begins_with("arche") or (noms[0].begins_with("vestige") and noms.size() > 1) or noms[0].begins_with("garage") else 7.4
	for k in noms.size():
		var n := Node3D.new()
		if noms[k].begins_with("v") and noms[k].length() < 4:         # v3 : le véhicule 3, avec Pousse au volant
			var ve := Vehicule.new()
			n.add_child(ve)
			ve.choisir(int(noms[k].substr(1)))
			var p := Pousse.new()
			p.assis = int(noms[k].substr(1)) > 0
			p.position.y = Economie.VEHICULES[int(noms[k].substr(1))].assise
			n.add_child(p)
			for i in 9: p.animer(0.05, 0, 0, 0.7)
			large = 5.4
			ve.rotation.y = 0.0
		elif noms[k].begins_with("champ"):   # champ12 : le champ, culture 1, âge 2
			for nom in ["champ", "culture_" + noms[k].substr(5), "recolte_" + noms[k].substr(5, 1)]:
				var mi := MeshInstance3D.new()
				mi.mesh = Nature.culture(nom, 0)
				n.add_child(mi)
			large = 9.0
		elif noms[k].begins_with("int_"):     # les meubles du QG, tout allumés
			var mi := MeshInstance3D.new()
			mi.mesh = Nature.construction(noms[k], 0)
			n.add_child(mi)
			large = 3.4
		elif noms[k] == "arbre":
			var ar := Arbre.new()
			ar.grandir(float(q[1]) if float(q[1]) > 0.0 else 1.0)
			ar.scale = Vector3.ONE * 0.09
			n.add_child(ar)
		elif noms[k] == "semeur":
			for l in ["semeur", "semeur_anneau"]:
				var mi := MeshInstance3D.new()
				mi.mesh = Nature.construction(l, 0)
				mi.scale = Vector3.ONE * 0.16
				mi.position = Vector3(0, 2.4, -0.4 if l == "semeur" else -1.2)
				n.add_child(mi)
		elif noms[k] == "jardin":
			for l in ["a", "b", "c"]:
				var mi := MeshInstance3D.new()
				mi.mesh = Nature.construction("jardin_" + l, 0)
				mi.scale = Vector3.ONE * 0.32
				n.add_child(mi)
		elif noms[k].begins_with("m_"):       # m_drone : une petite machine, vue de près
			var mi := MeshInstance3D.new()
			mi.mesh = Nature.construction(noms[k].substr(2), 0)
			mi.position.y = 1.3 if noms[k] == "m_drone" else 1.15 if noms[k].ends_with("tete") else 0.0
			n.add_child(mi)
			large = 2.9
		elif noms[k].begins_with("capsule"):   # capsule14 : à la 14e seconde
			var va := Vaisseau.new()
			n.add_child(va)
			va.descendre()
			va.aller(float(noms[k].substr(7)))
			va.set_process(false)
			large = 9.0
		else:
			var mi := MeshInstance3D.new()
			mi.mesh = Nature.construction(noms[k], 0)
			n.add_child(mi)
		n.position = Vector3((k % 3 - (mini(noms.size(), 3) - 1) / 2.0) * large, 0, -int(k / 3) * 9.0)
		n.rotation.y = deg_to_rad(float(q[2]))
		r.add_child(n)
		if noms[k].begins_with("eolienne"):
			var p := MeshInstance3D.new()
			p.mesh = Nature.construction("pales", 0)
			p.position = Vector3(0, 7.6, 1.15)
			n.add_child(p)
	Nature.batisse().set_shader_parameter("nuit", float(q[1]))
	Nature.verre().set_shader_parameter("nuit", float(q[1]))
	Nature.batisse().set_shader_parameter("efface", 0.0)
	Nature.verre().set_shader_parameter("efface", 0.0)
	var sol := MeshInstance3D.new()
	var pl := PlaneMesh.new()
	pl.size = Vector2(80, 80)
	sol.mesh = pl
	var ms := StandardMaterial3D.new()
	ms.albedo_color = Color(0.36, 0.50, 0.16)
	sol.material_override = ms
	r.add_child(sol)
	var c := Camera3D.new()
	r.add_child(c)
	c.fov = 38
	var d := (-2.0 if large < 4.0 else 1.0 if large < 6.0 else 8.0 if noms[0].begins_with("qg") else 4.0) + 4.2 * mini(noms.size(), 3)
	c.look_at_from_position(Vector3(0, d * 0.42, d), Vector3(0, 1.9, -2.0 if noms.size() > 3 else 0.0))
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.85, 0.6, 0)
	l.shadow_enabled = true
	l.light_color = Color(1.0, 0.90, 0.72).lerp(Color(0.62, 0.74, 1.0), float(q[1]))
	l.light_energy = lerpf(0.95, 0.3, float(q[1]))
	r.add_child(l)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.70, 0.86, 0.95).lerp(Color(0.13, 0.17, 0.29), float(q[1]))
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.68, 0.82)
	e.ambient_light_energy = 0.52
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.12
	e.tonemap_white = 1.6
	e.glow_enabled = true
	c.environment = e
	root.msaa_3d = Viewport.MSAA_4X
	for k in 5:
		await process_frame
	root.get_texture().get_image().save_png(q[0])
	quit()
