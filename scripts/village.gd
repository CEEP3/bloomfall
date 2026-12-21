## Un village de colons : un métier choisi par le joueur, des champs, des cabanes, des habitants.
## Les places sont notées par rapport au dôme : un angle et une distance.
class_name Village
extends RefCounted

const METIERS := [
	{"nom": "Agriculteurs", "aide": "labourent des champs et récoltent de la nourriture"},
	{"nom": "Bâtisseurs",   "aide": "ramassent bois et pierre, puis construisent des cabanes"},
	{"nom": "Jardiniers",   "aide": "arrosent la cendre et plantent des arbres autour du village"},
]
const NOMS := ["Aubeline", "Clairmousse", "Belle-Averse", "Trois-Germes", "Hautepousse", "Rivemousse", "Doucelande",
	"Verte-Étoile", "Boutondor", "Fontsève", "Racineclaire", "Pré-du-Semeur", "Longuefeuille", "Dernier-Givre"]
const PRENOMS := ["Lina", "Tomas", "Aïcha", "Noé", "Mei", "Oscar", "Inès", "Samir", "Rose", "Kofi", "Jade", "Émile",
	"Yuna", "Pablo", "Zoé", "Idris", "Alma", "Louis", "Nour", "Félix", "Maya", "Hugo", "Salomé", "Tao"]
const CHAMPS_MAX := 6
const CABANES_MAX := 6
const CULTURES := ["blé", "tournesols", "légumes"]
const DUREE_CULTURE := [110.0, 150.0, 130.0]
const RECOLTE := [6.0, 9.0, 7.0]
const BOIS_CABANE := 20.0
const PIERRE_CABANE := 10.0

var eco                                  # l'Economie (sans type : les deux scripts se connaissent)
var numero := 0
var centre := Vector3.UP
var metier := -1                         # -1 : ils attendent qu'on leur parle
var habitants := 4
var champs: Array[Dictionary] = []       # a, r, c (culture), age
var cabanes: Array[Dictionary] = []      # a, r, fait (0..1)
var arbres := 0
var _travail := 0.0
var _naissance := 0.0
var _essais := 0

func nom() -> String: return NOMS[numero % NOMS.size()]
func prenom(k: int) -> String: return PRENOMS[(numero * 5 + k) % PRENOMS.size()]
func places() -> int: return 4 + 2 * cabanes.filter(func(m): return m.fait >= 1.0).size()
func bras() -> float: return habitants / 4.0

func lieu(p: Dictionary) -> Vector3:
	return Globe.avancer(centre, Globe.tangente(centre).rotated(centre, p.a), p.r)

func vivre(dt: float) -> void:
	match metier:
		0: _cultiver(dt)
		1: _batir(dt)
		2: _jardiner(dt)
	if metier != 0:                      # les champs poussent quand même, sans être récoltés
		for c in champs:
			c.age = minf(c.age + dt, DUREE_CULTURE[c.c])
	_naissance += dt
	if habitants < places() and eco.nourriture >= 10.0 and _naissance > 25.0:
		_naissance = 0.0
		eco.nourriture -= 10.0
		habitants += 1

func _cultiver(dt: float) -> void:
	for c in champs:
		c.age += dt
		if c.age >= DUREE_CULTURE[c.c] + 6.0:      # quelques secondes de champ doré, puis la récolte
			c.age = 0.0
			eco.nourriture += RECOLTE[c.c] * bras()
	_travail += dt * bras()
	if champs.size() < CHAMPS_MAX and _travail > 30.0:
		_travail = 0.0
		var p := _place(20.0, 26.0, 5.0)
		if not p.is_empty():
			p.c = champs.size() % CULTURES.size()
			p.age = 0.0
			champs.append(p)
			eco.nettoyer(lieu(p), 4.2)
			eco.villages_changes = true

func _batir(dt: float) -> void:
	eco.bois += 0.30 * bras() * dt
	eco.pierre += 0.16 * bras() * dt
	for m in cabanes:
		if m.fait < 1.0:
			m.fait = minf(1.0, m.fait + dt * bras() / 40.0)
			return
	if cabanes.size() < CABANES_MAX and eco.bois >= BOIS_CABANE and eco.pierre >= PIERRE_CABANE:
		var p := _place(11.0, 14.0, 4.0)
		if not p.is_empty():
			eco.bois -= BOIS_CABANE
			eco.pierre -= PIERRE_CABANE
			p.fait = 0.0
			cabanes.append(p)
			eco.nettoyer(lieu(p), 3.4)
			eco.villages_changes = true

func _jardiner(dt: float) -> void:
	_travail += dt * bras()
	if _travail < 14.0:
		return
	_travail = 0.0
	_essais += 1
	var t := Globe.tangente(centre)
	for n in 14:
		var d := Globe.avancer(centre, t.rotated(centre, (_essais * 5 + n) * 2.39996), 12.0 + 110.0 * sqrt(fposmod((_essais + n) * 0.618, 1.0)))
		if eco.sec(d):
			for i in Globe.autour(d, 6.0):
				eco._mouiller(i, 1.0)
			return
	if arbres < 40:
		var d := Globe.avancer(centre, t.rotated(centre, _essais * 2.4), 30.0 + fposmod(_essais * 7.3, 26.0))
		if eco.refus_plante(1 + arbres % 3, d) == "":
			eco.plantes.append({"e": 1 + arbres % 3, "d": d, "age": 0.0, "cadeau": true})
			eco.plantes_changees = true
			arbres += 1

## Une place libre autour du dôme. Les petites plantes gênantes sont coupées (elles donnent du bois) ;
## on ne touche ni aux grands chênes, ni aux puits, ni aux arroseurs.
func _place(rmin: float, rmax: float, large: float) -> Dictionary:
	for n in 14:
		_essais += 1
		var p := {"a": fposmod(_essais * 2.39996, TAU), "r": lerpf(rmin, rmax, fposmod(_essais * 0.618, 1.0))}
		var d := lieu(p)
		if eco.vie[Globe.case_de(d)] < 0.9 or not eco.terrain_libre(d, large):
			continue
		var gene := false
		for q in champs:
			gene = gene or Globe.distance(d, lieu(q)) < large + 4.2
		for q in cabanes:
			gene = gene or Globe.distance(d, lieu(q)) < large + 2.6
		if not gene:
			eco.couper(d, large)
			return p
	return {}

## Ce que dit le colon qu'on aborde : cela dépend de la vie du village.
func parole(k: int) -> String:
	var choix: Array
	if metier < 0:
		choix = ["On vient de se réveiller… Par quoi on commence, Pousse ?", "J'ai dormi combien de temps ? Dis-nous quoi faire, on a hâte !", "L'air sent bon ici. On cherche du travail !"]
	elif eco.nourriture < 10.0 and habitants < places():
		choix = ["La cabane est prête, mais il faudrait plus de nourriture pour accueillir quelqu'un.", "Un village d'agriculteurs nous aiderait bien !"]
	elif metier == 0:
		choix = ["Regarde ces champs ! Sur le vaisseau, on n'en voyait qu'en photo.", "Les tournesols, c'est pour le moral. Et pour l'huile.", "J'ai trouvé un vieux sillon en labourant… Quelqu'un cultivait ici avant nous."]
	elif metier == 1:
		choix = ["Une cabane avec une fenêtre. Une vraie fenêtre !", "On replante toujours après avoir coupé, promis.", "La pierre d'ici est bizarre. On dirait qu'elle a déjà été taillée."]
	else:
		choix = ["On arrose un peu plus loin chaque jour. Comme toi !", "Celui-là, je l'ai appelé Gérard. C'est un bouleau.", "Tu crois que les oiseaux reviendront un jour ?"]
	return choix[(k + _essais) % choix.size()]

func sauver() -> Dictionary:
	return {"metier": metier, "habitants": habitants, "champs": champs.duplicate(true), "cabanes": cabanes.duplicate(true), "arbres": arbres, "essais": _essais}

func charger(d: Dictionary) -> void:
	metier = d.metier
	habitants = d.habitants
	champs.assign(d.champs)
	cabanes.assign(d.cabanes)
	arbres = d.arbres
	_essais = d.essais
