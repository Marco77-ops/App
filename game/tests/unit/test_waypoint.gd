extends GutTest
## Unit-Tests dafür, wo der Pfeil zu einem Stau steht (P4-05, docs/specs/uebersicht.md).

const VIEW := Vector2(1280.0, 720.0)
const CENTER := VIEW / 2.0
## Anzeige oben links, die frei bleiben muss.
const STATS := Rect2(0.0, 0.0, 300.0, 330.0)
const IN_FRONT := false
const BEHIND := true


func _place(projected: Vector2, behind := IN_FRONT, side := 1.0) -> Dictionary:
	return Waypoint.place(projected, behind, side, VIEW, STATS)


func _is_inside(spot: Vector2) -> bool:
	return Rect2(Vector2.ZERO, VIEW).grow(-20.0).has_point(spot)


func test_visible_place_gets_the_arrow_from_above() -> void:
	var mark := _place(Vector2(800.0, 300.0))
	assert_eq(mark["spot"], Vector2(800.0, 300.0))
	assert_eq(mark["direction"], Vector2.DOWN)


func test_place_beside_the_view_puts_the_arrow_on_that_edge() -> void:
	var right := _place(Vector2(5000.0, 360.0))
	assert_true(_is_inside(right["spot"]) and right["spot"].x > VIEW.x * 0.9)
	assert_almost_eq(right["direction"].x, 1.0, 0.01)
	var left := _place(Vector2(-5000.0, 360.0))
	assert_true(_is_inside(left["spot"]) and left["spot"].x < VIEW.x * 0.1)
	assert_almost_eq(left["direction"].x, -1.0, 0.01)


func test_place_above_the_view_points_up() -> void:
	var mark := _place(Vector2(CENTER.x, -900.0))
	assert_true(_is_inside(mark["spot"]))
	assert_almost_eq(mark["direction"].y, -1.0, 0.01)


## Hinter der Kamera liefert die Projektion gespiegelte Werte. Es zählt nur, zu welcher Seite man sich dreht.
func test_place_behind_points_to_the_shorter_turn() -> void:
	var right := _place(CENTER, BEHIND, 3.0)
	assert_true(_is_inside(right["spot"]) and right["direction"].x > 0.9)
	var left := _place(CENTER, BEHIND, -3.0)
	assert_true(_is_inside(left["spot"]) and left["direction"].x < -0.9)


func test_place_exactly_behind_still_gets_an_arrow() -> void:
	var mark := _place(CENTER, BEHIND, 0.0)
	assert_true(_is_inside(mark["spot"]))
	assert_almost_eq(mark["direction"].length(), 1.0, 0.01)


func test_arrow_never_covers_the_stats() -> void:
	for projected: Vector2 in [Vector2(200.0, 250.0), Vector2(-3000.0, 100.0), Vector2(100.0, -400.0)]:
		var mark := _place(projected)
		assert_false(STATS.has_point(mark["spot"]), "Pfeil zu %s" % projected)
		assert_true(_is_inside(mark["spot"]))
		assert_almost_eq(mark["direction"].length(), 1.0, 0.01)


func test_tiny_window_keeps_the_arrow_inside() -> void:
	var tiny := Vector2(64.0, 64.0)
	var mark := Waypoint.place(Vector2(5000.0, 30.0), IN_FRONT, 1.0, tiny, Rect2())
	assert_true(Rect2(Vector2.ZERO, tiny).has_point(mark["spot"]))
	assert_gt(mark["direction"].x, 0.9)
