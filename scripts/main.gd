## La scène du jeu : caméra, ciel, robot Pousse, base, interface. La logique est dans Economie,
## la géométrie dans Globe, le sol et l'herbe dans Planete.
extends Node3D

const CHEMIN := "user://sauvegarde2.dat"
const ZOOM_MIN := 9.0
const ZOOM_MAX := 1050.0

var eco := Economie.new()
var planete := Planete.new()
var pousse: Node3D
var gouttes: CPUParticles3D
var camera := Camera3D.new()
var env := Environment.new()
var soleil := DirectionalLight3D.new()
var etoiles: MultiMeshInstance3D
var air: ShaderMaterial
var constructions := Node3D.new()

var ici := Globe.avancer(Economie.BASE, Vector3.BACK, 7.0)   # où se trouve Pousse
var avant := Vector3.FORWARD         # le haut de l'écran, posé à plat sur le sol
var regard := Vector3.FORWARD        # où Pousse regarde
var zoom := 20.0
var zoom_voulu := 20.0
var clic := false
var tourne := false
var pas_de_pousse := 0.0

var ui := CanvasLayer.new()
var lbl_seve: Label
var lbl_vie: Label
var lbl_eau: Label
var lbl_puits: Label
var jauge_eau: ProgressBar
var jauge_vie: ProgressBar
var boutons := {}
var temps_sauve := 0.0
var temps_ui := 1.0
var demo := false
var derniere_image := 0
var fleche: Polygon2D

func _ready() -> void:
	demo = "capture" in OS.get_cmdline_user_args()
	get_tree().auto_accept_quit = false
	_ciel()
	add_child(constructions)
	pousse = _robot()
	add_child(pousse)
	_poser(_base(), Economie.BASE, 0.0)
	_interface()
	if demo:
		_preparer_demo()
	else:
		_charger()
	add_child(planete)
	planete.preparer(eco)
	for p in eco.puits:
		_poser(_puits(), p)
	for a in eco.arroseurs:
		_poser(_arroseur(), a)
	if demo:
		_capturer.call_deferred()
	derniere_image = Time.get_ticks_msec()
	if not demo and eco.total_seve < 1.0:
		_message("Le Semeur : « La planète est morte, Pousse. Arrose la cendre : on la réveillera ensemble. »", 12.0)

# --- Sauvegarde ------------------------------------------------------------------------------

func _charger() -> void:
	if not FileAccess.file_exists(CHEMIN):
		return
	var f := FileAccess.open(CHEMIN, FileAccess.READ)
	var d = f.get_var() if f else null
	if d is Dictionary and d.get("version") == 2:
		var gain := eco.charger(d)
		ici = d.ici
		avant = Globe.tangente(ici)
		regard = avant
		if gain >= 1.0:
			_message("Pendant ton absence, la planète a produit %s de sève." % _nombre(gain), 8.0)

func _sauver() -> void:
	if demo:
		return
	var f := FileAccess.open(CHEMIN + ".tmp", FileAccess.WRITE)
	if f:
		f.store_var(eco.sauver(ici))
		f.close()
		DirAccess.rename_absolute(CHEMIN + ".tmp", CHEMIN)

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		_sauver()
		get_tree().quit()
	elif quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and temps_sauve > 1.0:
		temps_sauve = 0.0
		_sauver()

# --- Captures d'écran automatiques --------------------------------------------------------------

## -- capture chemin.png [zoom]
func _preparer_demo() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 2:
		zoom = float(args[2])
		zoom_voulu = zoom
	eco.niveaux.rayon = 5
	eco.niveaux.debit = 8
	for k in 260:
		eco.reserve = 50.0
		eco.arroser(Globe.avancer(ici, Vector3(cos(k * 0.61), 0, sin(k * 0.61)), 1.1 * sqrt(k) + 3.0 * sin(k * 0.2)), 0.4)
	eco.niveaux.portee = 5
	for k in 9:
		var d := Globe.avancer(ici, Vector3(cos(k * 2.1), 0, sin(k * 2.1)), 35.0 + 14.0 * k)
		eco.seve = 1e9
		eco.acheter("puits" if k % 3 == 2 else "arroseur", d)
	for k in 700:
		eco._tic(1.0)
	eco.seve = 1840.0
	eco.reserve = 21.0
	avant = Vector3(-1, 0, -0.3).normalized()
	regard = Vector3(0.5, 0, 1).normalized()
	ici = Globe.avancer(ici, Vector3(0.6, 0, 1).normalized(), 11.0)

func _capturer() -> void:
	var args := OS.get_cmdline_user_args()
	for k in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[1] if args.size() > 1 else "user://capture.png")
	get_tree().quit()

# --- Décor -----------------------------------------------------------------------------------

func _ciel() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.82)
	env.ambient_light_energy = 0.4
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil.shadow_enabled = true
	soleil.light_color = Color(1.0, 0.93, 0.8)
	soleil.light_energy = 0.85
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(soleil)
	camera.fov = 48
	camera.far = 5000.0
	camera.near = 0.3
	add_child(camera)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := BoxMesh.new()
	s.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = Color(0.9, 0.93, 1.0)
	s.material = m
	mm.mesh = s
	mm.instance_count = 900
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	for i in mm.instance_count:
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * alea.randf_range(2.0, 6.0)), d * 3200.0))
	etoiles = MultiMeshInstance3D.new()
	etoiles.multimesh = mm
	etoiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(etoiles)
	var halo := MeshInstance3D.new()
	var b := SphereMesh.new()
	b.radius = Globe.RAYON * 1.09
	b.height = Globe.RAYON * 2.18
	b.radial_segments = 96
	b.rings = 48
	air = ShaderMaterial.new()
	air.shader = preload("res://shaders/air.gdshader")
	b.material = air
	halo.mesh = b
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)

func _matiere(c: Color, rugueux := 0.8, brille := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugueux
	if brille > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brille
	return m

func _piece(parent: Node3D, forme: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = forme
	n.material_override = m
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	return n

func _cyl(haut: float, bas: float, h: float, cotes := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = h
	c.radial_segments = cotes
	return c

func _boule(r: float, h := 0.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h if h > 0.0 else r * 2.0
	return s

func _boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _poser(n: Node3D, d: Vector3, angle := 0.6) -> void:
	constructions.add_child(n)
	n.transform = Transform3D(Planete.repere(d, angle), Globe.point(d))

func _robot() -> Node3D:
	var r := Node3D.new()
	var creme := _matiere(Color(0.95, 0.91, 0.82), 0.5)
	var sombre := _matiere(Color(0.13, 0.17, 0.2), 0.3)
	var vert := _matiere(Color(0.36, 0.72, 0.35), 0.6)
	_piece(r, _cyl(0.42, 0.5, 0.75), creme, Vector3(0, 0.75, 0))
	_piece(r, _boule(0.5, 0.8), creme, Vector3(0, 1.42, 0))
	_piece(r, _boite(0.62, 0.34, 0.2), sombre, Vector3(0, 1.42, -0.4))
	for x in [-0.15, 0.15]:
		_piece(r, _boule(0.07), _matiere(Color(0.5, 1.0, 0.75), 0.3, 1.6), Vector3(x, 1.44, -0.51))
	for x in [-0.28, 0.28]:
		_piece(r, _cyl(0.12, 0.17, 0.45, 10), sombre, Vector3(x, 0.2, 0)).name = "Pied" + ("G" if x < 0 else "D")
	_piece(r, _cyl(0.03, 0.03, 0.3, 6), vert, Vector3(0, 1.95, 0))       # la jeune pousse sur sa tête
	_piece(r, _boule(0.17, 0.1), vert, Vector3(-0.15, 2.12, 0), Vector3(0, 0, -28))
	_piece(r, _boule(0.17, 0.1), vert, Vector3(0.15, 2.12, 0), Vector3(0, 0, 28))
	var cuivre := _matiere(Color(0.75, 0.42, 0.22), 0.35)
	_piece(r, _cyl(0.2, 0.24, 0.4), cuivre, Vector3(0.62, 0.85, -0.25))   # l'arrosoir
	_piece(r, _cyl(0.04, 0.05, 0.55, 8), cuivre, Vector3(0.62, 1.0, -0.62), Vector3(-55, 0, 0))
	gouttes = CPUParticles3D.new()
	gouttes.emitting = false
	gouttes.amount = 90
	gouttes.lifetime = 0.6
	gouttes.local_coords = true
	gouttes.position = Vector3(0.3, 1.25, -0.8)
	gouttes.direction = Vector3(0, 0.6, -1)
	gouttes.spread = 38.0
	gouttes.initial_velocity_min = 1.5
	gouttes.initial_velocity_max = 4.0
	gouttes.gravity = Vector3(0, -9.0, 0)
	gouttes.mesh = _boule(0.045)
	gouttes.mesh.radial_segments = 6
	gouttes.mesh.rings = 3
	gouttes.mesh.material = _matiere(Color(0.55, 0.82, 1.0), 0.2, 0.4)
	r.add_child(gouttes)
	return r

## La capsule du Semeur, plantée dans la cendre : réservoir, établi et antenne.
func _base() -> Node3D:
	var b := Node3D.new()
	var blanc := _matiere(Color(0.86, 0.87, 0.88), 0.4)
	var orange := _matiere(Color(0.9, 0.45, 0.18), 0.5)
	var acier := _matiere(Color(0.45, 0.48, 0.52), 0.4)
	var coque := Node3D.new()
	coque.rotation_degrees = Vector3(9, 0, 7)
	b.add_child(coque)
	_piece(coque, _cyl(1.25, 2.0, 2.6, 24), blanc, Vector3(0, 1.3, 0))
	_piece(coque, _cyl(2.02, 2.1, 0.45, 24), orange, Vector3(0, 0.25, 0))
	_piece(coque, _boule(1.25, 1.5), blanc, Vector3(0, 2.6, 0))
	_piece(coque, _boule(0.45, 0.9), _matiere(Color(0.5, 0.85, 1.0), 0.1, 0.8), Vector3(0, 1.75, 1.3))
	_piece(coque, _cyl(0.04, 0.07, 2.6, 8), acier, Vector3(0.5, 4.2, 0))
	_piece(coque, _boule(0.13), _matiere(Color(1.0, 0.35, 0.25), 0.3, 2.5), Vector3(0.5, 5.55, 0))
	_piece(coque, _cyl(0.7, 0.1, 0.3, 20), blanc, Vector3(-0.35, 3.75, 0), Vector3(0, 0, 40))
	_piece(b, _cyl(1.0, 1.0, 1.5, 20), _matiere(Color(0.3, 0.6, 0.88), 0.25), Vector3(-3.6, 0.75, 1.0))
	_piece(b, _cyl(1.08, 1.08, 0.18, 20), acier, Vector3(-3.6, 1.5, 1.0))
	_piece(b, _cyl(0.1, 0.1, 2.0, 8), acier, Vector3(-2.4, 0.5, 0.7), Vector3(0, 0, 90))
	var bois := _matiere(Color(0.55, 0.36, 0.2), 0.9)
	_piece(b, _boite(2.2, 0.14, 1.0), bois, Vector3(3.6, 0.95, 1.0))
	for x in [2.65, 4.55]:
		_piece(b, _boite(0.14, 0.95, 0.85), bois, Vector3(x, 0.47, 1.0))
	_piece(b, _boite(0.45, 0.3, 0.35), orange, Vector3(3.2, 1.15, 1.0))
	return b

func _puits() -> Node3D:
	var b := Node3D.new()
	var pierre := _matiere(Color(0.55, 0.53, 0.5), 1.0)
	var bois := _matiere(Color(0.5, 0.33, 0.2), 0.9)
	_piece(b, _cyl(0.95, 1.05, 0.9, 12), pierre, Vector3(0, 0.45, 0))
	_piece(b, _cyl(0.78, 0.78, 0.05, 12), _matiere(Color(0.25, 0.6, 0.9), 0.1, 0.3), Vector3(0, 0.91, 0))
	for x in [-0.85, 0.85]:
		_piece(b, _boite(0.14, 2.0, 0.14), bois, Vector3(x, 1.5, 0))
	_piece(b, _cyl(0.0, 1.5, 0.8, 4), _matiere(Color(0.75, 0.38, 0.22), 0.8), Vector3(0, 2.8, 0), Vector3(0, 45, 0))
	return b

func _arroseur() -> Node3D:
	var b := Node3D.new()
	_piece(b, _cyl(0.1, 0.3, 1.1, 10), _matiere(Color(0.3, 0.55, 0.8), 0.4), Vector3(0, 0.55, 0))
	var tete := Node3D.new()
	tete.name = "Tete"
	tete.position.y = 1.15
	b.add_child(tete)
	_piece(tete, _cyl(0.06, 0.06, 1.1, 8), _matiere(Color(0.9, 0.55, 0.2), 0.4), Vector3.ZERO, Vector3(0, 0, 90))
	return b

# --- Interface ---------------------------------------------------------------------------------

func _style(c: Color, rond := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rond)
	s.set_content_margin_all(10)
	return s

func _texte(parent: Node, taille: int, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l

func _jauge(parent: Node, c: Color) -> ProgressBar:
	var j := ProgressBar.new()
	j.custom_minimum_size = Vector2(270, 12)
	j.show_percentage = false
	j.max_value = 1.0
	j.step = 0.0
	j.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := _style(Color(0, 0, 0, 0.45), 6)
	var plein := _style(c, 6)
	fond.set_content_margin_all(0)
	plein.set_content_margin_all(0)
	j.add_theme_stylebox_override("background", fond)
	j.add_theme_stylebox_override("fill", plein)
	parent.add_child(j)
	return j

func _interface() -> void:
	add_child(ui)
	var panneau := PanelContainer.new()
	panneau.add_theme_stylebox_override("panel", _style(Color(0.07, 0.1, 0.12, 0.72)))
	panneau.position = Vector2(14, 14)
	ui.add_child(panneau)
	var boite := VBoxContainer.new()
	panneau.add_child(boite)
	lbl_seve = _texte(boite, 26, Color(0.8, 0.95, 0.55))
	lbl_vie = _texte(boite, 16)
	jauge_vie = _jauge(boite, Color(0.45, 0.78, 0.35))
	lbl_eau = _texte(boite, 16)
	jauge_eau = _jauge(boite, Color(0.35, 0.68, 0.98))
	lbl_puits = _texte(boite, 14, Color(1, 1, 1, 0.75))
	fleche = Polygon2D.new()             # dessinée : les polices du navigateur n'ont pas toutes les flèches
	fleche.polygon = PackedVector2Array([Vector2(0, -9), Vector2(7, 7), Vector2(0, 3), Vector2(-7, 7)])
	fleche.color = Color(0.45, 0.75, 1.0)
	fleche.position = Vector2(255, 11)
	lbl_puits.add_child(fleche)
	var aide := _texte(ui, 14, Color(1, 1, 1, 0.75))
	aide.text = "Clic maintenu : Pousse avance et arrose  ·  ZQSD : marcher, Espace : arroser\nClic droit : tourner la vue  ·  Molette : s'éloigner jusqu'à voir la planète"
	aide.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 14)
	aide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	aide.add_theme_constant_override("outline_size", 5)
	aide.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	var boutique := VBoxContainer.new()
	boutique.anchor_left = 1.0
	boutique.anchor_right = 1.0
	boutique.offset_left = -284
	boutique.offset_right = -14
	boutique.offset_top = 14
	ui.add_child(boutique)
	for id in Economie.AMELIORATIONS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(270, 56)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.focus_mode = Control.FOCUS_NONE
		b.add_theme_font_size_override("font_size", 14)
		b.add_theme_stylebox_override("normal", _style(Color(0.16, 0.33, 0.2, 0.92)))
		b.add_theme_stylebox_override("hover", _style(Color(0.22, 0.45, 0.26, 0.95)))
		b.add_theme_stylebox_override("pressed", _style(Color(0.12, 0.26, 0.16, 0.95)))
		b.add_theme_stylebox_override("disabled", _style(Color(0.07, 0.1, 0.12, 0.72)))
		b.tooltip_text = Economie.AMELIORATIONS[id].aide
		b.pressed.connect(_acheter.bind(id))
		boutique.add_child(b)
		boutons[id] = b

func _acheter(id: String) -> void:
	if (id == "puits" or id == "arroseur") and Globe.distance(ici, Economie.BASE) < 7.0:
		_message("Trop près de la capsule : éloigne-toi un peu avant de construire.", 4.0)
		return
	if eco.acheter(id, ici):
		if id == "puits":
			_poser(_puits(), ici)
		elif id == "arroseur":
			_poser(_arroseur(), ici)
		temps_ui = 1.0

func _message(t: String, duree := 6.0) -> void:
	for vieux in get_tree().get_nodes_in_group("message"):
		vieux.queue_free()
	var cadre := CenterContainer.new()
	cadre.add_to_group("message")
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.anchor_right = 1.0
	cadre.anchor_top = 1.0
	cadre.anchor_bottom = 1.0
	cadre.offset_top = -170
	cadre.offset_bottom = -70
	ui.add_child(cadre)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _style(Color(0.07, 0.1, 0.12, 0.85)))
	cadre.add_child(p)
	var l := _texte(p, 18)
	l.text = t
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cadre.create_tween().tween_callback(cadre.queue_free).set_delay(duree)

func _nombre(x: float) -> String:
	if x < 1000.0:
		return ("%.1f" % x).replace(".", ",") if x < 10.0 else str(int(x))
	var unites := ["k", "M", "Md", "T"]
	var i := -1
	while x >= 1000.0 and i < unites.size() - 1:
		x /= 1000.0
		i += 1
	return ("%.1f %s" % [x, unites[i]]).replace(".", ",")

func _rafraichir_ui() -> void:
	lbl_seve.text = "Sève : %s  (+%s/s)" % [_nombre(eco.seve), _nombre(eco.production())]
	lbl_vie.text = ("Planète vivante : %.2f %%" % (eco.planete_vivante() * 100.0)).replace(".", ",")
	jauge_vie.value = eco.planete_vivante()
	lbl_eau.text = "Réservoir : %d / %d" % [int(eco.reserve), int(eco.capacite())]
	jauge_eau.value = eco.reserve / eco.capacite()
	var source := eco.eau_proche(ici)
	var m := Globe.distance(ici, source)
	fleche.visible = m > Economie.PORTEE_RECHARGE
	if m <= Economie.PORTEE_RECHARGE:
		lbl_puits.text = "Le réservoir se remplit" if eco.reserve < eco.capacite() else "Réservoir plein"
	else:
		var vers := source - ici * source.dot(ici)
		var angle := atan2(vers.dot(avant.cross(ici)), vers.dot(avant))
		lbl_puits.text = "Eau la plus proche : %d m" % int(m)
		fleche.rotation = angle
	for id in boutons:
		var a: Dictionary = Economie.AMELIORATIONS[id]
		var fini: bool = eco.niveaux[id] >= a.max
		boutons[id].text = "%s  (%d)\n%s" % [a.nom, eco.niveaux[id], "Au maximum" if fini else _nombre(eco.cout(id)) + " de sève"]
		boutons[id].disabled = not eco.peut_acheter(id)

# --- Jeu -----------------------------------------------------------------------------------------

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT: clic = e.pressed
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE: tourne = e.pressed
			MOUSE_BUTTON_WHEEL_UP: zoom_voulu = maxf(ZOOM_MIN, zoom_voulu / 1.15)
			MOUSE_BUTTON_WHEEL_DOWN: zoom_voulu = minf(ZOOM_MAX, zoom_voulu * 1.15)
	elif e is InputEventMouseMotion and tourne:
		avant = avant.rotated(ici, -e.relative.x * 0.006).normalized()
	elif e is InputEventMagnifyGesture:
		zoom_voulu = clampf(zoom_voulu / e.factor, ZOOM_MIN, ZOOM_MAX)

func _input(e: InputEvent) -> void:
	# Relâcher la souris au-dessus d'un bouton doit aussi arrêter Pousse.
	if e is InputEventMouseButton and not e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			clic = false
		elif e.button_index != MOUSE_BUTTON_WHEEL_UP and e.button_index != MOUSE_BUTTON_WHEEL_DOWN:
			tourne = false

## Le point du globe sous la souris, ou Vector3.ZERO si elle vise le ciel.
func _vise() -> Vector3:
	var mp := get_viewport().get_mouse_position()
	var o := camera.project_ray_origin(mp)
	var d := camera.project_ray_normal(mp)
	var r := Globe.point(ici).length()
	var b := o.dot(d)
	var delta := b * b - o.length_squared() + r * r
	if delta < 0.0 or -b - sqrt(delta) < 0.0:
		return Vector3.ZERO
	return (o + d * (-b - sqrt(delta))).normalized()

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	var arrose := clic or Input.is_physical_key_pressed(KEY_SPACE)
	var vers := Vector3.ZERO
	var loin := INF
	if clic:
		var but := _vise()
		if but != Vector3.ZERO:
			loin = Globe.distance(ici, but)
			vers = but - ici * but.dot(ici)
	else:
		var droite := avant.cross(ici)
		vers += avant * (float(Input.is_physical_key_pressed(KEY_W) or Input.is_key_pressed(KEY_UP)) - float(Input.is_physical_key_pressed(KEY_S) or Input.is_key_pressed(KEY_DOWN)))
		vers += droite * (float(Input.is_physical_key_pressed(KEY_D) or Input.is_key_pressed(KEY_RIGHT)) - float(Input.is_physical_key_pressed(KEY_A) or Input.is_key_pressed(KEY_LEFT)))
	var marche := vers.length_squared() > 1e-12 and loin > 0.4
	if marche:
		vers = vers.normalized()
		var neuf := Globe.avancer(ici, vers, minf(eco.vitesse() * dt, loin))
		if Globe.distance(neuf, Economie.BASE) < 2.9:      # la capsule est solide : on la contourne
			neuf = Globe.avancer(Economie.BASE, neuf - Economie.BASE * neuf.dot(Economie.BASE), 2.9)
		# La vue et le regard glissent avec le sol pour ne jamais basculer, même aux pôles.
		var q := Quaternion(ici, neuf) if ici.dot(neuf) < 0.9999999999 else Quaternion.IDENTITY
		ici = neuf
		avant = q * avant
		regard = regard.slerp(vers, minf(1.0, dt * 10.0)) if regard.dot(vers) > -0.99 else vers
		pas_de_pousse += dt * eco.vitesse() * 3.0
	avant = (avant - ici * avant.dot(ici)).normalized()
	regard = (regard - ici * regard.dot(ici)).normalized()
	eco.remplir(ici, dt)
	var coule := arrose and eco.arroser(ici, dt)
	gouttes.emitting = coule or demo
	# Temps réel écoulé : si l'onglet était caché, la planète a continué de vivre.
	var maintenant := Time.get_ticks_msec()
	var ecoule := (maintenant - derniere_image) / 1000.0
	derniere_image = maintenant
	if ecoule > 2.0 and not demo:
		eco.rattraper(ecoule)
	else:
		eco.avancer(dt if demo else ecoule)
	_placer_pousse(marche)
	_placer_camera(dt)
	planete.actualiser(ici, zoom < 160.0, dt)
	for c in constructions.get_children():
		var tete := c.get_node_or_null("Tete")
		if tete:
			tete.rotation.y += dt * 2.5
	temps_ui += dt
	if temps_ui > 0.15:
		temps_ui = 0.0
		_rafraichir_ui()
	temps_sauve += ecoule
	if temps_sauve > 15.0:
		temps_sauve = 0.0
		_sauver()

func _placer_pousse(marche: bool) -> void:
	pousse.transform = Transform3D(Basis(regard.cross(ici), ici, -regard), Globe.point(ici) + ici * (absf(sin(pas_de_pousse)) * 0.1 if marche else 0.0))
	pousse.get_node("PiedG").position.z = sin(pas_de_pousse) * 0.2 if marche else 0.0
	pousse.get_node("PiedD").position.z = -sin(pas_de_pousse) * 0.2 if marche else 0.0

func _placer_camera(dt: float) -> void:
	zoom = lerpf(zoom, zoom_voulu, minf(1.0, dt * 6.0))
	var recul := smoothstep(60.0, 600.0, zoom)          # 0 = près du sol, 1 = depuis l'espace
	var penche := lerpf(deg_to_rad(52.0), 0.0, recul)
	var p := Globe.point(ici)
	camera.look_at_from_position(p + (ici * cos(penche) - avant * sin(penche)) * zoom, p + ici * 1.0, avant)
	# Le soleil accompagne la vue : l'endroit où l'on joue est toujours éclairé.
	var droite := avant.cross(ici)
	var lumiere := (ici * 1.0 + droite * 0.75 + avant * 0.35).normalized()
	soleil.look_at_from_position(Vector3.ZERO, -lumiere, avant)
	soleil.directional_shadow_max_distance = clampf(zoom * 4.0, 60.0, 260.0)
	soleil.shadow_enabled = zoom < 220.0
	var v := clampf(eco.planete_vivante() * 3.0, 0.0, 1.0)
	var ciel := Color(0.55, 0.53, 0.52).lerp(Color(0.5, 0.74, 0.95), v)
	env.background_color = ciel.lerp(Color(0.015, 0.02, 0.045), smoothstep(90.0, 420.0, zoom))
	env.fog_light_color = ciel
	env.fog_density = lerpf(0.0075, 0.0025, v) * (1.0 - smoothstep(50.0, 260.0, zoom))
	etoiles.visible = zoom > 200.0
	air.set_shader_parameter("couleur", Color(0.42, 0.4, 0.42).lerp(Color(0.3, 0.6, 1.0), v))
	air.set_shader_parameter("force", smoothstep(200.0, 500.0, zoom) * 0.8)
