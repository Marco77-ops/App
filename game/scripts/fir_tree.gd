extends RigidBody3D
## Eine Tanne. Steht eingefroren im Wald, nimmt Schaden und wackelt. Ist sie durch,
## kippt sie mit echter Physik vom Angreifer weg und zerlegt sich nach dem Aufschlag in Stämme.

const LOG_SCENE := preload("res://scenes/log.tscn")
const MAX_HP := Balance.TREE_HP
const LOG_COUNT := Balance.LOGS_PER_TREE
## Fallende Bäume liegen auf einer eigenen Ebene: Sie stoßen an Boden, Häuser und
## stehende Bäume, aber nicht an den Spieler, und man kann sie nicht mehr anvisieren.
const FALLING_LAYER := 4
const WORLD_MASK := 1
## Spätestens dann wird zerlegt, auch wenn der Baum an einem anderen hängen bleibt.
const MAX_FALL_TIME := 4.0
const PUSH_TIME := 0.5
const PUSH_STRENGTH := 4.5

var hp := MAX_HP
var size := 1.0
## Welche Form aus LowPoly.FIR_VARIANTS dieser Baum hat. Wird beim Pflanzen gesetzt.
var variant := 0
## Laufende Nummer im Wald, für den Spielstand.
var index := -1
## Goldene Tannen sind selten und bringen beim Fällen einen Bonus.
var golden := false
var falling := false

var _fall_time := 0.0
var _fall_direction := Vector3.FORWARD

@onready var model: Node3D = $Model
@onready var mesh: MeshInstance3D = $Model/Mesh


func _ready() -> void:
	# Das Modell kommt aus dem Code (siehe low_poly.gd), deshalb ist die Szene im Editor leer.
	mesh.mesh = LowPoly.fir(variant)
	if golden:
		mesh.material_override = LowPoly.gold_material()
	model.scale = Vector3.ONE * size
	model.rotation.y = randf() * TAU
	set_physics_process(false)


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
	falling = true
	remove_from_group("tree")
	var direction := global_position - from
	direction.y = 0.0
	direction = direction.normalized() if direction.length() > 0.01 else Vector3.FORWARD
	collision_layer = FALLING_LAYER
	collision_mask = WORLD_MASK
	_leave_stump()
	freeze = false
	# Dämpfung, damit der Stamm nach dem Aufschlag liegen bleibt und nicht wegrollt.
	linear_damp = 1.0
	angular_damp = 2.0
	_fall_direction = direction
	set_physics_process(true)
	Sfx.play_at(&"crack", global_position, -8.0)
	if golden:
		Fx.burst(global_position + Vector3.UP * 3.0 * size, LowPoly.GOLD, 40, 5.0, 0.08)
		Sfx.play(&"sell", -4.0)
	GameState.tree_felled(index, golden)


func _leave_stump() -> void:
	get_parent().add_child(LowPoly.make_stump(position, size))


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
	for i in LOG_COUNT:
		var log_body: RigidBody3D = LOG_SCENE.instantiate()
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
