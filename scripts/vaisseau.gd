## La capsule des colons : elle descend sur ses moteurs, déplie ses pieds, soulève la cendre, ouvre ses pétales,
## puis les tentes du campement se dressent. `pose()` la montre déjà installée.
class_name Vaisseau
extends Node3D

const HAUT := 120.0
const DUREE := 11.0
const TAILLE := 1.25
const FERME := -2.0                      # radians : pétale relevé contre la coque

signal posee                             # les colons peuvent sortir

var corps := Node3D.new()
var camp: MeshInstance3D
var _petales: Array[Node3D] = []
var _pieds: Array[Node3D] = []
var _flammes: Array[MeshInstance3D] = []
var _feu := ShaderMaterial.new()
var _lueur := OmniLight3D.new()
var _nuage := CPUParticles3D.new()
var _fumee := CPUParticles3D.new()
var _temps := -1.0

func _maille(nom: String, ou: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = Nature.construction(nom, 0)
	ou.add_child(n)
	return n

func _init() -> void:
	add_child(corps)
	corps.scale = Vector3.ONE * TAILLE
	_maille("colonie_coque", corps)
	for k in 3:
		var bras := Node3D.new()
		bras.rotation.y = deg_to_rad(k * 120.0)
		corps.add_child(bras)
		var p := _maille("colonie_petale", bras)
		p.position = Vector3(0, 0.66, 2.06)
		_petales.append(p)
		var bras2 := Node3D.new()
		bras2.rotation.y = deg_to_rad(k * 120.0 + 60.0)
		corps.add_child(bras2)
		var q := _maille("colonie_pied", bras2)
		q.position = Vector3(0, 0.90, 1.72)
		_pieds.append(q)
	camp = _maille("colonie_camp", self)
	camp.scale = Vector3.ONE * TAILLE

func pose() -> void:
	_ouvrir(1.0)
	_deplier(1.0)
	camp.visible = true
	camp.scale = Vector3.ONE * TAILLE

func _ouvrir(u: float) -> void:
	for p in _petales:
		p.rotation.x = lerpf(FERME, 0.0, u)

func _deplier(u: float) -> void:
	for p in _pieds:
		p.rotation.x = lerpf(-1.55, 0.0, u)

func _fumer(p: CPUParticles3D, nombre: int, vie: float, taille: float, c: Color) -> void:
	var m := SphereMesh.new()
	m.radius = 0.5
	m.height = 1.0
	m.radial_segments = 10
	m.rings = 5
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material = mat
	p.mesh = m
	p.amount = nombre
	p.lifetime = vie
	p.emitting = false
	p.gravity = Vector3.ZERO
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.scale_amount_min = taille * 0.6
	p.scale_amount_max = taille * 1.4
	var croit := Curve.new()
	croit.add_point(Vector2(0, 0.25))
	croit.add_point(Vector2(1, 1.0))
	p.scale_amount_curve = croit
	var g := Gradient.new()
	g.set_color(0, c)
	g.set_color(1, Color(c, 0.0))
	p.color_ramp = g

## La descente complète. Le nœud est déjà à sa place au sol ; c'est le corps qui vient du ciel.
func descendre() -> void:
	_feu.shader = preload("res://shaders/flamme.gdshader")
	for k in 4:
		var c := CylinderMesh.new()
		c.top_radius = 0.32 if k < 3 else 0.5
		c.bottom_radius = 0.02
		c.height = 1.0
		c.radial_segments = 14
		c.rings = 6
		c.cap_top = false
		c.cap_bottom = false
		c.material = _feu
		var tuyere := Node3D.new()                 # la flamme part du haut et s'allonge vers le bas
		corps.add_child(tuyere)
		var u := deg_to_rad(k * 120.0 + 60.0)
		tuyere.position = Vector3(sin(u) * 2.02, 0.36, cos(u) * 2.02) if k < 3 else Vector3(0, -0.40, 0)
		tuyere.scale = Vector3(1, 3.4 if k < 3 else 4.6, 1)
		var n := MeshInstance3D.new()
		n.mesh = c
		n.position.y = -0.5
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tuyere.add_child(n)
		_flammes.append(n)
	_lueur.light_color = Color(1.0, 0.62, 0.28)
	_lueur.omni_range = 26.0
	_lueur.position.y = -2.0
	corps.add_child(_lueur)
	_fumer(_fumee, 46, 2.6, 1.5, Color(0.86, 0.82, 0.78, 0.35))
	_fumee.local_coords = false
	_fumee.position.y = -3.0
	_fumee.spread = 14.0
	_fumee.initial_velocity_min = 0.4
	_fumee.initial_velocity_max = 1.2
	corps.add_child(_fumee)
	_fumer(_nuage, 90, 2.4, 2.8, Color(0.66, 0.58, 0.52, 0.55))
	_nuage.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	_nuage.emission_ring_axis = Vector3.UP
	_nuage.emission_ring_radius = 2.4
	_nuage.emission_ring_inner_radius = 1.2
	_nuage.emission_ring_height = 0.3
	_nuage.direction = Vector3(0, 0.12, 1)
	_nuage.spread = 180.0
	_nuage.flatness = 0.94
	_nuage.initial_velocity_min = 5.0
	_nuage.initial_velocity_max = 11.0
	_nuage.damping_min = 3.0
	_nuage.damping_max = 5.0
	add_child(_nuage)
	camp.visible = false
	_ouvrir(0.0)
	_deplier(0.0)
	_temps = 0.0
	_avancer(0.0)

func _process(dt: float) -> void:
	if _temps >= 0.0:
		_avancer(minf(dt, 0.1))

## Où en est la descente (secondes) : aussi utilisé par les captures.
func aller(t: float) -> void:
	_temps = t
	_avancer(0.0)

func _avancer(dt: float) -> void:
	var avant := _temps
	_temps += dt
	var u := clampf(_temps / DUREE, 0.0, 1.0)
	var h := HAUT * pow(1.0 - u, 2.6)                       # vite d'abord, puis tout en douceur
	var au_sol := u >= 1.0
	var apres := _temps - DUREE
	corps.position = Vector3(sin(_temps * 0.8) * h * 0.02, h, cos(_temps * 0.7) * h * 0.02)
	corps.rotation = Vector3(sin(_temps * 0.9), 0, cos(_temps * 1.1)) * 0.035 * minf(1.0, h * 0.1)
	if au_sol:                                              # les pieds encaissent le choc
		corps.position.y = -0.16 * sin(minf(apres * 6.0, PI)) * exp(-apres * 1.5)
	_deplier(smoothstep(DUREE * 0.52, DUREE * 0.78, _temps))
	var pousse := 1.0 - smoothstep(DUREE - 0.1, DUREE + 0.5, _temps)
	_feu.set_shader_parameter("force", pousse * (0.75 + 0.5 * u))
	_lueur.light_energy = pousse * (3.0 + sin(_temps * 37.0) * 0.5)
	_fumee.emitting = pousse > 0.5 and h > 5.0
	_nuage.emitting = h < 16.0 and pousse > 0.3
	_ouvrir(smoothstep(DUREE + 1.0, DUREE + 2.8, _temps) + sin(clampf((apres - 2.8) * 5.0, 0.0, PI)) * -0.03)
	if avant < DUREE + 2.8 and _temps >= DUREE + 2.8:
		posee.emit()
	var t := clampf((apres - 5.0) / 2.2, 0.0, 1.0)          # les tentes se dressent
	camp.visible = t > 0.0
	var e := 1.0 - pow(1.0 - t, 3.0)
	camp.scale = Vector3(lerpf(0.55, 1.0, e), maxf(0.02, e + sin(t * PI) * 0.12), lerpf(0.55, 1.0, e)) * TAILLE
	if apres > 9.0:
		_temps = -1.0
		pose()
		for n in _flammes:
			n.get_parent().queue_free()
		_flammes.clear()
		for n in [_lueur, _fumee, _nuage]:
			n.queue_free()
