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
const AIDE := 0.34                       # chacun donne un coup de main aux deux autres métiers
const RANGS := [{"nom": "Campement", "min": 0}, {"nom": "Hameau", "min": 6}, {"nom": "Village", "min": 12}, {"nom": "Bourg", "min": 20}]
const BATIMENTS := [
	{"nom": "pompe",  "rang": 1, "bois": 40.0,  "pierre": 30.0,  "effet": "les champs poussent plus vite"},
	{"nom": "éolienne", "rang": 2, "bois": 90.0,  "pierre": 60.0,  "effet": "arrose les champs : les récoltes donnent moitié plus"},
	{"nom": "école",  "rang": 2, "bois": 120.0, "pierre": 90.0,  "effet": "+3 % de sève sur toute la planète"},
	{"nom": "marché", "rang": 3, "bois": 200.0, "pierre": 150.0, "effet": "les habitants arrivent deux fois plus vite"},
]
## Ce que les colons fabriquent avec les pièces des vieux robots ; c'est le joueur qui choisit où.
const EQUIPEMENTS := [
	{"nom": "Lampes",             "pieces": 8,  "effet": "de nouveaux habitants plus vite"},
	{"nom": "Panneaux solaires",  "pieces": 12, "effet": "tous travaillent un quart plus vite"},
	{"nom": "Tour à brume",       "pieces": 16, "effet": "arrose la cendre à 150 m à la ronde"},
]
const PORTEE_BRUME := 150.0
const BOIS_MAISON := 45.0                # une cabane agrandie en maison à étage
const PIERRE_MAISON := 40.0
const PAS_CHEMIN := 2.0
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
var batiments: Array[Dictionary] = []    # k (lequel), a, r, fait
var equipements: Array[Dictionary] = []  # k (lequel), a, r, fait
var chemin: Array[Vector3] = []          # du dôme vers le village voisin, ou vers la capsule
var chemin_fini := false
var pave := 0                            # invité, ou partie rechargée : pavés déjà posés au sol
var _rang_vu := 0
var _labour := 0.0
var _marche := 0.0
var _travail := 0.0
var _naissance := 0.0
var _brume := 0.0
var _essais := 0

func nom() -> String: return NOMS[numero % NOMS.size()]
func prenom(k: int) -> String: return PRENOMS[(numero * 5 + k) % PRENOMS.size()]
func places() -> int:
	var n := 4
	for m in cabanes:
		n += 4 if m.fait >= 1.0 and m.get("grande", false) else (2 if m.fait >= 1.0 or m.get("grande", false) else 0)
	return n
func rang() -> int:
	var r := 0
	for k in RANGS.size():
		if habitants >= RANGS[k].min:
			r = k
	return r
func a_batiment(k: int) -> bool: return batiments.any(func(b): return b.k == k and b.fait >= 1.0)
func prix_habitant() -> float: return 10.0 + 3.0 * maxi(0, habitants - 4)
func bras() -> float: return habitants / 4.0 * (1.25 if a_equipement(1) else 1.0)
func a_equipement(k: int) -> bool: return equipements.any(func(b): return b.k == k and b.fait >= 1.0)

## Pourquoi on ne peut pas fabriquer cet équipement ici ; "" si tout va bien.
func refus_equipement(k: int) -> String:
	if rang() < 1:
		return "il faut un hameau"
	if metier < 0:
		return "ils attendent un métier"
	return "%d pièces" % EQUIPEMENTS[k].pieces if eco.pieces < EQUIPEMENTS[k].pieces else ""

func equiper(k: int) -> bool:
	if refus_equipement(k) != "" or equipements.any(func(b): return b.k == k):
		return false
	var p := {"a": 0.0, "r": 0.0}
	if k > 0:
		for n in 8:
			p = _place(16.0, 28.0 + 3.0 * n, 3.6)
			if not p.is_empty():
				break
		if p.is_empty():
			return false
		eco.nettoyer(lieu(p), 3.4)
	eco.pieces -= EQUIPEMENTS[k].pieces
	p.k = k
	p.fait = 0.0
	equipements.append(p)
	eco.villages_changes = true
	return true

## Les lampes : une ronde autour du dôme, puis une tous les dix mètres au bord du chemin.
func lampes() -> Array[Vector3]:
	var res: Array[Vector3] = []
	var t := Globe.tangente(centre)
	for n in 7:
		res.append(Globe.avancer(centre, t.rotated(centre, n * TAU / 7.0 + 0.2), 8.4))
	for n in range(6, mini(chemin.size() - 1, 150), 5):
		var d := chemin[n]
		res.append(Globe.avancer(d, d.cross(chemin[n + 1] - d) * (1.0 if n % 2 else -1.0), 1.7))
	return res

func lieu(p: Dictionary) -> Vector3:
	return Globe.avancer(centre, Globe.tangente(centre).rotated(centre, p.a), p.r)

func vivre(dt: float) -> void:
	if metier >= 0:
		var aide := AIDE
		_cultiver(dt, 1.0 if metier == 0 else aide)
		_batir(dt * (1.0 if metier == 1 else aide))
		_jardiner(dt * (1.0 if metier == 2 else aide))
		if rang() > 0 and not chemin_fini:
			_tracer(dt)
	if a_equipement(2):
		_brumiser(dt)
	_naissance += dt * (2.0 if a_batiment(3) else 1.0) * (1.25 if a_equipement(0) else 1.0)
	if habitants < places() and eco.nourriture >= prix_habitant() and _naissance > 40.0 + 8.0 * maxi(0, habitants - 4):
		_naissance = 0.0
		eco.nourriture -= prix_habitant()
		habitants += 1
	if rang() > _rang_vu:
		_rang_vu = rang()
		eco.nouvelles.append("%s grandit : c'est maintenant un %s de %d habitants !" % [nom(), RANGS[_rang_vu].nom.to_lower(), habitants])

## La tour à brume : elle prend le relais des drones autour du village.
func _brumiser(dt: float) -> void:
	_brume += dt
	if _brume < 7.0:
		return
	_brume = 0.0
	var t := Globe.tangente(centre)
	for n in 16:
		_essais += 1
		var d := Globe.avancer(centre, t.rotated(centre, _essais * 2.39996), PORTEE_BRUME * sqrt(fposmod(_essais * 0.618, 1.0)))
		if eco.sec(d):
			for i in Globe.autour(d, 8.0):
				eco._mouiller(i, 1.0)
			return

func _cultiver(dt: float, force: float) -> void:
	for c in champs:
		c.age += dt * (1.25 if a_batiment(0) else 1.0)
		if force <= 0.0:                 # personne pour récolter : le champ attend, doré
			c.age = minf(c.age, DUREE_CULTURE[c.c])
		if c.age >= DUREE_CULTURE[c.c] + 6.0:      # quelques secondes de champ doré, puis la récolte
			c.age = 0.0
			c.n = c.get("n", 0) + 1
			eco.nourriture += RECOLTE[c.c] * bras() * force * (1.5 if a_batiment(1) else 1.0)
	_labour += dt * bras() * force
	if champs.size() < CHAMPS_MAX and _labour > 30.0:
		_labour = 0.0
		var p := _place(20.0, 26.0, 5.0)
		if not p.is_empty():
			p.c = champs.size() % CULTURES.size()
			p.age = 0.0
			champs.append(p)
			eco.nettoyer(lieu(p), 4.2)
			eco.villages_changes = true

func _batir(dt: float) -> void:
	if dt <= 0.0:
		return
	eco.bois += 0.30 * bras() * dt
	eco.pierre += 0.16 * bras() * dt
	for m in equipements:
		if m.fait < 1.0:
			m.fait = minf(1.0, m.fait + dt * bras() / 60.0)
			eco.villages_changes = true
			if m.fait >= 1.0:
				eco.nouvelles.append("%s a installé : %s ! (%s)" % [nom(), EQUIPEMENTS[m.k].nom.to_lower(), EQUIPEMENTS[m.k].effet])
			return
	for m in cabanes + batiments:
		if m.fait < 1.0:
			m.fait = minf(1.0, m.fait + dt * bras() / (90.0 if m.has("k") else 40.0))
			if m.fait >= 1.0 and m.has("k"):
				eco.nouvelles.append("%s a fini de construire : %s ! (%s)" % [nom(), BATIMENTS[m.k].nom, BATIMENTS[m.k].effet])
			return
	for k in BATIMENTS.size():
		var f: Dictionary = BATIMENTS[k]
		if rang() < f.rang or batiments.any(func(b): return b.k == k):
			continue
		if eco.bois < f.bois or eco.pierre < f.pierre:
			return                           # ils mettent de côté pour ce chantier
		var p := _place(16.0, 33.0, 5.0)
		if not p.is_empty():
			eco.bois -= f.bois
			eco.pierre -= f.pierre
			p.k = k
			p.fait = 0.0
			batiments.append(p)
			eco.nettoyer(lieu(p), 4.0)
			eco.villages_changes = true
			return
	if rang() >= 2 and eco.bois >= BOIS_MAISON and eco.pierre >= PIERRE_MAISON:
		for m in cabanes:
			if not m.get("grande", false):
				eco.bois -= BOIS_MAISON
				eco.pierre -= PIERRE_MAISON
				m.grande = true
				m.fait = 0.0
				eco.villages_changes = true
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

## Les habitants tracent un chemin, pas à pas, en contournant les plantes et les bâtiments. Rien n'est coupé.
func _tracer(dt: float) -> void:
	_marche += dt
	while _marche > 4.0 and not chemin_fini:
		_marche -= 4.0
		var but: Vector3 = Economie.BASE
		for v in eco.villages:
			if v.numero < numero and Globe.distance(centre, v.centre) < Globe.distance(centre, but):
				but = v.centre
		if chemin.is_empty():
			chemin.append(Globe.avancer(centre, but - centre * centre.dot(but), 4.0))
			eco.paver(chemin[0])
		var d := chemin[-1]
		var vers := (but - d * d.dot(but)).normalized()
		var reste := Globe.distance(d, but)
		if reste < 5.5 or chemin.size() > 150:
			chemin_fini = true
			return
		var suite := Globe.avancer(d, vers, PAS_CHEMIN)
		if eco.vie[Globe.case_de(suite)] < 0.9:
			_marche = 0.0
			return                           # la cendre est encore là : on attend que ce soit vert
		if reste > 11.0 and Globe.distance(d, centre) > 9.0:
			for ecart in [0.0, 0.45, -0.45, 0.9, -0.9, 1.35, -1.35]:
				var essai := Globe.avancer(d, vers.rotated(d, ecart + 0.3 * sin(chemin.size() * 0.35 + numero)), PAS_CHEMIN)
				if eco.refus_plante(0, essai) in ["", Economie.SUR_CHEMIN]:
					suite = essai
					break
		chemin.append(suite)
		eco.paver(suite)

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
		if eco.vie[Globe.case_de(d)] < 0.9 or not eco.terrain_libre(d, large) or eco.sur_chemin(d, large - 1.0):
			continue
		var gene := false
		for v in eco.villages:
			if v.centre.dot(centre) < 0.95:
				continue
			for q in v.champs:
				gene = gene or Globe.distance(d, v.lieu(q)) < large + 4.2
			for q in v.cabanes:
				gene = gene or Globe.distance(d, v.lieu(q)) < large + 2.6
			for q in v.equipements:
				gene = gene or q.k > 0 and Globe.distance(d, v.lieu(q)) < large + 3.4
			for q in v.batiments:
				gene = gene or Globe.distance(d, v.lieu(q)) < large + 4.0
		if not gene:
			eco.couper(d, large)
			return p
	return {}

## Ce que dit le colon qu'on aborde : cela dépend de la vie du village.
func parole(k: int) -> String:
	var choix: Array
	if metier < 0:
		choix = ["On vient de se réveiller… Par quoi on commence, Pousse ?", "J'ai dormi combien de temps ? Dis-nous quoi faire, on a hâte !", "L'air sent bon ici. On cherche du travail !"]
	elif _essais % 3 == 0 and (rang() >= 2 or a_batiment(0)):
		choix = ["%s, un vrai %s… Quand je pense qu'on dormait dans des capsules." % [nom(), RANGS[rang()].nom.to_lower()], "Le soir, quand les fenêtres s'allument, on se croirait sur l'ancienne Terre."]
		if a_batiment(1): choix.append("Tu entends l'éolienne tourner ? C'est elle qui arrose les champs.")
		if a_batiment(2): choix.append("À l'école, les petits ont dessiné un robot avec une pousse sur la tête. C'est toi !")
		if a_batiment(3): choix.append("Au marché, on échange des tournesols contre des histoires.")
		if a_equipement(0): choix.append("Ces lampes, c'étaient des drones. Je trouve qu'ils ont une belle retraite.")
		if a_equipement(2): choix.append("Le matin, la tour à brume fait des arcs-en-ciel. Tu devrais venir voir !")
		if chemin_fini: choix.append("En traçant le chemin, on est tombés sur des pavés. Très, très vieux.")
	elif eco.nourriture < prix_habitant() and habitants < places():
		choix = ["La cabane est prête, mais il faudrait plus de nourriture pour accueillir quelqu'un.", "Un village d'agriculteurs nous aiderait bien !"]
	elif metier == 0:
		choix = ["Regarde ces champs ! Sur le vaisseau, on n'en voyait qu'en photo.", "Les tournesols, c'est pour le moral. Et pour l'huile.", "J'ai trouvé un vieux sillon en labourant… Quelqu'un cultivait ici avant nous."]
	elif metier == 1:
		choix = ["Une cabane avec une fenêtre. Une vraie fenêtre !", "On replante toujours après avoir coupé, promis.", "La pierre d'ici est bizarre. On dirait qu'elle a déjà été taillée."]
	else:
		choix = ["On arrose un peu plus loin chaque jour. Comme toi !", "Celui-là, je l'ai appelé Gérard. C'est un bouleau.", "Tu entends les mésanges ? Mes petits-enfants grandiront avec elles."]
	return choix[(k + _essais) % choix.size()]

func sauver() -> Dictionary:
	return {"metier": metier, "habitants": habitants, "champs": champs.duplicate(true), "cabanes": cabanes.duplicate(true), "arbres": arbres, "essais": _essais,
		"batiments": batiments.duplicate(true), "equipements": equipements.duplicate(true), "chemin": chemin.duplicate(), "chemin_fini": chemin_fini}

func charger(d: Dictionary) -> void:
	metier = d.metier
	habitants = d.habitants
	champs.assign(d.champs)
	cabanes.assign(d.cabanes)
	arbres = d.arbres
	_essais = d.essais
	batiments.assign(d.get("batiments", []))
	equipements.assign(d.get("equipements", []))
	chemin.assign(d.get("chemin", []))
	chemin_fini = d.get("chemin_fini", false)
	_rang_vu = rang()
