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
	var m := [[boule(2.6, 4.6, 16, 8), Color(0.5, 0.72, 0.8, 0.6), Vector3(0, 0.1, 0)], [cylindre(2.75, 2.85, 0.5, 16), blanc, Vector3(0, 0.25, 0)],
		[cylindre(1.0, 1.0, 1.9, 10), blanc, Vector3(0, 0.95, -2.5)], [cylindre(0.7, 0.7, 0.1, 10), orange, Vector3(0, 1.0, -3.4), Vector3(90, 0, 0)],
		[cylindre(0.9, 1.2, 1.7, 12), blanc, Vector3(2.9, 1.0, 1.1)], [boule(0.9, 1.0, 12, 6), orange, Vector3(2.9, 1.85, 1.1)]]
	for k in 6:
		var a := k * TAU / 6.0
		m.append([cylindre(0.06, 0.06, 2.6, 5), blanc, Vector3(cos(a) * 1.9, 1.5, sin(a) * 1.9), Vector3(rad_to_deg(-sin(a) * 0.75), 0, rad_to_deg(cos(a) * 0.75))])
	for x in [-1.8, 1.8]:
		m.append([cylindre(0.05, 0.07, 1.8, 5), Color(0.3, 0.33, 0.38), Vector3(x, 0.9, -4.0)])
		m.append([boule(0.2, 0.4, 8, 4), Color(1.0, 0.9, 0.55, 0.0), Vector3(x, 1.9, -4.0)])
	return _habiter(m)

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

static func boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

static func _roues(m: Array, x: float, zs: Array, r: float, large: float) -> void:
	for z in zs:
		for c in ([0.0] if x == 0.0 else [-x, x]):
			m.append([cylindre(r, r, large, 12), Color(0.14, 0.14, 0.16), Vector3(c, r, z), Vector3(0, 0, 90)])
			m.append([cylindre(r * 0.5, r * 0.5, large + 0.04, 8), Color(0.78, 0.76, 0.7), Vector3(c, r, z), Vector3(0, 0, 90)])

## Les véhicules du garage, dans l'ordre de Economie.VEHICULES. L'avant est vers -z, le sol à y = 0.
static func vehicule(k: int) -> ArrayMesh:
	var orange := Color(0.92, 0.48, 0.2)
	var creme := Color(0.93, 0.9, 0.82)
	var acier := Color(0.5, 0.53, 0.58)
	var sombre := Color(0.2, 0.22, 0.26)
	var bleu := Color(0.32, 0.6, 0.88)
	var phare := Color(1.0, 0.92, 0.6)
	var m := []
	match k:
		0:
			_roues(m, 0.0, [-0.75, 0.75], 0.2, 0.12)
			m.append_array([[boite(0.42, 0.1, 1.3), orange, Vector3(0, 0.24, 0)], [cylindre(0.04, 0.05, 1.5, 6), acier, Vector3(0, 0.95, -0.75), Vector3(8, 0, 0)],
				[cylindre(0.04, 0.04, 0.8, 6), sombre, Vector3(0, 1.65, -0.65), Vector3(0, 0, 90)], [boule(0.1, 0.2, 6, 4), phare, Vector3(0, 1.4, -0.78)]])
		1:
			_roues(m, 0.0, [1.0], 0.42, 0.14)
			_roues(m, 0.62, [-0.75], 0.42, 0.14)
			m.append_array([[cylindre(0.5, 0.5, 1.15, 12), bleu, Vector3(0, 0.9, -0.8), Vector3(0, 0, 90)], [cylindre(0.52, 0.52, 0.1, 12), creme, Vector3(0.3, 0.9, -0.8), Vector3(0, 0, 90)],
				[cylindre(0.52, 0.52, 0.1, 12), creme, Vector3(-0.3, 0.9, -0.8), Vector3(0, 0, 90)], [boite(0.12, 0.12, 1.6), orange, Vector3(0, 0.55, 0.3)],
				[boite(0.4, 0.12, 0.45), sombre, Vector3(0, 0.75, 0.35)], [cylindre(0.05, 0.05, 0.6, 6), acier, Vector3(0, 0.8, 0.35)]])
		2:
			_roues(m, 0.68, [-0.75, 0.75], 0.42, 0.34)
			m.append_array([[boite(0.6, 0.35, 1.7), orange, Vector3(0, 0.68, 0)], [boite(1.5, 0.08, 0.6), orange, Vector3(0, 0.92, -0.8), Vector3(-8, 0, 0)],
				[boite(1.5, 0.08, 0.6), orange, Vector3(0, 0.92, 0.8), Vector3(8, 0, 0)], [boite(0.45, 0.16, 0.8), sombre, Vector3(0, 0.9, 0.1)],
				[cylindre(0.04, 0.04, 0.9, 6), sombre, Vector3(0, 1.25, -0.5), Vector3(0, 0, 90)], [cylindre(0.3, 0.3, 0.9, 10), bleu, Vector3(0, 1.2, 0.85), Vector3(0, 0, 90)],
				[boule(0.11, 0.22, 6, 4), phare, Vector3(-0.25, 0.8, -1.1)], [boule(0.11, 0.22, 6, 4), phare, Vector3(0.25, 0.8, -1.1)]])
		3:
			_roues(m, 0.85, [0.75], 0.8, 0.4)
			_roues(m, 0.7, [-1.1], 0.45, 0.28)
			m.append_array([[boite(0.75, 0.75, 1.7), Color(0.4, 0.62, 0.3), Vector3(0, 1.05, -0.75)], [boite(1.0, 0.2, 1.0), sombre, Vector3(0, 1.2, 0.6)],
				[cylindre(0.06, 0.08, 0.9, 6), sombre, Vector3(0.25, 1.8, -1.1)], [boite(1.5, 0.1, 1.5), creme, Vector3(0, 3.85, 0.4)],
				[cylindre(0.62, 0.62, 1.5, 12), bleu, Vector3(0, 1.4, 1.75), Vector3(0, 0, 90)], [boite(4.4, 0.1, 0.12), acier, Vector3(0, 1.1, -1.9)],
				[boule(0.13, 0.26, 6, 4), phare, Vector3(-0.25, 1.15, -1.62)], [boule(0.13, 0.26, 6, 4), phare, Vector3(0.25, 1.15, -1.62)]])
			for x in [-0.65, 0.65]:
				m.append([cylindre(0.05, 0.05, 2.7, 5), acier, Vector3(x, 2.5, 1.1)])
			for n in 7:
				m.append([cylindre(0.09, 0.03, 0.25, 6), orange, Vector3(-2.1 + 0.7 * n, 0.95, -1.9)])
		4:
			_roues(m, 0.95, [-1.15], 0.5, 0.34)
			_roues(m, 1.0, [1.1], 0.62, 0.5)
			m.append_array([[boite(1.1, 0.3, 2.6), sombre, Vector3(0, 0.6, 0)], [boite(0.95, 0.35, 0.9), orange, Vector3(0, 0.82, -1.15), Vector3(-14, 0, 0)],
				[boite(0.6, 0.6, 0.15), creme, Vector3(0, 1.1, 0.5)], [cylindre(0.4, 0.4, 1.0, 10), bleu, Vector3(0, 1.15, 1.1), Vector3(0, 0, 90)],
				[boite(1.1, 0.08, 0.08), orange, Vector3(0, 3.15, 0.55)], [boite(1.1, 0.08, 0.08), orange, Vector3(0, 3.15, -0.35)], [boite(1.5, 0.08, 0.35), orange, Vector3(0, 1.95, 1.55)]])
			for x in [-0.55, 0.55]:
				m.append_array([[cylindre(0.05, 0.05, 2.5, 5), orange, Vector3(x, 1.92, 0.55)], [cylindre(0.05, 0.05, 2.5, 5), orange, Vector3(x, 1.92, -0.55), Vector3(9, 0, 0)],
					[boite(0.06, 0.06, 0.95), orange, Vector3(x, 3.15, 0.1)], [boule(0.14, 0.28, 6, 4), phare, Vector3(x * 0.6, 1.0, -1.6)]])
		5:
			_roues(m, 1.05, [-1.7, 0.7, 1.9], 0.55, 0.36)
			m.append_array([[boite(1.9, 0.3, 5.0), sombre, Vector3(0, 0.75, 0.2)], [boite(1.9, 1.0, 1.3), orange, Vector3(0, 1.4, -1.8)], [boite(1.7, 0.1, 1.2), creme, Vector3(0, 4.15, -0.4)],
				[cylindre(1.0, 1.0, 3.2, 16), bleu, Vector3(0, 1.9, 1.1), Vector3(90, 0, 0)], [cylindre(1.03, 1.03, 0.16, 16), creme, Vector3(0, 1.9, 0.1), Vector3(90, 0, 0)],
				[cylindre(1.03, 1.03, 0.16, 16), creme, Vector3(0, 1.9, 2.1), Vector3(90, 0, 0)], [boite(3.4, 0.14, 0.16), acier, Vector3(0, 1.2, -2.7)]])
			for x in [-0.75, 0.75]:
				m.append_array([[cylindre(0.05, 0.05, 2.5, 5), acier, Vector3(x, 2.95, -0.85)], [boule(0.17, 0.34, 6, 4), phare, Vector3(x, 1.25, -2.45)]])
		6, 7:
			for x in [-1.05, 1.05]:             # chenilles
				m.append_array([[boite(0.5, 0.6, 3.0), Color(0.15, 0.15, 0.17), Vector3(x, 0.45, 0.1)], [cylindre(0.42, 0.42, 0.5, 10), Color(0.15, 0.15, 0.17), Vector3(x, 0.45, -1.4), Vector3(0, 0, 90)],
					[cylindre(0.42, 0.42, 0.5, 10), Color(0.15, 0.15, 0.17), Vector3(x, 0.45, 1.6), Vector3(0, 0, 90)]])
			m.append_array([[boite(1.7, 0.8, 3.0), Color(0.92, 0.72, 0.2) if k == 6 else creme, Vector3(0, 1.1, 0.1)], [cylindre(0.6, 0.6, 1.6, 12), bleu, Vector3(0, 1.9, 1.1), Vector3(0, 0, 90)],
				[boite(1.6, 0.1, 1.5), sombre, Vector3(0, 4.15, -0.1)]])
			for x in [-0.7, 0.7]:
				m.append([cylindre(0.05, 0.05, 2.7, 5), acier, Vector3(x, 2.8, 0.5)])
			if k == 6:
				m.append([cylindre(0.75, 0.0, 1.9, 9), acier, Vector3(0, 1.05, -2.4), Vector3(90, 0, 0)])
				for n in 3:
					m.append([cylindre(0.75 - 0.2 * n, 0.68 - 0.2 * n, 0.12, 9), orange, Vector3(0, 1.05, -1.75 - 0.5 * n), Vector3(90, 0, 0)])
			else:
				m.append([boite(2.9, 0.9, 0.25), Color(1.0, 0.45, 0.15), Vector3(0, 0.75, -2.1), Vector3(-15, 0, 0)])
				for n in 4:
					m.append([boite(2.7, 0.08, 0.32), Color(1.0, 0.85, 0.4), Vector3(0, 0.45 + 0.2 * n, -2.1 + 0.05 * n), Vector3(-15, 0, 0)])
				m.append([cylindre(0.14, 0.18, 1.1, 8), sombre, Vector3(0.6, 2.0, -0.9)])
		8:
			m.append_array([[boule(1.5, 0.9, 16, 6), sombre, Vector3(0, 0.35, 0.9)], [boule(1.5, 0.9, 16, 6), sombre, Vector3(0, 0.35, -0.9)], [boite(2.2, 0.35, 3.4), creme, Vector3(0, 0.85, 0)],
				[boite(1.4, 0.5, 1.0), orange, Vector3(0, 1.1, -1.4), Vector3(-18, 0, 0)], [cylindre(0.95, 0.95, 0.35, 16), orange, Vector3(0, 2.0, 1.8), Vector3(90, 0, 0)],
				[cylindre(0.8, 0.8, 0.4, 16), sombre, Vector3(0, 2.0, 1.8), Vector3(90, 0, 0)], [cylindre(0.45, 0.45, 1.5, 10), bleu, Vector3(0, 1.45, 0.95), Vector3(0, 0, 90)]])
			for x in [-0.8, 0.8]:
				m.append([boule(0.15, 0.3, 6, 4), phare, Vector3(x, 1.05, -1.75)])
		_:
			m.append_array([[boule(2.1, 4.2, 16, 9), creme, Vector3(0, 9.6, 0)], [cylindre(2.1, 1.5, 2.6, 16), orange, Vector3(0, 9.6, 1.6), Vector3(90, 0, 0)], [cylindre(1.5, 2.1, 2.6, 16), orange, Vector3(0, 9.6, -1.6), Vector3(90, 0, 0)],
				[boule(1.5, 3.0, 12, 7), creme, Vector3(0, 9.6, 2.9)], [boule(1.5, 3.0, 12, 7), creme, Vector3(0, 9.6, -2.9)],
				[boite(1.6, 0.5, 3.0), Color(0.55, 0.36, 0.2), Vector3(0, 5.9, 0)], [cylindre(0.4, 0.4, 1.2, 10), bleu, Vector3(0, 6.4, 1.0), Vector3(0, 0, 90)],
				[boite(0.12, 2.4, 1.3), orange, Vector3(0, 9.6, 4.4)], [boite(2.4, 0.12, 1.3), orange, Vector3(0, 9.6, 4.4)]])
			for x in [-0.7, 0.7]:
				for z in [-1.3, 1.3]:
					m.append([cylindre(0.03, 0.03, 2.2, 4), sombre, Vector3(x, 7.1, z)])
	return fondre(m)

## Le garage : d'abord une dalle et une pancarte, puis le bâtiment.
static func garage(construit: bool) -> ArrayMesh:
	var orange := Color(0.92, 0.48, 0.2)
	var creme := Color(0.9, 0.88, 0.82)
	var sombre := Color(0.3, 0.32, 0.36)
	var m := [[boite(8.0, 0.24, 7.0), sombre, Vector3(0, 0.1, 0)], [boite(0.14, 0.02, 5.0), Color(0.95, 0.8, 0.3), Vector3(-1.9, 0.24, 0.8)], [boite(0.14, 0.02, 5.0), Color(0.95, 0.8, 0.3), Vector3(1.9, 0.24, 0.8)]]
	if not construit:
		m.append_array([[boite(0.12, 1.6, 0.12), Color(0.5, 0.34, 0.2), Vector3(0, 0.9, 3.2)], [boite(1.6, 0.8, 0.1), creme, Vector3(0, 1.8, 3.2)], [boite(1.0, 0.12, 0.12), orange, Vector3(0, 1.8, 3.27)]])
		for x in [-3.7, 3.7]:
			for z in [-3.2, 3.2]:
				m.append([cylindre(0.02, 0.22, 0.6, 8), orange, Vector3(x, 0.5, z)])
		return fondre(m)
	m.append_array([[boite(8.0, 4.0, 0.3), creme, Vector3(0, 2.2, -3.3)], [boite(0.3, 4.0, 5.2), creme, Vector3(-3.85, 2.2, -0.8)], [boite(0.3, 4.0, 5.2), creme, Vector3(3.85, 2.2, -0.8)],
		[boite(4.5, 0.25, 6.2), orange, Vector3(-2.1, 4.7, -0.6), Vector3(0, 0, 14)], [boite(4.5, 0.25, 6.2), orange, Vector3(2.1, 4.7, -0.6), Vector3(0, 0, -14)],
		[boite(1.8, 0.9, 0.7), Color(0.5, 0.34, 0.2), Vector3(-2.6, 0.7, -2.7)], [boite(0.8, 1.6, 0.6), Color(0.75, 0.25, 0.2), Vector3(2.9, 1.0, -2.8)],
		[boite(5.0, 0.7, 0.15), sombre, Vector3(0, 4.1, 2.2)]])
	for k in 3:
		m.append([cylindre(0.42, 0.42, 0.28, 12), Color(0.14, 0.14, 0.16), Vector3(1.6, 0.36 + 0.29 * k, -2.7)])
	return fondre(m)

## Les modules du QG, posés autour de la capsule au fil des améliorations.
static func modules(n: int) -> ArrayMesh:
	var blanc := Color(0.86, 0.87, 0.88)
	var orange := Color(0.92, 0.48, 0.2)
	var sombre := Color(0.25, 0.28, 0.33)
	var verre := Color(0.5, 0.78, 0.8)
	var m := []
	if n >= 1:                               # la serre
		m.append_array([[cylindre(1.5, 1.6, 0.5, 14), blanc, Vector3(-5.2, 0.25, -2.4)], [boule(1.45, 2.7, 14, 7), verre, Vector3(-5.2, 0.5, -2.4)],
			[cylindre(0.45, 0.45, 2.6, 8), blanc, Vector3(-3.2, 0.7, -1.6), Vector3(0, 22, 90)], [boule(0.3, 0.3, 7, 3), orange, Vector3(-5.2, 1.88, -2.4)]])
	if n >= 2:                               # les panneaux solaires
		for x in [-1.9, 0.0, 1.9]:
			m.append_array([[boite(1.7, 0.08, 1.3), Color(0.16, 0.28, 0.55), Vector3(x, 1.3, -4.6), Vector3(28, 0, 0)], [boite(1.8, 0.05, 1.4), blanc, Vector3(x, 1.26, -4.62), Vector3(28, 0, 0)],
				[cylindre(0.07, 0.1, 1.2, 6), sombre, Vector3(x, 0.6, -4.7)]])
	if n >= 3:                               # la grande antenne
		m.append_array([[cylindre(0.12, 0.45, 8.0, 6), blanc, Vector3(4.6, 4.0, -2.6)], [cylindre(1.5, 0.2, 0.6, 14), blanc, Vector3(4.6, 7.6, -2.1), Vector3(50, 0, 0)],
			[cylindre(0.3, 0.3, 0.15, 8), orange, Vector3(4.6, 3.0, -2.6)], [cylindre(0.24, 0.24, 0.15, 8), orange, Vector3(4.6, 5.4, -2.6)], [boule(0.22, 0.44, 8, 4), Color(1.0, 0.4, 0.3), Vector3(4.6, 8.2, -2.6)]])
	if n >= 4:                               # le téléporteur
		m.append_array([[cylindre(1.3, 1.5, 0.25, 16), sombre, Vector3(-5.6, 0.12, 3.6)], [cylindre(1.0, 1.0, 0.1, 16), Color(0.4, 0.95, 0.9), Vector3(-5.6, 0.28, 3.6)]])
		for k in 3:
			var a := k * TAU / 3.0
			m.append([cylindre(0.08, 0.16, 2.6, 6), blanc, Vector3(-5.6 + cos(a) * 1.35, 1.3, 3.6 + sin(a) * 1.35), Vector3(-sin(a) * 14.0, 0, cos(a) * 14.0)])
	if n >= 5:                               # le grand dôme
		m.append_array([[cylindre(3.6, 3.8, 0.8, 20), blanc, Vector3(0.4, 0.4, -9.4)], [boule(3.4, 6.4, 20, 9), verre, Vector3(0.4, 0.7, -9.4)], [cylindre(0.7, 0.7, 2.4, 10), blanc, Vector3(0.4, 0.9, -5.6), Vector3(90, 0, 0)],
			[cylindre(0.25, 0.4, 0.9, 6), Color(0.45, 0.3, 0.2), Vector3(0.4, 4.0, -9.4)], [boule(0.9, 1.0, 10, 5), orange, Vector3(0.4, 4.1, -9.4)]])
	return fondre(m) if n > 0 else null

## Un champ labouré : la terre et ses sillons.
static func champ() -> ArrayMesh:
	var m := [[boite(7.0, 0.5, 5.4), Color(0.30, 0.20, 0.13), Vector3(0, -0.12, 0)]]
	for k in 5:
		m.append([boite(6.7, 0.16, 0.5), Color(0.40, 0.27, 0.17), Vector3(0, 0.17, -2.1 + 1.05 * k)])
	for x in [-3.5, 3.5]:
		for z in [-2.7, 2.7]:
			m.append([cylindre(0.06, 0.08, 0.9, 4), Color(0.55, 0.4, 0.25), Vector3(x, 0.4, z)])
	return fondre(m)

## Ce qui pousse dessus, à sa taille adulte (0 : blé, 1 : tournesols, 2 : légumes).
static func culture(c: int) -> ArrayMesh:
	var m := []
	for r in 5:
		var z := -2.1 + 1.05 * r
		var n: int = [13, 7, 8][c]
		for k in n:
			var x := -3.1 + 6.2 * k / (n - 1.0)
			var o := 0.12 * sin(k * 2.3 + r * 1.7)
			match c:
				0: m.append([cylindre(0.13, 0.03, 1.0, 3), Color(0.80, 0.62, 0.22), Vector3(x, 0.7, z + o), Vector3(o * 40.0, 0, 6)])
				1:
					m.append([cylindre(0.03, 0.05, 1.5, 3), Color(0.25, 0.45, 0.16), Vector3(x, 0.9, z + o)])
					m.append([cylindre(0.30, 0.30, 0.06, 7), Color(0.90, 0.62, 0.10), Vector3(x, 1.65, z + o - 0.05), Vector3(62, 0, 0)])
					m.append([cylindre(0.13, 0.13, 0.09, 5), Color(0.25, 0.14, 0.08), Vector3(x, 1.67, z + o - 0.05), Vector3(62, 0, 0)])
				_:
					if r % 2 == 0:
						m.append([boule(0.3, 0.42, 6, 2), Color(0.28, 0.55, 0.22), Vector3(x, 0.38, z), Vector3.ZERO, 0.2])
					else:
						m.append([boule(0.26, 0.4, 6, 3), Color(0.85, 0.40, 0.10), Vector3(x, 0.36, z)])
	var maille := fondre(m)
	maille.surface_set_material(0, facettes(0.05 if c < 2 else 0.0, 1.6 if c < 2 else 0.6))
	return maille

## Une cabane de colons, en trois couleurs de toit.
static func cabane(k: int) -> ArrayMesh:
	var bois := Color(0.62, 0.44, 0.28)
	var clair := Color(0.80, 0.66, 0.46)
	var toit: Color = [Color(0.78, 0.36, 0.22), Color(0.28, 0.48, 0.58), Color(0.55, 0.50, 0.22)][k]
	var m := [[boite(3.6, 0.5, 3.2), Color(0.5, 0.48, 0.46), Vector3(0, 0.0, 0)], [boite(3.2, 1.9, 2.8), clair, Vector3(0, 1.2, 0)],
		[boite(2.2, 0.16, 3.6), toit, Vector3(-0.92, 2.62, 0), Vector3(0, 0, 38)], [boite(2.2, 0.16, 3.6), toit, Vector3(0.92, 2.62, 0), Vector3(0, 0, -38)],
		[boite(1.75, 1.75, 2.7), clair, Vector3(0, 1.95, 0), Vector3(0, 0, 45)],
		[boite(0.8, 1.4, 0.12), bois, Vector3(-0.6, 0.95, 1.42)], [boite(0.75, 0.65, 0.1), Color(1.0, 0.82, 0.42, 0.0), Vector3(0.75, 1.35, 1.42)],
		[boite(0.9, 0.08, 0.14), bois, Vector3(0.75, 0.98, 1.45)], [boite(0.4, 1.1, 0.4), Color(0.55, 0.52, 0.5), Vector3(0.95, 3.1, -0.7)]]
	for x in [-1.6, 1.6]:
		for z in [-1.4, 1.4]:
			m.append([boite(0.18, 2.0, 0.18), bois, Vector3(x, 1.2, z)])
	return _habiter(m)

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

static func _toit(m: Array, large: float, long: float, y: float, z: float, c: Color) -> void:
	var pan := large * 0.72
	for s in [-1.0, 1.0]:
		m.append([boite(pan, 0.18, long), c, Vector3(s * large * 0.27, y, z), Vector3(0, 0, -s * 40.0)])
	var pignon := PrismMesh.new()
	pignon.size = Vector3(large * 0.86, large * 0.36, long - 0.75)
	m.append([pignon, Color(0.88, 0.80, 0.66), Vector3(0, y + large * 0.03, z)])

## Une cabane agrandie : un étage, un balcon, quatre fenêtres.
static func maison() -> ArrayMesh:
	var bois := Color(0.55, 0.37, 0.23)
	var mur := Color(0.88, 0.80, 0.66)
	var vitre := FENETRE
	var m := [[boite(4.0, 0.5, 3.6), Color(0.5, 0.48, 0.46), Vector3.ZERO], [boite(3.5, 1.9, 3.0), Color(0.70, 0.62, 0.54), Vector3(0, 1.2, 0)], [boite(3.8, 1.7, 3.2), mur, Vector3(0, 2.95, 0)],
		[boite(3.9, 0.14, 3.3), bois, Vector3(0, 2.12, 0)], [boite(0.85, 1.4, 0.12), bois, Vector3(-0.8, 0.95, 1.52)], [boite(0.8, 0.65, 0.1), vitre, Vector3(0.8, 1.35, 1.52)],
		[boite(0.7, 0.75, 0.1), vitre, Vector3(-0.85, 3.05, 1.62)], [boite(0.7, 0.75, 0.1), vitre, Vector3(0.85, 3.05, 1.62)], [boite(0.1, 0.7, 0.8), vitre, Vector3(1.92, 3.05, 0)], [boite(0.1, 0.7, 0.8), vitre, Vector3(-1.92, 3.05, 0)],
		[boite(3.4, 0.12, 0.7), bois, Vector3(0, 2.3, 1.9)], [boite(3.4, 0.08, 0.08), bois, Vector3(0, 2.8, 2.2)], [boite(0.45, 1.5, 0.45), Color(0.55, 0.52, 0.5), Vector3(1.1, 5.2, -0.8)]]
	for x in [-1.65, -0.55, 0.55, 1.65]:
		m.append([boite(0.07, 0.5, 0.07), bois, Vector3(x, 2.55, 2.2)])
	_toit(m, 4.2, 3.9, 4.6, 0.0, Color(0.70, 0.30, 0.22))
	return _habiter(m)

## Les bâtiments communs, dans l'ordre de Village.BATIMENTS : puits, moulin (sans ses ailes), école, marché.
static func batiment(k: int) -> ArrayMesh:
	var bois := Color(0.55, 0.37, 0.23)
	var pierre := Color(0.58, 0.56, 0.54)
	var creme := Color(0.90, 0.84, 0.72)
	var vitre := FENETRE
	var m := []
	match k:
		0:
			m = [[cylindre(1.9, 2.0, 0.16, 14), pierre, Vector3(0, 0.05, 0)], [cylindre(1.0, 1.1, 0.95, 12), pierre, Vector3(0, 0.5, 0)], [cylindre(0.8, 0.8, 0.04, 12), Color(0.25, 0.55, 0.75), Vector3(0, 0.98, 0)],
				[cylindre(0.1, 0.1, 1.9, 6), bois, Vector3(0, 1.9, 0), Vector3(0, 0, 90)], [cylindre(0.2, 0.16, 0.35, 8), bois, Vector3(0, 1.45, 0)], [boule(0.14, 0.28, 6, 3), vitre, Vector3(1.0, 2.1, 0.25)]]
			for x in [-0.95, 0.95]:
				m.append([boite(0.15, 2.3, 0.15), bois, Vector3(x, 1.4, 0)])
			for s in [-1.0, 1.0]:
				m.append([boite(2.6, 0.12, 1.2), Color(0.28, 0.48, 0.58), Vector3(0, 2.75, s * 0.42), Vector3(s * 38.0, 0, 0)])
		1:
			m = [[cylindre(2.3, 2.5, 0.6, 12), pierre, Vector3(0, 0.2, 0)], [cylindre(1.35, 2.1, 5.4, 12), creme, Vector3(0, 3.1, 0)], [cylindre(0.0, 1.7, 1.7, 12), Color(0.70, 0.30, 0.22), Vector3(0, 6.6, 0)],
				[boite(0.95, 1.6, 0.3), bois, Vector3(0, 1.2, 1.9)], [boite(0.6, 0.7, 0.2), vitre, Vector3(0, 3.3, 1.72)], [cylindre(0.14, 0.14, 1.2, 6), bois, Vector3(0, 5.3, 1.6), Vector3(90, 0, 0)],
				[boule(0.45, 0.8, 7, 3), Color(0.86, 0.78, 0.60), Vector3(1.9, 0.6, 1.7)], [boule(0.4, 0.7, 7, 3), Color(0.86, 0.78, 0.60), Vector3(2.4, 0.5, 1.2)]]
		2:
			m = [[boite(6.4, 0.5, 4.0), pierre, Vector3.ZERO], [boite(6.0, 2.3, 3.4), Color(0.86, 0.62, 0.48), Vector3(0, 1.4, 0)], [boite(1.7, 4.6, 1.2), creme, Vector3(0, 2.4, 1.5)], [cylindre(0.0, 1.25, 1.5, 4), Color(0.28, 0.48, 0.58), Vector3(0, 5.4, 1.5), Vector3(0, 45, 0)],
				[boite(1.0, 1.6, 0.12), bois, Vector3(0, 1.0, 2.14)], [cylindre(0.12, 0.35, 0.45, 8), Color(0.92, 0.72, 0.30), Vector3(0, 3.9, 2.12)], [boite(6.3, 0.2, 2.4), Color(0.28, 0.48, 0.58), Vector3(0, 3.1, 0.95), Vector3(32, 0, 0)], [boite(6.3, 0.2, 2.4), Color(0.28, 0.48, 0.58), Vector3(0, 3.1, -0.95), Vector3(-32, 0, 0)],
				[boite(5.8, 0.9, 1.6), Color(0.86, 0.62, 0.48), Vector3(0, 2.75, 0)]]
			for x in [-2.35, -1.45, 1.45, 2.35]:
				m.append([boite(0.6, 0.95, 0.1), vitre, Vector3(x, 1.6, 1.72)])
		3:
			for n in 3:
				var a := n * TAU / 3.0 + 0.5
				var o := Vector3(cos(a), 0, sin(a)) * 2.2
				var tour := Vector3(0, 90.0 - rad_to_deg(a), 0)
				var b := Basis.from_euler(tour * PI / 180.0)
				var toile: Color = [Color(0.85, 0.33, 0.25), Color(0.25, 0.55, 0.62), Color(0.90, 0.66, 0.25)][n]
				m.append([boite(2.2, 0.8, 0.9), bois, o + Vector3(0, 0.45, 0), tour])
				for j in 4:
					m.append([boite(0.6, 0.1, 1.7), toile if j % 2 == 0 else Color(0.95, 0.92, 0.85), o + b * Vector3(-0.9 + j * 0.6, 2.25, 0.1), tour + Vector3(14, 0, 0)])
				for x in [-1.05, 1.05]:
					m.append([boite(0.1, 2.1, 0.1), bois, o + b * Vector3(x, 1.1, 0.7), tour])
				for x in [-0.7, 0.0, 0.7]:
					m.append([boule(0.26, 0.4, 6, 3), [Color(0.85, 0.40, 0.10), Color(0.45, 0.65, 0.25), Color(0.85, 0.20, 0.18)][int(x + 1.0 + n) % 3], o + b * Vector3(x, 0.98, 0.0)])
				m.append([boule(0.16, 0.32, 6, 3), vitre, o + b * Vector3(0, 1.95, 0.8)])
	return _habiter(m)

## Les quatre ailes du moulin, qui tournent autour de leur axe z.
static func voiles() -> ArrayMesh:
	var m := [[cylindre(0.28, 0.28, 0.4, 8), Color(0.45, 0.30, 0.2), Vector3.ZERO, Vector3(90, 0, 0)]]
	for k in 4:
		var a := k * PI / 2.0
		m.append([boite(0.13, 3.4, 0.1), Color(0.45, 0.30, 0.2), Vector3(-sin(a), cos(a), 0) * 1.7, Vector3(0, 0, rad_to_deg(a))])
		m.append([boite(0.75, 2.4, 0.05), Color(0.95, 0.92, 0.85), Vector3(-sin(a), cos(a), 0) * 2.1 + Vector3(cos(a), sin(a), 0) * 0.4, Vector3(0, 0, rad_to_deg(a))])
	return _habiter(m)

## L'Arche : une dalle et sa pancarte, puis le laboratoire en forme de graine ouverte.
static func arche(construite: bool) -> ArrayMesh:
	var blanc := Color(0.86, 0.87, 0.88)
	var vert := Color(0.36, 0.66, 0.42)
	var verre := Color(0.45, 0.85, 0.75)
	var sombre := Color(0.3, 0.32, 0.36)
	var m := [[cylindre(4.4, 4.6, 0.26, 18), sombre, Vector3(0, 0.1, 0)], [cylindre(3.4, 3.4, 0.04, 18), vert, Vector3(0, 0.25, 0)], [cylindre(3.15, 3.15, 0.05, 18), sombre, Vector3(0, 0.26, 0)]]
	if not construite:
		m.append_array([[boite(0.12, 1.6, 0.12), Color(0.5, 0.34, 0.2), Vector3(0, 0.9, 3.4)], [boite(1.6, 0.8, 0.1), Color(0.9, 0.88, 0.82), Vector3(0, 1.8, 3.4)], [boule(0.26, 0.5, 8, 4), vert, Vector3(0, 1.8, 3.45)]])
		return fondre(m)
	m.append_array([[boule(2.3, 5.4, 16, 9), verre, Vector3(0, 2.7, 0)], [cylindre(2.5, 2.7, 0.9, 16), blanc, Vector3(0, 0.6, 0)], [boule(0.55, 1.1, 10, 6), Color(1.0, 0.75, 0.35), Vector3(0, 6.0, 0)],
		[boite(1.4, 1.9, 0.5), blanc, Vector3(0, 1.1, 2.4)], [boite(0.9, 1.5, 0.1), vert, Vector3(0, 1.0, 2.68)]])
	for k in 6:
		var a := k * TAU / 6.0 + 0.5
		m.append([boite(0.5, 4.6, 0.16), blanc, Vector3(cos(a) * 2.45, 2.7, sin(a) * 2.45), Vector3(0, 90.0 - rad_to_deg(a), 0)])
		m.append([boite(0.5, 1.7, 0.16), blanc, Vector3(cos(a) * 1.9, 5.3, sin(a) * 1.9), Vector3(-38, 90.0 - rad_to_deg(a), 0)])
	for x in [-3.5, 3.5]:
		m.append_array([[cylindre(0.45, 0.5, 1.7, 10), Color(0.5, 0.9, 0.8), Vector3(x, 1.0, 1.2)], [cylindre(0.52, 0.52, 0.2, 10), blanc, Vector3(x, 1.95, 1.2)]])
	return fondre(m)

## Un échantillon : un éclat d'ambre qui dépasse de la cendre.
static func echantillon() -> ArrayMesh:
	var ambre := Color(1.0, 0.66, 0.2)
	return fondre([[cylindre(0.0, 0.38, 1.3, 5), ambre, Vector3(0, 0.55, 0), Vector3(8, 0, 6)], [cylindre(0.0, 0.26, 0.9, 5), Color(1.0, 0.8, 0.4), Vector3(0.35, 0.35, 0.1), Vector3(0, 0, -28)],
		[cylindre(0.0, 0.24, 0.8, 5), ambre, Vector3(-0.3, 0.3, 0.2), Vector3(20, 0, 26)]])

static func _aile(m: Array, x: float, z: float, long: float, large: float, c: Color, y := 0.0) -> void:
	for s in [-1.0, 1.0]:
		m.append([boite(long, 0.015, large), c, Vector3(s * (x + long * 0.5), y, z), Vector3(0, s * 12.0, 0)])

## Les animaux, dans l'ordre de Arche.ESPECES. L'avant est vers -z.
static func animal(k: int) -> ArrayMesh:
	var noir := Color(0.16, 0.14, 0.14)
	var m := []
	match k:
		0:
			m.append([cylindre(0.025, 0.025, 0.3, 4), noir, Vector3.ZERO, Vector3(90, 0, 0)])
			_aile(m, 0.02, -0.07, 0.30, 0.22, Color(0.98, 0.62, 0.25))
			_aile(m, 0.02, 0.11, 0.22, 0.17, Color(0.98, 0.78, 0.35))
		1:
			m.append_array([[boule(0.09, 0.18, 7, 4), Color(0.98, 0.76, 0.2), Vector3(0, 0, 0.02)], [cylindre(0.092, 0.092, 0.04, 7), noir, Vector3(0, 0, 0.04), Vector3(90, 0, 0)], [boule(0.06, 0.12, 6, 3), noir, Vector3(0, 0, -0.1)]])
			_aile(m, 0.03, 0.0, 0.16, 0.09, Color(0.9, 0.95, 1.0), 0.07)
		2:
			m.append_array([[boule(0.16, 0.28, 8, 5), Color(0.95, 0.82, 0.3), Vector3.ZERO], [boule(0.11, 0.2, 7, 4), Color(0.25, 0.4, 0.65), Vector3(0, 0.09, -0.17)], [cylindre(0.0, 0.03, 0.09, 4), noir, Vector3(0, 0.08, -0.3), Vector3(-90, 0, 0)],
				[boite(0.1, 0.02, 0.24), Color(0.25, 0.4, 0.65), Vector3(0, 0.02, 0.25)]])
			_aile(m, 0.08, 0.02, 0.38, 0.17, Color(0.32, 0.5, 0.75), 0.04)
		3:
			var gris := Color(0.72, 0.62, 0.52)
			m.append_array([[boule(0.24, 0.4, 8, 5), gris, Vector3(0, 0.24, 0.08)], [boule(0.15, 0.27, 7, 4), gris, Vector3(0, 0.42, -0.2)], [boule(0.08, 0.16, 5, 3), Color(0.98, 0.97, 0.95), Vector3(0, 0.27, 0.34)]])
			for x in [-0.06, 0.06]:
				m.append_array([[cylindre(0.025, 0.045, 0.3, 5), gris, Vector3(x, 0.66, -0.16), Vector3(12, 0, 0)], [boule(0.02, 0.04, 4, 2), noir, Vector3(x * 1.9, 0.46, -0.31)]])
		4:
			m.append_array([[boule(0.24, 0.32, 9, 5), Color(0.75, 0.66, 0.55), Vector3(0, 0.25, 0.05)], [cylindre(0.07, 0.09, 0.26, 6), Color(0.2, 0.5, 0.32), Vector3(0, 0.42, -0.16)], [boule(0.12, 0.22, 7, 4), Color(0.2, 0.5, 0.32), Vector3(0, 0.58, -0.18)],
				[boite(0.1, 0.03, 0.14), Color(0.98, 0.7, 0.2), Vector3(0, 0.55, -0.33)], [boite(0.14, 0.03, 0.18), Color(0.95, 0.93, 0.9), Vector3(0, 0.33, 0.3), Vector3(-20, 0, 0)]])
			for x in [-0.09, 0.09]:
				m.append([cylindre(0.02, 0.02, 0.16, 4), Color(0.98, 0.6, 0.2), Vector3(x, 0.07, 0.04)])
		5:
			var brun := Color(0.66, 0.44, 0.27)
			m.append_array([[boule(0.38, 0.7, 9, 5), brun, Vector3(0, 1.05, -0.28)], [boule(0.36, 0.68, 9, 5), brun, Vector3(0, 1.03, 0.3)], [cylindre(0.13, 0.2, 0.7, 7), brun, Vector3(0, 1.5, -0.62), Vector3(-28, 0, 0)],
				[boule(0.17, 0.3, 7, 4), brun, Vector3(0, 1.88, -0.8)], [cylindre(0.05, 0.1, 0.25, 6), Color(0.85, 0.7, 0.55), Vector3(0, 1.83, -1.0), Vector3(-90, 0, 0)], [boule(0.1, 0.2, 5, 3), Color(0.97, 0.95, 0.9), Vector3(0, 1.15, 0.65)]])
			for x in [-0.18, 0.18]:
				for z in [-0.4, 0.42]:
					m.append([cylindre(0.05, 0.04, 0.85, 5), Color(0.5, 0.33, 0.2), Vector3(x, 0.42, z)])
				m.append_array([[cylindre(0.02, 0.035, 0.7, 4), Color(0.9, 0.82, 0.66), Vector3(x * 1.5, 2.3, -0.72), Vector3(10, 0, -signf(x) * 28.0)], [cylindre(0.015, 0.03, 0.35, 4), Color(0.9, 0.82, 0.66), Vector3(x * 2.0, 2.35, -0.88), Vector3(-45, 0, 0)]])
		6:
			var roux := Color(0.93, 0.48, 0.18)
			m.append_array([[boule(0.22, 0.38, 8, 5), roux, Vector3(0, 0.42, -0.12)], [boule(0.2, 0.36, 8, 5), roux, Vector3(0, 0.42, 0.2)], [boule(0.16, 0.27, 7, 4), roux, Vector3(0, 0.62, -0.4)], [cylindre(0.02, 0.08, 0.2, 5), Color(0.98, 0.95, 0.9), Vector3(0, 0.58, -0.58), Vector3(-90, 0, 0)],
				[boule(0.14, 0.6, 7, 4), roux, Vector3(0, 0.55, 0.62), Vector3(60, 0, 0)], [boule(0.09, 0.2, 6, 3), Color(0.98, 0.95, 0.9), Vector3(0, 0.68, 0.86)]])
			for x in [-0.1, 0.1]:
				m.append([cylindre(0.0, 0.055, 0.15, 4), noir, Vector3(x, 0.79, -0.38)])
				for z in [-0.2, 0.26]:
					m.append([cylindre(0.035, 0.03, 0.34, 4), noir, Vector3(x, 0.17, z)])
		_:
			var nuit := Color(0.30, 0.42, 0.68)
			m.append_array([[boule(0.9, 0.7, 12, 6), nuit, Vector3(0, 0, -0.2)], [boule(0.75, 0.5, 10, 5), Color(0.85, 0.92, 0.98), Vector3(0, -0.14, -0.2)], [cylindre(0.02, 0.16, 3.4, 5), nuit, Vector3(0, 0.02, 2.2), Vector3(90, 0, 0)]])
			for s in [-1.0, 1.0]:
				m.append_array([[boite(1.5, 0.1, 1.7), nuit, Vector3(s * 1.4, 0, 0), Vector3(0, s * -16.0, 0)], [boite(1.4, 0.07, 1.0), Color(0.38, 0.55, 0.8), Vector3(s * 2.7, 0, 0.35), Vector3(0, s * -26.0, 0)],
					[boule(0.1, 0.2, 6, 3), Color(0.5, 1.0, 0.9), Vector3(s * 0.45, 0.2, -0.95)], [boule(0.13, 0.1, 6, 3), Color(0.5, 1.0, 0.9), Vector3(s * 1.5, 0.08, 0.1)], [boule(0.1, 0.1, 6, 3), Color(0.5, 1.0, 0.9), Vector3(s * 2.5, 0.06, 0.4)]])
	var maille := fondre(m)
	if k <= 2 or k == 7:
		var mat := ShaderMaterial.new()
		mat.shader = preload("res://shaders/ailes.gdshader")
		mat.set_shader_parameter("rythme", [11.0, 45.0, 13.0, 0.0, 0.0, 0.0, 0.0, 1.3][k])
		mat.set_shader_parameter("ampleur", [1.3, 0.6, 0.7, 0.0, 0.0, 0.0, 0.0, 0.32][k])
		maille.surface_set_material(0, mat)
	return maille
