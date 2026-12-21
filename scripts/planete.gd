## Le globe à l'écran : le sol des 6 faces, l'herbe et les fleurs autour de Pousse, les rochers.
class_name Planete
extends Node3D

const MAILLES := 96                  # quadrillage 3D de chaque face
const CARRE := 8                     # l'herbe est posée par carrés de 8 x 8 cases, gardés en mémoire
const BRINS := 9
const FLEURS_PAR_CARRE := 9
const MEMOIRE := 140                 # carrés gardés au plus
const VERTS := [Color(0.36, 0.58, 0.23), Color(0.43, 0.65, 0.26), Color(0.53, 0.72, 0.31)]
const FLEURS := [Color(0.98, 0.85, 0.35), Color(0.95, 0.55, 0.62), Color(0.93, 0.93, 0.98), Color(0.66, 0.56, 0.95)]

var eco: Economie
var vue_herbe := 42.0
var reactif := false                 # Pousse arrose : le sol mouillé doit se voir aussitôt
var _image: Image
var _sols: Array[ShaderMaterial] = []
var _vie: ImageTexture
var _grain: ImageTexture
var _brin: Mesh
var _fleur: Mesh
var _mat_herbe: ShaderMaterial
var _mat_fleur: ShaderMaterial
var _carres := {}                    # numéro du carré : ses deux nœuds
var _voulus: Array = []              # carrés visibles, du plus proche au plus lointain
var _centre := Vector3.ZERO
var _attente := 0.0

func preparer(e: Economie) -> void:
	eco = e
	_image = Image.create_from_data(Globe.N, Globe.N * 6, false, Image.FORMAT_RG8, eco.octets)
	_vie = ImageTexture.create_from_image(_image)
	var b := FastNoiseLite.new()
	b.seed = 12
	b.frequency = 0.05
	b.fractal_octaves = 3
	var g := b.get_seamless_image(256, 256)
	g.generate_mipmaps()
	_grain = ImageTexture.create_from_image(g)
	for f in 6:
		_faire_face(f)
	_faire_herbe()
	_faire_rochers()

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
	m.set_shader_parameter("vie", _vie)
	m.set_shader_parameter("grain", _grain)
	m.set_shader_parameter("face", float(f))
	_sols.append(m)
	maille.surface_set_material(0, m)
	var n := MeshInstance3D.new()
	n.mesh = maille
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _faire_herbe() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(-0.09, 0, 0), Vector3(0.03, 0.8, 0.05), Vector3(0.09, 0, 0),
			Vector3(0, 0, -0.09), Vector3(-0.04, 0.62, 0.0), Vector3(0, 0, 0.09)]:
		s.set_normal(Vector3.UP)
		s.add_vertex(v)
	_brin = s.commit()
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 5:                      # cinq pétales en étoile, posés sur l'herbe
		var a := TAU * k / 5.0
		for v in [Vector3(0, 0.72, 0), Vector3(cos(a - 0.5) * 0.2, 0.8, sin(a - 0.5) * 0.2), Vector3(cos(a + 0.5) * 0.2, 0.8, sin(a + 0.5) * 0.2)]:
			f.set_normal(Vector3.UP)
			f.add_vertex(v)
	_fleur = f.commit()
	_mat_herbe = _matiere(0.45)
	_mat_fleur = _matiere(0.97)

func _matiere(seuil: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/herbe.gdshader")
	m.set_shader_parameter("vie", _vie)
	m.set_shader_parameter("seuil", seuil)
	return m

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

## Appelé à chaque image : au plus un carré d'herbe préparé à la fois, pour ne jamais bloquer le jeu.
func actualiser(ici: Vector3, pres: bool, dt: float) -> void:
	_attente += dt
	if _attente > (0.12 if reactif else 0.4) and eco.change:
		_attente = 0.0
		eco.change = false
		_image.set_data(Globe.N, Globe.N * 6, false, Image.FORMAT_RG8, eco.octets)
		_vie.update(_image)
	if not pres:
		if _centre != Vector3.ZERO:
			_centre = Vector3.ZERO
			for c in _carres.values():
				c.visible = false
		return
	if _centre == Vector3.ZERO or Globe.distance(ici, _centre) > 4.0:
		_centre = ici
		_choisir_carres()
	for k in _voulus:
		if not _carres.has(k):
			var c := _planter(k)
			_carres[k] = c
			add_child(c)
			break

## Le cercle au sol : la zone que Pousse arrose, ou celle d'un arroseur avant de le poser.
func cercle(d: Vector3, rayon: float, couleur: Color, force: float) -> void:
	for m in _sols:
		m.set_shader_parameter("pousse", Globe.point(d))
		m.set_shader_parameter("rayon", rayon)
		m.set_shader_parameter("couleur_cercle", couleur)
		m.set_shader_parameter("force_cercle", force)

## Les carrés à montrer autour de Pousse ; les plus anciens sont oubliés.
func _choisir_carres() -> void:
	var t := Globe.tangente(_centre)
	var b := _centre.cross(t)
	var pas := 5.0
	var n := int(ceil(vue_herbe / pas))
	var vus := {}
	for j in range(-n, n + 1):
		for i in range(-n, n + 1):
			var d := Vector2(i, j).length() * pas
			if d <= vue_herbe:
				var k := _carre_de(Globe.case_de(_centre + (t * i + b * j) * (pas / Globe.RAYON)))
				if not vus.has(k) or vus[k] > d:
					vus[k] = d
	_voulus = vus.keys()
	_voulus.sort_custom(func(x, y): return vus[x] < vus[y])
	for k in _carres:
		_carres[k].visible = vus.has(k)
	if _carres.size() > MEMOIRE:
		for k in _carres.keys():
			if not vus.has(k):
				_carres[k].queue_free()
				_carres.erase(k)
				if _carres.size() <= MEMOIRE:
					break

## Le numéro de la première case du carré qui contient la case i.
func _carre_de(i: int) -> int:
	@warning_ignore("integer_division")
	var y := i / Globe.N
	return (y - y % CARRE) * Globe.N + (i % Globe.N) - (i % Globe.N) % CARRE

func _planter(k: int) -> Node3D:
	var nb := CARRE * CARRE * BRINS
	var brins := PackedFloat32Array()
	brins.resize(nb * 20)
	var fleurs := PackedFloat32Array()
	fleurs.resize(FLEURS_PAR_CARRE * 20)
	var n := 0
	var nf := 0
	var origine := Globe.point(Globe.centre(k + (CARRE >> 1) * (Globe.N + 1)))
	for y in CARRE:
		for x in CARRE:
			var i := k + y * Globe.N + x
			var d := Globe.centre(i)
			var t := Globe.tangente(d)
			var b := t.cross(d)
			var p := Globe.point(d) - origine
			@warning_ignore("integer_division")
			var u := Vector2(i % Globe.N, i / Globe.N)
			for q in BRINS:
				var a := fposmod(sin(float(i % 9973 * 7 + q) * 12.9898) * 43758.5453, 1.0)
				var c := fposmod(sin(float(i % 9973 * 7 + q) * 78.233) * 24634.6345, 1.0)
				var ax := t * cos(a * TAU) + b * sin(a * TAU)
				var az := ax.cross(d)
				var o := p + t * (a - 0.5) * 2.0 + b * (c - 0.5) * 2.0
				_ecrire(brins, n, ax * (0.8 + a * 0.6), d * (0.6 + 0.8 * c), az, o, _teintes[q % 3], u, c)
				n += 1
				if q == 0 and c > 0.86 and nf < FLEURS_PAR_CARRE:
					var g := 1.0 + a * 0.5
					_ecrire(fleurs, nf, ax * g, d * g, az * g, o, _teintes[3 + int(a * 3.99)], u, c)
					nf += 1
	var carre := Node3D.new()
	carre.position = origine
	carre.add_child(_multi(_brin, _mat_herbe, brins, nb))
	if nf > 0:
		fleurs.resize(nf * 20)
		carre.add_child(_multi(_fleur, _mat_fleur, fleurs, nf))
	return carre

static var _teintes := _lineaires()
static func _lineaires() -> Array:
	return (VERTS + FLEURS).map(func(c): return c.srgb_to_linear())

## Une instance = 20 nombres : la matrice par lignes (12), la couleur (4), les données du shader (4).
func _ecrire(t: PackedFloat32Array, n: int, x: Vector3, y: Vector3, z: Vector3, o: Vector3, c: Color, u: Vector2, vent: float) -> void:
	var k := n * 20
	t[k] = x.x; t[k + 1] = y.x; t[k + 2] = z.x; t[k + 3] = o.x
	t[k + 4] = x.y; t[k + 5] = y.y; t[k + 6] = z.y; t[k + 7] = o.y
	t[k + 8] = x.z; t[k + 9] = y.z; t[k + 10] = z.z; t[k + 11] = o.z
	t[k + 12] = c.r; t[k + 13] = c.g; t[k + 14] = c.b; t[k + 15] = 1.0
	t[k + 16] = u.x; t[k + 17] = u.y; t[k + 18] = vent; t[k + 19] = 0.0

func _multi(maille: Mesh, m: Material, donnees: PackedFloat32Array, nombre: int) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = maille
	mm.instance_count = nombre
	mm.buffer = donnees
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n

## Pour tests/perf.gd : le coût d'un carré d'herbe.
func mesurer_herbe() -> void:
	_faire_herbe()
	var u := Time.get_ticks_usec()
	for k in 10:
		_planter(k * CARRE).free()
	print("planter un carré d'herbe (une seule fois par carré) : %.2f ms" % ((Time.get_ticks_usec() - u) / 10000.0))
