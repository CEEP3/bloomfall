## Un choix de la tablette ou de l'établi : l'image de la chose, son nom, ce qu'elle apporte, et son prix à droite.
class_name Carte
extends Button

const PAGE := Color(0.99, 0.95, 0.86)          # le papier du carnet
const ENCRE := Color(0.24, 0.18, 0.20)
const DOUX := Color(0.42, 0.34, 0.31)
const BRIQUE := Color(0.71, 0.34, 0.16)
const ORANGE := Color(0.93, 0.58, 0.30)
const MIEL := Color(1.0, 0.80, 0.46)
const SEVE := Color(0.33, 0.52, 0.16)          # tout ce qui parle de sève est vert

var _image := TextureRect.new()
var _nom := Label.new()
var _aide := Label.new()
var _prix := Label.new()
var _pastille := PanelContainer.new()
var _vert := fond(SEVE, 12, 9, 2)
var _gris := fond(Color(0.80, 0.74, 0.65), 12, 9, 2)
var _miel := fond(MIEL, 12, 9, 2)

static func fond(c: Color, rond := 14, marge := 12, haut := 7) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rond)
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = haut
	s.content_margin_bottom = haut
	return s

static func image(nom: String) -> Texture2D:
	return load("res://images/%s.png" % nom)

## Les boutons de tout le jeu : du miel quand on passe dessus, du papier sinon.
static func habiller(b: Button) -> void:
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in [["normal", Color(1.0, 0.985, 0.94)], ["hover", MIEL], ["pressed", ORANGE], ["disabled", Color(0.93, 0.88, 0.79)]]:
		var s := fond(e[1])
		s.border_width_bottom = 0 if e[0] in ["pressed", "disabled"] else 3       # un peu d'épaisseur, comme une touche
		s.border_color = Color(0.86, 0.76, 0.62) if e[0] == "normal" else Color(0.88, 0.60, 0.26)
		b.add_theme_stylebox_override(e[0], s)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, ENCRE)
	b.add_theme_color_override("font_disabled_color", Color(DOUX, 0.75))

## Le choix en cours, parmi plusieurs : il reste en miel, même si on ne peut pas recliquer dessus.
static func choisi(b: Button, oui: bool) -> void:
	if b.get_meta("choisi", false) == oui:
		return
	b.set_meta("choisi", oui)
	var haut: float = b.get_theme_stylebox("normal").content_margin_top
	b.add_theme_stylebox_override("disabled", fond(MIEL if oui else Color(0.93, 0.88, 0.79), 14, 12, int(haut)))
	b.add_theme_color_override("font_disabled_color", ENCRE if oui else Color(DOUX, 0.75))

func _init(nom_image := "", taille := Vector2(350, 54)) -> void:
	habiller(self)
	custom_minimum_size = taille
	var rang := HBoxContainer.new()
	rang.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	rang.offset_left = 6
	rang.offset_right = -10
	rang.offset_bottom = -3
	rang.add_theme_constant_override("separation", 10)
	add_child(rang)
	var rond := PanelContainer.new()
	rond.add_theme_stylebox_override("panel", fond(Color(0.74, 0.86, 0.84), 12, 3, 3))
	rond.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rang.add_child(rond)
	_image.custom_minimum_size = Vector2.ONE * (taille.y - 16.0)
	_image.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_image.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_image.texture = image(nom_image) if nom_image != "" else null
	rond.add_child(_image)
	var mots := VBoxContainer.new()
	mots.alignment = BoxContainer.ALIGNMENT_CENTER
	mots.add_theme_constant_override("separation", -2)
	mots.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rang.add_child(mots)
	for l: Label in [_nom, _aide]:
		l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
		mots.add_child(l)
	_nom.add_theme_font_size_override("font_size", 17)
	_aide.add_theme_font_size_override("font_size", 13)
	_pastille.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	rang.add_child(_pastille)
	_prix.add_theme_font_size_override("font_size", 15)
	_pastille.add_child(_prix)
	for n in [rang, rond, _image, mots, _nom, _aide, _pastille, _prix]:
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE

## possible : on peut appuyer. a_payer : le prix est de la sève (vert si on peut payer) ; sinon c'est un état (« installé »).
func montrer(nom: String, aide: String, prix: String, possible: bool, a_payer := true) -> void:
	_nom.text = nom
	_aide.text = aide
	_aide.visible = aide != ""
	_prix.text = prix
	_pastille.visible = prix != ""
	disabled = not possible
	_nom.add_theme_color_override("font_color", ENCRE if possible or not a_payer else Color(DOUX, 0.95))
	_aide.add_theme_color_override("font_color", DOUX if possible or not a_payer else Color(DOUX, 0.85))
	_image.modulate.a = 1.0 if possible or not a_payer else 0.65
	_pastille.add_theme_stylebox_override("panel", _miel if not a_payer else _vert if possible else _gris)
	_prix.add_theme_color_override("font_color", ENCRE if not a_payer else PAGE if possible else DOUX)

## Une chose encore inconnue : on n'en voit que l'ombre.
func cacher(oui: bool) -> void:
	_image.self_modulate = Color(0.12, 0.10, 0.12) if oui else Color.WHITE
