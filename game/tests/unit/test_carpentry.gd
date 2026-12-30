extends GutTest
## Unit-Tests für die Schreinerei (P5-01). Die Regeln stehen in docs/specs/schreinerei.md.

var _recipe: Dictionary = Balance.BUILDINGS["carpentry"]


## Eine Schreinerei mit diesen Brettern, je Art gezählt.
func _carpentry(boards := {}) -> Dictionary:
	var building := {
		"type": "carpentry", "position": [0.0, 0.0, 0.0], "rotation": 0.0,
		"input": 0, "output": 0, "progress": 0.0, "level": 0,
	}
	for kind: String in boards:
		Wood.add(building, "input", kind, boards[kind])
	return building


func _run(building: Dictionary, seconds: float) -> int:
	return FactorySim.step(building, seconds)


func test_eight_boards_become_one_piece_in_ten_seconds() -> void:
	var building := _carpentry({"birch": 8})
	assert_eq(_run(building, 9.9), 0)
	assert_eq(building["output"], 0, "Noch nicht fertig")
	assert_eq(_run(building, 0.2), 1)
	assert_eq(Wood.tally(building, "output"), {"birch": 1}, "Aus Birke wird ein Möbelstück aus Birke")
	assert_eq(building["input"], 0)


func test_seven_boards_are_not_enough() -> void:
	var building := _carpentry({"fir": 7})
	assert_false(FactorySim.can_work(building))
	_run(building, 60.0)
	assert_eq(building["output"], 0)
	assert_eq(building["input"], 7)


func test_mixed_boards_do_not_add_up() -> void:
	var building := _carpentry({"oak": 7, "birch": 7, "pine": 7, "fir": 7})
	assert_false(FactorySim.can_work(building), "28 Bretter, aber von keiner Art acht")
	Wood.add(building, "input", "pine")
	assert_true(FactorySim.can_work(building))
	_run(building, 10.0)
	assert_eq(Wood.tally(building, "output"), {"pine": 1})
	assert_eq(Wood.tally(building, "input"), {"oak": 7, "birch": 7, "fir": 7}, "Die übrigen Arten bleiben liegen")


func test_most_valuable_wood_comes_first() -> void:
	var building := _carpentry({"fir": 8, "oak": 8, "pine": 8})
	_run(building, 10.0)
	assert_eq(Wood.tally(building, "output"), {"oak": 1})
	_run(building, 10.0)
	assert_eq(Wood.tally(building, "output"), {"oak": 1, "pine": 1})


func test_it_waits_when_there_is_no_room_for_furniture() -> void:
	var building := _carpentry({"fir": 16})
	building["output"] = _recipe["output_storage"]
	assert_false(FactorySim.can_work(building))
	_run(building, 60.0)
	assert_eq(building["input"], 16)
	building["output"] -= 1
	assert_true(FactorySim.can_work(building))


func test_a_full_store_never_gets_stuck() -> void:
	# Schlimmster Fall: von jeder Art liegen sieben Bretter herum, die allein für nichts reichen.
	var worst: int = (_recipe["boards_in"] - 1) * Balance.TREE_KINDS.size()
	assert_gt(_recipe["input_storage"], worst, "Es passt immer noch ein achtes Brett hinein")


func test_furniture_is_worth_twice_its_boards() -> void:
	for kind: String in Balance.TREE_KINDS:
		var numbers: Dictionary = Balance.TREE_KINDS[kind]
		assert_eq(numbers["furniture_price"], numbers["board_price"] * _recipe["boards_in"] * 2, kind)


func test_every_wood_makes_its_own_furniture() -> void:
	var names := {}
	for kind: String in Balance.TREE_KINDS:
		names[Balance.TREE_KINDS[kind]["furniture"]] = kind
	assert_eq(names, {
		"FURNITURE_HORSE": "fir", "FURNITURE_CHAIR": "birch", "FURNITURE_CUPBOARD": "pine", "FURNITURE_TABLE": "oak",
	})


func test_only_the_sawmill_and_the_storage_take_logs() -> void:
	var takers: Array[String] = []
	for type: String in Balance.BUILDINGS:
		if FactorySim.takes_logs(type):
			takers.append(type)
	assert_eq(takers, ["sawmill", "storage"] as Array[String])
