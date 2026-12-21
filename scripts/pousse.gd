## Pousse : son corps articulé et ses gestes (marcher, arroser, planter, conduire, regarder autour de lui).
class_name Pousse
extends Node3D

const TAILLE := 0.88
const HANCHE := 0.60

var tronc := Node3D.new()                # tout sauf les jambes
var tete := Node3D.new()
var germe := MeshInstance3D.new()
var epaules: Array[Node3D] = []          # la lance à droite, la pince à gauche
var coudes: Array[Node3D] = []
var jambes: Array[Node3D] = []
var assis := false
var humeur := 0.0                        # voir visage.gdshader
var _visage: ShaderMaterial
var _citerne: ShaderMaterial
var _temps := 0.0
var _pas := 0.0
var _allure := 0.0                       # 0 à l'arrêt, 1 en marche
var _jet := 0.0
var _plante := 0.0                       # secondes restantes du geste de planter
var _joie := 0.0
var _regard := Vector2.ZERO
var _regard_voulu := Vector2.ZERO
var _attente := 1.0

func _init() -> void:
	var corps := _morceau("corps", tronc)
	corps.scale = Vector3.ONE
	add_child(tronc)
	tete.position = Vector3(0, 0.93, 0)
	tronc.add_child(tete)
	_morceau("tete", tete)
	germe.mesh = _maille("germe")
	germe.position = Vector3(0, 0.585, 0)
	tete.add_child(germe)
	_visage = ShaderMaterial.new()
	_visage.shader = preload("res://shaders/visage.gdshader")
	var ecran := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(0.58, 0.29)
	ecran.mesh = q
	ecran.material_override = _visage
	ecran.position = Vector3(0, 0.26, -0.338)
	ecran.rotation.y = PI
	ecran.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tete.add_child(ecran)
	_citerne = ShaderMaterial.new()
	_citerne.shader = preload("res://shaders/citerne.gdshader")
	var eau := MeshInstance3D.new()
	var q2 := QuadMesh.new()
	q2.size = Vector2(0.345, 0.345)
	eau.mesh = q2
	eau.material_override = _citerne
	eau.position = Vector3(0, 0.36, -0.481)
	eau.rotation.y = PI
	eau.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	tronc.add_child(eau)
	for s in [1.0, -1.0]:
		var e := Node3D.new()
		e.position = Vector3(s * 0.50, 0.55, 0)
		tronc.add_child(e)
		_morceau("bras", e)
		var c := Node3D.new()
		c.position = Vector3(0, 0, -0.34)
		e.add_child(c)
		_morceau("lance" if s > 0.0 else "pince", c)
		epaules.append(e)
		coudes.append(c)
		var j := Node3D.new()
		j.position = Vector3(s * 0.215, HANCHE, 0)
		add_child(j)
		_morceau("jambe", j)
		jambes.append(j)
	scale = Vector3.ONE * TAILLE

static func _maille(nom: String) -> ArrayMesh:
	var m: ArrayMesh = load("res://modeles/pousse_%s.res" % nom)
	m.surface_set_material(0, Nature.batisse_proche())
	if m.get_surface_count() > 1:
		m.surface_set_material(1, Nature.verre_proche())
	return m

func _morceau(nom: String, parent: Node3D) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = _maille(nom)
	parent.add_child(n)
	return n

static var _peints := {}                 # couleur -> {maille d'origine -> maille repeinte}

## Change la peinture orange de Pousse : chaque joueur a la sienne.
func peindre(c: Color) -> void: repeindre(self, c)

static func repeindre(n: Node, c: Color) -> void: _repeindre(n, c, Color(1.0, 0.60, 0.25))

static func _repeindre(n: Node, c: Color, orange: Color) -> void:
	if n is MeshInstance3D and n.mesh is ArrayMesh:
		var origine: ArrayMesh = n.get_meta("origine", n.mesh)
		n.set_meta("origine", origine)
		n.mesh = origine if c.is_equal_approx(orange) else _repeinte(origine, c, orange)
	for e in n.get_children():
		_repeindre(e, c, orange)

static func _repeinte(m: ArrayMesh, c: Color, orange: Color) -> ArrayMesh:
	var cle := [m, c]
	if _peints.has(cle):
		return _peints[cle]
	var r := ArrayMesh.new()
	for k in m.get_surface_count():
		var t := m.surface_get_arrays(k)
		var couleurs: PackedColorArray = t[Mesh.ARRAY_COLOR] if t[Mesh.ARRAY_COLOR] else PackedColorArray()
		for i in couleurs.size():
			var q := couleurs[i]
			if absf(q.r - orange.r) + absf(q.g - orange.g) + absf(q.b - orange.b) < 0.12:
				couleurs[i] = Color(c, q.a)
		if not couleurs.is_empty():
			t[Mesh.ARRAY_COLOR] = couleurs
		r.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t, [], {}, m.surface_get_format(k) & (Mesh.ARRAY_CUSTOM0 | Mesh.ARRAY_CUSTOM1))
		r.surface_set_material(k, m.surface_get_material(k))
	_peints[cle] = r
	return r

func planter() -> void:
	_plante = 0.9
	_joie = 1.6

## allure : vitesse au sol en m/s (0 à l'arrêt) ; jet : 0 à 1 ; eau : part de la citerne encore pleine.
func animer(dt: float, vitesse: float, jet: float, eau: float) -> void:
	_temps += dt
	_allure = move_toward(_allure, 1.0 if vitesse > 0.01 else 0.0, dt * 5.0)
	_pas += dt * clampf(vitesse * 2.1, 0.0, 15.0)
	_jet = move_toward(_jet, jet, dt * 6.0)
	_plante = maxf(0.0, _plante - dt)
	_joie = maxf(0.0, _joie - dt)
	var v := _allure if not assis else 0.0
	for k in 2:                              # les jambes : le vérin se raccourcit quand le pied passe devant
		var cote := PI * k
		var j := jambes[k]
		j.position.y = HANCHE if not assis else 0.24
		j.rotation.x = sin(_pas + cote) * 0.62 * v if not assis else 1.32
		j.scale.y = 1.0 - maxf(0.0, cos(_pas + cote)) * 0.22 * v
	var saut := absf(cos(_pas)) * 0.055 * v
	var souffle := sin(_temps * 1.9) * 0.008
	tronc.position.y = (0.24 if assis else HANCHE) + saut + souffle - _geste() * 0.12
	tronc.rotation = Vector3(-0.10 * v - 0.42 * _geste() + 0.05 * _jet, 0, sin(_pas) * 0.045 * v)
	# La tête regarde autour d'elle à l'arrêt, et devant elle en marchant.
	_attente -= dt
	if _attente < 0.0:
		_attente = randf_range(1.2, 3.8)
		_regard_voulu = Vector2(randf_range(-1, 1), randf_range(-0.5, 0.6)) if randf() < 0.75 else Vector2.ZERO
	_regard = _regard.lerp(_regard_voulu * (1.0 - 0.7 * maxf(_allure, _jet)), minf(1.0, dt * 6.0))
	tete.rotation = Vector3(_regard.y * 0.16 + 0.08 * v - 0.12 * _jet - 0.35 * _geste(), -_regard.x * 0.42, sin(_temps * 1.1) * 0.03 - sin(_pas) * 0.04 * v)
	germe.rotation = Vector3(sin(_temps * 2.3) * 0.08 + 0.18 * v, 0, sin(_temps * 1.7 + _pas) * (0.08 + 0.12 * v))
	germe.scale = Vector3.ONE * (1.0 + 0.10 * _jet)
	# Le bras de la lance se lève pour arroser, la pince descend pour planter ; au volant, les deux mains devant.
	var repos := -1.15 if not assis else -0.35
	epaules[0].rotation = Vector3(lerpf(repos + sin(_pas) * 0.45 * v, -0.16 + sin(_temps * 21.0) * 0.012, _jet), 0, 0)
	coudes[0].rotation.x = lerpf(0.55, 0.26, _jet)
	epaules[1].rotation = Vector3(lerpf(repos - sin(_pas) * 0.45 * v, -0.55, _geste()), 0.10, 0)
	coudes[1].rotation = Vector3(lerpf(0.55, -0.15, _geste()), 0, _geste() * 2.2)
	var voulue := 1.0 if _joie > 0.0 or _jet > 0.5 else (2.0 if eau < 0.02 else 0.0)
	if voulue != humeur:
		humeur = voulue
		_visage.set_shader_parameter("humeur", humeur)
	_visage.set_shader_parameter("regard", _regard)
	_citerne.set_shader_parameter("niveau", clampf(eau, 0.0, 1.0))
	_citerne.set_shader_parameter("remous", maxf(_allure, _jet))

func _geste() -> float:
	return sin(clampf(_plante / 0.9, 0.0, 1.0) * PI)
