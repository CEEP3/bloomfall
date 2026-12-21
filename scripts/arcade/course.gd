## La course de galets : un petit circuit de cailloux sur une table, et les véhicules du garage en miniature. Quatre tours.
class_name Course
extends JeuArcade

const TOURS := 4
const PISTE := 0.15                      # demi-largeur
const Y := 0.93
const POINTS := [Vector2(-0.95, 0.62), Vector2(-0.2, 0.72), Vector2(0.62, 0.68), Vector2(1.18, 0.40), Vector2(1.05, -0.02), Vector2(0.50, -0.02), Vector2(0.38, -0.32), Vector2(0.80, -0.62),
	Vector2(0.35, -0.80), Vector2(-0.35, -0.66), Vector2(-0.42, -0.18), Vector2(-0.80, -0.10), Vector2(-1.02, -0.52), Vector2(-1.28, -0.25), Vector2(-1.26, 0.30)]
const MINI := 0.062

var _ligne: Array[Vector2] = []
var autos: Array[Dictionary] = []        # n, p, cap, v, avance (points de ligne passés), fin, qui (numéro d'équipier, 0 = colon), nom
var temps := 0.0
var maitre := 0
var _envoi := 0.0
var _mene := false
var _bip := 0
var _inscrits: Array = []

func preparer() -> void:
	id = "course"
	titre = "Course de galets"
	aide = "Clique et garde appuyé : ton engin roule vers la souris (ou ZQSD)  ·  quatre tours"
	unite = "s"
	petit = true
	oeil = Vector3(0, 3.35, 2.0)
	but = Vector3(0, 0.85, 0.10)
	var c := Curve2D.new()
	for k in POINTS.size():
		var t: Vector2 = (POINTS[(k + 1) % POINTS.size()] - POINTS[k - 1]) / 6.0
		c.add_point(POINTS[k], -t, t)
	c.add_point(POINTS[0], -(POINTS[1] - POINTS[-1]) / 6.0, Vector2.ZERO)
	var l := c.get_baked_length()
	var n := int(l / 0.05)
	for k in n:
		_ligne.append(c.sample_baked(l * k / n))
	for passe in 26:                         # des virages ronds, sans pli
		var douce: Array[Vector2] = []
		for k in n:
			douce.append(_ligne[k - 1] * 0.25 + _ligne[k] * 0.5 + _ligne[(k + 1) % n] * 0.25)
		_ligne = douce
	_construire()

func _construire() -> void:
	var sol := PackedVector3Array()
	var idx := PackedInt32Array()
	for k in _ligne.size():
		var d := (_ligne[(k + 1) % _ligne.size()] - _ligne[k - 1]).normalized().orthogonal() * PISTE
		for s in [1.0, -1.0]:
			var q: Vector2 = _ligne[k] + d * s
			sol.append(Vector3(q.x, Y - 0.012, q.y))
		var a := k * 2
		var b := ((k + 1) % _ligne.size()) * 2
		idx.append_array([a, b, a + 1, a + 1, b, b + 1])
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = sol
	t[Mesh.ARRAY_INDEX] = idx
	var norm := PackedVector3Array()
	norm.resize(sol.size())
	norm.fill(Vector3.UP)
	t[Mesh.ARRAY_NORMAL] = norm
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	var route := piece(m, Color(0.56, 0.44, 0.36))
	route.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	add_child(route)
	var galet := SphereMesh.new()            # les bords, en petits galets clairs
	galet.radius = 0.024
	galet.height = 0.030
	galet.radial_segments = 8
	galet.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = galet
	mm.instance_count = _ligne.size() * 2
	for k in mm.instance_count:
		@warning_ignore("integer_division")
		var i := k / 2
		var d := (_ligne[(i + 1) % _ligne.size()] - _ligne[i - 1]).normalized().orthogonal() * (PISTE + 0.02) * (1.0 if k % 2 else -1.0)
		var g := 0.8 + 0.5 * fposmod(k * 0.618, 1.0)
		if _ligne.any(func(q): return q.distance_to(_ligne[i] + d) < PISTE):      # jamais de galet sur la piste
			g = 0.0001
		mm.set_instance_transform(k, Transform3D(Basis.IDENTITY.scaled(Vector3(g, g, g)), Vector3(_ligne[i].x + d.x, Y, _ligne[i].y + d.y)))
	var bords := MultiMeshInstance3D.new()
	bords.multimesh = mm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.93, 0.89, 0.82)
	bords.material_override = mat
	add_child(bords)
	for k in 8:                              # la ligne de départ
		var b := BoxMesh.new()
		b.size = Vector3(0.04, 0.004, 0.04)
		var c := piece(b, Color.WHITE if k % 2 else Color(0.15, 0.14, 0.17))
		c.position = Vector3(_ligne[0].x, Y - 0.008, _ligne[0].y - PISTE + 0.02 + k * 0.037)
		add_child(c)

func moi() -> int: return maxi(1, salle.jeu.equipage.moi)

func debut() -> void:
	if maitre != 0 and maitre != moi() and temps < -1.2:     # une course se prépare : on s'inscrit
		dire(["inscrit"], maitre)
		return
	maitre = moi()
	_inscrits = [moi()]
	var public: bool = salle.jeu.equipiers.values().any(func(e): return e.visible)
	_grille(7.0 if public else 3.0)
	if public:
		dire(["grille", _inscrits, 7.0, titre])

## Les coureurs inscrits, complétés par des colons jusqu'à quatre.
func _grille(attente: float) -> void:
	for a in autos:
		a.n.queue_free()
	autos.clear()
	temps = -attente
	_bip = 0
	for k in maxi(4, _inscrits.size()):
		var qui: int = _inscrits[k] if k < _inscrits.size() else 0
		var v := Vehicule.new()
		v.choisir([4, 2, 3, 1, 5, 6][k])
		v.scale = Vector3.ONE * MINI
		add_child(v)
		Interieur.sur_couche(v)
		var i := (_ligne.size() - 3 - k * 3) % _ligne.size()
		var d := (_ligne[(i + 1) % _ligne.size()] - _ligne[i - 1]).normalized()
		autos.append({"n": v, "p": _ligne[i] + d.orthogonal() * (0.07 if k % 2 else -0.07), "cap": d, "v": 0.0, "avance": float(i - _ligne.size()), "fin": 0.0, "qui": qui,
			"nom": (salle.jeu.equipage.prenom(qui) if salle.jeu.equipage.actif() else "Toi") if qui else Village.PRENOMS[(k * 5 + randi() % 4) % Village.PRENOMS.size()], "force": 0.84 + 0.05 * k, "but": Vector2.ZERO})

func _la_mienne() -> Dictionary:
	for a in autos:
		if a.qui == moi():
			return a
	return {}

func appui(presse: bool) -> void: _mene = presse

func animer(dt: float) -> void:
	temps += dt
	if temps < 0.0:
		if temps > -3.0 and ceili(-temps) != _bip:
			_bip = ceili(-temps)
			salle.jeu.sons.jouer("coup", -10.0)
	elif _bip > 0:
		_bip = 0
		salle.jeu.sons.jouer("decouverte", -10.0)
	var a := _la_mienne()
	if temps > 0.0 and not a.is_empty():
		var veut := Vector2.ZERO
		var t := touches()
		if t != Vector2.ZERO:
			veut = Vector2(t.x, -t.y).normalized()
		elif _mene:
			var o := vise(Y)
			veut = Vector2(o.x, o.z) - a.p
			veut = veut.normalized() * minf(1.0, veut.length() * 5.0)
		_rouler(a, veut, dt)
		if a.fin > 0.0:
			score = a.fin
			_montrer(dt)
			terminer()
			return
	if temps > 90.0 and not a.is_empty() and a.fin == 0.0:
		score = 90.0
		terminer()
		return
	_colons(dt)
	_diffuser(dt)
	_montrer(dt)

func _colons(dt: float) -> void:
	if maitre != moi() or temps < 0.0:
		return
	for a in autos:
		if a.qui == 0 and a.fin == 0.0:
			var i := posmod(int(a.avance) + 5, _ligne.size())
			var ecart := (_ligne[(i + 1) % _ligne.size()] - _ligne[i]).normalized().orthogonal() * sin(temps * 0.7 + a.force * 40.0) * 0.06
			_rouler(a, (_ligne[i] + ecart - a.p).normalized() * a.force, dt)

func _rouler(a: Dictionary, veut: Vector2, dt: float) -> void:
	var i := posmod(int(round(a.avance)), _ligne.size())
	var mieux := 9.0
	var pas := 0
	for k in range(-4, 7):                   # où en est-elle sur la ligne ? (pas de raccourci possible)
		var d: float = a.p.distance_to(_ligne[posmod(i + k, _ligne.size())])
		if d < mieux:
			mieux = d
			pas = k
	a.avance = round(a.avance) + pas
	var dehors := mieux > PISTE
	var vmax := 0.52 if not dehors else 0.24
	if veut.length() > 0.1:
		var u := veut.normalized()
		a.cap = a.cap.rotated(clampf(a.cap.angle_to(u), -4.6 * dt, 4.6 * dt)).normalized()
		a.v = move_toward(a.v, vmax * minf(1.0, veut.length()) * (0.55 + 0.45 * maxf(0.0, a.cap.dot(u))), dt * (0.8 if a.v < vmax else 1.8))
	else:
		a.v = move_toward(a.v, 0.0, dt * 0.8)
	a.p += a.cap * a.v * dt
	if mieux > PISTE + 0.10:                 # la bordure ramène vers la piste
		a.p = a.p.move_toward(_ligne[posmod(int(a.avance), _ligne.size())], dt * 0.7)
	for b in autos:                          # on se pousse un peu
		if b != a and a.p.distance_to(b.p) < 0.13:
			a.p += (a.p - b.p).normalized() * dt * 0.35
	if a.avance >= TOURS * _ligne.size() and a.fin == 0.0:
		a.fin = temps

func _diffuser(dt: float) -> void:
	_envoi += dt
	if _envoi < 0.08 or not salle.jeu.equipage.actif():
		return
	_envoi = 0.0
	var l := []
	for k in autos.size():
		if autos[k].qui == moi() or (autos[k].qui == 0 and maitre == moi()):
			l.append([k, autos[k].p, autos[k].cap, autos[k].v, autos[k].avance, autos[k].fin])
	dire(["autos", l, temps])

func recevoir(de: int, r: Array) -> void:
	match r[0]:
		"grille":
			maitre = de
			_inscrits = r[1]
			var dedans := en_cours
			_grille(r[2])
			if not dedans and salle.ouverte and r[3] != "":
				salle.jeu._message("%s lance une course de galets ! Il te reste %d secondes pour t'inscrire à la table." % [salle.jeu.equipage.prenom(de), int(r[2])], 5.0)
		"inscrit":
			if maitre == moi() and temps < -0.5 and not _inscrits.has(de):
				_inscrits.append(de)
				var reste := maxf(3.0, -temps)
				_grille(reste)
				dire(["grille", _inscrits, reste, ""])
		"autos":
			if not en_cours and maitre == de:
				temps = r[2]
			for f in r[1]:
				if f[0] < autos.size() and autos[f[0]].qui != moi():
					var a := autos[f[0]]
					a.p = a.p.lerp(f[1], 0.6)
					a.cap = f[2]
					a.v = f[3]
					a.avance = f[4]
					a.fin = f[5]

func regarder(dt: float) -> void:
	if autos.is_empty():
		return
	temps += dt
	_colons(dt)
	if maitre == moi() and temps < 100.0:
		_diffuser(dt)
	_montrer(dt)

func _montrer(dt: float) -> void:
	for a in autos:
		if a.qui != moi() and not (a.qui == 0 and maitre == moi()):
			a.p += a.cap * a.v * dt
		a.n.transform = Transform3D(Basis(Vector3(-a.cap.y, 0, a.cap.x), Vector3.UP, Vector3(-a.cap.x, 0, -a.cap.y)).scaled_local(Vector3.ONE * MINI), Vector3(a.p.x, Y - 0.01, a.p.y))

func arreter() -> void: _mene = false

func rang() -> int:
	var a := _la_mienne()
	if a.is_empty():
		return 1
	var n := 1
	for b in autos:
		if b != a and (b.fin > 0.0 and (a.fin == 0.0 or b.fin < a.fin) or (b.fin == 0.0 and a.fin == 0.0 and b.avance > a.avance)):
			n += 1
	return n

func entete() -> String:
	if temps < 0.0:
		return "Départ dans %d" % ceili(-temps)
	var a := _la_mienne()
	return "Tour %d sur %d   ·   %s   ·   %s s" % [clampi(floori((a.avance if not a.is_empty() else 0.0) / _ligne.size()) + 1, 1, TOURS), TOURS, _place(rang()), ecrire(temps)]

func _place(n: int) -> String: return "1er" if n == 1 else "%de" % n
func ecrire(x: float) -> String: return ("%.1f" % x).replace(".", ",")
func resultat() -> String: return "%s, en %s s" % [_place(rang()), ecrire(score)]
func valeur() -> float: return clampf((58.0 - score) / 22.0, 0.0, 1.0) * (1.0 if rang() == 1 else 0.6)
