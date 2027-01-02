## La météo : averses qui naissent, dérivent, arrosent gratuitement, puis se défont.   godot --headless -s tests/meteo.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _essais() -> void:
	var e := Economie.new()
	var m := e.meteo
	m.pres_de = Economie.BASE
	for i in 3000:
		m.vivre(0.8)
	dit(not m.actif and m.averses == 0, "pas de pluie sur une planète morte")
	e._somme_vie = Globe.CASES * 0.10
	var t := 0.0
	while not m.actif and t < 200.0:
		m.vivre(0.8)
		t += 0.8
	dit(m.actif and t <= 91.0, "la première averse vient vite : %.0f s" % t)
	dit(e.nouvelles.size() == 1 and e.nouvelles[0].begins_with("Des nuages"), "elle est annoncée une fois")
	var loin := Globe.distance(m.centre, m.pres_de)
	dit(loin >= Meteo.LOIN_MIN - 0.5 and loin <= Meteo.LOIN_MAX + 0.5, "elle naît à distance de Pousse : %.0f m" % loin)
	dit(absf(m.rayon - lerpf(Meteo.RAYON_MIN, Meteo.RAYON_MAX, 0.10)) < 0.01, "son rayon suit la planète vivante : %.1f m" % m.rayon)
	dit(m.force() == 0.0, "elle commence sans pleuvoir, et se forme peu à peu")
	var avant := m.centre
	m.vivre(Meteo.FONDU)
	dit(is_equal_approx(m.force(), 1.0), "au bout de %.0f s, elle pleut fort" % Meteo.FONDU)
	var parcouru := Globe.distance(avant, m.centre)
	dit(absf(parcouru - Meteo.VITESSE * Meteo.FONDU) < 0.2, "elle dérive : %.1f m" % parcouru)
	dit(m.sous(m.centre) > 0.99 and m.sous(Globe.avancer(m.centre, m.cap, m.rayon * 3.0)) == 0.0, "dessous, on est mouillé ; loin, au sec")
	# L'arrosage : une case de cendre simple sous le centre boit ; la glace, non.
	var sous_pluie := Globe.autour(m.centre, m.rayon)
	var seches := sous_pluie.keys().filter(func(i): return e.terrain[Economie.bloc_de(i)] == 0 and e.vie[i] + e.eau[i] == 0.0)
	var gelees := sous_pluie.keys().filter(func(i): return e.terrain[Economie.bloc_de(i)] == Economie.GLACE)
	m.arroser(1.0)
	var bu: float = seches.map(func(i): return e.eau[i]).reduce(func(a, b): return a + b, 0.0)
	dit(not seches.is_empty() and seches.all(func(i): return e.eau[i] > 0.0), "la pluie arrose gratuitement %d cases (eau %.1f)" % [seches.size(), bu])
	dit(gelees.all(func(i): return e.eau[i] == 0.0), "la glace ne boit pas la pluie (%d cases)" % gelees.size())
	dit(e.seve == 0.0, "rien n'a été payé")
	# Sauvegarde, au milieu de l'averse.
	var s := e.sauver(Economie.BASE)
	var f := Economie.new()
	f.charger(bytes_to_var(var_to_bytes(s)))
	dit(f.meteo.actif and f.meteo.centre.is_equal_approx(m.centre) and is_equal_approx(f.meteo.t, m.t) and f.meteo.averses == 1, "sauvée et rechargée en pleine averse")
	# La fin, puis le beau temps.
	m.vivre(m.duree)
	dit(not m.actif and m.force() == 0.0, "elle finit")
	dit(m.attente >= Meteo.SEC_MIN and m.attente <= Meteo.SEC_MAX, "beau temps pendant %.0f s" % m.attente)
	# Chez un équipier, c'est l'hôte qui décide : son nuage dérive mais ne finit ni ne naît tout seul.
	var g := Economie.new()
	g._somme_vie = Globe.CASES * 0.5
	g.meteo.charger(s.meteo)
	g.meteo.vivre(500.0, true)
	dit(g.meteo.actif, "chez un équipier, l'averse attend l'ordre de l'hôte pour finir")
	g.meteo.charger({})
	for i in 500:
		g.meteo.vivre(1.0, true)
	dit(not g.meteo.actif, "et n'en fait pas naître")
	quit()
