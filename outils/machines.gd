## Les machines de Pousse : drone, robot forestier, atelier, puits, arroseur, balise, et ce que les colons fabriquent
## avec les pièces des vieux drones (lampes, panneaux solaires, tour à brume). Les yeux des robots regardent vers -z.
## Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const U := A.UNIE
const EAU := Color(0.48, 0.76, 0.90)
const ACIER := Color(0.58, 0.62, 0.68)
const NOIR := Color(0.13, 0.15, 0.19)
const OEIL := Color(0.55, 1.0, 0.86)
const CUIVRE := Color(0.95, 0.58, 0.36)
const VERT := Color(0.52, 0.74, 0.46)
var a: A

func _init() -> void:
	for nom in ["drone", "drone_helice", "forestier", "atelier", "puits", "arroseur", "arroseur_tete", "balise", "lampe", "panneaux", "tour_brume"]:
		for niveau in (2 if nom in ["drone", "forestier", "lampe", "panneaux", "tour_brume"] else 1):
			a = A.new(niveau == 0)
			a.ombre_sol = not nom in ["drone", "drone_helice", "arroseur_tete"]
			if nom in ["drone", "forestier"]:
				a.base = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)
			call("_" + nom)
			a.ecrire("%s_%d" % [nom, niveau])
	quit()

## Le visage de la famille : une visière sombre et deux yeux ronds.
func _visage(p: Vector3, l: float, h: float, penche := 0.0) -> void:
	a.boule(Vector3(l, h, l * 0.42), p, U, NOIR, 3.0, 16, Vector3(penche, 0, 0))
	for s in [-1.0, 1.0]:
		a.boule(Vector3(h * 0.34, h * 0.46, h * 0.18), p + Vector3(s * l * 0.42, 0, l * 0.36), U, OEIL, 2.0, 10, Vector3(penche, 0, 0))

## Un tuyau souple : la courbe passe par tous les points.
func _souple(pts: Array, r: float, image: float, c: Color, sorte := 0.0, n := 8) -> void:
	var t := []
	for k in pts.size() - 1:
		for j in 4:
			t.append(pts[k].cubic_interpolate(pts[k + 1], pts[maxi(0, k - 1)], pts[mini(pts.size() - 1, k + 2)], j / 4.0))
	t.append(pts[-1])
	a.tuyau(t if a.fin else pts, r, image, c, sorte, n)

func _germe(p: Vector3, t: float) -> void:
	a.tuyau([p, p + Vector3(0, t * 0.55, 0.02)], t * 0.05, U, VERT, 0.0, 5)
	for s in [-1.0, 1.0]:
		a.feuille(p + Vector3(0, t * 0.5, 0), Vector3(s, 0.75, 0), t * 0.75, t * 0.42, Color(0.55, 0.82, 0.32))

## Les quatre hélices tournent à part, au bout des bras (voir Planete.BRAS).
func _drone() -> void:
	a.tour([Vector2(0.10, -0.22), Vector2(0.30, -0.20), Vector2(0.44, -0.08), Vector2(0.47, 0.02), Vector2(0.44, 0.10)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 24)
	a.tour([Vector2(0.44, 0.10), Vector2(0.455, 0.12), Vector2(0.455, 0.17), Vector2(0.43, 0.18)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 24)
	a.tour([Vector2(0.43, 0.18), Vector2(0.36, 0.30), Vector2(0.20, 0.38), Vector2(0, 0.40)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 24)
	_visage(Vector3(0, 0.02, 0.36), 0.27, 0.17)
	_germe(Vector3(0, 0.38, -0.05), 0.30)
	a.tour([Vector2(0, -0.60), Vector2(0.17, -0.57), Vector2(0.25, -0.44), Vector2(0.25, -0.30), Vector2(0.17, -0.20)], Vector3.ZERO, U, EAU, 3.0, 18)
	a.tour([Vector2(0.262, -0.42), Vector2(0.268, -0.36), Vector2(0.262, -0.34)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 18)
	a.tour([Vector2(0.09, -0.72), Vector2(0.11, -0.70), Vector2(0.05, -0.58)], Vector3.ZERO, A.METAL, CUIVRE, 3.0, 12)
	for k in 4:
		var g := PI / 4.0 + k * PI / 2.0
		var d := Vector3(cos(g), 0, sin(g))
		a.tuyau([d * 0.38 + Vector3(0, 0.06, 0), d * 0.62 + Vector3(0, 0.13, 0), d * 0.86 + Vector3(0, 0.10, 0)], 0.045, A.COQUE, A.SOMBRE, 3.0, 8)
		a.tour([Vector2(0.31, -0.07), Vector2(0.345, -0.08), Vector2(0.37, 0.0), Vector2(0.35, 0.08), Vector2(0.31, 0.07), Vector2(0.31, -0.07)], d * 0.92 + Vector3(0, 0.12, 0), A.COQUE, A.ORANGE if k < 2 else A.BLANC, 3.0, 20)
		a.tour([Vector2(0.08, -0.08), Vector2(0.08, 0.02), Vector2(0, 0.05)], d * 0.92 + Vector3(0, 0.10, 0), A.METAL, A.SOMBRE, 3.0, 10)
		a.tuyau([d * 0.62 + Vector3(0, 0.10, 0), d * 1.24 + Vector3(0, 0.05, 0)], 0.022, A.METAL, A.SOMBRE, 3.0, 5)
	a.boule(Vector3.ONE * 0.045, Vector3(0, 0.08, -0.47), U, Color(1.0, 0.35, 0.22), 2.0, 8)

func _drone_helice() -> void:
	for k in 3:
		a.base = Transform3D(Basis(Vector3.UP, k * TAU / 3.0), Vector3.ZERO)
		a.nappe([[Vector3(0.03, 0.02, -0.03), Vector3(0.03, -0.01, 0.04)], [Vector3(0.16, 0.03, -0.05), Vector3(0.16, -0.02, 0.05)], [Vector3(0.29, 0.02, -0.03), Vector3(0.29, 0.0, 0.03)]], U, Color(0.93, 0.93, 0.90), 3.0)

## Un robot trapu sur chenilles : une hotte de jeunes arbres sur le dos, une tarière au bout du bras.
func _forestier() -> void:
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.30, 0.50, 1.36), 0.23, Vector3(s * 0.52, 0.27, 0), U, Color(0.20, 0.21, 0.25))
		if a.fin:
			for k in 9:
				a.brique(Vector3(0.32, 0.05, 0.07), Vector3(s * 0.52, 0.525, -0.52 + k * 0.13), U, Color(0.12, 0.13, 0.16))
				a.brique(Vector3(0.32, 0.05, 0.07), Vector3(s * 0.52, 0.02, -0.52 + k * 0.13), U, Color(0.12, 0.13, 0.16))
		for z in [-0.44, 0.0, 0.44]:
			a.tour([Vector2(0.17, 0.0), Vector2(0.17, 0.04), Vector2(0.07, 0.05), Vector2(0, 0.06)], Vector3(s * 0.67, 0.27, z), A.METAL, A.ORANGE if z == 0.0 else ACIER, 3.0, 14, Vector3(0, 0, -90.0 * s))
	a.rond(Vector3(0.84, 0.36, 1.16), 0.14, Vector3(0, 0.56, 0), A.COQUE, A.BLANC, 3.0)
	a.rond(Vector3(0.88, 0.09, 1.20), 0.04, Vector3(0, 0.62, 0), A.COQUE, VERT, 3.0)
	a.tour([Vector2(0.36, 0.70), Vector2(0.40, 0.82), Vector2(0.38, 1.02), Vector2(0.22, 1.12), Vector2(0.12, 1.13)], Vector3(0, 0, 0.12), A.COQUE, VERT, 3.0, 22)
	a.tour([Vector2(0.10, 1.08), Vector2(0.10, 1.22)], Vector3(0, 0, 0.14), A.METAL, A.SOMBRE, 3.0, 12)
	a.boule(Vector3(0.37, 0.29, 0.32), Vector3(0, 1.42, 0.16), A.COQUE, A.BLANC, 3.0, 20)
	_visage(Vector3(0, 1.40, 0.43), 0.29, 0.19)
	a.tour([Vector2(0.50, 0.03), Vector2(0.48, 0.07), Vector2(0.34, 0.09), Vector2(0.30, 0.22), Vector2(0.20, 0.28), Vector2(0, 0.29)], Vector3(0, 1.62, 0.12), A.TOILE, Color(0.98, 0.86, 0.60), 0.0, 22, Vector3(-6, 0, 0))
	a.tour([Vector2(0.31, 0.10), Vector2(0.31, 0.15)], Vector3(0, 1.60, 0.12), U, A.ORANGE, 0.0, 22, Vector3(-6, 0, 0))
	# la hotte et ses jeunes plants
	a.rond(Vector3(0.80, 0.34, 0.46), 0.07, Vector3(0, 0.98, -0.44), A.BOIS, A.MIEL)
	a.rond(Vector3(0.70, 0.05, 0.36), 0.02, Vector3(0, 1.15, -0.44), A.TERRE, Color.WHITE)
	for k in 5:
		var p := Vector3(-0.28 + k * 0.14, 1.15, -0.44 + 0.10 * (1 if k % 2 else -1))
		a.tuyau([p, p + Vector3(0, 0.30, 0)], 0.016, U, Color(0.50, 0.36, 0.22), 0.0, 4)
		for j in 5:
			a.feuille(p + Vector3(0, 0.14 + j * 0.045, 0), Vector3(cos(j * 2.4 + k), 0.8, sin(j * 2.4 + k)), 0.20, 0.12, Color(0.38, 0.62, 0.22).lerp(Color(0.62, 0.78, 0.30), j / 5.0), 0.3, U, 2)
	# le bras et la tarière, à gauche ; la pelle, à droite
	a.boule(Vector3.ONE * 0.11, Vector3(0.44, 0.92, 0.18), A.METAL, A.SOMBRE, 3.0, 12)
	_souple([Vector3(0.44, 0.92, 0.18), Vector3(0.52, 1.06, 0.56), Vector3(0.50, 0.92, 0.86)], 0.055, A.COQUE, A.BLANC, 3.0, 8)
	a.tour([Vector2(0.10, 0.0), Vector2(0.10, 0.22), Vector2(0.05, 0.26)], Vector3(0.50, 0.72, 0.88), A.COQUE, A.ORANGE, 3.0, 14)
	a.tuyau([Vector3(0.50, 0.74, 0.88), Vector3(0.50, 0.12, 0.88)], 0.028, A.METAL, ACIER, 3.0, 6)
	var vis := []
	for k in 19:
		var u := k / 18.0
		var g := u * TAU * 3.0
		var r := lerpf(0.15, 0.04, u)
		vis.append([Vector3(0.50, 0.68 - u * 0.56, 0.88), Vector3(0.50 + cos(g) * r, 0.68 - u * 0.56, 0.88 + sin(g) * r)])
	a.nappe(vis, U, ACIER, 3.0)
	a.boule(Vector3.ONE * 0.11, Vector3(-0.44, 0.92, 0.18), A.METAL, A.SOMBRE, 3.0, 12)
	_souple([Vector3(-0.44, 0.92, 0.18), Vector3(-0.56, 0.76, 0.42), Vector3(-0.50, 0.74, 0.66)], 0.05, A.COQUE, A.BLANC, 3.0, 8)
	a.tuyau([Vector3(-0.50, 0.30, 0.68), Vector3(-0.50, 1.18, 0.68)], 0.025, A.BOIS, A.MIEL, 0.0, 6)
	a.rond(Vector3(0.20, 0.28, 0.04), 0.02, Vector3(-0.50, 0.20, 0.68), A.METAL, ACIER, 3.0)
	a.boule(Vector3.ONE * 0.05, Vector3(0.30, 0.76, 0.58), U, A.LAMPE, 2.0, 8)
	a.boule(Vector3.ONE * 0.05, Vector3(-0.30, 0.76, 0.58), U, A.LAMPE, 2.0, 8)

## Une demi-coque ouverte : le drone en construction sur son socle, un bras de montage, des établis.
func _atelier() -> void:
	a.tour([Vector2(3.0, 0.0), Vector2(3.0, 0.14), Vector2(2.9, 0.22), Vector2(0, 0.22)], Vector3.ZERO, A.PIERRE, Color(0.92, 0.90, 0.86), 0.0, 36)
	a.tour([Vector2(1.36, 0.225), Vector2(1.36, 0.25), Vector2(1.22, 0.25), Vector2(1.22, 0.225)], Vector3.ZERO, U, A.LAMPE, 2.0, 36)
	a.tour([Vector2(1.20, 0.225), Vector2(1.20, 0.24), Vector2(0, 0.24)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 30)
	# la voûte, ouverte vers +z
	var coque := [Vector2(2.72, 0.2), Vector2(2.78, 1.0), Vector2(2.62, 1.9), Vector2(2.10, 2.65), Vector2(1.25, 3.10)]
	a.tour(coque, Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 40, Vector3.ZERO, 175.0, 365.0)
	a.tour(coque.map(func(q): return q - Vector2(0.07, 0.03)), Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 40, Vector3.ZERO, 175.0, 365.0)
	a.tour([Vector2(2.80, 1.02), Vector2(2.83, 1.08), Vector2(2.80, 1.22), Vector2(2.76, 1.24)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 40, Vector3.ZERO, 175.0, 365.0)
	for s in [-1.0, 1.0]:
		var arc := []
		for q in coque:
			var g := deg_to_rad(-5.0 if s > 0.0 else 185.0)
			arc.append(Vector3(cos(g) * q.x, q.y, 0.22))
		a.tuyau(arc, 0.10, A.COQUE, A.ORANGE, 3.0, 8)
	a.tuyau([Vector3(-1.25, 3.10, 0.12), Vector3(-0.6, 3.24, -0.2), Vector3(0.6, 3.24, -0.2), Vector3(1.25, 3.10, 0.12)], 0.10, A.COQUE, A.ORANGE, 3.0, 8)
	a.gazon([Vector2(2.10, 2.66), Vector2(1.25, 3.11)], Vector3.ZERO, 70, 0.28, 185.0, 355.0)
	for g in [225.0, 315.0]:
		var d := Vector3(cos(deg_to_rad(g)), 0, sin(deg_to_rad(g)))
		a.hublot(d * 2.72 + Vector3(0, 1.62, 0), 0.30, Vector3(-14, 90.0 - g, 0))
	# le drone sur son socle
	a.tour([Vector2(0.34, 0.24), Vector2(0.20, 0.34), Vector2(0.12, 0.80), Vector2(0.22, 0.90), Vector2(0, 0.90)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 16)
	var g0 := a.base
	a.base = g0 * Transform3D(Basis(Vector3.UP, 0.5), Vector3(0, 1.62, 0))
	_drone()
	a.base = g0
	# le bras de montage, les établis, les caisses de pièces
	a.tour([Vector2(0.24, 0.22), Vector2(0.24, 0.42), Vector2(0.15, 0.50)], Vector3(1.55, 0, -1.0), A.COQUE, A.ORANGE, 3.0, 16)
	_souple([Vector3(1.55, 0.5, -1.0), Vector3(1.75, 1.45, -0.9), Vector3(1.25, 2.25, -0.55), Vector3(0.62, 2.20, -0.25)], 0.08, A.COQUE, A.BLANC, 3.0, 10)
	for p in [Vector3(1.75, 1.45, -0.9), Vector3(1.25, 2.25, -0.55)]:
		a.boule(Vector3.ONE * 0.13, p, A.METAL, A.SOMBRE, 3.0, 12)
	a.tour([Vector2(0.02, 0), Vector2(0.07, 0.16), Vector2(0.07, 0.24)], Vector3(0.62, 1.98, -0.25), A.METAL, CUIVRE, 3.0, 10)
	a.boule(Vector3.ONE * 0.05, Vector3(0.62, 1.96, -0.25), U, EAU, 2.0, 8)
	a.rond(Vector3(1.7, 0.09, 0.62), 0.03, Vector3(-0.55, 1.05, -2.0), A.BOIS, A.MIEL, 0.0, Vector3(0, 14, 0))
	for x in [-1.25, 0.15]:
		a.rond(Vector3(0.10, 0.84, 0.46), 0.03, Vector3(x, 0.62, -2.0 + (x + 0.55) * -0.25), A.METAL, A.SOMBRE, 3.0)
	for k in 4:
		a.tour([Vector2(0.17, 0), Vector2(0.19, 0.04), Vector2(0.17, 0.08), Vector2(0.14, 0.04), Vector2(0.17, 0)], Vector3(-1.05 + k * 0.34, 1.10 + 0.0, -1.86 - k * 0.09), A.COQUE, [A.ORANGE, A.BLANC][k % 2], 3.0, 14)
	a.caisse(Vector3(-1.9, 0.22, -0.7), 0.6, 20)
	a.caisse(Vector3(-1.85, 0.70, -0.72), 0.44, 48, A.TURQUOISE)
	a.caisse(Vector3(-2.05, 0.22, 0.10), 0.5, -12, A.ORANGE)
	for s in [-1.0, 1.0]:
		a.lampadaire(Vector3(s * 2.55, 0.2, 0.95), 1.7)

## Une margelle de pierre, une pompe du vaisseau qui boit au fond, un petit toit en feuille et son panneau.
func _puits() -> void:
	a.tour([Vector2(1.30, 0.0), Vector2(1.30, 0.08), Vector2(0, 0.10)], Vector3.ZERO, A.PIERRE, Color(0.86, 0.84, 0.80), 0.0, 26)
	a.tour([Vector2(1.02, 0.05), Vector2(0.98, 0.62), Vector2(1.04, 0.66), Vector2(1.04, 0.80), Vector2(0.98, 0.84), Vector2(0.80, 0.84), Vector2(0.76, 0.78), Vector2(0.76, 0.40)], Vector3.ZERO, A.PIERRE, Color(1.0, 0.97, 0.92), 0.0, 28)
	a.tour([Vector2(1.03, 0.30), Vector2(1.05, 0.34), Vector2(1.03, 0.40)], Vector3.ZERO, A.COQUE, A.TURQUOISE, 3.0, 28)
	a.tour([Vector2(0.77, 0.62), Vector2(0.40, 0.63), Vector2(0, 0.63)], Vector3.ZERO, U, EAU, 3.0, 24)
	for s in [-1.0, 1.0]:
		_souple([Vector3(s * 0.90, 0.80, 0), Vector3(s * 0.94, 1.70, 0), Vector3(s * 0.70, 2.25, 0), Vector3(0, 2.46, 0)], 0.075, A.COQUE, A.ORANGE, 3.0, 10)
	# le toit : quatre grandes feuilles de tôle
	a.tour([Vector2(1.25, 2.20), Vector2(1.18, 2.30), Vector2(0.80, 2.52), Vector2(0.30, 2.70), Vector2(0, 2.74)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 28)
	a.tour([Vector2(0.0, 2.44), Vector2(0.80, 2.42), Vector2(1.25, 2.20)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 28)
	a.tour([Vector2(1.27, 2.17), Vector2(1.30, 2.21), Vector2(1.25, 2.26)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 28)
	a.gazon([Vector2(1.10, 2.34), Vector2(0.45, 2.64)], Vector3.ZERO, 46, 0.24, 20.0, 260.0)
	a.solaire(Vector3(0.42, 2.80, -0.42), 0.8, 0.55, Vector3(24, 135, 0), 0.25)
	# la pompe et son tuyau de remplissage
	a.tour([Vector2(0.15, 1.10), Vector2(0.17, 1.16), Vector2(0.17, 1.60), Vector2(0.10, 1.70), Vector2(0.06, 2.42)], Vector3.ZERO, A.COQUE, A.TURQUOISE, 3.0, 16)
	a.tuyau([Vector3(0, 1.12, 0), Vector3(0, 0.5, 0)], 0.05, A.METAL, A.SOMBRE, 3.0, 8)
	_souple([Vector3(0.14, 1.40, 0), Vector3(0.50, 1.46, 0.36), Vector3(0.78, 1.10, 0.72), Vector3(0.86, 0.72, 0.86), Vector3(1.10, 0.20, 0.96), Vector3(1.40, 0.12, 0.70)], 0.05, U, A.ORANGE, 0.0, 8)
	a.tour([Vector2(0.05, 0), Vector2(0.09, 0.14), Vector2(0.09, 0.20)], Vector3(1.46, 0.10, 0.66), A.METAL, CUIVRE, 3.0, 10, Vector3(0, 0, 80))
	a.boule(Vector3(0.10, 0.13, 0.10), Vector3(0, 2.30, 0.62), U, A.LAMPE, 1.0, 10)
	for k in 9:
		var g := k * 2.4
		a.touffe(Vector3(cos(g) * 1.22, 0.06, sin(g) * 1.22), Vector3.UP, 0.34, k, [Color(1, 0.85, 0.3), Color.TRANSPARENT, Color(0.7, 0.6, 1.0)][k % 3])
	a.tour([Vector2(0.15, 0.08), Vector2(0.19, 0.38), Vector2(0.20, 0.40)], Vector3(-1.0, 0, 0.86), A.BOIS, A.NOYER, 0.0, 14)
	a.tour([Vector2(0.17, 0.34), Vector2(0, 0.34)], Vector3(-1.0, 0, 0.86), U, EAU, 3.0, 12)

## Le pied et la petite citerne ; la tête (à part) tourne à 1,15 m.
func _arroseur() -> void:
	for k in 3:
		var g := k * TAU / 3.0 + 0.5
		var d := Vector3(cos(g), 0, sin(g))
		_souple([d * 0.16 + Vector3(0, 0.52, 0), d * 0.40 + Vector3(0, 0.32, 0), d * 0.50 + Vector3(0, 0.03, 0)], 0.04, A.METAL, A.SOMBRE, 3.0, 7)
		a.tour([Vector2(0.11, 0.0), Vector2(0.10, 0.05), Vector2(0, 0.06)], d * 0.52, A.COQUE, A.ORANGE, 3.0, 12)
	a.tour([Vector2(0.10, 0.28), Vector2(0.24, 0.34), Vector2(0.28, 0.48)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 20)
	a.tour([Vector2(0.27, 0.48), Vector2(0.28, 0.60), Vector2(0.27, 0.72)], Vector3.ZERO, U, EAU, 3.0, 20)
	a.tour([Vector2(0.28, 0.72), Vector2(0.25, 0.86), Vector2(0.12, 0.93), Vector2(0.07, 0.95), Vector2(0.06, 1.12)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 20)
	a.tour([Vector2(0.285, 0.70), Vector2(0.30, 0.73), Vector2(0.285, 0.76)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 20)
	a.boule(Vector3.ONE * 0.035, Vector3(0, 0.82, 0.25), U, OEIL, 2.0, 8)

func _arroseur_tete() -> void:
	a.boule(Vector3(0.13, 0.10, 0.13), Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 14)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.08, 0.0, 0), Vector3(s * 0.34, 0.06, 0), Vector3(s * 0.56, 0.05, s * 0.05), Vector3(s * 0.66, 0.11, s * 0.16)], 0.032, A.METAL, ACIER, 3.0, 7)
		a.tour([Vector2(0.03, 0), Vector2(0.06, 0.10), Vector2(0.065, 0.12)], Vector3(s * 0.66, 0.10, s * 0.16), A.METAL, CUIVRE, 3.0, 10, Vector3(s * 40.0, 0, s * -18.0))
	_germe(Vector3(0, 0.08, 0), 0.20)

## Un poêle du vaisseau : un cœur de braise dans une cage de cuivre, des ailettes qui rougeoient.
func _balise() -> void:
	a.tour([Vector2(0.86, 0.0), Vector2(0.86, 0.10), Vector2(0.70, 0.20), Vector2(0, 0.20)], Vector3.ZERO, A.PIERRE, Color(0.80, 0.79, 0.78), 0.0, 24)
	a.tour([Vector2(0.46, 0.18), Vector2(0.52, 0.26), Vector2(0.50, 0.60), Vector2(0.36, 0.72), Vector2(0.30, 1.05), Vector2(0.44, 1.18), Vector2(0.50, 1.26)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 24)
	a.tour([Vector2(0.53, 0.40), Vector2(0.545, 0.44), Vector2(0.53, 0.50)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 24)
	for k in 8:
		var g := k * TAU / 8.0
		a.rond(Vector3(0.05, 0.36, 0.26), 0.02, Vector3(cos(g) * 0.42, 0.90, sin(g) * 0.42), A.METAL, CUIVRE, 3.0, Vector3(0, 90.0 - rad_to_deg(g), 0))
	a.boule(Vector3(0.40, 0.46, 0.40), Vector3(0, 1.62, 0), U, Color(1.0, 0.50, 0.16), 2.0, 20)
	for k in 6:
		var g := k * TAU / 6.0
		var d := Vector3(cos(g), 0, sin(g))
		_souple([d * 0.48 + Vector3(0, 1.24, 0), d * 0.54 + Vector3(0, 1.62, 0), d * 0.40 + Vector3(0, 2.02, 0), d * 0.16 + Vector3(0, 2.20, 0)], 0.032, A.METAL, CUIVRE, 3.0, 7)
	a.tour([Vector2(0.50, 2.10), Vector2(0.46, 2.18), Vector2(0.18, 2.34), Vector2(0.10, 2.52), Vector2(0, 2.54)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 24)
	a.tour([Vector2(0.0, 2.14), Vector2(0.50, 2.10)], Vector3.ZERO, U, Color(1.0, 0.62, 0.30), 2.0, 24)
	a.tuyau([Vector3(0.30, 0.3, 0.30), Vector3(0.62, 0.42, 0.62), Vector3(0.80, 0.12, 0.80)], 0.05, A.METAL, A.SOMBRE, 3.0, 8)
	for k in 5:
		var g := k * 1.26 + 0.4
		a.boule(Vector3(0.12, 0.09, 0.11), Vector3(cos(g) * 0.80, 0.14, sin(g) * 0.80), A.PIERRE, Color(0.88, 0.86, 0.84), 0.0, 8)

# --- Ce que les colons fabriquent avec les pièces des drones --------------------------------------------------

## Un vieil anneau de drone recourbé en lanterne.
func _lampe() -> void:
	a.tour([Vector2(0.17, 0.0), Vector2(0.15, 0.10), Vector2(0.07, 0.16)], Vector3.ZERO, A.PIERRE, Color(0.9, 0.88, 0.84), 0.0, 10)
	_souple([Vector3(0, 0.1, 0), Vector3(0, 1.7, 0), Vector3(0, 2.05, 0.10), Vector3(0, 2.14, 0.34)], 0.045, A.BOIS, A.NOYER, 0.0, 6)
	a.tour([Vector2(0.24, -0.05), Vector2(0.28, 0.0), Vector2(0.24, 0.05), Vector2(0.20, 0.0), Vector2(0.24, -0.05)], Vector3(0, 2.02, 0.40), A.COQUE, A.ORANGE, 3.0, 16)
	a.boule(Vector3(0.15, 0.17, 0.15), Vector3(0, 1.98, 0.40), U, A.LAMPE, 1.0, 12)
	a.touffe(Vector3(0.12, 0.03, 0.1), Vector3.UP, 0.26, 3, Color(1.0, 0.85, 0.3))

## Trois tournesols solaires autour de leur batterie.
func _panneaux() -> void:
	for k in 3:
		var p := Vector3(-1.9 + k * 1.9, 0, -0.5 + 0.7 * absf(k - 1.0))
		a.tour([Vector2(0.34, 0.0), Vector2(0.30, 0.12), Vector2(0.12, 0.20)], p, A.PIERRE, Color(0.9, 0.88, 0.84), 0.0, 14)
		a.tuyau([p + Vector3(0, 0.1, 0), p + Vector3(0, 1.45, 0), p + Vector3(0, 1.72, 0.10)], 0.075, A.COQUE, A.ORANGE, 3.0, 9)
		var g := a.base
		a.base = g * a._pose(p + Vector3(0, 1.86, 0.14), Vector3(38, 0, 0))
		a.tour([Vector2(0, -0.06), Vector2(0.42, -0.05), Vector2(0.48, 0.0), Vector2(0.42, 0.06), Vector2(0, 0.08)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 20)
		for j in 6:
			var u := j * TAU / 6.0
			a.rond(Vector3(0.52, 0.05, 0.66), 0.02, Vector3(cos(u) * 0.80, 0.02, sin(u) * 0.80), A.METAL, Color(0.80, 0.82, 0.85), 3.0, Vector3(0, 90.0 - rad_to_deg(u), 0))
			a.brique(Vector3(0.46, 0.03, 0.60), Vector3(cos(u) * 0.80, 0.055, sin(u) * 0.80), A.SOLAIRE, Color.WHITE, 3.0, Vector3(0, 90.0 - rad_to_deg(u), 0))
		a.base = g
	a.rond(Vector3(1.1, 0.74, 0.56), 0.12, Vector3(0, 0.40, 0.85), A.COQUE, A.TURQUOISE, 3.0)
	a.rond(Vector3(1.0, 0.10, 0.50), 0.04, Vector3(0, 0.80, 0.85), A.BOIS, A.MIEL)
	for k in 4:
		a.boule(Vector3.ONE * 0.04, Vector3(-0.24 + k * 0.16, 0.50, 1.13), U, OEIL if k < 3 else A.LAMPE, 2.0, 8)
	_souple([Vector3(0.5, 0.2, 0.85), Vector3(1.2, 0.06, 0.6), Vector3(1.9, 0.10, 0.25)], 0.035, U, A.SOMBRE, 0.0, 6)
	_souple([Vector3(-0.5, 0.2, 0.85), Vector3(-1.2, 0.06, 0.6), Vector3(-1.9, 0.10, 0.25)], 0.035, U, A.SOMBRE, 0.0, 6)
	a.jardiniere(Vector3(1.6, 0, 1.4), 1.1, -18, 5)

## Une tour de bois et de coque ; en haut, les anneaux de quatre drones soufflent la brume.
func _tour_brume() -> void:
	a.tour([Vector2(1.9, 0.0), Vector2(1.9, 0.12), Vector2(1.75, 0.20), Vector2(0, 0.22)], Vector3.ZERO, A.PIERRE, Color(0.92, 0.9, 0.86), 0.0, 28)
	a.tour([Vector2(1.30, 0.18), Vector2(1.26, 1.9), Vector2(1.20, 2.0)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 26)
	a.porte(Vector3(0, 0.2, 1.22))
	for g in [30.0, 150.0, 270.0]:
		var d := Vector3(cos(deg_to_rad(g)), 0, sin(deg_to_rad(g)))
		a.hublot(d * 1.25 + Vector3(0, 1.25, 0), 0.24, Vector3(0, 90.0 - g, 0))
	a.tour([Vector2(1.55, 1.95), Vector2(1.50, 2.08), Vector2(1.10, 2.40), Vector2(0.62, 2.56)], Vector3.ZERO, A.HERBE, Color.WHITE, 0.0, 26)
	a.gazon([Vector2(1.45, 2.12), Vector2(0.75, 2.54)], Vector3.ZERO, 80, 0.30)
	for k in 5:
		var g := k * TAU / 5.0 + 0.3
		var d := Vector3(cos(g), 0, sin(g))
		a.tuyau([d * 0.85 + Vector3(0, 2.3, 0), d * 0.60 + Vector3(0, 4.2, 0), d * 0.80 + Vector3(0, 5.6, 0)], 0.075, A.BOIS, A.NOYER, 0.0, 8)
	a.tuyau([Vector3(0, 2.4, 0), Vector3(0, 5.7, 0)], 0.16, A.METAL, ACIER, 3.0, 12)
	for y in [3.3, 4.4]:
		a.tour([Vector2(0.70, y), Vector2(0.75, y + 0.05), Vector2(0.70, y + 0.10), Vector2(0.65, y + 0.05), Vector2(0.70, y)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 22)
	a.tour([Vector2(0.20, 5.35), Vector2(0.80, 5.50), Vector2(1.10, 5.90)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 28)
	a.tour([Vector2(1.10, 5.90), Vector2(1.14, 6.30), Vector2(1.10, 6.70)], Vector3.ZERO, U, EAU, 3.0, 28)
	a.tour([Vector2(1.13, 5.86), Vector2(1.18, 5.92), Vector2(1.13, 5.98)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 28)
	a.tour([Vector2(1.13, 6.64), Vector2(1.18, 6.70), Vector2(1.10, 6.78), Vector2(0.80, 7.12), Vector2(0.30, 7.30), Vector2(0, 7.32)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 28)
	for k in 4:
		var g := k * TAU / 4.0 + PI / 4.0
		var d := Vector3(cos(g), 0, sin(g))
		_souple([d * 1.05 + Vector3(0, 6.75, 0), d * 1.45 + Vector3(0, 7.05, 0), d * 1.80 + Vector3(0, 7.0, 0)], 0.055, A.METAL, A.SOMBRE, 3.0, 8)
		a.tour([Vector2(0.40, -0.10), Vector2(0.46, -0.11), Vector2(0.50, 0.0), Vector2(0.46, 0.11), Vector2(0.40, 0.10), Vector2(0.40, -0.10)], d * 1.98 + Vector3(0, 7.05, 0), A.COQUE, A.ORANGE if k % 2 else A.BLANC, 3.0, 20)
		a.tour([Vector2(0.10, -0.08), Vector2(0.10, 0.06), Vector2(0, 0.10)], d * 1.98 + Vector3(0, 7.05, 0), A.METAL, CUIVRE, 3.0, 10)
		a.tuyau([d * 1.5 + Vector3(0, 7.03, 0), d * 2.46 + Vector3(0, 7.03, 0)], 0.026, A.METAL, A.SOMBRE, 3.0, 5)
	_germe(Vector3(0, 7.3, 0), 0.8)
	a.jardiniere(Vector3(-1.5, 0.1, 1.5), 1.0, -42, 3)
	a.caisse(Vector3(1.45, 0.12, 1.3), 0.5, 25, A.ORANGE)
