## L'averse à l'écran : un nuage gris fait de boules, et la pluie qui tombe dessous. Suit Meteo, ne décide rien.
class_name Averse
extends Node3D

const HAUTEUR := 17.0                    # le nuage flotte à cette hauteur au-dessus du sol
const BOULES := 14

var nuage := MultiMeshInstance3D.new()
var pluie := CPUParticles3D.new()
var _mat := StandardMaterial3D.new()
var _boules: Array[Transform3D] = []     # la forme du nuage, tirée une fois
var _rayon := -1.0

func _ready() -> void:
	var boule := SphereMesh.new()
	boule.radial_segments = 8              # low poly
	boule.rings = 5
	_mat.albedo_color = Color(0.46, 0.50, 0.57)
	_mat.roughness = 1.0
	_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	boule.material = _mat
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = boule
	mm.instance_count = BOULES
	nuage.multimesh = mm
	nuage.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON    # l'averse fait de l'ombre au sol
	add_child(nuage)
	var alea := RandomNumberGenerator.new()
	alea.seed = 7
	for k in BOULES:
		var a := alea.randf() * TAU
		var r := sqrt(alea.randf())
		var p := Vector3(cos(a) * r, alea.randf_range(-0.08, 0.12), sin(a) * r)
		var taille := lerpf(0.55, 0.3, r) * alea.randf_range(0.8, 1.2)
		_boules.append(Transform3D(Basis.from_scale(Vector3(taille, taille * 0.6, taille)), p))
	var goutte := BoxMesh.new()
	goutte.size = Vector3(0.05, 1.1, 0.05)
	var mg := StandardMaterial3D.new()
	mg.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mg.albedo_color = Color(0.75, 0.85, 1.0, 0.45)
	mg.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	goutte.material = mg
	pluie.mesh = goutte
	pluie.amount = 700
	pluie.lifetime = (HAUTEUR - 1.0) / 26.0
	pluie.local_coords = true             # tout se passe dans le repère du nuage : « en bas » = vers le sol
	pluie.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	pluie.direction = Vector3.DOWN
	pluie.spread = 2.0
	pluie.gravity = Vector3.ZERO
	pluie.initial_velocity_min = 24.0
	pluie.initial_velocity_max = 28.0
	pluie.position = Vector3(0, -2.0, 0)
	pluie.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pluie.emitting = false
	add_child(pluie)
	visible = false

## À chaque image : place le nuage au-dessus du centre de l'averse, l'épaissit ou l'efface.
func animer(m: Meteo) -> void:
	var f := m.force()
	visible = f > 0.0
	if not visible:
		pluie.emitting = false
		return
	var d := m.centre
	var cap := m.cap - d * m.cap.dot(d)
	cap = cap.normalized() if cap.length_squared() > 0.01 else Globe.tangente(d)
	transform = Transform3D(Basis(cap.cross(d), d, -cap), Globe.pose(d) + d * HAUTEUR)
	if m.rayon != _rayon:
		_rayon = m.rayon
		for k in BOULES:
			var b := _boules[k]
			nuage.multimesh.set_instance_transform(k, Transform3D(b.basis.scaled(Vector3.ONE * _rayon * 1.1), b.origin * _rayon))
		pluie.emission_box_extents = Vector3(_rayon * 0.7, 0.5, _rayon * 0.7)
		pluie.amount = int(clampf(_rayon * 30.0, 400.0, 900.0))
	_mat.albedo_color.a = 0.85 * f
	nuage.scale = Vector3.ONE * lerpf(0.6, 1.0, f)
	pluie.emitting = f > 0.35
