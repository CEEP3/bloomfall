## L'Arbre-Monde : soixante-dix mètres, visible depuis l'espace. grandir(0) = la graine, grandir(1) = adulte.
class_name Arbre
extends Node3D

const HAUT := 58.0                       # où s'ouvre la couronne
const BRANCHES := 11
const TOUFFES := 84

var _tronc := MeshInstance3D.new()
var _feuilles := MultiMesh.new()
var _graines := MultiMesh.new()
var _part := -1.0

## Le bout de la branche k. L'outil qui dessine le tronc et le jeu qui accroche les feuilles s'en servent tous les deux.
static func bout(k: int) -> Vector3:
	var g := k * 2.39996
	var r := 15.0 + 13.0 * fposmod(k * 0.618, 1.0)
	return Vector3(cos(g) * r, HAUT + 12.0 - r * 0.42 + 5.0 * fposmod(k * 0.37, 1.0), sin(g) * r)

static func touffe(k: int) -> Transform3D:
	var p: Vector3
	var t := 7.0 + 3.4 * fposmod(k * 0.7549, 1.0)
	if k < BRANCHES * 3:                     # au bout des branches
		@warning_ignore("integer_division")
		p = bout(k % BRANCHES) + Vector3(cos(k * 2.0), 0.5 * sin(k * 3.1), sin(k * 2.0)) * 4.6 * (k / BRANCHES)
	else:                                    # le reste de la voûte
		var u := float(k - BRANCHES * 3) / (TOUFFES - BRANCHES * 3)
		var h := lerpf(1.0, 0.02, u)
		var r := sqrt(1.0 - h * h)
		p = Vector3(cos(k * 2.39996) * r * 30.0, HAUT + 1.0 + h * 20.0, sin(k * 2.39996) * r * 30.0)
	return Transform3D(Basis(Vector3.UP, k * 1.7).scaled(Vector3(t, t * 0.72, t)), p)

func _init() -> void:
	_tronc.mesh = Nature.construction("arbre_tronc", 0)
	add_child(_tronc)
	_feuilles.transform_format = MultiMesh.TRANSFORM_3D
	_feuilles.mesh = Nature.culture("arbre_touffe", 0)
	_feuilles.instance_count = TOUFFES
	_ajouter(_feuilles, true)
	var g := SphereMesh.new()                # les graines de lumière qui montent
	g.radius = 0.35
	g.height = 1.1
	g.radial_segments = 8
	g.rings = 4
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.92, 0.62)
	g.material = m
	_graines.transform_format = MultiMesh.TRANSFORM_3D
	_graines.mesh = g
	_graines.instance_count = 60
	_graines.visible_instance_count = 0
	_ajouter(_graines, false)

func _ajouter(mm: MultiMesh, ombre: bool) -> void:
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3(-60, -10, -60), Vector3(120, 1500, 120))
	if not ombre:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func grandir(t: float) -> void:
	if absf(t - _part) < 0.0005:
		return
	_part = t
	var h := lerpf(0.004, 1.0, smoothstep(0.0, 0.86, t))
	var l := h * lerpf(0.45, 1.0, t)
	_tronc.scale = Vector3(l, h, l)
	for k in TOUFFES:
		var f := touffe(k)
		var e := smoothstep(0.0, 0.32, t - 0.10 - 0.52 * fposmod(k * k * 0.137, 1.0)) * lerpf(0.25, 1.0, t)
		_feuilles.set_instance_transform(k, Transform3D(f.basis.scaled(Vector3.ONE * maxf(0.0001, e)), f.origin * Vector3(l, h, l)))

## Les graines quittent la couronne et filent vers le ciel (t : secondes).
func semer(t: float, force := 1.0, gros := 1.0) -> void:
	_graines.visible_instance_count = 60 if force > 0.0 else 0
	for k in 60:
		var a := fposmod(t * 0.055 + k * 0.618, 1.0)
		var g := k * k * 0.73 + a * 1.4
		var r := (16.0 + 12.0 * fposmod(k * 0.37, 1.0)) * (1.0 + a * 1.6)
		var s := force * sin(PI * minf(1.0, a * 1.02)) * (1.0 + 2.5 * a) * gros
		_graines.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3.ONE * maxf(0.001, s)), Vector3(cos(g) * r, HAUT + 12.0 + a * a * 420.0, sin(g) * r)))
