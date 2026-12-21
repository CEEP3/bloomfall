## Les dix véhicules du garage, dans l'ordre de Economie.VEHICULES : châssis, roues et pièces qui tournent, à part.
## L'avant est vers -z, le sol à y = 0, Pousse est assis en (0, assise, 0). Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const CREME := Color(0.96, 0.94, 0.88)
const ACIER := Color(0.52, 0.56, 0.62)
const BLEU := Color(0.36, 0.68, 0.92)
const JAUNE := Color(1.0, 0.80, 0.30)
const CUIR := Color(0.55, 0.36, 0.26)
const PHARE := Color(1.0, 0.90, 0.62)
const ROUGE := Color(1.0, 0.25, 0.18)
const U := A.UNIE
var a: A

func _init() -> void:
	for nom in ["roue_fine", "roue_velo", "roue_crampons", "roue_route", "galet", "helice", "foret", "chenille",
			"vehicule_0", "vehicule_1", "vehicule_2", "vehicule_3", "vehicule_4", "vehicule_5", "vehicule_6", "vehicule_7", "vehicule_8", "vehicule_9"]:
		a = A.new()
		a.ombre_sol = false
		a.base = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)      # dessiné face à +z, retourné vers -z
		call("_" + nom)
		a.ecrire(nom)
	quit()

# --- Pièces qui tournent (rayon 1 pour les roues, autour de l'axe x) ------------------------------------------

func _pneu(large: float, epais: float, flanc := 0.0) -> void:
	var l := large / 2.0
	a.tour([Vector2(1.0 - epais, -l), Vector2(1.0 - epais * 0.45, -l * 1.04), Vector2(1.0 - 0.05, -l * 0.80), Vector2(1.0, -l * 0.45), Vector2(1.0, l * 0.45), Vector2(0.95, l * 0.80), Vector2(1.0 - epais * 0.45, l * 1.04), Vector2(1.0 - epais, l)],
		Vector3.ZERO, U, Color(0.23, 0.24, 0.27), 0.0, 30, Vector3(0, 0, 90))

func _jante(r: float, large: float, c: Color, trous: int) -> void:
	var l := large / 2.0
	a.tour([Vector2(r, -l), Vector2(r * 1.03, -l * 0.9), Vector2(r * 1.03, l * 0.9), Vector2(r, l), Vector2(r * 0.84, l * 0.72), Vector2(r * 0.30, l * 0.85), Vector2(r * 0.22, l * 1.12), Vector2(0, l * 1.15)], Vector3.ZERO, U, c, 3.0, 26, Vector3(0, 0, 90))
	a.tour([Vector2(0, -l * 1.15), Vector2(r * 0.22, -l * 1.12), Vector2(r * 0.30, -l * 0.85), Vector2(r * 0.84, -l * 0.72), Vector2(r, -l)], Vector3.ZERO, U, c, 3.0, 26, Vector3(0, 0, 90))
	for k in trous:
		var u := k * TAU / trous
		for s in [-1.0, 1.0]:
			a.boule(Vector3(0.03, r * 0.13, r * 0.13), Vector3(s * l * 0.80, cos(u) * r * 0.57, sin(u) * r * 0.57), U, Color(0.12, 0.13, 0.16), 0.0, 10)

func _roue_fine() -> void:
	_pneu(0.55, 0.32)
	_jante(0.70, 0.50, CREME, 0)

func _roue_velo() -> void:
	_pneu(0.20, 0.13)
	a.tour([Vector2(0.80, -0.06), Vector2(0.88, -0.08), Vector2(0.88, 0.08), Vector2(0.80, 0.06), Vector2(0.80, -0.06)], Vector3.ZERO, U, CREME, 3.0, 30, Vector3(0, 0, 90))
	a.tuyau([Vector3(-0.14, 0, 0), Vector3(0.14, 0, 0)], 0.11, U, A.ORANGE, 3.0, 12)
	for k in 14:
		var u := k * TAU / 14.0
		a.tuyau([Vector3(0.09 * (1 if k % 2 else -1), cos(u) * 0.1, sin(u) * 0.1), Vector3(0, cos(u + 0.12) * 0.84, sin(u + 0.12) * 0.84)], 0.013, U, ACIER, 3.0, 4)

func _crampons(large: float, n: int, haut: float) -> void:
	for k in n:
		var u := k * TAU / n
		for s in [-1.0, 1.0]:
			var g := u + (0.0 if s > 0.0 else PI / n)
			a.brique(Vector3(large * 0.50, haut * 2.0, TAU / n * 0.42), Vector3(s * large * 0.23, cos(g) * 0.985, sin(g) * 0.985), U, Color(0.19, 0.20, 0.23), 0.0, Vector3(rad_to_deg(g), s * 16.0, 0))

func _roue_crampons() -> void:
	_pneu(0.78, 0.44)
	_crampons(0.78, 15, 0.05)
	_jante(0.57, 0.62, A.ORANGE, 6)

func _roue_route() -> void:
	_pneu(0.66, 0.38)
	for x in [-0.12, 0.12]:
		a.tour([Vector2(0.99, -0.02), Vector2(1.012, -0.015), Vector2(1.012, 0.015), Vector2(0.99, 0.02)], Vector3(x, 0, 0), U, Color(0.14, 0.15, 0.17), 0.0, 30, Vector3(0, 0, 90))
	_jante(0.62, 0.60, CREME, 8)

func _galet() -> void:
	a.tour([Vector2(0, -0.34), Vector2(0.4, -0.34), Vector2(0.55, -0.26), Vector2(0.94, -0.26), Vector2(1.0, -0.2), Vector2(1.0, 0.2), Vector2(0.94, 0.26), Vector2(0.55, 0.26), Vector2(0.4, 0.34), Vector2(0, 0.34)], Vector3.ZERO, U, ACIER, 3.0, 22, Vector3(0, 0, 90))
	for k in 5:
		for s in [-1.0, 1.0]:
			a.boule(Vector3(0.05, 0.13, 0.13), Vector3(s * 0.26, cos(k * 1.2566) * 0.68, sin(k * 1.2566) * 0.68), U, A.SOMBRE, 0.0, 8)

## Une hélice de rayon 1, autour de l'axe z.
func _helice() -> void:
	a.boule(Vector3(0.17, 0.17, 0.26), Vector3.ZERO, U, A.ORANGE, 3.0, 16)
	for k in 5:
		var g := a.base
		a.base = a.base * Transform3D(Basis(Vector3.BACK, k * TAU / 5.0), Vector3.ZERO)
		var lignes := []
		for i in 6:
			var u := i / 5.0
			var l := lerpf(0.11, 0.21, sin(u * PI * 0.7))
			var t := lerpf(0.95, 0.40, u)
			lignes.append([Vector3(-cos(t) * l, 0.12 + u * 0.86, -sin(t) * l), Vector3(0, 0.12 + u * 0.86, 0.02), Vector3(cos(t) * l, 0.12 + u * 0.86, sin(t) * l)])
		a.nappe(lignes, U, CREME, 3.0)
		a.base = g

## Le foret : un cône et sa vis, la pointe vers -z ; base de rayon 1 en z = 0, long de 2.4.
func _foret() -> void:
	a.tour([Vector2(0.0, 0.0), Vector2(0.86, 0.0), Vector2(0.92, 0.10), Vector2(0.80, 0.4), Vector2(0.42, 1.55), Vector2(0.10, 2.32), Vector2(0.0, 2.42)], Vector3.ZERO, A.METAL, ACIER, 3.0, 26, Vector3(90, 0, 0))
	var bord := []
	var pied := []
	var n := 72
	for k in n + 1:
		var u := float(k) / n
		var g := u * TAU * 3.2
		var r := lerpf(0.84, 0.10, u)
		pied.append(Vector3(cos(g) * r * 0.9, sin(g) * r * 0.9, 0.12 + u * 2.18))
		bord.append(Vector3(cos(g) * (r + 0.17), sin(g) * (r + 0.17), 0.20 + u * 2.18))
	a.nappe([pied, bord], U, A.ORANGE, 3.0)
	a.tuyau(bord, 0.03, U, A.ORANGE, 3.0, 5)

## Une chenille complète, sans ses galets : 3,2 m de long, 0,5 m de large, centrée en x = 0.
func _chenille() -> void:
	var n := 38
	var tour := 2.0 * 2.3 + TAU * 0.42
	for k in n:
		var s := k * tour / n
		var p := Vector3.ZERO
		var g := 0.0
		if s < 2.3: p = Vector3(0, 0.87, -1.15 + s)
		elif s < 2.3 + PI * 0.42:
			g = (s - 2.3) / 0.42
			p = Vector3(0, 0.45 + cos(g) * 0.42, 1.15 + sin(g) * 0.42)
		elif s < 4.6 + PI * 0.42:
			g = PI
			p = Vector3(0, 0.03, 1.15 - (s - 2.3 - PI * 0.42))
		else:
			g = PI + (s - 4.6 - PI * 0.42) / 0.42
			p = Vector3(0, 0.45 + cos(g) * 0.42, -1.15 + sin(g) * 0.42)
		a.brique(Vector3(0.52, 0.07, tour / n * 0.86), p, U, Color(0.25, 0.26, 0.29), 0.0, Vector3(rad_to_deg(g), 0, 0))
		a.brique(Vector3(0.46, 0.07, 0.045), p + Vector3(0, cos(g) * 0.045, sin(g) * 0.045), U, Color(0.16, 0.17, 0.19), 0.0, Vector3(rad_to_deg(g), 0, 0))

# --- Pièces communes -------------------------------------------------------------------------------------------

func _phare(p: Vector3, r := 0.11, c := PHARE) -> void:
	a.tour([Vector2(r * 0.55, -r * 0.9), Vector2(r * 1.15, -r * 0.2), Vector2(r * 1.25, r * 0.15), Vector2(r * 1.05, r * 0.2)], p, U, CREME, 3.0, 16, Vector3(90, 0, 0))
	a.tour([Vector2(r * 1.05, r * 0.1), Vector2(r * 0.6, r * 0.32), Vector2(0, r * 0.4)], p, U, c, 2.0, 16, Vector3(90, 0, 0))

## Une citerne couchée le long de x (ou de z), avec ses sangles et sa jauge.
func _cuve(p: Vector3, r: float, l: float, le_long_z := false, c := BLEU) -> void:
	var rot := Vector3(90, 0, 0) if le_long_z else Vector3(0, 0, 90)
	var h := l / 2.0
	a.tour([Vector2(0, -h), Vector2(r * 0.55, -h + r * 0.05), Vector2(r * 0.88, -h + r * 0.22), Vector2(r, -h + r * 0.5), Vector2(r, h - r * 0.5), Vector2(r * 0.88, h - r * 0.22), Vector2(r * 0.55, h - r * 0.05), Vector2(0, h)], p, U, c, 3.0, 28, rot)
	for s in ([-0.27, 0.27] if l < 2.5 else [-0.33, 0.0, 0.33]):
		var o: Vector3 = p + (Vector3(0, 0, s * l) if le_long_z else Vector3(s * l, 0, 0))
		a.tour([Vector2(r * 0.99, -0.055), Vector2(r * 1.045, -0.05), Vector2(r * 1.045, 0.05), Vector2(r * 0.99, 0.055)], o, U, CREME, 3.0, 28, rot)
	a.tour([Vector2(r * 0.30, 0), Vector2(r * 0.30, r * 0.16), Vector2(r * 0.36, r * 0.18), Vector2(r * 0.34, r * 0.28), Vector2(0, r * 0.30)], p + Vector3(0, r * 0.96, 0), U, A.SOMBRE, 3.0, 16)

func _siege(p: Vector3, l := 0.62, c := CUIR) -> void:
	a.rond(Vector3(l, 0.16, 0.60), 0.07, p, U, c)
	a.rond(Vector3(l, 0.62, 0.15), 0.07, p + Vector3(0, 0.34, -0.31), U, c, 0.0, Vector3(-9, 0, 0))

func _volant(p: Vector3, penche := -55.0) -> void:
	var g := a.base
	a.base = a.base * Transform3D(Basis.from_euler(Vector3(deg_to_rad(-penche), 0, 0)), p)
	a.tour([Vector2(0.20, -0.02), Vector2(0.235, 0.0), Vector2(0.20, 0.02), Vector2(0.17, 0.0), Vector2(0.20, -0.02)], Vector3.ZERO, U, A.SOMBRE, 0.0, 22)
	a.tuyau([Vector3(-0.18, 0, 0), Vector3(0.18, 0, 0)], 0.022, U, ACIER, 3.0, 6)
	a.tuyau([Vector3(0, 0, 0), Vector3(0, -0.42, 0)], 0.028, U, ACIER, 3.0, 8)
	a.base = g

func _guidon(p: Vector3, l := 0.42) -> void:
	a.tuyau([p + Vector3(-l, 0.05, -0.12), p + Vector3(-l * 0.5, 0.05, 0), p, p + Vector3(l * 0.5, 0.05, 0), p + Vector3(l, 0.05, -0.12)], 0.028, U, ACIER, 3.0, 8)
	for s in [-1.0, 1.0]:
		a.tuyau([p + Vector3(s * l, 0.05, -0.13), p + Vector3(s * l * 0.70, 0.05, -0.05)], 0.045, U, A.SOMBRE, 0.0, 10)

## Une aile de roue : un arceau de tôle arrondie au-dessus de la roue.
func _aile(x: float, y: float, z: float, r: float, large: float, c: Color, de := 20.0, fi := 160.0) -> void:
	a.tour([Vector2(r, -large / 2), Vector2(r + 0.05, -large * 0.42), Vector2(r + 0.07, 0), Vector2(r + 0.05, large * 0.42), Vector2(r, large / 2)], Vector3(x, y, z), U, c, 3.0, 28, Vector3(0, 0, 90), de - 90.0, fi - 90.0)

func _pot(p: Vector3, t := 1.0) -> void:
	a.tour([Vector2(0.09 * t, 0), Vector2(0.13 * t, 0.17 * t), Vector2(0.10 * t, 0.17 * t)], p, U, Color(0.90, 0.52, 0.34), 0.0, 14)
	for k in 6:
		a.feuille(p + Vector3(0, 0.15 * t, 0), Vector3(cos(k * 1.05) * 0.6, 1, sin(k * 1.05) * 0.6), 0.26 * t, 0.09 * t, Color(0.45, 0.72, 0.25), 0.3)
	a.boule(Vector3.ONE * 0.045 * t, p + Vector3(0, 0.40 * t, 0), U, JAUNE, 0.0, 8)

## Une rampe d'arrosage avec ses buses.
func _rampe(p: Vector3, l: float, n: int) -> void:
	a.tuyau([p - Vector3(l / 2, 0, 0), p + Vector3(l / 2, 0, 0)], 0.045, U, ACIER, 3.0, 8)
	for k in n:
		var x := lerpf(-l / 2 + 0.08, l / 2 - 0.08, k / (n - 1.0))
		a.tour([Vector2(0.085, -0.20), Vector2(0.09, -0.16), Vector2(0.035, -0.04), Vector2(0.035, 0.0)], p + Vector3(x, 0, 0), U, A.ORANGE, 3.0, 12)

func _feux_arriere(x: float, y: float, z: float) -> void:
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.18, 0.09, 0.05), 0.02, Vector3(s * x, y, z), U, ROUGE, 2.0)

## Une verrière : bulle de verre et son cadre.
func _bulle(p: Vector3, r: Vector3, de := -90.0, a_ := 270.0) -> void:
	var g := a.base
	a.base = a.base * Transform3D(Basis.from_scale(r), p)
	var profil := []
	for k in 9:
		var u := k / 8.0 * PI / 2.0
		profil.append(Vector2(cos(u) if k < 8 else 0.0, sin(u)))
	a.tour(profil, Vector3.ZERO, U, Color.WHITE, 0.0, 28, Vector3.ZERO, de, a_, true)
	a.base = g

# --- Les véhicules (l'avant est +z ici, retourné à l'écriture) ----------------------------------------------------

## 0. La trottinette : plateau de bois, panier de graines.
func _vehicule_0() -> void:
	a.rond(Vector3(0.50, 0.09, 1.22), 0.04, Vector3(0, 0.25, -0.02), A.BOIS, A.MIEL, 0.0)
	a.rond(Vector3(0.54, 0.05, 1.26), 0.02, Vector3(0, 0.20, -0.02), U, A.ORANGE, 3.0)
	a.tuyau([Vector3(0, 0.22, 0.55), Vector3(0, 0.36, 0.74), Vector3(0, 0.95, 0.70), Vector3(0, 1.58, 0.60)], 0.042, U, ACIER, 3.0, 12)
	a.tuyau([Vector3(0, 0.45, 0.74), Vector3(0, 0.98, 0.69)], 0.062, U, A.ORANGE, 3.0, 14)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(0, 0.42, 0.76), Vector3(s * 0.09, 0.40, 0.76), Vector3(s * 0.09, 0.2, 0.76)], 0.022, U, ACIER, 3.0, 6)
		a.tuyau([Vector3(s * 0.09, 0.22, -0.55), Vector3(s * 0.09, 0.2, -0.75)], 0.022, U, ACIER, 3.0, 6)
	_guidon(Vector3(0, 1.60, 0.60), 0.40)
	_aile(0, 0.2, -0.75, 0.25, 0.16, A.ORANGE, 60, 170)
	_phare(Vector3(0, 1.36, 0.72), 0.085)
	a.rond(Vector3(0.40, 0.24, 0.26), 0.05, Vector3(0, 1.10, 0.86), U, A.TURQUOISE, 3.0)
	_pot(Vector3(-0.09, 1.14, 0.86), 0.8)
	_pot(Vector3(0.10, 1.12, 0.86), 0.65)
	a.rond(Vector3(0.10, 0.05, 0.04), 0.015, Vector3(0, 0.42, -0.98), U, ROUGE, 2.0)

## 1. Le triporteur : une citerne entre les deux roues avant, un cadre, une selle.
func _vehicule_1() -> void:
	_cuve(Vector3(0, 0.98, 0.80), 0.46, 0.98)
	a.rond(Vector3(1.0, 0.09, 0.95), 0.03, Vector3(0, 0.50, 0.78), A.BOIS, A.NOYER)
	a.tuyau([Vector3(-0.62, 0.42, 0.75), Vector3(0.62, 0.42, 0.75)], 0.045, U, ACIER, 3.0, 8)
	for s in [-1.0, 1.0]:
		_aile(s * 0.62, 0.42, 0.75, 0.47, 0.17, A.ORANGE, 15, 150)
		a.tuyau([Vector3(s * 0.14, 0.45, -0.95), Vector3(s * 0.14, 0.42, -1.02)], 0.03, U, ACIER, 3.0, 6)
		a.tuyau([Vector3(0, 0.62, 0.05), Vector3(s * 0.13, 0.52, -0.5), Vector3(s * 0.13, 0.42, -1.0)], 0.035, U, A.ORANGE, 3.0, 8)
		a.tuyau([Vector3(0, 0.72, -0.35), Vector3(s * 0.13, 0.62, -0.7), Vector3(s * 0.13, 0.42, -1.0)], 0.025, U, A.ORANGE, 3.0, 8)
	a.tuyau([Vector3(0, 0.50, 0.42), Vector3(0, 0.52, 0.0), Vector3(0, 0.62, -0.25)], 0.055, U, A.ORANGE, 3.0, 12)
	a.tuyau([Vector3(0, 0.55, -0.15), Vector3(0, 0.74, -0.08)], 0.04, U, ACIER, 3.0, 8)
	a.rond(Vector3(0.44, 0.13, 0.50), 0.06, Vector3(0, 0.76, -0.06), U, CUIR)
	a.tuyau([Vector3(0, 0.55, 0.38), Vector3(0, 1.30, 0.34)], 0.035, U, ACIER, 3.0, 8)
	_guidon(Vector3(0, 1.32, 0.34), 0.46)
	a.tuyau([Vector3(-0.17, 0.50, 0.12), Vector3(0.17, 0.50, 0.12)], 0.03, U, ACIER, 3.0, 8)      # le pédalier
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.18, 0.50, 0.12), Vector3(s * 0.20, 0.50 + s * 0.17, 0.12)], 0.022, U, ACIER, 3.0, 6)
		a.rond(Vector3(0.14, 0.04, 0.10), 0.015, Vector3(s * 0.27, 0.50 + s * 0.17, 0.12), U, A.SOMBRE)
	_aile(0, 0.42, -1.0, 0.47, 0.17, A.ORANGE, 40, 175)
	a.rond(Vector3(0.52, 0.32, 0.42), 0.05, Vector3(0, 1.08, -1.02), A.BOIS, A.MIEL)
	for k in 3:
		_pot(Vector3(-0.15 + k * 0.15, 1.18, -1.02 + 0.05 * (k % 2)), 0.75)
	_phare(Vector3(0, 0.98, 1.34), 0.10)
	a.tuyau([Vector3(0, 0.72, 1.20), Vector3(0, 0.90, 1.40), Vector3(0, 1.18, 1.50)], 0.035, U, ACIER, 3.0, 8)

## 2. Le quad.
func _vehicule_2() -> void:
	a.rond(Vector3(0.50, 0.26, 1.7), 0.09, Vector3(0, 0.52, 0), U, A.SOMBRE, 3.0)
	a.rond(Vector3(0.54, 0.34, 0.90), 0.14, Vector3(0, 0.76, 0.52), U, A.ORANGE, 3.0, Vector3(8, 0, 0))
	a.rond(Vector3(0.36, 0.20, 0.34), 0.08, Vector3(0, 0.90, 0.98), U, CREME, 3.0, Vector3(16, 0, 0))
	for z in [0.75, -0.75]:
		for s in [-1.0, 1.0]:
			_aile(s * 0.68, 0.42, z, 0.50, 0.46, A.ORANGE, 28, 152)
			a.tuyau([Vector3(s * 0.22, 0.62, z * 0.75), Vector3(s * 0.55, 0.44, z)], 0.035, U, ACIER, 3.0, 8)
			a.tuyau([Vector3(s * 0.24, 0.80, z * 0.86), Vector3(s * 0.50, 0.50, z)], 0.055, U, JAUNE, 3.0, 8)     # l'amortisseur
		a.tuyau([Vector3(-0.66, 0.42, z), Vector3(0.66, 0.42, z)], 0.04, U, ACIER, 3.0, 8)
	a.rond(Vector3(0.46, 0.18, 0.86), 0.08, Vector3(0, 0.84, -0.18), U, CUIR)
	a.tuyau([Vector3(0, 0.80, 0.50), Vector3(0, 1.18, 0.36)], 0.04, U, ACIER, 3.0, 8)
	_guidon(Vector3(0, 1.18, 0.36), 0.44)
	_cuve(Vector3(0, 1.16, -0.92), 0.30, 0.98)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.40, 0.90, -0.55), Vector3(s * 0.40, 0.93, -1.25)], 0.025, U, A.SOMBRE, 3.0, 6)
		_phare(Vector3(s * 0.20, 0.74, 1.10), 0.10)
	a.tuyau([Vector3(-0.42, 0.52, 1.02), Vector3(-0.34, 0.60, 1.26), Vector3(0.34, 0.60, 1.26), Vector3(0.42, 0.52, 1.02)], 0.035, U, ACIER, 3.0, 8)
	for k in 4:
		a.tuyau([Vector3(-0.33 + k * 0.22, 1.05, 0.62), Vector3(-0.33 + k * 0.22, 1.02, 1.08)], 0.016, U, A.SOMBRE, 3.0, 5)
	_feux_arriere(0.36, 0.80, -1.22)

## 3. Le tracteur : capot rond, toit de coque et panneau solaire, rampe de sept buses devant.
func _vehicule_3() -> void:
	a.rond(Vector3(0.78, 0.74, 1.75), 0.24, Vector3(0, 1.10, 0.85), U, A.TURQUOISE, 3.0)
	a.rond(Vector3(0.80, 0.16, 1.60), 0.05, Vector3(0, 0.80, 0.85), U, CREME, 3.0)
	a.rond(Vector3(0.52, 0.44, 0.10), 0.05, Vector3(0, 1.10, 1.71), U, A.SOMBRE, 3.0)
	for k in 5:
		a.rond(Vector3(0.44, 0.03, 0.05), 0.012, Vector3(0, 0.96 + k * 0.07, 1.765), U, ACIER, 3.0)
	for s in [-1.0, 1.0]:
		_phare(Vector3(s * 0.29, 1.32, 1.70), 0.10)
		for k in 4:
			a.rond(Vector3(0.03, 0.05, 0.24), 0.01, Vector3(s * 0.39, 1.02 + k * 0.09, 0.95), U, A.SOMBRE, 3.0)
		_aile(s * 0.85, 0.80, -0.75, 0.90, 0.52, A.TURQUOISE, 12, 140)
		a.tuyau([Vector3(s * 0.30, 0.62, 1.1), Vector3(s * 0.68, 0.45, 1.1)], 0.06, U, ACIER, 3.0, 8)
		a.tuyau([Vector3(s * 0.62, 1.10, -1.05), Vector3(s * 0.62, 3.62, -0.98)], 0.05, U, CREME, 3.0, 10)       # les montants du toit
		a.tuyau([Vector3(s * 0.55, 1.30, 0.52), Vector3(s * 0.60, 3.60, 0.30)], 0.045, U, CREME, 3.0, 10)
	a.rond(Vector3(0.9, 0.36, 1.35), 0.10, Vector3(0, 0.92, -0.62), U, A.SOMBRE, 3.0)
	_siege(Vector3(0, 1.26, -0.05), 0.66)
	_volant(Vector3(0, 1.98, 0.48))
	a.rond(Vector3(1.62, 0.20, 1.75), 0.10, Vector3(0, 3.68, -0.34), A.COQUE, CREME, 3.0)
	a.solaire(Vector3(0, 3.82, -0.34), 1.25, 1.25)
	a.tuyau([Vector3(0.24, 1.40, 1.20), Vector3(0.24, 2.05, 1.20), Vector3(0.24, 2.18, 1.12)], 0.06, U, ACIER, 3.0, 10)
	_cuve(Vector3(0, 1.45, -1.75), 0.60, 1.50)
	a.rond(Vector3(1.0, 0.12, 0.9), 0.04, Vector3(0, 0.80, -1.70), U, A.SOMBRE, 3.0)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.30, 0.78, 1.5), Vector3(s * 0.42, 0.98, 1.92)], 0.045, U, ACIER, 3.0, 8)
		a.tuyau([Vector3(s * 0.38, 1.30, 1.72), Vector3(s * 1.55, 1.12, 1.95)], 0.02, U, A.SOMBRE, 3.0, 5)
	_rampe(Vector3(0, 1.10, 1.95), 4.4, 7)
	_feux_arriere(0.80, 1.18, -2.02)

## 4. Le buggy des dunes : une cage de tubes, un nez court, des projecteurs sur le toit.
func _vehicule_4() -> void:
	a.rond(Vector3(1.05, 0.16, 2.5), 0.06, Vector3(0, 0.52, 0), U, A.SOMBRE, 3.0)
	a.rond(Vector3(0.95, 0.34, 1.10), 0.15, Vector3(0, 0.76, 1.12), U, A.ORANGE, 3.0, Vector3(13, 0, 0))
	a.rond(Vector3(0.30, 0.05, 0.98), 0.02, Vector3(0, 0.945, 1.10), U, CREME, 3.0, Vector3(13, 0, 0))
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.12, 0.34, 1.35), 0.05, Vector3(s * 0.56, 0.72, -0.08), U, A.ORANGE, 3.0)
		# Un seul long tube dessine tout le côté de la cage.
		a.tuyau([Vector3(s * 0.48, 0.70, 1.45), Vector3(s * 0.55, 1.10, 0.78), Vector3(s * 0.52, 2.55, 0.34), Vector3(s * 0.52, 2.72, 0.10), Vector3(s * 0.52, 2.72, -0.50), Vector3(s * 0.55, 2.50, -0.72), Vector3(s * 0.55, 1.35, -1.45), Vector3(s * 0.50, 0.70, -1.55)], 0.055, U, A.ORANGE, 3.0, 10)
		a.tuyau([Vector3(s * 0.52, 2.70, -0.52), Vector3(s * 0.54, 0.75, -0.56)], 0.05, U, A.ORANGE, 3.0, 10)
		for z in [1.15, -1.1]:
			a.tuyau([Vector3(s * 0.45, 0.62, z * 0.9), Vector3(s * 0.90, 0.52, z)], 0.05, U, ACIER, 3.0, 8)
			a.tuyau([Vector3(s * 0.50, 1.10, z * 0.88), Vector3(s * 0.82, 0.58, z)], 0.07, U, JAUNE, 3.0, 10)
		_aile(s * 0.98, 0.5, 1.15, 0.60, 0.36, CREME, 40, 150)
		_phare(Vector3(s * 0.30, 0.86, 1.66), 0.12)
	for q in [Vector3(0, 2.62, 0.30), Vector3(0, 2.72, -0.50), Vector3(0, 1.35, -1.45)]:
		a.tuyau([q - Vector3(0.53, 0, 0), q + Vector3(0.53, 0, 0)], 0.05, U, A.ORANGE, 3.0, 10)
	for x in [-0.36, -0.12, 0.12, 0.36]:
		_phare(Vector3(x, 2.80, 0.34), 0.085)
	_siege(Vector3(0, 0.74, -0.08), 0.68)
	_volant(Vector3(0, 1.38, 0.48))
	_cuve(Vector3(0, 1.02, -1.08), 0.38, 0.98)
	a.tour([Vector2(0.28, -0.12), Vector2(0.42, -0.13), Vector2(0.47, -0.05), Vector2(0.47, 0.05), Vector2(0.42, 0.13), Vector2(0.28, 0.12), Vector2(0, 0.10)], Vector3(0, 1.62, -1.45), U, A.SOMBRE, 0.0, 24, Vector3(-62, 0, 0))        # la roue de secours
	a.boule(Vector3(0.12, 0.05, 0.12), Vector3(0, 1.70, -1.50), U, CREME, 3.0, 12, Vector3(-62, 0, 0))
	a.tuyau([Vector3(-0.55, 0.62, 1.62), Vector3(-0.40, 0.66, 1.86), Vector3(0.40, 0.66, 1.86), Vector3(0.55, 0.62, 1.62)], 0.05, U, ACIER, 3.0, 10)
	a.tuyau([Vector3(-0.45, 2.6, -0.75), Vector3(-0.45, 3.9, -1.15)], 0.012, U, A.SOMBRE, 3.0, 4)
	a.feuille(Vector3(-0.45, 3.9, -1.15), Vector3(0.1, -0.1, -1), 0.55, 0.32, A.TURQUOISE, 0.05)
	_feux_arriere(0.44, 0.86, -1.62)

## 5. Le camion-citerne : cabine ronde vitrée, grande cuve, échelle.
func _vehicule_5() -> void:
	a.rond(Vector3(1.6, 0.30, 5.4), 0.08, Vector3(0, 0.78, -0.42), U, A.SOMBRE, 3.0)
	a.rond(Vector3(2.05, 0.98, 1.55), 0.30, Vector3(0, 1.42, 1.62), U, A.ORANGE, 3.0)                  # le nez
	a.rond(Vector3(2.12, 0.86, 1.75), 0.18, Vector3(0, 1.36, 0.12), U, A.ORANGE, 3.0)                # le bas de la cabine
	a.rond(Vector3(2.14, 0.13, 3.1), 0.05, Vector3(0, 1.22, 0.86), U, CREME, 3.0)
	a.rond(Vector3(1.10, 0.42, 0.12), 0.06, Vector3(0, 1.36, 2.38), U, A.SOMBRE, 3.0)
	for k in 4:
		a.rond(Vector3(0.98, 0.035, 0.05), 0.012, Vector3(0, 1.24 + k * 0.085, 2.45), U, ACIER, 3.0)
	a.rond(Vector3(2.02, 0.22, 1.72), 0.11, Vector3(0, 4.02, 0.02), A.COQUE, CREME, 3.0)               # le toit
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.96, 1.75, 0.92), Vector3(s * 0.90, 3.95, 0.66)], 0.055, U, A.ORANGE, 3.0, 10)
		a.tuyau([Vector3(s * 0.96, 1.75, -0.68), Vector3(s * 0.90, 3.95, -0.66)], 0.055, U, A.ORANGE, 3.0, 10)
		a.nappe([[Vector3(s * 0.97, 1.78, 0.90), Vector3(s * 0.97, 1.78, -0.66)], [Vector3(s * 0.91, 3.92, 0.66), Vector3(s * 0.91, 3.92, -0.65)]], U, Color.WHITE, 0.0, true)
		_phare(Vector3(s * 0.78, 1.42, 2.38), 0.15)
		_aile(s * 1.05, 0.55, 1.75, 0.66, 0.44, CREME, 18, 160)
		_aile(s * 1.05, 0.55, -1.28, 0.66, 0.44, CREME, 30, 165)
		_aile(s * 1.05, 0.55, -2.52, 0.66, 0.44, CREME, 15, 150)
		a.tuyau([Vector3(s * 0.95, 2.3, 0.95), Vector3(s * 1.28, 2.42, 1.05)], 0.022, U, A.SOMBRE, 3.0, 6)       # les rétroviseurs
		a.rond(Vector3(0.20, 0.34, 0.06), 0.04, Vector3(s * 1.34, 2.46, 1.05), U, A.ORANGE, 3.0)
	a.nappe([[Vector3(-0.92, 1.80, 0.95), Vector3(0, 1.80, 1.05), Vector3(0.92, 1.80, 0.95)], [Vector3(-0.88, 3.92, 0.70), Vector3(0, 3.92, 0.80), Vector3(0.88, 3.92, 0.70)]], U, Color.WHITE, 0.0, true)
	for x in [-0.5, 0.0, 0.5]:
		_phare(Vector3(x, 4.22, 0.70), 0.10, Color(1.0, 0.72, 0.30))
	_siege(Vector3(0, 1.62, -0.10), 0.72)
	_volant(Vector3(0, 2.28, 0.50))
	_cuve(Vector3(0, 2.06, -1.98), 1.0, 2.55, true)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.22 + 0.0, 1.05, -3.30), Vector3(s * 0.22, 3.05, -3.24), Vector3(s * 0.22, 3.12, -2.9)], 0.03, U, CREME, 3.0, 6)
	for k in 6:
		a.tuyau([Vector3(-0.22, 1.25 + k * 0.32, -3.29), Vector3(0.22, 1.25 + k * 0.32, -3.29)], 0.022, U, CREME, 3.0, 6)
	_rampe(Vector3(0, 1.08, 2.72), 3.4, 6)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.7, 0.86, 2.2), Vector3(s * 0.7, 1.08, 2.72)], 0.05, U, ACIER, 3.0, 8)
	_feux_arriere(0.62, 0.86, -3.12)

func _caisse_chenilles(c: Color) -> void:
	a.rond(Vector3(1.62, 0.72, 3.0), 0.18, Vector3(0, 1.06, -0.1), U, c, 3.0)
	a.rond(Vector3(1.66, 0.12, 2.7), 0.05, Vector3(0, 0.92, -0.1), U, CREME if c != CREME else A.ORANGE, 3.0)
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.62, 0.09, 3.3), 0.04, Vector3(s * 1.06, 1.02, -0.05), U, c, 3.0)
		a.rond(Vector3(0.14, 0.26, 2.3), 0.05, Vector3(s * 0.80, 0.45, 0), U, A.SOMBRE, 3.0)
		_phare(Vector3(s * 0.58, 1.18, 1.40), 0.13)
	_siege(Vector3(0, 1.48, -0.10), 0.70)
	_volant(Vector3(0, 2.16, 0.48))
	_cuve(Vector3(0, 1.90, -1.15), 0.58, 1.55)
	a.tour([Vector2(0.92, 0.0), Vector2(1.0, 0.02), Vector2(1.0, 0.09), Vector2(0.92, 0.11)], Vector3(0, 1.42, 0.05), U, A.SOMBRE, 3.0, 30)
	_bulle(Vector3(0, 1.52, 0.05), Vector3(0.96, 2.35, 0.96))
	for k in 4:                                                    # les arceaux de la bulle
		var u := k * TAU / 4.0 + PI / 4.0
		var pts := []
		for q in 9:
			var h := q / 8.0 * PI / 2.0
			pts.append(Vector3(cos(u) * cos(h) * 0.965, 1.52 + sin(h) * 2.36, 0.05 + sin(u) * cos(h) * 0.965))
		a.tuyau(pts, 0.035, U, CREME, 3.0, 6)
	a.tour([Vector2(0.24, -0.04), Vector2(0.22, 0.04), Vector2(0, 0.07)], Vector3(0, 3.88, 0.05), U, CREME, 3.0, 16)
	a.tour([Vector2(0.10, 0), Vector2(0.10, 0.12), Vector2(0, 0.16)], Vector3(0, 3.94, 0.05), U, Color(1.0, 0.62, 0.15), 2.0, 14)
	_feux_arriere(0.62, 1.10, -1.62)

## 6. La foreuse (son foret tourne, à part, en (0, 1.05, -1.75)).
func _vehicule_6() -> void:
	_caisse_chenilles(JAUNE)
	a.tour([Vector2(0.62, -0.30), Vector2(0.82, -0.12), Vector2(0.86, 0.10), Vector2(0.80, 0.22)], Vector3(0, 1.05, 1.52), U, A.SOMBRE, 3.0, 26, Vector3(90, 0, 0))
	for k in 10:                                                   # des bandes de chantier
		a.rond(Vector3(0.16, 0.10, 0.03), 0.01, Vector3(cos(k * TAU / 10) * 0.84, 1.05 + sin(k * TAU / 10) * 0.84, 1.52), U, JAUNE if k % 2 else CREME, 3.0, Vector3(0, 0, k * 36 + 90))
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.78, 1.35, 0.7), Vector3(s * 0.74, 1.30, 1.45)], 0.075, U, ACIER, 3.0, 10)

## 7. Le fondeur de glace : une grande plaque brûlante devant, une chaudière et ses cheminées.
func _vehicule_7() -> void:
	_caisse_chenilles(CREME)
	a.rond(Vector3(2.95, 0.98, 0.24), 0.10, Vector3(0, 0.76, 2.02), U, A.ORANGE, 3.0, Vector3(12, 0, 0))
	for n in 5:
		a.tuyau([Vector3(-1.32, 0.42 + n * 0.17, 2.20 - n * 0.036), Vector3(1.32, 0.42 + n * 0.17, 2.20 - n * 0.036)], 0.05, U, Color(1.0, 0.55, 0.16), 2.0, 8)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.6, 0.85, 1.2), Vector3(s * 0.8, 0.75, 1.95)], 0.08, U, ACIER, 3.0, 10)
		a.tuyau([Vector3(s * 0.62, 1.3, -1.55), Vector3(s * 0.66, 2.75, -1.62)], 0.10, U, A.SOMBRE, 3.0, 12)
		a.tour([Vector2(0.10, 0), Vector2(0.15, 0.05), Vector2(0.15, 0.16), Vector2(0.09, 0.18)], Vector3(s * 0.66, 2.70, -1.62), U, A.ORANGE, 3.0, 14)
		a.tuyau([Vector3(s * 0.70, 1.55, -1.0), Vector3(s * 0.95, 1.30, 0.2), Vector3(s * 0.95, 1.10, 1.3), Vector3(s * 1.05, 0.95, 1.95)], 0.05, U, Color(0.95, 0.66, 0.42), 3.0, 8)

## 8. L'aéroglisseur (sa grande hélice tourne, à part, en (0, 2.1, 1.75)).
func _vehicule_8() -> void:
	var g := a.base
	a.base = a.base * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.42)), Vector3.ZERO)
	a.tour([Vector2(1.12, 0.05), Vector2(1.42, 0.14), Vector2(1.60, 0.36), Vector2(1.56, 0.60), Vector2(1.38, 0.74)], Vector3.ZERO, U, A.SOMBRE, 0.0, 36)
	for k in 22:                                                   # les plis de la jupe
		var u := k * TAU / 22.0
		a.boule(Vector3(0.09, 0.27, 0.09), Vector3(cos(u) * 1.55, 0.36, sin(u) * 1.55), U, Color(0.27, 0.30, 0.35), 0.0, 8)
	a.tour([Vector2(1.44, 0.68), Vector2(1.50, 0.76), Vector2(1.46, 0.90), Vector2(1.25, 0.98), Vector2(0.0, 1.0)], Vector3.ZERO, A.COQUE, CREME, 3.0, 36)
	a.tour([Vector2(1.49, 0.76), Vector2(1.52, 0.79), Vector2(1.50, 0.85), Vector2(1.47, 0.87)], Vector3.ZERO, U, A.ORANGE, 3.0, 36)
	a.base = g
	a.rond(Vector3(1.30, 0.46, 1.15), 0.20, Vector3(0, 1.12, 1.20), U, A.ORANGE, 3.0, Vector3(10, 0, 0))
	_siege(Vector3(0, 1.10, -0.10), 0.72)
	_volant(Vector3(0, 1.74, 0.52))
	a.nappe([[Vector3(-0.68, 1.30, 0.62), Vector3(-0.36, 1.32, 0.98), Vector3(0.36, 1.32, 0.98), Vector3(0.68, 1.30, 0.62)], [Vector3(-0.56, 2.05, 0.30), Vector3(-0.30, 2.12, 0.58), Vector3(0.30, 2.12, 0.58), Vector3(0.56, 2.05, 0.30)]], U, Color.WHITE, 0.0, true)
	a.tuyau([Vector3(-0.56, 2.05, 0.30), Vector3(-0.30, 2.12, 0.58), Vector3(0.30, 2.12, 0.58), Vector3(0.56, 2.05, 0.30)], 0.03, U, CREME, 3.0, 8)
	_cuve(Vector3(0, 1.42, -0.98), 0.44, 1.45)
	a.tour([Vector2(1.02, -0.22), Vector2(1.10, -0.20), Vector2(1.13, 0.0), Vector2(1.08, 0.20), Vector2(1.02, 0.24), Vector2(1.0, 0.0), Vector2(1.02, -0.22)], Vector3(0, 2.10, -1.75), U, A.ORANGE, 3.0, 34, Vector3(90, 0, 0))
	for k in 4:
		var u := k * PI / 2.0 + PI / 4.0
		a.tuyau([Vector3(0, 2.10, -1.58), Vector3(cos(u) * 1.02, 2.10 + sin(u) * 1.02, -1.58)], 0.03, U, CREME, 3.0, 6)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.75, 0.98, -1.45), Vector3(s * 0.72, 1.40, -1.72)], 0.06, U, ACIER, 3.0, 8)
		a.rond(Vector3(0.06, 1.30, 0.42), 0.025, Vector3(s * 0.42, 2.10, -2.18), U, CREME, 3.0)            # les gouvernes
		_phare(Vector3(s * 0.46, 1.16, 1.76), 0.12)
		a.tuyau([Vector3(s * 1.05, 0.96, 0.6), Vector3(s * 1.05, 1.42, 0.5), Vector3(s * 1.05, 1.42, -0.7), Vector3(s * 1.05, 0.96, -0.8)], 0.03, U, ACIER, 3.0, 8)
	_pot(Vector3(0.95, 0.98, 1.05), 1.1)

## 9. Le dirigeable à pluie (deux hélices à part, en (±1.35, 6.35, 1.0)).
func _vehicule_9() -> void:
	var profil := []
	for k in 17:
		var u := k / 16.0
		profil.append(Vector2(2.15 * pow(sin(PI * pow(u, 0.88)), 0.72) if k > 0 and k < 16 else 0.0, -4.6 + 9.2 * u))
	var n := 12                                                     # douze fuseaux, alternés
	for k in n:
		a.tour(profil, Vector3(0, 9.7, 0), A.TOILE, A.ORANGE if k % 3 == 0 else CREME, 0.0, 36, Vector3(90, 0, 0), k * 360.0 / n, (k + 1) * 360.0 / n)
	for z in [-2.4, 0.0, 2.4]:
		var i := int((z + 4.6) / 9.2 * 16.0)
		var r: float = lerpf(profil[i].x, profil[i + 1].x, (z + 4.6) / 9.2 * 16.0 - i) + 0.03
		a.tour([Vector2(r - 0.03, -0.06), Vector2(r + 0.02, -0.05), Vector2(r + 0.02, 0.05), Vector2(r - 0.03, 0.06)], Vector3(0, 9.7, z), U, A.TURQUOISE, 3.0, 36, Vector3(90, 0, 0))
	for k in 4:                                                     # l'empennage
		var g := a.base
		a.base = a.base * Transform3D(Basis(Vector3.BACK, k * PI / 2.0), Vector3(0, 9.7, 0))
		a.rond(Vector3(0.10, 1.35, 1.40), 0.05, Vector3(0, 1.62, -3.75), A.COQUE, A.ORANGE, 3.0, Vector3(-24, 0, 0))
		a.base = g
	# La nacelle : une barque de bois et de coque, avec ses jardinières.
	var barque := []
	for i in 9:
		var u := i / 8.0
		var z := lerpf(-1.75, 1.75, u)
		var l := 0.86 * pow(sin(PI * lerpf(0.10, 0.90, u)), 0.55)
		var ligne := []
		for j in 9:
			var v := j / 8.0 * PI
			ligne.append(Vector3(cos(v) * l, 6.12 - sin(v) * 0.56, z))
		barque.append(ligne)
	a.nappe(barque, A.BOIS, A.MIEL)
	for s in [0, 8]:
		var bord := []
		for ligne in barque:
			bord.append(ligne[s])
		a.tuyau(bord, 0.055, U, A.ORANGE, 3.0, 8)
	a.rond(Vector3(1.35, 0.06, 2.7), 0.02, Vector3(0, 5.84, 0), A.BOIS, A.NOYER)
	_siege(Vector3(0, 5.92, -0.08), 0.66)
	_volant(Vector3(0, 6.58, 0.52))
	_cuve(Vector3(0, 6.22, -0.92), 0.42, 1.15)
	for s in [-1.0, 1.0]:
		for z in [-1.25, 1.25]:
			a.tuyau([Vector3(s * 0.70, 6.12, z), Vector3(s * 0.95, 7.90, z * 1.25)], 0.022, U, A.SOMBRE, 0.0, 5)
			a.tuyau([Vector3(s * 0.70, 6.12, z), Vector3(s * 0.35, 7.72, z * 0.4)], 0.016, U, A.SOMBRE, 0.0, 5)
		a.tuyau([Vector3(s * 0.80, 6.10, -0.95), Vector3(s * 1.35, 6.35, -0.92)], 0.05, U, ACIER, 3.0, 8)
		a.tour([Vector2(0.0, -0.32), Vector2(0.13, -0.26), Vector2(0.18, 0.0), Vector2(0.14, 0.20), Vector2(0.05, 0.24)], Vector3(s * 1.35, 6.35, -0.74), U, CREME, 3.0, 16, Vector3(90, 0, 0))
		a.boule(Vector3(0.10, 0.14, 0.10), Vector3(s * 0.55, 6.46, 1.52), U, A.LAMPE, 2.0, 10)
	_pot(Vector3(0.42, 5.88, 1.05), 1.2)
	_pot(Vector3(-0.42, 5.88, 1.05), 1.0)
	_phare(Vector3(0, 5.95, 1.80), 0.14)
	_rampe(Vector3(0, 5.42, 0.9), 1.8, 5)
	a.tuyau([Vector3(0, 5.55, 0.3), Vector3(0, 5.42, 0.9)], 0.05, U, ACIER, 3.0, 8)
