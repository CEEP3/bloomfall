## Tout ce qui embellit l'image sans changer le jeu : images calculées au lancement, ciel qui éclaire, ombres douces, miroir du sol,
## rais de lumière, pétales et lucioles, flou de mouvement, étalonnage. Chaque effet suit la qualité choisie (0 à 2).
class_name Rendu
extends Node

const RAIS := 18
const SOL := 1 << 17                     # la couche du sol et de l'herbe : le miroir ne les dessine pas

static var _pentes := {}                 # nom d'image -> sa carte de pentes
static var _cailloux: ImageTexture
static var _sol_leger: Shader

var jeu
var finesse := 1.0
var _hdr := ShaderMaterial.new()
var _etat := []                          # le dernier ciel envoyé : on ne le recalcule que s'il a vraiment changé
var _courbe: ImageTexture
var _humeur := Vector3(-1, 0, 0)
var _flou := ColorRect.new()
var _mat_flou := ShaderMaterial.new()
var _base := Basis()
var _oeil := Vector3.ZERO
var _miroir := SubViewport.new()
var _cam_miroir := Camera3D.new()
var _env_miroir := Environment.new()
var _force_miroir := 0.0
var _eau_proche := false
var _lac := -1                           # le lac tout près : c'est son eau qui sert de plan au miroir
var _tour := false
var essai_flou := false                  # captures : le flou, normalement coupé, est montré
var _temps := 1.0
var _rais := MultiMesh.new()
var _mat_rais := ShaderMaterial.new()
var _voir_rais := MultiMeshInstance3D.new()
var _mat_envol := ShaderMaterial.new()
var _envol := MultiMeshInstance3D.new()
var _mat_gerbe := ShaderMaterial.new()
var _gerbe := MultiMeshInstance3D.new()

# --- Les images calculées au lancement -----------------------------------------------------------------------

## La carte de pentes d'une image : ce qui est clair ressort, ce qui est sombre est creusé.
static func pente(im: Image, force := 5.0) -> Image:
	var g: Image = im.duplicate()
	if g.is_compressed():
		g.decompress()
	g.clear_mipmaps()
	if g.get_width() > 512:
		g.resize(512, 512, Image.INTERPOLATE_BILINEAR)
	g.convert(Image.FORMAT_L8)
	g.bump_map_to_normal_map(force)
	g.generate_mipmaps()
	return g

static func pente_de(nom: String, force := 5.0) -> ImageTexture:
	if not _pentes.has(nom):
		_pentes[nom] = ImageTexture.create_from_image(pente(load(Nature.IMAGES % nom).get_image(), force))
	return _pentes[nom]

## Des cailloux qui se répètent sans raccord : rouge et vert, la pente ; bleu, la hauteur ; opacité, un grain au hasard.
static func cailloux() -> ImageTexture:
	if _cailloux:
		return _cailloux
	var b := FastNoiseLite.new()
	b.noise_type = FastNoiseLite.TYPE_CELLULAR
	b.seed = 7
	b.frequency = 0.045
	b.fractal_type = FastNoiseLite.FRACTAL_NONE
	b.cellular_return_type = FastNoiseLite.RETURN_DISTANCE2_SUB
	b.cellular_jitter = 1.0
	b.domain_warp_enabled = true
	b.domain_warp_amplitude = 6.0
	b.domain_warp_frequency = 0.03
	var h := b.get_seamless_image(256, 256)
	h.convert(Image.FORMAT_L8)
	var hauteurs := h.get_data()
	for k in hauteurs.size():                # des cailloux bombés, pas des pointes
		var x := hauteurs[k] / 255.0
		hauteurs[k] = int(255.0 * (1.0 - (1.0 - x) * (1.0 - x)))
	h = Image.create_from_data(256, 256, false, Image.FORMAT_L8, hauteurs)
	var n: Image = h.duplicate()
	n.bump_map_to_normal_map(7.0)
	n.convert(Image.FORMAT_RGBA8)
	b.noise_type = FastNoiseLite.TYPE_SIMPLEX
	b.frequency = 0.03
	b.domain_warp_enabled = false
	b.fractal_type = FastNoiseLite.FRACTAL_FBM
	var g := b.get_seamless_image(256, 256)
	g.convert(Image.FORMAT_L8)
	var grain := g.get_data()
	var o := n.get_data()
	for k in hauteurs.size():
		o[k * 4] = 255 - o[k * 4]            # la pente descend : même sens que les images de relief du sol
		o[k * 4 + 1] = 255 - o[k * 4 + 1]
		o[k * 4 + 2] = hauteurs[k]
		o[k * 4 + 3] = grain[k]
	var im := Image.create_from_data(256, 256, false, Image.FORMAT_RGBA8, o)
	im.generate_mipmaps()
	_cailloux = ImageTexture.create_from_image(im)
	return _cailloux

# --- Mise en place ----------------------------------------------------------------------------------------------

func preparer(j) -> void:
	jeu = j
	var env: Environment = jeu.env
	_hdr.shader = preload("res://shaders/hdr.gdshader")
	_hdr.set_shader_parameter("grain", jeu.planete._grain)
	var ciel := Sky.new()
	ciel.sky_material = _hdr
	ciel.radiance_size = Sky.RADIANCE_SIZE_128
	ciel.process_mode = Sky.PROCESS_MODE_QUALITY
	env.sky = ciel
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	var im := Image.create(256, 1, false, Image.FORMAT_RGB8)
	_courbe = ImageTexture.create_from_image(im)
	env.adjustment_color_correction = _courbe
	_faire_flou()
	_faire_miroir()
	_faire_rais()
	_faire_envol()

func _faire_flou() -> void:
	var c := CanvasLayer.new()
	c.layer = -1                             # sous toute l'interface
	add_child(c)
	_mat_flou.shader = preload("res://shaders/flou.gdshader")
	_flou.material = _mat_flou
	_flou.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flou.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_flou.visible = false
	c.add_child(_flou)

func _faire_miroir() -> void:
	_miroir.size = Vector2i(480, 270)
	_miroir.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_miroir.positional_shadow_atlas_size = 0
	_miroir.gui_disable_input = true
	_miroir.mesh_lod_threshold = 6.0
	add_child(_miroir)
	_env_miroir.background_mode = Environment.BG_SKY      # le même ciel que celui qui éclaire
	_env_miroir.sky = jeu.env.sky
	_env_miroir.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_env_miroir.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	_cam_miroir.environment = _env_miroir
	_cam_miroir.cull_mask = 0xFFFFF & ~Interieur.COUCHE & ~SOL
	_miroir.add_child(_cam_miroir)
	# Seul le sol lit le miroir, et le miroir ne dessine pas le sol : un navigateur refuse une image qui se lit en se dessinant.
	var image := _miroir.get_texture()
	for m: ShaderMaterial in jeu.planete._sols + jeu.planete.lacs.eaux:
		m.set_shader_parameter("miroir", image)

func _faire_rais() -> void:
	var q := QuadMesh.new()
	q.size = Vector2.ONE
	_rais.transform_format = MultiMesh.TRANSFORM_3D
	_rais.use_custom_data = true
	_rais.mesh = q
	_rais.instance_count = RAIS
	_rais.visible_instance_count = 0
	_mat_rais.shader = preload("res://shaders/rayons.gdshader")
	_voir_rais.multimesh = _rais
	_voir_rais.material_override = _mat_rais
	_voir_rais.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_voir_rais.layers = SOL                  # pas dans le miroir
	_voir_rais.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(_voir_rais)

func _faire_envol() -> void:
	var alea := RandomNumberGenerator.new()
	alea.seed = 11
	for f in [[_envol, _mat_envol, "envol", 150, 2.0], [_gerbe, _mat_gerbe, "gerbe", 90, 0.042]]:
		var q := QuadMesh.new()
		q.size = Vector2.ONE * f[4]
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		if f[2] == "envol":
			mm.use_colors = true
		mm.mesh = q
		mm.instance_count = f[3]
		for i in mm.instance_count:
			mm.set_instance_transform(i, Transform3D.IDENTITY)
			mm.set_instance_custom_data(i, Color(alea.randf(), alea.randf(), alea.randf(), alea.randf()))
			if mm.use_colors:
				mm.set_instance_color(i, Color.WHITE)
		f[1].shader = load("res://shaders/%s.gdshader" % f[2])
		f[0].multimesh = mm
		f[0].material_override = f[1]
		f[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_envol.layers = SOL
	_envol.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	_gerbe.custom_aabb = jeu.jet.custom_aabb
	add_child(_envol)
	jeu.jet.add_child(_gerbe)

## La qualité a changé. 0 : rien de plus qu'avant ; 1 : matières, ciel, ombres douces, flou ; 2 : tout, avec le miroir.
func regler(q: int) -> void:
	finesse = 1.0 if q > 0 else 0.0
	RenderingServer.global_shader_parameter_set("finesse", finesse)
	var sol: Shader = preload("res://shaders/sol.gdshader")
	if q == 0:                               # le sol couvre presque tout l'écran : en « Légère », on lui retire aussi le calcul des reflets
		if _sol_leger == null:
			_sol_leger = Shader.new()
			_sol_leger.code = sol.code.replace("render_mode diffuse_lambert;", "render_mode diffuse_lambert, specular_disabled;")
		sol = _sol_leger
	for m: ShaderMaterial in jeu.planete._sols:
		if m.shader != sol:
			m.shader = sol
	jeu.env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY if q > 0 else Environment.AMBIENT_SOURCE_COLOR
	jeu.env.ambient_light_sky_contribution = 0.55
	jeu.env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY if q > 0 else Environment.REFLECTION_SOURCE_DISABLED
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_HARD, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][q])
	jeu.soleil.shadow_blur = [1.0, 1.4, 2.2][q]
	_temps = 1.0

# --- À chaque image ------------------------------------------------------------------------------------------------

## v : la vie (0 à 1) ; soir, crepuscule : l'heure ; lumiere : vers le soleil ; repere : le ciel (y = le haut).
func animer(dt: float, v: float, soir: float, crepuscule: float, lumiere: Vector3, repere: Basis) -> void:
	var q: int = jeu.qualite
	var dehors: bool = not jeu._dedans() and jeu.zoom < 95.0 and not jeu.espace and not jeu.visite.visible
	if q > 0:
		jeu.env.sky_rotation = repere.get_euler()
		_ciel(v, soir)
	_etalonner(v, soir, crepuscule)
	_temps += dt
	var vite := _temps >= 0.4
	if vite:
		_temps = 0.0
	_animer_miroir(dt, dehors and q == 2 and Reglages.v.reflets, vite)
	_animer_rais(dehors and q > 0, vite, v, soir, crepuscule, lumiere)
	_envol.visible = dehors and q > 0 and v > 0.25 and jeu.zoom < 60.0
	if _envol.visible:
		_mat_envol.set_shader_parameter("centre", Globe.point(jeu.ici) + jeu.ici * 4.0)
		_mat_envol.set_shader_parameter("haut", jeu.ici)
		_mat_envol.set_shader_parameter("vivant", v)
		_mat_envol.set_shader_parameter("nuit", soir)
	for k in ["rayon", "devant", "sol", "force", "penche"]:
		_mat_gerbe.set_shader_parameter(k, jeu.mat_jet.get_shader_parameter(k))
	_gerbe.visible = q > 0 and float(jeu.mat_jet.get_shader_parameter("force")) > 0.05
	_animer_flou(dt, dehors and q > 0 and Reglages.v.flou and (essai_flou or not jeu.demo))

## Dans une pièce : ni flou ni miroir.
func reposer() -> void:
	_flou.visible = false
	_force_miroir = 0.0
	_miroir.render_target_update_mode = SubViewport.UPDATE_DISABLED

func _ciel(v: float, soir: float) -> void:
	var e := [snappedf(v, 0.05), snappedf(soir, 0.05)]
	if e == _etat:
		return
	_etat = e
	for k in ["horizon", "zenith", "nuage"]:
		_hdr.set_shader_parameter(k, jeu.mat_ciel.get_shader_parameter(k))
	_hdr.set_shader_parameter("vivant", v)
	_hdr.set_shader_parameter("nuit", soir)
	_hdr.set_shader_parameter("sol", Color(0.40, 0.36, 0.34).lerp(Color(0.42, 0.50, 0.22), v).lerp(Color(0.10, 0.12, 0.16), soir))

## L'étalonnage : une courbe par couleur. Ombres bleutées et lumières dorées sur la planète vivante ; plus sourd dans la cendre.
func _etalonner(v: float, soir: float, crepuscule: float) -> void:
	var h := Vector3(v, soir, crepuscule).snappedf(0.04)
	if h == _humeur:
		return
	_humeur = h
	var ombres := Vector3(0.012, 0.004, 0.016).lerp(Vector3(-0.012, 0.004, 0.020), v).lerp(Vector3(-0.010, 0.0, 0.034), soir).lerp(Vector3(0.010, -0.006, 0.030), crepuscule * 0.6)
	var clairs := Vector3(0.006, 0.0, -0.006).lerp(Vector3(0.008, 0.004, -0.004), v).lerp(Vector3(0.0, 0.004, 0.014), soir).lerp(Vector3(0.034, 0.0, -0.026), crepuscule * 0.6)
	var o := PackedByteArray()
	o.resize(768)
	for k in 256:
		var x := k / 255.0
		var s := lerpf(x, x * x * (3.0 - 2.0 * x), 0.16)       # un peu plus de profondeur
		var bas := (1.0 - x) * (1.0 - x) * minf(1.0, x * 6.0)
		for c in 3:
			o[k * 3 + c] = int(clampf(s + ombres[c] * bas + clairs[c] * x * x, 0.0, 1.0) * 255.0 + 0.5)
	_courbe.update(Image.create_from_data(256, 1, false, Image.FORMAT_RGB8, o))
	jeu.env.adjustment_saturation = lerpf(1.02, 1.09, v)

func _animer_flou(dt: float, oui: bool) -> void:
	var c: Camera3D = jeu.camera
	var b := c.global_basis.orthonormalized()
	var o := c.global_position
	var tourne := b.get_rotation_quaternion().angle_to(_base.get_rotation_quaternion())
	# Rien ne bouge, ou la vue vient de sauter ailleurs : pas de flou, et donc aucun coût.
	_flou.visible = oui and tourne < 0.35 and o.distance_to(_oeil) < 6.0 and (tourne > 0.004 or o.distance_to(_oeil) > 0.12)
	if _flou.visible:
		var t := tan(deg_to_rad(c.fov * 0.5))
		var taille: Vector2 = jeu.get_viewport().get_visible_rect().size
		_mat_flou.set_shader_parameter("base", b)
		_mat_flou.set_shader_parameter("avant", _base)
		_mat_flou.set_shader_parameter("oeil", o)
		_mat_flou.set_shader_parameter("oeil_avant", _oeil)
		_mat_flou.set_shader_parameter("ouverture", Vector2(t * taille.x / taille.y, t))
		_mat_flou.set_shader_parameter("rayon", Globe.point(jeu.ici).length())
		_mat_flou.set_shader_parameter("force", 0.5 if essai_flou else clampf(0.5 / 60.0 / maxf(dt, 0.001), 0.15, 0.9))      # le même flou à 30 ou 144 images
		var p: Vector3 = Globe.point(jeu.ici) + jeu.ici * (0.9 + jeu.hauteur_vue)
		var e := c.unproject_position(p) / taille if not c.is_position_behind(p) else Vector2(-9, -9)
		_mat_flou.set_shader_parameter("perso", Vector3(e.x, e.y, 0.0 if jeu._en_premiere() else clampf(1.5 / maxf(p.distance_to(o), 1.0) / t, 0.05, 0.35)))
	_base = b
	_oeil = o

## Y a-t-il de quoi refléter ici ? Le miroir redessine le décor : on ne l'allume que devant une flaque ou de la glace.
func _chercher_eau() -> bool:
	_lac = Globe.lac_autour(jeu.ici)
	if _lac >= 0:
		return true
	if Globe.montagne(jeu.ici) > 0.5 and Globe.pente(jeu.ici) > 0.22:
		return false                     # à flanc de montagne, le plan du miroir ne suit plus le sol
	var eco: Economie = jeu.eco
	var a: Vector3 = jeu.avant
	var c: Vector3 = jeu.ici.cross(a)
	for r in [0.0, 4.0, 9.0, 16.0, 26.0]:
		for k in (1 if r == 0.0 else 6):
			var d := Globe.avancer(jeu.ici, a * cos(k * TAU / 6.0) + c * sin(k * TAU / 6.0), r) if r > 0.0 else jeu.ici as Vector3
			var i := Globe.case_de(d)
			if eco.terrain[Economie.bloc_de(i)] == Economie.GLACE or (eco.eau[i] > 0.4 and eco.vie[i] < 0.7):
				return true
	return false

func _animer_miroir(dt: float, oui: bool, vite: bool) -> void:
	if vite:
		_eau_proche = oui and _chercher_eau()
	_force_miroir = move_toward(_force_miroir, 1.0 if _eau_proche and oui else 0.0, 1.0 if jeu.demo else dt * 2.5)
	var actif := _force_miroir > 0.0
	# Une image sur deux : l'eau tremble assez pour que cela ne se voie pas, et le miroir coûte moitié moins.
	_tour = not _tour
	_miroir.render_target_update_mode = SubViewport.UPDATE_ONCE if actif and _tour else SubViewport.UPDATE_DISABLED
	for m: ShaderMaterial in jeu.planete._sols:
		m.set_shader_parameter("miroir_force", _force_miroir * 0.92)
	for m: ShaderMaterial in jeu.planete.lacs.eaux:
		m.set_shader_parameter("miroir_force", _force_miroir if _lac >= 0 else 0.0)
		m.set_shader_parameter("lac", _lac + 1.0)
	if not actif:
		return
	var taille: Vector2 = jeu.get_viewport().get_visible_rect().size
	var voulue := Vector2i(int(270.0 * taille.x / taille.y), 270)
	if _miroir.size != voulue:
		_miroir.size = voulue
	var c: Camera3D = jeu.camera
	var n: Vector3 = jeu.ici
	var p: Vector3 = Globe.point(n) if _lac < 0 else n * (Globe.RAYON + float(Globe.bassins.lacs[_lac].niveau))
	var b := c.global_basis
	var r := func(x: Vector3) -> Vector3: return x - n * 2.0 * x.dot(n)
	# Une image dans un miroir est retournée : on garde un repère droit et le sol la relit à l'envers.
	_cam_miroir.global_transform = Transform3D(Basis(-r.call(b.x), r.call(b.y), r.call(b.z)), p + r.call(c.global_position - p))
	_cam_miroir.fov = c.fov
	_cam_miroir.near = 0.3
	_cam_miroir.far = 70.0                   # au loin, le ciel suffit
	_env_miroir.sky_rotation = jeu.env.sky_rotation
	_env_miroir.ambient_light_color = jeu.env.ambient_light_color
	_env_miroir.ambient_light_energy = jeu.env.ambient_light_energy

## Les rais tombent près des grands arbres des environs. Forts au crépuscule, discrets le reste du jour.
func _animer_rais(oui: bool, vite: bool, v: float, soir: float, crepuscule: float, lumiere: Vector3) -> void:
	var force := lerpf(0.14, 0.28, crepuscule) * (1.0 - soir * 0.9) * smoothstep(0.1, 0.6, v)
	_voir_rais.visible = oui and force > 0.01 and jeu.zoom < 60.0
	if not _voir_rais.visible:
		return
	_mat_rais.set_shader_parameter("force", force)
	_mat_rais.set_shader_parameter("couleur", Color(1.0, 0.88, 0.62).lerp(Color(1.0, 0.62, 0.36), crepuscule))
	var axe := lumiere.normalized()
	var x := axe.cross(jeu.ici).normalized()
	var pose := Basis(x, axe, x.cross(axe))
	if vite:
		var n := 0
		for a in jeu.eco.plantes:
			if a.e < 2 or a.age < 60.0 or Globe.distance(a.d, jeu.ici) > 42.0:
				continue
			var h := fposmod(a.d.x * 9173.0 + a.d.z * 3571.0, 1.0)
			for k in 2:
				if n >= RAIS:
					break
				var cote := Globe.avancer(a.d, Globe.tangente(a.d).rotated(a.d, h * 6.0 + k * 2.6), 1.6 + 1.8 * fposmod(h * 7.0 + k * 0.4, 1.0))
				_rais.set_instance_transform(n, Transform3D(pose, Globe.point(cote) - axe * 0.4))
				_rais.set_instance_custom_data(n, Color(1.0 + 1.3 * fposmod(h * 13.0 + k * 0.5, 1.0), 10.0 + 5.0 * h, fposmod(h * 5.0 + k * 0.37, 1.0), 0.6 + 0.4 * fposmod(h * 3.0 + k * 0.6, 1.0)))
				n += 1
		_rais.visible_instance_count = n
	else:
		for n in _rais.visible_instance_count:
			_rais.set_instance_transform(n, Transform3D(pose, _rais.get_instance_transform(n).origin))
