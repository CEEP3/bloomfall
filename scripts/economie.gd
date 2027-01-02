## Logique du jeu, séparée de l'affichage : une planète de cendre qui reverdit case par case.
## Pas d'aléatoire caché : tout dépend de l'état, pour que le joueur robot puisse simuler.
class_name Economie
extends RefCounted

const PROD_HERBE := 0.006                # sève par seconde d'une case entièrement verte
const DUREE_POUSSE := 100.0              # secondes entre l'arrosage et l'herbe haute
const TIC := 0.1                         # à chaque tic, une part des cases avance : jamais de gros à-coup
const PARTS := 8
const PORTEE_RECHARGE := 6.0
const SUR_PLACE := ["puits", "arroseur", "balise"]  # se construisent avec la tablette ; le reste s'achète au QG
const PORTEE_QG := 9.0
const BASE := Vector3.UP                 # où la capsule est tombée

const AMELIORATIONS := {
	"debit":     {"nom": "Meilleur jet",          "aide": "arrose plus vite",               "base": 12.0,  "facteur": 1.6, "max": 12},
	"reservoir": {"nom": "Réservoir plus grand",  "aide": "plus d'eau à emporter",          "base": 15.0,  "facteur": 1.6, "max": 15},
	"rayon":     {"nom": "Arrosoir plus large",   "aide": "arrose une plus grande zone",    "base": 30.0,  "facteur": 2.0, "max": 8},
	"vitesse":   {"nom": "Jambes de Pousse",      "aide": "Pousse marche plus vite",        "base": 40.0,  "facteur": 1.9, "max": 8},
	"rendement": {"nom": "Herbe plus riche",      "aide": "+20 % de sève",                  "base": 50.0,  "facteur": 2.5, "max": 20},
	"puits":     {"nom": "Creuser un puits ici",  "aide": "remplit le réservoir, loin de la base", "base": 60.0, "facteur": 1.5, "max": 60},
	"arroseur":  {"nom": "Poser un arroseur ici", "aide": "arrose tout seul autour de lui", "base": 90.0,  "facteur": 1.3, "max": 80},
	"balise":    {"nom": "Poser une balise chaude", "aide": "fait fondre la glace autour",   "base": 2500.0, "facteur": 1.3, "max": 60},
	"portee":    {"nom": "Arroseurs plus forts",  "aide": "tous les arroseurs vont plus loin", "base": 400.0, "facteur": 2.6, "max": 8},
	"forestier": {"nom": "Robot forestier",       "aide": "plante des forêts tout seul",    "base": 60000.0, "facteur": 2.1, "max": 12},
	"drone":     {"nom": "Construire un drone",   "aide": "arrose seul la cendre",          "base": 12000.0, "facteur": 1.42, "max": 40},
	"drone_jet": {"nom": "Drones plus rapides",   "aide": "arrosent plus vite",             "base": 15000.0, "facteur": 2.3, "max": 10},
	"drone_zone": {"nom": "Drones plus larges",   "aide": "arrosent une plus grande zone",  "base": 20000.0, "facteur": 2.8, "max": 6},
}

## Le garage : dix véhicules, du plus modeste au plus fou. Chaque nombre multiplie ce que Pousse sait faire à pied.
## assise : hauteur où Pousse s'assoit ; bec : d'où sort l'eau (devant, hauteur). Le suivant se dévoile après l'achat.
const PRIX_GARAGE := 60.0
const PORTEE_GARAGE := 7.0
const PRIX_SALLE := 25000.0
const VEHICULES := [
	{"nom": "Trottinette",        "cout": 120.0,      "vitesse": 1.35, "eau": 1.0,  "zone": 1.0,  "assise": 0.28, "bec": Vector2(1.0, 1.35),  "aide": "file un peu plus vite"},
	{"nom": "Triporteur citerne", "cout": 500.0,      "vitesse": 1.25, "eau": 2.0,  "zone": 1.0,  "assise": 0.75, "bec": Vector2(1.5, 1.2),  "aide": "deux fois plus d'eau à bord"},
	{"nom": "Quad",               "cout": 1800.0,     "vitesse": 1.75, "eau": 1.6,  "zone": 1.1,  "assise": 0.8,  "bec": Vector2(1.5, 1.3),  "aide": "rapide et maniable"},
	{"nom": "Tracteur arroseur",  "cout": 7000.0,     "vitesse": 1.4,  "eau": 3.0,  "zone": 1.4,  "assise": 1.35, "bec": Vector2(2.0, 1.2),  "aide": "large rampe d'arrosage"},
	{"nom": "Buggy des dunes",    "cout": 60000.0,    "vitesse": 2.3,  "eau": 2.5,  "zone": 1.3,  "assise": 0.75, "bec": Vector2(1.9, 1.1),  "aide": "le plus rapide sur la cendre"},
	{"nom": "Camion-citerne",     "cout": 250000.0,   "vitesse": 1.6,  "eau": 8.0,  "zone": 1.7,  "assise": 1.7,  "bec": Vector2(2.9, 1.7),  "aide": "huit fois plus d'eau"},
	{"nom": "Foreuse",            "cout": 500000.0,   "vitesse": 1.6,  "eau": 5.0,  "zone": 1.6,  "assise": 1.6,  "bec": Vector2(3.4, 1.4),  "aide": "rochers cassés en un éclair, cendre épaisse arrosée comme la normale", "perce": true},
	{"nom": "Fondeur de glace",   "cout": 2000000.0,  "vitesse": 1.7,  "eau": 6.0,  "zone": 1.7,  "assise": 1.7,  "bec": Vector2(2.9, 1.5),  "aide": "fait fondre la glace en roulant", "perce": true, "fond": true},
	{"nom": "Aéroglisseur",       "cout": 8000000.0,  "vitesse": 2.5,  "eau": 7.0,  "zone": 1.9,  "assise": 1.2,  "bec": Vector2(3.0, 1.2),  "aide": "glisse partout, très vite", "perce": true, "fond": true},
	{"nom": "Dirigeable à pluie", "cout": 40000000.0, "vitesse": 2.3,  "eau": 14.0, "zone": 2.4,  "assise": 6.0,  "bec": Vector2(1.6, 5.2),  "aide": "vole et fait tomber la pluie sur une zone immense", "perce": true, "fond": true},
]

## Le QG grandit : un module descend du Semeur à chaque niveau.
const MODULES := [
	{"nom": "Serre",            "cout": 3000.0,      "aide": "+20 % de sève"},
	{"nom": "Centrale solaire", "cout": 25000.0,     "aide": "drones à l'établi, machines 30 % plus rapides"},
	{"nom": "Antenne-relais",   "cout": 800000.0,    "aide": "robots forestiers à l'établi, QG ouvert de partout (E)"},
	{"nom": "Téléporteur",      "cout": 12000000.0,  "aide": "rentrer au QG d'un coup (R)"},
	{"nom": "Grand dôme",       "cout": 100000000.0, "aide": "+50 % de sève"},
]

## Ce que Pousse plante lui-même, sur une herbe déjà haute. duree : secondes pour devenir adulte.
const PLANTES := [
	{"nom": "Massif de fleurs", "cout": 35.0,     "facteur": 1.22, "seve": 0.12,  "duree": 45.0,  "ecart": 2.4},
	{"nom": "Buisson à baies",  "cout": 300.0,    "facteur": 1.22, "seve": 0.8,   "duree": 90.0,  "ecart": 3.0},
	{"nom": "Bouleau",          "cout": 2500.0,   "facteur": 1.22, "seve": 5.0,   "duree": 180.0, "ecart": 4.5},
	{"nom": "Pommier",          "cout": 20000.0,  "facteur": 1.22, "seve": 22.0,  "duree": 260.0, "ecart": 6.0},
	{"nom": "Grand chêne",      "cout": 160000.0, "facteur": 1.22, "seve": 100.0, "duree": 420.0, "ecart": 9.0},
]
const FORET := 8                         # plantes posées d'un coup par « planter une forêt »
const FORET_COMPTE := 3                  # combien font monter le prix (une forêt revient moins cher que 8 plantes)
const PAR_FORESTIER := 60                # plantes qu'un robot forestier pose dans sa vie
const TEMPS_FORESTIER := 22.0            # secondes pour planter, une fois sur place
const PIECES := {"drone": 5, "forestier": 10}      # ce que les colons tirent d'un robot démonté
const PORTEE_DRONE := 200.0              # un drone ne s'éloigne pas plus d'un point d'eau : les puits lui ouvrent la route

# Le terrain, par blocs de 4 x 4 cases (environ 7 m). Les freins naturels de la planète.
const BLOCS := 6 * 64 * 64
const EPAISSE := 1                       # cendre épaisse : boit 3 fois plus d'eau
const BOIT_EPAISSE := 1.0                # part d'eau bue par seconde, au mieux ; un peu plus à chaque « Meilleur jet »
const GLACE := 2                         # rien ne pousse avant qu'une balise chaude la fasse fondre
const SOUS_ROCHER := 3
const PROFONDE := 4                      # cendre profonde : seuls les jardiniers des villages savent l'ouvrir
const SEUIL_PROFONDE := 0.45             # elle se montre quand la planète est vivante à 45 %
const PART_PROFONDE := 0.36              # ce qu'elle couvre alors, au plus, de la planète entière
const RAYON_PROFONDE := 10.0
const NB_ROCHERS := 90
const PENTE_MAX := 0.30                  # au-delà, on ne bâtit pas
const PORTEE_ROCHER := 7.0
const PORTEE_BALISE := 20.0
const DUREE_ROCHER := 4.0                # secondes pour casser un gros rocher
const RAYON_VERT_MIN := 8.0
const SEUIL_COLONS := 0.30               # les premiers colons se réveillent, puis d'autres tous les 5 %
const MAX_COLONIES := 14
const PROVISIONS := 100.0                # nourriture et eau apportées par chaque capsule qui fonde un village
const MAX_CAPSULES := 12.0
const TEMPS_CAPSULE := 12.0              # secondes pour préparer un réveil de plus
const RESERVE_CALME := 2.0               # minutes de réserve sous lesquelles on commence à se rationner
const CHARGE_DRONE := 10                  # zones arrosées avec un réservoir plein
const TEMPS_BOIRE := 1.6                 # secondes pour refaire le plein
const LAC_VILLAGE := 26.0                # un village à moins de cette distance de la rive : la glace reste où elle est
const PLAGE_BOIRE := 4.5                 # Pousse remplit son réservoir depuis la rive
const PORTEE_LAC := 90.0                 # et à moins de celle-ci, ses puisatiers y puisent
const SUR_CHEMIN := "un chemin passe ici"

var terrain := PackedByteArray()
var terrain_change := [true, true, true, true, true, true]
var rochers: Array[Vector3] = []
var casses := PackedByteArray()          # 1 = rocher déjà cassé
var balises: Array[Vector3] = []
var colonies: Array[Vector3] = []
var arche := Arche.new()
var histoire := Histoire.new()
var societe := Societe.new()
var herbier := Herbier.new()
var meteo := Meteo.new()
var lacs := PackedByteArray()            # par lac de Globe : 0 = pris dans la glace, 1 = ouvert, 2 = jamais (un village vit là)
var lacs_neufs: Array[int] = []          # la première eau vient d'y apparaître : la glace craque
var lac_bouge := false                   # de la glace a fondu sur un lac : ce qui était posé dessus flotte ou part sur la rive
var fondus := PackedInt32Array()          # les blocs qui viennent de céder, pour l'affichage
var _fontes := {}                        # lac entamé -> ses blocs encore gelés, du plus proche au plus loin de la première brèche
var _eaux := {}                          # lac -> des points où puiser
var _avant_lac := {}                     # ce qu'il y avait là avant qu'on y mette un lac
var deplaces: Array = []                 # [d'où, vers où] : ce qui se trouvait sur la glace est poussé sur la rive
var profonde := false                    # s'est-elle déjà montrée ?
var profonde_depuis := 0                 # change quand il faut la recompter
var villages: Array[Village] = []        # un par colonie
var villages_changes := true
var nouvelles: Array[String] = []        # ce que les villages ont à annoncer
var rase := {}                           # cases sans herbe à l'écran : champs, maisons, chemins
var chemins := {}
var nourriture := 0.0
var eau_a_boire := 0.0                   # la réserve d'eau des villages
var repas := 1.0                         # 1 = chacun mange à sa faim, 0 = plus rien ; la soif, pareil
var soif := 1.0
var capsules := 4.0                      # colons que le Semeur peut réveiller tout de suite
var reserver := false                    # les villages ne bâtissent plus rien de neuf : tout va au grand jardin
var absent := false                      # on rattrape le temps passé hors du jeu
var bois := 0.0
var pierre := 0.0
var decouvertes := {}                    # ce que Pousse a déjà rencontré (messages montrés une seule fois)
var vie := PackedFloat32Array()          # 0 = cendre, 1 = herbe haute
var eau := PackedFloat32Array()          # eau bue par la case, pas encore transformée en herbe
var octets := PackedByteArray()          # deux nombres par case (vie, eau) en 0..255, pour la carte graphique
var change := [true, true, true, true, true, true]   # faces que la carte graphique doit relire
var seve := 0.0
var total_seve := 0.0
var reserve := 30.0
var niveaux := {}
var puits: Array[Vector3] = []
var arroseurs: Array[Vector3] = []
var drones: Array[Dictionary] = []       # ici, but, travail (secondes déjà passées à arroser), etat
var pieces := 0                          # pièces tirées des robots confiés aux colons
var rendus := {"drone": 0, "forestier": 0}
var modules := 0                         # niveau du QG
var garage := false                      # le garage est-il construit ?
var achetes := 0                         # véhicules achetés (toujours dans l'ordre)
var vehicule := -1                       # celui que Pousse conduit, -1 = à pied
var gare := -1                           # celui qui attend dehors, -1 = aucun
var lieu_gare := Vector3.ZERO            # où il attend
var cap_gare := Vector3.ZERO             # et vers où il regarde
var salle := false                       # la salle d'arcade est-elle construite ?
var jeux: Array = []                     # jeux installés, en plus du tir
var records := {}                        # jeu -> [[nom, score]…], les cinq meilleurs
var elans := {}                          # voir _elan
var suit := false                         # invité d'un équipage : l'hôte décide, cette planète-ci suit
var quand_verse := Callable()            # prévenu de l'eau que verse Pousse (jeu à plusieurs)
var _eau_due := 0.0                      # temps d'arrosage pas encore versé (grandes zones)
var forestiers: Array[Dictionary] = []   # ici, but, travail, poses (plantes déjà posées), clairiere, e, etat
var plantes: Array[Dictionary] = []      # e (espèce), d (direction), age
var plantes_changees := true

var releve := 0.0                        # dernier pourcentage lu sur l'écran du QG (0..1)

var _actives: Array[Dictionary] = []     # cases en train de pousser, réparties en PARTS groupes
var _part := 0
var _zones: Array = []                   # par arroseur : les cases encore à arroser
var _somme_vie := 0.0
var _somme_prod := 0.0
var _reste := 0.0
var _prod_plantes := 0.0
var _recherches := 0
var _pas_nature := 0
var _places_dites := 0                   # villages possibles déjà annoncés
var _alertes := [false, false]
var _regarde := 0
var _pause_rochers := 0
var rochers_changes := false              # les colons en ont cassé un : la planète doit le montrer

func _init() -> void:
	vie.resize(Globe.CASES)
	eau.resize(Globe.CASES)
	octets.resize(Globe.CASES * 2)
	for id in AMELIORATIONS:
		niveaux[id] = 0
	for k in PARTS:
		_actives.append({})
	Globe.seches.clear()                 # une autre partie commence : tous ses lacs sont là, et gelés
	Globe.gele.resize(BLOCS)
	Globe.gele.fill(1)
	lacs.resize(Globe.bassins.lacs.size())
	_preparer_terrain()
	_degager_le_centre()
	arche.preparer(self)
	herbier.preparer(self)
	meteo.preparer(self)
	histoire.preparer(self)
	societe.eco = self

func rayon_arrosoir() -> float: return (2.2 + 0.7 * niveaux.rayon) * _atout("zone")
func debit() -> float: return 0.7 * pow(1.25, niveaux.debit) * _elan("jet")       # part d'eau donnée à une case par seconde
func capacite() -> float: return 30.0 * pow(1.3, niveaux.reservoir) * _atout("eau") * (1.3 if arche.libre(4) else 1.0)
func vitesse() -> float: return 3.0 * pow(1.12, niveaux.vitesse) * _atout("vitesse") * _elan("pas")
func rendement() -> float: return pow(1.2, niveaux.rendement)
func portee_arroseur() -> float: return 7.0 * pow(1.3, niveaux.portee)
func production() -> float: return (_somme_prod * PROD_HERBE * (1.1 if arche.libre(0) else 1.0) + _prod_plantes * (1.25 if arche.libre(1) else 1.0) * herbier.multiplicateur()) * rendement() * (1.0 + 0.08 * colonies.size() + 0.005 * population() + 0.03 * ecoles() + recherche()) * (1.2 if modules >= 1 else 1.0) * (1.5 if modules >= 5 else 1.0) * societe.si("pollen", 1.2) * (1.5 if histoire.fini else 1.0) * _elan("seve")
func _elan(quoi: String) -> float: return 1.0 + elans[quoi][0] if elans.has(quoi) else 1.0
func elan_machines() -> float: return 1.3 if modules >= 2 else 1.0
func rayon_drone() -> float: return 4.0 * pow(1.16, niveaux.drone_zone)
func temps_drone() -> float: return 11.0 / pow(1.2, niveaux.drone_jet)   # pour bien mouiller une zone
func duree_rocher() -> float: return DUREE_ROCHER * (0.2 if _sait("perce") else 1.0)
func devant() -> float: return rayon_arrosoir() + (0.9 if vehicule < 0 else VEHICULES[vehicule].bec.x * 0.6)    # de Pousse au centre de la zone arrosée
func _atout(quoi: String) -> float: return 1.0 if vehicule < 0 else VEHICULES[vehicule][quoi]
func _sait(quoi: String) -> bool: return vehicule >= 0 and VEHICULES[vehicule].has(quoi)

## Le centre du campement : une petite place ronde. Le QG au nord, le garage à l'est, l'Arche à l'ouest, et une place
## gardée au sud. Toutes les façades se regardent.
static func place() -> Vector3: return Globe.avancer(BASE, Vector3.BACK, 12.0)
static func lieu_garage() -> Vector3: return Globe.avancer(place(), Vector3.RIGHT, 9.6)
static func lieu_salle() -> Vector3: return Globe.avancer(BASE, Vector3.BACK, 22.4)

## d est-il sur la place, ou à moins de `large` mètres d'un de ses bâtiments ?
static func au_centre(d: Vector3, large: float) -> bool:
	return Globe.distance(d, place()) < 6.0 + large or Globe.distance(d, lieu_garage()) < 6.0 + large or Globe.distance(d, Arche.lieu()) < 6.0 + large or Globe.distance(d, lieu_salle()) < 6.0 + large

func _degager_le_centre() -> void:
	nettoyer(place(), 6.0)
	nettoyer(lieu_garage(), 5.0)
	nettoyer(Arche.lieu(), 5.6)
	nettoyer(lieu_salle(), 5.2)

## Les parties commencées quand les bâtiments étaient éparpillés : on libère la place.
func _faire_le_centre() -> void:
	for p in plantes.filter(func(x): return au_centre(x.d, 0.5)):
		seve += PLANTES[p.e].cout
		plantes.erase(p)
	for liste: Array[Vector3] in [puits, arroseurs, balises]:
		for k in liste.size():
			if au_centre(liste[k], 0.5):
				var vers := liste[k] - place() * liste[k].dot(place())
				liste[k] = Globe.avancer(place(), vers if vers.length() > 0.0001 else Vector3(1, 0, 1), 18.5)

func ameliorer_qg() -> bool:
	if modules >= MODULES.size() or seve < MODULES[modules].cout:
		return false
	seve -= MODULES[modules].cout
	modules += 1
	return true

func construire_garage() -> bool:
	if garage or seve < PRIX_GARAGE:
		return false
	seve -= PRIX_GARAGE
	garage = true
	return true

## Achète le véhicule suivant et monte dedans.
func acheter_vehicule(monte := true) -> bool:
	if not garage or achetes >= VEHICULES.size() or seve < VEHICULES[achetes].cout:
		return false
	seve -= VEHICULES[achetes].cout
	achetes += 1
	if monte:
		conduire(achetes - 1)
	return true

func conduire(k: int) -> void:
	if k >= achetes:
		return
	var part := reserve / capacite()
	vehicule = k
	gare = -1
	reserve = part * capacite()              # le réservoir garde la même part d'eau

## Pousse saute du véhicule, qui reste où il est.
func descendre(ou: Vector3, cap: Vector3) -> void:
	var k := vehicule
	conduire(-1)
	gare = k
	lieu_gare = ou
	cap_gare = cap

func planete_vivante() -> float: return _somme_vie / Globe.CASES
func cases_vertes() -> int: return int(_somme_prod)

## L'écran du QG fait une mesure quand on le consulte ; renvoie le progrès depuis la visite d'avant.
func mesurer() -> float:
	var progres := planete_vivante() - releve
	releve = planete_vivante()
	return progres

## Ce que l'achat change vraiment, par exemple « 2,2 m > 2,9 m ». Vide si ça ne se mesure pas.
func effet(id: String) -> String:
	var avant := _mesure(id)
	if avant == "" or niveaux[id] >= AMELIORATIONS[id].max:
		return avant
	niveaux[id] += 1
	var apres := _mesure(id)
	niveaux[id] -= 1
	return "%s  >  %s" % [avant, apres]

func _mesure(id: String) -> String:
	match id:
		"rayon": return ("zone de %.1f m" % (rayon_arrosoir() * 2.0)).replace(".", ",")
		"portee": return "zone de %d m" % int(portee_arroseur() * 2.0)
		"debit": return ("jet x %.2f" % pow(1.25, niveaux.debit)).replace(".", ",")
		"reservoir": return "%d s d'eau" % int(capacite())
		"vitesse": return ("%.1f m/s" % vitesse()).replace(".", ",")
		"forestier": return "%d plantes posées tout seul" % (niveaux.forestier * PAR_FORESTIER) if niveaux.forestier > 0 else "aucun"
		"drone": return "%d drone%s" % [niveaux.drone, "s" if niveaux.drone > 1 else ""]
		"drone_jet": return ("%.1f s par zone" % temps_drone()).replace(".", ",")
		"drone_zone": return ("zone de %.1f m" % (rayon_drone() * 2.0)).replace(".", ",")
		"rendement": return ("sève x %.2f" % rendement()).replace(".", ",")
	return ""

func cout(id: String) -> float:
	var a: Dictionary = AMELIORATIONS[id]
	return ceil(a.base * pow(a.facteur, niveaux[id] + rendus.get(id, 0)))

# --- Terrain ---

static func bloc_de(i: int) -> int:
	return ((i >> 10) << 6) | ((i >> 2) & 63)

static func _centre_bloc(b: int) -> Vector3:
	return Globe.centre(((b >> 6) << 10) + 2 * Globe.N + ((b & 63) << 2) + 2)

func terrain_en(d: Vector3) -> int:
	return terrain[bloc_de(Globe.case_de(d))]

func _preparer_terrain() -> void:
	terrain.resize(BLOCS)
	var b := FastNoiseLite.new()
	b.seed = 41
	b.frequency = 0.011
	b.fractal_octaves = 2
	for k in BLOCS:
		var d := _centre_bloc(k)
		var loin := Globe.distance(d, BASE)
		var n := b.get_noise_3dv(d * Globe.RAYON)
		var g := b.get_noise_3dv(d * Globe.RAYON + Vector3(900, 0, 0))
		if d.y < -0.74 + g * 0.3 or (loin > 130.0 and g > 0.34):
			terrain[k] = GLACE
		elif loin > 26.0 and n > 0.16:
			terrain[k] = EPAISSE
	for k in lacs.size():
		for p in Globe.bassins.blocs[k]:
			_avant_lac[p] = terrain[p]
		for n in Globe.bassins.pleins[k]:
			terrain[Globe.bassins.blocs[k][n]] = GLACE
	var alea := RandomNumberGenerator.new()
	alea.seed = 303
	casses.resize(NB_ROCHERS)
	while rochers.size() < NB_ROCHERS:
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		if rochers.size() < 9:           # quelques-uns pas trop loin de la capsule
			d = Globe.avancer(BASE, Vector3.RIGHT.rotated(BASE, rochers.size() * 2.4), 32.0 + 11.0 * rochers.size())
		var k := bloc_de(Globe.case_de(d))
		if terrain[k] != SOUS_ROCHER:
			terrain[k] = SOUS_ROCHER
			rochers.append(_centre_bloc(k))

func _changer_bloc(b: int, t: int) -> void:
	var avant := terrain[b]
	terrain[b] = t
	terrain_change[b >> 12] = true
	if t == 0 and avant == GLACE and Globe.gele[b] == 1 and _avant_lac.has(b):
		_noyer(b)

## La glace fond en eau : tout ce qu'elle couvrait se met à pousser.
func _degeler(d: Vector3) -> void:
	var cases := Globe.autour(d, PORTEE_BALISE)
	for i in cases:
		if terrain[bloc_de(i)] == GLACE:
			_changer_bloc(bloc_de(i), 0)
	for i in cases:
		_mouiller(i, 1.0)
	_revoir_zones(d)

func _revoir_zones(d: Vector3) -> void:
	for k in arroseurs.size():
		if Globe.distance(arroseurs[k], d) < portee_arroseur() + 30.0:
			_zones[k] = _zone(arroseurs[k])

func glace_proche(d: Vector3) -> bool:
	var t := Globe.tangente(d)
	for r in [0.0, 7.0, 14.0, 19.0]:
		for j in 10:
			if terrain_en(Globe.avancer(d, t.rotated(d, j * TAU / 10.0), r)) == GLACE:
				return true
	return false

# --- Lacs ---

## Le numéro du lac (gelé ou non) qui couvre d, à `marge` mètres près (28 au plus), ou -1.
static func lac_de(d: Vector3, marge := 0.0) -> int:
	return Globe.lac_pres(d) if Globe.rive(d) > -marge else -1

func lacs_ouverts() -> int: return lacs.count(1)

## Le lac k a-t-il fini de fondre ?
func lac_libre(k: int) -> bool: return lacs[k] == 1 and not _fontes.has(k)

## Un bloc de glace cède sur un lac : dessous, il y a de l'eau. Tout ce qu'elle couvre compte comme vivant ; la rive, elle, se couvre d'herbe.
func _noyer(b: int, deja := false) -> void:
	var k := -1
	var mieux := -30.0
	Globe.gele[b] = 0
	fondus.append(b)
	lac_bouge = true
	for i in _cases_du_bloc(b):
		var r := Globe.rive_case(i)
		if r <= -30.0:
			continue
		if r > mieux:
			mieux = r
			k = Globe._numero[Globe._case_bassin(i)] - 1
		if suit:
			continue                         # l'hôte s'occupe du reste
		if r < 0.6:
			_mouiller(i, 1.0)
			continue
		_somme_vie += 1.0 - vie[i]
		_somme_prod += 1.0 - maxf(0.0, vie[i] * 2.0 - 1.0)
		vie[i] = 1.0
		eau[i] = 0.0
		_actives[i % PARTS].erase(i)
		rase[i] = true
		octets[i * 2] = 100
		octets[i * 2 + 1] = 0
		change[i >> 16] = true
	if k < 0:
		return
	var c := _centre_bloc(b)
	if Globe.rive(c) > 1.0:
		if not _eaux.has(k):
			_eaux[k] = PackedVector3Array()
		_eaux[k].append(c)
	if lacs[k] == 0:
		lacs[k] = 1
		_entamer(k, c)
		if not deja:
			lacs_neufs.append(k)
			if not suit:
				nouvelles.append("La glace cède… et dessous, il y avait un lac ! Tu peux y remplir ton réservoir, et tes drones aussi." if lacs_ouverts() == 1 else "La glace craque : un lac de plus s'ouvre sur la planète.")
	if not deja:
		_mettre_au_sec(k)

## Ce qui a déjà fondu sur le lac k, d'après le terrain ; sur la rive, d'après ce qui y pousse.
func _relire_lac(k: int, deja: bool) -> void:
	var l: PackedInt32Array = Globe.bassins.blocs[k]
	for n in l.size():
		if n >= Globe.bassins.pleins[k] and lacs[k] == 0:
			return
		var b := l[n]
		if Globe.gele[b] == 1 and (terrain[b] == 0 if n < Globe.bassins.pleins[k] else terrain[b] != GLACE and (vie[(b >> 6 << 10) | ((b & 63) << 2)] + eau[(b >> 6 << 10) | ((b & 63) << 2)] > 0.0)):
			_noyer(b, deja)

## Une brèche suffit : le reste du lac fond tout seul, de proche en proche.
func _entamer(k: int, c: Vector3) -> void:
	var l := []
	for b in Globe.bassins.blocs[k]:
		if Globe.gele[b] == 1:
			var d := _centre_bloc(b)
			l.append([Globe.distance(d, c) + 9.0 * sin(b * 2.4), b])
	l.sort()
	_fontes[k] = PackedInt32Array(l.map(func(x): return x[1]))

func _surveiller_lacs(dt: float) -> void:
	if suit:                             # le terrain vient de l'hôte
		for k in lacs.size():
			if lacs[k] < 2:
				_relire_lac(k, false)
		return
	for k in _fontes.keys():
		var l: PackedInt32Array = _fontes[k]
		var n := maxf(0.7, Globe.bassins.blocs[k].size() / 110.0) * dt      # moins de deux minutes pour les plus grands
		var tours := int(n) + int(randf() < fposmod(n, 1.0))
		while tours > 0 and not l.is_empty():
			var b := l[0]
			l.remove_at(0)
			if terrain[b] == GLACE:
				_changer_bloc(b, 0)
				tours -= 1
			elif Globe.gele[b] == 1:         # la rive : de la cendre, pas de la glace
				_noyer(b)
		if l.is_empty():
			_fontes.erase(k)
			lac_bouge = true
		else:
			_fontes[k] = l

## Ce qui se trouvait sur la glace qui vient de fondre part sur la rive. Les balises, elles, flottent.
func _mettre_au_sec(k: int) -> void:
	var mouille := func(d: Vector3, r: float) -> bool: return Globe.lac_pres(d) == k and not Globe.est_gele(d) and Globe.rive(d) > r
	for liste: Array[Vector3] in [puits, arroseurs]:
		for n in liste.size():
			if mouille.call(liste[n], -1.0):
				var avant := liste[n]
				var d := avant
				for essai in 40:             # chacun sa place sur la rive
					d = Globe.au_sec(Globe.avancer(avant, Globe.tangente(avant).rotated(avant, essai * 2.4), essai * 0.8), 3.5)
					if [puits, arroseurs, balises].all(func(x): return x.all(func(p): return p == avant or Globe.distance(p, d) > 2.5)):
						break
				liste[n] = d
				deplaces.append([avant, d])
				if liste == arroseurs and n < _zones.size():
					_zones[n] = _zone(d)
	if gare >= 0 and gare < 8 and lieu_gare != Vector3.ZERO and mouille.call(lieu_gare, -1.0):
		lieu_gare = Globe.au_sec(lieu_gare, 3.0)
		cap_gare = (cap_gare - lieu_gare * cap_gare.dot(lieu_gare)).normalized()
	for p in plantes.filter(func(x): return mouille.call(x.d, 0.0)):
		plantes.erase(p)
		if not p.has("cadeau") and not suit:
			seve += PLANTES[p.e].cout
		plantes_changees = true

## Partie rechargée : rien n'est sauvé des lacs, la glace fondue dit tout. Là où un village d'autrefois vit, il n'y en a pas.
func _retrouver_les_lacs() -> void:
	Globe.seches.clear()
	Globe.gele.fill(1)
	lacs.fill(0)
	lacs_neufs.clear()
	_fontes.clear()
	_eaux.clear()
	var secs := {}
	for v in villages:
		for r: float in [0.0, 14.0, LAC_VILLAGE]:
			for j in 8:
				secs[lac_de(Globe.avancer(v.centre, Globe.tangente(v.centre).rotated(v.centre, j * TAU / 8.0), r), 4.0)] = true
		for q in v.champs + v.cabanes + v.batiments + v.equipements:
			secs[lac_de(v.lieu(q), 3.0)] = true
	if histoire.jardin != Vector3.ZERO:
		for j in 16:
			secs[lac_de(Globe.avancer(histoire.jardin, Globe.tangente(histoire.jardin).rotated(histoire.jardin, j * TAU / 8.0), 10.0 if j < 8 else 24.0), 8.0)] = true
	secs.erase(-1)
	for k in secs:
		Globe.seches[k] = true
		lacs[k] = 2
		for b in Globe.bassins.blocs[k]:
			if terrain[b] == GLACE:
				terrain[b] = 0 if _avant_lac[b] == GLACE and histoire.fini else _avant_lac[b]
	for k in lacs.size():
		if lacs[k] == 2:
			continue
		for b in Globe.bassins.blocs[k]:
			if histoire.fini and terrain[b] == GLACE:
				terrain[b] = 0
		_relire_lac(k, true)
		if lacs[k] == 1:
			_entamer(k, _eaux[k][0] if _eaux.has(k) else Globe.bassins.lacs[k].centre)
			if _fontes[k].is_empty():
				_fontes.erase(k)
			_mettre_au_sec(k)

## Sous la cendre qui reste, la plus vieille : elle ne boit plus. Des taches d'un seul tenant, jamais sur un vestige.
func _montrer_profonde() -> void:
	if profonde or histoire.fini or villages.is_empty() or planete_vivante() < SEUIL_PROFONDE:
		return
	profonde = true
	profonde_depuis += 1
	var b := FastNoiseLite.new()
	b.seed = 77
	b.frequency = 0.016
	var grises := []
	for k in BLOCS:
		if terrain[k] >= GLACE:
			continue
		var cases := _cases_du_bloc(k)
		if cases.any(func(i): return vie[i] + eau[i] > 0.0):
			continue
		var d := _centre_bloc(k)
		if histoire.vestiges.any(func(v): return d.dot(v) > 0.99 and Globe.distance(d, v) < 20.0):
			continue
		grises.append([b.get_noise_3dv(d * Globe.RAYON), k])
	grises.sort()
	for n in mini(int(grises.size() * 0.8), int(BLOCS * PART_PROFONDE)):
		_changer_bloc(grises[-1 - n][1], PROFONDE)
	for k in arroseurs.size():
		_zones[k] = _zone(arroseurs[k])
	nouvelles.append("Le Semeur : « Tes drones reviennent bredouilles. Sous la cendre, il y en a une autre, bien plus vieille. Les jardiniers des villages, eux, sauront lui parler. »")

func part_profonde() -> float: return float(terrain.count(PROFONDE)) / BLOCS

func ouvrir_cendre(d: Vector3) -> void:
	var cases := Globe.autour(d, RAYON_PROFONDE)
	for i in cases:
		if terrain[bloc_de(i)] == PROFONDE:
			_changer_bloc(bloc_de(i), 0)
	for i in cases:
		_mouiller(i, 1.0)

## Ce que mange, et boit, un colon en une minute.
func ration() -> float: return Village.RATION * societe.si("greniers", 0.8)

## Le gros rocher à portée de main, ou -1.
func rocher_proche(d: Vector3) -> int:
	for k in rochers.size():
		if casses[k] == 0 and d.dot(rochers[k]) > 0.999 and Globe.distance(d, rochers[k]) < PORTEE_ROCHER:
			return k
	return -1

## Sous chaque rocher, une surprise. Renvoie ce qu'on y trouve : "source", "seve" ou "graine", et combien.
func casser(k: int) -> Dictionary:
	var d := rochers[k]
	casses[k] = 1
	_changer_bloc(bloc_de(Globe.case_de(d)), 0)
	_revoir_zones(d)
	if histoire.fini:                    # tout est déjà vert autour : l'herbe reprend sa place tout de suite
		_combler(bloc_de(Globe.case_de(d)))
	match k % 3:
		0:
			puits.append(d)
			for i in Globe.autour(d, 5.0):
				_mouiller(i, 1.0)
			return {"quoi": "source"}
		1:
			var gain := 80.0 + production() * 90.0
			seve += gain
			total_seve += gain
			return {"quoi": "seve", "gain": gain}
	var e := clampi(int(Globe.distance(d, BASE) / 90.0) + 1, 1, 4)
	plantes.append({"e": e, "d": d, "age": 0.0, "cadeau": true})
	plantes_changees = true
	return {"quoi": "graine", "nom": PLANTES[e].nom}

## Les seize cases d'un bloc.
static func _cases_du_bloc(b: int) -> Array[int]:
	var res: Array[int] = []
	for j in 16:
		@warning_ignore("integer_division")
		res.append(((b >> 6) << 10) | ((j / 4) << 8) | ((b & 63) << 2) | (j % 4))
	return res

func _combler(b: int) -> void:
	for i in _cases_du_bloc(b):
		_somme_vie += 1.0 - vie[i]
		_somme_prod += 1.0 - maxf(0.0, vie[i] * 2.0 - 1.0)
		vie[i] = 1.0
		eau[i] = 0.0
		octets[i * 2] = 255
		octets[i * 2 + 1] = 0
		@warning_ignore("integer_division")
		change[i / (Globe.N * Globe.N)] = true
	if rochers_restants() == 0:
		_somme_vie = Globe.CASES             # plus une seule case de cendre
		_somme_prod = Globe.CASES

func rochers_restants() -> int: return casses.count(0)

## Après l'Arbre-Monde, les derniers rochers sont le seul endroit sans herbe : les colons s'y mettent aussi.
func _finir_les_rochers() -> void:
	var reste := rochers_restants()
	if not histoire.fini or villages.is_empty() or reste == 0:
		return
	_pause_rochers += 1
	if _pause_rochers % 45 != 0:
		return
	var k := casses.rfind(0)             # Pousse prend les plus proches, eux les plus lointains
	casser(k)
	rochers_changes = true
	if reste == 1:
		nouvelles.append("Le dernier rocher a cédé. Il ne reste plus un seul grain de cendre : la planète est verte à 100 % !")
	elif reste % 10 == 1:
		nouvelles.append("Les villages cassent les derniers gros rochers, là où l'herbe manque encore : plus que %d." % (reste - 1))

## Près de l'eau, l'herbe gagne un peu de terrain toute seule : une case de temps en temps.
func _etendre(vite := false) -> void:
	_pas_nature += 1
	if _pas_nature % 3 != 0 and not vite:
		return
	var n := _pas_nature / 3.0
	var source: Vector3 = BASE if puits.is_empty() else puits[int(n) % puits.size()]
	var t := Globe.tangente(source)
	var p := Globe.avancer(source, t.rotated(source, n * 2.4), 16.0 * sqrt(fposmod(n * 0.618, 1.0)) + 1.0)
	var i := Globe.case_de(p)
	if vie[i] + eau[i] > 0.1 or terrain[bloc_de(i)] != 0:
		return
	for j in 4:
		if vie[Globe.case_de(Globe.avancer(p, t.rotated(source, j * PI / 2.0), 2.0))] > 0.9:
			_mouiller(i, 1.0)
			return

# --- Colons ---

func _accueillir() -> void:
	if not arche.colons_possibles():      # la vie d'abord, les humains ensuite
		return
	if colonies.is_empty():               # les premiers viennent d'eux-mêmes ; ensuite, c'est le joueur qui décide
		if planete_vivante() >= SEUIL_COLONS:
			fonder_village()
			_places_dites = villages_possibles()
	elif villages_possibles() > _places_dites:
		_places_dites = villages_possibles()
		if _places_dites > colonies.size():
			nouvelles.append("Le Semeur : « Il y a de l'air pour un village de plus. À la table des villages, dis-moi quand le fonder. »")

## Combien de villages la planète peut porter : un de plus tous les 5 %.
func villages_possibles() -> int:
	if not arche.colons_possibles() or planete_vivante() < SEUIL_COLONS:
		return 0
	return mini(MAX_COLONIES, 1 + int((planete_vivante() - SEUIL_COLONS) / 0.05 + 0.0001))

func fonder_village() -> bool:
	if colonies.size() >= villages_possibles():
		return false
	var d := _lieu_colonie()
	if d == Vector3.ZERO:
		return false
	colonies.append(d)
	_fonder()
	nourriture += PROVISIONS
	eau_a_boire += PROVISIONS
	return true

## Pourquoi on ne peut pas réveiller n colons dans ce village ; "" si tout va bien.
func refus_reveil(v: Village, n: int) -> String:
	if not v.installe:
		return "ils attendent d'abord du travail"
	if v.habitants + n > v.places() + Village.TENTES:
		return "plus une place, même sous la toile"
	return "le Semeur prépare les capsules" if capsules < n else ""

func reveiller(k: int, n: int) -> bool:
	if k < 0 or k >= villages.size() or n < 1 or refus_reveil(villages[k], n) != "":
		return false
	capsules -= n
	villages[k].accueillir(n)
	return true

## Les habitants qui mangent sur les réserves : ceux qui ont commencé à travailler.
func bouches() -> int:
	return villages.reduce(func(n, v): return n + (v.habitants if v.installe else 0), 0)

func recherche() -> float:
	return villages.reduce(func(n, v): return n + v.rapport(4), 0.0)

func bonheur_moyen() -> float:
	var n := bouches()
	return villages.reduce(func(s, v): return s + (v.bonheur * v.habitants if v.installe else 0.0), 0.0) / n if n > 0 else 65.0

## Ce que gagnent, ou perdent, les réserves en une minute : nourriture, eau, bois, pierre.
func bilan() -> Array[float]:
	var r: Array[float] = [0.0, 0.0, 0.0, 0.0]
	for v in villages:
		r[0] += v.rapport(0)
		r[1] += v.rapport(3)
		r[2] += v.rapport(1)
		r[3] += v.rapport(1) * 0.20 / 0.30
	r[0] -= bouches() * ration() * repas
	r[1] -= bouches() * ration() * soif
	return r

## Tout le monde mange et boit. Quand la réserve baisse, on se rationne peu à peu : jamais de famine d'un coup.
func _nourrir(dt: float) -> void:
	capsules = maxf(capsules, minf(MAX_CAPSULES, capsules + dt / TEMPS_CAPSULE))
	if villages.is_empty():
		return
	_regarde += 1
	villages[_regarde % villages.size()].regarder()
	var besoin := bouches() * ration()
	if besoin <= 0.0:
		return
	repas = clampf(nourriture / (besoin * RESERVE_CALME), 0.0, 1.0)
	soif = clampf(eau_a_boire / (besoin * RESERVE_CALME), 0.0, 1.0)
	if absent:                            # hors du jeu, personne n'entame la dernière réserve
		nourriture = maxf(minf(nourriture, besoin * RESERVE_CALME), nourriture - besoin * dt / 60.0)
		eau_a_boire = maxf(minf(eau_a_boire, besoin * RESERVE_CALME), eau_a_boire - besoin * dt / 60.0)
		return
	nourriture = maxf(0.0, nourriture - besoin * repas * dt / 60.0)
	eau_a_boire = maxf(0.0, eau_a_boire - besoin * soif * dt / 60.0)
	for k in 2:
		var part: float = [repas, soif][k]
		if part < 0.6 and not _alertes[k]:
			_alertes[k] = true
			nouvelles.append(["Les villages commencent à manquer de nourriture : il faudrait plus d'agriculteurs.", "Les villages commencent à manquer d'eau : il faudrait plus de puisatiers."][k])
		elif part > 0.95:
			_alertes[k] = false

## Donne un village à chaque colonie qui n'en a pas encore.
func _fonder() -> void:
	while villages.size() < colonies.size():
		var v := Village.new()
		v.eco = self
		v.numero = villages.size()
		v.centre = colonies[v.numero]
		villages.append(v)
		nettoyer(v.centre, 3.2)
	villages_changes = true

func ecoles() -> int:
	return villages.reduce(func(n, v): return n + (1 if v.a_batiment(2) else 0), 0)

func paver(d: Vector3) -> void:
	nettoyer(d, 1.3)
	for i in Globe.autour(d, 1.3):
		chemins[i] = true

func population() -> int:
	return villages.reduce(func(n, v): return n + v.habitants, 0)

## L'herbe est rasée à l'écran (champs, maisons), sans rien changer à la vie de la case.
func nettoyer(d: Vector3, rayon: float) -> void:
	for i in Globe.autour(d, rayon):
		rase[i] = true
		octets[i * 2] = mini(octets[i * 2], 100)
		@warning_ignore("integer_division")
		change[i / (Globe.N * Globe.N)] = true

func sec(d: Vector3) -> bool:
	var i := Globe.case_de(d)
	return vie[i] + eau[i] < 0.4 and terrain[bloc_de(i)] < GLACE

func terrain_libre(d: Vector3, large: float) -> bool:
	if lac_de(d, large + 1.5) >= 0:
		return false                     # ni sur un lac, ni sur la glace qui en cache un
	if Globe.montagne(d) > 0.0 and Globe.pente(d) > PENTE_MAX:
		return false                     # rien ne se bâtit à flanc de montagne
	if Globe.distance(d, BASE) < 12.0 + large or au_centre(d, large):
		return false
	for liste in [puits, arroseurs, balises]:
		for p in liste:
			if Globe.distance(d, p) < large + 1.5:
				return false
	if histoire.occupe(d, large):
		return false
	for k in rochers.size():
		if casses[k] == 0 and Globe.distance(d, rochers[k]) < large + 4.0:
			return false
	for v in villages:
		if v.centre != d and Globe.distance(d, v.centre) < large + 3.5:
			return false
	return not plantes.any(func(p): return p.e == 4 and Globe.distance(d, p.d) < large + 1.5)

func sur_chemin(d: Vector3, large: float) -> bool:
	return not chemins.is_empty() and Globe.autour(d, large).keys().any(func(i): return chemins.has(i))

## Les villages, les vestiges et le jardin d'une partie d'avant les montagnes gardent leur sol plat.
func garder_plat() -> bool:
	var lieux: Array = colonies.duplicate()
	lieux.append_array(histoire.vestiges)
	lieux.append(histoire.jardin)
	return Globe.aplanir(lieux)

func couper(d: Vector3, large: float) -> void:
	for p in _voisines(d, large):
		bois += 1.0 + 2.0 * p.e
		plantes.erase(p)
		plantes_changees = true

## Un pré bien vert et dégagé, le plus près possible de la capsule.
func _lieu_colonie() -> Vector3:
	var r := 24.0
	while r < 450.0:
		for j in 12:
			var d := Globe.avancer(BASE, Vector3.RIGHT.rotated(BASE, j * TAU / 12.0 + r), r)
			if _pre_libre(d):
				return d
		r += 7.0
	return Vector3.ZERO

func _pre_libre(d: Vector3) -> bool:
	var t := Globe.tangente(d)
	if vie[Globe.case_de(d)] < 0.95:
		return false
	for j in 6:
		if vie[Globe.case_de(Globe.avancer(d, t.rotated(d, j * TAU / 6.0), 8.0))] < 0.9:
			return false
	for j in 9:                          # un village se pose au pied des montagnes, pas dessus
		if Globe.montagne(d if j == 8 else Globe.avancer(d, t.rotated(d, j * TAU / 8.0), 20.0)) > 0.5:
			return false
	if lac_de(d, LAC_VILLAGE + 6.0) >= 0:      # les pieds au sec, mais l'eau tout près
		return false
	if au_centre(d, 10.0):
		return false
	if histoire.occupe(d, 24.0):
		return false
	for c in colonies:
		if Globe.distance(d, c) < 55.0:
			return false
	for liste in [puits, arroseurs, balises]:
		for p in liste:
			if Globe.distance(d, p) < 7.0:
				return false
	for p in plantes:
		if d.dot(p.d) > 0.999 and Globe.distance(d, p.d) < 7.0:
			return false
	for k in rochers.size():
		if casses[k] == 0 and Globe.distance(d, rochers[k]) < 12.0:
			return false
	return true

## Ce que le QG doit avoir avant que l'établi sache construire ces machines : elles arrivent chacune à leur tour.
const BESOIN := {"drone": 2, "drone_jet": 2, "drone_zone": 2, "forestier": 3}

## Le module qui manque encore pour construire `id`, "" sinon. Qui possède déjà la machine garde le droit d'en refaire.
func verrou(id: String) -> String:
	if not BESOIN.has(id) or modules >= BESOIN[id]:
		return ""
	var machine := "forestier" if id == "forestier" else "drone"
	return "" if niveaux[machine] + rendus[machine] > 0 else MODULES[BESOIN[id] - 1].nom

func peut_acheter(id: String) -> bool:
	return verrou(id) == "" and niveaux[id] < AMELIORATIONS[id].max and seve >= cout(id)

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
		"balise":
			balises.append(ici)
			_degeler(ici)
		"forestier": _nouveau_forestier()
		"drone": _nouveau_drone()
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
	if Globe.fond(d) > 0.1:
		return d
	var loin := Globe.distance(d, res)
	for k in _eaux:                      # un lac ouvert vaut mille puits
		var l: Dictionary = Globe.bassins.lacs[k]
		if Globe.distance(d, l.centre) - l.etendue < loin:
			for p in _eaux[k]:
				if d.dot(p) > d.dot(res):
					res = p
			loin = Globe.distance(d, res)
	if loin < 10.0 and Globe.rive(d) > -PLAGE_BOIRE and Globe.lac_pres(res) == Globe.lac_pres(d) and Globe.fond(res) > 0.1:
		return d                             # au bord : on y boit depuis la rive
	return res

## De l'eau à portée de ce village ?
func lac_vers(d: Vector3, portee: float) -> bool:
	return _eaux.keys().any(func(k): return Globe.distance(d, Globe.bassins.lacs[k].centre) - Globe.bassins.lacs[k].etendue < portee and Array(_eaux[k]).any(func(p): return Globe.distance(d, p) < portee))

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
	_eau_due += t
	if _eau_due < r * 0.006 and reserve > 0.0:       # très grande zone : on verse quelques fois par seconde
		return true
	t = _eau_due
	_eau_due = 0.0
	verser(d, r, debit() * t, _sait("perce"), _sait("fond"))
	if quand_verse.is_valid():
		quand_verse.call(d, r, debit() * t, _sait("perce"), _sait("fond"))
	return true

func verser(d: Vector3, r: float, force: float, perce: bool, fond: bool) -> void:
	var cases := Globe.autour(d, r)
	var croute: float = BOIT_EPAISSE * (1.0 + 0.07 * niveaux.debit) * force / debit()     # la cendre épaisse boit lentement, même sous un jet énorme
	for i in cases:
		var q: float = force * (1.0 - 0.4 * cases[i] / r)
		if perce:
			var b := bloc_de(i)
			if terrain[b] == EPAISSE:
				q /= 0.34
			elif fond and terrain[b] == GLACE:
				_changer_bloc(b, 0)
		elif terrain[bloc_de(i)] == EPAISSE:
			q = minf(q, croute / 0.34)
		_mouiller(i, q)

func _mouiller(i: int, q: float) -> bool:
	var sol := terrain[((i >> 10) << 6) | ((i >> 2) & 63)]
	if sol != 0:
		if sol != EPAISSE:
			return true                      # la glace et les rochers ne boivent pas
		q *= 0.34
	var manque := 1.0 - vie[i] - eau[i]
	if manque > 0.0:
		eau[i] += minf(q, manque)
		octets[i * 2 + 1] = int(eau[i] * 255.0)
		@warning_ignore("integer_division")
		change[i / (Globe.N * Globe.N)] = true
		_actives[i % PARTS][i] = true
	return manque <= q

func avancer(dt: float) -> void:
	_reste += dt
	while _reste >= TIC:
		_reste -= TIC
		_tic(TIC)

func _tic(dt: float) -> void:
	_part = (_part + 1) % PARTS
	if _part == 0:
		for k in elans.keys():
			elans[k][1] -= dt * PARTS
			if elans[k][1] <= 0.0:
				elans.erase(k)
	for k in range(_part, _zones.size(), PARTS):
		_arroser_zone(k, dt * PARTS)
	for k in range(_part, drones.size(), PARTS):
		_piloter(k, dt * PARTS * elan_machines())
	for k in range(_part, forestiers.size(), PARTS):
		_conduire(k, dt * PARTS * elan_machines())
	_pousser(_part, dt * PARTS)
	if _part == 0 and suit:
		_grandir(dt * PARTS)
		histoire.temps_de_jeu += dt * PARTS
		for v in villages:
			for c in v.champs:
				c.age += dt * PARTS
		_surveiller_lacs(dt * PARTS)
		meteo.vivre(dt * PARTS, true)
	elif _part == 0:
		_surveiller_lacs(dt * PARTS)
		_grandir(dt * PARTS)
		_etendre()
		_accueillir()
		_finir_les_rochers()
		_demonter()
		arche.vivre(dt * PARTS)
		histoire.vivre(dt * PARTS)
		histoire.temps_de_jeu += dt * PARTS
		_nourrir(dt * PARTS)
		_montrer_profonde()
		societe.vivre(dt * PARTS)
		herbier.vivre(dt * PARTS)
		meteo.vivre(dt * PARTS)
		meteo.arroser(dt * PARTS)
		for v in villages:
			v.vivre(dt * PARTS)
	_recolter(dt)

func _arroser_zone(k: int, dt: float) -> void:
	if _zones[k].is_empty():
		return
	var fini := true
	for i in _zones[k]:
		if not _mouiller(i, 0.02 * dt):
			fini = false
	if fini:
		_zones[k] = []

func _pousser(part: int, dt: float) -> void:
	var finies := []
	var pas := dt / DUREE_POUSSE
	var groupe := _actives[part]
	for i in groupe:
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
		if o > 100 and rase.has(i):
			o = 100
		if octets[i * 2] != o:
			octets[i * 2] = o
			@warning_ignore("integer_division")
			change[i / (Globe.N * Globe.N)] = true
		octets[i * 2 + 1] = int(eau[i] * 255.0)
	for i in finies:
		groupe.erase(i)

# --- Drones ---

func _nouveau_drone() -> void:
	drones.append({"ici": BASE, "but": Vector3.ZERO, "travail": 0.0, "etat": "cherche", "charge": CHARGE_DRONE - drones.size() % 5, "soif": false})

## Le village qui démonterait un robot : le plus proche, à partir du hameau.
func demonteur(d: Vector3) -> Village:
	var res: Village = null
	for v in villages:
		if v.rang() >= 1 and (res == null or d.dot(v.centre) > d.dot(res.centre)):
			res = v
	return res

## Confie un robot aux colons : il va au village, ils le démontent. En premier, un robot qui n'a plus rien à faire.
func rendre(quoi: String) -> bool:
	var libres := (drones if quoi == "drone" else forestiers).filter(func(v): return not v.has("rend"))
	if libres.is_empty() or demonteur(BASE) == null:
		return false
	var choisi: Dictionary = libres[-1]
	for v in libres:
		if v.etat in ["attend", "fini"]:
			choisi = v
			break
	var village := demonteur(choisi.ici)
	choisi.rend = village.numero
	choisi.but = Globe.avancer(village.centre, Globe.tangente(village.centre).rotated(village.centre, rendus[quoi] * 1.3), 7.0)
	niveaux[quoi] -= 1
	rendus[quoi] += 1
	return true

func _demonter() -> void:
	for quoi in PIECES:
		var liste := drones if quoi == "drone" else forestiers
		for v in liste.filter(func(x): return x.etat == "rendu"):
			liste.erase(v)
			pieces += PIECES[quoi]
			nouvelles.append("%s a démonté un %s : + %d pièces." % [villages[v.rend].nom(), "drone" if quoi == "drone" else "robot forestier", PIECES[quoi]])

func _en_route() -> int:
	return drones.filter(func(v): return v.has("rend")).size() * PIECES.drone + forestiers.filter(func(v): return v.has("rend")).size() * PIECES.forestier

func _piloter(k: int, dt: float) -> void:
	var v := drones[k]
	if v.has("rend") and v.but == Vector3.ZERO or v.etat == "rendu":
		v.etat = "rendu"
		return
	if v.but == Vector3.ZERO and suit:
		return
	if v.but == Vector3.ZERO:
		v.but = _chercher(k, v.ici)
		if v.but == Vector3.ZERO:
			v.etat = "attend"                    # plus rien de sec à portée d'un point d'eau
			return
	var reste := Globe.distance(v.ici, v.but)
	if reste > 0.5:
		v.etat = "vole"
		v.ici = v.but if reste < 16.0 * dt else Globe.avancer(v.ici, v.but - v.ici * v.ici.dot(v.but), 16.0 * dt)
		return
	if v.has("rend"):
		v.etat = "rendu"
		return
	if v.get("soif", false):                 # au lac, au puits ou à la capsule : il refait le plein
		v.etat = "boit"
		v.travail += dt
		if v.travail >= TEMPS_BOIRE and not suit:
			v.travail = 0.0
			v.charge = CHARGE_DRONE
			v.soif = false
			v.but = Vector3.ZERO
		return
	v.etat = "arrose"
	v.travail += dt
	var q := dt / temps_drone()
	for i in Globe.autour(v.ici, rayon_drone()):
		_mouiller(i, q)
	if v.travail >= temps_drone() * (3.0 if terrain_en(v.ici) == EPAISSE else 1.0):
		v.travail = 0.0
		v.but = Vector3.ZERO
		v.charge = v.get("charge", CHARGE_DRONE) - 1
		if v.charge <= 0 and not suit:
			v.soif = true
			v.but = eau_proche(v.ici)

## La case sèche la plus proche, en regardant de plus en plus loin. Chaque drone part d'un angle différent.
func _chercher(k: int, d: Vector3) -> Vector3:
	if histoire.fini:                    # il n'y a plus de cendre nulle part
		return Vector3.ZERO
	_recherches += 1
	var t := Globe.tangente(d)
	var b := d.cross(t)
	var r := rayon_drone() * 1.5
	var angle := k * 2.4 + _recherches * 0.37
	while r < 420.0:
		for j in 12:
			var a := angle + j * TAU / 12.0
			var p := Globe.avancer(d, t * cos(a) + b * sin(a), r)
			var c := Globe.case_de(p)
			if vie[c] + eau[c] < 0.4 and terrain[bloc_de(c)] < GLACE and Globe.distance(p, eau_proche(p)) < PORTEE_DRONE:
				return p
		angle += 0.26
		r += maxf(5.0, r * 0.12)
	return Vector3.ZERO

func drones_en_attente() -> int:
	return drones.filter(func(v): return v.etat == "attend").size()

# --- Plantes ---

func nombre_plantes(e: int) -> int:
	return plantes.reduce(func(n, p): return n + int(p.e == e and not p.has("cadeau") and not p.has("x")), 0)

func cout_plante(e: int) -> float:
	return ceil(PLANTES[e].cout * pow(PLANTES[e].facteur, nombre_plantes(e)))

## Une espèce apparaît sur la tablette quand on approche de son prix.
func plante_connue(e: int) -> bool:
	return total_seve >= PLANTES[e].cout * 0.4

## "" si on peut planter là, sinon la raison.
func refus_plante(e: int, d: Vector3, voisines := plantes) -> String:
	if vie[Globe.case_de(d)] < 0.9:
		return "il faut de l'herbe haute"
	if Globe.distance(d, BASE) < 6.0:
		return "trop près de la capsule"
	if lac_de(d, -0.5) >= 0:
		return "rien ne prend racine ici : c'est un lac"
	if au_centre(d, 0.5):
		return "trop près d'un bâtiment"
	if histoire.occupe(d, 1.5):
		return "ce lieu appartient aux anciens jardiniers" if histoire.jardin == Vector3.ZERO or Globe.distance(d, histoire.jardin) > 20.0 else "c'est la place du grand jardin"
	for k in rochers.size():
		if casses[k] == 0 and d.dot(rochers[k]) > 0.999 and Globe.distance(d, rochers[k]) < 5.0:
			return "trop près d'un rocher"
	for c in colonies:
		if d.dot(c) > 0.999 and Globe.distance(d, c) < 8.0:
			return "les colons vivent ici"
	for v in villages:
		if d.dot(v.centre) > 0.993:
			for q in v.champs + v.cabanes + v.batiments + v.equipements.filter(func(m): return m.k > 0):
				if Globe.distance(d, v.lieu(q)) < 5.0:
					return "le village occupe la place"
	var limite := cos(0.5 * PLANTES[4].ecart * 2.0 / Globe.RAYON)
	for p in voisines:
		if d.dot(p.d) > limite and Globe.distance(d, p.d) < (PLANTES[e].ecart + PLANTES[p.e].ecart) * 0.5:
			return "trop près d'une autre plante"
	return SUR_CHEMIN if chemins.has(Globe.case_de(d)) else ""

func planter(e: int, d: Vector3) -> bool:
	if seve < cout_plante(e) or refus_plante(e, d) != "":
		return false
	seve -= cout_plante(e)
	plantes.append({"e": e, "d": d, "age": 0.0})
	plantes_changees = true
	return true

## Une espèce croisée de l'herbier : la forme et la pousse de son espèce de base, plus de sève.
func planter_croisee(k: int, d: Vector3) -> bool:
	if not herbier.trouvees.has(k):
		return false
	var e: int = Herbier.CROISEMENTS[k].base
	var prix := herbier.cout(k)
	if seve < prix or refus_plante(e, d) != "":
		return false
	seve -= prix
	plantes.append({"e": e, "x": k, "d": d, "age": 0.0})
	plantes_changees = true
	return true

# --- Forêts ---

func rayon_foret(e: int) -> float: return PLANTES[e].ecart * 1.75 + 1.0

func _voisines(d: Vector3, rayon: float) -> Array[Dictionary]:
	var limite := cos(rayon / Globe.RAYON)
	return plantes.filter(func(p): return d.dot(p.d) > limite)

## Les places libres pour une forêt centrée en d : jusqu'à FORET directions.
func places_foret(e: int, d: Vector3) -> Array[Vector3]:
	var res: Array[Vector3] = []
	var pres := _voisines(d, rayon_foret(e) + 12.0)
	var t := Globe.tangente(d)
	for k in 26:
		var p := Globe.avancer(d, t.rotated(d, k * 2.39996), rayon_foret(e) * sqrt(k / 25.0))
		if refus_plante(e, p, pres) == "":
			res.append(p)
			pres.append({"e": e, "d": p})
			if res.size() == FORET:
				break
	return res

func cout_foret(e: int, nombre: int) -> float:
	return ceil(cout_plante(e) * nombre * 0.8)

func planter_foret(e: int, d: Vector3) -> int:
	var places := places_foret(e, d)
	if places.size() < 3 or seve < cout_foret(e, places.size()):
		return 0
	seve -= cout_foret(e, places.size())
	for k in places.size():
		var p := {"e": e, "d": places[k], "age": -k * 0.6}      # elles sortent de terre l'une après l'autre
		if k >= FORET_COMPTE:
			p.cadeau = true
		plantes.append(p)
	plantes_changees = true
	return places.size()

func _nouveau_forestier(poses := 0) -> void:
	forestiers.append({"ici": BASE, "but": Vector3.ZERO, "travail": 0.0, "poses": poses, "clairiere": Vector3.ZERO, "e": 0, "etat": "cherche"})

## Le robot choisit une clairière, y plante une quinzaine d'arbres serrés, puis va en faire une autre.
func _conduire(k: int, dt: float) -> void:
	var v := forestiers[k]
	if v.etat == "rendu":
		return
	if v.poses >= PAR_FORESTIER and not v.has("rend"):
		v.etat = "fini"
		return
	if v.but == Vector3.ZERO and suit:
		return
	if v.but == Vector3.ZERO:
		_choisir_plant(v, k)
		if v.but == Vector3.ZERO:
			v.etat = "cherche"
			return
	var reste := Globe.distance(v.ici, v.but)
	if reste > 0.3:
		v.etat = "roule"
		v.ici = v.but if reste < 5.0 * dt else Globe.avancer(v.ici, v.but - v.ici * v.ici.dot(v.but), 5.0 * dt)
		return
	if v.has("rend"):
		v.etat = "rendu"
		return
	v.etat = "plante"
	v.travail += dt
	if v.travail >= TEMPS_FORESTIER and not suit:
		_poser_plant(v)

func _poser_plant(v: Dictionary) -> void:
	if refus_plante(v.e, v.but, _voisines(v.but, 14.0)) == "":
		plantes.append({"e": v.e, "d": v.but, "age": 0.0, "cadeau": true})
		plantes_changees = true
		v.poses += 1
		if v.poses % 15 == 0:
			v.clairiere = Vector3.ZERO
	v.travail = 0.0
	v.but = Vector3.ZERO

func _choisir_plant(v: Dictionary, k: int) -> void:
	_recherches += 1
	var x := _recherches * 0.618 + k * 0.37
	if v.clairiere == Vector3.ZERO:
		var vert := RAYON_VERT_MIN + sqrt(cases_vertes() * 2.9 / PI)      # à peu près le rayon de la zone verte
		var c := Globe.avancer(BASE, Vector3.RIGHT.rotated(BASE, x * 7.0), vert * sqrt(fposmod(x, 1.0)))
		if vie[Globe.case_de(c)] > 0.95:
			v.clairiere = c
		return
	var connues := range(PLANTES.size()).filter(func(e): return total_seve >= PLANTES[e].cout * 4.0)
	v.e = connues[_recherches % connues.size()] if not connues.is_empty() else 0
	var t := Globe.tangente(v.clairiere)
	for n in 6:
		var d := Globe.avancer(v.clairiere, t.rotated(v.clairiere, (x + n) * 2.4), 17.0 * sqrt(fposmod(x * 1.7 + n * 0.618, 1.0)))
		if refus_plante(v.e, d, _voisines(d, 14.0)) == "":
			v.but = d
			return
	v.rates = v.get("rates", 0) + 1
	if v.rates > 8:                       # clairière pleine : on va voir ailleurs
		v.rates = 0
		v.clairiere = Vector3.ZERO

func taille_plante(p: Dictionary) -> float:
	return clampf(p.age / PLANTES[p.e].duree, 0.0, 1.0)

func _grandir(dt: float) -> void:
	var total := 0.0
	for p in plantes:
		if p.age < PLANTES[p.e].duree:
			p.age += dt
			plantes_changees = true
		total += Herbier.seve_de(p) * taille_plante(p)
	_prod_plantes = total

func _recolter(dt: float) -> void:
	var p := production() * dt
	seve += p
	total_seve += p

## Tout avancer d'un coup (temps passé hors du jeu).
func _grand_pas(dt: float) -> void:
	for k in _zones.size():
		_arroser_zone(k, dt)
	for k in PARTS:
		_pousser(k, dt)
	_recolter(dt)

## L'Arbre-Monde a poussé : toute la planète s'éveille d'un coup, sauf sous les rochers.
func eveiller() -> void:
	for k in lacs.size():
		if lacs[k] < 2:
			for b in Globe.bassins.blocs[k]:
				if Globe.gele[b] == 1 and terrain[b] != SOUS_ROCHER:
					terrain[b] = 0
					_noyer(b, true)
			_mettre_au_sec(k)
	_fontes.clear()
	vie.fill(1.0)
	eau.fill(0.0)
	octets = PackedByteArray([255, 0])
	while octets.size() < Globe.CASES * 2:
		octets.append_array(octets)
	octets.resize(Globe.CASES * 2)
	for i in rase:
		octets[i * 2] = 100
	var sans := 0
	for b in terrain.size():
		if terrain[b] == SOUS_ROCHER:        # le numéro des seize cases du bloc
			for i in _cases_du_bloc(b):
				vie[i] = 0.0
				octets[i * 2] = 0
				sans += 1
		else:
			terrain[b] = 0
	_somme_vie = Globe.CASES - sans
	_somme_prod = _somme_vie
	for g in _actives:
		g.clear()
	for k in _zones.size():
		_zones[k] = []
	change.fill(true)
	terrain_change.fill(true)

func _calme() -> bool:
	return _actives.all(func(g): return g.is_empty()) and _zones.all(func(z): return z.is_empty())

func sauver(ici: Vector3) -> Dictionary:
	return {"version": 2, "centre": true, "vie": vie.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD),
		"eau": eau.to_byte_array().compress(FileAccess.COMPRESSION_ZSTD),
		"seve": seve, "total": total_seve, "reserve": reserve, "niveaux": niveaux.duplicate(),
		"releve": releve, "puits": puits.duplicate(), "plantes": plantes.duplicate(true), "arroseurs": arroseurs.duplicate(), "ici": ici,
		"casses": casses, "balises": balises.duplicate(), "colonies": colonies.duplicate(), "decouvertes": decouvertes.duplicate(),
		"villages": villages.map(func(v): return v.sauver()), "nourriture": nourriture, "eau_a_boire": eau_a_boire, "capsules": capsules, "reserver": reserver, "bois": bois, "pierre": pierre,
		"arche": arche.sauver(), "histoire": histoire.sauver(), "societe": societe.sauver(), "herbier": herbier.sauver(), "meteo": meteo.sauver(), "profonde": _sauver_profonde(),
		"modules": modules, "garage": garage, "salle": salle, "jeux": jeux.duplicate(), "records": records.duplicate(true), "elans": elans.duplicate(true), "achetes": achetes, "vehicule": vehicule, "gare": gare, "lieu_gare": lieu_gare, "cap_gare": cap_gare,
		"forestiers": forestiers.filter(func(v): return not v.has("rend")).map(func(v): return v.poses),
		"pieces": pieces + _en_route(), "rendus": rendus.duplicate(),
		"heure": Time.get_unix_time_from_system()}

## Un octet par bloc ; null tant qu'elle ne s'est pas montrée.
func _sauver_profonde():
	if not profonde:
		return null
	var o := PackedByteArray()
	o.resize(BLOCS)
	for k in BLOCS:
		o[k] = 1 if terrain[k] == PROFONDE else 0
	return o.compress(FileAccess.COMPRESSION_ZSTD)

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
	for g in _actives:
		g.clear()
	for i in Globe.CASES:
		if vie[i] > 0.0 or eau[i] > 0.0:
			_somme_vie += vie[i]
			_somme_prod += maxf(0.0, vie[i] * 2.0 - 1.0)
			octets[i * 2] = int(vie[i] * 255.0)
			octets[i * 2 + 1] = int(eau[i] * 255.0)
			if eau[i] > 0.0:
				_actives[i % PARTS][i] = true
	seve = d.seve
	total_seve = d.total
	reserve = d.reserve
	releve = d.get("releve", 0.0)
	for k in niveaux:
		niveaux[k] = int(d.niveaux.get(k, 0))
	puits.assign(d.puits)
	arroseurs.assign(d.arroseurs)
	plantes.assign(d.get("plantes", []))
	plantes_changees = true
	modules = d.get("modules", 0)
	pieces = d.get("pieces", 0)
	rendus = d.get("rendus", {"drone": 0, "forestier": 0})
	garage = d.get("garage", false)
	salle = d.get("salle", false)
	jeux = d.get("jeux", [])
	records = d.get("records", {})
	elans = d.get("elans", {})
	achetes = mini(d.get("achetes", 0), VEHICULES.size())
	vehicule = mini(d.get("vehicule", -1), achetes - 1)
	gare = mini(d.get("gare", -1), achetes - 1) if vehicule < 0 else -1
	lieu_gare = d.get("lieu_gare", Vector3.ZERO)
	cap_gare = d.get("cap_gare", Vector3.ZERO)
	if lieu_gare == Vector3.ZERO:
		gare = -1
	if d.has("arche"):
		arche.charger(d.arche)
	balises.assign(d.get("balises", []))
	if not d.has("centre"):
		_faire_le_centre()
	colonies.assign(d.get("colonies", []))
	decouvertes = d.get("decouvertes", {})
	casses = d.get("casses", casses)
	for k in rochers.size():             # partie commencée avant les rochers : ceux déjà recouverts disparaissent
		if vie[Globe.case_de(rochers[k])] > 0.0 or casses[k] == 1:
			casses[k] = 1
			terrain[bloc_de(Globe.case_de(rochers[k]))] = 0
	for b in balises:
		for i in Globe.autour(b, PORTEE_BALISE):
			if terrain[bloc_de(i)] == GLACE:
				terrain[bloc_de(i)] = 0
	for i in Globe.CASES:
		if vie[i] > 0.0 and terrain[bloc_de(i)] == GLACE:
			terrain[bloc_de(i)] = 0
	var p = d.get("profonde")
	profonde = p != null
	if profonde:
		profonde_depuis += 1
		var o: PackedByteArray = p.decompress(BLOCS, FileAccess.COMPRESSION_ZSTD)
		for k in o.size():
			if o[k] == 1 and terrain[k] < GLACE:
				terrain[k] = PROFONDE
	societe.charger(d.get("societe", {}))
	herbier.charger(d.get("herbier", {}))
	meteo.charger(d.get("meteo", {}))
	terrain_change.fill(true)
	nourriture = d.get("nourriture", 0.0)
	eau_a_boire = d.get("eau_a_boire", -1.0)
	capsules = d.get("capsules", 4.0)
	reserver = d.get("reserver", false)
	bois = d.get("bois", 0.0)
	pierre = d.get("pierre", 0.0)
	villages.clear()
	chemins.clear()
	_fonder()
	var fiches: Array = d.get("villages", [])
	for k in mini(fiches.size(), villages.size()):
		villages[k].charger(fiches[k])
		if not d.has("eau_a_boire"):
			villages[k].regarder()
		degager_village(villages[k])
	if eau_a_boire < 0.0:                 # une partie d'avant la version 1.9 : dix minutes de réserves pour commencer
		eau_a_boire = population() * Village.RATION * 10.0
		nourriture = maxf(nourriture, eau_a_boire)
	_places_dites = villages_possibles()
	_degager_le_centre()
	histoire.charger(d.get("histoire", {}))
	garder_plat()
	_retrouver_les_lacs()
	if histoire.fini:
		eveiller()
	drones.clear()
	for k in niveaux.drone:
		_nouveau_drone()
		drones[k].ici = Globe.avancer(BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 6.0 + k)
	forestiers.clear()
	var poses: Array = d.get("forestiers", [])
	for k in niveaux.forestier:
		_nouveau_forestier(poses[k] if k < poses.size() else 0)
	refaire_zones()
	change.fill(true)
	if suit:
		return 0.0
	return rattraper(Time.get_unix_time_from_system() - float(d.heure))

## Fait passer d'un coup un long moment (jeu fermé ou onglet caché) ; renvoie la sève gagnée.
func rattraper(secondes: float) -> float:
	var absence := clampf(secondes, 0.0, 43200.0)
	var avant := seve
	# Les drones avancent zone par zone, avec un plafond : leurs batteries ne durent pas toute la nuit.
	if not drones.is_empty() and absence > 20.0:
		@warning_ignore("integer_division")
		var tours := mini(int(absence / (temps_drone() + 2.0)), 1600 / drones.size())
		for n in tours:
			for k in drones.size():
				var but := _chercher(k, drones[k].ici)
				if but != Vector3.ZERO:
					drones[k].ici = but
					for i in Globe.autour(but, rayon_drone()):
						_mouiller(i, 1.0)
	if absence > 20.0:
		for v in drones + forestiers:
			if v.has("rend"):
				v.etat = "rendu"
		_demonter()
		for n in int(absence / 0.8):
			if not histoire.fini or rochers_restants() == 0:
				break
			_finir_les_rochers()
		var tours := mini(int(absence / 15.0), 160)
		absent = true
		for n in tours:
			_nourrir(15.0)
			societe.vivre(15.0)
			for v in villages:
				v.vivre(15.0)
			arche.vivre(15.0)
		absent = false
		arche.vivre(maxf(0.0, absence - tours * 15.0))
		histoire.vivre(absence)
	# Les forestiers aussi continuent leur travail.
	if absence > 60.0:
		for k in forestiers.size():
			var v := forestiers[k]
			for n in mini(int(absence / (TEMPS_FORESTIER + 6.0)), PAR_FORESTIER * 2):
				if v.poses >= PAR_FORESTIER:
					break
				if v.but == Vector3.ZERO:
					_choisir_plant(v, k)
				if v.but != Vector3.ZERO:
					v.ici = v.but
					_poser_plant(v)
	# La végétation pousse par grands pas, puis tout est stable : calcul direct.
	var t := 0.0
	while t < absence and t < 1200.0 and not (_calme() and t > 500.0):
		var pas := minf(maxf(1.0, minf(absence, 1200.0) / 12.0), absence - t)
		_grand_pas(pas)
		_grandir(pas)
		t += pas
	_accueillir()
	nouvelles.clear()
	var gain := production() * (absence - t)
	seve += gain
	total_seve += gain
	return seve - avant

# --- À plusieurs ----------------------------------------------------------------------------------------------------------------

## Toutes les actions des joueurs, seul ou à plusieurs. À plusieurs, elles ont lieu chez l'hôte.
func faire(action: String, a: Array):
	match action:
		"acheter": return a[0] in AMELIORATIONS and acheter(a[0], a[1])
		"planter": return planter(clampi(a[0], 0, PLANTES.size() - 1), a[1])
		"foret": return planter_foret(clampi(a[0], 0, PLANTES.size() - 1), a[1])
		"croisee": return planter_croisee(clampi(int(a[0]), 0, Herbier.CROISEMENTS.size() - 1), a[1])
		"rendre": return a[0] in PIECES and rendre(a[0])
		"equiper": return a[0] < villages.size() and villages[a[0]].equiper(a[1])
		"metier":
			if a[0] < villages.size():
				villages[a[0]].metier = clampi(a[1], 0, Village.METIERS.size() - 1)
			return true
		"affecter": return a[0] < villages.size() and villages[a[0]].affecter(a[1], a[2])
		"equilibrer":
			if a[0] < villages.size():
				villages[a[0]].equilibrer()
			return a[0] < villages.size()
		"reveiller": return reveiller(a[0], a[1])
		"fonder": return fonder_village()
		"reserver":
			reserver = bool(a[0])
			return true
		"etudier": return societe.decouvrir(str(a[0]))
		"repondre": return societe.repondre(int(a[0]))
		"garage": return construire_garage()
		"salle":
			if salle or seve < PRIX_SALLE:
				return false
			seve -= PRIX_SALLE
			salle = true
			return true
		"jeu":
			if not Salle.JEUX.has(a[0]) or jeux.has(a[0]) or pieces < Salle.JEUX[a[0]][1]:
				return false
			pieces -= Salle.JEUX[a[0]][1]
			jeux.append(a[0])
			return true
		"score": return _noter_score(a[0], a[1], clampf(a[2], 0.0, 1.0), str(a[3]).left(14), a[4])
		"vehicule": return acheter_vehicule(false)
		"module": return ameliorer_qg()
		"arche": return arche.construire()
		"espece": return arche.agir(a[0])
		"casser": return casser(a[0]) if casses[a[0]] == 0 else {}
		"ramasser": return arche.ramasser(a[0])
		"decouvrir":
			var s := arche.decouvrir(a[0])
			if s.is_empty():
				return {}
			var gain := 200.0 + production() * 60.0
			gagner(gain)
			return {"e": s.e, "gain": gain}
		"batir": return histoire.batir()
		"ecouter": return histoire.ecouter(a[0])
	return false

func est_record(id: String, x: float, petit: bool) -> bool:
	var r: Array = records.get(id, [])
	return r.is_empty() or (x < r[0][1] if petit else x > r[0][1])

func _noter_score(id: String, x: float, valeur: float, nom: String, petit: bool) -> bool:
	if not Salle.JEUX.has(id):
		return false
	if valeur > 0.0:
		var r: Array = records.get(id, [])
		r.append([nom, x])
		r.sort_custom(func(p, q): return p[1] < q[1] if petit else p[1] > q[1])
		records[id] = r.slice(0, 5)
	if valeur < 0.12:
		return true
	if id == "borne":
		gagner((60.0 + production() * 150.0) * valeur)
		return true
	var f: Array = {"tir": ["seve", 0.6], "hockey": ["jet", 0.6], "course": ["pas", 0.3]}[id]
	var avant: Array = elans.get(f[0], [0.0, 0.0])
	elans[f[0]] = [maxf(avant[0], f[1] * valeur), maxf(avant[1], 180.0 + 240.0 * valeur)]
	return true

func gagner(x: float) -> void:
	seve += x
	total_seve += x

func rayon_pour(k: int) -> float: return (2.2 + 0.7 * niveaux.rayon) * (1.0 if k < 0 else float(VEHICULES[k].zone))
func devant_pour(k: int) -> float: return rayon_pour(k) + (0.9 if k < 0 else VEHICULES[k].bec.x * 0.6)

func refaire_zones() -> void:
	_zones.clear()
	for a in arroseurs:
		_zones.append(_zone(a))

## Rase l'herbe là où le village a bâti.
func degager_village(v: Village) -> void:
	for q in v.champs:
		nettoyer(v.lieu(q), 4.2)
	for q in v.cabanes:
		nettoyer(v.lieu(q), 3.4)
	for q in v.batiments:
		nettoyer(v.lieu(q), 4.0)
	for q in v.equipements:
		if q.k > 0:
			nettoyer(v.lieu(q), 3.4)
	for k in range(v.pave, v.chemin.size()):
		paver(v.chemin[k])
	v.pave = v.chemin.size()

## Un morceau du sol tel qu'il est chez l'hôte : deux octets par case (vie, eau). On ne corrige que les vrais écarts.
func corriger(debut: int, o: PackedByteArray) -> void:
	@warning_ignore("integer_division")
	var n := mini(o.size() / 2, Globe.CASES - debut)
	@warning_ignore("integer_division")
	var face := debut / (Globe.N * Globe.N)
	for j in n:
		var i := debut + j
		var a := o[j * 2]
		var b := o[j * 2 + 1]
		if absi(a - octets[i * 2]) < 9 and absi(b - octets[i * 2 + 1]) < 26:
			continue
		if a == 100 and vie[i] > 0.38:       # rasée à l'écran : on ne sait pas ce qu'il y a dessous
			continue
		var avant := vie[i]
		var apres := a / 255.0
		vie[i] = apres
		eau[i] = b / 255.0
		_somme_vie += apres - avant
		_somme_prod += maxf(0.0, apres * 2.0 - 1.0) - maxf(0.0, avant * 2.0 - 1.0)
		octets[i * 2] = mini(a, 100) if rase.has(i) else a
		octets[i * 2 + 1] = b
		change[face] = true
		if b > 0:
			_actives[i % PARTS][i] = true
		else:
			_actives[i % PARTS].erase(i)

func suivre_terrain(face: int, t: PackedByteArray) -> void:
	for j in mini(t.size(), 4096):
		terrain[face * 4096 + j] = t[j]
	terrain_change[face] = true

func changer_plantes(plus: Array, moins: Array) -> void:
	if not moins.is_empty():
		var parties := {}
		for d in moins:
			parties[d] = true
		plantes = plantes.filter(func(p): return not parties.has(p.d))
	plantes.append_array(plus)
	plantes_changees = true

func decrire(robots: Array[Dictionary]) -> Array:
	return robots.map(func(v): return [v.ici, v.but, v.travail, v.etat, v.get("poses", 0), v.get("rend", -1), v.get("soif", false)])

## Les robots de l'hôte : on garde leur mouvement tant qu'il ne s'éloigne pas trop du sien.
func suivre_robots(vols: Array, roues: Array) -> void:
	for f in [[drones, vols], [forestiers, roues]]:
		var ici: Array = f[0]
		while ici.size() > f[1].size():
			ici.pop_back()
		while ici.size() < f[1].size():
			ici.append({"ici": f[1][ici.size()][0], "but": Vector3.ZERO, "travail": 0.0, "etat": "cherche", "poses": 0, "clairiere": Vector3.ZERO, "e": 0})
		for k in ici.size():
			var v: Dictionary = ici[k]
			var r: Array = f[1][k]
			if Globe.distance(v.ici, r[0]) > 20.0:
				v.ici = r[0]
			v.but = r[1]
			v.travail = r[2]
			v.etat = r[3]
			v.poses = r[4]
			v.soif = r.size() > 6 and r[6]
			if r[5] >= 0:
				v.rend = r[5]
			else:
				v.erase("rend")
