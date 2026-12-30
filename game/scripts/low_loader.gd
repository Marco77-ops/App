class_name LowLoader
extends Node3D
## Der blaue Tieflader, der ein verkauftes Haus abholt. Nur Bild: Er kommt aus einer Schneewolke, fährt rückwärts auf den
## Hof und mit dem Haus wieder weg. Wo er zu welcher Zeit ist, rechnen shift und lift aus. Vorn ist +Z.

const BLUE := Color("2d5f94")
const DARK := Color(0.15, 0.16, 0.18)
const STEEL := Color(0.55, 0.58, 0.62)
const GLASS := Color(0.35, 0.5, 0.62)
const DECK := 0.9
## So weit vor dem Hof taucht er auf und verschwindet er wieder.
const WAY := 7.0
## Wann er losfährt, wann er unter dem Haus steht und wann es auf ihm liegt, als Anteil der Wartezeit.
const COMES := 0.4
const UNDER := 0.65
const LOADED := 0.77
## So hoch hebt der Kran das Haus, damit er darunter passt.
const LIFTED := 1.1


func _ready() -> void:
	var blocks := Blocks.new()
	blocks.box(Vector3(2.4, 0.3, 6.4), Vector3(0.0, DECK - 0.15, 0.6), DARK)
	blocks.box(Vector3(1.4, 0.35, 2.6), Vector3(0.0, 0.8, 4.4), DARK)
	blocks.box(Vector3(2.2, 1.0, 1.8), Vector3(0.0, 1.5, 4.9), BLUE)
	blocks.box(Vector3(2.0, 0.85, 1.5), Vector3(0.0, 2.4, 4.9), GLASS)
	blocks.box(Vector3(2.25, 0.16, 1.8), Vector3(0.0, 2.9, 4.9), BLUE)
	for x: float in [-1.0, 1.0]:
		for z: float in [4.15, 5.65]:
			blocks.box(Vector3(0.12, 0.9, 0.12), Vector3(x, 2.4, z), BLUE)
		blocks.box(Vector3(0.35, 0.2, 0.06), Vector3(x * 0.7, 1.25, 5.82), Color(0.98, 0.84, 0.48))
	blocks.add_to(self)
	for z: float in [-1.9, -0.7, 3.6, 5.1]:
		for side: float in [-1.0, 1.0]:
			_wheel(Vector3(side * 1.05, 0.5, z), 0.5, 0.36, DARK)
			_wheel(Vector3(side * 1.12, 0.5, z), 0.24, 0.3, STEEL)


## Ob er zu dieser Zeit zu sehen ist. "time" läuft von 0 (Haus fertig) bis 1 (verkauft).
static func is_there(time: float) -> bool:
	return time > COMES


## Wie weit er vor dem Hof steht, in Metern.
static func shift(time: float) -> float:
	if time < UNDER:
		return WAY * (1.0 - smoothstep(COMES, UNDER, time))
	return WAY * pow(clampf(inverse_lerp(LOADED, 1.0, time), 0.0, 1.0), 2.0)


## Wie hoch das Haus gerade hängt oder steht.
static func lift(time: float) -> float:
	var up := smoothstep(COMES - 0.15, COMES + 0.1, time)
	return lerpf(up * LIFTED, DECK, smoothstep(UNDER, LOADED, time))


func _wheel(at: Vector3, radius: float, width: float, color: Color) -> void:
	var mesh := CylinderMesh.new()
	mesh.top_radius = radius
	mesh.bottom_radius = radius
	mesh.height = width
	mesh.radial_segments = 12
	mesh.rings = 1
	mesh.material = Building._material(color)
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.position = at
	node.rotation.z = PI / 2.0
	add_child(node)
