## Compte joueur et carte postale, contre un PocketBase d'ESSAI (jamais celui du serveur) qui a les migrations du Studio
## et de serveur/ (voir serveur/outils/essai-jardins.mjs) :
## docker run --rm --network host -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/compte.gd -- http://127.0.0.1:8190/api
extends SceneTree

var _echecs := 0

func _initialize() -> void:
	var args := OS.get_cmdline_user_args()
	var c := Compte.new()
	root.add_child(c)
	c.api = args[0] if args.size() > 0 else "http://127.0.0.1:8190/api"
	c.deconnecter()
	var nom := "Robot%d" % (Time.get_ticks_usec() % 100000)
	_dire(Compte.pseudo_refuse("é!") != "" and Compte.pseudo_refuse(nom) == "", "pseudos refusés et acceptés")
	c.creer(nom, "court")
	var r: Array = await c.fini
	_dire(not r[1] and "6 caractères" in r[3], "mot de passe trop court : « %s »" % r[3])
	c.creer(nom, "motdepasse")
	r = await c.fini
	_dire(r[0] == "connexion" and r[1] and c.connecte() and c.pseudo == nom, "compte créé puis connecté (%s)" % r[3])
	c.creer(nom.to_lower(), "motdepasse")
	r = await c.fini
	_dire(not r[1] and "pris" in r[3], "pseudo déjà pris : « %s »" % r[3])
	var eco := Economie.new()
	for k in Globe.autour(Economie.BASE, 90.0):
		eco.vie[k] = 1.0
	c.appeler("envoyer_carte", {"carte": Jardin.carte(eco, "faux nom")})
	r = await c.fini
	_dire(r[1] and r[2] is Dictionary and r[2].jardinier == nom, "carte envoyée (%s)" % r[3])
	c.appeler("jardin", {"p": nom})
	r = await c.fini
	var relue := Jardin.valide(r[2])
	_dire(r[1] and not relue.is_empty() and Jardin.vie_en(Jardin.lire_carte(relue), Economie.BASE) > 0.95, "carte relue et vérifiée par le jeu")
	# Deux amis : la carte n'apparaît qu'une fois que son jardinier nous a ajouté.
	var autre := nom + "b"
	c.deconnecter()
	c.creer(autre, "motdepasse")
	await c.fini
	c.appeler("ajouter_ami", {"p": nom})
	r = await c.fini
	_dire(r[1] and r[2] == nom, "ami ajouté (%s)" % r[3])
	c.appeler("amis")
	r = await c.fini
	_dire(r[1] and r[2].size() == 1 and r[2][0].a_carte == false, "pas encore ajouté en retour : carte cachée")
	c.connecter(nom, "motdepasse")
	await c.fini
	c.appeler("ajouter_ami", {"p": autre})
	await c.fini
	c.connecter(autre, "motdepasse")
	await c.fini
	c.appeler("amis")
	r = await c.fini
	_dire(r[1] and r[2][0].a_carte == true and r[2][0].vie > 0.0, "ajouté en retour : part de vie visible")
	c.appeler("jardin", {"p": nom})
	r = await c.fini
	_dire(r[1] and not Jardin.valide(r[2]).is_empty(), "carte de l'ami relue")
	c.appeler("jardin", {"p": "Personne_Inconnu"})
	r = await c.fini
	_dire(not r[1] and "Aucun joueur" in r[3], "joueur inconnu : « %s »" % r[3])
	var vieux := c.jeton
	c.jeton = "faux"
	c.appeler("amis")
	r = await c.fini
	_dire(not r[1] and not c.connecte(), "jeton refusé : déconnecté (%s)" % r[3])
	c.jeton = vieux
	c.connecter(nom, "mauvais")
	r = await c.fini
	_dire(not r[1] and "incorrect" in r[3], "mauvais mot de passe : « %s »" % r[3])
	c.api = "http://127.0.0.1:9/api"
	c.connecter(nom, "motdepasse")
	r = await c.fini
	_dire(not r[1] and "ne répond pas" in r[3], "serveur absent : message clair")
	c.deconnecter()
	print("Tout est bon." if _echecs == 0 else "%d échec(s)" % _echecs)
	quit(1 if _echecs else 0)

func _dire(ok: bool, quoi: String) -> void:
	print(("OK    " if ok else "ÉCHEC ") + quoi)
	if not ok:
		_echecs += 1
