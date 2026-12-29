## La forme des lacs, dessinée une fois pour toutes à partir des plaques de glace (outils/lacs.py). Tout est rangé par face, avec une rangée
## de plus autour (258 x 258), pour lire entre les cases sans couture.
class_name Bassins
extends Resource

@export var gain := PackedByteArray()        # ce que le sol gagne ou perd (m, nombres à virgule)
@export var rive := PackedByteArray()        # distance à la rive (m) : positive dans le lac
@export var numero := PackedByteArray()      # 0 : aucun lac dans les environs, sinon son numéro + 1
@export var blocs: Array = []                # par lac : les blocs (4 x 4 cases) qui le couvrent, puis ceux de sa rive
@export var pleins := PackedInt32Array()     # par lac : combien de ces blocs touchent l'eau ; ceux-là sont toujours en glace au départ
@export var lacs: Array = []                 # centre, etendue, niveau, aire, fosses [direction, distance à la rive]
