## Jouer ensemble. L'hôte (le joueur 1) fait vivre la planète ; les autres en gardent une copie, la font avancer eux aussi
## pour que tout soit fluide, et l'hôte la corrige en continu : les nombres, les constructions, les villages, le sol.
## Ce nœud reste en vie quand la scène est rechargée. Le relais (serveur/equipage.js) ne fait que passer les messages.
class_name Equipage
extends Node

signal nouveau                           # l'équipage a changé
signal refuse(texte: String)

const VERSION := 3
const COULEURS := [Color(1.0, 0.60, 0.25), Color(0.36, 0.72, 0.95), Color(0.95, 0.42, 0.50), Color(0.58, 0.80, 0.32), Color(0.70, 0.52, 0.95), Color(1.0, 0.82, 0.30)]
const SERVEURS := ["wss://serveur.tail43c9a7.ts.net/bloomfall/equipage", "wss://serveur.tail43c9a7.ts.net:8443/preview/bloomfall/1/equipage"]
const PART_SOL := 4096                   # cases corrigées par message
enum {DEHORS, QG, GARAGE, PONT, SALLE, ABSENT}

static var _lui: Equipage

var nom := ""
var couleur := 0
var moi := 0                             # 0 : seul ; 1 : l'hôte ; ensuite, un invité
var code := ""
var gens := {}                           # numéro -> {nom, couleur}
var places := {}                         # numéro -> ce qu'il a dit de lui en dernier (voir _me_montrer)
var en_jeu := false
var hote_la := true
var neuve := true                        # la planète de l'équipage vient de naître
var monde := {}                          # invité : la planète reçue de l'hôte, prête à être chargée
var jeu                                  # main.gd, quand il est prêt

var _ws: WebSocketPeer
var _adresses: Array = []
var _essai := 0
var _bonjour := {}                       # ce qu'on dira au relais une fois connecté
var _cle := ""
var _ouvert := false
var _file: Array = []                    # messages reçus pendant un chargement
var _vus := {}                           # hôte : la dernière version envoyée de chaque partie de la planète
var _plantes_vues := {}
var _t := {"moi": 0.0, "rapide": 0.0, "etat": 0.0, "sol": 0.0, "robots": 0.0}
var _part_sol := 0
var _village := 0
var _jets: Array = []
var _demandes := {}                      # invité : numéro -> ce qu'il faut faire à la réponse
var _numero := 0
var _pret := {}                          # hôte : invités qui attendent la planète
var _retente := 0.0
var _derniere := ""

static func lui(arbre: SceneTree) -> Equipage:
	if _lui == null:
		_lui = Equipage.new()
		_lui.name = "Equipage"
		arbre.root.add_child.call_deferred(_lui)
		var c := ConfigFile.new()
		c.load("user://equipage.cfg")
		_lui.nom = c.get_value("moi", "nom", "")
		_lui.couleur = clampi(int(c.get_value("moi", "couleur", 0)), 0, COULEURS.size() - 1)
	return _lui

func garder() -> void:
	var c := ConfigFile.new()
	c.set_value("moi", "nom", nom)
	c.set_value("moi", "couleur", couleur)
	c.save("user://equipage.cfg")

func actif() -> bool: return moi > 0
func hote() -> bool: return moi == 1
func invite() -> bool: return moi > 1
func seul() -> bool: return gens.size() < 2
func teinte(id: int) -> Color: return COULEURS[gens[id].couleur] if gens.has(id) else COULEURS[0]
func prenom(id: int) -> String: return gens[id].nom if gens.has(id) else "Quelqu'un"

# --- La liaison ---------------------------------------------------------------------------------------------------------

func creer() -> void: _joindre({"t": "creer", "v": VERSION, "nom": nom, "couleur": couleur})
func rejoindre(c: String) -> void: _joindre({"t": "rejoindre", "v": VERSION, "code": c, "nom": nom, "couleur": couleur})

func _joindre(m: Dictionary) -> void:
	quitter()
	_bonjour = m
	_adresses = SERVEURS.duplicate()
	if OS.has_feature("web"):
		_adresses = [str(JavaScriptBridge.eval("location.protocol.replace('http','ws')+'//'+location.host+location.pathname.replace(/[^\\/]*$/,'')+'equipage'"))]
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--serveur="):
			_adresses = [a.substr(10)]
	_essai = 0
	_connecter()

func _connecter() -> void:
	_ws = WebSocketPeer.new()
	_ws.inbound_buffer_size = 12 << 20
	_ws.outbound_buffer_size = 12 << 20
	_ws.max_queued_packets = 8192
	_ouvert = false
	if _ws.connect_to_url(_adresses[_essai]) != OK:
		_perdue()

func quitter() -> void:
	if _ws:
		if _ouvert:
			_ws.send_text(JSON.stringify({"t": "quitter"}))
		_ws.close()
	_ws = null
	moi = 0
	code = ""
	en_jeu = false
	hote_la = true
	_cle = ""
	_retente = 0.0
	for d in [gens, places, monde, _vus, _plantes_vues, _demandes, _pret, _bonjour]:
		d.clear()
	_file.clear()
	_jets.clear()

## La liaison n'a pas pu s'ouvrir, ou vient de se couper.
func _perdue() -> void:
	_ws = null
	if moi == 0:
		_essai += 1
		if _essai < _adresses.size():
			_connecter()
		else:
			refuse.emit("Impossible de joindre le serveur du jeu. Il dort une partie de la nuit et le matin, et se réveille vers 12 h 30.")
	elif hote() and _cle != "":
		_retente = 2.0                       # le relais garde la place de l'hôte un moment
		if jeu and _derniere != "coupure":
			_derniere = "coupure"
			jeu._message("Liaison coupée. Je te reconnecte…", 6.0)
	else:
		_finir("La liaison avec l'équipage est coupée. Tu peux revenir avec le même code : %s." % code)

func _finir(texte: String) -> void:
	quitter()
	if jeu:
		jeu.fin_equipage(texte)

func _process(dt: float) -> void:
	if _retente > 0.0:
		_retente -= dt
		if _retente <= 0.0:
			_bonjour = {"t": "reprendre", "v": VERSION, "code": code, "cle": _cle}
			_connecter()
	if _ws == null:
		return
	_ws.poll()
	match _ws.get_ready_state():
		WebSocketPeer.STATE_OPEN:
			if not _ouvert:
				_ouvert = true
				_ws.send_text(JSON.stringify(_bonjour))
			while _ws and _ws.get_available_packet_count() > 0:
				var p := _ws.get_packet()
				if _ws.was_string_packet():
					var m = JSON.parse_string(p.get_string_from_utf8())
					if m is Dictionary:
						_commande(m)
				elif p.size() > 5:
					var v = bytes_to_var(p.slice(1))
					if v is Array and v.size() == 2 and v[0] is String:
						_recevoir(p[0], v[0], v[1])
			if jeu and _ws:
				_vivre(dt)
		WebSocketPeer.STATE_CLOSED:
			_perdue()

func _commande(m: Dictionary) -> void:
	match m.get("t", ""):
		"salon":
			code = m.code
			moi = int(m.moi)
			_cle = m.get("cle", "") if m.get("cle") else ""
			gens.clear()
			for g in m.gens:
				gens[int(g.id)] = {"nom": g.nom, "couleur": clampi(int(g.couleur), 0, 5)}
			hote_la = true
			_derniere = ""
			if m.get("retour", false):
				_vus.clear()                 # dans le doute, tout est renvoyé
				_plantes_vues.clear()
				return
			nouveau.emit()
			if invite() and m.enJeu:
				_monter_a_bord()
		"arrive":
			gens[int(m.id)] = {"nom": m.nom, "couleur": clampi(int(m.couleur), 0, 5)}
			if jeu:
				jeu.dire_equipage("%s rejoint l'équipage !" % m.nom)
			nouveau.emit()
		"part":
			if jeu:
				jeu.dire_equipage("%s est reparti." % prenom(int(m.id)))
			gens.erase(int(m.id))
			places.erase(int(m.id))
			_pret.erase(int(m.id))
			nouveau.emit()
		"hote":
			hote_la = m.la
			if jeu:
				jeu.dire_equipage("%s est de retour." % prenom(1) if hote_la else "%s a perdu la liaison. On l'attend un moment…" % prenom(1))
		"fin":
			_finir("%s a quitté la partie. La planète est enregistrée chez cette personne : elle pourra la rouvrir." % prenom(1) if m.raison == "hote" else "%s ne revient pas. La planète est enregistrée chez cette personne." % prenom(1))
		"erreur":
			quitter()
			refuse.emit(m.texte)

## a : 0 = tout l'équipage.
func envoyer(quoi: String, valeur = null, a := 0) -> void:
	if _ws and _ouvert and _ws.get_ready_state() == WebSocketPeer.STATE_OPEN and (a > 0 or not seul()):
		var p := PackedByteArray([a])
		p.append_array(var_to_bytes([quoi, valeur]))
		_ws.send(p)

# --- Le départ ------------------------------------------------------------------------------------------------------------

## L'hôte lance la descente : tout le monde s'attache, puis chacun recharge la scène.
func lancer(nouvelle: bool) -> void:
	neuve = nouvelle
	envoyer("lance")
	jeu.pont.partir(func():
		en_jeu = true
		_ws.send_text(JSON.stringify({"t": "enJeu"}))
		jeu._recharger("equipe"))

func _monter_a_bord() -> void:
	envoyer("pret", null, 1)

## main.gd est prêt (ou va être détruit : null).
func brancher(j) -> void:
	jeu = j
	if j:
		var f := _file
		_file = []
		for m in f:
			_recevoir(m[0], m[1], m[2])

func _recevoir(de: int, quoi: String, v) -> void:
	if quoi == "p":                          # la place de chacun : seule la dernière compte
		if v is Array and v.size() == 7 and gens.has(de):
			places[de] = v
		return
	if quoi == "monde" and invite() and de == 1 and v is Array:
		var d = bytes_to_var(v[1].decompress(v[0], FileAccess.COMPRESSION_ZSTD))
		if d is Dictionary:
			monde = d
			neuve = v[2]
			en_jeu = true
			if jeu:
				jeu._recharger("equipe")
		return
	if jeu == null or (not en_jeu and not quoi in ["lance", "pret", "salut", "dit"]):
		if en_jeu or quoi == "pret":
			_file.append([de, quoi, v])
		return
	match quoi:
		"lance":
			if de == 1:
				jeu.pont.partir(_monter_a_bord)
		"pret":
			if hote():
				if en_jeu:
					_donner_monde(de)
				else:
					_file.append([de, quoi, v])
		"jets":
			for k in range(0, v.size() - 4, 5):
				jeu.eco.verser(v[k], minf(v[k + 1], 40.0), v[k + 2], v[k + 3], v[k + 4])
		"demande":
			if hote():
				var r = jeu.eco.faire(v[1], v[2])
				apres(v[1])
				envoyer("reponse", [v[0], r], de)
		"reponse":
			if _demandes.has(v[0]):
				var suite: Callable = _demandes[v[0]]
				_demandes.erase(v[0])
				suite.call(v[1])
		"etat":
			if invite() and de == 1:
				_appliquer(v)
		"rapide":
			if invite() and de == 1:
				for k in 7:
					jeu.eco.set(["seve", "total_seve", "nourriture", "bois", "pierre", "pieces"][k] if k < 6 else "_prod_plantes", v[k])
				for k in 4:
					jeu.eco.set(["eau_a_boire", "capsules", "repas", "soif"][k], v[8 + k])
				if absf(jeu.heure - v[7]) > 3.0:
					jeu.heure = v[7]
		"sol":
			if invite() and de == 1:
				jeu.eco.corriger(v[0], v[1].decompress(PART_SOL * 2, FileAccess.COMPRESSION_ZSTD))
		"robots":
			if invite() and de == 1:
				jeu.eco.suivre_robots(v[0], v[1])
		"dit":
			jeu.dire_equipage(str(v))
		"salut":
			jeu.salut_de(de)
		"fin":
			if de == 1:
				jeu.fin_commune()
		"jeu":
			if jeu.salle:
				jeu.salle.recevoir(de, v)

# --- Agir -----------------------------------------------------------------------------------------------------------------------

## Tout ce qui change la planète passe par ici. Seul ou hôte : tout de suite. Invité : on le demande, et la suite attend la réponse.
func faire(action: String, args: Array, suite: Callable) -> void:
	if invite():
		_numero += 1
		_demandes[_numero] = suite
		envoyer("demande", [_numero, action, args], 1)
		return
	var r = jeu.eco.faire(action, args)
	if hote():
		apres(action)
	suite.call(r)

## Chez l'hôte, après une action de n'importe qui : la planète le montre, et tout le monde l'apprend aussitôt.
func apres(action: String) -> void:
	jeu.montrer_changements(action)
	_dire_etat(true)
	_dire_vite()
	if action == "batir" and jeu.eco.histoire.fini:
		envoyer("fin")
		jeu.fin_commune()

## L'eau que je verse, telle quelle : chacun la verse aussi chez lui.
func arrose(d: Vector3, r: float, q: float, perce: bool, fond: bool) -> void:
	if seul() or not en_jeu:
		return
	var n := _jets.size()
	if n >= 5 and _jets[n - 4] == r and _jets[n - 2] == perce and _jets[n - 1] == fond and Globe.distance(_jets[n - 5], d) < 0.35:
		_jets[n - 3] += q
		return
	_jets.append_array([d, r, q, perce, fond])

func _vivre(dt: float) -> void:
	if seul() or not (en_jeu or jeu.pont.ouverte):
		return
	for k in _t:
		_t[k] += dt
	if _t.moi > 0.12:
		_t.moi = 0.0
		envoyer("p", jeu.ma_place())
		if not _jets.is_empty():
			envoyer("jets", _jets)
			_jets = []
	if not hote() or not en_jeu:
		return
	if _t.rapide > 0.6:
		_dire_vite()
	if _t.etat > 0.5:
		_dire_etat(false)
	if _t.robots > 1.4:
		_t.robots = 0.0
		envoyer("robots", [jeu.eco.decrire(jeu.eco.drones), jeu.eco.decrire(jeu.eco.forestiers)])
	if _t.sol > 0.2:
		_t.sol = 0.0
		var a := _part_sol * PART_SOL * 2
		envoyer("sol", [_part_sol * PART_SOL, jeu.eco.octets.slice(a, a + PART_SOL * 2).compress(FileAccess.COMPRESSION_ZSTD)])
		@warning_ignore("integer_division")
		_part_sol = (_part_sol + 1) % (Globe.CASES / PART_SOL)

func _dire_vite() -> void:
	_t.rapide = 0.0
	var e: Economie = jeu.eco
	envoyer("rapide", [e.seve, e.total_seve, e.nourriture, e.bois, e.pierre, e.pieces, e._prod_plantes, jeu.heure, e.eau_a_boire, e.capsules, e.repas, e.soif])

## Les parties de la planète qui ont changé depuis la dernière fois.
func _dire_etat(tout: bool) -> void:
	_t.etat = 0.0
	if seul() or not en_jeu:
		return
	var e: Economie = jeu.eco
	var d := {}
	for k in ["niveaux", "puits", "arroseurs", "balises", "casses", "colonies", "modules", "garage", "achetes", "rendus", "salle", "jeux", "records", "reserver"]:
		_noter(d, k, e.get(k), e.get(k))
	_noter(d, "elans", e.elans, e.elans.keys().map(func(k): return [k, e.elans[k][0], int(e.elans[k][1] / 20.0)]))
	var a := e.arche.sauver()
	_noter(d, "arche", a, [a.construite, a.pris, a.surprises.size(), a.surprises.map(func(s): return s.vu), a.etats.map(func(s): return [s.ech, s.etat, int(s.t / 4.0)])])
	var h := e.histoire.sauver()
	_noter(d, "histoire", h, [h.trouves, h.signal, h.jardin, h.phase, int(h.chantier / 3.0), h.fini])
	var s := e.societe.sauver()
	_noter(d, "societe", s, [s.faites, int(s.savoir), s.evenement, s.suivant, s.mesures.keys(), s.mesures.values().map(func(m): return [m[0], int(m[1] / 20.0)])])
	var hb := e.herbier.sauver()
	_noter(d, "herbier", hb, hb.trouvees)
	var mt := e.meteo.sauver()
	_noter(d, "meteo", mt, [mt.actif, mt.averses])
	var liste := range(e.villages.size()) if tout else ([_village % e.villages.size()] if not e.villages.is_empty() else [])
	_village += 1
	for k in liste:
		var f := e.villages[k].sauver()
		_noter(d, "v%d" % k, f, [f.postes, f.installe, f.auto, int(f.bonheur), int(f.cadre * 20.0), f.habitants, f.chemin.size(), f.chemin_fini, f.arbres, f.champs.map(func(c): return [c.a, int(c.age / 8.0)]),
			(f.cabanes + f.batiments + f.equipements).map(func(m): return [m.a, m.get("grande", false), int(m.fait * 8.0)])])
	for f in 6:
		var t := e.terrain.slice(f * 4096, f * 4096 + 4096)
		_noter(d, "t%d" % f, t.compress(FileAccess.COMPRESSION_ZSTD) if _vus.get("t%d" % f) != hash(t) else null, t)
	# Les plantes : celles qui arrivent, et celles qui ont disparu.
	if _plantes_vues.size() != e.plantes.size() or tout or _village % 10 == 0:
		var plus := []
		var la := {}
		for p in e.plantes:
			la[p.d] = true
			if not _plantes_vues.has(p.d):
				plus.append(p)
		var moins := _plantes_vues.keys().filter(func(q): return not la.has(q))
		if not plus.is_empty() or not moins.is_empty():
			d.plantes = [plus, moins]
			_plantes_vues = la
	if not d.is_empty():
		envoyer("etat", d)

func _noter(d: Dictionary, k: String, valeur, repere) -> void:
	var h := hash(repere)
	if _vus.get(k) != h:
		_vus[k] = h
		d[k] = valeur.duplicate(true) if valeur is Dictionary or valeur is Array else valeur

func _donner_monde(a: int) -> void:
	_dire_etat(true)                         # les autres sont à jour, et la suite partira de là
	var d: Dictionary = jeu.eco.sauver(jeu.ici)
	d.heure_du_jour = jeu.heure
	var o := var_to_bytes(d)
	envoyer("monde", [o.size(), o.compress(FileAccess.COMPRESSION_ZSTD), neuve and jeu.eco.total_seve < 1.0], a)

## Chez un invité : ce que l'hôte dit de la planète.
func _appliquer(d: Dictionary) -> void:
	var e: Economie = jeu.eco
	var grandir := false
	for k: String in d:
		match k:
			"niveaux":
				var portee: int = e.niveaux.portee
				e.niveaux = d[k]
				if portee != e.niveaux.portee:
					e.refaire_zones()
			"puits", "arroseurs", "balises", "colonies":
				e.get(k).assign(d[k])
				if k == "arroseurs":
					e.refaire_zones()
				elif k == "colonies":
					e._fonder()
			"casses":
				e.casses = d[k]
				e.rochers_changes = true
			"jeux", "records", "elans":
				e.set(k, d[k])
				if jeu.salle.ouverte:
					jeu.salle.actualiser()
			"reserver":
				e.reserver = d[k]
			"modules", "garage", "achetes", "rendus", "salle":
				e.set(k, d[k])
				grandir = true
			"arche":
				e.arche.charger(d[k])
				grandir = true
			"histoire":
				var avant := e.histoire.jardin
				e.histoire.suivre(d[k])
				if avant != e.histoire.jardin:
					e.histoire.degager()
					jeu.anciens.placer_jardin()
			"societe":
				e.societe.charger(d[k])
			"herbier":
				e.herbier.charger(d[k])
			"meteo":
				e.meteo.charger(d[k])
			"plantes":
				e.changer_plantes(d[k][0], d[k][1])
			_:
				var n := int(k.substr(1))
				if k[0] == "t":
					e.suivre_terrain(n, d[k].decompress(4096, FileAccess.COMPRESSION_ZSTD))
				elif n < e.villages.size():
					e.villages[n].charger(d[k])
					e.degager_village(e.villages[n])
					e.villages_changes = true
	jeu.montrer_changements("tout" if grandir else "")
