## L'Arche : le laboratoire où renaissent les espèces. Trouver, analyser, faire éclore, préparer l'habitat, relâcher.
class_name Arche
extends RefCounted

enum {CHERCHER, ECLORE, PRETE, LIBRE}
const PRIX := 400.0
const PORTEE := 7.0
const AVANT_COLONS := 4                  # espèces à relâcher avant que le Semeur réveille quelqu'un
const ESPECES := [
	{"nom": "Papillons", "trouve": "de l'ambre", "ech": 1, "cout": 250.0, "duree": 40.0, "loin": 36.0, "effet": "l'herbe donne 10 % de sève en plus"},
	{"nom": "Abeilles", "trouve": "un rayon fossile", "ech": 2, "cout": 1200.0, "duree": 60.0, "loin": 58.0, "effet": "elles pollinisent : +25 % pour toutes les plantes"},
	{"nom": "Mésanges", "trouve": "un œuf pétrifié", "ech": 2, "cout": 5000.0, "duree": 90.0, "loin": 82.0, "effet": "elles sèment des graines très loin, à toi de les découvrir"},
	{"nom": "Lapins", "trouve": "un terrier gelé", "ech": 2, "cout": 15000.0, "duree": 110.0, "loin": 105.0, "effet": "l'herbe s'étend plus vite toute seule"},
	{"nom": "Canards", "trouve": "une plume figée", "ech": 2, "cout": 50000.0, "duree": 130.0, "loin": 140.0, "effet": "ils purifient l'eau : +30 % de réserve"},
	{"nom": "Cerfs", "trouve": "un bois fossile", "ech": 3, "cout": 150000.0, "duree": 160.0, "loin": 180.0, "effet": "ils ressèment les forêts en marchant"},
	{"nom": "Renards", "trouve": "une empreinte", "ech": 3, "cout": 600000.0, "duree": 200.0, "loin": 230.0, "effet": "ils flairent les secrets : une flèche te les montre"},
	{"nom": "Raies du vent", "trouve": "une écaille inconnue", "ech": 3, "cout": 4000000.0, "duree": 260.0, "loin": 300.0, "effet": "elles font pleuvoir en volant. Elles vivaient ici, avant."},
]

var eco                                  # l'Economie
var construite := false
var etats: Array[Dictionary] = []        # par espèce : ech (échantillons), etat, t (éclosion)
var lieux: Array[Dictionary] = []        # échantillons dans le monde : d, e, pris
var surprises: Array[Dictionary] = []    # plantes semées au loin par les mésanges : d, vu, nom
var ressemes := 0
var _chrono := {}
var _pas := 0

func preparer(e) -> void:
	eco = e
	for k in ESPECES.size():
		etats.append({"ech": 0, "etat": CHERCHER, "t": 0.0})
		for j in ESPECES[k].ech:
			var d := Globe.avancer(Economie.BASE, Vector3.RIGHT.rotated(Economie.BASE, k * 2.39996 + j * 2.1 + 0.6), ESPECES[k].loin + 13.0 * j)
			lieux.append({"d": d, "e": k, "pris": false})

static func lieu() -> Vector3:
	return Globe.avancer(Economie.place(), Vector3.LEFT, 10.8)

func libre(k: int) -> bool: return etats[k].etat == LIBRE
func relachees() -> int: return etats.filter(func(s): return s.etat == LIBRE).size()
func palier() -> int: return 0 if not construite else (3 if relachees() >= 5 else (2 if relachees() >= 2 else 1))
func colons_possibles() -> bool: return relachees() >= AVANT_COLONS

## L'espèce sur laquelle on travaille : la première pas encore relâchée (-1 : toutes le sont).
func suivante() -> int:
	for k in etats.size():
		if etats[k].etat != LIBRE:
			return k
	return -1

func construire() -> bool:
	if construite or eco.seve < PRIX:
		return false
	eco.seve -= PRIX
	construite = true
	return true

## Pousse ramasse ce qui est à ses pieds ; renvoie l'espèce trouvée, ou -1.
func ramasser(d: Vector3) -> int:
	for l in lieux:
		if not l.pris and d.dot(l.d) > 0.9998 and Globe.distance(d, l.d) < 4.5:
			l.pris = true
			etats[l.e].ech += 1
			return l.e
	return -1

func a_ramasser(d: Vector3) -> bool:
	return lieux.any(func(l): return not l.pris and d.dot(l.d) > 0.9998 and Globe.distance(d, l.d) < 4.5)

func a_decouvrir(d: Vector3) -> bool:
	return surprises.any(func(s): return not s.vu and d.dot(s.d) > 0.998 and Globe.distance(d, s.d) < 13.0)

## Ce qui manque encore dans la nature pour relâcher l'espèce k : [texte, prêt].
func habitat(k: int) -> Array:
	var nb := [0, 0, 0, 0, 0]
	for p in eco.plantes:
		nb[p.e] += 1
	var arbres: int = nb[2] + nb[3] + nb[4]
	match k:
		0: return ["%d massifs de fleurs sur 6" % mini(nb[0], 6), nb[0] >= 6]
		1: return ["%d massifs de fleurs sur 12, %d buissons sur 5" % [mini(nb[0], 12), mini(nb[1], 5)], nb[0] >= 12 and nb[1] >= 5]
		2: return ["%d arbres sur 12" % mini(arbres, 12), arbres >= 12]
		3: return _planete(0.05)
		4: return ["un lac, sorti de la glace" if eco.lacs_ouverts() > 0 else "un lac : il en dort sous la glace", eco.lacs_ouverts() > 0]
		5: return ["%d arbres sur 40" % mini(arbres, 40), arbres >= 40]
		6: return _planete(0.12)
	return _planete(0.20)

func _planete(part: float) -> Array:
	return ["%d %% de planète vivante sur %d %%" % [mini(int(eco.planete_vivante() * 100.0), int(part * 100.0)), int(part * 100.0)], eco.planete_vivante() >= part]

func peut_agir(k: int) -> bool:
	var s := etats[k]
	match s.etat:
		CHERCHER: return s.ech >= ESPECES[k].ech and eco.seve >= ESPECES[k].cout
		PRETE: return habitat(k)[1]
	return false

## Lance l'étape suivante : analyser et faire éclore, ou relâcher.
func agir(k: int) -> bool:
	if not peut_agir(k):
		return false
	var s := etats[k]
	if s.etat == CHERCHER:
		eco.seve -= ESPECES[k].cout
		s.etat = ECLORE
		s.t = 0.0
	else:
		s.etat = LIBRE
	return true

func vivre(dt: float) -> void:
	for k in etats.size():
		if etats[k].etat == ECLORE:
			etats[k].t += dt
			if etats[k].t >= ESPECES[k].duree:
				etats[k].etat = PRETE
	if libre(2) and _temps("mesange", dt, 95.0) and surprises.size() < 45:
		_semer_loin()
	if libre(3) and _temps("lapin", dt, 0.9):
		for n in 3:
			eco._etendre(true)
	if libre(5) and _temps("cerf", dt, 35.0) and ressemes < 120:
		_ressemer()
	if libre(7) and _temps("raie", dt, 7.0):
		var d: Vector3 = eco._chercher(_pas, Economie.BASE)
		if d != Vector3.ZERO:
			for i in Globe.autour(d, 9.0):
				eco._mouiller(i, 1.0)

func _temps(nom: String, dt: float, periode: float) -> bool:
	_chrono[nom] = _chrono.get(nom, 0.0) + dt
	if _chrono[nom] < periode:
		return false
	_chrono[nom] = fmod(_chrono[nom], periode)
	_pas += 1
	return true

## Une graine lâchée très loin, dans la cendre : un îlot de vie que l'on découvrira peut-être un jour.
func _semer_loin() -> void:
	var a := _pas * 2.39996
	var d := Globe.avancer(Economie.BASE, Vector3.RIGHT.rotated(Economie.BASE, a), 110.0 + 420.0 * fposmod(_pas * 0.618, 1.0))
	if not eco.sec(d) or not eco.terrain_libre(d, 5.0):
		return
	for i in Globe.autour(d, 6.5):
		eco._mouiller(i, 3.0)
	var e := 1 + _pas % 4
	eco.plantes.append({"e": e, "d": d, "age": 0.0, "cadeau": true})
	eco.plantes_changees = true
	surprises.append({"d": d, "vu": false, "e": e})

func _ressemer() -> void:
	var arbres: Array = eco.plantes.filter(func(p): return p.e >= 2)
	if arbres.is_empty():
		return
	var p: Dictionary = arbres[_pas * 7 % arbres.size()]
	var d := Globe.avancer(p.d, Globe.tangente(p.d).rotated(p.d, _pas * 2.4), 11.0)
	if eco.refus_plante(p.e, d) == "":
		eco.plantes.append({"e": p.e, "d": d, "age": 0.0, "cadeau": true})
		eco.plantes_changees = true
		ressemes += 1

## La surprise à portée de vue de Pousse, pas encore découverte.
func decouvrir(d: Vector3) -> Dictionary:
	for s in surprises:
		if not s.vu and d.dot(s.d) > 0.998 and Globe.distance(d, s.d) < 13.0:
			s.vu = true
			return s
	return {}

## Où pointer la flèche : l'échantillon qui manque, sinon (avec les renards) la surprise la plus proche.
func piste(ici: Vector3) -> Vector3:
	var res := Vector3.ZERO
	var k := suivante()
	if construite and k >= 0 and etats[k].etat == CHERCHER and etats[k].ech < ESPECES[k].ech:
		for l in lieux:
			if l.e == k and not l.pris and (res == Vector3.ZERO or ici.dot(l.d) > ici.dot(res)):
				res = l.d
	elif libre(6):
		for s in surprises:
			if not s.vu and (res == Vector3.ZERO or ici.dot(s.d) > ici.dot(res)):
				res = s.d
	return res

func sauver() -> Dictionary:
	return {"construite": construite, "etats": etats.duplicate(true), "pris": lieux.map(func(l): return l.pris), "surprises": surprises.duplicate(true), "ressemes": ressemes, "pas": _pas}

func charger(d: Dictionary) -> void:
	construite = d.construite
	for k in mini(d.etats.size(), etats.size()):
		etats[k] = d.etats[k]
	for k in mini(d.pris.size(), lieux.size()):
		lieux[k].pris = d.pris[k]
	surprises.assign(d.surprises)
	ressemes = d.ressemes
	_pas = d.pas
