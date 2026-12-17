extends GutTest
## Unit-Tests dafür, dass ein Spielstand, den diese Fassung nicht lesen kann, aufgehoben wird,
## bevor das Spiel ihn überschreibt. Sonst wäre er nach dem ersten Speichern für immer weg.

const TEST_SAVE := "user://unit_test_keep_save.json"
const COPY_1 := "user://unit_test_keep_save_unlesbar_1.json"
const COPY_2 := "user://unit_test_keep_save_unlesbar_2.json"
const BROKEN := "{das ist kein JSON"
const OTHER_VERSION := '{"version": 999, "money": 5000}'

var _real_save_path: String


func before_all() -> void:
	_real_save_path = GameState.save_path


func before_each() -> void:
	GameState.save_path = TEST_SAVE
	_remove_files()
	GameState.new_game()


func after_all() -> void:
	_remove_files()
	GameState.new_game()
	GameState.save_path = _real_save_path


func _remove_files() -> void:
	var folder := DirAccess.open("user://")
	for file_name in folder.get_files():
		if file_name.begins_with("unit_test_keep_save"):
			folder.remove(file_name)


func _write(path: String, text: String) -> void:
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(text)
	file.close()


func _text(path: String) -> String:
	return FileAccess.get_file_as_string(path)


func test_saving_over_a_broken_save_keeps_a_copy() -> void:
	_write(TEST_SAVE, BROKEN)
	assert_false(GameState.load_game())
	GameState.save_game()
	assert_eq(_text(COPY_1), BROKEN, "Die kaputte Datei liegt unverändert daneben")
	assert_true(GameState.load_game(), "Der neue Spielstand ist in Ordnung")


func test_saving_over_a_save_of_another_version_keeps_a_copy() -> void:
	_write(TEST_SAVE, OTHER_VERSION)
	GameState.save_game()
	assert_eq(_text(COPY_1), OTHER_VERSION)


func test_saving_over_a_good_save_keeps_no_copy() -> void:
	GameState.save_game()
	GameState.money = 40
	GameState.save_game()
	assert_false(FileAccess.file_exists(COPY_1))


func test_first_save_keeps_no_copy() -> void:
	GameState.save_game()
	assert_false(FileAccess.file_exists(COPY_1))


func test_another_unreadable_save_gets_the_next_number() -> void:
	_write(TEST_SAVE, BROKEN)
	GameState.save_game()
	_write(TEST_SAVE, OTHER_VERSION)
	GameState.save_game()
	assert_eq(_text(COPY_1), BROKEN, "Die erste Kopie wird nie überschrieben")
	assert_eq(_text(COPY_2), OTHER_VERSION)


func test_the_same_unreadable_save_is_kept_only_once() -> void:
	_write(TEST_SAVE, BROKEN)
	GameState.save_game()
	_write(TEST_SAVE, BROKEN)
	GameState.save_game()
	assert_true(FileAccess.file_exists(COPY_1))
	assert_false(FileAccess.file_exists(COPY_2))


func test_keep_copy_tells_where_the_copy_is() -> void:
	_write(TEST_SAVE, BROKEN)
	assert_eq(SaveFile.keep_copy(TEST_SAVE, "unlesbar"), COPY_1)


func test_keep_copy_of_a_missing_file_does_nothing() -> void:
	assert_eq(SaveFile.keep_copy(TEST_SAVE, "unlesbar"), "")
	assert_false(FileAccess.file_exists(COPY_1))


func test_keep_copy_gives_up_when_all_numbers_are_taken() -> void:
	for number in range(1, SaveFile.MAX_COPIES + 1):
		_write("user://unit_test_keep_save_unlesbar_%d.json" % number, "Kopie %d" % number)
	_write(TEST_SAVE, BROKEN)
	assert_eq(SaveFile.keep_copy(TEST_SAVE, "unlesbar"), "")
	assert_eq(_text(COPY_1), "Kopie 1", "Alte Kopien bleiben, wie sie sind")
