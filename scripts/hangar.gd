## L'intérieur du garage : une grande rotonde avec une place par véhicule. Ceux que l'on possède y sont garés, le suivant
## est projeté en lumière, les autres attendent sous une bâche.
class_name Hangar
extends Interieur

const R := 15.0
const PLACE := 10.9                      # du milieu à la place
var _places: Array[Node3D] = []
var _vu := []                            # ce que chaque place montre : 0 bâche, 1 lumière, 2 vrai véhicule
var _holo := ShaderMaterial.new()

func rayon() -> float: return R

func preparer(_planete: Planete) -> void:
	position = Vector3(600, -2600, 0)
	allure = 7.0
	pres = 3.0
	centre = 0.0
	ecart = 1.7
	gros_titre = 0.0095
	petit_titre = 0.0062
	meubles = {"porte": ["Sortir", 90.0, 0.4, 2.4]}
	solides = {}
	for k in 10:
		meubles[str(k)] = ["", 270.0 + (k - 4.5) * 20.0, R - PLACE, 4.1 if k < 9 else 2.6]
		solides[str(k)] = 2.5
	_ambiance()
	_soleil.directional_shadow_max_distance = 46.0
	for x in [-7.0, 7.0]:
		var l := OmniLight3D.new()
		l.position = Vector3(x, 4.5, -5.0)
		l.light_color = Color(1.0, 0.76, 0.45)
		l.omni_range = 11.0
		l.light_cull_mask = COUCHE
		add_child(l)
		_lampes.append(l)
	_holo.shader = preload("res://shaders/holo.gdshader")
	for k in 10:
		var n := Node3D.new()
		add_child(n)
		n.position = _place(str(k))
		n.rotation.y = deg_to_rad(90.0 - meubles[str(k)][1])     # l'avant regarde le milieu
		_places.append(n)
		_vu.append(-1)

func devant(id: String) -> Vector3:
	return Vector3(0, 0, R - 0.7) if id == "porte" else _place(id).normalized() * (PLACE - 4.0)

func meubler(n: int) -> void:
	if n == niveau:
		return
	niveau = n
	for m in _meubles:
		m.queue_free()
	_meubles.clear()
	_poser("hangar%d" % n, 270, 0)
	for id in meubles:
		etiquettes[id].position = _place(id) + Vector3(0, meubles[id][3], 0)
	_soleil.light_energy = [0.45, 0.62, 0.75][n - 1]
	env.ambient_light_energy = [0.42, 0.50, 0.56][n - 1]
	for l in _lampes:
		l.light_energy = [1.4, 1.8, 2.2][n - 1]
	_couche(self)

## Met sur chaque place ce que l'on possède ; textes : le nom affiché au-dessus.
func garer(achetes: int, textes: Array) -> void:
	for k in 10:
		etiquettes[str(k)].text = textes[k]
		var etat := 2 if k < achetes else (1 if k == achetes else 0)
		if _vu[k] == etat:
			continue
		_vu[k] = etat
		for e in _places[k].get_children():
			e.queue_free()
		var v := Vehicule.new()
		_places[k].add_child(v)
		v.choisir(k)
		if k == 9:
			v.position.y = -3.4              # la nacelle à hauteur d'échelle, le ballon au-dessus des autres
		if etat == 1:
			_teindre(v, _holo)
		elif etat == 0:
			v.queue_free()
			_bacher(_places[k])
		_couche(_places[k])

func _teindre(n: Node, m: Material) -> void:
	if n is MeshInstance3D:
		n.material_override = m
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for e in n.get_children():
		_teindre(e, m)

## Une caisse du Semeur encore fermée : on ne sait pas ce qu'elle contient.
func _bacher(n: Node3D) -> void:
	var c := MeshInstance3D.new()
	c.mesh = Nature.maille("int_caisson", 0)
	c.set_surface_override_material(0, _mat)
	n.add_child(c)

func entrer(n: int, _vie: float, _villages: Array) -> void:
	meubler(n)
	ou = Vector3(0, 0, R - 3.0)
	cap = Vector3(0, 0, -1)
	ouvert = ""
	vers_meuble = ""
	_oeil = ou + Vector3(0, 11, 14)
	_but = Vector3(0, 1, 0)

func placer_camera(camera: Camera3D, dt: float) -> void:
	var oeil := Vector3(ou.x * 0.7, 7.4, ou.z + 11.5)
	var but := Vector3(ou.x * 0.9, 1.2, ou.z - 2.5)
	if ouvert != "" and ouvert != "porte":
		var p := _place(ouvert)
		var face := -p.normalized()
		var droite := Vector3.UP.cross(face)
		var recul := 8.6 if ouvert != "9" else 11.0
		oeil = p + face * recul + droite * 1.0 + Vector3(0, 3.4 if ouvert != "9" else 4.2, 0)
		but = p + droite * 2.5 + Vector3(0, 1.3 if ouvert != "9" else 2.6, 0)
	_viser(camera, oeil, but, dt)
