## La page d'accueil : la planète du joueur, vue de l'espace, et quelques boutons.
class_name Accueil
extends CanvasLayer

signal choisi(quoi: String)              # continuer, neuve, avant, credits, quitter

var _colonne := VBoxContainer.new()
var _question := VBoxContainer.new()
var _reglages := VBoxContainer.new()
var _boutons := {}
var _titre := VBoxContainer.new()
var _attente := 1.0
var _force := 0.0
var jeu                                  # main.gd, pour les réglages et le style des boutons

func preparer(j) -> void:
	jeu = j
	layer = 6
	visible = false
	add_child(_titre)
	_titre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_titre.add_theme_constant_override("separation", -6)
	var t: Label = jeu._texte(_titre, 92, Color(1.0, 0.95, 0.84))
	t.text = "Bloomfall"
	var s: Label = jeu._texte(_titre, 22, Color(0.62, 0.95, 0.82))
	s.text = "Reverdir un monde mort"
	for l: Label in [t, s]:
		l.add_theme_constant_override("outline_size", 10)
		l.add_theme_color_override("font_outline_color", Color(0.02, 0.05, 0.08, 0.7))
	for b in [_colonne, _question, _reglages]:
		b.add_theme_constant_override("separation", 10)
		add_child(b)
	for f in [["continuer", ""], ["neuve", "Nouvelle partie"], ["avant", "Retrouver la partie mise de côté"], ["reglages", "Réglages"], ["credits", "Crédits"], ["quitter", "Quitter"]]:
		_bouton(_colonne, f[0], f[1])
	var q: Label = jeu._texte(_question, 18)
	q.name = "Texte"
	q.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	q.custom_minimum_size.x = 430
	_bouton(_question, "oui", "Commencer une nouvelle partie")
	_bouton(_question, "retour", "Annuler")
	for r in ["sons", "qualite", "soirees"]:
		_bouton(_reglages, r, "")
	_bouton(_reglages, "retour2", "Retour")

func _bouton(ou: Node, id: String, texte: String) -> void:
	var b: Button = jeu._bouton(ou, texte, _clic.bind(id))
	b.custom_minimum_size = Vector2(430 if ou != _colonne else 340, 48)
	b.add_theme_font_size_override("font_size", 19)
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	_boutons[id] = b

func montrer() -> void:
	visible = true
	_force = 0.0
	_ouvrir(_colonne)
	var partie: bool = jeu.partie_en_cours()
	_boutons.continuer.visible = partie
	var h: Histoire = jeu.eco.histoire
	var minutes := int(h.temps_de_jeu / 60.0)
	@warning_ignore("integer_division")
	_boutons.continuer.text = "Continuer" + ("   %d h %02d" % [minutes / 60, minutes % 60] if minutes > 0 else "") + ("   planète %s" % jeu._pourcent(jeu.eco.releve) if jeu.eco.releve > 0.0 else "")
	_boutons.avant.visible = jeu.partie_de_cote()
	_boutons.quitter.visible = not OS.has_feature("web")

func _ouvrir(quoi: Control) -> void:
	for b in [_colonne, _question, _reglages]:
		b.visible = b == quoi

func _clic(id: String) -> void:
	match id:
		"sons": jeu._changer_sons()
		"qualite": jeu._changer_qualite()
		"soirees": jeu.btn_soirees.pressed.emit()
		"reglages": _ouvrir(_reglages)
		"retour", "retour2": _ouvrir(_colonne)
		"neuve":
			if jeu.partie_en_cours():
				_question.get_node("Texte").text = "Ta partie en cours sera mise de côté, et tu pourras la retrouver ici." + (" Attention : celle qui y est déjà sera remplacée." if jeu.partie_de_cote() else "")
				_ouvrir(_question)
			else:
				choisi.emit("neuve")
		"oui": choisi.emit("neuve")
		_: choisi.emit(id)
	_attente = 1.0

## Échap revient en arrière dans les petits écrans.
func reculer() -> void:
	_ouvrir(_colonne)

func animer(dt: float) -> void:
	if not visible:
		return
	_force = minf(1.0, _force + dt / 1.2)
	var e := get_viewport().get_visible_rect().size
	var u := smoothstep(0.0, 1.0, _force)
	_titre.modulate.a = u
	_titre.position = Vector2(e.x * 0.07 - 20.0 * (1.0 - u), e.y * 0.11)
	for b: Control in [_colonne, _question, _reglages]:
		b.modulate.a = u
		b.position = Vector2(e.x * 0.07, e.y * 0.40)
		b.size = Vector2.ZERO
	_attente += dt
	if _attente > 0.25:
		_attente = 0.0
		_boutons.sons.text = jeu.btn_sons.text
		_boutons.qualite.text = jeu.btn_qualite.text
		_boutons.soirees.text = jeu.btn_soirees.text
