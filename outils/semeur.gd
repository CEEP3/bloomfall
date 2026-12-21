## Le Semeur, le vaisseau-arche : une longue coque, un jardin sous verre, un anneau habité qui tourne. L'avant est vers +z.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const U := A.UNIE
var a: A

func _init() -> void:
	a = A.new()
	a.ombre_sol = false
	_coque()
	a.ecrire("semeur_0")
	a = A.new()
	a.ombre_sol = false
	_anneau()
	a.ecrire("semeur_anneau_0")
	quit()

func _coque() -> void:
	a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3.ZERO)      # y devient l'avant
	a.tour([Vector2(2.6, -21), Vector2(3.5, -19), Vector2(3.7, -13), Vector2(3.0, -11), Vector2(2.3, -9.5), Vector2(2.3, -1), Vector2(3.0, 0.5), Vector2(3.9, 2.0), Vector2(4.1, 9.0), Vector2(3.7, 13.5), Vector2(2.7, 17.5), Vector2(1.3, 20.2), Vector2(0, 21.0)], Vector3.ZERO, A.COQUE, A.BLANC, 0.0, 44)
	for y: float in [-18.4, -12.0, 1.2, 14.6]:
		var r: float = {-18.4: 3.56, -12.0: 3.38, 1.2: 3.42, 14.6: 3.48}[y]
		a.tour([Vector2(r - 0.1, y - 0.55), Vector2(r + 0.13, y - 0.35), Vector2(r + 0.13, y + 0.35), Vector2(r - 0.1, y + 0.55)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 44)
	a.tour([Vector2(2.36, 17.9), Vector2(2.02, 18.8), Vector2(1.75, 19.4)], Vector3.ZERO, U, Color(1.0, 0.86, 0.52), 2.0, 30, Vector3.ZERO, 200.0, 340.0)      # la passerelle
	for k in 3:                              # les moteurs
		var g := deg_to_rad(k * 120.0 + 90.0)
		var p := Vector3(cos(g) * 1.75, -21.4, sin(g) * 1.75)
		a.tour([Vector2(1.55, -2.6), Vector2(1.25, -1.2), Vector2(0.8, 0.0), Vector2(0.9, 1.6)], p, A.METAL, A.SOMBRE, 3.0, 24)
		a.tour([Vector2(0, -1.5), Vector2(1.22, -1.52)], p, U, Color(0.55, 0.92, 1.0), 2.0, 20)
	for k in 14:                             # les capsules des colons, arrimées le long de la quille
		var y := -8.6 + (k / 2) * 1.12
		var s := 1.0 if k % 2 else -1.0
		var g := deg_to_rad(90.0 + s * 38.0)
		var d := Vector3(cos(g), 0, sin(g))
		a.boule(Vector3(0.62, 0.50, 0.62), d * 2.55 + Vector3(0, y, 0), A.COQUE, [A.BLANC, A.ORANGE, A.TURQUOISE][k % 3], 3.0, 14)
		a.boule(Vector3(0.18, 0.18, 0.18), d * 3.1 + Vector3(0, y, 0), U, Color(1.0, 0.85, 0.5), 2.0, 8)
	for rang in 3:                           # les hublots
		for k in 18:
			var g := deg_to_rad(20.0 + rang * 160.0 - (20.0 if rang == 2 else 0.0))
			if (k * 7 + rang * 3) % 5 == 0:
				continue
			a.boule(Vector3(0.13, 0.18, 0.13), Vector3(cos(g) * 4.08, 3.0 + k * 0.36, sin(g) * 4.08), U, Color(1.0, 0.86, 0.55), 2.0, 7)
	for s: float in [-1.0, 1.0]:             # les voiles solaires
		a.tuyau([Vector3(s * 3.2, -14.5, 0), Vector3(s * 18.5, -14.5, 0)], 0.22, A.METAL, A.BLANC, 3.0, 8)
		for k in 4:
			var x := s * (6.0 + k * 3.7)
			for t: float in [-1.0, 1.0]:
				a.rond(Vector3(3.3, 5.2, 0.12), 0.05, Vector3(x, -14.5 + t * 3.1, 0), A.SOLAIRE, Color.WHITE, 3.0)
				a.rond(Vector3(3.45, 5.35, 0.08), 0.03, Vector3(x, -14.5 + t * 3.1, 0.05), A.COQUE, A.BLANC, 0.0)
	a.tuyau([Vector3(0, 16.0, 2.6), Vector3(0, 16.6, 5.4)], 0.12, A.METAL, A.SOMBRE, 3.0, 6)
	a.tour([Vector2(0, 0), Vector2(0.9, 0.25), Vector2(1.6, 0.8), Vector2(1.55, 0.85), Vector2(0.85, 0.35), Vector2(0, 0.12)], Vector3(0, 16.6, 5.4), A.COQUE, A.BLANC, 3.0, 24, Vector3(-60, 0, 0))
	a.base = Transform3D.IDENTITY            # le jardin, sur le dos, sous sa verrière
	a.boule(Vector3(2.9, 0.5, 4.6), Vector3(0, 3.75, 6.0), A.HERBE, Color.WHITE, 0.0, 26)
	a.tuyau(range(41).map(func(k): return Vector3(cos(k * TAU / 40.0) * 2.95, 3.72, 6.0 + sin(k * TAU / 40.0) * 4.65)), 0.26, A.COQUE, A.ORANGE, 3.0, 8)
	a.boule(Vector3(2.85, 3.0, 4.5), Vector3(0, 3.8, 6.0), U, Color(0.75, 0.95, 1.0, 0.22), 0.0, 30, Vector3.ZERO, true)
	for k in 9:
		var p := Vector3(1.7 * sin(k * 2.4), 4.1, 6.0 + 3.0 * cos(k * 2.4) * sqrt(k / 9.0))
		a.tuyau([p, p + Vector3(0, 0.8, 0)], 0.10, A.BOIS, A.NOYER, 0.0, 6)
		a.boule(Vector3(0.62, 0.70, 0.62), p + Vector3(0, 1.2, 0), U, Color(0.25, 0.52, 0.26).lerp(Color(0.62, 0.78, 0.32), fposmod(k * 0.618, 1.0)), 0.0, 10)
	for k in 3:
		a.tuyau(range(13).map(func(j): return Vector3(cos(j * PI / 12.0) * 2.86 * [0.8, 1.0, 0.8][k], 3.8 + sin(j * PI / 12.0) * 3.0 * [0.8, 1.0, 0.8][k], 6.0 + (k - 1) * 2.7)), 0.07, A.COQUE, A.BLANC, 0.0, 6)

## L'anneau, centré sur l'axe z.
func _anneau() -> void:
	var r := 9.5
	a.tuyau(range(65).map(func(k): return Vector3(cos(k * TAU / 64.0) * r, sin(k * TAU / 64.0) * r, 0)), 1.25, A.COQUE, A.BLANC, 0.0, 14)
	for s: float in [-1.0, 1.0]:
		a.tuyau(range(65).map(func(k): return Vector3(cos(k * TAU / 64.0) * r, sin(k * TAU / 64.0) * r, s * 1.18)), 0.22, A.COQUE, A.ORANGE, 3.0, 6)
	for k in 4:
		var u := Vector3(cos(k * PI / 2.0), sin(k * PI / 2.0), 0)
		a.tuyau([u * 2.0, u * (r - 0.8)], 0.42, A.COQUE, A.BLANC.darkened(0.1), 0.0, 10)
		a.boule(Vector3(1.0, 1.0, 1.0), u * (r - 1.2), A.COQUE, A.TURQUOISE, 3.0, 14)
	for k in 72:
		if k % 6 == 0 or (k * 5) % 7 == 2:
			continue
		var u := Vector3(cos(k * TAU / 72.0), sin(k * TAU / 72.0), 0)
		for s: float in [-0.7, 0.7]:
			a.boule(Vector3(0.14, 0.14, 0.20), u * (r + 1.06) + Vector3(0, 0, s), U, Color(1.0, 0.86, 0.55), 2.0, 6)
