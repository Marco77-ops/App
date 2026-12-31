class_name TaskMark
extends Control
## Kreis oder Haken vor einer Aufgabe (career_view.gd). Gezeichnet statt geschrieben, weil nicht jede Schrift diese Zeichen hat.

const SIZE := 16.0
const RADIUS := 6.0
const LINE := 2.0
const OUTLINE := 2.0
const TICK: Array[Vector2] = [Vector2(-3.0, 0.2), Vector2(-0.9, 2.5), Vector2(3.2, -2.3)]
const GREEN := Color("3f9a54")

var done := false:
	set(value):
		done = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2.ONE * SIZE
	size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw() -> void:
	var center := size / 2.0
	if done:
		draw_circle(center, RADIUS + OUTLINE, Color.BLACK, true, -1.0, true)
		draw_circle(center, RADIUS + 0.5, GREEN, true, -1.0, true)
		var tick := PackedVector2Array(TICK.map(func(point: Vector2) -> Vector2: return center + point))
		draw_polyline(tick, Color.WHITE, LINE, true)
		return
	draw_circle(center, RADIUS, Color.BLACK, false, LINE + 2.0 * OUTLINE, true)
	draw_circle(center, RADIUS, Color.WHITE, false, LINE, true)
