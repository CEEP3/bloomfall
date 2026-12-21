## La pièce du QG : une vraie pièce ronde où Pousse marche. Chaque information a son objet : la planète en lumière au
## milieu, l'établi, la table des villages, la maquette du QG, le poste de commande, le grand hublot, la porte.
## Elle grandit et se meuble avec les paliers du QG.
class_name Interieur
extends Node3D

const COUCHE := 1 << 19                  # seule cette couche est dessinée quand on est dedans
const RAYONS := [4.7, 5.7, 6.7]
var allure := 4.2
var pres := 1.35
var centre := 1.45                       # rayon de ce qui occupe le milieu
var ecart := 1.15                        # Pousse se décale pour laisser voir l'objet
var solides := {"etabli": 1.15, "villages": 1.15, "plan": 1.15, "radio": 1.15, "espace": 0.8, "souvenirs": 0.85}
var gros_titre := 0.0040
var petit_titre := 0.0028
## id : nom affiché, angle (degrés, 270 = au fond), distance au mur, hauteur de l'étiquette
var meubles := {
	"planete": ["La planète", 90.0, 0.0, 3.1],
	"etabli": ["Améliorations", 2.0, 0.75, 2.75],
	"villages": ["Les villages", 172.0, 1.35, 1.75],
	"plan": ["Agrandir le QG", 315.0, 0.65, 2.75],
	"radio": ["Réglages", 205.0, 0.65, 2.0],
	"espace": ["Voir l'espace", 270.0, 0.35, 3.7],
	"souvenirs": ["Les anciens jardiniers", 110.0, 0.8, 2.75],
	"porte": ["Sortir", 90.0, 0.2, 1.7],
}

var niveau := -1
var souvenirs := 0                       # combien d'anciens ont parlé : autant de cristaux sur l'étagère
var _cristaux: Array[MeshInstance3D] = []
var bouge := false
var ou := Vector3(0, 0, 3.2)             # Pousse, dans la pièce
var cap := Vector3(0, 0, -1)
var pousse := Pousse.new()
var proche := ""                         # le meuble à portée
var vers_meuble := ""                    # celui où l'on va après un clic
var ouvert := ""                         # celui dont l'écran est ouvert
var etiquettes := {}
var maquette := Node3D.new()             # la planète en miniature
var pourcent := Label3D.new()
var env := Environment.new()
var _soleil := DirectionalLight3D.new()
var _lampes: Array[OmniLight3D] = []
var _meubles: Array[Node3D] = []
var _espace := ShaderMaterial.new()
var _points: Array[MeshInstance3D] = []
var _oeil := Vector3(0, 6, 9)
var _but := Vector3.ZERO
var _temps := 0.0
var _mat: ShaderMaterial

func rayon() -> float: return RAYONS[clampi(niveau / 2, 0, 2)]

## Ce que toutes les pièces ont en commun : Pousse, la lumière, les étiquettes.
func _ambiance() -> void:
	_mat = Nature.batisse_proche().duplicate()
	_mat.set_shader_parameter("nuit", 0.55)
	add_child(pousse)
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.050, 0.068, 0.095)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.72, 0.70, 0.78)
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 1.6
	env.glow_enabled = true
	env.glow_intensity = 0.5
	_soleil.rotation = Vector3(-0.95, 0.55, 0)
	_soleil.light_color = Color(1.0, 0.90, 0.76)
	_soleil.shadow_enabled = true
	_soleil.directional_shadow_max_distance = 26.0
	_soleil.light_cull_mask = COUCHE
	add_child(_soleil)
	for id in meubles:
		var t := Label3D.new()
		_ecrire(t, petit_titre, Color.WHITE)
		t.text = meubles[id][0]
		add_child(t)
		etiquettes[id] = t

func preparer(planete: Planete) -> void:
	position = Vector3(0, -2600, 0)
	_ambiance()
	for f in [[Vector3(0, 1.9, 0), Color(0.40, 1.0, 0.90), 4.2], [Vector3(3.4, 2.5, 0.6), Color(1.0, 0.74, 0.42), 4.5], [Vector3(-3.4, 2.5, 0.2), Color(1.0, 0.74, 0.42), 4.5]]:
		var l := OmniLight3D.new()
		l.position = f[0]
		l.light_color = f[1]
		l.omni_range = f[2]
		l.light_cull_mask = COUCHE
		add_child(l)
		_lampes.append(l)
	# La vraie planète, en tout petit : les mêmes tuiles que dehors, donc toujours à jour.
	var boule := Node3D.new()
	boule.scale = Vector3.ONE * (0.78 / Globe.RAYON)
	maquette.position = Vector3(0, 1.95, 0)
	maquette.rotation.z = 0.35
	maquette.add_child(boule)
	add_child(maquette)
	for t in planete._tuiles:
		if not t[1] is MeshInstance3D:
			continue
		var n := MeshInstance3D.new()
		n.mesh = t[1].mesh
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		boule.add_child(n)
	var bulle := MeshInstance3D.new()
	var sb := SphereMesh.new()
	sb.radius = 0.86
	sb.height = 1.72
	var mb := StandardMaterial3D.new()
	mb.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mb.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mb.albedo_color = Color(0.45, 1.0, 0.92, 0.10)
	sb.material = mb
	bulle.mesh = sb
	bulle.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	maquette.add_child(bulle)
	var cone := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = 0.62
	cy.bottom_radius = 0.45
	cy.height = 0.55
	cy.cap_top = false
	cy.cap_bottom = false
	cy.material = mb
	cone.mesh = cy
	cone.position.y = 1.16
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(cone)
	_ecrire(pourcent, 0.0052, Color(0.62, 1.0, 0.86))
	pourcent.position = Vector3(0, 3.02, 0)
	add_child(pourcent)
	_espace.shader = preload("res://shaders/espace.gdshader")

func _ecrire(l: Label3D, taille: float, c: Color) -> void:
	l.font_size = 72
	l.pixel_size = taille
	l.modulate = c
	l.outline_size = 22
	l.outline_modulate = Color(0.02, 0.05, 0.07, 0.85)
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true

## Là où l'objet est posé, et là où Pousse se tient devant.
func _place(id: String) -> Vector3:
	var g := deg_to_rad(meubles[id][1])
	return Vector3(cos(g), 0, sin(g)) * (rayon() - meubles[id][2]) if id != "planete" else Vector3.ZERO

func devant(id: String) -> Vector3:
	match id:
		"planete": return Vector3(0, 0, 2.0)
		"villages": return _place(id) * ((_place(id).length() - 1.9) / _place(id).length())
		"porte": return Vector3(0, 0, rayon() - 0.45)
	return _place(id) * ((_place(id).length() - 1.25) / _place(id).length())

func _poser(nom: String, g: float, d: float) -> Node3D:
	var n := MeshInstance3D.new()
	n.mesh = Nature.maille("int_" + nom, 0)
	n.set_surface_override_material(0, _mat)
	if n.mesh.get_surface_count() > 1:
		n.set_surface_override_material(1, Nature.verre_proche())
	var u := deg_to_rad(g)
	n.position = Vector3(cos(u), 0, sin(u)) * d
	n.rotation.y = deg_to_rad(270.0 - g)     # la façade (+z) regarde le milieu
	add_child(n)
	_meubles.append(n)
	return n

## Reconstruit la pièce pour ce palier du QG.
func meubler(n: int) -> void:
	if n == niveau:
		return
	niveau = n
	for m in _meubles:
		m.queue_free()
	_meubles.clear()
	var r := rayon()
	@warning_ignore("integer_division")
	_poser("salle%d" % clampi(n / 2, 0, 2), 270, 0)
	_poser("socle", 270, 0)
	_poser("etabli", meubles.etabli[1], r - meubles.etabli[2])
	_poser("table", meubles.villages[1], r - meubles.villages[2])
	_poser("plan", meubles.plan[1], r - meubles.plan[2])
	_poser("radio", meubles.radio[1], r - meubles.radio[2])
	var h := _poser("hublot", 270, r - 0.30)
	var vue := MeshInstance3D.new()          # l'espace, juste derrière le cadre
	vue.mesh = _rond(1.18)
	vue.material_override = _espace
	vue.position = Vector3(0, 1.95, 0.03)
	vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	h.add_child(vue)
	_poser("nid", 48, r - 1.0)
	if n >= 1:
		_poser("serre", 236, r - 0.45)
	if n >= 2:
		_poser("batterie", 26 if n < 4 else 24, r - 0.55)
	if n >= 3:
		_poser("antenne", 338, r - 0.50)
	if n >= 4:
		_poser("teleport", 136, r - 2.1)
	if n >= 5:
		_poser("arbre", 247, r - 1.5)
		_poser("arbre", 293, r - 1.5)
	var etagere := _poser("souvenirs", meubles.souvenirs[1], r - meubles.souvenirs[2])
	_cristaux.clear()
	for k in 5:
		var c := MeshInstance3D.new()
		c.mesh = Formes.boule(0.065, 0.20, 6, 4)
		var mc := StandardMaterial3D.new()
		mc.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mc.albedo_color = [Color(0.45, 1.0, 0.88), Color(1.0, 0.80, 0.42), Color(0.55, 0.80, 1.0), Color(0.80, 0.62, 1.0), Color(1.0, 0.92, 0.60)][k]
		c.material_override = mc
		c.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		c.position = Vector3(cos(deg_to_rad(20.0 + k * 35.0)) * 0.42, 1.20, sin(deg_to_rad(20.0 + k * 35.0)) * 0.42)
		c.visible = k < souvenirs
		etagere.add_child(c)
		_cristaux.append(c)
	for id in meubles:
		etiquettes[id].position = _place(id) + Vector3(0, meubles[id][3], 0)
	# Au début, la capsule vit sur ses lampes de secours ; la centrale puis le dôme l'éclairent vraiment.
	var clair: float = [0.45, 0.55, 0.85, 0.9, 1.0, 1.15][clampi(n, 0, 5)]
	_soleil.light_energy = 0.75 * clair
	env.ambient_light_energy = 0.30 + 0.28 * clair
	_lampes[0].light_energy = 1.6
	_lampes[1].light_energy = 1.5
	_lampes[2].light_energy = 1.5
	_couche(self)

func _rond(r: float) -> ArrayMesh:
	var p := PackedVector3Array([Vector3.ZERO])
	var uv := PackedVector2Array([Vector2(0.5, 0.5)])
	var idx := PackedInt32Array()
	for k in 49:
		var u := k * TAU / 48.0
		p.append(Vector3(cos(u) * r, sin(u) * r, 0))
		uv.append(Vector2(0.5 + cos(u) * 0.5, 0.5 - sin(u) * 0.5))
		if k < 48:
			idx.append_array([0, k + 2, k + 1])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = p
	t[Mesh.ARRAY_TEX_UV] = uv
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m

static func sur_couche(n: Node) -> void:
	if n is VisualInstance3D:
		n.layers = COUCHE
	for e in n.get_children():
		sur_couche(e)

func _couche(n: Node) -> void:
	if n is VisualInstance3D:
		n.layers = COUCHE
	for e in n.get_children():
		_couche(e)

## On entre : Pousse passe la porte ; les villages et le QG sont piqués sur la petite planète.
func entrer(n: int, vie: float, villages: Array) -> void:
	meubler(n)
	for k in _cristaux.size():
		_cristaux[k].visible = k < souvenirs
	ou = Vector3(0, 0, rayon() - 0.9)
	cap = Vector3(0, 0, -1)
	ouvert = ""
	vers_meuble = ""
	_espace.set_shader_parameter("vie", vie)
	for p in _points:
		p.queue_free()
	_points.clear()
	for k in villages.size() + 1:
		var d: Vector3 = Economie.BASE if k == 0 else villages[k - 1]
		var m := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.030 if k == 0 else 0.022
		s.height = s.radius * 2.0
		s.radial_segments = 8
		s.rings = 4
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color(0.4, 1.0, 0.95) if k == 0 else Color(1.0, 0.66, 0.25)
		s.material = mat
		m.mesh = s
		m.position = d * 0.80
		maquette.add_child(m)
		_points.append(m)
	_couche(maquette)
	_oeil = Vector3(0, rayon() * 1.05, rayon() * 2.1)
	_but = Vector3(0, 1.0, 0)

## sens : la direction demandée au clavier (x : droite, y : vers le fond). Renvoie le meuble atteint après un clic, ou "".
func animer(dt: float, sens: Vector2) -> String:
	_temps += dt
	maquette.rotate_object_local(Vector3.UP, dt * 0.12)
	var arrive := ""
	var pas := Vector3.ZERO
	if ouvert == "":
		if sens.length() > 0.1:
			vers_meuble = ""
			pas = Vector3(sens.x, 0, -sens.y).normalized()
		elif vers_meuble != "":
			var reste := devant(vers_meuble) - ou
			if reste.length() < 0.25:
				arrive = vers_meuble
				vers_meuble = ""
			else:
				pas = reste.normalized()
				var c := Vector2(ou.x, ou.z)       # la planète est au milieu : on en fait le tour
				if c.length() < centre + 0.45 and centre > 0.0 and pas.dot(-ou.normalized()) > 0.1:
					var cote := Vector3(-ou.z, 0, ou.x).normalized()
					pas = cote * signf(cote.dot(reste) + 0.001)
	bouge = pas != Vector3.ZERO
	if pas != Vector3.ZERO:
		ou += pas * allure * dt
		cap = cap.slerp(pas, minf(1.0, dt * 10.0)).normalized() if cap.dot(pas) > -0.98 else (cap + Vector3(-cap.z, 0, cap.x) * 0.3).normalized()
	var plan := Vector2(ou.x, ou.z)
	if plan.length() < centre:
		plan = plan.normalized() * centre if plan.length() > 0.01 else Vector2(0, centre)
	var bord := rayon() - (0.4 if absf(ou.x) < 0.8 and ou.z > 0.0 else 0.75)
	plan = plan.limit_length(bord)
	ou = Vector3(plan.x, 0, plan.y)
	for id in solides:                       # les meubles sont solides
		var p := _place(id)
		var gros: float = solides[id]
		if ou.distance_to(p) < gros:
			ou = p + (ou - p).normalized() * gros
	if ouvert != "":
		var vue := Vector3(0, 0, 1) if ouvert == "planete" else -_place(ouvert).normalized()
		ou = ou.lerp(devant(ouvert) - Vector3.UP.cross(vue) * ecart, minf(1.0, dt * 4.0))     # il se décale pour laisser voir
		var face := (_place(ouvert) - ou).normalized()
		cap = cap.slerp(face, minf(1.0, dt * 8.0)).normalized() if cap.dot(face) > -0.98 else (cap + Vector3(-cap.z, 0, cap.x) * 0.3).normalized()
	pousse.transform = Transform3D(Basis(cap.cross(Vector3.UP), Vector3.UP, -cap).scaled_local(Vector3.ONE * Pousse.TAILLE), ou)
	pousse.animer(dt, allure if pas != Vector3.ZERO else 0.0, 0.0, 1.0)
	proche = ""
	var mieux := pres
	for id in meubles:
		var d := ou.distance_to(devant(id))
		if d < mieux:
			mieux = d
			proche = id
	for id in meubles:
		var t: Label3D = etiquettes[id]
		t.visible = ouvert == ""
		t.modulate = Color(1.0, 0.86, 0.45) if id == proche else Color(1, 1, 1, 0.85)
		t.pixel_size = lerpf(t.pixel_size, gros_titre if id == proche else petit_titre, minf(1.0, dt * 8.0))
	pourcent.visible = ouvert == "" or ouvert == "planete"
	maquette.visible = pourcent.visible      # elle ne passe pas devant l'objet consulté
	if etiquettes.has("planete"):
		etiquettes.planete.position.y = 3.42
	return arrive

## Le meuble sous la souris, ou "".
func sous(camera: Camera3D, souris: Vector2, ecran: Vector2) -> String:
	var mieux := ecran.y * 0.13
	var qui := ""
	for id in meubles:
		var bas := _place(id) + Vector3(0, 0.6, 0)
		var haut := _place(id) + Vector3(0, float(meubles[id][3]), 0)
		var a := camera.unproject_position(global_position + bas)
		var b := camera.unproject_position(global_position + haut)
		var d := souris.distance_to(Geometry2D.get_closest_point_to_segment(souris, a, b))
		if d < mieux:
			mieux = d
			qui = id
	return qui

func placer_camera(camera: Camera3D, dt: float) -> void:
	var r := rayon()
	var oeil := Vector3(ou.x * 0.25, r * 0.92, r * 1.95)
	var but := Vector3(ou.x * 0.35, 0.9, ou.z * 0.15 - 0.4)
	if ouvert != "" and ouvert != "porte":
		# Devant l'objet, qui se retrouve dans la moitié gauche : son écran s'ouvre à droite.
		var p := _place(ouvert)
		var face := Vector3(0, 0, 1) if ouvert == "planete" else -p.normalized()
		var droite := Vector3.UP.cross(face)
		var haut := 1.95 if ouvert == "planete" else 1.35
		oeil = p + face * (5.2 if ouvert == "planete" else 4.9) + Vector3(0, haut + 1.3, 0) + droite * 1.35
		but = p + Vector3(0, haut, 0) + droite * 1.35
	_viser(camera, oeil, but, dt)

func _viser(camera: Camera3D, oeil: Vector3, but: Vector3, dt: float) -> void:
	var v := minf(1.0, dt * 4.0) if dt > 0.0 else 1.0
	_oeil = _oeil.lerp(oeil, v)
	_but = _but.lerp(but, v)
	camera.cull_mask = COUCHE
	camera.environment = env
	camera.far = 200.0
	camera.look_at_from_position(global_position + _oeil, global_position + _but, Vector3.UP)
