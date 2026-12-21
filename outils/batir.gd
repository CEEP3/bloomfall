## Assemble les maisons et bâtiments des villages à partir des packs libres (CC0, voir CREDITS.md).
## Chaque bâtiment devient une seule maille ; UV2 = (numéro d'image dans la pile, 1 si c'est une vitre).
## Lancer comme outils/fabrique.gd.
extends SceneTree

const V := "/src/village/glTF/"
const O := "/src/objets/Exports/glTF/"
const F := preload("res://outils/fabrique.gd")
const PILE := ["T_Plaster", "T_WoodTrim", "T_RoundTiles", "T_UnevenBrick", "T_RockTrim", "T_Brick", "T_MetalOrnaments", "T_Trim_Furniture", "T_Trim_Metal", "T_Trim_Cloth", "T_Trim_Props", "T_VineLeaf"]
const UNIE := 15.0                       # pas d'image : la couleur seule
const ALLEGER := {"RoundTiles": 0.30, "MetalOrnaments": 0.25, "Trim_Metal": 0.2, "Trim_Furniture": 0.35, "RockTrim": 0.5}

var tas: Array = []                      # [tableaux, placement, image, teinte, vitre, échelle des UV]
var part := 1.0                          # part des triangles gardés (niveau de détail)
var base := Transform3D.IDENTITY

func _init() -> void:
	for t in PILE:
		var chemin := ""
		for d in ["/src/village/Textures/", "/src/objets/Textures/", "/src/objets/Exports/glTF/", "/src/village/glTF/"]:
			for s in ["_BaseColor.png", ".png"]:
				if chemin == "" and FileAccess.file_exists(d + t + s):
					chemin = d + t + s
		var im := Image.load_from_file(chemin)
		im.convert(Image.FORMAT_RGBA8)
		im.resize(512, 512, Image.INTERPOLATE_LANCZOS)
		im.save_png("res://modeles/textures/pile_%02d.png" % PILE.find(t))
	for niveau in 2:
		part = [1.0, 0.28][niveau]
		for nom in ["cabane_a", "cabane_b", "cabane_c", "maison", "puits", "moulin", "ecole", "marche", "charrette"]:
			tas.clear()
			base = Transform3D.IDENTITY
			call("_" + nom)
			_ecrire("%s_%d" % [nom, niveau])
	quit()

func piece(nom: String, x := 0.0, y := 0.0, z := 0.0, tour := 0.0, taille = 1.0, dossier := V) -> void:
	var e: Vector3 = taille if taille is Vector3 else Vector3.ONE * taille
	var pose := base * Transform3D(Basis(Vector3.UP, deg_to_rad(tour)) * Basis.from_scale(e), Vector3(x, y, z))
	for s in F.lire(dossier + nom + ".gltf"):
		var m: String = s[0].trim_prefix("MI_").replace("_Vertex", "").replace("_Wear", "")
		if m == "Banner": m = "Trim_Cloth"
		if m == "RedBrick": m = "Brick"
		if m == "Vine": m = "VineLeaf"
		var a: Array = s[1]
		var garde: float = ALLEGER.get(m, 1.0) * part
		if garde < 1.0 and a[Mesh.ARRAY_INDEX].size() > 120:
			a = F._alleger(a, garde)
		var teinte := Color.WHITE
		if m == "RoundTiles": teinte = Color(0.80, 0.70, 0.70)
		if m == "VineLeaf": teinte = Color(0.42, 0.62, 0.18)
		if m == "WindowGlass": teinte = Color(0.98, 0.72, 0.36)
		tas.append([a, pose * s[2], UNIE if m == "WindowGlass" else float(PILE.find("T_" + m)), teinte, 1.0 if m == "WindowGlass" else 0.0, Vector2.ONE, Vector2.ZERO])
		if m != "WindowGlass" and PILE.find("T_" + m) < 0:
			print("matière inconnue : ", m)

func forme(f: PrimitiveMesh, p: Vector3, image: float, teinte := Color.WHITE, uv := Vector2.ONE, rot := Vector3.ZERO, vitre := 0.0, uv0 := Vector2.ZERO) -> void:
	tas.append([f.get_mesh_arrays(), base * Transform3D(Basis.from_euler(rot * PI / 180.0), p), image, teinte, vitre, uv, uv0])

func boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func cylindre(haut: float, bas: float, h: float, cotes := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = h
	c.radial_segments = cotes
	c.rings = 0
	return c

func _ecrire(nom: String) -> void:
	var pts := PackedVector3Array()
	var normales := PackedVector3Array()
	var uvs := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var couleurs := PackedColorArray()
	var idx := PackedInt32Array()
	for t in tas:
		var a: Array = t[0]
		var debut := pts.size()
		var c = a[Mesh.ARRAY_COLOR]
		for k in a[Mesh.ARRAY_VERTEX].size():
			pts.append(t[1] * a[Mesh.ARRAY_VERTEX][k])
			normales.append((t[1].basis.inverse().transposed() * a[Mesh.ARRAY_NORMAL][k]).normalized())
			uvs.append(a[Mesh.ARRAY_TEX_UV][k] * t[5] + t[6])
			uv2.append(Vector2(t[2], t[4]))
			var teinte: Color = t[3]
			if c != null and c.size() > k and t[2] == 10.0:
				teinte = teinte * c[k]
			couleurs.append(teinte)
		for i in a[Mesh.ARRAY_INDEX]:
			idx.append(debut + i)
	var t := []
	t.resize(Mesh.ARRAY_MAX)
	t[Mesh.ARRAY_VERTEX] = pts
	t[Mesh.ARRAY_NORMAL] = normales
	t[Mesh.ARRAY_TEX_UV] = uvs
	t[Mesh.ARRAY_TEX_UV2] = uv2
	t[Mesh.ARRAY_COLOR] = couleurs
	t[Mesh.ARRAY_INDEX] = idx
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, t)
	ResourceSaver.save(m, "res://modeles/%s.res" % nom, ResourceSaver.FLAG_COMPRESS)
	print("%s : %d triangles, %s" % [nom, idx.size() / 3.0, m.get_aabb()])

## Un mur de 2 m, tourné vers l'extérieur. cote : 0 devant, 1 droite, 2 derrière, 3 gauche.
func mur(nom: String, cote: int, le_long: float, y: float, dx := 2.0, dz := 2.0) -> void:
	var garder := base
	base = base * Transform3D(Basis(Vector3.UP, cote * PI / 2.0), Vector3.ZERO)
	var loin := dz if cote % 2 == 0 else dx
	piece("Wall_" + nom, le_long, y, loin)
	if nom.contains("Window_Wide_Round"): piece("Window_Wide_Round1", le_long, y, loin)
	if nom.contains("Window_Wide_Flat"):
		piece("Window_Wide_Flat1", le_long, y, loin)
		piece("WindowShutters_Wide_Flat_Open", le_long, y, loin)
	if nom.contains("Window_Thin"): piece("Window_Thin_Round1", le_long, y, loin)
	if nom.contains("Door_Round"): piece("Door_1_Round", le_long - 0.5, y, loin - 0.05)
	base = garder

func coins(y: float, dx := 2.0, dz := 2.0, nom := "Corner_Exterior_Wood") -> void:
	for x in [-1, 1]:
		for z in [-1, 1]:
			piece(nom, x * dx, y, z * dz)

func socle(x: float, z: float) -> void:
	forme(boite(x, 1.0, z), Vector3(0, -0.36, 0), 3.0, Color(0.85, 0.85, 0.9), Vector2(3.0, 1.0))

func _cabane(variante: int) -> void:
	base = Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3.ZERO)
	socle(4.5, 4.5)
	var m: String = ["Plaster_", "UnevenBrick_", "Plaster_"][variante]
	var grille := "Plaster_WoodGrid" if variante != 1 else "UnevenBrick_Straight"
	mur(m + "Door_Round", 0, -1.0, 0)
	mur(m + "Window_Wide_Round", 0, 1.0, 0)
	mur(m + "Window_Wide_Round", 1, 1.0, 0)
	mur(grille, 1, -1.0, 0)
	mur(grille, 2, 1.0, 0)
	mur(m + "Window_Thin_Round", 2, -1.0, 0)
	mur(m + "Window_Wide_Round", 3, -1.0, 0)
	mur(grille, 3, 1.0, 0)
	coins(0)
	piece("Roof_Front_Brick4", 0, 3, 2)
	piece("Roof_Front_Brick4", 0, 3, -2, 180)
	piece("Roof_RoundTiles_4x4", 0, 3, 0)
	piece("Prop_Chimney2", 1.1, 3.3, -0.9)
	if variante == 0:
		piece("Prop_Vine1", 2.1, 3.0, 1.0, 90)
		piece("Barrel", 2.5, 0.1, 1.3, 0, 1.1, O)
		piece("Barrel_Apples", 2.6, 0.1, 0.4, 0, 1.0, O)
	elif variante == 1:
		piece("Prop_Vine4", 1.6, 3.0, 2.12)
		piece("Crate_Wooden", -2.6, 0.15, 0.6, 12, 1.0, O)
		piece("Bag", -2.6, 0.1, 1.5, 0, 1.0, O)
	else:
		piece("Bench", 1.1, 0.1, 2.6, 0, 0.8, O)
		piece("Prop_Vine1", -2.1, 2.9, -1.0, -90)

func _cabane_a() -> void: _cabane(0)
func _cabane_b() -> void: _cabane(1)
func _cabane_c() -> void: _cabane(2)

func _maison() -> void:
	base = Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3.ZERO)
	socle(4.6, 4.6)
	mur("UnevenBrick_Door_Round", 0, -1.0, 0)
	mur("UnevenBrick_Window_Wide_Round", 0, 1.0, 0)
	for c in [1, 2, 3]:
		mur("UnevenBrick_Window_Wide_Round" if c != 2 else "UnevenBrick_Straight", c, 1.0, 0)
		mur("UnevenBrick_Straight", c, -1.0, 0)
	for c in 4:
		mur("Plaster_Window_Wide_Flat", c, 1.0 if c != 0 else -1.0, 3)
		mur("Plaster_WoodGrid" if c != 0 else "Plaster_Window_Wide_Flat", c, -1.0 if c != 0 else 1.0, 3)
	coins(0)
	coins(3)
	piece("Roof_Front_Brick4", 0, 6, 2)
	piece("Roof_Front_Brick4", 0, 6, -2, 180)
	piece("Roof_RoundTiles_4x4", 0, 6, 0)
	piece("Prop_Chimney2", -1.1, 6.4, -0.8)
	piece("Prop_Vine1", 2.1, 4.4, 1.0, 90)
	piece("Prop_Vine1", 0.2, 3.1, 2.12)
	piece("Barrel", 2.6, 0.1, 1.5, 0, 1.1, O)
	piece("Crate_Wooden", 2.6, 0.15, 0.5, 20, 1.0, O)
	piece("Bench", 1.2, 0.1, 2.65, 0, 0.8, O)

func _ecole() -> void:
	base = Transform3D(Basis.from_scale(Vector3.ONE * 0.86), Vector3.ZERO)
	socle(4.5, 6.5)
	mur("UnevenBrick_Door_Round", 0, 0.0, 0, 2.0, 3.0)
	for x in [-1.5, 1.5]:
		var garder := base
		base = base * Transform3D(Basis.from_scale(Vector3(0.5, 1, 1)), Vector3(x, 0, 0))
		mur("UnevenBrick_Straight", 0, 0.0, 0, 2.0, 3.0)
		base = garder
	mur("UnevenBrick_Window_Wide_Round", 2, -1.0, 0, 2.0, 3.0)
	mur("UnevenBrick_Window_Wide_Round", 2, 1.0, 0, 2.0, 3.0)
	for c in [1, 3]:
		for z in [-2.0, 0.0, 2.0]:
			mur("Plaster_Window_Wide_Flat" if z != 0.0 else "Plaster_Window_Wide_Round", c, z, 0, 2.0, 3.0)
	coins(0, 2.0, 3.0)
	piece("Roof_Front_Brick4", 0, 3, 3)
	piece("Roof_Front_Brick4", 0, 3, -3, 180)
	piece("Roof_RoundTiles_4x6", 0, 3, 0)
	forme(boite(1.5, 2.6, 1.5), Vector3(0, 6.4, 1.6), 0.0, Color(1.0, 0.97, 0.9), Vector2(1.5, 1.2))
	for x in [-0.75, 0.75]:
		for z in [0.85, 2.35]:
			forme(boite(0.16, 2.7, 0.16), Vector3(x, 6.4, z), 1.0, Color(0.8, 0.7, 0.6), Vector2(0.3, 0.1))
	forme(cylindre(0.12, 0.36, 0.5, 10), Vector3(0, 6.8, 2.42), UNIE, Color(0.95, 0.70, 0.25))
	piece("Roof_Tower_RoundTiles", 0, 7.75, 1.6, 0, 0.42)
	piece("Bench", 1.6, 0.1, 3.8, 0, 0.8, O)
	piece("Prop_Vine1", -2.1, 2.8, 1.0, -90)

func _moulin() -> void:
	base = Transform3D(Basis.from_scale(Vector3.ONE * 0.95), Vector3.ZERO)
	forme(cylindre(2.25, 2.5, 3.0, 18), Vector3(0, 1.0, 0), 3.0, Color.WHITE, Vector2(5.0, 2.6))
	forme(cylindre(1.62, 2.12, 3.6, 18), Vector3(0, 4.2, 0), 0.0, Color(1.0, 0.97, 0.92), Vector2(4.0, 3.0))
	forme(cylindre(2.38, 2.38, 0.26, 18), Vector3(0, 2.5, 0), 1.0, Color(0.85, 0.72, 0.6), Vector2(3.0, 0.1))
	forme(cylindre(1.78, 1.78, 0.24, 18), Vector3(0, 6.0, 0), 1.0, Color(0.85, 0.72, 0.6), Vector2(3.0, 0.1))
	piece("Roof_Tower_RoundTiles", 0, 6.2, 0, 0, Vector3(0.74, 0.62, 0.74))
	piece("DoorFrame_Round_WoodDark", 0, 0, 2.36)
	piece("Door_1_Round", -0.5, 0, 2.42)
	piece("Window_Thin_Round1", 0, 2.4, 1.98)
	piece("Window_Thin_Round1", 1.95, 2.4, 0, 90)
	piece("Window_Thin_Round1", -1.95, 2.4, 0, -90)
	forme(cylindre(0.15, 0.15, 1.5, 8), Vector3(0, 5.55, 1.7), 1.0, Color(0.6, 0.45, 0.35), Vector2(0.3, 0.1), Vector3(90, 0, 0))
	piece("Bag", 1.7, 0.1, 2.3, 0, 1.0, O)
	piece("Bag", 2.2, 0.1, 1.8, 60, 0.9, O)
	piece("Prop_Vine1", -1.2, 3.0, 1.75, -35)

func _puits() -> void:
	forme(cylindre(1.05, 1.12, 1.5, 14), Vector3(0, 0.2, 0), 3.0, Color.WHITE, Vector2(3.0, 1.3))
	forme(cylindre(1.16, 1.16, 0.14, 14), Vector3(0, 0.98, 0), 3.0, Color(0.7, 0.7, 0.75), Vector2(2.0, 0.6))
	forme(cylindre(0.84, 0.84, 0.03, 14), Vector3(0, 1.05, 0), UNIE, Color(0.12, 0.42, 0.62))
	for x in [-1.0, 1.0]:
		forme(boite(0.18, 2.4, 0.18), Vector3(x, 1.4, 0), 1.0, Color(0.85, 0.72, 0.6), Vector2(0.3, 0.1))
	forme(cylindre(0.09, 0.09, 2.1, 8), Vector3(0, 2.0, 0), 1.0, Color(0.8, 0.65, 0.5), Vector2(0.3, 0.1), Vector3(0, 0, 90))
	forme(cylindre(0.02, 0.02, 0.7, 5), Vector3(0.1, 1.65, 0), UNIE, Color(0.5, 0.4, 0.25))
	piece("Bucket_Wooden_1", 0.1, 1.1, 0, 0, 1.1, O)
	piece("Roof_Wooden_2x1", 0, 2.35, 0.0, 0, Vector3(1.15, 0.8, 0.8))
	piece("Roof_Wooden_2x1", 0, 2.35, 0.0, 180, Vector3(1.15, 0.8, 0.8))
	piece("Bucket_Wooden_1", 1.5, 0.05, 0.6, 30, 1.2, O)

func _marche() -> void:
	base = Transform3D(Basis.from_scale(Vector3.ONE * 1.1), Vector3.ZERO)
	piece("Stall_Empty", -1.9, 0, 0.4, 35, 1.0, O)
	piece("Stall_Empty", 1.9, 0, 0.4, -35, 1.0, O)
	piece("Stall_Cart_Empty", 0.5, 0, -2.2, 0, 1.0, O)
	piece("Barrel_Apples", -2.9, 0, 1.2, 0, 1.0, O)
	piece("Barrel", 3.0, 0, 1.3, 0, 1.0, O)
	piece("FarmCrate_Carrot", -1.75, 0.95, 0.55, 35, 0.85, O)
	piece("FarmCrate_Apple", 1.75, 0.95, 0.55, -35, 0.85, O)
	piece("Crate_Wooden", 2.6, 0.05, -1.2, 25, 0.9, O)
	piece("Bag", -2.6, 0, -1.2, 25, 1.0, O)
	piece("Bag", -2.1, 0, -1.6, 90, 0.9, O)
	piece("Vase_2", 1.0, 0, 1.6, 0, 1.0, O)
	piece("Bench", 0, 0, 2.6, 0, 0.8, O)

func _charrette() -> void:
	piece("Prop_Wagon", 0, 0, 0.8, 0, 0.8)
	piece("Bag", 0.2, 0.75, 0.0, 25, 0.8, O)
	piece("Barrel", -0.3, 0.75, -0.6, 0, 0.8, O)
