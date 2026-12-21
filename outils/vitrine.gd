## Photographie des modèles en studio : godot -s outils/vitrine.gd -- image.png nuit(0-1) angle modele1 modele2…
extends SceneTree
func _initialize() -> void:
	var q := OS.get_cmdline_user_args()
	var r := Node3D.new()
	root.add_child(r)
	var noms := q.slice(3)
	var large := 7.4
	for k in noms.size():
		var n := MeshInstance3D.new()
		n.mesh = Nature.construction(noms[k], 0)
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
	var d := 4.0 + 4.2 * mini(noms.size(), 3)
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
