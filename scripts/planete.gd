## Le globe à l'écran : le sol des 6 faces, l'herbe et les fleurs autour de Pousse, les rochers.
class_name Planete
extends Node3D

const MAILLES := 96                  # quadrillage 3D de chaque face…
const TUILES := 4                    # … découpé en 4 x 4 tuiles, pour ne dessiner que celles qu'on voit
const CARRE := 8                     # l'herbe est posée par carrés de 8 x 8 cases, gardés en mémoire
const BRINS := 9
const PENTE_HERBE := 0.72            # plus raide, c'est de la roche : l'herbe n'y tient pas
const COLONS_VUS := 12               # au plus par village : les autres sont chez eux
const FLEURS_PAR_CARRE := 9
const DECORS := ["fougere", "touffe", "champignon"]
const MEMOIRE := 140                 # carrés gardés au plus
const VERTS := [Color(0.27, 0.50, 0.19), Color(0.35, 0.58, 0.21), Color(0.47, 0.65, 0.26)]
const FLEURS := [Color(0.98, 0.85, 0.35), Color(0.95, 0.55, 0.62), Color(0.93, 0.93, 0.98), Color(0.66, 0.56, 0.95)]

var eco: Economie
var vue_herbe := 42.0
var reactif := false                 # Pousse arrose : le sol mouillé doit se voir aussitôt
var _tuiles: Array = []               # [direction, nœud] : morceaux de sol et groupes de rochers
var proche := 15.0                   # en deçà, les bâtiments sont dessinés en détail
var densite := 1.0                   # part des brins d'herbe affichés
var _sols: Array[ShaderMaterial] = []
var _vies: Array[ImageTexture] = []  # une par face
var _terrains: Array[ImageTexture] = []
var _gros := MultiMesh.new()         # gros rochers à casser
var _debout: Array[int] = []
var _colons := MultiMesh.new()
var _ombres_colons: MultiMesh          # une silhouette toute simple suffit pour l'ombre
var colons_vus: Array = []           # [village, numéro, direction] des colons affichés
var _champs: Array[MultiMesh] = []         # la terre, de près puis de loin
var _cultures: Array[MultiMesh] = []      # [culture * 4 + âge (3 : cagettes pleines) + 12 si loin]
var _cabanes: Array[MultiMesh] = []
var _maisons: Array[MultiMesh] = []   # [niveau de détail]
var _batiments: Array[MultiMesh] = []
var _voiles := MultiMesh.new()
var _moulins: Array[Transform3D] = []
var _attente_villages := 0.0
var sorties := {}                     # colonie → quand ses colons ont commencé à descendre la rampe
var colonies_posees := 0             # colonies dont la capsule a fini d'atterrir
var _grain: ImageTexture
var _brin: Mesh
var _fleur: Mesh
var _mats_herbe: Array[ShaderMaterial] = []
var _mats_fleur: Array[ShaderMaterial] = []
var _mats_decor: Array = []
var _carres := {}                    # numéro du carré : ses deux nœuds
var _voulus: Array = []              # carrés visibles, du plus proche au plus lointain
var _ombres_plantes: Array = []
var _ombres_murs: Array[MultiMesh] = []      # cabanes a, b, c, maison, pompe, éolienne, école, marché
var _plantes: Array = []             # [niveau de détail][espèce] : de près, à mi-distance, de loin (sans ombre)
var _forestiers := MultiMesh.new()
var _attente_plantes := 0.0
var _drones := MultiMesh.new()
var _jets := MultiMesh.new()         # le cône d'eau sous chaque drone
var _helices := MultiMesh.new()
var _equipes: Array[MultiMesh] = []  # lampes, panneaux, tours ; de près puis de loin
var _halos := MultiMesh.new()
var _brumes := MultiMesh.new()
var _tours: Array[Vector3] = []      # les tours à brume qui soufflent
var _centre := Vector3.ZERO
var _attente := 0.0
var depart := Vector3.ZERO            # où Pousse se réveille : les lacs lointains seront sculptés finement plus tard
var _triangles := {}                 # les mêmes pour tous les morceaux de même finesse
var _chantiers: Array = []           # lacs à creuser : [numéro, morceaux en cours, morceaux finis]
var lacs := Lacs.new()
var lac_creuse := Callable()         # prévenu quand une cuvette vient d'apparaître (numéro du lac)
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
	add_child(lacs)
	for niveau in 3:
		_plantes.append([])
		for nom in Nature.ESPECES:
			var gp := _groupe(Nature.maille(nom, niveau), 64, false)
			gp.mesh.surface_set_material(0, Nature.matiere(nom, niveau == 0))
			_plantes[niveau].append(gp)
	for nom in Nature.ESPECES:           # les ombres : le modèle le plus simple suffit
		_ombres_plantes.append(_ombre(Nature.maille(nom, 2), Nature.matiere(nom)))
	_forestiers = _groupe(Nature.construction("forestier", 0), 12, true)
	_faire_drones()
	for mm: MultiMesh in [_forestiers, _drones]:     # eux ne s'effacent pas près de la caméra
		mm.mesh.surface_set_material(0, Nature.batisse_proche())
	_gros = _groupe(Nature.maille("gros_rocher", 0), Economie.NB_ROCHERS, true)
	_gros.mesh.surface_set_material(0, Nature.matiere("gros_rocher"))
	_colons = _groupe(Nature.bete("colon", 1.0, true), Economie.MAX_COLONIES * COLONS_VUS, false, true)
	_ombres_colons = _ombre(Formes.fondre([[Formes.boule(0.34, 1.35, 8, 4), Color.WHITE, Vector3(0, 0.62, 0)], [Formes.boule(0.33, 0.66, 8, 4), Color.WHITE, Vector3(0, 1.5, 0)]]), null)
	for niveau in 2:                     # de près, puis de loin
		_maisons.append(_groupe(Nature.construction("maison", niveau), Economie.MAX_COLONIES * Village.CABANES_MAX, false))
		for nom in ["cabane_a", "cabane_b", "cabane_c"]:
			_cabanes.append(_groupe(Nature.construction(nom, niveau), Economie.MAX_COLONIES * Village.CABANES_MAX, false))
		for nom in ["pompe", "eolienne", "ecole", "marche"]:
			_batiments.append(_groupe(Nature.construction(nom, niveau), Economie.MAX_COLONIES, false))
	for nom in ["cabane_a", "cabane_b", "cabane_c", "maison", "pompe", "eolienne", "ecole", "marche"]:
		_ombres_murs.append(_ombre(Nature.maille(nom, 1), Nature.batisse()))
	_voiles = _groupe(Nature.construction("pales", 0), Economie.MAX_COLONIES, false)
	for niveau in 2:
		for nom in ["lampe", "panneaux", "tour_brume"]:
			_equipes.append(_groupe(Nature.construction(nom, niveau), 560 if nom == "lampe" else Economie.MAX_COLONIES, niveau == 0))
	var rond := PlaneMesh.new()
	rond.size = Vector2(7.0, 7.0)
	rond.material = Nature.halo()
	# Au-dessus de la flaque de lumière, le cône qu'on voit dans l'air.
	var cone := Formes.cylindre(0.16, 1.35, 1.75, 20)
	cone.cap_top = false
	cone.cap_bottom = false
	var lampe := ArrayMesh.new()
	lampe.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, rond.get_mesh_arrays())
	var st := SurfaceTool.new()
	st.append_from(cone, 0, Transform3D(Basis(), Vector3(0, 0.82, 0.40)))
	st.commit(lampe)
	lampe.surface_set_material(0, Nature.halo())
	lampe.surface_set_material(1, Nature.cone())
	_halos = _groupe(lampe, 560, false)
	var bouffee := Formes.boule(1.0, 1.5, 14, 8)
	var mb := ShaderMaterial.new()
	mb.shader = preload("res://shaders/brume.gdshader")
	bouffee.material = mb
	_brumes = _groupe(bouffee, 72, false, true)
	for niveau in 2:
		_champs.append(_groupe(Nature.culture("champ", niveau), Economie.MAX_COLONIES * Village.CHAMPS_MAX, niveau == 0))
		for k in 3:
			for age in 4:
				var nom := "culture_%d%d" % [k, age] if age < 3 else "recolte_%d" % k
				_cultures.append(_groupe(Nature.culture(nom, niveau), Economie.MAX_COLONIES * Village.CHAMPS_MAX, niveau == 0))

func _image(f: int) -> Image:
	var k := Globe.N * Globe.N * 2
	return Image.create_from_data(Globe.N, Globe.N, false, Image.FORMAT_RG8, eco.octets.slice(f * k, (f + 1) * k))

func _image_terrain(f: int) -> Image:
	var o := PackedByteArray()
	o.resize(8192)
	for k in 4096:
		var t := eco.terrain[f * 4096 + k]
		o[k * 2] = 255 if t in [Economie.EPAISSE, Economie.PROFONDE] else 0
		o[k * 2 + 1] = 255 if t in [Economie.GLACE, Economie.PROFONDE] else 0       # les deux à la fois : la cendre profonde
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
	var ombres := []
	for c in mini(colonies_posees, eco.villages.size()):
		var v := eco.villages[c]
		if _centre == Vector3.ZERO or v.centre.dot(_centre) < 0.908:
			continue
		var t := Globe.tangente(v.centre)
		for k in mini(v.habitants, COLONS_VUS):
			var m := v.poste_de(k)
			var o := place_colon(v, k, temps, m)
			var o2 := place_colon(v, k, temps + 0.25, m)
			var p := Globe.avancer(v.centre, t.rotated(v.centre, o.x), o.y)
			var q := Globe.avancer(v.centre, t.rotated(v.centre, o2.x), o2.y)
			if sorties.has(c):                       # ils descendent la rampe un par un
				var depuis: float = temps - sorties[c] - k * 1.1
				if depuis > 7.0 and k == mini(v.habitants, COLONS_VUS) - 1:
					sorties.erase(c)
				if depuis < 0.0:
					continue
				var seuil := Globe.avancer(v.centre, repere(v.centre, 0.6).z, 3.2)
				q = seuil.slerp(q, smoothstep(0.0, 6.0, depuis + 0.25)).normalized()
				p = seuil.slerp(p, smoothstep(0.0, 6.0, depuis)).normalized()
			var pas := Globe.distance(p, q)
			var cap := q - p if pas > 0.02 else t.rotated(p, k * 1.9 + floorf(temps / 15.0))
			cap = (cap - p * cap.dot(p)).normalized()
			var b := Basis(cap.cross(p), p, -cap)
			if k % 4 == 3 and v.a_batiment(2):       # les enfants de l'école
				b = b.scaled_local(Vector3.ONE * 0.66)
			_colons.set_instance_transform(n, Transform3D(b, Globe.point(p)))
			_colons.set_instance_custom_data(n, Color(0.0 if pas > 0.02 else 1.0, k * 0.37, 0.95 if pas > 0.02 else 0.45, fposmod((v.numero * 5 + k) * 0.618, 1.0) * 0.99 + m + 1))
			colons_vus.append([c, k, p])
			ombres.append(Transform3D(b, Globe.point(p)))
			n += 1
	_colons.visible_instance_count = n
	_remplir(_ombres_colons, ombres)
	var bouffees := 0
	for k in mini(_tours.size(), 4):         # la brume sort des quatre anneaux, s'étale et retombe
		var d := _tours[k]
		var t := Globe.tangente(d)
		for j in 18:
			var age := fposmod(temps * 0.16 + j * 0.618, 1.0)
			var vers := t.rotated(d, j * 2.4 + floorf(temps * 0.16 + j * 0.618) * 1.7)
			var p := Globe.point(d) + d * (7.3 + 1.1 * age - 5.6 * age * age) + vers * (1.6 + 7.5 * age)
			_brumes.set_instance_transform(bouffees, Transform3D(repere(d).scaled_local(Vector3.ONE * (0.5 + 2.6 * age)), p))
			_brumes.set_instance_custom_data(bouffees, Color(0.34 * (1.0 - age) * smoothstep(0.0, 0.12, age), 0, 0, 0))
			bouffees += 1
	_brumes.visible_instance_count = bouffees
	for k in _moulins.size():
		_voiles.set_instance_transform(k, _moulins[k].rotated_local(Vector3.BACK, temps * 1.1 + k))

## Où se trouve le colon k à l'instant t : (angle, distance) autour du dôme.
func place_colon(v: Village, k: int, t: float, m := v.poste_de(k)) -> Vector2:
	var u := t / 15.0 + k * 0.37 + v.numero * 0.21
	var i := floori(u)
	var a := _lieu_colon(v, k, i, m)
	var b := _lieu_colon(v, k, i + 1, m)
	return Vector2(lerp_angle(a.x, b.x, smoothstep(0.0, 0.75, fposmod(u, 1.0))), lerpf(a.y, b.y, smoothstep(0.0, 0.75, fposmod(u, 1.0))))

## Chacun va là où est son travail : aux champs, aux chantiers, à la pompe, à l'école, ou plus loin arroser.
func _lieu_colon(v: Village, k: int, i: int, m: int) -> Vector2:
	var s := i * 7 + k * 5
	var lieux: Array = v.champs if m == 0 else (v.cabanes + v.batiments if m == 1 else (v.batiments.filter(func(b): return b.k == (0 if m == 3 else 2)) if m >= 3 else []))
	if s % 3 != 0 and not lieux.is_empty():
		var p: Dictionary = lieux[(s / 3 + k) % lieux.size()]
		return Vector2(p.a + (fposmod(s * 0.618, 1.0) - 0.5) * 4.0 / p.r, p.r - ((4.0 if p.has("k") else 2.7) if m != 0 else 1.5 * sin(s)))
	return Vector2(fposmod(s * 2.39996, TAU), 5.0 + 6.0 * fposmod(s * 0.618, 1.0) + (14.0 if m == 2 and s % 3 != 0 else 0.0))

## Champs, récoltes et cabanes des villages proches.
func _montrer_villages(dt: float) -> void:
	_attente_villages += dt
	if _attente_villages < (0.05 if eco.villages_changes else 0.6):
		return
	_attente_villages = 0.0
	eco.villages_changes = false
	var nc := [0, 0]
	var np := []
	np.resize(24)
	np.fill(0)
	var nm := [0, 0, 0, 0, 0, 0]
	var ng := [0, 0]
	var ne := [0, 0, 0, 0, 0, 0]
	var nh := 0
	_tours.clear()
	var nb := [0, 0, 0, 0, 0, 0, 0, 0]
	_moulins.clear()
	var portent := [[], [], [], [], [], [], [], []]
	for v in eco.villages:
		if _centre != Vector3.ZERO and v.centre.dot(_centre) < 0.86:
			continue
		for c in v.champs:
			var d := v.lieu(c)
			var pose := Transform3D(repere(d, c.a), Globe.point(d))
			var loin := 0 if _centre != Vector3.ZERO and Globe.distance(d, _centre) < proche * 1.6 else 1
			_champs[loin].set_instance_transform(nc[loin], pose)
			nc[loin] += 1
			var part := clampf(c.age / Village.DUREE_CULTURE[c.c], 0.0, 1.0)
			var age := 0 if part < 0.30 else (1 if part < 0.72 else 2)      # pousse, jeune plant, mûr
			var debut: float = [0.0, 0.30, 0.72][age]
			var q: int = c.c * 4 + age + 12 * loin
			var taille := 0.45 + 0.55 * clampf((part - debut) / 0.26, 0.0, 1.0)
			_cultures[q].set_instance_transform(np[q], Transform3D(pose.basis.scaled_local(Vector3(1, taille, 1)), pose.origin))
			np[q] += 1
			if c.get("n", 0) > 0 and part < 0.55:      # la dernière récolte attend au bord du champ
				q = c.c * 4 + 3 + 12 * loin
				_cultures[q].set_instance_transform(np[q], pose)
				np[q] += 1
		for k in v.cabanes.size():
			var m: Dictionary = v.cabanes[k]
			var d := v.lieu(m)
			var vers := v.centre - d * v.centre.dot(d)      # la porte regarde le dôme
			var z := vers.normalized()
			var b := Basis(d.cross(z), d, z).scaled_local(Vector3(1, maxf(0.06, m.fait), 1))
			var loin := 0 if _centre != Vector3.ZERO and Globe.distance(d, _centre) < proche else 1
			if m.get("grande", false):
				_maisons[loin].set_instance_transform(ng[loin], Transform3D(b, Globe.point(d)))
				ng[loin] += 1
				portent[3].append(Transform3D(b, Globe.point(d)))
				continue
			var sorte := (k + v.numero) % 3 + 3 * loin
			portent[sorte % 3].append(Transform3D(b, Globe.point(d)))
			_cabanes[sorte].set_instance_transform(nm[sorte], Transform3D(b, Globe.point(d)))
			nm[sorte] += 1
		for m in v.equipements:
			for d: Vector3 in (v.lampes() if m.k == 0 else [v.lieu(m)]):
				var z := (v.centre - d * v.centre.dot(d)).normalized()
				var b := Basis(d.cross(z), d, z).scaled_local(Vector3(1, maxf(0.05, m.fait), 1))
				var e: int = m.k + (0 if _centre != Vector3.ZERO and Globe.distance(d, _centre) < proche else 3)
				if ne[e] >= _equipes[e].instance_count:
					continue
				_equipes[e].set_instance_transform(ne[e], Transform3D(b, Globe.point(d)))
				ne[e] += 1
				if m.k == 0 and m.fait >= 1.0:
					_halos.set_instance_transform(nh, Transform3D(b, Globe.point(d) + d * 0.28))
					nh += 1
				elif m.k == 2 and m.fait >= 1.0:
					_tours.append(d)
		for m in v.batiments:
			var d := v.lieu(m)
			var z := (v.centre - d * v.centre.dot(d)).normalized()
			var b := Basis(d.cross(z), d, z)
			var lequel: int = m.k + (0 if _centre != Vector3.ZERO and Globe.distance(d, _centre) < proche else 4)
			_batiments[lequel].set_instance_transform(nb[lequel], Transform3D(b.scaled_local(Vector3(1, maxf(0.05, m.fait), 1)), Globe.point(d)))
			nb[lequel] += 1
			portent[4 + m.k].append(Transform3D(b.scaled_local(Vector3(1, maxf(0.05, m.fait), 1)), Globe.point(d)))
			if m.k == 1 and m.fait >= 1.0:
				_moulins.append(Transform3D(b, Globe.point(d) + d * 7.6 + z * 1.15))
	for k in 2:
		_maisons[k].visible_instance_count = ng[k]
	for k in 6:
		_cabanes[k].visible_instance_count = nm[k]
	_voiles.visible_instance_count = _moulins.size()
	for k in 8:
		_remplir(_ombres_murs[k], portent[k])
	for k in 6:
		_equipes[k].visible_instance_count = ne[k]
	_halos.visible_instance_count = nh
	for k in nb.size():
		_batiments[k].visible_instance_count = nb[k]
	for k in 2:
		_champs[k].visible_instance_count = nc[k]
	for k in 24:
		_cultures[k].visible_instance_count = np[k]

func _faire_face(f: int) -> void:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/sol.gdshader")
	m.set_shader_parameter("vie", _vies[f])
	m.set_shader_parameter("grain", _grain)
	m.set_shader_parameter("detail", load(Nature.IMAGES % "sol_grain"))
	m.set_shader_parameter("relief", load(Nature.IMAGES % "sol_relief"))
	m.set_shader_parameter("terrain", _terrains[f])
	m.set_shader_parameter("cailloux", Rendu.cailloux())
	_sols.append(m)
	for ty in TUILES:
		for tx in TUILES:
			var n := MeshInstance3D.new()
			n.mesh = _faire_tuile(f, tx, ty)
			n.layers = Rendu.SOL             # le miroir de l'eau ne redessine pas le sol
			n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(n)
			_tuiles.append([Globe.direction(f, (tx + 0.5) / TUILES * 2.0 - 1.0, (ty + 0.5) / TUILES * 2.0 - 1.0), n])

## Un morceau de sol. Là où il y a une montagne, le quadrillage est deux fois plus fin, et quatre fois au bord d'un lac ;
## ses bords restent ceux du quadrillage normal, pour se coudre sans fente au morceau voisin.
func _faire_tuile(f: int, tx: int, ty: int) -> ArrayMesh:
	var t := _entamer_tuile(f, tx, ty)
	if t.mouille and depart != Vector3.ZERO and depart.dot(Globe.direction(f, (tx + 0.5) / TUILES * 2.0 - 1.0, (ty + 0.5) / TUILES * 2.0 - 1.0)) < 0.86:
		_chantiers.append([-1, [[f * TUILES * TUILES + ty * TUILES + tx, t]], []])      # les détails suivront, en jouant
		t = _entamer_tuile(f, tx, ty, true)
	while not _avancer_tuile(t):
		pass
	return _finir_tuile(t)

func _entamer_tuile(f: int, tx: int, ty: int, presse := false) -> Dictionary:
	var relief := false
	var autour := []
	var mouille := false
	var milieu := Globe.direction(f, (tx + 0.5) / TUILES * 2.0 - 1.0, (ty + 0.5) / TUILES * 2.0 - 1.0)
	for l in Globe.ouverts:
		if milieu.dot(l[0]) > 0.85:
			autour.append(l)
	var fin := 1                         # les collines se contentent du quadrillage normal
	for j in 7:
		for i in 7:
			var q := Globe.direction(f, (tx + i / 6.0) / TUILES * 2.0 - 1.0, (ty + j / 6.0) / TUILES * 2.0 - 1.0)
			relief = relief or Globe._brute(q) > 0.0
			for m in 3:
				if q.dot(Globe.MONTS[m][0]) > 0.94:      # à moins de 105 m du sommet
					fin = maxi(fin, 2)
			for l in autour:
				mouille = mouille or Globe.distance(q, l[0]) < l[1] * 1.2 + 8.0
	if mouille and not presse:
		fin = 4
	@warning_ignore("integer_division")
	return {"f": f, "x": tx, "y": ty, "c": MAILLES / TUILES * fin, "fin": fin, "relief": relief, "ligne": 0, "lacs": autour, "mouille": mouille,
		"pts": PackedVector3Array(), "normales": PackedVector3Array(), "uvs": PackedVector2Array()}

## Une ligne de plus ; true quand il n'en reste plus.
func _avancer_tuile(t: Dictionary) -> bool:
	var c: int = t.c
	var l := c + 1
	var pts: PackedVector3Array = t.pts
	var tous := Globe.ouverts            # le temps de cette ligne, seulement les lacs des environs
	Globe.ouverts = t.lacs
	if t.ligne < l:
		var uvs: PackedVector2Array = t.uvs
		for x in l:
			var uv := Vector2(t.x + float(x) / c, t.y + float(t.ligne) / c) / TUILES
			var d := Globe.direction(t.f, uv.x * 2.0 - 1.0, uv.y * 2.0 - 1.0)
			pts.append(Globe.point(d) if t.relief else d * (Globe.RAYON + Globe.ondulation(d)))
			uvs.append(uv)
	else:
		var y: int = t.ligne - l
		var normales: PackedVector3Array = t.normales
		for x in l:
			var k := y * l + x
			if x == 0 or y == 0 or x == c or y == c:      # au bord, la vraie pente : la même des deux côtés
				normales.append(Globe.normale(pts[k].normalized(), 1.8))
			else:                            # ailleurs, les voisins suffisent : trois fois moins de calculs
				var n := (pts[k + 1] - pts[k - 1]).cross(pts[k + l] - pts[k - l]).normalized()
				normales.append(n if n.dot(pts[k]) > 0.0 else -n)
	Globe.ouverts = tous
	t.ligne += 1
	return t.ligne >= l * 2

func _finir_tuile(t: Dictionary) -> ArrayMesh:
	var c: int = t.c
	var l := c + 1
	var fin: int = t.fin
	var pts: PackedVector3Array = t.pts
	var normales: PackedVector3Array = t.normales
	var idx := PackedInt32Array()
	if fin > 1:
		for k in range(0, c, fin):
			for q in [[k, 1], [c * l + k, 1], [k * l, l], [k * l + c, l]]:
				var u: int = q[0]
				var v: int = u + fin * q[1]
				for j in range(1, fin):
					pts[u + j * q[1]] = pts[u].lerp(pts[v], float(j) / fin)
					normales[u + j * q[1]] = normales[u].lerp(normales[v], float(j) / fin).normalized()
	# Godot affiche les triangles qui tournent dans le sens des aiguilles d'une montre.
	var envers := (pts[1] - pts[0]).cross(pts[l] - pts[0]).dot(pts[0]) > 0.0
	if _triangles.has([c, envers]):
		idx = _triangles[[c, envers]]
	else:
		idx.resize(c * c * 6)
		var n := 0
		for y in c:
			for x in c:
				var a := y * l + x
				var b := a + l
				idx[n] = a
				idx[n + 1] = b if envers else a + 1
				idx[n + 2] = a + 1 if envers else b
				idx[n + 3] = a + 1
				idx[n + 4] = b if envers else b + 1
				idx[n + 5] = b + 1 if envers else b
				n += 6
		_triangles[[c, envers]] = idx
	var tab := []
	tab.resize(Mesh.ARRAY_MAX)
	tab[Mesh.ARRAY_VERTEX] = pts
	tab[Mesh.ARRAY_NORMAL] = normales
	tab[Mesh.ARRAY_TEX_UV] = t.uvs
	tab[Mesh.ARRAY_INDEX] = idx
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, tab)
	maille.surface_set_material(0, _sols[t.f])
	return maille

# --- Les lacs ---------------------------------------------------------------------------------------------------------

## Creuse les cuvettes des lacs qui viennent de s'ouvrir, quelques lignes de sol par image : jamais d'à-coup.
func _creuser(vite := false) -> void:
	while not eco.lacs_neufs.is_empty():
		var entame: bool = not _chantiers.is_empty() and _chantiers[0][1] != null and _chantiers[0][1][0][1].ligne > 0
		_chantiers.insert(1 if entame else 0, [eco.lacs_neufs.pop_front(), null, []])
	if _chantiers.is_empty():
		return
	var ch: Array = _chantiers[0]
	var debut := Time.get_ticks_usec()
	if ch[1] == null:
		Globe.ouvrir_lac(ch[0])              # le temps de préparer : le jeu garde l'ancien sol jusqu'au bout
		ch[1] = []
		var c: Vector3 = Globe.LACS[ch[0]][0]
		var limite := cos(((Globe.LACS[ch[0]][1] * 1.35) + Globe.RIVE) / Globe.RAYON)
		for n in 96:
			@warning_ignore("integer_division")
			var f := n / 16
			@warning_ignore("integer_division")
			var ty := n / 4 % 4
			if _tuiles[n][0].dot(c) > 0.88 and range(49).any(func(q): return Globe.direction(f, (n % 4 + q % 7 / 6.0) / TUILES * 2.0 - 1.0, (ty + q / 7 / 6.0) / TUILES * 2.0 - 1.0).dot(c) > limite):
				ch[1].append([n, _entamer_tuile(f, n % 4, ty)])
		Globe.ouverts.pop_back()
	elif ch[0] < 0 and ch[1][0][1].ligne == 0:      # un lac s'est peut-être ouvert ici entre-temps
		var t: Dictionary = ch[1][0][1]
		ch[1][0][1] = _entamer_tuile(t.f, t.x, t.y)
	while not ch[1].is_empty() and (vite or Time.get_ticks_usec() - debut < 3500):
		if _avancer_tuile(ch[1][0][1]):
			ch[2].append([ch[1][0][0], _finir_tuile(ch[1][0][1])])
			ch[1].pop_front()
	if ch[1].is_empty():
		_chantiers.pop_front()
		if ch[0] >= 0:
			_ouvrir(ch[0], ch[2])
		else:
			_tuiles[ch[2][0][0]][1].mesh = ch[2][0][1]

func _ouvrir(k: int, mailles: Array) -> void:
	var c: Vector3 = Globe.LACS[k][0]
	var r: float = Globe.LACS[k][1]
	var limite := cos((r * 1.35 + Globe.RIVE) / Globe.RAYON)
	var groupes := []                    # cailloux et arbres morts : engloutis au milieu, reposés sur la rive
	for t in _tuiles:
		if t[1] is MultiMeshInstance3D and c.dot(t[0]) > 0.85:
			var mm: MultiMesh = t[1].multimesh
			for i in mm.instance_count:
				var q := mm.get_instance_transform(i)
				var d := q.origin.normalized()
				if d.dot(c) > limite:
					groupes.append([mm, i, q, d, Globe.hauteur(d)])
	var l := Globe.ouvrir_lac(k, false)
	for m in mailles:
		_tuiles[m[0]][1].mesh = m[1]
	for g in groupes:
		var q: Transform3D = g[2]
		if Globe.distance(g[3], c) < Globe.bord_lac(l, g[3]) * 0.97:
			q = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), g[3] * (Globe.RAYON - 20.0))
		else:
			q.origin += g[3] * (Globe.hauteur(g[3]) - float(g[4]))
		g[0].set_instance_transform(g[1], q)
	oublier_carres(c, r * 1.35 + Globe.RIVE)
	montrer_rochers()
	eco.plantes_changees = true
	eco.villages_changes = true
	lacs.ouvrir(l)
	if lac_creuse.is_valid():
		lac_creuse.call(k)

## L'herbe posée ici sera reposée : le sol ou ce qu'il porte vient de changer.
func oublier_carres(d: Vector3, rayon: float) -> void:
	for k in _carres.keys():
		if Globe.distance(Globe.centre(k + (CARRE >> 1) * (Globe.N + 1)), d) < rayon + 9.0:
			_carres[k].queue_free()
			_carres.erase(k)

func _faire_herbe() -> void:
	var s := SurfaceTool.new()
	s.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in 6:                      # une touffe : six lames fines qui s'écartent
		var a := k * 2.4
		var cote := Vector3(cos(a + 1.57), 0, sin(a + 1.57)) * 0.075
		var pied := Vector3(cos(a * 1.7), 0, sin(a * 1.7)) * (0.12 + 0.07 * k)
		var pointe := pied + Vector3(cos(a), 0, sin(a)) * (0.14 + 0.03 * k) + Vector3(0, 0.80 - 0.07 * k, 0)
		for v in [pied - cote, pointe, pied + cote]:
			s.set_normal(Vector3.UP)
			s.add_vertex(v)
	_brin = s.commit()
	var f := SurfaceTool.new()
	f.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in [Vector3(-0.02, 0, 0), Vector3(0, 0.72, 0), Vector3(0.02, 0, 0)]:
		f.set_color(Color.WHITE)
		f.set_uv(Vector2.ZERO)
		f.add_vertex(v)
	var b := Basis(Vector3.RIGHT, 0.8)      # la corolle, un peu penchée
	for q in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		f.set_color(Color.BLACK)
		f.set_uv(q)
		f.add_vertex(Vector3(0, 0.72, 0) + b * Vector3(q.x - 0.5, 0, q.y - 0.5) * 0.42)
	_fleur = f.commit()
	for f_ in _vies.size():
		_mats_herbe.append(_matiere(f_, 0.45))
		var m := ShaderMaterial.new()
		m.shader = preload("res://shaders/fleur.gdshader")
		m.set_shader_parameter("vie", _vies[f_])
		m.set_shader_parameter("image", load(Nature.IMAGES % "flowers"))
		_mats_fleur.append(m)
		_mats_decor.append(DECORS.map(func(n): return Nature.matiere(n, false, _vies[f_])))

func _matiere(face: int, seuil: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/herbe.gdshader")
	m.set_shader_parameter("vie", _vies[face])
	m.set_shader_parameter("seuil", seuil)
	m.set_shader_parameter("grain", _grain)
	return m

## Rochers et arbres morts, groupés par région : seules les régions en vue sont dessinées. Les arbres morts
## s'effacent quand la vie revient ; les pierres se couvrent de mousse.
func _faire_rochers() -> void:
	var alea := RandomNumberGenerator.new()
	alea.seed = 77
	var regions := {}
	for i in 2600:
		var t := pow(alea.randf(), 3.0) * 1.25 + 0.14
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		if Globe.distance(d, Economie.BASE) < 12.0:
			t = 0.12
		if Globe.fond(d) > 0.0:
			t = 0.001
		_ranger(regions, d, repere(d, alea.randf() * TAU).scaled_local(Vector3(t, t * alea.randf_range(0.6, 1.1), t * alea.randf_range(0.8, 1.2))), 0.08 * t)
	for m in Globe.MONTS:                # sur les montagnes, de vrais blocs, plus nombreux
		for i in int(m[1] * 1.3):
			var d := Globe.avancer(m[0], Globe.tangente(m[0]).rotated(m[0], alea.randf() * TAU), m[1] * 0.85 * sqrt(alea.randf()))
			if Globe.montagne(d) > 1.5:
				var t := alea.randf_range(0.6, 2.6) * (1.0 if m[2] > 20.0 else 0.6)
				_ranger(regions, d, repere(d, alea.randf() * TAU).scaled_local(Vector3(t, t * alea.randf_range(0.6, 1.1), t * alea.randf_range(0.8, 1.2))), 0.32 * t, 0.42)
	_semer_regions(regions, ["rocher_a", "rocher_b", "rocher_c"], "rocher", 2)
	regions = {}
	for i in 700:
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		if Globe.distance(d, Economie.BASE) > 15.0 and not Economie.au_centre(d, 3.0) and Globe.fond(d) <= 0.0:
			var t := alea.randf_range(0.45, 1.05)
			_ranger(regions, d, repere(d, alea.randf() * TAU).rotated(Globe.tangente(d), alea.randf_range(-0.12, 0.12)).scaled_local(Vector3.ONE * t), 0.1)
	_semer_regions(regions, ["mort_a", "mort_b"], "", 2)

func _ranger(regions: Dictionary, d: Vector3, b: Basis, enfonce: float, sombre := 0.0) -> void:
	var k := Globe.case_de(d)
	@warning_ignore("integer_division")
	var region := Vector3i(k / (Globe.N * Globe.N), (k % Globe.N) * TUILES / Globe.N, (k / Globe.N % Globe.N) * TUILES / Globe.N)
	if not regions.has(region):
		regions[region] = []
	@warning_ignore("integer_division")
	regions[region].append([Transform3D(b, Globe.point(d) - d * enfonce), Color(k % Globe.N, k / Globe.N % Globe.N, sombre, 0)])

func _semer_regions(regions: Dictionary, noms: Array, matiere: String, niveau: int) -> void:
	var mats := {}
	for v in regions:
		var nom: String = noms[(v.x + v.y * 2 + v.z) % noms.size()]
		var cle := "%s%d" % [matiere if matiere != "" else nom, v.x]
		if not mats.has(cle):
			mats[cle] = Nature.matiere(matiere if matiere != "" else nom, false, _vies[v.x])
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = Nature.maille(nom, niveau)
		mm.instance_count = regions[v].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, regions[v][i][0])
			mm.set_instance_color(i, Color.WHITE)
			mm.set_instance_custom_data(i, regions[v][i][1])
		var n := MultiMeshInstance3D.new()
		n.multimesh = mm
		n.material_override = mats[cle]
		add_child(n)
		_tuiles.append([Globe.direction(v.x, (v.y + 0.5) / TUILES * 2.0 - 1.0, (v.z + 0.5) / TUILES * 2.0 - 1.0), n])

## Ni cailloux ni arbres morts à cet endroit : une ruine ou le grand jardin l'occupe.
func desherber(d: Vector3, rayon: float) -> void:
	var limite := cos(rayon / Globe.RAYON)
	for t in _tuiles:
		if not t[1] is MultiMeshInstance3D or d.dot(t[0]) < 0.9:
			continue
		var mm: MultiMesh = t[1].multimesh
		for i in mm.instance_count:
			var q := mm.get_instance_transform(i)
			if q.origin.normalized().dot(d) > limite:
				mm.set_instance_transform(i, Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), d * (Globe.RAYON - 20.0)))

## Un repère debout sur le sol au point d, tourné de `angle`.
static func repere(d: Vector3, angle := 0.0) -> Basis:
	var t := Globe.tangente(d).rotated(d, angle)
	return Basis(t, d, t.cross(d))

func _groupe(maille: Mesh, nombre: int, ombre: bool, gestes := false) -> MultiMesh:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = gestes               # sans elle, les couleurs de la maille seraient lues noires
	mm.use_custom_data = gestes
	mm.mesh = maille
	mm.instance_count = nombre
	for k in (nombre if gestes else 0):
		mm.set_instance_color(k, Color.WHITE)
	mm.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	if not ombre:
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return mm

## Un groupe invisible qui ne fait que porter une ombre.
func _ombre(maille_: Mesh, matiere: Material) -> MultiMesh:
	var mm := _groupe(maille_, 64, true)
	var n: MultiMeshInstance3D = get_child(get_child_count() - 1)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	n.material_override = matiere
	return mm

func _remplir(mm: MultiMesh, poses: Array) -> void:
	if poses.size() > mm.instance_count:
		mm.instance_count = poses.size() * 2
	mm.visible_instance_count = poses.size()
	for k in poses.size():
		mm.set_instance_transform(k, poses[k])

func _faire_drones() -> void:
	_drones = _groupe(Nature.construction("drone", 0), 40, true)
	_helices = _groupe(Nature.construction("drone_helice", 0), 160, false)
	var cone := Formes.cylindre(0.12, 1.0, 1.0, 40)
	cone.cap_top = false
	cone.cap_bottom = false
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pluie.gdshader")
	cone.material = m
	_jets = _groupe(cone, 40, false)

## Les drones glissent vers leur position calculée ; ils flottent, et une gerbe d'eau s'ouvre quand ils arrosent.
func animer_drones(dt: float) -> void:
	var n := eco.drones.size()
	_drones.visible_instance_count = n
	_helices.visible_instance_count = n * 4
	var jets := 0
	var temps := Time.get_ticks_msec() / 1000.0
	for k in n:
		var v := eco.drones[k]
		if not v.has("vol"):                 # position affichée, lissée
			v.vol = v.ici
			v.cap = Globe.tangente(v.ici)
		var reste := Globe.distance(v.vol, v.ici)
		if reste > 0.05:
			var vers: Vector3 = v.ici - v.vol * v.ici.dot(v.vol)
			v.cap = vers.normalized()
			v.vol = Globe.avancer(v.vol, vers, minf(reste, maxf(16.0, reste) * dt))
		var d: Vector3 = v.vol
		var cap: Vector3 = v.cap - d * v.cap.dot(d)
		cap = cap.normalized() if cap.length_squared() > 0.01 else Globe.tangente(d)
		var pose: bool = v.etat == "attend"
		var boit: bool = v.etat == "boit" and reste < 0.5
		v.bas = move_toward(v.get("bas", 0.0), 1.0 if boit else 0.0, dt * 1.6)      # il descend boire au ras de l'eau
		var h: float = 0.5 if pose else lerpf(3.6, 1.5, smoothstep(0.0, 1.0, v.bas)) + 0.25 * sin(temps * 2.0 + k)
		var b := Basis(cap.cross(d), d, -cap)
		if reste > 0.5:
			b = b.rotated(b.x, -0.28)
		var p := Globe.pose(d)
		b = b.scaled_local(Vector3.ONE * 1.25)
		_drones.set_instance_transform(k, Transform3D(b, p + d * h))
		for j in 4:                          # les hélices, au bout des bras ; à l'arrêt quand il est posé
			var bras := Vector3(cos(PI / 4.0 + j * PI / 2.0), 0, sin(PI / 4.0 + j * PI / 2.0)) * 0.92 + Vector3(0, 0.14, 0)
			_helices.set_instance_transform(k * 4 + j, Transform3D(b.rotated(d, 0.0 if pose else temps * (23.0 if j % 2 else -23.0) + j), p + d * h + b * bras))
		if v.etat == "arrose" and reste < 0.5:
			var r := eco.rayon_drone() * 0.92
			_jets.set_instance_transform(jets, Transform3D(repere(d, temps).scaled_local(Vector3(r, h - 0.3, r)), p + d * (h - 0.3) * 0.5))
			jets += 1
		elif boit:                           # un filet d'eau remonte jusqu'à lui
			_jets.set_instance_transform(jets, Transform3D(repere(d, -temps * 3.0).scaled_local(Vector3(0.16, h - 0.2, 0.16)), p + d * (h - 0.2) * 0.5))
			jets += 1
	_jets.visible_instance_count = jets

func _animer_forestiers(dt: float) -> void:
	var n := eco.forestiers.size()
	var temps := Time.get_ticks_msec() / 1000.0
	_forestiers.visible_instance_count = n
	for k in n:
		var v := eco.forestiers[k]
		if not v.has("vol"):
			v.vol = v.ici
		var reste := Globe.distance(v.vol, v.ici)
		if reste > 0.03:
			var vers: Vector3 = v.ici - v.vol * v.ici.dot(v.vol)
			v.cap = vers.normalized()
			v.vol = Globe.avancer(v.vol, vers, minf(reste, maxf(5.5, reste) * dt))
		var d: Vector3 = v.vol
		var cap: Vector3 = v.get("cap", Globe.tangente(d))
		cap = (cap - d * cap.dot(d)).normalized()
		var b := Basis(cap.cross(d), d, -cap)
		if v.etat == "plante":               # il se penche pour creuser
			b = b.rotated(b.x, -0.16 - 0.12 * sin(temps * 5.0 + k))
		_forestiers.set_instance_transform(k, Transform3D(b, Globe.pose(d, 0.35)))

## Les plantes : replacées seulement quand l'une d'elles grandit ou vient d'être plantée.
func _montrer_plantes(dt: float) -> void:
	_attente_plantes += dt
	if not eco.plantes_changees or _attente_plantes < 0.7:
		return
	_attente_plantes = 0.0
	eco.plantes_changees = false
	var nb := [[0, 0, 0, 0, 0], [0, 0, 0, 0, 0], [0, 0, 0, 0, 0]]
	var vues: Array[Vector2i] = []       # seulement celles des environs (toutes, vu de l'espace)
	for k in eco.plantes.size():
		if _centre == Vector3.ZERO or eco.plantes[k].d.dot(_centre) > 0.90:
			var niveau := _niveau(eco.plantes[k].d)
			vues.append(Vector2i(k, niveau))
			nb[niveau][eco.plantes[k].e] += 1
	for niveau in 3:
		for e in 5:
			var g: MultiMesh = _plantes[niveau][e]
			if nb[niveau][e] > g.instance_count:
				g.instance_count = nb[niveau][e] * 2
			g.visible_instance_count = nb[niveau][e]
			nb[niveau][e] = 0
	var portent := [[], [], [], [], []]
	for q in vues:
		var k := q.x
		var p := eco.plantes[k]
		var t := 0.12 + 0.88 * smoothstep(0.0, 1.0, eco.taille_plante(p))
		t *= 0.82 + 0.36 * fposmod(k * 0.618, 1.0)
		var large := 0.92 + 0.2 * fposmod(k * 0.377, 1.0)
		var pose := Transform3D(repere(p.d, k * 1.7).scaled_local(Vector3(t * large, t, t * large)), Globe.point(p.d) - p.d * 0.05)
		_plantes[q.y][p.e].set_instance_transform(nb[q.y][p.e], pose)
		if q.y < 2 and p.e > 0:
			portent[p.e].append(pose)
		nb[q.y][p.e] += 1
	for e in 5:
		_remplir(_ombres_plantes[e], portent[e])

func _niveau(d: Vector3) -> int:
	if _centre == Vector3.ZERO:
		return 2
	var c := d.dot(_centre)
	return 0 if c > 0.99875 else (1 if c > 0.9900 else 2)      # 15 m, 42 m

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
	_creuser()
	lacs.animer(dt, ici, pres)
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
			for t in _tuiles:                # de si loin, cailloux et arbres morts ne sont que des points
				t[1].visible = not t[1] is MultiMeshInstance3D
			montrer_rochers()
			eco.plantes_changees = true
		return
	if _centre == Vector3.ZERO or Globe.distance(ici, _centre) > 4.0:
		_centre = ici
		_choisir_carres()
		for t in _tuiles:                    # au-delà de l'horizon, rien n'est visible
			t[1].visible = ici.dot(t[0]) > (0.82 if t[1] is MultiMeshInstance3D else 0.45)      # une montagne dépasse de l'horizon
		montrer_rochers()
		eco.plantes_changees = true
	for k in _voulus:
		if not _carres.has(k):
			var c := _planter(k)
			_carres[k] = c
			add_child(c)
			_eclaircir(c, Globe.distance(ici, Globe.centre(k)) - 5.0)
			break

## Le cercle au sol : la zone que Pousse arrose, ou celle d'un arroseur avant de le poser.
func cercle(d: Vector3, rayon: float, couleur: Color, force: float) -> void:
	for m in _sols:
		m.set_shader_parameter("pousse", Globe.point(d))
		m.set_shader_parameter("rayon", rayon)
		m.set_shader_parameter("couleur_cercle", couleur)
		m.set_shader_parameter("force_cercle", force)

## La fin : le vert part de `d` et gagne le globe (cosinus : 1 = juste là, -1 = partout, 2 = rien).
func onde(d: Vector3, cosinus: float) -> void:
	for m in _sols:
		m.set_shader_parameter("source", d)
		m.set_shader_parameter("onde", cosinus)

## La vraie vie remplace l'effet : toutes les faces sont relues d'un coup, sinon le globe redeviendrait gris un instant.
func onde_finie() -> void:
	for f in 6:
		eco.change[f] = false
		eco.terrain_change[f] = false
		_vies[f].update(_image(f))
		_terrains[f].update(_image_terrain(f))
	onde(Vector3.UP, 2.0)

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
		if vus.has(k):                       # l'herbe s'éclaircit au loin, là où on ne compte plus les brins
			_eclaircir(_carres[k], vus[k])
	if _carres.size() > MEMOIRE:
		for k in _carres.keys():
			if not vus.has(k):
				_carres[k].queue_free()
				_carres.erase(k)
				if _carres.size() <= MEMOIRE:
					break

func _eclaircir(carre: Node3D, loin: float) -> void:
	var part := densite * (1.0 if loin < 14.0 else (0.56 if loin < 26.0 else 0.34))
	carre.get_child(0).multimesh.visible_instance_count = int(CARRE * CARRE * BRINS * part)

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
			var mt := 0.0                    # sur une montagne, chaque brin suit la pente ; la roche raide reste nue
			var mb := 0.0
			var raide := false
			if Globe.montagne(d) > 0.0:
				mt = Globe.montee(d, t)
				mb = Globe.montee(d, b)
				raide = mt * mt + mb * mb > PENTE_HERBE * PENTE_HERBE
			@warning_ignore("integer_division")
			var u := Vector2(i % Globe.N, i / Globe.N % Globe.N)
			for q in BRINS:
				var a := fposmod(sin(float(i % 9973 * 7 + q) * 12.9898) * 43758.5453, 1.0)
				var c := fposmod(sin(float(i % 9973 * 7 + q) * 78.233) * 24634.6345, 1.0)
				var ax := t * cos(a * TAU) + b * sin(a * TAU)
				var az := ax.cross(d)
				var o := p + t * (a - 0.5) * 2.0 + b * (c - 0.5) * 2.0 + d * ((a - 0.5) * 2.0 * mt + (c - 0.5) * 2.0 * mb)
				if raide:
					o -= d * 30.0
				_ecrire(brins, q * CARRE * CARRE + n, ax * (0.8 + a * 0.6), d * (0.6 + 0.8 * c), az, o, _teintes[q % 3], u, c)
				if q == 0 and c > 0.86 and nf < FLEURS_PAR_CARRE:
					var g := 1.0 + a * 0.5
					_ecrire(fleurs, nf, ax * g, d * g, az * g, o, _teintes[0], u, a, floorf(fposmod(a * 5.0 + c * 40.0, 5.0)))
					nf += 1
			n += 1
	var carre := Node3D.new()
	carre.position = origine
	@warning_ignore("integer_division")
	var face := k / (Globe.N * Globe.N)
	var herbe := _multi(_brin, _mats_herbe[face] if face < _mats_herbe.size() else null, brins, nb)
	herbe.multimesh.visible_instance_count = int(nb * densite)
	herbe.layers = Rendu.SOL
	carre.add_child(herbe)
	if nf > 0:
		fleurs.resize(nf * 20)
		carre.add_child(_multi(_fleur, _mats_fleur[face] if face < _mats_fleur.size() else null, fleurs, nf))
	_decorer(carre, k, origine, face)
	return carre

## Fougères, grandes feuilles et champignons : quelques-uns par carré, une seule sorte à la fois.
func _decorer(carre: Node3D, k: int, origine: Vector3, face: int) -> void:
	var h := fposmod(sin(k * 0.0137) * 43758.5453, 1.0)
	if h > 0.7 or face >= _mats_decor.size():
		return
	var sorte := int(h * 1000.0) % 3
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.use_custom_data = true
	mm.mesh = Nature.maille(DECORS[sorte], 1)
	mm.instance_count = 2 + int(h * 100.0) % 3
	for n in mm.instance_count:
		var x := int(fposmod(h * 137.0 * (n + 1), 8.0))
		var y := int(fposmod(h * 311.0 * (n + 1), 8.0))
		var i := k + y * Globe.N + x
		var d := Globe.centre(i)
		if eco.rase.has(i) or Globe.montagne(d) > 0.0 and Globe.pente(d) > PENTE_HERBE:
			d = -d                           # sous un bâtiment : on ne la voit pas
		var t := 0.75 + 0.6 * fposmod(h * 71.0 * (n + 1), 1.0)
		mm.set_instance_transform(n, Transform3D(repere(d, h * 50.0 + n).scaled_local(Vector3.ONE * t), Globe.point(d) - origine))
		mm.set_instance_color(n, Color.WHITE)
		@warning_ignore("integer_division")
		mm.set_instance_custom_data(n, Color(i % Globe.N, i / Globe.N % Globe.N, 0, 0))
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.material_override = _mats_decor[face][sorte]
	n.layers = Rendu.SOL
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	carre.add_child(n)

static var _teintes := _lineaires()
static func _lineaires() -> Array:
	return (VERTS + FLEURS).map(func(c): return c.srgb_to_linear())

## Une instance = 20 nombres : la matrice par lignes (12), la couleur (4), les données du shader (4).
func _ecrire(t: PackedFloat32Array, n: int, x: Vector3, y: Vector3, z: Vector3, o: Vector3, c: Color, u: Vector2, vent: float, sorte := 0.0) -> void:
	var k := n * 20
	t[k] = x.x; t[k + 1] = y.x; t[k + 2] = z.x; t[k + 3] = o.x
	t[k + 4] = x.y; t[k + 5] = y.y; t[k + 6] = z.y; t[k + 7] = o.y
	t[k + 8] = x.z; t[k + 9] = y.z; t[k + 10] = z.z; t[k + 11] = o.z
	t[k + 12] = c.r; t[k + 13] = c.g; t[k + 14] = c.b; t[k + 15] = 1.0
	t[k + 16] = u.x; t[k + 17] = u.y; t[k + 18] = vent; t[k + 19] = sorte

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
