## Le pont du Semeur, avant la descente : on y marche, on y retrouve l'équipage, et la capsule attend au fond.
class_name Pont
extends Interieur

const R := 8.4
var ouverte := false                     # on est sur le pont
var _depart := 0.0                       # secondes avant le largage, 0 = pas lancé
var _suite := Callable()
var _alarme := OmniLight3D.new()
var _dormeurs: Array[Node3D] = []

func rayon() -> float: return R

func preparer(_planete: Planete) -> void:
	position = Vector3(-600, -2600, 0)
	allure = 4.6
	pres = 2.0
	centre = 0.0
	gros_titre = 0.0078
	petit_titre = 0.0056
	meubles = {
		"capsule": ["Monter dans la capsule", 318.0, 1.2, 3.5],
		"baie": ["La planète", 270.0, 0.5, 4.3],
		"dormeurs": ["Les dormeurs", 200.0, 0.9, 3.1],
		"porte": ["Revenir à l'accueil", 90.0, 0.3, 1.9],
	}
	solides = {"capsule": 1.7, "dormeurs": 1.1}
	_ambiance()
	env.background_color = Color(0.022, 0.028, 0.055)
	for f in [[Vector3(0, 3.2, -4.5), Color(0.60, 0.72, 1.0), 9.0], [Vector3(5.2, 3.0, -1.0), Color(1.0, 0.72, 0.40), 6.5], [Vector3(-5.0, 2.6, 1.0), Color(0.45, 1.0, 0.92), 6.5]]:
		var l := OmniLight3D.new()
		l.position = f[0]
		l.light_color = f[1]
		l.omni_range = f[2]
		l.light_energy = 1.6
		l.light_cull_mask = COUCHE
		add_child(l)
	_alarme.position = Vector3(4.6, 3.4, -4.2)
	_alarme.light_color = Color(1.0, 0.35, 0.18)
	_alarme.omni_range = 14.0
	_alarme.light_energy = 0.0
	_alarme.light_cull_mask = COUCHE
	add_child(_alarme)
	_espace.shader = preload("res://shaders/espace.gdshader")
	_espace.set_shader_parameter("vie", 0.0)
	_espace.set_shader_parameter("dedans", 1.0)

func devant(id: String) -> Vector3:
	match id:
		"porte": return Vector3(0, 0, R - 0.5)
		"baie": return _place(id) * ((_place(id).length() - 2.0) / _place(id).length())
	return _place(id) * ((_place(id).length() - 2.3) / _place(id).length())

func meubler(n: int) -> void:
	if n == niveau:
		return
	niveau = n
	_poser("pont", 270, 0)
	var vue := MeshInstance3D.new()          # l'espace, derrière la grande baie
	vue.mesh = _rond(3.1)
	vue.material_override = _espace
	vue.position = Vector3(0, 2.45, -R + 0.42)
	vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(vue)
	_poser("sas", meubles.capsule[1], R - meubles.capsule[2])
	for g in [166.0, 183.0, 200.0, 217.0, 234.0, 14.0, 357.0, 340.0]:
		_dormeurs.append(_poser("dormeur", g, R - 0.8))
	_poser("arbre", 246, 5.9)
	_poser("arbre", 294, 6.1)
	for id in meubles:
		etiquettes[id].position = _place(id) + Vector3(0, meubles[id][3], 0)
	_soleil.light_energy = 0.42
	env.ambient_light_energy = 0.40
	_couche(self)

func entrer(_n: int, vie: float, _villages: Array) -> void:
	meubler(0)
	ouverte = true
	_depart = 0.0
	_espace.set_shader_parameter("vie", vie)
	ou = Vector3(0, 0, 3.0)
	cap = Vector3(0, 0, -1)
	ouvert = ""
	vers_meuble = ""
	_oeil = Vector3(0, 9.0, 17.0)
	_but = Vector3(0, 1.0, 0)

func quitter() -> void:
	ouverte = false

## Trois secondes d'alarme, puis la capsule se détache.
func partir(suite: Callable) -> void:
	if not ouverte or _depart != 0.0:
		return
	_suite = suite
	_depart = 3.4
	vers_meuble = "capsule"

func compte() -> int: return ceili(_depart) if _depart > 0.0 else 0

func animer(dt: float, sens: Vector2) -> String:
	if _depart > 0.0:
		_depart -= dt
		_alarme.light_energy = 3.5 * (0.5 + 0.5 * sin(_temps * 9.0))
		if _depart <= 0.0:
			_alarme.light_energy = 0.0
			var s := _suite
			_suite = Callable()
			_depart = -1.0                   # le temps que la suite arrive, on ne bouge plus
			s.call()
		super.animer(dt, Vector2.ZERO)
		return ""
	var r := super.animer(dt, sens if _depart == 0.0 else Vector2.ZERO)
	etiquettes.porte.pixel_size = 0.0024     # tout près de la caméra : écrite plus petit
	return r

func placer_camera(camera: Camera3D, dt: float) -> void:
	var tremble := Vector3(sin(_temps * 53.0), cos(_temps * 47.0), 0) * (0.05 if _depart != 0.0 else 0.0)
	_viser(camera, Vector3(ou.x * 0.35, 5.6, ou.z * 0.45 + 11.2) + tremble, Vector3(ou.x * 0.45, 1.5, ou.z * 0.3 - 2.6) + tremble, dt)
