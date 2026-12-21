## Ce que l'histoire montre dans le monde : les vestiges qui sortent de la cendre, le grand jardin, l'Arbre-Monde.
class_name Anciens
extends Node3D

const ENFOUI := [4.6, 4.3, 5.2, 4.7, 5.9] # mètres de cendre sur chaque vestige au départ
const SOLIDE := [5.6, 5.8, 6.0, 6.0, 7.0]
const PIED_ARBRE := 1.75
const NB_FOULE := 46

var eco: Economie
var hauts := [0.0, 0.0, 0.0, 0.0, 0.0]   # 0 = enfoui, 1 = tout à fait sorti
var arbre: Arbre
var pousse_arbre := -1.0                 # pendant la fin : la taille de l'arbre (0..1) ; sinon adulte
var geant := 1.0                         # vu de l'espace, on le dessine un peu plus grand que nature
var joie := 0.0                          # la foule saute
var fete := false                        # pendant la fin, tout le monde est là
var bruit := Callable()                  # appelé quand un vestige se dégage : (numéro)
var _vestiges: Array[Node3D] = []
var _voulus := [0.0, 0.0, 0.0, 0.0, 0.0]
var _ancien := MeshInstance3D.new()
var _jardin := Node3D.new()
var _etapes: Array[MeshInstance3D] = []  # piquets, terrasses, canaux, arches
var _foule := MultiMesh.new()
var _lueurs := MultiMesh.new()
var _rayons := MultiMeshInstance3D.new()
var _attente := 1.0
var _temps := 0.0
var _parle := -1
var planete: Planete

func preparer(e: Economie, p: Planete) -> void:
	eco = e
	planete = p
	for v in eco.histoire.vestiges:
		planete.desherber(v, 17.0)
	for k in Histoire.NOMS.size():
		var n := Node3D.new()
		var m := MeshInstance3D.new()
		m.mesh = Nature.construction("vestige_" + "abcde"[k], 0)
		n.add_child(m)
		add_child(n)
		n.transform = face_a(eco.histoire.vestiges[k], Economie.BASE)
		_vestiges.append(m)
		_voulus[k] = _hauteur(k)
		hauts[k] = _voulus[k]
	_ancien.mesh = Nature.maille("ancien", 0)
	var h := ShaderMaterial.new()
	h.shader = preload("res://shaders/ancien.gdshader")
	_ancien.material_override = h
	_ancien.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ancien.visible = false
	add_child(_ancien)
	for nom in ["jardin_piquets", "jardin_a", "jardin_b", "jardin_c"]:
		var m := MeshInstance3D.new()
		m.mesh = Nature.construction(nom, 0)
		_jardin.add_child(m)
		_etapes.append(m)
	add_child(_jardin)
	_foule.transform_format = MultiMesh.TRANSFORM_3D
	_foule.use_colors = true
	_foule.use_custom_data = true
	_foule.mesh = Nature.bete("colon", 1.0, true)
	_foule.instance_count = NB_FOULE
	for k in NB_FOULE:
		_foule.set_instance_color(k, Color.WHITE)
	var f := MultiMeshInstance3D.new()
	f.multimesh = _foule
	f.custom_aabb = AABB(Vector3(-20, -3, -20), Vector3(40, 10, 40))
	_jardin.add_child(f)
	_lueurs.transform_format = MultiMesh.TRANSFORM_3D
	_lueurs.mesh = Formes.cylindre(0.10, 0.9, 34.0, 10)
	_lueurs.instance_count = 6
	_rayons.multimesh = _lueurs
	var l := StandardMaterial3D.new()
	l.albedo_color = Color(0.4, 1.0, 0.92, 0.22)
	l.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	l.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	l.cull_mode = BaseMaterial3D.CULL_DISABLED
	_rayons.material_override = l
	_rayons.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_rayons.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(_rayons)
	placer_jardin()

## Posé en d, la façade (+z) tournée vers `but`.
static func face_a(d: Vector3, but: Vector3) -> Transform3D:
	var z := but - d * but.dot(d)
	z = z.normalized() if z.length() > 0.001 else Globe.tangente(d)
	return Transform3D(Basis(d.cross(z), d, z), Globe.point(d))

func placer_jardin() -> void:
	_jardin.visible = eco.histoire.jardin != Vector3.ZERO
	if not _jardin.visible:
		return
	planete.desherber(eco.histoire.jardin, 24.0)
	_jardin.transform = face_a(eco.histoire.jardin, Economie.BASE)
	if eco.histoire.fini and arbre == null:
		_planter_arbre()

func _planter_arbre() -> void:
	arbre = Arbre.new()
	arbre.position.y = PIED_ARBRE
	_jardin.add_child(arbre)
	arbre.grandir(1.0)

## Un point du jardin (à plat, en mètres depuis son centre) dans le monde.
func au_jardin(p: Vector3) -> Vector3:
	return _jardin.transform * p

func au_vestige(k: int, p: Vector3) -> Vector3:
	return _vestiges[k].get_parent().transform * p

func _hauteur(k: int) -> float:
	return smoothstep(0.08, Histoire.PART_VERTE, eco.histoire.verdure(k))

## L'ancien apparaît devant son vestige (-1 : il disparaît).
func apparaitre(k: int) -> void:
	_parle = k
	_ancien.visible = k >= 0
	if k >= 0:
		var n: Node3D = _vestiges[k].get_parent()
		_ancien.transform = n.transform * Transform3D(Basis(Vector3.UP, -0.25).scaled(Vector3.ONE * 1.12), [Vector3(2.6, 0.4, 3.0), Vector3(3.3, 0.02, 4.7), Vector3(3.2, 0.02, 4.6), Vector3(2.4, 0.4, 2.2), Vector3(4.0, 0.4, 3.2)][k])

## Pousse contourne ce qui est sorti de terre. Renvoie [centre, rayon] à ne pas traverser, ou [].
func obstacle(d: Vector3) -> Array:
	for k in _vestiges.size():
		if hauts[k] > 0.5 and d.dot(eco.histoire.vestiges[k]) > 0.999 and Globe.distance(d, eco.histoire.vestiges[k]) < SOLIDE[k]:
			return [eco.histoire.vestiges[k], SOLIDE[k]]
	if eco.histoire.jardin != Vector3.ZERO and eco.histoire.phase > 0 and Globe.distance(d, eco.histoire.jardin) < 13.9:
		return [eco.histoire.jardin, 13.9]
	return []

func animer(ici: Vector3, zoom: float, dt: float) -> void:
	_temps += dt
	_attente -= dt
	var h := eco.histoire
	var loin := zoom > 160.0
	if _attente < 0.0:
		_attente = 0.5
		for k in _vestiges.size():
			if hauts[k] < 1.0 and Globe.distance(ici, h.vestiges[k]) < 70.0:
				var neuf := _hauteur(k)
				if neuf >= 1.0 and _voulus[k] < 1.0 and bruit.is_valid():
					bruit.call(k)
				_voulus[k] = maxf(_voulus[k], neuf)
		_eclairer()
	for k in _vestiges.size():
		var n: Node3D = _vestiges[k].get_parent()
		n.visible = loin or ici.dot(h.vestiges[k]) > 0.62
		hauts[k] = move_toward(hauts[k], _voulus[k], dt * 0.16)
		var bouge: bool = absf(hauts[k] - _voulus[k]) > 0.001
		_vestiges[k].position = Vector3(0.03 * sin(_temps * 47.0) if bouge else 0.0, -ENFOUI[k] * (1.0 - hauts[k]) + 0.05, 0)
	_rayons.visible = not loin
	if _parle >= 0:
		_ancien.position += _ancien.basis.y.normalized() * sin(_temps * 1.7) * 0.0018
	if h.jardin == Vector3.ZERO:
		return
	_jardin.visible = loin or ici.dot(h.jardin) > 0.55
	if not _jardin.visible:
		return
	var part := h.chantier / Histoire.DUREE if h.chantier >= 0.0 else 0.0
	_etapes[0].visible = h.phase == 0
	for k in 3:
		var m := _etapes[k + 1]
		var pousse := 1.0 if h.phase > k else (part if h.phase == k and h.chantier >= 0.0 else 0.0)
		m.visible = pousse > 0.0
		m.position.y = -(1.0 - pousse) * [2.3, 1.6, 5.6][k]
	if arbre:
		arbre.scale = Vector3.ONE * geant
		arbre.grandir(pousse_arbre if pousse_arbre >= 0.0 else 1.0)
		if loin or fete:
			arbre.semer(_temps, clampf((arbre._part - 0.93) * 20.0, 0.0, 1.0), 3.4 if loin else 1.0)
	_animer_foule(loin)

## Les lueurs turquoise : les vestiges encore muets, puis le jardin qui attend.
func _eclairer() -> void:
	var h := eco.histoire
	var n := 0
	if h.signal_recu:
		for k in _vestiges.size():
			if not h.trouve(k) and (k != Histoire.GARDIEN or h.trouves.size() >= Histoire.GARDIEN):
				_lueurs.set_instance_transform(n, Transform3D(Planete.repere(h.vestiges[k]), Globe.point(h.vestiges[k]) + h.vestiges[k] * 17.0))
				n += 1
	if h.jardin != Vector3.ZERO and h.phase == 0 and h.chantier < 0.0:
		_lueurs.set_instance_transform(n, Transform3D(Planete.repere(h.jardin), Globe.point(h.jardin) + h.jardin * 17.0))
		n += 1
	_lueurs.visible_instance_count = n

## Pendant les travaux, dix colons s'affairent autour ; le jour de la fin, tous les villages sont là.
func _animer_foule(loin: bool) -> void:
	var h := eco.histoire
	var n := 0 if loin else (NB_FOULE if fete else (10 if h.chantier >= 0.0 else 0))
	for k in n:
		var g := k * TAU / 23.0 + 0.11 + (0.13 if k >= 23 else 0.0)
		var r := 9.45 if k < 23 else 11.75
		var y := 0.37
		var vers := 0.0
		if not fete:
			g = k * 0.63 + _temps * 0.075 * (1.0 if k % 2 else -1.0)
			r = 14.6 + 1.3 * fposmod(k * 0.618, 1.0)
			y = -0.35
			vers = PI / 2.0 * (1.0 if k % 2 else -1.0)
		else:
			y += joie * 0.34 * absf(sin(_temps * 4.6 + k * 1.9))
		var p := Vector3(cos(g) * r, y, sin(g) * r)
		_foule.set_instance_transform(k, Transform3D(Basis(Vector3.UP, PI / 2.0 - g + vers), p))
		_foule.set_instance_custom_data(k, Color(1.0 if fete else 0.0, k * 0.37, 0.45 if fete else 0.95, fposmod(k * 0.618, 1.0) * 0.99 + k % 4))
	_foule.visible_instance_count = n
