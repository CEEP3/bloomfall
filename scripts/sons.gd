## Les sons du jeu, tous fabriqués au démarrage : aucun fichier audio, aucun droit à demander.
class_name Sons
extends Node

const HZ := 22050

var actifs := true
var _eau: AudioStreamPlayer
var _vent: AudioStreamPlayer
var _prets := {}
var _lecteurs: Array[AudioStreamPlayer] = []
var _tour := 0

func _ready() -> void:
	_eau = _lecteur(_souffle(1.6, 0.35, 0.9), -60.0)
	_vent = _lecteur(_souffle(4.0, 0.02, 0.35), -60.0)
	for k in 5:
		_lecteurs.append(_lecteur(null, -12.0))
	_prets = {
		"plante": _notes([392.0, 523.3], 0.09, 0.35),
		"foret": _notes([392.0, 440.0, 523.3, 659.3], 0.08, 0.5),
		"achat": _notes([523.3, 659.3], 0.06, 0.25),
		"decouverte": _notes([523.3, 659.3, 784.0, 1046.5], 0.12, 0.9),
		"colons": _notes([261.6, 392.0, 523.3, 659.3, 784.0], 0.2, 1.6),
		"coup": _choc(0.14, 95.0),
		"casse": _choc(0.6, 60.0),
	}

func _lecteur(s: AudioStream, volume: float) -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	l.stream = s
	l.volume_db = volume
	add_child(l)
	return l

func _onde(e: PackedFloat32Array, boucle := false) -> AudioStreamWAV:
	var o := PackedByteArray()
	o.resize(e.size() * 2)
	for i in e.size():
		o.encode_s16(i * 2, int(clampf(e[i], -1.0, 1.0) * 32000.0))
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = HZ
	s.data = o
	if boucle:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_end = e.size()
	return s

## Bruit filtré qui tourne en boucle sans raccord audible : l'eau (clair) ou le vent (sourd).
func _souffle(duree: float, filtre: float, force: float) -> AudioStreamWAV:
	var n := int(duree * HZ)
	var fondu := n / 5
	var brut := PackedFloat32Array()
	brut.resize(n + fondu)
	var alea := RandomNumberGenerator.new()
	alea.seed = 9
	var y := 0.0
	var lent := 0.0
	for i in brut.size():
		y += (alea.randf_range(-1.0, 1.0) - y) * filtre
		lent += (y - lent) * 0.012
		brut[i] = (y - lent) * force / sqrt(filtre) * 0.6
	var e := brut.slice(0, n)
	for i in fondu:
		var t := float(i) / fondu
		e[i] = brut[i] * sqrt(t) + brut[n + i] * sqrt(1.0 - t)
	return _onde(e, true)

## Quelques notes douces, comme un petit carillon.
func _notes(hauteurs: Array, ecart: float, tenue: float) -> AudioStreamWAV:
	var e := PackedFloat32Array()
	e.resize(int((ecart * hauteurs.size() + tenue) * HZ))
	for k in hauteurs.size():
		var debut := int(k * ecart * HZ)
		for i in range(debut, e.size()):
			var t := float(i - debut) / HZ
			var a := minf(t * 120.0, 1.0) * exp(-t * 5.0 / tenue)
			if a < 0.002 and t > 0.1:
				break
			e[i] += a * 0.3 * (sin(TAU * hauteurs[k] * t) + 0.25 * sin(TAU * hauteurs[k] * 2.0 * t))
	return _onde(e)

func _choc(duree: float, hauteur: float) -> AudioStreamWAV:
	var e := PackedFloat32Array()
	e.resize(int(duree * HZ))
	var alea := RandomNumberGenerator.new()
	alea.seed = 4
	var y := 0.0
	for i in e.size():
		var t := float(i) / HZ
		y += (alea.randf_range(-1.0, 1.0) - y) * 0.25
		e[i] = exp(-t * 5.0 / duree) * (0.5 * sin(TAU * hauteur * t) + 0.9 * y)
	return _onde(e)

func jouer(nom: String, volume := -12.0) -> void:
	if not actifs:
		return
	_tour = (_tour + 1) % _lecteurs.size()
	var l := _lecteurs[_tour]
	l.stream = _prets[nom]
	l.volume_db = volume
	l.pitch_scale = 0.95 + 0.1 * fposmod(_tour * 0.618, 1.0)
	l.play()

## Appelé à chaque image : l'eau suit le jet, le vent est plus fort sur une planète morte.
func ambiance(jet: float, vivant: float, dt: float) -> void:
	_suivre(_eau, -21.0 if actifs and jet > 0.05 else -60.0, dt * 160.0)
	_suivre(_vent, lerpf(-24.0, -32.0, vivant) if actifs else -60.0, dt * 40.0)

func _suivre(l: AudioStreamPlayer, volume: float, pas: float) -> void:
	l.volume_db = move_toward(l.volume_db, volume, pas)
	if l.volume_db <= -59.0:
		if l.playing:
			l.stop()
	elif not l.playing:
		l.play()
