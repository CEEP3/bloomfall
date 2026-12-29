## Les sons du jeu, tous fabriqués au démarrage : aucun fichier audio, aucun droit à demander.
class_name Sons
extends Node

const HZ := 22050

var arcade := false                      # on joue dans la salle : ses bruits ont leur propre volume
var _essais := {}                        # réglages : faire entendre un son quelques instants
var _eau: AudioStreamPlayer
var _vent: AudioStreamPlayer
var _prets := {}
var _lecteurs: Array[AudioStreamPlayer] = []
var _tour := 0
var _chanson: AudioStreamPlayer          # la musique de la fin, fabriquée par petits morceaux
var _joue := false
var _prete := false

func _ready() -> void:
	_eau = _lecteur(_souffle(1.6, 0.35, 0.9), -60.0, "Eau")
	_vent = _lecteur(_souffle(4.0, 0.02, 0.35), -60.0, "Ambiance")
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
		"saut": _glisse(0.16, 190.0, 420.0),
		"pose": _choc(0.10, 80.0),
		"plouf": _plouf(),
		"glace": _craquement(),
	}

func _lecteur(s: AudioStream, volume: float, bus := "Effets") -> AudioStreamPlayer:
	var l := AudioStreamPlayer.new()
	l.bus = bus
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

## La musique de la fin : seize secondes en boucle, composées à l'avance sans bloquer le jeu.
static var _air: AudioStreamWAV
func composer() -> void:
	if _prete:
		return
	_prete = true
	if _air:                             # déjà composée avant un rechargement
		_chanson = _lecteur(_air, -60.0, "Musique")
		if _joue:
			chanson(true)
		return
	var hz := 11025
	var n := hz * 16
	var e := PackedFloat32Array()
	e.resize(n)
	var notes := []                      # début, hauteur, durée, force, clochette
	var accords := [[130.8, 261.6, 329.6, 392.0], [98.0, 246.9, 293.7, 392.0], [110.0, 220.0, 261.6, 329.6], [87.3, 220.0, 261.6, 349.2]]
	for a in 4:
		for h in accords[a]:
			notes.append([a * 4.0 - 0.3, h, 5.2, 0.10, false])
	var air := [659.3, 784.0, 880.0, 784.0, 587.3, 659.3, 784.0, 987.8, 880.0, 784.0, 659.3, 523.3, 587.3, 659.3, 698.5, 587.3]
	for k in air.size():
		notes.append([k * 1.0 + (0.5 if k % 4 == 3 else 0.0), air[k], 2.4, 0.11, true])
	var fait := 0
	for q in notes:
		var debut := int(q[0] * hz)
		var long := int(q[2] * hz)
		var w: float = TAU * q[1] / hz
		var f: float = q[3]
		var cloche: bool = q[4]
		for i in long:
			var t := float(i) / long
			var env := minf(t * 40.0, 1.0) * exp(-t * 4.5) * (1.0 - t) if cloche else sin(PI * t)
			e[posmod(debut + i, n)] += env * f * (sin(w * i) + 0.30 * sin(w * 2.003 * i))
			fait += 1
			if fait % 9000 == 0:
				if not is_inside_tree():     # la scène a été rechargée entre-temps
					return
				await get_tree().process_frame
	if not is_inside_tree():
		return
	var s := _onde(e, true)
	s.mix_rate = hz
	_air = s
	_chanson = _lecteur(s, -60.0, "Musique")
	if _joue:
		chanson(true)

func chanson(oui: bool) -> void:
	_joue = oui
	if oui:
		composer()
	if _chanson and oui:
		_chanson.play()

## Un petit « hop » : une note qui monte.
func _glisse(duree: float, bas: float, haut: float) -> AudioStreamWAV:
	var e := PackedFloat32Array()
	e.resize(int(duree * HZ))
	var phase := 0.0
	for i in e.size():
		var t := float(i) / e.size()
		phase += TAU * lerpf(bas, haut, t) / HZ
		e[i] = sin(phase) * 0.45 * minf(t * 12.0, 1.0) * (1.0 - t)
	return _onde(e)

## Une éclaboussure : du souffle clair, puis quelques bulles.
func _plouf() -> AudioStreamWAV:
	var e := PackedFloat32Array()
	e.resize(int(0.55 * HZ))
	var alea := RandomNumberGenerator.new()
	alea.seed = 21
	var y := 0.0
	for i in e.size():
		var t := float(i) / HZ
		y += (alea.randf_range(-1.0, 1.0) - y) * lerpf(0.5, 0.12, minf(1.0, t * 3.0))
		e[i] = y * 0.9 * minf(t * 90.0, 1.0) * exp(-t * 8.0)
	for b in 5:
		var debut := int((0.10 + 0.07 * b) * HZ)
		var phase := 0.0
		for i in range(debut, mini(debut + int(0.07 * HZ), e.size())):
			var t := float(i - debut) / HZ
			phase += TAU * (380.0 + 90.0 * (b * 3 % 5) + 3500.0 * t) / HZ
			e[i] += sin(phase) * 0.16 * exp(-t * 45.0)
	return _onde(e)

## La glace qui cède : des craquements secs, un grondement, puis l'eau qui monte.
func _craquement() -> AudioStreamWAV:
	var e := PackedFloat32Array()
	e.resize(int(2.6 * HZ))
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	for c in 11:
		var debut := int((0.02 + 0.11 * c + 0.06 * alea.randf()) * HZ)
		var ton := alea.randf_range(500.0, 1700.0)
		for i in range(debut, mini(debut + int(0.12 * HZ), e.size())):
			var t := float(i - debut) / HZ
			e[i] += (alea.randf_range(-0.6, 0.6) + 0.5 * sin(TAU * ton * t)) * exp(-t * 48.0) * (0.75 - 0.045 * c)
	var y := 0.0
	for i in e.size():
		var t := float(i) / HZ
		y += (alea.randf_range(-1.0, 1.0) - y) * 0.09
		e[i] += y * 1.5 * smoothstep(0.1, 1.2, t) * (1.0 - smoothstep(1.7, 2.6, t)) + 0.28 * sin(TAU * 52.0 * t) * exp(-t * 2.2)
	return _onde(e)

func jouer(nom: String, volume := -12.0, bus := "") -> void:
	_tour = (_tour + 1) % _lecteurs.size()
	var l := _lecteurs[_tour]
	l.stream = _prets[nom]
	l.bus = bus if bus != "" else ("Arcade" if arcade else "Effets")
	l.volume_db = volume
	l.pitch_scale = 0.95 + 0.1 * fposmod(_tour * 0.618, 1.0)
	l.play()

func essayer(piste: String) -> void:
	if piste == "Musique":
		composer()
	_essais[piste] = 2.5 if piste == "Musique" else 1.3

## Appelé à chaque image : l'eau suit le jet, le vent est plus fort sur une planète morte.
var sourdine := false                    # quelqu'un parle : la musique se fait petite
func ambiance(jet: float, vivant: float, dt: float) -> void:
	for k in _essais.keys():
		_essais[k] -= dt
		if _essais[k] <= 0.0:
			_essais.erase(k)
	if _chanson:
		_suivre(_chanson, (-9.0 if not sourdine else -17.0) if _joue or _essais.has("Musique") else -60.0, dt * (40.0 if _joue or _essais.has("Musique") else 12.0))
	_suivre(_eau, -21.0 if jet > 0.05 or _essais.has("Eau") else -60.0, dt * 160.0)
	_suivre(_vent, lerpf(-24.0, -32.0, vivant) + (8.0 if _essais.has("Ambiance") else 0.0), dt * 40.0)

func _suivre(l: AudioStreamPlayer, volume: float, pas: float) -> void:
	l.volume_db = move_toward(l.volume_db, volume, pas)
	if l.volume_db <= -59.0:
		if l.playing:
			l.stop()
	elif not l.playing:
		l.play()
