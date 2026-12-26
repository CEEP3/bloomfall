## Carte postale du jardin : fabrication, taille, relecture, refus des cartes abîmées, image.
## docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/jardin.gd -- /cap/jardin.png
extends SceneTree

var _echecs := 0

func _init() -> void:
	var eco := Economie.new()
	for c in Globe.autour(Economie.BASE, 120.0):
		eco.vie[c] = 1.0
	for c in Globe.autour(Economie.BASE.rotated(Vector3.RIGHT, 0.9), 50.0):
		eco.vie[c] = 0.4
	var t := Time.get_ticks_msec()
	var carte := Jardin.carte(eco, "  Aube\navec un nom bien trop long pour une carte  ")
	var duree := Time.get_ticks_msec() - t
	var texte := JSON.stringify(carte)
	_dire(texte.length() < 8000, "carte de %d caractères en %d ms, planète %.2f %%" % [texte.length(), duree, carte.vie * 100.0])
	_dire(carte.jardinier.length() <= Jardin.MAX_TEXTE and not "\n" in carte.jardinier, "nom nettoyé : « %s »" % carte.jardinier)
	var relue := Jardin.valide(JSON.parse_string(texte))
	_dire(not relue.is_empty() and is_equal_approx(relue.vie, carte.vie), "relue après JSON")
	var octets := Jardin.lire_carte(relue)
	_dire(Jardin.vie_en(octets, Economie.BASE) > 0.95, "la base est verte (%.2f)" % Jardin.vie_en(octets, Economie.BASE))
	_dire(Jardin.vie_en(octets, -Economie.BASE) < 0.01, "l'autre côté est gris")
	var tache := Jardin.vie_en(octets, Economie.BASE.rotated(Vector3.RIGHT, 0.9))
	_dire(tache > 0.3 and tache < 0.5, "la tache à moitié arrosée (%.2f)" % tache)
	# Cartes abîmées ou trafiquées : toujours refusées, jamais de plantage.
	var mauvaises := [null, "texte", {}, {"version": 99, "carte": carte.carte}, {"version": 1, "carte": "%%%"},
		{"version": 1, "carte": Marshalls.raw_to_base64("bonjour".to_utf8_buffer())},
		{"version": 1, "carte": carte.carte.repeat(10)}, {"version": 1, "carte": 42}]
	_dire(mauvaises.all(func(m): return Jardin.valide(m).is_empty()), "%d cartes abîmées refusées" % mauvaises.size())
	var bizarre := carte.duplicate()
	bizarre.vie = 7.0
	bizarre.plantes = "beaucoup"
	bizarre.villages = [{"nom": 3, "rang": 99, "habitants": -5}, "x"]
	var propre := Jardin.valide(bizarre)
	_dire(propre.vie == 1.0 and propre.plantes == 0 and propre.villages.size() == 1 and propre.villages[0].rang == 3 and propre.villages[0].habitants == 0, "valeurs folles remises dans les bornes")
	t = Time.get_ticks_msec()
	var img := Jardin.image(relue)
	print("image en %d ms" % (Time.get_ticks_msec() - t))
	var args := OS.get_cmdline_user_args()
	if not args.is_empty():
		img.save_png(args[0])
		print("image : ", args[0])
	_dire(img.get_pixel(96, 96).g > img.get_pixel(96, 96).r, "le milieu de l'image est vert")
	# Visite en 3D : arbres seulement sur le vert, toujours les mêmes ; villages lisibles.
	var lieux := Jardin.bosquets(octets, 300, 5)
	print("arbres posés : ", lieux.size())
	_dire(lieux.size() > 0 and Array(lieux).all(func(d): return Jardin.vie_en(octets, d) > 0.7), "%d arbres, tous sur le vert" % lieux.size())
	_dire(Jardin.bosquets(octets, 300, 5) == lieux, "mêmes arbres à chaque visite")
	_dire(Jardin.bosquets(PackedByteArray(), 10).is_empty(), "pas d'arbres sur une carte abîmée")
	_dire(Jardin.lignes_villages(propre) == PackedStringArray(["Sans nom, bourg, 0 habitant"]), "village : « %s »" % ", ".join(Jardin.lignes_villages(propre)))
	# Version 2 : la place de chaque village sur le globe ; les cartes de version 1 restent lisibles.
	var v2 := carte.duplicate()
	v2.villages = [{"nom": "Ici", "rang": 1, "habitants": 6, "d": [0.0, 0.7, 0.7]}, {"nom": "Nulle part", "d": [0, 0, 0]},
		{"nom": "Fou", "d": ["a", null, 3]}, {"nom": "Loin", "d": [9.0, 0.0, 0.0]}]
	var lieux_v := Jardin.lieux_villages(Jardin.valide(JSON.parse_string(JSON.stringify(v2))))
	_dire(lieux_v.size() == 4 and lieux_v[0].is_equal_approx(Vector3(0.0, 0.707, 0.707)) and lieux_v[1] == Vector3.ZERO
		and lieux_v[2] == Vector3.BACK and lieux_v[3] == Vector3.RIGHT, "places des villages relues et bornées : %s" % lieux_v)
	var v1 := carte.duplicate()
	v1.version = 1
	v1.villages = [{"nom": "Vieux", "rang": 0, "habitants": 4}]
	var relue1 := Jardin.valide(v1)
	_dire(not relue1.is_empty() and Jardin.lieux_villages(relue1) == PackedVector3Array([Vector3.ZERO]), "carte de version 1 encore lue (village sans place)")
	var eco2 := Economie.new()
	var vil := Village.new()
	vil.centre = Vector3(0.0, 2.0, 2.0)
	eco2.villages.append(vil)
	var faite := Jardin.carte(eco2, "Moi")
	_dire(faite.version == 2 and faite.villages[0].d == [0.0, 0.71, 0.71], "la carte fabriquée note où est le village : %s" % [faite.villages[0].d])
	print("RÉSULTAT : ", "OK" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(_echecs)

func _dire(ok: bool, quoi: String) -> void:
	print("OK " if ok else "ÉCHEC ", quoi)
	if not ok:
		_echecs += 1
