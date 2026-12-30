## L'écran « Planète vivante » du QG de bout en bout, avec ses vrais boutons : créer un compte, envoyer sa carte, ajouter un ami, faire
## le tour de sa planète. Contre un PocketBase d'ESSAI, jamais celui du serveur (voir tests/compte.gd). Captures facultatives :
## xvfb-run -a godot --rendering-driver opengl3 --resolution 1280x720 -s tests/amis.gd -- http://127.0.0.1:8190/api /dossier/des/captures
extends SceneTree

var _echecs := 0
var _ou := ""

func _init() -> void: _essais.call_deferred()
func dors(s: float) -> void: await create_timer(s).timeout

func dit(ok: bool, t: String) -> void:
	print("%s %s" % ["OK" if ok else "ÉCHEC", t])
	if not ok:
		_echecs += 1

func photo(nom: String) -> void:
	if _ou != "":
		await dors(0.6)
		await RenderingServer.frame_post_draw
		root.get_texture().get_image().save_png("%s/%s.png" % [_ou, nom])

func bouton(ou: Node, debut: String) -> Button:
	for b in ou.find_children("*", "Button", true, false):
		if b.text.begins_with(debut) and b.is_visible_in_tree():
			return b
	return null

func presser(ou: Node, debut: String) -> bool:
	var b := bouton(ou, debut)
	if b == null or b.disabled:
		return false
	b.pressed.emit()
	return true

func taper(champ: LineEdit, t: String) -> void:
	champ.grab_focus()
	champ.edit()
	for c in t:
		for bas in [true, false]:
			var e := InputEventKey.new()
			e.pressed = bas
			e.unicode = c.unicode_at(0)
			e.keycode = OS.find_keycode_from_string(c.to_upper())
			e.physical_keycode = e.keycode
			Input.parse_input_event(e)
		await process_frame
	await dors(0.2)

func _essais() -> void:
	var args := OS.get_cmdline_user_args()
	_ou = args[1] if args.size() > 1 else ""
	change_scene_to_file("res://scenes/main.tscn")
	await dors(2.0)
	var j = current_scene
	j.accueil.choisi.emit("neuve")
	await dors(0.5)
	j.recit.passer()
	await dors(0.5)
	j._utiliser_pont("capsule")
	await dors(5.0)
	j.recit.passer()
	await dors(2.0)
	j.compte.api = args[0]
	j.compte.deconnecter()
	for c in Globe.autour(Economie.BASE, 160.0):
		j.eco.vie[c] = 1.0
	j._basculer_qg()
	await dors(1.0)
	j._ouvrir_meuble("planete")
	await dors(2.5)
	var e: Control = j.ecrans.planete
	dit(e.is_visible_in_tree() and bouton(e, "Créer") != null and bouton(e, "Envoyer") == null, "sans compte : on propose d'entrer ou de créer")
	var sel := str(Time.get_ticks_usec() % 100000)
	var ami := "Fervte" + sel          # F, E, R, V, T : toutes les touches du jeu
	await taper(j.champ_pseudo, ami)
	dit(j.champ_pseudo.text == ami and j.qg.visible and e.is_visible_in_tree(), "écrire son pseudo ne déclenche pas les touches du jeu (« %s »)" % j.champ_pseudo.text)
	j.champ_mdp.text = "motdepasse"
	await photo("1-sans-compte")
	presser(e, "Créer")
	await dors(2.0)
	dit(j.compte.connecte() and j.champ_mdp.text == "" and bouton(e, "Envoyer") != null, "compte créé : « %s »" % j.lbl_compte.text)
	presser(e, "Envoyer")
	await dors(1.5)
	dit("envoyée" in j.lbl_compte.text and not j.btn_envoyer.disabled, j.lbl_compte.text)
	presser(e, "Envoyer")
	await dors(1.5)
	dit("attends" in j.lbl_compte.text, "deuxième envoi : « %s »" % j.lbl_compte.text)
	var moi := "Lune" + sel
	presser(e, "Se déconnecter")
	j.champ_pseudo.text = moi
	j.champ_mdp.text = "motdepasse"
	presser(e, "Créer")
	await dors(2.0)
	await taper(j.champ_ami, ami)
	presser(e, "Ajouter")
	await dors(2.0)
	dit(bouton(j.liste_amis, "Voir") == null and j.liste_amis.get_child_count() == 1, "ami ajouté, pas encore en retour : carte cachée")
	await photo("2-ami-ajoute")
	# L'ami nous ajoute de son côté.
	var autre := Compte.new()
	autre.api = args[0]
	root.add_child(autre)
	autre.api = args[0]
	autre.connecter(ami, "motdepasse")
	while (await autre.fini)[0] != "connexion":     # la prolongation du compte d'avant, partie juste avant, ne doit rien changer
		pass
	await dors(1.5)
	dit(autre.pseudo == ami, "changer de compte aussitôt : c'est bien le nouveau (%s)" % autre.pseudo)
	autre.appeler("ajouter_ami", {"p": moi})
	while (await autre.fini)[0] != "ajouter_ami":
		pass
	j._fermer_meuble()
	await dors(0.5)
	j._ouvrir_meuble("planete")
	await dors(2.5)
	dit(presser(j.liste_amis, "Voir"), "ajoutés tous les deux : le bouton « Voir » apparaît")
	await dors(1.5)
	dit(ami in j.legende.text, j.legende.text.replace("\n", " "))
	await photo("3-carte-de-l-ami")
	# Les cadeaux : un par ami et par jour, ouverts au passage au QG.
	j.eco.plantes.append({"e": 2, "d": Globe.avancer(Economie.BASE, Globe.tangente(Economie.BASE), 30.0), "age": 0.0})
	dit(presser(j.liste_amis, "Offrir") and j.ligne_cadeau.visible, "« Offrir » ouvre la ligne du cadeau : %s" % j.lbl_cadeau.text)
	dit(j.ligne_bouture.visible and j.choix_bouture.item_count == 1 and j.choix_bouture.get_item_text(j.choix_bouture.selected) == "Bouleau",
		"un bouleau planté : on peut en offrir une bouture")
	await taper(j.champ_mot, "Bravo")
	await photo("5-cadeau")
	presser(e, "Graines rares")
	await dors(2.0)
	dit("laissé" in j.lbl_compte.text and not j.ligne_cadeau.visible and bouton(j.liste_amis, "Offrir") == null, "cadeau laissé : « %s »" % j.lbl_compte.text)
	autre.appeler("ouvrir_cadeaux")
	var r: Array = await autre.fini
	var recus := Cadeaux.valides(r[2])
	dit(recus.size() == 1 and recus[0].mot == "Bravo" and recus[0].sorte == "graines" and recus[0].de == moi, "l'ami reçoit les graines et le mot")
	autre.appeler("offrir", {"p": moi, "sorte": "arrosoir", "mot": "Joyeux Noël"})
	await autre.fini
	j.eco.reserve = 0.0
	j._fermer_meuble()
	j._ouvrir_meuble("planete")
	await dors(2.5)
	dit("Cadeaux reçus" in j.lbl_compte.text and "Joyeux Noël" in j.lbl_compte.text and j.eco.reserve >= j.eco.capacite() - 0.01 and j.eco.elans.has("jet"),
		"cadeau ouvert au QG : « %s »" % j.lbl_compte.text.replace("\n", " "))
	await photo("6-cadeau-recu")
	j._fermer_meuble()
	j._ouvrir_meuble("planete")
	j.lbl_compte.text = ""
	await dors(2.5)
	dit(not ("Cadeaux reçus" in j.lbl_compte.text), "rien de plus à la visite suivante")
	presser(j.liste_amis, "Voir")
	await dors(1.5)
	for q in [2, 0]:
		j.qualite_auto = false
		j.qualite = q
		j._appliquer_qualite()
		presser(e, "Faire le tour")
		await dors(1.0)
		dit(j.visite.visible and ami in j.visite.titre.text and (j.visite.vue.msaa_3d == Viewport.MSAA_DISABLED) == (q == 0), "visite en 3D, qualité %d : %s" % [q, j.visite.titre.text])
		await photo("4-visite-qualite-%d" % q)
		var k := InputEventKey.new()
		k.pressed = true
		k.keycode = KEY_ESCAPE
		k.physical_keycode = KEY_ESCAPE
		Input.parse_input_event(k)
		await dors(0.5)
		dit(not j.visite.visible and e.is_visible_in_tree(), "Échap ferme la visite, pas l'écran")
	j._fermer_meuble()
	j._ouvrir_meuble("planete")
	await dors(1.0)
	dit(j.carte_montree.jardinier == "" and "Ta carte" in j.legende.text, "en rouvrant, c'est de nouveau notre planète")
	j.compte.api = "http://127.0.0.1:9/api"
	presser(e, "Envoyer")
	await dors(1.5)
	dit("ne répond pas" in j.lbl_compte.text and not j.btn_envoyer.disabled, "serveur éteint : « %s »" % j.lbl_compte.text)
	j.compte.deconnecter()
	print("Tout est bon." if _echecs == 0 else "%d échec(s)" % _echecs)
	quit(1 if _echecs else 0)
