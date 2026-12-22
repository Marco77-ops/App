extends Node3D
## Kulisse: Berge am Horizont und Felsen im Wald. Reine Dekoration plus einfache Kollision.

const MOUNTAIN_COUNT := 16
const MOUNTAIN_DISTANCE := 165.0
## Die Welt ist größer als früher. Damit die Berge gleich aussehen, stehen sie weiter weg und sind größer.
const MOUNTAIN_SCALE := 2.0
## Felsen im inneren Wald und außen herum. Innen stehen sie, wo sie in alten Spielständen schon standen.
const CORE_ROCK_COUNT := 45
const OUTER_ROCK_COUNT := 110


## Eigener Zufall aus dem Startwert der Welt, damit Felsen und Berge nach dem Laden
## an derselben Stelle stehen wie vorher.
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = GameState.world_seed + 1
	_add_mountains()
	_add_rocks(CORE_ROCK_COUNT, Balance.CORE_SIZE, 0.0)
	_add_rocks(OUTER_ROCK_COUNT, Balance.WORLD_SIZE, Balance.CORE_SIZE)


func _add_mountains() -> void:
	var mood := Atmosphere.preset()
	var haze := LowPoly.hazy_material(mood["fog_color"], mood["fog_density"], MOUNTAIN_DISTANCE)
	var corner := Balance.WORLD_SIZE / 2.0 * sqrt(2.0)
	for i in MOUNTAIN_COUNT:
		var angle := TAU * i / MOUNTAIN_COUNT + _rng.randf_range(-0.1, 0.1)
		var distance := MOUNTAIN_DISTANCE + _rng.randf_range(-15.0, 30.0)
		var mountain := MeshInstance3D.new()
		mountain.mesh = LowPoly.mountain()
		mountain.material_override = haze
		mountain.scale = MOUNTAIN_SCALE \
				* Vector3(_rng.randf_range(45.0, 75.0), _rng.randf_range(45.0, 95.0), _rng.randf_range(45.0, 75.0))
		# Kein Berg darf in den Wald hineinragen, auch nicht an den Ecken der Welt.
		distance = maxf(distance * MOUNTAIN_SCALE, corner + maxf(mountain.scale.x, mountain.scale.z))
		mountain.position = Vector3(cos(angle) * distance, -2.0, sin(angle) * distance)
		mountain.rotation.y = _rng.randf() * TAU
		add_child(mountain)


## Verteilt Felsen in einem Quadrat der Kantenlänge "size_of_area". Das Quadrat "hole" in der Mitte bleibt frei.
func _add_rocks(count: int, size_of_area: float, hole: float) -> void:
	var half := size_of_area / 2.0
	var placed := 0
	while placed < count:
		var spot := Vector3(_rng.randf_range(-half, half), 0.0, _rng.randf_range(-half, half))
		if spot.length() < Balance.CLEARING_RADIUS + 2.0 or maxf(absf(spot.x), absf(spot.z)) < hole / 2.0:
			continue
		placed += 1
		var size := _rng.randf_range(0.4, 1.3)
		var body := StaticBody3D.new()
		body.position = spot
		body.rotation.y = _rng.randf() * TAU
		# Der Holz-LKW fährt um Felsen herum und muss dafür ihre Größe kennen.
		body.add_to_group("rock")
		body.set_meta(&"radius", size)
		var mesh := MeshInstance3D.new()
		mesh.mesh = LowPoly.rock()
		mesh.scale = Vector3(size, size * _rng.randf_range(0.7, 1.2), size)
		body.add_child(mesh)
		var shape := SphereShape3D.new()
		shape.radius = size * 0.75
		var collision := CollisionShape3D.new()
		collision.shape = shape
		collision.position.y = size * 0.2
		body.add_child(collision)
		add_child(body)
