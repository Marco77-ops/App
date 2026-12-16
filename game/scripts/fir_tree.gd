extends StaticBody3D
## Eine Tanne. Nimmt Schaden, wackelt, fällt vom Angreifer weg und wird zu Stämmen.

const LOG_SCENE := preload("res://scenes/log.tscn")
const MAX_HP := 30.0
const LOG_COUNT := 3

var hp := MAX_HP
var size := 1.0
var falling := false

var _fall_dir := Vector3.FORWARD
var _fall_axis := Vector3.RIGHT

@onready var model: Node3D = $Model
@onready var collision: CollisionShape3D = $Collision


func _ready() -> void:
	model.scale = Vector3.ONE * size
	model.rotation.y = randf() * TAU


## from: Position des Angreifers. Der Baum fällt von ihm weg.
func take_damage(amount: float, from: Vector3) -> void:
	if falling:
		return
	hp -= amount
	_shake()
	if hp <= 0.0:
		_fall(from)


func _shake() -> void:
	var tween := create_tween()
	tween.tween_property(model, "rotation:z", 0.04, 0.04)
	tween.tween_property(model, "rotation:z", -0.03, 0.05)
	tween.tween_property(model, "rotation:z", 0.0, 0.05)


func _fall(from: Vector3) -> void:
	falling = true
	remove_from_group("tree")
	collision.set_deferred("disabled", true)
	var dir := global_position - from
	dir.y = 0.0
	_fall_dir = dir.normalized() if dir.length() > 0.01 else Vector3.FORWARD
	_fall_axis = Vector3(_fall_dir.z, 0.0, -_fall_dir.x)
	var tween := create_tween()
	tween.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tween.tween_method(_set_fall, 0.0, 1.0, 1.2)
	tween.tween_callback(_drop_logs)


func _set_fall(progress: float) -> void:
	basis = Basis(_fall_axis, progress * PI / 2.0)


func _drop_logs() -> void:
	for i in LOG_COUNT:
		var log_body: RigidBody3D = LOG_SCENE.instantiate()
		get_parent().add_child(log_body)
		var distance := (1.2 + i * 1.5) * size
		log_body.global_position = global_position + _fall_dir * distance + Vector3.UP * 0.4
		log_body.rotation.y = atan2(-_fall_dir.z, _fall_dir.x)
	GameState.tree_felled()
	queue_free()
