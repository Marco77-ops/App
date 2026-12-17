class_name SaveFile
## Liest und schreibt ein Dictionary als JSON-Datei. Kennt keine Spielregeln.

## So viele Kopien einer Datei hebt keep_copy höchstens auf.
const MAX_COPIES := 20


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


## Legt eine Kopie der Datei daneben, bevor sie überschrieben wird: Aus "savegame.json" und dem
## Zusatz "unlesbar" wird "savegame_unlesbar_1.json", ist die Nummer vergeben, die nächste freie.
## Liegt derselbe Inhalt schon als Kopie da, bleibt es bei der. Gibt den Pfad der Kopie zurück,
## oder "" wenn es nichts aufzuheben gab oder es nicht geklappt hat.
static func keep_copy(path: String, label: String) -> String:
	if not FileAccess.file_exists(path):
		return ""
	var content := FileAccess.get_file_as_bytes(path)
	for number in range(1, MAX_COPIES + 1):
		var copy := "%s_%s_%d.%s" % [path.get_basename(), label, number, path.get_extension()]
		if FileAccess.file_exists(copy):
			if FileAccess.get_file_as_bytes(copy) == content:
				return copy
			continue
		var file := FileAccess.open(copy, FileAccess.WRITE)
		if file == null:
			push_warning("Kopie konnte nicht geschrieben werden: %s" % copy)
			return ""
		file.store_buffer(content)
		return copy
	push_warning("Es liegen schon %d Kopien von %s da, die Datei wird nicht noch einmal aufgehoben." % [MAX_COPIES, path])
	return ""
