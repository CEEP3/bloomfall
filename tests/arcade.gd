## Un robot joue aux quatre jeux de la salle, plus ou moins bien.   godot --headless -s tests/arcade.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _essais() -> void:
	change_scene_to_file("res://scenes/main.tscn")
	await create_timer(1.5).timeout
	var j = current_scene
	j.set_process(false)
	var e: Economie = j.eco
	var s: Salle = j.salle
	dit(not e.faire("salle", []), "pas de salle sans sève")
	e.seve = 1e6
	dit(e.faire("salle", []) and e.salle, "salle construite")
	dit(not e.faire("jeu", ["hockey"]), "pas de hockey sans pièces")
	e.pieces = 23
	dit(e.faire("jeu", ["hockey"]) and e.faire("jeu", ["course"]) and e.faire("jeu", ["borne"]) and e.pieces == 0, "trois jeux pour 23 pièces")
	s.entrer(0, 0, [])
	for force: float in [0.35, 0.7, 1.0]:      # un débutant, un joueur moyen, un bon joueur
		seed(7)
		for id in Salle.JEUX:
			e.elans.clear()
			e.seve = 0.0
			s.utiliser(id)
			var g: JeuArcade = s.actuel
			var t := 0.0
			var dt := 1.0 / 60.0
			while g.en_cours and t < 400.0:
				t += dt
				call("_jouer_" + id, g, force, dt, t)
				g.animer(dt)
			dit(not g.en_cours, "%s, force %.2f : %s en %.0f s, valeur %.2f, bonus %s" % [id, force, g.resultat(), t, g.valeur(), e.elans if id != "borne" else "%.0f de sève" % e.seve])
			if id == "hockey":
				print("   buts ", g.buts, " palet ", g.p, " ", g.v, " poussoirs ", g.m)
			s.arreter()
	print("scores : ", e.records)
	var c := Economie.new()
	c.charger(e.sauver(Economie.BASE))
	dit(c.salle and c.jeux == e.jeux and str(c.records) == str(e.records), "tout est dans la sauvegarde")
	e.elans = {"seve": [0.5, 1.0]}
	for k in 30:
		e._tic(0.1)
	dit(e.elans.is_empty(), "les bonus s'éteignent tout seuls")
	quit()

func _jouer_tir(g: Tir, force: float, dt: float, _t: float) -> void:
	if randf() < dt * 3.4 * force and g._delai <= 0.0:
		var bons := g._pots.filter(func(p): return p.t < 0.0 and p.sorte < 2 and absf(p.x) < 1.8)
		if not bons.is_empty():
			g._delai = 0.26
			g._graines.append({"n": Node3D.new(), "de": Vector3.ZERO, "a": Vector3.ZERO, "t": 0.0, "pot": bons.pick_random() if randf() < 0.45 + 0.5 * force else null})

func _jouer_hockey(g: Hockey, force: float, dt: float, t: float) -> void:
	g._souris = false
	var ou := Vector2(g.p.x + sin(t * 2.0) * 0.12 * (1.2 - force), 0.95)
	if g.p.y > 0.0 and g.v.y > -0.8:
		ou = g.p + Vector2(sin(t * 3.1) * 0.10 * (1.2 - force), 0.04)
	if absf(g.p.x) > 0.5 and g.p.y > 0.95:      # il ne coince pas le palet dans le coin
		ou = Vector2(0, 0.8)
	g._mener(0, ou, dt, 1.0 + 3.0 * force)

func _jouer_course(g: Course, force: float, dt: float, t: float) -> void:
	var a := g._la_mienne()
	if g.temps > 0.0:
		var i := posmod(int(a.avance) + 5, g._ligne.size())
		g._rouler(a, (g._ligne[i] + Vector2(sin(t * 1.3), cos(t * 1.7)) * 0.16 * (1.1 - force) - a.p).normalized() * (0.55 + 0.45 * force), dt)
		a.v += 0.8 * dt                      # animer() freine quand personne ne touche la souris

func _jouer_borne(g: BorneRetro, force: float, _dt: float, t: float) -> void:
	var x := g._ecran
	x.tire = true
	if not x._cendres.is_empty():
		var c: Dictionary = x._cendres[-1]
		x.x = move_toward(x.x, c.p.x + x._sens * 14.0, 1.2 + 2.0 * force)
	for b in x._braises:
		if absf(b.x - x.x) < 12.0 and b.y > 150.0 and randf() < force * 0.75:
			x.x += 3.5 if x.x < 112.0 else -3.5
