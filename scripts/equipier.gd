## Un autre joueur : son Pousse, à sa couleur, avec son nom, son eau et son véhicule.
class_name Equipier
extends Node3D

var id := 0
var corps := Pousse.new()
var monture := Vehicule.new()
var nom := Label3D.new()
var jet: MultiMeshInstance3D
var ici := Vector3.ZERO                  # dehors : la direction sur le globe
var regard := Vector3.FORWARD
var salle := Vector3.ZERO                # dedans : la place dans la pièce
var lieu := -1
var _force := 0.0
var _mat: ShaderMaterial
var _couleur := Color.TRANSPARENT

func preparer(jeu, numero: int) -> void:
	id = numero
	add_child(corps)
	add_child(monture)
	jet = jeu.jet.duplicate()
	_mat = jeu.mat_jet.duplicate()
	_mat.set_shader_parameter("yeux", 0.0)
	jet.material_override = _mat
	add_child(jet)
	nom.font_size = 60
	nom.outline_size = 18
	nom.pixel_size = 0.00062
	nom.fixed_size = true
	nom.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	nom.outline_modulate = Color(0.06, 0.05, 0.08, 0.8)
	add_child(nom)
	visible = false

## p : [lieu, position, regard, vitesse, jet, véhicule, eau] ; piece : l'intérieur où se trouve le joueur de cet ordinateur.
func animer(dt: float, p: Array, jeu, piece: Interieur) -> void:
	var c: Color = jeu.equipage.teinte(id)
	if c != _couleur:
		_couleur = c
		corps.peindre(c)
		nom.modulate = c.lerp(Color.WHITE, 0.45)
	nom.text = jeu.equipage.prenom(id)
	var ou: int = p[0]
	var change := ou != lieu
	if change:
		lieu = ou
		_couche(self, Interieur.COUCHE if ou in [Equipage.QG, Equipage.GARAGE, Equipage.PONT, Equipage.SALLE] else 1)
	var chez_moi: int = jeu.lieu()
	change = change or not visible           # il réapparaît : on repart de sa vraie place
	visible = ou == chez_moi and ou != Equipage.ABSENT
	if not visible:
		return
	var v: float = p[3]
	var sens: Vector3 = p[2]
	regard = regard.slerp(sens, minf(1.0, dt * 9.0)).normalized() if regard.dot(sens) > -0.98 and not change else sens
	if ou != Equipage.DEHORS:
		monture.visible = false
		jet.visible = false
		corps.assis = false
		var but: Vector3 = p[1]
		var allure := v if salle.distance_to(but) > 0.05 else 0.0
		salle = but if change or salle.distance_to(but) > 4.0 else salle.move_toward(but, maxf(v, 2.0) * 1.15 * dt)
		corps.transform = Transform3D(Basis(regard.cross(Vector3.UP), Vector3.UP, -regard).orthonormalized().scaled_local(Vector3.ONE * Pousse.TAILLE), piece.global_position + salle)
		corps.animer(dt, allure, 0.0, 1.0)
		nom.position = piece.global_position + salle + Vector3(0, 2.2, 0)
		return
	var d: Vector3 = p[1].normalized()
	var reste := Globe.distance(ici, d) if ici != Vector3.ZERO else 999.0
	if change or reste > 25.0:
		ici = d
	elif reste > 0.02:
		ici = Globe.avancer(ici, d - ici * ici.dot(d), minf(reste, maxf(maxf(v, 2.0), reste * 5.0) * dt))
	regard = (regard - ici * regard.dot(ici)).normalized()
	if not regard.is_finite() or regard.length() < 0.5:
		regard = Globe.tangente(ici)
	var b := Basis(regard.cross(ici), ici, -regard)
	var k: int = clampi(p[5], -1, Economie.VEHICULES.size() - 1)
	var assise := 0.0 if k < 0 else float(Economie.VEHICULES[k].assise)
	var sol := Globe.pose(ici, tirant(k)) + ici * clampf((p[1].length() - 1.0) * Globe.RAYON, 0.0, 6.0)      # la hauteur du saut voyage dans la longueur
	var roule := v if reste > 0.05 or v > 0.0 else 0.0
	if monture.modele != k:
		monture.choisir(k)
		_couche(monture, 1)
	monture.visible = k >= 0
	if k >= 0:
		if k < 9 and Globe.montagne(ici) > 0.0:
			b = Basis(Quaternion(ici, Globe.normale(ici))) * b
		monture.transform = Transform3D(b, sol)
		monture.animer(dt, roule, regard, Nature.nuit, jeu.eco.vie[Globe.case_de(ici)] < 0.4)
	corps.assis = k > 0
	corps.transform = Transform3D(b.scaled_local(Vector3.ONE * Pousse.TAILLE), sol + b.y * assise)
	corps.animer(dt, roule if k < 0 else 0.0, p[4] if k <= 0 else 0.0, p[6])
	nom.position = sol + ici * (assise + 2.2)
	_force = move_toward(_force, p[4], dt * 5.0)
	jet.visible = _force > 0.01
	if jet.visible:
		var r: float = jeu.eco.rayon_pour(k)
		_mat.set_shader_parameter("rayon", r)
		_mat.set_shader_parameter("devant", jeu.eco.devant_pour(k))
		_mat.set_shader_parameter("force", _force * clampf(0.3 + r * 0.1, 0.0, 1.0))
		_mat.set_shader_parameter("sol", assise)
		_mat.set_shader_parameter("bec", Vector3(0.44, 0.96, -0.86) if k <= 0 else Vector3(0, Economie.VEHICULES[k].bec.y - assise, -Economie.VEHICULES[k].bec.x))
		_mat.set_shader_parameter("penche", Vector2(Globe.montee(ici, regard.cross(ici), 2.0), Globe.montee(ici, regard, jeu.eco.devant_pour(k))) if b.y.dot(ici) > 0.99999 else Vector2.ZERO)
		jet.transform = Transform3D(b, sol + b.y * assise)

## De combien Pousse, ou son véhicule, s'enfonce dans l'eau d'un lac.
static func tirant(vehicule: int) -> float:
	return 0.80 if vehicule < 0 else (0.55 if vehicule < 8 else 0.0)

func _couche(n: Node, c: int) -> void:
	if n is VisualInstance3D:
		n.layers = c
	for e in n.get_children():
		_couche(e, c)
