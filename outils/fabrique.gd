## Prépare les modèles du jeu à partir des packs libres (CC0, voir CREDITS.md) : fusion, allègement en trois
## niveaux de détail, couleurs utiles aux shaders. À relancer seulement si on change de modèles :
##   docker run --rm -v "$PWD":/projet -v ~/outils/bloomfall-auto/sources:/src -w /projet ceep3/godot:4.8 \
##       godot --headless -s outils/fabrique.gd
## Couleur des sommets : r = clarté (bas sombre, haut clair), v = image (0 : la première, 1 : la seconde,
## 0,5 : fruit), b = hasard de la feuille, a = souplesse au vent.
extends SceneTree

const N := "/src/nature/glTF/"
const PLANTES := {                       # nom : [morceaux [fichier, position, taille, rotation], hauteur voulue, triangles du tronc par niveau]
	"fleurs": [[["Flower_4_Group", Vector3(0.0, 0, 0.1), 0.42, 0.0], ["Flower_3_Group", Vector3(0.55, 0, -0.35), 0.5, 1.0], ["Flower_3_Group", Vector3(-0.55, 0, -0.2), 0.45, 2.6], ["Plant_1", Vector3(0.1, 0, 0.6), 0.5, 0.4]], 0.0, [1.0, 0.5, 0.2]],
	"buisson": [[["Bush_Common_Flowers", Vector3.ZERO, 1.35, 0.0]], 0.0, [1.0, 1.0, 1.0]],
	"bouleau": [[["CommonTree_3", Vector3.ZERO, 0.85, 0.0]], 0.0, [0.55, 0.22, 0.08]],
	"pommier": [[["CommonTree_1", Vector3.ZERO, 0.86, 0.0]], 0.0, [0.30, 0.11, 0.04]],
	"chene": [[["TwistedTree_2", Vector3.ZERO, 0.62, 0.0]], 0.0, [0.26, 0.10, 0.03]],
	"mort_a": [[["DeadTree_1", Vector3.ZERO, 0.8, 0.0]], 0.0, [0.25, 0.10, 0.05]],
	"mort_b": [[["DeadTree_3", Vector3.ZERO, 0.7, 0.0]], 0.0, [0.25, 0.10, 0.05]],
	"fougere": [[["Fern_1", Vector3.ZERO, 0.24, 0.0]], 0.0, [1.0, 1.0, 1.0]],
	"touffe": [[["Plant_1_Big", Vector3.ZERO, 0.3, 0.0]], 0.0, [1.0, 1.0, 1.0]],
	"champignon": [[["Mushroom_Common", Vector3.ZERO, 1.3, 0.0], ["Mushroom_Common", Vector3(0.45, 0, 0.2), 0.9, 2.0]], 0.0, [0.4, 0.2, 0.1]],
	"gros_rocher": [[["Rock_Medium_3", Vector3(-0.3, 0, 0), 1.45, 0.3], ["Rock_Medium_1", Vector3(1.2, -0.2, 1.0), 1.0, 1.0], ["Rock_Medium_2", Vector3(0.6, -0.2, -1.4), 0.9, 2.0]], 0.0, [1.0, 0.4, 0.2]],
	"rocher_a": [[["Rock_Medium_1", Vector3.ZERO, 1.0, 0.0]], 0.0, [1.0, 0.4, 0.2]],
	"rocher_b": [[["Rock_Medium_2", Vector3.ZERO, 1.0, 0.0]], 0.0, [1.0, 0.4, 0.2]],
	"rocher_c": [[["Rock_Medium_3", Vector3.ZERO, 1.0, 0.0]], 0.0, [1.0, 0.4, 0.2]],
}
const SECONDE := ["Leaves_NormalTree", "Leaves_TwistedTree", "Leaves_Pine", "Flowers"]     # matières lues dans la 2e image

func _init() -> void:
	for nom in PLANTES:
		for niveau in 3:
			var m := _plante(nom, niveau)
			ResourceSaver.save(m, "res://modeles/%s_%d.res" % [nom, niveau], ResourceSaver.FLAG_COMPRESS)
			var t: PackedInt32Array = m.surface_get_arrays(0)[Mesh.ARRAY_INDEX]
			print("%s niveau %d : %d triangles, %.1f m de haut" % [nom, niveau, t.size() / 3.0, m.get_aabb().size.y])
	for t in [["Bark_NormalTree", 512], ["Bark_TwistedTree", 512], ["Bark_DeadTree", 512], ["Leaves_NormalTree", 256], ["Leaves_TwistedTree", 256], ["Leaves", 1024], ["Flowers", 512], ["Rocks_Diffuse", 1024], ["Mushrooms", 256]]:
		var im := Image.load_from_file("/src/nature/Textures/%s.png" % t[0])
		im.resize(t[1], t[1], Image.INTERPOLATE_LANCZOS)
		im.save_png("res://modeles/textures/%s.png" % t[0].to_lower())
	_sols()
	quit()

## Le grain du sol dans une seule image (r : terre, v : roche, b : coups de pinceau) et ses reliefs dans une autre.
func _sols() -> void:
	var s := {}
	for n in ["Ground067_c.jpg", "Rock030_c.jpg", "T_BrushedNoise.png", "Ground067_n.jpg", "Rock030_n.jpg"]:
		s[n] = Image.load_from_file("/src/sols/" + n)
		s[n].resize(512, 512, Image.INTERPOLATE_LANCZOS)
	var grain := Image.create(512, 512, false, Image.FORMAT_RGB8)
	var relief := Image.create(512, 512, false, Image.FORMAT_RGBA8)
	for y in 512:
		for x in 512:
			var a: Color = s["Ground067_n.jpg"].get_pixel(x, y)
			var b: Color = s["Rock030_n.jpg"].get_pixel(x, y)
			grain.set_pixel(x, y, Color(s["Ground067_c.jpg"].get_pixel(x, y).get_luminance(), s["Rock030_c.jpg"].get_pixel(x, y).get_luminance(), s["T_BrushedNoise.png"].get_pixel(x, y).r))
			relief.set_pixel(x, y, Color(a.r, a.g, b.r, b.g))
	grain.save_png("res://modeles/textures/sol_grain.png")
	relief.save_png("res://modeles/textures/sol_relief.png")

## Tous les morceaux d'un fichier : [nom de la matière, tableaux, placement].
static func lire(chemin: String) -> Array:
	var doc := GLTFDocument.new()
	var etat := GLTFState.new()
	doc.append_from_file(chemin, etat)
	var res := []
	for n in etat.get_nodes():
		if n.mesh >= 0:
			var im: ImporterMesh = etat.get_meshes()[n.mesh].mesh
			for s in im.get_surface_count():
				var mat := im.get_surface_material(s)
				res.append([mat.resource_name if mat else "", im.get_surface_arrays(s), n.xform])
	return res

func _plante(nom: String, niveau: int) -> ArrayMesh:
	var f: Array = PLANTES[nom]
	var pts := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var couleurs := PackedColorArray()
	var idx := PackedInt32Array()
	for m in f[0]:
		var pose := Transform3D(Basis(Vector3.UP, m[3]).scaled(Vector3.ONE * m[2]), m[1])
		for s in lire(N + m[0] + ".gltf"):
			var a: Array = s[1]
			var seconde: bool = s[0] in SECONDE
			var feuillage: bool = seconde and s[0] != "Flowers"
			if feuillage:
				a = _feuilles(a, [1, 2, 5][niveau], [1.0, 1.38, 2.05][niveau])
			elif f[2][niveau] < 1.0:
				a = _alleger(a, f[2][niveau])
			var t: Transform3D = pose * s[2]
			var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: PackedVector3Array = a[Mesh.ARRAY_NORMAL]
			var c = a[Mesh.ARRAY_COLOR]
			var u: PackedVector2Array = a[Mesh.ARRAY_TEX_UV]
			var bas := INF
			var haut := -INF
			var milieu := Vector3.ZERO
			for q in p:
				bas = minf(bas, q.y)
				haut = maxf(haut, q.y)
				milieu += q / p.size()
			var debut := pts.size()
			for k in p.size():
				var h := inverse_lerp(bas, haut, p[k].y)
				var nn := n[k]
				if feuillage:                # la lumière glisse sur toute la boule de feuilles, pas sur chaque feuille
					nn = (nn * 0.45 + (p[k] - milieu).normalized() * 0.75 + Vector3.UP * 0.15).normalized()
				pts.append(t * p[k])
				normales.append((t.basis * nn).normalized())
				uvs.append(u[k])
				var clarte := h
				var souple := 0.0
				if c != null and c.size() > 0 and not feuillage:
					clarte = c[k].r
				if feuillage:
					clarte = clampf(h * 0.75 + 0.25 * nn.y, 0.0, 1.0)
					souple = 0.6 + 0.4 * h
				elif nom in ["fleurs", "fougere", "touffe", "buisson"]:
					souple = h * 0.6
				var hasard := fposmod(sin(floorf(k / 4.0) * 12.9898) * 43758.5453, 1.0) if feuillage else 0.5
				couleurs.append(Color(clarte, 1.0 if seconde else 0.0, hasard, souple))
			for i in a[Mesh.ARRAY_INDEX]:
				idx.append(debut + i)
	if nom == "pommier" and niveau < 2:
		_fruits(pts, normales, uvs, couleurs, idx, 22 if niveau == 0 else 12, 0.12 if niveau == 0 else 0.17)
	if nom == "gros_rocher":
		_cristaux(pts, normales, uvs, couleurs, idx)
	return maille(pts, normales, uvs, couleurs, idx)

func _cristaux(pts, normales, uvs, couleurs, idx) -> void:
	for n in 9:
		var ang := n * 0.7 + 0.2
		var c := CylinderMesh.new()
		c.top_radius = 0.0
		c.bottom_radius = 0.2 + 0.07 * (n % 3)
		c.height = 1.1 + 0.4 * (n % 4)
		c.radial_segments = 5
		c.rings = 0
		var a := c.get_mesh_arrays()
		var dehors := Vector3(cos(ang), 0.75 + 0.3 * (n % 2), sin(ang)).normalized()
		var b := Basis(Quaternion(Vector3.UP, dehors))
		var o := Vector3(cos(ang) * 2.0, 0.7 + 0.5 * (n % 3), sin(ang) * 1.9)
		var debut: int = pts.size()
		for k in a[Mesh.ARRAY_VERTEX].size():
			pts.append(o + b * a[Mesh.ARRAY_VERTEX][k])
			normales.append(b * a[Mesh.ARRAY_NORMAL][k])
			uvs.append(Vector2.ZERO)
			couleurs.append(Color(0.5 + a[Mesh.ARRAY_VERTEX][k].y / c.height, 0.5, 0.5, 0.0))
		for i in a[Mesh.ARRAY_INDEX]:
			idx.append(debut + i)

static func maille(pts, normales, uvs, couleurs, idx) -> ArrayMesh:
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_TEX_UV] = uvs
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	return m

## Garde une feuille sur `saut` et l'agrandit : de loin, la forme de l'arbre reste la même.
func _feuilles(a: Array, saut: int, grandir: float) -> Array:
	if saut == 1:
		return a
	var p: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var tri: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var chef := PackedInt32Array()
	for k in p.size():
		chef.append(k)
	for i in range(0, tri.size(), 3):
		for j in [1, 2]:
			var x := tri[i]
			var y := tri[i + j]
			while chef[x] != x: x = chef[x]
			while chef[y] != y: y = chef[y]
			chef[maxi(x, y)] = mini(x, y)
	var rang := {}
	var somme := {}
	for k in p.size():
		var x := k
		while chef[x] != x: x = chef[x]
		chef[k] = x
		if not rang.has(x):
			rang[x] = rang.size()
			somme[x] = [Vector3.ZERO, 0]
		somme[x][0] += p[k]
		somme[x][1] += 1
	for k in p.size():
		var c: Vector3 = somme[chef[k]][0] / somme[chef[k]][1]
		p[k] = c + (p[k] - c) * grandir
	var garde := PackedInt32Array()
	for i in range(0, tri.size(), 3):
		if rang[chef[tri[i]]] % saut == 0:
			garde.append_array([tri[i], tri[i + 1], tri[i + 2]])
	var b := a.duplicate()
	b[Mesh.ARRAY_VERTEX] = p
	b[Mesh.ARRAY_INDEX] = garde
	return tasser(b)

## Simplifie une maille jusqu'à la part voulue de ses triangles (outil de Godot).
static func _alleger(a: Array, part: float) -> Array:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var voulu: float = a[Mesh.ARRAY_INDEX].size() * part
	var mieux: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in im.get_surface_lod_count(0):
		var i := im.get_surface_lod_indices(0, k)
		if absf(i.size() - voulu) < absf(mieux.size() - voulu):
			mieux = i
	var b := a.duplicate()
	b[Mesh.ARRAY_INDEX] = mieux
	return tasser(b)

## Retire les sommets qui ne servent plus.
static func tasser(a: Array) -> Array:
	var nouveau := {}
	var idx := PackedInt32Array()
	for i in a[Mesh.ARRAY_INDEX]:
		if not nouveau.has(i):
			nouveau[i] = nouveau.size()
		idx.append(nouveau[i])
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	for q in [Mesh.ARRAY_VERTEX, Mesh.ARRAY_NORMAL, Mesh.ARRAY_TEX_UV, Mesh.ARRAY_COLOR]:
		if a[q] != null and a[q].size() > 0:
			var t = a[q].duplicate()
			t.resize(nouveau.size())
			for i in nouveau:
				t[nouveau[i]] = a[q][i]
			b[q] = t
	b[Mesh.ARRAY_INDEX] = idx
	return b

func _fruits(pts, normales, uvs, couleurs, idx, combien: int, r: float) -> void:
	var haut := []
	for k in pts.size():
		if couleurs[k].g > 0.9 and couleurs[k].r < 0.62:
			haut.append(pts[k])
	var b := SphereMesh.new()
	b.radius = r
	b.height = r * 1.9
	b.radial_segments = 7
	b.rings = 3
	var a := b.get_mesh_arrays()
	var milieu := Vector3.ZERO
	for q in haut:
		milieu += q / haut.size()
	for n in combien:
		var o: Vector3 = haut[(n * 7919) % haut.size()]
		o += (o - milieu).normalized() * 0.02 - Vector3.UP * 0.12
		var debut: int = pts.size()
		for k in a[Mesh.ARRAY_VERTEX].size():
			pts.append(o + a[Mesh.ARRAY_VERTEX][k])
			normales.append(a[Mesh.ARRAY_NORMAL][k])
			uvs.append(Vector2.ZERO)
			couleurs.append(Color(0.5 + 0.5 * a[Mesh.ARRAY_NORMAL][k].y, 0.5, 0.5, 0.8))
		for i in a[Mesh.ARRAY_INDEX]:
			idx.append(debut + i)
