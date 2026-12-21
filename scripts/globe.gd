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

static var _bruit: FastNoiseLite

static func hauteur(d: Vector3) -> float:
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

static func point(d: Vector3) -> Vector3:
	return d * (RAYON + hauteur(d))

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
