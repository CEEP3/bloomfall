## L'atelier de modélisation du studio : des formes rondes et propres (coques, planches, toits plantés, vitres…)
## assemblées en une seule maille. Tout ce que le vaisseau et les colons construisent sort d'ici.
## UV2 = (numéro d'image dans la pile, sorte). Sortes : 0 mat, 1 fenêtre qui s'allume le soir, 2 toujours allumé, 3 brillant.
## Le verre transparent va dans une deuxième surface.
extends RefCounted

const COQUE := 0.0
const BOIS := 1.0
const PIERRE := 2.0
const HERBE := 3.0
const TOILE := 4.0
const SOLAIRE := 5.0
const METAL := 6.0
const TERRE := 7.0
const UNIE := 15.0
const TAILLES := [2.4, 1.3, 1.7, 1.6, 0.8, 1.0, 1.0, 1.6]          # mètres couverts par une image

const BLANC := Color(0.95, 0.94, 0.90)
const ORANGE := Color(1.0, 0.60, 0.25)
const SOMBRE := Color(0.33, 0.37, 0.43)
const TURQUOISE := Color(0.36, 0.70, 0.68)
const MIEL := Color(1.0, 0.88, 0.72)                                # le bois clair
const NOYER := Color(0.78, 0.66, 0.54)
const LAMPE := Color(1.0, 0.76, 0.38)
const VITRE := Color(1.0, 0.76, 0.42)

var fin := true                          # le modèle détaillé, ou celui que l'on voit de loin
var base := Transform3D.IDENTITY
var ombre_sol := true                    # assombrit le pied des bâtiments
var _s := []                             # [points, normales, uv, uv2, couleurs, indices] x 2 (opaque, verre)

func _init(detail := true) -> void:
	fin = detail
	for k in 2:
		_s.append([PackedVector3Array(), PackedVector3Array(), PackedVector2Array(), PackedVector2Array(), PackedColorArray(), PackedInt32Array()])

func cotes(n: int) -> int:
	return n if fin else maxi(6, n * 2 / 5)

func _sommet(s: Array, p: Vector3, n: Vector3, uv: Vector2, image: float, sorte: float, c: Color) -> void:
	s[0].append(p)
	s[1].append(n)
	s[2].append(uv / (TAILLES[int(image)] if image < 8.0 else 1.0))
	s[3].append(Vector2(image, sorte))
	s[4].append(c)

func _pose(p: Vector3, rot: Vector3) -> Transform3D:
	return base * Transform3D(Basis.from_euler(rot * PI / 180.0), p)

## Une forme tournée au tour : profil = points (rayon, hauteur) de bas en haut. de / a : la part du tour, en degrés
## (0 = +x, 90 = +z, c'est-à-dire la façade).
func tour(profil: Array, p: Vector3, image: float, c: Color, sorte := 0.0, n := 24, rot := Vector3.ZERO, de := 0.0, a := 360.0, verre := false) -> void:
	var s: Array = _s[1 if verre else 0]
	var t := _pose(p, rot)
	n = maxi(2, int(ceil(cotes(n) * (a - de) / 360.0)))
	var large := 0.0
	for q in profil:
		large = maxf(large, q.x)
	var long := 0.0
	for k in profil.size() - 1:
		var q0: Vector2 = profil[k]
		var q1: Vector2 = profil[k + 1]
		var d := (q1 - q0)
		if d.length() < 0.0001:
			continue
		var n0 := Vector2(d.y, -d.x).normalized()
		var na := n0                             # normales adoucies avec les segments voisins, sauf aux arêtes vives
		var nb := n0
		if k > 0:
			var v: Vector2 = (q0 - profil[k - 1])
			var nv := Vector2(v.y, -v.x).normalized()
			if nv.dot(n0) > 0.72: na = (nv + n0).normalized()
		if k < profil.size() - 2:
			var v: Vector2 = (profil[k + 2] - q1)
			var nv := Vector2(v.y, -v.x).normalized()
			if nv.dot(n0) > 0.72: nb = (nv + n0).normalized()
		var debut: int = s[0].size()
		for j in n + 1:
			var g := deg_to_rad(lerpf(de, a, float(j) / n))
			var cs := Vector2(cos(g), sin(g))
			_sommet(s, t * Vector3(cs.x * q0.x, q0.y, cs.y * q0.x), (t.basis * Vector3(cs.x * na.x, na.y, cs.y * na.x)).normalized(), Vector2(g * large, long), image, sorte, c)
			_sommet(s, t * Vector3(cs.x * q1.x, q1.y, cs.y * q1.x), (t.basis * Vector3(cs.x * nb.x, nb.y, cs.y * nb.x)).normalized(), Vector2(g * large, long + d.length()), image, sorte, c)
		for j in n:
			var i := debut + j * 2
			if q0.x > 0.0001: s[5].append_array([i, i + 2, i + 1] if t.basis.determinant() > 0 else [i, i + 1, i + 2])
			if q1.x > 0.0001: s[5].append_array([i + 1, i + 2, i + 3] if t.basis.determinant() > 0 else [i + 1, i + 3, i + 2])
		long += d.length()

## Une boîte toute simple, douze triangles : crampons, maillons, petites pièces.
func brique(taille: Vector3, p: Vector3, image: float, c: Color, sorte := 0.0, rot := Vector3.ZERO) -> void:
	var b := BoxMesh.new()
	b.size = taille
	var m := b.get_mesh_arrays()
	var t := _pose(p, rot)
	var debut: int = _s[0][0].size()
	for k in m[Mesh.ARRAY_VERTEX].size():
		_sommet(_s[0], t * m[Mesh.ARRAY_VERTEX][k], (t.basis * m[Mesh.ARRAY_NORMAL][k]).normalized(), m[Mesh.ARRAY_TEX_UV][k], image, sorte, c)
	for i in m[Mesh.ARRAY_INDEX]:
		_s[0][5].append(debut + i)

## Une boîte aux bords arrondis.
func rond(taille: Vector3, r: float, p: Vector3, image: float, c: Color, sorte := 0.0, rot := Vector3.ZERO, verre := false) -> void:
	var s: Array = _s[1 if verre else 0]
	var t := _pose(p, rot)
	r = minf(r, minf(taille.x, minf(taille.y, taille.z)) * 0.499)
	var bords := (3 if r > 0.12 else 2) if fin else 1
	var crans := []                          # de -1 à 1 : l'arrondi, le plat, l'arrondi
	for k in bords + 1:
		crans.append([-1, -tan(PI / 4.0 * (1.0 - float(k) / bords))])
	for k in bords + 1:
		crans.append([1, tan(PI / 4.0 * float(k) / bords)])
	var dedans := taille * 0.5 - Vector3.ONE * r
	for axe in 3:
		for cote in [-1.0, 1.0]:
			var debut: int = s[0].size()
			var m := crans.size()
			for i in m:
				for j in m:
					var d := Vector3.ZERO
					d[axe] = cote
					d[(axe + 1) % 3] = crans[i][1]
					d[(axe + 2) % 3] = crans[j][1]
					d = d.normalized()
					var o := Vector3.ZERO
					o[axe] = cote * dedans[axe]
					o[(axe + 1) % 3] = crans[i][0] * dedans[(axe + 1) % 3]
					o[(axe + 2) % 3] = crans[j][0] * dedans[(axe + 2) % 3]
					var q := o + d * r
					var uv := Vector2(q.x, q.z) if axe == 1 else (Vector2(q.x, q.y) if axe == 2 else Vector2(q.z, q.y))
					if image == BOIS and taille.x > taille.y * 1.5 and axe != 0:       # le fil du bois suit la longueur
						uv = Vector2(uv.y, uv.x)
					_sommet(s, t * q, (t.basis * d).normalized(), uv + Vector2(p.x, p.z) * 0.37, image, sorte, c)
			for i in m - 1:
				for j in m - 1:
					var k := debut + i * m + j
					s[5].append_array([k, k + 1, k + m, k + 1, k + m + 1, k + m] if cote > 0.0 else [k, k + m, k + 1, k + 1, k + m, k + m + 1])

func boule(r: Vector3, p: Vector3, image: float, c: Color, sorte := 0.0, n := 16, rot := Vector3.ZERO, verre := false) -> void:
	var profil := []
	var m := maxi(4, cotes(n) / 2)
	for k in m + 1:
		var g := -PI / 2.0 + PI * k / m
		profil.append(Vector2(cos(g) if k > 0 and k < m else 0.0, sin(g)))
	var garder := base
	base = _pose(p, rot) * Transform3D(Basis.from_scale(r), Vector3.ZERO)
	tour(profil, Vector3.ZERO, image, c, sorte, n, Vector3.ZERO, 0.0, 360.0, verre)
	base = garder

## Un tuyau, une poutre ronde ou un câble qui passe par ces points.
func tuyau(points: Array, r: float, image: float, c: Color, sorte := 0.0, n := 8) -> void:
	var s: Array = _s[0]
	n = maxi(4, n if fin else n / 2)
	var debut: int = s[0].size()
	var long := 0.0
	var cote := Vector3.ZERO
	for k in points.size():
		var sens: Vector3 = (points[mini(k + 1, points.size() - 1)] - points[maxi(k - 1, 0)]).normalized()
		if cote == Vector3.ZERO:
			cote = sens.cross(Vector3.UP if absf(sens.y) < 0.9 else Vector3.RIGHT).normalized()
		cote = (cote - sens * cote.dot(sens)).normalized()
		var autre := sens.cross(cote)
		if k > 0:
			long += points[k].distance_to(points[k - 1])
		for j in n + 1:
			var g := TAU * j / n
			var d := cote * cos(g) + autre * sin(g)
			_sommet(s, base * (points[k] + d * r), (base.basis * d).normalized(), Vector2(g * r, long), image, sorte, c)
	for k in points.size() - 1:
		for j in n:
			var i := debut + k * (n + 1) + j
			s[5].append_array([i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1])
	for bout in 2:                           # les deux bouchons
		var o: Vector3 = points[0] if bout == 0 else points[-1]
		var i0: int = debut if bout == 0 else debut + (points.size() - 1) * (n + 1)
		var normale: Vector3 = (points[0] - points[1] if bout == 0 else points[-1] - points[-2]).normalized()
		var c0: int = s[0].size()
		_sommet(s, base * o, (base.basis * normale).normalized(), Vector2.ZERO, image, sorte, c)
		for j in n + 1:
			_sommet(s, s[0][i0 + j], (base.basis * normale).normalized(), Vector2(cos(TAU * j / n), sin(TAU * j / n)) * r, image, sorte, c)
		for j in n:
			s[5].append_array([c0, c0 + j + 2, c0 + j + 1] if bout == 0 else [c0, c0 + j + 1, c0 + j + 2])

## Une nappe : une grille de points (lignes de points), visible des deux côtés.
func nappe(lignes: Array, image: float, c: Color, sorte := 0.0, verre := false) -> void:
	var s: Array = _s[1 if verre else 0]
	var m: int = lignes[0].size()
	var debut: int = s[0].size()
	for i in lignes.size():
		for j in m:
			var p: Vector3 = lignes[i][j]
			var di: Vector3 = lignes[mini(i + 1, lignes.size() - 1)][j] - lignes[maxi(i - 1, 0)][j]
			var dj: Vector3 = lignes[i][mini(j + 1, m - 1)] - lignes[i][maxi(j - 1, 0)]
			var n := di.cross(dj).normalized()
			if n.y < 0.0: n = -n
			_sommet(s, base * p, (base.basis * n).normalized(), Vector2(p.x + p.z * 0.3, p.z + p.y), image, sorte, c)
	for i in lignes.size() - 1:
		for j in m - 1:
			var k := debut + i * m + j
			s[5].append_array([k, k + 1, k + m, k + 1, k + m + 1, k + m])

## Une feuille pointue et creusée, de la base p vers `sens`.
func feuille(p: Vector3, sens: Vector3, long: float, large: float, c: Color, creux := 0.25, image := UNIE, crans := 4) -> void:
	var s: Array = _s[0]
	var droite := sens.cross(Vector3.UP)
	droite = (droite if droite.length() > 0.05 else Vector3.RIGHT).normalized()
	var haut := droite.cross(sens).normalized()
	var debut: int = s[0].size()
	var m := crans if fin else 2
	for k in m + 1:
		var u := float(k) / m
		var o := p + sens.normalized() * long * u - haut * long * creux * u * u
		var l := large * sin(PI * pow(u, 0.75)) if k < m else 0.0
		var cc := c.darkened(0.25 * (1.0 - u))
		for j in [-1.0, 0.0, 1.0]:
			_sommet(s, base * (o + droite * l * j * 0.5 + haut * absf(j) * l * 0.18), (base.basis * (haut - droite * j * 0.4)).normalized(), Vector2.ZERO, image, 0.0, cc)
	for k in m:
		for j in 2:
			var i := debut + k * 3 + j
			s[5].append_array([i, i + 1, i + 3, i + 1, i + 4, i + 3])

## Une touffe de brins, avec parfois une fleur.
func touffe(p: Vector3, normale: Vector3, h: float, graine: int, fleur := Color.TRANSPARENT) -> void:
	if not fin and graine % 3 != 0:
		return
	for k in 3:
		var a := graine * 2.4 + k * 2.1
		var d := (normale + Vector3(cos(a), 0, sin(a)) * 0.5).normalized()
		var vert := Color(0.33, 0.52, 0.12).lerp(Color(0.62, 0.70, 0.20), fposmod(graine * 0.37 + k * 0.21, 1.0))
		feuille(p, d, h * (0.7 + 0.5 * fposmod(graine * 0.61 + k * 0.4, 1.0)), h * 0.34, vert, 0.3, UNIE, 2)
	if fleur.a > 0.0:
		boule(Vector3.ONE * h * 0.22, p + normale * h * 0.95, UNIE, fleur, 0.0, 6)

## Des touffes semées sur un toit tourné au tour (profil de bas en haut).
func gazon(profil: Array, p: Vector3, nombre: int, h: float, de := 0.0, a := 360.0) -> void:
	var fleurs := [Color(1.0, 0.85, 0.3), Color(0.95, 0.5, 0.55), Color(0.98, 0.97, 0.92)]
	var aires := []
	var total := 0.0
	for k in profil.size() - 1:
		total += (profil[k].x + profil[k + 1].x) * profil[k].distance_to(profil[k + 1])
		aires.append(total)
	for k in nombre:
		var u := fposmod(k * 0.7549, 1.0) * total
		var seg := 0
		while aires[seg] < u: seg += 1
		var q: Vector2 = profil[seg].lerp(profil[seg + 1], fposmod(k * 0.5698, 1.0))
		var d: Vector2 = profil[seg + 1] - profil[seg]
		var g := deg_to_rad(lerpf(de, a, fposmod(k * 0.6180, 1.0)))
		var n := Vector3(cos(g) * d.y, -d.x, sin(g) * d.y).normalized()
		touffe(p + Vector3(cos(g) * q.x, q.y - 0.02, sin(g) * q.x), n, h, k, fleurs[k % 3] if k % 5 == 0 else Color.TRANSPARENT)

func maille() -> ArrayMesh:
	var m := ArrayMesh.new()
	for s in _s:
		if s[5].is_empty():
			continue
		if ombre_sol:
			for k in s[0].size():
				var f := lerpf(0.62, 1.0, smoothstep(-0.1, 0.9, s[0][k].y))
				var c: Color = s[4][k]
				if s[3][k].y < 1.0 or s[3][k].y > 2.0:
					s[4][k] = Color(c.r * f, c.g * f, c.b * f, c.a)
		var t := []
		t.resize(Mesh.ARRAY_MAX)
		t[Mesh.ARRAY_VERTEX] = s[0]
		t[Mesh.ARRAY_NORMAL] = s[1]
		t[Mesh.ARRAY_TEX_UV] = s[2]
		t[Mesh.ARRAY_TEX_UV2] = s[3]
		t[Mesh.ARRAY_COLOR] = s[4]
		t[Mesh.ARRAY_INDEX] = s[5]
		m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m

func ecrire(nom: String) -> void:
	var m := maille()
	var n := 0
	for k in m.get_surface_count():
		n += m.surface_get_array_index_len(k) / 3
	ResourceSaver.save(m, "res://modeles/%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
	print("%s : %d triangles, %s" % [nom, n, m.get_aabb()])

# --- Morceaux courants -----------------------------------------------------------------------------

## Un hublot rond, tourné vers +z avant rotation.
func hublot(p: Vector3, r: float, rot := Vector3.ZERO, c := ORANGE) -> void:
	var g := base
	base = base * Transform3D(Basis.from_euler(rot * PI / 180.0) * Basis(Vector3.RIGHT, PI / 2.0), p)
	tour([Vector2(r * 1.32, -0.12), Vector2(r * 1.32, 0.05), Vector2(r * 1.2, 0.11), Vector2(r * 1.02, 0.11), Vector2(r * 0.97, 0.04)], Vector3.ZERO, COQUE, c, 3.0, 20)
	tour([Vector2(r, 0.03), Vector2(r * 0.7, 0.07), Vector2(0, 0.09)], Vector3.ZERO, UNIE, VITRE, 1.0, 20)
	if fin:
		for k in 8:
			boule(Vector3.ONE * 0.022, Vector3(cos(k * TAU / 8.0) * r * 1.25, 0.09, sin(k * TAU / 8.0) * r * 1.25), UNIE, SOMBRE, 3.0, 6)
	base = g

## Une porte de sas : cadre arrondi, battant, petit hublot, lampe au-dessus. Le seuil est en p, vers +z avant rotation.
func porte(p: Vector3, tour_y := 0.0, bois := false, h := 1.95) -> void:
	var g := base
	base = base * Transform3D(Basis(Vector3.UP, deg_to_rad(tour_y)), p)
	rond(Vector3(1.24, h + 0.16, 0.5), 0.2, Vector3(0, h * 0.5 + 0.02, -0.1), BOIS if bois else COQUE, NOYER if bois else ORANGE, 0.0 if bois else 3.0)
	rond(Vector3(0.96, h - 0.08, 0.5), 0.14, Vector3(0, h * 0.5, -0.03), BOIS if bois else COQUE, MIEL if bois else Color(0.60, 0.68, 0.72), 0.0 if bois else 3.0)
	hublot(Vector3(0, h * 0.70, 0.18), 0.17, Vector3.ZERO, SOMBRE)
	if fin:
		rond(Vector3(0.06, 0.26, 0.09), 0.03, Vector3(0.33, h * 0.46, 0.25), METAL, SOMBRE, 3.0)
	rond(Vector3(0.42, 0.10, 0.16), 0.05, Vector3(0, h + 0.2, 0.14), UNIE, LAMPE, 1.0)
	base = g

## Un panneau solaire sur son pied, tourné vers +z avant rotation.
func solaire(p: Vector3, l: float, h: float, rot := Vector3.ZERO, pied := 0.0) -> void:
	if pied > 0.0:
		tuyau([p - Vector3(0, pied, 0), p], 0.05, METAL, SOMBRE, 3.0, 6)
	var g := base
	base = _pose(p, rot)
	rond(Vector3(l + 0.1, 0.07, h + 0.1), 0.03, Vector3(0, 0, 0), METAL, Color(0.75, 0.77, 0.8), 3.0)
	rond(Vector3(l, 0.04, h), 0.015, Vector3(0, 0.03, 0), SOLAIRE, Color.WHITE, 3.0)
	base = g

func caisse(p: Vector3, t: float, tour_y: float, c := MIEL) -> void:
	rond(Vector3(t, t * 0.8, t), 0.06, p + Vector3(0, t * 0.4, 0), BOIS if c == MIEL else COQUE, c, 0.0 if c == MIEL else 3.0, Vector3(0, tour_y, 0))
	if fin:
		rond(Vector3(t * 1.04, t * 0.1, t * 1.04), 0.03, p + Vector3(0, t * 0.62, 0), METAL, SOMBRE, 3.0, Vector3(0, tour_y, 0))

## Une jardinière pleine de plantes.
func jardiniere(p: Vector3, l: float, tour_y := 0.0, graine := 0) -> void:
	var g := base
	base = base * Transform3D(Basis(Vector3.UP, deg_to_rad(tour_y)), p)
	rond(Vector3(l, 0.34, 0.38), 0.07, Vector3(0, 0.17, 0), BOIS, NOYER)
	rond(Vector3(l - 0.12, 0.06, 0.28), 0.02, Vector3(0, 0.33, 0), TERRE, Color.WHITE)
	var fl := [Color(0.98, 0.72, 0.2), Color(0.92, 0.36, 0.42), Color(0.98, 0.97, 0.9), Color(0.62, 0.45, 0.9)]
	for k in int(l / 0.13):
		touffe(Vector3(-l * 0.44 + k * 0.13, 0.34, 0.07 * sin(k * 2.3)), Vector3.UP, 0.32, k + graine, fl[(k + graine) % 4] if k % 2 == 0 else Color.TRANSPARENT)
	base = g

func lampadaire(p: Vector3, h := 2.0) -> void:
	tuyau([p, p + Vector3(0, h, 0), p + Vector3(0.12, h + 0.14, 0), p + Vector3(0.3, h + 0.12, 0)], 0.045, METAL, SOMBRE, 3.0, 6)
	boule(Vector3(0.13, 0.17, 0.13), p + Vector3(0.32, h - 0.04, 0), UNIE, LAMPE, 1.0, 10)
