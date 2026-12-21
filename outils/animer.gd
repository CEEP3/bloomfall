## « Grave » les animations des animaux et des colons (packs libres CC0, voir CREDITS.md) dans une image : une
## colonne par sommet, une ligne par instant. Toutes les copies se dessinent ainsi d'un coup, comme les arbres.
## Lancer comme outils/fabrique.gd.
extends SceneTree

const F := preload("res://outils/fabrique.gd")
const A := "/src/animaux/"
const A2 := preload("res://outils/atelier.gd")
const IMAGES := 20
const MODELES := {                       # fichier, hauteur voulue, triangles voulus, [marche, repos], couleurs changées
	"cerf": ["Stag", 2.55, 1900, ["Walk", "Eating"], {}],
	"renard": ["Fox", 0.95, 1300, ["Walk", "Idle_2_HeadLow"], {}],
	"raie": ["Manta", 0.62, 700, ["Armature|Swim", "Armature|Swim"], {}],
	"colon": ["astro_OgeSH89Nmx", 1.85, 1700, ["CharacterArmature|Walk", "CharacterArmature|Idle"], {}],
}

func _initialize() -> void:
	for nom in MODELES:
		await _graver(nom)
	quit()

func _graver(nom: String) -> void:
	var f: Array = MODELES[nom]
	var doc := GLTFDocument.new()
	var etat := GLTFState.new()
	doc.append_from_file(A + f[0] + ".glb", etat)
	var scene := doc.generate_scene(etat)
	root.add_child(scene)
	await process_frame
	var joueur: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
	var formes := []                     # [nœud, tableaux, couleur]
	for n in scene.find_children("*", "", true, false):
		if n is MeshInstance3D or n is ImporterMeshInstance3D:
			for s in n.mesh.get_surface_count():
				var im := n.mesh is ImporterMesh
				var mat: BaseMaterial3D = n.mesh.get_surface_material(s) if im else n.mesh.surface_get_material(s)
				var a: Array = n.mesh.get_surface_arrays(s) if im else n.mesh.surface_get_arrays(s)
				formes.append([n, a, mat.albedo_color, mat.resource_name])
				print("  ", n.name, " ", mat.resource_name, " ", mat.albedo_color.to_html(false), " ", a[Mesh.ARRAY_INDEX].size() / 3)
	var total := 0
	for q in formes:
		total += q[1][Mesh.ARRAY_INDEX].size() / 3
	if nom == "colon":
		formes = _habiller(scene, formes)
		total = f[2]
	# Allège chaque morceau et recolle les sommets au même endroit : le modèle devient lisse.
	for q in formes:
		if nom == "colon":
			continue
		q[1] = _souder(q[1])
		if total > f[2]:
			var im := ImporterMesh.new()
			im.add_surface(Mesh.PRIMITIVE_TRIANGLES, q[1])
			im.generate_lods(60.0, 25.0, [])
			var voulu: float = q[1][Mesh.ARRAY_INDEX].size() * float(f[2]) / total
			var mieux: PackedInt32Array = q[1][Mesh.ARRAY_INDEX]
			for k in im.get_surface_lod_count(0):
				var i := im.get_surface_lod_indices(0, k)
				if absf(i.size() - voulu) < absf(mieux.size() - voulu):
					mieux = i
			q[1][Mesh.ARRAY_INDEX] = mieux
			q[1] = _tasser(q[1])
	var lignes := []
	for quoi in 2:
		var cle: String = f[3][quoi]
		var duree := joueur.get_animation(cle).length
		joueur.play(cle)
		for k in IMAGES:
			joueur.seek(duree * k / IMAGES, true)
			lignes.append(_positions(formes))
	joueur.stop()
	# Mise à l'échelle : les pieds au sol, la bonne hauteur, le nez vers -z.
	var boite := AABB(lignes[0][0], Vector3.ZERO)
	for p in lignes[0]:
		boite = boite.expand(p)
	var e: float = f[1] / boite.size.y
	var pose := Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * e), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -Vector3(boite.get_center().x, boite.position.y, boite.get_center().z))
	var nb: int = lignes[0].size()
	var image := Image.create(nb, lignes.size(), false, Image.FORMAT_RGBAH)
	for y in lignes.size():
		for x in nb:
			var p: Vector3 = pose * lignes[y][x]
			image.set_pixel(x, y, Color(p.x, p.y, p.z, 1.0))
	var pts := PackedVector3Array()
	var couleurs := PackedColorArray()
	var idx := PackedInt32Array()
	var uvs := PackedVector2Array()
	for x in nb:
		pts.append(pose * lignes[0][x])
	for q in formes:
		for v in q[1][Mesh.ARRAY_VERTEX].size():
			uvs.append(Vector2(uvs.size(), q[6] if q.size() > 6 else 0.0))
	for q in formes:
		var debut := couleurs.size()
		for v in q[1][Mesh.ARRAY_VERTEX].size():
			couleurs.append(q[2][v] if q[2] is PackedColorArray else q[2])
		for i in q[1][Mesh.ARRAY_INDEX]:
			idx.append(debut + i)
	# Des normales douces, partagées entre morceaux qui se touchent.
	var somme := {}
	for i in range(0, idx.size(), 3):
		var n := (pts[idx[i + 2]] - pts[idx[i]]).cross(pts[idx[i + 1]] - pts[idx[i]])
		for j in 3:
			var c := pts[idx[i + j]].snappedf(0.004)
			somme[c] = somme.get(c, Vector3.ZERO) + n
	var normales := PackedVector3Array()
	for p in pts:
		normales.append(somme.get(p.snappedf(0.004), Vector3.UP).normalized())
	if nom == "colon":                   # la place de chaque point, bras écartés : le shader y dessine la tenue
		pts = PackedVector3Array()
		for q in formes:
			if q[4] != null:
				pts.append_array(q[1][Mesh.ARRAY_VERTEX])
			else:
				for v in q[1][Mesh.ARRAY_VERTEX].size():
					pts.append(_au_repos(q[7], q[0].skin, q[1], v, q[1][Mesh.ARRAY_VERTEX][v]))
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_TEX_UV2] = uvs
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	ResourceSaver.save(m, "res://modeles/%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
	ResourceSaver.save(ImageTexture.create_from_image(image), "res://modeles/%s_gestes.res" % nom, ResourceSaver.FLAG_COMPRESS)
	print("%s : %d triangles (avant : %d), %d sommets, %s" % [nom, idx.size() / 3.0, total, nb, m.get_aabb()])
	scene.queue_free()

## Où sont tous les sommets à cet instant, os compris.
func _positions(formes: Array) -> PackedVector3Array:
	var res := PackedVector3Array()
	for q in formes:
		var n: Node3D = q[0]
		var a: Array = q[1]
		if q.size() > 4 and q[4] != null:   # un morceau accroché à la tête
			var tete: Transform3D = q[4].global_transform * q[4].get_bone_global_pose(q[5])
			for v in a[Mesh.ARRAY_VERTEX]:
				res.append(tete * v)
			continue
		var peau: Skin = n.skin
		var sq: Skeleton3D = n.get_node_or_null(n.skeleton_path if n is ImporterMeshInstance3D else n.skeleton)
		if peau == null or sq == null or a[Mesh.ARRAY_BONES] == null:
			for v in a[Mesh.ARRAY_VERTEX]:
				res.append(n.global_transform * v)
			continue
		var os := []
		for k in peau.get_bind_count():
			var b := peau.get_bind_bone(k)
			if b < 0:
				b = sq.find_bone(peau.get_bind_name(k))
			os.append(sq.global_transform * sq.get_bone_global_pose(b) * peau.get_bind_pose(k))
		var par: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
		for k in a[Mesh.ARRAY_VERTEX].size():
			var p := Vector3.ZERO
			var poids := 0.0
			for j in par:
				var w: float = a[Mesh.ARRAY_WEIGHTS][k * par + j]
				p += os[a[Mesh.ARRAY_BONES][k * par + j]] * a[Mesh.ARRAY_VERTEX][k] * w
				poids += w
			res.append(p / maxf(poids, 0.0001))
	return res

func _souder(a: Array) -> Array:
	var ou := {}
	var garde := PackedInt32Array()
	var vers := PackedInt32Array()
	for k in a[Mesh.ARRAY_VERTEX].size():
		var c: Vector3 = a[Mesh.ARRAY_VERTEX][k].snappedf(0.000001)
		if not ou.has(c):
			ou[c] = garde.size()
			garde.append(k)
		vers.append(ou[c])
	var idx := PackedInt32Array()
	for i in a[Mesh.ARRAY_INDEX]:
		idx.append(vers[i])
	return _extraire(a, garde, idx)

func _tasser(a: Array) -> Array:
	var ou := {}
	var garde := PackedInt32Array()
	var idx := PackedInt32Array()
	for i in a[Mesh.ARRAY_INDEX]:
		if not ou.has(i):
			ou[i] = garde.size()
			garde.append(i)
		idx.append(ou[i])
	return _extraire(a, garde, idx)

func _extraire(a: Array, garde: PackedInt32Array, idx: PackedInt32Array) -> Array:
	var b := []
	b.resize(Mesh.ARRAY_MAX)
	var pts := PackedVector3Array()
	var normales := PackedVector3Array()
	var par := 0 if a[Mesh.ARRAY_BONES] == null else int(a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size())
	var os := PackedInt32Array()
	var poids := PackedFloat32Array()
	for k in garde:
		pts.append(a[Mesh.ARRAY_VERTEX][k])
		normales.append(a[Mesh.ARRAY_NORMAL][k])
		for j in par:
			os.append(a[Mesh.ARRAY_BONES][k * par + j])
			poids.append(a[Mesh.ARRAY_WEIGHTS][k * par + j])
	b[Mesh.ARRAY_VERTEX] = pts
	b[Mesh.ARRAY_NORMAL] = normales
	if par > 0:
		b[Mesh.ARRAY_BONES] = os
		b[Mesh.ARRAY_WEIGHTS] = poids
	b[Mesh.ARRAY_INDEX] = idx
	return b

## Le colon : la combinaison d'un astronaute, sans son arme ni sa tête d'animal, avec une tête humaine.
## Opacité de la couleur : 1 = telle quelle, 0.7 = la tenue, 0.4 = peau, 0.1 = cheveux (voir bete.gdshader).
func _habiller(scene: Node, formes: Array) -> Array:
	var corps: Array = formes.filter(func(q): return q[0].name != "Pistol")[0]
	var a: Array = corps[1]
	var n = corps[0]
	var sq: Skeleton3D = scene.find_children("*", "Skeleton3D", true, false)[0]
	var tete := sq.find_bone("Head")
	var peau: Skin = n.skin
	var par: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
	var sans := PackedInt32Array()
	for i in range(0, a[Mesh.ARRAY_INDEX].size(), 3):
		var dehors := 0
		for j in 3:
			var v: int = a[Mesh.ARRAY_INDEX][i + j]
			for k in par:
				var b: int = a[Mesh.ARRAY_BONES][v * par + k]
				var o := peau.get_bind_bone(b)
				if o < 0:
					o = sq.find_bone(peau.get_bind_name(b))
				if o == tete and a[Mesh.ARRAY_WEIGHTS][v * par + k] > 0.5:
					dehors += 1
		if dehors > 1:
			continue
		for j in 3:
			sans.append(a[Mesh.ARRAY_INDEX][i + j])
	a[Mesh.ARRAY_INDEX] = sans
	a = _souder(a)
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, a)
	im.generate_lods(60.0, 25.0, [])
	var mieux: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	for k in im.get_surface_lod_count(0):
		var i := im.get_surface_lod_indices(0, k)
		if absi(i.size() - 4200) < absi(mieux.size() - 4200):
			mieux = i
	a[Mesh.ARRAY_INDEX] = mieux
	corps[1] = _tasser(a)
	corps[2] = Color(1, 1, 1, 0.7)
	corps.append_array([null, null, 0.0, sq])
	var res := [corps]
	var repos := (sq.global_transform * sq.get_bone_global_rest(tete)).affine_inverse()
	var o := Vector3(0, 2.36, 0.02)
	var chair := Color(0.8, 0.6, 0.5, 0.4)
	var poil := Color(0.3, 0.2, 0.1, 0.1)
	for m in [
		[Vector3(0.44, 0.47, 0.43), o, chair, 18, 11],
		[Vector3(0.48, 0.40, 0.46), o + Vector3(0, 0.15, -0.07), poil, 16, 9],       # la chevelure
		[Vector3(0.24, 0.13, 0.17), o + Vector3(0.10, 0.36, 0.27), poil, 10, 6],     # une mèche
		[Vector3(0.07, 0.06, 0.08), o + Vector3(0, -0.05, 0.43), chair, 8, 5],       # le nez
		[Vector3(0.06, 0.11, 0.08), o + Vector3(0.44, -0.04, 0.0), chair, 8, 5],     # les oreilles
		[Vector3(0.06, 0.11, 0.08), o + Vector3(-0.44, -0.04, 0.0), chair, 8, 5],
		[Vector3(0.050, 0.080, 0.03), o + Vector3(0.16, 0.03, 0.395), Color(0.06, 0.05, 0.07), 8, 5],
		[Vector3(0.050, 0.080, 0.03), o + Vector3(-0.16, 0.03, 0.395), Color(0.06, 0.05, 0.07), 8, 5],
		[Vector3(0.09, 0.022, 0.03), o + Vector3(0, -0.21, 0.37), Color(0.45, 0.16, 0.14), 8, 4],
		[Vector3(0.24, 0.30, 0.24), o + Vector3(0, -0.45, -0.05), chair, 10, 5]]:    # le cou
		var boule := SphereMesh.new()
		boule.radius = 1.0
		boule.height = 2.0
		boule.radial_segments = m[3]
		boule.rings = m[4]
		var b := boule.get_mesh_arrays()
		var pts := PackedVector3Array()
		for v in b[Mesh.ARRAY_VERTEX]:
			pts.append(repos * (v * m[0] + m[1]))
		b[Mesh.ARRAY_VERTEX] = pts
		res.append([n, b, m[2], "tete", sq, tete, 0.0])
	# Accessoires, montrés selon le métier (1 paille, 2 casque de chantier, 3 casquette) ou la coiffure (4 chignon, 5 long).
	var acc := A2.new()
	acc.ombre_sol = false
	for sorte in [1, 2, 3, 4, 5]:
		acc = A2.new(false)
		acc.ombre_sol = false
		var teinte := Color.WHITE
		match sorte:
			1:
				teinte = Color(0.93, 0.76, 0.42)
				acc.tour([Vector2(0.98, 0.26), Vector2(1.0, 0.30), Vector2(0.80, 0.27), Vector2(0.53, 0.30), Vector2(0.50, 0.42), Vector2(0.44, 0.62), Vector2(0.26, 0.70), Vector2(0, 0.71)], o, 15.0, teinte, 0.0, 34)
				acc.tour([Vector2(0.545, 0.30), Vector2(0.535, 0.40), Vector2(0.51, 0.40)], o, 15.0, Color(0.80, 0.30, 0.18), 0.0, 34)
			2:
				teinte = Color(0.98, 0.74, 0.14)
				acc.tour([Vector2(0.60, 0.20), Vector2(0.60, 0.25), Vector2(0.53, 0.27), Vector2(0.52, 0.42), Vector2(0.40, 0.63), Vector2(0.20, 0.71), Vector2(0, 0.72)], o, 15.0, teinte, 0.0, 34)
				acc.rond(Vector3(0.14, 0.12, 0.90), 0.05, o + Vector3(0, 0.67, 0), 15.0, Color(0.95, 0.92, 0.86))
				acc.rond(Vector3(0.66, 0.05, 0.34), 0.02, o + Vector3(0, 0.23, 0.55), 15.0, teinte)
			3:
				teinte = Color(0.34, 0.62, 0.28)
				acc.tour([Vector2(0.52, 0.20), Vector2(0.52, 0.36), Vector2(0.42, 0.56), Vector2(0.20, 0.65), Vector2(0, 0.66)], o, 15.0, teinte, 0.0, 34)
				acc.rond(Vector3(0.62, 0.05, 0.42), 0.02, o + Vector3(0, 0.24, 0.62), 15.0, teinte.darkened(0.15))
				acc.boule(Vector3.ONE * 0.06, o + Vector3(0, 0.67, 0), 15.0, teinte.darkened(0.15))
			4:
				acc.boule(Vector3(0.21, 0.20, 0.20), o + Vector3(0, 0.40, -0.42), 15.0, poil, 0.0, 12)
			5:
				acc.rond(Vector3(0.84, 0.86, 0.34), 0.17, o + Vector3(0, -0.18, -0.34), 15.0, poil)
		var sa: Array = acc.maille().surface_get_arrays(0)
		var pts2 := PackedVector3Array()
		for v in sa[Mesh.ARRAY_VERTEX]:
			pts2.append(repos * v)
		sa[Mesh.ARRAY_VERTEX] = pts2
		res.append([n, sa, sa[Mesh.ARRAY_COLOR], "accessoire", sq, tete, float(sorte)])
	return res

func _au_repos(sq: Skeleton3D, peau: Skin, a: Array, v: int, p: Vector3) -> Vector3:
	var par: int = a[Mesh.ARRAY_BONES].size() / a[Mesh.ARRAY_VERTEX].size()
	var res := Vector3.ZERO
	var poids := 0.0
	for k in par:
		var b: int = a[Mesh.ARRAY_BONES][v * par + k]
		var w: float = a[Mesh.ARRAY_WEIGHTS][v * par + k]
		var o := peau.get_bind_bone(b)
		if o < 0:
			o = sq.find_bone(peau.get_bind_name(b))
		res += (sq.global_transform * sq.get_bone_global_rest(o) * peau.get_bind_pose(b)) * p * w
		poids += w
	return res / maxf(poids, 0.0001)
