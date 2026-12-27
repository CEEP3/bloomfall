## Une partie toute prête, pour essayer sans tout rejouer : la planète juste avant l'arrivée des colons.
## Seulement à l'adresse privée des préversions (?essai=colons), ou avec l'argument --essai=colons. Elle a sa propre sauvegarde.
class_name Essai
extends RefCounted

static var _oui := -1

static func demande() -> bool:
	if _oui < 0:
		_oui = 1 if "--essai=colons" in OS.get_cmdline_user_args() else 0
		if OS.has_feature("web") and JavaScriptBridge.eval("location.port === '8443' && new URLSearchParams(location.search).get('essai') === 'colons'"):
			_oui = 1
	return _oui == 1

static func partie() -> Dictionary:
	var e := Economie.new()
	var t := Globe.tangente(Economie.BASE)
	var limite := cos(380.0 / Globe.RAYON)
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
	return e.sauver(Globe.avancer(Economie.BASE, Vector3.BACK, 12.0))
