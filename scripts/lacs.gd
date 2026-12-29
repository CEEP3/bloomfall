## L'eau des lacs dégelés, et ce qui y vit : nénuphars, roseaux, poissons. La forme des cuvettes est dans Globe,
## les règles (quand la glace cède, qui peut y puiser) dans Economie.
class_name Lacs
extends Node3D

const POISSONS := 18
const REMPLIR := 9.0                     # secondes pour qu'une cuvette se remplisse

var jeu
var _nappes := {}                        # lac -> [l'eau, sa matière, nénuphars, roseaux, secondes depuis le dégel]
var _poissons := MultiMesh.new()
var _bond := 0.0                         # un poisson saute de temps en temps
var _t := 0.0
static var _eau: Shader = preload("res://shaders/lac.gdshader")

func preparer(j) -> void:
	jeu = j
	_poissons.transform_format = MultiMesh.TRANSFORM_3D
	_poissons.mesh = Formes.fondre([[Formes.boule(0.085, 0.62, 8, 6), Color(0.93, 0.47, 0.18), Vector3.ZERO, Vector3(90, 0, 0)],
		[Formes.boule(0.05, 0.5, 6, 4), Color(0.98, 0.90, 0.80), Vector3(0, 0.05, -0.04), Vector3(90, 0, 0)],
		[Formes.cylindre(0.0, 0.13, 0.22, 3), Color(0.86, 0.36, 0.14), Vector3(0, 0, 0.36), Vector3(-90, 0, 0)]])
	_poissons.instance_count = POISSONS
	_poissons.visible_instance_count = 0
	var n := MultiMeshInstance3D.new()
	n.multimesh = _poissons
	n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	for l in Globe.ouverts:
		ouvrir(l, REMPLIR * 30.0)

## Le lac apparaît. `age` : depuis combien de secondes la glace a cédé (0 = à l'instant, la cuvette se remplit).
func ouvrir(l: Array, age := 0.0) -> void:
	if _nappes.has(l[0]):
		return
	var m := ShaderMaterial.new()
	m.shader = _eau
	m.set_shader_parameter("grain", get_parent()._grain)
	if jeu:
		m.set_shader_parameter("miroir", jeu.rendu._miroir.get_texture())
	m.set_shader_parameter("centre", l[0] * (Globe.RAYON + l[2]))
	var n := MeshInstance3D.new()
	n.mesh = _nappe(l)
	n.material_override = m
	n.layers = Rendu.SOL                 # pas dans son propre miroir
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	var alea := RandomNumberGenerator.new()
	alea.seed = hash(l[0])
	var feuille := Formes.fondre([[Formes.cylindre(0.42, 0.40, 0.03, 9), Color(0.24, 0.50, 0.18), Vector3.ZERO], [Formes.cylindre(0.20, 0.20, 0.03, 7), Color(0.34, 0.60, 0.24), Vector3(0.52, 0.0, 0.30)],
		[Formes.boule(0.10, 0.16, 7, 4), Color(0.98, 0.78, 0.88), Vector3(0.05, 0.07, 0.05)], [Formes.boule(0.05, 0.10, 6, 3), Color(1.0, 0.85, 0.35), Vector3(0.05, 0.14, 0.05)]])
	var tiges := []
	for k in 7:
		var p := Vector3(cos(k * 2.4), 0, sin(k * 2.4)) * (0.07 * k)
		var h := 1.15 + 0.13 * (k * 3 % 5)
		tiges.append([Formes.cylindre(0.012, 0.028, h, 4), Color(0.36, 0.52, 0.20), p + Vector3(0, h * 0.5, 0), Vector3(4.0 * (k % 3 - 1), 0, 5.0 * (k % 2))])
		if k % 2 == 0:
			tiges.append([Formes.cylindre(0.045, 0.045, 0.24, 6), Color(0.36, 0.20, 0.11), p + Vector3(0, h + 0.02, 0)])
	var poses := [[], []]
	for k in 260:
		var d := Globe.avancer(l[0], Globe.tangente(l[0]).rotated(l[0], alea.randf() * TAU), l[1] * 1.15 * sqrt(alea.randf()))
		var fond: float = l[2] - Globe.hauteur(d)
		var angle := alea.randf() * TAU
		if fond > 0.35 and fond < 1.3 and poses[0].size() < 26 and alea.randf() < 0.55:
			poses[0].append(Transform3D(Planete.repere(d, angle).scaled_local(Vector3.ONE * alea.randf_range(0.8, 1.5)), d * (Globe.RAYON + l[2] + 0.015)))
		elif fond > -0.12 and fond < 0.5 and poses[1].size() < 40:
			poses[1].append(Transform3D(Planete.repere(d, angle).scaled_local(Vector3.ONE * alea.randf_range(0.8, 1.35)), Globe.point(d) - d * 0.05))
	_nappes[l[0]] = [n, m, _semer(feuille, poses[0]), _semer(Formes.fondre(tiges), poses[1]), age, l]

func _semer(maille: Mesh, poses: Array) -> MultiMeshInstance3D:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = maille
	mm.instance_count = poses.size()
	for k in poses.size():
		mm.set_instance_transform(k, poses[k])
	var n := MultiMeshInstance3D.new()
	n.multimesh = mm
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(n)
	return n

## La surface : un disque qui suit le rond de la planète et le bord de la cuvette. La profondeur est rangée dans la couleur.
func _nappe(l: Array) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tours := 9
	var cotes := 48
	var t := Globe.tangente(l[0])
	for r in tours + 1:
		for c in cotes:
			var vers := t.rotated(l[0], c * TAU / cotes)
			var bord := Globe.bord_lac(l, Globe.avancer(l[0], vers, l[1]))
			var d := Globe.avancer(l[0], vers, bord * 1.04 * r / tours) if r > 0 else l[0] as Vector3
			st.set_color(Color(clampf((l[2] - Globe.hauteur(d)) / 2.5, 0.0, 1.0), 0, 0))
			st.set_normal(d)
			st.set_uv(Vector2(d.dot(t), d.dot(l[0].cross(t))) * Globe.RAYON * 0.01)
			st.add_vertex(d * (Globe.RAYON + l[2]))
	for r in tours:
		for c in cotes:
			var a := r * cotes + c
			var b := r * cotes + (c + 1) % cotes
			for i in [a, b, a + cotes, b, b + cotes, a + cotes]:
				st.add_index(i)
	return st.commit()

func animer(dt: float, ici: Vector3, pres: bool) -> void:
	_t += dt
	var proche := []
	for e in _nappes.values():
		var l: Array = e[5]
		var loin: float = Globe.distance(ici, l[0])
		var vu: bool = not pres or loin < 260.0
		e[0].visible = vu
		e[2].visible = pres and loin < 90.0
		e[3].visible = e[2].visible
		if e[4] < 90.0:
			e[4] += dt
			var plein := smoothstep(0.0, REMPLIR, e[4])
			l[4] = l[2] - Globe.PROFONDEUR * l[1] * (1.0 - plein)
			e[0].position = l[0] * (l[4] - l[2])
			e[1].set_shader_parameter("glacons", 1.0 - smoothstep(6.0, 45.0, e[4]))
			var pousse := smoothstep(20.0, 90.0, e[4])
			e[2].multimesh.visible_instance_count = int(e[2].multimesh.instance_count * pousse)
			e[3].multimesh.visible_instance_count = int(e[3].multimesh.instance_count * pousse)
		elif e[4] < 1000.0:
			e[4] = 1000.0
			l[4] = l[2]
			e[0].position = Vector3.ZERO
			e[1].set_shader_parameter("glacons", 0.0)
			e[2].multimesh.visible_instance_count = -1
			e[3].multimesh.visible_instance_count = -1
		e[1].set_shader_parameter("miroir_force", jeu.rendu._force_miroir if jeu and loin < l[1] + 32.0 else 0.0)
		if vu and loin < l[1] + 45.0 and (proche.is_empty() or loin < proche[0]):
			proche = [loin, l, e[4]]
	_animer_poissons(dt, proche if pres else [])

## Les poissons du lac le plus proche. Ils viennent quand la planète commence à vivre.
func _animer_poissons(dt: float, proche: Array) -> void:
	if proche.is_empty() or proche[2] < 60.0 or jeu == null or jeu.eco.planete_vivante() < 0.03:
		_poissons.visible_instance_count = 0
		return
	_bond += dt
	if _bond > 7.0:
		_bond = -1.1
	_poissons.visible_instance_count = POISSONS
	for k in POISSONS:
		var a := _nage(proche[1], k, _t)
		var b := _nage(proche[1], k, _t + 0.12)
		if k == int(_t / 8.1) % POISSONS and _bond < 0.0:      # hop, hors de l'eau
			a += a.normalized() * (sin(-_bond / 1.1 * PI) * 1.5)
			b += b.normalized() * (sin(maxf(0.0, -_bond - 0.12) / 1.1 * PI) * 1.5)
		var haut := a.normalized()
		var arriere := (a - b).normalized()
		var x := haut.cross(arriere).normalized()
		_poissons.set_instance_transform(k, Transform3D(Basis(x, arriere.cross(x), arriere).rotated(haut, sin(_t * 9.0 + k) * 0.16).scaled_local(Vector3.ONE * (0.8 + 0.5 * fposmod(k * 0.618, 1.0))), a))

func _nage(l: Array, k: int, t: float) -> Vector3:
	var v: float = t * (0.10 + 0.05 * fposmod(k * 0.37, 1.0)) * 12.0 / l[1]
	var tg := Globe.tangente(l[0])
	var r: float = l[1] * 0.62
	var p: Vector3 = (tg * sin(v + k * 1.7) + l[0].cross(tg) * cos(v * 1.31 + k * 2.3)) * (r * (0.45 + 0.5 * fposmod(k * 0.23, 1.0)))
	var d: Vector3 = (l[0] * Globe.RAYON + p).normalized()
	return d * (Globe.RAYON + maxf(l[4] - 0.28 - 0.5 * fposmod(k * 0.71, 1.0), Globe.hauteur(d) + 0.12))
