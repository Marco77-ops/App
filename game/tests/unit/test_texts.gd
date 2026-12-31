extends GutTest
## Prüft die Textdatei data/texte.csv: Jeder Schlüssel, den der Code benutzt, hat einen
## deutschen Text, und kein Text ist leer.

const CSV_PATH := "res://data/texte.csv"
const CODE_DIRS: Array[String] = ["res://scripts", "res://scripts/sim", "res://data"]
## So sehen Textschlüssel aus, zum Beispiel "MENU_CONTINUE".
const KEY_PATTERN := "\"((?:HUD|SHOP|MENU|SETTINGS|TOAST|TOOL|CARRY|VEHICLE|BUILDING|CREW|TREE|FURNITURE|CAREER|TRINKET)_[A-Z0-9_]+)\""


func _csv_rows() -> Dictionary:
	var rows := {}
	var file := FileAccess.open(CSV_PATH, FileAccess.READ)
	file.get_csv_line()
	while not file.eof_reached():
		var line := file.get_csv_line()
		if line.size() >= 2 and line[0] != "":
			rows[line[0]] = line[1]
	return rows


func _keys_in_code() -> Array[String]:
	var regex := RegEx.new()
	regex.compile(KEY_PATTERN)
	var keys: Array[String] = []
	for dir in CODE_DIRS:
		for file_name in DirAccess.get_files_at(dir):
			if not file_name.ends_with(".gd"):
				continue
			for found in regex.search_all(FileAccess.get_file_as_string(dir + "/" + file_name)):
				if not keys.has(found.get_string(1)):
					keys.append(found.get_string(1))
	return keys


func test_file_has_texts() -> void:
	assert_gt(_csv_rows().size(), 30)


func test_no_text_is_empty() -> void:
	var rows := _csv_rows()
	for key: String in rows:
		assert_ne(rows[key].strip_edges(), "", "%s hat einen Text" % key)


func test_every_key_in_code_has_a_text() -> void:
	var rows := _csv_rows()
	var keys := _keys_in_code()
	assert_gt(keys.size(), 30, "Der Code benutzt Textschlüssel")
	for key in keys:
		assert_true(rows.has(key), "%s steht in texte.csv" % key)


func test_every_text_is_used() -> void:
	var keys := _keys_in_code()
	for key: String in _csv_rows():
		assert_true(keys.has(key), "%s wird im Code benutzt" % key)


func test_game_shows_german_text_not_keys() -> void:
	assert_eq(tr("MENU_CONTINUE"), "Weiterspielen")
	assert_eq(tr(Balance.TOOLS[0]["name"]), "Nagelfeile")
	assert_eq(tr("TOAST_NEW_ITEM") % tr("TOOL_AXE"), "Neu: Axt")
