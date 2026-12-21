## Petite fabrique de formes : plusieurs morceaux colorés fondus en une seule maille, donc un seul dessin
## pour toutes les copies (drones, arbres…).
class_name Formes
extends RefCounted

const FENETRE := Color(1.0, 0.74, 0.36, 0.0)        # transparence 0 : s'allume le soir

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

## Les mêmes plantes vues de loin : quelques facettes suffisent.
static func plante_loin(e: int) -> ArrayMesh:
	match e:
		0: return fondre([[boule(0.5, 0.5, 5, 1), Color(0.85, 0.55, 0.62), Vector3(0, 0.5, 0)]])
		1: return fondre([[boule(1.0, 1.5, 6, 2), Color(0.24, 0.52, 0.22), Vector3(0, 0.6, 0)]])
		2: return fondre([[cylindre(0.1, 0.18, 3.4, 4), Color(0.93, 0.92, 0.88), Vector3(0, 1.7, 0)], [boule(1.15, 3.0, 6, 3), Color(0.46, 0.68, 0.27), Vector3(0, 3.7, 0)]])
		3: return fondre([[cylindre(0.2, 0.34, 1.9, 4), Color(0.45, 0.3, 0.2), Vector3(0, 0.95, 0)], [boule(1.95, 2.8, 7, 3), Color(0.27, 0.56, 0.22), Vector3(0, 2.8, 0)]])
	return fondre([[cylindre(0.45, 0.85, 3.6, 5), Color(0.38, 0.26, 0.18), Vector3(0, 1.8, 0)], [boule(4.0, 5.2, 8, 3), Color(0.2, 0.47, 0.18), Vector3(0, 5.4, 0)]])


static func boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static var _mat_maison: ShaderMaterial
## Une seule matière pour toutes les maisons : leurs fenêtres s'allument ensemble.
static func matiere_maison() -> ShaderMaterial:
	if _mat_maison == null:
		_mat_maison = ShaderMaterial.new()
		_mat_maison.shader = preload("res://shaders/maison.gdshader")
	return _mat_maison

static func _habiter(m: Array) -> ArrayMesh:
	var maille := fondre(m)
	maille.surface_set_material(0, matiere_maison())
	return maille

## Un échantillon : un éclat d'ambre qui dépasse de la cendre.
static func echantillon() -> ArrayMesh:
	var ambre := Color(1.0, 0.66, 0.2)
	return fondre([[cylindre(0.0, 0.38, 1.3, 5), ambre, Vector3(0, 0.55, 0), Vector3(8, 0, 6)], [cylindre(0.0, 0.26, 0.9, 5), Color(1.0, 0.8, 0.4), Vector3(0.35, 0.35, 0.1), Vector3(0, 0, -28)],
		[cylindre(0.0, 0.24, 0.8, 5), ambre, Vector3(-0.3, 0.3, 0.2), Vector3(20, 0, 26)]])
