## Les cadeaux entre amis (lot 2, « les jardins des amis ») : la logique seule, sans affichage.
## Un ami laisse un cadeau par jour (routes offrir / ouvrir_cadeaux, serveur/pb_hooks/bloomfall_serveur.js), avec un petit mot.
## On les ouvre en passant à l'écran « Planète vivante » du QG : ils aident, sans jamais faire le travail à notre place.
class_name Cadeaux
extends RefCounted

const SORTES := {
	"graines": {"nom": "Graines rares", "effet": "un sachet de sève (4 minutes de récolte)"},
	"arrosoir": {"nom": "Coup d'arrosoir", "effet": "réservoir plein et jet plus fort 5 minutes"},
}
const BOUTURE := "bouture_"             # + numéro de l'espèce (Economie.PLANTES) : « bouture_3 » = un pommier
const MAX_MOT := 80
const MAX_PAR_OUVERTURE := 30
const MINUTES_GRAINES := 4.0
const SEVE_MIN := 60.0
const ELAN_JET := 0.3                    # +30 % de jet…
const DUREE_JET := 300.0                 # …pendant 5 minutes
const LOIN_BOUTURE := 90.0               # on cherche une place d'herbe haute jusqu'à 90 m de la capsule

## Échanger des espèces (lot 2) : on offre une bouture d'une plante qu'on a soi-même plantée. Elle pousse chez l'ami,
## gratuite et sans faire monter ses prix (comme les graines des rochers). Plus tard, l'herbier (lot 3) y ajoutera ses espèces.
static func sorte_bouture(e: int) -> String:
	return BOUTURE + str(e)

## L'espèce d'une sorte « bouture_e », ou -1.
static func espece(sorte: String) -> int:
	if not sorte.begins_with(BOUTURE):
		return -1
	var n := sorte.trim_prefix(BOUTURE)
	if not n.is_valid_int() or str(n.to_int()) != n:
		return -1
	var e := n.to_int()
	return e if e >= 0 and e < Economie.PLANTES.size() else -1

static func connue(sorte: String) -> bool:
	return SORTES.has(sorte) or espece(sorte) >= 0

static func nom(sorte: String) -> String:
	var e := espece(sorte)
	return "Bouture de %s" % Economie.PLANTES[e].nom.to_lower() if e >= 0 else SORTES[sorte].nom

## Les espèces qu'on peut offrir : celles qu'on a plantées au moins une fois (achetées, pas reçues).
static func boutures_possibles(eco: Economie) -> Array[int]:
	var out: Array[int] = []
	for e in Economie.PLANTES.size():
		if eco.nombre_plantes(e) > 0:
			out.append(e)
	return out

## Une place pour la bouture : de l'herbe haute près de la capsule, là où l'on pourrait planter (Vector3.ZERO : aucune).
static func place_bouture(eco: Economie, e: int) -> Vector3:
	var t := Globe.tangente(Economie.BASE)
	for k in 240:
		var d := Globe.avancer(Economie.BASE, t.rotated(Economie.BASE, k * 2.39996), 8.0 + (LOIN_BOUTURE - 8.0) * sqrt(k / 239.0))
		if eco.refus_plante(e, d) == "":
			return d
	return Vector3.ZERO

## La liste rendue par le serveur, nettoyée : on ne fait confiance à rien (sortes connues, textes coupés).
static func valides(d: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not d is Array:
		return out
	for c in d.slice(0, MAX_PAR_OUVERTURE):
		if not c is Dictionary or not c.get("sorte") is String or not connue(c.sorte):
			continue
		out.append({"de": _texte(c.get("de"), 20), "sorte": str(c.sorte), "mot": _texte(c.get("mot"), MAX_MOT)})
	return out

static func _texte(t: Variant, n: int) -> String:
	if not t is String:
		return ""
	var s: String = t
	for i in s.length():                 # pas de retours à la ligne ni de caractères invisibles
		if s.unicode_at(i) < 32:
			s[i] = " "
	return s.strip_edges().left(n)

## Ce que vaut un sachet de graines rares pour cette planète-ci (grandit avec elle).
static func seve_graines(eco: Economie) -> float:
	return SEVE_MIN + eco.production() * 60.0 * MINUTES_GRAINES

## Ouvre les cadeaux sur la planète : rend les lignes à afficher (« Lune : Graines rares (+340 sève) « Joyeux Noël » »).
static func ouvrir(eco: Economie, liste: Array[Dictionary]) -> Array[String]:
	var lignes: Array[String] = []
	for c in liste:
		var gain := ""
		match c.sorte:
			"graines":
				var x := seve_graines(eco)
				eco.gagner(x)
				gain = "+%d sève" % roundi(x)
			"arrosoir":
				eco.reserve = eco.capacite()
				var avant: Array = eco.elans.get("jet", [0.0, 0.0])
				eco.elans["jet"] = [maxf(avant[0], ELAN_JET), maxf(avant[1], DUREE_JET)]
				gain = "réservoir plein, jet +30 %"
			_:
				var e := espece(c.sorte)
				var d := place_bouture(eco, e)
				if d != Vector3.ZERO:
					eco.plantes.append({"e": e, "d": d, "age": 0.0, "cadeau": true})
					eco.plantes_changees = true
					gain = "plantée près de la capsule"
				else:                    # pas encore d'herbe haute près du camp : elle se change en graines
					var x := seve_graines(eco)
					eco.gagner(x)
					gain = "pas encore d'herbe haute près du camp : +%d sève" % roundi(x)
		var l := "%s : %s (%s)" % [c.de if c.de != "" else "Un ami", nom(c.sorte), gain]
		if c.mot != "":
			l += " « %s »" % c.mot
		lignes.append(l)
	return lignes
