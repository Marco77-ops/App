class_name SaveFile
## Liest und schreibt ein Dictionary als JSON-Datei. Kennt keine Spielregeln.


## Gibt false zurück, wenn die Datei nicht geschrieben werden konnte.
static func write(path: String, data: Dictionary) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file == null:
		push_warning("Datei konnte nicht geschrieben werden: %s" % path)
		return false
	file.store_string(JSON.stringify(data))
	return true


## Gibt ein leeres Dictionary zurück, wenn die Datei fehlt oder kaputt ist.
## JSON.parse statt JSON.parse_string: Eine kaputte Datei soll kein Engine-Fehler sein.
static func read(path: String) -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var json := JSON.new()
	if json.parse(FileAccess.get_file_as_string(path)) != OK or not json.data is Dictionary:
		return {}
	return json.data
