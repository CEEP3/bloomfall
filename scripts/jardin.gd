## Carte postale du jardin (lot 2, « les jardins des amis ») : un petit résumé de la planète qu'on peut envoyer
## à un ami, et qu'il pourra regarder sans avoir la partie. Logique seule, aucun affichage ici.
## La carte est faite de textes et de nombres seulement (JSON), pour être rangée telle quelle dans PocketBase.
## Une carte reçue vient d'un autre joueur : on la vérifie toujours avec `valide()` avant de s'en servir.
class_name Jardin
extends RefCounted

const VERSION := 2                              # 2 : chaque village a sa direction « d » sur le globe (les cartes 1 restent lisibles)
const M := 32                                   # 32 x 32 carrés par face : 6 144 carrés de 8 x 8 cases
const B := Globe.N / M
const TAILLE := 6 * M * M
const MAX_TEXTE := 24                           # noms coupés à 24 lettres
const MAX_VILLAGES := 14                        # comme Economie.MAX_COLONIES
const MAX_CARTE := 16384                        # carte compressée, en caractères base64 : au-delà, refusée

const CENDRE := Color(0.44, 0.43, 0.41)
const TERRE := Color(0.40, 0.30, 0.20)
const HERBE := Color(0.33, 0.62, 0.24)
const MER := Color(0.02, 0.03, 0.06)            # le fond de l'image, autour du globe

## Fabrique la carte postale de la partie en cours.
static func carte(eco: Economie, jardinier: String) -> Dictionary:
	var somme := PackedFloat32Array()
	somme.resize(TAILLE)
	var total := 0.0
	var n := Globe.N
	for i in Globe.CASES:
		var v := eco.vie[i]
		if v <= 0.0:
			continue
		total += v
		@warning_ignore("integer_division")
		var f := i / (n * n)
		var r := i % (n * n)
		@warning_ignore("integer_division")
		var y := r / n
		@warning_ignore("integer_division")
		somme[f * M * M + (y / B) * M + (r % n) / B] += v
	var octets := PackedByteArray()
	octets.resize(TAILLE)
	for k in TAILLE:
		octets[k] = clampi(roundi(somme[k] / (B * B) * 255.0), 0, 255)
	var villages := []
	for v in eco.villages:
		var c: Vector3 = v.centre.normalized()
		villages.append({"nom": v.nom(), "rang": v.rang(), "habitants": v.habitants,
			"d": [snappedf(c.x, 0.01), snappedf(c.y, 0.01), snappedf(c.z, 0.01)]})
	return {"version": VERSION, "jardinier": _texte(jardinier), "vie": snappedf(total / Globe.CASES, 0.0001),
		"carte": Marshalls.raw_to_base64(octets.compress(FileAccess.COMPRESSION_ZSTD)),
		"plantes": eco.plantes.size(), "animaux": eco.arche.relachees(), "villages": villages,
		"heure": int(Time.get_unix_time_from_system())}

## La carte reçue est-elle sûre et complète ? Rend une copie propre, ou {} si elle est refusée.
static func valide(d: Variant) -> Dictionary:
	if not d is Dictionary or not int(_nombre(d.get("version"))) in [1, VERSION]:
		return {}
	var c: Variant = d.get("carte")
	if not c is String or c.length() > MAX_CARTE or lire_carte(d).size() != TAILLE:
		return {}
	var villages := []
	var bruts: Variant = d.get("villages", [])
	if bruts is Array:
		for v in bruts.slice(0, MAX_VILLAGES):
			if v is Dictionary:
				var propre := {"nom": _texte(v.get("nom", "")), "rang": clampi(int(_nombre(v.get("rang"))), 0, Village.RANGS.size() - 1),
					"habitants": clampi(int(_nombre(v.get("habitants"))), 0, 9999)}
				var dir := _direction(v.get("d"))
				if dir != Vector3.ZERO:
					propre.d = [dir.x, dir.y, dir.z]
				villages.append(propre)
	return {"version": VERSION, "jardinier": _texte(d.get("jardinier", "")), "vie": clampf(_nombre(d.get("vie")), 0.0, 1.0),
		"carte": c, "plantes": clampi(int(_nombre(d.get("plantes"))), 0, 999999),
		"animaux": clampi(int(_nombre(d.get("animaux"))), 0, 99), "villages": villages,
		"heure": maxi(0, int(_nombre(d.get("heure"))))}

## Les 6 144 carrés (0 = cendre, 255 = herbe haute), ou un tableau vide si la carte est abîmée.
static func lire_carte(d: Dictionary) -> PackedByteArray:
	var c: Variant = d.get("carte")
	if not c is String or c.is_empty() or c.length() > MAX_CARTE:
		return PackedByteArray()
	var brut := Marshalls.base64_to_raw(c)
	if brut.is_empty():
		return PackedByteArray()
	var octets := brut.decompress(TAILLE, FileAccess.COMPRESSION_ZSTD)
	return octets if octets.size() == TAILLE else PackedByteArray()

## Part de vie du carré qui contient la direction d (0 à 1).
static func vie_en(octets: PackedByteArray, d: Vector3) -> float:
	var i := Globe.case_de(d)
	var n := Globe.N
	@warning_ignore("integer_division")
	var f := i / (n * n)
	var r := i % (n * n)
	@warning_ignore("integer_division")
	return octets[f * M * M + (r / n / B) * M + (r % n) / B] / 255.0

## Couleur du sol pour une part de vie : cendre, puis terre humide, puis herbe.
static func couleur(v: float) -> Color:
	if v < 0.5:
		return CENDRE.lerp(TERRE, v * 2.0) if v > 0.01 else CENDRE
	return TERRE.lerp(HERBE, (v - 0.5) * 2.0)

## Image du globe vu d'en haut, la capsule au milieu : de quoi montrer la carte dans un écran du jeu.
static func image(d: Dictionary, taille := 192) -> Image:
	var img := Image.create(taille, taille, false, Image.FORMAT_RGB8)
	img.fill(MER)
	var octets := lire_carte(d)
	if octets.is_empty():
		return img
	var soleil := Vector3(-0.4, 0.5, 0.75).normalized()
	for py in taille:
		for px in taille:
			var x := (px + 0.5) / taille * 2.0 - 1.0
			var z := (py + 0.5) / taille * 2.0 - 1.0
			var q := x * x + z * z
			if q >= 1.0:
				continue
			var dir := Vector3(x, sqrt(1.0 - q), z)       # la base est en haut du globe (Economie.BASE)
			var lum := 0.55 + 0.45 * maxf(0.0, dir.dot(soleil))
			img.set_pixel(px, py, couleur(vie_en(octets, dir)) * lum)
	return img

## Où pousser des arbres sur le globe d'un ami : des directions tirées au hasard (toujours les mêmes pour une même
## carte), seulement là où la vie est haute. Sert à la visite en 3D (visite.gd).
static func bosquets(octets: PackedByteArray, combien: int, graine := 7) -> PackedVector3Array:
	var faits := PackedVector3Array()
	if octets.size() != TAILLE:
		return faits
	var rng := RandomNumberGenerator.new()
	rng.seed = graine
	for essai in combien * 12:
		if faits.size() >= combien:
			break
		var d := Vector3(rng.randfn(), rng.randfn(), rng.randfn())
		if d.length_squared() < 1e-6:
			continue
		d = d.normalized()
		var v := vie_en(octets, d)
		if v > 0.7 and rng.randf() < v:
			faits.append(d)
	return faits

## Où est chaque village d'une carte (déjà validée) sur le globe : une direction par village, ou Vector3.ZERO si la
## carte est d'avant la version 2 (on ne sait pas où il est).
static func lieux_villages(d: Dictionary) -> PackedVector3Array:
	var lieux := PackedVector3Array()
	for v in d.get("villages", []):
		lieux.append(_direction(v.get("d")))
	return lieux

## Les villages d'une carte (déjà validée), en lignes lisibles : « Les Saules, hameau, 9 habitants ».
static func lignes_villages(d: Dictionary) -> PackedStringArray:
	var lignes := PackedStringArray()
	for v in d.get("villages", []):
		var nom: String = v.nom if v.nom != "" else "Sans nom"
		lignes.append("%s, %s, %d habitant%s" % [nom, str(Village.RANGS[v.rang].nom).to_lower(), v.habitants,
			"s" if v.habitants > 1 else ""])
	return lignes

## Trois nombres en une direction (longueur 1), ou Vector3.ZERO s'ils sont absents ou absurdes.
static func _direction(x: Variant) -> Vector3:
	if not x is Array or x.size() != 3:
		return Vector3.ZERO
	var v := Vector3(clampf(_nombre(x[0]), -1.0, 1.0), clampf(_nombre(x[1]), -1.0, 1.0), clampf(_nombre(x[2]), -1.0, 1.0))
	if v.length_squared() < 0.25:                # trop court pour être une vraie direction arrondie
		return Vector3.ZERO
	v = v.normalized()
	return Vector3(snappedf(v.x, 0.001), snappedf(v.y, 0.001), snappedf(v.z, 0.001))

static func _texte(t: Variant) -> String:
	var s := str(t) if t is String or t is StringName else ""
	return s.strip_edges().replace("\n", " ").left(MAX_TEXTE)

static func _nombre(x: Variant) -> float:
	if x is int or x is float:
		return float(x) if is_finite(float(x)) else 0.0
	return 0.0
