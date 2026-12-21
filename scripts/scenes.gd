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
	jeu.recit.voile = 1.0
	jeu.vie_montree = -1.0
	jeu.planete.onde_finie()
	jeu.sons.chanson(false)
	jeu._sauver()
	jeu._message("L'Arbre-Monde veille sur la planète : + 50 % de sève. Ta partie continue, aussi longtemps que tu veux. Merci d'avoir joué !", 14.0)

# --- L'accueil et les crédits ---------------------------------------------------------------------------------------------

## La planète du joueur tourne doucement à droite de l'image ; le Semeur passe devant.
func accueil() -> void:
	var haut := Globe.tangente(jeu.ici)
	var depart: Vector3 = jeu.ici
	jeu.semeur.visible = true
	jeu.recit.jouer([{"duree": 1e9, "bloque": true, "sans_bandes": true, "noir": [1.2, 0.0],
		"pendant": func(t: float, _u: float):
			var o := depart.rotated(haut, 0.25 + t * 0.012)
			var droite := -haut.cross(o).normalized()
			var devant := (droite * 0.02 - o).normalized()
			_placer_semeur(o * 980.0 + devant * 250.0 - droite * (8.0 - 22.0 * sin(t * 0.05)) + haut * (58.0 + 5.0 * sin(t * 0.23)), droite * 1.0 - o * 0.35 + haut * 0.06, haut, 1.35),
		"camera": func(t: float, _u: float) -> Array:
			var o := depart.rotated(haut, 0.25 + t * 0.012)
			return [o * 980.0, -haut.cross(o).normalized() * 265.0, haut, 700.0]}] as Array[Dictionary])
	jeu.recit.part = 1.0

func _placer_semeur(p: Vector3, vers: Vector3, haut: Vector3, taille: float) -> void:
	var z := vers.normalized()
	var x := haut.cross(z).normalized()
	jeu.semeur.transform = Transform3D(Basis(x, z.cross(x), z).scaled_local(Vector3.ONE * taille), p)

func credits() -> void:
	var haut := Globe.tangente(jeu.ici)
	var depart: Vector3 = jeu.ici
	jeu.recit.jouer([{"duree": 38.0, "generique": _generique(false), "noir": [0.6, 1.0], "attend": true,
		"camera": func(t: float, _u: float) -> Array:
			var o := depart.rotated(haut, 0.25 + t * 0.02)
			return [o * 980.0, -haut.cross(o).normalized() * 265.0, haut, 700.0]}] as Array[Dictionary], func(): jeu.montrer_accueil())
	jeu.recit.part = 1.0

# --- L'ouverture -------------------------------------------------------------------------------------------------------------

func ouverture() -> void:
	var b := Economie.BASE
	var d := Globe.avancer(b, Vector3(1, 0, 0.6), 230.0)          # par où arrive le Semeur
	var haut := Globe.tangente(d)
	var cote := haut.cross(d).normalized()
	var p := d * 1500.0
	var sol := Anciens.face_a(b, Globe.avancer(b, Vector3.BACK, 50.0))
	var qg: Node3D = jeu.batisse_qg
	var pose := qg.position
	jeu.sons.composer()
	jeu.sons.chanson(true)
	jeu.pousse.visible = false
	jeu.ecran.visible = false
	jeu.semeur.visible = true
	var vole := func(t: float, _u: float): _placer_semeur(p - d * t * 2.0, -d, haut, 1.0)
	var plans: Array[Dictionary] = []
	plans.append({"duree": 13.0, "noir": [2.2, 0.0], "pendant": vole,
		"camera": func(t: float, u: float) -> Array:
			var ou := p - d * t * 2.0
			return [ou + cote * lerpf(44.0, 58.0, u) + haut * lerpf(3.0, 14.0, u) + d * lerpf(-26.0, 8.0, u), ou - d * lerpf(14.0, 2.0, u) + haut * 2.0, haut, 700.0],
		"paroles": [[1.6, 6.6, "", "Depuis trois cents ans, le Semeur traverse la nuit."], [7.4, 12.6, "", "À son bord, des milliers de colons endormis, et un tout petit jardinier."]]})
	plans.append({"duree": 11.0, "pendant": func(t: float, u: float): vole.call(13.0 + t, u),
		"camera": func(t: float, u: float) -> Array:
			var ou := p - d * (13.0 + t) * 2.0
			var g := lerpf(0.75, 0.12, smoothstep(0.0, 1.0, u))
			return [ou + (d * cos(g) + cote * sin(g)) * 92.0 + haut * 27.0, ou.lerp(Vector3.ZERO, 0.075 * smoothstep(0.0, 0.8, u)), haut, 700.0],
		"paroles": [[0.8, 5.0, "", "On leur avait promis une planète verte."], [6.0, 10.8, "", "Ils sont arrivés trop tard."]]})
	plans.append({"duree": 11.0, "debut": func(): jeu.semeur.visible = false,
		"camera": func(_t: float, u: float) -> Array:
			var o := d.rotated(haut, 0.5 - 0.35 * u)
			return [o * lerpf(760.0, 560.0, u), haut.cross(o) * 90.0 * u, haut, 500.0],
		"paroles": [[0.6, 4.8, "", "La cendre avait tout recouvert."], [5.4, 10.6, "", "Et le Semeur n'avait plus assez d'énergie pour repartir."]]})
	# La capsule tombe en biais, en feu. Le campement se déploie dans le nuage du choc.
	var chute := 6.2
	var biais := (b + Vector3(-0.75, 0, -0.35)).normalized()
	var capsule := Vaisseau.new()
	capsule.camp.visible = false
	capsule._ouvrir(0.0)
	capsule._deplier(0.0)
	capsule.visible = false
	jeu.add_child(capsule)
	_allumer(capsule)
	var ou_capsule := func(t: float) -> Vector3: return pose + biais * 215.0 * pow(maxf(0.0, 1.0 - t / chute), 1.2)
	var tomber := func(t: float, _u: float):
		capsule.transform = Transform3D(Planete.repere(b).rotated(b.cross(biais).normalized(), b.angle_to(biais)) * Basis(Vector3.UP, t * 1.3), ou_capsule.call(t))
	var coupe := 3.9                         # on la suit dans le ciel, puis on l'attend au sol
	var flanc := biais.cross(b).normalized()
	plans.append({"duree": coupe, "noir": [0.7, 0.0], "debut": func():
			qg.visible = false
			capsule.visible = true,
		"pendant": tomber,
		"camera": func(t: float, u: float) -> Array:
			var q: Vector3 = ou_capsule.call(t)
			var tremble := (flanc.cross(biais) * sin(t * 47.0) + b * cos(t * 39.0)) * 0.10
			return [q + flanc * lerpf(34.0, 26.0, u) - biais * lerpf(4.0, 9.0, u) + tremble, q + biais * 8.0, b, 22.0],
		"paroles": [[0.4, 3.8, "", "Alors, il a lâché une capsule. Une seule."]]})
	plans.append({"duree": 10.0 - coupe,
		"pendant": func(t0: float, _u: float):
			var t := t0 + coupe
			tomber.call(t, 0.0)
			if t >= chute and capsule.visible:
				capsule.visible = false
				qg.visible = true
				jeu._eclats(b)
				jeu._eclats(Globe.avancer(b, Vector3.RIGHT, 1.5))
				_poussiere(b)
				jeu.sons.jouer("casse", 0.0)
				jeu.sons.chanson(false),
		"camera": func(t0: float, _u: float) -> Array:
			var t := t0 + coupe
			var choc := 0.55 * exp(-(t - chute) * 3.0) if t >= chute else 0.0
			var bouge := Vector3(sin(t * 61.0), cos(t * 53.0), 0) * choc
			return [sol * (Vector3(9.0, 2.0, 20.0) + bouge), pose.lerp(ou_capsule.call(t), 0.94) + b * 1.8, b, 22.0]})
	var vers := Vector3.BACK
	plans.append({"duree": 11.5, "debut": func():
			qg.visible = true
			jeu.pousse.visible = true,
		"pendant": func(t: float, _u: float):
			var m := lerpf(3.3, 7.0, smoothstep(0.4, 3.8, t))
			var lieu := Globe.avancer(b, vers, m)
			jeu.pied_force = Globe.point(lieu)
			jeu.allure_forcee = 1.4 if t > 0.6 and t < 3.5 else 0.0
			jeu.regard = (vers - lieu * vers.dot(lieu)).normalized()
			if t > 8.0 and not jeu.has_meta("salut"):
				jeu.set_meta("salut", true)
				jeu.pousse._joie = 2.5
				jeu.sons.jouer("foret", -8.0),
		"camera": func(_t: float, u: float) -> Array:
			var e := smoothstep(0.0, 1.0, u)
			return [sol * Vector3(lerpf(3.4, -1.8, e), lerpf(1.2, 1.7, e), lerpf(13.0, 11.7, e)), sol * Vector3(0, lerpf(1.1, 1.0, e), lerpf(5.0, 7.0, smoothstep(0.0, 0.4, u))), b, 20.0],
		"paroles": [[3.4, 6.4, SEMEUR, "Pousse ? Tu m'entends ?"], [7.0, 11.2, SEMEUR, "Tu as un arrosoir et tout ton temps. Réveille-la."]]})
	jeu.recit.jouer(plans, func():
		qg.visible = true
		capsule.queue_free()
		jeu.pousse.visible = true
		jeu.ecran.visible = true
		jeu.semeur.visible = false
		jeu.pied_force = Vector3.ZERO
		jeu.allure_forcee = 0.0
		jeu.ici = Globe.avancer(b, vers, 7.0)
		jeu.avant = Vector3.FORWARD
		jeu.zoom = 20.0
		jeu.zoom_voulu = 20.0
		jeu.sons.chanson(false)
		if jeu.recit.part <= 0.0:            # passée avec Échap
			jeu.regard = Vector3.FORWARD
			jeu.recit.voile = 0.8
		jeu.commencer())
	jeu.recit.part = 1.0

## Le feu de la rentrée dans l'air, au-dessus de la capsule qui tombe.
func _allumer(qui: Node3D) -> void:
	var f := Node3D.new()
	f.name = "Feu"
	for k in 3:
		var c := CylinderMesh.new()          # posé à l'envers : la pointe vers le ciel
		c.top_radius = 2.9 - 0.7 * k
		c.bottom_radius = 0.15
		c.height = [13.0, 21.0, 30.0][k]
		c.rings = 12
		c.cap_top = false
		c.cap_bottom = false
		var feu := ShaderMaterial.new()
		feu.shader = preload("res://shaders/rentree.gdshader")
		feu.set_shader_parameter("long", c.height)
		c.material = feu
		var n := MeshInstance3D.new()
		n.mesh = c
		n.rotation.x = PI
		n.position.y = 0.6 + c.height * 0.5
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		f.add_child(n)
	qui.add_child(f)

## Le nuage de cendre soulevé par le choc.
func _poussiere(d: Vector3) -> void:
	var v := Vaisseau.new()                  # il sait déjà faire de beaux nuages
	var n := CPUParticles3D.new()
	v._fumer(n, 110, 2.7, 3.4, Color(0.55, 0.50, 0.46, 0.60))
	v.free()
	n.one_shot = true
	n.explosiveness = 0.95
	n.emission_shape = CPUParticles3D.EMISSION_SHAPE_RING
	n.emission_ring_axis = Vector3.UP
	n.emission_ring_radius = 3.0
	n.emission_ring_inner_radius = 1.0
	n.emission_ring_height = 0.6
	n.direction = Vector3.UP
	n.spread = 85.0
	n.initial_velocity_min = 2.0
	n.initial_velocity_max = 8.0
	n.damping_min = 1.5
	n.damping_max = 3.0
	jeu.add_child(n)
	n.transform = Transform3D(Planete.repere(d), Globe.point(d) + d * 0.6)
	n.emitting = true
	n.finished.connect(n.queue_free)

func _generique(partie := true) -> String:
	var e: Economie = jeu.eco
	var minutes := int(e.histoire.temps_de_jeu / 60.0)
	@warning_ignore("integer_division")
	var duree := "%d h %02d" % [minutes / 60, minutes % 60]
	var t := "[font_size=54][color=#ffe0a0]Bloomfall[/color][/font_size]\n\n"
	for l in [["Une idée et une direction de", "CEEP3"], ["Studio", "CEEP3 Studio"], ["Conception, code, sons, planète, robots, animaux et villages", "le studio, avec Claude"],
			["Arbres, buissons et rochers", "Quaternius, « Stylized Nature MegaKit »"], ["Silhouette et gestes des colons", "Quaternius"], ["Pierre des murs", "Quaternius, « Medieval Village MegaKit »"],
			["Grain du sol", "ambientCG"], ["Moteur", "Godot Engine"]]:
		t += "[color=#9fd8c8]%s[/color]\n[font_size=26]%s[/font_size]\n\n" % l
	if not partie:
		return t + "\n[font_size=26]Merci de jouer.[/font_size]"
	t += "\n[font_size=34][color=#ffe0a0]Ta planète[/color][/font_size]\n\n"
	for l in [["Temps passé à jardiner", duree], ["Plantes", str(e.plantes.size())], ["Espèces de retour", str(e.arche.relachees())], ["Villages", str(e.villages.size())], ["Habitants", str(e.population())], ["Sève récoltée", jeu._nombre(e.total_seve)]]:
		t += "[color=#9fd8c8]%s[/color]\n[font_size=26]%s[/font_size]\n\n" % l
	return t + "\n\n[font_size=26]Et à tous ceux qui arrosent quand même :\nmerci.[/font_size]"
