## Le nom du jeu, dessiné : le second « o » est la planète, et une pousse en sort.
class_name Logo
extends Control

const ENCRE := Color(0.10, 0.09, 0.12)
const CREME := Color(1.0, 0.955, 0.86)
var taille := 118
var pousse := 1.0                        # 0 = la graine dort, 1 = les deux feuilles sont ouvertes
var _police: Font = preload("res://polices/titre.tres")

func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE

func largeur() -> float:
	return _mot("Blo") + _rayon() * 2.0 + taille * 0.07 + _mot("mfall")

func _mot(t: String) -> float: return _police.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, taille).x
func _rayon() -> float: return taille * 0.272

func _draw() -> void:
	var y := taille * 0.92
	var x := _mot("Blo") + taille * 0.035
	var r := _rayon()
	var c := Vector2(x + r, y - r * 0.93)
	for passe in 2:                      # une ombre douce, puis les lettres
		var d := Vector2(0, taille * 0.035) if passe == 0 else Vector2.ZERO
		var encre := Color(ENCRE, 0.45) if passe == 0 else CREME
		draw_string(_police, Vector2(0, y) + d, "Blo", HORIZONTAL_ALIGNMENT_LEFT, -1, taille, encre)
		draw_string(_police, Vector2(x + r * 2.0 + taille * 0.035, y) + d, "mfall", HORIZONTAL_ALIGNMENT_LEFT, -1, taille, encre)
		_planete(c + d, r, passe == 0)

func _planete(c: Vector2, r: float, ombre: bool) -> void:
	if ombre:
		draw_circle(c, r, Color(ENCRE, 0.45), true, -1.0, true)
		return
	var h := c - Vector2(0, r * 0.92)
	var tige := PackedVector2Array()
	for k in 9:
		var u := k / 8.0 * pousse
		tige.append(h + Vector2(sin(u * 2.2) * r * 0.10, -u * r * 0.62))
	draw_polyline(tige, Color(0.56, 0.78, 0.30), r * 0.15, true)
	_feuille(tige[-1], Vector2(0.86, -0.50), r * 0.92 * pousse, Color(0.64, 0.86, 0.34))
	_feuille(tige[-1], Vector2(-0.90, -0.42), r * 0.78 * pousse, Color(0.52, 0.76, 0.28))
	draw_circle(c, r, Color(0.60, 0.44, 0.35), true, -1.0, true)
	var vert := PackedVector2Array()     # l'herbe descend du sommet en vagues
	for k in 33:
		var a := PI + 0.12 + (PI - 0.24) * k / 32.0
		vert.append(c + Vector2(cos(a), sin(a)) * r)
	for k in 25:
		var u := 1.0 - k / 24.0
		var bord := (u * 2.0 - 1.0) * r * 0.985
		vert.append(c + Vector2(bord, -r * 0.12 + sin(u * 15.0) * r * 0.13 * (1.0 - pow(absf(u * 2.0 - 1.0), 6.0))))
	draw_colored_polygon(vert, Color(0.52, 0.76, 0.30))
	draw_circle(c + Vector2(-r * 0.36, r * 0.42), r * 0.13, Color(0.50, 0.35, 0.28), true, -1.0, true)
	draw_circle(c + Vector2(r * 0.30, r * 0.56), r * 0.09, Color(0.50, 0.35, 0.28), true, -1.0, true)
	draw_arc(c, r * 0.80, PI + 0.35, PI + 1.05, 12, Color(1, 1, 1, 0.45), r * 0.11, true)

func _feuille(p: Vector2, sens: Vector2, l: float, couleur: Color) -> void:
	if l < 1.0:
		return
	var s := sens.normalized()
	var n := Vector2(-s.y, s.x)
	var pts := PackedVector2Array()
	for k in 25:
		var u := k / 24.0
		var cote := 1.0 if u < 0.5 else -1.0
		var v := u * 2.0 if u < 0.5 else 2.0 - u * 2.0
		pts.append(p + s * l * v + n * cote * sin(pow(v, 0.8) * PI) * l * 0.30)
	pts.remove_at(24)
	draw_colored_polygon(pts, couleur)
	draw_line(p, p + s * l * 0.72, Color(1, 1, 1, 0.30), l * 0.045, true)
