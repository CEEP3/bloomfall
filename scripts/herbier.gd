## L'herbier : deux plantes adultes d'espèces différentes, plantées tout près l'une de l'autre, finissent par se croiser.
## On découvre alors une espèce nouvelle, qui remplit une page et donne un peu plus de sève. Logique seule, sans affichage.
class_name Herbier
extends RefCounted

## Les croisements : les deux parents (rangs dans Economie.PLANTES), le nom, et ce qu'on lit dans l'herbier.
const CROISEMENTS := [
	{"a": 0, "b": 1, "nom": "Baie-lanterne",      "texte": "un buisson dont les baies s'allument quand le soleil se couche"},
	{"a": 0, "b": 2, "nom": "Fleur de givre",     "texte": "des pétales fins comme du verre, qui gardent la rosée toute la journée"},
	{"a": 1, "b": 3, "nom": "Pommier rampant",    "texte": "un pommier qui court au ras du sol, couvert de petites pommes sucrées"},
	{"a": 2, "b": 3, "nom": "Arbre lumineux",     "texte": "son écorce blanche brille doucement la nuit, comme une lampe"},
	{"a": 2, "b": 4, "nom": "Chêne-nuage",        "texte": "si haut que la brume du matin s'accroche à ses branches"},
	{"a": 3, "b": 4, "nom": "Arbre à miel",       "texte": "ses fleurs donnent un miel ambré que les abeilles adorent"},
]
const BONUS := 0.05                      # sève en plus pour toutes les plantes, par espèce croisée
const PERIODE := 6.0                     # secondes entre deux essais de croisement
const ESSAIS := 8                        # plantes adultes regardées à chaque essai
const CHANCE := 0.25                     # chance qu'un couple de voisins se croise, à chaque essai
const PRES := 0.8                        # voisins : plus près que PRES x (écart de l'une + écart de l'autre)

var eco                                  # l'Economie
var trouvees: Array = []                 # rangs dans CROISEMENTS, dans l'ordre de la découverte
var _attente := 0.0
var _alea := RandomNumberGenerator.new()

func preparer(e) -> void:
	eco = e
	_alea.randomize()

## Le bonus de sève de toutes les plantes.
func multiplicateur() -> float: return 1.0 + BONUS * trouvees.size()

## Le croisement entre deux espèces, ou -1 s'il n'y en a pas.
static func croisement(a: int, b: int) -> int:
	for k in CROISEMENTS.size():
		var c: Dictionary = CROISEMENTS[k]
		if (c.a == a and c.b == b) or (c.a == b and c.b == a):
			return k
	return -1

## Les deux plantes sont-elles assez proches pour se croiser ?
static func voisines(p: Dictionary, q: Dictionary) -> bool:
	return Globe.distance(p.d, q.d) < PRES * (Economie.PLANTES[p.e].ecart + Economie.PLANTES[q.e].ecart)

func vivre(dt: float) -> void:
	if eco.absent or trouvees.size() >= CROISEMENTS.size():
		return
	_attente += dt
	if _attente < PERIODE:
		return
	_attente = 0.0
	var k := essayer(_alea)
	if k >= 0:
		eco.nouvelles.append("Herbier : deux plantes voisines se sont croisées. Une espèce nouvelle est née : %s ! (+%d %% de sève pour toutes les plantes)" % [CROISEMENTS[k].nom, int(BONUS * 100.0)])

## Un essai : quelques plantes adultes au hasard, et leurs voisines. Renvoie le croisement découvert, ou -1.
func essayer(alea: RandomNumberGenerator) -> int:
	var adultes: Array = eco.plantes.filter(func(p): return p.age >= Economie.PLANTES[p.e].duree)
	if adultes.size() < 2:
		return -1
	var chance: float = CHANCE * eco.societe.si("herbier", 2.0)
	var loin := cos(PRES * 2.0 * Economie.PLANTES[Economie.PLANTES.size() - 1].ecart / Globe.RAYON)
	for i in mini(ESSAIS, adultes.size()):
		var p: Dictionary = adultes[alea.randi() % adultes.size()]
		var partenaires := {}                # les espèces qui donneraient encore quelque chose avec elle
		for e in Economie.PLANTES.size():
			var k := croisement(p.e, e)
			if k >= 0 and not trouvees.has(k):
				partenaires[e] = k
		if partenaires.is_empty():
			continue
		for q in adultes:
			if not partenaires.has(q.e) or p.d.dot(q.d) < loin or not voisines(p, q):
				continue
			var k: int = partenaires[q.e]
			if alea.randf() < chance:
				trouvees.append(k)
				return k
	return -1

## Les pages de l'herbier : les plantes, les croisements, les animaux. {nom, sorte, connue, texte}.
## Un croisement inconnu ne dit ses parents que quand on a déjà planté les deux.
func pages() -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var plantees := {}
	for p in eco.plantes:
		plantees[p.e] = true
	for e in Economie.PLANTES.size():
		r.append({"nom": Economie.PLANTES[e].nom, "sorte": "plante", "connue": plantees.has(e), "texte": "à planter avec la tablette"})
	for k in CROISEMENTS.size():
		var c: Dictionary = CROISEMENTS[k]
		var connue := trouvees.has(k)
		var indice := "plante côte à côte un %s et un %s" % [Economie.PLANTES[c.a].nom.to_lower(), Economie.PLANTES[c.b].nom.to_lower()]
		r.append({"nom": c.nom if connue else "???", "sorte": "croisement", "connue": connue,
			"texte": c.texte if connue else (indice if plantees.has(c.a) and plantees.has(c.b) else "un croisement encore inconnu")})
	for k in Arche.ESPECES.size():
		var connue: bool = eco.arche.libre(k)
		r.append({"nom": Arche.ESPECES[k].nom if connue else "???", "sorte": "animal", "connue": connue,
			"texte": Arche.ESPECES[k].effet if connue else "une espèce à faire revenir par l'Arche"})
	return r

## Pages remplies, et pages en tout.
func remplies() -> Vector2i:
	var p := pages()
	return Vector2i(p.filter(func(x): return x.connue).size(), p.size())

func sauver() -> Dictionary:
	return {"trouvees": trouvees.duplicate()}

func charger(d: Dictionary) -> void:
	trouvees = d.get("trouvees", []).filter(func(k): return k is float or k is int).map(func(k): return int(k)).filter(func(k): return k >= 0 and k < CROISEMENTS.size())
	_attente = 0.0
