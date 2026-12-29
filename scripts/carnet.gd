## Le carnet de Pousse : où en est la partie, et ce qu'on peut faire ensuite. Il ne décide de rien, il lit la planète.
class_name Carnet
extends RefCounted

## Toutes les étapes, dans l'ordre conseillé : {id, nom, aide, fait, ou_en_est}. On peut très bien les faire autrement.
static func etapes(e: Economie, n: Callable) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	var a := e.arche
	var h := e.histoire
	var plus := func(id: String, nom: String, aide: String, fait: bool, etat := "") -> void:
		r.append({"id": id, "nom": nom, "aide": aide, "fait": fait, "etat": etat})
	var seve := func(prix: float) -> String: return "Tu as assez de sève !" if e.seve >= prix else "sève : %s sur %s" % [n.call(e.seve), n.call(prix)]
	var vert := func(but: float) -> String: return "planète vivante : %s sur %d %%" % [("%.1f" % (minf(e.planete_vivante(), but) * 100.0)).replace(".", ","), int(but * 100.0)]
	var plantes := e.plantes.size()
	var fleurs := e.plantes.filter(func(p): return p.e == 0).size()
	plus.call("arroser", "Réveiller un premier coin de terre", "Arrose la cendre : l'herbe donne de la sève en poussant.", e.cases_vertes() >= 60 or e.total_seve > 60.0, "%d carrés verts sur 60" % mini(e.cases_vertes(), 60))
	plus.call("ameliorer", "Améliorer ton arrosoir", "Au QG, à l'établi : un meilleur jet ou un réservoir plus grand.", ["debit", "reservoir", "rayon"].any(func(k): return e.niveaux[k] > 0), seve.call(12.0))
	plus.call("garage", "Construire le garage", "Sur la place, à droite du QG. Des véhicules t'y attendent.", e.garage, seve.call(Economie.PRIX_GARAGE))
	plus.call("puits", "Creuser un puits", "Loin du QG, avec la tablette : tu pourras y remplir ton réservoir.", not e.puits.is_empty(), seve.call(e.cout("puits")))
	plus.call("arche", "Ouvrir l'Arche", "À gauche de la place. C'est là que les animaux renaissent.", a.construite, seve.call(Arche.PRIX))
	plus.call("fleurs", "Planter six massifs de fleurs", "Avec la tablette, sur de l'herbe haute.", fleurs >= 6 or a.relachees() > 0, "%d sur 6" % mini(fleurs, 6))
	plus.call("animal", "Faire revenir une première espèce", "Suis la flèche verte pour trouver ses échantillons, puis va à l'Arche.", a.relachees() >= 1)
	plus.call("vehicule", "Conduire un véhicule", "Entre dans le garage et approche-toi du premier colis.", e.achetes >= 1, seve.call(Economie.VEHICULES[0].cout))
	plus.call("serre", "Agrandir le QG", "Au QG, devant la maquette : la serre donne 20 % de sève en plus.", e.modules >= 1, seve.call(Economie.MODULES[0].cout))
	plus.call("arbres", "Planter une forêt", "Sur la tablette, choisis « par forêt entière ».", plantes >= 25, "%d plantes sur 25" % mini(plantes, 25))
	plus.call("centrale", "Installer la centrale solaire", "Au QG, devant la maquette : les drones ont besoin de courant.", e.modules >= 2 or e.verrou("drone") == "", seve.call(Economie.MODULES[1].cout))
	plus.call("drone", "Construire un drone", "À l'établi : il arrose la cendre tout seul.", e.niveaux.drone + e.rendus.drone > 0, seve.call(e.cout("drone")))
	plus.call("especes", "Faire revenir quatre espèces", "Le Semeur réveillera des colons quand la vie sera assez variée.", a.relachees() >= Arche.AVANT_COLONS, "%d sur %d" % [mini(a.relachees(), Arche.AVANT_COLONS), Arche.AVANT_COLONS])
	plus.call("colons", "Accueillir les premiers colons", "Continue de reverdir : ils attendent un air respirable.", not e.colonies.is_empty(), vert.call(Economie.SEUIL_COLONS))
	plus.call("metier", "Répartir le travail d'un village", "Va parler aux colons : il faut de quoi manger, boire et bâtir.", e.villages.any(func(v): return v.installe))
	plus.call("reveiller", "Réveiller d'autres colons", "À la table des villages, quand les réserves montent et qu'il y a des maisons.", e.population() >= 12, "%d colons sur 12" % mini(e.population(), 12))
	plus.call("fonder", "Fonder un deuxième village", "À la table des villages. La planète en porte un de plus tous les 5 %.", e.villages.size() >= 2)
	plus.call("bonheur", "Rendre les villages heureux", "Nourriture, eau, maisons, arbres et animaux : heureux, ils travaillent plus vite.", e.population() >= 12 and e.bonheur_moyen() >= 80.0, "bonheur : %d %% sur 80" % mini(int(e.bonheur_moyen()), 80))
	plus.call("decouverte", "Faire une première découverte", "Place des chercheurs, puis ouvre l'onglet Découvertes de la table des villages.", not e.societe.faites.is_empty(), "savoir : %d sur 30" % mini(int(e.societe.savoir), 30))
	plus.call("salle", "Construire la salle d'arcade", "Au bout de la place. Même les jardiniers ont le droit de jouer.", e.salle, seve.call(Economie.PRIX_SALLE))
	plus.call("vestiges", "Écouter les quatre vestiges", "Fais reverdir le sol autour des ruines, puis approche-toi.", h.trouves.size() >= Histoire.GARDIEN, "%d sur %d" % [mini(h.trouves.size(), Histoire.GARDIEN), Histoire.GARDIEN])
	plus.call("gardien", "Trouver le Gardien", "Le plus lointain de tous. Il garde quelque chose.", h.jardin != Vector3.ZERO)
	plus.call("decouvertes", "Faire huit découvertes", "Plus de chercheurs, plus de savoir. Le grand jardin en aura besoin.", e.societe.faites.size() >= 8, "%d sur 8" % mini(e.societe.faites.size(), 8))
	plus.call("profonde", "Ouvrir la cendre profonde", "Ni l'eau ni les drones n'y peuvent rien : ce sont les jardiniers des villages qui l'ouvrent.", h.fini or e.profonde and e.part_profonde() < 0.02, "il en reste %d %%" % ceili(e.part_profonde() * 100.0))
	plus.call("jardin", "Bâtir le grand jardin", "Suis la flèche jusqu'au chantier.", h.fini, "étape %d sur %d" % [mini(h.phase + 1, Histoire.PHASES.size()), Histoire.PHASES.size()])
	plus.call("tout", "Reverdir la planète entière", "Il reste de la cendre sous les derniers rochers.", e.planete_vivante() >= 0.9999, vert.call(1.0))
	return r

## Une étape de l'histoire ne se dit pas avant que le joueur l'ait croisée.
static func secrete(e: Economie, id: String) -> bool:
	match id:
		"profonde": return e.part_profonde() <= 0.0
		"vestiges": return not e.histoire.signal_recu
		"gardien": return e.histoire.trouves.size() < Histoire.GARDIEN
		"jardin", "tout": return e.histoire.jardin == Vector3.ZERO
	return false

## Ce qu'on montre : la prochaine étape, puis deux autres idées. Rien de secret.
static func a_faire(e: Economie, n: Callable) -> Array[Dictionary]:
	var r: Array[Dictionary] = []
	for x in etapes(e, n):
		if not x.fait and not secrete(e, x.id) and r.size() < 3:
			r.append(x)
	return r
