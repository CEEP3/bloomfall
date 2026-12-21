## Le texte et la mise en scène : ce que raconte chaque vestige, et la fin du jeu.
class_name Scenes
extends RefCounted

const SEMEUR := "Le Semeur"
const ANCIEN := "Un ancien jardinier"

var jeu                                  # main.gd
var _ici_avant := Vector3.ZERO
var _source := Vector3.UP
var _cote := Vector3.RIGHT

func _duree(t: String) -> float: return 2.6 + t.length() * 0.062

# --- Un vestige se souvient -------------------------------------------------------------------------------------------

func vestige(k: int) -> void:
	var h: Histoire = jeu.eco.histoire
	var nouveau := not h.trouve(k)
	var s := h.souvenir(k)
	h.ecouter(k)
	var a: Anciens = jeu.anciens
	var plans: Array[Dictionary] = []
	var haut: Vector3 = h.vestiges[k]
	var recul := 15.5 if k == Histoire.GARDIEN else 14.6
	var vise := Vector3(0.6, 4.0 if k == Histoire.GARDIEN else 2.7, 0.8)
	var pages: Array = Histoire.SOUVENIRS[s]
	for i in pages.size() + (1 if nouveau else 0):
		var texte: String = pages[i] if i < pages.size() else Histoire.REPONSES[s]
		var qui := (ANCIEN if k != Histoire.GARDIEN else "Le Gardien") if i < pages.size() else SEMEUR
		var g0 := 1.02 - 0.20 * i
		plans.append({"duree": _duree(texte), "attend": true, "paroles": [[0.25, 99.0, qui, texte]],
			"camera": func(t: float, _u: float) -> Array:
				var g := g0 - 0.20 * minf(1.0, t / _duree(texte))
				return [a.au_vestige(k, Vector3(cos(g) * recul, 4.6, sin(g) * recul)), a.au_vestige(k, vise), haut, -1.0]})
	a.apparaitre(k)
	jeu.regard = (haut - jeu.ici * haut.dot(jeu.ici)).normalized()
	jeu.sons.jouer("decouverte" if s < 4 else "colons", -8.0)
	jeu.recit.jouer(plans, func():
		a.apparaitre(-1)
		if nouveau:
			var suite := "\nLes villages ont choisi où bâtir le grand jardin : suis la flèche." if k == Histoire.GARDIEN else ""
			jeu._message("%s : + %d pièces.%s" % [Histoire.NOMS[k], Histoire.CADEAU, suite], 9.0)
			a.placer_jardin()
			jeu._sauver())

# --- La fin --------------------------------------------------------------------------------------------------------------

func fin() -> void:
	var h: Histoire = jeu.eco.histoire
	var a: Anciens = jeu.anciens
	var haut := h.jardin
	_source = haut
	_ici_avant = jeu.ici
	_cote = Globe.tangente(haut)
	a.fete = true
	a.joie = 0.0
	jeu.sons.chanson(true)
	var plans: Array[Dictionary] = []
	plans.append({"duree": 9.0, "debut": func():
			jeu.ici = a.au_jardin(Vector3(0, 0, 2.3)).normalized()
			jeu.pied_force = a.au_jardin(Vector3(0, 1.92, 2.3))
			jeu.regard = (haut - jeu.ici * haut.dot(jeu.ici)).normalized(),
		"pendant": func(t: float, _u: float):
			if t > 3.6 and jeu.pied_force != Vector3.ZERO and not jeu.get_meta("plante", false):
				jeu.set_meta("plante", true)
				jeu.pousse.planter()
				jeu.sons.jouer("plante", -8.0),
		"camera": func(_t: float, u: float) -> Array:
			var g := 0.95 - 0.35 * u
			var r := lerpf(12.5, 7.0, smoothstep(0.0, 0.8, u))
			return [a.au_jardin(Vector3(cos(g) * r, lerpf(5.4, 3.6, u), sin(g) * r)), a.au_jardin(Vector3(0, 2.4, 0.9)), haut, 20.0],
		"paroles": [[0.6, 4.4, SEMEUR, "Tous les villages sont là. Vas-y, Pousse."], [5.0, 8.8, SEMEUR, "Regarde-la pour eux."]]})
	plans.append({"duree": 24.0, "debut": func():
			jeu.pied_force = Vector3.ZERO
			jeu.ici = a.au_jardin(Vector3(0, 0, 15.0)).normalized()
			jeu.regard = (haut - jeu.ici * haut.dot(jeu.ici)).normalized()
			if a.arbre == null:
				a._planter_arbre()
			a.pousse_arbre = 0.0,
		"pendant": func(t: float, u: float):
			a.pousse_arbre = 0.05 * smoothstep(0.0, 3.0, t) + 0.95 * smoothstep(0.16, 0.95, u)
			a.joie = smoothstep(4.0, 9.0, t),
		"camera": func(_t: float, u: float) -> Array:
			var e := smoothstep(0.03, 0.86, u)
			var g := 0.60 + 0.9 * e
			var r := lerpf(7.0, 128.0, e)
			return [a.au_jardin(Vector3(cos(g) * r, lerpf(3.6, 9.0, e), sin(g) * r)), a.au_jardin(Vector3(0, lerpf(2.4, 43.0, e), 0)), haut, 26.0],
		"paroles": [[9.0, 14.5, SEMEUR, "Il pousse… Il pousse jusqu'au ciel !"], [17.0, 23.0, SEMEUR, "Trois cents ans de voyage pour voir ça."]]})
	plans.append({"duree": 19.0, "pendant": func(_t: float, u: float):
			a.pousse_arbre = 1.0
			a.geant = 1.0 + 0.9 * smoothstep(0.2, 0.7, u)
			_verdir(smoothstep(0.24, 1.0, u)),
		"camera": func(_t: float, u: float) -> Array:
			var e := smoothstep(0.0, 0.62, u)
			var loin := lerpf(108.0, 900.0, e * e)
			var g := lerpf(1.5, 1.15, e)
			var oeil := a.au_jardin(Vector3(cos(g) * 128.0, 9.0, sin(g) * 128.0))
			return [oeil.lerp(_orbite(0.0, 1230.0), e * e * (1.0 if e > 0.0 else 0.0)), a.au_jardin(Vector3(0, 43, 0)).lerp(haut * 118.0, smoothstep(0.0, 1.0, e)), haut, loin if e > 0.02 else 26.0],
		"paroles": [[9.0, 16.0, SEMEUR, "La planète entière… Pousse, regarde. Elle respire."]]})
	plans.append({"duree": 16.0, "camera": func(_t: float, u: float) -> Array:
			return [_orbite(u * 0.35, lerpf(1230.0, 1080.0, u)), haut * lerpf(118.0, 150.0, u), haut, 700.0],
		"pendant": func(_t: float, _u: float): _verdir(1.0),
		"paroles": [[1.0, 7.0, ANCIEN + ", il y a très longtemps", "À ceux qui viendront après :"], [7.2, 14.0, ANCIEN + ", il y a très longtemps", "merci d'être venus."]]})
	plans.append({"duree": 62.0, "generique": _generique(), "debut": func(): _eveiller(),
		"camera": func(t: float, u: float) -> Array:
			var o := _orbite(0.35 + t * 0.022, lerpf(1080.0, 1160.0, smoothstep(0.0, 0.1, u)))
			return [o, haut * lerpf(150.0, 112.0, smoothstep(0.0, 0.1, u)) + o.cross(haut).normalized() * 250.0 * smoothstep(0.0, 0.1, u), haut, 700.0]})
	plans.append({"duree": 23.0, "noir": [0.0, 2.4], "debut": func(): jeu.sons.chanson(false),
		"camera": func(t: float, u: float) -> Array:
			var o := _orbite(0.35 + (62.0 + t) * 0.022, lerpf(1160.0, 940.0, u))
			return [o, haut * lerpf(112.0, 215.0, smoothstep(0.0, 0.8, u)) + o.cross(haut).normalized() * 250.0 * (1.0 - smoothstep(0.0, 0.3, u)), haut, 700.0],
		"paroles": [[1.5, 6.0, SEMEUR, "Pousse ? L'Arbre-Monde reçoit quelque chose. Une voix, très loin d'ici."],
			[7.5, 14.5, "Une autre planète", "Nous voyons votre arbre. Ici aussi, la cendre est tombée."],
			[16.0, 22.0, "", "À suivre."]]})
	jeu.recit.jouer(plans, _apres)

## Un point de vue dans l'espace : l'arbre se dresse au bord de la planète.
func _orbite(angle: float, r: float) -> Vector3:
	return _source.rotated(_cote, 1.12).rotated(_source, angle) * r

func _verdir(u: float) -> void:
	jeu.planete.onde(_source, lerpf(1.0, -1.1, u) if u > 0.0 else 2.0)
	jeu.vie_montree = lerpf(clampf(jeu.eco.planete_vivante() * 3.0, 0.0, 1.0), 1.0, u)

func _eveiller() -> void:
	if not jeu.has_meta("eveillee"):
		jeu.set_meta("eveillee", true)
		jeu.eco.eveiller()

## Terminé ou passé avec Échap : tout est en place, et la partie continue.
func _apres() -> void:
	var a: Anciens = jeu.anciens
	_eveiller()
	jeu.pied_force = Vector3.ZERO
	a.fete = false
	a.pousse_arbre = -1.0
	a.geant = 1.0
	a.placer_jardin()
	jeu.ici = _ici_avant
	jeu.avant = (_source - jeu.ici * _source.dot(jeu.ici)).normalized()
	jeu.regard = jeu.avant
	jeu.zoom = 34.0
	jeu.zoom_voulu = 34.0
	jeu.inclinaison = 74.0
	jeu.recit.part = 0.0
	jeu.vie_montree = -1.0
	jeu.planete.onde_finie()
	jeu.sons.chanson(false)
	jeu._sauver()
	jeu._message("L'Arbre-Monde veille sur la planète : + 50 % de sève. Ta partie continue, aussi longtemps que tu veux. Merci d'avoir joué !", 14.0)

func _generique() -> String:
	var e: Economie = jeu.eco
	var minutes := int(e.histoire.temps_de_jeu / 60.0)
	@warning_ignore("integer_division")
	var duree := "%d h %02d" % [minutes / 60, minutes % 60]
	var t := "[font_size=54][color=#ffe0a0]Bloomfall[/color][/font_size]\n\n"
	for l in [["Une idée et une direction de", "CEEP3"], ["Studio", "CEEP3 Studio"], ["Conception, code, sons, planète, robots, animaux et villages", "le studio, avec Claude"],
			["Arbres, buissons et rochers", "Quaternius, « Stylized Nature MegaKit »"], ["Silhouette et gestes des colons", "Quaternius"], ["Pierre des murs", "Quaternius, « Medieval Village MegaKit »"],
			["Grain du sol", "ambientCG"], ["Moteur", "Godot Engine"]]:
		t += "[color=#9fd8c8]%s[/color]\n[font_size=26]%s[/font_size]\n\n" % l
	t += "\n[font_size=34][color=#ffe0a0]Ta planète[/color][/font_size]\n\n"
	for l in [["Temps passé à jardiner", duree], ["Plantes", str(e.plantes.size())], ["Espèces de retour", str(e.arche.relachees())], ["Villages", str(e.villages.size())], ["Habitants", str(e.population())], ["Sève récoltée", jeu._nombre(e.total_seve)]]:
		t += "[color=#9fd8c8]%s[/color]\n[font_size=26]%s[/font_size]\n\n" % l
	return t + "\n\n[font_size=26]Et à tous ceux qui arrosent quand même :\nmerci.[/font_size]"
