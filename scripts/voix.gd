## Les voix : ce que disent le conteur, le Semeur, les colons et les anciens jardiniers.
## Chaque phrase enregistrée porte l'empreinte de son texte (voix/<empreinte>.ogg, faites par outils/voix/). Une phrase sans
## enregistrement reste simplement écrite.
class_name Voix
extends Node

static var actives := true
var _lecteur := AudioStreamPlayer.new()
var _cherche := RegEx.create_from_string("(?:Le Semeur|Les colons|Les villages) : « (.+?) »")

func _ready() -> void:
	_lecteur.volume_db = -3.0
	_lecteur.bus = "Voix"
	add_child(_lecteur)

static func chemin(texte: String) -> String:
	return "res://voix/%s.ogg" % texte.md5_text().left(12)

## Secondes que prend une phrase dite à voix haute ; 0 si elle n'est pas enregistrée, ou si les voix sont coupées.
static func duree(texte: String) -> float:
	return load(chemin(texte)).get_length() if actives and ResourceLoader.exists(chemin(texte)) else 0.0

func dire(texte: String) -> void:
	if not actives or not ResourceLoader.exists(chemin(texte)):
		return
	_lecteur.stream = load(chemin(texte))
	_lecteur.play()

## Un message du jeu : on ne dit que les paroles entre guillemets. Renvoie leur durée.
func dire_message(message: String) -> float:
	var r := _cherche.search(message)
	if r == null or duree(r.get_string(1)) == 0.0:
		return 0.0
	dire(r.get_string(1))
	return duree(r.get_string(1))

func parle() -> bool: return _lecteur.playing
func taire() -> void: _lecteur.stop()
