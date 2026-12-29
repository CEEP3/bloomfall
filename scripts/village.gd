## Un village de colons : ses habitants, répartis entre cinq métiers par le joueur, leurs besoins, leurs champs, leurs maisons.
## Les places sont notées par rapport au dôme : un angle et une distance.
class_name Village
extends RefCounted

const METIERS := [
	{"nom": "Agriculteurs", "aide": "Ils labourent des champs et récoltent de la nourriture."},
	{"nom": "Bâtisseurs",   "aide": "Ils ramassent bois et pierre, puis construisent maisons et bâtiments."},
	{"nom": "Jardiniers",   "aide": "Ils arrosent, plantent des arbres, et ouvrent la cendre profonde."},
	{"nom": "Puisatiers",   "aide": "Ils tirent de l'eau à boire pour tous les villages."},
	{"nom": "Chercheurs",   "aide": "Ils trouvent du savoir pour les découvertes, et un peu plus de sève."},
]
const NOMS := ["Aubeline", "Clairmousse", "Belle-Averse", "Trois-Germes", "Hautepousse", "Rivemousse", "Doucelande",
	"Verte-Étoile", "Boutondor", "Fontsève", "Racineclaire", "Pré-du-Semeur", "Longuefeuille", "Dernier-Givre"]
const PRENOMS := ["Lina", "Tomas", "Aïcha", "Noé", "Mei", "Oscar", "Inès", "Samir", "Rose", "Kofi", "Jade", "Émile",
	"Yuna", "Pablo", "Zoé", "Idris", "Alma", "Louis", "Nour", "Félix", "Maya", "Hugo", "Salomé", "Tao"]
const CHAMPS_MAX := 6
const CABANES_MAX := 6
const RATION := 2.0                      # ce que mange, et boit, un habitant en une minute
const EAU_PUISATIER := 6.0               # l'eau tirée par un puisatier en une minute
const SEVE_CHERCHEUR := 0.006
const MINIMUM := 4                       # un village ne se vide jamais en dessous
const TENTES := 4                        # habitants qu'on peut accueillir en plus des places, sous la toile
const SEUIL_DEPART := 25.0               # bonheur sous lequel certains remontent au Semeur
const TEMPS_PROFOND := 300.0              # secondes pour que quatre jardiniers ouvrent un coin de cendre profonde
const PORTEE_CADRE := 45.0               # les arbres qu'on voit de sa fenêtre
const RANGS := [{"nom": "Campement", "min": 0}, {"nom": "Hameau", "min": 6}, {"nom": "Village", "min": 12}, {"nom": "Bourg", "min": 20}]
const BATIMENTS := [
	{"nom": "pompe",  "rang": 1, "bois": 40.0,  "pierre": 30.0,  "effet": "les champs poussent plus vite, et un tiers d'eau en plus"},
	{"nom": "éolienne", "rang": 2, "bois": 90.0,  "pierre": 60.0,  "effet": "arrose les champs : les récoltes donnent moitié plus"},
	{"nom": "école",  "rang": 2, "bois": 120.0, "pierre": 90.0,  "effet": "+3 % de sève sur toute la planète"},
	{"nom": "marché", "rang": 3, "bois": 200.0, "pierre": 150.0, "effet": "+8 de bonheur"},
]
## Ce que les colons fabriquent avec les pièces des vieux robots ; c'est le joueur qui choisit où.
const EQUIPEMENTS := [
	{"nom": "Lampes",             "pieces": 8,  "effet": "+5 de bonheur"},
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
var habitants := 4
var postes: Array[int] = [0, 0, 0, 0, 0]  # combien d'habitants dans chaque métier ; les autres sont sans travail
var installe := false                    # false : ils attendent qu'on leur parle, et vivent des rations de la capsule
var auto := false                        # le village se répartit le travail tout seul
var bonheur := 65.0                      # 0 à 100
var cadre := 0.5                         # la beauté de l'endroit, 0 à 1 (voir regarder)
## Le métier le plus courant, -1 s'ils attendent. L'écrire y met tout le monde.
var metier: int:
	get: return postes.find(postes.max()) if installe and postes.max() > 0 else -1
	set(m):
		postes.fill(0)
		auto = false
		installe = m >= 0
		if m >= 0:
			postes[m] = habitants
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
var _colere := 0.0                       # secondes passées très malheureux
var _partage := 0.0
var _racines := 0.0
var _ordre: Array = []                   # la cendre profonde, la plus proche du village à la fin
var _ordre_de := -1
var _brume := 0.0
var _essais := 0

func nom() -> String: return NOMS[numero % NOMS.size()]
func prenom(k: int) -> String: return PRENOMS[(numero * 5 + k) % PRENOMS.size()]
func places() -> int:
	var n := 4
	for m in cabanes:
		n += (6 if eco.societe.sait("maisons") else 4) if m.fait >= 1.0 and m.get("grande", false) else (2 if m.fait >= 1.0 or m.get("grande", false) else 0)
	return n
func rang() -> int:
	var r := 0
	for k in RANGS.size():
		if habitants >= RANGS[k].min:
			r = k
	return r
func a_batiment(k: int) -> bool: return batiments.any(func(b): return b.k == k and b.fait >= 1.0)
## Heureux, on travaille plus vite ; malheureux, plus lentement.
func entrain() -> float: return 0.6 + 0.4 * bonheur / 60.0 if bonheur < 60.0 else 1.0 + 0.3 * (bonheur - 60.0) / 40.0
func bras(m: int) -> float: return postes[m] / 4.0 * entrain() * (1.25 if a_equipement(1) else 1.0) * eco.societe.si("outils", 1.15) * eco.societe.mesure("travail", 1.0) * (eco.societe.si("ateliers", 1.5) if m == 1 else (eco.societe.si("terreau", 1.5) if m == 2 else 1.0))
func sans_travail() -> int: return habitants - postes.reduce(func(n, p): return n + p, 0)

## Le métier de l'habitant k, -1 s'il n'en a pas.
func poste_de(k: int) -> int:
	for m in postes.size():
		k -= postes[m]
		if k < 0:
			return m
	return -1

## Ce que le métier m rapporte en une minute (nourriture, bois, eau) ; les chercheurs : la part de sève en plus.
func rapport(m: int) -> float:
	match m:
		0: return _par_champs() * bras(0)
		1: return 18.0 * bras(1)
		3: return _par_puisatier() * 4.0 * bras(3) * eco.societe.mesure("eau", 1.0)
		4: return SEVE_CHERCHEUR * 4.0 * bras(4)
	return 0.0

func _par_puisatier() -> float: return EAU_PUISATIER * (1.33 if a_batiment(0) else 1.0) * eco.societe.si("puits", 1.5) * (1.25 if au_lac() else 1.0)
func au_lac() -> bool: return Globe.LACS.size() == eco.lacs.size() and range(eco.lacs.size()).any(func(k): return eco.lacs[k] == 1 and centre.dot(Globe.LACS[k][0]) > 0.9 and Globe.distance(centre, Globe.LACS[k][0]) < Globe.LACS[k][1] + Economie.PORTEE_LAC)

## La récolte d'une minute pour quatre agriculteurs, avec les champs d'aujourd'hui (ou `au_moins` champs).
func _par_champs(au_moins := 0) -> float:
	var n := 0.0
	for k in maxi(champs.size(), au_moins):
		var c := k % CULTURES.size()
		n += RECOLTE[c] / (DUREE_CULTURE[c] + 6.0)
	return n * 60.0 * eco.societe.si("irrigation", 1.3) * (1.25 if a_batiment(0) else 1.0) * (1.5 if a_batiment(1) else 1.0)

# --- La population ----------------------------------------------------------------------------------------------------

## Les quatre besoins, de 0 à 1 : manger, boire, être logé, vivre dans un bel endroit.
func besoins() -> Array[float]:
	return [eco.repas, eco.soif, minf(1.0, float(places()) / habitants), cadre]

## Le bonheur vers lequel va le village. Sans manger ou sans boire, le reste ne console pas.
func bonheur_vise() -> float:
	var b := besoins()
	var n := (0.30 * b[0] + 0.28 * b[1] + 0.24 * b[2] + 0.18 * b[3]) * (0.4 + 0.6 * minf(b[0], b[1]))
	return clampf(n * 90.0 + (8.0 if a_batiment(3) else 0.0) + (5.0 if a_equipement(0) else 0.0) + (7.0 if eco.societe.sait("veillees") else 0.0) + eco.societe.mesure("bonheur", 0.0), 0.0, 100.0)

## Le besoin le moins bien servi, s'il l'est vraiment mal ; -1 sinon.
func plainte() -> int:
	var b := besoins()
	var pire := b.find(b.min())
	return pire if installe and b[pire] < 0.7 else -1

## Ce qu'on voit de sa fenêtre : des arbres et des fleurs autour, et les animaux revenus sur la planète.
func regarder() -> void:
	var n := 0.0
	var limite := cos(PORTEE_CADRE / Globe.RAYON)
	for p in eco.plantes:
		if centre.dot(p.d) > limite:
			n += 1.0 if p.e >= 2 else 0.4
	cadre = minf(1.0, 0.25 + 0.45 * minf(1.0, n / (8.0 + habitants)) + 0.30 * eco.arche.relachees() / 8.0)

## Déplace un habitant vers le métier m (+1), ou l'en retire (-1).
func affecter(m: int, sens: int) -> bool:
	if m < 0 or m >= postes.size() or (sens > 0 and sans_travail() <= 0) or (sens < 0 and postes[m] <= 0):
		return false
	postes[m] += 1 if sens > 0 else -1
	installe = true
	auto = false
	return true

## Le village se répartit le travail : d'abord de quoi manger et boire, puis bâtir, arroser et chercher.
func equilibrer() -> void:
	installe = true
	auto = true
	var allant := lerpf(1.0, entrain() * (1.25 if a_equipement(1) else 1.0) * eco.societe.si("outils", 1.15), 0.8)      # sans tout miser sur leur bonne humeur
	var paysans := mini(ceili(habitants * eco.ration() / allant / (_par_champs(4) / 4.0)), maxi(1, habitants / 2))
	var puisatiers := mini(ceili(habitants * eco.ration() / allant / _par_puisatier()), maxi(1, habitants / 3))
	var reste := habitants - paysans - puisatiers
	var acheve := cabanes.size() >= CABANES_MAX and batiments.size() >= BATIMENTS.size() and (cabanes + batiments).all(func(p): return p.fait >= 1.0 and (p.has("k") or p.get("grande", false)))
	var batisseurs := mini(reste, 1 if acheve else ceili(reste * 0.5))
	var chercheurs := roundi((reste - batisseurs) * 0.4)
	postes.assign([paysans, batisseurs, reste - batisseurs - chercheurs, puisatiers, chercheurs])

func accueillir(n: int) -> void:
	habitants += n
	if auto:
		equilibrer()

## Un habitant remonte au Semeur : d'abord quelqu'un sans travail, sinon du métier le plus nombreux.
func _partir() -> void:
	if sans_travail() <= 0:
		postes[postes.find(postes.max())] -= 1
	habitants -= 1
	eco.nouvelles.append("À %s, un habitant est remonté dormir au Semeur : %s" % [nom(), ["ils ont faim.", "ils ont soif.", "ils n'ont pas de toit.", "l'endroit est trop triste."][maxi(0, plainte())]])

func _ressentir(dt: float) -> void:
	bonheur = move_toward(bonheur, bonheur_vise(), dt * 0.2)
	_colere = _colere + dt if bonheur < SEUIL_DEPART else 0.0
	if _colere > 120.0 and habitants > MINIMUM:
		_colere = 60.0
		_partir()
func a_equipement(k: int) -> bool: return equipements.any(func(b): return b.k == k and b.fait >= 1.0)

## Pourquoi on ne peut pas fabriquer cet équipement ici ; "" si tout va bien.
func refus_equipement(k: int) -> String:
	if rang() < 1:
		return "il faut un hameau"
	if not installe:
		return "ils attendent du travail"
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
	if installe:
		_partage += dt
		if auto and _partage > 20.0:
			_partage = 0.0
			equilibrer()
		if not eco.absent:                   # le jeu est fermé : personne ne se fâche
			_ressentir(dt)
		_cultiver(dt)
		_batir(dt)
		_jardiner(dt)
		eco.eau_a_boire += rapport(3) / 60.0 * dt
		if rang() > 0 and not chemin_fini:
			_tracer(dt)
	if a_equipement(2):
		_brumiser(dt)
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

func _cultiver(dt: float) -> void:
	var force := bras(0)
	for c in champs:
		c.age += dt * (1.25 if a_batiment(0) else 1.0)
		if force <= 0.0:                 # personne pour récolter : le champ attend, doré
			c.age = minf(c.age, DUREE_CULTURE[c.c])
		if c.age >= DUREE_CULTURE[c.c] + 6.0:      # quelques secondes de champ doré, puis la récolte
			c.age = 0.0
			c.n = c.get("n", 0) + 1
			eco.nourriture += RECOLTE[c.c] * force * eco.societe.si("irrigation", 1.3) * (1.5 if a_batiment(1) else 1.0)
	_labour += dt * force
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
	var force := bras(1)
	if force <= 0.0:
		return
	eco.bois += 0.30 * force * dt
	eco.pierre += 0.20 * force * dt
	for m in equipements:
		if m.fait < 1.0:
			m.fait = minf(1.0, m.fait + dt * force / 60.0)
			eco.villages_changes = true
			if m.fait >= 1.0:
				eco.nouvelles.append("%s a installé : %s ! (%s)" % [nom(), EQUIPEMENTS[m.k].nom.to_lower(), EQUIPEMENTS[m.k].effet])
			return
	for m in cabanes + batiments:
		if m.fait < 1.0:
			m.fait = minf(1.0, m.fait + dt * force / (90.0 if m.has("k") else 40.0))
			if m.fait >= 1.0 and m.has("k"):
				eco.nouvelles.append("%s a fini de construire : %s ! (%s)" % [nom(), BATIMENTS[m.k].nom, BATIMENTS[m.k].effet])
			return
	if eco.reserver:                         # tout ce qu'on ramasse est gardé pour le grand jardin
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

## Les jardiniers ouvrent la cendre profonde, du plus proche au plus loin : eux seuls savent le faire.
func _reveiller_la_cendre(dt: float) -> void:
	if not eco.profonde:
		return
	_racines += dt * bras(2) * eco.societe.si("racines", 2.0)
	if _racines < TEMPS_PROFOND:
		return
	_racines -= TEMPS_PROFOND
	if _ordre_de != eco.profonde_depuis:
		_ordre_de = eco.profonde_depuis
		_ordre = []
		for b in Economie.BLOCS:
			if eco.terrain[b] == Economie.PROFONDE:
				_ordre.append([centre.dot(Economie._centre_bloc(b)), b])
		_ordre.sort()
	while not _ordre.is_empty():
		var b: int = _ordre.pop_back()[1]
		if eco.terrain[b] == Economie.PROFONDE:
			eco.ouvrir_cendre(Economie._centre_bloc(b))
			return

## De jeunes arbres autour du village, là où il reste de la place.
func planter(n: int) -> void:
	for k in n * 6:
		_essais += 1
		var d := Globe.avancer(centre, Globe.tangente(centre).rotated(centre, _essais * 2.4), 24.0 + fposmod(_essais * 7.3, 20.0))
		if eco.refus_plante(2, d) == "":
			eco.plantes.append({"e": 2, "d": d, "age": 0.0, "cadeau": true})
			eco.plantes_changees = true
			n -= 1
			if n <= 0:
				return

func _jardiner(dt: float) -> void:
	_reveiller_la_cendre(dt)
	_travail += dt * bras(2)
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
	var sien := poste_de(k)
	if not installe:
		choix = ["On vient de se réveiller… Par quoi on commence, Pousse ?", "J'ai dormi combien de temps ? Dis-nous quoi faire, on a hâte !", "L'air sent bon ici. On cherche du travail !"]
	elif plainte() >= 0:
		choix = [["On se serre la ceinture en ce moment… Il faudrait plus d'agriculteurs.", "La soupe est claire, ces jours-ci."],
			["L'eau est rationnée. Quelques puisatiers de plus, et tout irait mieux.", "Je rêve d'un grand verre d'eau fraîche."],
			["On dort sous la toile, faute de maisons. Les bâtisseurs manquent de bras.", "Il ronfle, dans la tente d'à côté. Vivement les maisons !"],
			["C'est un peu nu par ici. Quelques arbres changeraient tout.", "Mes enfants aimeraient voir des animaux et des fleurs."]][plainte()]
	elif _essais % 3 == 0 and (rang() >= 2 or a_batiment(0)):
		choix = ["%s, un vrai %s… Quand je pense qu'on dormait dans des capsules." % [nom(), RANGS[rang()].nom.to_lower()], "Le soir, quand les fenêtres s'allument, on se croirait sur l'ancienne Terre."]
		if a_batiment(1): choix.append("Tu entends l'éolienne tourner ? C'est elle qui arrose les champs.")
		if a_batiment(2): choix.append("À l'école, les petits ont dessiné un robot avec une pousse sur la tête. C'est toi !")
		if a_batiment(3): choix.append("Au marché, on échange des tournesols contre des histoires.")
		if a_equipement(0): choix.append("Ces lampes, c'étaient des drones. Je trouve qu'ils ont une belle retraite.")
		if a_equipement(2): choix.append("Le matin, la tour à brume fait des arcs-en-ciel. Tu devrais venir voir !")
		if chemin_fini: choix.append("En traçant le chemin, on est tombés sur des pavés. Très, très vieux.")
	elif sien < 0:
		choix = ["Moi, je n'ai pas encore de travail. Tu as une idée ?", "Je regarde les nuages. C'est bien, mais j'aimerais me rendre utile."]
	elif sien == 0:
		choix = ["Regarde ces champs ! Sur le vaisseau, on n'en voyait qu'en photo.", "Les tournesols, c'est pour le moral. Et pour l'huile.", "J'ai trouvé un vieux sillon en labourant… Quelqu'un cultivait ici avant nous."]
	elif sien == 1:
		choix = ["Une cabane avec une fenêtre. Une vraie fenêtre !", "On replante toujours après avoir coupé, promis.", "La pierre d'ici est bizarre. On dirait qu'elle a déjà été taillée."]
	elif sien == 3:
		choix = ["Goûte cette eau ! Elle a dormi trois cents ans sous la cendre.", "Plus on est nombreux, plus les seaux sont lourds.", "Au fond du puits, il y a des lettres gravées. On ne sait pas les lire."]
	elif sien == 4:
		choix = ["J'ai compté onze sortes de mousse ce matin. Onze !", "Cette planète a une mémoire. J'essaie de la lire.", "La sève monte plus vite quand on chante. Je te jure, j'ai mesuré."]
	else:
		choix = ["On arrose un peu plus loin chaque jour. Comme toi !", "Celui-là, je l'ai appelé Gérard. C'est un bouleau.", "Tu entends les mésanges ? Mes petits-enfants grandiront avec elles."]
	return choix[(k + _essais) % choix.size()]

func sauver() -> Dictionary:
	return {"postes": postes.duplicate(), "installe": installe, "auto": auto, "bonheur": bonheur, "cadre": cadre, "habitants": habitants, "champs": champs.duplicate(true), "cabanes": cabanes.duplicate(true), "arbres": arbres, "essais": _essais,
		"batiments": batiments.duplicate(true), "equipements": equipements.duplicate(true), "chemin": chemin.duplicate(), "chemin_fini": chemin_fini}

func charger(d: Dictionary) -> void:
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
	if d.has("postes"):
		postes.assign(d.postes)
		installe = d.installe
		auto = d.auto
		bonheur = d.bonheur
		cadre = d.cadre
	elif d.get("metier", -1) >= 0:           # un village d'avant la version 1.9 : il se répartit le travail
		equilibrer()
