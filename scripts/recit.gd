## Les scènes racontées : une suite de plans, avec leur caméra, leurs sous-titres, le fondu au noir et le générique.
## Un plan : {duree, camera: Callable(t, u) -> [oeil, but, haut, zoom du ciel (ou -1)], paroles: [[debut, fin, qui, texte]…],
## debut: Callable, pendant: Callable(t, u), attend: true (un clic passe au suivant), noir: [au début, à la fin], generique: texte}
class_name Recit
extends CanvasLayer

var actif := false
var voix: Voix
var _dite := ""                         # la phrase en train d'être dite
var zoom := -1.0                         # ce que voit le ciel, -1 = comme en jeu
var voile := 0.0                         # après une scène, le noir se lève sur le jeu
var part := 0.0                          # 0 = caméra du jeu, 1 = caméra du plan
var _plans: Array[Dictionary] = []
var _k := 0
var _t := 0.0
var _fin := Callable()
var _pose := Transform3D.IDENTITY
var _bandes: Array[ColorRect] = []
var _qui := Label.new()
var _texte := Label.new()
var _aide := Label.new()
var _noir := ColorRect.new()
var _defile := RichTextLabel.new()

## Les espaces du français : « », !, ? et : ne se retrouvent jamais seuls au début d'une ligne.
static func lier(t: String) -> String:
	for c in ["»", "!", "?", ":", ";"]:
		t = t.replace(" " + c, "\u00a0" + c)
	return t.replace("« ", "«\u00a0")

func _ready() -> void:
	layer = 5
	visible = false
	_noir.color = Color(0, 0, 0, 0)
	_noir.set_anchors_preset(Control.PRESET_FULL_RECT)
	_noir.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_noir)
	_defile.bbcode_enabled = true
	_defile.scroll_active = false
	_defile.fit_content = true
	_defile.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_defile.add_theme_font_size_override("normal_font_size", 20)
	_defile.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	_defile.add_theme_constant_override("outline_size", 6)
	add_child(_defile)
	for k in 2:
		var b := ColorRect.new()
		b.color = Color.BLACK
		b.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(b)
		_bandes.append(b)
	for l: Label in [_qui, _texte, _aide]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.add_theme_constant_override("outline_size", 8)
		l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		add_child(l)
	_texte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_aide.add_theme_font_size_override("font_size", 13)
	_aide.add_theme_color_override("font_color", Color(1, 1, 1, 0.5))

func jouer(plans: Array[Dictionary], fin := Callable()) -> void:
	voile = 0.0
	_plans = plans
	_fin = fin
	_k = -1
	actif = true
	visible = true
	_suivant()

func _suivant() -> void:
	_k += 1
	_t = 0.0
	_dite = ""
	if voix:
		voix.taire()
	if _k >= _plans.size():
		_terminer()
		return
	if _plans[_k].has("debut"):
		_plans[_k].debut.call()

func _terminer() -> void:
	actif = false
	zoom = -1.0
	var f := _fin
	_fin = Callable()
	if f.is_valid():
		f.call()
	visible = actif or part > 0.01 or voile > 0.0

## Un clic, E ou Espace : la suite, si ce plan attend le joueur.
func suivant() -> void:
	if actif and _t > 0.4 and _plans[_k].get("attend", false):
		_suivant()

## La scène s'arrête là, sans rien appeler.
func finir() -> void:
	actif = false
	if voix:
		voix.taire()
	part = 0.0
	zoom = -1.0
	_fin = Callable()

## Échap : toute la scène d'un coup.
func passer() -> void:
	if actif and not _plans[_k].get("bloque", false):
		part = 0.0
		if voix:
			voix.taire()
		_terminer()

func animer(dt: float) -> void:
	if not actif:
		part = maxf(0.0, part - dt / 1.1)
		voile = maxf(0.0, voile - dt / 1.4)
		visible = part > 0.01 or voile > 0.0
		_mettre_en_page("", "", "")
		return
	_t += dt
	part = minf(1.0, part + dt / 1.3)
	var p := _plans[_k]
	var u := clampf(_t / p.duree, 0.0, 1.0)
	if p.has("pendant"):
		p.pendant.call(_t, u)
	if p.has("camera"):
		var v: Array = p.camera.call(_t, u)
		_pose = Transform3D(Basis.IDENTITY, v[0]).looking_at(v[1], v[2])
		zoom = v[3]
	var qui := ""
	var texte := ""
	var force := 1.0
	for l in p.get("paroles", []):
		if _t >= l[0] and _t < l[1]:
			qui = l[2]
			texte = l[3]
			force = clampf(minf(_t - l[0], l[1] - _t) * 2.2, 0.0, 1.0)
	if texte != "" and texte != _dite and voix:
		_dite = texte
		voix.dire(texte)
	for l: Label in [_qui, _texte]:
		l.modulate.a = force
	var n: Array = p.get("noir", [0.0, 0.0])
	_noir.color.a = maxf(clampf(1.0 - _t / maxf(0.01, n[0]), 0.0, 1.0) if n[0] > 0.0 else 0.0, clampf(1.0 - (p.duree - _t) / maxf(0.01, n[1]), 0.0, 1.0) if n[1] > 0.0 else 0.0)
	_mettre_en_page(qui, texte, "Clic : la suite  ·  Échap : passer" if p.get("attend", false) else ("Échap : passer" if _t < 5.0 and _k == 0 else ""))
	_defile.visible = p.has("generique")
	if _defile.visible:
		var e := get_viewport().get_visible_rect().size
		if _defile.text != p.generique:
			_defile.text = p.generique
		_defile.size.x = minf(520.0, e.x * 0.46)
		_defile.position = Vector2(e.x * 0.06, lerpf(e.y * 0.92, -_defile.get_content_height() - 40.0, u))
	if _t >= p.duree:
		_suivant()

func _mettre_en_page(qui: String, texte: String, aide: String) -> void:
	var e := get_viewport().get_visible_rect().size
	var h := e.y * 0.105 * smoothstep(0.0, 1.0, part) * (0.0 if actif and _plans[_k].get("sans_bandes", false) else 1.0)
	_bandes[0].position = Vector2.ZERO
	_bandes[0].size = Vector2(e.x, h)
	_bandes[1].position = Vector2(0, e.y - h)
	_bandes[1].size = Vector2(e.x, h + 2.0)
	if not actif:
		_noir.color.a = smoothstep(0.0, 1.0, voile)
		_defile.visible = false
	var grand := int(clampi(int(e.y / 28.0), 17, 34) * Reglages.v.sous_titres)
	_texte.add_theme_font_size_override("font_size", grand)
	_qui.add_theme_font_size_override("font_size", int(grand * 0.72))
	_qui.add_theme_color_override("font_color", Color(1.0, 0.80, 0.50) if qui.begins_with("Le Semeur") else Color(0.55, 1.0, 0.92))
	_qui.text = qui
	_texte.text = lier(texte)
	_aide.text = aide
	var l := minf(e.x * 0.86, 900.0)
	_texte.size = Vector2(l, 0)
	_texte.position = Vector2((e.x - l) * 0.5, e.y * 0.865 - grand * 1.4 * maxi(1, _texte.get_line_count()))
	_qui.size = Vector2(l, 0)
	_qui.position = Vector2((e.x - l) * 0.5, _texte.position.y - grand * 1.15)
	_aide.size = Vector2(e.x - 24.0, 0)
	_aide.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_aide.position = Vector2(0, e.y - minf(h, 26.0) - 2.0)

## La caméra du jeu glisse vers celle du plan, et en revient.
func cadrer(camera: Camera3D) -> void:
	if part > 0.0:
		camera.global_transform = camera.global_transform.interpolate_with(_pose, smoothstep(0.0, 1.0, part)) if part < 1.0 else _pose
