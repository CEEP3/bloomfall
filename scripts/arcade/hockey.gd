## L'air hockey : premier à 7. Un colon tient l'autre bout, jusqu'à ce qu'un équipier prenne sa place.
class_name Hockey
extends JeuArcade

const L := Vector2(0.66, 1.20)           # demi-largeur, demi-longueur
const PALET := 0.075
const POUSSOIR := 0.115
const CAGE := 0.31
const Y := 0.90
const BUT := 7

var p := Vector2.ZERO                    # le palet
var v := Vector2.ZERO
var m := [Vector2(0, 0.9), Vector2(0, -0.9)]       # les poussoirs : le mien côté +z si je mène la partie
var buts := [0, 0]
var maitre := 0                          # qui calcule la partie (0 : personne)
var rival := 0                           # l'équipier d'en face (0 : un colon)
var nom_colon := "Milo"
var _pause := 0.0
var _envoi := 0.0
var _noeuds: Array[MeshInstance3D] = []
var _teinte := [-1, -1]
var _humeur := 0.0

func preparer() -> void:
	id = "hockey"
	titre = "Air hockey"
	aide = "La souris (ou ZQSD) guide ton poussoir  ·  premier à 7"
	unite = "buts d'avance"
	for k in 3:
		var c := CylinderMesh.new()
		c.top_radius = PALET if k == 2 else POUSSOIR
		c.bottom_radius = c.top_radius
		c.height = 0.025 if k == 2 else 0.05
		c.radial_segments = 28
		var n := piece(c, Color(1.0, 0.30, 0.42) if k == 2 else Color.WHITE, 0.25 if k == 2 else 0.0)
		add_child(n)
		_noeuds.append(n)
		if k < 2:
			var b := SphereMesh.new()
			b.radius = 0.05
			b.height = 0.12
			var poignee := piece(b, Color.WHITE)
			poignee.position.y = 0.05
			n.add_child(poignee)

func moi() -> int: return maxi(1, salle.jeu.equipage.moi)
func cote() -> int: return 0 if maitre == moi() else 1

func debut() -> void:
	if maitre != 0 and maitre != moi() and rival == 0:      # quelqu'un joue contre un colon : je prends la place
		dire(["rejoint"], maitre)
		rival = moi()
	else:
		maitre = moi()
		rival = 0
		nom_colon = Village.PRENOMS.pick_random()
	buts = [0, 0]
	_engager(0)
	_placer_camera()

func _placer_camera() -> void:
	var s := 1.0 if cote() == 0 else -1.0
	oeil = Vector3(0, 3.05, 2.35 * s)
	but = Vector3(0, 0.75, 0.10 * s)

func _engager(a: int) -> void:
	p = Vector2(0, 0.35 if a == 0 else -0.35)
	v = Vector2.ZERO
	_pause = 0.8

func animer(dt: float) -> void:
	var c := cote()
	var s := 1.0 if c == 0 else -1.0
	var voulu: Vector2 = m[c]
	var t := touches()
	if t != Vector2.ZERO:
		voulu += Vector2(t.x, -t.y) * s * 2.6 * dt
	elif Input.get_last_mouse_velocity().length() > 1.0 or _souris:
		_souris = true
		var o := vise(Y)
		voulu = Vector2(o.x, o.z)
	_mener(c, voulu, dt, 9.0)
	_envoi += dt
	if c == 1:                           # l'autre calcule : je lui donne mon poussoir
		p += v * dt
		if _envoi > 0.04:
			_envoi = 0.0
			dire(["poussoir", m[1]], maitre)
	else:
		if rival == 0:
			_colon(dt)
		_calculer(dt)
		if _envoi > 0.045:
			_envoi = 0.0
			dire(["table", p, v, m[0], m[1], buts[0], buts[1], rival])
	_montrer()

var _souris := false

func _mener(k: int, ou: Vector2, dt: float, allure: float) -> void:
	var s := 1.0 if k == 0 else -1.0
	ou.x = clampf(ou.x, -L.x + POUSSOIR, L.x - POUSSOIR)
	ou.y = s * clampf(ou.y * s, POUSSOIR + 0.02, L.y - POUSSOIR)
	m[k] = m[k].move_toward(ou, allure * dt)

## Le colon joue mieux quand on mène, et se trompe un peu : la partie reste serrée.
func _colon(dt: float) -> void:
	_humeur += dt
	var force := clampf(0.55 + 0.09 * (buts[0] - buts[1]), 0.35, 1.1)
	var ou := Vector2(p.x * 0.75 + sin(_humeur * 1.7) * 0.10, -L.y + 0.26)
	if p.y < 0.0 and v.y < 1.2:
		ou = p + Vector2(sin(_humeur * 2.3) * 0.06, -0.05)
	elif v.y < -0.3:
		ou.x = clampf(p.x + v.x * 0.18, -0.4, 0.4)
	_mener(1, ou, dt, 2.5 * force)

func _calculer(dt: float) -> void:
	if _pause > 0.0:
		_pause -= dt
		_avant = m.duplicate()
		return
	var pas := 4
	for n in pas:
		var h := dt / pas
		p += v * h
		v *= 1.0 - 0.28 * h
		if absf(p.x) > L.x - PALET:
			p.x = signf(p.x) * (L.x - PALET)
			v.x = -v.x * 0.92
			_toc(0.3)
		if absf(p.y) > L.y - PALET:
			if absf(p.x) < CAGE:
				if absf(p.y) > L.y + PALET:
					_marquer(1 if p.y > 0.0 else 0)
					return
			else:
				p.y = signf(p.y) * (L.y - PALET)
				v.y = -v.y * 0.92
				_toc(0.3)
		for k in 2:
			var ici: Vector2 = _avant[k].lerp(m[k], (n + 1.0) / pas)
			var e := p - ici
			if e.length() < PALET + POUSSOIR:
				var u := e.normalized() if e.length() > 0.001 else Vector2(0, -1 if k == 0 else 1)
				p = ici + u * (PALET + POUSSOIR)
				var va: Vector2 = (m[k] - _avant[k]) / maxf(dt, 0.001)
				var rel := (v - va).dot(u)
				if rel < 0.0:
					v -= u * rel * 1.85
					_toc(1.0)
				p = p.clamp(-L + Vector2.ONE * PALET, L - Vector2.ONE * PALET)
	v = v.limit_length(4.6)
	_calme = _calme + dt if v.length() < 0.35 or absf(p.y) > L.y - 0.22 else 0.0
	if _calme > 1.1:                         # coincé dans un coin : l'air de la table le ramène vers le milieu
		v += (Vector2(p.x * 0.3, 0.0) - p).normalized() * 2.2 * dt * _calme
	_avant = m.duplicate()

var _avant := [Vector2(0, 0.9), Vector2(0, -0.9)]
var _dernier_toc := 0
var _calme := 0.0

func _toc(f: float) -> void:
	if Time.get_ticks_msec() - _dernier_toc > 70 and v.length() > 0.3:
		_dernier_toc = Time.get_ticks_msec()
		salle.jeu.sons.jouer("coup", linear_to_db(f) - 14.0)

func _marquer(k: int) -> void:
	buts[k] += 1
	salle.jeu.sons.jouer("decouverte" if k == cote() else "casse", -12.0)
	_engager(1 - k)
	if maxi(buts[0], buts[1]) >= BUT:
		dire(["table", p, v, m[0], m[1], buts[0], buts[1], rival])
		_conclure()

func _conclure() -> void:
	var c := cote()
	score = float(buts[c] - buts[1 - c])
	terminer()
	if c == 0:
		dire(["ferme"])
	maitre = 0
	rival = 0

func arreter() -> void:
	if en_cours:
		if cote() == 0:
			dire(["ferme"])
			maitre = 0
			rival = 0
		else:
			dire(["part"], maitre)
			rival = 0

func recevoir(de: int, r: Array) -> void:
	match r[0]:
		"table":
			if maitre == moi() and en_cours:
				return
			maitre = de
			p = r[1]
			v = r[2]
			m[0] = r[3]
			if not (en_cours and cote() == 1):
				m[1] = r[4]
			if en_cours and buts != [r[5], r[6]]:
				salle.jeu.sons.jouer("decouverte" if r[6] > buts[1] else "casse", -12.0)
			buts = [r[5], r[6]]
			rival = r[7]
			if en_cours and maxi(buts[0], buts[1]) >= BUT:
				_conclure()
		"rejoint":
			if maitre == moi() and en_cours and rival == 0:
				rival = de
				buts = [0, 0]
				_engager(1)
				salle.jeu._message("%s prend la place de %s. On repart de zéro !" % [salle.jeu.equipage.prenom(de), nom_colon], 4.0)
		"poussoir":
			if maitre == moi() and de == rival:
				_mener(1, r[1], 0.05, 20.0)
		"part":
			if maitre == moi() and de == rival:
				rival = 0
		"ferme":
			if de == maitre:
				if en_cours and cote() == 1:
					score = 0.0
					terminer()
				maitre = 0
				rival = 0

func regarder(dt: float) -> void:
	if maitre != 0:
		p += v * dt
	_montrer()

func _montrer() -> void:
	for k in 3:
		var q: Vector2 = p if k == 2 else m[k]
		_noeuds[k].position = Vector3(q.x, Y + (0.012 if k == 2 else 0.025), q.y)
	var e: Equipage = salle.jeu.equipage
	for k in 2:
		var j := maitre if k == 0 else rival
		var c: Color = (Equipage.COULEURS[e.couleur] if j == moi() and not e.actif() else e.teinte(j)) if j > 0 else Color(0.36, 0.70, 0.68)
		_noeuds[k].material_override.albedo_color = c

func entete() -> String:
	var c := cote()
	var autre: int = rival if c == 0 else maitre
	return "Toi  %d  -  %d  %s" % [buts[c], buts[1 - c], salle.jeu.equipage.prenom(autre) if autre > 0 else nom_colon]

func resultat() -> String:
	return "Gagné avec %d but%s d'avance !" % [int(score), "s" if score > 1.0 else ""] if score > 0.0 else ("Partie interrompue." if score == 0.0 else "Perdu de %d. On remet ça ?" % int(-score))

func valeur() -> float: return clampf(score / 6.0, 0.0, 1.0)
