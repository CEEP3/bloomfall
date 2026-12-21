## Les maisons et bâtiments des colons, style « le vaisseau et la forêt » : coques du Semeur, bois, pierre, toits plantés.
## Fabrique aussi la pile d'images peintes (coque, planches, pierre, herbe, toile, solaire, métal, terre).
## Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const T := 512
var a: A
var fin := true

func _init() -> void:
	_tout()
	quit()

func _tout() -> void:
	_peindre()
	for niveau in 2:
		fin = niveau == 0
		for nom in ["cabane_a", "cabane_b", "cabane_c", "maison", "pompe", "eolienne", "ecole", "marche", "colonie_coque", "colonie_petale", "colonie_pied", "colonie_camp", "pales"]:
			a = A.new(fin)
			a.ombre_sol = not nom in ["pales", "colonie_coque", "colonie_petale", "colonie_pied"]
			call("_" + nom)
			a.ecrire("%s_%d" % [nom, niveau])

# --- Les images -------------------------------------------------------------------------------------

func _bruit(graine: int, freq: float, etire := Vector2.ONE) -> Image:
	var b := FastNoiseLite.new()
	b.seed = graine
	b.frequency = freq
	b.fractal_octaves = 4
	var im := b.get_seamless_image(int(T / etire.x), int(T / etire.y))
	im.convert(Image.FORMAT_RGBA8)
	im.resize(T, T, Image.INTERPOLATE_CUBIC)
	return im

func _peindre() -> void:
	var doux := _bruit(3, 0.012)
	var fin_ := _bruit(5, 0.06)
	var fil := _bruit(8, 0.05, Vector2(1, 14))           # étiré : le fil du bois, le métal brossé
	for k in 8:
		if k == 2:
			var p := Image.load_from_file("/src/village/Textures/T_UnevenBrick_BaseColor.png")
			p.convert(Image.FORMAT_RGBA8)
			p.resize(T, T, Image.INTERPOLATE_LANCZOS)
			p.save_png("res://modeles/textures/pile_02.png")
			continue
		var im := Image.create(T, T, false, Image.FORMAT_RGBA8)
		for y in T:
			for x in T:
				var d := doux.get_pixel(x, y).r
				var f := fin_.get_pixel(x, y).r
				var w := fil.get_pixel(x, y).r
				var c := Color.WHITE
				match k:
					0:                           # la coque : plaques, joints, rivets, un peu d'usure
						var px := x % 256
						var py := (y + (128 if x >= 256 else 0)) % 256
						var bord := mini(mini(px, 255 - px), mini(py, 255 - py))
						var v := 0.93 + 0.05 * d + 0.03 * float((x / 256 + y / 256 * 2) % 3)
						if bord < 3: v *= 0.52
						elif bord < 5: v *= 1.08
						elif bord < 26: v *= 0.94 + 0.06 * smoothstep(5, 26, bord)
						if Vector2(absi(px - 128) - 108, absi(py - 128) - 108).length() < 3.4 or Vector2(absi(px - 128) - 108, absi(py - 128)).length() < 3.4: v *= 0.72
						v -= maxf(0.0, d - 0.62) * 0.35
						c = Color(v, v * 0.995, v * 0.98)
					1:                           # des planches, le fil dans la hauteur
						var pl := x / 128
						var dans := x % 128
						var ton: float = [0.86, 1.0, 0.78, 0.93][pl]
						var veine := 0.82 + 0.30 * w + 0.10 * sin((w * 9.0 + dans * 0.05 + pl * 2.0) * 3.0) * w
						var v := ton * veine * (0.94 + 0.10 * f)
						var fente: int = mini(dans, 127 - dans)
						if fente < 3: v *= 0.35
						elif fente < 9: v *= 0.80 + 0.2 * (fente - 3) / 6.0
						if absi(y - [90, 330, 210, 460][pl]) < 2: v *= 0.45
						c = Color(v * 0.93, v * 0.80, v * 0.64)
					3:                           # l'herbe et la mousse des toits
						c = Color(0.20, 0.36, 0.07).lerp(Color(0.46, 0.58, 0.14), clampf(f * 1.5 - 0.3, 0, 1)).lerp(Color(0.62, 0.62, 0.20), maxf(0.0, d - 0.55) * 1.4)
					4:                           # la toile tissée
						var v := 0.90 + 0.10 * d + (0.035 if (x / 4 + y / 4) % 2 == 0 else -0.035)
						if x % 256 < 5: v *= 0.75
						c = Color(v, v, v)
					5:                           # les cellules solaires
						var cx := x % 128
						var cy := y % 128
						var b := mini(mini(cx, 127 - cx), mini(cy, 127 - cy))
						c = Color(0.045, 0.10, 0.26).lerp(Color(0.10, 0.22, 0.46), float(cx + cy) / 256.0)
						if b < 3: c = Color(0.65, 0.72, 0.80)
						elif cx % 42 < 2: c = c.lightened(0.25)
					6:
						var v := 0.80 + 0.28 * w * f + 0.08 * d
						c = Color(v, v, v)
					7:                           # la terre labourée, ses sillons
						var s := 0.5 + 0.5 * sin(TAU * x / 128.0 + d * 2.0)
						c = Color(0.27, 0.17, 0.10).lerp(Color(0.46, 0.31, 0.20), s * 0.7 + f * 0.4)
				im.set_pixel(x, y, c)
		im.save_png("res://modeles/textures/pile_%02d.png" % k)

# --- Pièces communes ----------------------------------------------------------------------------------

func _socle(r: float) -> void:
	a.tour([Vector2(r + 0.1, -0.9), Vector2(r + 0.05, 0.12), Vector2(r - 0.06, 0.2), Vector2(0, 0.2)], Vector3.ZERO, A.PIERRE, Color(0.92, 0.90, 0.92), 0.0, 26)

func _marches(z: float, y: float, large := 1.3) -> void:
	for k in 2:
		a.rond(Vector3(large, 0.16, 0.42), 0.05, Vector3(0, y * (0.62 - k * 0.36), z + 0.2 + k * 0.36), A.BOIS, A.NOYER)

## Une baie vitrée courbe dans un mur rond : cadre et vitre. g = angle du centre (90 = façade), l = largeur en degrés.
func _baie(r: float, y0: float, y1: float, g: float, l: float, c := A.NOYER, image := A.BOIS) -> void:
	var de := g - l / 2.0
	var fi := g + l / 2.0
	var e := 0.09
	a.tour([Vector2(r + 0.02, y0), Vector2(r + 0.03, y1)], Vector3.ZERO, A.UNIE, A.VITRE, 1.0, 26, Vector3.ZERO, de, fi)
	for y in [y0, y1]:
		a.tour([Vector2(r, y - e), Vector2(r + 0.10, y - e), Vector2(r + 0.10, y + e), Vector2(r, y + e)], Vector3.ZERO, image, c, 0.0, 26, Vector3.ZERO, de - 1.5, fi + 1.5)
	var montants := 2 + int(l / 34.0)
	for k in montants:
		var u := deg_to_rad(lerpf(de, fi, float(k) / (montants - 1)))
		a.rond(Vector3(0.10, y1 - y0, 0.12), 0.03, Vector3(cos(u) * (r + 0.05), (y0 + y1) / 2, sin(u) * (r + 0.05)), image, c, 0.0, Vector3(0, 90 - rad_to_deg(u), 0))

func _garde_corps(r: float, y: float, de: float, fi: float) -> void:
	var pts := []
	var bas := []
	var n := 14 if fin else 6
	for k in n + 1:
		var u := deg_to_rad(lerpf(de, fi, float(k) / n))
		pts.append(Vector3(cos(u) * r, y + 0.62, sin(u) * r))
		bas.append(Vector3(cos(u) * r, y + 0.34, sin(u) * r))
		if k % 2 == 0:
			a.tuyau([Vector3(cos(u) * r, y, sin(u) * r), pts[-1]], 0.035, A.METAL, A.SOMBRE, 3.0, 6)
	a.tuyau(pts, 0.05, A.BOIS, A.MIEL)
	a.tuyau(bas, 0.02, A.METAL, A.SOMBRE, 3.0, 5)

## Un toit planté : une calotte d'herbe qui déborde, un bord de bois, des touffes et des fleurs.
func _toit_plante(r: float, y: float, h: float, touffes: int, p := Vector3.ZERO) -> void:
	var profil := []
	for k in 7:
		var u := k / 6.0
		profil.append(Vector2(r * cos(u * PI / 2.0) if k < 6 else 0.0, y + h * sin(u * PI / 2.0)))
	a.tour([Vector2(r - 0.5, y - 0.16), Vector2(r + 0.02, y - 0.14), Vector2(r + 0.09, y - 0.04), Vector2(r + 0.07, y + 0.12), Vector2(r - 0.03, y + 0.13)], p, A.BOIS, A.NOYER, 0.0, 26)
	a.tour(profil, p, A.HERBE, Color.WHITE, 0.0, 26)
	a.gazon(profil, p, touffes, 0.34)

func _antenne(p: Vector3, h: float) -> void:
	a.tuyau([p, p + Vector3(0, h, 0)], 0.03, A.METAL, A.SOMBRE, 3.0, 5)
	a.boule(Vector3.ONE * 0.07, p + Vector3(0, h, 0), A.UNIE, Color(1.0, 0.35, 0.2), 2.0, 8)

# --- Les maisons -----------------------------------------------------------------------------------------

## Hameau : un module de soute couché sur des berceaux de bois, avec sa terrasse et son auvent de toile.
func _cabane_a() -> void:
	var y := 1.78
	a.rond(Vector3(5.0, 0.2, 4.7), 0.06, Vector3(0, 0.36, 0.25), A.BOIS, A.MIEL)
	for x in [-2.2, 0.0, 2.2]:
		for z in [-1.7, 2.2]:
			a.tuyau([Vector3(x, -0.9, z), Vector3(x, 0.3, z)], 0.13, A.BOIS, A.NOYER)
	for x in [-1.35, 1.35]:                                       # les berceaux
		a.tour([Vector2(1.40, -0.13), Vector2(1.62, -0.13), Vector2(1.62, 0.13), Vector2(1.40, 0.13)], Vector3(x, y, -0.45), A.BOIS, A.NOYER, 0.0, 24, Vector3(0, 0, 90), 90, 270)
	var corps := [Vector2(0, -2.3), Vector2(0.85, -2.26), Vector2(1.22, -2.12), Vector2(1.40, -1.86), Vector2(1.42, -1.6), Vector2(1.42, 1.6), Vector2(1.40, 1.86), Vector2(1.22, 2.12), Vector2(0.85, 2.26), Vector2(0, 2.3)]
	a.tour(corps, Vector3(0, y, -0.45), A.COQUE, A.BLANC, 3.0, 28, Vector3(0, 0, 90))
	for x in [-1.62, 1.62]:
		a.tour([Vector2(1.40, -0.09), Vector2(1.47, -0.07), Vector2(1.47, 0.07), Vector2(1.40, 0.09)], Vector3(x, y, -0.45), A.COQUE, A.ORANGE, 3.0, 28, Vector3(0, 0, 90))
	a.hublot(Vector3(2.24, y + 0.05, -0.45), 0.62, Vector3(0, 90, 0))
	a.porte(Vector3(-0.55, 0.46, 1.02))
	a.hublot(Vector3(0.95, y + 0.1, 0.93), 0.34)
	a.hublot(Vector3(-1.0, y + 0.1, -1.83), 0.34, Vector3(0, 180, 0))
	a.hublot(Vector3(0.6, y + 0.1, -1.83), 0.34, Vector3(0, 180, 0))
	var toile := []                                                 # l'auvent, un peu creusé
	for i in 5:
		var ligne := []
		for j in 7:
			var u := j / 6.0
			var v := i / 4.0
			ligne.append(Vector3(lerpf(-2.0, 1.9, u), lerpf(3.20, 2.45, v) - sin(u * PI) * 0.16 * v - sin(v * PI) * 0.10, lerpf(0.35, 2.5, v)))
		toile.append(ligne)
	a.nappe(toile, A.TOILE, Color(0.96, 0.62, 0.30))
	for x in [-2.0, 1.9]:
		a.tuyau([Vector3(x, 0.4, 2.46), Vector3(x, 2.5, 2.5)], 0.055, A.BOIS, A.NOYER)
	a.solaire(Vector3(0.2, y + 1.62, -0.75), 2.0, 1.0, Vector3(-24, 0, 0), 0.4)
	_antenne(Vector3(-1.5, y + 1.3, -0.5), 1.2)
	a.jardiniere(Vector3(1.5, 0.46, 2.1), 1.3, 0.0, 2)
	a.caisse(Vector3(1.9, 0.46, 0.95), 0.55, 12)
	_marches(2.6, 0.5, 1.4)

## Hameau : une capsule de descente debout, prolongée par une rotonde en bois au toit planté.
func _cabane_b() -> void:
	var g := a.base
	a.base = Transform3D(Basis.IDENTITY, Vector3(-0.75, 0, 0))
	_socle(1.98)
	a.tour([Vector2(1.70, 0.18), Vector2(1.92, 0.30), Vector2(1.98, 0.48), Vector2(1.92, 0.60)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 28)
	a.tour([Vector2(1.90, 0.58), Vector2(1.86, 0.78), Vector2(1.12, 2.92), Vector2(0.98, 3.12), Vector2(0.72, 3.22)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 28)
	a.tour([Vector2(1.76, 1.12), Vector2(1.80, 1.12), Vector2(1.72, 1.36), Vector2(1.67, 1.36)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 28)
	a.tour([Vector2(0.76, 3.20), Vector2(0.78, 3.34), Vector2(0.70, 3.40)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 24)
	a.boule(Vector3(0.68, 0.42, 0.68), Vector3(0, 3.36, 0), A.UNIE, A.VITRE, 1.0, 18)
	a.porte(Vector3(0, 0.2, 1.72))
	for t in [-62.0, 180.0, 118.0]:
		a.hublot(Vector3(sin(deg_to_rad(t)) * 1.41, 2.05, cos(deg_to_rad(t)) * 1.41), 0.30, Vector3(-19, t, 0))
	_antenne(Vector3(-0.8, 2.9, -0.4), 1.3)
	_marches(1.95, 0.35)
	a.base = Transform3D(Basis.IDENTITY, Vector3(1.55, 0, -0.25))
	_socle(1.32)
	a.tour([Vector2(1.24, 0.15), Vector2(1.24, 2.0)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 24)
	_baie(1.24, 0.95, 1.65, 40, 74)
	_baie(1.24, 0.95, 1.65, -50, 50)
	_toit_plante(1.52, 2.05, 0.62, 70)
	a.base = g
	a.jardiniere(Vector3(1.9, 0.02, 1.55), 1.3, -18, 5)
	a.caisse(Vector3(-2.55, 0, 1.3), 0.6, 25, A.TURQUOISE)

## Hameau : une hutte ronde en planches, coiffée d'un morceau de coque.
func _cabane_c() -> void:
	_socle(2.12)
	a.tour([Vector2(1.95, 0.15), Vector2(1.95, 2.15)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 28)
	_baie(1.95, 1.0, 1.8, 24, 40)
	_baie(1.95, 1.0, 1.8, 156, 40)
	_baie(1.95, 1.0, 1.8, 270, 64)
	a.porte(Vector3(0, 0.2, 1.88), 0.0, true)
	for k in 8:                                                     # les jambes de force
		var u := (k + 0.5) * TAU / 8.0
		a.tuyau([Vector3(cos(u) * 2.0, 1.55, sin(u) * 2.0), Vector3(cos(u) * 2.42, 2.12, sin(u) * 2.42)], 0.05, A.BOIS, A.NOYER, 0.0, 6)
	var g := a.base
	a.base = Transform3D(Basis.from_euler(Vector3(0.05, 0, -0.07)), Vector3(0, 0.02, 0))
	a.tour([Vector2(1.9, 2.02), Vector2(2.52, 2.06), Vector2(2.60, 2.16), Vector2(2.52, 2.30), Vector2(2.18, 2.72), Vector2(1.55, 3.12), Vector2(0.70, 3.34)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 30)
	a.tour([Vector2(2.46, 2.36), Vector2(2.50, 2.38), Vector2(2.36, 2.56), Vector2(2.31, 2.55)], Vector3.ZERO, A.COQUE, A.TURQUOISE, 3.0, 30)
	a.tour([Vector2(0.74, 3.30), Vector2(0.74, 3.44), Vector2(0.62, 3.46)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 22)
	a.boule(Vector3(0.64, 0.30, 0.64), Vector3(0, 3.42, 0), A.UNIE, A.VITRE, 1.0, 16)
	a.base = g
	a.tuyau([Vector3(1.35, 2.7, -0.9), Vector3(1.35, 3.75, -0.9)], 0.11, A.METAL, A.SOMBRE, 3.0, 10)
	a.tour([Vector2(0.24, 0), Vector2(0.03, 0.18)], Vector3(1.35, 3.8, -0.9), A.METAL, A.SOMBRE, 3.0, 12)
	a.solaire(Vector3(-1.1, 3.12, 0.5), 1.1, 0.9, Vector3(24, -20, 20))
	_marches(2.2, 0.35)
	a.jardiniere(Vector3(-1.55, 0.02, 1.9), 1.1, -38, 1)
	a.jardiniere(Vector3(1.55, 0.02, 1.9), 1.1, 38, 7)

## Village et bourg : la maison à étage. Pierre, bois, coque et toit planté, un balcon et une petite serre.
func _maison() -> void:
	_socle(2.35)
	a.tour([Vector2(2.2, 0.15), Vector2(2.2, 0.75), Vector2(2.12, 0.80)], Vector3.ZERO, A.PIERRE, Color(0.95, 0.93, 0.95), 0.0, 30)
	a.tour([Vector2(2.08, 0.75), Vector2(2.08, 2.45)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 30)
	_baie(2.08, 1.05, 2.05, 33, 44)
	_baie(2.08, 1.05, 2.05, 147, 44)
	_baie(2.08, 1.05, 2.05, 250, 40)
	a.porte(Vector3(0, 0.2, 2.02), 0.0, false, 2.05)
	# Le balcon : un disque de planches, porté par des jambes de force.
	a.tour([Vector2(1.9, 2.42), Vector2(2.72, 2.42), Vector2(2.76, 2.50), Vector2(2.72, 2.60), Vector2(1.7, 2.60)], Vector3.ZERO, A.BOIS, A.NOYER, 0.0, 30)
	for k in 9:
		var u := (k + 0.5) * TAU / 9.0
		a.tuyau([Vector3(cos(u) * 2.1, 1.95, sin(u) * 2.1), Vector3(cos(u) * 2.6, 2.44, sin(u) * 2.6)], 0.05, A.BOIS, A.NOYER, 0.0, 6)
	_garde_corps(2.66, 2.6, 5, 175)
	# L'étage : un anneau de coque et sa grande baie.
	a.tour([Vector2(1.92, 2.58), Vector2(1.92, 2.92)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 30)
	a.tour([Vector2(1.88, 2.90), Vector2(1.95, 3.1), Vector2(1.95, 4.15), Vector2(1.88, 4.36)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 30)
	_baie(1.95, 3.05, 4.0, 90, 112, A.SOMBRE, A.METAL)
	_baie(1.95, 3.25, 3.95, 222, 40, A.SOMBRE, A.METAL)
	_baie(1.95, 3.25, 3.95, 318, 40, A.SOMBRE, A.METAL)
	_toit_plante(2.42, 4.46, 0.95, 120)
	a.solaire(Vector3(-0.75, 5.42, -0.5), 1.5, 0.95, Vector3(28, -20, 8), 0.5)
	a.tuyau([Vector3(0.95, 4.9, -0.8), Vector3(0.95, 5.95, -0.8)], 0.12, A.METAL, A.SOMBRE, 3.0, 10)
	a.tour([Vector2(0.26, 0), Vector2(0.03, 0.2)], Vector3(0.95, 6.0, -0.8), A.METAL, A.SOMBRE, 3.0, 12)
	_serre(Vector3(2.55, 0, -0.35), 1.05)
	a.jardiniere(Vector3(-1.75, 2.6, 2.05), 1.1, -41, 3)
	a.jardiniere(Vector3(1.75, 0.02, 2.25), 1.2, 32, 6)
	_marches(2.4, 0.35)

func _serre(p: Vector3, r: float) -> void:
	a.tour([Vector2(r + 0.08, -0.9), Vector2(r + 0.08, 0.40), Vector2(r - 0.04, 0.46), Vector2(r - 0.1, 0.40), Vector2(0, 0.38)], p, A.PIERRE, Color(0.95, 0.93, 0.95), 0.0, 22)
	a.tour([Vector2(r - 0.1, 0.42), Vector2(0, 0.44)], p, A.TERRE, Color.WHITE, 0.0, 16)
	for k in 26:
		var u := k * 2.39996
		var d := sqrt((k + 0.5) / 26.0) * r * 0.8
		a.touffe(p + Vector3(cos(u) * d, 0.42, sin(u) * d), Vector3.UP, 0.75 - d * 0.35, k, [Color(0.95, 0.3, 0.2), Color(0.98, 0.75, 0.2)][k % 2] if k % 3 == 0 else Color.TRANSPARENT)
	var cage := []
	for k in 7:
		var u := k / 6.0 * PI / 2.0
		cage.append(Vector2(r * cos(u) if k < 6 else 0.0, 0.45 + r * 1.05 * sin(u)))
	a.tour(cage, p, A.UNIE, Color.WHITE, 0.0, 22, Vector3.ZERO, 0, 360, true)
	for k in 6:
		var u := k * TAU / 6.0
		var pts := []
		for q in cage:
			pts.append(p + Vector3(cos(u) * q.x, q.y, sin(u) * q.x))
		a.tuyau(pts, 0.028, A.COQUE, A.BLANC, 3.0, 5)

# --- Les bâtiments communs ----------------------------------------------------------------------------------

## La pompe : une citerne de coque sur trois pieds, qui coule dans un bassin de pierre.
func _pompe() -> void:
	a.tour([Vector2(1.5, -0.9), Vector2(1.45, 0.5), Vector2(1.36, 0.58), Vector2(1.2, 0.58), Vector2(1.16, 0.5), Vector2(1.14, 0.25)], Vector3(0, 0, 0.5), A.PIERRE, Color.WHITE, 0.0, 24)
	a.tour([Vector2(1.18, 0.44), Vector2(0, 0.45)], Vector3(0, 0, 0.5), A.UNIE, Color(0.20, 0.62, 0.78), 3.0, 24)
	for k in 3:
		var u := k * TAU / 3.0 + PI / 2.0
		var h := Vector3(cos(u) * 0.72, 2.35, sin(u) * 0.72 - 0.35)
		var b := Vector3(cos(u) * 1.7, -0.5, sin(u) * 1.7 - 0.35)
		if k == 0: b.z = 2.35
		a.tuyau([b, h], 0.10, A.BOIS, A.NOYER)
	a.tour([Vector2(0, 2.0), Vector2(0.6, 2.05), Vector2(0.95, 2.3), Vector2(1.02, 2.55), Vector2(1.02, 3.55), Vector2(0.95, 3.8), Vector2(0.55, 4.08), Vector2(0, 4.15)], Vector3(0, 0, -0.35), A.COQUE, A.BLANC, 3.0, 26)
	a.tour([Vector2(1.03, 2.62), Vector2(1.06, 2.64), Vector2(1.06, 2.94), Vector2(1.03, 2.96)], Vector3(0, 0, -0.35), A.COQUE, Color(0.25, 0.60, 0.85), 3.0, 26)
	a.hublot(Vector3(0, 3.25, 0.66), 0.22, Vector3.ZERO, A.SOMBRE)
	a.tuyau([Vector3(0, 2.1, -0.2), Vector3(0, 1.75, -0.1), Vector3(0, 1.55, 0.15), Vector3(0, 1.45, 0.45), Vector3(0, 1.25, 0.55)], 0.09, A.METAL, A.ORANGE, 3.0, 10)
	a.tuyau([Vector3(0, 1.28, 0.55), Vector3(0, 0.45, 0.57)], 0.05, A.UNIE, Color(0.70, 0.90, 1.0), 3.0, 8)
	a.solaire(Vector3(0, 4.45, -0.35), 1.3, 0.8, Vector3(26, 0, 0), 0.4)
	a.tour([Vector2(0.17, 0), Vector2(0.21, 0.36), Vector2(0.19, 0.36), Vector2(0.16, 0.06)], Vector3(1.6, 0.0, 1.4), A.METAL, A.TURQUOISE, 3.0, 14)
	a.jardiniere(Vector3(-1.75, 0.0, 1.1), 1.1, -62, 4)

## L'éolienne et son atelier rond, à moitié sous l'herbe. Les pales (à part) tournent en (0, 7.6, 1.15).
func _eolienne() -> void:
	_socle(2.45)
	a.tour([Vector2(2.3, 0.15), Vector2(2.3, 1.95)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 28)
	_baie(2.3, 0.95, 1.7, 30, 44)
	_baie(2.3, 0.95, 1.7, 150, 44)
	_baie(2.3, 0.95, 1.7, 270, 50)
	a.porte(Vector3(0, 0.2, 2.22))
	_toit_plante(2.62, 2.05, 0.62, 100)
	a.tour([Vector2(0.72, 2.2), Vector2(0.62, 3.2), Vector2(0.40, 7.0), Vector2(0.36, 7.4)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 20)
	a.tour([Vector2(0.86, 2.4), Vector2(0.88, 2.74), Vector2(0.70, 2.80)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 20)
	a.rond(Vector3(0.78, 0.74, 1.9), 0.3, Vector3(0, 7.6, 0.0), A.COQUE, A.BLANC, 3.0)
	a.tour([Vector2(0.30, 0.0), Vector2(0.30, 0.16)], Vector3(0, 7.6, 0.90), A.METAL, A.SOMBRE, 3.0, 16, Vector3(90, 0, 0))
	a.boule(Vector3.ONE * 0.08, Vector3(0, 8.05, -0.6), A.UNIE, Color(1.0, 0.35, 0.2), 2.0, 8)
	_marches(2.5, 0.35)
	a.caisse(Vector3(1.8, 0, 2.3), 0.6, 30)
	a.caisse(Vector3(2.35, 0, 1.75), 0.5, 8, A.TURQUOISE)
	a.jardiniere(Vector3(-1.8, 0, 2.2), 1.2, -40, 2)

func _pales() -> void:
	a.boule(Vector3(0.30, 0.30, 0.42), Vector3(0, 0, 0.02), A.COQUE, A.ORANGE, 3.0, 16)
	for k in 3:
		a.base = Transform3D(Basis(Vector3.BACK, k * TAU / 3.0), Vector3.ZERO)
		var lignes := []
		var m := 9
		for i in m:
			var u := i / float(m - 1)
			var l := lerpf(0.20, 0.52, smoothstep(0.0, 0.22, u)) * lerpf(1.0, 0.32, smoothstep(0.22, 1.0, u))
			var tord := lerpf(0.7, 0.12, u)
			var o := Vector3(0, 0.2 + u * 3.2, 0.02 + u * u * 0.12)
			lignes.append([o + Vector3(-cos(tord), 0, -sin(tord)) * l * 0.35, o + Vector3(0, 0, 0.05 * (1.0 - u)), o + Vector3(cos(tord), 0, sin(tord)) * l * 0.65])
		a.nappe(lignes.slice(0, 8), A.UNIE, Color(0.96, 0.95, 0.92), 3.0)
		a.nappe(lignes.slice(7), A.UNIE, A.ORANGE, 3.0)
	a.base = Transform3D.IDENTITY

## L'école : un grand demi-dôme vitré, un observatoire, des bancs et des fanions.
func _ecole() -> void:
	var r := 2.9
	_socle(r + 0.12)
	a.tour([Vector2(r, 0.15), Vector2(r, 0.85), Vector2(r - 0.06, 0.92)], Vector3.ZERO, A.BOIS, A.MIEL, 0.0, 32)
	var dome := []
	for k in 8:
		var u := k / 7.0 * PI / 2.0
		dome.append(Vector2((r - 0.06) * cos(u) if k < 7 else 0.0, 0.9 + 2.5 * sin(u)))
	a.tour(dome, Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 32, Vector3.ZERO, 150, 390)
	a.tour(dome, Vector3.ZERO, A.UNIE, A.VITRE, 1.0, 32, Vector3.ZERO, 30, 150)
	for k in 7:                                                      # les nervures de la verrière
		var u := deg_to_rad(30 + k * 20)
		var pts := []
		for q in dome:
			pts.append(Vector3(cos(u) * (q.x + 0.02), q.y, sin(u) * (q.x + 0.02)))
		a.tuyau(pts, 0.06 if k in [0, 6] else 0.035, A.COQUE, A.ORANGE if k in [0, 6] else A.BLANC, 3.0, 6)
	for h in [0.36, 0.68]:
		var pts := []
		for k in 13:
			var u := deg_to_rad(30 + k * 10)
			var rr: float = (r - 0.04) * cos(h * PI / 2.0 * 0.95)
			pts.append(Vector3(cos(u) * rr, 0.9 + 2.5 * sin(h * PI / 2.0 * 0.95) + 0.02, sin(u) * rr))
		a.tuyau(pts, 0.03, A.COQUE, A.BLANC, 3.0, 5)
	a.porte(Vector3(0, 0.2, r - 0.08), 0.0, false, 1.9)
	var gazon := [Vector2(r + 0.18, 0.30), Vector2(r + 0.02, 0.95), Vector2(r * 0.86, 1.9), Vector2(r * 0.60, 2.72)]
	a.tour(gazon, Vector3.ZERO, A.HERBE, Color.WHITE, 0.0, 32, Vector3.ZERO, 195, 345)
	a.gazon(gazon, Vector3.ZERO, 110, 0.34, 196, 344)
	a.tour([Vector2(0.62, 3.2), Vector2(0.62, 3.62), Vector2(0.7, 3.66)], Vector3(0, 0, -0.3), A.COQUE, A.ORANGE, 3.0, 20)       # l'observatoire
	a.boule(Vector3(0.64, 0.6, 0.64), Vector3(0, 3.66, -0.3), A.COQUE, A.BLANC, 3.0, 20)
	a.tuyau([Vector3(0, 3.8, -0.3), Vector3(0.45, 4.45, 0.35)], 0.13, A.METAL, A.SOMBRE, 3.0, 12)
	a.boule(Vector3.ONE * 0.11, Vector3(0.45, 4.45, 0.35), A.UNIE, A.VITRE, 1.0, 10)
	_marches(r + 0.1, 0.35)
	for x in [-1.9, 1.9]:                                            # les bancs, les fanions
		a.rond(Vector3(1.3, 0.1, 0.36), 0.04, Vector3(x, 0.44, 3.35), A.BOIS, A.MIEL, 0.0, Vector3(0, x * 13, 0))
		a.rond(Vector3(1.0, 0.42, 0.14), 0.05, Vector3(x, 0.2, 3.35), A.COQUE, A.TURQUOISE, 3.0, Vector3(0, x * 13, 0))
		a.tuyau([Vector3(x * 1.45, 0, 2.7), Vector3(x * 1.45, 2.5, 2.7)], 0.04, A.BOIS, A.NOYER, 0.0, 6)
	_guirlande(Vector3(-2.75, 2.45, 2.7), Vector3(-0.7, 2.6, 2.75), 6)
	_guirlande(Vector3(2.75, 2.45, 2.7), Vector3(0.7, 2.6, 2.75), 6)

func _guirlande(p: Vector3, q: Vector3, n: int) -> void:
	var pts := []
	for k in n + 1:
		var u := float(k) / n
		pts.append(p.lerp(q, u) - Vector3(0, sin(u * PI) * 0.35, 0))
	a.tuyau(pts, 0.015, A.UNIE, A.SOMBRE, 0.0, 4)
	for k in n:
		var o: Vector3 = (pts[k] + pts[k + 1]) / 2.0
		a.feuille(o, Vector3(0.05, -1, 0.05), 0.30, 0.22, [Color(0.95, 0.45, 0.15), Color(0.98, 0.80, 0.25), Color(0.25, 0.65, 0.62), Color(0.95, 0.93, 0.88)][k % 4], 0.0)

## Le marché : des étals ronds sous une grande voile de parachute, tendue par trois mâts.
func _marche() -> void:
	a.tour([Vector2(3.5, -0.5), Vector2(3.45, 0.06), Vector2(3.3, 0.1), Vector2(0, 0.1)], Vector3.ZERO, A.PIERRE, Color(0.95, 0.93, 0.95), 0.0, 28)
	a.tuyau([Vector3(0, 0, 0), Vector3(0, 4.3, 0)], 0.12, A.BOIS, A.NOYER, 0.0, 10)
	a.boule(Vector3.ONE * 0.16, Vector3(0, 4.35, 0), A.COQUE, A.ORANGE, 3.0, 12)
	var n := 6
	for s in n:                                                       # la voile : six quartiers, alternés
		var lignes := []
		for i in 7:
			var u := i / 6.0
			var ligne := []
			for j in 7:
				var v := j / 6.0
				var g := (s + v) * TAU / n + PI / 6.0
				var creux := sin(v * PI)
				var rr := lerpf(0.16, 3.35, u) * (1.0 - creux * 0.13 * u)
				ligne.append(Vector3(cos(g) * rr, lerpf(4.15, 2.35, pow(u, 0.72)) + creux * 0.16 * u, sin(g) * rr))
			lignes.append(ligne)
		a.nappe(lignes, A.TOILE, Color(0.96, 0.50, 0.20) if s % 2 == 0 else Color(0.97, 0.94, 0.86))
		var g := s * TAU / n + PI / 6.0
		var o := Vector3(cos(g), 0, sin(g))
		a.tuyau([o * 3.55, o * 3.35 + Vector3(0, 2.4, 0)], 0.055, A.BOIS, A.NOYER, 0.0, 6)
		a.boule(Vector3(0.12, 0.15, 0.12), o * 3.2 + Vector3(0, 2.15, 0), A.UNIE, A.LAMPE, 1.0, 10)
	var recoltes := [Color(0.95, 0.45, 0.12), Color(0.45, 0.66, 0.18), Color(0.86, 0.18, 0.14), Color(0.98, 0.78, 0.25)]
	for k in 3:
		var g := k * 120.0 + 30.0
		var u := deg_to_rad(g)
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.UP, -u + PI / 2.0), Vector3(cos(u), 0, sin(u)) * 1.95)
		a.rond(Vector3(1.9, 0.72, 0.85), 0.16, Vector3(0, 0.46, 0), A.COQUE, [A.BLANC, A.TURQUOISE, A.BLANC][k], 3.0)
		a.rond(Vector3(2.05, 0.09, 1.0), 0.04, Vector3(0, 0.86, 0), A.BOIS, A.MIEL)
		for x in 3:
			a.rond(Vector3(0.56, 0.2, 0.66), 0.04, Vector3(-0.62 + x * 0.62, 0.98, 0), A.BOIS, A.NOYER)
			for f in 9:
				a.boule(Vector3.ONE * 0.10, Vector3(-0.62 + x * 0.62 + (f % 3 - 1) * 0.16, 1.10 + 0.03 * sin(f * 2.0), (f / 3 - 1) * 0.18), A.UNIE, recoltes[(x + k) % 4], 0.0, 8)
		a.base = gb
	a.caisse(Vector3(2.7, 0.1, -1.4), 0.6, 20)
	a.caisse(Vector3(-2.8, 0.1, -1.0), 0.5, 40, A.TURQUOISE)

# --- Le campement ------------------------------------------------------------------------------------------

## La capsule des colons, en quatre morceaux que `scripts/vaisseau.gd` assemble et anime : la coque et sa bulle de verre,
## un pétale (charnière en 0,0,0, ouvert vers +z), un pied (articulation en 0,0,0), et le campement que l'on déplie.
func _colonie_coque() -> void:
	a.tour([Vector2(0.9, -0.15), Vector2(1.7, 0.1), Vector2(2.05, 0.42), Vector2(2.12, 0.62)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 30)
	a.tour([Vector2(2.12, 0.6), Vector2(2.12, 0.82), Vector2(2.04, 0.90)], Vector3.ZERO, A.COQUE, A.ORANGE, 3.0, 30)
	a.tour([Vector2(2.04, 0.88), Vector2(1.86, 1.7), Vector2(1.58, 2.35), Vector2(1.46, 2.5)], Vector3.ZERO, A.COQUE, A.BLANC, 3.0, 30)
	a.tour([Vector2(1.5, 2.46), Vector2(1.56, 2.54), Vector2(1.52, 2.68), Vector2(1.40, 2.70)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 30)
	for k in 3:
		var gb := a.base
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(k * 120.0)), Vector3.ZERO)
		if k == 0:
			a.porte(Vector3(0, 0.55, 1.72), 0.0, false, 1.75)
		else:
			a.hublot(Vector3(0, 1.62, 1.86), 0.42, Vector3(-16, 0, 0))
		a.base = Transform3D(Basis(Vector3.UP, deg_to_rad(k * 120.0 + 60.0)), Vector3.ZERO)
		# Un moteur entre deux pétales : nacelle, tuyère, aileron.
		a.tour([Vector2(0.0, 0.62), Vector2(0.26, 0.60), Vector2(0.36, 0.74), Vector2(0.38, 1.30), Vector2(0.30, 1.86), Vector2(0.12, 2.16), Vector2(0.0, 2.20)], Vector3(0, 0, 2.02), A.COQUE, A.TURQUOISE if k else A.ORANGE, 3.0, 20)
		a.tour([Vector2(0.385, 1.02), Vector2(0.40, 1.06), Vector2(0.40, 1.16), Vector2(0.385, 1.20)], Vector3(0, 0, 2.02), A.COQUE, A.BLANC, 3.0, 20)
		a.tour([Vector2(0.30, 0.34), Vector2(0.22, 0.52), Vector2(0.20, 0.66)], Vector3(0, 0, 2.02), A.METAL, A.SOMBRE, 3.0, 18)
		a.rond(Vector3(0.08, 0.95, 0.62), 0.035, Vector3(0, 1.75, 2.42), A.COQUE, A.BLANC, 3.0, Vector3(-18, 0, 0))
		a.rond(Vector3(0.09, 0.95, 0.10), 0.03, Vector3(0, 1.67, 2.72), A.COQUE, A.ORANGE, 3.0, Vector3(-18, 0, 0))
		a.base = gb
	for k in 12:                                                       # des rivets et des feux de position
		var u := k * TAU / 12.0 + 0.13
		a.boule(Vector3.ONE * 0.05, Vector3(cos(u) * 2.13, 0.72, sin(u) * 2.13), A.UNIE, A.LAMPE if k % 3 == 0 else A.SOMBRE, 1.0 if k % 3 == 0 else 3.0, 8)
	a.tour([Vector2(0.62, -0.42), Vector2(0.40, -0.12), Vector2(0.34, 0.0)], Vector3.ZERO, A.METAL, A.SOMBRE, 3.0, 22)      # la grande tuyère
	var bulle := []
	for k in 7:
		var u := k / 6.0 * PI / 2.0
		bulle.append(Vector2(1.42 * cos(u) if k < 6 else 0.0, 2.66 + 1.15 * sin(u)))
	a.tour(bulle, Vector3.ZERO, A.UNIE, Color.WHITE, 0.0, 26, Vector3.ZERO, 0, 360, true)
	a.tour([Vector2(1.38, 2.62), Vector2(0, 2.64)], Vector3.ZERO, A.TERRE, Color.WHITE, 0.0, 20)
	for k in 22:
		var u := k * 2.39996
		var d := sqrt((k + 0.5) / 22.0) * 1.15
		a.touffe(Vector3(cos(u) * d, 2.63, sin(u) * d), Vector3.UP, 0.85 - d * 0.35, k, Color(0.98, 0.78, 0.3) if k % 4 == 0 else Color.TRANSPARENT)
	for k in 6:
		var u := k * TAU / 6.0
		var pts := []
		for q in bulle:
			pts.append(Vector3(cos(u) * q.x, q.y, sin(u) * q.x))
		a.tuyau(pts, 0.035, A.COQUE, A.BLANC, 3.0, 5)

func _colonie_petale() -> void:
	var dessus := []
	var dessous := []
	for i in 7:
		var u := i / 6.0
		var l := lerpf(1.05, 0.62, u * u)
		var fil := []
		var fond := []
		for j in 5:
			var v := j / 4.0 * 2.0 - 1.0
			fil.append(Vector3(v * l, lerpf(0.0, -0.64, u) + v * v * 0.13, u * 1.85))
			fond.append(Vector3(v * l, lerpf(0.0, -0.64, u) + v * v * 0.13 - 0.09, u * 1.85))
		dessus.append(fil)
		dessous.append(fond)
	a.nappe(dessus, A.METAL, Color(0.72, 0.75, 0.80), 3.0)
	a.nappe(dessous, A.COQUE, A.BLANC, 3.0)
	var bord := []
	for i in 7: bord.append(dessus[i][0] - Vector3(0, 0.04, 0))
	for j in range(1, 4): bord.append(dessus[6][j] - Vector3(0, 0.04, 0))
	for i in range(6, -1, -1): bord.append(dessus[i][4] - Vector3(0, 0.04, 0))
	a.tuyau(bord, 0.065, A.COQUE, A.ORANGE, 3.0, 8)
	for i in range(1, 6):                                              # des barres pour ne pas glisser
		var m: Vector3 = dessus[i][2]
		a.rond(Vector3(0.95 - i * 0.08, 0.04, 0.06), 0.015, m + Vector3(0, 0.03, 0), A.METAL, A.SOMBRE, 3.0, Vector3(19, 0, 0))
	a.tuyau([Vector3(-0.9, 0, 0), Vector3(0.9, 0, 0)], 0.10, A.METAL, A.SOMBRE, 3.0, 10)

func _colonie_pied() -> void:
	a.tuyau([Vector3(0, 0, 0), Vector3(0, -0.72, 0.80)], 0.10, A.METAL, A.SOMBRE, 3.0, 10)
	a.tuyau([Vector3(0, -0.36, 0.40), Vector3(0, -0.74, 0.82)], 0.135, A.COQUE, A.BLANC, 3.0, 10)
	for s in [-1.0, 1.0]:
		a.tuyau([Vector3(s * 0.34, -0.05, 0), Vector3(s * 0.06, -0.66, 0.72)], 0.045, A.METAL, A.SOMBRE, 3.0, 6)
	a.tour([Vector2(0.44, -0.06), Vector2(0.44, 0.03), Vector2(0.30, 0.10), Vector2(0.10, 0.18), Vector2(0, 0.18)], Vector3(0, -0.84, 0.86), A.METAL, A.ORANGE, 3.0, 18)

func _colonie_camp() -> void:
	for s in [-1.0, 1.0]:                                             # deux toiles tendues depuis la coque
		var lignes := []
		for i in 6:
			var ligne := []
			for j in 6:
				var u := i / 5.0
				var v := j / 5.0 - 0.5
				ligne.append(Vector3(s * lerpf(1.55, 4.1, u), lerpf(2.35, 1.75, u) - sin(u * PI) * 0.30 - (0.25 - v * v) * 0.5 * u, -0.9 * s + v * lerpf(1.5, 2.9, u)))
			lignes.append(ligne)
		a.nappe(lignes, A.TOILE, Color(0.96, 0.58, 0.26) if s > 0 else Color(0.32, 0.66, 0.64))
		for v in [0, 5]:
			var h: Vector3 = lignes[5][v]
			a.tuyau([Vector3(h.x + s * 0.12, -0.3, h.z), h], 0.05, A.BOIS, A.NOYER, 0.0, 6)
		a.caisse(Vector3(s * 3.1, 0, -0.9 * s + 0.5), 0.62, 15)
		a.caisse(Vector3(s * 3.7, 0, -0.9 * s - 0.3), 0.5, 50, A.TURQUOISE)
		a.rond(Vector3(1.5, 0.16, 0.6), 0.08, Vector3(s * 3.0, 0.24, -0.9 * s - 0.75), A.TOILE, A.TURQUOISE if s > 0 else A.ORANGE)
	a.lampadaire(Vector3(1.6, 0, 3.4), 1.9)
	a.lampadaire(Vector3(-1.6, 0, 3.4), 1.9)
