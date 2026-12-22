## Photographie les modèles du jeu pour la tablette, l'établi et l'Arche : images/<nom>.png (fond transparent).
##   avec un écran et une carte graphique : godot --path . -s outils/images.gd -- <dossier de sortie>
extends SceneTree

const COTE := 112
const BETES := ["papillon", "abeille", "mesange", "lapin", "canard", "cerf", "renard", "raie"]
# nom de l'image -> modèles posés ensemble, puis de quel côté on regarde (tour, hauteur, en radians)
const SUJETS := {
	"puits": [["puits"], 0.7, 0.35], "arroseur": [["arroseur", "arroseur_tete"], 0.6, 0.35], "balise": [["balise"], 0.6, 0.3],
	"fleurs": [["fleurs"], 0.4, 0.45], "buisson": [["buisson"], 0.4, 0.3], "bouleau": [["bouleau"], 0.4, 0.1],
	"pommier": [["pommier"], 0.4, 0.1], "chene": [["chene"], 0.4, 0.1],
	"drone": [["drone"], 0.6, 0.45], "forestier": [["forestier"], 0.7, 0.3], "drone_jet": [["drone_helice"], 0.5, 0.8],
	"debit": [["pousse_lance"], 1.2, 0.3], "rayon": [["pousse_lance", "ronds"], 1.2, 0.5],
	"portee": [["arroseur", "arroseur_tete", "ronds"], 0.6, 0.45], "drone_zone": [["drone", "ronds"], 0.6, 0.5], "vitesse": [["pousse_jambe"], 0.8, 0.2], "rendement": [["pousse_germe"], 0.4, 0.2],
		"serre": [["int_serre"], 0.5, 0.35], "antenne": [["int_antenne"], 0.5, 0.3], "teleport": [["int_teleport"], 0.5, 0.4],
	"panneaux": [["panneaux"], 0.6, 0.4], "dome": [["qg5"], 0.5, 0.25], "recolte": [["recolte_1"], 0.5, 0.4], "village": [["maison"], 0.6, 0.3], "reservoir": [["pousse_corps"], 3.6, 0.2],
}

func _init() -> void:
	_tout.call_deferred()

func _tout() -> void:
	var ou: String = OS.get_cmdline_user_args()[0]
	for nom in SUJETS:
		var n := Node3D.new()
		var large := 0.0
		for m in SUJETS[nom][0]:
			if m == "ronds":                     # deux ronds d'eau au sol, autour du modèle
				for k in 2:
					var o := MeshInstance3D.new()
					var t := TorusMesh.new()
					t.outer_radius = large * (0.75 + 0.4 * k)
					t.inner_radius = t.outer_radius - large * 0.10
					t.rings = 64
					o.mesh = t
					o.scale.y = 0.3
					o.material_override = StandardMaterial3D.new()
					o.material_override.albedo_color = Color(0.30, 0.66, 0.95)
					o.material_override.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
					n.add_child(o)
					o.position.y = n.get_child(0).get_aabb().position.y
				continue
			var i := MeshInstance3D.new()
			i.mesh = _maille(m)
			if nom in Nature.ESPECES:
				for s in i.mesh.get_surface_count():
					i.set_surface_override_material(s, Nature.matiere(nom))
			large = maxf(large, maxf(i.mesh.get_aabb().size.x, i.mesh.get_aabb().size.z))
			if m == "arroseur_tete":
				i.position.y = 1.15
			n.add_child(i)
		await _photo(n, SUJETS[nom][1], SUJETS[nom][2], "%s/%s.png" % [ou, nom])
	for b in BETES:
		var i := MeshInstance3D.new()
		i.mesh = Nature.bete(b)
		var n := Node3D.new()
		n.add_child(i)
		await _photo(n, 0.8, 0.25, "%s/bete_%s.png" % [ou, b])
	quit()

func _maille(nom: String) -> ArrayMesh:
	if nom.begins_with("pousse_"):
		return Pousse._maille(nom.substr(7))
	var m := Nature.maille(nom, 0)
	if nom in Nature.ESPECES:
		return m
	m.surface_set_material(0, Nature.batisse_proche())
	if m.get_surface_count() > 1:
		m.surface_set_material(1, Nature.verre_proche())
	return m

func _photo(sujet: Node3D, tour: float, haut: float, chemin: String) -> void:
	var v := SubViewport.new()
	v.size = Vector2i(COTE, COTE) * 4
	v.own_world_3d = true
	v.transparent_bg = true
	v.msaa_3d = Viewport.MSAA_4X
	v.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	root.add_child(v)
	v.add_child(sujet)
	var boite := AABB()
	for i: MeshInstance3D in sujet.get_children():
		boite = i.transform * i.get_aabb() if boite.size == Vector3.ZERO else boite.merge(i.transform * i.get_aabb())
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_CLEAR_COLOR
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(1.0, 0.95, 0.9)
	env.environment.ambient_light_energy = 0.75
	v.add_child(env)
	var soleil := DirectionalLight3D.new()
	soleil.light_energy = 1.5
	soleil.rotation = Vector3(-0.8, tour + 0.7, 0)
	v.add_child(soleil)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = boite.size.length() * 1.3
	c.far = 500.0
	v.add_child(c)
	var vers := Vector3(sin(tour) * cos(haut), sin(haut), cos(tour) * cos(haut))
	c.look_at_from_position(boite.get_center() + vers * 60.0, boite.get_center())
	for k in 6:
		await process_frame
	var im := v.get_texture().get_image()
	var plein := im.get_used_rect()                 # on recadre au plus juste, puis au carré
	if plein.size.x < 2:
		print("VIDE ", chemin)
	else:
		var cote := int(maxi(plein.size.x, plein.size.y) * 1.06)
		var carre := Image.create_empty(cote, cote, false, im.get_format())
		carre.blit_rect(im, plein, Vector2i(cote - plein.size.x, cote - plein.size.y) / 2)
		carre.resize(COTE, COTE, Image.INTERPOLATE_LANCZOS)
		carre.save_png(chemin)
	v.queue_free()
