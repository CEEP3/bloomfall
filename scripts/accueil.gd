## La page d'accueil : Pousse assis sur la planète du joueur, au couchant, et un menu discret à gauche.
class_name Accueil
extends CanvasLayer

signal choisi(quoi: String)              # continuer, neuve, avant, credits, quitter, creer, reprendre_equipe, rejoindre

const CREME := Color(1.0, 0.955, 0.86)
const MIEL := Color(1.0, 0.76, 0.38)
const NUIT := Color(0.13, 0.10, 0.13)

var jeu                                  # main.gd, pour les réglages
var logo := Logo.new()
var prenom := LineEdit.new()
var code := LineEdit.new()
var etat := Label.new()                  # ce que dit le serveur quand on joue ensemble
var _ombre := TextureRect.new()
var _pages := {}                         # menu, neuve, ensemble, reglages
var _boutons := {}
var _page := "menu"
var _pastilles: Array[Button] = []
var _force := 0.0
var _glisse := 0.0
var _nouvelle: Button

func preparer(j) -> void:
	jeu = j
	layer = 6
	visible = false
	var g := Gradient.new()
	g.set_color(0, Color(0.10, 0.06, 0.09, 0.80))
	g.set_color(1, Color(0.10, 0.06, 0.09, 0.0))
	g.add_point(0.45, Color(0.10, 0.06, 0.09, 0.42))
	var tg := GradientTexture2D.new()
	tg.gradient = g
	_ombre.texture = tg
	_ombre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_ombre)
	add_child(logo)
	for id in ["menu", "neuve", "ensemble"]:
		var b := VBoxContainer.new()
		b.add_theme_constant_override("separation", 4)
		add_child(b)
		_pages[id] = b
	var m: Control = _pages.menu
	_bouton(m, "continuer", "Continuer", true)
	_bouton(m, "ouvrir_neuve", "Nouvelle partie")
	_bouton(m, "ouvrir_ensemble", "Jouer ensemble")
	_espace(m, 10)
	_bouton(m, "ouvrir_reglages", "Réglages", false, 19)
	_bouton(m, "credits", "Crédits", false, 19)
	_bouton(m, "quitter", "Quitter", false, 19)
	var n: Control = _pages.neuve
	_ecrit(n, "Une nouvelle planète", 27, MIEL)
	var q := _ecrit(n, "", 18)
	q.name = "Texte"
	_espace(n, 6)
	_bouton(n, "neuve", "Commencer", true)
	_bouton(n, "avant", "Retrouver la partie mise de côté")
	_bouton(n, "retour", "Retour", false, 19)
	var e: Control = _pages.ensemble
	_ecrit(e, "Jouer ensemble", 27, MIEL)
	_ecrit(e, "Jusqu'à six jardiniers sur la même planète. Choisis ton nom et ta couleur :", 17)
	prenom.max_length = 14
	prenom.placeholder_text = "Ton nom"
	_champ(e, prenom)
	var rangee := HBoxContainer.new()
	rangee.add_theme_constant_override("separation", 9)
	e.add_child(rangee)
	for k in Equipage.COULEURS.size():
		var p := Button.new()
		p.custom_minimum_size = Vector2(40, 40)
		p.focus_mode = Control.FOCUS_NONE
		p.pressed.connect(func():
			jeu.equipage.couleur = k
			jeu.equipage.garder()
			jeu._peindre()
			_teindre())
		rangee.add_child(p)
		_pastilles.append(p)
	_espace(e, 6)
	_bouton(e, "reprendre_equipe", "Reprendre notre planète", true)
	_bouton(e, "creer", "Créer un équipage", true)
	_espace(e, 4)
	_ecrit(e, "Un ami t'a donné un code ?", 17)
	var r2 := HBoxContainer.new()
	r2.add_theme_constant_override("separation", 8)
	e.add_child(r2)
	code.max_length = 5
	code.placeholder_text = "CODE"
	code.text_changed.connect(func(t: String):
		var c := code.caret_column
		code.text = t.to_upper()
		code.caret_column = c)
	code.text_submitted.connect(func(_t): _clic("rejoindre"))
	_champ(r2, code, 130)
	_bouton(r2, "rejoindre", "Rejoindre")
	_ecrire(etat, 17, MIEL)
	e.add_child(etat)
	_bouton(e, "retour2", "Retour", false, 19)

func _ecrire(l: Label, taille: int, c := CREME) -> void:
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_shadow_color", Color(0.08, 0.05, 0.08, 0.55))
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 390

func _ecrit(ou: Node, t: String, taille: int, c := CREME) -> Label:
	var l := Label.new()
	_ecrire(l, taille, c)
	l.text = Recit.lier(t)
	ou.add_child(l)
	return l

func _espace(ou: Node, h: float) -> void:
	var c := Control.new()
	c.custom_minimum_size.y = h
	ou.add_child(c)

func _fond(c: Color, marge := 18.0) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(24)
	s.content_margin_left = marge
	s.content_margin_right = marge
	s.content_margin_top = 6
	s.content_margin_bottom = 6
	return s

func _champ(ou: Node, l: LineEdit, large := 250) -> void:
	l.custom_minimum_size = Vector2(large, 44)
	l.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	l.add_theme_font_size_override("font_size", 21)
	l.add_theme_color_override("font_color", NUIT)
	l.add_theme_color_override("caret_color", NUIT)
	l.add_theme_color_override("font_placeholder_color", Color(NUIT, 0.45))
	l.add_theme_stylebox_override("normal", _fond(Color(CREME, 0.92)))
	l.add_theme_stylebox_override("focus", _fond(CREME))
	ou.add_child(l)

## Un choix du menu : du texte, simplement. Il s'allume quand on passe dessus ; le premier choix est toujours allumé.
func _bouton(ou: Node, id: String, texte: String, fort := false, taille := 25) -> void:
	var b := Button.new()
	b.text = texte
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", taille)
	var allume := _fond(MIEL if fort else Color(CREME, 0.95))
	b.add_theme_stylebox_override("normal", _fond(Color(MIEL, 0.95)) if fort else _fond(Color(0, 0, 0, 0)))
	b.add_theme_stylebox_override("hover", allume)
	b.add_theme_stylebox_override("pressed", _fond(Color(0.90, 0.62, 0.28)))
	b.add_theme_stylebox_override("disabled", _fond(Color(0, 0, 0, 0)))
	for c in ["font_hover_color", "font_pressed_color"]:
		b.add_theme_color_override(c, NUIT)
	b.add_theme_color_override("font_color", NUIT if fort else CREME)
	b.add_theme_color_override("font_disabled_color", Color(CREME, 0.4))
	b.pressed.connect(_clic.bind(id))
	ou.add_child(b)
	_boutons[id] = b

func _teindre() -> void:
	for k in _pastilles.size():
		for etat_ in ["normal", "hover", "pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Equipage.COULEURS[k]
			s.set_corner_radius_all(20)
			if k == jeu.equipage.couleur:
				s.set_border_width_all(4)
				s.border_color = CREME
			_pastilles[k].add_theme_stylebox_override(etat_, s)

func montrer(page := "menu") -> void:
	visible = true
	_force = 0.0
	var partie: bool = jeu.partie_en_cours()
	_boutons.continuer.visible = partie
	var minutes := int(jeu.eco.histoire.temps_de_jeu / 60.0)
	@warning_ignore("integer_division")
	var duree := "   %d h %02d" % [minutes / 60, minutes % 60] if minutes > 0 else ""
	_boutons.continuer.text = "Continuer" + duree
	_boutons.avant.visible = jeu.partie_de_cote()
	_boutons.quitter.visible = not OS.has_feature("web")
	_boutons.reprendre_equipe.visible = FileAccess.file_exists(jeu.CHEMIN_EQUIPE)
	_boutons.creer.text = "Nouvelle planète à plusieurs" if _boutons.reprendre_equipe.visible else "Créer un équipage"
	prenom.text = jeu.equipage.nom
	_teindre()
	_ouvrir(page)

## En haut à droite, seulement s'il y a du nouveau.
func annoncer_version(numero: String) -> void:
	if _nouvelle:
		return
	_nouvelle = Button.new()
	_nouvelle.text = Recit.lier("Une nouvelle version est disponible (%s)\n%s" % [numero, "Clique pour la charger" if OS.has_feature("web") else "Clique pour la télécharger"])
	_nouvelle.focus_mode = Control.FOCUS_NONE
	_nouvelle.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_nouvelle.add_theme_font_size_override("font_size", 18)
	for c in ["font_color", "font_hover_color", "font_pressed_color"]:
		_nouvelle.add_theme_color_override(c, NUIT)
	_nouvelle.add_theme_stylebox_override("normal", _fond(Color(CREME, 0.95)))
	_nouvelle.add_theme_stylebox_override("hover", _fond(MIEL))
	_nouvelle.add_theme_stylebox_override("pressed", _fond(Color(0.90, 0.62, 0.28)))
	_nouvelle.pressed.connect(Version.aller)
	add_child(_nouvelle)
	_nouvelle.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 22)
	_nouvelle.grow_horizontal = Control.GROW_DIRECTION_BEGIN

func _ouvrir(quoi: String) -> void:
	_page = quoi
	_glisse = 0.0
	for id in _pages:
		_pages[id].visible = id == quoi

func _clic(id: String) -> void:
	match id:
		"ouvrir_reglages": jeu.reglages.ouvrir()
		"ouvrir_ensemble":
			etat.text = ""
			_ouvrir("ensemble")
		"retour", "retour2", "retour3": reculer()
		"ouvrir_neuve":
			if jeu.partie_en_cours():
				_pages.neuve.get_node("Texte").text = Recit.lier("Ta partie en cours sera mise de côté, et tu pourras la retrouver ici." + (" Attention : celle qui y est déjà sera remplacée." if jeu.partie_de_cote() else ""))
				_ouvrir("neuve")
			else:
				choisi.emit("neuve")
		"creer", "reprendre_equipe", "rejoindre":
			jeu.equipage.nom = prenom.text.strip_edges() if prenom.text.strip_edges() != "" else "Pousse"
			jeu.equipage.garder()
			if id == "rejoindre" and code.text.strip_edges().length() < 4:
				dire("Écris d'abord le code de l'équipage.")
				return
			dire("Connexion…")
			choisi.emit(id)
		_: choisi.emit(id)

func dire(t: String) -> void:
	etat.text = Recit.lier(t)

## Échap revient en arrière dans les petits écrans.
func reculer() -> void:
	if _page == "ensemble":
		jeu.equipage.quitter()
	_ouvrir("menu")

func animer(dt: float) -> void:
	if not visible:
		return
	_force = minf(1.0, _force + dt / 1.2)
	_glisse = minf(1.0, _glisse + dt / 0.35)
	var e := get_viewport().get_visible_rect().size
	var u := smoothstep(0.0, 1.0, _force)
	_ombre.position = Vector2.ZERO
	_ombre.size = Vector2(minf(e.x, e.y * 1.15), e.y)
	_ombre.modulate.a = u
	var serre := _page == "ensemble"         # la page la plus haute : le logo se fait petit
	var taille := int(clampf(e.y * (0.105 if serre else 0.165), 46.0, 170.0))
	if logo.taille != taille or logo.pousse < 1.0:
		logo.taille = taille
		logo.pousse = smoothstep(0.35, 1.0, _force)
		logo.queue_redraw()
	logo.modulate.a = u
	logo.position = Vector2(e.x * 0.065, e.y * (0.05 if serre else 0.10))
	for id in _pages:
		var b: Control = _pages[id]
		b.modulate.a = u * _glisse
		b.position = Vector2(e.x * 0.065 - 6.0 - 14.0 * (1.0 - _glisse), e.y * (0.20 if serre else 0.38))
		b.size = Vector2.ZERO
