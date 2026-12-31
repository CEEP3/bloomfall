## Ce que les villages font ensemble : les découvertes des chercheurs, et les petits événements où le joueur choisit.
class_name Societe
extends RefCounted

const SAVOIR_CHERCHEUR := 1.0            # savoir d'un chercheur en une minute
const PALIERS := [0, 3, 7]               # découvertes à faire avant d'ouvrir chaque rangée
## Le joueur choisit l'ordre à l'intérieur d'une rangée. image : voir images/.
const DECOUVERTES := {
	"irrigation": {"nom": "Rigoles",               "effet": "les champs donnent 30 % de plus",            "cout": 30.0,  "rang": 0, "image": "recolte"},
	"puits":      {"nom": "Puits profonds",        "effet": "les puisatiers tirent moitié plus d'eau",    "cout": 60.0,  "rang": 0, "image": "puits"},
	"ateliers":   {"nom": "Ateliers",              "effet": "les bâtisseurs travaillent moitié plus vite", "cout": 100.0, "rang": 0, "image": "village"},
	"terreau":    {"nom": "Terreau vivant",        "effet": "les jardiniers travaillent moitié plus vite", "cout": 140.0, "rang": 0, "image": "buisson"},
	"maisons":    {"nom": "Maisons hautes",        "effet": "deux places de plus par grande maison",      "cout": 260.0, "rang": 1, "image": "dome"},
	"greniers":   {"nom": "Greniers et citernes",  "effet": "on mange et on boit 20 % de moins",          "cout": 360.0, "rang": 1, "image": "reservoir"},
	"herbier":    {"nom": "Grand herbier",         "effet": "chercheurs moitié plus rapides, croisements deux fois plus fréquents", "cout": 460.0, "rang": 1, "image": "fleurs"},
	"racines":    {"nom": "Racines sœurs",         "effet": "la cendre profonde s'ouvre deux fois plus vite", "cout": 560.0, "rang": 1, "image": "rendement"},
	"veillees":   {"nom": "Veillées",              "effet": "+7 de bonheur dans tous les villages",       "cout": 900.0, "rang": 2, "image": "panneaux"},
	"outils":     {"nom": "Outils légers",         "effet": "tout le monde travaille 15 % plus vite",     "cout": 1200.0, "rang": 2, "image": "vitesse"},
	"pollen":     {"nom": "Pollen doré",           "effet": "+20 % de sève",                              "cout": 1500.0, "rang": 2, "image": "bete_abeille"},
	"langue":     {"nom": "La langue des anciens", "effet": "on sait enfin lire comment planter la graine", "cout": 1900.0, "rang": 2, "image": "serre"},
}

const PREMIER := 300.0                   # secondes entre le premier hameau vivant et le premier événement
const PAUSE := 600.0                     # puis entre deux événements
const REPONSE := 420.0                   # sans réponse, les villages choisissent seuls le premier choix
const COLONS_MIN := 12
## Les événements reviennent dans cet ordre. choix : [ce qu'on lit sur le bouton, ce que ça fait].
const EVENEMENTS := [
	{"nom": "Des voyageurs", "texte": "Six dormeurs se sont réveillés trop tôt. Leur petite capsule se pose devant un village : ils demandent s'il y a une place pour eux.",
		"choix": [["Les raccompagner", "le Semeur prépare 6 réveils"], ["Les accueillir", "6 habitants de plus, tout de suite"]]},
	{"nom": "La sécheresse", "texte": "Le vent est chaud, les puits baissent. Les puisatiers remontent des seaux à moitié vides.",
		"choix": [["Attendre la pluie", "moitié moins d'eau pendant 4 minutes"], ["Fondre de la glace", "coûte 4 minutes de sève"]]},
	{"nom": "La fête des récoltes", "texte": "Les greniers sentent le blé. Les villages voudraient fêter ça tous ensemble.",
		"choix": [["Une petite veillée", "un peu de bonheur"], ["Une grande fête", "beaucoup de bonheur, et 4 de nourriture par colon"]]},
	{"nom": "Une drôle d'idée", "texte": "Une chercheuse a dessiné une machine sur un mur entier. Elle jure que ça marchera, s'il y a assez de bois.",
		"choix": [["Une autre fois", "elle range ses craies"], ["Lui donner le bois", "120 de bois et 60 de pierre contre du savoir"]]},
	{"nom": "Une tempête de cendre", "texte": "Un mur gris avance à l'horizon. Dans une heure, on ne verra plus ses mains.",
		"choix": [["Tous à l'abri", "on travaille au ralenti 3 minutes"], ["Continuer quand même", "le bonheur en souffre 6 minutes"]]},
	{"nom": "Le premier cri", "texte": "Cette nuit, un bébé est né. Le premier à n'avoir jamais dormi dans le vaisseau. Tout le monde cherche quoi lui offrir.",
		"choix": [["Une chanson", "un peu de bonheur"], ["Un bosquet", "40 de bois : de jeunes arbres près des villages"]]},
]

var eco                                  # l'Economie
var savoir := 0.0
var faites: Array = []                   # les découvertes, dans l'ordre
var mesures := {}                        # quoi -> [valeur, secondes restantes] : eau, travail (facteurs), bonheur (en plus)
var evenement := -1                      # celui qui attend une réponse, -1 = aucun
var attente := PREMIER                   # secondes avant le prochain, ou avant que les villages répondent seuls
var suivant := 0

func sait(id: String) -> bool: return faites.has(id)
func si(id: String, facteur: float) -> float: return facteur if faites.has(id) else 1.0
func mesure(quoi: String, sinon: float) -> float: return mesures[quoi][0] if mesures.has(quoi) else sinon

## Le savoir gagné en une minute.
func recherche() -> float:
	var n := 0.0
	for v in eco.villages:
		n += v.bras(4) * 4.0
	return n * SAVOIR_CHERCHEUR * si("herbier", 1.5)

## Pourquoi on ne peut pas faire cette découverte ; "" si tout va bien.
func refus(id: String) -> String:
	if not DECOUVERTES.has(id) or sait(id):
		return "déjà faite"
	var d: Dictionary = DECOUVERTES[id]
	if faites.size() < PALIERS[d.rang]:
		return "après %d découvertes" % PALIERS[d.rang]
	return "il manque du savoir" if savoir < d.cout else ""

func decouvrir(id: String) -> bool:
	if refus(id) != "":
		return false
	savoir -= DECOUVERTES[id].cout
	faites.append(id)
	eco.nouvelles.append("Les chercheurs ont trouvé : %s ! (%s)" % [DECOUVERTES[id].nom, DECOUVERTES[id].effet])
	return true

func vivre(dt: float) -> void:
	savoir += recherche() / 60.0 * dt
	if eco.absent:                       # rien n'arrive quand le jeu est fermé
		return
	for k in mesures.keys():
		mesures[k][1] -= dt
		if mesures[k][1] <= 0.0:
			mesures.erase(k)
	if eco.bouches() < COLONS_MIN:
		return
	attente -= dt
	if attente > 0.0:
		return
	if evenement >= 0:
		repondre(0)
		return
	evenement = suivant
	suivant = (suivant + 1) % EVENEMENTS.size()
	attente = REPONSE
	eco.nouvelles.append("%s ! Les villages attendent ton avis, à la table des villages." % EVENEMENTS[evenement].nom)

## Ce que coûte la réponse 1 : [réserve, quantité]… Vide si elle est gratuite.
func prix() -> Dictionary:
	match evenement:
		1: return {"seve": eco.production() * 240.0}
		2: return {"nourriture": eco.bouches() * 4.0}
		3: return {"bois": 120.0, "pierre": 60.0}
		5: return {"bois": 40.0}
	return {}

func peut_repondre(n: int) -> bool:
	if evenement < 0 or n < 0 or n > 1:
		return false
	var p := prix() if n == 1 else {}
	return p.keys().all(func(k): return eco.get(k) >= p[k])

func repondre(n: int) -> bool:
	if not peut_repondre(n):
		return false
	var p := prix() if n == 1 else {}
	for k in p:
		eco.set(k, eco.get(k) - p[k])
	match [evenement, n]:
		[0, 0]: eco.capsules += 6.0
		[0, 1]: _accueillir(6)
		[1, 0]: mesures.eau = [0.5, 240.0]
		[2, 0], [5, 0]: mesures.bonheur = [5.0, 360.0]
		[2, 1]: mesures.bonheur = [16.0, 600.0]
		[3, 1]: savoir += 30.0 + 4.0 * recherche()
		[4, 0]: mesures.travail = [0.5, 180.0]
		[4, 1]: mesures.bonheur = [-14.0, 360.0]
		[5, 1]:
			for v in eco.villages:
				v.planter(3)
	evenement = -1
	attente = PAUSE
	return true

## Là où il y a le plus de lits libres.
func _accueillir(n: int) -> void:
	for k in n:
		var ou = null
		for v in eco.villages:
			if v.installe and (ou == null or v.places() - v.habitants > ou.places() - ou.habitants):
				ou = v
		if ou:
			ou.accueillir(1)

func sauver() -> Dictionary:
	return {"savoir": savoir, "faites": faites.duplicate(), "mesures": mesures.duplicate(true), "evenement": evenement, "attente": attente, "suivant": suivant}

func charger(d: Dictionary) -> void:
	savoir = d.get("savoir", 0.0)
	faites = d.get("faites", [])
	mesures = d.get("mesures", {})
	evenement = d.get("evenement", -1)
	attente = d.get("attente", PREMIER)
	suivant = d.get("suivant", 0)
