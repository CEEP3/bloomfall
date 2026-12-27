## Les commandes d'un village : ses quatre besoins, le travail de chacun (− et +), et les réveils.
## La même fiche sert à la table des villages et quand on parle aux colons.
class_name FicheVillage
extends VBoxContainer

const BESOINS := ["Manger", "Boire", "Logement", "Cadre de vie"]
const COURTS := ["nourriture", "bois", "arrosent", "eau", "savoir"]

var jeu                                  # main.gd
var numero := 0
var _besoins: Array[ProgressBar] = []
var _noms_besoins: Array[Label] = []
var _metiers: Array[Dictionary] = []     # nombre, rapport (Label), moins, plus (Button)
var _libres: Label
var _equilibre: Button
var _reveils: Array[Button] = []
var _aide: Label

func _init(j, k := 0) -> void:
	jeu = j
	numero = k
	add_theme_constant_override("separation", 7)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 10)
	add_child(rang)
	for n in BESOINS:
		var boite := _case(rang)
		_noms_besoins.append(jeu._texte(boite, 13, Carte.DOUX))
		var g: ProgressBar = jeu._jauge(boite, Carte.SEVE, true)
		g.custom_minimum_size = Vector2(0, 8)
		_besoins.append(g)
	rang = HBoxContainer.new()
	rang.add_theme_constant_override("separation", 6)
	add_child(rang)
	for m in Village.METIERS.size():
		var cadre := PanelContainer.new()
		cadre.add_theme_stylebox_override("panel", Carte.fond(Color(0.95, 0.89, 0.78), 12, 6, 5))
		cadre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cadre.tooltip_text = Village.METIERS[m].aide
		rang.add_child(cadre)
		var boite := VBoxContainer.new()
		boite.add_theme_constant_override("separation", 1)
		cadre.add_child(boite)
		_centre(jeu._texte(boite, 14, Carte.BRIQUE)).text = Village.METIERS[m].nom
		var touches := HBoxContainer.new()
		touches.alignment = BoxContainer.ALIGNMENT_CENTER
		touches.add_theme_constant_override("separation", 4)
		boite.add_child(touches)
		var f := {"moins": _touche(touches, "−", _affecter.bind(m, -1))}
		f.nombre = _centre(jeu._texte(touches, 19, Carte.ENCRE))
		f.nombre.custom_minimum_size.x = 30
		f.plus = _touche(touches, "+", _affecter.bind(m, 1))
		f.rapport = _centre(jeu._texte(boite, 12, Carte.DOUX))
		_metiers.append(f)
	rang = HBoxContainer.new()
	rang.add_theme_constant_override("separation", 6)
	add_child(rang)
	_libres = jeu._texte(rang, 14, Carte.DOUX)
	_libres.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_equilibre = jeu._bouton(rang, "Équilibrer", _demander.bind("equilibrer", []))
	_equilibre.tooltip_text = "Le village se répartit le travail tout seul, jusqu'à ce que tu y touches."
	for n in [1, 4]:
		_reveils.append(jeu._bouton(rang, "Réveiller %d colon%s" % [n, "s" if n > 1 else ""], _demander.bind("reveiller", [n])))
	for b in _reveils + [_equilibre]:
		jeu._serrer(b)
	_aide = jeu._texte(self, 13, Carte.DOUX)
	_aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART

func _case(parent: Node) -> VBoxContainer:
	var b := VBoxContainer.new()
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.add_theme_constant_override("separation", 2)
	parent.add_child(b)
	return b

func _centre(l: Label) -> Label:
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	return l

func _touche(parent: Node, signe: String, action: Callable) -> Button:
	var b: Button = jeu._bouton(parent, signe, action)
	jeu._serrer(b)
	b.custom_minimum_size = Vector2(34, 34)
	b.add_theme_font_size_override("font_size", 18)
	return b

func _affecter(m: int, sens: int) -> void: _demander("affecter", [m, sens])

func _demander(action: String, args: Array) -> void:
	jeu.eco.decouvertes["village"] = true
	jeu._faire(action, [numero] + args, func(ok):
		if ok:
			jeu.sons.jouer("colons" if action == "reveiller" else "foret", -6.0)
		jeu.temps_ui = 1.0)

## Une couleur qui dit tout de suite si ça va : vert, ambre, brique.
static func couleur(part: float) -> Color:
	return Carte.SEVE if part >= 0.7 else (Carte.ORANGE if part >= 0.4 else Color(0.76, 0.22, 0.12))

static func teinter(g: ProgressBar, part: float) -> void:
	g.value = part
	(g.get_theme_stylebox("fill") as StyleBoxFlat).bg_color = couleur(part)

func afficher() -> void:
	var v: Village = jeu.eco.villages[numero]
	var b := v.besoins()
	for k in 4:
		_noms_besoins[k].text = BESOINS[k] + (" %d/%d" % [v.habitants, v.places()] if k == 2 else "")
		teinter(_besoins[k], b[k])
	var libres := v.sans_travail()
	for m in _metiers.size():
		var f := _metiers[m]
		f.nombre.text = str(v.postes[m])
		f.moins.disabled = v.postes[m] <= 0
		f.plus.disabled = libres <= 0
		f.rapport.text = COURTS[m] if v.postes[m] <= 0 or m == 2 else ("+%s savoir/min" % jeu._nombre(v.bras(4) * 4.0 * jeu.eco.societe.si("herbier", 1.5)) if m == 4 else "+%s %s/min" % [jeu._nombre(v.rapport(m)), "" if m == 0 else COURTS[m]])
	_libres.text = "%d sans travail" % libres if libres > 0 else "Tout le monde travaille"
	_libres.add_theme_color_override("font_color", Carte.BRIQUE if libres > 0 else Carte.DOUX)
	Carte.choisi(_equilibre, v.auto)
	_equilibre.disabled = v.auto
	_equilibre.text = "Équilibré" if v.auto else "Équilibrer"
	var refus: String = jeu.eco.refus_reveil(v, 1)
	for k in 2:
		_reveils[k].disabled = jeu.eco.refus_reveil(v, [1, 4][k]) != ""
	_aide.text = ("Réveiller : %s." % refus if refus != "" else
		"Le Semeur peut réveiller %d colons. %s" % [int(jeu.eco.capsules), "Il n'y a plus de maison : ils dormiraient sous la toile." if v.habitants >= v.places() else "Chacun mange et boit : regarde d'abord les réserves."])
