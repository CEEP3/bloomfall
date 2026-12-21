## Petite fabrique de formes : plusieurs morceaux colorés fondus en une seule maille, donc un seul dessin
## pour toutes les copies (drones, arbres…).
class_name Formes
extends RefCounted

static func cylindre(haut: float, bas: float, h: float, cotes := 8) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = h
	c.radial_segments = cotes
	c.rings = 1
	return c

static func boule(r: float, h: float, cotes := 8, anneaux := 4) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = cotes
	s.rings = anneaux
	return s

## morceaux : [forme, couleur, position, rotation en degrés (facultative)]
static func fondre(morceaux: Array) -> ArrayMesh:
	var pts := PackedVector3Array()
	var normales := PackedVector3Array()
	var couleurs := PackedColorArray()
	var idx := PackedInt32Array()
	for m in morceaux:
		var a: Array = m[0].get_mesh_arrays()
		var rot: Vector3 = m[3] if m.size() > 3 else Vector3.ZERO
		var b := Basis.from_euler(rot * PI / 180.0)
		var depart := pts.size()
		for v in a[Mesh.ARRAY_VERTEX]:
			pts.append(b * v + m[2])
			couleurs.append(m[1])
		for n in a[Mesh.ARRAY_NORMAL]:
			normales.append(b * n)
		for i in a[Mesh.ARRAY_INDEX]:
			idx.append(i + depart)
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = idx
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true
	mat.roughness = 0.85
	mat.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
	maille.surface_set_material(0, mat)
	return maille

static func drone() -> ArrayMesh:
	var creme := Color(0.95, 0.91, 0.82)
	var sombre := Color(0.16, 0.2, 0.24)
	var orange := Color(0.92, 0.48, 0.2)
	var m := [[boule(0.42, 0.5, 12, 6), creme, Vector3.ZERO], [boule(0.2, 0.24, 8, 4), Color(0.45, 0.95, 0.75), Vector3(0, 0, -0.33)],
		[cylindre(0.2, 0.3, 0.3, 10), Color(0.4, 0.68, 0.95), Vector3(0, -0.3, 0)]]
	for k in 4:
		var a := PI / 4.0 + k * PI / 2.0
		var p := Vector3(cos(a), 0, sin(a))
		m.append([cylindre(0.035, 0.035, 0.6, 5), sombre, p * 0.55 + Vector3(0, 0.08, 0), Vector3(0, -rad_to_deg(a), 90)])
		m.append([cylindre(0.34, 0.34, 0.03, 12), orange if k < 2 else creme, p * 0.85 + Vector3(0, 0.16, 0)])
	return fondre(m)

## Les plantes, dans l'ordre de Economie.PLANTES.
static func plante(e: int) -> ArrayMesh:
	var tige := Color(0.3, 0.55, 0.22)
	var bois := Color(0.45, 0.3, 0.2)
	match e:
		0:   # massif de fleurs
			var m := []
			for k in 9:
				var a := k * 2.4
				var p := Vector3(cos(a), 0, sin(a)) * 0.28 * sqrt(k)
				var h := 0.55 + 0.25 * fposmod(k * 0.37, 1.0)
				var c: Color = [Color(0.96, 0.45, 0.55), Color(1.0, 0.82, 0.35), Color(0.72, 0.55, 0.98)][k % 3]
				m.append([cylindre(0.02, 0.03, h, 4), tige, p + Vector3(0, h / 2.0, 0)])
				m.append([boule(0.15, 0.14, 6, 3), c, p + Vector3(0, h, 0)])
			return fondre(m)
		1:   # buisson à baies
			var m := []
			for k in 5:
				var a := k * TAU / 5.0
				m.append([boule(0.62, 1.0, 8, 4), Color(0.2, 0.46 + 0.04 * (k % 3), 0.2), Vector3(cos(a) * 0.45, 0.45, sin(a) * 0.45)])
			m.append([boule(0.7, 1.15, 8, 4), Color(0.25, 0.54, 0.22), Vector3(0, 0.7, 0)])
			for k in 12:
				var a := k * 2.4
				m.append([boule(0.09, 0.18, 5, 3), Color(0.88, 0.2, 0.3), Vector3(cos(a) * 0.85, 0.45 + 0.05 * k, sin(a) * 0.85) * Vector3(1.0 - k * 0.03, 1, 1.0 - k * 0.03)])
			return fondre(m)
		2:   # bouleau
			var clair := Color(0.93, 0.92, 0.88)
			var m := [[cylindre(0.1, 0.18, 3.6, 7), clair, Vector3(0, 1.8, 0)]]
			for k in 4:
				m.append([cylindre(0.165, 0.17, 0.08, 7), Color(0.2, 0.2, 0.2), Vector3(0, 0.5 + 0.62 * k, 0)])
			for f in [[1.05, 3.1, 0.35, 0.2], [1.0, 3.7, -0.35, -0.15], [0.85, 4.4, 0.1, 0.1], [0.75, 2.8, -0.3, 0.4]]:
				m.append([boule(f[0], f[0] * 1.8, 8, 5), Color(0.55, 0.74, 0.28), Vector3(f[2], f[1], f[3])])
			return fondre(m)
		3:   # pommier
			var m := [[cylindre(0.18, 0.34, 1.9, 7), bois, Vector3(0, 0.95, 0)]]
			for k in 5:
				var a := k * TAU / 5.0
				m.append([boule(1.05, 1.7, 8, 5), Color(0.24, 0.52 + 0.03 * (k % 3), 0.2), Vector3(cos(a) * 0.95, 2.5, sin(a) * 0.95)])
			m.append([boule(1.25, 2.0, 8, 5), Color(0.3, 0.6, 0.24), Vector3(0, 3.1, 0)])
			for k in 14:
				var a := k * 2.4
				m.append([boule(0.15, 0.3, 6, 3), Color(0.9, 0.22, 0.18), Vector3(cos(a) * 1.95, 1.95 + 0.09 * k, sin(a) * 1.95) * Vector3(1.0 - k * 0.022, 1, 1.0 - k * 0.022)])
			return fondre(m)
	# grand chêne
	var g := [[cylindre(0.45, 0.85, 3.6, 9), Color(0.38, 0.26, 0.18), Vector3(0, 1.8, 0)]]
	for k in 7:
		var a := k * TAU / 7.0
		g.append([boule(1.9, 2.9, 9, 5), Color(0.18, 0.42 + 0.04 * (k % 3), 0.17), Vector3(cos(a) * 2.2, 4.6 + 0.4 * (k % 2), sin(a) * 2.2)])
	g.append([boule(2.6, 3.8, 10, 6), Color(0.24, 0.52, 0.2), Vector3(0, 6.1, 0)])
	return fondre(g)
