## Photographie de Pousse et des colons : godot -s outils/portrait.gd -- image.png
extends SceneTree
func _initialize() -> void:
	var r := Node3D.new()
	root.add_child(r)
	for k in 3:
		var p := Pousse.new()
		p.position = Vector3(-4.2 + k * 1.9, 0, 0)
		p.rotation.y = [PI - 0.5, PI + 0.7, 0.6][k]
		r.add_child(p)
		if k == 1: p.planter()
		for i in 14:
			p.animer(0.033, 4.0 if k == 0 else 0.0, 1.0 if k == 2 else 0.0, [0.7, 0.4, 0.9][k])
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Nature.bete("colon", 1.0, true)
	mm.instance_count = 5
	for k in 5:
		mm.set_instance_transform(k, Transform3D(Basis(Vector3.UP, [3.5, 2.8, 3.14, 0.4, 2.7][k]), Vector3(k * 1.35 + 1.2, 0, -0.3)))
		mm.set_instance_color(k, Color.WHITE)
		mm.set_instance_custom_data(k, Color(1.0 if k % 2 else 0.0, k * 0.17, 0.5, k * 0.21 + 0.03 + [1, 2, 3, 0, 0][k]))
	var i := MultiMeshInstance3D.new()
	i.multimesh = mm
	i.custom_aabb = AABB(Vector3.ONE * -20, Vector3.ONE * 40)
	r.add_child(i)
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
	c.fov = 34
	c.look_at_from_position(Vector3(0.8, 2.4, 10.5), Vector3(0.8, 1.05, 0))
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-0.75, 0.6, 0)
	l.shadow_enabled = true
	l.light_color = Color(1.0, 0.90, 0.72)
	r.add_child(l)
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.70, 0.86, 0.95)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.62, 0.68, 0.82)
	e.ambient_light_energy = 0.52
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.tonemap_exposure = 1.12
	e.tonemap_white = 1.6
	c.environment = e
	root.msaa_3d = Viewport.MSAA_4X
	for k in 5:
		await process_frame
	root.get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	quit()
