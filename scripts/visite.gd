## Visite en 3D du jardin d'un ami (lot 2, « les jardins des amis ») : son globe, coloré d'après sa carte postale,
## avec des arbres là où sa planète a reverdi, ses villages posés à leur place (cartes de version 2) et leur liste. Affichage seul : la carte vient de
## Jardin.valide() et toutes les couleurs et positions de Jardin. On fait tourner le globe à la souris (glisser),
## la molette rapproche, Échap ou « Retour » referme.
class_name Visite
extends Control

const ARBRES := 700                     # un seul MultiMesh : deux dessins de plus, quelques milliers de triangles
const RECUL_MIN := 2.2
const RECUL_MAX := 6.0

var vue := SubViewport.new()
var globe := MeshInstance3D.new()
var arbres := MultiMeshInstance3D.new()
var maisons := MultiMeshInstance3D.new()   # les murs de toutes les maisons des villages, en un seul dessin
var toits := MultiMeshInstance3D.new()     # et leurs toits, en un autre
var noms := Node3D.new()                   # le nom de chaque village, au-dessus de ses maisons
var pivot := Node3D.new()               # ce qui tourne : le globe et ses arbres
var camera := Camera3D.new()
var titre: Label
var details: Label
var recul := 3.2
var tirer := false
var repos := 0.0                        # après un glisser, le globe attend un peu avant de retourner seul

func _init() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	var fond := ColorRect.new()
	fond.color = Color(0.02, 0.03, 0.06)
	fond.set_anchors_preset(Control.PRESET_FULL_RECT)
	fond.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(fond)
	var cadre := SubViewportContainer.new()
	cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
	cadre.stretch = true
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(cadre)
	vue.own_world_3d = true
	vue.transparent_bg = false
	vue.msaa_3d = Viewport.MSAA_2X
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED
	cadre.add_child(vue)
	_faire_scene()
	_faire_panneau()

func _faire_scene() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.03, 0.06)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.6, 0.75)
	env.ambient_light_energy = 0.35
	var monde := WorldEnvironment.new()
	monde.environment = env
	vue.add_child(monde)
	var soleil := DirectionalLight3D.new()
	soleil.light_energy = 1.25
	soleil.light_color = Color(1.0, 0.95, 0.85)
	vue.add_child(soleil)
	soleil.look_at_from_position(Vector3(-3, 2, 3), Vector3.ZERO)
	vue.add_child(camera)
	camera.fov = 40.0
	vue.add_child(pivot)
	pivot.add_child(globe)
	pivot.add_child(arbres)
	pivot.add_child(maisons)
	pivot.add_child(toits)
	pivot.add_child(noms)
	# Le halo bleuté autour de la planète : une sphère un peu plus grande, plus claire sur les bords.
	var halo := MeshInstance3D.new()
	var boule := SphereMesh.new()
	boule.radius = 1.035
	boule.height = 2.07
	halo.mesh = boule
	var ombre := Shader.new()
	ombre.code = """shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never;
void fragment() {
	float bord = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = vec3(0.35, 0.6, 1.0);
	ALPHA = pow(bord, 3.0) * 0.8;
}"""
	var mat := ShaderMaterial.new()
	mat.shader = ombre
	halo.material_override = mat
	vue.add_child(halo)
	# Les étoiles, quelques points fixes au loin.
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var points := PackedVector3Array()
	for k in 400:
		points.append(Vector3(rng.randfn(), rng.randfn(), rng.randfn()).normalized() * 40.0)
	var ciel := ArrayMesh.new()
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = points
	ciel.add_surface_from_arrays(Mesh.PRIMITIVE_POINTS, a)
	var etoiles := MeshInstance3D.new()
	etoiles.mesh = ciel
	var blanc := StandardMaterial3D.new()
	blanc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	blanc.albedo_color = Color(0.9, 0.92, 1.0)
	blanc.use_point_size = true
	blanc.point_size = 2.0
	etoiles.material_override = blanc
	vue.add_child(etoiles)

func _faire_panneau() -> void:
	var page := PanelContainer.new()
	page.add_theme_stylebox_override("panel", Carte.fond(Color(Carte.PAGE, 0.94), 20, 16, 12))
	page.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT, Control.PRESET_MODE_MINSIZE, 18)
	page.custom_minimum_size.x = 330
	add_child(page)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 8)
	page.add_child(boite)
	titre = Label.new()
	titre.add_theme_font_size_override("font_size", 22)
	titre.add_theme_color_override("font_color", Carte.BRIQUE)
	boite.add_child(titre)
	details = Label.new()
	details.add_theme_font_size_override("font_size", 15)
	details.add_theme_color_override("font_color", Carte.ENCRE)
	details.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	details.custom_minimum_size.x = 300
	boite.add_child(details)
	var aide := Label.new()
	aide.add_theme_font_size_override("font_size", 13)
	aide.add_theme_color_override("font_color", Carte.DOUX)
	aide.text = "Glisse pour faire tourner la planète,\nmolette pour t'approcher."
	boite.add_child(aide)
	var retour := Button.new()
	retour.text = "Retour (Échap)"
	retour.add_theme_font_size_override("font_size", 15)
	Carte.habiller(retour)
	retour.pressed.connect(fermer)
	boite.add_child(retour)

## Ouvre la visite d'une carte déjà validée par Jardin.valide(). `moi` : c'est notre propre carte.
func ouvrir(carte: Dictionary, moi := false) -> void:
	var octets := Jardin.lire_carte(carte)
	if octets.is_empty():
		return
	globe.mesh = _globe(octets)
	arbres.multimesh = _arbres(Jardin.bosquets(octets, ARBRES, hash(carte.carte)))
	_villages(carte)
	titre.text = "Ta planète" if moi else "Chez %s" % (carte.jardinier if carte.jardinier != "" else "ton ami")
	var t := "%s de planète vivante\n%d plante(s), %d espèce(s) d'animaux relâchée(s)" % [
		str(snappedf(carte.vie * 100.0, 0.1)).replace(".", ",") + " %", carte.plantes, carte.animaux]
	var villages := Jardin.lignes_villages(carte)
	t += "\n\n" + ("Pas encore de village." if villages.is_empty() else "Villages :\n• " + "\n• ".join(villages))
	if carte.heure > 0 and not moi:
		var quand := Time.get_datetime_dict_from_unix_time(carte.heure)
		t += "\n\nCarte envoyée le %02d/%02d/%d." % [quand.day, quand.month, quand.year]
	details.text = t
	pivot.basis = Basis(Vector3.RIGHT, 0.85)            # la capsule (en haut du globe) un peu tournée vers nous
	recul = 3.9
	repos = 0.0
	visible = true
	vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_placer_camera()

func fermer() -> void:
	visible = false
	tirer = false
	vue.render_target_update_mode = SubViewport.UPDATE_DISABLED     # rien à dessiner quand elle est fermée

func _process(delta: float) -> void:
	if not visible:
		return
	repos -= delta
	if not tirer and repos <= 0.0:
		pivot.rotate(Vector3.UP, delta * 0.12)
	# Les noms des villages s'effacent doucement quand leur village part de l'autre côté de la planète.
	for nom: Label3D in noms.get_children():
		var ou := nom.global_position
		var face := ou.normalized().dot((camera.global_position - ou).normalized())
		nom.modulate.a = clampf((face - 0.05) * 5.0, 0.0, 1.0)
		nom.outline_modulate.a = nom.modulate.a * 0.9

func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton:
		if e.button_index == MOUSE_BUTTON_LEFT:
			tirer = e.pressed
			repos = 2.5
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_UP:
			recul = maxf(RECUL_MIN, recul * 0.9)
		elif e.pressed and e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			recul = minf(RECUL_MAX, recul / 0.9)
		_placer_camera()
		accept_event()
	elif e is InputEventMouseMotion and tirer:
		var r: Vector2 = e.relative * 0.006
		pivot.global_rotate(Vector3.UP, r.x)
		pivot.global_rotate(Vector3.RIGHT, r.y)
		repos = 2.5
		accept_event()

func _placer_camera() -> void:
	# Le globe un peu à droite, pour laisser la place au panneau à gauche.
	camera.position = Vector3(-0.5 * recul / 3.9, 0.0, recul)
	camera.look_at(Vector3(-0.5 * recul / 3.9, 0.0, 0.0))

## Le globe : une sphère dont chaque sommet prend la couleur du carré de la carte en dessous.
func _globe(octets: PackedByteArray) -> ArrayMesh:
	var boule := SphereMesh.new()
	boule.radius = 1.0                  # 0,5 par défaut
	boule.height = 2.0
	boule.radial_segments = 192
	boule.rings = 96
	var a := boule.get_mesh_arrays()
	var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var couleurs := PackedColorArray()
	couleurs.resize(sommets.size())
	for k in sommets.size():
		couleurs[k] = Jardin.couleur(Jardin.vie_en(octets, sommets[k].normalized()))
	a[Mesh.ARRAY_COLOR] = couleurs
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	m.surface_set_material(0, mat)
	return m

## Chaque village dont on connaît la place : quelques maisons (plus il est grand, plus il y en a) et son nom.
func _villages(carte: Dictionary) -> void:
	for n in noms.get_children():
		n.queue_free()
	var lieux := Jardin.lieux_villages(carte)
	var places: Array[Transform3D] = []
	for k in lieux.size():
		var haut := lieux[k]
		if haut == Vector3.ZERO:
			continue                    # carte d'avant la version 2 : le village est seulement dans la liste
		var v: Dictionary = carte.villages[k]
		var cote := haut.cross(Vector3.FORWARD if absf(haut.y) > 0.9 else Vector3.UP).normalized()
		var devant := cote.cross(haut)
		var rng := RandomNumberGenerator.new()
		rng.seed = k * 7 + 1
		@warning_ignore("integer_division")
		var combien := mini(3 + 2 * int(v.rang) + int(v.habitants) / 6, 12)
		for m in combien:
			var angle := rng.randf() * TAU
			var loin := 0.01 + 0.035 * sqrt(rng.randf())
			var ici := (haut + (cote * cos(angle) + devant * sin(angle)) * loin).normalized()
			var c2 := ici.cross(Vector3.FORWARD if absf(ici.y) > 0.9 else Vector3.UP).normalized()
			var b := Basis(c2, ici, c2.cross(ici)).rotated(ici, rng.randf() * TAU)
			places.append(Transform3D(b, ici))
		var nom := Label3D.new()
		nom.text = v.nom if v.nom != "" else "Sans nom"
		nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nom.fixed_size = true
		nom.pixel_size = 0.0008
		nom.font_size = 28
		nom.outline_size = 9
		nom.no_depth_test = true        # jamais coupé par le bord du globe : _process l'efface quand il passe derrière
		nom.offset = Vector2(0.0, 22.0)
		nom.modulate = Color(1.0, 0.95, 0.8)
		nom.outline_modulate = Color(0.05, 0.05, 0.08, 0.9)
		nom.position = haut * 1.03
		noms.add_child(nom)
	maisons.multimesh = _multi(_mur(), places, Vector3(0.0, 0.009, 0.0))
	toits.multimesh = _multi(_toit(), places, Vector3(0.0, 0.0225, 0.0))

func _multi(forme: Mesh, places: Array[Transform3D], hausse: Vector3) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = forme
	mm.instance_count = places.size()
	for k in places.size():
		var t := places[k]
		mm.set_instance_transform(k, Transform3D(t.basis, t.origin + t.basis * hausse))
	return mm

func _mur() -> Mesh:
	var boite := BoxMesh.new()
	boite.size = Vector3(0.019, 0.018, 0.015)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.86, 0.78, 0.62)
	mat.roughness = 0.9
	boite.material = mat
	return boite

func _toit() -> Mesh:
	var prisme := PrismMesh.new()
	prisme.size = Vector3(0.024, 0.009, 0.019)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.72, 0.30, 0.20)
	mat.roughness = 0.85
	prisme.material = mat
	return prisme

## De petits sapins (cônes verts) posés debout sur la planète.
func _arbres(lieux: PackedVector3Array) -> MultiMesh:
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.012
	cone.height = 0.035
	cone.radial_segments = 6
	cone.rings = 1
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.16, 0.42, 0.18)
	mat.roughness = 0.95
	cone.material = mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = cone
	mm.instance_count = lieux.size()
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	for k in lieux.size():
		var haut := lieux[k]
		var cote := haut.cross(Vector3.FORWARD if absf(haut.y) > 0.9 else Vector3.UP).normalized()
		var b := Basis(cote, haut, cote.cross(haut)).scaled(Vector3.ONE * rng.randf_range(0.7, 1.4))
		mm.set_instance_transform(k, Transform3D(b, haut * (1.0 + 0.012 * b.get_scale().y)))
	return mm
