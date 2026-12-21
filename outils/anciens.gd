## Ce que les anciens jardiniers ont laissé : cinq vestiges, leur silhouette de lumière, le grand jardin que les villages
## bâtissent à leur manière, et l'Arbre-Monde. Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const U := A.UNIE
const PALE := Color(0.93, 0.90, 0.82)
const LISSE := A.UNIE              # une pierre claire, polie : rien à voir avec les murs des colons
const LUEUR := Color(0.45, 1.0, 0.88)
const OR := Color(0.92, 0.70, 0.36)
const EAU := Color(0.42, 0.76, 0.88)
const ECORCE := Color(0.86, 0.80, 0.72)
var a: A

func _init() -> void:
	for nom in ["vestige_a", "vestige_b", "vestige_c", "vestige_d", "vestige_e", "ancien", "jardin_piquets", "jardin_a", "jardin_b", "jardin_c", "arbre_tronc", "arbre_touffe", "int_souvenirs"]:
		a = A.new()
		a.ombre_sol = not nom in ["arbre_touffe", "ancien"]
		call("_" + nom)
		a.ecrire(nom + "_0")
	quit()

func _courbe(pts: Array, n := 5) -> Array:
	var t := []
	for k in pts.size() - 1:
		for j in n:
			t.append(pts[k].cubic_interpolate(pts[k + 1], pts[maxi(0, k - 1)], pts[mini(pts.size() - 1, k + 2)], float(j) / n))
	t.append(pts[-1])
	return t

func _cercle(g: float, r: float, y := 0.0) -> Vector3:
	return Vector3(cos(deg_to_rad(g)) * r, y, sin(deg_to_rad(g)) * r)

## Une ogive en forme de feuille, avec une nervure de lumière : la signature des anciens.
func _ogive(l: float, h: float, r: float, p := Vector3.ZERO, tour_y := 0.0, c := PALE, brille := true) -> void:
	var g := a.base
	a.base = g * a._pose(p, Vector3(0, tour_y, 0))
	for s: float in [-1.0, 1.0]:
		var pts := _courbe([Vector3(s * l * 0.80, 0, 0), Vector3(s * l, h * 0.36, 0), Vector3(s * l * 0.78, h * 0.68, 0), Vector3(s * l * 0.30, h * 0.92, 0), Vector3(0, h, 0)])
		a.tuyau(pts, r, LISSE, c, 0.0, 9)
		if brille:
			a.tuyau(pts.map(func(q): return q + Vector3(-s * r * 0.15, 0, r * 0.97)), r * 0.13, U, LUEUR, 2.0, 5)
		a.tour([Vector2(r * 1.7, 0), Vector2(r * 1.6, r * 1.2), Vector2(r * 1.1, r * 1.6)], Vector3(s * l * 0.80, 0, 0), LISSE, c, 0.0, 14)
	a.boule(Vector3(r * 1.3, r * 1.9, r * 1.3), Vector3(0, h + r * 0.8, 0), U, OR, 3.0, 12)
	a.base = g

func _mousse(p: Vector3, n: int, r: float, graine := 0) -> void:
	for k in n:
		var g := k * 2.4 + graine
		a.touffe(p + Vector3(cos(g), 0, sin(g)) * r * sqrt(fposmod(k * 0.618, 1.0)), Vector3.UP, 0.42, k + graine, [Color(0.98, 0.86, 0.4), Color.TRANSPARENT, Color(0.75, 0.66, 1.0), Color.TRANSPARENT][k % 4])

func _dalle(r: float, h := 0.35) -> void:
	a.tour([Vector2(r, -1.2), Vector2(r, h * 0.45), Vector2(r - 0.5, h * 0.5), Vector2(r - 0.5, h), Vector2(0, h)], Vector3.ZERO, A.PIERRE, Color(1.25, 1.28, 1.32), 0.0, 40)
	a.tour([Vector2(r - 0.86, h + 0.005), Vector2(r - 0.86, h + 0.03), Vector2(r - 0.98, h + 0.03), Vector2(r - 0.98, h + 0.005)], Vector3.ZERO, U, LUEUR, 2.0, 40)

## La porte : trois ogives l'une derrière l'autre, des pierres dressées autour.
func _vestige_a() -> void:
	_dalle(4.6)
	_ogive(2.5, 6.6, 0.36, Vector3(0, 0.3, 1.1))
	_ogive(2.0, 5.3, 0.29, Vector3(0, 0.3, -0.4))
	_ogive(1.5, 4.0, 0.23, Vector3(0, 0.3, -1.8))
	for k in 7:
		var g := 205.0 + k * 22.0
		var h := 1.1 + 1.5 * fposmod(k * 0.618, 1.0)
		a.tour([Vector2(0.44, -0.6), Vector2(0.46, h * 0.5), Vector2(0.30, h * 0.9), Vector2(0.0, h)], _cercle(g, 5.7), LISSE, PALE.darkened(0.12), 0.0, 9, Vector3(6.0 * sin(k * 2.0), 0, 7.0 * cos(k * 3.0)))
		a.boule(Vector3(0.10, 0.22, 0.10), _cercle(g, 5.30, h * 0.52), U, LUEUR, 2.0, 8)
	_mousse(Vector3(0, 0.33, 0.8), 14, 3.6)

## La serre : huit côtes, dont trois brisées, autour d'une cosse qui luit encore.
func _vestige_b() -> void:
	_dalle(4.8)
	a.tour([Vector2(4.1, 0.3), Vector2(4.15, 1.0), Vector2(3.85, 1.05), Vector2(3.8, 0.3)], Vector3.ZERO, LISSE, PALE, 0.0, 40, Vector3.ZERO, 105.0, 435.0)
	for k in 8:
		var g := 22.0 + k * 45.0
		var pts := _courbe([_cercle(g, 4.0, 0.9), _cercle(g, 4.15, 2.7), _cercle(g, 3.1, 4.6), _cercle(g, 1.2, 5.75), _cercle(g, 0.55, 5.95)])
		var brise := k in [1, 4, 5]
		if brise:
			pts = pts.slice(0, 8 + k)
		a.tuyau(pts, 0.17, LISSE, PALE, 0.0, 8)
		a.tuyau(pts.map(func(q): return q * Vector3(0.965, 1.0, 0.965)), 0.035, U, LUEUR if not brise else Color(0.35, 0.42, 0.42), 2.0 if not brise else 0.0, 5)
	a.tour([Vector2(0.72, 5.85), Vector2(0.80, 6.02), Vector2(0.60, 6.18), Vector2(0.48, 6.0), Vector2(0.72, 5.85)], Vector3.ZERO, LISSE, PALE, 0.0, 20)
	for k in 3:                              # les carreaux qui tiennent encore
		var g: float = 22.0 + [2, 6, 7][k] * 45.0
		var l := []
		for i in 7:
			var u := i / 6.0
			var r := 4.12 * cos(u * 1.15)
			l.append([_cercle(g + 3.0, r, 1.0 + 4.6 * sin(u * 1.2)), _cercle(g + 22.0, r * 0.985, 1.0 + 4.6 * sin(u * 1.2)), _cercle(g + 42.0, r, 1.0 + 4.6 * sin(u * 1.2))])
		a.nappe(l, U, Color(0.62, 0.95, 0.92, 0.35), 0.0, true)
	for k in 5:
		var q := _cercle(k * 72.0 + 30.0, 2.45, 0.3)
		a.tour([Vector2(0.62, 0), Vector2(0.80, 0.55), Vector2(0.70, 0.60), Vector2(0.62, 0.48), Vector2(0, 0.50)], q, LISSE, PALE.darkened(0.1), 0.0, 18)
		_mousse(q + Vector3(0, 0.5, 0), 6, 0.45, k * 3)
	a.tour([Vector2(0.85, 0.3), Vector2(0.55, 0.7), Vector2(0.40, 1.3), Vector2(0.62, 1.5)], Vector3.ZERO, LISSE, PALE, 0.0, 20)
	a.boule(Vector3(0.44, 0.72, 0.44), Vector3(0, 2.0, 0), U, Color(1.0, 0.84, 0.45), 2.0, 16)
	for k in 5:
		a.feuille(Vector3(0, 1.42, 0), _cercle(k * 72.0, 0.7, 1.0), 1.25, 0.55, Color(0.46, 0.70, 0.40), 0.15)

## La source : trois vasques en escalier, sous un grand pétale de pierre.
func _vestige_c() -> void:
	_dalle(5.0)
	for q in [[3.6, 0.3, 0.75, 0.0], [2.3, 0.9, 0.85, -0.6], [1.2, 1.7, 0.9, -1.0]]:
		var r: float = q[0]
		var y: float = q[1]
		var h: float = q[2]
		var o := Vector3(0, 0, q[3])
		a.tour([Vector2(r * 0.86, y), Vector2(r, y + h * 0.5), Vector2(r + 0.08, y + h), Vector2(r - 0.26, y + h), Vector2(r - 0.34, y + h * 0.62)], o, LISSE, PALE, 0.0, 40)
		a.tour([Vector2(r - 0.30, y + h * 0.76), Vector2(0, y + h * 0.78)], o, U, EAU, 3.0, 32)
		a.tour([Vector2(r + 0.03, y + h * 0.60), Vector2(r + 0.07, y + h * 0.66), Vector2(r + 0.05, y + h * 0.72)], o, U, LUEUR, 2.0, 40)
	var l := []
	for i in 13:
		var u := i / 12.0
		var large := 2.0 * sin(PI * pow(u, 0.75)) * (1.0 - 0.3 * u) + 0.12
		var y := 1.8 + 5.2 * sin(u * 1.45)
		var z := -2.7 + 3.4 * u * u
		l.append([Vector3(-large, y - 0.35 * large, z + 0.5 * large), Vector3(-large * 0.5, y - 0.08, z + 0.12), Vector3(0, y, z), Vector3(large * 0.5, y - 0.08, z + 0.12), Vector3(large, y - 0.35 * large, z + 0.5 * large)])
	a.nappe(l, LISSE, PALE)
	a.nappe(l.map(func(r_): return r_.map(func(p): return p + Vector3(0, -0.16, -0.10))), LISSE, PALE.darkened(0.2))
	a.tuyau(l.map(func(r_): return r_[2] + Vector3(0, -0.20, 0.10)), 0.06, U, LUEUR, 2.0, 6)
	a.tour([Vector2(0.8, 0.3), Vector2(0.55, 1.2), Vector2(0.4, 2.1)], Vector3(0, 0, -2.75), LISSE, PALE.darkened(0.1), 0.0, 14)
	for k in 9:
		a.boule(Vector3(0.09, 0.15, 0.09), l[11][2] + Vector3(0.05 * sin(k * 3.0), -0.7 - k * 0.42, 0.25), U, EAU, 3.0, 8)
	_mousse(Vector3(0, 0.33, 3.2), 16, 1.6, 4)
	_mousse(Vector3(-3.4, 0.33, -1.6), 8, 1.0, 9)

## La grainothèque : un mur courbe percé de niches ; quelques graines luisent encore.
func _vestige_d() -> void:
	_dalle(5.0)
	for q in [[3.9, 0.0, 5.0], [3.35, 0.0, 5.0]]:
		a.tour([Vector2(q[0], 0.3), Vector2(q[0], q[2])], Vector3.ZERO, LISSE, PALE if q[0] < 3.5 else PALE.darkened(0.14), 0.0, 44, Vector3.ZERO, 190.0, 350.0)
	a.tour([Vector2(3.25, 4.95), Vector2(3.30, 5.25), Vector2(3.62, 5.45), Vector2(4.0, 5.25), Vector2(4.0, 4.95)], Vector3.ZERO, LISSE, PALE, 0.0, 44, Vector3.ZERO, 188.0, 352.0)
	for g: float in [189.0, 351.0]:
		a.tour([Vector2(0.55, 0.3), Vector2(0.48, 0.8), Vector2(0.42, 4.9), Vector2(0.60, 5.4), Vector2(0.0, 6.5)], _cercle(g, 3.62), LISSE, PALE, 0.0, 16)
	for y in 4:
		for k in 9:
			var g := 204.0 + k * 16.6 + (y % 2) * 6.0
			var p := _cercle(g, 3.30, 1.05 + y * 1.10)
			var tourne := Vector3(0, 270.0 - g, 0)
			a.boule(Vector3(0.36, 0.44, 0.10), p, U, Color(0.16, 0.17, 0.20), 0.0, 12, tourne)
			var n := (k * 5 + y * 3) % 8
			if n != 2:
				a.boule(Vector3(0.13, 0.20, 0.13), p + _cercle(g, -0.12), U, [LUEUR, Color(1.0, 0.80, 0.4), Color(0.9, 0.55, 0.75)][n % 3] if n < 4 else Color(0.42, 0.36, 0.30), 2.0 if n < 4 else 0.0, 9)
			a.tuyau([p + _cercle(g + 90.0, 0.36, -0.36), p + _cercle(g + 90.0, 0.42, 0.10), p + Vector3(0, 0.56, 0), p + _cercle(g - 90.0, 0.42, 0.10), p + _cercle(g - 90.0, 0.36, -0.36)], 0.055, U, OR, 3.0, 5)
	a.tour([Vector2(1.1, 0.3), Vector2(0.9, 0.55), Vector2(0.55, 0.62), Vector2(0.48, 1.1), Vector2(1.0, 1.25), Vector2(1.0, 1.36), Vector2(0, 1.38)], Vector3(0, 0, 0.4), LISSE, PALE, 0.0, 26)
	a.boule(Vector3(0.24, 0.34, 0.24), Vector3(0, 1.72, 0.4), U, LUEUR, 2.0, 12)
	a.tuyau(_courbe([_cercle(240.0, 3.9, 5.2), _cercle(243.0, 4.1, 3.6), _cercle(236.0, 4.0, 2.0), _cercle(240.0, 4.2, 0.4)]), 0.12, A.BOIS, A.NOYER, 0.0, 7)
	for k in 26:
		a.feuille(_cercle(238.0 + 5.0 * sin(k * 1.7), 4.05, 0.6 + k * 0.18), _cercle(k * 97.0, 0.6, 0.5), 0.55, 0.32, Color(0.36, 0.56, 0.24).lerp(Color(0.60, 0.70, 0.30), fposmod(k * 0.37, 1.0)))
	_mousse(Vector3(0, 0.33, 2.8), 16, 1.8, 2)

## Le Gardien : un jardinier de pierre haut comme une maison, assis, la dernière graine entre les mains.
func _vestige_e() -> void:
	_dalle(6.0)
	var p2 := PALE.darkened(0.10)
	a.tour([Vector2(2.5, 0.2), Vector2(2.6, 0.8), Vector2(2.0, 1.25), Vector2(0, 1.3)], Vector3(0, 0, -1.3), LISSE, p2, 0.0, 28)
	for s: float in [-1.0, 1.0]:             # jambes repliées
		a.tuyau(_courbe([Vector3(s * 1.0, 1.7, -1.0), Vector3(s * 1.9, 2.0, 0.4), Vector3(s * 1.95, 1.7, 1.5), Vector3(s * 1.7, 0.7, 2.3)]), 0.62, LISSE, PALE, 0.0, 14)
		a.boule(Vector3(0.72, 0.46, 1.05), Vector3(s * 1.7, 0.62, 2.75), LISSE, p2, 0.0, 16)
		a.tuyau(_courbe([Vector3(s * 1.45, 5.0, -1.0), Vector3(s * 2.45, 4.0, -0.3), Vector3(s * 2.05, 2.95, 1.0), Vector3(s * 0.75, 2.75, 1.85)]), 0.42, LISSE, PALE, 0.0, 12)
		a.boule(Vector3(0.62, 0.62, 0.62), Vector3(s * 1.45, 5.05, -1.0), LISSE, p2, 0.0, 16)
		a.boule(Vector3(0.62, 0.24, 0.55), Vector3(s * 0.46, 2.62, 2.05), LISSE, PALE, 0.0, 14, Vector3(0, 0, s * 22.0))
	a.tour([Vector2(1.35, 1.0), Vector2(1.75, 2.0), Vector2(1.70, 3.4), Vector2(1.45, 4.7), Vector2(0.8, 5.4), Vector2(0.55, 5.6)], Vector3(0, 0, -1.1), LISSE, PALE, 0.0, 30)
	a.tour([Vector2(1.73, 2.5), Vector2(1.80, 2.6), Vector2(1.76, 2.8)], Vector3(0, 0, -1.1), U, OR, 3.0, 30)
	a.boule(Vector3(0.36, 0.52, 0.14), Vector3(0, 3.85, 0.42), U, LUEUR, 2.0, 14, Vector3(-10, 0, 0))
	a.boule(Vector3(1.55, 1.25, 1.35), Vector3(0, 6.55, -0.95), LISSE, PALE, 0.0, 28)
	a.boule(Vector3(1.10, 0.62, 0.42), Vector3(0, 6.42, 0.12), U, Color(0.14, 0.17, 0.20), 3.0, 22)
	for s: float in [-1.0, 1.0]:             # il dort : deux paupières de lumière
		a.tuyau(_courbe([Vector3(s * 0.66, 6.44, 0.46), Vector3(s * 0.46, 6.33, 0.55), Vector3(s * 0.26, 6.44, 0.55)]), 0.045, U, LUEUR, 2.0, 6)
		a.tour([Vector2(0.42, 0), Vector2(0.42, 0.16), Vector2(0.26, 0.28), Vector2(0, 0.30)], Vector3(s * 1.45, 6.5, -0.95), LISSE, p2, 0.0, 16, Vector3(0, 0, -90.0 * s))
	a.tuyau(_courbe([Vector3(0, 7.7, -0.95), Vector3(0.1, 8.5, -0.9), Vector3(0, 9.2, -0.8)]), 0.12, A.BOIS, A.NOYER, 0.0, 8)
	for s: float in [-1.0, 1.0]:
		a.feuille(Vector3(0, 9.1, -0.8), Vector3(s, 0.6, 0.15), 1.9, 1.0, Color(0.46, 0.70, 0.30), 0.3, U, 6)
	a.boule(Vector3(0.40, 0.56, 0.40), Vector3(0, 3.25, 1.95), U, Color(1.0, 0.86, 0.45), 2.0, 16)     # la graine
	for q in [Vector3(0.6, 7.6, -1.2), Vector3(-1.5, 5.6, -1.1), Vector3(1.6, 5.6, -1.2), Vector3(1.8, 2.5, 0.5), Vector3(-1.0, 7.35, -1.3)]:
		_mousse(q, 7, 0.45, int(q.x * 10.0))
	_mousse(Vector3(0, 0.33, 4.4), 14, 1.4, 3)

## La silhouette d'un ancien : une robe de feuilles, une tête en graine, un arrosoir.
func _ancien() -> void:
	a.tour([Vector2(0.62, 0.0), Vector2(0.50, 0.5), Vector2(0.32, 1.2), Vector2(0.27, 1.55), Vector2(0.34, 1.85), Vector2(0.20, 2.05), Vector2(0.08, 2.12), Vector2(0.075, 2.35)], Vector3.ZERO, U, Color.WHITE, 0.0, 24)
	for k in 14:
		var g := k * 360.0 / 14.0
		a.feuille(_cercle(g, 0.33, 1.25 - 0.35 * (k % 2)), _cercle(g, 0.45, -1.0), 0.95, 0.34, Color.WHITE, -0.12)
	a.tour([Vector2(0, 2.28), Vector2(0.17, 2.40), Vector2(0.22, 2.60), Vector2(0.15, 2.84), Vector2(0, 3.05)], Vector3.ZERO, U, Color.WHITE, 0.0, 20)
	for s: float in [-1.0, 1.0]:
		a.feuille(Vector3(s * 0.10, 2.92, 0), Vector3(s, 0.7, -0.2), 0.62, 0.22, Color.WHITE, 0.35)
		a.boule(Vector3(0.03, 0.045, 0.02), Vector3(s * 0.08, 2.60, 0.19), U, Color.WHITE, 0.0, 8)
	a.tuyau(_courbe([Vector3(0.30, 1.80, 0), Vector3(0.56, 1.45, 0.10), Vector3(0.52, 1.25, 0.45)]), 0.055, U, Color.WHITE, 0.0, 8)
	a.tuyau(_courbe([Vector3(-0.30, 1.80, 0), Vector3(-0.52, 1.50, 0.15), Vector3(-0.36, 1.72, 0.52)]), 0.055, U, Color.WHITE, 0.0, 8)
	a.tour([Vector2(0.15, 0), Vector2(0.17, 0.22), Vector2(0.10, 0.28)], Vector3(0.52, 0.92, 0.48), U, Color.WHITE, 0.0, 16)
	a.tuyau(_courbe([Vector3(0.52, 1.0, 0.60), Vector3(0.52, 1.06, 0.82), Vector3(0.52, 1.24, 0.98)]), 0.03, U, Color.WHITE, 0.0, 6)

# --- Le grand jardin : treize mètres de rayon, bâti par les villages en trois fois -------------------------------

## Le plan, au sol : des piquets, une corde et des fanions.
func _jardin_piquets() -> void:
	for k in 16:
		var g := k * 22.5
		a.tour([Vector2(0.07, -1.0), Vector2(0.06, 0.95), Vector2(0.0, 1.1)], _cercle(g, 12.8), A.BOIS, A.MIEL, 0.0, 7, Vector3(3.0 * sin(k * 2.0), 0, 3.0 * cos(k * 3.0)))
		a.tuyau([_cercle(g, 12.8, 0.82), _cercle(g + 11.0, 12.6, 0.62), _cercle(g + 22.5, 12.8, 0.82)], 0.018, U, A.BLANC, 0.0, 4)
		a.nappe([[_cercle(g + 9.0, 12.62, 0.63), _cercle(g + 13.0, 12.62, 0.63)], [_cercle(g + 10.9, 12.62, 0.25), _cercle(g + 11.1, 12.62, 0.25)]], A.TOILE, [A.ORANGE, A.TURQUOISE][k % 2])
	for q in [[0.0, 5.0], [140.0, 7.0], [230.0, 6.0]]:
		a.caisse(_cercle(q[0], q[1], -0.1), 1.0, q[0])
	a.tour([Vector2(0.06, -0.5), Vector2(0.05, 2.4), Vector2(0.0, 2.5)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 8)
	a.feuille(Vector3(0, 2.4, 0), Vector3(1, 0.5, 0), 1.0, 0.5, Color(0.5, 0.9, 0.7), 0.3)

func _jardin_a() -> void:
	a.tour([Vector2(13.0, -1.6), Vector2(13.0, 0.30), Vector2(12.5, 0.42), Vector2(12.3, 0.34)], Vector3.ZERO, LISSE, PALE, 0.0, 72)
	a.tour([Vector2(12.3, 0.34), Vector2(8.8, 0.38)], Vector3.ZERO, A.HERBE, Color(0.95, 1.0, 0.9), 0.0, 60)
	a.tour([Vector2(8.8, 0.30), Vector2(8.8, 1.0), Vector2(8.4, 1.12), Vector2(8.2, 1.02)], Vector3.ZERO, LISSE, PALE, 0.0, 60)
	a.tour([Vector2(8.2, 1.02), Vector2(5.2, 1.08)], Vector3.ZERO, A.HERBE, Color.WHITE, 0.0, 48)
	a.tour([Vector2(5.2, 1.0), Vector2(5.2, 1.7), Vector2(4.85, 1.82), Vector2(4.7, 1.70)], Vector3.ZERO, LISSE, PALE, 0.0, 48)
	a.tour([Vector2(4.7, 1.72), Vector2(2.4, 1.95), Vector2(0, 2.15)], Vector3.ZERO, A.TERRE, Color.WHITE, 0.0, 36)
	for k in 4:
		var g := 45.0 + k * 90.0
		for n in 9:
			a.brique(Vector3(2.0 - 0.03 * n, 0.24, 0.55), _cercle(g, 13.3 - n * 1.02, 0.14 + n * 0.20 if n < 9 else 1.8), LISSE, PALE.darkened(0.06), 0.0, Vector3(0, 90.0 - g, 0))

func _jardin_b() -> void:
	for q in [[10.6, 0.40], [6.7, 1.08]]:
		var r: float = q[0]
		var y: float = q[1]
		a.tour([Vector2(r + 0.75, y - 0.1), Vector2(r + 0.72, y + 0.16), Vector2(r + 0.52, y + 0.18), Vector2(r + 0.50, y)], Vector3.ZERO, LISSE, PALE, 0.0, 60)
		a.tour([Vector2(r - 0.50, y), Vector2(r - 0.52, y + 0.18), Vector2(r - 0.72, y + 0.16), Vector2(r - 0.75, y - 0.1)], Vector3.ZERO, LISSE, PALE, 0.0, 60)
		a.tour([Vector2(r + 0.51, y + 0.09), Vector2(r - 0.51, y + 0.09)], Vector3.ZERO, U, EAU, 3.0, 60)
	for k in 4:
		var g := k * 90.0
		a.tour([Vector2(0.55, 0), Vector2(0.75, 0.6), Vector2(0.62, 0.62), Vector2(0.5, 0.45)], _cercle(g, 6.7, 1.05), LISSE, PALE, 0.0, 20)
		a.tour([Vector2(0.58, 0.50), Vector2(0, 0.51)], _cercle(g, 6.7, 1.05), U, EAU, 3.0, 18)
		a.boule(Vector3(0.16, 0.40, 0.16), _cercle(g, 6.7, 1.95), U, EAU, 3.0, 10)
		for d: float in [22.0, 68.0]:
			a.lampadaire(_cercle(g + d, 9.4, 0.36), 2.1)

func _jardin_c() -> void:
	for k in 4:
		var g := 45.0 + k * 90.0
		_ogive(1.7, 5.2, 0.24, _cercle(g, 12.4, 0.3), 90.0 - g)
		a.nappe([[_cercle(g + 5.0, 12.4, 4.4), _cercle(g + 24.0, 12.3, 3.4), _cercle(g + 45.0, 12.3, 3.0), _cercle(g + 66.0, 12.3, 3.4), _cercle(g + 85.0, 12.4, 4.4)], [_cercle(g + 5.0, 12.4, 4.32), _cercle(g + 24.0, 12.3, 3.32), _cercle(g + 45.0, 12.3, 2.92), _cercle(g + 66.0, 12.3, 3.32), _cercle(g + 85.0, 12.4, 4.32)]], U, A.NOYER)
		for n in 9:
			var u := (n + 1) / 10.0
			var y := 4.36 - 1.42 * sin(PI * u)
			var c: Color = [A.ORANGE, A.TURQUOISE, A.BLANC, OR][n % 4]
			a.nappe([[_cercle(g + 5.0 + 80.0 * u - 2.2, 12.3, y), _cercle(g + 5.0 + 80.0 * u + 2.2, 12.3, y)], [_cercle(g + 5.0 + 80.0 * u - 0.1, 12.3, y - 0.9), _cercle(g + 5.0 + 80.0 * u + 0.1, 12.3, y - 0.9)]], A.TOILE, c)
	for k in 12:
		var g := k * 30.0 + 15.0
		if k % 3 != 1:
			a.jardiniere(_cercle(g, 11.8, 0.36), 2.0, 90.0 - g, k * 5)
		_mousse(_cercle(k * 30.0, 7.75, 1.05), 7, 0.5, k * 4)
		_mousse(_cercle(k * 30.0 + 10.0, 4.2, 1.80), 5, 0.5, k * 7)
	for k in 8:
		var g := k * 45.0
		a.rond(Vector3(1.7, 0.12, 0.5), 0.05, _cercle(g + 22.0, 5.75, 1.52), A.BOIS, A.MIEL, 0.0, Vector3(0, 90.0 - g - 22.0, 0))
		for s: float in [-0.6, 0.6]:
			a.rond(Vector3(0.12, 0.42, 0.42), 0.04, _cercle(g + 22.0 + s * 9.0, 5.75, 1.28), LISSE, PALE, 0.0, Vector3(0, 90.0 - g - 22.0, 0))

# --- L'Arbre-Monde ----------------------------------------------------------------------------------------------

func _tronc_r(h: float) -> float:
	return lerpf(3.9, 3.0, pow(h, 0.7)) + 1.7 * exp(-h * 16.0) + 1.6 * smoothstep(0.82, 1.0, h)

func _axe(h: float) -> Vector3:
	return Vector3(1.6 * sin(h * 3.4), h * Arbre.HAUT, 1.3 * sin(h * 2.6 + 1.0) - 1.3 * sin(1.0))

## Une branche ou une racine : une seule peau, de plus en plus fine.
func _effile(pts: Array, r0: float, r1: float, c: Color) -> void:
	var s: Array = a._s[0]
	var debut: int = s[Mesh.ARRAY_VERTEX].size()
	var u := Vector3.UP
	for i in pts.size():
		var t: Vector3 = (pts[mini(i + 1, pts.size() - 1)] - pts[maxi(i - 1, 0)]).normalized()
		if i == 0 and absf(t.y) > 0.9:
			u = Vector3.RIGHT
		u = (u - t * u.dot(t)).normalized()
		var r := lerpf(r0, r1, float(i) / (pts.size() - 1))
		for j in 11:
			var n := u.rotated(t, j * TAU / 10.0)
			a._sommet(s, pts[i] + n * r * (1.0 + 0.10 * sin(j * TAU / 10.0 * 3.0)), n, Vector2(j * 0.25, i * 0.3), A.BOIS, 0.0, c)
	for i in pts.size() - 1:
		for j in 10:
			var k := debut + i * 11 + j
			s[5].append_array([k, k + 1, k + 11, k + 1, k + 12, k + 11])

func _arbre_tronc() -> void:
	var lignes := []
	for i in 33:
		var h := pow(i / 32.0, 1.35)
		var l := []
		for j in 37:
			var g := j * TAU / 36.0
			var cote := pow(absf(sin(g * 2.5 + h * 2.6)), 1.6)
			l.append(_axe(h) + Vector3(cos(g), 0, sin(g)) * _tronc_r(h) * (0.80 + 0.30 * cote + 0.30 * cote * exp(-h * 16.0)) + Vector3(0, -1.0 if i == 0 else 0.0, 0))
		lignes.append(l)
	# nappe() tourne les normales vers le haut : ici on veut vers l'extérieur
	var s: Array = a._s[0]
	for i in 33:
		for j in 37:
			var di: Vector3 = lignes[mini(i + 1, 32)][j] - lignes[maxi(i - 1, 0)][j]
			var dj: Vector3 = lignes[i][(j + 1) % 36] - lignes[i][(j + 35) % 36]
			var c := ECORCE.darkened(0.35 * (1.0 - pow(absf(sin(j * TAU / 36.0 * 2.5 + pow(i / 32.0, 1.35) * 2.6)), 0.7)))
			a._sommet(s, lignes[i][j], di.cross(dj).normalized(), Vector2(j * 0.5, lignes[i][j].y * 0.16), A.BOIS, 0.0, c)
	for i in 32:
		for j in 36:
			var k := i * 37 + j
			s[5].append_array([k, k + 37, k + 1, k + 1, k + 37, k + 38])
	for k in 5:                              # la sève monte, en lumière
		var pts := []
		for i in 26:
			var h := pow(i / 25.0, 1.35)
			var g := (k * PI - h * 2.6) / 2.5 + 0.35 * sin(h * 5.0 + k)
			pts.append(_axe(h) + Vector3(cos(g), 0, sin(g)) * _tronc_r(h) * 0.90)
		a.tuyau(pts, 0.13, U, LUEUR if k % 2 else Color(1.0, 0.86, 0.48), 2.0, 5)
	for k in Arbre.BRANCHES:
		var f := Arbre.bout(k)
		var h := 0.80 + 0.19 * fposmod(k * 0.618, 1.0)
		var o := _axe(h)
		var pts := _courbe([o, o.lerp(f, 0.32) + Vector3(0, 3.0, 0), o.lerp(f, 0.68) + Vector3(0, 2.4, 0), f], 9)
		_effile(pts, 2.1, 0.55, ECORCE.darkened(0.1))
	for k in 9:                              # les racines
		var g := k * 40.0 + 12.0 * sin(k * 2.0)
		var l := 7.6 + 1.8 * sin(k * 1.7)
		var pts := _courbe([_cercle(g, 3.6, 4.8), _cercle(g + 6.0, 5.2, 2.6), _cercle(g - 4.0, l - 1.3, 2.0), _cercle(g + 3.0, l, 0.6)], 14)
		_effile(pts, 1.25, 0.28, ECORCE.darkened(0.12))

## Un bouquet de feuilles d'un mètre de rayon, posé sur y = 0 (il y en a 84 dans la couronne).
func _arbre_touffe() -> void:
	a.boule(Vector3(0.66, 0.52, 0.66), Vector3(0, 0.42, 0), U, Color(0.20, 0.46, 0.32), 0.0, 10)
	for k in 78:
		var h := 1.0 - 1.55 * (k + 0.5) / 78.0
		var r := sqrt(1.0 - h * h)
		var g := k * 2.39996
		var n := Vector3(cos(g) * r, h, sin(g) * r)
		var c := Color(0.24, 0.56, 0.36).lerp(Color(0.76, 0.92, 0.46), clampf(h * 0.6 + 0.35 + 0.18 * sin(k * 1.9), 0.0, 1.0))
		a.feuille(Vector3(0, 0.42, 0) + n * Vector3(0.56, 0.46, 0.56), (n + Vector3(-n.z, 0.15, n.x) * 0.7).normalized(), 0.52, 0.30, c, 0.35, U, 2)
	for k in 4:
		a.boule(Vector3(0.045, 0.065, 0.045), Vector3(cos(k * 1.7) * 0.72, 0.18 + 0.1 * k, sin(k * 1.7) * 0.72), U, Color(1.0, 0.84, 0.46), 2.0, 6)

## Au QG : un présentoir en feuille pour les cinq souvenirs.
func _int_souvenirs() -> void:
	a.tour([Vector2(0.62, 0.0), Vector2(0.56, 0.10), Vector2(0.24, 0.20), Vector2(0.20, 0.75), Vector2(0.60, 0.92), Vector2(0.64, 1.0), Vector2(0, 1.0)], Vector3.ZERO, LISSE, PALE, 0.0, 26)
	a.tour([Vector2(0.60, 1.005), Vector2(0.55, 1.015)], Vector3.ZERO, U, LUEUR, 2.0, 26)
	_ogive(0.62, 1.55, 0.07, Vector3(0, 0.98, -0.22))
	for k in 5:
		a.tour([Vector2(0.075, 0.0), Vector2(0.055, 0.05), Vector2(0.075, 0.07)], _cercle(20.0 + k * 35.0, 0.42, 1.0), U, OR, 3.0, 10)
