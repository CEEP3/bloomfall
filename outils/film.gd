## Le réalisateur : il joue tout seul des scènes choisies, pour filmer ou photographier le jeu (voir outils/film.sh).
##   godot --write-movie scene.avi --fixed-fps 30 -s outils/film.gd -- <scène>     ou     -- photo <scène> <image.png>
extends SceneTree

const IPS := 30.0
var j                                    # main.gd
var e: Economie
var chaque := Callable()                 # à chaque image : (dt, temps depuis le début du plan)
var _t := 0.0

func _init() -> void: _tourner.call_deferred()

func _process(dt: float) -> bool:
	_t += dt
	if chaque.is_valid() and j and is_instance_valid(j) and j.is_inside_tree():
		chaque.call(dt, _t)
	return false

func attend(s: float) -> void:
	for k in int(s * IPS):
		await process_frame

func plan(f: Callable) -> void:
	_t = 0.0
	chaque = f

func touche(k: Key, oui: bool) -> void:
	var i := InputEventKey.new()
	i.physical_keycode = k
	i.keycode = k
	i.pressed = oui
	Input.parse_input_event(i)

func tape(k: Key) -> void:
	touche(k, true)
	await attend(0.1)
	touche(k, false)

func ouvrir() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	for k in 4:
		await process_frame
	j = current_scene
	e = j.eco
	j.qualite_auto = false
	j.qualite = 2
	j._appliquer_qualite()

## Cache les lueurs qui guident le joueur : elles barreraient la caméra.
func sans_lueurs() -> void:
	for n: MultiMeshInstance3D in [j.rayons, j.ambres]:
		n.multimesh.visible_instance_count = 0

## Entre dans la partie posée dans user://sauvegarde2.dat.
func continuer() -> void:
	await ouvrir()
	j.accueil.choisi.emit("continuer")
	get_nodes_in_group("message").map(func(m): m.queue_free())
	j.recit.voile = 0.0
	j.retour = ""
	e.seve = 5e7
	j.heure = 200.0
	e.nouvelles.clear()
	e.decouvertes = {}
	for q in ["epaisse", "glace", "arche", "garage", "salle", "village", "recyclage", "rocher", "vestige", "vert10", "vert50"]:
		e.decouvertes[q] = true
	e.histoire.signal_recu = true
	sans_lueurs()
	e.conduire(-1)
	e.gare = -1
	j._monter()
	await attend(0.4)

## Une caméra libre, sans interface. f(t) -> [œil, but, haut, zoom du ciel]
func camera(f: Callable, duree := 60.0) -> void:
	j.recit.jouer([{"duree": duree, "sans_bandes": true, "camera": func(t: float, _u: float) -> Array: return f.call(t)}] as Array[Dictionary])
	j.recit.part = 1.0

func coupe() -> void: j.recit.finir()

func sol(d: Vector3, h := 0.0) -> Vector3: return Globe.point(d) + d * h
func pas(d: Vector3, vers: Vector3, m: float) -> Vector3: return Globe.avancer(d, vers - d * d.dot(vers), m)

## Tourne autour d'un lieu : rayon, hauteur, angles de départ et d'arrivée (degrés).
func ronde(c: Vector3, r: float, h: float, a0: float, a1: float, duree: float, vise := 2.0) -> Callable:
	var x := Globe.tangente(c)
	return func(t: float) -> Array:
		var a := deg_to_rad(lerpf(a0, a1, smoothstep(0.0, 1.0, t / duree)))
		var o := pas(c, x.rotated(c, a), r)
		return [o * maxf(sol(c, h).length(), sol(o, 1.5).length()), sol(c, vise), c, 24.0]

func _tourner() -> void:
	var args := OS.get_cmdline_user_args()
	var photo := args[0] == "photo"
	await call("_" + args[1 if photo else 0])
	if photo:
		await process_frame
		root.get_texture().get_image().save_png(args[2])
	quit()

# --- Les scènes ---------------------------------------------------------------------------------------------------------------

## De l'écran d'accueil au premier coup d'arrosoir.
func _intro() -> void:
	await ouvrir()
	await attend(5.5)
	j.accueil.choisi.emit("neuve")
	while not j.pont.ouverte:
		await process_frame
	get_nodes_in_group("message").map(func(m): m.queue_free())
	await attend(1.2)
	j.pont.vers_meuble = "dormeurs"
	await attend(3.4)
	get_nodes_in_group("message").map(func(m): m.queue_free())
	j._utiliser_pont("capsule")
	await attend(4.0)
	while j.recit.actif:
		await process_frame
	await attend(1.5)
	await _arrose_un_peu(9.0)

func _arrose_un_peu(s: float) -> void:
	e.niveaux.debit = 4
	e.niveaux.reservoir = 6
	e.reserve = e.capacite()
	j.clic = true
	touche(KEY_W, true)
	plan(func(dt: float, t: float):
		j.clic = true
		j.avant = j.avant.rotated(j.ici, sin(t * 0.9) * 0.55 * dt)
		e._grand_pas(dt * 5.0))
	await attend(s)
	touche(KEY_W, false)
	j.clic = false
	chaque = Callable()

## Arroser la cendre en faisant le tour : le vert gagne sous nos yeux.
func _arroser() -> void:
	await _debut()
	sans_lueurs()
	for q in ["epaisse", "glace", "rocher", "vestige"]:
		e.decouvertes[q] = true
	for k in 400:                                    # un terrain tout simple, sans rocher ni croûte
		var d := pas(Economie.BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 45.0 + k * 0.4)
		if Globe.autour(d, 17.0).keys().all(func(n): return e.terrain[Economie.bloc_de(n)] == 0):
			j.ici = d
			break
	j.avant = Globe.tangente(j.ici)
	j.regard = j.avant
	j.zoom = 14.0
	j.zoom_voulu = 21.0
	j.inclinaison = 60.0
	e.niveaux.rayon = 1
	e.niveaux.debit = 5
	e.niveaux.vitesse = 4
	touche(KEY_W, true)
	plan(func(dt: float, t: float):
		j.clic = t > 0.6
		e.reserve = e.capacite() * (1.0 - t * 0.05)
		j.avant = j.avant.rotated(j.ici, 0.62 * dt)
		e._grand_pas(dt * 26.0))
	await attend(13.0)
	touche(KEY_W, false)
	plan(func(dt: float, _t2: float):
		j.clic = false
		e._grand_pas(dt * 26.0))
	await attend(2.0)

func _debut() -> void:
	await ouvrir()
	j.accueil.visible = false
	j.scenes.quitter_accueil()
	j.recit.finir()
	j.heure = 200.0
	e.total_seve = 20.0
	e.seve = 60.0
	await attend(0.3)

## Par les yeux de Pousse.
func _yeux() -> void:
	await continuer()
	j.ici = pas(Economie.BASE, Vector3(-0.7, 0, 0.7), 36.0)
	j.premiere = true
	j.tangage = -9.0
	touche(KEY_W, true)
	plan(func(dt: float, t: float):
		j.clic = t > 1.5 and t < 6.0
		e.reserve = e.capacite()
		j.avant = j.avant.rotated(j.ici, 0.30 * sin(t * 0.7) * dt)
		j.tangage = -9.0 + 4.0 * sin(t * 0.6))
	await attend(8.0)

## La nature revient en accéléré, au même endroit.
func _pousse() -> void:
	await _debut()
	var c := pas(Economie.BASE, Vector3(0.2, 0, -1), 95.0)
	j.ici = pas(c, Vector3(1, 0, 0), 6.0)
	j.regard = (c - j.ici * j.ici.dot(c)).normalized()
	var especes := [0, 0, 1, 2, 0, 3, 1, 2, 0, 4, 2, 1, 0, 3, 2, 0, 1, 2, 3, 0, 2, 0, 1, 4, 0, 2, 3, 0]
	sans_lueurs()
	camera(ronde(c, 21.0, 7.5, 20.0, 75.0, 12.0, 1.6))
	var fait := [0]
	plan(func(dt: float, t: float):
		j.vie_montree = smoothstep(2.0, 9.0, t)
		var r := 26.0 * smoothstep(0.3, 6.0, t)
		if t < 6.4:
			for i in Globe.autour(c, r):
				e._mouiller(i, 1.0)
		e._grand_pas(dt * 60.0)
		while fait[0] < especes.size() and t > 3.4 + fait[0] * 0.17:
			var k: int = fait[0]
			e.plantes.append({"e": especes[k], "d": pas(c, Globe.tangente(c).rotated(c, k * 2.4), 3.0 + 3.1 * sqrt(k)), "age": 0.0, "cadeau": true})
			fait[0] += 1
		e._grandir(dt * 70.0))
	await attend(12.0)

## Le campement, de la capsule solitaire au vrai petit centre.
func _campement() -> void:
	await continuer()
	e.plantes = e.plantes.filter(func(p): return Globe.distance(p.d, Economie.place()) > 24.0 or p.e < 2)
	e.plantes_changees = true
	e.modules = 0
	e.garage = false
	e.achetes = 0
	e.salle = false
	e.arche.construite = false
	j._grandir()
	j.ici = pas(Economie.place(), Vector3(0.3, 0, 1), 3.2)
	j.regard = Vector3(0, 0, -1)
	camera(ronde(Economie.place(), 31.0, 15.0, 60.0, 130.0, 12.0, 2.5))
	var suite := [[1.4, func(): e.garage = true], [2.4, func(): e.modules = 1], [3.3, func(): e.arche.construite = true], [4.2, func():
		e.modules = 2
		e.achetes = 4], [5.1, func(): e.salle = true], [6.0, func(): e.modules = 3], [6.9, func():
		e.modules = 4
		e.achetes = 8], [7.8, func(): e.modules = 5]]
	plan(func(_dt: float, t: float):
		while not suite.is_empty() and t > suite[0][0]:
			suite.pop_front()[1].call()
			j._grandir()
			j.sons.jouer("colons" if suite.is_empty() else "foret", -9.0))
	await attend(12.0)

## Les véhicules, l'un après l'autre.
func _vehicules() -> void:
	await continuer()
	e.garage = true
	e.achetes = 10
	j.inclinaison = 66.0
	for f in [[0, 2.2], [2, 2.4], [3, 2.6], [4, 2.8], [6, 2.6], [8, 2.8], [9, 4.0]]:
		e.conduire(f[0])
		j._monter()
		j.ici = pas(Economie.BASE, Vector3(1, 0, -0.6), 74.0 + 9.0 * f[0])
		j.avant = Globe.tangente(j.ici).rotated(j.ici, 0.6 + f[0])
		j.regard = j.avant.rotated(j.ici, 0.5)
		j.zoom = 15.0 + f[0] * 0.8 if f[0] < 9 else 27.0
		j.zoom_voulu = j.zoom
		touche(KEY_W, true)
		plan(func(dt: float, t: float):
			e.reserve = e.capacite()
			j.clic = f[0] in [3, 9] or t > 1.0 and f[0] == 8
			j.avant = j.avant.rotated(j.ici, 0.42 * sin(t * 1.1 + f[0]) * dt)
			e._grand_pas(dt * 6.0))
		await attend(f[1])
	touche(KEY_W, false)

func _village_a_voir() -> Village:
	var res: Village = e.villages[0]
	for v in e.villages:
		if v.habitants > res.habitants:
			res = v
	return res

## Un village, en fin de journée.
func _village() -> void:
	await continuer()
	var v := _village_a_voir()
	j.ici = pas(v.centre, Globe.tangente(v.centre), 9.0)
	j.regard = (v.centre - j.ici * j.ici.dot(v.centre)).normalized()
	j.heure = 250.0
	camera(ronde(v.centre, 27.0, 9.0, 10.0, 80.0, 13.0, 2.2))
	plan(func(_dt: float, t: float): j.heure = 250.0 if t < 5.0 else lerpf(655.0, 722.0, smoothstep(5.0, 10.0, t)))
	await attend(13.0)

## Les animaux reviennent.
func _animaux() -> void:
	await continuer()
	for k in 8:
		e.arche.etats[k].etat = Arche.LIBRE
	var c := pas(Economie.BASE, Vector3(-1, 0, 0.7), 48.0)
	j.ici = c
	j.regard = Globe.tangente(c)
	for k in 90:
		j.faune.animer(c, true, 0.1)
	for k in 8:
		for n in j.faune._betes[k].size():
			var b: Dictionary = j.faune._betes[k][n]
			b.d = pas(c, Globe.tangente(c).rotated(c, k * 0.8 + n * 1.9), 4.0 + n * 1.6 + k * 0.4)
			b.but = pas(b.d, Globe.tangente(c).rotated(c, n * 2.0), 5.0)
			b.pause = 0.0 if n % 2 else 2.0
	camera(ronde(c, 13.0, 4.6, 0.0, 70.0, 10.0, 1.0))
	await attend(10.0)

## La salle d'arcade : un bout de chaque jeu.
func _arcade() -> void:
	await continuer()
	e.salle = true
	e.jeux = ["hockey", "course", "borne"]
	e.records = {"tir": [["Nina", 212.0], ["Tom", 171.0]], "hockey": [["Tom", 5.0]], "course": [["Nina", 38.4]], "borne": [["Tom", 1840.0]]}
	seed(11)
	j.salle.entrer(0, 0.0, [])
	await attend(2.6)
	for f in [["tir", 4.6], ["hockey", 5.0], ["course", 5.6], ["borne", 4.6]]:
		j.salle.utiliser(f[0])
		var g: JeuArcade = j.salle.actuel
		if f[0] == "course":
			g.temps = -0.4
		if f[0] == "tir":
			for k in 120:
				g.animer(0.033)
			g.temps = 38.0
		plan(func(dt: float, t: float): call("_joue_" + f[0], g, dt, t))
		await attend(f[1])
		chaque = Callable()
		j.salle.arreter()

func _joue_tir(g: Tir, _dt: float, t: float) -> void:
	if g._delai <= 0.0 and fmod(t, 0.42) < 0.05:
		var bons := g._pots.filter(func(p): return p.t < 0.0 and p.sorte < 2 and absf(p.x) < 1.6)
		if not bons.is_empty():
			var p: Dictionary = bons.pick_random()
			g._delai = 0.26
			var n := MeshInstance3D.new()
			var b := SphereMesh.new()
			b.radius = 0.03
			b.height = 0.075
			n.mesh = b
			n.material_override = JeuArcade.piece(b, Color(0.95, 0.82, 0.50), 0.3).material_override
			g.add_child(n)
			Interieur.sur_couche(n)
			g._graines.append({"n": n, "de": Vector3(0.25, 1.2, 3.2), "a": Vector3(p.x, Tir.ETAGES[p.etage][0] + 0.2, Tir.Z), "t": 0.0, "pot": p})

func _tir() -> void:
	await continuer()
	e.salle = true
	seed(5)
	j.salle.entrer(0, 0.0, [])
	j.salle.utiliser("tir")
	var g: JeuArcade = j.salle.actuel
	for k in 120:
		g.animer(0.033)
	g.temps = 38.0
	await attend(1.0)
	plan(func(dt: float, t: float): _joue_tir(g, dt, t))
	await attend(5.4)

func _joue_hockey(g: Hockey, dt: float, t: float) -> void:
	g._souris = false
	var ou := Vector2(g.p.x + sin(t * 2.0) * 0.05, 0.92)
	if g.p.y > 0.0 and g.v.y > -0.8:
		ou = g.p + Vector2(sin(t * 3.1) * 0.05, 0.03)
	g._mener(0, ou, dt, 4.6)

func _joue_course(g: Course, dt: float, _t2: float) -> void:
	var a := g._la_mienne()
	if g.temps > 0.0 and not a.is_empty():
		var i := posmod(int(a.avance) + 5, g._ligne.size())
		g._rouler(a, (g._ligne[i] - a.p).normalized(), dt)
		a.v += 0.8 * dt

func _joue_borne(g: BorneRetro, _dt: float, _t2: float) -> void:
	var x := g._ecran
	x.tire = true
	if not x._cendres.is_empty():
		x.x = move_toward(x.x, x._cendres[-1].p.x + x._sens * 14.0, 2.6)

## À plusieurs : sur le pont du Semeur, puis sur la planète.
func _ensemble() -> void:
	await continuer()
	var q: Equipage = j.equipage
	q.moi = 1
	q.nom = "Pousse"
	q.couleur = 0
	q.code = "LUNE"
	q.gens = {1: {"nom": "Pousse", "couleur": 0}, 2: {"nom": "Nina", "couleur": 1}, 3: {"nom": "Tom", "couleur": 2}, 4: {"nom": "Lou", "couleur": 3}}
	j.entrer_au_pont()
	j.recit.voile = 0.0
	plan(func(_dt: float, t: float):
		for k in 3:
			var a := t * (0.5 + 0.13 * k) + k * 2.1
			q.places[k + 2] = [Equipage.PONT, Vector3(cos(a) * (2.6 + 0.4 * k), 0, sin(a) * 1.8 + 0.4), Vector3(-sin(a), 0, cos(a)).normalized(), 1.6, 0.0, -1, 1.0]
		if t > 2.0 and t < 2.05:
			j.salut_de(3))
	await attend(5.0)
	j.pont.quitter()
	j._afficher_pont()
	get_nodes_in_group("message").map(func(m): m.queue_free())
	chaque = Callable()
	var c := Vector3.ZERO
	for k in 600:
		var d := pas(Economie.BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 60.0 + k * 0.3)
		if Globe.autour(d, 26.0).keys().all(func(n): return e.terrain[Economie.bloc_de(n)] < Economie.GLACE and e.vie[n] < 0.05):
			c = d
			break
	var x := Globe.tangente(c)
	var cote := x.cross(c)
	j.ici = pas(c, x, -6.0)
	j.vie_montree = 0.55
	q.moi = 9                                        # personne : les quatre robots sont tous des équipiers
	e.niveaux.rayon = 1
	var place := func(t: float, k: int) -> Vector3: return pas(pas(c, x, -17.0 + t * 3.1 + [0.6, -0.4, 0.9, -0.8][k]), cote, [-6.3, -2.1, 2.1, 6.3][k] + sin(t * 1.3 + k * 1.7) * 0.35)
	camera(func(t: float) -> Array:
		var devant := pas(c, x, -17.0 + t * 3.1 + 11.5 - t * 0.25)
		var o := pas(devant, cote, 4.5 - t * 0.9)
		return [sol(o, 3.4 + t * 0.35), sol(pas(c, x, -17.0 + t * 3.1), 0.9), c, 22.0])
	plan(func(dt: float, t: float):
		j.pousse.visible = false
		for k in 4:
			var d: Vector3 = place.call(t, k)
			var r := (x - d * d.dot(x)).normalized()
			q.places[k + 1] = [Equipage.DEHORS, d, r, 3.1, 1.0, -1, 0.8]
			e.verser(pas(d, r, e.devant_pour(-1)), e.rayon_pour(-1), 3.0 * dt, true, false)
		e._grand_pas(dt * 34.0))
	await attend(8.5)
	q.quitter()

## La planète, vue de l'espace, qui reverdit.
func _espace() -> void:
	await continuer()
	j._ouvrir_espace()
	j.zoom = 700.0
	j.zoom_voulu = 640.0
	j._tourner_planete(Vector2(-210.0, 60.0))
	j.btn_retour.visible = false
	plan(func(dt: float, t: float):
		j.btn_retour.visible = false
		j.repere_qg.visible = false
		j._tourner_planete(Vector2(38.0 * dt, 0))
		if t < 6.5:
			for n in 11:
				var g := randf() * TAU
				var d := pas(Economie.BASE, Vector3(cos(g), 0, sin(g)), 50.0 + t * 68.0 * sqrt(randf()))
				if e.sec(d):
					for i in Globe.autour(d, 14.0):
						e._mouiller(i, 1.0)
		e._grand_pas(dt * 40.0))
	await attend(9.0)

## En pleine partie, à pied dans le vert.
func _partie() -> void:
	await continuer()
	j.ici = pas(Economie.BASE, Vector3(-1, 0, 0.7), 40.0)
	j.avant = Globe.tangente(j.ici)
	j.zoom = 19.0
	j.zoom_voulu = 19.0
	j.inclinaison = 58.0
	touche(KEY_W, true)
	plan(func(dt: float, t: float):
		e.reserve = e.capacite()
		j.clic = t > 0.5 and t < 6.0
		j.avant = j.avant.rotated(j.ici, 0.35 * sin(t * 0.8) * dt))
	await attend(8.0)
	touche(KEY_W, false)

var _souris: Polygon2D
var _ou_souris := Vector2(640, 620)

func _bouge_souris(x: Vector2) -> void:
	_ou_souris = x
	_souris.position = x
	var m := InputEventMouseMotion.new()
	m.position = root.get_final_transform() * x
	m.global_position = m.position
	Input.parse_input_event(m)

## La souris va jusqu'au bouton, comme une main, puis clique.
func clique(b: Control, trajet := 0.7) -> void:
	var de := _ou_souris
	var a := b.get_global_rect().position + b.size * Vector2(0.62, 0.6)
	for k in int(trajet * IPS):
		_bouge_souris(de.lerp(a, smoothstep(0.0, 1.0, (k + 1) / (trajet * IPS))))
		await process_frame
	await attend(0.25)
	for oui in [true, false]:
		var c := InputEventMouseButton.new()
		c.button_index = MOUSE_BUTTON_LEFT
		c.pressed = oui
		c.position = root.get_final_transform() * a
		c.global_position = c.position
		Input.parse_input_event(c)
		await attend(0.12)

## La tablette en action : une forêt entière, puis un arroseur, d'un clic.
func _tablette() -> void:
	await continuer()
	e.seve = 1.4e5
	e.niveaux.puits = 3                              # des prix de milieu de partie
	e.niveaux.arroseur = 8
	for k in e.plantes.size():
		if k % 9 != 0:
			e.plantes[k]["cadeau"] = true
	e.niveaux.rendement = 3
	var mieux := 0
	for k in 700:                                    # un grand pré vide, où deux forêts tiendront
		var d := pas(Economie.BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 32.0 + k * 0.12)
		var r := Globe.tangente(d).rotated(d, k * 1.3)
		var devant := pas(d, r, e.rayon_foret(2) + 2.0)
		var n := e.places_foret(2, devant).size() * 3 + e.places_foret(3, devant).size()
		if n > mieux and e.terrain_libre(d, 2.0):
			mieux = n
			j.ici = d
			j.regard = r
			j.avant = r
	print("pré : ", mieux)
	j.zoom = 17.0
	j.zoom_voulu = 17.0
	j.inclinaison = 55.0
	_souris = Polygon2D.new()
	_souris.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 21), Vector2(5, 16.5), Vector2(8.5, 24), Vector2(12, 22.5), Vector2(8.7, 15), Vector2(15, 15)])
	_souris.color = Color(1.0, 0.985, 0.94)
	var bord := Line2D.new()
	bord.points = _souris.polygon
	bord.closed = true
	bord.width = 1.8
	bord.default_color = Carte.ENCRE
	_souris.add_child(bord)
	_souris.z_index = 100
	j.ui.add_child(_souris)
	_bouge_souris(_ou_souris)
	plan(func(dt: float, _t2: float): e._grandir(dt * 45.0))
	await attend(0.8)
	await tape(KEY_TAB)
	await attend(1.6)
	await clique(j.btns_foret[1])
	await attend(0.4)
	await clique(j.boutons_plantes[2])
	await attend(2.6)
	await clique(j.boutons["arroseur"])
	await attend(1.6)
	_souris.visible = false
	await tape(KEY_TAB)
	await attend(2.4)

## L'intérieur du QG et du garage.
func _dedans() -> void:
	await continuer()
	e.modules = 4
	e.garage = true
	e.achetes = 7
	j._grandir()
	j.ici = pas(Economie.BASE, Vector3.BACK, 6.0)
	j._entrer()
	await attend(1.6)
	j.interieur.vers_meuble = "etabli"
	await attend(4.4)
	j._quitter_qg()
	j.ici = pas(Economie.lieu_garage(), Vector3.LEFT, 5.0)
	j._basculer_garage()
	await attend(1.0)
	j.hangar.vers_meuble = "4"
	await attend(5.0)

## Les photos : un état de la scène, sans attendre.
func _photo_accueil() -> void:
	await ouvrir()
	await attend(2.6)

func _photo_yeux() -> void:
	await continuer()
	j.ici = pas(Economie.BASE, Vector3(-0.7, 0, 0.7), 34.0)
	j.avant = (Economie.BASE - j.ici * j.ici.dot(Economie.BASE)).normalized()
	j.premiere = true
	j.tangage = -5.0
	j.clic = true
	plan(func(_dt: float, _t2: float): j.clic = true)
	await attend(1.2)

## Le fond de l'accueil sans menu, Pousse seul au couchant ; et le logo détouré, pour les visuels.
func _fond() -> void:
	await ouvrir()
	sans_lueurs()
	for n in j.accueil.get_children():
		n.visible = false
	var v := SubViewport.new()
	v.size = Vector2i(2400, 900)
	v.transparent_bg = true
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	var l := Logo.new()
	l.taille = 420
	l.position = Vector2(60, 230)
	v.add_child(l)
	root.add_child(v)
	await attend(2.6)
	v.get_texture().get_image().save_png("/cap/logo.png")
	print("logo : largeur ", l.largeur())
	await attend(1.0)

## Écrit la musique du jeu dans un fichier, pour la bande-annonce.
func _musique() -> void:
	await ouvrir()
	j.sons.composer()
	while Sons._air == null:
		await process_frame
	Sons._air.save_to_wav("/cap/musique.wav")

## Le campement achevé, Pousse devant : pour l'affiche.
func _vert() -> void:
	await continuer()
	e.modules = 5
	e.garage = true
	e.achetes = 9
	e.salle = true
	e.arche.construite = true
	for k in 6:
		e.arche.etats[k].etat = Arche.LIBRE
	j._grandir()
	var c := Economie.place()
	j.ici = pas(c, Vector3(0.35, 0, 1), 4.3)
	j.regard = Vector3(0.25, 0, 1)
	camera(func(_t2: float) -> Array: return [Vector3(3.4, 304.6, 22.4), Vector3(0.4, 303.6, 8.0), Vector3.UP, 24.0])
	await attend(2.0)

## Le même fond, sans le vaisseau.
func _fondnu() -> void:
	await ouvrir()
	sans_lueurs()
	for n in j.accueil.get_children():
		n.visible = false
	j.semeur.visible = false
	await attend(3.2)
