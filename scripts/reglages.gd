## Les réglages du jeu et le menu de pause : son, image, commandes, jeu. Tout est gardé dans user://reglages.cfg.
class_name Reglages
extends CanvasLayer

signal accueil                           # « Retour à l'accueil »

const FICHIER := "user://reglages.cfg"
const CREME := Color(1.0, 0.955, 0.86)
const MIEL := Color(1.0, 0.76, 0.38)
const NUIT := Color(0.13, 0.10, 0.13)
## Bus audio : nom affiché, ce qu'on y entend.
const PISTES := [["Master", "Volume général", ""], ["Musique", "Musique", ""], ["Voix", "Voix", "le Semeur, les anciens, les colons"],
	["Effets", "Actions", "planter, acheter, casser, découvrir"], ["Eau", "Eau", "le jet de l'arrosoir"], ["Ambiance", "Vent", "le souffle de la planète"], ["Arcade", "Salle d'arcade", "les quatre jeux"]]
## Actions : nom affiché, touche d'origine (sa place sur le clavier), son nom sur un clavier français.
const ACTIONS := {"avancer": ["Avancer", KEY_W, "Z"], "reculer": ["Reculer", KEY_S, "S"], "gauche": ["Aller à gauche", KEY_A, "Q"], "droite": ["Aller à droite", KEY_D, "D"],
	"sauter": ["Sauter", KEY_SPACE, "Espace"], "arroser": ["Arroser (aussi : clic gauche)", KEY_Q, "A"], "utiliser": ["Entrer, utiliser", KEY_E, "E"], "parler": ["Parler, écouter", KEY_T, "T"], "casser": ["Casser un rocher", KEY_C, "C"], "vehicule": ["Véhicule", KEY_F, "F"], "tablette": ["Tablette", KEY_TAB, "Tab"],
	"rentrer": ["Rentrer au QG (téléporteur)", KEY_R, "R"], "vue": ["Changer de vue", KEY_V, "V"], "saluer": ["Saluer", KEY_G, "G"]}
const DEFAUTS := {"qualite": -1, "plein_ecran": false, "vsync": true, "images_max": 0, "champ": 48.0, "champ_yeux": 60.0, "ombres": true, "reflets": true, "flou": true, "lumiere": 1.0, "images_s": false,
	"souris": 1.0, "inverser": false, "premiere": false, "soirees": true, "interface": 1.0, "sous_titres": 1.0}

static var v := DEFAUTS.duplicate()
static var pistes := {}                  # bus -> [allumé, volume de 0 à 1]
static var touches := {}                 # action -> [touche, nom], seulement celles qui ont changé
static var _lu := false

var jeu
var _voile := ColorRect.new()
var _cadre := PanelContainer.new()
var _titre := Label.new()
var _onglets := HBoxContainer.new()
var _pages := {}
var _defile := ScrollContainer.new()
var _bas := HBoxContainer.new()
var _capture := ""                       # l'action dont on attend la nouvelle touche
var _boutons_touches := {}
var _maj: Array[Callable] = []
var _pause := false                      # ouvert pendant la partie : fermer revient au menu de pause
var images := Label.new()
var _carte: Label

static func charger() -> void:
	if _lu:
		return
	_lu = true
	for p in PISTES:
		pistes[p[0]] = [true, 1.0]
		if AudioServer.get_bus_index(p[0]) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, p[0])
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	var c := ConfigFile.new()
	if c.load(FICHIER) != OK:
		return
	for k in DEFAUTS:
		var x = c.get_value("reglages", k, c.get_value("jeu", k, DEFAUTS[k]) if k in ["premiere", "soirees"] else DEFAUTS[k])
		if typeof(x) == typeof(DEFAUTS[k]):
			v[k] = x
	if not c.get_value("jeu", "sons", true):     # réglages d'avant ce menu
		pistes.Master[0] = false
	if not c.get_value("jeu", "voix", true):
		pistes.Voix[0] = false
	for k in pistes:
		var x = c.get_value("son", k, [])
		if x is Array and x.size() == 2:
			pistes[k] = [bool(x[0]), clampf(x[1], 0.0, 1.0)]
	for k in ACTIONS:
		var x = c.get_value("touches", k, [])
		if x is Array and x.size() == 2:
			touches[k] = x
	_eviter_les_doublons()

## Une action arrivée avec une mise à jour ne prend pas une touche que le joueur a déjà choisie pour autre chose.
static func _eviter_les_doublons() -> void:
	for a in ACTIONS:
		if touches.has(a) or not touches.keys().any(func(b): return touches[b][0] == ACTIONS[a][1]):
			continue
		for k in [KEY_C, KEY_T, KEY_X, KEY_B, KEY_H, KEY_N, KEY_J, KEY_K, KEY_L, KEY_U, KEY_I, KEY_O, KEY_P]:
			if not ACTIONS.keys().any(func(b): return touche_de(b) == k):
				touches[a] = [k, OS.get_keycode_string(k)]
				break

static func garder() -> void:
	var c := ConfigFile.new()
	for k in v:
		c.set_value("reglages", k, v[k])
	for k in pistes:
		c.set_value("son", k, pistes[k])
	for k in touches:
		c.set_value("touches", k, touches[k])
	c.save(FICHIER)

# --- Les touches ---------------------------------------------------------------------------------------------------------

static func touche_de(action: String) -> int: return touches[action][0] if touches.has(action) else ACTIONS[action][1]
static func nom_de(action: String) -> String: return touches[action][1] if touches.has(action) else ACTIONS[action][2]

## La touche choisie par le joueur pour ce qui se faisait avec `origine`.
static func physique(origine: int) -> int:
	for a in touches:
		if ACTIONS[a][1] == origine:
			return touches[a][0]
	return origine

## Une touche pressée, ramenée à la touche d'origine de son action.
static func traduire(k: int) -> int:
	for a in ACTIONS:
		if touche_de(a) == k:
			return ACTIONS[a][1]
	for a in touches:
		if ACTIONS[a][1] == k:
			return KEY_NONE
	return k

## Remplace « (E) », « (Tab) »… dans un texte par les touches du joueur.
static func lettres(t: String) -> String:
	if touches.is_empty():
		return t
	for a in touches:
		t = t.replace("(%s)" % ACTIONS[a][2], "(\u0001%s)" % touches[a][1])
	return t.replace("\u0001", "")

static func _nom_touche(e: InputEventKey) -> String:
	var k := e.key_label if e.key_label != KEY_NONE else (e.keycode if e.keycode != KEY_NONE else e.physical_keycode)
	return {KEY_SPACE: "Espace", KEY_SHIFT: "Maj", KEY_CTRL: "Ctrl", KEY_ENTER: "Entrée", KEY_BACKSPACE: "Retour", KEY_UP: "Haut", KEY_DOWN: "Bas", KEY_LEFT: "Gauche", KEY_RIGHT: "Droite"}.get(k, OS.get_keycode_string(k))

# --- Appliquer --------------------------------------------------------------------------------------------------------------

func appliquer() -> void:
	for k in pistes:
		var i := AudioServer.get_bus_index(k)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, pow(pistes[k][1], 1.7))))      # l'oreille n'entend pas « tout droit »
		AudioServer.set_bus_mute(i, not pistes[k][0] or pistes[k][1] <= 0.0)
	Voix.actives = pistes.Voix[0] and pistes.Voix[1] > 0.0 and pistes.Master[0] and pistes.Master[1] > 0.0
	jeu.premiere = v.premiere
	jeu.soirees = v.soirees
	images.visible = v.images_s
	if jeu.coin_ecran or jeu.demo:
		return
	Engine.max_fps = v.images_max
	get_window().content_scale_factor = clampf(v.interface, 0.8, 1.4)
	if not OS.has_feature("web"):
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_ENABLED if v.vsync else DisplayServer.VSYNC_DISABLED)
	var plein := get_window().mode in [Window.MODE_FULLSCREEN, Window.MODE_EXCLUSIVE_FULLSCREEN]
	if plein != v.plein_ecran and not OS.has_feature("web"):
		get_window().mode = Window.MODE_FULLSCREEN if v.plein_ecran else Window.MODE_WINDOWED
	for e: Environment in [jeu.env, jeu.interieur.env, jeu.hangar.env, jeu.pont.env, jeu.salle.env]:
		if not e.has_meta("base"):
			e.set_meta("base", e.tonemap_exposure)
		e.tonemap_exposure = float(e.get_meta("base")) * v.lumiere

func _change(k: String, x) -> void:
	v[k] = x
	if k == "qualite":
		jeu.qualite_auto = x < 0
		jeu.oublier_carte_perdue()
		jeu.qualite = jeu.qualite_de_depart(jeu.carte) if x < 0 else x
		jeu._appliquer_qualite()
	if k == "plein_ecran" and OS.has_feature("web"):
		get_window().mode = Window.MODE_FULLSCREEN if x else Window.MODE_WINDOWED
	appliquer()
	garder()

# --- L'écran ---------------------------------------------------------------------------------------------------------------------

func preparer(j) -> void:
	jeu = j
	layer = 9
	visible = false
	_voile.color = Color(0.07, 0.045, 0.07, 0.72)
	_voile.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_voile)
	var centre := CenterContainer.new()
	centre.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(centre)
	centre.add_child(_cadre)
	_cadre.add_theme_stylebox_override("panel", _fond(Color(0.16, 0.12, 0.16, 0.97), 26, 24))
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 12)
	_cadre.add_child(b)
	_ecrire(_titre, 30, MIEL)
	b.add_child(_titre)
	_onglets.add_theme_constant_override("separation", 6)
	b.add_child(_onglets)
	_defile.custom_minimum_size = Vector2(800, 430)
	_defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	b.add_child(_defile)
	var pages := VBoxContainer.new()
	pages.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var marge := MarginContainer.new()       # la barre de défilement ne touche pas les boutons
	marge.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	marge.add_theme_constant_override("margin_right", 14)
	_defile.add_child(marge)
	marge.add_child(pages)
	for id in ["Son", "Image", "Commandes", "Jeu", "Pause"]:
		var p := VBoxContainer.new()
		p.add_theme_constant_override("separation", 9)
		p.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		pages.add_child(p)
		_pages[id] = p
		if id != "Pause":
			_bouton(_onglets, id, _montrer.bind(id)).name = id
	b.add_child(_bas)
	_bouton(_bas, "Remettre cette page comme au début", _remettre)
	var vide := Control.new()
	vide.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_bas.add_child(vide)
	_bouton(_bas, "Fermer (Échap)", reculer, true)
	_page_son(_pages.Son)
	_page_image(_pages.Image)
	_page_commandes(_pages.Commandes)
	_page_jeu(_pages.Jeu)
	var m: Control = _pages.Pause
	_bouton(m, "Reprendre", fermer, true, 26)
	_bouton(m, "Réglages", func(): _montrer("Son"), false, 24)
	_bouton(m, "Retour à l'accueil", func():
		fermer()
		accueil.emit(), false, 24)
	if not OS.has_feature("web"):
		_bouton(m, "Quitter le jeu", func():
			jeu._sauver()
			get_tree().quit(), false, 24)
	_ecrire(images, 15, CREME)
	images.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 10)
	images.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	images.add_theme_constant_override("outline_size", 5)
	images.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.6))
	jeu.ui.add_child(images)

func _page_son(p: Control) -> void:
	for f in PISTES:
		var k: String = f[0]
		var r := _rangee(p, f[1], f[2])
		_case(r, func() -> bool: return pistes[k][0], func(x: bool):
			pistes[k][0] = x
			appliquer()
			garder()
			if x:
				_essai(k))
		_glissiere(r, 0.0, 1.0, 0.01, func() -> float: return pistes[k][1], func(x: float):
			pistes[k][1] = x
			if x > 0.0:
				pistes[k][0] = true
			appliquer(), func(x: float) -> String: return "%d %%" % roundi(x * 100.0), func():
				garder()
				_essai(k))

func _page_image(p: Control) -> void:
	_choix(p, "Qualité", "automatique : baisse toute seule si l'ordinateur peine", "qualite", {-1: "Automatique", 0: "Légère", 1: "Moyenne", 2: "Belle"})
	_option(p, "Plein écran", "", "plein_ecran")
	if not OS.has_feature("web"):
		_option(p, "Synchronisation verticale", "évite les images déchirées", "vsync")
	_choix(p, "Limite d'images par seconde", "moins d'images, un ordinateur plus frais", "images_max", {0: "Aucune", 30: "30", 60: "60", 120: "120", 144: "144"})
	_option(p, "Ombres", "", "ombres")
	_option(p, "Reflets dans l'eau et la glace", "seulement en qualité « Belle »", "reflets")
	_option(p, "Flou de mouvement", "l'image glisse un peu quand la vue tourne", "flou")
	_reglette(p, "Luminosité", "", "lumiere", 0.6, 1.5, 0.05, func(x: float) -> String: return "%d %%" % roundi(x * 100.0))
	_reglette(p, "Champ de vision, derrière Pousse", "", "champ", 38.0, 70.0, 1.0, func(x: float) -> String: return "%d°" % int(x))
	_reglette(p, "Champ de vision, première personne", "", "champ_yeux", 45.0, 90.0, 1.0, func(x: float) -> String: return "%d°" % int(x))
	_option(p, "Afficher les images par seconde", "", "images_s")
	_carte = Label.new()
	_ecrire(_carte, 13, Color(CREME, 0.5))
	p.add_child(_carte)

func _page_commandes(p: Control) -> void:
	_reglette(p, "Vitesse de la souris", "", "souris", 0.2, 3.0, 0.05, func(x: float) -> String: return "%d %%" % roundi(x * 100.0))
	_option(p, "Inverser haut et bas", "", "inverser")
	_option(p, "Vue à la première personne", "", "premiere")
	for a in ACTIONS:
		var r := _rangee(p, ACTIONS[a][0], "")
		var b := _bouton(r, "", func():
			_capture = a
			_rafraichir())
		b.custom_minimum_size.x = 190
		b.alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.add_theme_stylebox_override("normal", _fond(Color(CREME, 0.13), 16, 8))
		_boutons_touches[a] = b

func _page_jeu(p: Control) -> void:
	_option(p, "Soirées étoilées", "sinon, il fait toujours jour", "soirees")
	_reglette(p, "Taille de l'interface", "boutons et textes", "interface", 0.8, 1.4, 0.05, func(x: float) -> String: return "%d %%" % roundi(x * 100.0))
	_reglette(p, "Taille des sous-titres", "", "sous_titres", 0.7, 1.6, 0.05, func(x: float) -> String: return "%d %%" % roundi(x * 100.0))
	if not OS.has_feature("web"):
		var r := _rangee(p, "Petite fenêtre dans un coin de l'écran", "la planète verdit pendant que tu fais autre chose")
		_bouton(r, "Activer", func():
			fermer()
			if not jeu.accueil.visible:
				jeu._quitter_qg()
				jeu._basculer_coin())

## Faire entendre ce qu'on règle.
func _essai(k: String) -> void:
	match k:
		"Master", "Effets": jeu.sons.jouer("achat", -8.0, "Effets")
		"Arcade": jeu.sons.jouer("coup", -8.0, "Arcade")
		"Voix": jeu.voix.dire("Regarde-la pour eux.")
		"Eau", "Ambiance", "Musique": jeu.sons.essayer(k)

func _remettre() -> void:
	var cles := {"Image": ["qualite", "plein_ecran", "vsync", "images_max", "champ", "champ_yeux", "ombres", "reflets", "flou", "lumiere", "images_s"], "Commandes": ["souris", "inverser", "premiere"], "Jeu": ["soirees", "interface", "sous_titres"]}
	for id in _pages:
		if _pages[id].visible:
			if id == "Son":
				for k in pistes:
					pistes[k] = [true, 1.0]
			if id == "Commandes":
				touches.clear()
			for k in cles.get(id, []):
				_change(k, DEFAUTS[k])
	appliquer()
	garder()
	_rafraichir()

# --- Ouvrir, fermer -----------------------------------------------------------------------------------------------------------------

func ouvrir(onglet := "Son", pause := false) -> void:
	_pause = pause
	visible = true
	jeu.clic = false
	_montrer(onglet)

func fermer() -> void:
	visible = false
	_capture = ""
	jeu.temps_ui = 1.0
	garder()

## Échap : d'abord la touche qu'on attendait, puis le menu de pause, puis le jeu.
func reculer() -> void:
	if _capture != "":
		_capture = ""
		_rafraichir()
	elif _pause and not _pages.Pause.visible:
		_montrer("Pause")
	else:
		fermer()

func _montrer(id: String) -> void:
	_capture = ""
	for k in _pages:
		_pages[k].visible = k == id
	for b in _onglets.get_children():
		b.add_theme_stylebox_override("normal", _fond(MIEL if b.name == id else Color(CREME, 0.10), 18, 10))
		b.add_theme_color_override("font_color", NUIT if b.name == id else CREME)
	var pause := id == "Pause"
	_titre.text = "Pause" if pause else "Réglages"
	_onglets.visible = not pause
	_bas.visible = not pause
	_defile.custom_minimum_size = Vector2(330, 60 + 50 * _pages.Pause.get_child_count()) if pause else Vector2(800, 430)
	_cadre.reset_size()
	_defile.scroll_vertical = 0
	_rafraichir()

func _rafraichir() -> void:
	for m in _maj:
		m.call()
	for a in _boutons_touches:
		_boutons_touches[a].text = "Appuie sur une touche…" if _capture == a else nom_de(a)

func _process(_dt: float) -> void:
	if images.visible:
		images.text = "%d images/s" % Engine.get_frames_per_second()
	if visible and _pages.Image.visible:
		_carte.text = "Carte graphique : %s\nImage 3D en %d x %d" % [jeu.carte, int(get_window().size.x * get_viewport().scaling_3d_scale), int(get_window().size.y * get_viewport().scaling_3d_scale)]

func _input(e: InputEvent) -> void:
	if not visible or not e is InputEventKey or not e.pressed or e.echo:
		return
	get_viewport().set_input_as_handled()
	if e.physical_keycode == KEY_ESCAPE:
		reculer()
		return
	if _capture == "":
		return
	var k: int = e.physical_keycode if e.physical_keycode != KEY_NONE else e.keycode
	for a in ACTIONS:                    # déjà prise : les deux actions échangent leurs touches
		if a != _capture and touche_de(a) == k:
			touches[a] = [touche_de(_capture), nom_de(_capture)]
	touches[_capture] = [k, _nom_touche(e)]
	for a in touches.keys():
		if touches[a][0] == ACTIONS[a][1]:
			touches.erase(a)
	_capture = ""
	garder()
	_rafraichir()

# --- Les petites pièces -------------------------------------------------------------------------------------------------------------

func _ecrire(l: Label, taille: int, c := CREME) -> void:
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE

func _fond(c: Color, rond := 18, marge := 12) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rond)
	s.content_margin_left = marge * 1.4
	s.content_margin_right = marge * 1.4
	s.content_margin_top = marge * 0.6
	s.content_margin_bottom = marge * 0.6
	return s

func _bouton(ou: Node, t: String, action: Callable, fort := false, taille := 19) -> Button:
	var b := Button.new()
	b.text = t
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", taille)
	b.add_theme_stylebox_override("normal", _fond(MIEL if fort else Color(CREME, 0.10)))
	b.add_theme_stylebox_override("hover", _fond(MIEL.lightened(0.2) if fort else CREME))
	b.add_theme_stylebox_override("pressed", _fond(Color(0.90, 0.62, 0.28)))
	b.add_theme_color_override("font_color", NUIT if fort else CREME)
	b.add_theme_color_override("font_hover_color", NUIT)
	b.add_theme_color_override("font_pressed_color", NUIT)
	b.pressed.connect(action)
	ou.add_child(b)
	return b

func _rangee(p: Node, nom: String, aide: String) -> HBoxContainer:
	var r := HBoxContainer.new()
	r.add_theme_constant_override("separation", 14)
	r.custom_minimum_size.y = 42
	p.add_child(r)
	var t := VBoxContainer.new()
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	t.alignment = BoxContainer.ALIGNMENT_CENTER
	t.add_theme_constant_override("separation", -3)
	r.add_child(t)
	var l := Label.new()
	_ecrire(l, 20)
	l.text = nom
	t.add_child(l)
	if aide != "":
		var a := Label.new()
		_ecrire(a, 14, Color(CREME, 0.55))
		a.text = Recit.lier(aide)
		t.add_child(a)
	return r

## Un interrupteur : une gélule avec un bouton rond qui glisse.
func _case(r: Node, lire: Callable, ecrire: Callable) -> void:
	var b := Button.new()
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(62, 32)
	b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for e in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(e, StyleBoxEmpty.new())
	b.draw.connect(func():
		var oui: bool = lire.call()
		b.draw_style_box(_fond(Color(0.50, 0.74, 0.34) if oui else Color(CREME, 0.18), 16), Rect2(0, 0, 62, 32))
		b.draw_circle(Vector2(46 if oui else 16, 16), 12.0, CREME if oui else Color(CREME, 0.6), true, -1.0, true))
	b.pressed.connect(func():
		ecrire.call(not lire.call())
		_rafraichir())
	_maj.append(b.queue_redraw)
	r.add_child(b)

func _glissiere(r: Node, mini_: float, maxi_: float, pas: float, lire: Callable, ecrire: Callable, dire: Callable, fin := Callable()) -> void:
	var s := HSlider.new()
	s.min_value = mini_
	s.max_value = maxi_
	s.step = pas
	s.focus_mode = Control.FOCUS_NONE
	s.scrollable = false
	s.custom_minimum_size = Vector2(250, 32)
	s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var piste := _fond(Color(CREME, 0.18), 5, 0)
	piste.content_margin_top = 5
	piste.content_margin_bottom = 5
	s.add_theme_stylebox_override("slider", piste)
	for e in ["grabber_area", "grabber_area_highlight"]:
		s.add_theme_stylebox_override(e, _fond(MIEL, 5, 0))
	for e in ["grabber", "grabber_highlight", "grabber_disabled"]:
		s.add_theme_icon_override(e, _rond())
	r.add_child(s)
	var l := Label.new()
	_ecrire(l, 18)
	l.custom_minimum_size.x = 66
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	r.add_child(l)
	s.value_changed.connect(func(x: float):
		ecrire.call(x)
		_rafraichir())
	if fin.is_valid():
		s.drag_ended.connect(func(_c): fin.call())
	_maj.append(func():
		s.set_value_no_signal(lire.call())
		l.text = dire.call(lire.call()))

static var _image_rond: ImageTexture
static func _rond() -> ImageTexture:
	if _image_rond == null:
		var im := Image.create(26, 26, false, Image.FORMAT_RGBA8)
		for y in 26:
			for x in 26:
				im.set_pixel(x, y, Color(CREME, clampf(12.0 - Vector2(x - 12.5, y - 12.5).length(), 0.0, 1.0)))
		_image_rond = ImageTexture.create_from_image(im)
	return _image_rond

func _option(p: Node, nom: String, aide: String, k: String) -> void:
	_case(_rangee(p, nom, aide), func() -> bool: return v[k], func(x: bool): _change(k, x))

func _reglette(p: Node, nom: String, aide: String, k: String, a: float, b: float, pas: float, dire: Callable) -> void:
	_glissiere(_rangee(p, nom, aide), a, b, pas, func() -> float: return v[k], func(x: float):
		v[k] = x
		if k != "interface":                 # sinon la glissière fuirait sous la souris
			appliquer(), dire, func(): _change(k, v[k]))

func _choix(p: Node, nom: String, aide: String, k: String, valeurs: Dictionary) -> void:
	var r := _rangee(p, nom, aide)
	var g := HBoxContainer.new()
	g.add_theme_constant_override("separation", 4)
	g.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	r.add_child(g)
	for x in valeurs:
		var b := _bouton(g, valeurs[x], func():
			_change(k, x)
			_rafraichir(), false, 16)
		_maj.append(func():
			b.add_theme_stylebox_override("normal", _fond(MIEL if v[k] == x else Color(CREME, 0.10), 16, 9))
			b.add_theme_color_override("font_color", NUIT if v[k] == x else CREME))
