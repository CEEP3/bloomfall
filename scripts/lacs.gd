## Ce qu'on voit des lacs : la nappe (glace, puis eau là où elle a fondu), nénuphars, roseaux, poissons.
## Leur forme est dans Globe et Bassins, les règles (quand la glace cède, qui peut y puiser) dans Economie.
class_name Lacs
extends Node3D

const POISSONS := 18

var jeu
var eco: Economie
var eaux: Array[ShaderMaterial] = []     # une matière par face
var _gels: Array[ImageTexture] = []      # 64 x 64 par face : 255 = la glace tient, 0 = de l'eau
var _gel := PackedByteArray()
var _en_cours := {}                      # blocs en train de fondre à l'écran
var _decors := {}                        # lac -> [nénuphars, roseaux, secondes depuis la fin du dégel]
var _poissons := MultiMesh.new()
var _bond := 0.0                         # un poisson saute de temps en temps
var _t := 0.0
var _pas := 0.0

func preparer(e: Economie, grain: Texture2D) -> void:
	eco = e
	_gel.resize(Economie.BLOCS)
	for b in Economie.BLOCS:
		_gel[b] = 255 * Globe.gele[b]
	e.fondus.clear()
	for k in e.lacs.size():
		if e.lac_libre(k):
			_decors[k] = [null, null, 1000.0]    # déjà ouvert : tout y a poussé
	for f in 6:
		_gels.append(ImageTexture.create_from_image(_image(f)))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/lac.gdshader")
		m.set_shader_parameter("grain", grain)
		m.set_shader_parameter("gel", _gels[f])
		eaux.append(m)
	_poissons.transform_format = MultiMesh.TRANSFORM_3D
	_poissons.mesh = Formes.fondre([[Formes.boule(0.085, 0.62, 8, 6), Color(0.93, 0.47, 0.18), Vector3.ZERO, Vector3(90, 0, 0)],
		[Formes.boule(0.05, 0.5, 6, 4), Color(0.98, 0.90, 0.80), Vector3(0, 0.05, -0.04), Vector3(90, 0, 0)],
		[Formes.cylindre(0.0, 0.13, 0.22, 3), Color(0.86, 0.36, 0.14), Vector3(0, 0, 0.36), Vector3(-90, 0, 0)]])
	_poissons.instance_count = POISSONS
	_poissons.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = _poissons
	n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)

func _image(f: int) -> Image:
	return Image.create_from_data(64, 64, false, Image.FORMAT_R8, _gel.slice(f * 4096, f * 4096 + 4096))

## La nappe d'un morceau de sol : les mêmes points, à la hauteur du lac. La rive se dessine toute seule, là où le sol sort de l'eau.
## COLOR.r : la profondeur (1 = 2,5 m et plus), COLOR.g : le numéro du lac.
func nappe(t: Dictionary, idx: PackedInt32Array) -> ArrayMesh:
	var pts: PackedVector3Array = t.pts
	var rives: PackedFloat32Array = t.rives
	var nums: PackedInt32Array = t.niveaux
	var uvs: PackedVector2Array = t.uvs
	var ou := {}
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	var p2 := PackedVector3Array()
	var n2 := PackedVector3Array()
	var u2 := PackedVector2Array()
	var c2 := PackedColorArray()
	var i2 := PackedInt32Array()
	for k in range(0, idx.size(), 3):
		var a := idx[k]
		var b := idx[k + 1]
		var c := idx[k + 2]
		if maxf(rives[a], maxf(rives[b], rives[c])) < -Globe.PLAGE:
			continue
		var l := nums[a] if nums[a] >= 0 else nums[b] if nums[b] >= 0 else nums[c]
		var niveau: float = Globe.bassins.lacs[l].niveau
		for q: int in [a, b, c]:
			if not ou.has(q):
				ou[q] = p2.size()
				var d := pts[q].normalized()
				p2.append(d * (Globe.RAYON + niveau))
				n2.append(d)
				u2.append(uvs[q])
				c2.append(Color(clampf((Globe.RAYON + niveau - pts[q].length()) / 2.5, 0.0, 1.0), (l + 1) / 255.0, 0))
			i2.append(ou[q])
	if i2.is_empty():
		return null
	tab[Mesh.ARRAY_VERTEX] = p2
	tab[Mesh.ARRAY_NORMAL] = n2
	tab[Mesh.ARRAY_TEX_UV] = u2
	tab[Mesh.ARRAY_COLOR] = c2
	tab[Mesh.ARRAY_INDEX] = i2
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	m.surface_set_material(0, eaux[t.f])
	return m

## Nénuphars au calme, roseaux les pieds dans l'eau, par bouquets.
func _semer_lac(k: int, age: float) -> void:
	var l: Dictionary = Globe.bassins.lacs[k]
	var alea := RandomNumberGenerator.new()
	alea.seed = 500 + k
	var feuille := Formes.fondre([[Formes.cylindre(0.42, 0.40, 0.03, 9), Color(0.24, 0.50, 0.18), Vector3.ZERO], [Formes.cylindre(0.20, 0.20, 0.03, 7), Color(0.34, 0.60, 0.24), Vector3(0.52, 0.0, 0.30)],
		[Formes.boule(0.10, 0.16, 7, 4), Color(0.98, 0.78, 0.88), Vector3(0.05, 0.07, 0.05)], [Formes.boule(0.05, 0.10, 6, 3), Color(1.0, 0.85, 0.35), Vector3(0.05, 0.14, 0.05)]])
	var tiges := []
	for n in 7:
		var p := Vector3(cos(n * 2.4), 0, sin(n * 2.4)) * (0.07 * n)
		var h := 1.15 + 0.13 * (n * 3 % 5)
		tiges.append([Formes.cylindre(0.012, 0.028, h, 4), Color(0.36, 0.52, 0.20), p + Vector3(0, h * 0.5, 0), Vector3(4.0 * (n % 3 - 1), 0, 5.0 * (n % 2))])
		if n % 2 == 0:
			tiges.append([Formes.cylindre(0.045, 0.045, 0.24, 6), Color(0.36, 0.20, 0.11), p + Vector3(0, h + 0.02, 0)])
	var poses := [[], []]
	var place := int(clampf(l.aire / 40.0, 24.0, 110.0))
	for n in 420:
		var d := Globe.avancer(l.centre, Globe.tangente(l.centre).rotated(l.centre, alea.randf() * TAU), l.etendue * sqrt(alea.randf()))
		var rive := Globe.rive(d)
		if Globe.lac_pres(d) != k or rive < -0.5 or rive > 6.0:
			continue
		var quoi := 0 if rive > 2.0 and alea.randf() < 0.6 else 1
		for j in 7 if quoi == 1 else 4:      # un bouquet
			var q := Globe.avancer(d, Globe.tangente(d).rotated(d, j * 2.4 + n), 0.75 * sqrt(j) * (1.0 if quoi == 1 else 1.5))
			var fond: float = l.niveau - Globe.hauteur(q)
			var angle := alea.randf() * TAU
			if quoi == 0 and fond > 0.35 and fond < 2.0 and poses[0].size() < place:
				poses[0].append(Transform3D(Planete.repere(q, angle).scaled_local(Vector3.ONE * alea.randf_range(0.7, 1.5)), q * (Globe.RAYON + l.niveau + 0.015)))
			elif quoi == 1 and fond > -0.12 and fond < 0.55 and poses[1].size() < place * 2:
				poses[1].append(Transform3D(Planete.repere(q, angle).scaled_local(Vector3.ONE * alea.randf_range(0.8, 1.35)), q * (Globe.RAYON + Globe.hauteur(q) - 0.05)))
	_decors[k] = [_semer(feuille, poses[0]), _semer(Formes.fondre(tiges), poses[1]), age]

func _semer(maille: Mesh, poses: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maille
	mm.instance_count = poses.size()
	for k in poses.size():
		mm.set_instance_transform(k, poses[k])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

func animer(dt: float, ici: Vector3, pres: bool) -> void:
	_t += dt
	_pas += dt
	if _pas > 0.05:                      # la glace qui cède s'efface en quelques secondes
		_fondre(_pas)
		_pas = 0.0
	var proche := -1
	var loin_proche := 1e9
	for k in eco.lacs.size():
		if not eco.lac_libre(k):
			continue
		if not _decors.has(k):
			_decors[k] = [null, null, 0.0]
		var e: Array = _decors[k]
		e[2] += dt
		var loin: float = Globe.distance(ici, Globe.bassins.lacs[k].centre) - Globe.bassins.lacs[k].etendue
		var vu := pres and loin < 70.0
		if vu and e[0] == null:
			_semer_lac(k, e[2])
			e = _decors[k]
		if e[0] != null:
			var pousse := smoothstep(5.0, 70.0, e[2])
			for j in 2:
				e[j].visible = vu
				e[j].multimesh.visible_instance_count = int(e[j].multimesh.instance_count * pousse)
		if vu and loin < 25.0 and loin < loin_proche and e[2] > 40.0:
			proche = k
			loin_proche = loin
	_animer_poissons(dt, proche, ici)

func _fondre(dt: float) -> void:
	var faces := {}
	for b in eco.fondus:
		_en_cours[b] = true
	eco.fondus.clear()
	for b in _en_cours.keys():
		_gel[b] = maxi(0, _gel[b] - ceili(dt * 60.0))
		faces[b >> 12] = true
		if _gel[b] == 0:
			_en_cours.erase(b)
	for f in faces:
		_gels[f].update(_image(f))

## Les poissons du lac le plus proche. Ils viennent quand la planète commence à vivre.
func _animer_poissons(dt: float, k: int, ici: Vector3) -> void:
	if k < 0 or eco.planete_vivante() < 0.03 or Globe.bassins.lacs[k].fosses.is_empty():
		_poissons.visible_instance_count = 0
		return
	_bond += dt
	if _bond > 7.0:
		_bond = -1.1
	var l: Dictionary = Globe.bassins.lacs[k]
	var trous: Array = l.fosses.duplicate()      # trois petits bancs, dans les eaux profondes les plus proches
	trous.sort_custom(func(a, b): return ici.dot(a[0]) > ici.dot(b[0]))
	_poissons.visible_instance_count = POISSONS
	for n in POISSONS:
		var trou: Array = trous[n % mini(3, trous.size())]
		var a := _nage(trou, l.niveau, n, _t)
		var b := _nage(trou, l.niveau, n, _t + 0.12)
		if n == int(_t / 8.1) % POISSONS and _bond < 0.0:      # hop, hors de l'eau
			a += a.normalized() * (sin(-_bond / 1.1 * PI) * 1.5)
			b += b.normalized() * (sin(maxf(0.0, -_bond - 0.12) / 1.1 * PI) * 1.5)
		var haut := a.normalized()
		var arriere := (a - b).normalized()
		var x := haut.cross(arriere).normalized()
		_poissons.set_instance_transform(n, Transform3D(Basis(x, arriere.cross(x), arriere).rotated(haut, sin(_t * 9.0 + n) * 0.16).scaled_local(Vector3.ONE * (0.8 + 0.5 * fposmod(n * 0.618, 1.0))), a))

func _nage(trou: Array, niveau: float, k: int, t: float) -> Vector3:
	var c: Vector3 = trou[0]
	var r: float = minf(trou[1] * 0.8, 12.0)
	var v: float = t * (0.10 + 0.05 * fposmod(k * 0.37, 1.0)) * 12.0 / (r + 4.0)
	var tg := Globe.tangente(c)
	var p: Vector3 = (tg * sin(v + k * 1.7) + c.cross(tg) * cos(v * 1.31 + k * 2.3)) * (r * (0.45 + 0.5 * fposmod(k * 0.23, 1.0)))
	var d: Vector3 = (c * Globe.RAYON + p).normalized()
	return d * (Globe.RAYON + maxf(niveau - 0.28 - 0.5 * fposmod(k * 0.71, 1.0), Globe.hauteur(d) + 0.12))
