## La population : répartition, besoins, bonheur, réveils, anciennes parties, absence.
##   godot --headless -s tests/population.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

## Une planète à 55 %, quatre espèces, et son premier village.
func planete() -> Economie:
	var e := Economie.new()
	for k in 4:
		e.arche.etats[k].etat = Arche.LIBRE
	for i in Globe.CASES:
		if Globe.centre(i).dot(Economie.BASE) > -0.1 and e.terrain[Economie.bloc_de(i)] < Economie.GLACE:
			e.vie[i] = 1.0
			e._somme_vie += 1.0
			e._somme_prod += 1.0
	e._accueillir()
	return e

func vivre(e: Economie, minutes: float) -> void:
	for k in int(minutes * 75.0):
		e._nourrir(0.8)
		for v in e.villages:
			v.vivre(0.8)

func etat(e: Economie) -> String:
	var b := e.bilan()
	return "%d colons, bonheur %d, nourriture %d (%+.1f), eau %d (%+.1f), bois %d, pierre %d, %s" % [e.population(), e.bonheur_moyen(), e.nourriture, b[0], e.eau_a_boire, b[1], e.bois, e.pierre, e.villages.map(func(v): return v.postes)]

func _essais() -> void:
	var e := planete()
	var v := e.villages[0]
	dit(e.colonies.size() == 1 and e.villages_possibles() > 1, "le premier village vient seul, %d possibles (planète %d %%)" % [e.villages_possibles(), e.planete_vivante() * 100])
	vivre(e, 5)
	dit(e.nourriture == Economie.PROVISIONS and v.habitants == 4 and v.poste_de(0) == -1, "sans travail donné, ils attendent et ne coûtent rien")
	dit(e.faire("affecter", [0, 0, 1]) and v.postes[0] == 1 and not v.auto and v.installe, "un agriculteur de plus")
	dit(not e.faire("affecter", [0, 1, -1]) and not e.faire("affecter", [0, 9, 1]), "pas en dessous de zéro, pas de métier inconnu")
	for k in 3:
		v.affecter(3, 1)
	dit(not v.affecter(1, 1) and v.sans_travail() == 0 and v.poste_de(0) == 0 and v.poste_de(3) == 3, "quatre habitants, quatre postes")
	e.faire("equilibrer", [0])
	for m in [5, 10, 15, 20, 30, 40]:
		vivre(e, 5 if m <= 20 else 10)
		print("   équilibré, %d min : %s" % [m, etat(e)])
		while e.refus_reveil(v, 1) == "" and v.habitants < v.places() and v.bonheur > 60.0:
			e.reveiller(0, 1)
	dit(v.bonheur > 60.0 and v.habitants >= 12 and e.repas > 0.9 and e.soif > 0.9, "équilibré, le village grandit sans manquer de rien : " + etat(e))
	# Trop vite : on réveille autant que possible.
	e = planete()
	v = e.villages[0]
	v.equilibrer()
	v.auto = false
	var pire := 100.0
	var fuite := -1
	for m in 40:
		if m < 12:
			e.reveiller(0, 1)
		vivre(e, 1)
		pire = minf(pire, v.bonheur)
		if fuite < 0 and "remonté" in " ".join(e.nouvelles):
			fuite = m
	dit(pire < 45.0 and v.habitants >= Village.MINIMUM, "réveillés trop vite, sans travail : bonheur au plus bas %d, premier départ à %d min, %s" % [pire, fuite, etat(e)])
	print("   nouvelles : ", e.nouvelles)
	# Personne aux champs ni au puits.
	e = planete()
	v = e.villages[0]
	for k in 8:
		v.cabanes.append({"a": k, "r": 12.0, "fait": 1.0})
	v.habitants = 16
	v.metier = 1
	var debut := -1
	for m in 60:
		vivre(e, 1)
		if debut < 0 and v.habitants < 16:
			debut = m
	dit(debut >= 5 and v.habitants == Village.MINIMUM, "personne pour nourrir : premier départ après %d min, il en reste %d, %s" % [debut, v.habitants, etat(e)])
	v.equilibrer()
	vivre(e, 25)
	dit(v.bonheur > 60.0, "et on peut toujours s'en remettre : " + etat(e))
	# Villages suivants : au joueur de décider.
	var avant := e.villages.size()
	vivre(e, 5)
	dit(e.villages.size() == avant and e.faire("fonder", []) and e.villages.size() == avant + 1, "le deuxième village se fonde à la demande")
	while e.faire("fonder", []):
		pass
	dit(e.villages.size() <= e.villages_possibles(), "pas plus de villages que la planète n'en porte : %d" % e.villages.size())
	# Une partie d'avant, puis une longue absence.
	for w in e.villages:
		w.habitants = 14
		w.metier = 0
	var d := e.sauver(Economie.BASE)
	d.erase("eau_a_boire")
	d.erase("capsules")
	for f in d.villages:
		for cle in ["postes", "installe", "auto", "bonheur", "cadre"]:
			f.erase(cle)
		f.metier = 1
	var c := Economie.new()
	c.charger(d)
	dit(c.villages.all(func(w): return w.installe and w.auto and w.sans_travail() == 0 and w.postes[3] > 0) and c.eau_a_boire > 200.0, "ancienne partie : " + etat(c))
	d = c.sauver(Economie.BASE)
	for f in d.villages:
		f.postes = [0, 14, 0, 0, 0]
		f.auto = false
	d.heure -= 40000.0
	var c2 := Economie.new()
	c2.charger(d)
	dit(c2.population() == c.population() and c2.nourriture > 0.0 and c2.eau_a_boire > 0.0 and absf(c2.bonheur_moyen() - c.bonheur_moyen()) < 1.0, "onze heures d'absence, personne n'est parti : " + etat(c2))
	_societe()
	quit()

## La partie B : découvertes, événements, cendre profonde.
func _societe() -> void:
	var e := planete()
	var s := e.societe
	var v := e.villages[0]
	v.equilibrer()
	s.savoir = 1e5
	dit(not e.faire("etudier", ["langue"]) and not e.faire("etudier", ["n'importe quoi"]) and e.faire("etudier", ["puits"]) and not e.faire("etudier", ["puits"]), "les découvertes s'ouvrent par rangées, une seule fois chacune")
	var eau := v.rapport(3)
	s.faites.clear()
	dit(is_equal_approx(eau, v.rapport(3) * 1.5), "les puits profonds donnent moitié plus")
	var ordre := []
	for id in Societe.DECOUVERTES:
		dit(ResourceLoader.exists("res://images/%s.png" % Societe.DECOUVERTES[id].image), "image de %s" % id) if not ResourceLoader.exists("res://images/%s.png" % Societe.DECOUVERTES[id].image) else null
		if s.decouvrir(id):
			ordre.append(id)
	dit(ordre.size() == 12, "les douze découvertes")
	v.cabanes.assign([{"a": 0.0, "r": 12.0, "fait": 1.0, "grande": true}])
	dit(v.places() == 10, "maisons hautes : six places")
	dit(not e.faire("repondre", [0]) and not e.faire("repondre", [1]), "pas de réponse sans événement")
	v.habitants = 20
	v.equilibrer()
	e.nourriture = 5000.0
	e.eau_a_boire = 5000.0
	e.bois = 500.0
	e.pierre = 500.0
	e.seve = 1e12
	var vus := []
	for n in 6:
		s.attente = 0.1
		s.vivre(0.8)
		vus.append(s.evenement)
		dit(e.faire("repondre", [1]) and s.evenement < 0, "%s : %s" % [Societe.EVENEMENTS[vus[-1]].nom, etat(e)])
	dit(vus == [0, 1, 2, 3, 4, 5], "les six événements, dans l'ordre")
	s.attente = 0.1
	s.vivre(0.8)
	var c := Economie.new()
	c.charger(e.sauver(Economie.BASE))
	dit(c.societe.evenement == 0 and c.societe.faites == s.faites and c.societe.mesures.keys() == s.mesures.keys(), "l'événement et les découvertes sont gardés")
	for n in 600:
		s.vivre(0.8)
	dit(s.evenement < 0 and s.mesures.is_empty(), "sans réponse, les villages décident seuls, et tout finit par passer")
	# La cendre profonde.
	e._montrer_profonde()
	var part := e.part_profonde()
	dit(part > 0.1 and e.histoire.vestiges.all(func(w): return e.terrain_en(w) != Economie.PROFONDE), "cendre profonde : %.1f %% de la planète, aucun vestige dessous" % (part * 100.0))
	var b := e.terrain.find(Economie.PROFONDE)
	var i := Economie._cases_du_bloc(b)[0]
	e.verser(Globe.centre(i), 6.0, 50.0, true, true)
	dit(e.eau[i] == 0.0 and e.terrain[b] == Economie.PROFONDE, "l'eau de Pousse n'y fait rien, même au dirigeable")
	c = Economie.new()
	c.charger(e.sauver(Economie.BASE))
	dit(c.profonde and absf(c.part_profonde() - part) < 0.0005, "elle est gardée dans la sauvegarde")
	v.metier = 0
	vivre(e, 10)
	dit(e.part_profonde() == part, "sans jardinier, elle ne bouge pas")
	v.metier = 2
	e.nourriture = 5000.0
	e.eau_a_boire = 5000.0
	vivre(e, 20)
	dit(e.part_profonde() < part, "avec %d jardiniers, 20 minutes : %.2f %% en moins" % [v.habitants, (part - e.part_profonde()) * 100.0])
	# Garder pour le jardin.
	e.reserver = true
	v.metier = 1
	v.cabanes.clear()
	e.bois = 500.0
	e.pierre = 500.0
	e.eau_a_boire = 5000.0
	vivre(e, 5)
	dit(v.cabanes.is_empty() and e.bois > 500.0, "bois et pierre gardés pour le grand jardin")
	e.reserver = false
	vivre(e, 5)
	dit(not v.cabanes.is_empty(), "puis ils rebâtissent")
