## Pousse, le robot jardinier du Semeur. Chaque partie sert : le corps est une citerne, un bras porte la lance, l'autre
## une pince à trois doigts ; de larges pieds ronds pour ne pas écraser les pousses ; une petite serre sur la tête.
## Chaque morceau est écrit à part, son articulation en (0, 0, 0), le nez vers -z. Lancer comme outils/fabrique.gd.
extends SceneTree

const A := preload("res://outils/atelier.gd")
const CREME := Color(0.97, 0.95, 0.89)
const ACIER := Color(0.46, 0.50, 0.56)
const CUIVRE := Color(0.95, 0.66, 0.42)
var a: A

func _init() -> void:
	for nom in ["corps", "tete", "germe", "bras", "lance", "pince", "jambe"]:
		a = A.new()
		a.ombre_sol = false
		a.base = Transform3D(Basis(Vector3.UP, PI), Vector3.ZERO)      # dessiné face à +z, retourné vers -z
		call("_" + nom)
		a.ecrire("pousse_" + nom)
	quit()

## Le corps : 0 = les hanches. Une citerne ventrue ; le hublot (l'eau) est posé par le jeu en (0, 0.36, -0.44).
func _corps() -> void:
	a.tour([Vector2(0.0, -0.10), Vector2(0.24, -0.09), Vector2(0.33, -0.03), Vector2(0.34, 0.04)], Vector3.ZERO, A.METAL, ACIER, 3.0, 28)
	a.tour([Vector2(0.33, 0.03), Vector2(0.43, 0.12), Vector2(0.475, 0.27), Vector2(0.47, 0.42), Vector2(0.42, 0.58), Vector2(0.33, 0.70), Vector2(0.24, 0.75)], Vector3.ZERO, A.UNIE, CREME, 3.0, 36)
	a.tour([Vector2(0.415, 0.10), Vector2(0.45, 0.095), Vector2(0.475, 0.15), Vector2(0.455, 0.17)], Vector3.ZERO, A.UNIE, A.ORANGE, 3.0, 36)
	a.tour([Vector2(0.24, 0.73), Vector2(0.27, 0.76), Vector2(0.27, 0.80), Vector2(0.20, 0.82)], Vector3.ZERO, A.METAL, ACIER, 3.0, 24)
	for k in 3:                                                     # le cou annelé
		a.tour([Vector2(0.13, 0.80 + k * 0.045), Vector2(0.165, 0.82 + k * 0.045), Vector2(0.13, 0.845 + k * 0.045)], Vector3.ZERO, A.UNIE, A.SOMBRE, 3.0, 18)
	# Le cadre du hublot de la citerne et ses graduations.
	a.tour([Vector2(0.165, -0.06), Vector2(0.235, -0.05), Vector2(0.24, 0.02), Vector2(0.22, 0.045), Vector2(0.18, 0.045), Vector2(0.165, 0.02)], Vector3(0, 0.36, 0.445), A.UNIE, A.ORANGE, 3.0, 28, Vector3(90, 0, 0))
	for k in 6:
		a.boule(Vector3.ONE * 0.013, Vector3(cos(k * TAU / 6.0 + 0.5) * 0.205, 0.36 + sin(k * TAU / 6.0 + 0.5) * 0.205, 0.487), A.UNIE, A.SOMBRE, 3.0, 6)
	for s in [-1.0, 1.0]:                                           # les épaules
		a.tour([Vector2(0.14, -0.06), Vector2(0.14, 0.05), Vector2(0.115, 0.09), Vector2(0.0, 0.10)], Vector3(s * 0.40, 0.53, 0), A.UNIE, A.ORANGE, 3.0, 20, Vector3(0, 0, -s * 78))
	# Le sac à dos : la boîte à graines, ses tiroirs, une pousse en pot et la bouche de remplissage.
	a.rond(Vector3(0.56, 0.50, 0.26), 0.09, Vector3(0, 0.40, -0.48), A.UNIE, A.TURQUOISE, 3.0)
	for y in [0.27, 0.41]:
		a.rond(Vector3(0.44, 0.115, 0.05), 0.025, Vector3(0, y, -0.605), A.UNIE, CREME, 3.0)
		a.rond(Vector3(0.12, 0.028, 0.03), 0.012, Vector3(0, y, -0.64), A.UNIE, A.SOMBRE, 3.0)
	a.tour([Vector2(0.075, 0.0), Vector2(0.10, 0.11), Vector2(0.08, 0.11)], Vector3(-0.15, 0.64, -0.48), A.UNIE, CUIVRE, 0.0, 14)
	for k in 5:
		a.feuille(Vector3(-0.15, 0.72, -0.48), Vector3(cos(k * 1.26) * 0.6, 1, sin(k * 1.26) * 0.6), 0.17, 0.06, Color(0.45, 0.72, 0.25), 0.3)
	a.tour([Vector2(0.065, 0.0), Vector2(0.065, 0.07), Vector2(0.085, 0.08), Vector2(0.085, 0.11), Vector2(0, 0.12)], Vector3(0.15, 0.64, -0.48), A.UNIE, Color(0.30, 0.62, 0.88), 3.0, 14)
	# Le tuyau, de la citerne à l'épaule de la lance (à droite du robot : -x ici).
	a.tuyau([Vector3(-0.20, 0.46, -0.58), Vector3(-0.40, 0.54, -0.50), Vector3(-0.54, 0.66, -0.28), Vector3(-0.53, 0.66, -0.08), Vector3(-0.50, 0.56, 0.0)], 0.032, A.UNIE, A.SOMBRE, 3.0, 8)

## La tête : 0 = le haut du cou. L'écran du visage est posé par le jeu en (0, 0.26, -0.325).
func _tete() -> void:
	a.rond(Vector3(0.86, 0.54, 0.62), 0.24, Vector3(0, 0.27, 0), A.UNIE, CREME, 3.0)
	a.rond(Vector3(0.68, 0.37, 0.12), 0.055, Vector3(0, 0.26, 0.275), A.UNIE, Color(0.10, 0.13, 0.17), 3.0)
	a.tour([Vector2(0.20, 0.50), Vector2(0.235, 0.52), Vector2(0.235, 0.565), Vector2(0.20, 0.58)], Vector3.ZERO, A.UNIE, A.ORANGE, 3.0, 26)
	a.tour([Vector2(0.20, 0.565), Vector2(0, 0.59)], Vector3.ZERO, A.TERRE, Color.WHITE, 0.0, 20)
	for s in [-1.0, 1.0]:                                           # les oreilles : deux petits haut-parleurs et une antenne
		a.tour([Vector2(0.135, -0.05), Vector2(0.135, 0.0), Vector2(0.12, 0.055), Vector2(0.07, 0.08), Vector2(0.0, 0.085)], Vector3(s * 0.43, 0.27, 0), A.UNIE, A.ORANGE, 3.0, 22, Vector3(0, 0, -s * 90))
		a.tour([Vector2(0.0, 0.0), Vector2(0.05, 0.0), Vector2(0.05, 0.012), Vector2(0, 0.02)], Vector3(s * 0.51, 0.27, 0), A.UNIE, A.SOMBRE, 3.0, 14, Vector3(0, 0, -s * 90))
	a.tuyau([Vector3(0.45, 0.36, -0.02), Vector3(0.49, 0.66, -0.06)], 0.012, A.UNIE, A.SOMBRE, 3.0, 5)
	a.boule(Vector3.ONE * 0.034, Vector3(0.49, 0.68, -0.06), A.UNIE, Color(1.0, 0.45, 0.2), 2.0, 10)
	var bulle := []                                                 # la petite serre
	for k in 8:
		var u := k / 7.0 * PI * 0.5
		bulle.append(Vector2(0.215 * cos(u) if k < 7 else 0.0, 0.575 + 0.16 * minf(1.0, k / 2.0) + 0.20 * sin(u)))
	a.tour(bulle, Vector3.ZERO, A.UNIE, Color.WHITE, 0.0, 26, Vector3.ZERO, 0, 360, true)

## La pousse verte : 0 = la terre de la petite serre.
func _germe() -> void:
	a.tuyau([Vector3.ZERO, Vector3(0.01, 0.07, 0.01), Vector3(0.0, 0.15, 0.0)], 0.014, A.UNIE, Color(0.50, 0.74, 0.25), 0.0, 8)
	a.feuille(Vector3(0, 0.145, 0), Vector3(1, 0.75, 0.15), 0.17, 0.105, Color(0.50, 0.82, 0.28), 0.35)
	a.feuille(Vector3(0, 0.145, 0), Vector3(-1, 0.85, 0.1), 0.17, 0.105, Color(0.56, 0.86, 0.30), 0.35)
	a.feuille(Vector3(0, 0.08, 0), Vector3(0.2, 0.7, 1), 0.10, 0.06, Color(0.46, 0.76, 0.26), 0.35)

## Le haut d'un bras : de l'épaule (0) au coude (0, 0, -0.34).
func _bras() -> void:
	a.boule(Vector3.ONE * 0.105, Vector3.ZERO, A.UNIE, A.SOMBRE, 3.0, 16)
	a.tuyau([Vector3(0, 0, 0.05), Vector3(0, 0, 0.32)], 0.055, A.METAL, ACIER, 3.0, 12)
	a.tuyau([Vector3(0, 0, 0.12), Vector3(0, 0, 0.24)], 0.078, A.UNIE, CREME, 3.0, 14)
	a.boule(Vector3.ONE * 0.085, Vector3(0, 0, 0.34), A.UNIE, A.SOMBRE, 3.0, 14)

## L'avant-bras droit : la lance d'arrosage et sa pomme de cuivre, bout en (0, 0, -0.62).
func _lance() -> void:
	a.tour([Vector2(0.06, 0.03), Vector2(0.105, 0.08), Vector2(0.115, 0.22), Vector2(0.085, 0.32), Vector2(0.05, 0.34)], Vector3.ZERO, A.UNIE, CREME, 3.0, 20, Vector3(90, 0, 0))
	a.tour([Vector2(0.117, 0.13), Vector2(0.122, 0.14), Vector2(0.122, 0.19), Vector2(0.115, 0.20)], Vector3.ZERO, A.UNIE, A.ORANGE, 3.0, 20, Vector3(90, 0, 0))
	a.tour([Vector2(0.036, 0.32), Vector2(0.036, 0.46), Vector2(0.055, 0.50), Vector2(0.115, 0.575), Vector2(0.125, 0.61), Vector2(0.115, 0.625), Vector2(0.0, 0.645)], Vector3.ZERO, A.METAL, CUIVRE, 3.0, 22, Vector3(90, 0, 0))
	for k in 12:
		var r := 0.085 if k < 8 else 0.04
		a.boule(Vector3.ONE * 0.011, Vector3(cos(k * TAU / (8 if k < 8 else 4)) * r, sin(k * TAU / (8 if k < 8 else 4)) * r, 0.633), A.UNIE, A.SOMBRE, 0.0, 6)
	a.tuyau([Vector3(0, 0.03, -0.02), Vector3(0, 0.15, 0.05), Vector3(0, 0.15, 0.25), Vector3(0, 0.06, 0.38)], 0.022, A.UNIE, A.SOMBRE, 3.0, 8)

## L'avant-bras gauche : la pince à trois doigts, pour planter.
func _pince() -> void:
	a.tour([Vector2(0.06, 0.03), Vector2(0.10, 0.08), Vector2(0.11, 0.24), Vector2(0.085, 0.33), Vector2(0.0, 0.35)], Vector3.ZERO, A.UNIE, CREME, 3.0, 20, Vector3(90, 0, 0))
	a.tour([Vector2(0.111, 0.13), Vector2(0.117, 0.14), Vector2(0.117, 0.19), Vector2(0.11, 0.20)], Vector3.ZERO, A.UNIE, A.TURQUOISE, 3.0, 20, Vector3(90, 0, 0))
	for k in 3:
		var u := k * TAU / 3.0 + PI / 2.0
		var d := Vector3(cos(u), sin(u), 0)
		a.tuyau([d * 0.05 + Vector3(0, 0, 0.32), d * 0.125 + Vector3(0, 0, 0.40), d * 0.115 + Vector3(0, 0, 0.48)], 0.028, A.UNIE, A.SOMBRE, 3.0, 8)
		a.boule(Vector3(0.036, 0.036, 0.055), d * 0.095 + Vector3(0, 0, 0.52), A.UNIE, A.ORANGE, 3.0, 10)
		a.boule(Vector3.ONE * 0.036, d * 0.125 + Vector3(0, 0, 0.40), A.UNIE, ACIER, 3.0, 10)

## La jambe : de la hanche (0) au sol (0, -0.60, 0). Un vérin et un large pied rond à semelle souple.
func _jambe() -> void:
	a.boule(Vector3.ONE * 0.10, Vector3.ZERO, A.UNIE, A.SOMBRE, 3.0, 14)
	a.tuyau([Vector3(0, -0.02, 0), Vector3(0, -0.42, 0)], 0.052, A.METAL, ACIER, 3.0, 12)
	a.tour([Vector2(0.06, -0.36), Vector2(0.105, -0.34), Vector2(0.112, -0.22), Vector2(0.085, -0.13), Vector2(0.05, -0.12)], Vector3.ZERO, A.UNIE, CREME, 3.0, 18)
	a.base = a.base * Transform3D(Basis.from_scale(Vector3(1.0, 1.0, 1.22)), Vector3(0, 0, 0.03))
	a.tour([Vector2(0.0, -0.61), Vector2(0.19, -0.60), Vector2(0.215, -0.565), Vector2(0.205, -0.53)], Vector3.ZERO, A.UNIE, A.SOMBRE, 0.0, 24)
	a.tour([Vector2(0.205, -0.54), Vector2(0.195, -0.47), Vector2(0.14, -0.41), Vector2(0.07, -0.385), Vector2(0, -0.38)], Vector3.ZERO, A.UNIE, A.ORANGE, 3.0, 24)
