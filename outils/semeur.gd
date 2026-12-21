## Le Semeur, le vaisseau-arche : une grande graine ailée. Une coque ventrue, des jardins sous verre sur le dos, une
## passerelle éclairée à la proue, quatre voiles solaires en forme de feuilles, et un anneau de petites maisons qui tourne :
## leurs toits plantés regardent le moyeu, car là-bas le « haut » est au centre. L'avant est vers +z, le dessus vers +y.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const U := A.UNIE
const CREME := Color(0.96, 0.93, 0.86)
const JOINT := Color(0.70, 0.66, 0.60)
const OR := Color(1.0, 0.84, 0.50)
const CYAN := Color(0.55, 0.95, 1.0)
const FORME := [Vector2(1.7, -20.0), Vector2(2.7, -19.2), Vector2(3.5, -17.0), Vector2(3.8, -14.0), Vector2(3.35, -11.2), Vector2(2.5, -9.2), Vector2(2.1, -7.6), Vector2(2.1, -2.8), Vector2(2.8, -1.0), Vector2(4.1, 1.4),
	Vector2(4.95, 4.6), Vector2(5.2, 8.4), Vector2(4.9, 12.2), Vector2(4.1, 15.6), Vector2(3.0, 18.2), Vector2(1.7, 20.0), Vector2(0.7, 20.8), Vector2(0.0, 21.0)]
const LARGE := 1.10
const HAUT := 0.90
var a: A

func _init() -> void:
	for f in [["semeur_0", _coque], ["semeur_anneau_0", _anneau]]:
		a = A.new()
		a.ombre_sol = false
		f[1].call()
		a.ecrire(f[0])
	quit()

## Rayon de la coque à la distance z.
func _r(z: float) -> float:
	for k in FORME.size() - 1:
		if z <= FORME[k + 1].y:
			return lerpf(FORME[k].x, FORME[k + 1].x, (z - FORME[k].y) / (FORME[k + 1].y - FORME[k].y))
	return 0.0

## Un point de la coque : g en degrés (0 = tribord, 90 = le dessus), un peu au-dessus de la peau.
func _peau(g: float, z: float, plus := 0.0) -> Vector3:
	var u := deg_to_rad(g)
	return Vector3(cos(u) * (_r(z) * LARGE + plus), sin(u) * (_r(z) * HAUT + plus), z)

## Une bande de coque, de z0 à z1 et de l'angle de à a (0 = tribord, sens inverse des aiguilles vu de l'avant).
func _plaque(z0: float, z1: float, de: float, a_: float, plus: float, image: float, c: Color, sorte := 0.0, verre := false, pas := 18) -> void:
	var gb := a.base
	a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0) * Basis.from_scale(Vector3(LARGE, 1, HAUT)), Vector3.ZERO)
	var profil := []
	for k in pas + 1:
		var z := lerpf(z0, z1, float(k) / pas)
		profil.append(Vector2(_r(z) + plus, z))
	a.tour(profil, Vector3.ZERO, image, c, sorte, 60, Vector3.ZERO, 360.0 - a_, 360.0 - de, verre)
	a.base = gb

func _cercle(z: float, plus: float, gros: float, c: Color, image := U, sorte := 3.0) -> void:
	a.tuyau(range(57).map(func(k): return _peau(k * 360.0 / 56.0, z, plus)), gros, image, c, sorte, 7)

func _coque() -> void:
	_plaque(-20.0, 21.0, 0.0, 360.0, 0.0, U, CREME, 3.0, false, 60)
	_plaque(-1.4, 18.6, 205.0, 335.0, 0.07, U, A.TURQUOISE, 3.0, false, 40)             # le ventre
	for g in [205.0, 335.0]:
		a.tuyau(range(31).map(func(k): return _peau(g, lerpf(-1.4, 18.6, k / 30.0), 0.05)), 0.13, U, A.ORANGE, 3.0, 6)
	_plaque(-18.4, -16.4, 0.0, 360.0, 0.08, U, A.ORANGE, 3.0, false, 6)
	_plaque(-12.4, -11.6, 0.0, 360.0, 0.08, U, A.ORANGE, 3.0, false, 4)
	for z in [-14.4, 1.0, 3.6, 6.2, 8.8, 11.4, 14.0, 16.4]:                              # les joints des tôles
		_cercle(z, -0.005, 0.035, JOINT, U, 0.0)
	for g in [18.0, 162.0, 48.0, 132.0]:
		a.tuyau(range(25).map(func(k): return _peau(g, lerpf(0.4, 17.0, k / 24.0), -0.008)), 0.03, U, JOINT, 0.0, 5)
	for k in 10:                                                                         # le cou : des côtes et des conduites
		_cercle(-7.4 + k * 0.5, 0.06, 0.13, A.SOMBRE if k % 2 else JOINT, A.METAL)
	for g in [30.0, 150.0, 210.0, 330.0]:
		a.tuyau([_peau(g, -9.4, 0.1), _peau(g, -8.0, 0.42), _peau(g, -2.4, 0.42), _peau(g, -0.6, 0.1)], 0.17, A.METAL, A.ORANGE, 3.0, 8)
	_passerelle()
	_hublots()
	_jardin(7.6, 3.0, 4.5, 3.3, 13)
	_jardin(1.4, 1.75, 2.1, 1.9, 5)
	_jardin(13.6, 1.8, 1.7, 1.7, 4)
	_moteurs()
	for g in [38.0, 142.0, 218.0, 322.0]:
		_voile(g)
	_capsules()
	_insigne(1.0)
	_insigne(-1.0)
	for f in [[Vector3(0, -4.3, 15.0), Vector3(0, -6.4, 15.8)], [Vector3(-1.7, 4.0, -13.0), Vector3(-2.2, 7.2, -13.6)]]:
		a.tuyau(f, 0.10, A.METAL, A.SOMBRE, 3.0, 6)
		a.boule(Vector3.ONE * 0.2, f[1], U, Color(1.0, 0.35, 0.25), 2.0, 10)
	a.tour([Vector2(0, 0), Vector2(0.9, 0.22), Vector2(1.7, 0.85), Vector2(1.64, 0.92), Vector2(0.85, 0.32), Vector2(0, 0.12)], Vector3(1.6, 4.1, -14.4), A.COQUE, CREME, 3.0, 28, Vector3(-38, 25, 0))
	a.tuyau([Vector3(1.6, 3.2, -14.4), Vector3(1.6, 4.2, -14.4)], 0.2, A.METAL, A.SOMBRE, 3.0, 8)
	a.tuyau([Vector3(1.6, 4.1, -14.4), Vector3(2.0, 5.2, -13.7)], 0.05, A.METAL, A.ORANGE, 3.0, 5)

## La proue vitrée : la lumière du pont derrière de grandes baies.
func _passerelle() -> void:
	_plaque(15.0, 19.7, 32.0, 148.0, 0.03, U, Color(0.95, 0.60, 0.26), 2.0, false, 12)
	_plaque(15.0, 19.7, 32.0, 148.0, 0.10, U, Color(0.55, 0.85, 1.0, 0.35), 0.0, true, 12)
	for z in [15.0, 16.6, 18.2, 19.7]:
		a.tuyau(range(25).map(func(k): return _peau(lerpf(32.0, 148.0, k / 24.0), z, 0.10)), 0.13 if z in [15.0, 19.7] else 0.075, U, A.ORANGE if z in [15.0, 19.7] else CREME, 3.0, 7)
	for k in 9:
		var g := lerpf(32.0, 148.0, k / 8.0)
		a.tuyau(range(13).map(func(j): return _peau(g, lerpf(15.0, 19.7, j / 12.0), 0.10)), 0.13 if k in [0, 8] else 0.07, U, A.ORANGE if k in [0, 8] else CREME, 3.0, 7)
	a.boule(Vector3(0.75, 0.70, 0.35), Vector3(0, 0, 20.95), U, A.ORANGE, 3.0, 20)                   # le bout du nez
	for s in [-1.0, 1.0]:                                                                           # deux phares
		a.tour([Vector2(0.42, -0.2), Vector2(0.48, 0.12), Vector2(0.36, 0.18)], _peau(-28.0 if s > 0 else 208.0, 17.6, 0.05), U, A.SOMBRE, 3.0, 18, Vector3(70, s * 38, 0))
		a.boule(Vector3(0.36, 0.36, 0.20), _peau(-28.0 if s > 0 else 208.0, 17.7, 0.16), U, Color(1.0, 0.95, 0.80), 2.0, 14)

func _hublots() -> void:
	for cote in [0.0, 180.0]:
		for rang in 3:
			var g: float = [2.0, 11.5, -7.5][rang]
			for k in 34:
				var z := 1.6 + k * 0.40
				if (k * 7 + rang * 5) % 9 in [0, 4] or (rang == 1 and k > 27) or (rang == 0 and k > 20 and k < 27):
					continue
				a.boule(Vector3(0.09, 0.15, 0.12), _peau(g if cote == 0.0 else 180.0 - g, z, 0.01), U, OR if (k * 3 + rang) % 7 else CYAN, 2.0, 7)
		for k in 12:
			a.boule(Vector3(0.09, 0.14, 0.11), _peau(4.0 if cote == 0.0 else 176.0, -15.8 + k * 0.32, 0.01), U, OR, 2.0, 7)

## Un jardin sous sa verrière, posé sur le dos à la distance z.
func _jardin(z: float, rx: float, rz: float, h: float, arbres: int) -> void:
	var y := _r(z) * HAUT - 0.30 - rx * rx * 0.03
	var tour := func(f: float, yy: float) -> Array: return range(45).map(func(k): return Vector3(cos(k * TAU / 44.0) * rx * f, yy, z + sin(k * TAU / 44.0) * rz * f))
	for k in 3:                                                    # la jupe qui raccorde à la coque
		a.tuyau(tour.call(1.10 - 0.03 * k, y - 0.35 + 0.22 * k), 0.24, U, CREME, 3.0, 7)
	a.tuyau(tour.call(1.03, y + 0.30), 0.20, U, A.ORANGE, 3.0, 8)
	a.boule(Vector3(rx, 0.55, rz), Vector3(0, y + 0.02, z), A.HERBE, Color(1.05, 1.08, 0.95), 0.0, 30)
	a.boule(Vector3(rx * 0.99, h, rz * 0.99), Vector3(0, y + 0.25, z), U, Color(0.72, 0.94, 1.0, 0.20), 0.0, 34, Vector3.ZERO, true)
	for k in 5:                                                    # les arceaux de la verrière
		var u := lerpf(-0.72, 0.72, k / 4.0)
		var f := sqrt(1.0 - u * u)
		a.tuyau(range(17).map(func(j): return Vector3(cos(j * PI / 16.0) * rx * f, y + 0.25 + sin(j * PI / 16.0) * h * f, z + u * rz)), 0.055, U, CREME, 3.0, 6)
	a.tuyau(range(17).map(func(j): return Vector3(0, y + 0.25 + sin(j * PI / 16.0) * h, z + cos(j * PI / 16.0) * rz)), 0.075, U, A.ORANGE, 3.0, 6)
	for k in arbres:
		var q := sqrt((k + 0.4) / arbres) * 0.74
		var p := Vector3(cos(k * 2.4) * rx * q, y + 0.50, z + sin(k * 2.4) * rz * q)
		var t := (1.0 - q * 0.45) * h * 0.30 * (0.85 + 0.3 * fposmod(k * 0.618, 1.0))
		a.tuyau([p, p + Vector3(0, t * 1.1, 0)], 0.09, U, Color(0.50, 0.36, 0.25), 0.0, 6)
		if k % 4 == 1:                                             # un sapin
			for j in 3:
				a.tour([Vector2(t * (0.62 - j * 0.15), 0.0), Vector2(0.02, t * 0.75)], p + Vector3(0, t * (0.55 + j * 0.42), 0), U, Color(0.24, 0.50, 0.32), 0.0, 12)
		else:
			var c: Color = Color(1.0, 0.66, 0.72) if k % 4 == 3 else Color(0.34, 0.60, 0.26).lerp(Color(0.66, 0.80, 0.32), fposmod(k * 0.377, 1.0))
			a.boule(Vector3(0.62, 0.58, 0.62) * t, p + Vector3(0, t * 1.35, 0), U, c, 0.0, 12)
			a.boule(Vector3(0.44, 0.42, 0.44) * t, p + Vector3(t * 0.40, t * 1.12, t * 0.2), U, c.darkened(0.08), 0.0, 10)
			a.boule(Vector3(0.40, 0.38, 0.40) * t, p + Vector3(-t * 0.34, t * 1.62, -t * 0.15), U, c.lightened(0.10), 0.0, 10)
	for k in int(arbres * 2.5):                                    # des feuillages qui débordent sur la coque
		var g := k * 2.39996
		var bord := Vector3(cos(g) * rx * 1.05, y + 0.42, z + sin(g) * rz * 1.05)
		for j in 3:
			a.feuille(bord, Vector3(cos(g + j * 0.7 - 0.7), -0.25 - 0.4 * j, sin(g + j * 0.7 - 0.7)), 0.95 + 0.25 * (k % 3), 0.34, Color(0.40, 0.66, 0.26).lerp(Color(0.60, 0.78, 0.30), fposmod(k * 0.618 + j * 0.3, 1.0)), 0.5)

func _tuyere(p: Vector3, t: float) -> void:
	var gb := a.base
	a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0).scaled(Vector3.ONE * t), p)
	a.tour([Vector2(1.55, -2.7), Vector2(1.66, -2.6), Vector2(1.42, -1.5), Vector2(1.05, -0.5), Vector2(0.85, 0.2), Vector2(1.0, 1.4)], Vector3.ZERO, A.METAL, Color(0.42, 0.44, 0.50), 3.0, 32)
	a.tour([Vector2(1.55, -2.7), Vector2(1.28, -1.6), Vector2(0.75, -0.7)], Vector3.ZERO, U, Color(1.0, 0.55, 0.25), 2.0, 32)
	a.tour([Vector2(0, -0.9), Vector2(0.76, -0.72)], Vector3.ZERO, U, CYAN, 2.0, 24)
	for y in [-2.0, -1.2, -0.3]:
		var r: float = {-2.0: 1.60, -1.2: 1.38, -0.3: 1.06}[y]
		a.tour([Vector2(r - 0.1, y - 0.12), Vector2(r + 0.06, y - 0.07), Vector2(r + 0.06, y + 0.07), Vector2(r - 0.1, y + 0.12)], Vector3.ZERO, U, A.ORANGE if y == -2.0 else A.SOMBRE, 3.0, 32)
	a.base = gb

func _moteurs() -> void:
	_tuyere(Vector3(0, 0, -21.0), 1.0)
	for k in 8:                                                    # les ailettes autour du grand moteur
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.BACK, k * TAU / 8.0 + 0.39), Vector3.ZERO)
		a.rond(Vector3(0.12, 1.1, 2.4), 0.05, Vector3(0, 2.35, -19.9), U, A.TURQUOISE, 3.0, Vector3(-14, 0, 0))
		a.base = gb
	for s: float in [-1.0, 1.0]:                                   # deux nacelles sur leurs pylônes
		var c := Vector3(s * 7.0, -1.1, -14.0)
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), c)
		a.tour([Vector2(0.75, -4.6), Vector2(1.15, -3.6), Vector2(1.35, -1.0), Vector2(1.32, 1.6), Vector2(1.05, 3.4), Vector2(0.92, 3.7), Vector2(0.80, 3.5)], Vector3.ZERO, U, CREME, 3.0, 32)
		a.tour([Vector2(0, 3.1), Vector2(0.82, 3.45)], Vector3.ZERO, U, CYAN, 2.0, 24)
		for y in [-2.6, 2.4]:
			var r: float = 1.30 if y < 0 else 1.24
			a.tour([Vector2(r - 0.1, y - 0.35), Vector2(r + 0.08, y - 0.28), Vector2(r + 0.08, y + 0.28), Vector2(r - 0.1, y + 0.35)], Vector3.ZERO, U, A.ORANGE, 3.0, 32)
		a.base = gb
		_tuyere(c + Vector3(0, 0, -5.4), 0.62)
		var aile := []
		for i in 5:
			var u := i / 4.0
			aile.append([Vector3(s * lerpf(3.2, 6.2, u), lerpf(-0.6, -1.0, u) + 0.22, lerpf(-11.0, -12.0, u)), Vector3(s * lerpf(3.2, 6.2, u), lerpf(-0.6, -1.0, u) + 0.34, lerpf(-14.0, -14.0, u)), Vector3(s * lerpf(3.2, 6.2, u), lerpf(-0.6, -1.0, u) + 0.12, lerpf(-17.4, -16.2, u))])
		a.nappe(aile, U, A.TURQUOISE, 3.0)
		a.nappe(aile.map(func(l): return l.map(func(q): return q - Vector3(0, 0.42, 0))), U, A.TURQUOISE.darkened(0.2), 3.0)
		a.tuyau([aile[0][0] - Vector3(0, 0.2, 0), aile[4][0] - Vector3(0, 0.2, 0)], 0.24, U, A.ORANGE, 3.0, 8)
		a.tuyau([aile[0][2] - Vector3(0, 0.2, 0), aile[4][2] - Vector3(0, 0.2, 0)], 0.20, U, CREME, 3.0, 8)

## Une voile solaire : une longue feuille, sa nervure, ses veines, et un feu au bout.
func _voile(g: float) -> void:
	var u := Vector3(cos(deg_to_rad(g)), sin(deg_to_rad(g)), 0)
	var n := Vector3(-u.y, u.x, 0)                                 # l'épaisseur de la feuille
	var racine := _peau(g, -13.4, -0.2)
	var point := func(t: float, v: float) -> Vector3:
		var large := 3.3 * sin(PI * pow(clampf(t, 0.0, 1.0), 0.62)) + 0.05
		return racine + u * (1.6 + 15.5 * t) + Vector3(0, 0, -6.0 * t * t - 0.4 + v * large) + n * (0.55 * v * v * large * 0.35 + 1.5 * sin(t * PI) * 0.35)
	var lignes := []
	for i in 19:
		var l := []
		for j in 9:
			l.append(point.call(i / 18.0, j / 4.0 - 1.0))
		lignes.append(l)
	a.nappe(lignes, A.SOLAIRE, Color(0.72, 1.12, 0.92), 3.0)
	a.tuyau([racine, racine + u * 1.8] + range(17).map(func(k): return point.call(k / 16.0, 0.0)), 0.20, U, CREME, 3.0, 8)
	for s in [-1.0, 1.0]:
		a.tuyau(range(23).map(func(k): return point.call(k / 22.0, s)), 0.11, U, A.ORANGE, 3.0, 6)
		for k in 6:
			var t := 0.10 + k * 0.13
			a.tuyau([point.call(t, 0.0), point.call(t + 0.05, s * 0.5), point.call(t + 0.10, s * 0.97)], 0.065, U, CREME, 3.0, 5)
	a.boule(Vector3.ONE * 0.26, point.call(1.0, 0.0), U, Color(0.45, 1.0, 0.60) if cos(deg_to_rad(g)) > 0 else Color(1.0, 0.40, 0.32), 2.0, 12)
	a.tour([Vector2(0.75, -0.3), Vector2(0.70, 0.25), Vector2(0.35, 0.8)], racine, U, A.ORANGE, 3.0, 20, Vector3(0, 0, g - 90.0))

## Les capsules des colons, sous le ventre. Une place est vide : c'est la tienne.
func _capsules() -> void:
	for k in 14:
		@warning_ignore("integer_division")
		var z := 1.8 + (k / 2) * 1.95
		var g := 270.0 + (21.0 if k % 2 else -21.0)
		var p := _peau(g, z, 0.05)
		var rot := Vector3(0, 0, g - 90.0)
		a.tour([Vector2(0.92, -0.15), Vector2(0.92, 0.10), Vector2(0.80, 0.18), Vector2(0.72, 0.10)], p, U, A.SOMBRE, 3.0, 22, rot)
		if k == 9:
			a.tour([Vector2(0.72, 0.02), Vector2(0, 0.02)], p, U, Color(1.0, 0.45, 0.25), 2.0, 18, rot)
			continue
		a.tour([Vector2(0.76, 0.0), Vector2(0.80, 0.35), Vector2(0.66, 0.78), Vector2(0.38, 1.05), Vector2(0, 1.12)], p, U, [CREME, A.ORANGE, CREME][k % 3], 3.0, 22, rot)
		a.tour([Vector2(0.815, 0.30), Vector2(0.80, 0.44)], p, U, A.ORANGE if k % 3 != 1 else CREME, 3.0, 22, rot)
		a.boule(Vector3(0.20, 0.10, 0.20), p + _peau(g, z, 1.12) - _peau(g, z, 0.0), U, OR, 2.0, 9)

## La planète et sa pousse, peintes sur chaque flanc.
func _insigne(s: float) -> void:
	var c := _peau(-2.0 if s > 0 else 182.0, 10.9, 0.02)
	var gb := a.base
	a.base = Transform3D(Basis(Vector3.UP, s * PI / 2.0), c)
	for f in [[1.55, 0.05, A.ORANGE, 0.0], [1.38, 0.10, Color(1.0, 0.97, 0.90), 0.0], [0.72, 0.15, Color(0.66, 0.47, 0.36), -0.40]]:
		a.tour([Vector2(f[0], -0.3), Vector2(f[0], 0.0), Vector2(0.0, 0.0)], Vector3(0, f[3], f[1]), U, f[2], 0.0, 40, Vector3(90, 0, 0))
	a.tour([Vector2(0.73, 0.0), Vector2(0.0, 0.0)], Vector3(0, -0.40, 0.18), U, Color(0.54, 0.80, 0.32), 0.0, 40, Vector3(90, 0, 0), 180.0, 360.0)
	a.tuyau([Vector3(0, 0.30, 0.18), Vector3(0.03, 0.70, 0.18)], 0.07, U, Color(0.40, 0.64, 0.24), 0.0, 6)
	for q in [-1.0, 1.0]:
		a.rond(Vector3(0.52, 0.22, 0.06), 0.028, Vector3(0.03 + q * 0.30, 0.80, 0.19), U, Color(0.54, 0.80, 0.32), 0.0, Vector3(0, 0, q * 26))
	a.base = gb

## L'anneau, centré sur l'axe z : douze petites maisons, un tube de verre entre elles, six rayons.
func _anneau() -> void:
	var r := 9.6
	var cercle := func(rr: float, z: float) -> Array: return range(97).map(func(k): return Vector3(cos(k * TAU / 96.0) * rr, sin(k * TAU / 96.0) * rr, z))
	a.tuyau(cercle.call(r, 0.0), 0.62, U, CREME, 3.0, 12)
	for z in [-0.72, 0.72]:
		a.tuyau(cercle.call(r + 0.25, z), 0.13, U, A.ORANGE, 3.0, 7)
	for k in 96:                                                    # les fenêtres du tube
		if k % 8 in [0, 1, 7]:
			continue
		for z in [-0.60, 0.60]:
			a.boule(Vector3(0.13, 0.13, 0.08), Vector3(cos(k * TAU / 96.0), sin(k * TAU / 96.0), 0) * (r + 0.02) + Vector3(0, 0, z), U, OR, 2.0, 6)
	for k in 12:
		var g := k * TAU / 12.0
		a.base = Transform3D(Basis(Vector3.BACK, g + PI / 2.0), Vector3(cos(g), sin(g), 0) * r)      # ici, y va vers le moyeu
		var c: Color = [CREME, A.TURQUOISE, CREME, A.ORANGE][k % 4]
		a.rond(Vector3(3.3, 1.75, 2.7), 0.48, Vector3(0, -0.05, 0), U, c, 3.0)
		a.rond(Vector3(3.42, 0.22, 2.82), 0.09, Vector3(0, 0.62, 0), U, CREME if c != CREME else A.ORANGE, 3.0)
		a.rond(Vector3(2.9, 0.30, 2.3), 0.12, Vector3(0, 0.82, 0), A.HERBE, Color.WHITE)
		for z in [-1.36, 1.36]:                                     # de grandes fenêtres chaudes
			for x in [-1.0, 0.0, 1.0]:
				if (k + int(x) + int(z)) % 5 == 0:
					continue
				a.rond(Vector3(0.62, 0.62, 0.06), 0.03, Vector3(x, -0.05, z), U, OR, 2.0)
		a.rond(Vector3(1.8, 0.06, 1.2), 0.03, Vector3(0, -0.94, 0), U, CYAN if k % 3 == 0 else OR, 2.0)      # le plancher vitré
		for j in 3:
			var p := Vector3(-0.95 + j * 0.95, 0.95, [0.45, -0.5, 0.35][j])
			var t := 0.55 + 0.25 * fposmod((k * 3 + j) * 0.618, 1.0)
			if j == 1 and k % 2:                                    # une petite cabane sur le toit
				a.rond(Vector3(0.7, 0.55, 0.7), 0.08, p + Vector3(0, 0.2, 0), U, CREME, 0.0)
				a.tour([Vector2(0.62, 0.0), Vector2(0.02, 0.5)], p + Vector3(0, 0.46, 0), U, A.ORANGE, 0.0, 4)
				continue
			a.tuyau([p, p + Vector3(0, t * 0.8, 0)], 0.06, U, Color(0.50, 0.36, 0.25), 0.0, 5)
			a.boule(Vector3(0.52, 0.50, 0.52) * t, p + Vector3(0, t * 1.05, 0), U, Color(1.0, 0.66, 0.72) if (k + j) % 5 == 0 else Color(0.36, 0.62, 0.27).lerp(Color(0.66, 0.80, 0.32), fposmod((k + j) * 0.377, 1.0)), 0.0, 9)
	a.base = Transform3D.IDENTITY
	for k in 6:                                                     # les rayons et le moyeu
		var u := Vector3(cos(k * TAU / 6.0 + TAU / 24.0), sin(k * TAU / 6.0 + TAU / 24.0), 0)
		a.tuyau([u * 2.2, u * (r - 0.4)], 0.30, U, CREME, 3.0, 10)
		for s in [-1.0, 1.0]:
			a.tuyau([u * 2.4 + Vector3(0, 0, s * 0.9), u * (r - 0.5) + Vector3(0, 0, s * 0.35)], 0.07, A.METAL, A.ORANGE, 3.0, 5)
		for j in 5:
			a.tour([Vector2(0.31, -0.06), Vector2(0.37, 0.0), Vector2(0.31, 0.06)], u * (3.4 + j * 1.2), U, OR if j % 2 else A.TURQUOISE, 2.0 if j % 2 else 3.0, 12, Vector3(0, 0, rad_to_deg(atan2(u.y, u.x)) - 90.0))
	for z in [-0.95, 0.0, 0.95]:
		a.tuyau(range(41).map(func(k): return Vector3(cos(k * TAU / 40.0) * 2.55, sin(k * TAU / 40.0) * 2.55, z)), 0.34 if z == 0.0 else 0.22, U, A.TURQUOISE if z == 0.0 else CREME, 3.0, 8)
