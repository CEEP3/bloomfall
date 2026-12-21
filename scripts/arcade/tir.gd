## Le tir de graines : des pots défilent sur trois étagères, on lance des graines dedans pendant 45 secondes.
class_name Tir
extends JeuArcade

const DUREE := 45.0
const ETAGES := [[1.18, 0.55, 1], [1.80, -0.80, 2], [2.40, 1.10, 3]]       # hauteur, vitesse, points
const LARGE := 2.0
const Z := -0.35

var temps := 0.0
var _pots: Array[Dictionary] = []        # n, etage, x, sorte (0 pot, 1 pot doré, 2 tournesol), t (après l'impact)
var _graines: Array[Dictionary] = []     # n, de, a, t, pot
var _delai := 0.0
var _suite := 0.0
var _serie := 0
var _tire := false

func preparer() -> void:
	id = "tir"
	titre = "Tir de graines"
	aide = "Vise et clique : une graine dans chaque pot vide  ·  épargne les tournesols"
	oeil = Vector3(0, 2.15, 4.3)
	but = Vector3(0, 1.72, -0.4)

func debut() -> void:
	temps = DUREE
	_serie = 0
	_suite = 0.0
	arreter()

func arreter() -> void:
	for f in _pots + _graines:
		f.n.queue_free()
	_pots.clear()
	_graines.clear()

func animer(dt: float) -> void:
	temps -= dt
	_delai -= dt
	_suite -= dt
	if _suite <= 0.0:
		_suite = 0.42 - 0.12 * (1.0 - temps / DUREE)
		_nouveau()
	if _tire and _delai <= 0.0:
		_tirer()
	_avancer(dt)
	if temps <= 0.0:
		arreter()
		terminer()

func regarder(dt: float) -> void:
	_avancer(dt)

func _nouveau() -> void:
	var e := randi() % 3
	var s := signf(ETAGES[e][1])
	for f in _pots:
		if f.etage == e and absf(f.x + LARGE * s) < 0.42:
			return
	var h := randf()
	var sorte := 1 if h < 0.07 else (2 if h < 0.22 else 0)
	var n := Node3D.new()
	var c := CylinderMesh.new()
	c.top_radius = 0.15
	c.bottom_radius = 0.10
	c.height = 0.24
	c.radial_segments = 18
	n.add_child(piece(c, [Color(0.86, 0.45, 0.28), Color(1.0, 0.80, 0.25), Color(0.36, 0.66, 0.70)][sorte], 0.5 if sorte == 1 else 0.0))
	if sorte == 2:
		_fleurir(n, Color(1.0, 0.80, 0.22))
	add_child(n)
	_pots.append({"n": n, "etage": e, "x": -LARGE * s, "sorte": sorte, "t": -1.0})
	Interieur.sur_couche(n)

func _fleurir(n: Node3D, c: Color) -> void:
	var t := CylinderMesh.new()
	t.top_radius = 0.012
	t.bottom_radius = 0.016
	t.height = 0.20
	var tige := piece(t, Color(0.42, 0.68, 0.25))
	tige.position.y = 0.20
	n.add_child(tige)
	for k in 6:
		var b := SphereMesh.new()
		b.radius = 0.05
		b.height = 0.07
		var q := piece(b, c if k else Color(0.45, 0.28, 0.16), 0.15)
		q.position = Vector3(cos(k * TAU / 5.0) * 0.065, 0.32 + sin(k * TAU / 5.0) * 0.065, 0.0) if k else Vector3(0, 0.32, 0.03)
		n.add_child(q)
	Interieur.sur_couche(n)

func appui(presse: bool) -> void:
	_tire = presse
	if presse and _delai <= 0.0:
		_tirer()

func _tirer() -> void:
	_delai = 0.26
	var c: Camera3D = salle.jeu.camera
	var s := get_viewport().get_mouse_position()
	var o := to_local(c.project_ray_origin(s))
	var d := (to_local(c.project_ray_origin(s) + c.project_ray_normal(s)) - o).normalized()
	var a := o + d * ((Z - o.z) / d.z)
	var touche := {}
	for f in _pots:
		if f.t < 0.0:
			var ou := Vector2(f.x + ETAGES[f.etage][1] * _allure() * 0.12, ETAGES[f.etage][0] + 0.14)
			if ou.distance_to(Vector2(a.x, a.y)) < 0.23 and (touche.is_empty() or ou.distance_to(Vector2(a.x, a.y)) < touche.d):
				touche = {"pot": f, "d": ou.distance_to(Vector2(a.x, a.y))}
	var b := SphereMesh.new()
	b.radius = 0.03
	b.height = 0.075
	var n := piece(b, Color(0.95, 0.82, 0.50), 0.3)
	add_child(n)
	Interieur.sur_couche(n)
	_graines.append({"n": n, "de": Vector3(0.25, 1.2, 3.2), "a": a, "t": 0.0, "pot": touche.get("pot")})
	salle.jeu.sons.jouer("plante", -20.0)
	if touche.is_empty():
		_serie = 0

func _allure() -> float: return 1.0 + 0.6 * (1.0 - temps / DUREE)

func _avancer(dt: float) -> void:
	for f in _pots.duplicate():
		f.x += ETAGES[f.etage][1] * _allure() * dt
		if f.t >= 0.0:
			f.t += dt
		f.n.position = Vector3(f.x, ETAGES[f.etage][0] + 0.12 + (0.10 * sin(minf(1.0, f.t * 3.0) * PI) if f.t >= 0.0 else 0.0), Z)
		if absf(f.x) > LARGE + 0.1:
			f.n.queue_free()
			_pots.erase(f)
	for g in _graines.duplicate():
		g.t += dt / 0.12
		var u := minf(1.0, g.t)
		g.n.position = g.de.lerp(g.a, u) + Vector3(0, sin(u * PI) * 0.12, 0)
		if g.t >= 1.0:
			g.n.queue_free()
			_graines.erase(g)
			var f = g.pot
			if f and f.t < 0.0 and _pots.has(f):
				f.t = 0.0
				if f.sorte == 2:
					score = maxf(0.0, score - 5.0)
					_serie = 0
					salle.jeu.sons.jouer("casse", -16.0)
				else:
					_serie += 1
					score += (ETAGES[f.etage][2] if f.sorte == 0 else 10) + mini(3, floori(_serie / 6.0))
					_fleurir(f.n, [Color(0.95, 0.50, 0.55), Color(0.98, 0.95, 0.90), Color(0.70, 0.60, 1.0)].pick_random())
					salle.jeu.sons.jouer("achat", -17.0)

func entete() -> String: return "%d points   ·   %d s" % [int(score), ceili(temps)]
func valeur() -> float: return clampf(score / 260.0, 0.0, 1.0)
