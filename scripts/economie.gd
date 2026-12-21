## Logique du jeu, séparée de l'affichage : une grille de cases de cendre qui reverdissent.
## Pas d'aléatoire caché : tout dépend de l'état, pour que le joueur robot puisse simuler.
class_name Economie
extends RefCounted

const TAILLE := 40                       # la planète Cendre : 40 x 40 cases
const PROD_HERBE := 0.02                 # sève par seconde d'une case entièrement verte

var vie := PackedFloat32Array()          # 0 = cendre, 1 = herbe
var seve := 0.0
var total_seve := 0.0
var niveaux := {"rayon": 0, "debit": 0, "rendement": 0, "arroseur": 0}
var arroseurs: Array[Vector2] = []

const AMELIORATIONS := {
	"rayon":     {"nom": "Arrosoir plus large", "base": 15.0, "facteur": 2.1, "max": 8},
	"debit":     {"nom": "Plus d'eau",          "base": 10.0, "facteur": 1.75, "max": 15},
	"rendement": {"nom": "Herbe plus riche",    "base": 40.0, "facteur": 2.0,  "max": 20},
	"arroseur":  {"nom": "Arroseur automatique","base": 150.0,"facteur": 2.3,  "max": 12},
}

func _init() -> void:
	vie.resize(TAILLE * TAILLE)
	vie.fill(0.0)

func rayon_arrosoir() -> float:
	return 1.2 + 0.45 * niveaux.rayon

func debit() -> float:          # vie ajoutée par seconde au centre de l'arrosoir
	return 0.18 * pow(1.2, niveaux.debit)

func rendement() -> float:
	return pow(1.35, niveaux.rendement)

func cout(id: String) -> float:
	var a: Dictionary = AMELIORATIONS[id]
	return ceil(a.base * pow(a.facteur, niveaux[id]))

func peut_acheter(id: String) -> bool:
	return niveaux[id] < AMELIORATIONS[id].max and seve >= cout(id)

func acheter(id: String) -> bool:
	if not peut_acheter(id):
		return false
	seve -= cout(id)
	niveaux[id] += 1
	if id == "arroseur":
		arroseurs.append(place_arroseur())
	return true

## Le nouvel arroseur va au centre de la plus grande zone encore grise (déterministe).
func place_arroseur() -> Vector2:
	var meilleur := Vector2(TAILLE / 2.0, TAILLE / 2.0)
	var pire := INF
	for y in range(3, TAILLE - 3, 4):
		for x in range(3, TAILLE - 3, 4):
			var somme := 0.0
			for dy in range(-3, 4):
				for dx in range(-3, 4):
					somme += vie[(y + dy) * TAILLE + x + dx]
			for a in arroseurs:
				if a.distance_to(Vector2(x, y)) < 5.0:
					somme += 100.0
			if somme < pire:
				pire = somme
				meilleur = Vector2(x, y)
	return meilleur

## Arrose autour de (cx, cy) pendant dt secondes.
func arroser(cx: float, cy: float, rayon: float, force: float, dt: float) -> void:
	var r := int(ceil(rayon))
	for y in range(max(0, int(cy) - r), min(TAILLE, int(cy) + r + 1)):
		for x in range(max(0, int(cx) - r), min(TAILLE, int(cx) + r + 1)):
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(cx, cy))
			if d <= rayon:
				var i := y * TAILLE + x
				vie[i] = min(1.0, vie[i] + force * dt * (1.0 - 0.5 * d / rayon))

func production() -> float:
	var s := 0.0
	for v in vie:
		if v >= 1.0:
			s += 1.0
		elif v > 0.5:
			s += (v - 0.5)
	return s * PROD_HERBE * rendement()

## Avance le monde de dt secondes (les arroseurs travaillent, l'herbe produit).
func avancer(dt: float) -> void:
	for a in arroseurs:
		arroser(a.x + 0.5, a.y + 0.5, 3.2, 0.05, dt)
	var p := production() * dt
	seve += p
	total_seve += p

func planete_vivante() -> float:
	var s := 0.0
	for v in vie:
		s += v
	return s / vie.size()

func sauver() -> Dictionary:
	return {"vie": Array(vie), "seve": seve, "total": total_seve, "niveaux": niveaux,
		"arroseurs": arroseurs.map(func(a): return [a.x, a.y]), "heure": Time.get_unix_time_from_system()}

## Recharge une sauvegarde ; renvoie la sève gagnée pendant l'absence (12 h au plus).
func charger(d: Dictionary) -> float:
	vie = PackedFloat32Array(d.get("vie", []))
	if vie.size() != TAILLE * TAILLE:
		vie.resize(TAILLE * TAILLE)
	seve = d.get("seve", 0.0)
	total_seve = d.get("total", 0.0)
	for k in niveaux:
		niveaux[k] = int(d.get("niveaux", {}).get(k, 0))
	arroseurs.clear()
	for a in d.get("arroseurs", []):
		arroseurs.append(Vector2(a[0], a[1]))
	var absence: float = clamp(Time.get_unix_time_from_system() - d.get("heure", 0.0), 0.0, 43200.0)
	var avant := seve
	var pas := 10.0
	var t := 0.0
	while t < absence:
		avancer(min(pas, absence - t))
		t += pas
	return seve - avant
