## La salle d'arcade, au sud de la place : quatre jeux, un tableau des scores, et des équipiers à battre.
class_name Salle
extends Interieur

const R := 8.0
const JEUX := {                          # nom affiché, pièces détachées (le tir est offert avec la salle)
	"tir": ["Tir de graines", 0], "hockey": ["Air hockey", 5], "course": ["Course de galets", 8], "borne": ["Pousse 1980", 10]}

var jeu                                  # main.gd
var ouverte := false
var jeux := {}
var actuel: JeuArcade
var ui := Control.new()
var _entete: Label
var _aide: Label
var _panneau: PanelContainer
var _resultat: Label
var _liste: Label
var _tableau := Label3D.new()
var _neons: Array[OmniLight3D] = []
var _colis := {}

func rayon() -> float: return R

func preparer(_planete: Planete) -> void:
	position = Vector3(0, -2600, 600)
	allure = 5.0
	pres = 1.9
	centre = 0.0
	gros_titre = 0.0074
	petit_titre = 0.0054
	meubles = {
		"tir": ["Tir de graines", 270.0, 1.5, 3.75],
		"hockey": ["Air hockey", 180.0, 4.0, 1.75],
		"course": ["Course de galets", 0.0, 4.0, 1.85],
		"borne": ["Pousse 1980", 318.0, 1.2, 2.95],
		"scores": ["Les meilleurs", 222.0, 0.6, 3.75],
		"porte": ["Sortir", 90.0, 0.3, 1.8],
	}
	solides = {"hockey": 1.35, "course": 1.6, "borne": 0.9, "tir": 1.7}
	_ambiance()
	env.background_color = Color(0.035, 0.028, 0.06)
	for f in [[Vector3(-4.2, 2.9, 0), Color(0.35, 0.95, 1.0), 6.5], [Vector3(4.2, 2.9, 0), Color(1.0, 0.62, 0.30), 6.5], [Vector3(0, 3.3, -4.6), Color(1.0, 0.55, 0.75), 7.0]]:
		var l := OmniLight3D.new()
		l.position = f[0]
		l.light_color = f[1]
		l.omni_range = f[2]
		l.light_energy = 1.9
		l.light_cull_mask = COUCHE
		add_child(l)
		_neons.append(l)
	jeux = {"tir": Tir.new(), "hockey": Hockey.new(), "course": Course.new(), "borne": BorneRetro.new()}
	for id in jeux:
		var n: JeuArcade = jeux[id]
		n.salle = self
		add_child(n)
		n.preparer()
		n.position = _place(id)
	jeux.borne.rotation.y = deg_to_rad(270.0 - meubles.borne[1])
	_ecrire(_tableau, 0.0036, Color(1.0, 0.86, 0.55))
	_tableau.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_tableau.no_depth_test = false
	_tableau.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	add_child(_tableau)

func devant(id: String) -> Vector3:
	match id:
		"porte": return Vector3(0, 0, R - 0.5)
		"hockey": return _place(id) + Vector3(0, 0, 2.0)
		"course": return _place(id) + Vector3(0, 0, 1.85)
		"tir": return _place(id) + Vector3(0, 0, 2.6)
	return _place(id) * ((_place(id).length() - 1.6) / _place(id).length())

func meubler(n: int) -> void:
	if n == niveau:
		return
	niveau = n
	_poser("arcade", 270, 0)
	for f in [["tir", "tir"], ["hockey", "hockey"], ["circuit", "course"], ["borne", "borne"], ["tableau", "scores"]]:
		var p := _poser(f[0], meubles[f[1]][1], R - meubles[f[1]][2])
		if f[1] in ["hockey", "course"]:
			p.rotation.y = 0.0
		if JEUX.has(f[1]) and JEUX[f[1]][1] > 0:
			var c := _poser("caisson", meubles[f[1]][1], R - meubles[f[1]][2])
			c.scale = Vector3.ONE * 0.8
			_colis[f[1]] = [c, p]
	var ou_ := _place("scores")
	_tableau.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(270.0 - meubles.scores[1])), ou_ + Vector3(0, 2.05, 0) - ou_.normalized() * 0.16)
	for id in meubles:
		etiquettes[id].position = _place(id) + Vector3(0, meubles[id][3], 0)
	_soleil.light_energy = 0.30
	env.ambient_light_energy = 0.42
	_couche(self)

func a_le(id: String) -> bool: return JEUX[id][1] == 0 or jeu.eco.jeux.has(id)

func entrer(_n: int, _vie: float, _villages: Array) -> void:
	meubler(0)
	ouverte = true
	ou = Vector3(0, 0, 5.2)
	cap = Vector3(0, 0, -1)
	ouvert = ""
	vers_meuble = ""
	actualiser()
	_oeil = Vector3(0, 8.0, 16.0)
	_but = Vector3(0, 1.0, 0)

## Ce qui est installé, ce qui est encore en caisse, et les meilleurs scores.
func actualiser() -> void:
	for id in _colis:
		var la := a_le(id)
		_colis[id][0].visible = not la
		_colis[id][1].visible = la
		jeux[id].visible = la
		etiquettes[id].text = JEUX[id][0] if la else "%s\n%d pièces" % [JEUX[id][0], JEUX[id][1]]
	var t := ""
	for id in JEUX:
		var r: Array = jeu.eco.records.get(id, [])
		t += "%s\n" % JEUX[id][0].to_upper()
		if r.is_empty():
			t += "   personne encore\n"
		for k in mini(2, r.size()):
			t += "   %s   %s\n" % [jeux[id].ecrire(r[k][1]), r[k][0]]
	_tableau.text = t.strip_edges(false, true)

func utiliser(id: String) -> void:
	if id == "porte":
		quitter()
	elif id == "scores" or not JEUX.has(id):
		return
	elif not a_le(id):
		jeu._faire("jeu", [id], func(ok):
			if ok:
				jeu.sons.jouer("colons", -6.0)
				actualiser()
			else:
				jeu._message("%s : il faut %d pièces détachées (tu en as %d). Les villages en tirent des vieux drones, et les anciens en ont laissé." % [JEUX[id][0], JEUX[id][1], jeu.eco.pieces], 6.0))
	else:
		get_tree().call_group("message", "queue_free")
		actuel = jeux[id]
		ouvert = id
		vers_meuble = ""
		_panneau.visible = false
		jeu.sons.jouer("achat", -8.0)
		actuel.commencer()

func arreter() -> void:
	if actuel:
		actuel.arreter()
		actuel.en_cours = false
	actuel = null
	ouvert = ""
	_panneau.visible = false

func quitter() -> void:
	arreter()
	ouverte = false
	jeu.clic = false
	jeu.temps_ui = 1.0

func appui(presse: bool) -> void:
	if actuel and actuel.en_cours:
		actuel.appui(presse)

func partie_finie(j: JeuArcade) -> void:
	var meilleur: bool = jeu.eco.est_record(j.id, j.score, j.petit) and j.valeur() > 0.0
	_resultat.text = Recit.lier(j.resultat() + ("\nNouveau record !" if meilleur else ""))
	_panneau.visible = true
	jeu.sons.jouer("decouverte" if meilleur else "foret", -8.0)
	var nom: String = jeu.equipage.nom if jeu.equipage.nom != "" else "Pousse"
	jeu._faire("score", [j.id, j.score, j.valeur(), nom, j.petit], func(_ok):
		actualiser()
		var t := ""
		for r in jeu.eco.records.get(j.id, []):
			t += "%s    %s\n" % [j.ecrire(r[1]), r[0]]
		_liste.text = t.strip_edges())

func recevoir(de: int, v) -> void:
	if v is Array and v.size() == 2 and jeux.has(v[0]):
		jeux[v[0]].recevoir(de, v[1])

func animer(dt: float, sens: Vector2) -> String:
	var r := super.animer(dt, sens if actuel == null else Vector2.ZERO)
	etiquettes.porte.pixel_size = 0.0026
	for k in _neons.size():
		_neons[k].light_energy = 1.8 + 0.25 * sin(_temps * 1.7 + k * 2.1)
	for id in jeux:
		if a_le(id):
			if jeux[id] == actuel and actuel.en_cours:
				actuel.animer(dt)
			else:
				jeux[id].regarder(dt)
	if actuel:                               # chacun tient sa place autour du jeu
		var g: int = maxi(jeu.equipage.moi, 1)
		var o := _place(actuel.id)
		match actuel.id:
			"hockey":
				var s := 1.0 if actuel.cote() == 0 else -1.0
				ou = o + Vector3(0, 0, 1.75 * s)
				cap = Vector3(0, 0, -s)
			"course":
				ou = o + Vector3(2.15 if g % 2 else -2.15, 0, 0.7 - 0.7 * floorf((g - 1) / 2.0))
				cap = Vector3(-1 if g % 2 else 1, 0, 0)
			"tir":
				ou = o + Vector3([2.6, -2.6, 3.2, -3.2, 3.8, -3.8][g - 1], 0, 2.6)
				cap = Vector3(0, 0, -1)
	pousse.visible = actuel == null
	ui.visible = actuel != null
	if actuel:
		_entete.text = actuel.entete() if actuel.en_cours else actuel.titre
		_aide.text = actuel.aide + "  ·  Échap : s'arrêter" if actuel.en_cours else ""
	return r

func placer_camera(camera: Camera3D, dt: float) -> void:
	if actuel:
		_viser(camera, actuel.transform * actuel.oeil, actuel.transform * actuel.but, dt)
	else:
		_viser(camera, Vector3(ou.x * 0.35, 5.9, ou.z * 0.45 + 10.4), Vector3(ou.x * 0.45, 1.3, ou.z * 0.3 - 2.4), dt)

func faire_ui(parent: Node) -> void:
	ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.visible = false
	parent.add_child(ui)
	var haut := CenterContainer.new()
	haut.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(haut)
	var plaque := PanelContainer.new()
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel", jeu._style(Color(0.10, 0.07, 0.13, 0.85), 20))
	haut.add_child(plaque)
	_entete = jeu._texte(plaque, 28, Color(1.0, 0.86, 0.45))
	_aide = jeu._texte(ui, 16, Color(1, 1, 1, 0.75))
	_aide.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 14)
	_aide.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aide.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var milieu := CenterContainer.new()
	milieu.set_anchors_preset(Control.PRESET_FULL_RECT)
	milieu.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(milieu)
	_panneau = PanelContainer.new()
	_panneau.add_theme_stylebox_override("panel", jeu._style(Color(0.10, 0.07, 0.13, 0.93), 24))
	milieu.add_child(_panneau)
	var b := VBoxContainer.new()
	b.add_theme_constant_override("separation", 10)
	_panneau.add_child(b)
	_resultat = jeu._texte(b, 30, Color(1.0, 0.955, 0.86))
	_liste = jeu._texte(b, 19, Color(0.70, 0.95, 0.90))
	for l: Label in [_resultat, _liste]:
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.custom_minimum_size.x = 380
	var r := HBoxContainer.new()
	r.alignment = BoxContainer.ALIGNMENT_CENTER
	r.add_theme_constant_override("separation", 10)
	b.add_child(r)
	jeu._bouton(r, "Rejouer (E)", func(): if actuel: utiliser(actuel.id))
	jeu._bouton(r, "Arrêter (Échap)", arreter)
