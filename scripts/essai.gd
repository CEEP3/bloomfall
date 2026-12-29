## Une partie toute prête, pour essayer sans tout rejouer : la planète juste avant l'arrivée des colons,
## ou, avec « montagnes », la même au pied du premier massif, ou, avec « lacs », au bord d'un lac encore gelé, ou, avec « villages », quand trois villages tournent et que la cendre profonde va se montrer.
## Seulement à l'adresse privée des préversions (?essai=colons, ?essai=villages, ?essai=montagnes, ?essai=lacs), ou avec l'argument --essai=colons. Elle a sa propre sauvegarde.
class_name Essai
extends RefCounted

const SORTES := ["colons", "villages", "montagnes", "lacs"]
static var _sorte := "?"

static func demande() -> bool: return sorte() != ""

## "" : une vraie partie.
static func sorte() -> String:
	if _sorte == "?":
		_sorte = ""
		for s in SORTES:
			if "--essai=" + s in OS.get_cmdline_user_args() or OS.has_feature("web") and JavaScriptBridge.eval("location.port === '8443' && new URLSearchParams(location.search).get('essai') === '%s'" % s):
				_sorte = s
	return _sorte

static func partie() -> Dictionary:
	var e := Economie.new()
	var t := Globe.tangente(Economie.BASE)
	var limite := cos((488.0 if sorte() == "villages" else 250.0 if sorte() == "lacs" else 397.0) / Globe.RAYON)
	for i in Globe.CASES:
		if Globe.centre(i).dot(Economie.BASE) > limite and e.terrain[Economie.bloc_de(i)] < Economie.GLACE:
			e.vie[i] = 1.0
			e._somme_vie += 1.0
	e.niveaux.merge({"debit": 12, "reservoir": 15, "rayon": 8, "vitesse": 8, "rendement": 9, "portee": 6, "forestier": 3, "drone": 8, "drone_jet": 6, "drone_zone": 2}, true)
	e.garage = true
	e.modules = 3
	e.achetes = 8
	e.seve = 6e6
	e.total_seve = 6e7
	e.reserve = e.capacite()
	e.histoire.temps_de_jeu = 6000.0
	e.arche.construite = true
	for k in 7:
		e.arche.etats[k] = {"ech": Arche.ESPECES[k].ech, "etat": Arche.LIBRE, "t": 0.0}
	for l in e.arche.lieux:
		l.pris = l.e < 7
	for k in 24:
		var d := Globe.avancer(Economie.BASE, t.rotated(Economie.BASE, k * 2.39996), 45.0 + 11.0 * k)
		if e.terrain_libre(d, 1.0):
			e.puits.append(d)
	for k in 480:
		var d := Globe.avancer(Economie.BASE, t.rotated(Economie.BASE, k * 2.39996), 26.0 + 9.5 * sqrt(k))
		var q := (k / 6) % 5
		if e.refus_plante(q, d) == "":
			e.plantes.append({"e": q, "d": d, "age": 9999.0})
	e.releve = e.planete_vivante()
	for id in ["epaisse", "glace", "arche", "garage", "salle", "rocher"]:
		e.decouvertes[id] = true
	if sorte() == "villages":
		_peupler(e)
	if sorte() == "montagnes":               # au pied du premier massif, tous les véhicules à disposition
		var m: Vector3 = Globe.MONTS[0][0]
		return e.sauver(Globe.avancer(m, Economie.BASE - m * m.y, 88.0))
	if sorte() == "lacs":                    # au bord d'une glace qui n'attend qu'une balise, ou le fondeur
		return e.sauver(Globe.au_sec(plus_proche_lac().centre, 2.5))
	return e.sauver(Globe.avancer(Economie.BASE, Vector3.BACK, 12.0))

static func plus_proche_lac() -> Dictionary:
	return Globe.bassins.lacs.reduce(func(a, b): return a if a.centre.y > b.centre.y else b)

static func _peupler(e: Economie) -> void:
	e.histoire.temps_de_jeu = 8000.0
	e.decouvertes["village"] = true
	e.fonder_village()
	while e.fonder_village():
		pass
	for n in 20 * 60:                        # vingt minutes de vie, sans toucher au sol
		e._nourrir(1.0)
		e.societe.savoir += e.societe.recherche() / 60.0
		for v in e.villages:
			if not v.installe:
				v.equilibrer()
			if n % 60 == 0 and v.bonheur > 60.0:
				while v.habitants < v.places() and e.reveiller(v.numero, 1):
					pass
			v.vivre(1.0)
	e.nouvelles.clear()
	e.societe.savoir = maxf(e.societe.savoir, 110.0)
	e.societe.attente = 60.0
