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

## Les lacs qui dorment sous la glace : direction du centre, rayon (m), niveau de l'eau. Loin des vestiges, des rochers et des montagnes
## (voir tests/lacs.gd). Tant que la glace tient, le sol y est comme ailleurs ; une fois dégelé, une cuvette se creuse.
const LACS := [
	[Vector3(-0.0963, 0.8932, 0.4393), 14.0, 1.05], [Vector3(0.1217, 0.7416, 0.6598), 18.0, -1.40], [Vector3(-0.6468, 0.6670, 0.3698), 22.0, -1.50],
	[Vector3(0.7913, 0.5757, -0.2060), 14.0, 0.34], [Vector3(-0.6323, 0.5093, -0.5838), 18.0, -1.47], [Vector3(0.6962, 0.4808, 0.5331), 22.0, 0.58],
	[Vector3(-0.2765, 0.3813, -0.8821), 18.0, 0.68], [Vector3(0.5984, 0.2998, -0.7430), 11.0, -0.72], [Vector3(-0.0813, 0.1854, 0.9793), 14.0, -0.77],
	[Vector3(-0.7553, 0.1430, 0.6395), 14.0, -1.15], [Vector3(-0.9384, -0.0086, -0.3455), 18.0, -1.18], [Vector3(0.5239, -0.1120, 0.8444), 14.0, 0.0],
	[Vector3(0.9625, -0.2505, -0.1038), 18.0, -0.21], [Vector3(-0.0317, -0.3454, -0.9379), 22.0, -1.68], [Vector3(0.4760, -0.7267, -0.4953), 22.0, 0.75],
	[Vector3(-0.5821, -0.7318, -0.3544), 22.0, 1.12], [Vector3(-0.4857, -0.7936, 0.3665), 22.0, 1.34], [Vector3(0.2937, -0.9173, 0.2691), 22.0, 0.20]]
const PROFONDEUR := 0.13             # au milieu, 13 cm d'eau par mètre de rayon
const RIVE := 13.0                   # autour, le sol rejoint peu à peu sa hauteur d'avant

static var _bruit: FastNoiseLite
static var _crete: FastNoiseLite
static var _sommets := PackedVector3Array()
static var _limites := PackedFloat32Array()
static var plats: Array[Vector3] = []      # les lieux d'avant les montagnes, à garder à leur hauteur
static var ouverts: Array = []             # les lacs dégelés : direction, rayon, niveau, cosinus de la limite, niveau actuel (ils se remplissent)

static func hauteur(d: Vector3) -> float:
	return ondulation(d) + montagne(d)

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
	for l in ouverts:
		if d.dot(l[0]) > l[3]:
			var bord := bord_lac(l, d)
			var r := distance(d, l[0])
			if r < bord:
				return l[2] + 0.3 - smoothstep(0.0, 1.0, (1.0 - r / bord) / 0.7) * (PROFONDEUR * l[1] + 0.3)
			return lerpf(l[2] + 0.3, h, smoothstep(0.0, RIVE, r - bord))
	return h

# --- Les lacs ---

## La distance du centre au bord de la cuvette, dans la direction de d : une rive irrégulière.
static func bord_lac(l: Array, d: Vector3) -> float:
	var c: Vector3 = l[0]
	var v := d - c * d.dot(c)
	var a: float = l[1] / RAYON
	return l[1] * (1.0 + 0.35 * _aretes().get_noise_3dv((c * cos(a) + (v.normalized() if v.length_squared() > 1e-10 else tangente(c)) * sin(a)) * RAYON))

## La glace a cédé : la cuvette existe. `plein` : elle est déjà remplie.
static func ouvrir_lac(k: int, plein := true) -> Array:
	var l: Array = LACS[k].duplicate()
	l.append(cos((l[1] * 1.35 + RIVE) / RAYON))
	l.append(l[2] if plein else l[2] - PROFONDEUR * l[1])
	ouverts.append(l)
	return l

## Le lac ouvert dont l'eau couvre d, ou []. `marge` : en plus, autour (m).
static func lac_en(d: Vector3, marge := 0.0) -> Array:
	for l in ouverts:
		if d.dot(l[0]) > l[3] and distance(d, l[0]) < bord_lac(l, d) * EAU_LAC + marge:
			return l
	return []
const EAU_LAC := 0.88                # la part du bord que l'eau atteint

## Combien d'eau il y a au-dessus du sol en d (0 : au sec).
static func fond(d: Vector3) -> float:
	for l in ouverts:
		if d.dot(l[0]) > l[3]:
			return maxf(0.0, l[4] - hauteur(d)) if distance(d, l[0]) < bord_lac(l, d) else 0.0
	return 0.0

## Le point du sol, ou de l'eau pour ce qui flotte en s'enfonçant de `tirant` mètres.
static func pose(d: Vector3, tirant := 0.0) -> Vector3:
	return d * (RAYON + hauteur(d) + (0.0 if ouverts.is_empty() else maxf(0.0, fond(d) - tirant)))

## Le lac ouvert le plus proche, à moins de `large` mètres de sa rive, ou [].
static func lac_voisin(d: Vector3, large: float) -> Array:
	var res := []
	for l in ouverts:
		if distance(d, l[0]) - l[1] < large:
			res = l
			large = distance(d, l[0]) - l[1]
	return res

## Au bord du lac l, du côté de d ; `ecart` : à combien de mètres de l'eau.
static func rive(l: Array, d: Vector3, ecart := 0.0) -> Vector3:
	var v: Vector3 = d - l[0] * d.dot(l[0])
	return avancer(l[0], v.normalized() if v.length_squared() > 1e-8 else tangente(l[0]), bord_lac(l, d) * EAU_LAC + ecart)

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
	return (hauteur(avancer(d, vers, pas)) - hauteur(d)) / pas

## La direction perpendiculaire au sol.
static func normale(d: Vector3, pas := 0.9) -> Vector3:
	var t := tangente(d)
	var b := d.cross(t)
	return (d - t * montee(d, t, pas) - b * montee(d, b, pas)).normalized()

## L'inclinaison du sol : 0 = plat, 1 = 45 degrés.
static func pente(d: Vector3) -> float:
	var t := tangente(d)
	return Vector2(montee(d, t), montee(d, d.cross(t))).length()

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
