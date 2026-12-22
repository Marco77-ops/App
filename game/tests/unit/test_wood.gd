extends GutTest
## Unit-Tests für gemischtes Holz (P5-05): Neben jeder Stückzahl steht, wie viel davon welche Art ist.
## Die Regeln stehen in docs/specs/baumarten.md.


func test_wood_without_a_note_is_fir() -> void:
	assert_eq(Wood.tally({"logs": 4}, "logs"), {"fir": 4})
	assert_eq(Wood.tally({"logs": 0}, "logs"), {})


func test_adding_keeps_count_and_kinds() -> void:
	var pile := {"logs": 2}
	Wood.add(pile, "logs", "oak")
	Wood.add(pile, "logs", "birch", 3)
	Wood.add(pile, "logs", "fir")
	assert_eq(pile["logs"], 7)
	assert_eq(Wood.tally(pile, "logs"), {"oak": 1, "birch": 3, "fir": 3})


func test_most_valuable_wood_goes_first() -> void:
	var pile := {"logs": 6, "logs_kinds": {"birch": 2, "oak": 1, "pine": 1}}
	assert_eq(Wood.remove(pile, "logs", 2), {"oak": 1, "birch": 1})
	assert_eq(pile["logs"], 4)
	assert_eq(Wood.tally(pile, "logs"), {"birch": 1, "pine": 1, "fir": 2})


func test_removing_never_takes_more_than_there_is() -> void:
	var pile := {"logs": 2, "logs_kinds": {"oak": 1}}
	assert_eq(Wood.remove(pile, "logs", 9), {"oak": 1, "fir": 1})
	assert_eq(pile["logs"], 0)
	assert_eq(Wood.remove(pile, "logs", 1), {})
	assert_eq(Wood.remove(pile, "logs", -3), {})


func test_moving_loses_nothing() -> void:
	var from := {"logs": 5, "logs_kinds": {"oak": 2}}
	var to := {"input": 1, "input_kinds": {"pine": 1}}
	assert_eq(Wood.move(from, "logs", to, "input", 3), 3)
	assert_eq(Wood.tally(from, "logs"), {"fir": 2})
	assert_eq(Wood.tally(to, "input"), {"oak": 2, "pine": 1, "fir": 1})


func test_value_counts_each_kind_at_its_own_price() -> void:
	var pile := {"logs": 3, "logs_kinds": {"oak": 1, "birch": 1}}
	assert_eq(Wood.value(pile, "logs", "log_price"), 25 + 8 + 5)
	assert_eq(Wood.value(pile, "logs", "board_price"), 15 + 5 + 3)


func test_lineup_puts_the_most_valuable_on_top() -> void:
	var pile := {"logs": 5, "logs_kinds": {"oak": 1, "birch": 1}}
	assert_eq(Wood.lineup(pile, "logs"), ["fir", "fir", "fir", "birch", "oak"] as Array[String])
	assert_eq(Wood.lineup(pile, "logs", 2), ["fir", "fir", "oak"] as Array[String], "Ein gezeigter Stamm für zwei echte")
	assert_eq(Wood.lineup({"logs": 0}, "logs"), [] as Array[String])


func test_a_count_changed_from_outside_wins_over_the_kinds() -> void:
	assert_eq(Wood.tally({"logs": 2, "logs_kinds": {"oak": 1, "birch": 5}}, "logs"), {"oak": 1, "birch": 1})


func test_broken_notes_in_a_save_become_fir() -> void:
	assert_eq(Wood.from_save({"oak": 2.0, "birch": 1.0}, 5), {"oak": 2, "birch": 1})
	assert_eq(Wood.from_save({"oak": 99}, 5), {"oak": 5})
	for broken: Variant in [null, 3, "x", [], {"palm": 2}, {"oak": -1}, {"oak": "viele"}, {"oak": null}]:
		assert_eq(Wood.from_save(broken, 5), {}, str(broken))


func test_logs_and_boards_have_the_same_order_of_value() -> void:
	# Sonst wäre "das wertvollste zuerst" bei Brettern falsch.
	for i in range(1, Wood.BY_VALUE.size()):
		var better: Dictionary = Balance.TREE_KINDS[Wood.BY_VALUE[i - 1]]
		var worse: Dictionary = Balance.TREE_KINDS[Wood.BY_VALUE[i]]
		assert_gt(better["log_price"], worse["log_price"])
		assert_gt(better["board_price"], worse["board_price"])
	assert_eq(Wood.BY_VALUE.size(), Balance.TREE_KINDS.size())
