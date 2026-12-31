## Joueur robot : simule une partie sans écran et affiche le temps de chaque étape.
## docker run --rm -v "$PWD":/projet -w /projet ceep3/godot:4.8 godot --headless -s tests/robot.gd
## Il marche en spirale autour de la base, retourne à l'eau quand il est à sec, et rentre au QG
## toutes les 4 minutes environ si une amélioration est à sa portée.
extends SceneTree

## Avec « -- fin », il joue aussi l'histoire et va jusqu'à l'Arbre-Monde, pour mesurer la durée du jeu.
var DUREE := 2.6 * 3600.0
var jusqu_au_bout := "fin" in OS.get_cmdline_user_args()
const A_L_ETABLI := ["forestier", "drone", "drone_jet", "drone_zone", "portee", "rendement", "rayon", "debit", "reservoir", "vitesse"]

func _init() -> void:
	var globe_ok := _verifier_globe()
	var eco := Economie.new()
	var ici := Economie.BASE
	var t := 0.0
	if jusqu_au_bout:
		DUREE = 6.0 * 3600.0
	var pas := 0.25
	var angle := 0.0
	var ecart := 3.0
	var retour := false
	var qg := false
	var visite := -240.0
	var releve := 600.0
	var achats := 0
	var cassees := 0
	var arrivee := -1.0
	var vus: Array[float] = []               # quand chaque véhicule a été acheté
	var premier_drone := -1.0
	var croises := 0
	while t < DUREE:
		var but := _spirale(ecart, angle)
		if eco.herbier.trouvees.size() > croises:
			croises = eco.herbier.trouvees.size()
			print("%d min : HERBIER, %s" % [int(t / 60.0), Herbier.CROISEMENTS[eco.herbier.trouvees[-1]].nom])
		if eco.reserve <= 0.01 and not retour:
			retour = true
			qg = t - visite > 240.0 and (A_L_ETABLI.any(func(id): return eco.peut_acheter(id)) or eco.arche.etats.any(func(s): return s.etat == Arche.PRETE) or (eco.achetes < 10 and eco.seve >= Economie.VEHICULES[eco.achetes].cout))
		# Comme un vrai joueur, il rentre dès que quelque chose d'important est à sa portée.
		if not retour and t - visite > 300.0 and ((eco.achetes < 10 and eco.seve >= Economie.VEHICULES[eco.achetes].cout) or ["drone", "rendement", "forestier"].any(func(id): return eco.peut_acheter(id))):
			retour = true
			qg = true
		if retour:
			but = Economie.BASE if qg else eco.eau_proche(ici)
			eco.remplir(ici, pas)
			if qg and Globe.distance(ici, Economie.BASE) < 4.0:
				visite = t
				qg = false
				eco.construire_garage()
				eco.arche.construire()
				if eco.arche.construite:
					for k in 8:
						var s: Dictionary = eco.arche.etats[k]
						if k == eco.arche.suivante() and s.ech < Arche.ESPECES[k].ech and eco.seve > Arche.ESPECES[k].cout * 0.5:
							for l in eco.arche.lieux:       # il part chercher les échantillons, puis revient
								if l.e == k and not l.pris:
									var trajet := 2.0 * Globe.distance(ici, l.d) / eco.vitesse()
									eco.avancer(trajet)
									t += trajet
									eco.arche.ramasser(l.d)
						if eco.arche.agir(k) and eco.arche.libre(k):
							print("%d min : ARCHE, %s relâchés" % [int(t / 60.0), Arche.ESPECES[k].nom])
				while eco.ameliorer_qg():
					print("%d min : QG, %s" % [int(t / 60.0), Economie.MODULES[eco.modules - 1].nom])
				while eco.acheter_vehicule():
					vus.append(t)
					print("%d min : %s" % [int(t / 60.0), Economie.VEHICULES[eco.achetes - 1].nom])
				for tour in 30:
					for id in A_L_ETABLI:
						if eco.acheter(id):
							achats += 1
							if id == "drone" and premier_drone < 0.0:
								premier_drone = t
			if eco.reserve >= eco.capacite() * 0.99 and not qg:
				retour = false
		var reste := Globe.distance(ici, but)
		var m := minf(eco.vitesse() * pas, reste)
		if reste > 0.01:
			ici = Globe.avancer(ici, (but - ici * ici.dot(but)).normalized(), m)
		if not retour and reste < 1.0:
			# Il ralentit s'il le faut pour que la terre boive assez.
			eco.arroser(ici, pas)
			var allure := minf(eco.vitesse(), eco.rayon_arrosoir() * 1.6 * eco.debit())
			angle += allure * pas / ecart
			if angle > TAU:
				angle -= TAU
				ecart += eco.rayon_arrosoir() * 1.6
		var roc := eco.rocher_proche(ici)
		if roc >= 0:
			eco.avancer(Economie.DUREE_ROCHER)
			t += Economie.DUREE_ROCHER
			eco.casser(roc)
			cassees += 1
		if not eco.colonies.is_empty() and arrivee < 0.0:
			arrivee = t
			print("Premiers colons à %d min" % int(t / 60.0))
		_gerer(eco, t, pas)
		if jusqu_au_bout and fmod(t, 60.0) < pas and not eco.villages.is_empty():
			t += _histoire(eco, ici, t)
			if eco.histoire.fini:
				print("ARBRE-MONDE à %d min" % int(t / 60.0))
				quit()
				return
		eco.avancer(pas)
		if Globe.distance(ici, eco.eau_proche(ici)) > 25.0 and eco.acheter("puits", ici):
			achats += 1
		var libre := true
		for a in eco.arroseurs:
			if Globe.distance(a, ici) < eco.portee_arroseur() * 1.7:
				libre = false
		if libre and not retour and eco.acheter("arroseur", ici):
			achats += 1
		if fmod(t, 5.0) < pas:                   # il plante ce qu'il peut s'offrir de mieux, sans vider sa bourse
			for e in [4, 3, 2, 1, 0]:
				if eco.plante_connue(e) and eco.seve > eco.cout_plante(e) * 1.5 and eco.cout_plante(e) < eco.PLANTES[e].cout * 60.0:
					var ou := Globe.avancer(ici, Globe.tangente(ici).rotated(ici, t), 12.0)
					if eco.planter_foret(e, ou) > 0 or eco.planter(e, ou):
						break
		t += pas
		if t >= releve:
			print("%3d min : planète %.2f %%, %d cases vertes, %.1f sève/s, %d achats, %d plantes, %d drones (%d en attente) %s" % [int(t / 60.0),
				eco.planete_vivante() * 100.0, eco.cases_vertes(), eco.production(), achats, eco.plantes.size(), eco.drones.size(), eco.drones_en_attente(), eco.niveaux])
			if not eco.villages.is_empty():
				var b := eco.bilan()
				print("          %d villages sur %d, %d colons, bonheur %d, nourriture %d (%+.0f), eau %d (%+.0f), bois %d, pierre %d, savoir %d (+%.0f), %d découvertes, cendre profonde %.1f %%, jardin %d %s, seconde %d" % [eco.villages.size(), eco.villages_possibles(), eco.population(), eco.bonheur_moyen(), eco.nourriture, b[0], eco.eau_a_boire, b[1], eco.bois, eco.pierre, eco.societe.savoir, eco.societe.recherche(), eco.societe.faites.size(), eco.part_profonde() * 100.0, eco.histoire.phase, eco.histoire.besoins().filter(func(x): return not x[1]).map(func(x): return x[0]) if jusqu_au_bout and eco.histoire.jardin != Vector3.ZERO else [], int(Time.get_ticks_msec() / 1000.0)])
			releve += 600.0
	var minutes := vus.map(func(x): return int(x / 60.0))
	print("Rythme : ", "OK" if premier_drone > 0.0 and premier_drone not in vus and vus.size() >= 8 and (vus.size() < 10 or vus[9] > 7200.0) else "ÉCHEC", " premier drone à %d min, véhicules à %s" % [int(premier_drone / 60.0), minutes])
	var neuve := Economie.new()
	neuve.seve = 1e9
	var ferme := not neuve.acheter("drone") and not neuve.acheter("forestier")
	neuve.niveaux.drone = 1                  # une partie d'avant : elle garde le droit d'en construire
	print("Verrous : ", "OK" if ferme and neuve.acheter("drone") and not neuve.acheter("forestier") else "ÉCHEC")
	for v in eco.villages:
		print("OK village %s : %d habitants, %d champs, nourriture %.0f" % [v.nom(), v.habitants, v.champs.size(), eco.nourriture])
	for v in eco.villages:                  # on laisse vivre les villages 40 minutes de plus
		v.equilibrer()
	var avant_v := Time.get_ticks_usec()
	for k in 3000:
		_gerer(eco, k * 0.8, 0.8)
		eco._nourrir(0.8)
		for v in eco.villages:
			v.vivre(0.8)
		if k % 750 == 749:
			print("OK +%d min : %s" % [(k + 1) / 75.0, " | ".join(eco.villages.map(func(v): return "%s %d hab, %d bât, chemin %d%s" % [Village.RANGS[v.rang()].nom, v.habitants, v.batiments.size(), v.chemin.size(), " fini" if v.chemin_fini else ""]))])
	print("OK villages : %.2f ms par passage, réserves %d %d %d" % [(Time.get_ticks_usec() - avant_v) / 3000000.0, eco.nourriture, eco.bois, eco.pierre])
	for quoi in ["drone", "forestier"]:     # les robots confiés aux colons deviennent des pièces, puis des équipements
		eco.seve = 1e15
		for k in 4:
			if eco.niveaux[quoi] < 4:
				eco.acheter(quoi)
	var prix := eco.cout("drone")
	eco.rendre("drone")
	eco.rendre("drone")
	eco.rendre("forestier")
	var promis: int = Economie.new().charger(eco.sauver(ici)) * 0.0 + eco._en_route()
	for k in 9000:
		eco._tic(0.1)
	print("Recyclage : ", "OK" if eco.pieces == 20 and promis == 20 and eco.drones.size() == eco.niveaux.drone and eco.cout("drone") == prix else "ÉCHEC", " %d pièces, %d drones" % [eco.pieces, eco.drones.size()])
	eco.pieces += 100
	var poses := []
	for k in 3:
		poses.append(eco.villages[0].equiper(k))
	for k in 400:
		eco.villages[0].vivre(1.0)
	print("OK équipements : ", poses, " ", eco.villages[0].equipements, " lampes ", eco.villages[0].lampes().size())
	_verifier_histoire(eco)
	var copie := Economie.new()
	copie.charger(eco.sauver(ici))
	var pareil := copie.villages.size() == eco.villages.size() and copie.population() >= eco.population() and copie.villages[0].champs.size() == eco.villages[0].champs.size() and copie.achetes == eco.achetes and copie.villages[0].batiments.size() == eco.villages[0].batiments.size() and copie.chemins.size() == eco.chemins.size() and copie.pieces == eco.pieces and copie.villages[0].equipements.size() == eco.villages[0].equipements.size()
	print("Sauvegarde des villages : ", "OK" if pareil else "ÉCHEC %s" % [[copie.population(), eco.population(), copie.villages[0].champs.size(), eco.villages[0].champs.size(), copie.villages[0].batiments.size(), copie.chemins.size(), eco.chemins.size(), copie.achetes, eco.achetes]])
	var vieille := eco.sauver(ici)          # une partie d'avant les villages et le garage
	for cle in ["histoire", "villages", "nourriture", "bois", "pierre", "garage", "achetes", "vehicule", "modules", "arche"]:
		vieille.erase(cle)
	vieille.heure -= 40000.0
	var u := Time.get_ticks_msec()
	copie = Economie.new()
	copie.charger(vieille)
	print("Ancienne partie, 11 h d'absence : %s, %d villages, %d ms" % ["OK" if copie.villages.size() >= eco.villages.size() else "ÉCHEC", copie.villages.size(), Time.get_ticks_msec() - u])
	print("OK surprises : %d, ressemés : %d" % [eco.arche.surprises.size(), eco.arche.ressemes])
	print("OK herbier : %d croisements sur %d (%s), %d pages sur %d" % [eco.herbier.trouvees.size(), Herbier.CROISEMENTS.size(), ", ".join(eco.herbier.trouvees.map(func(k): return Herbier.CROISEMENTS[k].nom)), eco.herbier.remplies().x, eco.herbier.remplies().y])
	print("OK fin : %d rochers cassés, %d colonies" % [cassees, eco.colonies.size()])
	quit(0 if globe_ok else 1)

## Les cinq vestiges, le grand jardin et l'Arbre-Monde, d'un bout à l'autre.
func _verifier_histoire(eco: Economie) -> void:
	var h := eco.histoire
	var ok := h.vestiges.size() == 5
	print("OK vestiges : ", h.vestiges.map(func(v): return "%d m, %d %% vert" % [Globe.distance(v, Economie.BASE), int(100.0 * h.verdure(h.vestiges.find(v)))]))
	for v in h.vestiges:
		for i in Globe.autour(v, 9.0):
			eco._mouiller(i, 9.0)
		for w in eco.villages:
			ok = ok and Globe.distance(v, w.centre) > 20.0
	for k in 30:
		eco._grand_pas(10.0)
	ok = ok and not h.ecouter(4) and h.vestiges.all(func(v): return h.verdure(h.vestiges.find(v)) > 0.9)
	for k in [2, 0, 3, 1, 4]:
		ok = ok and h.souvenir(k) == h.trouves.size() and h.ecouter(k) and not h.ecouter(k)
	var u := Time.get_ticks_msec()
	h._placer_jardin()
	print("%s vestiges écoutés, jardin à %d m du QG, village le plus proche à %d m (%d ms)" % ["OK" if ok else "ÉCHEC", Globe.distance(h.jardin, Economie.BASE), eco.villages.map(func(w): return Globe.distance(w.centre, h.jardin)).min(), Time.get_ticks_msec() - u])
	print("OK besoins du jardin : ", h.besoins())
	eco.bois += 5000.0
	eco.pierre += 5000.0
	eco.nourriture += 5000.0
	eco.eau_a_boire += 5000.0
	eco.seve += 1e9
	eco._somme_vie = maxf(eco._somme_vie, 0.91 * Globe.CASES)
	eco.villages[0].accueillir(260)
	for v in eco.villages:
		v.bonheur = 90.0
	eco.societe.faites = Societe.DECOUVERTES.keys()
	for k in 3:
		ok = ok and h.batir() and not h.batir()
		for n in 200:
			h.vivre(1.0)
		ok = ok and h.phase == k + 1
	var copie := Economie.new()
	copie.charger(eco.sauver(Economie.BASE))
	ok = ok and copie.histoire.phase == 3 and copie.histoire.jardin == h.jardin and copie.histoire.trouves == h.trouves and copie.histoire.vestiges == h.vestiges
	var avant := eco.production()
	ok = ok and h.batir() and h.fini
	u = Time.get_ticks_msec()
	eco.eveiller()
	print("%s Arbre-Monde : planète %.1f %% en %d ms, sève x %.1f, %d rochers debout" % ["OK" if ok and eco.planete_vivante() > 0.98 else "ÉCHEC", eco.planete_vivante() * 100.0, Time.get_ticks_msec() - u, eco.production() / avant, eco.casses.count(0)])
	copie = Economie.new()
	copie.charger(eco.sauver(Economie.BASE))
	print("%s fin rechargée : %d rochers debout, %d villages" % ["OK" if copie.histoire.fini and copie.casses.count(0) == eco.casses.count(0) and copie.planete_vivante() > 0.98 else "ÉCHEC", copie.casses.count(0), copie.villages.size()])
	for n in 45 * 90:
		copie._finir_les_rochers()
	print("%s derniers rochers : planète %.3f %%, %d debout" % ["OK" if copie.planete_vivante() == 1.0 and copie.rochers_restants() == 0 else "ÉCHEC", copie.planete_vivante() * 100.0, copie.rochers_restants()])
	eco.villages[0].habitants -= 260
	eco.villages[0].equilibrer()

## Un joueur raisonnable : une minute sur deux, il passe à la table des villages.
func _gerer(eco: Economie, t: float, pas: float) -> void:
	if fmod(t, 120.0) >= pas or eco.villages.is_empty():
		return
	eco.fonder_village()
	eco.societe.repondre(1) or eco.societe.repondre(0)
	for id in ["racines"] + Societe.DECOUVERTES.keys():
		if eco.societe.decouvrir(id):
			print("%d min : DÉCOUVERTE, %s" % [int(t / 60.0), Societe.DECOUVERTES[id].nom])
	for v in eco.villages:
		if not v.installe:
			v.equilibrer()
		if eco.repas >= 1.0 and eco.soif >= 1.0 and v.bonheur > 60.0:
			while v.habitants < v.places() and eco.reveiller(v.numero, 1):
				pass

## Il va arroser autour du prochain vestige, revient l'écouter, puis bâtit le grand jardin. Renvoie le temps que ça lui prend.
func _histoire(eco: Economie, ici: Vector3, t: float) -> float:
	var h := eco.histoire
	h.signal_recu = true
	if h.jardin != Vector3.ZERO:
		var p: Dictionary = Histoire.PHASES[h.phase]
		eco.reserver = h.chantier < 0.0 and eco.population() >= p.habitants + 20 and (eco.pierre < p.pierre or eco.bois < p.bois)
		if h.batir():
			print("%d min : JARDIN, %s" % [int(t / 60.0), Histoire.PHASES[h.phase - 1 if h.fini else h.phase].nom])
		return 0.0
	for k in h.vestiges.size():
		if h.trouve(k) or (k == Histoire.GARDIEN and h.trouves.size() < Histoire.GARDIEN) or (k > 0 and eco.planete_vivante() < 0.36 + 0.02 * k):
			continue
		var temps := 2.0 * Globe.distance(ici, h.vestiges[k]) / eco.vitesse() + 90.0
		for i in Globe.autour(h.vestiges[k], 9.0):
			eco._mouiller(i, 9.0)
		for n in int(temps):
			eco.avancer(1.0)
		print("%d min : VESTIGE %s : %s" % [int((t + temps) / 60.0), Histoire.NOMS[k], h.ecouter(k)])
		return temps
	return 0.0

func _spirale(ecart: float, angle: float) -> Vector3:
	return Globe.avancer(Economie.BASE, Vector3(cos(angle), 0, sin(angle)), ecart)

## Chaque case retrouve son propre numéro, et les zones ne font pas de trou aux bords des faces.
func _verifier_globe() -> bool:
	var ok := true
	for i in range(0, Globe.CASES, 37):
		if Globe.case_de(Globe.centre(i)) != i:
			ok = false
	for d in [Vector3(1, 1, 0.1).normalized(), Vector3(1, 1, 1).normalized()]:
		var z := Globe.autour(d, 10.0)
		for i in z:
			if absf(Globe.distance(d, Globe.centre(i)) - z[i]) > 2.5:
				ok = false
		if z.size() < 80:
			ok = false
	# Une sauvegarde rechargée redonne la même planète.
	var a := Economie.new()
	for k in 40:
		a.arroser(Economie.BASE, 0.25)
		a.avancer(0.25)
	var b := Economie.new()
	b.charger(a.sauver(Economie.BASE))
	if absf(a.planete_vivante() - b.planete_vivante()) > 1e-5 or a.planete_vivante() <= 0.0:
		ok = false
	print("Vérifications du globe et de la sauvegarde : ", "OK" if ok else "ÉCHEC")
	return ok
