extends RigidBody3D
## Ein Stamm am Boden.

## Baumart aus Balance.TREE_KINDS. Wer den Stamm hinlegt, setzt sie, bevor er in die Welt kommt.
var kind := Wood.PLAIN
## Gerade abgelegte Stämme werden erst wieder aufgehoben, wenn der Spieler sich entfernt hat.
var pickup_locked := false


func _ready() -> void:
	($Mesh as MeshInstance3D).material_override = LowPoly.bark_material(kind)
