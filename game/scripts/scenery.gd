extends Node3D
## Kulisse: Berge am Horizont und Felsen im Wald. Reine Dekoration plus einfache Kollision.

const MOUNTAIN_COUNT := 16
const MOUNTAIN_DISTANCE := 165.0
const ROCK_COUNT := 45


## Eigener Zufall aus dem Startwert der Welt, damit Felsen und Berge nach dem Laden
## an derselben Stelle stehen wie vorher.
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_rng.seed = GameState.world_seed + 1
	_add_mountains()
	_add_rocks()


func _add_mountains() -> void:
	for i in MOUNTAIN_COUNT:
		var angle := TAU * i / MOUNTAIN_COUNT + _rng.randf_range(-0.1, 0.1)
		var distance := MOUNTAIN_DISTANCE + _rng.randf_range(-15.0, 30.0)
		var mountain := MeshInstance3D.new()
		mountain.mesh = LowPoly.mountain()
		mountain.position = Vector3(cos(angle) * distance, -2.0, sin(angle) * distance)
		mountain.scale = Vector3(_rng.randf_range(45.0, 75.0), _rng.randf_range(45.0, 95.0), _rng.randf_range(45.0, 75.0))
		mountain.rotation.y = _rng.randf() * TAU
		add_child(mountain)


func _add_rocks() -> void:
	var half := Balance.WORLD_SIZE / 2.0
	var placed := 0
	while placed < ROCK_COUNT:
		var spot := Vector3(_rng.randf_range(-half, half), 0.0, _rng.randf_range(-half, half))
		if spot.length() < Balance.CLEARING_RADIUS + 2.0:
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
