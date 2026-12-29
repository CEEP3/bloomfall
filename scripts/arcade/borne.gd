## La borne « Pousse 1980 » : un petit jeu de tir à l'ancienne. Les cendres tombent, l'eau les change en fleurs.
class_name BorneRetro
extends JeuArcade

var _vue := SubViewport.new()
var _ecran := Ecran.new()

func preparer() -> void:
	id = "borne"
	titre = "Pousse 1980"
	aide = "Bouge avec la souris ou Q et D, tire en cliquant ou avec Espace  ·  trois vies"
	oeil = Vector3(0, 1.78, 1.75)
	but = Vector3(0, 1.50, 0)
	_vue.size = Vector2i(224, 256)
	_vue.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	_vue.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	_vue.disable_3d = true
	_ecran.size = Vector2(224, 256)
	_ecran.borne = self
	_vue.add_child(_ecran)
	add_child(_vue)
	var q := QuadMesh.new()
	q.size = Vector2(0.70, 0.80)
	var n := MeshInstance3D.new()
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_texture = _vue.get_texture()
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	n.material_override = m
	n.position = Vector3(0, 1.50, 0.335)
	n.rotation_degrees.x = -12.0
	add_child(n)

func debut() -> void: _ecran.partie()
func appui(presse: bool) -> void: _ecran.tire = presse
func arreter() -> void:
	_ecran.tire = false
	_ecran.vies = 0

func animer(dt: float) -> void:
	var t := touches().x
	if t != 0.0:
		_ecran.x += t * 130.0 * dt
	elif Input.get_last_mouse_velocity().length() > 1.0:
		var e := get_viewport().get_visible_rect().size
		_ecran.x = 112.0 + (get_viewport().get_mouse_position().x - e.x * 0.5) / e.y * 330.0
	_ecran.appuie = _ecran.tire or Input.is_physical_key_pressed(Reglages.physique(KEY_SPACE)) or Input.is_physical_key_pressed(Reglages.physique(KEY_Q))
	_ecran.avancer(dt)
	score = _ecran.points
	if _ecran.vies <= 0:
		terminer()

func regarder(dt: float) -> void: _ecran.demonstration(dt)
func entete() -> String: return "%d points   ·   vague %d" % [int(score), _ecran.vague]
func valeur() -> float: return clampf(score / 3000.0, 0.0, 1.0)

class Ecran extends Control:
	const ROBOT := ["...11...", "..1111..", "..2222..", ".233332.", "..2222..", ".222222.", "2.2442.2", "..2..2.."]
	const CENDRE := [["..5555..", ".555555.", "55655655", "55555555", ".555555.", "..5..5..", ".5....5."], ["..7777..", "77777777", "7.7777.7", "77777777", "..7..7..", ".7.77.7."], [".88888..", "8.888.8.", "8888888.", ".8.8.8..", "8.....8."]]
	const FLEUR := ["..99.99.", ".9999999", "..99a99.", ".9999999", "..99199.", "....1...", "...11..."]
	const COULEURS := {"1": Color(0.50, 0.85, 0.35), "2": Color(0.97, 0.93, 0.85), "3": Color(0.35, 1.0, 0.9), "4": Color(0.35, 0.65, 1.0), "5": Color(0.62, 0.55, 0.55), "6": Color(1.0, 0.45, 0.25), "7": Color(0.80, 0.50, 0.38), "8": Color(0.58, 0.48, 0.80), "9": Color(1.0, 0.62, 0.70), "a": Color(1.0, 0.85, 0.35)}
	var borne: BorneRetro
	var x := 112.0
	var tire := false
	var appuie := false
	var points := 0
	var vies := 0
	var vague := 1
	var _gouttes: Array[Vector2] = []
	var _cendres: Array[Dictionary] = []     # p, sorte
	var _fleurs: Array[Dictionary] = []      # p, t
	var _braises: Array[Vector2] = []
	var _sens := 1.0
	var _delai := 0.0
	var _touche := 0.0
	var _t := 0.0

	func partie() -> void:
		points = 0
		vies = 3
		vague = 0
		_fleurs.clear()
		_cendres.clear()
		_vague()

	func _vague() -> void:
		vague += 1
		_gouttes.clear()
		_braises.clear()
		_sens = 1.0
		for l in mini(3 + vague / 2, 6):
			for c in 8:
				_cendres.append({"p": Vector2(26 + c * 20, 34 + l * 16), "sorte": 2 if l == 0 else (1 if l < 3 else 0)})

	func avancer(dt: float) -> void:
		_t += dt
		x = clampf(x, 12.0, 212.0)
		_delai -= dt
		_touche = maxf(0.0, _touche - dt)
		if appuie and _delai <= 0.0:
			_delai = 0.30
			_gouttes.append(Vector2(x, 226))
			borne.salle.jeu.sons.jouer("plante", -24.0)
		var total := 8.0 * mini(3 + vague / 2, 6)
		var allure := (9.0 + vague * 3.0) * (1.0 + 2.6 * (1.0 - _cendres.size() / total))
		var bord := false
		for c in _cendres:
			c.p.x += _sens * allure * dt
			bord = bord or c.p.x < 12.0 or c.p.x > 212.0
		if bord:
			_sens = -_sens
			for c in _cendres:
				c.p += Vector2(_sens * 2.0, 6.0)
		for c in _cendres:
			if c.p.y > 214.0:
				vies = 0
		if not _cendres.is_empty() and randf() < dt * (0.5 + vague * 0.22):
			_braises.append(_cendres.pick_random().p)
		for k in range(_gouttes.size() - 1, -1, -1):
			_gouttes[k].y -= 210.0 * dt
			var fini := _gouttes[k].y < 16.0
			for c in _cendres:
				if absf(c.p.x - _gouttes[k].x) < 8.0 and absf(c.p.y - _gouttes[k].y) < 7.0:
					points += (c.sorte + 1) * 10
					_fleurs.append({"p": c.p, "t": 0.0})
					_cendres.erase(c)
					borne.salle.jeu.sons.jouer("achat", -22.0)
					fini = true
					break
			if fini:
				_gouttes.remove_at(k)
		for k in range(_braises.size() - 1, -1, -1):
			_braises[k].y += (62.0 + vague * 8.0) * dt
			if _touche <= 0.0 and absf(_braises[k].x - x) < 8.0 and absf(_braises[k].y - 234.0) < 7.0:
				vies -= 1
				_touche = 1.5
				borne.salle.jeu.sons.jouer("casse", -16.0)
				_braises.remove_at(k)
			elif _braises[k].y > 250.0:
				_braises.remove_at(k)
		_voler(dt)
		if _cendres.is_empty():
			points += 100 * vague
			_vague()
		queue_redraw()

	func _voler(dt: float) -> void:
		for f in _fleurs.duplicate():         # les fleurs tombent et restent un moment au sol
			f.t += dt
			f.p.y = minf(243.0, f.p.y + 60.0 * dt)
			if f.t > 14.0:
				_fleurs.erase(f)

	func demonstration(dt: float) -> void:
		_t += dt
		_voler(dt)
		queue_redraw()

	func _lutin(l: Array, p: Vector2, taille := 2.0) -> void:
		for j in l.size():
			for i in l[j].length():
				var c: String = l[j][i]
				if c != ".":
					draw_rect(Rect2(p + Vector2(i - 4, j - 4) * taille, Vector2.ONE * taille), COULEURS[c])

	func _draw() -> void:
		draw_rect(Rect2(0, 0, 224, 256), Color(0.03, 0.02, 0.06))
		for k in 40:
			draw_rect(Rect2(fposmod(k * 61.8, 224.0), fposmod(k * 37.3 + _t * (4.0 + k % 3 * 5.0), 256.0), 1, 1), Color(1, 1, 1, 0.25 + 0.2 * (k % 3)))
		draw_rect(Rect2(0, 246, 224, 10), Color(0.36, 0.27, 0.24))
		var police := get_theme_default_font()
		for f in _fleurs:
			_lutin(FLEUR, f.p, 1.6)
		if not borne.en_cours:
			var h := HORIZONTAL_ALIGNMENT_CENTER
			draw_string(police, Vector2(0, 74), "POUSSE", h, 224, 34, Color(0.55, 0.85, 0.35))
			draw_string(police, Vector2(0, 106), "1980", h, 224, 30, Color(1.0, 0.62, 0.30))
			_lutin(ROBOT, Vector2(112, 150 + sin(_t * 3.0) * 4.0), 5.0)
			if fmod(_t, 1.2) < 0.8:
				draw_string(police, Vector2(0, 218), "APPUIE SUR E", h, 224, 15, Color.WHITE)
		else:
			for c in _cendres:
				_lutin(CENDRE[c.sorte], c.p + Vector2(0, sin(_t * 5.0 + c.p.x) * 1.0), 1.8)
			for g in _gouttes:
				draw_rect(Rect2(g - Vector2(1, 4), Vector2(2.5, 7)), Color(0.45, 0.80, 1.0))
			for b in _braises:
				draw_rect(Rect2(b - Vector2(2, 3), Vector2(4, 6)), Color(1.0, 0.45, 0.2))
			if _touche <= 0.0 or fmod(_t, 0.2) < 0.1:
				_lutin(ROBOT, Vector2(x, 234), 2.0)
			draw_string(police, Vector2(8, 15), str(points), HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Color(1.0, 0.85, 0.4))
			for k in vies:
				_lutin(ROBOT, Vector2(212 - k * 15, 11), 1.2)
		for j in range(0, 256, 3):            # les lignes du vieil écran
			draw_rect(Rect2(0, j, 224, 1), Color(0, 0, 0, 0.22))
