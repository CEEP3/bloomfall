## L'herbier : croisements de plantes voisines, pages, bonus et sauvegarde.   godot --headless -s tests/herbier.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])

func _essais() -> void:
	var e := Economie.new()
	var alea := RandomNumberGenerator.new()
	alea.seed = 7
	var h := e.herbier
	var n := h.remplies()
	dit(n.x == 0 and n.y == Economie.PLANTES.size() + Herbier.CROISEMENTS.size() + Arche.ESPECES.size(), "partie neuve : %d pages sur %d" % [n.x, n.y])
	dit(h.pages().filter(func(x): return x.sorte == "croisement").all(func(x): return x.nom == "???" and x.texte == "un croisement encore inconnu"), "aucun croisement dévoilé au départ")
	dit(Herbier.croisement(0, 1) == 0 and Herbier.croisement(1, 0) == 0 and Herbier.croisement(0, 4) == -1, "croisements dans les deux sens")
	var ici := Vector3.UP
	var a := {"e": 0, "d": ici, "age": 0.0}
	var b := {"e": 1, "d": Globe.avancer(ici, Vector3.FORWARD, 3.0), "age": 0.0}
	e.plantes.append(a)
	e.plantes.append(b)
	dit(h.pages()[0].connue and h.pages()[1].connue, "les plantes plantées remplissent leur page")
	dit(h.pages()[Economie.PLANTES.size()].texte.begins_with("plante côte à côte"), "une piste quand on a planté les deux parents")
	var r := -1
	for i in 50:
		r = maxi(r, h.essayer(alea))
	dit(r == -1, "des pousses encore jeunes ne se croisent pas")
	a.age = 999.0
	b.age = 999.0
	var loin := {"e": 2, "d": Globe.avancer(ici, Vector3.FORWARD, 60.0), "age": 999.0}
	e.plantes.append(loin)
	for i in 50:
		if h.trouvees.is_empty():
			h.essayer(alea)
	dit(h.trouvees == [0], "deux adultes voisines se croisent : %s" % str(h.trouvees))
	dit(is_equal_approx(h.multiplicateur(), 1.0 + Herbier.BONUS), "bonus de sève")
	for i in 200:
		h.essayer(alea)
	dit(h.trouvees == [0], "un bouleau à 60 m ne se croise pas, et pas de doublon : %s" % str(h.trouvees))
	dit(h.pages()[Economie.PLANTES.size()].nom == "Baie-lanterne", "la page du croisement porte son nom")
	e.absent = false
	var avant := e.nouvelles.size()
	e.plantes.append({"e": 3, "d": Globe.avancer(loin.d, Vector3.FORWARD, 4.0), "age": 999.0})
	for i in 400:
		h.vivre(1.0)
	dit(h.trouvees.has(3) and e.nouvelles.size() > avant, "en jouant, un nouveau croisement s'annonce : %s" % str(h.trouvees))
	var copie := Herbier.new()
	copie.preparer(e)
	copie.charger(JSON.parse_string(JSON.stringify(h.sauver())))
	dit(copie.trouvees == h.trouvees, "sauvegarde relue (JSON) : %s" % str(copie.trouvees))
	copie.charger({"trouvees": [99, -1, "x", 2.0]})
	dit(copie.trouvees == [2], "sauvegarde abîmée nettoyée : %s" % str(copie.trouvees))
	copie.charger({})
	dit(copie.trouvees.is_empty(), "ancienne sauvegarde sans herbier")
	quit()
