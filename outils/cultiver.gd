## Les champs des colons : la terre en sillons, l'arrosage, l'épouvantail, et trois âges pour chaque culture.
## Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const VERT := Color(0.40, 0.62, 0.16)
const TENDRE := Color(0.60, 0.76, 0.24)
const OR := Color(1.0, 0.86, 0.42)
var a: A
var fin := true

func _init() -> void:
	for niveau in 2:
		fin = niveau == 0
		_neuf()
		_champ()
		a.ecrire("champ_%d" % niveau)
		for c in 3:
			for age in 3:
				_neuf()
				call(["_ble", "_tournesols", "_legumes"][c], age)
				a.ecrire("culture_%d%d_%d" % [c, age, niveau])
			_neuf()
			_recolte(c)
			a.ecrire("recolte_%d_%d" % [c, niveau])
	quit()

func _neuf() -> void:
	a = A.new(fin)
	a.ombre_sol = false

func _h(k: float) -> float:
	return fposmod(sin(k * 12.9898) * 43758.5453, 1.0)

func _champ() -> void:
	var lignes := []                                   # la terre : cinq buttes et leurs sillons
	var pas := 4 if fin else 2
	for i in 5 * pas + 1:
		var z := -2.65 + 5.3 * i / (5.0 * pas)
		var ligne := []
		for j in (9 if fin else 3):
			var x := -3.45 + 6.9 * j / (8.0 if fin else 2.0)
			ligne.append(Vector3(x, 0.10 - 0.09 * cos(float(i) / pas * TAU) + (_h(i * 13.0 + j) - 0.5) * 0.04, z))
		lignes.append(ligne)
	a.nappe(lignes, A.TERRE, Color(0.86, 0.86, 0.86))
	for s in [-1.0, 1.0]:                              # des planches tout autour
		a.rond(Vector3(7.2, 0.62, 0.12), 0.04, Vector3(0, -0.10, s * 2.72), A.BOIS, A.NOYER)
		a.rond(Vector3(0.12, 0.62, 5.5), 0.04, Vector3(s * 3.54, -0.10, 0), A.BOIS, A.NOYER)
		for x in [-3.54, 3.54]:
			a.tour([Vector2(0.10, -0.3), Vector2(0.10, 0.52), Vector2(0.0, 0.58)], Vector3(x, 0, s * 2.72), A.BOIS, A.MIEL, 0.0, 8)
	a.tuyau([Vector3(-3.54, 0.0, -2.9), Vector3(-3.54, 0.72, -2.9), Vector3(-3.2, 0.86, -2.9), Vector3(3.2, 0.86, -2.9), Vector3(3.54, 0.72, -2.9), Vector3(3.54, 0.0, -2.9)], 0.055, A.METAL, A.TURQUOISE, 3.0, 8)
	for x in [-2.2, 0.0, 2.2]:                          # trois arroseurs sur la conduite
		a.tuyau([Vector3(x, 0.86, -2.9), Vector3(x, 1.18, -2.86), Vector3(x, 1.26, -2.70)], 0.035, A.METAL, A.SOMBRE, 3.0, 6)
		a.tour([Vector2(0.05, 0.0), Vector2(0.12, 0.09), Vector2(0, 0.10)], Vector3(x, 1.26, -2.70), A.METAL, A.ORANGE, 3.0, 10, Vector3(115, 0, 0))
	if not fin:
		return
	# L'épouvantail : un vieux casque, une veste rapiécée et deux gants.
	var g := a.base
	a.base = Transform3D(Basis(Vector3.UP, 0.7), Vector3(-3.0, 0, 2.35))
	a.tuyau([Vector3(0, -0.2, 0), Vector3(0.03, 1.7, 0)], 0.05, A.BOIS, A.NOYER, 0.0, 6)
	a.tuyau([Vector3(-0.75, 1.36, 0), Vector3(0, 1.30, 0.02), Vector3(0.75, 1.42, 0)], 0.04, A.BOIS, A.NOYER, 0.0, 6)
	a.tour([Vector2(0.34, 0.72), Vector2(0.27, 1.0), Vector2(0.24, 1.32), Vector2(0.10, 1.48)], Vector3.ZERO, A.TOILE, A.ORANGE, 0.0, 12)
	for s in [-1.0, 1.0]:
		a.tour([Vector2(0.13, 0.0), Vector2(0.11, 0.3), Vector2(0.12, 0.42)], Vector3(s * 0.62, 1.38, 0), A.TOILE, A.TURQUOISE if s > 0 else A.ORANGE, 0.0, 10, Vector3(0, 0, s * 90.0))
		a.boule(Vector3(0.10, 0.09, 0.08), Vector3(s * 0.78, 1.40, 0), A.UNIE, A.SOMBRE, 0.0, 8)
	a.boule(Vector3(0.24, 0.23, 0.24), Vector3(0.03, 1.74, 0), A.COQUE, A.BLANC, 3.0, 16)
	a.boule(Vector3(0.17, 0.13, 0.10), Vector3(0.03, 1.74, 0.17), A.UNIE, Color(0.10, 0.13, 0.17), 3.0, 14)
	for s in [-1.0, 1.0]:
		a.boule(Vector3(0.025, 0.035, 0.02), Vector3(0.03 + s * 0.06, 1.76, 0.27), A.UNIE, A.LAMPE, 2.0, 6)
	a.feuille(Vector3(0.03, 1.95, 0), Vector3(0.3, 1, 0), 0.24, 0.1, VERT)
	a.base = g
	a.caisse(Vector3(-3.95, -0.05, 0.6), 0.5, 12, A.TURQUOISE)

## Tous les pieds d'un champ : f(x, z, numéro).
func _rangs(n: int, f: Callable) -> void:
	for r in 5:
		for k in n:
			var o := r * 31 + k
			f.call(-3.2 + 6.4 * (k + 0.5) / n + (_h(o) - 0.5) * 0.12, -2.12 + 1.06 * r + (_h(o + 0.5) - 0.5) * 0.16, o)

func _ble(age: int) -> void:
	var haut: float = [0.24, 0.62, 0.98][age]
	var c: Color = [TENDRE, VERT, OR][age]
	_rangs((24 if fin else 9), func(x, z, o):
		for k in (5 if fin else 3):
			var u: float = _h(o * 5.0 + k) * TAU
			var l: float = (0.10 if fin else 0.2) * _h(o + k * 3.0)
			var pied := Vector3(x + cos(u) * l, 0.14, z + sin(u) * l)
			var sens := Vector3(cos(u) * 0.16, 1, sin(u) * 0.16)
			var h: float = haut * (0.82 + 0.3 * _h(o * 3.0 + k))
			a.feuille(pied, sens, h, 0.065 if fin else 0.15, c.darkened(0.12 * _h(o + k)), 0.10 if age == 2 else 0.2, A.UNIE, 2)
			if age == 2:                               # l'épi, lourd, qui penche
				a.feuille(pied + sens.normalized() * h * 0.84, sens + Vector3(0.35, 0, 0.1), 0.26, 0.10 if fin else 0.16, OR.lightened(0.12), 0.35, A.UNIE, 2))

func _tournesols(age: int) -> void:
	_rangs((8 if age == 2 else 10) if fin else 7, func(x, z, o):
		var pied := Vector3(x, 0.12, z)
		var h: float = [0.16, 0.75, 1.55][age] * (0.88 + 0.24 * _h(o))
		if age > 0:
			if fin:
				a.tuyau([pied, pied + Vector3(0.03, h * 0.6, 0), pied + Vector3(0.0, h, 0.05)], 0.028, A.UNIE, VERT, 0.0, 4)
			else:
				a.brique(Vector3(0.05, h, 0.05), pied + Vector3(0, h * 0.5, 0.02), A.UNIE, VERT)
		for k in [2, 5, 7][age] if fin else 2:
			var u: float = k * 2.4 + o
			a.feuille(pied + Vector3(0, h * (0.15 + 0.11 * k), 0), Vector3(cos(u), 0.55, sin(u)), [0.16, 0.30, 0.40][age], [0.09, 0.17, 0.24][age], VERT if age > 0 else TENDRE, 0.4, A.UNIE, 2)
		if age == 1:
			a.boule(Vector3(0.07, 0.09, 0.07), pied + Vector3(0, h + 0.05, 0.05), A.UNIE, TENDRE, 0.0, 6)
		elif age == 2:
			var g := a.base
			a.base = a._pose(pied + Vector3(0, h + 0.03, 0.10), Vector3(62.0 + 12.0 * _h(o + 2.0), 0, 14.0 * (_h(o + 4.0) - 0.5)))
			for k in 12 if fin else 6:
				var u := k * TAU / (12.0 if fin else 6.0)
				a.feuille(Vector3(cos(u), 0, sin(u)) * 0.12, Vector3(cos(u), 0.25, sin(u)), 0.22, 0.11 if fin else 0.2, Color(1.0, 0.76, 0.12), 0.1, A.UNIE, 2)
			a.tour([Vector2(0.17, -0.03), Vector2(0.17, 0.03), Vector2(0.08, 0.055), Vector2(0, 0.05)], Vector3.ZERO, A.TERRE, Color(0.62, 0.42, 0.30), 0.0, 12)
			a.base = g)

func _legumes(age: int) -> void:
	var t: float = [0.35, 0.72, 1.0][age]
	for r in 5:
		var n: int = [8, 13, 7, 13, 6][r]
		for k in n:
			var o := r * 31.0 + k
			var p := Vector3(-3.2 + 6.4 * (k + 0.5) / n, 0.15, -2.12 + 1.06 * r + (_h(o) - 0.5) * 0.1)
			match r:
				0: _chou(p, 0.34 * t, o, Color(0.50, 0.70, 0.34))
				1, 3:                                    # carottes : un plumet, et l'épaule orange qui sort de terre
					for f in 6 if fin else 3:
						var u: float = f * 2.4 + o
						a.feuille(p, Vector3(cos(u) * 0.45, 1, sin(u) * 0.45), 0.44 * t, 0.10 if fin else 0.18, VERT, 0.3, A.UNIE, 2)
					if age == 2:
						a.tour([Vector2(0.07, -0.08), Vector2(0.075, 0.03), Vector2(0, 0.07)], p, A.UNIE, Color(0.98, 0.48, 0.12), 0.0, 8)
				2:                                       # tomates sur tuteurs
					if age > 0:
						a.tuyau([p - Vector3(0, 0.1, 0), p + Vector3(0, 1.25, 0)], 0.022, A.BOIS, A.MIEL, 0.0, 4)
					for f in (4 + age * 5) if fin else 4:
						var u: float = f * 2.4 + o
						a.feuille(p + Vector3(0, 0.1 * t + f * 0.075 * t, 0), Vector3(cos(u), 0.45, sin(u)), 0.32 * t, 0.17 * t, VERT.darkened(0.1), 0.4, A.UNIE, 2)
					if age == 2:
						for f in 6 if fin else 3:
							var u: float = f * 1.9 + o
							a.boule(Vector3.ONE * 0.075, p + Vector3(cos(u) * 0.17, 0.32 + f * 0.13, sin(u) * 0.17), A.UNIE, Color(0.94, 0.22, 0.12) if f % 4 else Color(0.95, 0.62, 0.15), 3.0, 8)
				_:                                       # potirons
					for f in 5 if fin else 3:
						var u: float = f * 1.26 + o
						a.feuille(p + Vector3(cos(u), 0, sin(u)) * 0.12, Vector3(cos(u), 0.7, sin(u)), 0.42 * t, 0.34 * t, VERT, 0.6, A.UNIE, 2)
					if age > 0:
						_potiron(p + Vector3(0.12, 0.0, 0.12), 0.26 * t * (0.85 + 0.35 * _h(o)), Color(0.98, 0.52, 0.12) if age == 2 else Color(0.66, 0.72, 0.26))

func _chou(p: Vector3, r: float, o: float, c: Color) -> void:
	for f in 9 if fin else 5:
		var u: float = f * 2.4 + o
		var ouvert := lerpf(0.4, 1.6, f / 9.0)
		a.feuille(p, Vector3(cos(u) * (1.8 - ouvert), ouvert, sin(u) * (1.8 - ouvert)), r * 1.25, r * 1.1, c.lightened(f * 0.025), -0.35, A.UNIE, 3)
	a.boule(Vector3(r * 0.55, r * 0.55, r * 0.55), p + Vector3(0, r * 0.45, 0), A.UNIE, c.lightened(0.22), 0.0, 10)

func _potiron(p: Vector3, r: float, c: Color) -> void:
	for k in 6 if fin else 1:
		var u := k * TAU / 6.0
		var d := r * 0.42 if fin else 0.0
		a.boule(Vector3(r * 0.62, r * 0.72, r * 0.62) if fin else Vector3(r, r * 0.72, r), p + Vector3(cos(u) * d, r * 0.62, sin(u) * d), A.UNIE, c, 3.0, 9)
	a.tuyau([p + Vector3(0, r * 1.2, 0), p + Vector3(0.02, r * 1.55, 0), p + Vector3(0.08, r * 1.7, 0)], r * 0.12, A.UNIE, VERT.darkened(0.2), 0.0, 5)

## Après la récolte : trois cagettes pleines au bord du champ.
func _recolte(c: int) -> void:
	for k in 3:
		var p := Vector3(3.98, [0.0, 0.0, 0.46][k], [1.0, 1.75, 1.4][k])
		var g := a.base
		a.base = Transform3D(Basis(Vector3.UP, _h(k + c) * 0.5), p)
		for s in [-1.0, 1.0]:
			for y in [0.10, 0.27]:
				a.brique(Vector3(0.74, 0.13, 0.04), Vector3(0, y, s * 0.28), A.BOIS, A.MIEL)
				a.brique(Vector3(0.04, 0.13, 0.52), Vector3(s * 0.35, y, 0), A.BOIS, A.MIEL)
		a.brique(Vector3(0.70, 0.05, 0.52), Vector3(0, 0.05, 0), A.BOIS, A.NOYER)
		match c:
			0:                                               # des gerbes liées
				for i in 26 if fin else 8:
					a.feuille(Vector3(-0.30 + 0.024 * i * (1.0 if fin else 3.0), 0.12, 0.2 * (_h(i) - 0.5)), Vector3(0.3 * (_h(i + 3.0) - 0.5), 1, 0.4 * (_h(i + 5.0) - 0.5)), 0.55, 0.07 if fin else 0.16, OR, 0.1, A.UNIE, 2)
				a.rond(Vector3(0.62, 0.07, 0.30), 0.03, Vector3(0, 0.40, 0), A.TOILE, A.ORANGE)
			1:
				for i in 5:
					a.tour([Vector2(0.15, 0.0), Vector2(0.16, 0.05), Vector2(0, 0.08)], Vector3(-0.2 + 0.1 * i, 0.32 + 0.03 * (i % 2), 0.12 * (1 if i % 2 else -1)), A.TERRE, Color(0.62, 0.42, 0.30), 0.0, 12, Vector3(12 * (i % 3 - 1), 0, 10))
					for f in 9 if fin else 5:
						var u := f * TAU / (9.0 if fin else 5.0)
						a.feuille(Vector3(-0.2 + 0.1 * i + cos(u) * 0.13, 0.34 + 0.03 * (i % 2), 0.12 * (1 if i % 2 else -1) + sin(u) * 0.13), Vector3(cos(u), 0.3, sin(u)), 0.14, 0.09, Color(1.0, 0.76, 0.12), 0.1, A.UNIE, 2)
			_:
				if k == 0:
					for i in 14 if fin else 6:
						a.boule(Vector3.ONE * 0.085, Vector3((_h(i) - 0.5) * 0.52, 0.30 + 0.05 * _h(i + 2.0), (_h(i + 7.0) - 0.5) * 0.36), A.UNIE, Color(0.94, 0.22, 0.12), 3.0, 8)
				elif k == 1:
					for i in 2:
						_potiron(Vector3(-0.17 + 0.34 * i, 0.12, 0), 0.19, Color(0.98, 0.52, 0.12))
				else:
					for i in 2:
						_chou(Vector3(-0.17 + 0.34 * i, 0.20, 0), 0.19, i, Color(0.50, 0.70, 0.34))
		a.base = g
