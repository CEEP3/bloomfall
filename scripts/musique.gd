## La musique pendant la partie. Chaque morceau est fait de cinq couches qui tournent ensemble ; elles entrent une à une quand
## la planète reverdit. Un morceau joue deux minutes, puis on laisse un silence : on doit aussi entendre le vent.
class_name Musique
extends Node

const COUCHES := ["nappe", "melodie", "arpege", "basse", "chant"]
const SEUILS := [0.0, 0.0, 0.06, 0.15, 0.28]      # part de planète vivante qui fait entrer chaque couche
const BOUCLE := 40.0                     # secondes, la même pour tous les morceaux
const TOURS := 3
const VOLUME := -3.0

var sourdine := false                    # quelqu'un parle
var morceau := ""
var _lecteurs: Array[AudioStreamPlayer] = []
var _attente := 8.0                      # secondes avant le prochain morceau
var _temps := 0.0
var _sort := false                       # le morceau s'efface
var _prets: Array[AudioStream] = []      # couches chargées, pas encore lancées
var _a_charger: Array[String] = []
var _jour := 0
var _muette := -1                        # à chaque tour, une couche se repose : ce n'est jamais tout à fait pareil

## voulu : "" (rien : une scène parle ou joue sa propre musique), "jour", "soir" ou "arcade". vie : 0 à 1.
func animer(voulu: String, vie: float, dt: float) -> void:
	var arcade := voulu == "arcade"
	if morceau != "" and not _sort and (voulu == "" or arcade != (morceau == "arcade")):
		_sort = true                         # on change de lieu : l'air d'avant s'efface
		_attente = 0.6 if arcade else 6.0
	if morceau == "":
		_attente -= dt
		if voulu != "" and (_attente <= 0.0 or arcade):
			_choisir(voulu)
		return
	if not _a_charger.is_empty():            # une couche par image, pour ne jamais bloquer le jeu
		var s: AudioStreamOggVorbis = load(_a_charger.pop_front())
		s.loop = true
		if OS.has_feature("web"):
			AudioServer.register_stream_as_sample(s)
		_prets.append(s)
		return
	if not _prets.is_empty():                # toutes prêtes : elles partent ensemble
		for s in _prets:
			var l := AudioStreamPlayer.new()
			l.bus = "Musique"
			l.stream = s
			l.volume_db = -60.0
			add_child(l)
			_lecteurs.append(l)
		for l in _lecteurs:
			l.play()
		_prets.clear()
	var tour := int(_temps / BOUCLE)
	_temps += dt
	if int(_temps / BOUCLE) != tour:
		_muette = randi_range(1, 4) if randf() < 0.6 else -1
	if morceau != "arcade" and not _sort and _temps > BOUCLE * TOURS - 5.0:
		_sort = true
		_attente = randf_range(30.0, 65.0)
	var reste := false
	for k in _lecteurs.size():
		var but := 0.0
		if not _sort and morceau == "arcade":
			but = 0.75
		elif not _sort and vie >= SEUILS[k] and k != _muette:
			but = 1.0
			if k == 1 and vie < 0.02 and int(_temps / BOUCLE) % 2 == 0 and _temps < BOUCLE:
				but = 0.55                   # planète morte : quelques notes, de loin
		var l := _lecteurs[k]
		var f := move_toward(db_to_linear(l.volume_db - VOLUME) * (2.2 if sourdine else 1.0), but, dt / (1.2 if _sort and _attente < 1.0 else 4.0))
		l.volume_db = linear_to_db(maxf(0.0005, f / (2.2 if sourdine else 1.0))) + VOLUME
		reste = reste or f > 0.002
	if _sort and not reste:
		taire()

func _choisir(voulu: String) -> void:
	_jour += 1
	morceau = {"arcade": "arcade", "soir": "soir"}.get(voulu, ["rosee", "sentier"][_jour % 2])
	_a_charger.clear()
	for c in COUCHES if morceau != "arcade" else [""]:
		_a_charger.append("res://musique/%s%s.ogg" % [morceau, "_" + c if c != "" else ""])
	_temps = 0.0
	_sort = false
	_muette = -1

func taire() -> void:
	for l in _lecteurs:
		l.queue_free()
	_lecteurs.clear()
	_prets.clear()
	_a_charger.clear()
	morceau = ""
	_sort = false
