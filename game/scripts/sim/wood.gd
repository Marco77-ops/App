class_name Wood
## Gemischtes Holz (P5-05, docs/specs/baumarten.md): Neben jeder Stückzahl steht, wie viel davon welche Art ist.
## Reine Rechnung ohne Szenen.
##
## Der Behälter ist GameState selbst oder ein Dictionary (Gebäude, LKW, Elf). Unter "key" steht die Stückzahl, unter
## "key" plus SUFFIX die Arten. Was dort nicht steht, ist Tanne. Deshalb laden Spielstände von vor den Baumarten
## einfach weiter. Wer Stückzahlen ändert, nimmt add, remove oder move, dann bleibt beides beisammen.

const SUFFIX := "_kinds"
const PLAIN := "fir"

## Alle Arten, die wertvollste zuerst. In dieser Reihenfolge wird umgeladen und gesägt.
static var BY_VALUE: Array[String] = _by_value()


## Wie viele Stücke je Art darin sind, nur Arten, die vorkommen. Zusammen ergibt das immer die Stückzahl.
static func tally(holder: Variant, key: String) -> Dictionary:
	var left: int = holder[key]
	var noted: Variant = holder.get(key + SUFFIX)
	var found := {}
	for kind in BY_VALUE:
		var count := mini(noted.get(kind, 0), left) if noted is Dictionary and kind != PLAIN else 0
		if count > 0:
			found[kind] = count
			left -= count
	if left > 0:
		found[PLAIN] = left
	return found


static func add(holder: Variant, key: String, kind: String, count := 1) -> void:
	var kinds := tally(holder, key)
	kinds[kind] = kinds.get(kind, 0) + count
	_store(holder, key, kinds)


## Nimmt so viele Stücke heraus, das wertvollste Holz zuerst. Gibt zurück, was es war.
static func remove(holder: Variant, key: String, count: int) -> Dictionary:
	var kinds := tally(holder, key)
	var taken := {}
	for kind in BY_VALUE:
		var part := mini(kinds.get(kind, 0), count)
		if part > 0:
			taken[kind] = part
			kinds[kind] -= part
			count -= part
	_store(holder, key, kinds)
	return taken


## Nimmt nur Holz dieser Art heraus, höchstens so viele Stücke. Gibt zurück, wie viele es waren.
static func take(holder: Variant, key: String, kind: String, count: int) -> int:
	var kinds := tally(holder, key)
	var taken := mini(kinds.get(kind, 0), count)
	kinds[kind] = kinds.get(kind, 0) - taken
	_store(holder, key, kinds)
	return taken


## Was übrig ist, wenn je Art so viel wie in "keep" liegen bleibt. Die wertvollste Art steht vorn.
static func spare(holder: Variant, key: String, keep: Dictionary) -> Dictionary:
	var kinds := tally(holder, key)
	var free := {}
	for kind in BY_VALUE:
		var count: int = kinds.get(kind, 0) - keep.get(kind, 0)
		if count > 0:
			free[kind] = count
	return free


## Lädt um, das wertvollste Holz zuerst. Gibt zurück, wie viele Stücke es waren. Den Platz prüft der Aufrufer.
static func move(from: Variant, from_key: String, to: Variant, to_key: String, count: int) -> int:
	var moved := 0
	var taken := remove(from, from_key, count)
	for kind: String in taken:
		add(to, to_key, kind, taken[kind])
		moved += taken[kind]
	return moved


## Was alles zusammen wert ist. "price" ist "log_price" oder "board_price".
static func value(holder: Variant, key: String, price: String) -> int:
	var total := 0
	var kinds := tally(holder, key)
	for kind: String in kinds:
		total += kinds[kind] * Balance.TREE_KINDS[kind][price]
	return total


## Die Arten Stück für Stück, wie sie im Stapel liegen: das wertvollste oben, weil es zuerst wegkommt.
## Mit "every" steht ein gezeigtes Stück für so viele echte.
static func lineup(holder: Variant, key: String, every := 1) -> Array[String]:
	var all: Array[String] = []
	var kinds := tally(holder, key)
	for i in range(BY_VALUE.size() - 1, -1, -1):
		for n: int in kinds.get(BY_VALUE[i], 0):
			all.append(BY_VALUE[i])
	if every == 1:
		return all
	var shown: Array[String] = []
	for i in range(0, all.size(), every):
		shown.append(all[i])
	return shown


## Die Arten aus einem Spielstand. Unbekanntes und Kaputtes fällt weg und zählt damit als Tanne.
static func from_save(saved: Variant, total: int) -> Dictionary:
	var kinds := {}
	if not saved is Dictionary:
		return kinds
	for kind in BY_VALUE:
		var count: Variant = saved.get(kind)
		if kind == PLAIN or not (count is float or count is int):
			continue
		var fits := clampi(int(count), 0, total)
		if fits > 0:
			kinds[kind] = fits
			total -= fits
	return kinds


static func _store(holder: Variant, key: String, kinds: Dictionary) -> void:
	var total := 0
	var noted := {}
	for kind: String in kinds:
		total += kinds[kind]
		if kind != PLAIN and kinds[kind] > 0:
			noted[kind] = kinds[kind]
	holder[key] = total
	holder[key + SUFFIX] = noted


static func _by_value() -> Array[String]:
	var kinds: Array[String] = []
	kinds.assign(Balance.TREE_KINDS.keys())
	kinds.sort_custom(func(a: String, b: String) -> bool:
		return Balance.TREE_KINDS[a]["log_price"] > Balance.TREE_KINDS[b]["log_price"])
	return kinds
