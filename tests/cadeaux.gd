## Les cadeaux entre amis, côté jeu : nettoyage de la liste reçue et effets sur la planète (scripts/cadeaux.gd).
## docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/cadeaux.gd
extends SceneTree

var _echecs := 0

func _init() -> void:
	var recus := Cadeaux.valides([
		{"de": "Lune", "sorte": "graines", "mot": "Joyeux\nNoël !"},
		{"de": "Aube", "sorte": "arrosoir", "mot": "x".repeat(300)},
		{"de": "Pirate", "sorte": "bombe"}, "texte", null, {"sorte": "graines", "de": 42, "mot": []},
	])
	_dire(recus.size() == 3, "sortes inconnues et morceaux abîmés écartés (%d gardés)" % recus.size())
	_dire(recus[0].mot == "Joyeux Noël !" and recus[1].mot.length() == Cadeaux.MAX_MOT and recus[2].de == "" and recus[2].mot == "", "textes nettoyés et coupés")
	_dire(Cadeaux.valides("rien").is_empty() and Cadeaux.valides(null).is_empty(), "réponse folle : aucun cadeau, pas de plantage")
	var eco := Economie.new()
	eco.reserve = 0.0
	var avant := eco.seve
	var attendu := Cadeaux.seve_graines(eco)
	var lignes := Cadeaux.ouvrir(eco, recus)
	print("\n".join(lignes))
	_dire(lignes.size() == 3 and "Joyeux Noël" in lignes[0] and "Lune" in lignes[0], "une ligne par cadeau, avec le mot")
	_dire(is_equal_approx(eco.seve - avant, attendu * 2.0) and attendu >= Cadeaux.SEVE_MIN, "deux sachets de graines : +%d sève" % roundi(eco.seve - avant))
	_dire(is_equal_approx(eco.reserve, eco.capacite()) and eco.elans.has("jet") and eco.debit() > 0.7 * 1.29, "réservoir plein et jet plus fort")
	eco.elans["jet"] = [0.6, 1000.0]         # un meilleur élan (arcade) n'est pas raboté par le cadeau
	Cadeaux.ouvrir(eco, Cadeaux.valides([{"de": "A", "sorte": "arrosoir"}]))
	_dire(eco.elans.jet == [0.6, 1000.0], "un élan plus fort déjà en cours est gardé")
	# Échanger des espèces : les boutures.
	var b := Cadeaux.valides([{"de": "Lune", "sorte": "bouture_3"}, {"sorte": "bouture_9"}, {"sorte": "bouture_01"},
		{"sorte": "bouture_-1"}, {"sorte": "bouture_"}, {"sorte": 3}])
	_dire(b.size() == 1 and Cadeaux.espece(b[0].sorte) == 3 and Cadeaux.nom(b[0].sorte) == "Bouture de pommier", "seules les vraies boutures passent")
	var eco2 := Economie.new()
	_dire(Cadeaux.boutures_possibles(eco2).is_empty(), "rien de planté : pas de bouture à offrir")
	var s0 := eco2.seve
	var l2 := Cadeaux.ouvrir(eco2, b)
	print(l2[0])
	_dire(eco2.plantes.is_empty() and eco2.seve > s0, "pas d'herbe haute près du camp : la bouture devient des graines")
	for i in Globe.autour(Economie.BASE, 30.0):         # de l'herbe haute tout autour de la capsule
		eco2.vie[i] = 1.0
	var prix := eco2.cout_plante(3)
	l2 = Cadeaux.ouvrir(eco2, b)
	print(l2[0])
	_dire(eco2.plantes.size() == 1 and eco2.plantes[0].e == 3 and eco2.plantes[0].has("cadeau") and "plantée" in l2[0], "la bouture pousse sur l'herbe haute")
	_dire(eco2.refus_plante(3, eco2.plantes[0].d, []) == "", "à une place où l'on aurait pu planter")
	_dire(eco2.cout_plante(3) == prix and Cadeaux.boutures_possibles(eco2).is_empty(), "elle ne fait pas monter les prix et ne se réoffre pas")
	eco2.plantes.append({"e": 1, "d": Economie.BASE, "age": 0.0})
	_dire(Cadeaux.boutures_possibles(eco2) == [1], "on offre ce qu'on a planté soi-même")
	print("RÉSULTAT : ", "OK" if _echecs == 0 else "%d ÉCHEC(S)" % _echecs)
	quit(_echecs)

func _dire(ok: bool, quoi: String) -> void:
	print("OK " if ok else "ÉCHEC ", quoi)
	if not ok:
		_echecs += 1
