## Les modèles de la nature (fabriqués par outils/fabrique.gd) et leurs matières.
class_name Nature
extends RefCounted

const IMAGES := "res://modeles/textures/%s.png"
const ESPECES := ["fleurs", "buisson", "bouleau", "pommier", "chene"]     # dans l'ordre de Economie.PLANTES
# image de l'écorce ou de la pierre, image des feuilles, couleurs basse et haute des feuilles, vent, réglages
const MATIERES := {
	"fleurs":     ["leaves", "flowers", Color.WHITE, Color.WHITE, 0.10, {"haut0": Color(1.0, 1.0, 0.8), "bas0": Color(0.55, 0.7, 0.5)}],
	"buisson":    ["leaves", "leaves_normaltree", Color(0.10, 0.27, 0.09), Color(0.46, 0.68, 0.16), 0.07, {"varie": 0.25}],
	"bouleau":    ["bark_normaltree", "leaves_normaltree", Color(0.30, 0.46, 0.08), Color(0.80, 0.86, 0.24), 0.16, {"ecorce_claire": 1.0, "varie": 0.7}],
	"pommier":    ["bark_normaltree", "leaves_normaltree", Color(0.12, 0.33, 0.08), Color(0.52, 0.74, 0.17), 0.12, {"varie": 0.3}],
	"chene":      ["bark_twistedtree", "leaves_twistedtree", Color(0.05, 0.24, 0.13), Color(0.30, 0.60, 0.20), 0.18, {"varie": 0.35, "bas0": Color(0.6, 0.5, 0.45), "haut0": Color(1.3, 1.15, 1.0)}],
	"mort_a":     ["bark_deadtree", "leaves", Color.WHITE, Color.WHITE, 0.0, {"suit": 2, "bas0": Color(0.45, 0.42, 0.42), "haut0": Color(0.95, 0.90, 0.88)}],
	"mort_b":     ["bark_deadtree", "leaves", Color.WHITE, Color.WHITE, 0.0, {"suit": 2, "bas0": Color(0.45, 0.42, 0.42), "haut0": Color(0.95, 0.90, 0.88)}],
	"fougere":    ["leaves", "leaves", Color.WHITE, Color.WHITE, 0.07, {"suit": 1, "bas0": Color(0.45, 0.6, 0.4), "haut0": Color(1.1, 1.15, 0.8)}],
	"touffe":     ["leaves", "leaves", Color.WHITE, Color.WHITE, 0.10, {"suit": 1, "bas0": Color(0.45, 0.6, 0.4), "haut0": Color(1.1, 1.15, 0.8)}],
	"champignon": ["mushrooms", "leaves", Color.WHITE, Color.WHITE, 0.0, {"suit": 1}],
	"rocher":     ["rocks_diffuse", "leaves", Color.WHITE, Color.WHITE, 0.0, {"suit": 3}],
	"gros_rocher": ["rocks_diffuse", "leaves", Color.WHITE, Color.WHITE, 0.0, {"bas0": Color(0.75, 0.72, 0.85), "haut0": Color(1.25, 1.2, 1.3), "fruit": Color(0.15, 0.85, 0.95), "lueur": 0.7}],
}

static var _batisse: ShaderMaterial
## Une seule matière pour tout ce que les colons construisent : une pile de 8 images peintes.
static func batisse() -> ShaderMaterial:
	if _batisse == null:
		var images: Array[Image] = []
		var pentes: Array[Image] = []
		for k in 8:
			var im: Image = load(IMAGES % ("pile_%02d" % k)).get_image()
			if im.is_compressed():
				im.decompress()
			im.convert(Image.FORMAT_RGBA8)
			if not im.has_mipmaps():
				im.generate_mipmaps()
			images.append(im)
			pentes.append(Rendu.pente(im))
		var pile := Texture2DArray.new()
		pile.create_from_images(images)
		_batisse = ShaderMaterial.new()
		_batisse.shader = preload("res://shaders/batisse.gdshader")
		_batisse.set_shader_parameter("pile", pile)
		var relief := Texture2DArray.new()
		relief.create_from_images(pentes)
		_batisse.set_shader_parameter("pile_relief", relief)
	return _batisse

static var _verre: ShaderMaterial
static func verre() -> ShaderMaterial:
	if _verre == null:
		_verre = ShaderMaterial.new()
		_verre.shader = preload("res://shaders/verre.gdshader")
	return _verre

## Les mêmes, sans l'effacement devant la caméra : pour Pousse.
static var _batisse_proche: ShaderMaterial
static func batisse_proche() -> ShaderMaterial:
	if _batisse_proche == null:
		_batisse_proche = batisse().duplicate()
		_batisse_proche.set_shader_parameter("efface", 0.0)
	return _batisse_proche

static var _verre_proche: ShaderMaterial
static func verre_proche() -> ShaderMaterial:
	if _verre_proche == null:
		_verre_proche = verre().duplicate()
		_verre_proche.set_shader_parameter("efface", 0.0)
	return _verre_proche

static var _culture: ShaderMaterial

## Ce qui pousse dans les champs : la même matière, avec du vent.
static func culture(nom: String, niveau: int) -> ArrayMesh:
	if _culture == null:
		_culture = batisse().duplicate()
		_culture.set_shader_parameter("vent", 0.07)
		_culture.set_shader_parameter("efface", 0.0)
	var m: ArrayMesh = maille(nom, niveau)
	m.surface_set_material(0, _culture if nom.begins_with("culture") or nom.begins_with("arbre") else batisse_proche())
	return m

## 0 = jour, 1 = soir : fenêtres, lampes et reflets.
static var nuit := 0.0

static var _cone: ShaderMaterial
static func cone() -> ShaderMaterial:
	if _cone == null:
		_cone = ShaderMaterial.new()
		_cone.shader = preload("res://shaders/cone.gdshader")
	return _cone

static var _halo: ShaderMaterial
static func halo() -> ShaderMaterial:
	if _halo == null:
		_halo = ShaderMaterial.new()
		_halo.shader = preload("res://shaders/halo.gdshader")
	return _halo

## Pendant une scène, les bâtiments proches de la caméra restent entiers.
static var _efface := true
static func effacer(oui: bool) -> void:
	if oui != _efface:
		_efface = oui
		batisse().set_shader_parameter("efface", 1.0 if oui else 0.0)
		verre().set_shader_parameter("efface", 1.0 if oui else 0.0)

static func soir(n: float) -> void:
	nuit = n
	halo().set_shader_parameter("nuit", n)
	cone().set_shader_parameter("nuit", n)
	for m in [batisse(), batisse_proche(), verre(), verre_proche()] + ([_culture] if _culture else []):
		m.set_shader_parameter("nuit", n)

static func construction(nom: String, niveau: int) -> ArrayMesh:
	var m: ArrayMesh = maille(nom, niveau)
	m.surface_set_material(0, batisse())
	if m.get_surface_count() > 1:
		m.surface_set_material(1, verre())
	return m

## Un animal ou un colon, avec ses gestes gravés.
static func bete(nom: String, clair := 1.0, colon := false) -> ArrayMesh:
	var m: ArrayMesh = load("res://modeles/%s.res" % nom)
	var mat := ShaderMaterial.new()
	mat.shader = preload("res://shaders/bete.gdshader")
	mat.set_shader_parameter("gestes", load("res://modeles/%s_gestes.res" % nom))
	mat.set_shader_parameter("clair", clair)
	mat.set_shader_parameter("colon", colon)
	mat.set_shader_parameter("taches", nom == "cerf")
	m.surface_set_material(0, mat)
	return m

static func maille(nom: String, niveau: int) -> ArrayMesh:
	return load("res://modeles/%s_%d.res" % [nom, niveau])

static func matiere(nom: String, efface := false, vie: Texture2D = null) -> ShaderMaterial:
	var f: Array = MATIERES[nom]
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/nature.gdshader")
	m.set_shader_parameter("image0", load(IMAGES % f[0]))
	m.set_shader_parameter("image1", load(IMAGES % f[1]))
	m.set_shader_parameter("bas1", f[2])
	m.set_shader_parameter("haut1", f[3])
	m.set_shader_parameter("vent", f[4])
	if f[0].begins_with("bark") or f[0].begins_with("rocks"):
		m.set_shader_parameter("relief0", Rendu.pente_de(f[0]))
		m.set_shader_parameter("creuse", 1.0)
	m.set_shader_parameter("efface", 1.0 if efface else 0.0)
	for k in f[5]:
		m.set_shader_parameter(k, f[5][k])
	if vie:
		m.set_shader_parameter("vie", vie)
	return m
