## Le QG du Semeur (six paliers), l'Arche et le garage (un emplacement, puis trois paliers), et la pièce du QG
## avec ses meubles (int_*, tournés vers +z). Lancer comme outils/fabrique.gd.
extends "res://outils/batir.gd"

const EAU := Color(0.30, 0.66, 0.98)
const LUEUR := Color(0.45, 1.0, 0.90)
const ROUGE := Color(1.0, 0.35, 0.2)

func _tout() -> void:
	for n in 6:
		a = A.new(true)
		_qg(n)
		a.ecrire("qg%d_0" % n)
	for n in 2:
		a = A.new(true)
		a.ombre_sol = false
		_place_ronde(n)
		a.ecrire("place%d_0" % n)
	for n in 4:
		a = A.new(true)
		_arche(n)
		a.ecrire("arche%d_0" % n)
		a = A.new(true)
		_garage(n)
		a.ecrire("garage%d_0" % n)
	for n in 3:
		a = A.new(true)
		a.ombre_sol = false
		_salle([4.7, 5.7, 6.7][n])
		a.ecrire("int_salle%d_0" % n)
	for n in 3:
		a = A.new(true)
		a.ombre_sol = false
		_hangar(n + 1)
		a.ecrire("int_hangar%d_0" % (n + 1))
	for n in 2:
		a = A.new(true)
		_salle_jeux(n)
		a.ecrire("salle%d_0" % n)
	for nom in ["arcade", "hockey", "circuit", "tir", "borne", "tableau", "pont", "sas", "dormeur", "etabli", "table", "plan", "radio", "hublot", "socle", "serre", "batterie", "antenne", "teleport", "arbre", "nid", "caisson"]:
		a = A.new(true)
		a.ombre_sol = false
		call("_int_" + nom)
		a.ecrire("int_%s_0" % nom)

func _p(g: float, r: float, y := 0.0) -> Vector3:
	return Vector3(cos(deg_to_rad(g)) * r, y, sin(deg_to_rad(g)) * r)

func _bulle(p: Vector3, r: float, h: float, nervures := 8, c := A.BLANC) -> void:
	var profil := []
	for k in 9:
		var u := k / 8.0 * PI / 2.0
		profil.append(Vector2(r * cos(u) if k < 8 else 0.0, h * sin(u)))
	a.tour(profil, p, A.UNIE, Color.WHITE, 0.0, 30, Vector3.ZERO, 0, 360, true)
	for k in nervures:
		var pts := []
		for q in profil:
			pts.append(p + _p(k * 360.0 / nervures, q.x, q.y))
		a.tuyau(pts, 0.05, A.COQUE, c, 3.0, 6)
	for u in [0.0, 0.5]:
		var rr: float = r * cos(u * PI / 2.0) + 0.02
		var yy: float = h * sin(u * PI / 2.0)
		a.tour([Vector2(rr - 0.05, yy - 0.05), Vector2(rr + 0.05, yy - 0.05), Vector2(rr + 0.05, yy + 0.05), Vector2(rr - 0.05, yy + 0.05)], p, A.COQUE, c, 3.0, 30)

func _couloir(p: Vector3, q: Vector3, r: float) -> void:
	a.tuyau([p, q], r, A.COQUE, A.BLANC, 3.0, 16)
	for u in [0.12, 0.5, 0.88]:
		var m := p.lerp(q, u)
		var d := (q - p).normalized() * 0.07
		a.tuyau([m - d, m + d], r + 0.06, A.COQUE, A.ORANGE, 3.0, 16)

func _arbre(p: Vector3, h: float) -> void:
	a.tuyau([p, p + Vector3(0.06, h * 0.3, 0.02), p + Vector3(-0.05, h * 0.62, 0)], h * 0.045, A.BOIS, A.NOYER, 0.0, 10)
	for k in 4:
		a.tuyau([p + Vector3(-0.02, h * (0.38 + 0.06 * k), 0), p + _p(k * 97.0, h * 0.24, h * (0.62 + 0.05 * k))], h * 0.018, A.BOIS, A.NOYER, 0.0, 6)
	for k in 7:
		var c := p + _p(k * 137.5, h * (0.0 if k == 0 else 0.21), h * (0.88 if k == 0 else 0.66 + 0.035 * (k % 4)))
		var r := h * (0.21 if k == 0 else 0.17)
		a.boule(Vector3(r, r * 0.82, r), c, A.HERBE, Color(1.0, 1.05, 0.85), 0.0, 12)
		for i in 16:
			var y := 1.0 - 1.7 * (i + 0.5) / 16.0
			var n := _p(i * 137.5 + k * 40.0, sqrt(maxf(0.0, 1.0 - y * y)), y)
			a.feuille(c + n * r * 0.9, n + Vector3(0, 0.2, 0), h * 0.10, h * 0.055, Color(0.42, 0.62, 0.16).lerp(Color(0.68, 0.76, 0.24), fposmod(i * 0.37, 1.0)), 0.35, A.UNIE, 2)

func _pancarte(p: Vector3, c: Color) -> void:
	for s in [-0.75, 0.75]:
		a.tuyau([p + Vector3(s, 0, 0), p + Vector3(s, 2.1, 0)], 0.06, A.BOIS, A.NOYER, 0.0, 8)
	a.rond(Vector3(2.0, 0.95, 0.12), 0.05, p + Vector3(0, 1.75, 0.04), A.BOIS, A.MIEL)
	a.rond(Vector3(1.7, 0.12, 0.16), 0.03, p + Vector3(0, 2.05, 0.05), A.COQUE, c, 3.0)

func _dalle(r: float) -> void:
	a.tour([Vector2(r + 0.15, -0.7), Vector2(r + 0.1, 0.14), Vector2(r - 0.05, 0.2), Vector2(0, 0.2)], Vector3.ZERO, A.PIERRE, Color(0.9, 0.89, 0.92), 0.0, 40)

## La place : un rond de dalles, un anneau, quatre allées. Une fois le campement bâti : un arbre, des bancs, des lampes.
func _place_ronde(n: int) -> void:
	a.tour([Vector2(5.6, -0.6), Vector2(5.5, 0.07), Vector2(5.2, 0.10)], Vector3.ZERO, A.PIERRE, Color(0.78, 0.74, 0.72), 0.0, 64)
	a.tour([Vector2(5.2, 0.10), Vector2(3.9, 0.10)], Vector3.ZERO, A.UNIE, Color(0.84, 0.78, 0.70), 0.0, 64)
	for k in 28:                                                  # les joints entre les dalles claires
		var g := k * 360.0 / 28.0
		a.rond(Vector3(0.05, 0.02, 1.30), 0.005, _p(g, 4.55, 0.10), A.UNIE, Color(0.60, 0.54, 0.50), 0.0, Vector3(0, 90 - g, 0))
	for k in 14:
		var g := (k + 0.5) * 360.0 / 14.0
		a.rond(Vector3(0.05, 0.02, 1.75), 0.005, _p(g, 2.65, 0.10), A.UNIE, Color(0.60, 0.54, 0.50), 0.0, Vector3(0, 90 - g, 0))
	a.tour([Vector2(3.9, 0.10), Vector2(3.55, 0.11)], Vector3.ZERO, A.UNIE, Color(0.93, 0.58, 0.30), 0.0, 64)
	a.tour([Vector2(3.55, 0.10), Vector2(0, 0.10)], Vector3.ZERO, A.UNIE, Color(0.78, 0.71, 0.63), 0.0, 64)
	for k in 4:                                                   # les allées, vers chaque bâtiment
		a.rond(Vector3(2.0, 0.5, 2.4), 0.10, _p(k * 90.0, 5.9, -0.17), A.UNIE, Color(0.80, 0.73, 0.65), 0.0, Vector3(0, 90 - k * 90.0, 0))
	if n == 0:                                                    # une lanterne sur sa caisse, en attendant mieux
		a.caisse(Vector3(0, 0.1, 0), 0.8, 20)
		a.tuyau([Vector3(0, 0.8, 0), Vector3(0, 1.9, 0)], 0.05, A.METAL, A.SOMBRE, 3.0, 8)
		a.boule(Vector3(0.17, 0.21, 0.17), Vector3(0, 2.05, 0), A.UNIE, A.LAMPE, 2.0, 14)
		a.tour([Vector2(0.24, 0.0), Vector2(0.10, 0.12), Vector2(0, 0.14)], Vector3(0, 2.2, 0), A.COQUE, A.ORANGE, 3.0, 16)
		return
	a.tour([Vector2(1.45, 0.05), Vector2(1.50, 0.42), Vector2(1.42, 0.50), Vector2(1.24, 0.50), Vector2(1.20, 0.40)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 40)
	a.tour([Vector2(1.53, 0.20), Vector2(1.53, 0.30)], Vector3.ZERO, A.UNIE, A.ORANGE, 3.0, 40)
	a.tour([Vector2(1.24, 0.42), Vector2(0, 0.50)], Vector3.ZERO, A.TERRE, Color.WHITE, 0.0, 24)
	for k in 26:
		var r := 0.45 + 0.7 * fposmod(k * 0.618, 1.0)
		a.touffe(_p(k * 137.5, r, 0.44), Vector3.UP, 0.26, k, [Color(1.0, 0.72, 0.36), Color(0.98, 0.95, 0.88), Color(0.95, 0.52, 0.48)][k % 3] if k % 2 else Color.TRANSPARENT)
	_arbre(Vector3(0, 0.45, 0), 3.4)
	for k in 4:
		var g := 45.0 + k * 90.0
		a.lampadaire(_p(g, 4.55, 0.10), 2.5)
		for cote in [-17.0, 17.0]:                                # deux bancs autour de chaque lampe
			var tourne := Vector3(0, 90.0 - g - cote, 0)
			var p := _p(g + cote, 4.45, 0.10)
			a.rond(Vector3(1.25, 0.09, 0.42), 0.03, p + Vector3(0, 0.42, 0), A.BOIS, A.MIEL, 0.0, tourne)
			for x in [-0.45, 0.45]:
				a.rond(Vector3(0.09, 0.42, 0.36), 0.03, p + Basis(Vector3.UP, deg_to_rad(tourne.y)) * Vector3(x, 0.21, 0), A.METAL, A.SOMBRE, 3.0, tourne)

# --- Le QG, dehors ------------------------------------------------------------------------------------------

func _qg(n: int) -> void:
	if n == 0:                                                # tombée de travers, encore noire de la descente
		a.base = Transform3D(Basis.from_euler(Vector3(deg_to_rad(7), 0, deg_to_rad(6))), Vector3(0, -0.15, 0))
		for k in 9:
			a.boule(Vector3(0.5, 0.26, 0.4) * (0.7 + 0.5 * fposmod(k * 0.618, 1.0)), _p(k * 40.0 + 12, 2.45 + 0.3 * (k % 2), 0.0), A.TERRE, Color(0.62, 0.60, 0.60), 0.0, 8)
	else:
		_socle(2.95)
		a.tour([Vector2(2.92, 0.18), Vector2(2.92, 0.30), Vector2(2.1, 0.31)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 36)
		_marches(2.85, 0.32, 1.5)
		_garde_corps(2.82, 0.30, 112, 428)
		a.base = Transform3D(Basis.IDENTITY, Vector3(0, 0.22, 0))
	a.tour([Vector2(1.7, -0.3), Vector2(2.05, 0.05), Vector2(2.16, 0.30)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 36)
	a.tour([Vector2(2.16, 0.28), Vector2(2.22, 0.34), Vector2(2.20, 0.62), Vector2(2.12, 0.68)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 36)
	a.tour([Vector2(2.12, 0.66), Vector2(2.08, 1.5), Vector2(1.92, 2.30), Vector2(1.80, 2.60)], Vector3.ZERO, A.COQUE, A.BLANC if n else Color(0.82, 0.80, 0.77), 3.0, 36)
	a.porte(Vector3(0, 0.30, 2.03), 0.0, false, 1.85)
	for g in [28.0, 152.0, 215.0, 325.0]:
		a.hublot(_p(g, 2.03, 1.58), 0.34, Vector3(-9, 90.0 - g, 0))
	if n < 2:
		a.tour([Vector2(1.80, 2.58), Vector2(1.86, 2.66), Vector2(1.80, 2.76)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 36)
		a.tour([Vector2(1.76, 2.74), Vector2(1.52, 3.30), Vector2(1.06, 3.80), Vector2(0.5, 4.08), Vector2(0, 4.14)], Vector3.ZERO, A.COQUE, A.BLANC if n else Color(0.82, 0.80, 0.77), 3.0, 36)
		a.tour([Vector2(1.60, 3.12), Vector2(1.63, 3.14), Vector2(1.50, 3.38), Vector2(1.46, 3.38)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 36)
		_antenne(Vector3(0.35, 4.0, 0), 1.5)
		a.tour([Vector2(0.08, 0.0), Vector2(0.42, 0.12), Vector2(0.62, 0.34), Vector2(0.58, 0.34), Vector2(0.36, 0.16), Vector2(0, 0.08)], Vector3(-0.55, 3.98, 0.1), A.COQUE, A.BLANC, 3.0, 20, Vector3(28, 0, 32))
		if n == 0:                                            # deux tôles réparées, un parachute à moitié plié
			a.rond(Vector3(0.9, 0.7, 0.08), 0.03, _p(60, 2.08, 1.15) + Vector3(0.1, 0, 0), A.METAL, Color(0.9, 0.72, 0.55), 3.0, Vector3(-6, 30, 9))
			var toile := []
			for i in 7:
				var l := []
				for j in 7:
					l.append(Vector3(1.0 + i * 0.42, 0.22 + 0.16 * sin(i * 1.9 + j) + 0.10 * cos(j * 2.3), -3.3 + j * 0.34 + 0.12 * sin(i)))
				toile.append(l)
			a.nappe(toile, A.TOILE, A.ORANGE)
	else:                                                     # un étage de bois et de verre, et un toit planté
		a.tour([Vector2(1.8, 2.50), Vector2(2.72, 2.62), Vector2(2.74, 2.76), Vector2(1.6, 2.78)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 36)
		_garde_corps(2.62, 2.76, 0, 360)
		a.tour([Vector2(1.86, 2.76), Vector2(1.86, 4.30)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 36)
		for g in [90.0, 205.0, 335.0]:
			_baie(1.86, 3.05, 4.05, g, 72.0)
		_toit_plante(2.30, 4.38, 0.85, 90)
		if n < 4:
			_antenne(Vector3(0.2, 5.1, 0), 1.4)
		else:                                                 # la vigie, tout en haut
			a.tour([Vector2(1.02, 4.7), Vector2(1.02, 5.35), Vector2(1.10, 5.40), Vector2(1.10, 5.50), Vector2(1.0, 5.52)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 28)
			_baie(0.98, 5.55, 6.25, 90, 359)
			a.tour([Vector2(1.22, 6.28), Vector2(1.24, 6.38), Vector2(0.7, 6.74), Vector2(0, 6.86)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 28)
			_antenne(Vector3(0, 6.8, 0), 1.3)
	a.base = Transform3D.IDENTITY
	# Le réservoir : une citerne sur trois pieds.
	var c := Vector3(-3.7, 0, 1.0)
	for k in 3:
		a.tuyau([c + _p(k * 120.0 + 30, 0.95, -0.2), c + _p(k * 120.0 + 30, 0.72, 0.75)], 0.07, A.METAL, A.SOMBRE, 3.0, 8)
	a.tour([Vector2(0.0, 0.42), Vector2(0.62, 0.52), Vector2(0.92, 0.82), Vector2(0.95, 1.7), Vector2(0.62, 2.02), Vector2(0.0, 2.12)], c, A.COQUE, EAU, 3.0, 28)
	for y in [0.90, 1.58]:
		a.tour([Vector2(0.95, y), Vector2(0.99, y + 0.02), Vector2(0.99, y + 0.12), Vector2(0.95, y + 0.14)], c, A.COQUE, A.BLANC, 3.0, 28)
	a.tour([Vector2(0.26, 2.06), Vector2(0.26, 2.22), Vector2(0.0, 2.24)], c, A.METAL, A.SOMBRE, 3.0, 16)
	a.tuyau([c + Vector3(0.9, 0.9, 0), c + Vector3(1.35, 0.8, -0.1), Vector3(-2.0, 0.75, 0.7)], 0.08, A.METAL, A.TURQUOISE, 3.0, 8)
	a.tuyau([c + Vector3(0, 0.6, 0.8), c + Vector3(0, 0.55, 1.2), c + Vector3(0, 0.35, 1.24)], 0.06, A.METAL, A.ORANGE, 3.0, 8)
	# L'établi de plein air, bientôt sous une toile.
	var e := Vector3(3.7, 0, 0.9)
	a.rond(Vector3(2.3, 0.12, 1.0), 0.04, e + Vector3(0, 0.95, 0), A.BOIS, A.MIEL)
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.14, 1.1, 0.85), 0.04, e + Vector3(s * 0.95, 0.42, 0), A.BOIS, A.NOYER)
	a.rond(Vector3(0.5, 0.28, 0.32), 0.05, e + Vector3(-0.6, 1.15, 0), A.COQUE, A.ORANGE, 3.0)
	a.tuyau([e + Vector3(-0.78, 1.28, 0), e + Vector3(-0.6, 1.44, 0), e + Vector3(-0.42, 1.28, 0)], 0.025, A.METAL, A.SOMBRE, 3.0, 6)
	a.tour([Vector2(0.14, 0), Vector2(0.16, 0.26), Vector2(0.0, 0.27)], e + Vector3(0.2, 1.01, 0.1), A.COQUE, A.TURQUOISE, 3.0, 14)
	a.tuyau([e + Vector3(0.6, 1.04, -0.2), e + Vector3(0.95, 1.05, 0.2)], 0.03, A.METAL, A.SOMBRE, 3.0, 6)
	a.caisse(e + Vector3(0.1, 0, -1.0), 0.6, 20)
	if n >= 1:
		var toit := []
		for i in 5:
			var l := []
			for j in 5:
				l.append(e + Vector3(-1.5 + 3.0 * i / 4.0, 2.55 - 0.22 * sin(i / 4.0 * PI) - 0.12 * j, -1.0 + 0.55 * j))
			toit.append(l)
		a.nappe(toit, A.TOILE, A.ORANGE)
		for q in [toit[0][0], toit[4][0], toit[0][4], toit[4][4]]:
			a.tuyau([Vector3(q.x, -0.2, q.z), q], 0.05, A.BOIS, A.NOYER, 0.0, 6)
	# L'écran de la planète : le nombre est posé par le jeu en (2.6, 2.1, 3.08).
	a.rond(Vector3(2.5, 1.5, 0.2), 0.09, Vector3(2.6, 2.1, 2.94), A.COQUE, A.BLANC, 3.0)
	a.rond(Vector3(2.16, 1.16, 0.08), 0.04, Vector3(2.6, 2.1, 3.03), A.UNIE, Color(0.05, 0.10, 0.11), 3.0)
	a.rond(Vector3(2.7, 0.14, 0.34), 0.05, Vector3(2.6, 2.92, 2.98), A.COQUE, A.ORANGE, 3.0)
	for s in [-0.8, 0.8]:
		a.tuyau([Vector3(2.6 + s, -0.2, 2.88), Vector3(2.6 + s, 1.5, 2.88)], 0.08, A.METAL, A.SOMBRE, 3.0, 8)
	if n >= 1:
		a.lampadaire(Vector3(-1.6, 0, 3.7), 2.1)
		a.lampadaire(Vector3(1.0, 0, 3.7), 2.1)
		_couloir(Vector3(-1.7, 0.75, -0.8), Vector3(-4.2, 0.6, -1.95), 0.55)
		_serre(Vector3(-5.4, 0, -2.5), 1.75)
	if n >= 2:
		for x in [-2.1, 0.0, 2.1]:
			a.solaire(Vector3(x, 1.5, -4.7), 1.8, 1.3, Vector3(-32, 180, 0), 1.5)
		a.rond(Vector3(1.5, 0.9, 0.6), 0.08, Vector3(3.4, 0.45, -4.5), A.COQUE, A.BLANC, 3.0)
		for x in [-0.4, 0.0, 0.4]:
			a.rond(Vector3(0.26, 0.5, 0.06), 0.03, Vector3(3.4 + x, 0.5, -4.18), A.UNIE, LUEUR, 2.0)
	if n >= 3:                                                # le pylône et sa grande oreille
		var t := Vector3(5.0, 0, -2.4)
		var haut := 9.0
		for k in 3:
			a.tuyau([t + _p(k * 120.0, 0.95, -0.3), t + _p(k * 120.0, 0.16, haut)], 0.07, A.COQUE, A.BLANC, 3.0, 8)
			for i in 7:
				var u := i / 7.0
				var v := (i + 1) / 7.0
				a.tuyau([t + _p(k * 120.0, lerpf(0.95, 0.16, u), haut * u), t + _p(k * 120.0 + 120.0, lerpf(0.95, 0.16, v), haut * v)], 0.03, A.METAL, A.ORANGE if i % 2 else A.SOMBRE, 3.0, 5)
		a.tour([Vector2(0.10, -0.1), Vector2(0.75, 0.06), Vector2(1.35, 0.42), Vector2(1.72, 0.95), Vector2(1.64, 0.95), Vector2(1.28, 0.50), Vector2(0.72, 0.16), Vector2(0, 0.06)], t + Vector3(0, haut - 1.2, 0.5), A.COQUE, A.BLANC, 3.0, 30, Vector3(52, 0, 0))
		a.tuyau([t + Vector3(0, haut - 1.2, 0.5), t + Vector3(0, haut - 0.3, 1.65)], 0.04, A.METAL, A.SOMBRE, 3.0, 6)
		a.boule(Vector3.ONE * 0.13, t + Vector3(0, haut - 0.3, 1.65), A.COQUE, A.ORANGE, 3.0, 10)
		a.boule(Vector3.ONE * 0.16, t + Vector3(0, haut + 0.1, 0), A.UNIE, ROUGE, 2.0, 10)
	if n >= 4:
		_portail(Vector3(-5.6, 0, 3.8), 25.0)
	if n >= 5:                                                # le grand dôme, et l'arbre planté au milieu
		var g := Vector3(0.4, 0, -10.2)
		a.tour([Vector2(4.1, -0.9), Vector2(4.1, 0.55), Vector2(3.95, 0.68), Vector2(3.7, 0.60), Vector2(0, 0.55)], g, A.PIERRE, Color(0.95, 0.93, 0.95), 0.0, 40)
		a.tour([Vector2(3.72, 0.60), Vector2(2.0, 0.72), Vector2(0, 0.86)], g, A.HERBE, Color.WHITE, 0.0, 30)
		a.gazon([Vector2(3.6, 0.62), Vector2(2.0, 0.72), Vector2(0.4, 0.84)], g, 150, 0.42)
		_bulle(g + Vector3(0, 0.66, 0), 3.85, 4.7, 10)
		_arbre(g + Vector3(0, 0.8, 0), 3.9)
		a.tour([Vector2(0.5, 0), Vector2(0.5, 0.16), Vector2(0, 0.34)], g + Vector3(0, 5.32, 0), A.COQUE, A.ORANGE, 3.0, 18)
		_couloir(Vector3(0.1, 0.9, -1.8), Vector3(0.35, 0.9, -6.6), 0.62)

func _portail(p: Vector3, tour_y: float) -> void:
	a.tour([Vector2(1.75, -0.4), Vector2(1.70, 0.14), Vector2(1.55, 0.22), Vector2(0, 0.22)], p, A.METAL, A.SOMBRE, 3.0, 30)
	a.tour([Vector2(1.2, 0.225), Vector2(1.2, 0.25), Vector2(1.02, 0.25), Vector2(1.02, 0.225)], p, A.UNIE, LUEUR, 2.0, 30)
	var gb := a.base
	a.base = a._pose(p, Vector3(0, tour_y, 0))
	var arc := []
	var fil := []
	for k in 21:
		var u := lerpf(-52.0, 232.0, k / 20.0)
		arc.append(Vector3(cos(deg_to_rad(u)) * 1.5, 1.42 + sin(deg_to_rad(u)) * 1.5, 0))
		fil.append(Vector3(cos(deg_to_rad(u)) * 1.32, 1.42 + sin(deg_to_rad(u)) * 1.32, 0))
	a.tuyau(arc, 0.17, A.COQUE, A.BLANC, 3.0, 12)
	a.tuyau(fil, 0.05, A.UNIE, LUEUR, 2.0, 8)
	for k in [3, 10, 17]:
		a.boule(Vector3.ONE * 0.24, arc[k], A.COQUE, A.ORANGE, 3.0, 12)
	a.base = gb

# --- L'Arche --------------------------------------------------------------------------------------------------

func _helice(p: Vector3, h: float, r: float) -> void:
	var un := []
	var deux := []
	for k in 25:
		var g := k * 26.0
		un.append(p + _p(g, r, h * k / 24.0))
		deux.append(p + _p(g + 180.0, r, h * k / 24.0))
		if k % 2 == 0:
			a.tuyau([un[-1], deux[-1]], 0.022, A.UNIE, Color(1.0, 0.95, 0.8), 2.0, 5)
	a.tuyau(un, 0.055, A.UNIE, LUEUR, 2.0, 7)
	a.tuyau(deux, 0.055, A.UNIE, Color(1.0, 0.70, 0.35), 2.0, 7)

func _couveuse(p: Vector3, c: Color) -> void:
	a.tour([Vector2(0.52, -0.3), Vector2(0.52, 0.42), Vector2(0.44, 0.52), Vector2(0, 0.52)], p, A.COQUE, A.BLANC, 3.0, 20)
	a.tour([Vector2(0.53, 0.18), Vector2(0.55, 0.20), Vector2(0.55, 0.30), Vector2(0.53, 0.32)], p, A.UNIE, c, 2.0, 20)
	a.tour([Vector2(0.42, 0.52), Vector2(0.42, 1.45)], p, A.UNIE, Color.WHITE, 0.0, 18, Vector3.ZERO, 0, 360, true)
	a.boule(Vector3(0.20, 0.27, 0.20), p + Vector3(0, 0.90, 0), A.UNIE, Color(0.98, 0.92, 0.80), 3.0, 12)
	a.tour([Vector2(0.44, 1.44), Vector2(0.50, 1.48), Vector2(0.46, 1.64), Vector2(0, 1.74)], p, A.COQUE, c, 3.0, 20)

func _arche(n: int) -> void:
	_dalle(4.4 if n < 2 else 5.4)
	a.tour([Vector2(3.7, 0.205), Vector2(3.5, 0.215)], Vector3.ZERO, A.UNIE, Color(0.40, 0.72, 0.46), 0.0, 36)
	if n == 0:
		_pancarte(Vector3(0, 0, 3.6), Color(0.40, 0.80, 0.50))
		a.boule(Vector3(0.20, 0.27, 0.08), Vector3(0, 1.66, 3.72), A.UNIE, Color(0.98, 0.92, 0.80), 3.0, 14)
		a.caisse(Vector3(-1.5, 0.2, -1.0), 0.8, 20)
		a.caisse(Vector3(-0.5, 0.2, -1.4), 0.65, 55, A.TURQUOISE)
		return
	var r: float = [0.0, 2.35, 2.35, 2.75][n]
	var h: float = [0.0, 4.3, 4.3, 5.6][n]
	a.tour([Vector2(r + 0.35, 0.1), Vector2(r + 0.35, 0.95), Vector2(r + 0.22, 1.10), Vector2(r - 0.1, 1.10)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 40)
	a.tour([Vector2(r + 0.36, 0.42), Vector2(r + 0.40, 0.45), Vector2(r + 0.40, 0.66), Vector2(r + 0.36, 0.70)], Vector3.ZERO, A.COQUE, Color(0.42, 0.78, 0.52), 3.0, 40)
	a.tour([Vector2(r, 1.02), Vector2(0, 1.12)], Vector3.ZERO, A.HERBE, Color.WHITE, 0.0, 24)
	a.gazon([Vector2(r - 0.1, 1.04), Vector2(0.5, 1.10)], Vector3.ZERO, 90, 0.45)
	_bulle(Vector3(0, 1.08, 0), r + 0.1, h, 10)
	_helice(Vector3(0, 1.15, 0), h * 0.72, 0.42)
	a.tour([Vector2(0.42, 0.0), Vector2(0.42, 0.12), Vector2(0.2, 0.5), Vector2(0, 0.9)], Vector3(0, 1.08 + h - 0.05, 0), A.COQUE, A.ORANGE, 3.0, 18)
	a.porte(Vector3(0, 0.2, r + 0.42), 0.0, false, 1.8)
	_couveuse(Vector3(-3.55, 0.2, 1.5), LUEUR)
	_couveuse(Vector3(3.55, 0.2, 1.5), Color(1.0, 0.72, 0.36))
	a.lampadaire(Vector3(-1.6, 0.2, 3.7), 1.9)
	if n >= 2:
		_voliere(Vector3(-4.1, 0.2, -1.6))
		var m := Vector3(3.9, 0.2, -1.7)                          # la mare
		a.tour([Vector2(1.55, -0.2), Vector2(1.5, 0.22), Vector2(1.28, 0.26), Vector2(1.22, 0.10)], m, A.PIERRE, Color.WHITE, 0.0, 26)
		a.tour([Vector2(1.26, 0.14), Vector2(0, 0.15)], m, A.UNIE, Color(0.22, 0.52, 0.66), 4.0, 26)      # 4 : de l'eau, voir batisse.gdshader
		for k in 12:
			a.touffe(m + _p(180 + k * 14.0, 1.18, 0.12), Vector3.UP, 0.85, k)
		for k in 4:
			a.tour([Vector2(0.20, 0.17), Vector2(0, 0.18)], m + _p(k * 80.0, 0.7), A.UNIE, Color(0.42, 0.66, 0.26), 0.0, 10)
	if n >= 3:                                                    # les anneaux et la tour des nids
		for k in 2:
			var g := a.base
			a.base = a._pose(Vector3(0, 4.0, 0), Vector3(16.0 if k else -13.0, 0, 12.0 if k else -18.0))
			var rr := 3.35 + k * 0.35
			a.tour([Vector2(rr, -0.05), Vector2(rr + 0.10, 0.0), Vector2(rr, 0.05), Vector2(rr - 0.05, 0.0), Vector2(rr, -0.05)], Vector3.ZERO, A.UNIE, LUEUR if k else Color(1.0, 0.78, 0.42), 2.0, 56)
			a.base = g
		var t := Vector3(0, 0.2, -4.3)
		a.tuyau([t - Vector3(0, 0.3, 0), t + Vector3(0, 7.2, 0)], 0.16, A.BOIS, A.NOYER, 0.0, 10)
		for k in 4:
			var q := t + _p(k * 100.0 + 20, 0.62, 3.0 + k * 1.15)
			a.tour([Vector2(0.0, -0.40), Vector2(0.34, -0.26), Vector2(0.40, 0.12), Vector2(0.0, 0.52)], q, A.COQUE, [A.ORANGE, A.TURQUOISE, A.BLANC, Color(0.5, 0.8, 0.5)][k], 3.0, 16)
			a.boule(Vector3(0.12, 0.12, 0.06), q + (q - t).normalized() * Vector3(1, 0, 1) * 0.40, A.UNIE, Color(0.12, 0.10, 0.10), 0.0, 10)
			a.tuyau([Vector3(t.x, q.y - 0.1, t.z), q - Vector3(0, 0.1, 0)], 0.05, A.BOIS, A.MIEL, 0.0, 6)
		_toit_plante(0.9, 7.2, 0.5, 26, t)

func _voliere(p: Vector3) -> void:
	a.tour([Vector2(1.45, -0.2), Vector2(1.45, 0.35), Vector2(1.35, 0.42), Vector2(0, 0.40)], p, A.COQUE, A.TURQUOISE, 3.0, 26)
	a.gazon([Vector2(1.3, 0.42), Vector2(0.2, 0.42)], p, 30, 0.35)
	_bulle(p + Vector3(0, 0.42, 0), 1.35, 2.5, 8, A.ORANGE)
	a.tuyau([p + Vector3(0, 0.3, 0), p + Vector3(0.05, 1.5, 0), p + Vector3(-0.1, 2.3, 0.1)], 0.07, A.BOIS, A.NOYER, 0.0, 7)
	for k in 3:
		a.tuyau([p + Vector3(0, 1.2 + k * 0.4, 0), p + _p(k * 130.0, 0.75, 1.5 + k * 0.42)], 0.04, A.BOIS, A.NOYER, 0.0, 6)
		for i in 6:
			a.feuille(p + _p(k * 130.0, 0.5 + 0.06 * i, 1.42 + k * 0.42), _p(k * 130.0 + i * 60.0, 1.0, 0.4), 0.3, 0.13, Color(0.45, 0.66, 0.2), 0.3, A.UNIE, 2)

# --- Le garage ---------------------------------------------------------------------------------------------------

func _voute(p: Vector3, l: float, h: float, z0: float, z1: float, c: Color) -> void:
	var dehors := []
	var dedans := []
	for i in 19:
		var u := i / 18.0 * PI
		var x := -cos(u) * l * 0.5
		var y := pow(sin(u), 0.62) * h
		var ligne := []
		var int_ := []
		for j in 5:
			var z := lerpf(z0, z1, j / 4.0)
			ligne.append(p + Vector3(x, y, z))
			int_.append(p + Vector3(x * 0.965, y * 0.965, z))
		dehors.append(ligne)
		dedans.append(int_)
	a.nappe(dehors, A.COQUE, c, 3.0)
	a.nappe(dedans, A.BOIS, A.MIEL)
	for z in [z0, lerpf(z0, z1, 0.5), z1]:
		var arc := []
		for i in 19:
			var u := i / 18.0 * PI
			arc.append(p + Vector3(-cos(u) * l * 0.505, pow(sin(u), 0.62) * h * 1.005, z))
		a.tuyau(arc, 0.13 if z == z1 else 0.07, A.COQUE, A.ORANGE, 3.0, 8)
	var fond := []                                                # le mur du fond
	for i in 19:
		var u := i / 18.0 * PI
		fond.append([p + Vector3(-cos(u) * l * 0.49, 0, z0 + 0.06), p + Vector3(-cos(u) * l * 0.49, pow(sin(u), 0.62) * h * 0.98, z0 + 0.06)])
	a.nappe(fond, A.BOIS, A.NOYER)

func _pneus(p: Vector3, n: int) -> void:
	for k in n:
		a.tour([Vector2(0.24, 0.0), Vector2(0.42, 0.02), Vector2(0.46, 0.14), Vector2(0.42, 0.26), Vector2(0.24, 0.28), Vector2(0.24, 0.0)], p + Vector3(0.04 * sin(k * 2.0), k * 0.28, 0), A.UNIE, Color(0.13, 0.13, 0.15), 0.0, 20)

func _garage(n: int) -> void:
	a.rond(Vector3(8.6, 0.9, 7.6), 0.18, Vector3(0, -0.23, 0.2), A.PIERRE, Color(0.9, 0.89, 0.92))
	for x in [-1.9, 1.9]:
		a.rond(Vector3(0.14, 0.03, 4.8), 0.01, Vector3(x, 0.225, 1.2), A.UNIE, Color(0.98, 0.78, 0.25))
	if n == 0:
		_pancarte(Vector3(0, 0.1, 3.4), A.ORANGE)
		a.tour([Vector2(0.22, -0.05), Vector2(0.22, 0.05), Vector2(0.10, 0.05), Vector2(0.10, -0.05)], Vector3(0, 1.65, 3.52), A.METAL, A.SOMBRE, 3.0, 16, Vector3(90, 0, 0))
		for x in [-3.7, 3.7]:
			for z in [-3.0, 3.4]:
				a.tour([Vector2(0.28, 0.2), Vector2(0.20, 0.26), Vector2(0.03, 0.85), Vector2(0, 0.86)], Vector3(x, 0, z), A.UNIE, A.ORANGE, 0.0, 14)
		return
	_voute(Vector3(0, 0.2, 0), 7.8, 4.3, -3.3, 1.5, A.BLANC)
	a.rond(Vector3(2.2, 0.12, 0.8), 0.04, Vector3(-2.3, 1.12, -2.7), A.BOIS, A.MIEL)
	for x in [-3.2, -1.4]:
		a.rond(Vector3(0.14, 0.95, 0.7), 0.04, Vector3(x, 0.65, -2.7), A.BOIS, A.NOYER)
	a.rond(Vector3(0.5, 0.3, 0.35), 0.05, Vector3(-2.7, 1.32, -2.7), A.COQUE, A.ORANGE, 3.0)
	a.rond(Vector3(2.0, 1.0, 0.06), 0.02, Vector3(-2.2, 2.1, -3.15), A.BOIS, A.MIEL)            # les outils au mur
	for k in 5:
		a.tuyau([Vector3(-3.0 + k * 0.38, 1.85, -3.08), Vector3(-3.0 + k * 0.38, 2.35 - 0.06 * (k % 2), -3.08)], 0.035, A.METAL, [A.SOMBRE, A.ORANGE, A.TURQUOISE][k % 3], 3.0, 6)
	a.rond(Vector3(0.95, 1.7, 0.6), 0.06, Vector3(2.7, 1.05, -2.8), A.COQUE, ROUGE, 3.0)          # la servante
	for y in [0.55, 0.95, 1.35]:
		a.rond(Vector3(0.7, 0.05, 0.08), 0.02, Vector3(2.7, y, -2.48), A.METAL, A.SOMBRE, 3.0)
	_pneus(Vector3(1.4, 0.2, -2.6), 3)
	for z in [-1.8, 0.4]:                                         # deux rampes de lumière
		a.rond(Vector3(3.0, 0.08, 0.2), 0.03, Vector3(0, 4.0, z), A.UNIE, Color(1.0, 0.92, 0.74), 2.0)
	a.rond(Vector3(3.4, 0.72, 0.16), 0.08, Vector3(0, 4.55, 1.72), A.COQUE, A.TURQUOISE, 3.0)     # l'enseigne : une clé et une roue
	a.tour([Vector2(0.25, -0.06), Vector2(0.25, 0.06), Vector2(0.12, 0.06), Vector2(0.12, -0.06)], Vector3(-0.8, 4.55, 1.86), A.COQUE, A.BLANC, 3.0, 18, Vector3(90, 0, 0))
	a.tuyau([Vector3(-0.2, 4.55, 1.86), Vector3(0.9, 4.55, 1.86)], 0.07, A.COQUE, A.BLANC, 3.0, 8)
	a.boule(Vector3(0.18, 0.18, 0.07), Vector3(0.98, 4.55, 1.86), A.COQUE, A.BLANC, 3.0, 10)
	if n >= 2:
		for k in 3:                                               # le toit : soleil d'un côté, herbe de l'autre
			a.solaire(Vector3(1.95, 4.0, -2.4 + k * 1.45), 1.7, 1.25, Vector3(0, 0, -34))
		var pre := []
		for i in 5:
			var u := lerpf(0.20, 0.44, i / 4.0) * PI
			var l := []
			for j in 4:
				l.append(Vector3(-cos(u) * 4.02, 0.2 + pow(sin(u), 0.62) * 4.43, -3.1 + j * 1.45))
			pre.append(l)
		a.nappe(pre, A.HERBE, Color.WHITE)
		for k in 70:
			var i := int(fposmod(k * 0.7549, 1.0) * 4.0)
			var j := int(fposmod(k * 0.5698, 1.0) * 3.0)
			var q: Vector3 = pre[i][j].lerp(pre[i + 1][j + 1], fposmod(k * 0.618, 1.0))
			a.touffe(q, Vector3(-0.6, 1, 0).normalized(), 0.36, k, Color(1.0, 0.85, 0.3) if k % 6 == 0 else Color.TRANSPARENT)
		var g := Vector3(-3.6, 0.2, 3.0)                          # la grue d'atelier
		a.tour([Vector2(0.4, 0), Vector2(0.34, 0.2), Vector2(0.16, 0.26)], g, A.METAL, A.SOMBRE, 3.0, 16)
		a.tuyau([g, g + Vector3(0, 3.1, 0)], 0.13, A.COQUE, A.ORANGE, 3.0, 10)
		a.tuyau([g + Vector3(-0.5, 2.9, -0.1), g + Vector3(2.3, 3.4, 0.4)], 0.10, A.COQUE, A.ORANGE, 3.0, 10)
		a.tuyau([g + Vector3(2.1, 3.36, 0.37), g + Vector3(2.1, 2.2, 0.37)], 0.02, A.METAL, A.SOMBRE, 3.0, 5)
		a.tuyau([g + Vector3(2.1, 2.2, 0.37), g + Vector3(2.22, 2.05, 0.37), g + Vector3(2.1, 1.92, 0.37), g + Vector3(2.0, 2.0, 0.37)], 0.035, A.METAL, A.SOMBRE, 3.0, 6)
		var b := Vector3(3.6, 0.2, 3.0)                           # la borne de recharge
		a.rond(Vector3(0.6, 1.5, 0.45), 0.1, b + Vector3(0, 0.75, 0), A.COQUE, A.BLANC, 3.0)
		a.rond(Vector3(0.36, 0.3, 0.05), 0.02, b + Vector3(0, 1.15, 0.23), A.UNIE, LUEUR, 2.0)
		a.tuyau([b + Vector3(0.3, 0.9, 0), b + Vector3(0.6, 0.5, 0.1), b + Vector3(0.45, 0.2, 0.3), b + Vector3(0.1, 0.7, 0.28)], 0.035, A.UNIE, A.SOMBRE, 0.0, 6)
	if n >= 3:                                                    # le mât du dirigeable, le poste de contrôle, les balises
		var m := Vector3(-5.4, 0, -1.6)
		for k in 4:
			a.tuyau([m + _p(k * 90.0 + 45, 0.9, -0.3), m + _p(k * 90.0 + 45, 0.20, 9.0)], 0.07, A.COQUE, A.BLANC, 3.0, 7)
			for i in 6:
				a.tuyau([m + _p(k * 90.0 + 45, lerpf(0.9, 0.2, i / 6.0), 1.5 * i), m + _p(k * 90.0 + 135, lerpf(0.9, 0.2, (i + 1) / 6.0), 1.5 * i + 1.5)], 0.03, A.METAL, A.ORANGE, 3.0, 5)
		a.tour([Vector2(0.2, 9.0), Vector2(0.75, 9.12), Vector2(0.75, 9.26), Vector2(0.2, 9.4), Vector2(0, 9.9)], m, A.COQUE, A.ORANGE, 3.0, 20)
		a.boule(Vector3.ONE * 0.16, m + Vector3(0, 10.0, 0), A.UNIE, ROUGE, 2.0, 10)
		var v := Vector3(5.3, 0, -1.4)
		a.tour([Vector2(1.15, -0.5), Vector2(1.10, 0.2), Vector2(0.80, 0.6), Vector2(0.74, 3.0), Vector2(1.25, 3.5)], v, A.COQUE, A.BLANC, 3.0, 26)
		var gb := a.base
		a.base = Transform3D(Basis.IDENTITY, v)
		_baie(1.28, 3.55, 4.55, 90, 359)
		a.base = gb
		_toit_plante(1.5, 4.72, 0.55, 40, v)
		for k in 8:
			a.boule(Vector3(0.12, 0.09, 0.12), Vector3(-4.0 + 8.0 * (k % 4) / 3.0, 0.24, 3.85 if k < 4 else -3.45), A.UNIE, A.LAMPE if k % 2 else LUEUR, 2.0, 8)

# --- La pièce du QG ------------------------------------------------------------------------------------------------

## Une pièce ronde, coupée devant comme une maison de poupée : on voit dedans depuis +z.
func _salle(r: float) -> void:
	a.tour([Vector2(r + 0.35, -0.55), Vector2(r + 0.35, 0.0), Vector2(r, 0.02)], Vector3.ZERO, A.COQUE, A.SOMBRE, 3.0, 64)
	a.tour([Vector2(r, 0.0), Vector2(r * 0.62, 0.0), Vector2(0, 0.0)], Vector3.ZERO, A.BOIS, Color(0.90, 0.80, 0.68), 0.0, 64)
	a.tour([Vector2(r - 0.05, 0.01), Vector2(r - 0.18, 0.015)], Vector3.ZERO, A.UNIE, Color(1.0, 0.80, 0.50), 2.0, 64)
	a.tour([Vector2(2.35, 0.012), Vector2(2.30, 0.035), Vector2(0, 0.035)], Vector3.ZERO, A.TOILE, Color(0.38, 0.62, 0.60), 0.0, 48)
	for q in [2.15, 1.75]:
		a.tour([Vector2(q, 0.038), Vector2(q - 0.12, 0.040)], Vector3.ZERO, A.TOILE, Color(0.98, 0.86, 0.66), 0.0, 48)
	var de := 172.0
	var fi := 368.0
	a.tour([Vector2(r, 0.0), Vector2(r, 1.05)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 72, Vector3.ZERO, de, fi)
	a.tour([Vector2(r - 0.05, 1.02), Vector2(r - 0.09, 1.06), Vector2(r - 0.09, 1.14), Vector2(r - 0.02, 1.18)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 72, Vector3.ZERO, de, fi)
	a.tour([Vector2(r, 1.10), Vector2(r, 2.6), Vector2(r - 0.18, 3.15), Vector2(r - 0.55, 3.55)], Vector3.ZERO, A.COQUE, Color(0.93, 0.92, 0.89), 3.0, 72, Vector3.ZERO, de, fi)
	a.tour([Vector2(r - 0.55, 3.50), Vector2(r - 0.62, 3.55), Vector2(r - 0.62, 3.66), Vector2(r - 0.50, 3.70), Vector2(r + 0.05, 3.2)], Vector3.ZERO, A.COQUE, A.SOMBRE, 3.0, 72, Vector3.ZERO, de, fi)
	a.tour([Vector2(r - 0.34, 3.27), Vector2(r - 0.46, 3.38)], Vector3.ZERO, A.UNIE, Color(1.0, 0.86, 0.62), 2.0, 72, Vector3.ZERO, de + 2, fi - 2)
	for k in 9:
		var g := lerpf(de, fi, k / 8.0)
		if absf(g - 270.0) < 12.0:
			continue
		var pts := []
		for q in [Vector2(r - 0.02, 0.0), Vector2(r - 0.02, 2.6), Vector2(r - 0.20, 3.13), Vector2(r - 0.56, 3.52)]:
			pts.append(_p(g, q.x, q.y))
		a.tuyau(pts, 0.10, A.COQUE, A.BLANC, 3.0, 8)
	for cote in [[8.0, 78.0], [102.0, 172.0]]:                    # le muret de devant, ouvert au milieu
		a.tour([Vector2(r - 0.10, 0.0), Vector2(r - 0.10, 0.44), Vector2(r + 0.10, 0.44), Vector2(r + 0.10, 0.0)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 72, Vector3.ZERO, cote[0], cote[1])
		a.tour([Vector2(r - 0.14, 0.44), Vector2(r - 0.14, 0.52), Vector2(r + 0.14, 0.52), Vector2(r + 0.14, 0.44)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 72, Vector3.ZERO, cote[0], cote[1])
	for g in [78.0, 102.0]:
		a.tuyau([_p(g, r, 0), _p(g, r, 1.15)], 0.09, A.COQUE, A.ORANGE, 3.0, 10)
		a.boule(Vector3.ONE * 0.12, _p(g, r, 1.22), A.UNIE, A.LAMPE, 2.0, 10)
	a.rond(Vector3(1.9, 0.05, 0.9), 0.02, Vector3(0, 0.03, r - 0.6), A.TOILE, A.ORANGE)             # le paillasson

func _int_socle() -> void:                                        # le projecteur de la planète
	a.tour([Vector2(1.10, 0.0), Vector2(1.10, 0.10), Vector2(0.95, 0.16), Vector2(0.62, 0.30), Vector2(0.55, 0.62), Vector2(0.72, 0.80), Vector2(0.98, 0.86), Vector2(0.98, 0.94), Vector2(0.86, 0.95), Vector2(0.80, 0.88), Vector2(0, 0.86)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 40)
	a.tour([Vector2(0.99, 0.87), Vector2(1.02, 0.88), Vector2(1.02, 0.92), Vector2(0.99, 0.93)], Vector3.ZERO, A.UNIE, LUEUR, 2.0, 40)
	a.tour([Vector2(0.62, 0.885), Vector2(0.45, 0.89)], Vector3.ZERO, A.UNIE, LUEUR, 2.0, 32)
	for k in 6:
		a.rond(Vector3(0.10, 0.34, 0.06), 0.02, _p(k * 60.0, 0.60, 0.48), A.COQUE, A.ORANGE, 3.0, Vector3(0, 90 - k * 60.0, 0))

func _int_hublot() -> void:                                       # le grand hublot ; l'espace est un disque ajouté par le jeu
	a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.95, 0))
	a.tour([Vector2(1.42, -0.25), Vector2(1.42, 0.10), Vector2(1.34, 0.18), Vector2(1.16, 0.18), Vector2(1.10, 0.08), Vector2(1.10, -0.2)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 48)
	for k in 12:
		a.boule(Vector3(0.05, 0.04, 0.05), _p(k * 30.0, 1.26, 0.19), A.METAL, A.SOMBRE, 3.0, 8)
	a.base = Transform3D.IDENTITY
	a.rond(Vector3(2.3, 0.34, 0.62), 0.12, Vector3(0, 0.34, 0.30), A.TOILE, A.TURQUOISE)          # une banquette pour regarder
	a.rond(Vector3(2.4, 0.24, 0.66), 0.05, Vector3(0, 0.12, 0.30), A.BOIS, A.NOYER)
	for x in [-0.75, 0.70]:
		a.rond(Vector3(0.46, 0.40, 0.16), 0.08, Vector3(x, 0.66, 0.12), A.TOILE, A.ORANGE if x > 0 else Color(0.98, 0.86, 0.66), 0.0, Vector3(-18, 0, x * 12))

func _int_etabli() -> void:
	a.rond(Vector3(2.6, 0.13, 0.95), 0.04, Vector3(0, 0.95, 0), A.BOIS, A.MIEL)
	for x in [-1.1, 1.1]:
		a.rond(Vector3(0.40, 0.90, 0.80), 0.05, Vector3(x, 0.45, 0), A.COQUE, A.TURQUOISE, 3.0)
		for y in [0.25, 0.50, 0.75]:
			a.rond(Vector3(0.26, 0.04, 0.06), 0.015, Vector3(x, y, 0.42), A.METAL, A.SOMBRE, 3.0)
	a.rond(Vector3(2.6, 1.25, 0.08), 0.03, Vector3(0, 1.78, -0.42), A.BOIS, A.NOYER)
	for k in 7:                                                   # clés, tournevis, marteau
		var x := -1.1 + k * 0.22
		a.tuyau([Vector3(x, 1.45, -0.35), Vector3(x, 1.95 - 0.08 * (k % 3), -0.35)], 0.03, A.METAL, [A.SOMBRE, A.ORANGE, A.TURQUOISE][k % 3], 3.0, 7)
		a.rond(Vector3(0.12, 0.12, 0.05), 0.03, Vector3(x, 1.98 - 0.08 * (k % 3), -0.35), A.METAL, A.SOMBRE, 3.0)
	a.rond(Vector3(0.80, 0.80, 0.03), 0.01, Vector3(0.82, 1.80, -0.36), A.UNIE, Color(0.16, 0.34, 0.60))     # un plan
	for k in 5:
		a.rond(Vector3(0.56 - 0.06 * (k % 3), 0.02, 0.02), 0.005, Vector3(0.80, 1.52 + k * 0.13, -0.335), A.UNIE, Color(0.80, 0.92, 1.0), 2.0)
	var d := Vector3(0.05, 1.18, 0.02)                            # un drone ouvert, en réparation
	a.boule(Vector3(0.30, 0.13, 0.26), d, A.COQUE, A.BLANC, 3.0, 18)
	a.boule(Vector3(0.09, 0.07, 0.05), d + Vector3(0, 0.02, 0.24), A.UNIE, LUEUR, 2.0, 10)
	for k in 4:
		a.tuyau([d, d + _p(45 + k * 90, 0.46, 0.05)], 0.025, A.METAL, A.SOMBRE, 3.0, 6)
		a.tour([Vector2(0.17, 0.0), Vector2(0.17, 0.02), Vector2(0, 0.03)], d + _p(45 + k * 90, 0.46, 0.05), A.UNIE, A.ORANGE, 3.0, 14)
	a.rond(Vector3(0.46, 0.28, 0.30), 0.05, Vector3(-0.95, 1.16, 0.12), A.COQUE, ROUGE, 3.0)
	a.tuyau([Vector3(-1.12, 1.28, 0.12), Vector3(-0.95, 1.44, 0.12), Vector3(-0.78, 1.28, 0.12)], 0.025, A.METAL, A.SOMBRE, 3.0, 6)
	a.tuyau([Vector3(1.1, 1.0, -0.2), Vector3(1.12, 1.55, -0.1), Vector3(0.82, 1.85, 0.18)], 0.03, A.METAL, A.ORANGE, 3.0, 7)      # la lampe
	a.tour([Vector2(0.15, 0.0), Vector2(0.06, 0.14), Vector2(0, 0.15)], Vector3(0.80, 1.76, 0.20), A.COQUE, A.ORANGE, 3.0, 16)
	a.boule(Vector3(0.10, 0.05, 0.10), Vector3(0.80, 1.76, 0.20), A.UNIE, Color(1.0, 0.92, 0.72), 2.0, 10)
	a.tour([Vector2(0.24, 0.0), Vector2(0.26, 0.5), Vector2(0.20, 0.55)], Vector3(1.1, 0.0, 0.75), A.TOILE, Color(0.85, 0.75, 0.60), 0.0, 16)

func _int_table() -> void:                                        # la table des villages : la carte en relief
	a.tour([Vector2(0.55, 0.0), Vector2(0.50, 0.08), Vector2(0.16, 0.16), Vector2(0.16, 0.72)], Vector3.ZERO, A.BOIS, A.NOYER, 0.0, 24)
	a.tour([Vector2(0.9, 0.70), Vector2(1.18, 0.74), Vector2(1.20, 0.86), Vector2(1.10, 0.90), Vector2(1.06, 0.84)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 40)
	var relief := []
	for i in 9:
		var l := []
		for j in 25:
			var rr := 1.08 * i / 8.0
			var g := j * 15.0
			l.append(_p(g, rr, 0.84 + 0.07 * sin(rr * 4.0 + 1.0) * cos(deg_to_rad(g * 2.0)) * (1.0 - i / 8.0) + 0.02))
		relief.append(l)
	a.nappe(relief, A.HERBE, Color.WHITE)
	var gb := a.base
	for v in 3:
		var c := _p(v * 120.0 + 80.0, 0.55, 0.88)
		for k in [5, 3, 4][v]:
			var p := c + _p(k * 72.0 + v * 20, 0.20 if k else 0.0)
			a.base = Transform3D(Basis(Vector3.UP, k * 1.1), p)
			a.tour([Vector2(0.065, 0.0), Vector2(0.065, 0.08)], Vector3.ZERO, A.UNIE, A.BLANC if k % 2 else Color(0.80, 0.60, 0.40), 0.0, 10)
			a.tour([Vector2(0.09, 0.08), Vector2(0.05, 0.13), Vector2(0, 0.15)], Vector3.ZERO, A.UNIE, [A.ORANGE, Color(0.45, 0.66, 0.24), A.TURQUOISE][k % 3], 0.0, 10)
			a.boule(Vector3.ONE * 0.014, Vector3(0.0, 0.04, 0.066), A.UNIE, A.LAMPE, 2.0, 5)
		a.base = gb
		a.tuyau([c + Vector3(0, 0.02, 0), c + Vector3(0, 0.42, 0)], 0.008, A.METAL, A.SOMBRE, 3.0, 5)
		a.nappe([[c + Vector3(0, 0.42, 0), c + Vector3(0.16, 0.38, 0.02)], [c + Vector3(0, 0.30, 0), c + Vector3(0.16, 0.29, 0.02)]], A.TOILE, [A.ORANGE, A.TURQUOISE, Color(0.98, 0.80, 0.30)][v])
	for k in 14:
		a.touffe(_p(k * 137.5, 0.35 + 0.045 * k, 0.86), Vector3.UP, 0.10, k)
	for g in [200.0, 330.0]:                                      # deux tabourets
		a.tour([Vector2(0.20, 0.0), Vector2(0.15, 0.40), Vector2(0.25, 0.44), Vector2(0.24, 0.52), Vector2(0, 0.55)], _p(g, 1.55), A.TOILE, A.ORANGE if g > 300 else A.TURQUOISE, 0.0, 18)

func _int_plan() -> void:                                         # la maquette du QG, sous son tableau bleu
	a.rond(Vector3(2.0, 0.12, 0.9), 0.05, Vector3(0, 0.86, 0), A.COQUE, A.BLANC, 3.0)
	for x in [-0.8, 0.8]:
		a.rond(Vector3(0.12, 0.86, 0.7), 0.04, Vector3(x, 0.43, 0), A.METAL, A.SOMBRE, 3.0)
	a.rond(Vector3(2.1, 1.2, 0.10), 0.05, Vector3(0, 1.85, -0.36), A.COQUE, A.ORANGE, 3.0)
	a.rond(Vector3(1.94, 1.04, 0.05), 0.02, Vector3(0, 1.85, -0.31), A.UNIE, Color(0.12, 0.30, 0.54), 3.0)
	var craie := Color(0.72, 0.90, 1.0)
	for d in [[-0.35, -0.38, -0.35, 0.05], [0.35, -0.38, 0.35, 0.05], [-0.35, 0.05, 0.0, 0.38], [0.35, 0.05, 0.0, 0.38], [-0.35, -0.38, 0.35, -0.38], [-0.35, 0.05, 0.35, 0.05], [0.42, -0.38, 0.80, -0.38], [0.42, -0.38, 0.60, -0.08], [0.80, -0.38, 0.60, -0.08], [-0.80, -0.38, -0.44, -0.38], [-0.80, -0.38, -0.80, -0.12], [-0.44, -0.38, -0.44, -0.12], [-0.80, -0.12, -0.44, -0.12]]:
		a.tuyau([Vector3(d[0], 1.85 + d[1], -0.27), Vector3(d[2], 1.85 + d[3], -0.27)], 0.012, A.UNIE, craie, 2.0, 4)
	var m := Vector3(0, 0.92, 0.05)
	a.tour([Vector2(0.30, 0.0), Vector2(0.30, 0.03), Vector2(0, 0.03)], m, A.UNIE, Color(0.45, 0.64, 0.24), 0.0, 20)
	a.tour([Vector2(0.15, 0.03), Vector2(0.15, 0.17), Vector2(0.10, 0.27), Vector2(0, 0.30)], m, A.COQUE, A.BLANC, 3.0, 18)
	a.tour([Vector2(0.155, 0.05), Vector2(0.155, 0.08)], m, A.UNIE, A.ORANGE, 0.0, 18)
	a.boule(Vector3.ONE * 0.10, m + Vector3(-0.45, 0.04, 0.05), A.UNIE, LUEUR, 3.0, 12)
	a.tuyau([m + Vector3(0.45, 0, 0), m + Vector3(0.45, 0.42, 0)], 0.015, A.METAL, A.SOMBRE, 3.0, 5)
	for x in [-0.8, 0.78]:
		a.tuyau([m + Vector3(x, 0.03, 0.12), m + Vector3(x * 0.86, 0.03, 0.26)], 0.045, A.UNIE, Color(0.55, 0.78, 0.98), 0.0, 8)

func _int_radio() -> void:                                        # le poste de commande : sons, image, soirées
	a.rond(Vector3(1.7, 0.85, 0.75), 0.10, Vector3(0, 0.43, 0), A.COQUE, A.BLANC, 3.0)
	a.rond(Vector3(1.7, 0.10, 0.80), 0.04, Vector3(0, 0.93, 0.05), A.COQUE, A.ORANGE, 3.0, Vector3(12, 0, 0))
	for k in 3:
		var x := -0.55 + k * 0.55
		a.rond(Vector3(0.50, 0.42, 0.12), 0.05, Vector3(x, 1.38, -0.18), A.COQUE, A.SOMBRE, 3.0, Vector3(-8, -x * 24, 0))
		a.rond(Vector3(0.42, 0.33, 0.04), 0.02, Vector3(x, 1.385, -0.11), A.UNIE, [Color(0.10, 0.36, 0.34), Color(0.14, 0.42, 0.26), Color(0.40, 0.26, 0.10)][k], 2.0, Vector3(-8, -x * 24, 0))
		for i in 4:
			a.rond(Vector3(0.05, 0.05 + 0.05 * ((i * 3 + k) % 4), 0.02), 0.005, Vector3(x - 0.12 + i * 0.08, 1.33, -0.075), A.UNIE, LUEUR if k < 2 else A.LAMPE, 2.0)
	for k in 9:
		a.tour([Vector2(0.035, 0.0), Vector2(0.03, 0.05), Vector2(0, 0.055)], Vector3(-0.64 + k * 0.16, 0.99, 0.18), A.UNIE, [ROUGE, LUEUR, A.LAMPE][k % 3], 2.0 if k % 2 else 3.0, 10)
	a.tuyau([Vector3(-0.62, 1.0, 0.0), Vector3(-0.66, 1.25, 0.12), Vector3(-0.56, 1.38, 0.26)], 0.018, A.METAL, A.SOMBRE, 3.0, 6)     # le micro
	a.boule(Vector3(0.05, 0.05, 0.07), Vector3(-0.55, 1.39, 0.29), A.METAL, A.SOMBRE, 3.0, 10)
	for s in [-1.0, 1.0]:                                         # deux enceintes
		a.rond(Vector3(0.36, 0.80, 0.40), 0.07, Vector3(s * 1.12, 0.42, 0), A.BOIS, A.NOYER)
		for q in [[0.25, 0.13], [0.58, 0.09]]:
			a.tour([Vector2(q[1], 0.0), Vector2(q[1] * 0.6, 0.02), Vector2(0, 0.0)], Vector3(s * 1.12, q[0], 0.205), A.UNIE, A.SOMBRE, 3.0, 16, Vector3(90, 0, 0))

func _int_serre() -> void:                                        # le mur végétal
	for x in [-0.72, 0.72]:
		a.rond(Vector3(0.09, 2.5, 0.42), 0.03, Vector3(x, 1.25, 0), A.BOIS, A.NOYER)
	for k in 3:
		var y := 0.30 + k * 0.80
		a.jardiniere(Vector3(0, y, 0), 1.36, 0.0, k * 7)
		a.rond(Vector3(1.30, 0.05, 0.10), 0.02, Vector3(0, y + 0.76, 0.0), A.UNIE, Color(0.98, 0.80, 1.0), 2.0)
	for k in 5:
		a.boule(Vector3.ONE * 0.05, Vector3(-0.5 + k * 0.25, 0.98 - 0.03 * (k % 2) + 0.42, 0.18), A.UNIE, Color(0.95, 0.25, 0.15), 3.0, 8)

func _int_batterie() -> void:
	for k in 3:
		var x := -0.62 + k * 0.62
		a.tour([Vector2(0.27, 0.0), Vector2(0.27, 1.15), Vector2(0.20, 1.26), Vector2(0, 1.28)], Vector3(x, 0, 0), A.COQUE, A.BLANC, 3.0, 22)
		for y in [0.25, 0.50, 0.75, 1.0]:
			a.tour([Vector2(0.275, y), Vector2(0.29, y + 0.01), Vector2(0.29, y + 0.09), Vector2(0.275, y + 0.10)], Vector3(x, 0, 0), A.UNIE, Color(1.0, 0.82, 0.30) if y < 0.9 or k < 2 else Color(0.35, 0.32, 0.25), 2.0 if y < 0.9 or k < 2 else 0.0, 22)
	a.tuyau([Vector3(-0.62, 1.26, 0), Vector3(-0.31, 1.50, 0), Vector3(0, 1.26, 0), Vector3(0.31, 1.50, 0), Vector3(0.62, 1.26, 0)], 0.04, A.METAL, A.ORANGE, 3.0, 7)

func _int_antenne() -> void:                                      # la baie de liaison longue distance
	a.rond(Vector3(1.0, 2.2, 0.55), 0.07, Vector3(0, 1.1, 0), A.COQUE, A.SOMBRE, 3.0)
	for k in 7:
		a.rond(Vector3(0.84, 0.20, 0.05), 0.02, Vector3(0, 0.34 + k * 0.26, 0.28), A.METAL, Color(0.62, 0.66, 0.72), 3.0)
		for i in 5:
			a.boule(Vector3.ONE * 0.022, Vector3(-0.32 + i * 0.09, 0.34 + k * 0.26, 0.31), A.UNIE, [LUEUR, A.LAMPE, ROUGE][(i * 2 + k) % 3], 2.0, 6)
	a.tour([Vector2(0.05, 0.0), Vector2(0.24, 0.05), Vector2(0.40, 0.22), Vector2(0.37, 0.22), Vector2(0.2, 0.08), Vector2(0, 0.04)], Vector3(0, 2.32, 0.02), A.COQUE, A.BLANC, 3.0, 20, Vector3(38, 0, 0))

func _int_teleport() -> void:
	_portail(Vector3.ZERO, 0.0)

func _int_arbre() -> void:
	a.tour([Vector2(0.44, 0.0), Vector2(0.58, 0.50), Vector2(0.60, 0.58), Vector2(0.52, 0.58), Vector2(0.48, 0.50), Vector2(0, 0.50)], Vector3.ZERO, A.COQUE, A.TURQUOISE, 3.0, 24)
	a.tour([Vector2(0.5, 0.52), Vector2(0, 0.56)], Vector3.ZERO, A.TERRE, Color.WHITE, 0.0, 16)
	_arbre(Vector3(0, 0.5, 0), 2.7)

func _int_nid() -> void:                                          # le coin de Pousse : son socle de charge, une plante, des caisses
	a.tour([Vector2(0.62, 0.0), Vector2(0.60, 0.12), Vector2(0.50, 0.16), Vector2(0, 0.16)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 24)
	a.tour([Vector2(0.44, 0.165), Vector2(0.36, 0.17)], Vector3.ZERO, A.UNIE, LUEUR, 2.0, 24)
	a.rond(Vector3(0.30, 1.0, 0.18), 0.06, Vector3(0, 0.55, -0.62), A.COQUE, A.BLANC, 3.0)
	a.boule(Vector3(0.06, 0.06, 0.04), Vector3(0, 0.85, -0.52), A.UNIE, LUEUR, 2.0, 8)
	a.caisse(Vector3(-1.05, 0, -0.1), 0.62, 18)
	a.caisse(Vector3(-0.98, 0.5, -0.12), 0.44, 40, A.TURQUOISE)
	a.tour([Vector2(0.15, 0.0), Vector2(0.20, 0.26), Vector2(0.0, 0.25)], Vector3(0.92, 0, -0.1), A.UNIE, A.ORANGE, 0.0, 14)
	for k in 7:
		a.feuille(Vector3(0.92, 0.24, -0.1), _p(k * 51.0, 0.6, 1.0), 0.55, 0.17, Color(0.42, 0.66, 0.22), 0.4)

# --- La salle d'arcade -------------------------------------------------------------------------------------------

const ROSE := Color(1.0, 0.45, 0.62)

func _etoile(p: Vector3, r: float, c: Color, sorte: float, tour := Vector3(90, 0, 0)) -> void:
	for k in 5:
		a.base = Transform3D(Basis.from_euler(Vector3(deg_to_rad(tour.x - 90.0), 0, 0)), p) * Transform3D(Basis(Vector3.BACK, deg_to_rad(k * 72.0)), Vector3.ZERO)
		a.rond(Vector3(r * 0.52, r * 0.95, 0.10), 0.04, Vector3(0, r * 0.42, 0), A.UNIE, c, sorte)
	a.base = Transform3D.IDENTITY

func _salle_jeux(n: int) -> void:
	_dalle(4.5)
	if n == 0:
		_pancarte(Vector3(0, 0.1, 3.3), ROSE)
		_etoile(Vector3(0, 1.72, 3.44), 0.30, ROSE, 3.0)
		for g in [30.0, 150.0, 210.0, 330.0]:
			a.tour([Vector2(0.28, 0.2), Vector2(0.20, 0.26), Vector2(0.03, 0.85), Vector2(0, 0.86)], _p(g, 3.7), A.UNIE, ROSE, 0.0, 14)
		return
	a.tour([Vector2(4.0, 0.2), Vector2(4.0, 1.0)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 60)
	a.tour([Vector2(4.06, 0.95), Vector2(4.10, 1.0), Vector2(4.10, 1.12), Vector2(4.02, 1.16)], Vector3.ZERO, A.COQUE, ROSE, 3.0, 60)
	a.tour([Vector2(4.0, 1.1), Vector2(4.0, 2.7), Vector2(3.8, 3.05)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 60)
	a.tour([Vector2(4.05, 2.72), Vector2(4.45, 2.85), Vector2(4.45, 3.0), Vector2(3.7, 3.25)], Vector3.ZERO, A.COQUE, A.TURQUOISE, 3.0, 60)
	for k in 30:                                                  # une ronde d'ampoules sous le toit
		a.boule(Vector3.ONE * 0.085, _p(k * 12.0, 4.42, 2.80), A.UNIE, [A.LAMPE, ROSE, LUEUR][k % 3], 2.0, 8)
	a.tour([Vector2(3.75, 3.2), Vector2(3.0, 4.0), Vector2(1.7, 4.6), Vector2(0, 4.8)], Vector3.ZERO, A.HERBE, Color.WHITE, 0.0, 40)
	for k in 60:
		var r := 3.3 * sqrt(fposmod(k * 0.618, 1.0))
		a.touffe(_p(k * 137.5, r, 4.75 - r * r * 0.115), Vector3(0, 1, 0), 0.34, k, [ROSE, Color(1.0, 0.85, 0.35)][k % 2] if k % 4 == 0 else Color.TRANSPARENT)
	for g in [20.0, 160.0, 200.0, 340.0, 270.0]:                  # des hublots colorés
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(90.0 - g)), Vector3.ZERO)
		a.hublot(Vector3(0, 1.95, 4.0), 0.52)
		a.base = Transform3D.IDENTITY
	a.rond(Vector3(2.6, 2.7, 1.0), 0.18, Vector3(0, 1.5, 3.9), A.COQUE, A.BLANC, 3.0)          # l'entrée
	a.rond(Vector3(1.7, 2.2, 0.2), 0.10, Vector3(0, 1.3, 4.36), A.UNIE, Color(0.14, 0.09, 0.20), 3.0)
	a.tuyau([Vector3(-0.95, 0.22, 4.44), Vector3(-0.95, 2.2, 4.44), Vector3(-0.75, 2.45, 4.44), Vector3(0.75, 2.45, 4.44), Vector3(0.95, 2.2, 4.44), Vector3(0.95, 0.22, 4.44)], 0.055, A.UNIE, ROSE, 2.0, 8)
	a.rond(Vector3(3.6, 1.0, 0.26), 0.14, Vector3(0, 3.42, 4.05), A.COQUE, A.SOMBRE, 3.0)      # l'enseigne : une manette et des étoiles
	a.rond(Vector3(3.42, 0.82, 0.06), 0.10, Vector3(0, 3.42, 4.19), A.UNIE, Color(0.16, 0.10, 0.24), 3.0)
	a.rond(Vector3(1.0, 0.42, 0.08), 0.18, Vector3(0, 3.42, 4.24), A.UNIE, A.BLANC, 2.0)
	for q in [Vector3(0.26, 0.10, 0.18), Vector3(0.10, 0.26, 0.18)]:
		a.rond(q, 0.02, Vector3(-0.26, 3.42, 4.24), A.UNIE, A.SOMBRE, 0.0)
	for k in 2:
		a.boule(Vector3(0.07, 0.07, 0.06), Vector3(0.18 + k * 0.17, 3.38 + k * 0.09, 4.29), A.UNIE, ROSE if k else A.LAMPE, 2.0, 10)
	for x in [-1.18, 1.18]:
		_etoile(Vector3(x, 3.38, 4.25), 0.26, LUEUR, 2.0)
	a.jardiniere(Vector3(-2.2, 0.2, 4.0), 1.0, 0.0, 3)
	a.jardiniere(Vector3(2.2, 0.2, 4.0), 1.0, 0.0, 9)

func _int_arcade() -> void:
	var r := 8.0
	_salle(r)
	a.tour([Vector2(6.6, 0.014), Vector2(6.45, 0.018)], Vector3.ZERO, A.UNIE, ROSE, 2.0, 90)
	a.tour([Vector2(6.35, 0.014), Vector2(6.2, 0.018)], Vector3.ZERO, A.UNIE, LUEUR, 2.0, 90)
	for y in [1.35, 2.95]:                                        # des néons tout autour
		a.tour([Vector2(r - 0.04, y), Vector2(r - 0.12, y + 0.03), Vector2(r - 0.12, y + 0.09), Vector2(r - 0.04, y + 0.12)], Vector3.ZERO, A.UNIE, ROSE if y > 2.0 else LUEUR, 2.0, 80, Vector3.ZERO, 172, 368)
	for f in [[196.0, A.ORANGE], [246.0, A.TURQUOISE], [294.0, ROSE], [340.0, A.MIEL]]:       # des affiches
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(270.0 - f[0])), _p(f[0], r - 0.10))
		a.rond(Vector3(1.0, 1.35, 0.06), 0.03, Vector3(0, 2.12, 0), A.COQUE, A.BLANC, 3.0)
		a.rond(Vector3(0.88, 1.22, 0.03), 0.02, Vector3(0, 2.12, 0.035), A.UNIE, f[1])
		a.boule(Vector3(0.24, 0.24, 0.03), Vector3(0, 1.92, 0.06), A.UNIE, Color(0.98, 0.93, 0.82), 0.0, 18)      # une planète et sa pousse
		a.tuyau([Vector3(0, 2.12, 0.07), Vector3(0, 2.40, 0.07)], 0.02, A.UNIE, Color(0.36, 0.56, 0.22), 0.0, 6)
		for s in [-1.0, 1.0]:
			a.boule(Vector3(0.12, 0.055, 0.02), Vector3(s * 0.12, 2.42, 0.07), A.UNIE, Color(0.42, 0.66, 0.26), 0.0, 12, Vector3(0, 0, s * 24))
		a.base = Transform3D.IDENTITY
	for g in [40.0, 140.0]:                                       # deux poufs et une plante
		a.tour([Vector2(0.5, 0.0), Vector2(0.58, 0.22), Vector2(0.45, 0.42), Vector2(0, 0.46)], _p(g, 6.4), A.TOILE, ROSE if g < 90 else A.TURQUOISE, 0.0, 26)
		a.tour([Vector2(0.45, 0.0), Vector2(0.52, 0.20), Vector2(0.40, 0.38), Vector2(0, 0.42)], _p(g + 11.0, 6.7), A.TOILE, A.ORANGE, 0.0, 26)

func _int_hockey() -> void:
	for x in [-0.55, 0.55]:
		for z in [-0.95, 0.95]:
			a.rond(Vector3(0.16, 0.72, 0.16), 0.05, Vector3(x, 0.36, z), A.COQUE, A.SOMBRE, 3.0)
	a.rond(Vector3(1.62, 0.26, 2.72), 0.12, Vector3(0, 0.74, 0), A.COQUE, A.TURQUOISE, 3.0)
	a.rond(Vector3(1.40, 0.02, 2.48), 0.008, Vector3(0, 0.885, 0), A.UNIE, Color(0.70, 0.80, 0.90), 3.0)
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.12, 0.10, 2.70), 0.04, Vector3(s * 0.74, 0.925, 0), A.COQUE, A.BLANC, 3.0)
		for x in [-1.0, 1.0]:
			a.rond(Vector3(0.42, 0.10, 0.12), 0.04, Vector3(x * 0.53, 0.925, s * 1.28), A.COQUE, A.BLANC, 3.0)
		a.rond(Vector3(0.64, 0.12, 0.10), 0.02, Vector3(0, 0.88, s * 1.30), A.UNIE, Color(0.10, 0.08, 0.14), 0.0)
		a.tour([Vector2(0.30, 0.0), Vector2(0.285, 0.003)], Vector3(0, 0.896, s * 1.02), A.UNIE, ROSE if s > 0 else LUEUR, 0.0, 40)
	a.rond(Vector3(1.38, 0.006, 0.02), 0.002, Vector3(0, 0.896, 0), A.UNIE, ROSE, 0.0)
	a.tour([Vector2(0.22, 0.0), Vector2(0.205, 0.003)], Vector3(0, 0.896, 0), A.UNIE, ROSE, 0.0, 40)
	for z in 13:
		for x in 6:
			a.boule(Vector3(0.006, 0.002, 0.006), Vector3(-0.55 + x * 0.22, 0.896, -1.08 + z * 0.18), A.UNIE, Color(0.62, 0.70, 0.80), 0.0, 5)

func _int_circuit() -> void:                                      # une table de jardin miniature ; la piste est posée par le jeu
	for x in [-1.3, 1.3]:
		for z in [-0.75, 0.75]:
			a.rond(Vector3(0.18, 0.80, 0.18), 0.05, Vector3(x, 0.40, z), A.BOIS, A.NOYER)
	a.rond(Vector3(3.30, 0.20, 2.24), 0.08, Vector3(0, 0.80, 0), A.BOIS, A.MIEL)
	a.rond(Vector3(3.10, 0.03, 2.04), 0.01, Vector3(0, 0.897, 0), A.HERBE, Color.WHITE)
	for s in [-1.0, 1.0]:
		a.rond(Vector3(3.30, 0.09, 0.08), 0.03, Vector3(0, 0.93, s * 1.08), A.COQUE, A.ORANGE, 3.0)
		a.rond(Vector3(0.08, 0.09, 2.10), 0.03, Vector3(s * 1.61, 0.93, 0), A.COQUE, A.ORANGE, 3.0)
	for p in [Vector3(-0.62, 0.91, 0.28), Vector3(0.10, 0.91, 0.32), Vector3(1.38, 0.91, -0.62), Vector3(-1.40, 0.91, 0.82), Vector3(-0.75, 0.91, -0.62), Vector3(0.02, 0.91, -0.38), Vector3(1.40, 0.91, 0.85)]:
		a.tuyau([p, p + Vector3(0, 0.10, 0)], 0.016, A.UNIE, Color(0.50, 0.36, 0.24), 0.0, 6)
		a.boule(Vector3(0.085, 0.080, 0.085), p + Vector3(0, 0.15, 0), A.UNIE, Color(0.44, 0.68, 0.24), 0.0, 12)
		a.boule(Vector3(0.055, 0.055, 0.055), p + Vector3(0.05, 0.10, 0.03), A.UNIE, Color(0.52, 0.76, 0.28), 0.0, 10)
	a.tour([Vector2(0.11, 0.0), Vector2(0.11, 0.09), Vector2(0.07, 0.15), Vector2(0, 0.17)], Vector3(-0.30, 0.91, 0.36), A.UNIE, A.BLANC, 0.0, 16)      # un petit QG

func _int_tir() -> void:
	a.rond(Vector3(5.0, 3.0, 0.14), 0.05, Vector3(0, 1.55, -0.80), A.UNIE, Color(0.20, 0.13, 0.30), 0.0)
	for k in 26:
		a.boule(Vector3(0.03, 0.03, 0.02), Vector3(-2.3 + 4.6 * fposmod(k * 0.618, 1.0), 0.6 + 2.2 * fposmod(k * 0.377, 1.0), -0.72), A.UNIE, Color(0.95, 0.88, 0.70), 2.0, 5)
	for h in [1.18, 1.80, 2.40]:                                  # les trois étagères
		a.rond(Vector3(4.6, 0.07, 0.42), 0.02, Vector3(0, h - 0.035, -0.35), A.BOIS, A.MIEL)
		a.rond(Vector3(4.6, 0.13, 0.05), 0.02, Vector3(0, h - 0.055, -0.12), A.UNIE, ROSE if h > 2.0 else (A.TURQUOISE if h > 1.5 else A.ORANGE), 0.0)
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.62, 3.1, 0.75), 0.08, Vector3(s * 2.24, 1.55, -0.28), A.COQUE, A.TURQUOISE, 3.0)
		_etoile(Vector3(s * 2.24, 1.6, 0.12), 0.24, A.LAMPE, 2.0)
	for k in 11:                                                  # l'auvent rayé
		a.rond(Vector3(0.47, 0.10, 0.95), 0.04, Vector3(-2.3 + k * 0.46, 3.16, 0.10), A.TOILE, A.BLANC if k % 2 else ROSE, 0.0, Vector3(16, 0, 0))
		a.boule(Vector3(0.232, 0.13, 0.05), Vector3(-2.3 + k * 0.46, 3.02, 0.55), A.TOILE, A.BLANC if k % 2 else ROSE, 0.0, 12)
	a.rond(Vector3(4.4, 0.95, 0.5), 0.08, Vector3(0, 0.48, 1.05), A.BOIS, A.NOYER)                 # le comptoir
	a.rond(Vector3(4.6, 0.10, 0.66), 0.04, Vector3(0, 0.98, 1.05), A.BOIS, A.MIEL)
	for x in [-1.5, 1.6]:
		a.tour([Vector2(0.17, 0.0), Vector2(0.21, 0.20), Vector2(0.17, 0.20), Vector2(0, 0.16)], Vector3(x, 1.03, 1.05), A.TOILE, Color(0.85, 0.75, 0.60), 0.0, 16)

func _int_borne() -> void:
	a.rond(Vector3(0.94, 1.0, 0.86), 0.05, Vector3(0, 0.50, 0.0), A.COQUE, A.TURQUOISE, 3.0)
	for s in [-1.0, 1.0]:
		a.rond(Vector3(0.09, 2.30, 0.92), 0.04, Vector3(s * 0.45, 1.15, 0.0), A.COQUE, A.ORANGE, 3.0)
		a.rond(Vector3(0.02, 1.0, 0.30), 0.008, Vector3(s * 0.50, 0.85, 0.05), A.UNIE, ROSE, 2.0, Vector3(20, 0, 0))
	a.rond(Vector3(0.84, 1.12, 0.10), 0.03, Vector3(0, 1.50, 0.255), A.UNIE, Color(0.08, 0.06, 0.11), 0.0, Vector3(-12, 0, 0))
	a.rond(Vector3(0.84, 0.90, 0.40), 0.05, Vector3(0, 1.55, -0.12), A.COQUE, A.SOMBRE, 3.0)
	a.rond(Vector3(0.92, 0.34, 0.60), 0.07, Vector3(0, 2.18, 0.10), A.COQUE, A.ORANGE, 3.0)
	a.rond(Vector3(0.80, 0.23, 0.03), 0.04, Vector3(0, 2.18, 0.41), A.UNIE, Color(1.0, 0.86, 0.50), 2.0)
	a.boule(Vector3(0.09, 0.07, 0.03), Vector3(0, 2.15, 0.43), A.UNIE, Color(0.40, 0.66, 0.24), 0.0, 12)
	a.rond(Vector3(0.86, 0.09, 0.42), 0.03, Vector3(0, 1.02, 0.50), A.COQUE, A.SOMBRE, 3.0, Vector3(14, 0, 0))
	a.tuyau([Vector3(-0.20, 1.05, 0.52), Vector3(-0.20, 1.17, 0.54)], 0.015, A.METAL, A.SOMBRE, 3.0, 6)
	a.boule(Vector3.ONE * 0.042, Vector3(-0.20, 1.19, 0.54), A.UNIE, ROUGE, 3.0, 12)
	for k in 3:
		a.tour([Vector2(0.036, 0.0), Vector2(0.032, 0.03), Vector2(0, 0.034)], Vector3(0.05 + k * 0.12, 1.055, 0.52), A.UNIE, [LUEUR, A.LAMPE, ROSE][k], 2.0, 12, Vector3(14, 0, 0))

func _int_tableau() -> void:
	a.rond(Vector3(2.6, 2.7, 0.14), 0.10, Vector3(0, 2.05, 0), A.COQUE, A.ORANGE, 3.0)
	a.rond(Vector3(2.42, 2.52, 0.06), 0.05, Vector3(0, 2.05, 0.06), A.UNIE, Color(0.12, 0.09, 0.17), 0.0)
	for k in 22:
		var u := k / 22.0 * 4.0
		var c := int(u)
		var v := (u - c) * 2.0 - 1.0
		var q: Vector2 = [Vector2(v, 1), Vector2(1, -v), Vector2(-v, -1), Vector2(-1, v)][c]
		a.boule(Vector3.ONE * 0.05, Vector3(q.x * 1.25, 2.05 + q.y * 1.30, 0.09), A.UNIE, [A.LAMPE, ROSE, LUEUR][k % 3], 2.0, 8)

# --- Le pont du Semeur ------------------------------------------------------------------------------------------

func _int_pont() -> void:
	var r := 8.4
	_salle(r)
	var gb := a.base
	a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 2.45, -r + 0.45))      # la grande baie ronde
	a.tour([Vector2(3.45, -0.5), Vector2(3.45, 0.12), Vector2(3.32, 0.24), Vector2(3.06, 0.24), Vector2(2.96, 0.10), Vector2(2.96, -0.1)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 72)
	for k in 20:
		a.boule(Vector3(0.07, 0.05, 0.07), _p(k * 18.0, 3.19, 0.25), A.METAL, A.SOMBRE, 3.0, 8)
	a.base = gb
	for g in [60.0, 90.0, 120.0]:                                 # les montants de la baie
		var d := Vector3(cos(deg_to_rad(g)), sin(deg_to_rad(g)), 0)
		a.tuyau([Vector3(0, 2.45, -r + 0.62) - d * 3.0, Vector3(0, 2.45, -r + 0.62) + d * 3.0], 0.045, A.COQUE, A.BLANC, 3.0, 8)
	a.rond(Vector3(5.0, 0.42, 1.0), 0.14, Vector3(0, 0.24, -r + 1.25), A.TOILE, A.TURQUOISE)          # la longue banquette
	a.rond(Vector3(5.1, 0.16, 1.04), 0.05, Vector3(0, 0.08, -r + 1.25), A.BOIS, A.NOYER)
	for x in [-1.9, -0.4, 1.5]:
		a.rond(Vector3(0.6, 0.5, 0.18), 0.09, Vector3(x, 0.66, -r + 1.0), A.TOILE, [A.ORANGE, Color(0.98, 0.86, 0.66), A.MIEL][int(x + 2) % 3], 0.0, Vector3(-18, 0, x * 7))
	a.tour([Vector2(5.4, 0.012), Vector2(5.28, 0.016)], Vector3.ZERO, A.UNIE, LUEUR, 2.0, 80)       # le chemin de lumière vers le sas
	for k in 6:
		a.rond(Vector3(0.7, 0.02, 0.16), 0.006, _p(318.0, 1.6 + k * 0.75, 0.02), A.UNIE, A.ORANGE, 2.0, Vector3(0, 90 - 318.0, 0))
	for g in [128.0, 52.0]:                                       # deux caisses et une plante, vers l'entrée
		a.caisse(_p(g, 6.9), 0.8, g)
		a.caisse(_p(g + 5.0, 6.7, 0.8), 0.5, g + 20, A.TURQUOISE)
		a.tour([Vector2(0.22, 0.0), Vector2(0.30, 0.38), Vector2(0.0, 0.36)], _p(g - 9.0, 7.1), A.UNIE, A.ORANGE, 0.0, 16)
		for k in 9:
			a.feuille(_p(g - 9.0, 7.1, 0.34), _p(k * 40.0, 0.6, 1.0), 0.8, 0.22, Color(0.42, 0.66, 0.22), 0.4)

## Le sas de la capsule : une grosse porte ronde ouverte, des bandes orange, des voyants.
func _int_sas() -> void:
	var gb := a.base
	a.tour([Vector2(2.0, -0.1), Vector2(1.95, 0.06), Vector2(1.7, 0.10), Vector2(0, 0.10)], Vector3(0, 0, 0.3), A.METAL, A.SOMBRE, 3.0, 40)
	a.base = Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(0, 1.62, 0))
	a.tour([Vector2(1.95, -0.7), Vector2(1.95, 0.30), Vector2(1.82, 0.42), Vector2(1.52, 0.42), Vector2(1.42, 0.28), Vector2(1.42, -0.6)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 56)
	a.tour([Vector2(1.46, 0.30), Vector2(1.40, 0.31)], Vector3.ZERO, A.UNIE, A.LAMPE, 2.0, 56)
	a.tour([Vector2(1.42, -0.35), Vector2(1.0, -0.9), Vector2(0, -1.0)], Vector3.ZERO, A.UNIE, Color(0.20, 0.17, 0.20), 0.0, 40)
	for k in 12:
		a.boule(Vector3(0.09, 0.06, 0.09), _p(k * 30.0 + 15.0, 1.68, 0.43), A.METAL, A.BLANC, 3.0, 8)
	a.base = gb
	a.rond(Vector3(1.3, 0.55, 0.7), 0.16, Vector3(0, 0.55, -0.25), A.TOILE, A.TURQUOISE)                 # le siège, au fond
	a.rond(Vector3(1.3, 1.1, 0.30), 0.14, Vector3(0, 1.25, -0.62), A.TOILE, A.TURQUOISE)
	for x in [-0.32, 0.32]:
		a.rond(Vector3(0.10, 1.0, 0.05), 0.02, Vector3(x, 1.25, -0.45), A.TOILE, A.ORANGE)
	a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(-62.0)), Vector3(1.9, 1.62, 0.35)) * Transform3D(Basis(Vector3.RIGHT, PI / 2.0), Vector3(1.4, 0, 0))
	a.tour([Vector2(1.45, -0.10), Vector2(1.45, 0.06), Vector2(1.25, 0.16), Vector2(0.55, 0.20), Vector2(0, 0.20)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 48)      # la porte, rabattue
	a.tour([Vector2(0.52, 0.20), Vector2(0.52, 0.27), Vector2(0.40, 0.27), Vector2(0.40, 0.20)], Vector3.ZERO, A.UNIE, A.ORANGE, 3.0, 28)
	a.base = gb
	for s in [-1.0, 1.0]:                                         # deux gyrophares
		a.tour([Vector2(0.16, 0.0), Vector2(0.16, 0.10), Vector2(0, 0.10)], Vector3(s * 1.15, 3.32, 0.1), A.METAL, A.SOMBRE, 3.0, 16)
		a.boule(Vector3(0.13, 0.17, 0.13), Vector3(s * 1.15, 3.46, 0.1), A.UNIE, ROUGE, 2.0, 14)

## Un colon endormi dans sa coque de verre.
func _int_dormeur() -> void:
	a.rond(Vector3(1.35, 0.34, 1.0), 0.10, Vector3(0, 0.17, 0), A.COQUE, A.BLANC, 3.0)
	a.rond(Vector3(1.30, 2.35, 0.34), 0.15, Vector3(0, 1.45, -0.32), A.COQUE, A.TURQUOISE, 3.0, Vector3(-8, 0, 0))
	a.rond(Vector3(0.98, 1.95, 0.16), 0.07, Vector3(0, 1.45, -0.16), A.TOILE, Color(0.98, 0.90, 0.76), 0.0, Vector3(-8, 0, 0))
	a.boule(Vector3(0.21, 0.24, 0.20), Vector3(0, 2.02, -0.06), A.UNIE, Color(0.93, 0.72, 0.56), 3.0, 18)           # la tête, les cheveux
	a.boule(Vector3(0.23, 0.20, 0.20), Vector3(0, 2.13, -0.11), A.UNIE, Color(0.42, 0.27, 0.18), 0.0, 16)
	for x in [-0.08, 0.08]:
		a.rond(Vector3(0.07, 0.014, 0.02), 0.005, Vector3(x, 2.01, 0.135), A.UNIE, Color(0.25, 0.16, 0.12))
	a.rond(Vector3(0.62, 1.15, 0.36), 0.16, Vector3(0, 1.20, -0.02), A.TOILE, A.ORANGE, 0.0, Vector3(-8, 0, 0))      # la couverture
	a.rond(Vector3(0.64, 0.12, 0.38), 0.05, Vector3(0, 1.66, -0.06), A.TOILE, Color(0.98, 0.90, 0.76), 0.0, Vector3(-8, 0, 0))
	a.boule(Vector3(0.62, 1.12, 0.50), Vector3(0, 1.45, -0.02), A.UNIE, Color(0.75, 0.95, 1.0), 0.0, 28, Vector3(-8, 0, 0), true)
	a.tour([Vector2(0.55, 0.0), Vector2(0.52, 0.05), Vector2(0.46, 0.05)], Vector3(0, 0.34, 0.05), A.UNIE, LUEUR, 2.0, 30)
	for k in 4:
		a.boule(Vector3.ONE * 0.035, Vector3(-0.42 + k * 0.10, 0.22, 0.50), A.UNIE, LUEUR if k else A.LAMPE, 2.0, 7)

## Le garage, dedans : une grande rotonde, dix places en étoile, une plaque tournante au milieu.
func _hangar(n: int) -> void:
	var r := 15.0
	a.tour([Vector2(r + 0.5, -0.8), Vector2(r + 0.5, 0.0), Vector2(r, 0.0)], Vector3.ZERO, A.COQUE, A.SOMBRE, 3.0, 80)
	a.tour([Vector2(r, 0.0), Vector2(r * 0.6, 0.0), Vector2(4.2, 0.0)], Vector3.ZERO, A.METAL, Color(0.52, 0.55, 0.60), 0.0, 80)
	a.tour([Vector2(4.2, 0.0), Vector2(4.2, 0.05), Vector2(3.9, 0.06), Vector2(0, 0.06)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 60)     # la plaque tournante
	a.tour([Vector2(4.12, 0.062), Vector2(3.98, 0.065)], Vector3.ZERO, A.UNIE, A.ORANGE, 0.0, 60)
	for q in [2.6, 1.3]:
		a.tour([Vector2(q, 0.063), Vector2(q - 0.08, 0.066)], Vector3.ZERO, A.UNIE, A.SOMBRE, 0.0, 48)
	var de := 158.0
	var fi := 382.0
	a.tour([Vector2(r, 0.0), Vector2(r, 1.5)], Vector3.ZERO, A.BOIS if n < 2 else A.COQUE, A.NOYER if n < 2 else A.TURQUOISE, 0.0 if n < 2 else 3.0, 96, Vector3.ZERO, de, fi)
	a.tour([Vector2(r, 1.5), Vector2(r, 5.4), Vector2(r - 0.5, 6.6), Vector2(r - 1.5, 7.6)], Vector3.ZERO, A.COQUE, Color(0.93, 0.92, 0.89), 3.0, 96, Vector3.ZERO, de, fi)
	a.tour([Vector2(r - 0.06, 1.44), Vector2(r - 0.14, 1.50), Vector2(r - 0.14, 1.64), Vector2(r - 0.02, 1.70)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 96, Vector3.ZERO, de, fi)
	if n >= 3:
		a.tour([Vector2(r - 0.05, 4.9), Vector2(r - 0.12, 4.95), Vector2(r - 0.12, 5.05), Vector2(r - 0.05, 5.1)], Vector3.ZERO, A.UNIE, LUEUR, 2.0, 96, Vector3.ZERO, de, fi)
	for k in 12:                                                  # les arceaux tombent entre deux places
		var g := 270.0 + (k - 5.5) * 20.0
		var pts := []
		for q in [Vector2(r - 0.05, 0.0), Vector2(r - 0.05, 5.4), Vector2(r - 0.55, 6.6), Vector2(r - 1.6, 7.6)]:
			pts.append(_p(g, q.x, q.y))
		a.tuyau(pts, 0.17, A.COQUE, A.ORANGE, 3.0, 10)
	for k in 11:                                                  # les lignes peintes, et un butoir par place
		var g := 270.0 + (k - 5.0) * 20.0
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(270.0 - g)), Vector3.ZERO)
		a.rond(Vector3(0.14, 0.02, 6.6), 0.005, Vector3(0, 0.012, 0) + Basis(Vector3.UP, 0).z * 0.0 + Vector3(0, 0, -10.6), A.UNIE, Color(0.98, 0.80, 0.30))
		a.base = gb
	for k in 10:
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(-(k - 4.5) * 20.0)), Vector3.ZERO)
		a.rond(Vector3(2.0, 0.22, 0.26), 0.08, Vector3(0, 0.10, -13.9), A.UNIE, Color(0.98, 0.80, 0.30))
		a.rond(Vector3(1.9, 0.62, 0.10), 0.05, Vector3(0, 3.6, -14.72), A.COQUE, A.SOMBRE, 3.0)        # la plaque de la place
		for i in k + 1:                                           # son numéro, en pastilles
			a.boule(Vector3(0.055, 0.055, 0.03), Vector3((i % 5 - (mini(k + 1, 5) - 1) * 0.5) * 0.24, 3.70 - 0.2 * float(i / 5), -14.64), A.UNIE, A.LAMPE, 2.0, 8)
		if n >= 2:
			a.rond(Vector3(2.4, 0.06, 0.16), 0.02, Vector3(0, 5.15, -14.4), A.UNIE, Color(1.0, 0.94, 0.80), 2.0)
		a.base = gb
	# Dans le fond et sur les côtés : établi, servante, pneus, bidons.
	for cote: float in [-1.0, 1.0]:
		var g := 90.0 + cote * 58.0
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(270.0 - g)), _p(g, r - 1.2))
		if cote > 0:
			a.rond(Vector3(3.0, 0.14, 1.0), 0.04, Vector3(0, 0.95, 0), A.BOIS, A.MIEL)
			for x in [-1.3, 1.3]:
				a.rond(Vector3(0.3, 0.9, 0.85), 0.05, Vector3(x, 0.45, 0), A.COQUE, A.TURQUOISE, 3.0)
			a.rond(Vector3(0.5, 0.3, 0.34), 0.05, Vector3(-0.8, 1.17, 0), A.COQUE, ROUGE, 3.0)
			a.tour([Vector2(0.24, -0.05), Vector2(0.24, 0.05), Vector2(0.10, 0.05), Vector2(0.10, -0.05)], Vector3(0.3, 1.08, 0), A.METAL, A.SOMBRE, 3.0, 14)
		else:
			_pneus(Vector3(-0.8, 0, 0), 4)
			_pneus(Vector3(0.25, 0, 0.1), 2)
			for x in [1.3, 1.95]:
				a.tour([Vector2(0.30, 0.0), Vector2(0.30, 0.9), Vector2(0.26, 0.94), Vector2(0, 0.92)], Vector3(x, 0, 0), A.COQUE, EAU if x < 1.5 else A.ORANGE, 3.0, 18)
		a.base = gb
	for cote in [[22.0, 80.0], [100.0, 158.0]]:
		a.tour([Vector2(r - 0.14, 0.0), Vector2(r - 0.14, 0.5), Vector2(r + 0.14, 0.5), Vector2(r + 0.14, 0.0)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 96, Vector3.ZERO, cote[0], cote[1])
	for g in [80.0, 100.0]:
		a.tuyau([_p(g, r, 0), _p(g, r, 1.6)], 0.14, A.COQUE, A.ORANGE, 3.0, 12)
		a.boule(Vector3.ONE * 0.19, _p(g, r, 1.72), A.UNIE, A.LAMPE, 2.0, 12)

func _int_caisson() -> void:                                      # un gros colis du Semeur, sanglé
	a.rond(Vector3(2.0, 1.7, 2.6), 0.14, Vector3(0, 0.98, 0), A.BOIS, A.MIEL)
	for z in [-0.75, 0.75]:
		a.rond(Vector3(2.08, 1.78, 0.18), 0.05, Vector3(0, 0.98, z), A.TOILE, A.ORANGE)
	for x in [-0.7, 0.7]:
		a.rond(Vector3(0.28, 0.16, 2.6), 0.04, Vector3(x, 0.08, 0), A.BOIS, A.NOYER)
	a.rond(Vector3(0.9, 0.7, 0.05), 0.02, Vector3(0, 1.05, -1.32), A.COQUE, A.TURQUOISE, 3.0)
	for k in 5:                                                   # un point d'interrogation, en pastilles
		a.boule(Vector3(0.06, 0.06, 0.03), Vector3([0.12, 0.0, -0.12, -0.02, 0.0][k], [1.20, 1.28, 1.18, 1.06, 0.86][k], -1.36), A.UNIE, A.BLANC, 2.0, 8)
