## La scène du jeu : caméra, ciel, robot Pousse, base, interface. La logique est dans Economie,
## la géométrie dans Globe, le sol et l'herbe dans Planete.
extends Node3D

const CHEMIN := "user://sauvegarde2.dat"
const CHEMIN_EQUIPE := "user://sauvegarde2.equipe.dat"
const DE_COTE := "user://sauvegarde2.cote.dat"      # la partie d'avant, gardée quand on en commence une autre
static var depart := ""                 # après un rechargement : "neuve" (l'ouverture) ou "reprendre"
const ZOOM_MIN := 9.0
const ZOOM_MAX := 55.0               # la planète entière ne se voit que depuis le QG
const ESPACE_MIN := 420.0
const ESPACE_MAX := 1100.0
const NOMS_QUALITE := ["légère", "moyenne", "belle"]

var eco := Economie.new()
var planete := Planete.new()
var pousse: Pousse
var jet := MultiMeshInstance3D.new()  # l'eau qui sort de l'arrosoir
var mat_jet: ShaderMaterial
var force_jet := 0.0
var atelier: Node3D
var boutons_plantes: Array[Carte] = []
var btns_foret: Array[Button] = []
var rang_plantes: HBoxContainer
var boutons_croisees: Array[Carte] = []  # les espèces nées dans l'herbier, une fois découvertes
var lbl_refus: Label                    # pourquoi rien ne peut être planté ici
var arche: Control
var btn_arche: Button
var boutons_especes: Array[Carte] = []
var place := MeshInstance3D.new()     # la place ronde, au milieu du campement
var labo := MeshInstance3D.new()      # l'Arche, ou sa dalle en attendant
var faune := Faune.new()
var ambres := MultiMeshInstance3D.new()
var rayons := MultiMeshInstance3D.new()   # la lueur au-dessus des échantillons
var piste: HBoxContainer
var aiguille_piste: Polygon2D
var lbl_piste: Label
var but_piste := Vector3.ZERO
var village: Control
var btn_village: Button
var lbl_village: Array[Label] = []    # titre, parole, état
var fiche_village: FicheVillage            # quand on parle aux colons
var chiffres_registre: Array[Label] = []   # nourriture, eau, bois, pierre, bonheur
var btn_fonder: Button
var btn_reserver: Button                   # au grand jardin : garder bois et pierre pour lui
var onglets_registre: Array[Button] = []   # Villages, Découvertes
var page_villages: VBoxContainer
var page_savoir: VBoxContainer
var lbl_savoir: Label
var cartes_savoir := {}                    # découverte -> Carte
var titres_savoir: Array[Label] = []       # un par rangée
var avis: PanelContainer                   # l'événement qui attend une réponse
var lbl_avis: Array[Label] = []
var btn_avis: Array[Button] = []
var defile_registre: ScrollContainer
var village_ouvert := 0                    # celui dont la fiche est dépliée à la table des villages
var ou_village := -1                  # village à portée
var qui := -1                         # le colon tout près, -1 = aucun
var interlocuteur := 0
var lbl_peuple: Label
var hauteur_vue := 0.0
var en_l_air := 0.0                  # Espace : la hauteur du saut (m)
var elan_saut := 0.0                 # et sa vitesse vers le haut
var ecrase := 0.0                    # à l'arrivée, il plie un peu les jambes
var cran := 0.0                      # le sol vient de s'abaisser d'un coup : la vue le suit en douceur
var _dans_l_eau := false
var aplomb := Vector3.UP             # le « haut » du véhicule, qui suit la pente
var bec_jet := Vector3(0.44, 0.96, -0.86)
var garde := 0.0                     # de combien la vue est relevée pour passer au-dessus d'une crête
var cartes_modules: Array[Carte] = []
var batisse_qg := MeshInstance3D.new()   # le QG, à son palier
var vitrine := Node3D.new()          # les véhicules rangés au garage
var interieur := Interieur.new()     # la pièce du QG
var anciens := Anciens.new()           # les vestiges, le grand jardin, l'Arbre-Monde
var voix := Voix.new()
var reglages := Reglages.new()
var musique := Musique.new()
var carnet_ui: Control               # à gauche quand la tablette est ouverte
var lbl_carnet: RichTextLabel
var _etapes_faites := {}             # celles déjà franchies : on félicite une seule fois
var _temps_carnet := 0.0
var recit := Recit.new()             # la caméra et les sous-titres des scènes
var scenes := Scenes.new()
var semeur := Semeur.new()
var accueil := Accueil.new()
var equipage: Equipage                # les autres joueurs ; il survit au rechargement de la scène
var equipiers := {}                  # numéro -> Equipier
var equipiers_caches := false
var pont := Pont.new()               # le pont du Semeur, avant la descente
var pont_ui: Control
var lbl_code: Label
var lbl_gens: RichTextLabel
var lbl_pont: Label
var salle := Salle.new()              # la salle d'arcade
var batiment_salle := MeshInstance3D.new()
var btn_salle: Button
var copain: HBoxContainer             # en haut : l'équipier le plus proche
var aiguille_copain: Polygon2D
var lbl_copain: Label
var reprise := false                  # hôte : on rouvre la planète de l'équipage
static var annonce := ""             # à dire sur la page d'accueil, après un départ
var attente := 0.0                    # temps passé à l'accueil : la planète le rattrape quand on continue
var retour := ""                      # ce que la planète a produit pendant l'absence, à dire en entrant
var allure_forcee := 0.0
var soir_force := -1.0                # l'accueil choisit son heure et son soleil
var lumiere_forcee := Vector3.ZERO
var pied_force := Vector3.ZERO        # pendant une scène, Pousse se tient exactement là
var vestige := -1                    # le vestige à portée
var nom_piste := ""
var btn_vestige: Button
var btn_jardin: Button
var jardin: Control
var lbl_jardin: Label
var btn_batir: Button
var lbl_souvenirs: Label
var hangar := Hangar.new()           # l'intérieur du garage
var lbl_fiche: Label
var jauges_fiche: Array[ProgressBar] = []
var btn_conduire: Button
var ecran_garage: Control
var ecrans := {}                     # l'écran de chaque meuble du QG
var registre: Control                # la table des villages, aussi ouverte depuis la tablette
var lignes_registre: VBoxContainer
var lbl_registre: Label
var btn_registre: Button
var lbl_objet: Label
var boussole_qg: HBoxContainer       # en haut : la direction et la distance du QG
var aiguille: Polygon2D
var lbl_distance: Label
var garage: Control
var btn_garage: Button
var btn_pied: Button
var batiment := MeshInstance3D.new()  # le garage, ou sa dalle en attendant
var monture := Vehicule.new()        # le véhicule sous Pousse, ou celui qui l'attend dehors
var roule_seul := 0.0                # m/s : l'élan du véhicule que Pousse vient de quitter
var arrive := false                  # le véhicule appelé est en chemin
var saut := 0.0                      # 1 → 0 : Pousse saute à terre ou à bord
var depuis_saut := Vector3.ZERO
var baisse := 0.0                    # le dirigeable garé descend près du sol
var btn_vehicule: Button
var en_marche := false
var sons := Sons.new()
var btn_agrandir: Button
var coin_ecran := false              # petite fenêtre toujours visible, dans un coin
var fenetre_avant := Rect2i()
var mode_avant := 0
var foret := false                    # la tablette plante par forêts entières
var de_l_herbier := false             # la tablette propose les espèces croisées de l'herbier
var survol := -1                      # la plante dont le bouton est sous la souris
var camera := Camera3D.new()
var env := Environment.new()
var soleil := DirectionalLight3D.new()
var averse := Averse.new()                # le nuage de pluie de Meteo
var rendu := Rendu.new()               # tout ce qui embellit l'image : voir scripts/rendu.gd
var etoiles: MultiMeshInstance3D
var air: ShaderMaterial
var halo := MeshInstance3D.new()
var cosmos := MeshInstance3D.new()   # les étoiles et la nébuleuse, vues de l'espace
var mat_cosmos := ShaderMaterial.new()
var voute := MeshInstance3D.new()    # le ciel, vu du sol
var mat_ciel := ShaderMaterial.new()
var poussiere := MultiMeshInstance3D.new()
var mat_poussiere := ShaderMaterial.new()
var boussole := Vector3(0.6, 0.5, 0.62)
var inclinaison := 52.0              # la vue penche plus ou moins vers l'horizon (degrés)
var constructions := Node3D.new()

var ici := Globe.avancer(Economie.BASE, Vector3.BACK, 7.0)   # où se trouve Pousse
var avant := Vector3.FORWARD         # le haut de l'écran, posé à plat sur le sol
var regard := Vector3.FORWARD        # où Pousse regarde
var zoom := 20.0
var zoom_voulu := 20.0
var clic := false
var souris_prise := false            # la souris est capturée : elle tourne la vue
var tactile := false                 # sur un écran tactile, on garde « toucher pour marcher »
var premiere := false                # vue à la première personne
var tangage := -8.0                  # première personne : regard vers le haut ou le bas (degrés)
var _pousse_cachee := false
var _lance_vue := MeshInstance3D.new()   # la lance de Pousse, vue par ses yeux
var _perdue := 0.0
var tourne := false
var pas_de_pousse := 0.0
var espace := false                  # vue de la planète depuis le Semeur, ouverte au QG
var orbite := Basis.IDENTITY         # y = le point du globe face à la caméra, -z = le haut de l'écran
var elan := Vector2.ZERO
var repere_qg: Label3D
var btn_retour: Button
const LOGICIELS := ["SwiftShader", "Basic Render", "llvmpipe", "Software"]   # pas de carte graphique : tout est calculé par le processeur
static var _nom_lu := ""                 # demandé une seule fois : chaque question ouvre un accès de plus à la carte
var images_lourdes := 0
var qualite := 2
var qualite_auto := true
var temps_images := 0.0
var nb_images := 0
var soleil_sans_ombre := 2.5
const JOURNEE := 840.0                 # 14 minutes, dont 2 et demie de soirée
var soirees := true
var heure := 60.0
var carte := ""                       # la carte graphique utilisée
var btn_rendre := {}                     # confier un robot aux colons
var lbl_drones: Label
var img_carte: TextureRect                # la carte postale du jardin, écran « Planète vivante »
var visite := Visite.new()              # la visite en 3D d'une carte postale (lot 2)
var carte_montree := {}                 # la carte affichée à l'écran « Planète vivante » (la nôtre ou celle d'un ami)
var compte := Compte.new()               # le compte joueur du studio (lot 2)
var champ_pseudo := LineEdit.new()
var champ_mdp := LineEdit.new()
var btn_envoyer: Button
var lbl_compte: Label
var legende: Label
var champ_ami := LineEdit.new()
var liste_amis := VBoxContainer.new()
var ligne_cadeau := HBoxContainer.new()  # « Pour X : petit mot, Graines rares, Coup d'arrosoir »
var lbl_cadeau: Label
var champ_mot := LineEdit.new()
var pour_qui := ""                       # l'ami à qui on prépare un cadeau
const LEGENDE := "Ta carte postale, vue d'en haut :\nc'est ce que tes amis verront\nde ton jardin."

var ui := CanvasLayer.new()
var lbl_seves: Array[Label] = []      # la sève, affichée sur la tablette et au QG
var lbl_eau: Label
var lbl_vie: Label
var lbl_progres: Label
var jauge_vie: ProgressBar
var jauge_eau: ProgressBar
var bloc_eau: Control
var tablette: Control
var qg: Control
var btn_qg: Button
var btn_tablette: Button
var ecran: Label3D                   # l'écran posé à côté de la capsule
var boutons := {}
var temps_sauve := 0.0
var temps_ui := 1.0
var demo := false
var vie_montree := -1.0              # captures : force la couleur du ciel
var derniere_image := 0
var fleche: Polygon2D
var btn_rocher: Button
var colonies_vues := 0
var rocher := -1                     # le gros rocher à portée
var effort := -1.0                   # secondes passées à casser ce rocher, -1 = pas commencé

func _ready() -> void:
	demo = "capture" in OS.get_cmdline_user_args()
	equipage = Equipage.lui(get_tree())
	eco.suit = equipage.en_jeu and equipage.invite()
	eco.quand_verse = equipage.arrose
	get_tree().auto_accept_quit = false
	Reglages.charger()
	add_child(sons)
	_ciel()
	add_child(constructions)
	pousse = _robot()
	add_child(pousse)
	_poser(_base(), Economie.BASE, -PI / 2.0)
	_interface()
	if demo:
		_preparer_demo()
	else:
		_charger()
	eco.garder_plat()
	add_child(planete)
	planete.depart = ici
	planete.preparer(eco)
	mat_ciel.set_shader_parameter("grain", planete._grain)
	mat_cosmos.shader = preload("res://shaders/cosmos.gdshader")
	mat_cosmos.set_shader_parameter("grain", planete._grain)
	mat_cosmos.render_priority = -110
	var globe := SphereMesh.new()
	globe.radius = 4200.0
	globe.height = 8400.0
	globe.radial_segments = 24
	globe.rings = 12
	cosmos.mesh = globe
	cosmos.material_override = mat_cosmos
	cosmos.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cosmos.extra_cull_margin = 9999.0
	add_child(cosmos)
	atelier = _atelier()
	_poser(batisse_qg, Economie.BASE, -PI / 2.0)
	_poser(labo, Arche.lieu(), 0.0)
	_poser(place, Economie.place(), -PI / 2.0)
	add_child(faune)
	faune.preparer(eco, planete)
	_faire_echantillons()
	add_child(voix)
	add_child(musique)
	add_child(recit)
	recit.voix = voix
	scenes.jeu = self
	semeur.visible = false
	add_child(semeur)
	add_child(accueil)
	accueil.preparer(self)
	accueil.choisi.connect(_choix_accueil)
	add_child(reglages)
	reglages.preparer(self)
	reglages.accueil.connect(_retour_accueil)
	add_child(anciens)
	anciens.preparer(eco, planete)
	anciens.bruit = func(k: int):
		sons.jouer("casse", -9.0)
		_message("%s sort de la cendre. Approche-toi : quelque chose brille à l'intérieur." % Histoire.NOMS[k] if k != Histoire.GARDIEN else "Le Gardien se dégage de la cendre. Il serre quelque chose dans ses mains…", 8.0)
	_poser(batiment, Economie.lieu_garage(), PI)
	add_child(monture)
	_monter()
	_poser(vitrine, Economie.lieu_garage(), PI)
	_poser(batiment_salle, Economie.lieu_salle(), PI / 2.0)
	_grandir()
	add_child(interieur)
	interieur.preparer(planete)
	add_child(hangar)
	hangar.preparer(planete)
	add_child(pont)
	pont.preparer(planete)
	salle.jeu = self
	add_child(salle)
	salle.preparer(planete)
	salle.faire_ui(ui)
	_peindre()
	equipage.nouveau.connect(_equipage_change)
	equipage.refuse.connect(func(t: String): accueil.dire(t))
	_poser(atelier, Globe.avancer(Economie.BASE, Vector3(-0.9, 0, -0.5).normalized(), 10.0), 0.9)
	_montrer_constructions()
	for c in eco.colonies:
		_poser(_colonie(), c)
	planete.colonies_posees = eco.colonies.size()
	colonies_vues = eco.colonies.size()
	if eco.releve > 0.0:
		ecran.text = _pourcent(eco.releve)
	carte = _nom_carte()
	qualite_auto = Reglages.v.qualite < 0
	var perdue := _carte_perdue()
	if perdue:                           # la carte a lâché la dernière fois : on repart en douceur, quel que soit le réglage
		qualite_auto = true
	qualite = qualite_de_depart(carte, perdue) if qualite_auto else Reglages.v.qualite
	reglages.appliquer()
	add_child(rendu)
	rendu.preparer(self)
	_appliquer_qualite()
	get_window().size_changed.connect(_appliquer_qualite)
	if demo:
		_capturer.call_deferred()
	derniere_image = Time.get_ticks_msec()
	if demo:
		return
	var version := Version.new()
	add_child(version)
	version.nouvelle.connect(accueil.annoncer_version)
	version.demander()
	match depart:
		"neuve": scenes.ouverture()
		"equipe":
			equipage.monde = {}
			equipage.brancher(self)
			if equipage.neuve:
				scenes.chute()
			else:
				recit.voile = 1.0
				_message("L'équipage est au complet. Au travail !" if equipage.hote() else "Bienvenue sur la planète de %s !" % equipage.prenom(1), 8.0)
		"reprendre": commencer()
		_:
			montrer_accueil()
			if annonce != "":
				accueil._ouvrir("ensemble")
				accueil.dire(annonce)
				annonce = ""
	depart = ""
	if equipage.jeu != self:
		equipage.brancher(self)

## Pousse est au sol : la partie commence, ou reprend.
func commencer() -> void:
	if retour != "":
		_message(retour, 8.0)
	elif eco.total_seve < 1.0:
		_message("Le Semeur : « La planète est morte, Pousse. Arrose la cendre : on la réveillera ensemble. Reviens au QG pour voir nos progrès. »\n(ZQSD : marcher. Souris : regarder autour. Clic : arroser. Espace : sauter. V : voir par les yeux de Pousse.)", 15.0)

# --- Sauvegarde ------------------------------------------------------------------------------

## La partie d'essai ne touche jamais aux vraies parties.
func _seul() -> String: return CHEMIN + (".essai" + Essai.sorte() if Essai.demande() else "")
func _de_cote() -> String: return DE_COTE + (".essai" + Essai.sorte() if Essai.demande() else "")

func _charger() -> void:
	var d = null
	if equipage.en_jeu and equipage.invite():
		d = equipage.monde
		d.heure = Time.get_unix_time_from_system()
		d.vehicule = -1
		d.gare = -1
		heure = d.get("heure_du_jour", heure)
	elif equipage.en_jeu and equipage.neuve:
		ici = Globe.avancer(Economie.BASE, place_de_depart(), 7.0)
		return
	else:
		var chemin := CHEMIN_EQUIPE if equipage.en_jeu else _seul()
		if Essai.demande() and not equipage.en_jeu and not FileAccess.file_exists(chemin):
			FileAccess.open(chemin, FileAccess.WRITE).store_var(Essai.partie())
		if not FileAccess.file_exists(chemin):
			return
		var f := FileAccess.open(chemin, FileAccess.READ)
		d = f.get_var() if f else null
	if d is Dictionary and d.get("version") == 2:
		var gain := eco.charger(d)
		ici = d.ici if not eco.suit else Globe.avancer(Economie.BASE, place_de_depart(), 7.0)
		avant = Globe.tangente(ici)
		regard = avant
		if gain >= 1.0:
			retour = "Pendant ton absence, la planète a produit %s de sève." % _nombre(gain)

# --- L'accueil ---------------------------------------------------------------------------------------------------------

func partie_en_cours() -> bool:
	return eco.total_seve > 0.0 or FileAccess.file_exists(_seul())

func partie_de_cote() -> bool:
	return FileAccess.file_exists(_de_cote())

func montrer_accueil() -> void:
	accueil.montrer()
	scenes.accueil()

func _retour_accueil() -> void:
	_quitter_qg()
	_sauver()
	if equipage.actif():
		equipage.quitter()
		_recharger("")
		return
	montrer_accueil()

func _choix_accueil(quoi: String) -> void:
	match quoi:                          # on reste sur l'accueil le temps de la connexion
		"creer", "reprendre_equipe":
			reprise = quoi == "reprendre_equipe"
			equipage.creer()
			return
		"rejoindre":
			equipage.rejoindre(accueil.code.text.strip_edges())
			return
	accueil.visible = false
	scenes.quitter_accueil()
	match quoi:
		"continuer":
			semeur.visible = false
			recit.finir()
			recit.voile = 1.0
			zoom = 26.0
			zoom_voulu = 20.0
			if attente > 1.0:
				eco.rattraper(attente)
			attente = 0.0
			commencer()
			retour = ""
		"credits":
			semeur.visible = false
			scenes.credits()
		"quitter":
			get_tree().quit()                # rien n'a bougé depuis l'accueil : la partie est déjà enregistrée
		"neuve":
			if not partie_en_cours():
				semeur.visible = false
				scenes.ouverture()
				return
			if FileAccess.file_exists(_seul()):
				DirAccess.rename_absolute(_seul(), _de_cote())
			_recharger("neuve")
		"avant":
			if FileAccess.file_exists(_seul()):
				DirAccess.rename_absolute(_seul(), _seul() + ".echange")
			DirAccess.rename_absolute(_de_cote(), _seul())
			if FileAccess.file_exists(_seul() + ".echange"):
				DirAccess.rename_absolute(_seul() + ".echange", _de_cote())
			_recharger("reprendre")

# --- L'équipage -------------------------------------------------------------------------------------------------------

func _equipage_change() -> void:
	if accueil.visible and equipage.actif():
		if equipage.invite() and not equipage.gens.is_empty() and equipage.en_jeu:
			return
		if not pont.ouverte:
			accueil.visible = false
			scenes.quitter_accueil()
			recit.finir()
			recit.voile = 1.0
			entrer_au_pont()
	_afficher_pont()

## À bord du Semeur : seul avant une nouvelle partie, ou avec l'équipage en attendant le départ.
func entrer_au_pont() -> void:
	recit.voile = 1.0
	pont.entrer(0, 0.0, [])
	if equipage.actif():
		pont.ou.x = [0.0, 1.5, -1.5, 3.0, -3.0, 0.7][equipage.moi - 1]
	clic = false
	pousse.visible = true
	_afficher_pont()
	if equipage.actif():
		return
	_message("Le Semeur : « Te voilà réveillé, petit jardinier. Fais un tour si tu veux. Quand tu seras prêt, la capsule t'attend, à droite. »\n(Clique pour marcher, ou ZQSD. E pour utiliser.)", 16.0)

func _peindre() -> void:
	if _lance_vue.get_parent() == null:
		_lance_vue.mesh = Pousse._maille("lance")
		_lance_vue.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_lance_vue.visible = false
		camera.add_child(_lance_vue)
	Pousse.repeindre(_lance_vue, Equipage.COULEURS[equipage.couleur])
	for p in [pousse, interieur.pousse, hangar.pousse, pont.pousse, salle.pousse]:
		p.peindre(Equipage.COULEURS[equipage.couleur])

func _afficher_pont() -> void:
	pont_ui.visible = pont.ouverte
	if not pont.ouverte:
		return
	lbl_code.get_parent().get_parent().visible = equipage.actif()
	lbl_code.text = equipage.code
	var t := ""
	for id in equipage.gens:
		t += "[color=#%s]%s%s[/color]     " % [equipage.teinte(id).lerp(Color.WHITE, 0.25).to_html(false), str(equipage.gens[id].nom).replace("[", ""), " (capitaine)" if id == 1 else ""]
	lbl_gens.text = "[center]%s[/center]" % t.strip_edges()

func _utiliser_pont(id: String) -> void:
	match id:
		"capsule":
			if pont._depart != 0.0:
				return
			if equipage.invite():
				_message("%s est capitaine : la descente se lance quand cette personne monte dans la capsule." % equipage.prenom(1), 6.0)
			elif equipage.hote():
				if not reprise and FileAccess.file_exists(CHEMIN_EQUIPE):
					DirAccess.rename_absolute(CHEMIN_EQUIPE, CHEMIN_EQUIPE + ".avant")
				equipage.lancer(not reprise)
			else:
				pont.partir(func():
					pont.quitter()
					_afficher_pont()
					scenes.chute())
		"baie": _message("Une planète entière, sans une feuille. On distingue de vieilles lignes sous la cendre… comme des chemins.", 7.0)
		"dormeurs": _message("Le Semeur : « Ils rêvent de forêts. Certains sourient. Ne fais pas trop de bruit. »", 7.0)
		"porte":
			pont.quitter()
			_afficher_pont()
			sons.chanson(false)
			equipage.quitter()
			_recharger("")

## Où chacun se tient en sortant de la capsule : une rangée, face à la place.
func place_de_depart() -> Vector3:
	return Vector3([0.0, 1.7, -1.7, 3.4, -3.4, 5.0][maxi(equipage.moi, 1) - 1], 0, 7.0).normalized()

func lieu() -> int:
	if espace or (recit.actif and equipiers_caches) or accueil.visible:
		return Equipage.ABSENT
	return Equipage.PONT if pont.ouverte else (Equipage.QG if qg.visible else (Equipage.GARAGE if garage.visible else (Equipage.SALLE if salle.ouverte else Equipage.DEHORS)))

## Ce que les autres voient de moi : lieu, position, regard, vitesse, jet, véhicule, eau.
func ma_place() -> Array:
	var p := _dedans()
	if p:
		return [lieu(), p.ou, p.cap, p.allure if p.bouge else 0.0, 0.0, -1, 1.0]
	return [lieu(), pied_force.normalized() if pied_force != Vector3.ZERO else ici * (1.0 + en_l_air / Globe.RAYON), regard, allure_forcee if allure_forcee > 0.0 else (eco.vitesse() if en_marche else 0.0), force_jet, eco.vehicule, eco.reserve / maxf(1.0, eco.capacite())]

func _animer_equipiers(dt: float) -> void:
	for id in equipiers.keys():
		if not equipage.gens.has(id) or not equipage.actif():
			equipiers[id].queue_free()
			equipiers.erase(id)
	var proche := Vector3.ZERO
	var qui_ := 0
	for id in equipage.places:
		if id == equipage.moi:
			continue
		if not equipiers.has(id):
			var e := Equipier.new()
			add_child(e)
			e.preparer(self, id)
			equipiers[id] = e
		var p: Array = equipage.places[id]
		equipiers[id].animer(dt, p, self, _dedans())
		if p[0] == Equipage.DEHORS and (proche == Vector3.ZERO or ici.dot(p[1]) > ici.dot(proche)):
			proche = p[1]
			qui_ = id
	var loin := Globe.distance(ici, proche) if proche != Vector3.ZERO else 0.0
	copain.visible = loin > 28.0
	if copain.visible:
		lbl_copain.text = "%s  %d m" % [equipage.prenom(qui_), int(loin)]
		aiguille_copain.color = equipage.teinte(qui_)
		var vers := proche - ici * proche.dot(ici)
		aiguille_copain.rotation = atan2(vers.dot(avant.cross(ici)), vers.dot(avant))

## Un vestige parle : l'histoire avance pour tout le monde.
func ecouter(k: int) -> void:
	var nouveau := not eco.histoire.trouve(k)
	eco.histoire.ecouter(k)              # tout de suite ici : la scène commence
	if not equipage.actif():
		return
	if equipage.invite():
		equipage.faire("ecouter", [k], func(_ok): pass)
	else:
		equipage.apres("ecouter")
	if nouveau:
		equipage.envoyer("dit", "%s a réveillé un souvenir des anciens jardiniers. Il t'attend sur l'étagère du QG." % equipage.nom)

func dire_equipage(t: String) -> void:
	if not accueil.visible and not recit.actif:
		_message(t, 5.0)
		sons.jouer("foret", -14.0)

func saluer() -> void:
	(_dedans().pousse if _dedans() else pousse)._joie = 2.0
	sons.jouer("plante", -8.0)
	equipage.envoyer("salut")

func salut_de(id: int) -> void:
	if equipiers.has(id):
		equipiers[id].corps._joie = 2.0
		equipiers[id].corps._plante = 0.9
		if equipiers[id].visible:
			sons.jouer("plante", -14.0)

## L'équipage n'existe plus (l'hôte est parti, ou la liaison est coupée) : retour à l'accueil.
func fin_equipage(texte: String) -> void:
	annonce = texte
	pont.quitter()
	_recharger("")

## La graine de l'Arbre-Monde est plantée : tout l'équipage regarde la fin.
func fin_commune() -> void:
	_quitter_qg()
	_quitter_garage()
	for f in [jardin, tablette, village, arche, registre]:
		f.visible = false
	if eco.vehicule >= 0:
		saut = 0.0
		_monter_ou_descendre()
	scenes.fin()

func _faire(action: String, args: Array, suite: Callable) -> void:
	equipage.faire(action, args, suite)

## La planète a changé (par moi ou par un autre) : on met les modèles à jour.
func montrer_changements(action: String) -> void:
	_montrer_constructions()
	if eco.rochers_changes or action == "casser":
		eco.rochers_changes = false
		planete.montrer_rochers()
	if action in ["tout", "ramasser", "arche", "espece"]:
		_montrer_echantillons()
	if action in ["tout", "salle", "module", "garage", "vehicule", "arche", "espece"]:
		_grandir()
		if garage.visible:
			hangar.meubler(_palier_garage())
		if qg.visible:
			interieur.meubler(eco.modules)
	temps_ui = 1.0

func _recharger(comment: String) -> void:
	if not is_processing():
		return
	equipage.brancher(null)
	for x in equipage.nouveau.get_connections() + equipage.refuse.get_connections():
		x.signal.disconnect(x.callable)
	eco.quand_verse = Callable()
	depart = comment
	set_process(false)
	for v in eco.villages:               # ces objets se tiennent l'un l'autre : on les sépare pour rendre la mémoire
		v.eco = null
	eco.arche.eco = null
	eco.histoire.eco = null
	get_tree().reload_current_scene.call_deferred()

func _sauver() -> void:
	if demo or accueil.visible or pont.ouverte or eco.suit or not is_processing() or (recit.actif and eco.total_seve < 1.0):
		return
	var chemin := CHEMIN_EQUIPE if equipage.en_jeu else _seul()
	var f := FileAccess.open(chemin + ".tmp", FileAccess.WRITE)
	if f:
		f.store_var(eco.sauver(ici))
		f.close()
		DirAccess.rename_absolute(chemin + ".tmp", chemin)

func _notification(quoi: int) -> void:
	if quoi == NOTIFICATION_WM_CLOSE_REQUEST:
		_sauver()
		get_tree().quit()
	elif quoi == NOTIFICATION_APPLICATION_FOCUS_OUT and temps_sauve > 1.0:
		temps_sauve = 0.0
		_sauver()

# --- Captures d'écran automatiques --------------------------------------------------------------

## -- capture chemin.png [zoom]
func _preparer_demo() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 2:
		zoom = float(args[2])
		zoom_voulu = zoom
	eco.niveaux.rayon = 5
	eco.niveaux.debit = 8
	for k in 260:
		eco.reserve = 50.0
		eco.arroser(Globe.avancer(ici, Vector3(cos(k * 0.61), 0, sin(k * 0.61)), 1.1 * sqrt(k) + 3.0 * sin(k * 0.2)), 0.4)
	eco.niveaux.portee = 5
	for k in 9:
		var d := Globe.avancer(ici, Vector3(cos(k * 2.1), 0, sin(k * 2.1)), 35.0 + 14.0 * k)
		eco.seve = 1e9
		eco.acheter("puits" if k % 3 == 2 else "arroseur", d)
	eco.modules = maxi(eco.modules, 2)
	for k in 7:
		eco.seve = 1e12
		eco.niveaux.drone_zone = 2
		eco.acheter("drone")
	for k in 12:
		eco._grand_pas(20.0)
	eco.total_seve = 1e6
	for k in 46:
		eco.seve = 1e12
		var e := [0, 0, 1, 2, 0, 3, 1, 0, 2, 4][k % 10] as int
		eco.planter(e, Globe.avancer(Economie.BASE, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 9.0 + 2.9 * sqrt(k) * 1.6))
	eco._grandir(400.0)
	eco._grandir(1.0)
	for k in 160:
		eco._tic(0.1)
	eco.seve = 1840.0
	eco.reserve = 21.0
	avant = Vector3(-1, 0, -0.3).normalized()
	regard = Vector3(0.5, 0, 1).normalized()
	ici = Globe.avancer(ici, Vector3(0.6, 0, 1).normalized(), 11.0)

func _capturer() -> void:
	var args := OS.get_cmdline_user_args()
	if args.size() > 3:
		ici = Globe.avancer(Economie.BASE, Vector3(0.3, 0, 1).normalized(), 7.0)
		avant = Vector3.FORWARD
		if args[3].begins_with("qualite"):    # qualite0:1.4 = niveau 0, soleil x 1.4 (pour régler la lumière)
			qualite = int(args[3].substr(7, 1))
			if args[3].contains(":"):
				soleil_sans_ombre = float(args[3].get_slice(":", 1))
			_appliquer_qualite()
		elif args[3].begins_with("yeux"):        # yeux-10 : première personne, regard à -10 degrés
			premiere = true
			ici = Globe.avancer(Economie.BASE, Vector3(0.35, 0, 1).normalized(), 27.0)
			tangage = float(args[3].substr(4))
		elif args[3] == "mont":                  # une montagne : numéro, angle, distance (part du rayon), vert ?, véhicule
			var m: Array = Globe.MONTS[int(args[4])]
			ici = Globe.avancer(m[0], Globe.tangente(m[0]).rotated(m[0], float(args[5])), m[1] * float(args[6]))
			avant = (m[0] - ici * ici.dot(m[0])).normalized()
			regard = avant
			inclinaison = 76.0
			if args.size() > 7 and args[7] == "vert":
				for i in Globe.autour(m[0], m[1] + 30.0):
					eco.vie[i] = 1.0
					eco.octets[i * 2] = 255
					eco.terrain[Economie.bloc_de(i)] = 0
				for k in 90:
					eco.plantes.append({"e": 1 + k % 4, "d": Globe.avancer(ici, avant.rotated(ici, k * 2.4), 5.0 * sqrt(k) + 3.0), "age": 900.0, "cadeau": true})
			if args.size() > 8 and int(args[8]) >= 0:
				eco.achetes = 10
				eco.conduire(int(args[8]))
				_monter()
		elif args[3] == "lac":                   # un lac : numéro, part dégelée, mètres de la rive (négatif : dans l'eau), angle, véhicule, saut, inclinaison
			var num := int(args[4])
			var l: Dictionary = Globe.bassins.lacs[num]
			var c: Vector3 = l.centre
			for i in Globe.autour(c, l.etendue + 45.0):
				if eco.terrain[Economie.bloc_de(i)] == Economie.EPAISSE:
					eco.terrain[Economie.bloc_de(i)] = 0
				if Globe.rive_case(i) < -9.0 and eco.terrain[Economie.bloc_de(i)] == 0:
					eco.vie[i] = 1.0
					eco.octets[i * 2] = 255
			var blocs: PackedInt32Array = Globe.bassins.blocs[num]
			if float(args[5]) > 0.0:             # d'abord un bloc, puis de proche en proche
				var depuis := Globe.avancer(c, Globe.tangente(c).rotated(c, float(args[7])), l.etendue)
				var bord: int = Array(blocs).reduce(func(x, y): return x if Globe.distance(Economie._centre_bloc(x), depuis) < Globe.distance(Economie._centre_bloc(y), depuis) else y)
				eco._changer_bloc(bord, 0)
				while eco._fontes.has(num) and eco._fontes[num].size() > blocs.size() * (1.0 - float(args[5])):
					eco._surveiller_lacs(1.0)
			for i in Globe.autour(c, l.etendue + 12.0):      # l'eau de la rive a eu le temps d'y faire pousser l'herbe
				if eco.eau[i] > 0.5:
					eco.vie[i] = 1.0
					eco.octets[i * 2] = 255
			for k in 8:
				eco.arche.etats[k].etat = Arche.LIBRE
			eco._somme_vie = Globe.CASES * 0.2
			for k in 160:
				var d := Globe.avancer(c, Globe.tangente(c).rotated(c, k * 2.4), 4.6 * sqrt(k) + 8.0)
				if Globe.rive(d) < -3.0:
					eco.plantes.append({"e": 1 + k % 4, "d": d, "age": 900.0, "cadeau": true})
			c = l.fosses[0][0]
			ici = c
			while Globe.rive(ici) > -float(args[6]):
				ici = Globe.avancer(ici, Globe.tangente(c).rotated(c, float(args[7])), 0.5)
			avant = (c - ici * ici.dot(c)).normalized()
			regard = avant
			inclinaison = 74.0
			if args.size() > 8 and int(args[8]) >= 0:
				eco.achetes = 10
				eco.conduire(int(args[8]))
				_monter()
			if args.size() > 10:
				inclinaison = float(args[10])
			if args.size() > 9 and float(args[9]) >= 0.0:
				en_l_air = float(args[9])
				eco.drones.clear()
				for k in 3:
					eco._nouveau_drone()
					eco.drones[k].merge({"ici": Globe.avancer(c, Globe.tangente(c), 3.0 * k - 3.0), "etat": "boit", "bas": 1.0, "travail": -99.0, "soif": true}, true)
					eco.drones[k].but = eco.drones[k].ici
			for n in 60:
				planete.lacs.animer(2.0, ici, true)
			for n in 400:
				faune.animer(ici, true, 0.05)
		elif args[3] == "flou":                  # la vue tourne vite : le flou de mouvement
			rendu.essai_flou = true
		elif args[3] == "arrose":
			ici = Globe.avancer(Economie.BASE, Vector3(1, 0, 0.05).normalized(), 130.0)
			for k in 60:
				ici = Globe.avancer(ici, Vector3(0.9, 0, -0.5), 0.2)
				eco.reserve = 30.0
				eco.arroser(ici, 0.1)
		elif args[3] == "rocher":
			ici = Globe.avancer(eco.rochers[0], Vector3(0.4, 0, 1), 5.0)
			eco.decouvertes = {}
		elif args[3] == "glace":
			for k in eco.terrain.size():
				var d := Economie._centre_bloc(k)
				if eco.terrain[k] == Economie.GLACE and Globe.distance(d, Economie.BASE) < 190.0:
					ici = d
					break
			eco.seve = 1e6
			_acheter("balise")
			for k in 300:
				eco._tic(0.1)
			ici = Globe.avancer(ici, Vector3(0.1, 0, 1), 16.0)
		elif args[3] == "foret":
			eco.total_seve = 1e7
			ici = Globe.avancer(Economie.BASE, Vector3(-1, 0, 0.5).normalized(), 16.0)
			for k in 7:
				eco.seve = 1e12
				eco.planter_foret([4, 2, 3, 1, 2, 3, 0][k], Globe.avancer(ici, Vector3(cos(k * 0.9), 0, sin(k * 0.9)), 17.0))
			eco.modules = 3
			for k in 3:
				eco.acheter("forestier")
				eco.forestiers[k].ici = Globe.avancer(ici, Vector3(cos(k * 2.0), 0, sin(k * 2.0)), 5.0)
			eco._grandir(500.0)
			eco.seve = 5e5
			foret = true
			_basculer_tablette()
		elif args[3] == "atelier" or args[3] == "drones":
			ici = Globe.avancer(Economie.BASE, Vector3(-0.9, 0, -0.5).normalized(), 17.0)
			avant = (Economie.BASE - ici * ici.dot(Economie.BASE)).normalized()
			regard = avant
			inclinaison = 66.0
			if args[3] == "drones":
				ici = Globe.avancer(Economie.BASE, Vector3(0.2, 0, 1).normalized(), 40.0)
				for k in eco.drones.size():
					eco.drones[k].ici = Globe.avancer(ici, Vector3(cos(k * 2.4), 0, sin(k * 2.4)), 3.0 + 2.0 * k)
					eco.drones[k].etat = "attend" if k == 1 else "arrose"
					eco.drones[k].but = eco.drones[k].ici
				_poser(_puits(), Globe.avancer(ici, avant + avant.cross(ici) * 0.7, 6.0))
				_poser(_arroseur(), Globe.avancer(ici, avant - avant.cross(ici) * 0.6, 5.0))
				_poser(_balise(), Globe.avancer(ici, avant - avant.cross(ici) * 1.6, 5.0))
		elif args[3] == "coin":
			_basculer_coin()
		elif args[3].begins_with("vue"):      # vue0 = planète morte, vue1 = vivante, à hauteur d'horizon
			inclinaison = 76.0
			vie_montree = float(args[3].substr(3))
		elif args[3].begins_with("vehicule"):
			eco.garage = true
			eco.achetes = 10
			eco.niveaux.rayon = 2
			eco.conduire(int(args[3].substr(8)))
			_monter()
			ici = Globe.avancer(Economie.BASE, Vector3(0.2, 0, 1).normalized(), 26.0)
			regard = Vector3(0.85, 0, 0.35).normalized()
			inclinaison = 62.0
		elif args[3].begins_with("gare"):      # gare4 : descendu du buggy en marche
			eco.garage = true
			eco.achetes = 10
			eco.conduire(int(args[3].substr(4)))
			_monter()
			ici = Globe.avancer(Economie.BASE, Vector3(0.2, 0, 1).normalized(), 26.0)
			regard = Vector3(0.95, 0, -0.35).normalized()
			inclinaison = 62.0
			en_marche = true
			_monter_ou_descendre()
		elif args[3] == "modules":
			eco.modules = 5
			_grandir()
			ici = Globe.avancer(Economie.BASE, Vector3(-0.4, 0, 1).normalized(), 18.0)
			inclinaison = 60.0
		elif args[3].begins_with("centre"):      # le campement au complet
			eco.modules = 5
			eco.garage = true
			eco.achetes = 9
			eco.arche.construite = true
			eco.salle = true
			for k in 5:
				eco.arche.etats[k].etat = Arche.LIBRE
			eco.plantes = eco.plantes.filter(func(p): return not Economie.au_centre(p.d, 0.5))
			eco.plantes_changees = true
			_grandir()
			ici = Globe.avancer(Economie.BASE, Vector3.BACK, 16.0)
			inclinaison = float(args[3].substr(6)) if args[3].length() > 6 else 50.0
			if args[3] == "centre64":            # la façade de la salle d'arcade
				ici = Globe.avancer(Economie.BASE, Vector3.BACK, 14.0)
				avant = Vector3.BACK
				eco.plantes.clear()
		elif args[3] == "essai":             # le parcours complet : garage, dix véhicules, QG, retour
			ici = Globe.avancer(Economie.lieu_garage(), Vector3(0.3, 0, 1), 5.0)
			eco.garage = false
			eco.seve = 1e12
			_basculer_garage()
			for k in 10:
				if not garage.visible:
					_basculer_garage()
				hangar.vers_meuble = str(k)
				var attente_ := 0.0
				while hangar.ouvert != str(k) and attente_ < 15.0:
					_ouvrir_fiche(hangar.animer(0.05, Vector2.ZERO))
					attente_ += 0.05
				print("ESSAI place %d : atteinte en %.1f s, « %s »" % [k, attente_, btn_conduire.text])
				_choisir_vehicule(k)
				_choisir_vehicule(k)
				clic = k % 2 == 0
				for n in 3:
					await get_tree().process_frame
				print("ESSAI %d : au volant de %d, %s, zone %.1f m, %.1f m/s, %.0f s d'eau" % [k, eco.vehicule, Economie.VEHICULES[k].nom, eco.rayon_arrosoir(), eco.vitesse(), eco.capacite()])
			clic = false
			garage.visible = false
			var depart := ici
			for k in [4, 9]:                     # sauter en marche, s'éloigner, l'appeler, remonter
				eco.conduire(k)
				_monter()
				ici = Globe.avancer(depart, Vector3(0, 0, 1), 60.0)
				en_marche = true
				_monter_ou_descendre()
				for n in 60:
					_garer(0.1)
				var recule := Globe.distance(ici, eco.lieu_gare)
				ici = Globe.avancer(ici, Vector3(0, 0, 1), 200.0)
				saut = 0.0
				var e2 := Economie.new()
				e2.charger(eco.sauver(ici))
				_monter_ou_descendre()
				for n in 90:
					_garer(0.1)
				print("ESSAI descendu de %d : arrêté à %.1f m, rappelé à %.1f m, sauvegardé %d, conduit %d" % [k, recule, Globe.distance(ici, eco.lieu_gare), e2.gare, eco.vehicule])
				_monter_ou_descendre()
				print("   remonté : ", eco.vehicule)
				saut = 0.0
			ici = depart
			for k in 5:
				_ameliorer_qg()
			ici = Globe.avancer(ici, Vector3(1, 0, 0), 700.0)
			for n in 3:
				await get_tree().process_frame
			print("ESSAI loin : ", lbl_distance.text)
			_basculer_qg()
			print("ESSAI QG à distance : ", qg.visible)
			_basculer_qg()
			_basculer_qg()
			for id in ["etabli", "villages", "plan", "planete"]:      # Pousse rejoint chaque objet à pied
				interieur.vers_meuble = id
				var temps_ := 0.0
				while interieur.ouvert != id and temps_ < 12.0:
					_ouvrir_meuble(interieur.animer(0.05, Vector2.ZERO))
					temps_ += 0.05
				print("ESSAI objet %s : %s en %.1f s" % [id, "ouvert" if ecrans[id].visible else "PAS ATTEINT", temps_])
				_fermer_meuble()
			_ouvrir_meuble("espace")
			var dans := espace
			_quitter_espace()
			print("ESSAI hublot : %s, retour dans la pièce : %s" % [dans, qg.visible])
			_quitter_qg()
			_teleporter()
			print("ESSAI retour : %.0f m du QG" % Globe.distance(ici, Economie.BASE))
			ici = Globe.avancer(Economie.BASE, Vector3(-0.3, 0, 1).normalized(), 24.0)
			inclinaison = 60.0
			var e := Economie.new()
			e.charger(eco.sauver(ici))
			print("ESSAI sauvegarde : véhicule %d, %d achetés, %d modules, %d plantes" % [e.vehicule, e.achetes, e.modules, e.plantes.size()])
		elif args[3].begins_with("arche"):    # arche1 : le panneau ; arche2 : les animaux autour de Pousse
			eco.arche.construite = true
			_grandir()
			for k in 8:
				eco.arche.etats[k] = {"ech": Arche.ESPECES[k].ech, "etat": Arche.LIBRE if args[3] == "arche2" else [3, 3, 2, 1, 0, 0, 0, 0][k], "t": 50.0}
			eco.arche.etats[4].ech = 2 if args[3] == "arche2" else 1
			ici = Globe.avancer(Arche.lieu(), Vector3(0.3, 0, 1).normalized(), 6.0)
			for k in 3:
				await get_tree().process_frame
			if args[3] == "arche3":              # ramasser et découvrir pour de vrai
				demo = false
				eco.arche.etats[4].ech = 0
				ici = eco.arche.lieux[0].d
				_explorer()
				print("ESSAI ramassé : ", eco.arche.lieux[0].pris, "  reste affiché : ", ambres.multimesh.visible_instance_count)
				for k in 30:
					eco.arche._pas += 1
					eco.arche._semer_loin()
				ici = eco.arche.surprises[0].d
				_explorer()
				print("ESSAI surprises : %d, vue : %s" % [eco.arche.surprises.size(), eco.arche.surprises[0].vu])
				ici = Globe.avancer(Arche.lieu(), Vector3(0.3, 0, 1).normalized(), 6.0)
				eco.arche.etats[4] = {"ech": 1, "etat": Arche.CHERCHER, "t": 0.0}
				for k in 4:
					eco.arche.etats[k].etat = Arche.LIBRE
				_explorer()
				demo = true
			elif args[3] == "arche1":
				_basculer_arche()
			else:
				inclinaison = 66.0
				for k in 60:
					faune.animer(ici, true, 0.1)
				for k in 8:                      # rassemblés pour la photo
					for n in faune._betes[k].size():
						faune._betes[k][n].d = Globe.avancer(ici, Vector3(cos(k * 0.8 + n * 1.9), 0, sin(k * 0.8 + n * 1.9)), 4.0 + n * 1.5 + k * 0.3)
						faune._betes[k][n].but = faune._betes[k][n].d
						faune._betes[k][n].pause = 9.0 if n % 2 and k in [3, 4, 5, 6] else 0.0
						faune._betes[k][n].calme = 1.0 if n % 2 and k in [3, 4, 5, 6] else 0.0
		elif args[3].begins_with("vitrine"):   # un pré vivant avec toutes les plantes, au bord de la cendre
			eco.plantes.clear()
			ici = Globe.avancer(Economie.BASE, Vector3(-0.6, 0, -1).normalized(), 70.0)
			for d in Globe.autour(Globe.avancer(ici, avant, 14.0), 34.0):
				eco.vie[d] = 1.0
				eco.octets[d * 2] = 255
			eco.change.fill(true)
			var t := Globe.tangente(ici)
			for k in 260:
				var d := Globe.avancer(ici, t.rotated(ici, k * 2.39996), 3.0 + 2.9 * sqrt(k * 1.0))
				var e: int = [0, 1, 2, 3, 4, 0, 2, 1, 3, 0][k % 10]
				if eco.refus_plante(e, d) == "":
					eco.plantes.append({"e": e, "d": d, "age": 9999.0})
			if args[3] == "vitrine-herbier":  # une plante sur deux est une espèce croisée, et la tablette les propose
				eco.herbier.trouvees = range(Herbier.CROISEMENTS.size())
				for k in eco.plantes.size():
					var x := range(Herbier.CROISEMENTS.size()).filter(func(n): return Herbier.CROISEMENTS[n].base == eco.plantes[k].e)
					if k % 2 == 1 and not x.is_empty():
						eco.plantes[k].x = x[k / 2 % x.size()]
				eco.seve = 5000.0
				eco.total_seve = 1.0e6
				de_l_herbier = true
				_basculer_tablette.call_deferred()
			eco.plantes_changees = true
			vie_montree = 1.0
			inclinaison = 70.0 if args[3] == "vitrine" else 45.0
			if args[3] == "vitrine3":
				inclinaison = 72.0
				ici = Globe.avancer(ici, avant, -26.0)
		elif args[3].begins_with("village") or args[3] == "chemin":
			eco.plantes = eco.plantes.filter(func(p): return p.e < 4)
			eco.colonies.append(Globe.avancer(Economie.BASE, Vector3(0.1, 0, 1).normalized(), 42.0))
			for d in Globe.autour(eco.colonies[0], 45.0):
				eco._mouiller(d, 1.0)
			for k in 12:
				eco._grand_pas(20.0)
			eco._fonder()
			var v := eco.villages[0]
			if args[3] in ["village3", "village4", "chemin"]:
				eco.nourriture = 9000.0
				eco.bois = 3000.0
				eco.pierre = 3000.0
				v.metier = 1
				for k in 4000:
					v.vivre(1.0)
					if k % 60 == 59 and v.habitants < v.places():
						v.accueillir(1)
						v.postes[1] += 1
				for q in 60:
					eco._pousser(q % 8, 1.0)
				inclinaison = 62.0
				heure = 750.0 if args[3] == "village4" else 60.0
				if args[3] == "village4":           # le soir, sur le chemin, la tête un peu levée
					inclinaison = 72.0
				print("ESSAI bourg : ", v.rang(), " ", v.batiments, " chemin ", v.chemin.size(), v.chemin_fini)
			if args[3] in ["village3", "village4", "villagetable", "villagebrume"]:     # avec les pièces des vieux drones
				eco.pieces = 60
				v.metier = 1
				v.habitants = maxi(v.habitants, 8)
				for k in 3:
					print("ESSAI équipement : ", v.equiper(k))
			for m in [0, 1, 0]:
				v.metier = m
				for k in 500:
					v.vivre(1.0)
			for c in v.champs:
				c.age = 100.0
			for liste in [v.cabanes, v.batiments]:
				for m in liste:
					m.fait = 1.0
			v.habitants = maxi(v.habitants, 14)
			v.equilibrer()
			if args[3] == "village2":           # réglé à la main, avec des nouveaux sans travail
				v.habitants += 3
				v.auto = false
			v.regarder()
			eco.eau_a_boire = 46.0
			eco.capsules = 9.0
			print("ESSAI village : %d habitants, %d champs, %d cabanes, nourriture %.0f, bois %.0f" % [v.habitants, v.champs.size(), v.cabanes.size(), eco.nourriture, eco.bois])
			_poser(_colonie(), eco.colonies[0])
			colonies_vues = 1
			planete.colonies_posees = 1
			ici = Globe.avancer(eco.colonies[0], Vector3(0.2, 0, 1), 9.0)
			if args[3] == "chemin":
				inclinaison = 35.0
				ici = v.chemin[v.chemin.size() / 2]
				avant = (v.centre - ici * ici.dot(v.centre)).normalized()
			if args[3] == "villagebrume":
				var tour := v.lieu(v.equipements[2])
				ici = Globe.avancer(tour, v.lieu(v.equipements[1]) - tour, 8.0)
				avant = (tour - ici * ici.dot(tour)).normalized()
				regard = avant
				inclinaison = 72.0
			if args[3] == "village4":
				ici = Globe.avancer(v.lampes()[9], Vector3(0.5, 0, 1), 3.0)
				avant = (v.centre - ici * ici.dot(v.centre)).normalized()
				regard = avant
			if args[3] in ["villagesavoir", "villageavis"]:
				eco.societe.savoir = 128.0
				eco.societe.faites = ["irrigation", "puits"]
				eco.societe.evenement = 1 if args[3] == "villageavis" else -1
				if args[3] == "villagesavoir":
					_page_registre(1)
			if args[3] in ["villagetable", "villagesavoir", "villageavis"]:
				eco.modules = 2
				_entrer()
				_ouvrir_meuble("villages")
				_rafraichir_ui()
				for k in 40:
					interieur.animer(0.05, Vector2.ZERO)
					interieur.placer_camera(camera, 0.1)
			if args[3] == "villagechamp":
				for k in v.champs.size():
					v.champs[k].age = Village.DUREE_CULTURE[v.champs[k].c] * [0.98, 0.98, 0.98, 0.5, 0.1, 0.6][k]
					v.champs[k].n = 1
				eco.villages_changes = true
				ici = Globe.avancer(v.lieu(v.champs[1]), v.lieu(v.champs[0]) - v.lieu(v.champs[1]), 6.0)
				avant = (v.lieu(v.champs[1]) - ici * ici.dot(v.lieu(v.champs[1]))).normalized()
				inclinaison = 58.0
			if args[3] == "village2":
				for k in 3:
					await get_tree().process_frame
				_chercher_village()
				_basculer_village()
		elif args[3] == "profonde":
			eco.fonder_village()
			for i in Globe.CASES:
				if Globe.centre(i).y > 0.62 or eco.terrain[Economie.bloc_de(i)] == Economie.EPAISSE and Globe.centre(i).x > 0.0:
					eco.vie[i] = 1.0
			eco.colonies.append(Economie.BASE)
			eco._fonder()
			eco._somme_vie = 0.46 * Globe.CASES
			eco._montrer_profonde()
			eco.villages.clear()
			eco.colonies.clear()
			colonies_vues = 0
			for k in Economie.BLOCS:
				var d := Economie._centre_bloc(k)
				if eco.terrain[k] == Economie.PROFONDE and d.y > 0.5:
					ici = d
					break
			print("ESSAI profonde : %.1f %%" % (eco.part_profonde() * 100.0))
			for k in 14:
				eco.ouvrir_cendre(Globe.avancer(ici, Vector3(0.3, 1, 0), 24.0 + k))
			for k in 12:
				eco._grand_pas(10.0)
			inclinaison = 62.0
		elif args[3] == "garage":
			eco.garage = true
			eco.achetes = 3
			eco.conduire(2)
			_monter()
			_grandir()
			ici = Globe.avancer(Economie.lieu_garage(), Vector3(0.3, 0, 1), 6.0)
			if zoom > 15.0:
				_basculer_garage()
		elif args[3] == "epaisse":
			for k in eco.terrain.size():
				var d := Economie._centre_bloc(k)
				if eco.terrain[k] == Economie.EPAISSE and Globe.distance(d, Economie.BASE) < 90.0:
					ici = d
					break
		elif args[3].begins_with("arrivee"):  # arrivee8 : la capsule à la 8e seconde de sa descente
			eco.colonies.append(eco._lieu_colonie())
			eco.avancer(0.1)
			ici = Globe.avancer(eco.colonies[0], Vector3(0.6, 0, 1), 11.0)
			var va := Vaisseau.new()
			_poser(va, eco.colonies[0])
			colonies_vues = 1
			va.descendre()
			va.posee.connect(func():
				planete.sorties[0] = Time.get_ticks_msec() / 1000.0 - 4.0
				planete.colonies_posees = 1)
			for n in int(float(args[3].substr(7)) / 0.1):
				va._avancer(0.1)
				va._nuage.request_particles_process(0.1) if va._nuage.emitting else null
			va.set_process(false)
			inclinaison = 66.0
		elif args[3] == "evenements":        # un rocher cassé pour de vrai, puis une capsule qui atterrit
			ici = Globe.avancer(eco.rochers[0], Vector3(0.4, 0, 1), 5.0)
			for k in 6:
				await get_tree().process_frame
			_casser_rocher()
			while eco.casses[0] == 0:
				await get_tree().process_frame
			eco.colonies.append(eco._lieu_colonie())
			eco._fonder()
			ici = Globe.avancer(eco.colonies[0], Vector3(0.6, 0, 1), 9.0)
			for k in 40:
				await get_tree().process_frame
		elif args[3] == "colons":
			eco.colonies.append(eco._lieu_colonie())
			eco._fonder()
			ici = Globe.avancer(eco.colonies[0], Vector3(0.6, 0, 1), 9.0)
			_poser(_colonie(), eco.colonies[0])
			colonies_vues = 1
			planete.colonies_posees = 1
		elif args[3] == "visite":      # la visite en 3D de la planète d'un ami imaginaire, « Aube »
			for c in Globe.autour(Economie.BASE, 150.0):
				eco.vie[c] = 1.0
			for c in Globe.autour(Economie.BASE.rotated(Vector3.RIGHT, 0.8), 90.0):
				eco.vie[c] = 0.85
			for c in Globe.autour(Economie.BASE.rotated(Vector3.FORWARD, 1.1), 70.0):
				eco.vie[c] = 0.4
			var carte := Jardin.carte(eco, "Aube")
			carte.villages = [{"nom": "Les Saules", "rang": 2, "habitants": 14}, {"nom": "Brume-Haute", "rang": 1, "habitants": 7}]
			carte.plantes = 412
			carte.animaux = 5
			visite.ouvrir(Jardin.valide(JSON.parse_string(JSON.stringify(carte))))
			for k in 20:
				await get_tree().process_frame
		elif args[3] == "espace":
			_ouvrir_espace()
			zoom = zoom_voulu
			_tourner_planete(Vector2(260, 120))
		elif args[3].begins_with("qg"):      # qg3 : la pièce au palier 3 ; qg3etabli : devant l'établi
			eco.histoire.trouves.assign([2, 0, 3])
			eco.modules = int(args[3].substr(2, 1))
			_grandir()
			_basculer_qg()
			interieur.ou = Vector3(1.6, 0, 2.6)
			if args[3].length() > 3:
				interieur.ou = interieur.devant(args[3].substr(3))
				if args[3].ends_with("planete"):      # un peu de vert, pour que la carte postale montre quelque chose
					for c in Globe.autour(Economie.BASE, 140.0):
						eco.vie[c] = 1.0
				_ouvrir_meuble(args[3].substr(3))
				_rafraichir_ui()
			for k in 40:
				interieur.animer(0.05, Vector2.ZERO)
				interieur.placer_camera(camera, 0.1)
		elif args[3].begins_with("hangar"):  # hangar4 : quatre véhicules ; hangar4:3 : devant la place 3
			eco.garage = true
			eco.seve = 2.5e4
			eco.achetes = int(args[3].substr(6).get_slice(":", 0))
			_grandir()
			ici = Globe.avancer(Economie.lieu_garage(), Vector3(0.3, 0, 1), 5.0)
			_basculer_garage()
			hangar.ou = Vector3(1.0, 0, 4.0)
			if ":" in args[3]:
				hangar.ou = hangar.devant(args[3].get_slice(":", 1))
				_ouvrir_fiche(args[3].get_slice(":", 1))
			for k in 40:
				hangar.animer(0.05, Vector2.ZERO)
				hangar.placer_camera(camera, 0.1)
		elif args[3].begins_with("palier"):  # palier3 : le QG dehors, au palier 3
			eco.modules = int(args[3].substr(6))
			eco.garage = eco.modules > 0
			eco.achetes = eco.modules * 2
			eco.arche.construite = eco.modules > 0
			for k in eco.modules:
				eco.arche.etats[k].etat = Arche.LIBRE
			_grandir()
			ici = Globe.avancer(Economie.BASE, Vector3(0.1, 0, 1).normalized(), 15.0)
			inclinaison = 66.0
			if args.size() > 4:                  # palier3 arche 40 : tourné vers l'Arche, vue de ce côté
				var la := Arche.lieu()
				ici = Globe.avancer(la, Globe.tangente(la).rotated(la, deg_to_rad(float(args[5]))), 11.0)
				avant = (la - ici * la.dot(ici)).normalized()
				regard = avant
		elif args[3].begins_with("vestige") or args[3].begins_with("recit"):   # vestige2:0.5 = à moitié sorti ; recit2 = il parle
			var k := int(args[3].replace("vestige", "").replace("recit", "").left(1))
			var d := eco.histoire.vestiges[k]
			var part := float(args[3].get_slice(":", 1)) if ":" in args[3] else 1.0
			for i in Globe.autour(d, 26.0 * part):
				eco._mouiller(i, 1.0)
			for n in 30:
				eco._grand_pas(10.0)
			anciens.hauts[k] = part
			anciens._voulus[k] = part
			ici = Globe.avancer(d, Economie.BASE - d * Economie.BASE.dot(d), 8.0)
			avant = (d - ici * d.dot(ici)).normalized()
			regard = avant
			inclinaison = 66.0
			if args[3].begins_with("recit"):
				for n in mini(k, 4):
					eco.histoire.trouves.append((k + 1 + n) % 5 if k < 4 else n)
				scenes.vestige(k)
				for n in 40:
					recit.animer(0.1)
		elif args[3].begins_with("jardin") or args[3].begins_with("fin"):      # jardin2 = deux étapes faites ; fin30 = la fin, à 30 s
			var h := eco.histoire
			h.trouves.assign([0, 1, 2, 3, 4])
			h._placer_jardin()
			for i in Globe.autour(h.jardin, 60.0):
				eco._mouiller(i, 1.0)
			for n in 30:
				eco._grand_pas(10.0)
			h.degager()
			h.phase = int(args[3].substr(6)) if args[3].begins_with("jardin") else 4
			if h.phase < 3:
				h.chantier = 50.0
			anciens.placer_jardin()
			ici = Globe.avancer(h.jardin, Economie.BASE - h.jardin * Economie.BASE.dot(h.jardin), 16.0)
			avant = (h.jardin - ici * h.jardin.dot(ici)).normalized()
			regard = avant
			inclinaison = 62.0
			if args[3].begins_with("fin"):
				h.fini = true
				vie_montree = 1.0
				scenes.fin()
				for n in int(float(args[3].substr(3)) * 10.0):
					recit.animer(0.1)
			elif h.phase == 5:                 # après la fin
				h.phase = 4
				h.fini = true
				eco.eveiller()
				planete.onde_finie()
				anciens.placer_jardin()
				inclinaison = 78.0
		elif args[3].begins_with("accueil"):
			montrer_accueil()
			if args[3] == "accueil3":
				accueil.annoncer_version("1.2")
			if args[3] == "accueil2":
				accueil._ouvrir("ensemble")
			for n in 30:
				accueil.animer(0.1)
				recit.animer(0.1)
		elif args[3] == "carnet":
			e_carnet()
		elif args[3] == "herbier":               # le carnet avec deux espèces croisées et une piste
			e_carnet()
			for e in 4:
				eco.plantes.append({"e": e, "d": Globe.avancer(Economie.BASE, Vector3.FORWARD, 30.0 + 8.0 * e), "age": 999.0})
			eco.herbier.trouvees = [0, 3]
		elif args[3] == "averse":                # une averse qui passe tout près de Pousse
			eco._somme_vie = Globe.CASES * 0.2
			eco.meteo.pres_de = ici
			eco.meteo.commencer()
			eco.meteo.centre = Globe.avancer(ici, Globe.tangente(ici), 14.0)
			eco.meteo.t = Meteo.FONDU * 2.0
			eco.nouvelles.clear()
		elif args[3].begins_with("reglages"):    # reglagesSon, reglagesImage, reglagesPause…
			inclinaison = 62.0
			reglages.ouvrir(args[3].substr(8))
		elif args[3].begins_with("salle"):       # salle : la pièce ; salletir, sallehockey… : en pleine partie
			eco.salle = true
			eco.jeux = ["hockey", "course", "borne"]
			eco.records = {"tir": [["Nina", 96.0], ["Tom", 71.0]], "hockey": [["Tom", 5.0]], "course": [["Nina", 41.3]]}
			salle.entrer(0, 0.0, [])
			var id := args[3].substr(5)
			if id != "":
				salle.utiliser(id)
				for n in 260:
					if id == "course" and n % 3 == 0:
						salle.actuel._mene = false
					salle.animer(0.04, Vector2.ZERO)
					if id == "borne":
						salle.actuel._ecran.appuie = true
						salle.actuel._ecran.avancer(0.02)
			for n in 30:
				salle.placer_camera(camera, 0.1)
		elif args[3].begins_with("pont"):
			equipage.moi = int(args[3].substr(4)) if args[3].length() > 4 else 0
			if equipage.moi:
				equipage.code = "FLEUR".left(4)
				equipage.gens = {1: {"nom": "Cécilien", "couleur": 0}, 2: {"nom": "Nina", "couleur": 1}, 3: {"nom": "Tom", "couleur": 2}}
			entrer_au_pont()
			recit.voile = 0.0
			for n in 30:
				pont.placer_camera(camera, 0.1)
			if equipage.moi:
				equipage.places = {2: [Equipage.PONT, Vector3(2.2, 0, 1.6), Vector3(-0.6, 0, 0.8).normalized(), 0.0, 0.0, -1, 1.0], 3: [Equipage.PONT, Vector3(-2.4, 0, 0.6), Vector3(0.7, 0, 0.7).normalized(), 0.0, 0.0, -1, 1.0]}
		elif args[3].begins_with("ouverture"):       # ouverture30 : la cinématique, à 30 s (planète vierge)
			eco = Economie.new()
			planete.eco = eco
			planete.lacs.eco = eco
			eco.change.fill(true)
			for f in 6:
				planete._vies[f].update(planete._image(f))
			anciens.eco = eco
			faune.eco = eco
			scenes.ouverture()
			if args[3].begins_with("ouverture_"):    # ouverture_12 : la chute, après le pont
				recit.finir()
				semeur.visible = false
				scenes.chute()
			for n in int(float(args[3].substr(9).trim_prefix("_")) * 10.0):
				recit.animer(0.1)
		elif args[3] == "tablette":
			_basculer_tablette()
	var quand := args.find("vivante")
	if quand > 0:                            # … vivante 686 : planète reverdie, à cette heure (686 : crépuscule)
		vie_montree = 1.0
		heure = float(args[quand + 1])
	for k in (45 if args.size() > 3 and args[3] == "banc" else 12):
		if rendu.essai_flou:
			avant = avant.rotated(ici, 0.05)
			regard = avant
		await get_tree().process_frame
	if args.size() > 3 and args[3] == "banc":
		await _banc()
		get_tree().quit()
		return
	if args.size() > 3 and args[3].begins_with("bancq"):      # bancq2 : le temps d'une image à cette qualité
		qualite = int(args[3].substr(5, 1))
		_appliquer_qualite()
		Reglages.v.reflets = not args[3].ends_with("m")
		if args[3].ends_with("f"):
			rendu.regler(0)
		for k in 30:
			await get_tree().process_frame
		var debut := Time.get_ticks_usec()
		for k in 60:
			await get_tree().process_frame
		print("BANCQ %d : %.1f ms, %d dessins" % [qualite, (Time.get_ticks_usec() - debut) / 60000.0, Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
		get_tree().quit()
		return
	var petit := get_viewport().get_texture().get_image()
	var somme := Color(0, 0, 0)
	for k in 2000:
		somme += petit.get_pixel((60 + (k * 37) % 800) % petit.get_width(), (250 + (k * 53) % 380) % petit.get_height())
	print("COULEUR MOYENNE ", somme / 2000.0)
	print("ESSAI charge : %d triangles, %d dessins" % [Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	get_viewport().get_texture().get_image().save_png(args[1] if args.size() > 1 else "user://capture.png")
	get_tree().quit()

## Mesure le coût d'affichage de chaque élément en le cachant (rendu logiciel : seuls les écarts comptent).
func _banc() -> void:
	var essais := {"tout": func(): pass}
	for n in planete.get_children():
		n.set_meta("vu", n.visible)
	essais["sans herbe"] = func():
		for c in planete._carres.values(): c.visible = false
	essais["et sans rochers"] = func():
		for n in planete.get_children():
			if n is MultiMeshInstance3D or n.name.begins_with("Roc"): n.visible = false
	essais["et sans halo"] = func():
		for n in get_children():
			if n is MeshInstance3D: n.visible = false
	essais["et sans ombres"] = func(): soleil.visible = false
	essais["et sans sol"] = func(): planete.visible = false
	for nom in essais:
		essais[nom].call()
		for k in 4:
			await get_tree().process_frame
		var t := Time.get_ticks_msec()
		for k in 8:
			await get_tree().process_frame
		print("BANC %s : %d ms, %d triangles, %d dessins" % [nom, (Time.get_ticks_msec() - t) / 8.0,
			Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])

# --- Décor -----------------------------------------------------------------------------------

func _ciel() -> void:
	env.background_mode = Environment.BG_COLOR
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.62, 0.68, 0.82)
	env.ambient_light_energy = 0.42
	env.fog_enabled = true
	env.fog_sky_affect = 0.0
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_exposure = 1.12
	env.tonemap_white = 1.6
	env.glow_enabled = true              # un léger halo autour de ce qui brille : ciel, eau, fenêtres le soir
	env.glow_intensity = 0.55
	env.glow_bloom = 0.04
	env.glow_hdr_threshold = 0.95
	env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.08
	env.adjustment_contrast = 1.03
	env.ssao_enabled = true              # les creux et les pieds des objets sont un peu plus sombres
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.2
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	soleil.shadow_enabled = true
	soleil.light_color = Color(1.0, 0.93, 0.8)
	soleil.light_energy = 0.85
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	add_child(soleil)
	add_child(averse)
	camera.fov = 48
	camera.far = 5000.0
	camera.near = 0.3
	add_child(camera)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var s := BoxMesh.new()
	s.size = Vector3.ONE
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.disable_fog = true
	m.albedo_color = Color(0.9, 0.93, 1.0)
	s.material = m
	mm.mesh = s
	mm.instance_count = 900
	var alea := RandomNumberGenerator.new()
	alea.seed = 5
	for i in mm.instance_count:
		var d := Vector3(alea.randfn(), alea.randfn(), alea.randfn()).normalized()
		mm.set_instance_transform(i, Transform3D(Basis().scaled(Vector3.ONE * alea.randf_range(2.0, 6.0)), d * 3200.0))
	etoiles = MultiMeshInstance3D.new()
	etoiles.multimesh = mm
	etoiles.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(etoiles)
	var b := SphereMesh.new()
	b.radius = Globe.RAYON * 1.09
	b.height = Globe.RAYON * 2.18
	b.radial_segments = 96
	b.rings = 48
	air = ShaderMaterial.new()
	air.shader = preload("res://shaders/air.gdshader")
	b.material = air
	halo.mesh = b
	halo.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(halo)
	var dome := SphereMesh.new()
	dome.radius = 395.0
	dome.height = 790.0
	dome.radial_segments = 24
	dome.rings = 12
	mat_ciel.shader = preload("res://shaders/ciel.gdshader")
	mat_ciel.render_priority = -100      # le ciel d'abord : sinon il passe devant les flammes, l'eau et la brume
	voute.mesh = dome
	voute.material_override = mat_ciel
	voute.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(voute)
	var grains := MultiMesh.new()
	grains.transform_format = MultiMesh.TRANSFORM_3D
	grains.use_custom_data = true
	var carre := QuadMesh.new()
	carre.size = Vector2.ONE * 2.0
	grains.mesh = carre
	grains.instance_count = 160
	for i in grains.instance_count:
		grains.set_instance_transform(i, Transform3D.IDENTITY)
		grains.set_instance_custom_data(i, Color(alea.randf(), alea.randf(), alea.randf(), alea.randf()))
	mat_poussiere.shader = preload("res://shaders/poussiere.gdshader")
	poussiere.multimesh = grains
	poussiere.material_override = mat_poussiere
	poussiere.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	poussiere.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
	add_child(poussiere)

func _matiere(c: Color, rugueux := 0.8, brille := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rugueux
	if brille > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brille
	return m

func _piece(parent: Node3D, forme: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	n.mesh = forme
	n.material_override = m
	n.position = pos
	n.rotation_degrees = rot
	parent.add_child(n)
	return n

func _cyl(haut: float, bas: float, h: float, cotes := 16) -> CylinderMesh:
	var c := CylinderMesh.new()
	c.top_radius = haut
	c.bottom_radius = bas
	c.height = h
	c.radial_segments = cotes
	return c

func _boule(r: float, h := 0.0) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = h if h > 0.0 else r * 2.0
	s.radial_segments = 20 if r > 0.4 else 10
	s.rings = 10 if r > 0.4 else 5
	return s

func _boite(x: float, y: float, z: float) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = Vector3(x, y, z)
	return b

func _poser(n: Node3D, d: Vector3, angle := 0.6) -> void:
	constructions.add_child(n)
	n.transform = Transform3D(Planete.repere(d, angle), Globe.point(d))

func _robot() -> Pousse:
	var r := Pousse.new()
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	var goutte := Formes.cylindre(0.014, 0.034, 0.17, 3)
	goutte.cap_top = false
	goutte.cap_bottom = false
	mm.mesh = goutte
	mm.instance_count = 420
	for k in mm.instance_count:
		var a := k * 2.39996
		var d := sqrt((k + 0.5) / mm.instance_count)
		mm.set_instance_transform(k, Transform3D.IDENTITY)
		mm.set_instance_custom_data(k, Color(cos(a) * d, sin(a) * d, fposmod(k * 0.7549, 1.0), fposmod(k * 0.5698, 1.0)))
	mat_jet = ShaderMaterial.new()
	mat_jet.shader = preload("res://shaders/jet.gdshader")
	jet.multimesh = mm
	jet.material_override = mat_jet
	jet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	jet.custom_aabb = AABB(Vector3(-12, -3, -24), Vector3(24, 10, 26))
	add_child(jet)                       # à l'échelle du monde, lui : Pousse est un peu réduit
	return r

## L'écran de la planète, devant le QG (le bâtiment lui-même est un modèle : voir _grandir).
func _base() -> Node3D:
	var b := Node3D.new()
	ecran = Label3D.new()
	ecran.text = "- - -"
	ecran.visibility_range_end = 40.0
	ecran.font_size = 96
	ecran.pixel_size = 0.0045
	ecran.modulate = Color(0.55, 1.0, 0.7)
	ecran.position = Vector3(2.6, 2.1, 3.09)
	b.add_child(ecran)
	return b

func _palier_garage() -> int:
	return 0 if not eco.garage else (3 if eco.achetes >= 8 else (2 if eco.achetes >= 4 else 1))

## Le QG, l'Arche et le garage changent de modèle à chaque palier ; les véhicules libres attendent au garage.
func _grandir() -> void:
	var garage_ := _palier_garage()
	batisse_qg.mesh = Nature.construction("qg%d" % clampi(eco.modules, 0, 5), 0)
	labo.mesh = Nature.construction("arche%d" % eco.arche.palier(), 0)
	batiment.mesh = Nature.construction("garage%d" % garage_, 0)
	batiment_salle.mesh = Nature.construction("salle%d" % (1 if eco.salle else 0), 0)
	place.mesh = Nature.construction("place%d" % (1 if eco.garage and eco.arche.construite else 0), 0)
	for n in vitrine.get_children():
		n.queue_free()
	var libres := range(mini(eco.achetes, 9)).filter(func(k): return k != eco.vehicule and k != eco.gare)
	libres.reverse()
	for i in mini(3 if garage_ == 3 else garage_, libres.size()):
		var v := Vehicule.new()
		vitrine.add_child(v)
		v.choisir(libres[i])
		v.position = [Vector3(0, 0.22, -0.6), Vector3(-2.9, 0.22, 0.2), Vector3(2.9, 0.22, 0.2)][i]
		v.rotation.y = PI + [0.0, -0.12, 0.12][i]
		v.scale = Vector3.ONE * (0.92 if i == 0 else 0.8)

## L'atelier des drones, descendu du Semeur avec le premier drone.
func _atelier() -> Node3D:
	return _machine("atelier")

func _puits() -> Node3D:
	return _machine("puits")

func _balise() -> Node3D:
	return _machine("balise")

func _colonie() -> Node3D:
	var n := Vaisseau.new()
	n.pose()
	return n

## Pose les modèles des puits, arroseurs et balises qui ne sont pas encore dans le monde.
var _poses := {"puits": 0, "arroseurs": 0, "balises": 0}
func _montrer_constructions() -> void:
	for quoi in _poses:
		var liste: Array[Vector3] = eco.get(quoi)
		while _poses[quoi] < liste.size():
			_poser(_puits() if quoi == "puits" else (_arroseur() if quoi == "arroseurs" else _balise()), liste[_poses[quoi]])
			_poses[quoi] += 1

## Une capsule du Semeur descend, ralentie par ses moteurs ; les colons sortent une fois la rampe ouverte.
func _atterrir(k: int) -> void:
	var d := eco.colonies[k]
	var n := Vaisseau.new()
	_poser(n, d)
	n.descendre()
	n.posee.connect(func():
		planete.sorties[k] = Time.get_ticks_msec() / 1000.0
		planete.colonies_posees = maxi(planete.colonies_posees, k + 1)
		sons.jouer("colons", -4.0))
	sons.jouer("colons", -9.0)
	var loin := int(Globe.distance(ici, d))
	_message("Le Semeur : « L'air est respirable. Je réveille %s. » Une capsule se pose à %d m d'ici.
(Va leur parler : ils attendent que tu répartisses le travail !)" % ["les premiers colons" if k == 0 else "un nouveau groupe de colons", loin], 14.0)

## Des éclats qui volent quand le rocher cède.
func _eclats(d: Vector3) -> void:
	var p := CPUParticles3D.new()
	p.mesh = _boite(0.35, 0.3, 0.4)
	p.material_override = _matiere(Color(0.42, 0.4, 0.44), 1.0)
	p.amount = 36
	p.lifetime = 1.3
	p.one_shot = true
	p.explosiveness = 1.0
	p.local_coords = true
	p.direction = Vector3.UP
	p.spread = 70.0
	p.gravity = Vector3(0, -14, 0)
	p.initial_velocity_min = 4.0
	p.initial_velocity_max = 10.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 1.6
	p.scale_amount_min = 0.5
	p.scale_amount_max = 1.6
	add_child(p)
	p.transform = Transform3D(Planete.repere(d), Globe.point(d) + d)
	p.emitting = true
	p.finished.connect(p.queue_free)

func _casser_rocher() -> void:
	if rocher >= 0 and effort < 0.0:
		effort = 0.0

func _travailler(dt: float) -> void:
	var k := eco.rocher_proche(ici)
	if k != rocher:
		if rocher >= 0 and effort >= 0.0:
			planete.secouer_rocher(rocher, 0.0)
		rocher = k
		effort = -1.0
	if effort < 0.0:
		return
	if int(effort * 3.0) != int((effort + dt) * 3.0) or effort == 0.0:
		sons.jouer("coup", -9.0)
	effort += dt
	planete.secouer_rocher(k, sin(effort * 38.0) * (0.4 + effort / eco.duree_rocher()))
	if effort < eco.duree_rocher():
		return
	rocher = -1
	effort = -1.0
	_faire("casser", [k], _rocher_casse.bind(eco.rochers[k]))

func _rocher_casse(r: Dictionary, d: Vector3) -> void:
	if r.is_empty():
		return
	planete.montrer_rochers()
	_eclats(d)
	sons.jouer("casse", -5.0)
	sons.jouer("decouverte")
	match r.quoi:
		"source":
			_montrer_constructions()
			_message("Une source était coincée sous le rocher ! Tu peux y remplir ton réservoir.", 7.0)
		"seve": _message("Une poche de sève ancienne : + %s de sève !" % _nombre(r.gain), 7.0)
		"graine": _message("Une graine dormait là depuis très longtemps… Elle germe : %s ! Qui l'avait plantée ?" % r.nom.to_lower(), 9.0)

## Chaque obstacle s'explique la première fois qu'on le rencontre.
func _rencontres() -> void:
	if eco.rochers_changes:
		eco.rochers_changes = false
		planete.montrer_rochers()
		_montrer_constructions()
	if not eco.nouvelles.is_empty() and not demo:
		_message(eco.nouvelles[-1], 7.0)
		if equipage.hote():
			equipage.envoyer("dit", eco.nouvelles[-1])
		sons.jouer("colons", -6.0)
		eco.nouvelles.clear()
	var sol := eco.terrain_en(_zone_arrosee())
	if sol == Economie.EPAISSE:
		_decouvrir("epaisse", "De la cendre épaisse : une vraie croûte. Il faut trois fois plus d'eau : reste un peu plus longtemps au même endroit. (Le cercle devient ambre.)")
	elif sol == Economie.PROFONDE:
		_decouvrir("profonde", "Cette cendre-là ne boit pas. Elle est tiède, presque vivante. Il faudra des jardiniers dans les villages : ils l'ouvrent peu à peu, du plus proche au plus loin.")
	elif sol == Economie.GLACE:
		_decouvrir("glace", "Le sol est gelé, l'eau n'y fait rien. Une balise chaude (tablette) ferait fondre la glace. Et qui sait ce qu'elle retient…")
	if not eco.arche.construite and eco.total_seve > 500.0:
		_decouvrir("arche", "Le Semeur : « J'ai gardé la mémoire des espèces d'autrefois. Ouvre l'Arche, près de la capsule : faisons revenir les animaux. »")
	if _pres_de_la_salle() and not eco.salle and eco.garage:
		_decouvrir("salle", "Une dernière dalle, avec une étoile peinte dessus. Le Semeur : « Un jardinier qui ne joue jamais finit par rouiller. »")
	if _pres_du_garage() and not eco.garage:
		_decouvrir("garage", "Une dalle toute prête… Le Semeur voulait un garage ici. De quoi construire des véhicules, un par un !")
	if ou_village >= 0 and not eco.villages[ou_village].installe:
		_decouvrir("village", "Les colons attendent… Va leur parler (T) et répartis le travail entre eux !")
	if eco.bouches() > 4 and not eco.decouvertes.has("village2"):
		_decouvrir("village2", "Tes colons mangent et boivent chaque minute. À la table des villages, tu vois les réserves, et tu décides quand en réveiller d'autres.")
	if not eco.drones.is_empty() and eco.demonteur(ici) != null and eco.planete_vivante() > 0.4:
		_decouvrir("recyclage", "Les colons : « Tes vieux drones, on saurait en faire des lampes et des panneaux ! » À la table des villages, tu peux leur en confier.")
	if rocher >= 0:
		_decouvrir("rocher", "Ce rocher brille… On dirait que quelque chose est caché dessous.")

## Tout ce que les anciens ont raconté, et ce qu'il reste à faire.
func _souvenirs() -> String:
	var t := ""
	for k in eco.histoire.trouves.size():
		t += "%s : « %s »\n\n" % [Histoire.NOMS[eco.histoire.trouves[k]], " ".join(Histoire.SOUVENIRS[k])]
	return t + eco.histoire.but()

## Le Semeur suit l'histoire de là-haut. Il n'interrompt jamais un autre message.
func _raconter() -> void:
	if demo or not get_tree().get_nodes_in_group("message").is_empty():
		return
	var h := eco.histoire
	var vie := eco.planete_vivante()
	if not h.signal_recu and not eco.colonies.is_empty() and planete.colonies_posees > 0:
		h.signal_recu = true
		sons.jouer("decouverte")
		_message("Le Semeur : « Pousse, mes capteurs reçoivent cinq échos sous la cendre. Des murs, trop vieux pour être à nous. Quelqu'un vivait ici avant. »\n(Suis la flèche et les lueurs turquoise. Fais reverdir autour des ruines pour les dégager.)", 16.0)
	elif vestige < 0 and h.vestige_proche(ici, 13.0) >= 0 and not h.leve(h.vestige_proche(ici, 13.0)):
		_decouvrir("vestige", "Des pierres polies dépassent de la cendre, trop régulières pour être naturelles… Fais reverdir le sol tout autour pour les dégager.")
	elif vie > 0.10 and vie < 0.25:
		_decouvrir("vert10", "Le Semeur : « D'ici, je vois une première tache verte. Je l'ai montrée à tous les dormeurs, même s'ils ne peuvent pas la voir. »")
	elif vie > 0.50 and vie < 0.75:
		_decouvrir("vert50", "Le Semeur : « La moitié de la planète respire. J'ai coupé la moitié de mes alarmes. C'est très silencieux, ici. J'aime bien. »")

func _decouvrir(quoi: String, texte: String) -> void:
	if not eco.decouvertes.has(quoi) and not demo:
		eco.decouvertes[quoi] = true
		_message(texte, 8.0)

func _arroseur() -> Node3D:
	var b := _machine("arroseur")
	var tete := _machine("arroseur_tete")
	tete.name = "Tete"
	tete.position.y = 1.15
	b.add_child(tete)
	return b

func _machine(nom: String) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh = Nature.construction(nom, 0)
	m.visibility_range_end = 330.0
	return m

# --- Interface ---------------------------------------------------------------------------------

func _style(c: Color, rond := 10) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(rond)
	s.set_content_margin_all(10)
	return s

func _texte(parent: Node, taille: int, c := Color.WHITE) -> Label:
	var l := Label.new()
	l.add_theme_font_size_override("font_size", taille)
	l.add_theme_color_override("font_color", c)
	parent.add_child(l)
	return l

func _jauge(parent: Node, c: Color, papier := false) -> ProgressBar:
	var j := ProgressBar.new()
	j.custom_minimum_size = Vector2(270, 12)
	j.show_percentage = false
	j.max_value = 1.0
	j.step = 0.0
	j.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := _style(Color(0.86, 0.79, 0.69) if papier else Color(0, 0, 0, 0.45), 6)
	var plein := _style(c, 6)
	fond.set_content_margin_all(0)
	plein.set_content_margin_all(0)
	j.add_theme_stylebox_override("background", fond)
	j.add_theme_stylebox_override("fill", plein)
	parent.add_child(j)
	return j

func _bouton(parent: Node, texte: String, action: Callable) -> Button:
	var b := Button.new()
	b.text = texte
	b.add_theme_font_size_override("font_size", 15)
	Carte.habiller(b)
	b.pressed.connect(action)
	parent.add_child(b)
	return b

## Une carte illustrée : voir carte.gd.
func _carte(parent: Node, image: String, action: Callable, taille := Vector2(350, 54)) -> Carte:
	var c := Carte.new(image, taille)
	c.pressed.connect(action)
	parent.add_child(c)
	return c

func _bouton_achat(parent: Node, id: String) -> void:
	boutons[id] = _carte(parent, id, _acheter.bind(id), Vector2(350, 54) if id in Economie.SUR_PLACE else Vector2(382, 62))

## Une fenêtre au look du Semeur et du carnet : du papier crème, une bande orange. Renvoie la boîte à remplir.
func _appareil(titre: String, fermer: Callable) -> Array:
	var cadre := CenterContainer.new()
	cadre.set_anchors_preset(Control.PRESET_FULL_RECT)
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.visible = false
	ui.add_child(cadre)
	var page := PanelContainer.new()
	var fond := _style(Color(Carte.PAGE, 0.98), 24)
	fond.set_content_margin_all(18)
	fond.content_margin_top = 14
	fond.border_width_top = 9
	fond.border_color = Carte.ORANGE
	fond.shadow_color = Color(0.16, 0.08, 0.05, 0.28)
	fond.shadow_size = 14
	fond.shadow_offset = Vector2(0, 5)
	page.add_theme_stylebox_override("panel", fond)
	cadre.add_child(page)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 10)
	page.add_child(boite)
	var haut := HBoxContainer.new()
	haut.add_theme_constant_override("separation", 10)
	boite.add_child(haut)
	var t := _texte(haut, 22, Carte.BRIQUE)
	t.text = titre
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var bourse := PanelContainer.new()       # la sève, toujours en vert
	bourse.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	bourse.add_theme_stylebox_override("panel", Carte.fond(Carte.SEVE, 14, 12, 4))
	haut.add_child(bourse)
	lbl_seves.append(_texte(bourse, 16, Carte.PAGE))
	var croix := _bouton(haut, "×", fermer)
	croix.add_theme_font_size_override("font_size", 22)
	croix.custom_minimum_size = Vector2(38, 38)
	croix.tooltip_text = "Fermer"
	for e in ["normal", "hover", "pressed"]:
		var rond: StyleBoxFlat = croix.get_theme_stylebox(e)
		rond.set_content_margin_all(0)
	return [cadre, boite]

func _interface() -> void:
	add_child(ui)
	# En jeu, presque rien : le réservoir (seulement s'il n'est pas plein) et deux boutons.
	var bas := VBoxContainer.new()
	bloc_eau = bas
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bas.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bas.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bas.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bas.offset_bottom = -22
	ui.add_child(bas)
	lbl_eau = _texte(bas, 14)
	lbl_eau.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_eau.add_theme_constant_override("outline_size", 5)
	lbl_eau.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.5))
	jauge_eau = _jauge(bas, Color(0.35, 0.68, 0.98))
	fleche = Polygon2D.new()             # dessinée : les polices du navigateur n'ont pas toutes les flèches
	fleche.polygon = PackedVector2Array([Vector2(0, -13), Vector2(10, 10), Vector2(0, 4), Vector2(-10, 10)])
	fleche.color = Color(0.55, 0.82, 1.0)
	fleche.position = Vector2(292, 6)
	jauge_eau.add_child(fleche)
	var coin := HBoxContainer.new()
	coin.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	coin.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	coin.grow_vertical = Control.GROW_DIRECTION_BEGIN
	coin.offset_right = -14
	coin.offset_bottom = -14
	ui.add_child(coin)
	btn_rocher = _bouton(coin, "Casser le rocher (C)", _casser_rocher)
	var haut := CenterContainer.new()
	haut.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 14)
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ui.add_child(haut)
	var plaque := PanelContainer.new()
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel", _style(Color(0.07, 0.1, 0.12, 0.6), 18))
	haut.add_child(plaque)
	boussole_qg = HBoxContainer.new()
	boussole_qg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_child(boussole_qg)
	var trou := Control.new()
	trou.custom_minimum_size = Vector2(26, 24)
	trou.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boussole_qg.add_child(trou)
	aiguille = Polygon2D.new()
	aiguille.polygon = fleche.polygon
	aiguille.color = Color(1.0, 0.62, 0.3)
	aiguille.position = Vector2(13, 12)
	trou.add_child(aiguille)
	lbl_distance = _texte(boussole_qg, 17)
	btn_vehicule = _bouton(coin, "", _monter_ou_descendre)
	btn_village = _bouton(coin, "", _basculer_village)
	piste = HBoxContainer.new()
	piste.mouse_filter = Control.MOUSE_FILTER_IGNORE
	boussole_qg.add_child(piste)
	var trou2 := Control.new()
	trou2.custom_minimum_size = Vector2(36, 24)
	trou2.mouse_filter = Control.MOUSE_FILTER_IGNORE
	piste.add_child(trou2)
	aiguille_piste = Polygon2D.new()
	aiguille_piste.polygon = fleche.polygon
	aiguille_piste.color = Color(0.5, 1.0, 0.75)
	aiguille_piste.position = Vector2(23, 12)
	trou2.add_child(aiguille_piste)
	lbl_piste = _texte(piste, 17)
	copain = HBoxContainer.new()
	copain.mouse_filter = Control.MOUSE_FILTER_IGNORE
	copain.visible = false
	boussole_qg.add_child(copain)
	var trou3 := trou2.duplicate()
	copain.add_child(trou3)
	aiguille_copain = trou3.get_child(0)
	lbl_copain = _texte(copain, 17)
	_faire_pont()
	btn_vestige = _bouton(coin, "", _ecouter_vestige)
	btn_jardin = _bouton(coin, "Le grand jardin (E)", _basculer_jardin)
	btn_arche = _bouton(coin, "", _basculer_arche)
	btn_garage = _bouton(coin, "Garage (E)", _basculer_garage)
	btn_salle = _bouton(coin, "", _basculer_salle)
	btn_qg = _bouton(coin, "Entrer au QG (E)", _basculer_qg)
	btn_tablette = _bouton(coin, "Tablette (Tab)", _basculer_tablette)
	btn_retour = _bouton(ui, "Revenir au QG (Échap)", _quitter_espace)
	btn_retour.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 20)
	btn_retour.grow_horizontal = Control.GROW_DIRECTION_BOTH
	btn_retour.visible = false
	repere_qg = Label3D.new()
	repere_qg.text = "QG"
	repere_qg.font_size = 64
	repere_qg.pixel_size = 0.0008
	repere_qg.fixed_size = true
	repere_qg.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	repere_qg.outline_size = 20
	repere_qg.position = Economie.BASE * (Globe.RAYON + 22.0)
	repere_qg.visible = false
	add_child(repere_qg)
	# La tablette : ce qu'on fait sur le terrain.
	var a := _appareil("Tablette de Pousse", _basculer_tablette)
	tablette = a[0]
	tablette.anchor_left = 0.62              # sur le côté : on voit ce qu'on plante
	for id in Economie.SUR_PLACE:
		_bouton_achat(a[1], id)
	rang_plantes = HBoxContainer.new()
	a[1].add_child(rang_plantes)
	var planter := _texte(rang_plantes, 19, Carte.BRIQUE)
	planter.text = "Planter"
	planter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for k in 3:                              # une par une, par forêt entière, ou les espèces de l'herbier
		var b := _bouton(rang_plantes, ["une par une", "une forêt", "l'herbier"][k], _choisir_foret.bind(k == 1) if k < 2 else _choisir_herbier)
		_serrer(b)
		btns_foret.append(b)
	lbl_refus = _texte(a[1], 14, Carte.BRIQUE)
	for e in Economie.PLANTES.size():
		var b := _carte(a[1], Nature.ESPECES[e], _planter.bind(e))
		b.mouse_entered.connect(func(): survol = e)
		b.mouse_exited.connect(func(): survol = -1)
		boutons_plantes.append(b)
	for k in Herbier.CROISEMENTS.size():
		var c: Dictionary = Herbier.CROISEMENTS[k]
		var b := _carte(a[1], Nature.ESPECES[c.base], _planter_croisee.bind(k), Vector2(350, 48))
		b._image.modulate = c.haut.lerp(Color.WHITE, 0.2)
		b.visible = false
		boutons_croisees.append(b)
	btn_registre = _bouton(a[1], "Les villages", _ouvrir_registre)
	_serrer(btn_registre)
	a[1].add_theme_constant_override("separation", 6)
	_faire_carnet()
	_faire_garage()
	_faire_village()
	_faire_arche()
	_faire_jardin()
	_faire_qg()

## Quelle musique convient à ce moment ? Les scènes et le pont ont la leur.
func _air_voulu() -> String:
	if accueil.visible:
		return "soir"
	if recit.actif or pont.ouverte or (demo and not OS.has_feature("movie")):
		return ""
	return "arcade" if salle.ouverte else ("soir" if Nature.nuit > 0.5 else "jour")

func _faire_carnet() -> void:
	carnet_ui = CenterContainer.new()
	carnet_ui.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	carnet_ui.offset_left = 24
	carnet_ui.offset_right = 24 + 400
	carnet_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	carnet_ui.visible = false
	ui.add_child(carnet_ui)
	var page := PanelContainer.new()
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fond := _style(Color(0.99, 0.95, 0.86, 0.97), 20)
	fond.set_content_margin_all(20)
	fond.border_width_left = 10
	fond.border_color = Color(0.93, 0.58, 0.30)
	page.add_theme_stylebox_override("panel", fond)
	carnet_ui.add_child(page)
	lbl_carnet = RichTextLabel.new()
	lbl_carnet.bbcode_enabled = true
	lbl_carnet.fit_content = true
	lbl_carnet.scroll_active = false
	lbl_carnet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_carnet.custom_minimum_size.x = 340
	lbl_carnet.add_theme_font_size_override("normal_font_size", 17)
	lbl_carnet.add_theme_color_override("default_color", Color(0.24, 0.18, 0.20))
	page.add_child(lbl_carnet)

func _afficher_carnet() -> void:
	var t := "[font_size=23][color=#b5562a]Le carnet de Pousse[/color][/font_size]\n"
	var reste := Carnet.a_faire(eco, _nombre)
	if reste.is_empty():
		t += "\nTout est fait ici. Profite de ta planète." if eco.histoire.fini else "\nContinue de reverdir : il reste des choses à découvrir."
	for k in reste.size():
		if k == 1:
			t += "\n\n[color=#8a6a5c]Aussi possible[/color]"
		t += "\n%s[font_size=%d]%s[/font_size]\n[color=#6b5650]%s%s[/color]" % ["\n" if k == 0 else "", 21 if k == 0 else 17, reste[k].nom, reste[k].aide if k == 0 else "", ("\n" if k == 0 else "") + reste[k].etat if reste[k].etat != "" else ""]
	t += _texte_herbier()
	var nouveau := Recit.lier(t)
	if lbl_carnet.text != nouveau:
		lbl_carnet.text = nouveau

## Le bas du carnet : les pages de l'herbier, les croisements trouvés, et une piste pour le suivant.
func _texte_herbier() -> String:
	var pages := eco.herbier.pages()
	var t := "\n\n[color=#8a6a5c]Herbier[/color]  [font_size=15][color=#6b5650]%d pages sur %d[/color][/font_size]" % [pages.filter(func(x): return x.connue).size(), pages.size()]
	var croises := pages.filter(func(x): return x.sorte == "croisement")
	var vus := croises.filter(func(x): return x.connue).map(func(x): return x.nom)
	if not vus.is_empty():
		t += "\n[font_size=15]Croisées : %s[/font_size]" % ", ".join(vus)
	for x in croises:
		if not x.connue and x.texte.begins_with("plante"):
			t += "\n[font_size=15][color=#6b5650]Piste : %s.[/color][/font_size]" % x.texte
			break
	return t

## Une étape vient d'être franchie : un petit mot, et l'idée suivante. Jamais par-dessus un autre message.
func _suivre_carnet(dt: float) -> void:
	_temps_carnet += dt
	if _temps_carnet < 1.5 or demo or recit.actif or accueil.visible or pont.ouverte:
		return
	_temps_carnet = 0.0
	var debut := _etapes_faites.is_empty()
	var gagnee := {}
	for x in Carnet.etapes(eco, _nombre):
		if x.fait and not _etapes_faites.has(x.id):
			if not debut and not get_tree().get_nodes_in_group("message").is_empty():
				return                       # on le dira quand l'écran sera libre
			_etapes_faites[x.id] = true
			gagnee = x
	_etapes_faites.debut = true
	if debut or gagnee.is_empty() or _dedans() or gagnee.id in ["gardien", "jardin", "tout"]:
		return
	var suite := Carnet.a_faire(eco, _nombre)
	sons.jouer("decouverte", -14.0)
	_message("Dans le carnet : « %s », c'est fait !%s" % [gagnee.nom, "\nEt maintenant : %s. (Tab)" % suite[0].nom.to_lower() if not suite.is_empty() else ""], 7.0)

## Sur le pont : le code de l'équipage et ceux qui sont là.
func _faire_pont() -> void:
	pont_ui = Control.new()
	pont_ui.set_anchors_preset(Control.PRESET_FULL_RECT)
	pont_ui.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pont_ui.visible = false
	ui.add_child(pont_ui)
	var haut := CenterContainer.new()
	haut.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE, Control.PRESET_MODE_MINSIZE, 16)
	haut.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pont_ui.add_child(haut)
	var plaque := PanelContainer.new()
	plaque.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plaque.add_theme_stylebox_override("panel", _style(Color(0.10, 0.08, 0.11, 0.78), 22))
	haut.add_child(plaque)
	var b := VBoxContainer.new()
	b.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_theme_constant_override("separation", 0)
	plaque.add_child(b)
	var t := _texte(b, 16, Color(1.0, 0.955, 0.86, 0.8))
	t.text = "Donne ce code à tes amis"
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_code = _texte(b, 46, Color(1.0, 0.76, 0.38))
	lbl_code.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lbl_gens = RichTextLabel.new()
	lbl_gens.bbcode_enabled = true
	lbl_gens.fit_content = true
	lbl_gens.scroll_active = false
	lbl_gens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lbl_gens.custom_minimum_size.x = 430
	lbl_gens.add_theme_font_size_override("normal_font_size", 18)
	b.add_child(lbl_gens)
	lbl_pont = _texte(pont_ui, 21, Color(1.0, 0.86, 0.45))
	lbl_pont.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 26)
	lbl_pont.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lbl_pont.grow_vertical = Control.GROW_DIRECTION_BEGIN

## Le QG : chaque meuble de la pièce ouvre son petit écran, à droite de l'objet.
func _ecran_qg(id: String, titre: String) -> VBoxContainer:
	var q := _appareil(titre, _fermer_meuble)
	q[0].anchor_left = 0.42
	ecrans[id] = q[0]
	return q[1]

func _faire_qg() -> void:
	qg = Control.new()
	qg.set_anchors_preset(Control.PRESET_FULL_RECT)
	qg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qg.visible = false
	ui.add_child(qg)
	var bas := VBoxContainer.new()
	bas.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	bas.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bas.grow_vertical = Control.GROW_DIRECTION_BEGIN
	bas.offset_bottom = -16
	bas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	qg.add_child(bas)
	lbl_objet = _texte(bas, 17)
	lbl_objet.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var sortir := _bouton(qg, "Sortir (Échap)", _quitter_qg)
	sortir.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	sortir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sortir.grow_vertical = Control.GROW_DIRECTION_BEGIN
	# La planète.
	var p := _ecran_qg("planete", "Planète vivante")
	p.custom_minimum_size.x = 400
	lbl_vie = _texte(p, 52, Carte.SEVE)
	jauge_vie = _jauge(p, Color(0.45, 0.72, 0.28), true)
	lbl_progres = _texte(p, 16, Carte.ENCRE)
	lbl_peuple = _texte(p, 15, Carte.DOUX)
	lbl_drones = _texte(p, 15, Carte.BRIQUE)
	for l in [lbl_progres, lbl_peuple, lbl_drones]:
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# La carte postale : ce que verront les amis (lot 2, jardins des amis). Faite à l'ouverture de l'écran.
	var cadre := HBoxContainer.new()
	cadre.add_theme_constant_override("separation", 14)
	p.add_child(cadre)
	img_carte = TextureRect.new()
	img_carte.custom_minimum_size = Vector2(128, 128)
	img_carte.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	img_carte.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	cadre.add_child(img_carte)
	var cote := VBoxContainer.new()
	cote.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	cadre.add_child(cote)
	legende = _texte(cote, 14, Carte.DOUX)
	legende.text = LEGENDE
	_bouton(cote, "Faire le tour en 3D", _visiter)
	_panneau_compte(p)
	# L'établi.
	var e := _ecran_qg("etabli", "L'établi")
	ecrans.etabli.anchor_left = 0.30         # deux colonnes : il lui faut plus de place
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 8)
	grille.add_theme_constant_override("v_separation", 8)
	e.add_child(grille)
	for id in Economie.AMELIORATIONS:
		if not id in Economie.SUR_PLACE:
			_bouton_achat(grille, id)
	# La maquette du QG.
	var m := _ecran_qg("plan", "Agrandir le QG")
	m.custom_minimum_size.x = 420
	for k in Economie.MODULES.size():
		cartes_modules.append(_carte(m, ["serre", "panneaux", "antenne", "teleport", "dome"][k], _ameliorer_qg, Vector2(560, 62)))
	btn_agrandir = _bouton(ui, "Agrandir (Échap)", _basculer_coin)
	btn_agrandir.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	btn_agrandir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	btn_agrandir.add_theme_font_size_override("font_size", 30)
	btn_agrandir.visible = false
	# L'étagère des souvenirs.
	var s := _ecran_qg("souvenirs", "Les anciens jardiniers")
	lbl_souvenirs = _texte(s, 16, Carte.ENCRE)
	lbl_souvenirs.custom_minimum_size.x = 470
	lbl_souvenirs.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# La table des villages : elle s'ouvre aussi depuis la tablette.
	var v := _ecran_qg("villages", "Les villages")
	registre = ecrans.villages
	_faire_avis(v)
	var onglets := HBoxContainer.new()
	onglets.add_theme_constant_override("separation", 6)
	v.add_child(onglets)
	for n in 2:
		var b := _bouton(onglets, ["Villages", "Découvertes"][n], _page_registre.bind(n))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_serrer(b)
		onglets_registre.append(b)
	page_savoir = _faire_savoir()
	v.add_child(page_savoir)
	page_villages = VBoxContainer.new()
	page_villages.add_theme_constant_override("separation", 8)
	v.add_child(page_villages)
	v = page_villages
	_page_registre(0)
	var chiffres := HBoxContainer.new()
	chiffres.add_theme_constant_override("separation", 6)
	v.add_child(chiffres)
	for n in 5:
		var case_papier := PanelContainer.new()
		case_papier.add_theme_stylebox_override("panel", Carte.fond(Color(0.95, 0.89, 0.78), 12, 8, 5))
		case_papier.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		chiffres.add_child(case_papier)
		var pile := VBoxContainer.new()
		pile.add_theme_constant_override("separation", -2)
		case_papier.add_child(pile)
		for taille in [13, 19, 13]:
			var l := _texte(pile, taille, Carte.ENCRE if taille == 19 else Carte.DOUX)
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			chiffres_registre.append(l)
	lbl_registre = _texte(v, 15, Carte.DOUX)
	lbl_registre.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_fonder = _bouton(v, "", func(): _faire("fonder", [], func(ok):
		if ok:
			village_ouvert = eco.villages.size() - 1
		else:
			_message("Le Semeur : « Il faut un pré vert et dégagé, plus près d'ici. Continue de reverdir. »")
		temps_ui = 1.0))
	_serrer(btn_fonder)
	var rang := HBoxContainer.new()
	v.add_child(rang)
	for quoi in Economie.PIECES:
		btn_rendre[quoi] = _bouton(rang, "", _rendre.bind(quoi))
		btn_rendre[quoi].size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var defile := ScrollContainer.new()
	defile.custom_minimum_size = Vector2(640, 380)
	defile_registre = defile
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	v.add_child(defile)
	lignes_registre = VBoxContainer.new()
	lignes_registre.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lignes_registre.add_theme_constant_override("separation", 12)
	defile.add_child(lignes_registre)
	ui.add_child(visite)                     # par-dessus les écrans du QG

## L'événement en cours : ce qui arrive, et deux réponses possibles.
func _faire_avis(parent: Node) -> void:
	avis = PanelContainer.new()
	avis.add_theme_stylebox_override("panel", Carte.fond(Color(1.0, 0.87, 0.62), 16, 14, 10))
	parent.add_child(avis)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 5)
	avis.add_child(boite)
	for r in [[17, Carte.BRIQUE], [15, Carte.ENCRE]]:
		var l := _texte(boite, r[0], r[1])
		l.custom_minimum_size.x = 600
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_avis.append(l)
	var rang := HBoxContainer.new()
	rang.add_theme_constant_override("separation", 8)
	boite.add_child(rang)
	for n in 2:
		var b := _bouton(rang, "", _repondre.bind(n))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 14)
		_serrer(b)
		btn_avis.append(b)

func _repondre(n: int) -> void:
	_faire("repondre", [n], func(ok):
		if ok:
			sons.jouer("decouverte", -4.0)
		temps_ui = 1.0)

func _faire_savoir() -> VBoxContainer:
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 8)
	lbl_savoir = _texte(page, 16, Carte.ENCRE)
	lbl_savoir.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	var defile := ScrollContainer.new()
	defile.custom_minimum_size = Vector2(640, 440)
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	page.add_child(defile)
	var pile := VBoxContainer.new()
	pile.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pile.add_theme_constant_override("separation", 6)
	defile.add_child(pile)
	for r in Societe.PALIERS.size():
		titres_savoir.append(_texte(pile, 15, Carte.BRIQUE))
		for id in Societe.DECOUVERTES:
			if Societe.DECOUVERTES[id].rang == r:
				cartes_savoir[id] = _carte(pile, Societe.DECOUVERTES[id].image, _etudier.bind(id), Vector2(616, 54))
	return page

func _etudier(id: String) -> void:
	_faire("etudier", [id], func(ok):
		if ok:
			sons.jouer("decouverte")
		temps_ui = 1.0)

func _page_registre(n: int) -> void:
	page_villages.visible = n == 0
	page_savoir.visible = n == 1
	for k in 2:
		onglets_registre[k].disabled = k == n
		Carte.choisi(onglets_registre[k], k == n)
	temps_ui = 1.0

func _afficher_savoir() -> void:
	var s := eco.societe
	var par_minute := s.recherche()
	lbl_savoir.text = "Savoir : %d  (+%s par minute)  ·  %d découvertes sur %d%s" % [int(s.savoir), _nombre(par_minute), s.faites.size(), Societe.DECOUVERTES.size(),
		"\nPersonne ne cherche pour l'instant : place des chercheurs dans tes villages." if par_minute <= 0.0 else ""]
	for r in Societe.PALIERS.size():
		var reste: int = Societe.PALIERS[r] - s.faites.size()
		titres_savoir[r].text = ["Premiers savoirs", "Grands travaux", "Sagesse"][r] + ("  ·  encore %d découverte%s avant" % [reste, "s" if reste > 1 else ""] if reste > 0 else "")
	for id in cartes_savoir:
		var d: Dictionary = Societe.DECOUVERTES[id]
		var su := s.sait(id)
		cartes_savoir[id].montrer(d.nom, d.effet.left(1).to_upper() + d.effet.substr(1), "trouvé" if su else "%d savoir" % int(d.cout), s.refus(id) == "", not su)

func _afficher_avis() -> void:
	var s := eco.societe
	avis.visible = s.evenement >= 0
	defile_registre.custom_minimum_size.y = 230 if avis.visible else 350
	if not avis.visible:
		return
	var f: Dictionary = Societe.EVENEMENTS[s.evenement]
	lbl_avis[0].text = f.nom
	lbl_avis[1].text = f.texte
	for n in 2:
		btn_avis[n].text = "%s\n%s" % f.choix[n]
		btn_avis[n].disabled = not s.peut_repondre(n)

## Sous la carte postale : le compte joueur du studio et l'envoi de la carte aux amis (lot 2).
func _panneau_compte(p: VBoxContainer) -> void:
	add_child(compte)
	var boite := VBoxContainer.new()
	boite.add_theme_constant_override("separation", 6)
	p.add_child(boite)
	var hors := HBoxContainer.new()                 # pas encore connecté
	hors.add_theme_constant_override("separation", 6)
	boite.add_child(hors)
	_champ_papier(hors, champ_pseudo, 118)
	_champ_papier(hors, champ_mdp, 118)
	champ_pseudo.placeholder_text = "Pseudo"
	champ_pseudo.max_length = 20
	champ_mdp.placeholder_text = "Mot de passe"
	champ_mdp.secret = true
	champ_mdp.text_submitted.connect(func(_t): _compte_entrer(false))
	_bouton(hors, "Entrer", _compte_entrer.bind(false))
	_bouton(hors, "Créer", _compte_entrer.bind(true))
	var dans := HBoxContainer.new()                 # connecté
	dans.add_theme_constant_override("separation", 6)
	boite.add_child(dans)
	btn_envoyer = _bouton(dans, "Envoyer ma carte postale", _envoyer_carte)
	_bouton(dans, "Se déconnecter", compte.deconnecter)
	var ajout := HBoxContainer.new()                # les amis (communs à tous les jeux du studio)
	ajout.add_theme_constant_override("separation", 6)
	boite.add_child(ajout)
	_champ_papier(ajout, champ_ami, 180)
	champ_ami.placeholder_text = "Pseudo d'un ami"
	champ_ami.max_length = 20
	champ_ami.text_submitted.connect(func(_t): _ajouter_ami())
	_bouton(ajout, "Ajouter", _ajouter_ami)
	var defile := ScrollContainer.new()
	defile.custom_minimum_size = Vector2(380, 96)
	defile.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	boite.add_child(defile)
	liste_amis.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	defile.add_child(liste_amis)
	ligne_cadeau.add_theme_constant_override("separation", 6)   # un cadeau par ami et par jour (Cadeaux)
	ligne_cadeau.visible = false
	boite.add_child(ligne_cadeau)
	lbl_cadeau = _texte(ligne_cadeau, 14, Carte.ENCRE)
	_champ_papier(ligne_cadeau, champ_mot, 150)
	champ_mot.placeholder_text = "Petit mot (facultatif)"
	champ_mot.max_length = Cadeaux.MAX_MOT
	for sorte in Cadeaux.SORTES:
		_bouton(ligne_cadeau, Cadeaux.SORTES[sorte].nom, _offrir.bind(sorte)).tooltip_text = Cadeaux.SORTES[sorte].effet
	_bouton(ligne_cadeau, "×", func() -> void: ligne_cadeau.visible = false)
	lbl_compte = _texte(boite, 14, Carte.DOUX)
	lbl_compte.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl_compte.custom_minimum_size.x = 380
	var maj := func() -> void:
		hors.visible = not compte.connecte()
		dans.visible = compte.connecte()
		ajout.visible = compte.connecte()
		defile.visible = compte.connecte()
		ligne_cadeau.visible = ligne_cadeau.visible and compte.connecte()
		lbl_compte.text = ("Compte du studio : %s. Tes amis verront ta carte quand tu l'enverras." % compte.pseudo) if compte.connecte() \
			else "Un compte du studio (le même que pour Ricochet) pour envoyer ta carte à tes amis."
	compte.change.connect(maj)
	compte.fini.connect(_compte_fini)
	maj.call()

## Un champ de texte sur le papier crème des écrans du QG.
func _champ_papier(parent: Node, l: LineEdit, large: int) -> void:
	l.custom_minimum_size = Vector2(large, 34)
	l.add_theme_font_size_override("font_size", 15)
	l.add_theme_color_override("font_color", Carte.ENCRE)
	l.add_theme_color_override("caret_color", Carte.ENCRE)
	l.add_theme_color_override("font_placeholder_color", Color(Carte.ENCRE, 0.45))
	var fond := _style(Color(1, 1, 1, 0.75), 8)
	fond.set_content_margin_all(6)
	l.add_theme_stylebox_override("normal", fond)
	l.add_theme_stylebox_override("focus", fond)
	parent.add_child(l)

func _compte_entrer(nouveau: bool) -> void:
	if champ_pseudo.text.strip_edges() == "" or champ_mdp.text == "":
		lbl_compte.text = "Écris ton pseudo et ton mot de passe."
		return
	lbl_compte.text = "Un instant…"
	if nouveau:
		compte.creer(champ_pseudo.text, champ_mdp.text)
	else:
		compte.connecter(champ_pseudo.text, champ_mdp.text)

func _envoyer_carte() -> void:
	btn_envoyer.disabled = true
	lbl_compte.text = "La carte part…"
	compte.appeler("envoyer_carte", {"carte": Jardin.carte(eco, compte.pseudo)})

func _compte_fini(quoi: String, ok: bool, d: Variant, message: String) -> void:
	if quoi == "envoyer_carte":
		btn_envoyer.disabled = false
	if not ok:
		if quoi != "prolonger":
			lbl_compte.text = message
		return
	match quoi:
		"connexion":
			champ_mdp.text = ""
			lbl_compte.text = "Bonjour %s ! Tu peux envoyer ta carte postale." % compte.pseudo
			compte.appeler("amis")
			_ouvrir_cadeaux()
		"envoyer_carte":
			lbl_compte.text = "Carte postale envoyée : tes amis la verront."
		"ajouter_ami":
			champ_ami.text = ""
			lbl_compte.text = "%s fait partie de tes amis. Tu verras sa carte dès que ce joueur t'ajoutera aussi." % Jardin._texte(d)
			compte.appeler("amis")
		"amis":
			_montrer_amis(d)
		"offrir":
			ligne_cadeau.visible = false
			champ_mot.text = ""
			lbl_compte.text = "Cadeau laissé à %s : il l'ouvrira à son prochain passage au QG." % Jardin._texte(d)
			compte.appeler("amis")
		"ouvrir_cadeaux":
			var lignes := Cadeaux.ouvrir(eco, Cadeaux.valides(d))
			if not lignes.is_empty():
				lbl_compte.text = "Cadeaux reçus :\n" + "\n".join(lignes)
				sons.jouer("achat", -4.0)
		"jardin":
			var carte := Jardin.valide(d)
			if carte.is_empty():
				lbl_compte.text = "Cette carte postale est abîmée."
				return
			carte_montree = carte
			img_carte.texture = ImageTexture.create_from_image(Jardin.image(carte, 128))
			legende.text = "Le jardin de %s :\n%s de planète vivante,\n%d village(s)." % [carte.jardinier,
				_pourcent(carte.vie), carte.villages.size()]

## La carte affichée (la nôtre, ou celle d'un ami après « Voir »), en 3D.
func _visiter() -> void:
	if not carte_montree.is_empty():
		visite.ouvrir(carte_montree, carte_montree.jardinier == "")

## Les cadeaux laissés par les amis s'ouvrent au QG. Invité d'un équipage, la planète est celle de l'hôte : on attend.
func _ouvrir_cadeaux() -> void:
	if compte.connecte() and not eco.suit:
		compte.appeler("ouvrir_cadeaux")

func _preparer_cadeau(nom: String) -> void:
	pour_qui = nom
	lbl_cadeau.text = "Pour %s :" % nom
	ligne_cadeau.visible = true
	champ_mot.grab_focus()

func _offrir(sorte: String) -> void:
	if pour_qui != "":
		compte.appeler("offrir", {"p": pour_qui, "sorte": sorte, "mot": champ_mot.text.strip_edges()})

func _ajouter_ami() -> void:
	if champ_ami.text.strip_edges() != "":
		compte.appeler("ajouter_ami", {"p": champ_ami.text.strip_edges()})

## La liste rendue par le serveur : on ne fait confiance à rien (textes coupés, nombres bornés).
func _montrer_amis(d: Variant) -> void:
	for n in liste_amis.get_children():
		n.queue_free()
	var amis: Array = d if d is Array else []
	if amis.is_empty():
		_texte(liste_amis, 14, Carte.DOUX).text = "Pas encore d'amis : ajoute le pseudo d'un joueur du studio."
	for a in amis.slice(0, 200):
		if not a is Dictionary:
			continue
		var ligne := HBoxContainer.new()
		liste_amis.add_child(ligne)
		var nom := Jardin._texte(a.get("pseudo", ""))
		var t := _texte(ligne, 14, Carte.ENCRE)
		t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if a.get("a_carte") == true:
			t.text = "%s : %s" % [nom, _pourcent(clampf(Jardin._nombre(a.get("vie")), 0.0, 1.0))]
			_bouton(ligne, "Voir", compte.appeler.bind("jardin", {"p": nom}))
		else:
			t.text = nom + (" : pas encore de carte" if a.get("me_suit") == true else " : ne t'a pas encore ajouté")
		if a.get("peut_offrir") == true:
			_bouton(ligne, "Offrir", _preparer_cadeau.bind(nom)).tooltip_text = "Un cadeau par jour : graines rares ou coup d'arrosoir"

func _ouvrir_meuble(id: String) -> void:
	match id:
		"": return
		"porte":
			_quitter_qg()
			return
		"espace":
			_ouvrir_espace()
			return
		"radio":
			interieur.vers_meuble = ""
			reglages.ouvrir("Son")
			return
	_fermer_meuble()
	interieur.ouvert = id
	interieur.vers_meuble = ""
	ecrans[id].visible = true
	if id == "planete":
		legende.text = LEGENDE
		if compte.connecte():
			compte.appeler("amis")
			_ouvrir_cadeaux()
		carte_montree = Jardin.carte(eco, "")
		img_carte.texture = ImageTexture.create_from_image(Jardin.image(carte_montree, 128))
	sons.jouer("achat", -8.0)
	temps_ui = 1.0

func _fermer_meuble() -> void:
	visite.fermer()
	interieur.ouvert = ""
	for id in ecrans:
		ecrans[id].visible = false
	temps_ui = 1.0

func _quitter_qg() -> void:
	_fermer_meuble()
	qg.visible = false
	clic = false
	temps_ui = 1.0

## Depuis la tablette : le même registre, sans passer par le QG.
func _ouvrir_registre() -> void:
	tablette.visible = false
	registre.visible = true
	temps_ui = 1.0

## Le tableau de bord : les réserves et ce qu'elles gagnent par minute, le village qui a un problème, puis chaque village.
func _afficher_registre() -> void:
	_afficher_avis()
	onglets_registre[0].get_parent().visible = not eco.villages.is_empty()
	onglets_registre[1].text = "Découvertes" + ("  ·  une à faire !" if Societe.DECOUVERTES.keys().any(func(id): return eco.societe.refus(id) == "") else "")
	if page_savoir.visible:
		_afficher_savoir()
		return
	var vide := eco.villages.is_empty()
	chiffres_registre[0].get_parent().get_parent().get_parent().visible = not vide
	var bilan := eco.bilan()
	for k in 4:
		chiffres_registre[k * 3].text = ["Nourriture", "Eau", "Bois", "Pierre"][k]
		chiffres_registre[k * 3 + 1].text = _nombre([eco.nourriture, eco.eau_a_boire, eco.bois, eco.pierre][k])
		chiffres_registre[k * 3 + 2].text = "%s%s /min" % ["−" if bilan[k] < -0.05 else "+", _nombre(absf(bilan[k]))]
		chiffres_registre[k * 3 + 2].add_theme_color_override("font_color", Color(0.76, 0.22, 0.12) if bilan[k] < -0.05 else Carte.SEVE)
	chiffres_registre[12].text = "Bonheur"
	chiffres_registre[13].text = "%d %%" % eco.bonheur_moyen()
	chiffres_registre[13].add_theme_color_override("font_color", FicheVillage.couleur(eco.bonheur_moyen() / 100.0))
	chiffres_registre[14].text = "%d colons" % eco.population()
	lbl_registre.text = "Aucun colon pour l'instant. Le Semeur attend que la planète soit accueillante." if vide else _souci()
	var possibles := eco.villages_possibles()
	btn_fonder.visible = not vide and eco.villages.size() < Economie.MAX_COLONIES
	btn_fonder.disabled = eco.villages.size() >= possibles
	btn_fonder.text = "Fonder un nouveau village : 4 colons, avec leurs provisions" if not btn_fonder.disabled else "Prochain village : quand la planète sera vivante à %d %%" % roundi((Economie.SEUIL_COLONS + 0.05 * eco.villages.size()) * 100.0)
	while lignes_registre.get_child_count() < eco.villages.size():
		var k := lignes_registre.get_child_count()
		var bloc := VBoxContainer.new()
		bloc.add_theme_constant_override("separation", 5)
		lignes_registre.add_child(bloc)
		var entete := _bouton(bloc, "", _deplier.bind(k))
		entete.alignment = HORIZONTAL_ALIGNMENT_LEFT
		entete.clip_text = true
		_serrer(entete)
		var humeur := _jauge(bloc, Carte.SEVE, true)
		humeur.custom_minimum_size = Vector2(0, 7)
		var detail := _texte(bloc, 14, Carte.DOUX)
		detail.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		var ateliers := HBoxContainer.new()
		bloc.add_child(ateliers)
		for m in Village.EQUIPEMENTS.size():
			var b := _bouton(ateliers, "", _equiper.bind(k, m))
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.add_theme_font_size_override("font_size", 13)
			_serrer(b)
		var fiche := FicheVillage.new(self, k)
		bloc.add_child(fiche)
		bloc.move_child(fiche, 3)
	var pret := eco.demonteur(Economie.BASE) != null
	for quoi in Economie.PIECES:
		var b: Button = btn_rendre[quoi]
		var liste: Array = eco.drones if quoi == "drone" else eco.forestiers
		var reste: int = eco.niveaux[quoi]
		b.visible = reste > 0
		var oisifs := liste.filter(func(r): return r.etat in ["attend", "fini"] and not r.has("rend")).size()
		b.text = "Confier un %s aux colons  (+%d pièces)\n%s" % ["drone" if quoi == "drone" else "robot forestier", Economie.PIECES[quoi],
			"il faut d'abord un hameau de 6 habitants" if not pret else "%d en service%s" % [reste, ", dont %d sans travail" % oisifs if oisifs > 0 else ""]]
		b.disabled = not pret
	if eco.pieces > 0 or eco.rendus.drone + eco.rendus.forestier > 0:
		lbl_registre.text += "  %d pièces de vieux robots." % eco.pieces
	for k in eco.villages.size():
		var v := eco.villages[k]
		for m in Village.EQUIPEMENTS.size():
			var f: Dictionary = Village.EQUIPEMENTS[m]
			var b: Button = lignes_registre.get_child(k).get_child(4).get_child(m)
			var la := v.equipements.filter(func(q): return q.k == m)
			var refus := v.refus_equipement(m)
			b.get_parent().visible = k == village_ouvert and (eco.pieces > 0 or eco.rendus.drone + eco.rendus.forestier > 0)
			b.disabled = refus != "" or not la.is_empty()
			b.text = "%s\n%s" % [f.nom + ("" if not la.is_empty() else "  ·  %d pièces" % f.pieces), f.effet if la.is_empty() and refus in ["", "%d pièces" % f.pieces] else refus if la.is_empty() else "en place" if la[0].fait >= 1.0 else "en chantier : %d %%" % int(la[0].fait * 100.0)]
		var bloc := lignes_registre.get_child(k)
		bloc.get_child(0).text = "%s  ·  %s de %d habitants  ·  à %d m  ·  %s" % [v.nom(), Village.RANGS[v.rang()].nom.to_lower(), v.habitants, int(Globe.distance(v.centre, Economie.BASE)), "bonheur %d %%" % v.bonheur if v.installe else "attend du travail"]
		FicheVillage.teinter(bloc.get_child(1), v.bonheur / 100.0 if v.installe else 0.0)
		bloc.get_child(2).text = _besoins(v)
		bloc.get_child(3).visible = k == village_ouvert
		if k == village_ouvert:
			bloc.get_child(3).afficher()

## Ce qu'il faut regarder en premier.
func _souci() -> String:
	for v in eco.villages:
		if not v.installe:
			return "%s attend que tu répartisses le travail." % v.nom()
	var bilan := eco.bilan()
	if eco.repas < 0.7: return "Les villages manquent de nourriture : il faudrait plus d'agriculteurs."
	if eco.soif < 0.7: return "Les villages manquent d'eau : il faudrait plus de puisatiers."
	var triste: Village = null
	for v in eco.villages:
		if v.plainte() >= 0 and (triste == null or v.bonheur < triste.bonheur):
			triste = v
	if eco.part_profonde() > 0.0 and eco.villages.all(func(v): return v.postes[2] == 0):
		return "Personne n'ouvre la cendre profonde : il faudrait des jardiniers."
	if triste:
		return "%s a un souci : %s." % [triste.nom(), ["ils ont faim", "ils ont soif", "il manque des maisons", "il manque des arbres et des fleurs autour"][triste.plainte()]]
	for k in 2:
		if bilan[k] < -0.5:
			return "%s baisse : il en reste pour %d minutes." % [["La nourriture", "L'eau"][k], int([eco.nourriture, eco.eau_a_boire][k] / -bilan[k])]
	return "Les villages mettent bois et pierre de côté pour le grand jardin." if eco.reserver else "Tout va bien dans les villages."

func _deplier(k: int) -> void:
	village_ouvert = -1 if village_ouvert == k else k
	temps_ui = 1.0

func _rendre(quoi: String) -> void:
	_faire("rendre", [quoi], func(ok):
		if ok:
			eco.decouvertes["recyclage"] = true
			sons.jouer("foret")
			temps_ui = 1.0)

func _equiper(k: int, m: int) -> void:
	_faire("equiper", [k, m], func(ok):
		if ok:
			sons.jouer("decouverte", -4.0)
		elif eco.villages[k].refus_equipement(m) == "":
			_message("Pas de place dégagée autour de %s pour l'instant." % eco.villages[k].nom())
		temps_ui = 1.0)

## Ce que fait un village, et ce qui lui manque.
func _besoins(v: Village) -> String:
	if not v.installe:
		return "Ils attendent que tu répartisses le travail, ou « Équilibrer » pour qu'ils le fassent eux-mêmes."
	var t: Array[String] = ["%d champ%s, %d maison%s" % [v.champs.size(), "s" if v.champs.size() > 1 else "", v.cabanes.size(), "s" if v.cabanes.size() > 1 else ""]]
	var chantier := (v.batiments + v.cabanes).filter(func(m): return m.fait < 1.0)
	if not chantier.is_empty():
		t.append("en chantier : %s (%d %%)" % [Village.BATIMENTS[chantier[0].k].nom if chantier[0].has("k") else "une maison", int(chantier[0].fait * 100.0)])
	if v.habitants >= v.places():
		t.append("il manque des maisons" if v.habitants > v.places() else "les maisons sont pleines")
	if v.sans_travail() > 0:
		t.append("%d sans travail" % v.sans_travail())
	for f in Village.BATIMENTS.size():
		if not v.batiments.any(func(b): return b.k == f):
			var b: Dictionary = Village.BATIMENTS[f]
			if v.rang() >= b.rang and (eco.bois < b.bois or eco.pierre < b.pierre):
				t.append("%s : il faut %d de bois et %d de pierre" % [b.nom, b.bois, b.pierre])
			break
	return "  ·  ".join(t)

## Le garage : on y entre, on s'approche d'un véhicule, et sa fiche s'ouvre à côté.
func _faire_garage() -> void:
	garage = Control.new()
	garage.set_anchors_preset(Control.PRESET_FULL_RECT)
	garage.mouse_filter = Control.MOUSE_FILTER_IGNORE
	garage.visible = false
	ui.add_child(garage)
	var sortir := _bouton(garage, "Sortir (Échap)", _quitter_garage)
	sortir.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 14)
	sortir.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	sortir.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var a := _appareil("", _fermer_fiche)
	ecran_garage = a[0]
	ecran_garage.anchor_left = 0.5
	a[1].custom_minimum_size.x = 400
	lbl_fiche = a[1].get_child(0).get_child(0)
	for q in [["Vitesse", Color(1.0, 0.70, 0.35)], ["Eau à bord", Color(0.35, 0.68, 0.98)], ["Largeur du jet", Color(0.50, 0.85, 0.45)]]:
		_texte(a[1], 15, Carte.DOUX).text = q[0]
		jauges_fiche.append(_jauge(a[1], q[1], true))
	var aide := _texte(a[1], 15, Carte.ENCRE)
	aide.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	aide.name = "Aide"
	btn_conduire = _bouton(a[1], "", func(): _choisir_vehicule(int(hangar.ouvert)))
	btn_pied = _bouton(a[1], "Le ranger ici et marcher à pied", func():
		eco.conduire(-1)
		_monter()
		temps_ui = 1.0)

func _ouvrir_fiche(id: String) -> void:
	if id == "porte":
		_quitter_garage()
	elif id != "":
		hangar.ouvert = id
		hangar.vers_meuble = ""
		ecran_garage.visible = true
		sons.jouer("achat", -8.0)
		_afficher_garage()

func _fermer_fiche() -> void:
	hangar.ouvert = ""
	ecran_garage.visible = false

func _quitter_garage() -> void:
	_fermer_fiche()
	garage.visible = false
	clic = false
	temps_ui = 1.0

## La pièce où l'on se trouve : le QG, le garage, ou aucune (null) quand on est dehors.
func _dedans() -> Interieur:
	return pont if pont.ouverte else salle if salle.ouverte else (interieur if qg.visible else (hangar if garage.visible else null))

## Parler aux colons : leur donner un métier et voir comment va le village.
func _faire_village() -> void:
	var a := _appareil("", _basculer_village)
	village = a[0]
	lbl_village.append(a[1].get_child(0).get_child(0))
	for reglage in [[19, Carte.ENCRE], [15, Carte.DOUX]]:
		var l := _texte(a[1], reglage[0], reglage[1])
		l.custom_minimum_size.x = 620
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		lbl_village.append(l)
	fiche_village = FicheVillage.new(self)
	a[1].add_child(fiche_village)

func _chercher_village() -> void:
	ou_village = -1
	qui = -1
	for k in planete.colonies_posees:
		if k < eco.villages.size() and Globe.distance(ici, eco.villages[k].centre) < 24.0:
			ou_village = k
	var proche := 3.5 + _assise() * 0.5
	for c in planete.colons_vus:
		if c[0] == ou_village and Globe.distance(ici, c[2]) < proche:
			proche = Globe.distance(ici, c[2])
			qui = c[1]

func _basculer_village() -> void:
	if espace or coin_ecran or not (village.visible or ou_village >= 0):
		return
	get_tree().call_group("message", "queue_free")
	tablette.visible = false
	qg.visible = false
	garage.visible = false
	arche.visible = false
	village.visible = not village.visible
	if village.visible:
		var v := eco.villages[ou_village]
		interlocuteur = qui if qui >= 0 else randi() % v.habitants
		lbl_village[1].text = "%s : « %s »" % [v.prenom(interlocuteur), v.parole(interlocuteur)]
		eco.decouvertes["village"] = true
	temps_ui = 1.0

func _afficher_village() -> void:
	var v := eco.villages[ou_village]
	lbl_village[0].text = "Village : %s" % v.nom()
	var finies := v.cabanes.filter(func(m): return m.fait >= 1.0).size()
	lbl_village[2].text = "%s de %d habitants, bonheur %d %%  ·  %d champs  ·  %d maisons%s\n%s\nRéserves des villages : nourriture %s, eau %s, bois %s, pierre %s" % [Village.RANGS[v.rang()].nom, v.habitants, v.bonheur, v.champs.size(), finies,
		"  ·  une en chantier" if finies < v.cabanes.size() else "", _etat_batiments(v), _nombre(eco.nourriture), _nombre(eco.eau_a_boire), _nombre(eco.bois), _nombre(eco.pierre)]
	fiche_village.numero = ou_village
	fiche_village.afficher()

func _etat_batiments(v: Village) -> String:
	var t: Array[String] = []
	for f in v.batiments:
		t.append("%s%s" % [Village.BATIMENTS[f.k].nom, " (%s)" % Village.BATIMENTS[f.k].effet if f.fait >= 1.0 else " en chantier"])
	var suite := ""
	for f in Village.BATIMENTS.size():
		if suite == "" and not v.batiments.any(func(b): return b.k == f):
			var b: Dictionary = Village.BATIMENTS[f]
			suite = "Prochain bâtiment : %s, %s" % [b.nom, "avec %d de bois et %d de pierre" % [b.bois, b.pierre] if v.rang() >= b.rang else "à partir de %d habitants" % Village.RANGS[b.rang].min]
	return ("Bâtiments : " + ", ".join(t) + ".\n" if not t.is_empty() else "") + suite

func _faire_echantillons() -> void:
	for n in [ambres, rayons]:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = Formes.echantillon() if n == ambres else Formes.cylindre(0.05, 0.5, 26.0, 8)
		mm.instance_count = eco.arche.lieux.size()
		n.multimesh = mm
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		n.custom_aabb = AABB(Vector3.ONE * -400.0, Vector3.ONE * 800.0)
		add_child(n)
	var lueur := StandardMaterial3D.new()
	lueur.albedo_color = Color(1.0, 0.8, 0.4, 0.2)
	lueur.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	lueur.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	lueur.cull_mode = BaseMaterial3D.CULL_DISABLED
	rayons.material_override = lueur
	_montrer_echantillons()

func _montrer_echantillons() -> void:
	var n := 0
	for l in eco.arche.lieux:
		if not l.pris:
			ambres.multimesh.set_instance_transform(n, Transform3D(Planete.repere(l.d, n).scaled_local(Vector3.ONE * 1.5), Globe.point(l.d)))
			rayons.multimesh.set_instance_transform(n, Transform3D(Planete.repere(l.d), Globe.point(l.d) + l.d * 13.0))
			n += 1
	ambres.multimesh.visible_instance_count = n
	rayons.multimesh.visible_instance_count = n

## L'Arche : une ligne par espèce, avec l'étape en cours.
func _faire_arche() -> void:
	var a := _appareil("L'Arche", _basculer_arche)
	arche = a[0]
	var grille := GridContainer.new()
	grille.columns = 2
	grille.add_theme_constant_override("h_separation", 8)
	grille.add_theme_constant_override("v_separation", 8)
	a[1].add_child(grille)
	for k in Arche.ESPECES.size():
		var b := _carte(grille, "bete_" + ["papillon", "abeille", "mesange", "lapin", "canard", "cerf", "renard", "raie"][k], _agir_espece.bind(k), Vector2(530, 76))
		boutons_especes.append(b)
	var note := _texte(a[1], 14, Carte.DOUX)
	note.text = "Trouver les échantillons (flèche verte)  >  analyser  >  faire éclore  >  préparer l'habitat  >  relâcher"

## Le grand jardin : l'étape en cours, ce qu'elle demande, et le bouton pour la lancer.
func _faire_jardin() -> void:
	var a := _appareil("Le grand jardin", _basculer_jardin)
	jardin = a[0]
	lbl_jardin = _texte(a[1], 17, Carte.ENCRE)
	lbl_jardin.custom_minimum_size.x = 500
	lbl_jardin.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	btn_batir = _bouton(a[1], "", _batir_jardin)
	btn_reserver = _bouton(a[1], "", func(): _faire("reserver", [not eco.reserver], func(_ok): temps_ui = 1.0))

func _basculer_jardin() -> void:
	if espace or coin_ecran or not (jardin.visible or eco.histoire.pres_du_jardin(ici)):
		return
	get_tree().call_group("message", "queue_free")
	tablette.visible = false
	jardin.visible = not jardin.visible
	temps_ui = 1.0

func _afficher_jardin() -> void:
	var h := eco.histoire
	var t := ""
	for k in Histoire.PHASES.size():
		t += "%s%s\n" % [Histoire.PHASES[k].nom, " : fait" if k < h.phase else (" : en cours, %d %%" % int(100.0 * h.chantier / Histoire.DUREE) if k == h.phase and h.chantier >= 0.0 else "")]
	if h.fini:
		t = h.but()
	elif h.chantier < 0.0:
		t += "\nPour cette étape :"
		for b in h.besoins():
			t += "\n%s  %s" % ["OK  " if b[1] else "Il manque :", b[0]]
	else:
		t += "\nTous les villages ont envoyé du monde. Reviens dans un moment !"
	lbl_jardin.text = t
	btn_batir.visible = not h.fini and h.chantier < 0.0
	btn_reserver.visible = btn_batir.visible and not eco.villages.is_empty() and (Histoire.PHASES[h.phase].bois > 0.0 or Histoire.PHASES[h.phase].pierre > 0.0)
	btn_reserver.text = "Les villages gardent tout pour le jardin  ·  les laisser rebâtir" if eco.reserver else "Garder bois et pierre pour le jardin (les villages ne bâtissent plus rien de neuf)"
	if btn_batir.visible:
		btn_batir.text = Histoire.PHASES[h.phase].nom
		btn_batir.disabled = not h.peut_batir()

func _batir_jardin() -> void:
	var derniere := eco.histoire.phase == Histoire.PHASES.size() - 1
	_faire("batir", [], func(ok):
		if not ok:
			return
		jardin.visible = false
		temps_ui = 1.0
		if not derniere:
			sons.jouer("colons")
			_message("Les colons arrivent de tous les villages avec leurs outils.", 7.0)
		elif not equipage.actif():       # à plusieurs, l'hôte la lance pour tout le monde
			fin_commune())

func _ecouter_vestige() -> void:
	if vestige < 0 or espace or coin_ecran:
		return
	if not eco.histoire.peut_ecouter(vestige):
		_message("Le Gardien dort. Il n'ouvrira les mains que pour quelqu'un qui connaît toute l'histoire : %d vestiges t'attendent encore." % (Histoire.GARDIEN - eco.histoire.trouves.size()), 8.0)
		return
	get_tree().call_group("message", "queue_free")
	tablette.visible = false
	scenes.vestige(vestige)

func _pres_de_l_arche() -> bool:
	return Globe.distance(ici, Arche.lieu()) < Arche.PORTEE

func _basculer_arche() -> void:
	if espace or coin_ecran or not (arche.visible or _pres_de_l_arche()):
		return
	get_tree().call_group("message", "queue_free")
	if not eco.arche.construite:
		_faire("arche", [], func(ok):
			if ok:
				_grandir()
				sons.jouer("decouverte")
				_basculer_arche()
			else:
				_message("Il faut %s de sève pour ouvrir l'Arche." % _nombre(Arche.PRIX), 5.0))
		return
	tablette.visible = false
	qg.visible = false
	garage.visible = false
	village.visible = false
	arche.visible = not arche.visible
	temps_ui = 1.0

func _agir_espece(k: int) -> void:
	_faire("espece", [k], _espece_avance.bind(k))

func _espece_avance(ok, k: int) -> void:
	if not ok:
		return
	if eco.arche.libre(k):
		_grandir()
		arche.visible = false
		sons.jouer("colons")
		var fin := "\nLe Semeur : « La planète respire. Dès qu'elle sera assez verte, je réveillerai des colons. »" if eco.arche.relachees() == Arche.AVANT_COLONS and eco.colonies.is_empty() else ""
		_message("%s : de retour sur la planète ! Regarde autour de toi. (%s)%s" % [Arche.ESPECES[k].nom, Arche.ESPECES[k].effet, fin], 11.0)
	else:
		sons.jouer("achat")
	temps_ui = 1.0

func _afficher_arche() -> void:
	var a := eco.arche
	var limite := a.suivante() if a.suivante() >= 0 else 99
	for k in boutons_especes.size():
		var f: Dictionary = Arche.ESPECES[k]
		var s: Dictionary = a.etats[k]
		var b := boutons_especes[k]
		var peut := a.peut_agir(k)
		var secret: bool = k > limite + 1 and s.etat == Arche.CHERCHER
		b.cacher(secret)
		if secret:
			b.montrer("? ? ?", "échantillons mystérieux déjà trouvés : %d" % s.ech if s.ech > 0 else "une espèce encore endormie", "", false)
			continue
		match s.etat:
			Arche.CHERCHER:
				if s.ech < f.ech:
					b.montrer(f.nom, "cherche %s dans la cendre" % f.trouve, "%d sur %d" % [s.ech, f.ech], peut)
				else:
					b.montrer(f.nom, "analyser et faire éclore  ·  %s" % f.effet, _nombre(f.cout), peut)
			Arche.ECLORE: b.montrer(f.nom, f.effet, "éclosion %d %%" % int(100.0 * s.t / f.duree), peut, false)
			Arche.PRETE:
				var h := a.habitat(k)
				b.montrer(f.nom, "habitat : %s" % h[0], "relâcher !" if h[1] else "il manque un habitat", peut)
			Arche.LIBRE: b.montrer(f.nom, f.effet, "de retour", peut, false)

## Ramasser, découvrir, et orienter la flèche verte.
func _explorer() -> void:
	if espace or demo:
		return
	if _cherche_encore == false and eco.arche.a_ramasser(ici):
		_cherche_encore = true
		_faire("ramasser", [ici], _ramasse)
	if _cherche_encore == false and eco.arche.a_decouvrir(ici):
		_cherche_encore = true
		_faire("decouvrir", [ici], _decouvre)
	_pister()

var _cherche_encore := false             # une réponse est en route

func _ramasse(k) -> void:
	_cherche_encore = false
	if k is int and k >= 0:
		_montrer_echantillons()
		sons.jouer("decouverte")
		var connu: bool = eco.arche.construite and k <= eco.arche.suivante() + 1
		_message("Tu as trouvé %s ! (%s : %d sur %d)" % [Arche.ESPECES[k].trouve, Arche.ESPECES[k].nom if connu else "espèce inconnue", eco.arche.etats[k].ech, Arche.ESPECES[k].ech]
			+ ("" if eco.arche.construite else "\nL'Arche, près de la capsule, saurait quoi en faire."), 7.0)

func _decouvre(s) -> void:
	_cherche_encore = false
	if s is Dictionary and not s.is_empty():
		var gain: float = s.gain
		sons.jouer("decouverte")
		_message("Découvert loin de tout : %s a poussé ici, semé par une mésange. (+ %s de sève)" % [["un massif de fleurs", "un buisson à baies", "un bouleau", "un pommier", "un grand chêne"][s.e], _nombre(gain)], 8.0)

func _pister() -> void:
	but_piste = eco.arche.piste(ici)
	var cherche: bool = eco.arche.suivante() >= 0 and eco.arche.etats[eco.arche.suivante()].etat == Arche.CHERCHER
	nom_piste = "échantillon" if cherche else "secret"
	var h := eco.histoire.piste(ici)
	if h[0] != Vector3.ZERO and (but_piste == Vector3.ZERO or not cherche or ici.dot(h[0]) > ici.dot(but_piste)):
		but_piste = h[0]
		nom_piste = h[1]

func _pres_de_la_salle() -> bool:
	return Globe.distance(ici, Economie.lieu_salle()) < Economie.PORTEE_GARAGE

func _basculer_salle() -> void:
	if espace or coin_ecran or not (salle.ouverte or _pres_de_la_salle()):
		return
	get_tree().call_group("message", "queue_free")
	if not eco.salle:
		_faire("salle", [], func(ok):
			if ok:
				_grandir()
				sons.jouer("decouverte")
				_basculer_salle()
			else:
				_message("Il faut %s de sève pour construire la salle d'arcade." % _nombre(Economie.PRIX_SALLE), 5.0))
		return
	tablette.visible = false
	clic = false
	salle.entrer(0, 0.0, [])
	temps_ui = 1.0

func _pres_du_garage() -> bool:
	return Globe.distance(ici, Economie.lieu_garage()) < Economie.PORTEE_GARAGE

func _basculer_garage() -> void:
	if espace or coin_ecran or not (garage.visible or _pres_du_garage()):
		return
	get_tree().call_group("message", "queue_free")
	if not eco.garage:
		_faire("garage", [], func(ok):
			if ok:
				_grandir()
				sons.jouer("decouverte")
				_basculer_garage()
			else:
				_message("Il faut %s de sève pour construire le garage." % _nombre(Economie.PRIX_GARAGE), 5.0))
		return
	tablette.visible = false
	qg.visible = false
	village.visible = false
	if garage.visible:
		_quitter_garage()
		return
	garage.visible = true
	clic = false
	hangar.entrer(_palier_garage(), 0.0, [])
	_afficher_garage()
	temps_ui = 1.0

const PRES_VEHICULE := 5.0

func _choisir_vehicule(k: int) -> void:
	if k == eco.achetes:                 # à peine construit : on l'admire d'abord sur sa place
		_faire("vehicule", [], func(ok):
			if ok:
				eco.conduire(k)
				sons.jouer("colons")
				hangar.meubler(_palier_garage())
				_au_volant(k))
		return
	if k != eco.vehicule:
		eco.conduire(k)
	sons.jouer("achat")
	_quitter_garage()                    # et on sort au volant
	_au_volant(k)

func _au_volant(k: int) -> void:
	_monter()
	zoom_voulu = _borner(maxf(zoom_voulu, 18.0 + eco.rayon_arrosoir() * (1.6 if k == 9 else 1.0)))
	temps_ui = 1.0

func _monter() -> void:
	var k := eco.vehicule
	monture.choisir(k if k >= 0 else eco.gare)
	if vitrine.is_inside_tree():
		_grandir()
	arrive = false
	pousse.assis = k > 0                 # ensuite, l'eau sort du véhicule
	var assise := 0.0 if k < 0 else float(Economie.VEHICULES[k].assise)
	mat_jet.set_shader_parameter("sol", assise)
	bec_jet = (Vector3(0.44, 0.96, -0.86) if k <= 0 else Vector3(0, Economie.VEHICULES[k].bec.y - assise, -Economie.VEHICULES[k].bec.x))
	jet.custom_aabb = AABB(Vector3(-30, -12, -60), Vector3(60, 24, 64))

## F : descendre n'importe où, même en roulant ; remonter à côté ; sinon appeler le véhicule, qui vient tout seul.
func _monter_ou_descendre() -> void:
	if espace or saut > 0.0 or registre.visible or tablette.visible or qg.visible or garage.visible or village.visible or arche.visible or coin_ecran:
		return
	if eco.vehicule >= 0:
		var k := eco.vehicule
		depuis_saut = Globe.pose(ici, Equipier.tirant(k)) + ici * _assise()
		eco.descendre(ici, regard)
		roule_seul = eco.vitesse() * Economie.VEHICULES[k].vitesse if en_marche else 0.0
		var cote := regard.cross(ici)
		_deplacer(Globe.avancer(ici, cote, 1.1 if k < 1 else (1.7 if k < 3 else 2.3)))
	elif eco.gare < 0:
		return
	elif Globe.distance(ici, eco.lieu_gare) < PRES_VEHICULE:
		var k := eco.gare
		depuis_saut = Globe.pose(ici, Equipier.tirant(-1))
		_deplacer(eco.lieu_gare)
		regard = eco.cap_gare
		eco.conduire(k)
	else:
		if Globe.distance(ici, eco.lieu_gare) > 45.0:      # il arrive de derrière, pas de l'autre bout du monde
			eco.lieu_gare = Globe.avancer(ici, -avant, 45.0)
		arrive = true
		sons.jouer("achat")
		return
	saut = 1.0
	sons.jouer("achat")
	_monter()
	temps_ui = 1.0

## Change Pousse de place sans que la vue ne bascule.
func _deplacer(neuf: Vector3) -> void:
	var q := Quaternion(ici, neuf) if ici.dot(neuf) < 0.9999999999 else Quaternion.IDENTITY
	ici = neuf
	avant = q * avant
	regard = q * regard

## Le véhicule sans conducteur : il finit sa course, attend, ou rejoint Pousse qui l'appelle.
func _garer(dt: float) -> void:
	var l := eco.lieu_gare
	if arrive:
		var reste := Globe.distance(l, ici)
		roule_seul = move_toward(roule_seul, minf(16.0, 2.0 + reste * 1.2), dt * 14.0)
		var vers := (ici - l * ici.dot(l)).normalized()
		eco.cap_gare = eco.cap_gare.slerp(vers, minf(1.0, dt * 5.0)) if eco.cap_gare.dot(vers) > -0.99 else vers
		if reste < 4.0:
			arrive = false
	else:
		roule_seul = move_toward(roule_seul, 0.0, dt * (3.0 + roule_seul * 0.7))
	if roule_seul > 0.0:
		var neuf := Globe.avancer(l, eco.cap_gare, roule_seul * dt)
		var roc := eco.rocher_proche(neuf)
		for o in [Economie.BASE] + ([eco.rochers[roc]] if roc >= 0 else []):      # il contourne ce qui est solide
			if Globe.distance(neuf, o) < 4.4:
				neuf = Globe.avancer(o, neuf - o * neuf.dot(o), 4.4)
		if l.dot(neuf) < 0.9999999999:
			eco.cap_gare = Quaternion(l, neuf) * eco.cap_gare
		eco.lieu_gare = neuf
	l = eco.lieu_gare
	eco.cap_gare = (eco.cap_gare - l * eco.cap_gare.dot(l)).normalized()

func _afficher_garage() -> void:
	var textes := []
	for k in 10:
		var v: Dictionary = Economie.VEHICULES[k]
		textes.append("? ? ?" if k > eco.achetes else ("%s\n%s de sève" % [v.nom, _nombre(v.cout)] if k == eco.achetes else v.nom + ("\nau volant" if k == eco.vehicule else ("\nt'attend dehors" if k == eco.gare else ""))))
	hangar.garer(eco.achetes, textes)
	if hangar.ouvert == "":
		return
	var k := int(hangar.ouvert)
	var v: Dictionary = Economie.VEHICULES[k]
	var aide: Label = ecran_garage.find_child("Aide", true, false)
	var secret := k > eco.achetes
	lbl_fiche.text = "Un colis du Semeur" if secret else str(v.nom)
	aide.text = "Encore scellé. Construis d'abord le véhicule de la place d'avant." if secret else str(v.aide).capitalize().left(1) + str(v.aide).substr(1) + "."
	for i in 3:
		jauges_fiche[i].value = 0.0 if secret else [v.vitesse / 2.5, sqrt(v.eau / 14.0), v.zone / 2.4][i]
	btn_conduire.visible = not secret
	btn_conduire.text = Reglages.lettres("Construire  ·  %s de sève (F)" % _nombre(v.cout) if k == eco.achetes else ("Repartir avec (F)" if k == eco.vehicule else "Prendre le volant (F)"))
	btn_conduire.disabled = k == eco.achetes and eco.seve < v.cout
	btn_pied.visible = k == eco.vehicule

## Moins de marge : la tablette doit tenir dans la hauteur de l'écran.
func _serrer(b: Button) -> void:
	b.custom_minimum_size.y = 0
	for etat in ["normal", "hover", "pressed", "disabled"]:
		var s: StyleBoxFlat = b.get_theme_stylebox(etat)
		s.content_margin_top = 5
		s.content_margin_bottom = 5

func _basculer_tablette() -> void:
	if espace or coin_ecran or _dedans():
		return
	garage.visible = false
	village.visible = false
	arche.visible = false
	get_tree().call_group("message", "queue_free")
	qg.visible = false
	tablette.visible = not tablette.visible
	temps_ui = 1.0

func _ameliorer_qg() -> void:
	_faire("module", [], func(ok):
		if ok:
			_grandir()
			interieur.meubler(eco.modules)
			sons.jouer("colons")
			temps_ui = 1.0)

## Niveau 4 du QG : un éclair, et Pousse est devant la capsule.
func _teleporter() -> void:
	if eco.modules < 4 or espace or coin_ecran:
		return
	var d := Globe.avancer(Economie.BASE, Vector3.BACK, 7.0)
	var q := Quaternion(ici, d) if ici.dot(d) < 0.9999999 and ici.dot(d) > -0.9999 else Quaternion.IDENTITY
	ici = d
	avant = q * avant
	regard = q * regard
	sons.jouer("decouverte")
	temps_ui = 1.0

func _qg_ouvrable() -> bool:
	return _pres_du_qg() or eco.modules >= 3

func _pres_du_qg() -> bool:
	return Globe.distance(ici, Economie.BASE) < Economie.PORTEE_QG

func _basculer_qg() -> void:
	if coin_ecran:
		return
	if espace:
		_quitter_espace()
		return
	get_tree().call_group("message", "queue_free")
	tablette.visible = false
	if qg.visible:
		_quitter_qg()
		return
	if not _qg_ouvrable():
		return
	_entrer()

func _entrer() -> void:
	registre.visible = false
	qg.visible = true
	clic = false
	temps_ui = 1.0
	# La mesure est prise maintenant, et ne bouge plus jusqu'à la prochaine visite.
	var progres := eco.mesurer()
	lbl_vie.text = _pourcent(eco.releve)
	jauge_vie.value = eco.releve
	lbl_progres.text = "Rien de neuf depuis ta dernière visite." if progres < 0.00005 else "+ %s depuis ta dernière visite" % _pourcent(progres)
	ecran.text = _pourcent(eco.releve)
	interieur.pourcent.text = ecran.text
	interieur.souvenirs = eco.histoire.trouves.size()
	interieur.entrer(eco.modules, eco.releve, eco.villages.map(func(v): return v.centre))

func _ouvrir_espace() -> void:
	_quitter_qg()
	espace = true
	orbite = Basis(avant.cross(ici), ici, -avant)
	elan = Vector2.ZERO
	zoom_voulu = 820.0
	btn_retour.visible = true
	repere_qg.visible = true
	temps_ui = 1.0

func _quitter_espace() -> void:
	if espace:
		espace = false
		clic = false
		zoom_voulu = 20.0
		btn_retour.visible = false
		repere_qg.visible = false
		if _qg_ouvrable():               # on se retrouve devant le hublot
			zoom = 20.0
			_entrer()
			interieur.ou = interieur.devant("espace")
		temps_ui = 1.0

## Une petite fenêtre toujours visible en bas à droite : la planète verdit pendant qu'on fait autre chose.
func _basculer_coin() -> void:
	var f := get_window()
	coin_ecran = not coin_ecran
	if coin_ecran:
		qg.visible = false
		tablette.visible = false
		garage.visible = false
		village.visible = false
		arche.visible = false
		mode_avant = f.mode
		f.mode = Window.MODE_WINDOWED
		fenetre_avant = Rect2i(f.position, f.size)
		var libre := DisplayServer.screen_get_usable_rect(f.current_screen)
		f.borderless = true
		f.always_on_top = true
		f.size = Vector2i(440, 250)
		f.position = libre.end - f.size - Vector2i(12, 12)
		Engine.max_fps = 30                  # discret aussi pour l'ordinateur
	else:
		f.always_on_top = false
		f.borderless = false
		f.size = fenetre_avant.size
		f.position = fenetre_avant.position
		f.mode = mode_avant as Window.Mode
		Engine.max_fps = Reglages.v.images_max
	btn_agrandir.visible = coin_ecran
	temps_ui = 1.0

func _appliquer_qualite() -> void:
	var vp := get_viewport()
	# La 3D a un nombre de points limité, même sur un très grand écran ; l'interface, elle, reste nette.
	var taille := get_window().size
	var points := float(maxi(taille.x * taille.y, 1))
	vp.scaling_3d_scale = clampf(sqrt([480000.0, 950000.0, 2100000.0][qualite] / points), 0.3, 1.0)
	vp.msaa_3d = [Viewport.MSAA_DISABLED, Viewport.MSAA_DISABLED, Viewport.MSAA_2X][qualite]
	visite.vue.msaa_3d = vp.msaa_3d      # la visite chez un ami suit la même qualité
	visite.vue.scaling_3d_scale = vp.scaling_3d_scale
	env.ssao_enabled = qualite == 2      # les effets les plus chers
	env.glow_enabled = qualite > 0
	rendu.regler(qualite)
	planete.proche = [6.0, 11.0, 15.0][qualite]
	planete.regler_herbe([22.0, 32.0, 42.0][qualite], [0.45, 0.75, 1.0][qualite])
	soleil.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	RenderingServer.directional_shadow_atlas_set_size([1024, 1024, 2048][qualite], true)
	temps_images = 0.0
	nb_images = 0

## Dans un navigateur, demande le vrai nom de la carte et prévient si elle n'est pas utilisée.
func _nom_carte() -> String:
	if _nom_lu != "":
		return _nom_lu
	var nom := RenderingServer.get_video_adapter_name()
	if OS.has_feature("web"):
		var vrai = JavaScriptBridge.eval("(()=>{try{const g=document.createElement('canvas').getContext('webgl2');const e=g.getExtension('WEBGL_debug_renderer_info');const n=String(g.getParameter(e?e.UNMASKED_RENDERER_WEBGL:g.RENDERER));const p=g.getExtension('WEBGL_lose_context');if(p)p.loseContext();return n}catch(x){return ''}})()", true)
		if vrai:
			nom = str(vrai)
		for mot in LOGICIELS:
			if nom.contains(mot):
				_message.call_deferred("Ton navigateur n'utilise pas ta carte graphique, le jeu va ramer. Active « l'accélération matérielle » dans ses réglages, ou prends la version Windows.", 20.0)
	_nom_lu = nom
	return nom

## Dans un navigateur, on ne démarre en « Belle » que sur une vraie carte de jeu : ailleurs, une première image trop lourde
## peut faire lâcher la carte (« WebGL context lost ») avant que la baisse automatique n'agisse.
static func qualite_de_depart(nom: String, perdue := false) -> int:
	if not OS.has_feature("web") and not perdue:
		return 2
	return _qualite_web(nom, perdue or OS.has_feature("web_android") or OS.has_feature("web_ios"))

static func _qualite_web(nom: String, faible: bool) -> int:
	if faible:
		return 0
	for mot in LOGICIELS:
		if nom.contains(mot):
			return 0
	for mot in ["NVIDIA", "GeForce", "Quadro", "Radeon RX", "Radeon Pro", "Radeon R9", "Apple M"]:
		if nom.contains(mot):
			return 2
	return 1

## La page (export_presets.cfg) note ici que le navigateur a perdu la carte graphique.
static func _carte_perdue() -> bool:
	return OS.has_feature("web") and JavaScriptBridge.eval("(()=>{try{return localStorage.getItem('bloomfall-carte-perdue')?1:0}catch(e){return 0}})()", true) == 1

static func oublier_carte_perdue() -> void:
	if OS.has_feature("web"):
		JavaScriptBridge.eval("try{localStorage.removeItem('bloomfall-carte-perdue')}catch(e){}", true)

func e_carnet() -> void:
	eco.plantes.clear()
	eco.niveaux.drone = 0
	eco.seve = 212.0
	_basculer_tablette()

func _surveiller_images(ecoule: float) -> void:
	if ecoule > 0.5:                     # onglet caché ou chargement : ne compte pas, sauf si cela se répète
		images_lourdes += 1
		if images_lourdes >= 4 and qualite_auto and not coin_ecran and qualite > 0:
			images_lourdes = 0
			qualite -= 1
			_appliquer_qualite()
		return
	images_lourdes = 0
	temps_images += ecoule
	nb_images += 1
	if temps_images > 6.0:
		if qualite_auto and not coin_ecran and qualite > 0 and nb_images / temps_images < 42.0:
			qualite -= 1
			_appliquer_qualite()
		temps_images = 0.0
		nb_images = 0

func _pourcent(x: float) -> String:
	return ("%.2f %%" % (x * 100.0)).replace(".", ",")

func _planter(e: int) -> void:
	if foret:
		_faire("foret", [e, _centre_foret(e)], _plante_ok.bind("foret"))
	else:
		_faire("planter", [e, _ou_planter()], _plante_ok.bind("plante"))

func _planter_croisee(k: int) -> void:
	_faire("croisee", [k, _ou_planter()], _plante_ok.bind("plante"))

func _plante_ok(ok, son: String) -> void:
	if ok:
		sons.jouer(son)
		pousse.planter()
	temps_ui = 1.0

func _choisir_foret(oui: bool) -> void:
	foret = oui
	de_l_herbier = false
	temps_ui = 1.0

func _choisir_herbier() -> void:
	foret = false
	de_l_herbier = true
	temps_ui = 1.0

## La forêt pousse devant Pousse, sans l'enfermer.
func _centre_foret(e: int) -> Vector3:
	return Globe.avancer(ici, regard, eco.rayon_foret(e) + 2.0)

func _ou_planter() -> Vector3:
	return Globe.avancer(ici, regard, 1.5 + Economie.PLANTES[2].ecart * 0.5)

func _acheter(id: String) -> void:
	if id in Economie.SUR_PLACE and (Globe.distance(ici, Economie.BASE) < 7.0 or Economie.au_centre(ici, 0.5)):
		_message("Trop près du campement : éloigne-toi un peu avant de construire.", 4.0)
		return
	_faire("acheter", [id, ici], func(ok):
		if ok:
			sons.jouer("achat")
			_montrer_constructions()
			temps_ui = 1.0)

func _message(t: String, duree := 6.0) -> void:
	duree = maxf(duree, voix.dire_message(t) + 1.5)      # le texte reste tant que la voix parle
	for vieux in get_tree().get_nodes_in_group("message"):
		vieux.queue_free()
	var cadre := CenterContainer.new()
	cadre.add_to_group("message")
	cadre.mouse_filter = Control.MOUSE_FILTER_IGNORE
	cadre.anchor_right = 1.0
	cadre.anchor_top = 1.0
	cadre.anchor_bottom = 1.0
	cadre.offset_top = -170
	cadre.offset_bottom = -70
	ui.add_child(cadre)
	var p := PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", Carte.fond(Color(Carte.PAGE, 0.95), 18, 18, 10))
	cadre.add_child(p)
	var l := _texte(p, 18, Carte.ENCRE)
	l.text = Reglages.lettres(Recit.lier(t))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 560
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	cadre.create_tween().tween_callback(cadre.queue_free).set_delay(duree)

func _nombre(x: float) -> String:
	if x < 1000.0:
		return ("%.1f" % x).replace(".", ",") if x < 10.0 else str(int(x))
	var unites := ["k", "M", "Md", "T"]
	var i := -1
	while x >= 1000.0 and i < unites.size() - 1:
		x /= 1000.0
		i += 1
	return ("%.1f %s" % [x, unites[i]]).replace(".", ",")

func _rafraichir_ui() -> void:
	var texte := "Sève  %s   +%s/s" % [_nombre(eco.seve), _nombre(eco.production())]
	for l in lbl_seves:
		l.text = texte
	var part := eco.reserve / eco.capacite()
	var libre: bool = not (tablette.visible or qg.visible or garage.visible or village.visible or arche.visible or registre.visible or jardin.visible or espace or coin_ecran or recit.actif or pont.ouverte or salle.ouverte)
	ui.visible = not recit.actif
	bloc_eau.visible = libre and part < 0.995
	jauge_eau.value = part
	var source := eco.eau_proche(ici)
	var m := Globe.distance(ici, source)
	fleche.visible = part < 0.35 and m > Economie.PORTEE_RECHARGE
	lbl_eau.text = "Réservoir vide : eau à %d m" % int(m) if part <= 0.001 else ("Eau à %d m" % int(m) if fleche.visible else "")
	if fleche.visible:
		var vers := source - ici * source.dot(ici)
		fleche.rotation = atan2(vers.dot(avant.cross(ici)), vers.dot(avant))
	btn_qg.visible = libre and _qg_ouvrable() and not _pres_du_garage() and not _pres_de_la_salle() and not _pres_de_l_arche() and not eco.histoire.pres_du_jardin(ici)      # un seul « (E) » à la fois
	_explorer()
	btn_arche.visible = libre and _pres_de_l_arche()
	btn_arche.text = "L'Arche (E)" if eco.arche.construite else "Ouvrir l'Arche : %s de sève (E)" % _nombre(Arche.PRIX)
	if arche.visible:
		if _pres_de_l_arche():
			_afficher_arche()
		else:
			arche.visible = false
	vestige = eco.histoire.vestige_proche(ici)
	if vestige >= 0 and not eco.histoire.leve(vestige):
		vestige = -1
	btn_vestige.visible = libre and vestige >= 0
	if vestige >= 0:
		btn_vestige.text = ("Réécouter : %s (T)" if eco.histoire.trouve(vestige) else "Écouter : %s (T)") % Histoire.NOMS[vestige].to_lower().replace("gardien", "Gardien")
	btn_jardin.visible = libre and eco.histoire.pres_du_jardin(ici)
	if jardin.visible:
		if eco.histoire.pres_du_jardin(ici):
			_afficher_jardin()
		else:
			jardin.visible = false
	if eco.histoire.phase >= 2:
		sons.composer()
	_chercher_village()
	btn_village.visible = libre and vestige < 0 and ou_village >= 0
	if ou_village >= 0:
		btn_village.text = "Parler à %s (T)" % eco.villages[ou_village].prenom(qui) if qui >= 0 else "Village : %s (T)" % eco.villages[ou_village].nom()
	if village.visible:
		if ou_village >= 0:
			_afficher_village()
		else:
			village.visible = false
	btn_garage.visible = libre and _pres_du_garage()
	btn_salle.visible = libre and _pres_de_la_salle()
	btn_salle.text = "Salle d'arcade (E)" if eco.salle else "Construire la salle d'arcade : %s de sève (E)" % _nombre(Economie.PRIX_SALLE)
	btn_garage.text = "Garage (E)" if eco.garage else "Construire le garage : %s de sève (E)" % _nombre(Economie.PRIX_GARAGE)
	if garage.visible:
		if _pres_du_garage():
			_afficher_garage()
		else:
			_quitter_garage()
	btn_vehicule.visible = libre and not _pres_du_garage() and (eco.vehicule >= 0 or (eco.gare >= 0 and not arrive))
	if btn_vehicule.visible:
		var nom: String = Economie.VEHICULES[maxi(eco.vehicule, eco.gare)].nom
		btn_vehicule.text = "Descendre (F)" if eco.vehicule >= 0 else ("Monter : %s (F)" if Globe.distance(ici, eco.lieu_gare) < PRES_VEHICULE else "Appeler : %s (F)") % nom.to_lower()
	btn_rocher.visible = libre and rocher >= 0 and effort < 0.0
	var loin := Globe.distance(ici, Economie.BASE)
	var suivi := but_piste != Vector3.ZERO
	boussole_qg.get_parent().visible = libre and (loin > 14.0 or suivi or copain.visible)
	piste.visible = suivi
	if suivi:
		lbl_piste.text = "%s  %d m" % [nom_piste, int(Globe.distance(ici, but_piste))]
	lbl_distance.text = "QG  %d m%s" % [int(loin), "  ·  R : rentrer" if eco.modules >= 4 else ""]
	if qg.visible:
		for k in cartes_modules.size():
			var f: Dictionary = Economie.MODULES[k]
			cartes_modules[k].montrer(f.nom, f.aide, "installé" if k < eco.modules else _nombre(f.cout), k == eco.modules and eco.seve >= f.cout, k >= eco.modules)
		var nom: String = interieur.meubles[interieur.proche][0] if interieur.proche != "" else ""
		lbl_objet.text = "" if interieur.ouvert != "" else ("%s  (E)" % nom if nom != "" else "Approche-toi d'un objet, ou clique dessus")
	if qg.visible and interieur.ouvert == "souvenirs":
		lbl_souvenirs.text = _souvenirs()
	if registre.visible:
		_afficher_registre()
	if libre:
		_rencontres()
		_raconter()
	btn_tablette.visible = libre
	btn_qg.text = "Entrer au QG (E)"
	btn_tablette.text = "Tablette (Tab)"
	btn_jardin.text = "Le grand jardin (E)"
	btn_rocher.text = "Casser le rocher (C)"
	for b: Button in btn_tablette.get_parent().get_children():
		b.text = Reglages.lettres(b.text)
	lbl_objet.text = Reglages.lettres(lbl_objet.text)
	lbl_distance.text = lbl_distance.text.replace("R : rentrer", Reglages.nom_de("rentrer") + " : rentrer")
	btn_registre.visible = not eco.villages.is_empty()
	atelier.visible = not eco.drones.is_empty() or eco.rendus.drone > 0
	carnet_ui.visible = tablette.visible
	if tablette.visible:
		_afficher_carnet()
		boutons["balise"].visible = eco.glace_proche(ici)
		var ou := _ou_planter()
		rang_plantes.visible = eco.plante_connue(0)
		btns_foret[2].visible = not eco.herbier.trouvees.is_empty()
		if not btns_foret[2].visible:
			de_l_herbier = false
		for k in 3:
			btns_foret[k].disabled = [not foret and not de_l_herbier, foret, de_l_herbier][k]
			Carte.choisi(btns_foret[k], btns_foret[k].disabled)
		var refus: Array[String] = []            # un par plante connue
		if de_l_herbier:
			for k in eco.herbier.plantables():
				refus.append(eco.refus_plante(Herbier.CROISEMENTS[k].base, ou))
		for e in boutons_plantes.size():
			if eco.plante_connue(e) and not de_l_herbier:
				refus.append(eco.refus_plante(e, ou) if not foret else "" if eco.places_foret(e, _centre_foret(e)).size() >= 3 else "il faut un pré d'herbe haute, devant Pousse")
		# La même raison pour toutes : on la dit une seule fois, au-dessus.
		var commun: String = refus[0] if not refus.is_empty() and refus.count(refus[0]) == refus.size() else ""
		lbl_refus.visible = commun != ""
		lbl_refus.text = "Pas ici : " + commun
		for e in boutons_plantes.size():
			var b := boutons_plantes[e]
			b.visible = eco.plante_connue(e) and not de_l_herbier
			if not b.visible:
				continue
			var non := refus[e]
			var places := eco.places_foret(e, _centre_foret(e)).size() if foret else 1
			var prix := eco.cout_foret(e, places) if foret else eco.cout_plante(e)
			var gain := "+%s sève/s, une fois adulte%s" % [_nombre(maxi(places, 1) * Economie.PLANTES[e].seve * eco.rendement()), "s" if foret else ""]
			var nom: String = Economie.PLANTES[e].nom + ("  × %d" % (places if foret else eco.nombre_plantes(e)) if places > 0 and (foret or eco.nombre_plantes(e) > 0) else "")
			b.montrer(nom, non.left(1).to_upper() + non.substr(1) if non != "" and commun == "" else gain, _nombre(prix) if places > 0 else "", non == "" and eco.seve >= prix)
		for k in boutons_croisees.size():         # les espèces de l'herbier : une par une seulement
			var b := boutons_croisees[k]
			b.visible = de_l_herbier and eco.herbier.trouvees.has(k)
			if not b.visible:
				continue
			var c: Dictionary = Herbier.CROISEMENTS[k]
			var non := eco.refus_plante(c.base, ou)
			var prix := eco.herbier.cout(k)
			var n := eco.herbier.nombre(k)
			var gain := "+%s sève/s, une fois adulte" % _nombre(Economie.PLANTES[c.base].seve * Herbier.SEVE_CROISEE * eco.rendement())
			b.montrer(c.nom + ("  × %d" % n if n > 0 else ""), non.left(1).to_upper() + non.substr(1) if non != "" and commun == "" else gain, _nombre(prix), non == "" and eco.seve >= prix)
	if qg.visible:
		lbl_peuple.visible = not eco.villages.is_empty() or eco.arche.construite
		lbl_peuple.text = "%d colons, %d villages  ·  nourriture %s, eau %s, bois %s, pierre %s" % [eco.population(), eco.villages.size(), _nombre(eco.nourriture), _nombre(eco.eau_a_boire), _nombre(eco.bois), _nombre(eco.pierre)]
		if eco.villages.is_empty():
			lbl_peuple.text = "%d espèces de retour. Le Semeur attend %d espèces et une planète assez verte pour réveiller des colons." % [eco.arche.relachees(), Arche.AVANT_COLONS]
		var braise := eco.part_profonde()
		if braise > 0.0:
			lbl_peuple.text += "\nCendre profonde : %s de la planète. Seuls les jardiniers des villages l'ouvrent (%d au travail)." % [_pourcent(braise), eco.villages.reduce(func(n, v): return n + v.postes[2], 0)]
		var attente := eco.drones_en_attente()
		lbl_drones.visible = attente > 0
		lbl_drones.text = "%d drone%s en attente : %s" % [attente, "s" if attente > 1 else "", "la cendre profonde leur résiste, et le reste est trop loin d'un puits." if braise > 0.0 else "creuse un puits plus loin pour leur ouvrir la route."]
	for id in boutons:
		var a: Dictionary = Economie.AMELIORATIONS[id]
		var fini: bool = eco.niveaux[id] >= a.max
		var verrou := eco.verrou(id)
		var nom: String = a.nom + ("  · %d" % eco.niveaux[id] if eco.niveaux[id] > 0 else "")
		var aide: String = eco.effet(id) if eco.effet(id) != "" else a.aide
		if verrou != "":
			aide = "il faut d'abord : %s, au QG" % verrou
		boutons[id].montrer(nom, aide, "au maximum" if fini else "" if verrou != "" else _nombre(eco.cout(id)), eco.peut_acheter(id), not fini)

# --- Jeu -----------------------------------------------------------------------------------------

func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and not reglages.visible:
		var touche := Reglages.traduire(e.physical_keycode)
		if accueil.visible:
			if touche == KEY_ESCAPE:
				accueil.reculer()
			return
		if recit.actif:
			if touche == KEY_ESCAPE:
				recit.passer()
			elif touche in [KEY_E, KEY_SPACE, KEY_ENTER]:
				recit.suivant()
			return
		if pont.ouverte:
			match touche:
				KEY_E, KEY_ENTER: _utiliser_pont(pont.proche)
				KEY_G: saluer()
			return
		if salle.ouverte:
			match touche:
				KEY_E, KEY_ENTER:
					if salle.actuel == null:
						if salle.proche != "":
							salle.utiliser(salle.proche)
					elif salle.actuel.fini:
						salle.utiliser(salle.actuel.id)
				KEY_ESCAPE:
					if salle.actuel:
						salle.arreter()
					else:
						salle.quitter()
				KEY_G: saluer()
			return
		if visite.visible:                   # la visite en 3D passe avant le reste : Échap la referme
			if touche == KEY_ESCAPE:
				visite.fermer()
			return
		match touche:
			KEY_G: saluer()
			KEY_TAB: _basculer_tablette()
			KEY_R: _teleporter()
			KEY_V: _changer_vue()
			KEY_F:
				if not garage.visible:
					_monter_ou_descendre()
				elif hangar.ouvert == "":            # au garage : F ouvre la fiche du véhicule, puis prend le volant
					if hangar.proche.is_valid_int():
						_ouvrir_fiche(hangar.proche)
				elif btn_conduire.visible and not btn_conduire.disabled:
					_choisir_vehicule(int(hangar.ouvert))
			KEY_C:
				if rocher >= 0 and not espace and _dedans() == null:
					_casser_rocher()
			KEY_T:
				if espace or _dedans() != null:
					return
				if vestige >= 0 and not (village.visible or arche.visible):
					_ecouter_vestige()
				elif village.visible or ou_village >= 0:
					_basculer_village()
			KEY_E:
				if registre.visible and not qg.visible:
					registre.visible = false
				elif garage.visible:
					if hangar.ouvert != "":
						_fermer_fiche()
					else:
						_ouvrir_fiche(hangar.proche)
				elif qg.visible:
					if interieur.ouvert != "":
						_fermer_meuble()
					else:
						_ouvrir_meuble(interieur.proche)
				elif jardin.visible or (eco.histoire.pres_du_jardin(ici) and not espace):
					_basculer_jardin()
				elif garage.visible or _pres_du_garage():
					_basculer_garage()
				elif _pres_de_la_salle():
					_basculer_salle()
				elif arche.visible or _pres_de_l_arche():
					_basculer_arche()
				elif village.visible:
					_basculer_village()
				else:
					_basculer_qg()
			KEY_ESCAPE:
				if espace:
					_quitter_espace()
					return
				if qg.visible and interieur.ouvert != "":
					_fermer_meuble()
					return
				if garage.visible and hangar.ouvert != "":
					_fermer_fiche()
					return
				if not _ecran_ouvert() and not coin_ecran:
					reglages.ouvrir("Pause", true)
					return
				registre.visible = false
				if coin_ecran:
					_basculer_coin()
				tablette.visible = false
				qg.visible = false
				garage.visible = false
				village.visible = false
				arche.visible = false
				jardin.visible = false
				temps_ui = 1.0

func _unhandled_input(e: InputEvent) -> void:
	if recit.actif:
		clic = false
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			recit.suivant()
		return
	if e is InputEventMouseButton:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				tactile = e.device == InputEvent.DEVICE_ID_EMULATION
				clic = e.pressed
				if e.pressed and not tactile and not souris_prise and _jouable():
					souris_prise = true          # le premier clic donne la vue à la souris, sans arroser
					clic = false
				if salle.actuel:
					clic = false
					salle.appui(e.pressed)
				elif _dedans() and e.pressed:
					clic = false
					if _dedans().ouvert != "":
						_fermer_meuble()
						_fermer_fiche()
					else:
						_dedans().vers_meuble = _dedans().sous(camera, get_viewport().get_mouse_position(), get_viewport().get_visible_rect().size)
			MOUSE_BUTTON_RIGHT, MOUSE_BUTTON_MIDDLE: tourne = e.pressed
			MOUSE_BUTTON_WHEEL_UP:
				if e.pressed and not espace and not premiere and zoom_voulu <= ZOOM_MIN + 0.1:
					_changer_vue()               # tout près : on passe derrière ses yeux
				zoom_voulu = _borner(zoom_voulu / 1.15)
			MOUSE_BUTTON_WHEEL_DOWN:
				if e.pressed and premiere and not espace:
					_changer_vue()
					zoom_voulu = ZOOM_MIN * 1.2
				zoom_voulu = _borner(zoom_voulu * 1.15)
	elif e is InputEventMouseMotion and espace:
		if clic or tourne:               # on attrape la planète et on la fait tourner
			elan = e.relative
			_tourner_planete(elan)
	elif e is InputEventMouseMotion and (tourne or Input.mouse_mode == Input.MOUSE_MODE_CAPTURED):
		_tourner_vue(e.relative.limit_length(400.0) * Reglages.v.souris * Vector2(1.0, -1.0 if Reglages.v.inverser else 1.0))
	elif e is InputEventMagnifyGesture:
		zoom_voulu = _borner(zoom_voulu / e.factor)

func _input(e: InputEvent) -> void:
	# Relâcher la souris au-dessus d'un bouton doit aussi arrêter Pousse.
	if e is InputEventMouseButton and not e.pressed:
		if e.button_index == MOUSE_BUTTON_LEFT:
			clic = false
			if salle.ouverte:
				salle.appui(false)
		elif e.button_index != MOUSE_BUTTON_WHEEL_UP and e.button_index != MOUSE_BUTTON_WHEEL_DOWN:
			tourne = false

func _tourner_vue(m: Vector2) -> void:
	avant = avant.rotated(ici, -m.x * 0.0032).normalized()
	if _en_premiere():
		tangage = clampf(tangage - m.y * 0.17, -78.0, 78.0)
	else:
		inclinaison = clampf(inclinaison - m.y * 0.11, 22.0, 83.0)

func _changer_vue() -> void:
	premiere = not premiere
	tangage = -8.0
	zoom_voulu = ZOOM_MIN if premiere else 18.0
	if not premiere:
		zoom = ZOOM_MIN
	Reglages.v.premiere = premiere
	Reglages.garder()

## Dehors, à pied ou en trottinette, on peut voir par les yeux de Pousse. Au volant, la vue passe derrière le véhicule.
func _en_premiere() -> bool:
	return premiere and not demo_vue and eco.vehicule <= 0 and saut <= 0.0 and _jouable(true)

var demo_vue := false

## Un écran est ouvert par-dessus le jeu : la souris doit être libre.
func _ecran_ouvert() -> bool:
	return tablette.visible or registre.visible or village.visible or arche.visible or jardin.visible or qg.visible or garage.visible

func _jouable(avec_ecran := false) -> bool:
	return not ((reglages.visible and not avec_ecran) or recit.actif or accueil.visible or espace or coin_ecran or _dedans()) and (avec_ecran or not _ecran_ouvert())

## Prend ou rend la souris selon ce qui se passe à l'écran.
func _tenir_souris(dt: float) -> void:
	var veut := souris_prise and _jouable() and get_window().has_focus()
	var tenue := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if veut == tenue:
		_perdue = 0.0
		return
	if not veut:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		return
	if _perdue == 0.0:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_perdue += dt
	if _perdue > 0.5:                    # le navigateur l'a reprise (Échap) : il faudra cliquer à nouveau
		souris_prise = false
		_perdue = 0.0
		if OS.has_feature("web"):            # Échap a été avalé par le navigateur : c'était pour la pause
			reglages.ouvrir("Pause", true)

func _borner(z: float) -> float:
	return clampf(z, ESPACE_MIN, ESPACE_MAX) if espace else clampf(z, ZOOM_MIN, ZOOM_MAX)

func _tourner_planete(m: Vector2) -> void:
	var f := 0.0022 * zoom / 820.0
	orbite = (orbite * Basis(Vector3.BACK, m.x * f) * Basis(Vector3.RIGHT, -m.y * f)).orthonormalized()

## Le point du globe sous la souris, ou Vector3.ZERO si elle vise le ciel.
func _vise() -> Vector3:
	var mp := get_viewport().get_mouse_position()
	var o := camera.project_ray_origin(mp)
	var d := camera.project_ray_normal(mp)
	var r := Globe.point(ici).length()
	var b := o.dot(d)
	var delta := b * b - o.length_squared() + r * r
	if delta < 0.0 or -b - sqrt(delta) < 0.0:
		return Vector3.ZERO
	return (o + d * (-b - sqrt(delta))).normalized()

## Le centre de la zone arrosée : devant Pousse, là où retombe l'eau.
## Monter ralentit : moitié moins vite sur une pente de 45 degrés. En dirigeable, on passe au-dessus.
func _cote(d: Vector3, vers: Vector3) -> float:
	return 1.0 / (1.0 + maxf(0.0, Globe.montee(d, vers, 1.5) - 0.12) * 1.1) if _assise() < 3.0 and Globe.montagne(d) > 0.0 else 1.0

func _zone_arrosee() -> Vector3:
	return Globe.avancer(ici, regard, eco.devant())

func _touche(a: Key, b: Key) -> float:
	return 1.0 if not reglages.visible and (Input.is_physical_key_pressed(Reglages.physique(a)) or Input.is_key_pressed(b)) else 0.0

func _process(dt: float) -> void:
	dt = minf(dt, 0.1)
	recit.animer(dt)
	accueil.animer(dt)
	if semeur.visible:
		semeur.animer(dt, 0.6)
	var arrose := not recit.actif and not espace and not _dedans() and not reglages.visible and (clic or Input.is_physical_key_pressed(Reglages.physique(KEY_Q)))
	var vers := Vector3.ZERO
	var loin := INF
	if recit.actif:
		clic = false
	elif espace:
		if not (clic or tourne):         # la planète finit sa course en douceur
			elan *= exp(-3.0 * dt)
			_tourner_planete(elan * minf(1.0, dt * 60.0))
		var f := 500.0 * dt
		_tourner_planete(Vector2(_touche(KEY_A, KEY_LEFT) - _touche(KEY_D, KEY_RIGHT), _touche(KEY_W, KEY_UP) - _touche(KEY_S, KEY_DOWN)) * f)
	elif _dedans():
		var sens := Vector2(_touche(KEY_D, KEY_RIGHT) - _touche(KEY_A, KEY_LEFT), _touche(KEY_W, KEY_UP) - _touche(KEY_S, KEY_DOWN))
		if pont.ouverte:
			_utiliser_pont(pont.animer(dt, sens))
			lbl_pont.text = "Largage dans %d…" % pont.compte() if pont.compte() > 0 else ("%s  (E)" % pont.meubles[pont.proche][0] if pont.proche != "" else "")
		elif salle.ouverte:
			var id := salle.animer(dt, sens)
			if id != "":
				salle.utiliser(id)
		elif qg.visible:
			_ouvrir_meuble(interieur.animer(dt, sens))
		else:
			_ouvrir_fiche(hangar.animer(dt, sens))
	elif clic and tactile:
		var but := _vise()
		if but != Vector3.ZERO:
			loin = Globe.distance(ici, but)
			vers = but - ici * but.dot(ici)
	else:
		var droite := avant.cross(ici)
		vers += avant * (_touche(KEY_W, KEY_UP) - _touche(KEY_S, KEY_DOWN))
		var lateral := _touche(KEY_D, KEY_RIGHT) - _touche(KEY_A, KEY_LEFT)
		vers += droite * lateral
		if lateral != 0.0 and not _en_premiere():      # la vue tourne avec Pousse : aller à droite, c'est tourner à droite
			avant = avant.rotated(ici, -lateral * 1.7 * dt).normalized()
	# À la souris, Pousse s'arrête quand l'eau tombe sur l'endroit visé ; trop près, il se tourne seulement.
	if clic and tactile and not espace:
		loin -= eco.devant()
	var marche := vers.length_squared() > 1e-12 and loin > 0.15
	if vers.length_squared() > 1e-7:
		vers = vers.normalized()
	else:
		vers = Vector3.ZERO
	# Pousse regarde où il va ; quand il arrose, ou vu par ses yeux, il regarde où l'on regarde.
	var face := avant if not tactile and not recit.actif and not _dedans() and not espace and (arrose or _en_premiere()) else vers
	if face != Vector3.ZERO:
		regard = regard.slerp(face, minf(1.0, dt * (30.0 if _en_premiere() else 10.0))) if regard.dot(face) > -0.99 else (regard + regard.cross(ici) * 0.3).normalized()
	if marche:
		var neuf := Globe.avancer(ici, vers, minf(eco.vitesse() * _cote(ici, vers) * (0.6 if _dans_l_eau and eco.vehicule < 8 else 1.0) * dt, loin))
		if Globe.distance(neuf, Economie.BASE) < 2.9:      # la capsule est solide : on la contourne
			neuf = Globe.avancer(Economie.BASE, neuf - Economie.BASE * neuf.dot(Economie.BASE), 2.9)
		if rocher >= 0 and Globe.distance(neuf, eco.rochers[rocher]) < 3.4:
			neuf = Globe.avancer(eco.rochers[rocher], neuf - eco.rochers[rocher] * neuf.dot(eco.rochers[rocher]), 3.4)
		for o in [[Economie.place(), 1.7, true], [Economie.lieu_garage(), 4.4, eco.garage], [Arche.lieu(), 4.6, eco.arche.construite], [Economie.lieu_salle(), 4.3, eco.salle]]:
			if o[2] and neuf.dot(o[0]) > 0.9998 and Globe.distance(neuf, o[0]) < o[1]:
				neuf = Globe.avancer(o[0], neuf - o[0] * neuf.dot(o[0]), o[1])
		if eco.vehicule >= 0 and eco.vehicule < 8 and Globe.fond(ici) < 0.6 and Globe.fond(neuf) > 0.35 and Globe.fond(neuf) > Globe.fond(ici):
			var pas := Globe.distance(ici, neuf)      # des roues : on longe la rive
			neuf = ici
			for a: float in [0.5, -0.5, 1.0, -1.0, 1.5, -1.5]:
				var q := Globe.avancer(ici, vers.rotated(ici, a), pas * cos(a * 0.7))
				if Globe.fond(q) <= maxf(0.35, Globe.fond(ici)):
					neuf = q
					break
		var mur := anciens.obstacle(neuf)
		if not mur.is_empty():
			neuf = Globe.avancer(mur[0], neuf - mur[0] * neuf.dot(mur[0]), mur[1])
		# La vue et le regard glissent avec le sol pour ne jamais basculer, même aux pôles.
		var q := Quaternion(ici, neuf) if ici.dot(neuf) < 0.9999999999 else Quaternion.IDENTITY
		ici = neuf
		avant = q * avant
		regard = q * regard
		pas_de_pousse += dt * eco.vitesse() * 3.0
	_sauter(dt)
	avant = (avant - ici * avant.dot(ici)).normalized()
	regard = (regard - ici * regard.dot(ici)).normalized()
	eco.remplir(ici, dt)
	_travailler(dt)
	var zone := _zone_arrosee()
	var coule := arrose and eco.arroser(zone, dt)
	sons.sourdine = voix.parle()
	sons.arcade = salle.ouverte
	musique.sourdine = sons.sourdine
	musique.animer(_air_voulu(), eco.planete_vivante(), minf(get_process_delta_time(), 1.0))
	_suivre_carnet(dt)
	sons.ambiance(1.0 if coule else 0.0, clampf(eco.planete_vivante() * 3.0, 0.0, 1.0), dt)
	force_jet = move_toward(force_jet, 1.0 if coule or (demo and not recit.actif) else 0.0, dt * (5.0 if not recit.actif else 60.0))
	planete.reactif = coule
	if espace or recit.actif:
		planete.cercle(ici, 0.0, Color.WHITE, 0.0)
	elif tablette.visible and foret and survol >= 0:
		planete.cercle(_centre_foret(survol), eco.rayon_foret(survol), Color(0.6, 1.0, 0.5), 0.9)
	elif tablette.visible:
		planete.cercle(ici, eco.portee_arroseur(), Color(1.0, 0.8, 0.4), 0.9)
	else:
		var dur := eco.terrain_en(zone) == Economie.EPAISSE and not eco._sait("perce")      # la croûte se voit au cercle : ambre
		var braise := eco.terrain_en(zone) == Economie.PROFONDE      # ici, l'eau ne sert à rien
		planete.cercle(zone, eco.rayon_arrosoir(), Color(0.95, 0.30, 0.18) if braise else Color(1.0, 0.66, 0.32) if dur else Color(0.55, 0.85, 1.0), 0.85 if coule or demo else 0.35)
	# Temps réel écoulé : si l'onglet était caché, la planète a continué de vivre.
	var maintenant := Time.get_ticks_msec()
	var ecoule := (maintenant - derniere_image) / 1000.0 if not OS.has_feature("movie") else dt      # quand on filme, le temps est celui du film
	derniere_image = maintenant
	if not demo and not OS.has_feature("movie"):
		_surveiller_images(ecoule)
	if accueil.visible or pont.ouverte or (recit.actif and eco.total_seve < 1.0 and not demo):
		attente += ecoule if accueil.visible else 0.0     # la planète attend, et rattrapera ce temps
	elif ecoule > 2.0 and not demo and not eco.suit:
		eco.rattraper(ecoule)
	else:
		eco.avancer(dt if demo else minf(ecoule, 5.0))
	if colonies_vues < eco.colonies.size():
		_atterrir(colonies_vues)
		colonies_vues += 1
	_tenir_souris(dt)
	_suivre_la_glace()
	_placer_pousse(marche, dt)
	_placer_camera(dt)
	_animer_equipiers(dt)
	var vers_qg := Economie.BASE - ici * Economie.BASE.dot(ici)
	aiguille.rotation = atan2(vers_qg.dot(avant.cross(ici)), vers_qg.dot(avant))
	if but_piste != Vector3.ZERO:
		var vers_piste := but_piste - ici * but_piste.dot(ici)
		aiguille_piste.rotation = atan2(vers_piste.dot(avant.cross(ici)), vers_piste.dot(avant))
	rayons.visible = not espace and zoom < 160.0
	faune.animer(ici, zoom < 160.0, dt)
	anciens.animer(ici, zoom, dt)
	planete.actualiser(ici, zoom < 160.0, dt)
	for c in constructions.get_children():
		var tete := c.get_node_or_null("Tete")
		if tete:
			tete.rotation.y += dt * 2.5
	temps_ui += dt
	if temps_ui > 0.15:
		temps_ui = 0.0
		_rafraichir_ui()
	temps_sauve += ecoule
	if temps_sauve > 25.0:
		temps_sauve = 0.0
		_sauver()

## Espace : un petit saut, à pied ou en trottinette. Dans l'eau aussi, un peu moins haut.
func _sauter(dt: float) -> void:
	var etait := _dans_l_eau
	_dans_l_eau = Globe.fond(ici) > Equipier.tirant(eco.vehicule) and _assise() < 3.0
	if _dans_l_eau and not etait and en_l_air < 0.3 and not demo:
		_eclabousser(0.6)
	if en_l_air <= 0.0 and elan_saut <= 0.0 and eco.vehicule <= 0 and saut <= 0.0 and _jouable() and Input.is_physical_key_pressed(Reglages.physique(KEY_SPACE)):
		elan_saut = 5.4 if not _dans_l_eau else 4.2
		sons.jouer("saut", -13.0)
		if _dans_l_eau:
			_eclabousser(0.7)
	ecrase = move_toward(ecrase, 0.0, dt * 5.0)
	cran = lerpf(cran, 0.0, minf(1.0, dt * 2.5))
	if en_l_air <= 0.0 and elan_saut <= 0.0:
		return
	elan_saut -= 12.5 * dt
	en_l_air += elan_saut * dt
	if en_l_air <= 0.0:
		en_l_air = 0.0
		ecrase = clampf(-elan_saut / 6.0, 0.0, 1.0)
		elan_saut = 0.0
		if _dans_l_eau:
			_eclabousser(1.0)
		else:
			sons.jouer("pose", -16.0)

func _eclabousser(force: float) -> void:
	sons.jouer("plouf", -16.0 + force * 5.0)
	var p := CPUParticles3D.new()
	p.mesh = Formes.boule(0.045, 0.09, 5, 3)
	p.material_override = _matiere(Color(0.75, 0.90, 0.95), 0.2)
	p.amount = 26
	p.lifetime = 0.7
	p.one_shot = true
	p.explosiveness = 1.0
	p.direction = Vector3.UP
	p.local_coords = true
	p.spread = 48.0
	p.gravity = Vector3(0, -11, 0)
	p.initial_velocity_min = 1.6 * force
	p.initial_velocity_max = 4.6 * force
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	p.emission_sphere_radius = 0.4
	add_child(p)
	p.transform = Transform3D(Planete.repere(ici), Globe.pose(ici))
	p.emitting = true
	p.finished.connect(p.queue_free)

## De la glace a fondu sur un lac : ce qui s'y trouvait part sur la rive, ou flotte.
func _suivre_la_glace() -> void:
	if not eco.lac_bouge:
		return
	eco.lac_bouge = false
	for q in eco.deplaces:
		for c in constructions.get_children():
			if c.position.normalized().distance_to(q[0]) < 0.0004:
				c.transform = Transform3D(Planete.repere(q[1], 0.6), Globe.point(q[1]))
	eco.deplaces.clear()
	for n in constructions.get_children():
		var d: Vector3 = n.position.normalized()
		if Globe.dans_un_lac(d):
			n.position = Globe.pose(d, 0.25)
	while not eco.lacs_neufs.is_empty():
		var l: Dictionary = Globe.bassins.lacs[eco.lacs_neufs.pop_front()]
		if Globe.distance(ici, l.centre) < l.etendue + 60.0 and not demo:
			sons.jouer("glace", -4.0)

var _sol_avant := 0.0
var _ici_avant := Vector3.ZERO

func _assise() -> float:
	return 0.0 if eco.vehicule < 0 else float(Economie.VEHICULES[eco.vehicule].assise)

func _placer_pousse(marche: bool, dt: float) -> void:
	var r := eco.rayon_arrosoir()
	mat_jet.set_shader_parameter("rayon", r)
	mat_jet.set_shader_parameter("devant", eco.devant())
	mat_jet.set_shader_parameter("force", force_jet * clampf(0.3 + r * 0.1, 0.0, 1.0))
	jet.visible = force_jet > 0.01
	var b := Basis(regard.cross(ici), ici, -regard)
	var nage := sin(Time.get_ticks_msec() * 0.0021) * 0.05 if _dans_l_eau else 0.0
	var sol := Globe.pose(ici, Equipier.tirant(eco.vehicule)) + ici * (nage + en_l_air)
	if absf(_sol_avant - sol.length() + en_l_air) > 0.6 and _ici_avant.dot(ici) > 0.9999995:      # le sol s'est dérobé : Pousse tombe, la vue suit
		var chute := _sol_avant - sol.length() + en_l_air
		if chute > 0.0 and eco.vehicule <= 0:
			en_l_air += chute
			sol += ici * chute
			chute *= 0.65                    # la vue suit déjà un peu les sauts
		cran += chute
	_sol_avant = sol.length() - en_l_air
	_ici_avant = ici
	# Les roues suivent la pente ; à pied, Pousse reste droit et c'est l'eau qui suit le sol.
	var droit := eco.vehicule < 0 or _assise() > 3.0
	aplomb = aplomb.lerp(ici if droit else Globe.normale(ici), minf(1.0, dt * 9.0)).normalized() if aplomb.dot(ici) > 0.5 else ici
	var incline := ici.angle_to(aplomb) > 0.002
	var bm := Basis(Quaternion(ici, aplomb)) * b if incline else b
	var loin := eco.devant()
	var flanc := b.x
	mat_jet.set_shader_parameter("penche", Vector2(Globe.montee(ici, flanc, 2.0), Globe.montee(ici, regard, loin)))
	mat_jet.set_shader_parameter("bec", b.inverse() * (bm * bec_jet) if incline else bec_jet)
	en_marche = marche
	saut = maxf(0.0, saut - dt / 0.42)
	jet.transform = Transform3D(b, sol + ici * _assise())
	var soir := Nature.nuit
	if eco.vehicule >= 0:
		baisse = move_toward(baisse, 0.0, dt * 2.5)
		monture.transform = Transform3D(bm, sol - ici * baisse)
		monture.animer(dt, eco.vitesse() if marche else 0.0, regard, soir, eco.vie[Globe.case_de(ici)] < 0.4)
	elif eco.gare >= 0:
		_garer(dt)
		var l := eco.lieu_gare
		baisse = move_toward(baisse, 5.0 if eco.gare == 9 and roule_seul < 1.0 else 0.0, dt * 1.6)
		var bg := Basis(eco.cap_gare.cross(l), l, -eco.cap_gare)
		if eco.gare < 9:
			bg = Basis(Quaternion(l, Globe.normale(l))) * bg
		monture.transform = Transform3D(bg, Globe.pose(l, Equipier.tirant(eco.gare)) - l * baisse)
		monture.animer(dt, roule_seul, eco.cap_gare, soir, eco.vie[Globe.case_de(l)] < 0.4)
	var pied := sol + bm.y * (_assise() - (baisse if eco.vehicule >= 0 else 0.0)) + (bm * monture.caisse.position if eco.vehicule >= 0 else Vector3.ZERO)
	if saut > 0.0:
		pied = pied.lerp(depuis_saut, smoothstep(0.0, 1.0, saut)) + ici * sin(saut * PI) * 0.7
	if pied_force != Vector3.ZERO:
		pied = pied_force
	var pli := 0.16 * sin(ecrase * PI)
	pousse.transform = Transform3D(bm.scaled_local(Vector3(1.0 + pli * 0.4, 1.0 - pli, 1.0 + pli * 0.4) * Pousse.TAILLE), pied)
	pousse.animer(dt, allure_forcee if allure_forcee > 0.0 else (eco.vitesse() if marche and eco.vehicule < 0 else 0.0), force_jet if eco.vehicule <= 0 else 0.0, eco.reserve / maxf(1.0, eco.capacite()))

## 0 = plein jour, 1 = le soir. Vu de haut ou de l'espace, il fait toujours jour.
func _soir(dt: float) -> float:
	if soir_force >= 0.0:
		return soir_force
	heure = fmod(heure + dt, JOURNEE)
	if not soirees:
		return 0.0
	return smoothstep(660.0, 710.0, heure) * (1.0 - smoothstep(790.0, 838.0, heure)) * (1.0 - smoothstep(70.0, 110.0, zoom))

func _placer_camera(dt: float) -> void:
	soleil.visible = not _dedans()
	interieur.visible = qg.visible
	hangar.visible = garage.visible
	pont.visible = pont.ouverte
	salle.visible = salle.ouverte
	if not salle.ouverte:
		salle.ui.visible = false
	if _dedans():
		_dedans().placer_camera(camera, dt)
		rendu.reposer()
		return
	camera.environment = null
	camera.cull_mask = 0xFFFFF & ~Interieur.COUCHE
	var soir := _soir(0.0 if demo else dt)
	var crepuscule := 4.0 * soir * (1.0 - soir)
	Formes.matiere_maison().set_shader_parameter("nuit", soir)
	Nature.soir(soir)
	eco.meteo.pres_de = ici
	averse.animer(eco.meteo)
	var gris := eco.meteo.sous(ici)          # sous l'averse, la lumière baisse et se refroidit
	zoom = lerpf(zoom, zoom_voulu, minf(1.0, dt * 6.0))
	if recit.actif and recit.zoom > 0.0:
		zoom = recit.zoom
		zoom_voulu = zoom
	var recul := smoothstep(60.0, 600.0, zoom)          # 0 = près du sol, 1 = depuis l'espace
	var penche := lerpf(deg_to_rad(inclinaison), 0.0, recul)
	var p := Globe.pose(ici, Equipier.tirant(eco.vehicule)) + ici * (cran + en_l_air * 0.35 if not espace and not recit.actif else 0.0)
	hauteur_vue = lerpf(hauteur_vue, _assise() if _assise() > 3.0 else 0.0, minf(1.0, dt * 3.0))
	if not espace:
		p += ici * hauteur_vue           # en dirigeable, la vue monte avec Pousse
	# Au sol : au-dessus de Pousse. Dans l'espace : en face du point choisi, la planète au centre.
	var haut := avant
	if espace or zoom > 100.0:
		var part := smoothstep(60.0, 380.0, zoom)
		var cote := ici.slerp(orbite.y, part) if ici.dot(orbite.y) > -0.99 else orbite.y
		haut = avant.lerp(-orbite.z, part)
		haut = (haut - cote * haut.dot(cote)).normalized() if haut.cross(cote).length() > 0.01 else Globe.tangente(cote)
		camera.look_at_from_position(p.lerp(Vector3.ZERO, part) + (cote * cos(penche) - haut * sin(penche)) * (zoom + Globe.RAYON * part), p.lerp(Vector3.ZERO, part), haut)
	else:
		var oeil := p + (ici * cos(penche) - avant * sin(penche)) * zoom
		# Jamais sous une colline, ni derrière une crête : la vue se relève assez pour garder Pousse sous les yeux.
		var leve := 0.0
		for s: float in [0.3, 0.55, 0.8, 1.0]:
			var q := (p + ici * 1.2).lerp(oeil, s)
			leve = maxf(leve, (Globe.pose(q.normalized()).length() + 0.4 + 1.2 * s - q.length()) / s)
		garde = leve if demo or leve > garde + 6.0 else lerpf(garde, leve, minf(1.0, dt * (9.0 if leve > garde else 2.5)))
		oeil += ici * garde
		oeil = oeil.normalized() * maxf(oeil.length(), Globe.pose(oeil.normalized()).length() + 1.0)
		camera.look_at_from_position(oeil, p + ici * lerpf(1.0, 2.6, smoothstep(60.0, 79.0, inclinaison)), avant * cos(penche) + ici * sin(penche))      # le haut suit la vue : jamais la tête en bas au ras du sol
	var yeux := _en_premiere()
	camera.fov = Reglages.v.champ_yeux if yeux else (48.0 if recit.actif or espace else float(Reglages.v.champ))
	if yeux:
		var oeil_ := Globe.pose(ici, Equipier.tirant(eco.vehicule)) + ici * (en_l_air + 1.62 + _assise() + (absf(sin(pas_de_pousse * 0.5)) * 0.035 if en_marche else 0.0))
		camera.look_at_from_position(oeil_, oeil_ + avant * cos(deg_to_rad(tangage)) + ici * sin(deg_to_rad(tangage)), ici)
	if yeux != _pousse_cachee:
		_pousse_cachee = yeux
		pousse.visible = not yeux
		_lance_vue.visible = yeux
		_lance_vue.scale = Vector3.ONE * 0.72
		mat_jet.set_shader_parameter("yeux", 1.0 if yeux else 0.0)
	if yeux:
		var pas_ := sin(pas_de_pousse * 0.5) * 0.012 if en_marche else 0.0
		_lance_vue.position = Vector3(0.40 + pas_, -0.36 + absf(pas_) - 0.03 * (1.0 - force_jet), -0.62 + sin(Time.get_ticks_msec() * 0.05) * 0.004 * force_jet)
		_lance_vue.quaternion = Quaternion.from_euler(Vector3(-0.10 + 0.10 * force_jet, 0.12, 0))
		_lance_vue.scale = Vector3.ONE * 0.72
	recit.cadrer(camera)
	Nature.effacer(not recit.actif and not yeux)
	# Le soleil accompagne la vue : l'endroit où l'on joue est toujours éclairé.
	var droite := avant.cross(ici)
	var lumiere := (ici * 1.0 + droite * 0.7 - avant * 0.4).normalized()   # par-dessus l'épaule : on voit le côté éclairé
	if espace or (recit.actif and zoom > 200.0):
		lumiere = (camera.basis.z + camera.basis.x * 0.75 + camera.basis.y * 0.35).normalized()
		haut = camera.basis.y
	if lumiere_forcee != Vector3.ZERO:
		lumiere = lumiere_forcee
	soleil.look_at_from_position(Vector3.ZERO, -lumiere, haut)
	soleil.directional_shadow_max_distance = 70.0 if yeux else clampf(zoom * 2.2, 40.0, 110.0)
	if recit.actif:
		soleil.directional_shadow_max_distance = 190.0
	soleil.shadow_enabled = zoom < 220.0 and qualite > 0 and Reglages.v.ombres
	# Sans ombres, le moteur additionne la lumière autrement et l'image serait plus sombre : on compense.
	soleil.light_energy = 0.95 * (1.0 if soleil.shadow_enabled else (1.5 if zoom > 220.0 else soleil_sans_ombre)) * lerpf(1.0, 0.30, soir) * lerpf(1.0, 0.55, gris)
	soleil.light_color = Color(1.0, 0.90, 0.72).lerp(Color(1.0, 0.62, 0.40), crepuscule * 0.6).lerp(Color(0.62, 0.74, 1.0), soir * soir)
	env.ambient_light_color = Color(0.62, 0.68, 0.82).lerp(Color(0.46, 0.54, 0.82), soir)
	env.ambient_light_energy = lerpf(0.52, 0.42, soir)
	var v := vie_montree if vie_montree >= 0.0 else clampf(eco.planete_vivante() * 3.0, 0.0, 1.0)
	var ciel := Color(0.62, 0.55, 0.50).lerp(Color(0.70, 0.86, 0.95), v).lerp(Color(0.13, 0.17, 0.29), soir).lerp(Color(0.95, 0.55, 0.35), crepuscule * 0.55).lerp(Color(0.52, 0.56, 0.62), gris * 0.7)
	voute.visible = zoom < 95.0
	poussiere.visible = zoom < 60.0 and qualite > 0
	if voute.visible:
		boussole = (boussole - ici * boussole.dot(ici)).normalized()   # les nuages ne tournent pas avec la vue
		var fixe := Basis(boussole, ici, boussole.cross(ici))
		voute.transform = Transform3D(fixe, camera.position)
		mat_ciel.set_shader_parameter("soleil", fixe.inverse() * lumiere)
		mat_ciel.set_shader_parameter("horizon", ciel)
		mat_ciel.set_shader_parameter("zenith", Color(0.36, 0.33, 0.34).lerp(Color(0.13, 0.42, 0.86), v).lerp(Color(0.03, 0.05, 0.14), soir))
		mat_ciel.set_shader_parameter("nuage", Color(0.50, 0.45, 0.43).lerp(Color(1.0, 0.99, 0.97), v).lerp(Color(0.20, 0.25, 0.42), soir).lerp(Color(1.0, 0.62, 0.45), crepuscule * 0.5))
		mat_ciel.set_shader_parameter("nuit", soir)
		mat_ciel.set_shader_parameter("vivant", v)
		mat_ciel.set_shader_parameter("efface", smoothstep(60.0, 92.0, zoom))
		mat_poussiere.set_shader_parameter("centre", p + ici * 4.0)
		mat_poussiere.set_shader_parameter("haut", ici)
		mat_poussiere.set_shader_parameter("vivant", v)
	env.background_color = ciel.lerp(Color(0.015, 0.02, 0.045), smoothstep(90.0, 420.0, zoom))
	env.fog_light_color = ciel
	env.fog_density = lerpf(0.0045, 0.0018, v) * (1.0 - smoothstep(50.0, 260.0, zoom))
	etoiles.visible = zoom > 200.0
	halo.visible = zoom > 200.0
	etoiles.visible = false
	cosmos.visible = zoom > 150.0
	cosmos.position = camera.position
	mat_cosmos.set_shader_parameter("force", smoothstep(150.0, 380.0, zoom))
	camera.far = 5000.0 if zoom > 60.0 else 420.0
	air.set_shader_parameter("couleur", Color(0.42, 0.4, 0.42).lerp(Color(0.3, 0.6, 1.0), v))
	air.set_shader_parameter("force", smoothstep(200.0, 500.0, zoom) * 0.8)
	rendu.animer(dt, v, soir, crepuscule, lumiere, Basis(boussole, ici, boussole.cross(ici)))
