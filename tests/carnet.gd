## Le carnet, la musique et l'alerte de version.   godot --headless -s tests/carnet.gd
extends SceneTree

func _init() -> void: _essais.call_deferred()
func dit(ok: bool, t: String) -> void: print("%s %s" % ["OK" if ok else "ÉCHEC", t])
func n(x: float) -> String: return str(int(x))

func _essais() -> void:
	var e := Economie.new()
	var a := Carnet.a_faire(e, n)
	dit(a.size() == 3 and a[0].id == "arroser", "partie neuve : %s" % str(a.map(func(x): return x.nom)))
	dit(not a.any(func(x): return x.id in ["vestiges", "gardien", "jardin", "tout"]), "aucun secret dévoilé")
	e.garage = true
	e.total_seve = 100.0
	e.niveaux.debit = 1
	dit(Carnet.a_faire(e, n)[0].id == "puits", "après le garage : %s" % Carnet.a_faire(e, n)[0].nom)
	dit(Version.plus_recente("1.10", "1.9") and Version.plus_recente("2", "1.9") and not Version.plus_recente("1.1", "1.1") and not Version.plus_recente("1.0.9", "1.1") and not Version.plus_recente("abc", "1.1"), "versions comparées")
	var v := Version.new()
	root.add_child(v)
	var recu := []
	v.nouvelle.connect(func(x): recu.append(x))
	for corps in ['{"version":"9.0"}', '{"version":"0.1"}', 'n importe quoi', '{"version":9}', '[]']:
		v._reponse(HTTPRequest.RESULT_SUCCESS, 200, PackedStringArray(), corps.to_utf8_buffer())
	v._reponse(HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray())
	dit(recu == ["9.0"], "alerte seulement pour une vraie nouveauté : %s (ici %s)" % [recu, Version.actuelle()])
	Reglages.charger()
	var m := Musique.new()
	root.add_child(m)
	for f in [[0.0, 2], [0.08, 3], [0.2, 4], [0.5, 5]]:
		m.taire()
		m._attente = 0.0
		for k in 30 * 12:
			m.animer("jour", f[0], 1.0 / 30.0)
			m._muette = -1
		var entendues := m._lecteurs.filter(func(l): return l.volume_db > -30.0).size()
		dit(entendues == f[1] and m._lecteurs.size() == 5, "planète à %d %% : %d couches (%s)" % [int(f[0] * 100), entendues, m.morceau])
	m.animer("arcade", 0.5, 0.03)
	for k in 30 * 8:
		m.animer("arcade", 0.5, 1.0 / 30.0)
	dit(m.morceau == "arcade" and m._lecteurs.size() == 1, "salle d'arcade : son propre air")
	for k in 30 * 8:
		m.animer("", 0.5, 1.0 / 30.0)
	dit(m.morceau == "" and m._lecteurs.is_empty(), "une scène commence : silence")
	m._attente = 0.0
	var t := 0.0
	while t < 200.0 and (m.morceau != "" or t < 1.0):
		m.animer("soir", 0.5, 0.1)
		t += 0.1
	dit(t > 110.0 and t < 125.0 and m._attente > 20.0, "un morceau dure %.0f s, puis %.0f s de silence" % [t, m._attente])
	quit()
