## Affichage 3D de la planète Cendre, robot Pousse, interface. Toute la logique est dans Economie.
extends Node3D

const T := Economie.TAILLE
const CHEMIN := "user://sauvegarde.json"
const CENDRE := Color(0.42, 0.40, 0.38)
const TERRE := Color(0.36, 0.27, 0.18)
const HERBE := Color(0.33, 0.62, 0.25)

var eco := Economie.new()
var sol: MultiMeshInstance3D
var touffes: MultiMeshInstance3D
var pousse: Node3D
var camera: Camera3D
var env: Environment
var soleil: DirectionalLight3D
var cible := Vector3.ZERO
var arrose := false
var lbl_seve: Label
var lbl_vie: Label
var boutons := {}
var marqueurs := Node3D.new()
var temps_sauve := 0.0
var ui: CanvasLayer
var temps_sol := 0.0

func _ready() -> void:
	_monde()
	_interface()
	if FileAccess.file_exists(CHEMIN):
		var d = JSON.parse_string(FileAccess.get_file_as_string(CHEMIN))
		if d is Dictionary:
			var gain := eco.charger(d)
			if gain >= 1.0:
				_message("Pendant ton absence, l'herbe a produit %s de sève." % _nombre(gain))
	if "capture" in OS.get_cmdline_user_args():   # image de démonstration : un coin déjà reverdi
		for k in 30:
			eco.arroser(12.0 + k * 0.5, 22.0 + sin(k) * 3.0, 4.0, 1.0, 1.0)
		eco.seve = 180.0
		_capturer.call_deferred()
	for a in eco.arroseurs:
		_ajouter_arroseur(a)
	_rafraichir_sol()
	if eco.total_seve < 1.0 and not "capture" in OS.get_cmdline_user_args():
		_message("Le Semeur : « La planète est morte, Pousse. Arrose la cendre : on la réveillera ensemble. »")

## Mode « capture » : attend quelques images, enregistre un PNG puis quitte.
## xvfb-run godot --rendering-driver opengl3 --path . -- capture chemin.png
func _capturer() -> void:
	var args := OS.get_cmdline_user_args()
	var chemin := "user://capture.png"
	if args.size() > 1:
		chemin = args[1]
	for k in 20:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(chemin)
	get_tree().quit()

func _monde() -> void:
	env = Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.6, 0.65)
	env.ambient_light_energy = 0.6
	env.fog_enabled = true
	env.fog_density = 0.012
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil = DirectionalLight3D.new()
	soleil.rotation_degrees = Vector3(-50, -35, 0)
	soleil.shadow_enabled = true
	soleil.light_color = Color(1.0, 0.94, 0.85)
	add_child(soleil)
	camera = Camera3D.new()
	camera.fov = 45
	add_child(camera)
	camera.look_at_from_position(Vector3(T / 2.0, 34, T / 2.0 + 30), Vector3(T / 2.0, 0, T / 2.0 + 2))
	# Le sol : une dalle par case, couleur selon la vie.
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	var dalle := BoxMesh.new()
	dalle.size = Vector3(1, 0.4, 1)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.95
	dalle.material = mat
	mm.mesh = dalle
	mm.instance_count = T * T
	for i in T * T:
		var h := 0.08 * sin(i * 12.9898) * cos(i * 4.1414)      # léger relief
		mm.set_instance_transform(i, Transform3D(Basis(), Vector3(i % T + 0.5, h - 0.2, i / T + 0.5)))
	sol = MultiMeshInstance3D.new()
	sol.multimesh = mm
	add_child(sol)
	# Les touffes d'herbe : petites pyramides qui grandissent avec la vie.
	var mm2 := MultiMesh.new()
	mm2.transform_format = MultiMesh.TRANSFORM_3D
	mm2.use_colors = true
	var brin := CylinderMesh.new()
	brin.top_radius = 0.0
	brin.bottom_radius = 0.22
	brin.height = 0.7
	brin.radial_segments = 4
	brin.rings = 1
	var mat2 := StandardMaterial3D.new()
	mat2.vertex_color_use_as_albedo = true
	brin.material = mat2
	mm2.mesh = brin
	mm2.instance_count = T * T * 3
	touffes = MultiMeshInstance3D.new()
	touffes.multimesh = mm2
	touffes.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(touffes)
	add_child(marqueurs)
	add_child(_base())
	pousse = _robot()
	add_child(pousse)

## La capsule du Semeur, enfoncée dans la cendre : réservoir, établi et antenne (la base de Pousse).
func _base() -> Node3D:
	var b := Node3D.new()
	b.position = Vector3(T / 2.0, 0.0, T / 2.0 + 4.0)
	var coque := MeshInstance3D.new()
	var cap := CapsuleMesh.new()
	cap.radius = 1.1
	cap.height = 3.0
	cap.material = _matiere(Color(0.78, 0.8, 0.84), 0.6)
	coque.mesh = cap
	coque.position = Vector3(0, 0.9, 0)
	coque.rotation_degrees = Vector3(0, 0, 70)
	b.add_child(coque)
	var reservoir := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.6
	cyl.bottom_radius = 0.6
	cyl.height = 1.1
	cyl.material = _matiere(Color(0.35, 0.65, 0.9), 0.3)
	reservoir.mesh = cyl
	reservoir.position = Vector3(-2.2, 0.55, 1.2)
	b.add_child(reservoir)
	var etabli := MeshInstance3D.new()
	var bloc := BoxMesh.new()
	bloc.size = Vector3(1.6, 0.8, 0.8)
	bloc.material = _matiere(Color(0.6, 0.42, 0.25), 0.9)
	etabli.mesh = bloc
	etabli.position = Vector3(2.2, 0.4, 1.2)
	b.add_child(etabli)
	var antenne := MeshInstance3D.new()
	var mat_a := CylinderMesh.new()
	mat_a.top_radius = 0.03
	mat_a.bottom_radius = 0.07
	mat_a.height = 2.6
	mat_a.material = _matiere(Color(0.9, 0.85, 0.7), 0.4)
	antenne.mesh = mat_a
	antenne.position = Vector3(1.0, 2.3, -0.4)
	b.add_child(antenne)
	return b

func _matiere(c: Color, metal: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = 0.6
	return m

func _robot() -> Node3D:
	var r := Node3D.new()
	var corps := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.45
	c.height = 1.2
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.95, 0.93, 0.88)
	c.material = m
	corps.mesh = c
	corps.position.y = 0.8
	r.add_child(corps)
	var tete := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.32
	s.height = 0.5
	var m2 := StandardMaterial3D.new()
	m2.albedo_color = Color(0.3, 0.75, 0.4)
	m2.emission_enabled = true
	m2.emission = Color(0.2, 0.7, 0.3)
	m2.emission_energy_multiplier = 0.6
	s.material = m2
	tete.mesh = s
	tete.position.y = 1.6
	r.add_child(tete)
	return r

func _ajouter_arroseur(a: Vector2) -> void:
	var m := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.15
	c.bottom_radius = 0.35
	c.height = 0.9
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.4, 0.6, 0.85)
	mat.metallic = 0.5
	c.material = mat
	m.mesh = c
	m.position = Vector3(a.x + 0.5, 0.45, a.y + 0.5)
	marqueurs.add_child(m)

func _interface() -> void:
	ui = CanvasLayer.new()
	add_child(ui)
	var boite := VBoxContainer.new()
	boite.position = Vector2(16, 12)
	ui.add_child(boite)
	lbl_seve = Label.new()
	lbl_seve.add_theme_font_size_override("font_size", 28)
	boite.add_child(lbl_seve)
	lbl_vie = Label.new()
	lbl_vie.add_theme_font_size_override("font_size", 18)
	boite.add_child(lbl_vie)
	var aide := Label.new()
	aide.text = "Maintiens le clic pour arroser la cendre."
	aide.modulate = Color(1, 1, 1, 0.7)
	boite.add_child(aide)
	var boutique := VBoxContainer.new()
	boutique.anchor_left = 1.0
	boutique.anchor_right = 1.0
	boutique.offset_left = -290
	boutique.offset_right = -16
	boutique.offset_top = 12
	ui.add_child(boutique)
	for id in Economie.AMELIORATIONS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(270, 54)
		b.pressed.connect(func(): if eco.acheter(id) and id == "arroseur": _ajouter_arroseur(eco.arroseurs[-1]))
		boutique.add_child(b)
		boutons[id] = b

func _message(t: String) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", 20)
	l.position = Vector2(16, 660)
	ui.add_child(l)
	get_tree().create_timer(6.0).timeout.connect(l.queue_free)

func _nombre(x: float) -> String:
	if x < 1000.0:
		return str(int(x))
	var unites := ["k", "M", "Md", "T"]
	var i := -1
	while x >= 1000.0 and i < unites.size() - 1:
		x /= 1000.0
		i += 1
	return "%.1f %s" % [x, unites[i]]

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT:
		arrose = e.pressed
	if e is InputEventScreenTouch:
		arrose = e.pressed

func _process(dt: float) -> void:
	# Où vise la souris sur le sol ?
	var mp := get_viewport().get_mouse_position()
	var o := camera.project_ray_origin(mp)
	var d := camera.project_ray_normal(mp)
	if abs(d.y) > 0.001:
		var p := o + d * (-o.y / d.y)
		cible = Vector3(clamp(p.x, 0.0, T), 0.0, clamp(p.z, 0.0, T))
	pousse.position = pousse.position.lerp(cible, min(1.0, dt * 8.0))
	pousse.rotation.y = sin(Time.get_ticks_msec() / 300.0) * 0.1
	if arrose:
		eco.arroser(pousse.position.x, pousse.position.z, eco.rayon_arrosoir(), eco.debit(), dt)
	eco.avancer(dt)
	temps_sol += dt
	if temps_sol > 0.2:          # redessiner le sol 5 fois par seconde suffit
		temps_sol = 0.0
		_rafraichir_sol()
	var vivante := eco.planete_vivante()
	lbl_seve.text = "Sève : %s  (+%s/s)" % [_nombre(eco.seve), _nombre(eco.production())]
	lbl_vie.text = "Planète vivante : %d %%" % int(vivante * 100.0)
	env.background_color = Color(0.45, 0.45, 0.47).lerp(Color(0.45, 0.68, 0.92), vivante)
	env.fog_light_color = env.background_color
	env.fog_density = lerp(0.02, 0.004, vivante)
	for id in boutons:
		var a: Dictionary = Economie.AMELIORATIONS[id]
		var max_atteint: bool = eco.niveaux[id] >= a.max
		boutons[id].text = "%s (niv. %d)\n%s" % [a.nom, eco.niveaux[id], "MAX" if max_atteint else _nombre(eco.cout(id)) + " sève"]
		boutons[id].disabled = not eco.peut_acheter(id)
	temps_sauve += dt
	if temps_sauve > 5.0:
		temps_sauve = 0.0
		_sauver()

func _rafraichir_sol() -> void:
	var mm := sol.multimesh
	var mt := touffes.multimesh
	for i in T * T:
		var v := eco.vie[i]
		var c := CENDRE.lerp(TERRE, clamp(v * 2.0, 0.0, 1.0)).lerp(HERBE, clamp(v * 2.0 - 1.0, 0.0, 1.0))
		mm.set_instance_color(i, c)
		var x := i % T
		var y := i / T
		for k in 3:
			var j := i * 3 + k
			var h: float = clamp(v * 2.0 - 0.8, 0.0, 1.2)
			var ox := fposmod(sin((i * 3 + k) * 78.233) * 43758.5, 1.0)
			var oz := fposmod(sin((i * 3 + k) * 12.989) * 24634.6, 1.0)
			var e := 0.0 if h < 0.02 else 1.0      # pas de brin visible sur la cendre
			var b := Basis().scaled(Vector3(e, h * e, e))
			mt.set_instance_transform(j, Transform3D(b, Vector3(x + ox, 0.35 * h, y + oz)))
			mt.set_instance_color(j, HERBE.lightened(0.15 * k).darkened(0.1 * ox))

func _sauver() -> void:
	var f := FileAccess.open(CHEMIN, FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(eco.sauver()))

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		_sauver()
