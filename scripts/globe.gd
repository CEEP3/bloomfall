## Géométrie de la planète : un cube gonflé en sphère, 6 faces de N x N cases.
## Une case est un simple numéro ; une direction (Vector3 de longueur 1) désigne un point du sol.
class_name Globe
extends RefCounted

const N := 256                       # 6 x 256 x 256 = 393 216 cases
const RAYON := 300.0                 # le tour de la planète fait environ 1 885 m
const CASES := 6 * N * N
const RELIEF := 5.0
const PAS_CASE := 1.05               # plus petit que la plus petite case, pour n'en oublier aucune

const CENTRE := Vector3(0, 0.99920011, 0.03998933)     # la place, 12 m devant le QG

## Les montagnes : direction du centre, rayon (m), hauteur (m). Trois massifs, puis des collines isolées.
## Choisies loin du QG, des vestiges et les unes des autres (voir tests/relief.gd).
const MONTS := [
	[Vector3(-0.3846, 0.8645, -0.3237), 105.0, 47.0], [Vector3(-0.4089, 0.4394, 0.7999), 118.0, 46.0], [Vector3(0.4237, -0.3159, -0.8489), 112.0, 41.0],
	[Vector3(0.2659, 0.7141, -0.6475), 46.0, 11.0], [Vector3(0.6631, 0.6126, -0.4302), 50.0, 12.0], [Vector3(-0.0723, 0.2481, -0.9660), 44.0, 10.0],
	[Vector3(-0.7992, -0.0267, -0.6004), 52.0, 13.0], [Vector3(-0.4720, -0.3481, -0.8100), 46.0, 11.0], [Vector3(0.8403, -0.3761, 0.3903), 54.0, 13.0],
	[Vector3(-0.9901, 0.1081, -0.0899), 44.0, 10.0]]
const PRES_MONT := 24.0              # un lieu habité garde son sol plat jusque-là…
const LOIN_MONT := 66.0              # … puis la montagne reprend peu à peu

static var _bruit: FastNoiseLite
static var _crete: FastNoiseLite
static var _sommets := PackedVector3Array()
static var _limites := PackedFloat32Array()
static var plats: Array[Vector3] = []      # les lieux d'avant les montagnes, à garder à leur hauteur
static var bassins: Bassins = preload("res://donnees/bassins.res")
static var _gain := bassins.gain.to_float32_array()
static var _rive := bassins.rive.to_float32_array()
static var _numero := bassins.numero
static var seches := {}                   # numéros des lacs qui n'existent pas dans cette partie : un village d'autrefois vit là
static var gele := PackedByteArray()      # par bloc : 1 = la glace tient encore
static var _coin := 0                     # la case lue en dernier dans les bassins, et où l'on se trouve dedans
static var _px := 0.0
static var _py := 0.0

static func hauteur(d: Vector3) -> float:
	return ondulation(d) + montagne(d) + bassin(d)

## Le sol sans les montagnes : de douces vagues.
static func ondulation(d: Vector3) -> float:
	if _bruit == null:
		_bruit = FastNoiseLite.new()
		_bruit.seed = 2026
		_bruit.frequency = 0.011
		_bruit.fractal_octaves = 2
	var h := _bruit.get_noise_3dv(d * RAYON) * RELIEF
	var c := d.dot(CENTRE)
	if c > 0.9918:                       # le campement est bâti sur du plat, à moins de 25 m de la place
		h = lerpf(_bruit.get_noise_3dv(Vector3.UP * RAYON) * RELIEF, h, smoothstep(22.0, 38.0, acos(minf(c, 1.0)) * RAYON))
	return h

# --- Les lacs ---
# Chaque lac est une vraie plaque de glace : même contour. Gelé, on marche dessus ; là où la glace a fondu, il y a de l'eau.

const _M := N + 2
const PLAGE := 4.0                   # la nappe d'eau (ou de glace) dépasse un peu sous la rive

## Place la lecture au point d ; false s'il n'y a pas de lac dans les environs.
static func _viser(d: Vector3) -> bool:
	var m := d.abs()
	var f: int
	var a: float
	var b: float
	if m.x >= m.y and m.x >= m.z:
		f = 0 if d.x > 0 else 1
		a = d.y / m.x
		b = d.z / m.x
	elif m.y >= m.z:
		f = 2 if d.y > 0 else 3
		a = d.x / m.y
		b = d.z / m.y
	else:
		f = 4 if d.z > 0 else 5
		a = d.x / m.z
		b = d.y / m.z
	_px = (atan(a) * 4.0 / PI + 1.0) * 0.5 * N + 0.5
	_py = (atan(b) * 4.0 / PI + 1.0) * 0.5 * N + 0.5
	var x := clampi(int(_px), 0, N)
	var y := clampi(int(_py), 0, N)
	_px -= x
	_py -= y
	_coin = (f * _M + y) * _M + x
	return _numero[_coin] > 0 or _numero[_coin + _M + 1] > 0 or _numero[_coin + 1] > 0 or _numero[_coin + _M] > 0

static func _entre(t: PackedFloat32Array) -> float:
	return lerpf(lerpf(t[_coin], t[_coin + 1], _px), lerpf(t[_coin + _M], t[_coin + _M + 1], _px), _py)

static func _lequel() -> int:
	return _numero[_coin + (1 if _px > 0.5 else 0) + (_M if _py > 0.5 else 0)] - 1

## Ce que les lacs creusent, et leurs rives.
static func bassin(d: Vector3) -> float:
	if not _viser(d) or (not seches.is_empty() and seches.has(_lequel())):
		return 0.0
	return _entre(_gain)

## Le lac le plus proche de d, à 28 m au plus : son numéro, ou -1.
static func lac_pres(d: Vector3) -> int:
	if not _viser(d):
		return -1
	var k := _lequel()
	return -1 if seches.has(k) else k

## La distance à la rive : positive dans le lac, -31 s'il n'y en a pas.
static func rive(d: Vector3) -> float:
	return _entre(_rive) if lac_pres(d) >= 0 else -31.0

static func est_gele(d: Vector3) -> bool:
	return gele.is_empty() or gele[Economie.bloc_de(case_de(d))] == 1

## Combien d'eau il y a au-dessus du sol en d (0 : au sec, ou sous la glace).
static func fond(d: Vector3) -> float:
	var k := lac_pres(d)
	if k < 0 or _entre(_rive) < -PLAGE or est_gele(d):
		return 0.0
	return maxf(0.0, float(bassins.lacs[k].niveau) - hauteur(d))

static func dans_un_lac(d: Vector3) -> bool: return rive(d) > -PLAGE

## Le numéro, pour les bassins, de la case i.
static func _case_bassin(i: int) -> int:
	return ((i >> 16) * _M + (i >> 8 & 255) + 1) * _M + (i & 255) + 1

static func rive_case(i: int) -> float:
	var k := _case_bassin(i)
	return _rive[k] if _numero[k] > 0 and not seches.has(_numero[k] - 1) else -31.0

## La hauteur où l'on se pose : le sol, la glace, ou l'eau pour ce qui flotte en s'enfonçant de `tirant` mètres.
static func surface(d: Vector3, tirant := 0.0) -> float:
	var h := hauteur(d)
	var k := lac_pres(d)
	if k >= 0 and _entre(_rive) > -PLAGE:
		h = maxf(h, float(bassins.lacs[k].niveau) - (0.0 if est_gele(d) else tirant))
	return h

static func pose(d: Vector3, tirant := 0.0) -> Vector3:
	return d * (RAYON + surface(d, tirant))

## Un lac à portée de vue, ou -1 : c'est lui que reflète le miroir.
static func lac_autour(d: Vector3) -> int:
	var t := tangente(d)
	for r: float in [0.0, 12.0, 26.0]:
		for j in (1 if r == 0.0 else 6):
			var q := avancer(d, t.rotated(d, j * TAU / 6.0), r)
			if rive(q) > -8.0:
				return lac_pres(q)
	return -1

## L'endroit sec le plus proche de d, à `ecart` mètres de la rive.
static func au_sec(d: Vector3, ecart := 2.0) -> Vector3:
	for n in 24:
		var r := rive(d)
		if r <= -ecart:
			break
		var t := tangente(d)
		var b := d.cross(t)
		var pente_ := t * (rive(avancer(d, t, 2.0)) - rive(avancer(d, t, -2.0))) + b * (rive(avancer(d, b, 2.0)) - rive(avancer(d, b, -2.0)))
		d = avancer(d, -pente_ if pente_.length() > 0.3 else t, maxf(0.7, (r + ecart) * 0.8))
	return d

## Ce que les montagnes ajoutent au sol en d : 0 partout ailleurs.
static func montagne(d: Vector3) -> float:
	var m := _brute(d)
	if m > 0.0 and not plats.is_empty():
		for p in plats:
			if d.dot(p) > 0.975:
				m *= smoothstep(PRES_MONT, LOIN_MONT, distance(d, p))
	return m

static func _aretes() -> FastNoiseLite:
	if _crete == null:
		_crete = FastNoiseLite.new()
		_crete.seed = 91
		_crete.frequency = 0.017
		_crete.fractal_octaves = 2
		_crete.fractal_gain = 0.36
	return _crete

static func _brute(d: Vector3) -> float:
	if _sommets.is_empty():
		_aretes()
		for m in MONTS:
			_sommets.append(m[0])
			_limites.append(cos(m[1] / RAYON))
	var h := 0.0
	var k := -1
	for s in _sommets:
		k += 1
		var c := d.dot(s)
		if c > _limites[k]:
			# Des arêtes : là où le bruit change de signe, le sol forme une crête ; entre elles, des vallons.
			var n := _crete.get_noise_3dv(d * RAYON)
			var arete := 1.0 - minf(1.0, absf(n) * 2.4)
			var x := minf(1.0, acos(minf(c, 1.0)) * RAYON / float(MONTS[k][1]) * (1.08 + 0.32 * n))
			var f := (1.0 - x) * (1.0 - x) * (1.0 + 1.1 * x)      # un sommet pointu, un pied qui s'étale
			h = maxf(h, float(MONTS[k][2]) * f * (1.0 - (1.0 - arete) * minf(1.0, 0.18 + 1.5 * x) * 0.62))
	return h

## Garde plats les lieux déjà bâtis là où une montagne se dresse. Renvoie true si le relief a changé.
static func aplanir(lieux: Array) -> bool:
	var avant := plats.duplicate()
	plats.clear()
	for d: Vector3 in lieux:
		if d == Vector3.ZERO:
			continue
		var t := tangente(d)
		var gene := _brute(d) > 0.6
		for j in 8:
			gene = gene or _brute(avancer(d, t.rotated(d, j * TAU / 8.0), 20.0)) > 0.6
		if gene:
			plats.append(d)
	return plats != avant

## De combien le sol monte, par mètre, vers `vers` (0,5 : un mètre tous les deux mètres).
static func montee(d: Vector3, vers: Vector3, pas := 0.8) -> float:
	return (surface(avancer(d, vers, pas)) - surface(d)) / pas

## La direction perpendiculaire au sol. `lit` : sous l'eau et la glace aussi.
static func normale(d: Vector3, pas := 0.9, lit := false) -> Vector3:
	var t := tangente(d)
	var b := d.cross(t)
	if not lit:
		return (d - t * montee(d, t, pas) - b * montee(d, b, pas)).normalized()
	var h := hauteur(d)
	return (d - (t * (hauteur(avancer(d, t, pas)) - h) + b * (hauteur(avancer(d, b, pas)) - h)) / pas).normalized()

## L'inclinaison du sol : 0 = plat, 1 = 45 degrés.
static func pente(d: Vector3) -> float:
	var t := tangente(d)
	return Vector2(montee(d, t), montee(d, d.cross(t))).length()

## Le point où l'on se pose : le sol, ou la surface d'un lac.
static func point(d: Vector3) -> Vector3:
	return pose(d)

## Direction du point (u, v) de la face f, u et v entre -1 et 1.
static func direction(f: int, u: float, v: float) -> Vector3:
	var a := tan(u * PI / 4.0)
	var b := tan(v * PI / 4.0)
	match f:
		0: return Vector3(1, a, b).normalized()
		1: return Vector3(-1, a, b).normalized()
		2: return Vector3(a, 1, b).normalized()
		3: return Vector3(a, -1, b).normalized()
		4: return Vector3(a, b, 1).normalized()
	return Vector3(a, b, -1).normalized()

static func case_de(d: Vector3) -> int:
	var m := d.abs()
	var f: int
	var a: float
	var b: float
	if m.x >= m.y and m.x >= m.z:
		f = 0 if d.x > 0 else 1
		a = d.y / m.x
		b = d.z / m.x
	elif m.y >= m.z:
		f = 2 if d.y > 0 else 3
		a = d.x / m.y
		b = d.z / m.y
	else:
		f = 4 if d.z > 0 else 5
		a = d.x / m.z
		b = d.y / m.z
	var x := clampi(int((atan(a) * 4.0 / PI + 1.0) * 0.5 * N), 0, N - 1)
	var y := clampi(int((atan(b) * 4.0 / PI + 1.0) * 0.5 * N), 0, N - 1)
	return f * N * N + y * N + x

static func centre(i: int) -> Vector3:
	@warning_ignore("integer_division")
	var f := i / (N * N)
	var r := i % (N * N)
	@warning_ignore("integer_division")
	var y := r / N
	return direction(f, (r % N + 0.5) / N * 2.0 - 1.0, (y + 0.5) / N * 2.0 - 1.0)

static func tangente(d: Vector3) -> Vector3:
	var t := d.cross(Vector3.UP if absf(d.y) < 0.9 else Vector3.RIGHT)
	return t.normalized()

## Les cases à moins de `rayon` mètres : { numéro: distance }. Passe les bords des faces sans trou.
static func autour(d: Vector3, rayon: float) -> Dictionary:
	var t := tangente(d)
	var b := d.cross(t)
	var res := {}
	var k := int(ceil(rayon / PAS_CASE))
	for j in range(-k, k + 1):
		for i in range(-k, k + 1):
			var dist := Vector2(i, j).length() * PAS_CASE
			if dist <= rayon:
				var c := case_de(d + (t * i + b * j) * (PAS_CASE / RAYON))
				if not res.has(c) or res[c] > dist:
					res[c] = dist
	return res

static func distance(a: Vector3, b: Vector3) -> float:
	return a.angle_to(b) * RAYON

## Avance de `m` mètres depuis d vers la direction tangente `vers`.
static func avancer(d: Vector3, vers: Vector3, m: float) -> Vector3:
	var axe := d.cross(vers)
	if axe.length_squared() < 1e-9:
		return d
	return d.rotated(axe.normalized(), m / RAYON).normalized()
