## Logique du jeu, séparée de l'affichage : une planète de cendre qui reverdit case par case.
## Pas d'aléatoire caché : tout dépend de l'état, pour que le joueur robot puisse simuler.
class_name Economie
extends RefCounted

const PROD_HERBE := 0.006                # sève par seconde d'une case entièrement verte
const DUREE_POUSSE := 100.0              # secondes entre l'arrosage et l'herbe haute
const TIC := 0.25                        # la végétation avance 4 fois par seconde
const PORTEE_RECHARGE := 6.0
const SUR_PLACE := ["puits", "arroseur"]  # se construisent avec la tablette ; le reste s'achète au QG
const PORTEE_QG := 9.0
const BASE := Vector3.UP                 # où la capsule est tombée

const AMELIORATIONS := {
	"debit":     {"nom": "Meilleur jet",          "aide": "arrose plus vite",               "base": 12.0,  "facteur": 1.6, "max": 12},
	"reservoir": {"nom": "Réservoir plus grand",  "aide": "plus d'eau à emporter",          "base": 15.0,  "facteur": 1.6, "max": 15},
	"rayon":     {"nom": "Arrosoir plus large",   "aide": "arrose une plus grande zone",    "base": 30.0,  "facteur": 2.0, "max": 8},
	"vitesse":   {"nom": "Jambes de Pousse",      "aide": "Pousse marche plus vite",        "base": 40.0,  "facteur": 1.9, "max": 8},
	"rendement": {"nom": "Herbe plus riche",      "aide": "+20 % de sève",                  "base": 50.0,  "facteur": 1.9, "max": 20},
	"puits":     {"nom": "Creuser un puits ici",  "aide": "remplit le réservoir, loin de la base", "base": 60.0, "facteur": 1.5, "max": 60},
	"arroseur":  {"nom": "Poser un arroseur ici", "aide": "arrose tout seul autour de lui", "base": 90.0,  "facteur": 1.3, "max": 80},
	"portee":    {"nom": "Arroseurs plus forts",  "aide": "tous les arroseurs vont plus loin", "base": 400.0, "facteur": 2.6, "max": 8},
}

var vie := PackedFloat32Array()          # 0 = cendre, 1 = herbe haute
var eau := PackedFloat32Array()          # eau bue par la case, pas encore transformée en herbe
var octets := PackedByteArray()          # la vie en 0..255, pour la carte graphique
var faces_changees := [true, true, true, true, true, true]
var seve := 0.0
var total_seve := 0.0
var reserve := 30.0
var niveaux := {}
var puits: Array[Vector3] = []
var arroseurs: Array[Vector3] = []

var releve := 0.0                        # dernier pourcentage lu sur l'écran du QG (0..1)

var _actives := {}                       # cases en train de pousser
var _zones: Array = []                   # par arroseur : les cases encore à arroser
var _somme_vie := 0.0
var _somme_prod := 0.0
var _reste := 0.0

func _init() -> void:
	vie.resize(Globe.CASES)
	eau.resize(Globe.CASES)
	octets.resize(Globe.CASES)
	for id in AMELIORATIONS:
		niveaux[id] = 0

func rayon_arrosoir() -> float: return 2.2 + 0.7 * niveaux.rayon
func debit() -> float: return 0.7 * pow(1.25, niveaux.debit)       # part d'eau donnée à une case par seconde
func capacite() -> float: return 30.0 * pow(1.3, niveaux.reservoir)
func vitesse() -> float: return 3.0 * pow(1.12, niveaux.vitesse)
func rendement() -> float: return pow(1.2, niveaux.rendement)
func portee_arroseur() -> float: return 7.0 * pow(1.3, niveaux.portee)
func production() -> float: return _somme_prod * PROD_HERBE * rendement()
func planete_vivante() -> float: return _somme_vie / Globe.CASES
func cases_vertes() -> int: return int(_somme_prod)

## L'écran du QG fait une mesure quand on le consulte ; renvoie le progrès depuis la visite d'avant.
func mesurer() -> float:
	var progres := planete_vivante() - releve
	releve = planete_vivante()
	return progres

func cout(id: String) -> float:
	var a: Dictionary = AMELIORATIONS[id]
	return ceil(a.base * pow(a.facteur, niveaux[id]))

func peut_acheter(id: String) -> bool:
	return niveaux[id] < AMELIORATIONS[id].max and seve >= cout(id)

## `ici` : où se trouve Pousse (les puits et les arroseurs se posent à ses pieds).
func acheter(id: String, ici := BASE) -> bool:
	if not peut_acheter(id):
		return false
	seve -= cout(id)
	niveaux[id] += 1
	match id:
		"puits": puits.append(ici)
		"arroseur":
			arroseurs.append(ici)
			_zones.append(_zone(ici))
		"portee":
			for k in arroseurs.size():
				_zones[k] = _zone(arroseurs[k])
	return true

func _zone(d: Vector3) -> Array:
	return Globe.autour(d, portee_arroseur()).keys().filter(func(i): return vie[i] + eau[i] < 1.0)

func eau_proche(d: Vector3) -> Vector3:
	var res := BASE
	for p in puits:
		if d.dot(p) > d.dot(res):
			res = p
	return res

## Près de la base ou d'un puits, le réservoir se remplit tout seul.
func remplir(d: Vector3, dt: float) -> bool:
	if reserve >= capacite() or Globe.distance(d, eau_proche(d)) > PORTEE_RECHARGE:
		return false
	reserve = minf(capacite(), reserve + capacite() * dt / 3.0)
	return true

## Pousse arrose autour de lui. Une unité de réserve = une seconde d'arrosage.
func arroser(d: Vector3, dt: float) -> bool:
	var t := minf(dt, reserve)
	if t <= 0.0:
		return false
	reserve -= t
	var r := rayon_arrosoir()
	var cases := Globe.autour(d, r)
	for i in cases:
		_mouiller(i, debit() * t * (1.0 - 0.4 * cases[i] / r))
	return true

func _mouiller(i: int, q: float) -> bool:
	var manque := 1.0 - vie[i] - eau[i]
	if manque > 0.0:
		eau[i] += minf(q, manque)
		_actives[i] = true
	return manque <= q

func avancer(dt: float) -> void:
	_reste += dt
	while _reste >= TIC:
		_reste -= TIC
		_tic(TIC)

func _tic(dt: float) -> void:
	for k in _zones.size():
		if not _zones[k].is_empty():
			var fini := true
			for i in _zones[k]:
				if not _mouiller(i, 0.02 * dt):
					fini = false
			if fini:
				_zones[k] = []
	var finies := []
	var pas := dt / DUREE_POUSSE
	for i in _actives:
		var q := minf(eau[i], pas)
		var avant := vie[i]
		var apres := avant + q
		eau[i] -= q
		if eau[i] < 0.0005:
			eau[i] = 0.0
			finies.append(i)
		if apres > 0.998:
			apres = 1.0
		vie[i] = apres
		_somme_vie += apres - avant
		_somme_prod += maxf(0.0, apres * 2.0 - 1.0) - maxf(0.0, avant * 2.0 - 1.0)
		var o := int(apres * 255.0)
		if octets[i] != o:
			octets[i] = o
			@warning_ignore("integer_division")
			faces_changees[i / (Globe.N * Globe.N)] = true
	for i in finies:
		_actives.erase(i)
	var p := production() * dt
	seve += p
	total_seve += p

func sauver(ici: Vector3) -> Dictionary:
	return {"version": 2, "vie": vie.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD),
		"eau": eau.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD),
		"seve": seve, "total": total_seve, "reserve": reserve, "niveaux": niveaux.duplicate(),
		"releve": releve, "puits": puits.duplicate(), "arroseurs": arroseurs.duplicate(), "ici": ici,
		"heure": Time.get_unix_time_from_system()}

## Recharge une sauvegarde ; renvoie la sève gagnée pendant l'absence (12 h au plus).
func charger(d: Dictionary) -> float:
	var taille := Globe.CASES * 4
	var v: PackedByteArray = d.vie.decompress(taille, FileAccess.COMPRESSION_ZSTD)
	var e: PackedByteArray = d.eau.decompress(taille, FileAccess.COMPRESSION_ZSTD)
	if v.size() != taille or e.size() != taille:
		return 0.0
	vie = v.to_float32_array()
	eau = e.to_float32_array()
	_somme_vie = 0.0
	_somme_prod = 0.0
	_actives.clear()
	for i in Globe.CASES:
		if vie[i] > 0.0 or eau[i] > 0.0:
			_somme_vie += vie[i]
			_somme_prod += maxf(0.0, vie[i] * 2.0 - 1.0)
			octets[i] = int(vie[i] * 255.0)
			if eau[i] > 0.0:
				_actives[i] = true
	seve = d.seve
	total_seve = d.total
	reserve = d.reserve
	releve = d.get("releve", 0.0)
	for k in niveaux:
		niveaux[k] = int(d.niveaux.get(k, 0))
	puits.assign(d.puits)
	arroseurs.assign(d.arroseurs)
	_zones.clear()
	for a in arroseurs:
		_zones.append(_zone(a))
	faces_changees.fill(true)
	return rattraper(Time.get_unix_time_from_system() - float(d.heure))

## Fait passer d'un coup un long moment (jeu fermé ou onglet caché) ; renvoie la sève gagnée.
func rattraper(secondes: float) -> float:
	var absence := clampf(secondes, 0.0, 43200.0)
	var avant := seve
	# D'abord la végétation finit de pousser (pas de 5 s), puis tout est stable : calcul direct.
	var t := 0.0
	while t < absence and t < 1200.0 and not (_actives.is_empty() and _zones.all(func(z): return z.is_empty())):
		var pas := minf(5.0, absence - t)
		_tic(pas)
		t += pas
	var gain := production() * (absence - t)
	seve += gain
	total_seve += gain
	return seve - avant
