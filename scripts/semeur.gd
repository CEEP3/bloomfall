## Le Semeur, dans l'espace. Son anneau tourne lentement et ses moteurs luisent.
class_name Semeur
extends Node3D

const TUYERES := [[Vector3(0, 0, -23.0), 1.0], [Vector3(-7.0, -1.1, -20.7), 0.62], [Vector3(7.0, -1.1, -20.7), 0.62]]

var _anneau := MeshInstance3D.new()
var _flammes: Array[Node3D] = []
var _temps := 0.0

func _init() -> void:
	var coque := MeshInstance3D.new()
	coque.mesh = Nature.construction("semeur", 0)
	_anneau.mesh = Nature.construction("semeur_anneau", 0)
	_anneau.position.z = -5.2
	for m in [coque, _anneau]:
		m.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(m)
	var feu := ShaderMaterial.new()
	feu.shader = preload("res://shaders/flamme.gdshader")
	for f in TUYERES:
		var n := MeshInstance3D.new()
		var c := CylinderMesh.new()
		c.top_radius = 1.25 * f[1]
		c.bottom_radius = 0.05
		c.height = 1.0
		c.cap_top = false
		c.cap_bottom = false
		c.material = feu
		n.mesh = c
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.rotation.x = PI / 2.0
		var t := Node3D.new()
		t.position = f[0]
		n.position.z = -0.5
		t.add_child(n)
		add_child(t)
		_flammes.append(t)

## pousse : 0 = moteurs coupés, 1 = pleine poussée.
func animer(dt: float, pousse: float) -> void:
	_temps += dt
	_anneau.rotation.z = _temps * 0.16
	for k in 3:
		_flammes[k].visible = pousse > 0.02
		_flammes[k].scale.z = TUYERES[k][1] * (10.0 + sin(_temps * 23.0 + k * 2.0)) * pousse
