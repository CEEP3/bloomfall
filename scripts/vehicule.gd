## Un véhicule du garage : son châssis, ses roues qui tournent et braquent, sa suspension, ses phares et sa poussière.
class_name Vehicule
extends Node3D

# Pour chaque véhicule, ses pièces mobiles : [modèle, position, taille, sorte]
# Sortes : r roue, d roue directrice, c chenille (fixe), h hélice, f foret.
const PIECES := [
	[["roue_fine", Vector3(0, 0.2, -0.75), 0.2, "d"], ["roue_fine", Vector3(0, 0.2, 0.75), 0.2, "r"]],
	[["roue_velo", Vector3(0.62, 0.42, -0.75), 0.42, "d"], ["roue_velo", Vector3(-0.62, 0.42, -0.75), 0.42, "d"], ["roue_velo", Vector3(0, 0.42, 1.0), 0.42, "r"]],
	[["roue_crampons", Vector3(0.68, 0.42, -0.75), 0.42, "d"], ["roue_crampons", Vector3(-0.68, 0.42, -0.75), 0.42, "d"], ["roue_crampons", Vector3(0.68, 0.42, 0.75), 0.42, "r"], ["roue_crampons", Vector3(-0.68, 0.42, 0.75), 0.42, "r"]],
	[["roue_crampons", Vector3(0.70, 0.45, -1.1), 0.45, "d"], ["roue_crampons", Vector3(-0.70, 0.45, -1.1), 0.45, "d"], ["roue_crampons", Vector3(0.85, 0.80, 0.75), 0.80, "r"], ["roue_crampons", Vector3(-0.85, 0.80, 0.75), 0.80, "r"]],
	[["roue_crampons", Vector3(0.98, 0.50, -1.15), 0.50, "d"], ["roue_crampons", Vector3(-0.98, 0.50, -1.15), 0.50, "d"], ["roue_crampons", Vector3(1.0, 0.62, 1.1), 0.62, "r"], ["roue_crampons", Vector3(-1.0, 0.62, 1.1), 0.62, "r"]],
	[["roue_route", Vector3(1.05, 0.55, -1.75), 0.55, "d"], ["roue_route", Vector3(-1.05, 0.55, -1.75), 0.55, "d"], ["roue_route", Vector3(1.05, 0.55, 1.28), 0.55, "r"], ["roue_route", Vector3(-1.05, 0.55, 1.28), 0.55, "r"], ["roue_route", Vector3(1.05, 0.55, 2.52), 0.55, "r"], ["roue_route", Vector3(-1.05, 0.55, 2.52), 0.55, "r"]],
	[], [],
	[["helice", Vector3(0, 2.10, 1.75), 1.0, "h"]],
	[["helice", Vector3(1.35, 6.35, 1.02), 0.72, "h"], ["helice", Vector3(-1.35, 6.35, 1.02), 0.72, "h"]],
]
const DOUX := [0.4, 0.5, 1.0, 0.9, 1.3, 0.8, 0.5, 0.5, 0.35, 0.2]       # souplesse de la suspension

var modele := -1
var caisse := Node3D.new()               # tout ce qui repose sur la suspension
var _roues: Array = []                   # [nœud de braquage, nœud qui roule, rayon, sorte]
var _braque := 0.0
var _allure := 0.0
var _cap := Vector3.ZERO
var _temps := 0.0
var _poussiere := CPUParticles3D.new()
var _feu := SpotLight3D.new()

static func _maille(nom: String) -> ArrayMesh:
	var m: ArrayMesh = load("res://modeles/%s.res" % nom)
	m.surface_set_material(0, Nature.batisse_proche())
	if m.get_surface_count() > 1:
		m.surface_set_material(1, Nature.verre_proche())
	return m

func _init() -> void:
	add_child(caisse)
	var grain := SphereMesh.new()
	grain.radius = 0.5
	grain.height = 1.0
	grain.radial_segments = 8
	grain.rings = 4
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	grain.material = mat
	_poussiere.mesh = grain
	_poussiere.amount = 26
	_poussiere.lifetime = 1.3
	_poussiere.emitting = false
	_poussiere.local_coords = false
	_poussiere.spread = 40.0
	_poussiere.initial_velocity_min = 0.6
	_poussiere.initial_velocity_max = 1.8
	_poussiere.gravity = Vector3.ZERO
	_poussiere.scale_amount_min = 0.5
	_poussiere.scale_amount_max = 1.3
	var c := Curve.new()
	c.add_point(Vector2(0, 0.25))
	c.add_point(Vector2(1, 1.0))
	_poussiere.scale_amount_curve = c
	var g := Gradient.new()
	g.set_color(0, Color(0.56, 0.49, 0.44, 0.42))
	g.set_color(1, Color(0.60, 0.54, 0.50, 0.0))
	_poussiere.color_ramp = g
	_poussiere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_poussiere)
	_feu.light_color = Color(1.0, 0.88, 0.62)
	_feu.spot_range = 24.0
	_feu.spot_angle = 34.0
	_feu.shadow_enabled = false
	_feu.visible = false
	caisse.add_child(_feu)

func choisir(k: int) -> void:
	if k == modele:
		return
	modele = k
	for n in caisse.get_children() + get_children():
		if n is MeshInstance3D or n.has_meta("piece"):
			n.queue_free()
	_roues.clear()
	visible = k >= 0
	if k < 0:
		return
	_poser(caisse, _maille("vehicule_%d" % k))
	for p in PIECES[k]:
		_piece(p[0], p[1], Vector3.ONE * p[2], p[2], p[3])
	if k == 6 or k == 7:
		for s in [-1.05, 1.05]:
			_poser(self, _maille("chenille")).position = Vector3(s, 0, 0)
			for z in [-1.15, 1.15]:
				_piece("galet", Vector3(s, 0.45, z), Vector3(0.62, 0.36, 0.36), 0.36, "r")
			for z in [-0.62, 0.0, 0.62]:
				_piece("galet", Vector3(s, 0.28, z), Vector3(0.62, 0.20, 0.20), 0.20, "r")
	if k == 6:
		_piece("foret", Vector3(0, 1.05, -1.70), Vector3(0.86, 0.86, 0.80), 1.0, "f")
	_poussiere.position = Vector3(0, 0.25, 1.4 if k > 1 else 0.8)
	_poussiere.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	_poussiere.emission_box_extents = Vector3(1.0 if k > 1 else 0.2, 0.05, 0.3)
	var bec: Vector2 = Economie.VEHICULES[k].bec
	_feu.position = Vector3(0, minf(1.6, bec.y) if k < 9 else 5.9, -bec.x * 0.8)
	_feu.rotation.x = -0.20 if k < 9 else -0.6

func _poser(ou: Node3D, m: Mesh) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = m
	ou.add_child(n)
	return n

func _piece(nom: String, p: Vector3, taille: Vector3, rayon: float, sorte: String) -> void:
	var pivot := Node3D.new()
	pivot.set_meta("piece", true)
	pivot.position = p
	(caisse if sorte in ["h", "f"] else self).add_child(pivot)
	var n := _poser(pivot, _maille(nom))
	n.scale = taille
	_roues.append([pivot, n, rayon, sorte])

## vitesse : m/s ; cap : la direction regardée, dans le monde ; soir : 0 à 1 ; cendre : roule-t-on sur la cendre ?
func animer(dt: float, vitesse: float, cap: Vector3, soir: float, cendre: bool) -> void:
	if modele < 0:
		return
	_temps += dt
	_allure = lerpf(_allure, vitesse, minf(1.0, dt * 4.0))
	var virage := 0.0
	if _cap != Vector3.ZERO and dt > 0.0:
		virage = clampf(_cap.cross(cap).dot(global_basis.y) / dt * 0.35, -1.0, 1.0)
	_cap = cap
	_braque = lerpf(_braque, virage, minf(1.0, dt * 6.0))
	for r in _roues:
		match r[3]:
			"h": r[1].rotate_object_local(Vector3.BACK, -dt * (4.0 + _allure * 2.4))
			"f": r[1].rotate_object_local(Vector3.BACK, -dt * (1.0 + _allure * 1.6))
			_: r[1].rotation.x -= _allure * dt / r[2]
		if r[3] == "d":
			r[0].rotation.y = _braque * 0.5
	var doux: float = DOUX[modele]
	var v := clampf(_allure / 6.0, 0.0, 1.0)
	if modele >= 8:                          # sur l'air : un lent balancement, même à l'arrêt
		caisse.position.y = sin(_temps * 1.5) * 0.07 + 0.04
		caisse.rotation = Vector3(-0.05 * v + sin(_temps * 0.9) * 0.012, 0, _braque * 0.14 + sin(_temps * 1.2) * 0.012)
	else:
		caisse.position.y = (sin(_temps * 11.0) * 0.016 + sin(_temps * 17.3) * 0.010) * v * doux
		caisse.rotation = Vector3((sin(_temps * 9.1) * 0.010 + 0.012) * v * doux, 0, -_braque * 0.07 * doux)
	_poussiere.emitting = cendre and _allure > 1.0 and modele < 9
	_feu.visible = soir > 0.25
	_feu.light_energy = soir * 5.0
