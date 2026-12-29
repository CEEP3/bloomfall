## L'histoire : cinq vestiges des anciens jardiniers, le grand jardin des villages, et l'Arbre-Monde.
class_name Histoire
extends RefCounted

const PORTEE := 9.5                      # pour écouter un vestige
const PORTEE_JARDIN := 17.0
const R_VESTIGE := 7.0
const R_JARDIN := 14.0
const PART_VERTE := 0.7                  # il sort de la cendre quand le sol a reverdi autour
const CADEAU := 10                       # pièces trouvées dans chaque vestige
const DISTANCES := [95.0, 190.0, 300.0, 430.0, 620.0]
const NOMS := ["La porte", "La serre", "La source", "La grainothèque", "Le Gardien"]
const GARDIEN := 4
## Ce que raconte l'ancien, dans l'ordre où Pousse trouve les vestiges ; le Gardien parle toujours en dernier.
const SOUVENIRS := [
	["Nous étions les jardiniers de ce monde.", "Il avait douze océans de forêts et une seule saison : celle des fleurs."],
	["Puis l'étoile a toussé. La cendre est tombée pendant cent ans.", "Nous avons arrosé quand même."],
	["Un jour, nous avons compris que nous ne verrions pas la fin de la cendre.", "Alors nous avons changé de question. Non plus « comment survivre ? », mais « qui viendra après ? »"],
	["Nous avons envoyé une invitation dans le ciel, avec le dessin d'un petit robot.", "Pour qu'il sache se servir de nos mains."],
	["Petit jardinier. Si tu m'entends, c'est que l'herbe est revenue.", "Voici la dernière graine de l'Arbre-Monde. Elle ne pousse que là où l'on vit ensemble.", "Nous ne la verrons pas grandir. Regarde-la pour nous."],
]
const REPONSES := [
	"Quelqu'un vivait donc ici, Pousse. Et ils jardinaient, comme toi.",
	"Cent ans de cendre… Et ils ont continué. Cherchons les autres.",
	"« Qui viendra après ? » Pousse… je crois qu'ils parlaient de nous.",
	"C'est donc de là que vient ton plan. Je l'ai reçu il y a trois cents ans, sans savoir qui l'envoyait.",
	"La graine de l'Arbre-Monde ! Montrons-la aux villages : ils vont bâtir un jardin digne d'elle.",
]
const PHASES := [
	{"nom": "Tracer le jardin", "fait": "Les terrasses du grand jardin sont tracées. Prochaine étape : l'eau.", "vie": 0.50, "bois": 600.0, "pierre": 400.0, "nourriture": 0.0, "eau_a_boire": 0.0, "seve": 0.0, "habitants": 40, "decouvertes": 0, "bonheur": 0},
	{"nom": "Creuser les canaux", "fait": "L'eau coule dans le grand jardin ! Il ne manque plus que les arches.", "vie": 0.0, "bois": 0.0, "pierre": 650.0, "nourriture": 0.0, "eau_a_boire": 800.0, "seve": 2e7, "habitants": 100, "decouvertes": 4, "bonheur": 0},
	{"nom": "Dresser les arches", "fait": "Le grand jardin est prêt. Les colons t'attendent pour planter la graine.", "vie": 0.0, "bois": 1800.0, "pierre": 0.0, "nourriture": 1500.0, "eau_a_boire": 0.0, "seve": 0.0, "habitants": 200, "decouvertes": 8, "bonheur": 75},
	{"nom": "Planter la graine de l'Arbre-Monde", "fait": "", "vie": 0.88, "bois": 0.0, "pierre": 0.0, "nourriture": 0.0, "eau_a_boire": 0.0, "seve": 0.0, "habitants": 300, "decouvertes": 0, "bonheur": 80, "langue": true},
]
const DUREE := 180.0                     # secondes de chantier par étape

var eco                                  # l'Economie
var vestiges: Array[Vector3] = []
var trouves: Array[int] = []             # les vestiges écoutés, dans l'ordre
var signal_recu := false                 # le Semeur a capté les échos : la flèche et les lueurs les montrent
var jardin := Vector3.ZERO
var phase := 0                           # étapes achevées
var chantier := -1.0                     # secondes passées sur l'étape en cours, -1 = personne n'y travaille
var fini := false                        # l'Arbre-Monde est planté
var temps_de_jeu := 0.0

func preparer(e) -> void:
	eco = e
	_placer_vestiges()

func trouve(k: int) -> bool: return trouves.has(k)

# --- Les vestiges -------------------------------------------------------------------------------------------------

func _placer_vestiges() -> void:
	vestiges.clear()
	for k in DISTANCES.size():
		var ou := Vector3.ZERO
		for essai in 400:
			var a: float = k * 2.4 + 1.1 + essai * 0.31
			var d := Globe.avancer(Economie.BASE, Vector3.RIGHT.rotated(Economie.BASE, a), DISTANCES[k] + 7.0 * sin(essai * 0.7) + essai * 0.12)
			if _bon_sol(d, 6.0) and _loin_de_tout(d, R_VESTIGE):
				ou = d
				break
		if ou == Vector3.ZERO:
			ou = Globe.avancer(Economie.BASE, Vector3.RIGHT.rotated(Economie.BASE, k * 2.4 + 1.1), DISTANCES[k])
		vestiges.append(ou)

func _bon_sol(d: Vector3, rayon: float) -> bool:
	var t := Globe.tangente(d)
	if eco.terrain_en(d) >= Economie.GLACE or Globe.montagne(d) > 0.5:
		return false
	for j in 8:
		var q := Globe.avancer(d, t.rotated(d, j * TAU / 8.0), rayon)
		if eco.terrain_en(q) >= Economie.GLACE or Globe.montagne(q) > 0.5:
			return false
	return true

func _loin_de_tout(d: Vector3, large: float) -> bool:
	if not eco.terrain_libre(d, large) or eco.sur_chemin(d, large):
		return false
	for l in eco.arche.lieux:
		if not l.pris and Globe.distance(d, l.d) < large + 3.0:
			return false
	for v in eco.villages:
		if Globe.distance(d, v.centre) < 40.0:
			return false
		for q in v.champs + v.cabanes + v.batiments:
			if Globe.distance(d, v.lieu(q)) < large + 5.0:
				return false
	return true

## Personne ne plante ni ne bâtit sur les vestiges et le grand jardin.
func occupe(d: Vector3, large: float) -> bool:
	for v in vestiges:
		if d.dot(v) > 0.99 and v != d and Globe.distance(d, v) < large + R_VESTIGE - 1.0:
			return true
	return jardin != Vector3.ZERO and Globe.distance(d, jardin) < large + R_JARDIN

## Dégage le sol sous les vestiges et le jardin (au départ, et après avoir chargé une partie).
func degager() -> void:
	for v in vestiges:
		eco.couper(v, R_VESTIGE - 1.0)
		eco.nettoyer(v, 4.6)
	if jardin != Vector3.ZERO:
		eco.couper(jardin, R_JARDIN)
		eco.nettoyer(jardin, R_JARDIN - 1.0)

## Part du sol redevenue verte autour du vestige k.
func verdure(k: int) -> float:
	if trouve(k):
		return 1.0
	var cases := Globe.autour(vestiges[k], R_VESTIGE)
	var n := 0
	for i in cases:
		if eco.vie[i] > 0.5:
			n += 1
	return float(n) / cases.size()

func leve(k: int) -> bool: return verdure(k) >= PART_VERTE

## Le vestige à portée de Pousse, ou -1.
func vestige_proche(d: Vector3, portee := PORTEE) -> int:
	for k in vestiges.size():
		if d.dot(vestiges[k]) > 0.99 and Globe.distance(d, vestiges[k]) < portee:
			return k
	return -1

func peut_ecouter(k: int) -> bool:
	return leve(k) and (k != GARDIEN or trouves.size() >= GARDIEN)

## Quel souvenir raconte le vestige k (le prochain, s'il n'a pas encore parlé).
func souvenir(k: int) -> int:
	return trouves.find(k) if trouve(k) else (GARDIEN if k == GARDIEN else trouves.size())

## Renvoie true la première fois.
func ecouter(k: int) -> bool:
	if trouve(k) or not peut_ecouter(k):
		return false
	trouves.append(k)
	eco.pieces += CADEAU
	if k == GARDIEN:
		_placer_jardin()
	return true

# --- Le grand jardin ------------------------------------------------------------------------------------------------

func _placer_jardin() -> void:
	for exigence: float in [50.0, 36.0, 0.0]:
		var r := 70.0
		while r < 620.0:
			for j in 16:
				var d := Globe.avancer(Economie.BASE, Vector3.RIGHT.rotated(Economie.BASE, j * TAU / 16.0 + r), r)
				if _bon_sol(d, 13.0) and _bon_sol(d, 7.0) and _loin_de_tout(d, R_JARDIN) and eco.villages.all(func(v): return Globe.distance(d, v.centre) > exigence):
					jardin = d
					degager()
					return
			r += 8.0
	jardin = Globe.avancer(Economie.BASE, Vector3.RIGHT, 80.0)
	degager()

func pres_du_jardin(d: Vector3) -> bool:
	return jardin != Vector3.ZERO and Globe.distance(d, jardin) < PORTEE_JARDIN

## Ce que demande l'étape en cours : [texte, prêt].
func besoins() -> Array:
	var t := []
	if phase >= PHASES.size():
		return t
	var p: Dictionary = PHASES[phase]
	if p.vie > 0.0:
		t.append(["planète vivante : %d %% sur %d %%" % [mini(int(eco.planete_vivante() * 100.0), int(p.vie * 100.0)), int(p.vie * 100.0)], eco.planete_vivante() >= p.vie])
	if p.habitants > 0:
		t.append(["colons : %d sur %d" % [eco.population(), p.habitants], eco.population() >= p.habitants])
	if p.bonheur > 0:
		t.append(["bonheur des villages : %d %% sur %d %%" % [eco.bonheur_moyen(), p.bonheur], eco.bonheur_moyen() >= p.bonheur])
	if p.decouvertes > 0:
		t.append(["découvertes : %d sur %d" % [eco.societe.faites.size(), p.decouvertes], eco.societe.faites.size() >= p.decouvertes])
	if p.has("langue"):
		t.append(["découverte : la langue des anciens", eco.societe.sait("langue")])
	for quoi in ["bois", "pierre", "nourriture", "eau_a_boire"]:
		if p[quoi] > 0.0:
			t.append(["%s : %d sur %d" % ["eau" if quoi == "eau_a_boire" else quoi, int(eco.get(quoi)), int(p[quoi])], eco.get(quoi) >= p[quoi]])
	if p.seve > 0.0:
		t.append(["sève : 20 M", eco.seve >= p.seve])
	return t

func peut_batir() -> bool:
	return jardin != Vector3.ZERO and chantier < 0.0 and phase < PHASES.size() and besoins().all(func(b): return b[1])

## Lance l'étape ; la dernière plante la graine tout de suite.
func batir() -> bool:
	if not peut_batir():
		return false
	var p: Dictionary = PHASES[phase]
	for quoi in ["bois", "pierre", "nourriture", "eau_a_boire", "seve"]:
		eco.set(quoi, eco.get(quoi) - p[quoi])
	eco.reserver = false                     # l'étape est payée : les villages rebâtissent
	if phase == PHASES.size() - 1:
		phase += 1
		fini = true
	else:
		chantier = 0.0
	return true

func vivre(dt: float) -> void:
	if chantier < 0.0:
		return
	chantier += dt
	if chantier >= DUREE:
		chantier = -1.0
		phase += 1
		eco.nouvelles.append("Les villages : « %s »" % PHASES[phase - 1].fait)

## Où aller pour faire avancer l'histoire : [direction, nom], ou [Vector3.ZERO, ""].
func piste(ici: Vector3) -> Array:
	if jardin != Vector3.ZERO and not fini:
		return [jardin, "grand jardin"] if chantier < 0.0 and Globe.distance(ici, jardin) > PORTEE_JARDIN else [Vector3.ZERO, ""]
	var res := Vector3.ZERO
	if fini:
		for k in eco.rochers.size():
			if eco.casses[k] == 0 and (res == Vector3.ZERO or ici.dot(eco.rochers[k]) > ici.dot(res)):
				res = eco.rochers[k]
		return [res, "rocher à casser"]
	if signal_recu:
		for k in vestiges.size():
			if not trouve(k) and (k != GARDIEN or trouves.size() >= GARDIEN) and (res == Vector3.ZERO or ici.dot(vestiges[k]) > ici.dot(res)):
				res = vestiges[k]
	return [res, "vestige"]

## Une phrase : ce qu'il reste à faire.
func but() -> String:
	if fini:
		var n: int = eco.rochers_restants()
		return "L'Arbre-Monde a poussé. Ses graines voyagent vers d'autres mondes." + ("" if n == 0 else "\nL'herbe manque encore sous %d gros rocher%s : la flèche t'y mène, et les colons en cassent aussi." % [n, "s" if n > 1 else ""])
	if jardin != Vector3.ZERO:
		return "Prochaine étape au grand jardin : %s." % PHASES[phase].nom.to_lower() if chantier < 0.0 else "Les villages travaillent au grand jardin."
	if trouves.size() == GARDIEN:
		return "Il reste le Gardien, le plus loin de tous. Fais reverdir autour de lui."
	if trouves.is_empty() and not signal_recu:
		return "Le Semeur a gardé cette place vide pour ce que tu trouveras d'avant la cendre."
	return "Encore %d vestiges à retrouver, puis le Gardien. Ils sortent du sol quand l'herbe revient autour." % (GARDIEN - trouves.size()) if trouves.size() < GARDIEN - 1 else "Encore un vestige à retrouver, puis le Gardien."

func sauver() -> Dictionary:
	return {"vestiges": vestiges.duplicate(), "trouves": trouves.duplicate(), "signal": signal_recu, "jardin": jardin, "phase": phase, "chantier": chantier, "fini": fini, "temps": temps_de_jeu}

## {} : une partie d'avant l'histoire. On cherche alors des places libres dans le monde tel qu'il est.
func charger(d: Dictionary) -> void:
	if d.is_empty():
		_placer_vestiges()
	else:
		suivre(d)
		temps_de_jeu = d.get("temps", 0.0)
	degager()

func suivre(d: Dictionary) -> void:
	vestiges.assign(d.vestiges)
	trouves.assign(d.trouves)
	signal_recu = d.signal
	jardin = d.jardin
	phase = d.phase
	chantier = d.chantier
	fini = d.fini
