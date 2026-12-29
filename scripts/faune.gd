## Les animaux visibles autour de Pousse. Ils apparaissent hors du champ, sur l'herbe, et vivent leur vie.
class_name Faune
extends Node3D

# nombre, vitesse, hauteur de vol, taille, pause au sol (secondes)
const MOEURS := [
	[16, 1.6, 1.3, 1.5, 0.0], [14, 2.6, 1.1, 1.6, 0.0], [10, 6.0, 5.5, 1.7, 0.0], [9, 3.2, 0.0, 1.5, 3.5],
	[10, 0.9, 0.0, 1.5, 3.0], [5, 1.8, 0.0, 1.05, 6.0], [3, 2.6, 0.0, 1.15, 4.0], [3, 5.0, 19.0, 1.6, 0.0]]
const NOMS := ["papillon", "abeille", "mesange", "lapin", "canard", "cerf", "renard", "raie"]
const GESTES := [[2.8, 1.0], [3.6, 1.0], [0.95, 1.0], [1.45, 0.16], [1.5, 0.20], [0.95, 0.10], [1.9, 0.16], [0.28, 1.0]]   # tours par seconde : elle bouge, elle se repose
const PORTEE := 62.0
const CANARD := 4                        # lui ne vit que sur l'eau des lacs dégelés

var eco: Economie
var _groupes: Array[MultiMesh] = []
var _betes: Array = []                   # par espèce : liste de {d, but, cap, pause, n}
var _alea := RandomNumberGenerator.new()

func preparer(e: Economie, planete: Planete) -> void:
	eco = e
	for k in MOEURS.size():
		_groupes.append(planete._groupe(Nature.bete(NOMS[k], 1.25), MOEURS[k][0], k >= 3, true))
		_betes.append([])

func animer(ici: Vector3, pres: bool, dt: float) -> void:
	var temps := Time.get_ticks_msec() / 1000.0
	for k in _betes.size():
		if not pres or not eco.arche.libre(k):
			_groupes[k].visible_instance_count = 0
			continue
		var mo: Array = MOEURS[k]
		if _betes[k].size() < mo[0] and _alea.randf() < 0.3:
			var d := _eau(ici, 14.0) if k == CANARD else _pre(ici, 12.0 if _betes[k].is_empty() else 30.0, PORTEE - 6.0, mo[2] > 10.0)
			if d != Vector3.ZERO:
				_betes[k].append({"d": d, "but": d, "cap": Globe.tangente(d), "pause": 0.0, "n": _alea.randf() * 9.0, "tour": _alea.randf(), "calme": 0.0, "teinte": _alea.randf()})
		var vus := 0
		for b in _betes[k].duplicate():
			if Globe.distance(b.d, ici) > PORTEE + 12.0:
				_betes[k].erase(b)                 # trop loin : une autre bête apparaîtra plus près
				continue
			_vivre(b, mo, k, ici, dt)
			var d: Vector3 = b.d
			var cap: Vector3 = (b.cap - d * b.cap.dot(d)).normalized()
			var haut: float = mo[2]
			if haut > 0.0:
				haut += sin(temps * (0.4 if k == 7 else 1.7) + b.n) * haut * 0.22
			var base := Basis(cap.cross(d), d, -cap)
			_groupes[k].set_instance_transform(vus, Transform3D(base.scaled_local(Vector3.ONE * mo[3]), Globe.pose(d, 0.30 if k == CANARD else 0.0) + d * haut))
			b.calme = move_toward(b.calme, 1.0 if b.pause > 0.0 else 0.0, dt * 2.5)
			b.tour = fposmod(b.tour + dt * GESTES[k][0 if b.pause <= 0.0 else 1], 1.0)
			_groupes[k].set_instance_custom_data(vus, Color(b.calme, b.tour, 0.0, b.teinte))
			vus += 1
		_groupes[k].visible_instance_count = vus

func _vivre(b: Dictionary, mo: Array, k: int, ici: Vector3, dt: float) -> void:
	if b.pause > 0.0:
		b.pause -= dt
		return
	var reste := Globe.distance(b.d, b.but)
	if reste < 0.4:
		b.pause = mo[4] * _alea.randf_range(0.4, 1.6)
		if b.pause > 0.0:
			b.tour = 0.0
		var d := _eau(b.d, 0.0, 16.0) if k == CANARD else _pre(b.d, 3.0, 26.0 if mo[2] > 4.0 else 11.0, mo[2] > 10.0)
		if d != Vector3.ZERO:
			b.but = d
		return
	var vite: float = mo[1]
	if mo[2] <= 0.0 and Globe.distance(b.d, ici) < 4.0:       # Pousse passe : on s'écarte
		b.but = Globe.avancer(b.d, b.d - ici * ici.dot(b.d), 9.0)
		vite *= 1.8
	if k == 3:                                # un lapin avance par bonds
		vite *= 1.5 if b.tour > 0.16 and b.tour < 0.82 else 0.05
	var vers: Vector3 = (b.but - b.d * b.d.dot(b.but)).normalized()
	b.cap = (b.cap.lerp(vers, minf(1.0, dt * (1.0 if k == 7 else 4.0)))).normalized()
	var neuf := Globe.avancer(b.d, b.cap - b.d * b.cap.dot(b.d) if mo[2] > 0.0 else vers, minf(vite * dt, reste))
	if mo[2] <= 0.0 and not Globe.ouverts.is_empty() and (Globe.fond(neuf) > (0.25 if k == CANARD else 0.05)) != (k == CANARD):
		b.but = b.d                           # la rive : le canard reste sur l'eau, les autres au sec
		if Globe.fond(b.d) > 0.05 and k != CANARD:      # la glace vient de céder sous ses pattes
			b.d = Globe.rive(Globe.lac_voisin(b.d, 9.0), b.d, 1.5)
		return
	b.d = neuf
	if mo[2] > 0.0 and reste < 2.5:
		b.but = b.d

## Un coin d'herbe au hasard, entre rmin et rmax mètres ; les raies volent aussi au-dessus de la cendre.
func _pre(d: Vector3, rmin: float, rmax: float, partout := false) -> Vector3:
	for n in 4:
		var p := Globe.avancer(d, Globe.tangente(d).rotated(d, _alea.randf() * TAU), _alea.randf_range(rmin, rmax))
		if partout or (Globe.lac_en(p, 1.0).is_empty() and eco.vie[Globe.case_de(p)] > 0.85 and (Globe.montagne(p) <= 0.0 or Globe.pente(p) < 0.55) and Globe.distance(p, Economie.BASE) > 7.0 and Globe.distance(p, Arche.lieu()) > 5.5 and Globe.distance(p, Economie.lieu_garage()) > 6.0):
			return p
	return Vector3.ZERO

## Un coin d'eau au hasard, sur le lac le plus proche, à plus de `loin` mètres d'ici si possible.
func _eau(d: Vector3, loin: float, portee := PORTEE - 8.0) -> Vector3:
	var l := Globe.lac_voisin(d, portee)
	if l.is_empty() or l[4] < l[2] - 0.5:      # l'eau monte encore
		return Vector3.ZERO
	for n in 6:
		var p := Globe.avancer(l[0], Globe.tangente(l[0]).rotated(l[0], _alea.randf() * TAU), l[1] * 0.85 * sqrt(_alea.randf()))
		if Globe.fond(p) > 0.35 and Globe.distance(p, d) > loin * (1.0 - n / 5.0) and Globe.distance(p, d) < portee:
			return p
	return Vector3.ZERO
