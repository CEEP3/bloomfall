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
	c.rings = 0
	return c

static func boule(r: float, h: float, cotes := 8, anneaux := 4) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h
	s.radial_segments = cotes
	s.rings = anneaux
	return s

## Matière à facettes : vent (feuillages), hauteur la plus claire, transparence devant la caméra.
static func facettes(vent: float, sommet: float, efface := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/facettes.gdshader")
	m.set_shader_parameter("vent", vent)
	m.set_shader_parameter("sommet", sommet)
	m.set_shader_parameter("efface", 1.0 if efface else 0.0)
	return m

## morceaux : [forme, couleur, position, rotation en degrés (facultative), bosses (facultatif)]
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
		var bosses: float = m[4] if m.size() > 4 else 0.0
		var sommets: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var lisses: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
		if bosses > 0.0:
			# Bosselé et à facettes : chaque triangle a ses propres sommets et sa propre orientation.
			for v in sommets.size():         # même place, même bosse : la forme reste fermée
				var q := sommets[v].snappedf(0.01)
				sommets[v] *= 1.0 + bosses * sin(q.x * 7.3 + m[2].x * 5.0) * cos(q.z * 6.1 + q.y * 4.7 + m[2].z * 3.0)
			var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
			for i in range(0, tri.size(), 3):
				var n := (sommets[tri[i + 1]] - sommets[tri[i]]).cross(sommets[tri[i + 2]] - sommets[tri[i]])
				if n.length_squared() < 1e-9:
					continue                 # triangle écrasé, aux pôles des boules
				var douce := lisses[tri[i]] + lisses[tri[i + 1]] + lisses[tri[i + 2]]
				n = n.normalized() * (1.0 if n.dot(douce) > 0.0 else -1.0)
				for j in 3:
					idx.append(pts.size())
					pts.append(b * sommets[tri[i + j]] + m[2])
					normales.append(b * n)
					couleurs.append(m[1])
			continue
		for v in sommets:
			pts.append(b * v + m[2])
			couleurs.append(m[1])
		for n in lisses:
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
				m.append([boule(0.15, 0.14, 5, 2), c, p + Vector3(0, h, 0)])
			return fondre(m)
		1:   # buisson à baies
			var m := []
			for k in 5:
				var a := k * TAU / 5.0
				m.append([boule(0.62, 1.0, 8, 4), Color(0.2, 0.46 + 0.04 * (k % 3), 0.2), Vector3(cos(a) * 0.45, 0.45, sin(a) * 0.45), Vector3.ZERO, 0.14])
			m.append([boule(0.7, 1.15, 8, 4), Color(0.25, 0.54, 0.22), Vector3(0, 0.7, 0), Vector3.ZERO, 0.14])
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
				m.append([boule(f[0], f[0] * 1.8, 8, 5), Color(0.46, 0.68, 0.27), Vector3(f[2], f[1], f[3]), Vector3.ZERO, 0.14])
			return fondre(m)
		3:   # pommier
			var m := [[cylindre(0.18, 0.34, 1.9, 7), bois, Vector3(0, 0.95, 0)]]
			for k in 5:
				var a := k * TAU / 5.0
				m.append([boule(1.05, 1.7, 8, 5), Color(0.24, 0.52 + 0.03 * (k % 3), 0.2), Vector3(cos(a) * 0.95, 2.5, sin(a) * 0.95), Vector3.ZERO, 0.14])
			m.append([boule(1.25, 2.0, 8, 5), Color(0.3, 0.6, 0.24), Vector3(0, 3.1, 0), Vector3.ZERO, 0.14])
			for k in 14:
				var a := k * 2.4
				m.append([boule(0.15, 0.3, 6, 3), Color(0.9, 0.22, 0.18), Vector3(cos(a) * 1.95, 1.95 + 0.09 * k, sin(a) * 1.95) * Vector3(1.0 - k * 0.022, 1, 1.0 - k * 0.022)])
			return fondre(m)
	# grand chêne
	var g := [[cylindre(0.45, 0.85, 3.6, 9), Color(0.38, 0.26, 0.18), Vector3(0, 1.8, 0)]]
	for k in 7:
		var a := k * TAU / 7.0
		g.append([boule(1.9, 2.9, 9, 5), Color(0.18, 0.42 + 0.04 * (k % 3), 0.17), Vector3(cos(a) * 2.2, 4.6 + 0.4 * (k % 2), sin(a) * 2.2), Vector3.ZERO, 0.14])
	g.append([boule(2.6, 3.8, 10, 6), Color(0.24, 0.52, 0.2), Vector3(0, 6.1, 0), Vector3.ZERO, 0.14])
	return fondre(g)

## Un gros rocher à casser : facettes irrégulières et cristaux turquoise, pour le reconnaître de loin.
static func rocher() -> ArrayMesh:
	var m := []
	var gris := Color(0.4, 0.38, 0.42)
	for k in 5:
		var a := k * TAU / 4.0 + 0.4
		var p := Vector3(cos(a) * 1.3, 0.9, sin(a) * 1.3) if k < 4 else Vector3(0.1, 1.7, 0)
		m.append([boule(1.7 if k < 4 else 1.9, 2.6 + 0.5 * (k % 2), 6, 3), gris.lightened(0.05 * (k % 3)), p, Vector3(15 * k, 47 * k, 11 * k), 0.2])
	for k in 6:
		var a := k * 1.05 + 0.2
		m.append([cylindre(0.0, 0.24, 1.3, 5), Color(0.35, 0.95, 0.88), Vector3(cos(a) * 2.2, 1.7 + 0.35 * (k % 3), sin(a) * 2.2), Vector3(sin(a) * 50.0, 0, -cos(a) * 50.0)])
	return fondre(m)

## Un colon : combinaison claire, visière dorée.
static func colon() -> ArrayMesh:
	var tissu := Color(0.93, 0.93, 0.95)
	return fondre([[cylindre(0.24, 0.3, 0.75, 8), tissu, Vector3(0, 0.82, 0)], [boule(0.29, 0.56, 9, 5), tissu, Vector3(0, 1.42, 0)],
		[boule(0.22, 0.34, 8, 4), Color(0.95, 0.68, 0.25), Vector3(0, 1.44, -0.13)], [cylindre(0.2, 0.2, 0.5, 6), Color(0.35, 0.62, 0.85), Vector3(0, 0.95, 0.26)],
		[cylindre(0.1, 0.11, 0.5, 6), Color(0.35, 0.38, 0.45), Vector3(-0.14, 0.25, 0)], [cylindre(0.1, 0.11, 0.5, 6), Color(0.35, 0.38, 0.45), Vector3(0.14, 0.25, 0)],
		[cylindre(0.07, 0.08, 0.6, 6), tissu, Vector3(-0.34, 0.9, 0), Vector3(0, 0, -14)], [cylindre(0.07, 0.08, 0.6, 6), tissu, Vector3(0.34, 0.9, 0), Vector3(0, 0, 14)]])

## La maison des colons : leur capsule, un dôme, deux lampes.
static func colonie() -> ArrayMesh:
	var blanc := Color(0.9, 0.91, 0.92)
	var orange := Color(0.92, 0.48, 0.2)
	var m := [[boule(2.6, 4.6, 16, 8), Color(0.5, 0.72, 0.8), Vector3(0, 0.1, 0)], [cylindre(2.75, 2.85, 0.5, 16), blanc, Vector3(0, 0.25, 0)],
		[cylindre(1.0, 1.0, 1.9, 10), blanc, Vector3(0, 0.95, -2.5)], [cylindre(0.7, 0.7, 0.1, 10), orange, Vector3(0, 1.0, -3.4), Vector3(90, 0, 0)],
		[cylindre(0.9, 1.2, 1.7, 12), blanc, Vector3(2.9, 1.0, 1.1)], [boule(0.9, 1.0, 12, 6), orange, Vector3(2.9, 1.85, 1.1)]]
	for k in 6:
		var a := k * TAU / 6.0
		m.append([cylindre(0.06, 0.06, 2.6, 5), blanc, Vector3(cos(a) * 1.9, 1.5, sin(a) * 1.9), Vector3(rad_to_deg(-sin(a) * 0.75), 0, rad_to_deg(cos(a) * 0.75))])
	for x in [-1.8, 1.8]:
		m.append([cylindre(0.05, 0.07, 1.8, 5), Color(0.3, 0.33, 0.38), Vector3(x, 0.9, -4.0)])
		m.append([boule(0.2, 0.4, 8, 4), Color(1.0, 0.9, 0.55), Vector3(x, 1.9, -4.0)])
	return fondre(m)

## Les mêmes plantes vues de loin : quelques facettes suffisent.
static func plante_loin(e: int) -> ArrayMesh:
	match e:
		0: return fondre([[boule(0.5, 0.5, 5, 1), Color(0.85, 0.55, 0.62), Vector3(0, 0.5, 0)]])
		1: return fondre([[boule(1.0, 1.5, 6, 2), Color(0.24, 0.52, 0.22), Vector3(0, 0.6, 0)]])
		2: return fondre([[cylindre(0.1, 0.18, 3.4, 4), Color(0.93, 0.92, 0.88), Vector3(0, 1.7, 0)], [boule(1.15, 3.0, 6, 3), Color(0.46, 0.68, 0.27), Vector3(0, 3.7, 0)]])
		3: return fondre([[cylindre(0.2, 0.34, 1.9, 4), Color(0.45, 0.3, 0.2), Vector3(0, 0.95, 0)], [boule(1.95, 2.8, 7, 3), Color(0.27, 0.56, 0.22), Vector3(0, 2.8, 0)]])
	return fondre([[cylindre(0.45, 0.85, 3.6, 5), Color(0.38, 0.26, 0.18), Vector3(0, 1.8, 0)], [boule(4.0, 5.2, 8, 3), Color(0.2, 0.47, 0.18), Vector3(0, 5.4, 0)]])

## Le robot forestier : une petite chenillette verte, des plants sur le dos et une pelle devant.
static func forestier() -> ArrayMesh:
	var vert := Color(0.38, 0.62, 0.34)
	var creme := Color(0.95, 0.91, 0.82)
	var sombre := Color(0.18, 0.2, 0.24)
	var m := [[cylindre(0.55, 0.62, 0.7, 10), vert, Vector3(0, 0.85, 0)], [boule(0.42, 0.7, 10, 5), creme, Vector3(0, 1.4, -0.15)],
		[boule(0.1, 0.2, 6, 3), Color(1.0, 0.8, 0.35), Vector3(-0.15, 1.45, -0.52)], [boule(0.1, 0.2, 6, 3), Color(1.0, 0.8, 0.35), Vector3(0.15, 1.45, -0.52)],
		[cylindre(0.05, 0.05, 1.0, 5), sombre, Vector3(0.5, 0.75, -0.6), Vector3(-55, 0, 0)], [cylindre(0.2, 0.08, 0.35, 5), Color(0.7, 0.72, 0.75), Vector3(0.5, 0.42, -1.05), Vector3(-55, 0, 0)],
		[cylindre(0.5, 0.42, 0.35, 8), Color(0.55, 0.36, 0.2), Vector3(0, 1.0, 0.65)]]
	for x in [-0.55, 0.55]:
		for z in [-0.4, 0.0, 0.4]:
			m.append([cylindre(0.26, 0.26, 0.24, 9), sombre, Vector3(x, 0.26, z), Vector3(0, 0, 90)])
	for k in 3:
		m.append([cylindre(0.0, 0.2, 0.7, 5), Color(0.35, 0.68, 0.3), Vector3(-0.22 + 0.22 * k, 1.5, 0.65)])
	return fondre(m)
