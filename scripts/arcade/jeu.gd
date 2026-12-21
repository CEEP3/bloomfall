## Ce que tous les jeux de la salle ont en commun : une partie, un score, une caméra, une phrase d'aide.
class_name JeuArcade
extends Node3D

var salle                                # Salle
var id := ""
var titre := ""
var aide := ""
var unite := "points"
var petit := false                       # true : le meilleur score est le plus petit (un temps)
var en_cours := false
var fini := false
var score := 0.0
var oeil := Vector3(0, 3, 3)
var but := Vector3.ZERO

func commencer() -> void:
	en_cours = true
	fini = false
	score = 0.0
	debut()

func debut() -> void: pass
func animer(_dt: float) -> void: pass
func regarder(_dt: float) -> void: pass    # la partie des autres, quand on ne joue pas
func arreter() -> void: pass
func appui(_presse: bool) -> void: pass
func recevoir(_de: int, _v: Array) -> void: pass
func entete() -> String: return ""
func resultat() -> String: return "%s %s" % [ecrire(score), unite]
func ecrire(x: float) -> String: return str(int(x))
## Entre 0 et 1 : une partie ratée, une partie magnifique.
func valeur() -> float: return 0.0

func terminer() -> void:
	en_cours = false
	fini = true
	salle.partie_finie(self)

func dire(v: Array, a := 0) -> void:
	salle.jeu.equipage.envoyer("jeu", [id, v], a)

## Où la souris touche le plan horizontal y = h de ce jeu.
func vise(h: float) -> Vector3:
	var c: Camera3D = salle.jeu.camera
	var s := get_viewport().get_mouse_position()
	var o := to_local(c.project_ray_origin(s))
	var d := (to_local(c.project_ray_origin(s) + c.project_ray_normal(s)) - o).normalized()
	return o + d * ((h - o.y) / d.y) if absf(d.y) > 0.001 else o

func touches() -> Vector2:
	return Vector2(salle.jeu._touche(KEY_D, KEY_RIGHT) - salle.jeu._touche(KEY_A, KEY_LEFT), salle.jeu._touche(KEY_W, KEY_UP) - salle.jeu._touche(KEY_S, KEY_DOWN))

static func piece(forme: Mesh, c: Color, lueur := 0.0) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if lueur > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = lueur
	n.mesh = forme
	n.material_override = m
	return n
