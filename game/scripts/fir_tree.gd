extends RigidBody3D
## Ein Baum, die Art steht in "kind". Steht eingefroren im Wald, nimmt Schaden und wackelt. Ist sie durch,
## kippt sie mit echter Physik vom Angreifer weg und zerlegt sich nach dem Aufschlag in Stämme.

const LOG_SCENE := preload("res://scenes/log.tscn")
## Fallende Bäume liegen auf einer eigenen Ebene: Sie stoßen an Boden, Häuser und
## stehende Bäume, aber nicht an den Spieler, und man kann sie nicht mehr anvisieren.
const FALLING_LAYER := 4
const WORLD_MASK := 1
## Spätestens dann wird zerlegt, auch wenn der Baum an einem anderen hängen bleibt.
const MAX_FALL_TIME := 4.0
const PUSH_TIME := 0.5
const PUSH_STRENGTH := 4.5
## Eichen sind dicker als der Zylinder in der Szene.
const OAK_RADIUS := 0.65

## Baumart aus Balance.TREE_KINDS. Wird beim Pflanzen gesetzt, bevor der Baum in die Welt kommt.
var kind := Wood.PLAIN
var max_hp := Balance.TREE_HP
var hp := max_hp
var size := 1.0
## Zufallszahl, aus der sich die Form ergibt (LowPoly.tree). Wird beim Pflanzen gesetzt.
var variant := 0
## Laufende Nummer im Wald, für den Spielstand.
var index := -1
## Goldene Tannen sind selten und bringen beim Fällen einen Bonus.
var golden := false
var falling := false

var _fall_time := 0.0
var _fall_direction := Vector3.FORWARD

static var _oak_shape: CylinderShape3D

@onready var model: Node3D = $Model
@onready var mesh: MeshInstance3D = $Model/Mesh


func _ready() -> void:
	# Das Modell kommt aus dem Code (siehe low_poly.gd), deshalb ist die Szene im Editor leer.
	max_hp = Balance.TREE_KINDS[kind]["hp"]
	hp = max_hp
	mesh.mesh = LowPoly.tree(kind, variant)
	if kind == "oak":
		_widen()
	if golden:
		mesh.material_override = LowPoly.gold_material()
	model.scale = Vector3.ONE * size
	model.rotation.y = randf() * TAU
	set_physics_process(false)


## Alle Eichen teilen sich eine Form, die Szene gehört auch den übrigen Arten.
func _widen() -> void:
	var collision: CollisionShape3D = $Collision
	if _oak_shape == null:
		_oak_shape = collision.shape.duplicate()
		_oak_shape.radius = OAK_RADIUS
	collision.shape = _oak_shape


## from: Position des Angreifers. Der Baum fällt von ihm weg.
func take_damage(amount: float, from: Vector3) -> void:
	if falling:
		return
	hp -= amount
	_shake(amount)
	if hp <= 0.0:
		_start_fall(from)


func _shake(amount: float) -> void:
	var strength := clampf(0.02 + amount * 0.006, 0.02, 0.09)
	var tween := create_tween()
	tween.tween_property(model, "rotation:z", strength, 0.04)
	tween.tween_property(model, "rotation:z", -strength * 0.7, 0.05)
	tween.tween_property(model, "rotation:z", 0.0, 0.05)


func _start_fall(from: Vector3) -> void:
	_leave_forest()
	var direction := global_position - from
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.01 else Vector3.FORWARD
	collision_layer = FALLING_LAYER
	collision_mask = WORLD_MASK
	freeze = false
	# Dämpfung, damit der Stamm nach dem Aufschlag liegen bleibt und nicht wegrollt.
	linear_damp = 1.0
	angular_damp = 2.0
	_fall_direction = direction
	set_physics_process(true)
	_count_as_felled()


## Ab hier ist es kein stehender Baum mehr. Zurück bleibt der Stumpf.
func _leave_forest() -> void:
	falling = true
	remove_from_group("tree")
	_leave_stump()


func _count_as_felled() -> void:
	Sfx.play_at(&"crack", global_position, -8.0)
	if golden:
		Fx.burst(global_position + Vector3.UP * 3.0 * size, LowPoly.GOLD, 40, 5.0, 0.08)
		Sfx.play(&"sell", -4.0)
	GameState.tree_felled(index, golden)


## Der Harvester hat ihn durchgesägt (harvester.gd). Er zählt wie jeder gefällte Baum, fällt aber nicht selbst, sondern
## hängt am Kran, und die Stämme legt die Maschine ab.
func cut_by_machine() -> void:
	if falling:
		return
	_leave_forest()
	collision_layer = 0
	collision_mask = 0
	_count_as_felled()


## Zeigt nur noch diesen Anteil des Stamms, während der Harvester ihn entastet.
func shorten(share: float) -> void:
	var left := maxf(share, 0.02)
	model.scale = Vector3(size * sqrt(left), size * left, size * sqrt(left))


func _leave_stump() -> void:
	get_parent().add_child(LowPoly.make_stump(position, size, kind))


func _physics_process(delta: float) -> void:
	# Schub oben am Stamm, damit der Baum sicher über seine Kante kippt.
	# Er wirkt nur am Anfang, danach übernimmt die Schwerkraft.
	if _fall_time < PUSH_TIME:
		apply_force(_fall_direction * mass * PUSH_STRENGTH, Vector3.UP * 4.0)
	_fall_time += delta
	var lying := global_basis.y.y < 0.3 \
			and linear_velocity.length() < 0.8 and angular_velocity.length() < 0.8
	if lying or _fall_time > MAX_FALL_TIME:
		_break_apart()


func _break_apart() -> void:
	set_physics_process(false)
	var trunk := global_basis.y.normalized()
	for i: int in Balance.TREE_KINDS[kind]["logs"]:
		var log_body: RigidBody3D = LOG_SCENE.instantiate()
		log_body.kind = kind
		# Der Stamm liegt in seiner Szene entlang der X-Achse.
		# Erst platzieren, dann in die Szene hängen: sonst steckt er einen Moment
		# lang am Nullpunkt in der Zentrale und wird von der Physik weggeschleudert.
		var spot := global_position + trunk * (0.8 + i * 1.6) + Vector3.UP * 0.25
		log_body.transform = Transform3D(Basis(Quaternion(Vector3.RIGHT, trunk)), spot)
		# Kleiner Hüpfer, damit die Stämme lebendig auseinanderfallen.
		log_body.linear_velocity = Vector3(randf_range(-0.6, 0.6), 1.0, randf_range(-0.6, 0.6))
		get_parent().add_child(log_body)
	var middle := global_position + trunk * 2.5 * size
	Fx.burst(middle, Fx.SNOW_COLOR, 28, 3.5, 0.09)
	GameState.impact.emit(middle, 1.0)
	queue_free()
