## Les cadeaux entre amis (lot 2, « les jardins des amis ») : la logique seule, sans affichage.
## Un ami laisse un cadeau par jour (routes offrir / ouvrir_cadeaux, serveur/pb_hooks/bloomfall_serveur.js), avec un petit mot.
## On les ouvre en passant à l'écran « Planète vivante » du QG : ils aident, sans jamais faire le travail à notre place.
class_name Cadeaux
extends RefCounted

const SORTES := {
	"graines": {"nom": "Graines rares", "effet": "un sachet de sève (4 minutes de récolte)"},
	"arrosoir": {"nom": "Coup d'arrosoir", "effet": "réservoir plein et jet plus fort 5 minutes"},
}
const MAX_MOT := 80
const MAX_PAR_OUVERTURE := 30
const MINUTES_GRAINES := 4.0
const SEVE_MIN := 60.0
const ELAN_JET := 0.3                    # +30 % de jet…
const DUREE_JET := 300.0                 # …pendant 5 minutes

## La liste rendue par le serveur, nettoyée : on ne fait confiance à rien (sortes connues, textes coupés).
static func valides(d: Variant) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	if not d is Array:
		return out
	for c in d.slice(0, MAX_PAR_OUVERTURE):
		if not c is Dictionary or not SORTES.has(c.get("sorte")):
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
		var l := "%s : %s (%s)" % [c.de if c.de != "" else "Un ami", SORTES[c.sorte].nom, gain]
		if c.mot != "":
			l += " « %s »" % c.mot
		lignes.append(l)
	return lignes
