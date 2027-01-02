## La météo : de temps en temps, une averse passe au-dessus de la planète et arrose gratuitement ce qu'elle survole.
## Logique seule, sans affichage (voir Averse pour le nuage et les gouttes).
class_name Meteo
extends RefCounted

const SEUIL := 0.04                      # il ne pleut pas sur une planète morte : les averses reviennent avec 4 % de vie
const SEC_MIN := 150.0                   # secondes de beau temps entre deux averses
const SEC_MAX := 260.0
const DUREE_MIN := 45.0                  # durée d'une averse
const DUREE_MAX := 75.0
const FONDU := 6.0                       # le nuage se forme et se défait en 6 s
const VITESSE := 1.3                     # le nuage dérive (mètres par seconde)
const RAYON_MIN := 14.0                  # rayon de la pluie : grandit avec la planète vivante
const RAYON_MAX := 30.0
const FORCE := 0.035                     # eau donnée par seconde au centre (le bord en reçoit 40 % de moins)
const LOIN_MIN := 30.0                   # l'averse naît à cette distance de Pousse, pour qu'on la voie arriver
const LOIN_MAX := 80.0

var eco                                  # l'Economie
var pres_de := Vector3.UP                # où est Pousse (le jeu le donne à chaque image)
var actif := false
var centre := Vector3.UP                 # le milieu de l'averse, sur la sphère unité
var cap := Vector3.FORWARD               # sa dérive, tangente à la sphère
var rayon := RAYON_MIN
var duree := 0.0
var t := 0.0                             # secondes depuis son début
var attente := 90.0                      # secondes avant la prochaine (la première vient vite)
var averses := 0                         # combien sont déjà passées
var _alea := RandomNumberGenerator.new()

func preparer(e) -> void:
	eco = e
	_alea.randomize()

## 0 à 1 : l'averse se forme, pleut, puis se défait.
func force() -> float:
	if not actif:
		return 0.0
	return clampf(t / FONDU, 0.0, 1.0) * clampf((duree - t) / FONDU, 0.0, 1.0)

## Sous l'averse ? 0 = au sec, 1 = en plein dessous (pour assombrir la lumière et faire tomber les gouttes).
func sous(d: Vector3) -> float:
	if not actif:
		return 0.0
	return force() * (1.0 - smoothstep(rayon * 0.6, rayon * 1.6, Globe.distance(d, centre)))

## Le jeu avance. suit = on joue chez un autre : l'hôte décide, on fait seulement dériver le nuage.
func vivre(dt: float, suit := false) -> void:
	if actif:
		t += dt
		centre = Globe.avancer(centre, cap, VITESSE * dt)
		cap = (cap - centre * cap.dot(centre)).normalized()
		if t >= duree and not suit:
			finir()
		return
	if suit or eco.absent or eco.planete_vivante() < SEUIL:
		return
	attente -= dt
	if attente <= 0.0:
		commencer()

func commencer() -> void:
	var t0 := Globe.tangente(pres_de)
	var b0 := pres_de.cross(t0)
	var a := _alea.randf() * TAU
	var vers := t0 * cos(a) + b0 * sin(a)
	centre = Globe.avancer(pres_de, vers, _alea.randf_range(LOIN_MIN, LOIN_MAX))
	var dedans := (pres_de - centre * pres_de.dot(centre)).normalized()     # elle dérive à peu près vers Pousse
	cap = dedans.rotated(centre, _alea.randf_range(-0.6, 0.6)) if dedans.length_squared() > 0.5 else Globe.tangente(centre)
	rayon = lerpf(RAYON_MIN, RAYON_MAX, clampf(eco.planete_vivante(), 0.0, 1.0))
	duree = _alea.randf_range(DUREE_MIN, DUREE_MAX)
	t = 0.0
	actif = true
	averses += 1
	if averses == 1:
		eco.nouvelles.append("Des nuages ! La planète respire assez pour pleuvoir : la pluie arrose pour toi, gratuitement.")

func finir() -> void:
	actif = false
	attente = _alea.randf_range(SEC_MIN, SEC_MAX)

## Ce que la pluie donne aux cases dessous, appelé par l'Economie quelques fois par seconde.
func arroser(dt: float) -> void:
	var f := force()
	if f <= 0.0:
		return
	var cases := Globe.autour(centre, rayon)
	for i in cases:
		eco._mouiller(i, FORCE * f * dt * (1.0 - 0.4 * cases[i] / rayon))

func sauver() -> Dictionary:
	return {"actif": actif, "centre": centre, "cap": cap, "rayon": rayon, "duree": duree, "t": t, "attente": attente, "averses": averses}

func charger(d: Dictionary) -> void:
	actif = d.get("actif", false)
	centre = d.get("centre", Vector3.UP)
	cap = d.get("cap", Vector3.FORWARD)
	rayon = d.get("rayon", RAYON_MIN)
	duree = d.get("duree", 0.0)
	t = d.get("t", 0.0)
	attente = d.get("attente", 90.0)
	averses = d.get("averses", 0)
