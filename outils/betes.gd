## Sculpte les huit espèces de l'Arche. Chaque bête est une pâte lisse (des boules et des fuseaux fondus ensemble), avec
## un petit squelette ; ses gestes (0 : elle bouge, 1 : elle se repose) sont gravés dans une image, comme ceux des colons.
## Dessinées face à +z, retournées vers -z à la fin. Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const U := A.UNIE
const IMAGES := 20
const NOIR := Color(0.10, 0.09, 0.11)
const BLANC := Color(0.97, 0.95, 0.90)
# maille de sculpture, triangles voulus pour la pâte
const REGLAGES := {"papillon": [0.012, 90], "abeille": [0.013, 420], "mesange": [0.019, 620], "lapin": [0.030, 1500], "canard": [0.026, 1300],
	"cerf": [0.046, 3000], "renard": [0.030, 2200], "raie": [0.0, 0]}

var bouts: Array = []                    # la pâte : a, b, ra, rb, os, couleur, fondu, aplati
var os := {}                             # nom : [parent, pivot]
var pieces := {}                         # os : atelier (yeux, bois, becs, ailes : rigides)
var espece := ""

func _init() -> void:
	for nom in REGLAGES:
		espece = nom
		bouts = []
		os = {"corps": ["", Vector3.ZERO]}
		pieces = {}
		call("_" + nom)
		_ecrire(nom)
	quit()

func _b(a: Vector3, b: Vector3, ra: float, rb: float, o: String, c: Color, k := 0.05, plat := Vector3.ONE) -> void:
	bouts.append([a, b, ra, rb, o, c, k, plat])

## Le même des deux côtés ; l'os prend un « g » ou un « d ».
func _bb(a: Vector3, b: Vector3, ra: float, rb: float, o: String, c: Color, k := 0.05, plat := Vector3.ONE) -> void:
	for s in [1.0, -1.0]:
		var m := Vector3(s, 1, 1)
		var nom: String = o + ("g" if s > 0.0 else "d")
		_b(a * m, b * m, ra, rb, nom if os.has(nom) else o, c, k, plat)

func _os(nom: String, parent: String, pivot: Vector3) -> void:
	os[nom] = [parent, pivot]

func _oo(nom: String, parent: String, pivot: Vector3) -> void:
	for s in [1.0, -1.0]:
		var l := "g" if s > 0.0 else "d"
		os[nom + l] = [parent + l if os.has(parent + l) else parent, pivot * Vector3(s, 1, 1)]

func _p(o: String) -> A:
	if not pieces.has(o):
		pieces[o] = A.new()
		pieces[o].ombre_sol = false
	return pieces[o]

## Des yeux ronds et brillants, avec leur petit reflet.
func _yeux(o: String, p: Vector3, r: float, blanc := false) -> void:
	for s in [1.0, -1.0]:
		var q := p * Vector3(s, 1, 1)
		var dehors := Vector3(s * 0.85, 0.1, 0.55).normalized()
		if blanc:
			_p(o).boule(Vector3.ONE * r * 1.25, q - dehors * r * 0.35, U, BLANC, 0.0, 10)
		_p(o).boule(Vector3(r * 0.9, r * 1.1, r), q, U, Color(0.05, 0.04, 0.05), 0.0, 10)
		_p(o).boule(Vector3.ONE * r * 0.30, q + dehors * r * 0.80 + Vector3(0, r * 0.45, 0), U, Color(1, 1, 1), 0.0, 6)

## Une aile ou une nageoire plate, visible des deux côtés. `forme(u, v)` donne la place, `teint(u, v)` la couleur.
func _voile(o: String, m: int, n: int, forme: Callable, teint: Callable) -> void:
	var s: Array = _p(o)._s[0]
	for face in [1.0, -1.0]:
		var debut: int = s[0].size()
		for i in m + 1:
			for j in n + 1:
				var u := float(i) / m
				var v := float(j) / n
				var q: Vector3 = forme.call(u, v)
				var du: Vector3 = forme.call(minf(1.0, u + 0.02), v) - forme.call(maxf(0.0, u - 0.02), v)
				var dv: Vector3 = forme.call(u, minf(1.0, v + 0.02)) - forme.call(u, maxf(0.0, v - 0.02))
				var no := du.cross(dv)
				no = no.normalized() if no.length() > 1e-9 else Vector3.UP
				if no.y * face < 0.0:
					no = -no
				_p(o)._sommet(s, q + no * 0.002, no, Vector2.ZERO, U, 0.0, teint.call(u, v))
		for i in m:
			for j in n:
				var k := debut + i * (n + 1) + j
				for t in [[k, k + 1, k + n + 1], [k + 1, k + n + 2, k + n + 1]]:
					var g: Vector3 = (s[0][t[1]] - s[0][t[0]]).cross(s[0][t[2]] - s[0][t[0]])
					if g.dot(s[1][t[0]] + s[1][t[1]] + s[1][t[2]]) > 0.0:      # Godot : sens horaire vu de face
						t = [t[0], t[2], t[1]]
					s[5].append_array(t)

# --- Les espèces ---------------------------------------------------------------------------------------------

func _papillon() -> void:
	_oo("aile", "corps", Vector3(0.012, 0, 0))
	_oo("bas", "corps", Vector3(0.012, 0, -0.03))
	_b(Vector3(0, 0, 0.06), Vector3(0, 0, -0.02), 0.030, 0.026, "corps", Color(0.24, 0.17, 0.16), 0.02)
	_b(Vector3(0, 0, -0.03), Vector3(0, -0.01, -0.17), 0.024, 0.010, "corps", Color(0.34, 0.24, 0.20), 0.02)
	_b(Vector3(0, 0.01, 0.10), Vector3(0, 0.01, 0.10), 0.030, 0.030, "corps", Color(0.24, 0.17, 0.16), 0.02)
	_yeux("corps", Vector3(0.022, 0.016, 0.116), 0.013)
	for s in [1.0, -1.0]:
		_p("corps").tuyau([Vector3(s * 0.01, 0.03, 0.115), Vector3(s * 0.045, 0.08, 0.16), Vector3(s * 0.07, 0.09, 0.20)], 0.004, U, NOIR, 0.0, 4)
		_p("corps").boule(Vector3.ONE * 0.010, Vector3(s * 0.07, 0.092, 0.202), U, NOIR, 0.0, 6)
		var l := "g" if s > 0.0 else "d"
		# opacité 0.3 : la couleur vient du papillon (chacun la sienne)
		var teint := func(u: float, v: float) -> Color:
			if u > 0.92 or v > 0.97 and u > 0.3 or v < 0.03 and u > 0.3:
				return Color(0.16, 0.10, 0.12)
			if u > 0.70:
				return BLANC if absf(u - 0.82) < 0.05 and int(v * 7.99) % 2 == 1 else Color(0.20, 0.13, 0.14)
			return Color(1.0, 1.0, 1.0, 0.3) if u > 0.25 else Color(0.62, 0.50, 0.46, 0.3)
		_voile("aile" + l, 8, 7, func(u: float, v: float) -> Vector3:
			var a := lerpf(-0.12, 1.20, v)
			var r: float = 0.33 * (0.78 + 0.22 * sin(v * PI * 0.9 + 0.7) + 0.10 * v)
			return Vector3(s * (0.012 + cos(a) * r * u), 0.02 * sin(u * PI), 0.02 + sin(a) * r * u * 0.92), teint)
		_voile("bas" + l, 7, 7, func(u: float, v: float) -> Vector3:
			var a := lerpf(-1.42, 0.10, v)
			var r: float = 0.24 * (0.86 + 0.18 * sin(v * PI) + 0.24 * exp(-pow((v - 0.18) * 9.0, 2.0)))
			return Vector3(s * (0.012 + cos(a) * r * u), -0.012 + 0.012 * sin(u * PI), -0.02 + sin(a) * r * u), teint)

func _abeille() -> void:
	_oo("aile", "corps", Vector3(0.03, 0.06, 0.0))
	var or_ := Color(1.0, 0.76, 0.22)
	_b(Vector3(0, 0, 0.02), Vector3(0, 0, 0.02), 0.080, 0.080, "corps", Color(0.98, 0.80, 0.42), 0.03)
	_b(Vector3(0, -0.005, -0.08), Vector3(0, -0.035, -0.18), 0.086, 0.045, "corps", or_, 0.02)
	_b(Vector3(0, 0.005, 0.125), Vector3(0, 0.005, 0.125), 0.062, 0.062, "corps", Color(0.30, 0.21, 0.17), 0.02)
	_p("corps").tour([Vector2(0.016, 0), Vector2(0.0, 0.045)], Vector3(0, -0.05, -0.215), U, NOIR, 0.0, 6, Vector3(-105, 0, 0))
	_yeux("corps", Vector3(0.040, 0.016, 0.158), 0.026)
	for s in [1.0, -1.0]:
		_p("corps").tuyau([Vector3(s * 0.02, 0.055, 0.15), Vector3(s * 0.05, 0.11, 0.18), Vector3(s * 0.065, 0.11, 0.22)], 0.006, U, NOIR, 0.0, 4)
		_p("corps").boule(Vector3.ONE * 0.013, Vector3(s * 0.066, 0.11, 0.225), U, NOIR, 0.0, 6)
		for z in [0.05, 0.0, -0.05]:
			_p("corps").tuyau([Vector3(s * 0.04, -0.05, z), Vector3(s * 0.085, -0.085, z), Vector3(s * 0.075, -0.13, z - 0.02)], 0.008, U, NOIR, 0.0, 4)
		var l := "g" if s > 0.0 else "d"
		for q in [[0.23, 0.10, 0.02, 0.35], [0.16, 0.075, -0.04, -0.5]]:
			var long: float = q[0]
			var large: float = q[1]
			var z0: float = q[2]
			var biais: float = q[3]
			_voile("aile" + l, 5, 3, func(u: float, v: float) -> Vector3:
				var w := large * sin(PI * pow(u, 0.62)) * (v - 0.5)
				return Vector3(s * (0.03 + long * u), 0.065 + 0.02 * u, z0 + long * u * -0.25 * (1.0 - biais) + w), func(u: float, v: float) -> Color:
				return Color(0.72, 0.84, 0.92) if v < 0.2 or u > 0.9 else Color(0.90, 0.96, 1.0))

func _mesange() -> void:
	var jaune := Color(0.98, 0.83, 0.32)
	var bleu := Color(0.33, 0.53, 0.80)
	_oo("aile", "corps", Vector3(0.07, 0.05, 0.03))
	_oo("bout", "aile", Vector3(0.24, 0.05, 0.0))
	_os("tete", "corps", Vector3(0, 0.08, 0.10))
	_os("queue", "corps", Vector3(0, 0.02, -0.16))
	_b(Vector3(0, 0.0, 0.05), Vector3(0, 0.0, -0.09), 0.125, 0.085, "corps", jaune, 0.05)
	_b(Vector3(0, 0.0, -0.10), Vector3(0, 0.015, -0.20), 0.075, 0.028, "corps", jaune, 0.05)
	_b(Vector3(0, 0.115, 0.15), Vector3(0, 0.115, 0.15), 0.105, 0.105, "tete", BLANC, 0.05)
	_yeux("tete", Vector3(0.072, 0.125, 0.216), 0.020)
	_p("tete").tour([Vector2(0.026, 0), Vector2(0.020, 0.022), Vector2(0.0, 0.065)], Vector3(0, 0.098, 0.244), U, Color(0.25, 0.24, 0.28), 0.0, 8, Vector3(96, 0, 0))
	_voile("queue", 4, 4, func(u: float, v: float) -> Vector3:
		return Vector3((v - 0.5) * lerpf(0.06, 0.15, u), 0.03 - 0.02 * absf(v - 0.5), -0.15 - 0.23 * u + 0.05 * u * (1.0 - absf(v * 2.0 - 1.0))), func(u: float, v: float) -> Color:
		return bleu.darkened(0.15) if absf(v - 0.5) < 0.4 else BLANC)
	for s in [1.0, -1.0]:
		var l := "g" if s > 0.0 else "d"
		var teint := func(u: float, v: float) -> Color:
			if v < 0.30:
				return bleu
			return BLANC if v < 0.44 else (bleu.darkened(0.38) if int(u * 9.0) % 2 == 0 else bleu.darkened(0.22))
		_voile("aile" + l, 4, 4, func(u: float, v: float) -> Vector3:
			return Vector3(s * (0.07 + 0.17 * u), 0.05 + 0.03 * sin(PI * v) , 0.10 + 0.02 * u - v * lerpf(0.17, 0.20, u)), func(u: float, v: float) -> Color: return teint.call(u * 0.5, v))
		_voile("bout" + l, 5, 4, func(u: float, v: float) -> Vector3:
			return Vector3(s * (0.24 + 0.24 * u), 0.05 + 0.03 * sin(PI * v) * (1.0 - u), 0.12 - 0.13 * u * u - v * lerpf(0.20, 0.05, u * u) - 0.012 * float(int(u * 5.0 + 0.5) % 2) * v), func(u: float, v: float) -> Color: return teint.call(0.5 + u * 0.5, v))

func _lapin() -> void:
	var poil := Color(0.80, 0.66, 0.50)
	_os("tete", "corps", Vector3(0, 0.42, 0.14))
	_oo("oreille", "tete", Vector3(0.05, 0.62, 0.15))
	_oo("av", "corps", Vector3(0.07, 0.26, 0.17))
	_oo("ar", "corps", Vector3(0.13, 0.18, -0.12))
	_b(Vector3(0, 0.25, -0.12), Vector3(0, 0.29, 0.10), 0.205, 0.155, "corps", poil, 0.08)
	_b(Vector3(0, 0.36, 0.15), Vector3(0, 0.44, 0.17), 0.12, 0.11, "corps", poil, 0.08)
	_b(Vector3(0, 0.525, 0.19), Vector3(0, 0.485, 0.29), 0.142, 0.092, "tete", poil, 0.06)
	_bb(Vector3(0.045, 0.462, 0.33), Vector3(0.045, 0.462, 0.33), 0.052, 0.052, "tete", BLANC, 0.03)
	_bb(Vector3(0.055, 0.61, 0.15), Vector3(0.105, 0.90, 0.09), 0.036, 0.052, "oreille", poil, 0.03, Vector3(1, 1, 0.6))
	_bb(Vector3(0.105, 0.90, 0.09), Vector3(0.115, 0.99, 0.075), 0.050, 0.020, "oreille", poil, 0.03, Vector3(1, 1, 0.6))
	_b(Vector3(0, 0.27, -0.34), Vector3(0, 0.29, -0.36), 0.082, 0.07, "corps", BLANC, 0.02)
	_bb(Vector3(0.125, 0.185, -0.12), Vector3(0.14, 0.15, -0.02), 0.130, 0.090, "ar", poil, 0.05)
	_bb(Vector3(0.14, 0.055, -0.10), Vector3(0.145, 0.05, 0.12), 0.048, 0.050, "ar", BLANC, 0.04)
	_bb(Vector3(0.07, 0.24, 0.17), Vector3(0.075, 0.055, 0.22), 0.062, 0.044, "av", poil, 0.04)
	_yeux("tete", Vector3(0.106, 0.545, 0.268), 0.029)
	_p("tete").boule(Vector3(0.026, 0.018, 0.016), Vector3(0, 0.500, 0.386), U, Color(0.90, 0.48, 0.50), 0.0, 8)
	for s in [1.0, -1.0]:
		for k in 2:
			_p("tete").tuyau([Vector3(s * 0.06, 0.47 - k * 0.02, 0.36), Vector3(s * 0.17, 0.49 - k * 0.05, 0.35)], 0.0025, U, BLANC, 0.0, 4)

func _canard() -> void:
	_os("cou", "corps", Vector3(0, 0.36, 0.15))
	_os("tete", "cou", Vector3(0, 0.58, 0.19))
	_os("queue", "corps", Vector3(0, 0.29, -0.26))
	_oo("aile", "corps", Vector3(0.13, 0.35, 0.08))
	_oo("patte", "corps", Vector3(0.08, 0.16, 0.0))
	_b(Vector3(0, 0.26, 0.08), Vector3(0, 0.255, -0.12), 0.170, 0.160, "corps", Color(0.80, 0.78, 0.74), 0.06)
	_b(Vector3(0, 0.27, -0.18), Vector3(0, 0.37, -0.40), 0.115, 0.022, "queue", BLANC, 0.07)
	_b(Vector3(0, 0.33, 0.15), Vector3(0, 0.56, 0.185), 0.108, 0.070, "cou", Color(0.16, 0.42, 0.30), 0.05)
	_b(Vector3(0, 0.625, 0.20), Vector3(0, 0.605, 0.25), 0.104, 0.082, "tete", Color(0.16, 0.42, 0.30), 0.04)
	_bb(Vector3(0.150, 0.300, 0.08), Vector3(0.140, 0.315, -0.22), 0.088, 0.030, "aile", Color(0.60, 0.52, 0.44), 0.012, Vector3(0.5, 1, 1))
	_yeux("tete", Vector3(0.078, 0.652, 0.268), 0.021)
	var bec := Color(1.0, 0.72, 0.22)
	_p("tete").boule(Vector3(0.056, 0.026, 0.100), Vector3(0, 0.592, 0.365), U, bec, 0.0, 14, Vector3(6, 0, 0))
	_p("tete").boule(Vector3(0.046, 0.014, 0.080), Vector3(0, 0.570, 0.355), U, bec.darkened(0.2), 0.0, 12, Vector3(10, 0, 0))
	for s in [1.0, -1.0]:
		var o: String = "patte" + ("g" if s > 0.0 else "d")
		_p(o).tuyau([Vector3(s * 0.08, 0.17, 0.0), Vector3(s * 0.085, 0.03, 0.0)], 0.018, U, Color(0.98, 0.56, 0.20), 0.0, 6)
		_voile(o, 3, 4, func(u: float, v: float) -> Vector3:
			return Vector3(s * 0.085 + (v - 0.5) * 0.15 * u, 0.018 + 0.012 * (1.0 - u), -0.015 + (0.13 + 0.025 * absf(sin(v * PI * 2.0 + PI / 2.0))) * u), func(_u: float, _v: float) -> Color: return Color(0.98, 0.56, 0.20))

func _pattes(av: Array, ar: Array, c: Color, bas: Color, k: float) -> void:
	for q in [["av", av], ["ar", ar]]:
		var l: Array = q[1]                 # épaule, genou, cheville, bout ; rayons
		_oo(q[0], "corps", l[0])
		_oo(q[0] + "2", q[0], l[1])
		_bb(l[0], l[1], l[4], l[5], q[0], c, k)
		_bb(l[1], l[2], l[5], l[6], q[0] + "2", c, k * 0.4)
		_bb(l[2], l[3], l[6] * 1.10, l[6] * 1.25, q[0] + "2", bas, k * 0.3)

func _cerf() -> void:
	var poil := Color(0.70, 0.46, 0.28)
	_os("cou", "corps", Vector3(0, 1.26, 0.42))
	_os("tete", "cou", Vector3(0, 1.80, 0.74))
	_os("queue", "corps", Vector3(0, 1.30, -0.62))
	_oo("oreille", "tete", Vector3(0.10, 1.95, 0.74))
	_b(Vector3(0, 1.16, 0.36), Vector3(0, 1.17, -0.10), 0.275, 0.235, "corps", poil, 0.12)
	_b(Vector3(0, 1.17, -0.10), Vector3(0, 1.19, -0.44), 0.235, 0.245, "corps", poil, 0.12)
	_b(Vector3(0, 1.28, 0.48), Vector3(0, 1.80, 0.76), 0.190, 0.108, "cou", poil, 0.10)
	_b(Vector3(0, 1.885, 0.80), Vector3(0, 1.80, 1.03), 0.135, 0.078, "tete", poil, 0.06)
	_b(Vector3(0, 1.79, 1.06), Vector3(0, 1.785, 1.10), 0.074, 0.066, "tete", BLANC, 0.03)
	_bb(Vector3(0.12, 1.96, 0.74), Vector3(0.27, 2.04, 0.69), 0.035, 0.066, "oreille", poil, 0.02, Vector3(1, 1, 0.55))
	_bb(Vector3(0.27, 2.04, 0.69), Vector3(0.35, 2.07, 0.66), 0.062, 0.018, "oreille", poil, 0.02, Vector3(1, 1, 0.55))
	_b(Vector3(0, 1.30, -0.64), Vector3(0, 1.15, -0.74), 0.070, 0.050, "queue", BLANC, 0.03)
	_pattes([Vector3(0.14, 1.02, 0.36), Vector3(0.145, 0.60, 0.37), Vector3(0.145, 0.16, 0.36), Vector3(0.145, 0.06, 0.39), 0.130, 0.060, 0.046],
		[Vector3(0.14, 1.08, -0.44), Vector3(0.155, 0.64, -0.42), Vector3(0.155, 0.16, -0.50), Vector3(0.155, 0.06, -0.47), 0.190, 0.074, 0.048], poil, Color(0.22, 0.16, 0.14), 0.07)
	_yeux("tete", Vector3(0.106, 1.905, 0.885), 0.034)
	_p("tete").boule(Vector3(0.046, 0.034, 0.030), Vector3(0, 1.812, 1.162), U, NOIR, 0.0, 10)
	var bois := Color(0.90, 0.80, 0.64)
	for s in [1.0, -1.0]:
		var m := Vector3(s, 1, 1)
		var pts := [Vector3(0.06, 1.99, 0.76), Vector3(0.13, 2.16, 0.68), Vector3(0.28, 2.34, 0.62), Vector3(0.38, 2.54, 0.66), Vector3(0.36, 2.72, 0.76)]
		for k in 4:
			_p("tete").tuyau([pts[k] * m, (pts[k] + pts[k + 1]) * 0.5 * m, pts[k + 1] * m], [0.036, 0.030, 0.025, 0.018][k], U, bois.darkened(0.25 - 0.08 * k), 0.0, 7)
		for q in [[1, Vector3(0.12, 2.24, 0.92), 0.020], [2, Vector3(0.24, 2.52, 0.80), 0.019], [3, Vector3(0.54, 2.66, 0.62), 0.016], [2, Vector3(0.42, 2.42, 0.46), 0.016]]:
			var d: Vector3 = pts[q[0]]
			var f: Vector3 = q[1]
			_p("tete").tuyau([d * m, d.lerp(f, 0.55) * m + Vector3(0, -0.02, 0), f * m], q[2], U, bois, 0.0, 6)
			_p("tete").boule(Vector3.ONE * q[2] * 1.05, f * m, U, bois, 0.0, 6)
		_p("tete").boule(Vector3.ONE * 0.019, pts[4] * m, U, bois, 0.0, 6)
		# une petite mousse et deux fleurs poussent sur les bois : elles viennent de la planète
		for k in 4:
			_p("tete").feuille(pts[2].lerp(pts[1], k * 0.2) * m, Vector3(cos(k * 2.0), 0.7, sin(k * 2.0)), 0.075, 0.045, Color(0.50, 0.70, 0.28), 0.3, U, 2)
	_p("tete").boule(Vector3.ONE * 0.028, Vector3(0.27, 2.37, 0.64), U, Color(0.98, 0.95, 0.88), 0.0, 8)

func _renard() -> void:
	var roux := Color(0.95, 0.50, 0.20)
	_os("cou", "corps", Vector3(0, 0.56, 0.28))
	_os("tete", "cou", Vector3(0, 0.68, 0.40))
	_oo("oreille", "tete", Vector3(0.09, 0.84, 0.42))
	_os("queue", "corps", Vector3(0, 0.50, -0.36))
	_os("queue2", "queue", Vector3(0, 0.50, -0.62))
	_b(Vector3(0, 0.485, 0.22), Vector3(0, 0.49, -0.22), 0.165, 0.145, "corps", roux, 0.07)
	_b(Vector3(0, 0.54, 0.30), Vector3(0, 0.67, 0.40), 0.128, 0.105, "cou", roux, 0.06)
	_b(Vector3(0, 0.755, 0.42), Vector3(0, 0.74, 0.50), 0.148, 0.110, "tete", roux, 0.05)
	_b(Vector3(0, 0.70, 0.53), Vector3(0, 0.685, 0.66), 0.076, 0.036, "tete", roux, 0.05)
	_bb(Vector3(0.095, 0.71, 0.44), Vector3(0.12, 0.69, 0.41), 0.072, 0.05, "tete", BLANC, 0.03)
	_bb(Vector3(0.095, 0.85, 0.41), Vector3(0.135, 1.03, 0.39), 0.064, 0.012, "oreille", roux, 0.025, Vector3(1, 1, 0.55))
	_b(Vector3(0, 0.50, -0.34), Vector3(0, 0.49, -0.56), 0.055, 0.118, "queue", roux, 0.05)
	_b(Vector3(0, 0.49, -0.56), Vector3(0, 0.54, -0.76), 0.118, 0.110, "queue2", roux, 0.05)
	_b(Vector3(0, 0.54, -0.76), Vector3(0, 0.62, -0.97), 0.108, 0.016, "queue2", roux, 0.04)
	_pattes([Vector3(0.085, 0.44, 0.23), Vector3(0.09, 0.25, 0.24), Vector3(0.09, 0.075, 0.23), Vector3(0.09, 0.040, 0.27), 0.084, 0.046, 0.036],
		[Vector3(0.09, 0.45, -0.22), Vector3(0.10, 0.26, -0.20), Vector3(0.10, 0.075, -0.25), Vector3(0.10, 0.040, -0.21), 0.112, 0.052, 0.036], roux, Color(0.20, 0.14, 0.14), 0.05)
	_yeux("tete", Vector3(0.082, 0.765, 0.560), 0.025)
	_p("tete").boule(Vector3(0.028, 0.022, 0.022), Vector3(0, 0.700, 0.700), U, NOIR, 0.0, 10)

## La raie du vent : une cape de ciel d'été, une constellation sur le dos, le ventre crème.
func _raie() -> void:
	var demi := func(u: float) -> Array:     # bord d'attaque et bord de fuite selon l'envergure (0 au centre, 1 au bout)
		return [1.15 - 0.42 * u - 0.75 * u * u * u + 0.10 * exp(-pow((u - 0.13) * 9.0, 2.0)), -1.02 + 0.88 * pow(u, 0.72) - 0.10 * u]
	var etoiles := []
	for k in 17:
		etoiles.append(Vector2(0.06 + 0.86 * fposmod(k * 0.618, 1.0), 0.16 + 0.70 * fposmod(k * 0.7549, 1.0)))
	for dessus in [true, false]:
		var s: Array = _p("corps")._s[0]
		var debut: int = s[0].size()
		var m := 28
		var n := 9 if dessus else 6
		for i in m + 1:
			for j in n + 1:
				var x: float = (float(i) / m) * 2.0 - 1.0
				var u := absf(x)
				var b: Array = demi.call(u)
				var v := float(j) / n
				var z := lerpf(b[0], b[1], v)
				var gonfle: float = 0.36 * pow(1.0 - u, 1.7) * pow(sin(PI * pow(v, 0.62)), 0.8) + 0.05 * sin(PI * v) * (1.0 - u)
				var y: float = gonfle * (1.0 if dessus else -0.45)
				var c := Color(0.20, 0.34, 0.58).lerp(Color(0.40, 0.66, 0.82), pow(u, 1.6)).lerp(Color(0.62, 0.86, 0.90), smoothstep(0.75, 1.0, maxf(u, absf(v - 0.5) * 1.6)) * 0.6)
				if not dessus:
					c = Color(0.95, 0.95, 0.90).lerp(Color(0.62, 0.82, 0.88), u)
				_p("corps")._sommet(s, Vector3(x * 2.35, y, z), Vector3.UP if dessus else Vector3.DOWN, Vector2.ZERO, U, 0.0, c)
		for i in m:
			for j in n:
				var k := debut + i * (n + 1) + j
				s[5].append_array([k, k + 1, k + n + 1, k + 1, k + n + 2, k + n + 1] if not dessus else [k, k + n + 1, k + 1, k + 1, k + n + 1, k + n + 2])
	for e in etoiles:                        # les étoiles du dos brillent (sorte 2)
		for c: float in [1.0, -1.0]:
			var u: float = e.x * 0.9
			var b: Array = demi.call(u)
			var v: float = e.y
			var y: float = 0.36 * pow(1.0 - u, 1.7) * pow(sin(PI * pow(v, 0.62)), 0.8) + 0.05 * sin(PI * v) * (1.0 - u)
			var t: float = 0.022 + 0.026 * fposmod(e.x * 17.0, 1.0)
			_p("corps").boule(Vector3(t, t * 0.5, t), Vector3(c * u * 2.35, y + 0.004, lerpf(b[0], b[1], v)), U, Color(0.66, 1.0, 0.92), 2.0, 6)
	for s: float in [1.0, -1.0]:
		_p("corps").tuyau([Vector3(s * 0.34, 0.0, 1.02), Vector3(s * 0.36, -0.03, 1.28), Vector3(s * 0.27, -0.08, 1.46)], 0.075, U, Color(0.24, 0.40, 0.64), 0.0, 8)
		_p("corps").boule(Vector3(0.075, 0.075, 0.075), Vector3(s * 0.27, -0.08, 1.46), U, Color(0.24, 0.40, 0.64), 0.0, 8)
	_yeux("corps", Vector3(0.47, 0.085, 0.92), 0.058)
	_p("corps").tuyau([Vector3(0, 0.03, -0.90), Vector3(0, 0.05, -1.5), Vector3(0, 0.03, -2.1)], 0.045, U, Color(0.24, 0.40, 0.64), 0.0, 7)
	_p("corps").tuyau([Vector3(0, 0.03, -2.1), Vector3(0, 0.0, -2.8), Vector3(0, 0.0, -3.4)], 0.022, U, Color(0.40, 0.66, 0.82), 0.0, 5)
	_p("corps").boule(Vector3(0.05, 0.05, 0.13), Vector3(0, 0.0, -3.45), U, Color(0.66, 1.0, 0.92), 2.0, 8)

# --- Les couleurs selon l'endroit du corps ---------------------------------------------------------------------

func _teindre(p: Vector3, n: Vector3, o: String, c: Color) -> Color:
	var x := absf(p.x)
	match espece:
		"abeille":
			if p.z < -0.045:
				return Color(0.24, 0.17, 0.15) if fposmod(-p.z - 0.045, 0.074) < 0.036 else c
		"mesange":
			if o == "tete":
				if p.y > 0.165 and p.z < 0.245: return Color(0.33, 0.53, 0.80)
				if absf(p.y - 0.128) < 0.016 and p.z > 0.08: return Color(0.17, 0.22, 0.34)
				if p.y < 0.062 and p.z > 0.15 or p.z < 0.075: return Color(0.17, 0.22, 0.34)
				return BLANC
			if n.y > 0.35: return Color(0.55, 0.66, 0.42)
			if x < 0.018 and n.y < -0.3: return Color(0.17, 0.22, 0.34)
		"lapin":
			if o.begins_with("oreille"):
				if n.z > 0.45 and p.y < 0.94: return Color(0.95, 0.70, 0.66)
				if p.y > 0.93: return c.darkened(0.45)
			elif o == "corps" and (n.y < -0.35 or n.z > 0.55 and p.z > 0.1) and p.y < 0.42: return BLANC
			elif o == "tete" and p.y > 0.60 and p.z > 0.27 and x < 0.022: return BLANC
			return c.lerp(c.darkened(0.22), smoothstep(0.3, 1.0, n.y) * 0.8) if c.b < 0.8 else c
		"canard":
			if o == "cou":
				if p.y < 0.405: return Color(0.52, 0.32, 0.22)
				if p.y < 0.440: return BLANC
				return Color(0.13, 0.44, 0.34)
			if o == "corps" and p.z > 0.10 and p.y > 0.16: return Color(0.52, 0.32, 0.22)
			if o.begins_with("aile"):
				if p.z < -0.05 and p.z > -0.13 and p.y < 0.315: return Color(0.22, 0.42, 0.82)
				if p.z < -0.03 and p.z > -0.15 and p.y < 0.330: return BLANC
				return c.lerp(Color(0.42, 0.35, 0.30), 0.8 if fposmod(p.z * 14.0 + p.y * 6.0, 1.0) < 0.35 else 0.0)
			if o == "queue": return Color(0.22, 0.18, 0.18) if n.y > 0.2 and p.z > -0.30 else BLANC
		"cerf":
			if o.begins_with("oreille"): return Color(0.95, 0.80, 0.72) if n.z > 0.4 else c.darkened(0.15)
			if o == "corps" or o in ["avg", "avd", "arg", "ard"] and p.y > 0.75:
				if n.y < -0.45 and o == "corps": return Color(0.94, 0.86, 0.74)
				if o != "corps" and x < 0.09 and n.y < 0.0: return Color(0.94, 0.86, 0.74)
				if p.z < -0.62 and p.y < 1.32: return Color(0.96, 0.90, 0.80)
				return c.darkened(0.30 * smoothstep(0.80, 1.0, n.y))
			if o == "cou" and n.z > 0.35 and n.y < 0.25: return Color(0.94, 0.86, 0.74)
			if o == "tete" and p.y < 1.775 and c != BLANC: return Color(0.94, 0.86, 0.74)
			if o.ends_with("2g") or o.ends_with("2d"): return c.lerp(c.darkened(0.45), smoothstep(0.55, 0.2, p.y)) if c.r > 0.4 else c
		"renard":
			var noir := Color(0.20, 0.14, 0.14)
			if o.begins_with("oreille"):
				if n.z > 0.45 and p.y < 0.96: return Color(0.98, 0.90, 0.82)
				if p.y > 0.93 or n.z < -0.3: return noir
			if o == "tete" and (p.y < 0.700 or p.z > 0.50 and p.y < 0.720 and x > 0.02): return BLANC
			if o == "cou" and n.z > 0.15 and n.y < 0.5 or o == "corps" and (n.y < -0.55 or p.z > 0.30 and n.y < 0.3): return BLANC
			if o == "queue2" and p.z < -0.80 + 0.03 * sin(atan2(p.x, p.y - 0.55) * 5.0): return BLANC
			if o.begins_with("av") or o.begins_with("ar"):
				if p.y < 0.24 + 0.02 * sin(p.x * 90.0): return noir
	return c

# --- Les gestes ------------------------------------------------------------------------------------------------

func _geste(quoi: int, t: float) -> Dictionary:
	var g := t * TAU
	var r := {}
	match espece:
		"papillon":
			var a := 0.45 + 0.95 * sin(g)
			r = {"corps": [Vector3(0.10 * cos(g), 0, 0), Vector3(0, -0.035 * sin(g), 0)], "aileg": [Vector3(0, 0, a)], "ailed": [Vector3(0, 0, -a)], "basg": [Vector3(0, 0, a * 0.82)], "basd": [Vector3(0, 0, -a * 0.82)]}
		"abeille":
			var a := 0.25 + 0.75 * sin(g * 3.0)
			r = {"corps": [Vector3(-0.12 + 0.05 * sin(g), 0, 0.06 * sin(g)), Vector3(0, 0.015 * sin(g), 0)], "aileg": [Vector3(0, 0, a)], "ailed": [Vector3(0, 0, -a)]}
		"mesange":                           # trois coups d'aile, puis elle plane
			var f := clampf(t / 0.70, 0.0, 1.0)
			var force := smoothstep(0.0, 0.12, t) * smoothstep(0.78, 0.62, t)
			var a := 0.12 + 0.85 * sin(f * TAU * 3.0) * force
			var b := 0.05 + 0.60 * sin(f * TAU * 3.0 - 0.9) * force
			r = {"corps": [Vector3(-0.10 * force, 0, 0), Vector3(0, -0.03 * sin(f * TAU * 3.0) * force, 0)], "aileg": [Vector3(0, 0, a)], "ailed": [Vector3(0, 0, -a)], "boutg": [Vector3(0, 0, b)], "boutd": [Vector3(0, 0, -b)],
				"tete": [Vector3(0.08 * force, 0, 0)], "queue": [Vector3(0.12 * sin(g), 0, 0)]}
		"lapin":
			if quoi == 0:                    # un bond : il se tasse, s'élance, retombe sur les pattes avant
				var h := maxf(0.0, sin(clampf((t - 0.18) / 0.62, 0.0, 1.0) * PI))
				var e := clampf((t - 0.18) / 0.62, 0.0, 1.0)
				var tasse := exp(-pow((t - 0.10) * 9.0, 2.0)) + 0.6 * exp(-pow((t - 0.88) * 9.0, 2.0))
				r = {"corps": [Vector3(lerpf(-0.42, 0.40, e) * minf(1.0, h * 1.6), 0, 0), Vector3(0, 0.30 * h - 0.05 * tasse, 0)], "arg": [Vector3(1.05 * h * (1.2 - e), 0, 0)], "ard": [Vector3(1.05 * h * (1.2 - e), 0, 0)],
					"avg": [Vector3(-0.95 * h * (0.3 + e) + 0.5 * h * (1.0 - e), 0, 0)], "avd": [Vector3(-0.85 * h * (0.3 + e) + 0.5 * h * (1.0 - e), 0, 0)],
					"tete": [Vector3(lerpf(0.20, -0.25, e) * h, 0, 0)], "oreilleg": [Vector3(-0.75 * h, 0, 0)], "oreilled": [Vector3(-0.75 * h, 0, 0)]}
			else:                            # il grignote, puis se redresse et écoute
				var d := smoothstep(0.45, 0.58, t) * smoothstep(1.0, 0.88, t)
				var m := (1.0 - d) * 0.10 * sin(g * 6.0)
				r = {"corps": [Vector3(-0.42 * d, 0, 0), Vector3(0, 0.0, 0)], "avg": [Vector3(-0.55 * d, 0, 0)], "avd": [Vector3(-0.55 * d, 0, 0)], "arg": [Vector3(0.42 * d, 0, 0)], "ard": [Vector3(0.42 * d, 0, 0)],
					"tete": [Vector3(0.62 * (1.0 - d) + m + 0.35 * d, 0.45 * d * sin(g * 2.0), 0), Vector3(0, -0.08 * (1.0 - d), 0.05 * (1.0 - d))], "oreilleg": [Vector3(-0.45 * (1.0 - d), 0.5 * d * sin(g * 2.0), 0)], "oreilled": [Vector3(-0.45 * (1.0 - d) - 0.25 * d, 0, 0)]}
		"canard":
			if quoi == 0:
				var s := sin(g)
				r = {"corps": [Vector3(0, 0.10 * s, 0.15 * s), Vector3(0, 0.018 * absf(cos(g)), 0)], "patteg": [Vector3(-0.65 * s, 0, -0.15 * s)], "patted": [Vector3(0.65 * s, 0, -0.15 * s)],
					"cou": [Vector3(0.14 * sin(g * 2.0), 0, -0.10 * s)], "tete": [Vector3(-0.14 * sin(g * 2.0), 0, 0)], "queue": [Vector3(0, 0.22 * s, 0)]}
			else:                            # il fouille l'herbe, puis s'ébroue
				var b := smoothstep(0.0, 0.12, t) * smoothstep(0.62, 0.48, t)
				var e := smoothstep(0.66, 0.74, t) * smoothstep(1.0, 0.90, t)
				var v := 0.55 * e * absf(sin(g * 5.0))
				r = {"corps": [Vector3(0.22 * b - 0.18 * e, 0, 0)], "patteg": [Vector3(-0.22 * b + 0.18 * e, 0, 0)], "patted": [Vector3(-0.22 * b + 0.18 * e, 0, 0)], "cou": [Vector3(1.30 * b, 0, 0)], "tete": [Vector3(0.35 * b + 0.12 * b * sin(g * 6.0), 0, 0)],
					"queue": [Vector3(0, 0.5 * e * sin(g * 5.0), 0)], "aileg": [Vector3(0, 0, v)], "ailed": [Vector3(0, 0, -v)]}
		"cerf", "renard":
			var renard := espece == "renard"
			if quoi == 0:
				var am := 0.52 if renard else 0.40
				for q in [["avg", 0.0], ["ard", 0.10], ["avd", 0.5], ["arg", 0.60]]:
					var f: float = g + q[1] * TAU
					r[q[0]] = [Vector3(-am * sin(f), 0, 0)]
					r[q[0].left(2) + "2" + q[0].right(1)] = [Vector3((1.05 if q[0].begins_with("ar") else 0.95) * am * 2.0 * maxf(0.0, cos(f)) * (1.0 if q[0].begins_with("ar") else 1.0), 0, 0)]
				r["corps"] = [Vector3(0.02 * sin(g * 2.0), 0.03 * sin(g), 0.02 * sin(g)), Vector3(0, (0.012 if renard else 0.022) * cos(g * 2.0), 0)]
				r["cou"] = [Vector3(0.06 * sin(g * 2.0 + 0.6) + (0.10 if renard else 0.0), 0, 0)]
				r["tete"] = [Vector3(-0.05 * sin(g * 2.0 + 0.6), 0, 0)]
				r["queue"] = [Vector3(-0.05, 0.22 * sin(g), 0)]
				r["queue2"] = [Vector3(0, 0.30 * sin(g - 0.8), 0)]
			elif renard:                     # assis, la queue qui balaie, la tête qui écoute
				var regard := 0.55 * sin(g) * smoothstep(0.2, 0.5, absf(sin(g)))
				r = {"corps": [Vector3(-0.50, 0, 0), Vector3(0, -0.205, 0)], "avg": [Vector3(0.50, 0, 0)], "avd": [Vector3(0.50, 0, 0)], "arg": [Vector3(-0.80, 0, 0)], "ard": [Vector3(-0.80, 0, 0)], "ar2g": [Vector3(1.85, 0, 0)], "ar2d": [Vector3(1.85, 0, 0)],
					"cou": [Vector3(0.12, regard * 0.5, 0)], "tete": [Vector3(0.36 + 0.05 * sin(g * 2.0), regard * 0.6, 0.12 * sin(g + 1.0))], "oreilleg": [Vector3(0, 0, 0.14 * maxf(0.0, sin(g * 3.0)))],
					"queue": [Vector3(0.40, 0.85 + 0.25 * sin(g), 0)], "queue2": [Vector3(0.05, 0.75 + 0.35 * sin(g - 0.7), 0)]}
			else:                            # il broute, puis relève la tête et regarde autour de lui
				var h := smoothstep(0.55, 0.70, t) * smoothstep(1.0, 0.86, t)
				var b := 1.0 - h
				r = {"corps": [Vector3(0.05 * b, 0, 0), Vector3(0, -0.03 * b, 0)], "avg": [Vector3(-0.22 * b - 0.05 * b, 0, 0)], "avd": [Vector3(0.10 * b - 0.05 * b, 0, 0)], "arg": [Vector3(-0.05 * b, 0, 0)], "ard": [Vector3(-0.05 * b, 0, 0)],
					"cou": [Vector3(1.72 * b, 0.45 * h * sin((t - 0.55) / 0.45 * TAU), 0)], "tete": [Vector3(0.10 * b + 0.07 * b * sin(g * 8.0), 0.2 * h * sin((t - 0.55) / 0.45 * TAU), 0)],
					"oreilleg": [Vector3(0, 0, 0.35 * maxf(0.0, sin(g * 4.0)))], "oreilled": [Vector3(0, 0, -0.35 * maxf(0.0, sin(g * 3.0)))], "queue": [Vector3(0.5 * maxf(0.0, sin(g * 4.0)), 0, 0)]}
	return r

func _repere_os(nom: String, g: Dictionary, faits: Dictionary) -> Transform3D:
	if faits.has(nom):
		return faits[nom]
	var parent := Transform3D.IDENTITY if os[nom][0] == "" else _repere_os(os[nom][0], g, faits)
	var pivot: Vector3 = os[nom][1]
	if nom == "corps":                       # il s'assoit ou se penche autour des hanches
		pivot = {"cerf": Vector3(0, 1.1, -0.44), "renard": Vector3(0, 0.45, -0.22), "lapin": Vector3(0, 0.12, -0.12), "canard": Vector3(0, 0.18, 0)}.get(espece, Vector3.ZERO)
	var q: Array = g.get(nom, [])
	var rot: Vector3 = q[0] if q.size() > 0 else Vector3.ZERO
	var dec: Vector3 = q[1] if q.size() > 1 else Vector3.ZERO
	faits[nom] = parent * Transform3D(Basis.from_euler(rot), pivot + dec) * Transform3D(Basis.IDENTITY, -pivot)
	return faits[nom]

# --- La sculpture ----------------------------------------------------------------------------------------------

func _dist(q: Array, p: Vector3) -> float:
	var a: Vector3 = q[0]
	var plat: Vector3 = q[7]
	var ab: Vector3 = q[1] - a
	var l := ab.length_squared()
	var h := clampf((p - a).dot(ab) / l, 0.0, 1.0) if l > 1e-9 else 0.0
	var e := p - a - ab * h
	if plat != Vector3.ONE:
		e /= plat
	return (e.length() - lerpf(q[2], q[3], h)) * minf(plat.x, minf(plat.y, plat.z))

func _champ(p: Vector3) -> float:
	var res := 1e9
	for q in bouts:
		var d := _dist(q, p)
		var k: float = q[6]
		if absf(d - res) >= k:
			res = minf(res, d)
		else:
			var h := (k - absf(d - res)) / k
			res = minf(res, d) - h * h * k * 0.25
	return res

func _pente(p: Vector3, e: float) -> Vector3:
	return Vector3(_champ(p + Vector3(e, 0, 0)) - _champ(p - Vector3(e, 0, 0)), _champ(p + Vector3(0, e, 0)) - _champ(p - Vector3(0, e, 0)), _champ(p + Vector3(0, 0, e)) - _champ(p - Vector3(0, 0, e))) / (2.0 * e)

## Renvoie [points, normales, couleurs, poids (par point : [os, part]…), triangles].
func _sculpter(pas: float, voulu: int) -> Array:
	var bo := AABB(bouts[0][0], Vector3.ZERO)
	for q in bouts:
		for i in 2:
			var r: Vector3 = Vector3.ONE * (q[2 + i] + pas * 2.0)
			bo = bo.merge(AABB(q[i] - r, r * 2.0))
	var nx := int(bo.size.x / pas) + 2
	var ny := int(bo.size.y / pas) + 2
	var nz := int(bo.size.z / pas) + 2
	var o := bo.position
	var f := PackedFloat32Array()
	f.resize(nx * ny * nz)
	const B := 4
	for bx in range(0, nx, B):
		for by in range(0, ny, B):
			for bz in range(0, nz, B):
				var d := _champ(o + Vector3(bx + 1.5, by + 1.5, bz + 1.5) * pas)
				var loin := absf(d) > pas * 4.5
				for x in range(bx, mini(nx, bx + B)):
					for y in range(by, mini(ny, by + B)):
						for z in range(bz, mini(nz, bz + B)):
							f[(x * ny + y) * nz + z] = d if loin else _champ(o + Vector3(x, y, z) * pas)
	var numero := {}
	var pts := PackedVector3Array()
	var dx := ny * nz
	var coins := [0, 1, nz, nz + 1, dx, dx + 1, dx + nz, dx + nz + 1]
	var place := [Vector3(0, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(0, 1, 1), Vector3(1, 0, 0), Vector3(1, 0, 1), Vector3(1, 1, 0), Vector3(1, 1, 1)]
	var aretes := [[0, 1], [2, 3], [4, 5], [6, 7], [0, 2], [1, 3], [4, 6], [5, 7], [0, 4], [1, 5], [2, 6], [3, 7]]
	for x in nx - 1:
		for y in ny - 1:
			for z in nz - 1:
				var i := x * dx + y * nz + z
				var dedans := 0
				for c in coins:
					dedans += 1 if f[i + c] < 0.0 else 0
				if dedans == 0 or dedans == 8:
					continue
				var somme := Vector3.ZERO
				var n := 0
				for a in aretes:
					var u := f[i + coins[a[0]]]
					var v := f[i + coins[a[1]]]
					if (u < 0.0) != (v < 0.0):
						somme += place[a[0]].lerp(place[a[1]], u / (u - v))
						n += 1
				var p := o + (Vector3(x, y, z) + somme / n) * pas
				for tour in 3:                # on ramène le point pile sur la peau
					var g := _pente(p, pas * 0.2)
					p -= g * _champ(p) / maxf(0.3, g.length_squared())
				numero[i] = pts.size()
				pts.append(p)
	var idx := PackedInt32Array()
	for x in range(1, nx - 1):
		for y in range(1, ny - 1):
			for z in range(1, nz - 1):
				var i := x * dx + y * nz + z
				var u := f[i] < 0.0
				for a in [[dx, nz, 1], [nz, 1, dx], [1, dx, nz]]:
					if (f[i + a[0]] < 0.0) == u:
						continue
					var q: Array = [i, i - a[1], i - a[1] - a[2], i - a[2]].map(func(c): return numero.get(c, -1))
					if q.has(-1):
						continue
					if u:
						q.reverse()
					idx.append_array([q[0], q[1], q[2], q[0], q[2], q[3]])
	var normales := PackedVector3Array()
	for p in pts:
		normales.append(_pente(p, pas * 0.35).normalized())
	if idx.size() / 3 > voulu:               # on allège sans abîmer la forme
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = pts
		t[Mesh.ARRAY_NORMAL] = normales
		t[Mesh.ARRAY_INDEX] = idx
		var im := ImporterMesh.new()
		im.add_surface(Mesh.PRIMITIVE_TRIANGLES, t)
		im.generate_lods(60.0, 25.0, [])
		var mieux := idx
		for k in im.get_surface_lod_count(0):
			var l := im.get_surface_lod_indices(0, k)
			if absi(l.size() - voulu * 3) < absi(mieux.size() - voulu * 3):
				mieux = l
		idx = mieux
	var neuf := {}
	var res := [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), [], PackedInt32Array()]
	for i in idx:
		if not neuf.has(i):
			neuf[i] = res[0].size()
			res[0].append(pts[i])
			res[1].append(normales[i])
			_habiller(pts[i], normales[i], pas, res)
		res[4].append(neuf[i])
	return res

## Couleur et os d'un point de la peau : ceux des morceaux les plus proches.
func _habiller(p: Vector3, n: Vector3, pas: float, res: Array) -> void:
	var poids := {}
	var total := 0.0
	var pres := 1e9
	var c := Color.BLACK
	var o := ""
	for q in bouts:
		var d := _dist(q, p)
		if d < pres:
			pres = d
			c = q[5]
			o = q[4]
	for q in bouts:
		var w := exp(-(_dist(q, p) - pres) / (pas * 1.1))
		if w > 0.02:
			poids[q[4]] = maxf(poids.get(q[4], 0.0), w)
	for k in poids:
		total += poids[k]
	var liste := []
	for k in poids:
		liste.append([k, poids[k] / total])
	res[2].append(_teindre(p, n, o, c))
	res[3].append(liste)

func _ecrire(nom: String) -> void:
	var r: Array = REGLAGES[nom]
	var s: Array = _sculpter(r[0], r[1]) if r[1] > 0 else [PackedVector3Array(), PackedVector3Array(), PackedColorArray(), [], PackedInt32Array()]
	var pate: int = s[4].size() / 3
	var brille := PackedFloat32Array()
	brille.resize(s[0].size())
	for o in pieces:
		var m: Array = pieces[o]._s[0]
		var debut: int = s[0].size()
		for k in m[0].size():
			s[0].append(m[0][k])
			s[1].append(m[1][k])
			s[2].append(m[4][k])
			s[3].append([[o, 1.0]])
			brille.append(1.0 if m[3][k].y > 1.5 else 0.0)
		for i in m[5]:
			s[4].append(debut + i)
	var nb: int = s[0].size()
	if nom == "raie":                        # normales recalculées : la cape est tissée à la main
		var somme := {}
		for i in range(0, s[4].size(), 3):
			var n: Vector3 = (s[0][s[4][i + 2]] - s[0][s[4][i]]).cross(s[0][s[4][i + 1]] - s[0][s[4][i]])
			for j in 3:
				somme[s[4][i + j]] = somme.get(s[4][i + j], Vector3.ZERO) + n
		for k in nb:
			s[1][k] = somme.get(k, Vector3.UP).normalized()
	var image := Image.create(nb, IMAGES * 2, false, Image.FORMAT_RGBAH)
	var tourne := Basis(Vector3.UP, PI)
	for quoi in 2:
		for y in IMAGES:
			var t := float(y) / IMAGES
			var g := _geste(quoi, t)
			var faits := {}
			for x in nb:
				var p := Vector3.ZERO
				if nom == "raie":
					p = s[0][x]
					var u := absf(p.x) / 2.35
					p.y += (0.62 * sin(t * TAU - u * 1.9) - 0.10) * pow(u, 1.35) * 1.25 + 0.05 * sin(t * TAU + 2.2)
					p.x *= 1.0 - 0.10 * pow(absf(sin(t * TAU - u * 1.9)), 2.0) * u
					if p.z < -0.9:
						p.y += 0.10 * (-p.z - 0.9) * sin(t * TAU + p.z * 1.3)
						p.x += 0.07 * (-p.z - 0.9) * sin(t * TAU + p.z * 1.1 + 1.0)
				else:
					for w in s[3][x]:
						p += _repere_os(w[0], g, faits) * s[0][x] * w[1]
				p = tourne * p
				image.set_pixel(x, y + quoi * IMAGES, Color(p.x, p.y, p.z, 1.0))
	var uv := PackedVector2Array()
	for k in nb:
		uv.append(Vector2(k, brille[k]))
		s[0][k] = tourne * s[0][k]
		s[1][k] = tourne * s[1][k]
	var a := []
	a.resize(Mesh.ARRAY_MAX)
	a[Mesh.ARRAY_VERTEX] = s[0]
	a[Mesh.ARRAY_NORMAL] = s[1]
	a[Mesh.ARRAY_COLOR] = s[2]
	a[Mesh.ARRAY_TEX_UV2] = uv
	a[Mesh.ARRAY_INDEX] = s[4]
	var maille := ArrayMesh.new()
	maille.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
	ResourceSaver.save(maille, "res://modeles/%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(ImageTexture.create_from_image(image), "res://modeles/%s_gestes.res" % nom, ResourceSaver.FLAG_COMPRESS)
	print("%s : %d triangles (dont %d de pâte), %d sommets, %s" % [nom, s[4].size() / 3, pate, nb, maille.get_aabb()])
