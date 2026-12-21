## Le globe à l'écran : le sol des 6 faces, l'herbe et les fleurs autour de Pousse, les rochers.
class_name Planete
extends Node3D

const MAILLES := 96                  # quadrillage 3D de chaque face
const VUE_HERBE := 34.0
const BRINS := 9
const VERTS := [Color(0.36, 0.58, 0.23), Color(0.43, 0.65, 0.26), Color(0.53, 0.72, 0.31)]
const FLEURS := [Color(0.98, 0.85, 0.35), Color(0.95, 0.55, 0.62), Color(0.93, 0.93, 0.98), Color(0.66, 0.56, 0.95)]

var eco: Economie
var _matieres: Array[ShaderMaterial] = []
var _textures: Array[ImageTexture] = []
var _herbe := MultiMesh.new()
var _fleurs := MultiMesh.new()
var _noeud_herbe := MultiMeshInstance3D.new()
var _noeud_fleurs := MultiMeshInstance3D.new()
var _centre := Vector3.ZERO
var _attente := 0.0
var _herbe_a_refaire := true

func preparer(e: Economie) -> void:
	eco = e
	for f in 6:
		_faire_face(f)
	_faire_herbe()
	_faire_rochers()
	actualiser(Economie.BASE, true, 1.0)

func _faire_face(f: int) -> void:
	var pts := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var idx := PackedInt32Array()
	var e := 0.006
	for y in MAILLES + 1:
		for x in MAILLES + 1:
			var uv := Vector2(x, y) / MAILLES
			var d := Globe.direction(f, uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0)
			var t := Globe.tangente(d)
			var b := d.cross(t)
			var p := Globe.point(d)
			pts.append(p)
			uvs.append(uv)
			var n := (Globe.point((d + t * e).normalized()) - p).cross(Globe.point((d + b * e).normalized()) - p).normalized()
			normales.append(n if n.dot(d) > 0.0 else -n)
	var l := MAILLES + 1
	# Godot affiche les triangles qui tournent dans le sens des aiguilles d'une montre.
	var envers := (pts[1] - pts[0]).cross(pts[l] - pts[0]).dot(pts[0]) > 0.0
	for y in MAILLES:
		for x in MAILLES:
			var a := y * l + x
			if envers:
				idx.append_array([a, a + l, a + 1, a + 1, a + l, a + l + 1])
			else:
				idx.append_array([a, a + 1, a + l, a + 1, a + l + 1, a + l])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_TEX_UV] = uvs
	t[Mesh.ARRAY_INDEX] = idx
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sol.gdshader")
	var tex := ImageTexture.create_from_image(_image(f))
	m.set_shader_parameter("vie", tex)
	maille.surface_set_material(0, m)
	var n := MeshInstance3D.new()
	n.mesh = maille
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	_matieres.append(m)
	_textures.append(tex)

func _image(f: int) -> Image:
	var k := Globe.N * Globe.N
	return Image.create_from_data(Globe.N, Globe.N, false, Image.FORMAT_R8, eco.octets.slice(f * k, (f + 1) * k))

func _faire_herbe() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(-0.09, 0, 0), Vector3(0.03, 0.8, 0.05), Vector3(0.09, 0, 0),
			Vector3(0, 0, -0.09), Vector3(-0.04, 0.62, 0.0), Vector3(0, 0, 0.09)]:
		s.set_normal(Vector3.UP)
		s.add_vertex(v)
	_multi(_herbe, _noeud_herbe, s.commit(), 0.8, 16000)
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:                      # cinq pétales en étoile, posés sur l'herbe
		var a := TAU * k / 5.0
		for v in [Vector3(0, 0.72, 0), Vector3(cos(a - 0.5) * 0.2, 0.8, sin(a - 0.5) * 0.2), Vector3(cos(a + 0.5) * 0.2, 0.8, sin(a + 0.5) * 0.2)]:
			f.set_normal(Vector3.UP)
			f.add_vertex(v)
	_multi(_fleurs, _noeud_fleurs, f.commit(), 0.8, 700)

func _multi(mm: MultiMesh, n: MultiMeshInstance3D, maille: Mesh, h: float, nombre: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/herbe.gdshader")
	m.set_shader_parameter("hauteur", h)
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = maille
	mm.instance_count = nombre
	mm.visible_instance_count = 0
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(n)

func _faire_rochers() -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var r := SphereMesh.new()
	r.radius = 1.0
	r.height = 1.5
	r.radial_segments = 6
	r.rings = 3
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.36, 0.35, 0.37)
	mat.roughness = 1.0
	r.material = mat
	mm.mesh = r
	mm.instance_count = 2600
	var alea := RandomNumberGenerator.new()
	alea.seed = 77
	for i in mm.instance_count:
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		var t := pow(alea.randf(), 3.0) * 2.2 + 0.25
		if Globe.distance(d, Economie.BASE) < 12.0:
			t = 0.2
		var b := repere(d, alea.randf() * TAU).scaled_local(Vector3(t, t * alea.randf_range(0.6, 1.2), t * alea.randf_range(0.7, 1.1)))
		mm.set_instance_transform(i, Transform3D(b, Globe.point(d)))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	add_child(n)

## Un repère debout sur le sol au point d, tourné de `angle`.
static func repere(d: Vector3, angle := 0.0) -> Basis:
	var t := Globe.tangente(d).rotated(d, angle)
	return Basis(t, d, t.cross(d))

func actualiser(ici: Vector3, pres: bool, dt: float) -> void:
	_attente += dt
	if _attente < 0.3:
		return
	_attente = 0.0
	for f in 6:
		if eco.faces_changees[f]:
			eco.faces_changees[f] = false
			_textures[f].update(_image(f))
			_herbe_a_refaire = true
	_noeud_herbe.visible = pres
	_noeud_fleurs.visible = pres
	if pres and (_herbe_a_refaire or Globe.distance(ici, _centre) > 4.0):
		_herbe_a_refaire = false
		_centre = ici
		_semer()

func _semer() -> void:
	var n := 0
	var nf := 0
	for i in Globe.autour(_centre, VUE_HERBE):
		var v := eco.vie[i]
		if v < 0.45:
			continue
		var d := Globe.centre(i)
		var t := Globe.tangente(d)
		var b := t.cross(d)
		var p := Globe.point(d)
		var g := clampf((v - 0.45) * 1.9, 0.1, 1.0)
		for k in BRINS:
			if n >= _herbe.instance_count:
				break
			var a := fposmod(sin(float(i * 7 + k) * 12.9898) * 43758.5453, 1.0)
			var c := fposmod(sin(float(i * 7 + k) * 78.233) * 24634.6345, 1.0)
			var ang := a * TAU
			var x := (t * cos(ang) + b * sin(ang))
			var h := g * (0.6 + 0.8 * c)
			var base := Basis(x * (0.8 + a * 0.6), d * h, x.cross(d))
			var o := p + t * (a - 0.5) * 2.0 + b * (c - 0.5) * 2.0
			_herbe.set_instance_transform(n, Transform3D(base, o))
			_herbe.set_instance_color(n, _lin(VERTS[k % 3]))
			n += 1
			if k == 0 and v >= 1.0 and c > 0.86 and nf < _fleurs.instance_count:
				_fleurs.set_instance_transform(nf, Transform3D(Basis(x, d, x.cross(d)).scaled_local(Vector3.ONE * (1.0 + a * 0.5)), o))
				_fleurs.set_instance_color(nf, _lin(FLEURS[int(a * 3.99)]))
				nf += 1
	_herbe.visible_instance_count = n
	_fleurs.visible_instance_count = nf

static func _lin(c: Color) -> Color:
	return c.srgb_to_linear()
