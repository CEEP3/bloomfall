## Le globe à l'écran : le sol des 6 faces, l'herbe et les fleurs autour de Pousse, les rochers.
class_name Planete
extends Node3D

const MAILLES := 96                  # quadrillage 3D de chaque face…
const TUILES := 4                    # … découpé en 4 x 4 tuiles, pour ne dessiner que celles qu'on voit
const CARRE := 8                     # l'herbe est posée par carrés de 8 x 8 cases, gardés en mémoire
const BRINS := 9
const COLONS_VUS := 12               # au plus par village : les autres sont chez eux
const FLEURS_PAR_CARRE := 9
const VENTS := [0.06, 0.03, 0.10, 0.07, 0.09]        # par espèce : balancement dans le vent
const SOMMETS := [0.8, 1.4, 5.0, 4.0, 7.5]
const MEMOIRE := 140                 # carrés gardés au plus
const VERTS := [Color(0.27, 0.50, 0.19), Color(0.35, 0.58, 0.21), Color(0.47, 0.65, 0.26)]
const FLEURS := [Color(0.98, 0.85, 0.35), Color(0.95, 0.55, 0.62), Color(0.93, 0.93, 0.98), Color(0.66, 0.56, 0.95)]

var eco: Economie
var vue_herbe := 42.0
var reactif := false                 # Pousse arrose : le sol mouillé doit se voir aussitôt
var _tuiles: Array = []               # [direction, nœud] : morceaux de sol et groupes de rochers
var densite := 1.0                   # part des brins d'herbe affichés
var _sols: Array[ShaderMaterial] = []
var _vies: Array[ImageTexture] = []  # une par face
var _terrains: Array[ImageTexture] = []
var _gros := MultiMesh.new()         # gros rochers à casser
var _debout: Array[int] = []
var _colons := MultiMesh.new()
var colons_vus: Array = []           # [village, numéro, direction] des colons affichés
var _champs := MultiMesh.new()
var _cultures: Array[MultiMesh] = []
var _cabanes: Array[MultiMesh] = []
var _maisons := MultiMesh.new()
var _batiments: Array[MultiMesh] = []
var _voiles := MultiMesh.new()
var _moulins: Array[Transform3D] = []
var _attente_villages := 0.0
var colonies_posees := 0             # colonies dont la capsule a fini d'atterrir
var _grain: ImageTexture
var _brin: Mesh
var _fleur: Mesh
var _mats_herbe: Array[ShaderMaterial] = []
var _mats_fleur: Array[ShaderMaterial] = []
var _carres := {}                    # numéro du carré : ses deux nœuds
var _voulus: Array = []              # carrés visibles, du plus proche au plus lointain
var _especes: Array[MultiMesh] = []  # plantes proches, détaillées
var _lointaines: Array[MultiMesh] = [] # les mêmes, simplifiées et sans ombre
var _forestiers := MultiMesh.new()
var _roules: Array[Vector3] = []
var _attente_plantes := 0.0
var _drones := MultiMesh.new()
var _jets := MultiMesh.new()         # le cône d'eau sous chaque drone
var _vols: Array[Vector3] = []       # position affichée de chaque drone (lissée)
var _caps: Array[Vector3] = []
var _centre := Vector3.ZERO
var _attente := 0.0
var _face := 0                       # dernière face relue par la carte graphique

func preparer(e: Economie) -> void:
	eco = e
	for f in 6:
		_vies.append(ImageTexture.create_from_image(_image(f)))
	var b := FastNoiseLite.new()
	b.seed = 12
	b.frequency = 0.05
	b.fractal_octaves = 3
	var g := b.get_seamless_image(256, 256)
	g.generate_mipmaps()
	_grain = ImageTexture.create_from_image(g)
	for f in 6:
		_terrains.append(ImageTexture.create_from_image(_image_terrain(f)))
		_faire_face(f)
	_faire_herbe()
	_faire_rochers()
	for espece in Economie.PLANTES.size():
		_especes.append(_groupe(Formes.plante(espece), 64, true))
		_especes[espece].mesh.surface_set_material(0, Formes.facettes(VENTS[espece], SOMMETS[espece], true))
	for espece in Economie.PLANTES.size():
		_lointaines.append(_groupe(Formes.plante_loin(espece), 64, false))
		_lointaines[espece].mesh.surface_set_material(0, Formes.facettes(0.0, SOMMETS[espece]))
	_forestiers = _groupe(Formes.forestier(), 12, true)
	_faire_drones()
	_gros = _groupe(Formes.rocher(), Economie.NB_ROCHERS, true)
	_gros.mesh.surface_set_material(0, Formes.facettes(0.0, 3.2))
	_colons = _groupe(Formes.colon(), Economie.MAX_COLONIES * COLONS_VUS, true)
	_maisons = _groupe(Formes.maison(), Economie.MAX_COLONIES * Village.CABANES_MAX, true)
	for k in Village.BATIMENTS.size():
		_batiments.append(_groupe(Formes.batiment(k), Economie.MAX_COLONIES, true))
	_voiles = _groupe(Formes.voiles(), Economie.MAX_COLONIES, false)
	_champs = _groupe(Formes.champ(), Economie.MAX_COLONIES * Village.CHAMPS_MAX, false)
	for k in 3:
		_cultures.append(_groupe(Formes.culture(k), Economie.MAX_COLONIES * 2, false))
		_cabanes.append(_groupe(Formes.cabane(k), Economie.MAX_COLONIES * Village.CABANES_MAX, true))

func _image(f: int) -> Image:
	var k := Globe.N * Globe.N * 2
	return Image.create_from_data(Globe.N, Globe.N, false, Image.FORMAT_RG8, eco.octets.slice(f * k, (f + 1) * k))

func _image_terrain(f: int) -> Image:
	var o := PackedByteArray()
	o.resize(8192)
	for k in 4096:
		var t := eco.terrain[f * 4096 + k]
		o[k * 2] = 255 if t == Economie.EPAISSE else 0
		o[k * 2 + 1] = 255 if t == Economie.GLACE else 0
	return Image.create_from_data(64, 64, false, Image.FORMAT_RG8, o)

## Les gros rochers encore debout, seulement ceux des environs.
func montrer_rochers() -> void:
	_debout.clear()
	for k in eco.rochers.size():
		if eco.casses[k] == 0 and (_centre == Vector3.ZERO or Globe.distance(eco.rochers[k], _centre) < 170.0):
			_gros.set_instance_transform(_debout.size(), _pose_rocher(k))
			_debout.append(k)
	_gros.visible_instance_count = _debout.size()

func _pose_rocher(k: int, tremble := 0.0) -> Transform3D:
	var d := eco.rochers[k]
	var t := 0.85 + 0.35 * fposmod(k * 0.618, 1.0)
	var b := repere(d, k * 1.3 + tremble * 0.05).scaled_local(Vector3(t, t * (1.0 - absf(tremble) * 0.05), t))
	return Transform3D(b, Globe.point(d) - d * 0.4)

func secouer_rocher(k: int, tremble: float) -> void:
	var n := _debout.find(k)
	if n >= 0:
		_gros.set_instance_transform(n, _pose_rocher(k, tremble))

## Les colons vont d'un lieu à l'autre de leur village (champs, cabanes, dôme), en contournant le dôme.
func _animer_colons() -> void:
	var temps := Time.get_ticks_msec() / 1000.0
	var n := 0
	colons_vus.clear()
	for c in mini(colonies_posees, eco.villages.size()):
		var v := eco.villages[c]
		if _centre == Vector3.ZERO or v.centre.dot(_centre) < 0.908:
			continue
		var t := Globe.tangente(v.centre)
		for k in mini(v.habitants, COLONS_VUS):
			var o := place_colon(v, k, temps)
			var o2 := place_colon(v, k, temps + 0.25)
			var p := Globe.avancer(v.centre, t.rotated(v.centre, o.x), o.y)
			var q := Globe.avancer(v.centre, t.rotated(v.centre, o2.x), o2.y)
			var pas := Globe.distance(p, q)
			var cap := q - p if pas > 0.02 else t.rotated(p, k * 1.9 + floorf(temps / 15.0))
			cap = (cap - p * cap.dot(p)).normalized()
			var b := Basis(cap.cross(p), p, -cap)
			var saut := absf(sin(temps * 6.0 + k)) * 0.07 if pas > 0.02 else 0.0
			if pas <= 0.02 and v.metier >= 0:       # au travail : il se penche et se relève
				b = b.rotated(b.x, -0.25 - 0.2 * sin(temps * 3.5 + k))
			if k % 4 == 3 and v.a_batiment(2):       # les enfants de l'école
				b = b.scaled_local(Vector3.ONE * 0.66)
			_colons.set_instance_transform(n, Transform3D(b, Globe.point(p) + p * saut))
			colons_vus.append([c, k, p])
			n += 1
	_colons.visible_instance_count = n
	for k in _moulins.size():
		_voiles.set_instance_transform(k, _moulins[k].rotated_local(Vector3.BACK, temps * 0.7 + k))

## Où se trouve le colon k à l'instant t : (angle, distance) autour du dôme.
func place_colon(v: Village, k: int, t: float) -> Vector2:
	var u := t / 15.0 + k * 0.37 + v.numero * 0.21
	var i := floori(u)
	var a := _lieu_colon(v, k, i)
	var b := _lieu_colon(v, k, i + 1)
	return Vector2(lerp_angle(a.x, b.x, smoothstep(0.0, 0.75, fposmod(u, 1.0))), lerpf(a.y, b.y, smoothstep(0.0, 0.75, fposmod(u, 1.0))))

func _lieu_colon(v: Village, k: int, i: int) -> Vector2:
	var s := i * 7 + k * 5
	var lieux: Array = v.champs if v.metier == 0 else (v.cabanes + v.batiments if v.metier == 1 else [])
	if s % 3 != 0 and not lieux.is_empty():
		var p: Dictionary = lieux[(s / 3 + k) % lieux.size()]
		return Vector2(p.a + (fposmod(s * 0.618, 1.0) - 0.5) * 4.0 / p.r, p.r - ((4.0 if p.has("k") else 2.7) if v.metier == 1 else 1.5 * sin(s)))
	return Vector2(fposmod(s * 2.39996, TAU), 5.0 + 6.0 * fposmod(s * 0.618, 1.0) + (14.0 if v.metier == 2 and s % 3 != 0 else 0.0))

## Champs, récoltes et cabanes des villages proches.
func _montrer_villages(dt: float) -> void:
	_attente_villages += dt
	if _attente_villages < (0.05 if eco.villages_changes else 0.6):
		return
	_attente_villages = 0.0
	eco.villages_changes = false
	var nc := 0
	var np := [0, 0, 0]
	var nm := [0, 0, 0]
	var ng := 0
	var nb := [0, 0, 0, 0]
	_moulins.clear()
	for v in eco.villages:
		if _centre != Vector3.ZERO and v.centre.dot(_centre) < 0.86:
			continue
		for c in v.champs:
			var d := v.lieu(c)
			var pose := Transform3D(repere(d, c.a), Globe.point(d))
			_champs.set_instance_transform(nc, pose)
			nc += 1
			var part := clampf(c.age / Village.DUREE_CULTURE[c.c], 0.0, 1.0)
			_cultures[c.c].set_instance_transform(np[c.c], Transform3D(pose.basis.scaled_local(Vector3(1, 0.08 + 0.92 * part, 1)), pose.origin + d * 0.08))
			np[c.c] += 1
		for k in v.cabanes.size():
			var m: Dictionary = v.cabanes[k]
			var d := v.lieu(m)
			var vers := v.centre - d * v.centre.dot(d)      # la porte regarde le dôme
			var z := vers.normalized()
			var b := Basis(d.cross(z), d, z).scaled_local(Vector3(1, maxf(0.06, m.fait), 1))
			if m.get("grande", false):
				_maisons.set_instance_transform(ng, Transform3D(b, Globe.point(d)))
				ng += 1
				continue
			var sorte := (k + v.numero) % 3
			_cabanes[sorte].set_instance_transform(nm[sorte], Transform3D(b, Globe.point(d)))
			nm[sorte] += 1
		for m in v.batiments:
			var d := v.lieu(m)
			var z := (v.centre - d * v.centre.dot(d)).normalized()
			var b := Basis(d.cross(z), d, z)
			_batiments[m.k].set_instance_transform(nb[m.k], Transform3D(b.scaled_local(Vector3(1, maxf(0.05, m.fait), 1)), Globe.point(d)))
			nb[m.k] += 1
			if m.k == 1 and m.fait >= 1.0:
				_moulins.append(Transform3D(b, Globe.point(d) + d * 5.3 + z * 2.25))
	_maisons.visible_instance_count = ng
	_voiles.visible_instance_count = _moulins.size()
	for k in nb.size():
		_batiments[k].visible_instance_count = nb[k]
	_champs.visible_instance_count = nc
	for k in 3:
		_cultures[k].visible_instance_count = np[k]
		_cabanes[k].visible_instance_count = nm[k]

func _faire_face(f: int) -> void:
	var pts := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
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
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sol.gdshader")
	m.set_shader_parameter("vie", _vies[f])
	m.set_shader_parameter("grain", _grain)
	m.set_shader_parameter("terrain", _terrains[f])
	_sols.append(m)
	@warning_ignore("integer_division")
	var c := MAILLES / TUILES
	for ty in TUILES:
		for tx in TUILES:
			var tp := PackedVector3Array()
			var tn := PackedVector3Array()
			var tu := PackedVector2Array()
			var idx := PackedInt32Array()
			for y in c + 1:
				for x in c + 1:
					var k := (ty * c + y) * l + tx * c + x
					tp.append(pts[k])
					tn.append(normales[k])
					tu.append(uvs[k])
					if x < c and y < c:
						var a := y * (c + 1) + x
						var b := a + c + 1
						idx.append_array([a, b, a + 1, a + 1, b, b + 1] if envers else [a, a + 1, b, a + 1, b + 1, b])
			var t := []
			t.resize(Mesh.ARRAY_MAX)
			t[Mesh.ARRAY_VERTEX] = tp
			t[Mesh.ARRAY_NORMAL] = tn
			t[Mesh.ARRAY_TEX_UV] = tu
			t[Mesh.ARRAY_INDEX] = idx
			var maille := ArrayMesh.new()
			maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
			maille.surface_set_material(0, m)
			var n := MeshInstance3D.new()
			n.mesh = maille
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			_tuiles.append([Globe.direction(f, (tx + 0.5) / TUILES * 2.0 - 1.0, (ty + 0.5) / TUILES * 2.0 - 1.0), n])

func _faire_herbe() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 4:                      # une touffe : quatre lames fines qui s'écartent
		var a := k * 1.7
		var cote := Vector3(cos(a + 1.57), 0, sin(a + 1.57)) * 0.055
		var pied := Vector3(cos(a), 0, sin(a)) * 0.10
		var pointe := Vector3(cos(a), 0, sin(a)) * (0.24 + 0.05 * k) + Vector3(0, 0.80 - 0.11 * k, 0)
		for v in [pied - cote, pointe, pied + cote]:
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
	for f_ in _vies.size():
		_mats_herbe.append(_matiere(f_, 0.45))
		_mats_fleur.append(_matiere(f_, 0.97))

func _matiere(face: int, seuil: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/herbe.gdshader")
	m.set_shader_parameter("vie", _vies[face])
	m.set_shader_parameter("seuil", seuil)
	return m

## Les rochers sont groupés par région : seules les régions en vue sont dessinées.
func _faire_rochers() -> void:
	var r := Formes.fondre([[Formes.boule(1.0, 1.5, 6, 2), Color(0.40, 0.38, 0.39), Vector3.ZERO, Vector3.ZERO, 0.18]])
	r.surface_set_material(0, Formes.facettes(0.0, 0.7))
	var regions := {}
	var alea := RandomNumberGenerator.new()
	alea.seed = 77
	for i in 2600:
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		var t := pow(alea.randf(), 3.0) * 2.2 + 0.25
		if Globe.distance(d, Economie.BASE) < 12.0:
			t = 0.2
		var b := repere(d, alea.randf() * TAU).scaled_local(Vector3(t, t * alea.randf_range(0.6, 1.2), t * alea.randf_range(0.7, 1.1)))
		var k := Globe.case_de(d)
		@warning_ignore("integer_division")
		var region := Vector3i(k / (Globe.N * Globe.N), (k % Globe.N) * TUILES / Globe.N, (k / Globe.N % Globe.N) * TUILES / Globe.N)
		if not regions.has(region):
			regions[region] = []
		regions[region].append(Transform3D(b, Globe.point(d)))
	for v in regions:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = r
		mm.instance_count = regions[v].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, regions[v][i])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		add_child(n)
		_tuiles.append([Globe.direction(v.x, (v.y + 0.5) / TUILES * 2.0 - 1.0, (v.z + 0.5) / TUILES * 2.0 - 1.0), n])

## Un repère debout sur le sol au point d, tourné de `angle`.
static func repere(d: Vector3, angle := 0.0) -> Basis:
	var t := Globe.tangente(d).rotated(d, angle)
	return Basis(t, d, t.cross(d))

func _groupe(maille: Mesh, nombre: int, ombre: bool) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maille
	mm.instance_count = nombre
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	if not ombre:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return mm

func _faire_drones() -> void:
	_drones = _groupe(Formes.drone(), 40, true)
	var cone := Formes.cylindre(0.12, 1.0, 1.0, 14)
	cone.cap_top = false
	cone.cap_bottom = false
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.6, 0.85, 1.0, 0.28)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	cone.material = m
	_jets = _groupe(cone, 40, false)

## Les drones glissent vers leur position calculée ; ils flottent, et une gerbe d'eau s'ouvre quand ils arrosent.
func animer_drones(dt: float) -> void:
	var n := eco.drones.size()
	while _vols.size() < n:
		_vols.append(eco.drones[_vols.size()].ici)
		_caps.append(Vector3.ZERO)
	_drones.visible_instance_count = n
	var jets := 0
	var temps := Time.get_ticks_msec() / 1000.0
	for k in n:
		var v := eco.drones[k]
		var reste := Globe.distance(_vols[k], v.ici)
		if reste > 0.05:
			var vers: Vector3 = v.ici - _vols[k] * _vols[k].dot(v.ici)
			_caps[k] = vers.normalized()
			_vols[k] = Globe.avancer(_vols[k], vers, minf(reste, maxf(16.0, reste) * dt))
		var d := _vols[k]
		var cap := _caps[k] - d * _caps[k].dot(d)
		cap = cap.normalized() if cap.length_squared() > 0.01 else Globe.tangente(d)
		var pose: bool = v.etat == "attend"
		var h := 0.5 if pose else 3.6 + 0.25 * sin(temps * 2.0 + k)
		var b := Basis(cap.cross(d), d, -cap)
		if reste > 0.5:
			b = b.rotated(b.x, -0.28)
		var p := Globe.point(d)
		_drones.set_instance_transform(k, Transform3D(b.scaled_local(Vector3.ONE * 1.25), p + d * h))
		if v.etat == "arrose" and reste < 0.5:
			var r := eco.rayon_drone() * 0.92
			_jets.set_instance_transform(jets, Transform3D(repere(d, temps).scaled_local(Vector3(r, h - 0.3, r)), p + d * (h - 0.3) * 0.5))
			jets += 1
	_jets.visible_instance_count = jets

func _animer_forestiers(dt: float) -> void:
	var n := eco.forestiers.size()
	var temps := Time.get_ticks_msec() / 1000.0
	while _roules.size() < n:
		_roules.append(eco.forestiers[_roules.size()].ici)
	_forestiers.visible_instance_count = n
	for k in n:
		var v := eco.forestiers[k]
		var reste := Globe.distance(_roules[k], v.ici)
		if reste > 0.03:
			var vers: Vector3 = v.ici - _roules[k] * _roules[k].dot(v.ici)
			v.cap = vers.normalized()
			_roules[k] = Globe.avancer(_roules[k], vers, minf(reste, maxf(5.5, reste) * dt))
		var d := _roules[k]
		var cap: Vector3 = v.get("cap", Globe.tangente(d))
		cap = (cap - d * cap.dot(d)).normalized()
		var b := Basis(cap.cross(d), d, -cap)
		if v.etat == "plante":               # il se penche pour creuser
			b = b.rotated(b.x, -0.16 - 0.12 * sin(temps * 5.0 + k))
		_forestiers.set_instance_transform(k, Transform3D(b, Globe.point(d)))

## Les plantes : replacées seulement quand l'une d'elles grandit ou vient d'être plantée.
func _montrer_plantes(dt: float) -> void:
	_attente_plantes += dt
	if not eco.plantes_changees or _attente_plantes < 0.7:
		return
	_attente_plantes = 0.0
	eco.plantes_changees = false
	var nb := [0, 0, 0, 0, 0]
	var nl := [0, 0, 0, 0, 0]
	var vues: Array[int] = []            # seulement celles des environs (toutes, vu de l'espace)
	for k in eco.plantes.size():
		if _centre == Vector3.ZERO or eco.plantes[k].d.dot(_centre) > 0.90:
			vues.append(k)
			if _pres(k):
				nb[eco.plantes[k].e] += 1
			else:
				nl[eco.plantes[k].e] += 1
	for e in nb.size():
		if nb[e] > _especes[e].instance_count:
			_especes[e].instance_count = nb[e] * 2
		_especes[e].visible_instance_count = nb[e]
		if nl[e] > _lointaines[e].instance_count:
			_lointaines[e].instance_count = nl[e] * 2
		_lointaines[e].visible_instance_count = nl[e]
	nb.fill(0)
	nl.fill(0)
	for k in vues:
		var p := eco.plantes[k]
		var t := 0.12 + 0.88 * smoothstep(0.0, 1.0, eco.taille_plante(p))
		t *= 0.85 + 0.3 * fposmod(k * 0.618, 1.0)
		var pose := Transform3D(repere(p.d, k * 1.7).scaled_local(Vector3.ONE * t), Globe.point(p.d) - p.d * 0.05)
		if _pres(k):
			_especes[p.e].set_instance_transform(nb[p.e], pose)
			nb[p.e] += 1
		else:
			_lointaines[p.e].set_instance_transform(nl[p.e], pose)
			nl[p.e] += 1

func _pres(k: int) -> bool:
	return _centre != Vector3.ZERO and eco.plantes[k].d.dot(_centre) > 0.9918   # à moins de 38 m

## Appelé à chaque image : au plus un carré d'herbe préparé à la fois, pour ne jamais bloquer le jeu.
func actualiser(ici: Vector3, pres: bool, dt: float) -> void:
	_montrer_plantes(dt)
	animer_drones(dt)
	_animer_forestiers(dt)
	_animer_colons()
	_montrer_villages(dt)
	for f in 6:
		if eco.terrain_change[f]:
			eco.terrain_change[f] = false
			_terrains[f].update(_image_terrain(f))
	_attente += dt
	if _attente > (0.12 if reactif else 0.4):
		_attente = 0.0
		for n in 6:                          # une face à la fois, chacune à son tour
			_face = (_face + 1) % 6
			if eco.change[_face]:
				eco.change[_face] = false
				_vies[_face].update(_image(_face))
				break
	if not pres:
		if _centre != Vector3.ZERO:
			_centre = Vector3.ZERO
			for c in _carres.values():
				c.visible = false
			for t in _tuiles:
				t[1].visible = true
			montrer_rochers()
			eco.plantes_changees = true
		return
	if _centre == Vector3.ZERO or Globe.distance(ici, _centre) > 4.0:
		_centre = ici
		_choisir_carres()
		for t in _tuiles:                    # au-delà de l'horizon, rien n'est visible
			t[1].visible = ici.dot(t[0]) > (0.82 if t[1] is MultiMeshInstance3D else 0.62)
		montrer_rochers()
		eco.plantes_changees = true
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
			var u := Vector2(i % Globe.N, i / Globe.N % Globe.N)
			for q in BRINS:
				var a := fposmod(sin(float(i % 9973 * 7 + q) * 12.9898) * 43758.5453, 1.0)
				var c := fposmod(sin(float(i % 9973 * 7 + q) * 78.233) * 24634.6345, 1.0)
				var ax := t * cos(a * TAU) + b * sin(a * TAU)
				var az := ax.cross(d)
				var o := p + t * (a - 0.5) * 2.0 + b * (c - 0.5) * 2.0
				_ecrire(brins, q * CARRE * CARRE + n, ax * (0.8 + a * 0.6), d * (0.6 + 0.8 * c), az, o, _teintes[q % 3], u, c)
				if q == 0 and c > 0.86 and nf < FLEURS_PAR_CARRE:
					var g := 1.0 + a * 0.5
					_ecrire(fleurs, nf, ax * g, d * g, az * g, o, _teintes[3 + int(a * 3.99)], u, c)
					nf += 1
			n += 1
	var carre := Node3D.new()
	carre.position = origine
	@warning_ignore("integer_division")
	var face := k / (Globe.N * Globe.N)
	var herbe := _multi(_brin, _mats_herbe[face] if face < _mats_herbe.size() else null, brins, nb)
	herbe.multimesh.visible_instance_count = int(nb * densite)
	carre.add_child(herbe)
	if nf > 0:
		fleurs.resize(nf * 20)
		carre.add_child(_multi(_fleur, _mats_fleur[face] if face < _mats_fleur.size() else null, fleurs, nf))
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

## Change la quantité d'herbe : distance et part des brins.
func regler_herbe(vue: float, part: float) -> void:
	vue_herbe = vue
	densite = part
	for c in _carres.values():
		c.get_child(0).multimesh.visible_instance_count = int(CARRE * CARRE * BRINS * part)
	if _centre != Vector3.ZERO:
		_choisir_carres()

## Pour tests/perf.gd : le coût d'un carré d'herbe.
func mesurer_herbe() -> void:
	_faire_herbe()
	var u := Time.get_ticks_usec()
	for k in 10:
		_planter(k * CARRE).free()
	print("planter un carré d'herbe (une seule fois par carré) : %.2f ms" % ((Time.get_ticks_usec() - u) / 10000.0))
