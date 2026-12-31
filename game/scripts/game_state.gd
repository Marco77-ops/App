extends Node
## Globaler Spielzustand (Autoload "GameState").
## Hier liegt, was der Spieler gerade hat: Geld, Werkzeug, Ladung, gefällte Bäume.
## Die Spielzahlen (Preise, Schaden) stehen in data/balance.gd.
## Andere Skripte lesen von hier und hören auf die Signale.

signal changed
signal toast(text: String)
signal log_picked
signal sold(amount: int)
## Ein Verkauf mit Erlös und Stückzahl (Stämme plus Bretter). Die Anzeige rechnet ihn als
## Zahltag Schritt für Schritt ab, das Geld ist hier aber sofort gebucht.
signal payout(amount: int, items: int)
signal bought(item_name: String)
## Etwas Schweres ist aufgeschlagen (z. B. ein Baum). Der Spieler wackelt je nach Entfernung.
signal impact(position: Vector3, strength: float)
## Jemand möchte, dass jetzt gespeichert wird (zum Beispiel das Menü vor dem Beenden).
## Die Hauptszene hört darauf, weil nur sie die Position des Spielers kennt.
signal save_requested
## Eine goldene Tanne wurde gefällt. Für Funken und Ton.
signal gold_found_changed
## Der Spieler will ein Gebäude setzen (aus dem Laden). Die Hauptszene startet den Bau-Umriss.
signal build_requested(type: String)
## Ein Gebäude steht neu in der Welt.
signal building_placed(index: int)
## Zahltag für die Elfen: So viel Lohn ging gerade ab.
signal wages_paid(amount: int)
## Ein Gebäude hat einen Durchgang fertig (zum Beispiel einen Stamm zersägt).
signal building_worked(index: int)
## Der Tieflader hat ein Fertighaus abgeholt, das Geld ist schon gebucht. "index" ist das Werk.
signal house_sold(index: int, amount: int)
## Ein Auftrag der Zentrale ist erfüllt, der Bonus ist schon gebucht.
signal order_done(bonus: int)
## Eine Beförderung auf diese Stelle (Index in Balance.CAREER), die Prämie ist schon gebucht.
signal promoted(place: int, bonus: int)
## Eine Seilbahn wurde gebaut oder abgerissen.
signal ropeways_changed
## Der Baum mit diesem Schmuckstück ist gefällt, egal von wem. Es fällt in den Schnee.
signal trinket_dropped(piece: String)
## Der Spieler hat dieses Schmuckstück aufgehoben.
signal trinket_found(piece: String)

const SAVE_VERSION := 1
## Namenszusatz für die Kopie eines Spielstands, den diese Fassung nicht lesen kann.
const UNREADABLE_LABEL := "unlesbar"
const START_POSITION := Vector3(0.0, 0.1, 11.0)
## Alle Stückzahlen hier, bei denen dabeisteht, welche Arten es sind (siehe sim/wood.gd).
const WOOD_KEYS: Array[String] = [
	"carrying", "carrying_boards", "vehicle_load", "vehicle_boards", "sled_load", "sled_boards",
	"carrying_furniture", "vehicle_furniture", "sled_furniture",
]

var money := 0
var tool_level := 0
var carry_level := 0
var carrying := 0
## Ausbaustufe der Zentrale (siehe Balance.HUT_LEVELS). Höhere Stufen zahlen besser.
var hut_level := 0
var trees_total := 0
var trees_left := 0
## Goldene Tannen im Wald und wie viele davon schon gefällt sind. Ergibt sich beim Pflanzen
## aus Startwert und gefällten Bäumen und steht deshalb nicht eigens im Spielstand.
var gold_total := 0
var gold_found := 0
var near_hut := false
## Rückewagen: ob er gekauft ist, was er geladen hat und wo er steht (Drehung in Radiant).
var has_vehicle := false
var vehicle_load := 0
var vehicle_position := Balance.VEHICLE_START
var vehicle_rotation := 0.0
## true, solange der Spieler im Fahrzeug sitzt. Wird nicht gespeichert.
var driving := false
## true, solange der Spieler nah genug am Fahrzeug steht, um einzusteigen oder aufzuladen.
var near_vehicle := false
## Bretter, die der Spieler trägt oder der Rückewagen geladen hat. Sie teilen sich den Platz
## mit den Stämmen: Balance.BOARDS_PER_SLOT Bretter brauchen so viel wie ein Stamm.
var carrying_boards := 0
var vehicle_boards := 0
## Möbel aus der Schreinerei. Auch sie teilen sich den Platz: Eins braucht so viel wie Balance.SLOTS_PER_FURNITURE Stämme.
var carrying_furniture := 0
var vehicle_furniture := 0
var sled_furniture := 0
## Welche Arten in den Stückzahlen stecken (siehe sim/wood.gd). Was hier nicht steht, ist Tanne.
var carrying_kinds := {}
var carrying_boards_kinds := {}
var vehicle_load_kinds := {}
var vehicle_boards_kinds := {}
var sled_load_kinds := {}
var sled_boards_kinds := {}
var carrying_furniture_kinds := {}
var vehicle_furniture_kinds := {}
var sled_furniture_kinds := {}
## Abgestellter Schlitten (docs/specs/schlitten.md): Er bleibt mit seiner Ladung stehen, der Spieler
## trägt so lange mit bloßen Händen. Ort und Drehung nennt die Ansicht beim Abstellen.
var sled_parked := false
var sled_load := 0
var sled_boards := 0
var sled_position := Vector3.ZERO
var sled_rotation := 0.0
## true, solange der Spieler nah genug am abgestellten Schlitten steht, um ihn zu nehmen.
var near_sled := false
## Gebaute Gebäude. Jedes ist ein Dictionary mit type, position, rotation, input, output, progress.
var buildings: Array[Dictionary] = []
## Sekunden bis zum nächsten Zahltag der Elfen. Wie viele es sind, steht als "elves" bei jeder Hütte.
var wage_left: float = Balance.ELF["payday"]
## true, sobald die Elfen Holz für ihren ersten Lohn abgeliefert haben. Vorher läuft die Lohnuhr nicht: Eine
## Eiche dauert länger als eine Minute, und ohne Geld säßen sonst alle in der Pause, bevor sie etwas verdienen.
var wages_started := false
## Was das Holz bis dahin wert ist, zum Preis der Stämme.
var first_wood := 0
## true, solange das Geld für den Lohn fehlt. Dann arbeitet kein Elf, es geht aber auch keiner.
var elves_paused := false
## Was die Elfen je Hütte gerade aufhält: "idle" (Revier leer) und "waiting" (so viele stehen am Polter an).
## Meldet elf_crew.gd, steht nicht im Spielstand.
var elf_status := {}
## Holz-LKW samt Ladeplatz, leer heißt: noch keiner gekauft. Die Felder stehen in sim/truck_sim.gd.
var truck := {}
## Harvester und Skidder, je Art höchstens einer. Die Felder stehen in sim/machines.gd.
var machines := {}
## Stämme, die beim Speichern am Boden lagen: "position", "turn" und "kind". main.gd füllt das und legt sie wieder hin.
var lying: Array[Dictionary] = []
## Der laufende Auftrag der Zentrale (siehe sim/orders.gd), leer heißt: keiner. Dazu, wie viele schon erfüllt sind.
var order := {}
var orders_done := 0
## Die Stelle des Spielers (Index in Balance.CAREER, Regeln in sim/career.gd). Dazu zwei Dinge, die ihre Aufgaben brauchen
## und die sonst nirgends stehen: ob schon einmal Holz verkauft wurde und wie viele Fertighäuser.
var career := 0
var wood_sold := false
var houses_sold := 0
## Gefundene Schmuckstücke in der Reihenfolge der Funde (siehe sim/trinkets.gd). Dazu die Nummer des Baums je Stück. Die
## ergibt sich wie das Gold beim Pflanzen und steht deshalb nicht im Spielstand.
var trinkets: Array[String] = []
var trinket_trees := {}
## Textschlüssel des Hinweises, solange der Spieler an einem Gebäude steht, sonst leer.
var building_hint := ""
## true, solange der Spieler einen Bauplatz aussucht. Fällen ist dann gesperrt.
var build_mode := false
## Textschlüssel der Bedienung, solange ein Bauplatz ausgesucht wird. Setzt build_mode.gd.
var build_hint := "HUD_HINT_BUILD"
## true, solange ein Menü offen ist. Der Spieler steht dann still.
var menu_open := false
## true, solange das Hauptmenü zu sehen ist. Die Anzeige im Spiel blendet sich dann aus.
var in_main_menu := false

## Der Wald entsteht aus diesem Startwert, damit er nach dem Laden gleich aussieht.
var world_seed := 0
## Nummern der schon gefällten Bäume (Reihenfolge beim Pflanzen).
var felled: Array[int] = []
var player_position := START_POSITION
## Wohin gespeichert wird. Tests setzen hier eine eigene Datei.
var save_path := "user://savegame.json"


func _ready() -> void:
	Texts.register()
	InputSetup.register()
	# Steht vor allen anderen, die zuhören. So sehen sie die neue Stelle und die Prämie sofort.
	changed.connect(_check_career)
	if not load_game():
		new_game()


## Die goldene Nagelfeile ersetzt jedes gekaufte Werkzeug. "tool_level" bleibt, daran hängen Harvester und Beförderungen.
func current_tool() -> Dictionary:
	if has_gold_file():
		return Balance.GOLD_FILE
	return Balance.TOOLS[tool_level]


func capacity() -> int:
	return Balance.CARRY[carry_index()]["capacity"]


## Womit der Spieler gerade trägt: mit dem gekauften Schlitten oder, solange der abgestellt ist,
## mit bloßen Händen. Index in Balance.CARRY.
func carry_index() -> int:
	return 0 if sled_parked else carry_level


func has_sled() -> bool:
	return carry_level > 0


## Platz auf dem gekauften Schlitten, egal ob er gezogen wird oder abgestellt ist.
func sled_capacity() -> int:
	return Balance.CARRY[carry_level]["capacity"] if has_sled() else 0


## Belegter Platz auf dem abgestellten Schlitten, gezählt in Stämmen.
func sled_used() -> int:
	return Cargo.used(self, Cargo.SLED)


## Stellt den Schlitten samt Ladung an diesem Ort ab. Gibt false zurück, wenn es keinen gibt,
## er schon steht oder der Spieler im Rückewagen sitzt.
func park_sled(at: Vector3, turn: float) -> bool:
	if not has_sled() or sled_parked or driving:
		return false
	sled_parked = true
	Cargo.move(self, Cargo.HAND, Cargo.SLED, sled_capacity())
	sled_position = at
	sled_rotation = turn
	changed.emit()
	return true


## Nimmt den abgestellten Schlitten wieder ans Seil. Vorher kommt drauf, was der Spieler in den
## Händen trägt. Passt nicht alles, bleibt der Rest in den Händen und der Schlitten bleibt stehen.
## Ob der Spieler nah genug steht, prüft die Ansicht.
func take_sled() -> bool:
	if not sled_parked:
		return false
	Cargo.move(self, Cargo.HAND, Cargo.SLED, sled_capacity())
	if not Cargo.is_empty(self, Cargo.HAND):
		toast.emit(tr("TOAST_SLED_FULL"))
		changed.emit()
		return false
	Cargo.move(self, Cargo.SLED, Cargo.HAND, sled_capacity())
	sled_parked = false
	near_sled = false
	changed.emit()
	return true


func next_tool() -> Dictionary:
	return Balance.TOOLS[tool_level + 1] if tool_level + 1 < Balance.TOOLS.size() else {}


func next_carry() -> Dictionary:
	return Balance.CARRY[carry_level + 1] if carry_level + 1 < Balance.CARRY.size() else {}


func register_trees(total: int, left: int) -> void:
	trees_total = total
	trees_left = left
	changed.emit()


func register_gold(total: int, found: int) -> void:
	gold_total = total
	gold_found = found
	changed.emit()


## Welches Schmuckstück in welchem Baum hängt.
func register_trinkets(trees: Dictionary) -> void:
	trinket_trees = trees


## Hebt ein Schmuckstück auf. Gibt false zurück, wenn der Baum noch steht oder es schon gefunden ist.
## Ob der Spieler nah genug ist, prüft die Ansicht.
func find_trinket(piece: String) -> bool:
	if trinkets.has(piece) or not trinket_trees.has(piece) or not felled.has(trinket_trees[piece]):
		return false
	trinkets.append(piece)
	trinket_found.emit(piece)
	changed.emit()
	return true


## true, sobald alle Schmuckstücke gefunden sind.
func has_gold_file() -> bool:
	return Trinkets.is_complete(trinkets)


func tree_felled(index: int, golden := false) -> void:
	var already := index >= 0 and felled.has(index)
	if index >= 0 and not already:
		felled.append(index)
	trees_left -= 1
	if golden and not already:
		gold_found += 1
		money += Balance.GOLD_TREE_BONUS
		toast.emit(tr("TOAST_GOLD_TREE") % [Balance.GOLD_TREE_BONUS, gold_found, gold_total])
		gold_found_changed.emit()
	var piece: Variant = trinket_trees.find_key(index)
	if piece != null and not already and not trinkets.has(piece):
		trinket_dropped.emit(piece)
	changed.emit()
	if trees_left == 0:
		toast.emit(tr("TOAST_CLEAR_CUT"))


## Versucht, einen Stamm dieser Art aufzunehmen. Gibt false zurück, wenn man voll beladen ist.
func add_log(kind := Wood.PLAIN) -> bool:
	if carry_used() >= capacity():
		return false
	Wood.add(self, "carrying", kind)
	log_picked.emit()
	changed.emit()
	return true


## Legt alles ab, was man trägt. Gibt zurück, wie viele Stämme es waren.
func drop_all() -> int:
	var count := carrying
	Wood.remove(self, "carrying", count)
	if count > 0:
		changed.emit()
	return count


## Belegter Platz beim Spieler und auf dem Rückewagen, gezählt in Stämmen.
func carry_used() -> int:
	return Cargo.used(self, Cargo.HAND)


func vehicle_used() -> int:
	return Cargo.used(self, Cargo.VEHICLE)


func sell_carried() -> void:
	_sell_load(Cargo.HAND)


## Verkauft, was der Spieler mitbringt. Kann er damit sofort etwas ausbauen, behält er das Holz dafür.
func _sell_load(place: Dictionary) -> void:
	var kept := _kept_for_upgrade(place)
	if _sell(self, place, kept):
		changed.emit()
	if not kept.is_empty():
		var kind: String = kept.keys()[0]
		toast.emit(tr("TOAST_WOOD_KEPT") % [kept[kind], tr(Balance.TREE_KINDS[kind]["name"])])


## Verkauft Stämme, Bretter und Möbel aus einem Behälter, jede Art zu ihrem Preis. "place" sagt, unter welchen Schlüsseln
## sie stehen (siehe Cargo). Was in "kept" steht (Stämme je Art), bleibt darin. Gibt false zurück, wenn nichts zu
## verkaufen ist.
func _sell(holder: Variant, place: Dictionary, kept: Dictionary) -> bool:
	var goods := {"logs": 0, "boards": 0, "furniture": 0}
	var spare := Wood.spare(holder, place["logs"], kept)
	for kind: String in spare:
		Wood.add(goods, "logs", kind, Wood.take(holder, place["logs"], kind, spare[kind]))
	for good: String in ["boards", "furniture"]:
		Wood.move(holder, place[good], goods, good, holder[place[good]])
	var items: int = goods["logs"] + goods["boards"] + goods["furniture"]
	if items == 0:
		return false
	_book(roundi(Cargo.value(goods, Cargo.TRUCK) * price_factor()), goods, items)
	return true


## Befördert den Spieler, sobald alle Aufgaben seiner Stelle erfüllt sind. Sind es gleich mehrere Stellen, ist es eine
## Beförderung mit der Summe der Prämien.
func _check_career() -> void:
	var place := Career.reached(self, career)
	if place == career:
		return
	var bonus := Career.bonus(career, place)
	career = place
	money += bonus
	promoted.emit(place, bonus)


## Bucht einen Verkauf samt Bonus, falls damit ein Auftrag erfüllt ist. Gibt zurück, was zusammenkam.
func _book(earned: int, goods: Dictionary, items: int) -> int:
	earned += _count_for_order(goods)
	money += earned
	wood_sold = true
	sold.emit(earned)
	payout.emit(earned, items)
	return earned


## Rechnet verkauftes Holz auf den Auftrag an und gibt den Bonus zurück, falls er damit erfüllt ist. Dann hängt sofort
## der nächste da.
func _count_for_order(goods: Dictionary) -> int:
	# Ein Möbelstück zählt so viele Bretter, wie drinstecken.
	var boards := Wood.tally(goods, "boards")
	var furniture := Wood.tally(goods, "furniture")
	for kind: String in furniture:
		boards[kind] = boards.get(kind, 0) + furniture[kind] * Balance.BUILDINGS["carpentry"]["boards_in"]
	if not Orders.deliver(order, Wood.tally(goods, "logs"), boards):
		return 0
	var bonus := Orders.bonus(order, price_factor())
	orders_done += 1
	_new_order(order["kind"])
	order_done.emit(bonus)
	toast.emit(tr("TOAST_ORDER_DONE") % ShopModel.thousands(bonus))
	return bonus


func _new_order(last := "") -> void:
	order = Orders.next(orders_done, last, tool_level, ForestPlan.standing(world_seed, felled), world_seed)


func buy_tool() -> void:
	var item := next_tool()
	if item.is_empty() or money < item["cost"]:
		return
	money -= item["cost"]
	tool_level += 1
	if order.is_empty():
		_new_order()
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()


func buy_carry() -> void:
	var item := next_carry()
	if item.is_empty() or money < item["cost"]:
		return
	money -= item["cost"]
	carry_level += 1
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()


func buy_vehicle() -> void:
	var item := Balance.VEHICLE
	if has_vehicle or money < item["cost"]:
		return
	money -= item["cost"]
	has_vehicle = true
	vehicle_load = 0
	vehicle_position = Balance.VEHICLE_START
	vehicle_rotation = 0.0
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()


func has_machine(type: String) -> bool:
	return machines.has(type)


## Den Harvester gibt es nach der letzten Säge, den Skidder nach dem Rückewagen.
func machine_unlocked(type: String) -> bool:
	return has_vehicle if type == "skidder" else tool_level == Balance.TOOLS.size() - 1


func buy_machine(type: String) -> bool:
	var item: Dictionary = Balance.MACHINES[type]
	if has_machine(type) or not machine_unlocked(type) or money < item["cost"]:
		return false
	money -= item["cost"]
	machines[type] = Machines.create(type)
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()
	return true


## Der Skidder greift Stämme dieser Arten, so viele wie passen. Gibt zurück, wie viele es waren.
func skidder_grab(kinds: Array[String]) -> int:
	if not has_machine("skidder"):
		return 0
	var count := mini(kinds.size(), Machines.room(machines["skidder"]))
	for i in count:
		Wood.add(machines["skidder"], "logs", kinds[i])
	if count > 0:
		changed.emit()
	return count


## Zieht das Bündel in dieses Lager, so viel wie hineinpasst. Gibt zurück, wie viele Stämme es waren.
func skidder_store(index: int) -> int:
	if not has_machine("skidder") or index < 0 or index >= buildings.size():
		return 0
	var free: int = FactorySim.input_capacity(buildings[index]) - buildings[index]["input"]
	var count := mini(machines["skidder"]["logs"], free)
	if count <= 0:
		return 0
	Wood.move(machines["skidder"], "logs", buildings[index], "input", count)
	changed.emit()
	return count


## Lässt das Bündel los. Gibt die Arten der Stämme zurück, damit die Ansicht sie hinlegen kann.
func skidder_drop() -> Array[String]:
	var kinds: Array[String] = []
	if has_machine("skidder") and machines["skidder"]["logs"] > 0:
		kinds = Wood.lineup(machines["skidder"], "logs")
		Wood.remove(machines["skidder"], "logs", kinds.size())
		changed.emit()
	return kinds


## Setzt einen Elf ans Steuer des Harvesters oder schickt ihn zurück. Gibt false zurück, wenn es keinen Elf gibt.
func toggle_driver() -> bool:
	if not has_machine("harvester"):
		return false
	if Machines.driver_hut(machines) != Machines.NOBODY:
		release_driver()
		return true
	var hut := Machines.hut_with_elf(machines["harvester"]["position"], buildings)
	if hut == Machines.NOBODY:
		toast.emit(tr("TOAST_NO_DRIVER"))
		return false
	machines["harvester"]["hut"] = hut
	toast.emit(tr("TOAST_DRIVER_ON"))
	changed.emit()
	return true


func release_driver() -> void:
	if Machines.driver_hut(machines) != Machines.NOBODY:
		machines["harvester"]["hut"] = Machines.NOBODY
		machines["harvester"]["idle"] = false
		changed.emit()


## Legt auf den Rückewagen, was der Spieler trägt, bis er voll ist. Gibt zurück, wie viele Stücke es waren.
func load_vehicle() -> int:
	if not has_vehicle:
		return 0
	var count := Cargo.move(self, Cargo.HAND, Cargo.VEHICLE, Balance.VEHICLE["capacity"])
	if count > 0:
		changed.emit()
	return count


## Ob der Kran gerade arbeiten darf: Rückewagen da, Platz frei, und er steht.
func crane_can_work(vehicle_speed: float) -> bool:
	return has_vehicle and vehicle_used() < Balance.VEHICLE["capacity"] \
			and absf(vehicle_speed) <= Balance.VEHICLE["crane_max_speed"]


## Der Kran legt einen Stamm dieser Art vom Boden auf die Ladefläche. Gibt false zurück, wenn kein Platz ist.
func crane_load(kind := Wood.PLAIN) -> bool:
	if not has_vehicle or vehicle_used() >= Balance.VEHICLE["capacity"]:
		return false
	Wood.add(self, "vehicle_load", kind)
	changed.emit()
	return true


func sell_vehicle_load() -> void:
	_sell_load(Cargo.VEHICLE)


## Faktor auf alle Verkaufspreise, je nach Ausbaustufe der Zentrale.
func price_factor() -> float:
	return Balance.HUT_LEVELS[hut_level]["price_factor"]


func next_hut_level() -> Dictionary:
	return Balance.HUT_LEVELS[hut_level + 1] if hut_level + 1 < Balance.HUT_LEVELS.size() else {}


func upgrade_hut() -> void:
	var step := next_hut_level()
	if not _pay_upgrade(step):
		return
	hut_level += 1
	bought.emit("BUILDING_HUT")
	toast.emit(tr("TOAST_LEVEL_UP") % [tr("BUILDING_HUT"), hut_level + 1])
	changed.emit()


## Die nächste Ausbaustufe eines Gebäudes oder ein leeres Dictionary, wenn es fertig ausgebaut ist.
func next_building_level(index: int) -> Dictionary:
	var building := buildings[index]
	var levels: Array = Balance.BUILDINGS[building["type"]]["levels"]
	return levels[building["level"]] if building["level"] < levels.size() else {}


func upgrade_building(index: int) -> bool:
	if index < 0 or index >= buildings.size():
		return false
	var step := next_building_level(index)
	if not _pay_upgrade(step):
		return false
	buildings[index]["level"] += 1
	var item: String = Balance.BUILDINGS[buildings[index]["type"]]["name"]
	bought.emit(item)
	toast.emit(tr("TOAST_LEVEL_UP") % [tr(item), buildings[index]["level"] + 1])
	changed.emit()
	return true


## Wo Stämme liegen, mit denen der Spieler ausbauen kann, in der Reihenfolge, in der sie weggehen: Polter, Skidder,
## Rückewagen, abgestellter Schlitten, Hand. Je Eintrag Behälter und Schlüssel.
func _stock() -> Array[Array]:
	var places: Array[Array] = []
	var storage := elf_storage()
	if not storage.is_empty():
		places.append([storage, "input"])
	if has_machine("skidder"):
		places.append([machines["skidder"], "logs"])
	for key: String in ["vehicle_load", "sled_load", "carrying"]:
		places.append([self, key])
	return places


func logs_in_stock(kind: String) -> int:
	var found := 0
	for place in _stock():
		found += Wood.tally(place[0], place[1]).get(kind, 0)
	return found


## Zieht Geld und Holz für eine Ausbaustufe ab. Fehlt etwas oder gibt es keine Stufe mehr, passiert nichts.
func _pay_upgrade(step: Dictionary) -> bool:
	if step.is_empty() or money < step["cost"]:
		return false
	var left: int = step.get("wood_count", 0)
	if left > 0:
		if logs_in_stock(step["wood"]) < left:
			return false
		for place in _stock():
			left -= Wood.take(place[0], place[1], step["wood"], left)
	money -= step["cost"]
	return true


## Die Stufen, die als Nächstes gebaut werden können und Holz brauchen.
func _wood_steps() -> Array[Dictionary]:
	var steps: Array[Dictionary] = [next_hut_level()]
	for i in buildings.size():
		steps.append(next_building_level(i))
	return steps.filter(func(step: Dictionary) -> bool: return step.has("wood"))


## Wie viele Stämme je Art der LKW im Polter liegen lässt: das Holz für Ausbauten, für die das Geld schon da ist. Früher
## zurückgelegt fehlte es am Anfang beim Verkauf und damit beim Lohn. Wollen zwei dieselbe Art, zählt der größere.
func wanted_wood() -> Dictionary:
	var wanted := {}
	for step in _wood_steps():
		if money >= step["cost"]:
			wanted[step["wood"]] = maxi(wanted.get(step["wood"], 0), step["wood_count"])
	return wanted


## Was von dieser Ladung nicht verkauft wird: das Holz für den Ausbau, der sich mit ihr sofort bezahlen lässt. Ist es mehr
## als einer, zählt der günstigste.
func _kept_for_upgrade(place: Dictionary) -> Dictionary:
	var load_kinds := Wood.tally(self, place["logs"])
	var worth := Cargo.value(self, place)
	var best := {}
	var best_cost := 0
	for step in _wood_steps():
		var kind: String = step["wood"]
		var here: int = load_kinds.get(kind, 0)
		var elsewhere := logs_in_stock(kind) - here
		var needed := clampi(step["wood_count"] - elsewhere, 0, here)
		if needed == 0 or elsewhere + needed < step["wood_count"]:
			continue
		var earned := roundi((worth - needed * Balance.TREE_KINDS[kind]["log_price"]) * price_factor())
		if money + earned >= step["cost"] and (best.is_empty() or step["cost"] < best_cost):
			best = {kind: needed}
			best_cost = step["cost"]
	return best


func has_building(type: String) -> bool:
	return building_count(type) > 0


func building_count(type: String) -> int:
	var found := 0
	for building in buildings:
		if building["type"] == type:
			found += 1
	return found


func building_position(index: int) -> Vector3:
	var spot: Array = buildings[index]["position"]
	return Vector3(spot[0], spot[1], spot[2])


## Baut ein Gebäude und zieht den Preis ab. Ob der Platz frei ist, prüft vorher der Bau-Umriss.
func place_building(type: String, at: Vector3, turn: float) -> bool:
	var recipe: Dictionary = Balance.BUILDINGS.get(type, {})
	if not recipe.has("cost") or money < recipe["cost"]:
		return false
	if recipe.has("most") and building_count(type) >= recipe["most"]:
		return false
	money -= recipe["cost"]
	_add_building(type, at, turn)
	bought.emit(recipe["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(recipe["name"]))
	building_placed.emit(buildings.size() - 1)
	changed.emit()
	return true


func _add_building(type: String, at: Vector3, turn: float) -> void:
	var building := {
		"type": type, "position": [at.x, at.y, at.z], "rotation": turn,
		"input": 0, "output": 0, "progress": 0.0, "level": 0,
	}
	if Balance.BUILDINGS[type].has("places"):
		building["elves"] = 0
		var flag := Territory.default_flag(at, turn)
		building["flag"] = [flag.x, flag.y, flag.z]
	if type == HouseSim.WORKS:
		building.merge(HouseSim.fields())
	buildings.append(building)


## Merkt das Haus auf dem Hof dieses Werks für den Spieler vor oder gibt es wieder zum Verkauf frei. Ist es fertig, bleibt
## es vorgemerkt. Gibt false zurück, wenn es nicht geht.
func keep_house(index: int, keep: bool) -> bool:
	if index < 0 or index >= buildings.size() or buildings[index]["type"] != HouseSim.WORKS:
		return false
	var works := buildings[index]
	if not (HouseSim.may_keep(buildings) if keep else not HouseSim.is_ready(works)):
		return false
	works["kept"] = keep
	works["waited"] = 0.0
	changed.emit()
	return true


## Stellt das vorgemerkte, fertige Haus auf. Es kostet nichts. Ob der Platz frei ist, prüft vorher der Bau-Umriss.
func place_house(at: Vector3, turn: float) -> bool:
	var works := HouseSim.with_kept_house(buildings)
	if works.is_empty() or not HouseSim.may_keep(buildings):
		return false
	HouseSim.clear_yard(works)
	_add_building(HouseSim.HOUSE, at, turn)
	toast.emit(tr("TOAST_HOUSE_PLACED"))
	building_placed.emit(buildings.size() - 1)
	changed.emit()
	save_requested.emit()
	return true


## Gibt Stämme im Gebäude ab, vom Spieler oder vom Rückewagen. Gibt zurück, wie viele es waren.
func deliver_logs(index: int, from_vehicle := false) -> int:
	if index < 0 or index >= buildings.size():
		return 0
	var building := buildings[index]
	if not FactorySim.takes_logs(building["type"]):
		return 0
	var free: int = FactorySim.input_capacity(building) - building["input"]
	var count := mini(vehicle_load if from_vehicle else carrying, free)
	if count <= 0:
		return 0
	Wood.move(self, "vehicle_load" if from_vehicle else "carrying", building, "input", count)
	changed.emit()
	return count


## Holt Stämme aus einem Lager, so viele wie Platz ist. Gibt zurück, wie viele es waren.
## Was in einem Sägewerk liegt, ist schon zum Sägen eingeplant und bleibt dort.
func take_logs(index: int, onto_vehicle := false) -> int:
	if index < 0 or index >= buildings.size() or (onto_vehicle and not has_vehicle):
		return 0
	var building := buildings[index]
	if building["type"] != "storage":
		return 0
	var free: int = Balance.VEHICLE["capacity"] - vehicle_used() if onto_vehicle else capacity() - carry_used()
	var count := mini(building["input"], free)
	if count <= 0:
		return 0
	Wood.move(building, "input", self, "vehicle_load" if onto_vehicle else "carrying", count)
	changed.emit()
	return count


## Nimmt fertige Bretter mit, so viele wie Platz ist. Gibt zurück, wie viele es waren.
func take_boards(index: int, onto_vehicle := false) -> int:
	if index < 0 or index >= buildings.size():
		return 0
	return _take_output(index, "boards", onto_vehicle) if Balance.BUILDINGS[buildings[index]["type"]].has("boards_out") else 0


## Nimmt fertige Möbel aus der Schreinerei mit, so viele wie Platz ist. Gibt zurück, wie viele es waren.
func take_furniture(index: int, onto_vehicle := false) -> int:
	if index < 0 or index >= buildings.size():
		return 0
	return _take_output(index, "furniture", onto_vehicle) if Balance.BUILDINGS[buildings[index]["type"]].has("furniture_out") else 0


func _take_output(index: int, good: String, onto_vehicle: bool) -> int:
	var place := Cargo.VEHICLE if onto_vehicle else Cargo.HAND
	var free := Cargo.room(self, place, good, Balance.VEHICLE["capacity"] if onto_vehicle else capacity())
	var count := mini(buildings[index]["output"], free)
	if count <= 0:
		return 0
	Wood.move(buildings[index], "output", self, place[good], count)
	changed.emit()
	return count


## Gibt Bretter und Möbel in der Schreinerei oder im Fertighaus-Werk ab. Gibt zurück, wie viele Stücke es waren.
func deliver_goods(index: int, from_vehicle := false) -> int:
	if index < 0 or index >= buildings.size():
		return 0
	var place := Cargo.VEHICLE if from_vehicle else Cargo.HAND
	var moved := 0
	for good: String in ["boards", "furniture"]:
		var count := mini(get(place[good]), FactorySim.room_for(buildings[index], good))
		if count > 0:
			moved += Wood.move(self, place[good], buildings[index], HouseSim.STOCK[good], count)
	if moved > 0:
		changed.emit()
	return moved


## Lässt alle Gebäude weiterarbeiten. Die Hauptszene ruft das in festem Takt auf.
func tick_buildings(seconds: float) -> void:
	_tick_house_sale(seconds)
	var worked := false
	for i in buildings.size():
		if FactorySim.step(buildings[i], seconds) > 0:
			worked = true
			building_worked.emit(i)
	if worked:
		changed.emit()


## Lässt die Seilbahnen weiterlaufen. Die Hauptszene ruft das in jedem Physik-Schritt auf, sonst ruckelte die Ware.
func tick_ropeways(seconds: float) -> void:
	var moved := false
	for building in buildings:
		if building.has("rope"):
			var keep := wanted_wood() if building["type"] == "storage" else {}
			moved = RopewaySim.step(building, buildings, seconds, keep) or moved
	if moved:
		changed.emit()


## Baut eine Seilbahn von diesem Gebäude zum nächsten in der Kette und zieht den Preis ab. Den Weg sucht vorher
## ropeway_mode.gd, leer heißt, dass es keinen gibt.
func build_ropeway(from: int, path: PackedVector2Array) -> bool:
	if from < 0 or from >= buildings.size() or path.size() < 2 or buildings[from].has("rope"):
		return false
	var cost := RopewaySim.price(path)
	if RopewaySim.target(buildings[from], buildings).is_empty() or money < cost:
		return false
	money -= cost
	buildings[from]["rope"] = RopewaySim.create(path)
	# Erst die Ansicht, dann speichert die Hauptszene.
	ropeways_changed.emit()
	bought.emit(Balance.ROPEWAY["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(Balance.ROPEWAY["name"]))
	changed.emit()
	return true


## Reißt die Seilbahn ab, die hier beginnt. Das ganze Geld kommt zurück, die Ware liegt wieder am Start.
func remove_ropeway(from: int) -> bool:
	if from < 0 or from >= buildings.size() or not buildings[from].has("rope"):
		return false
	var refund := RopewaySim.price(RopewaySim.points(buildings[from]["rope"]))
	RopewaySim.take_down(buildings[from])
	money += refund
	ropeways_changed.emit()
	toast.emit(tr("TOAST_ROPEWAY_GONE") % ShopModel.thousands(refund))
	changed.emit()
	save_requested.emit()
	return true


## Fertige Häuser, die keiner behalten will, holt der Tieflader. Er wartet, solange der Holz-LKW am Werk ist, und im
## Hauptmenü, sonst verdiente das Spiel Geld, bevor man es fortsetzt.
func _tick_house_sale(seconds: float) -> void:
	if in_main_menu:
		return
	var yard_taken: bool = has_truck() and truck["stop"] == TruckSim.Stop.HOUSE_WORKS
	for i in buildings.size():
		if buildings[i]["type"] == HouseSim.WORKS and HouseSim.tick_sale(buildings[i], seconds, yard_taken):
			_sell_house(i)


func _sell_house(index: int) -> void:
	var goods := HouseSim.goods(buildings[index])
	var earned := roundi(HouseSim.price(buildings[index]) * price_factor())
	HouseSim.clear_yard(buildings[index])
	houses_sold += 1
	toast.emit(tr("TOAST_HOUSE_SOLD") % ShopModel.thousands(earned))
	house_sold.emit(index, _book(earned, goods, goods["boards"] + goods["furniture"]))
	changed.emit()


## Stellt einen Elf in dieser Hütte ein. Gibt false zurück, wenn Geld oder Platz fehlt.
func hire_elf(index: int) -> bool:
	if index < 0 or index >= buildings.size() or Crew.free_places(buildings[index]) <= 0:
		return false
	if money < Balance.ELF["cost"]:
		return false
	money -= Balance.ELF["cost"]
	buildings[index]["elves"] += 1
	bought.emit(Balance.ELF["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(Balance.ELF["name"]))
	changed.emit()
	return true


func flag_position(hut: int) -> Vector3:
	var spot: Array = buildings[hut]["flag"]
	return Vector3(spot[0], spot[1], spot[2])


## Setzt die Fahne einer Hütte um und damit das Revier ihrer Elfen. Ob der Platz frei ist, prüft der Bau-Umriss.
func move_flag(hut: int, at: Vector3) -> bool:
	if hut < 0 or hut >= buildings.size() or not buildings[hut].has("flag"):
		return false
	buildings[hut]["flag"] = [at.x, at.y, at.z]
	changed.emit()
	return true


## Ein Elf gibt Stämme ab: ins Polter, so viele wie passen, oder ohne Polter an die Zentrale. Gibt zurück, wie viele es
## waren. "kinds" sagt, welche Arten er trägt. Hier gibt es keinen Zahltag, er käme sonst alle paar Sekunden.
func deliver_from_elf(count: int, kinds := {}) -> int:
	var storage := elf_storage()
	var brought := {"logs": count, "logs_kinds": kinds, "boards": 0, "furniture": 0}
	var worth := Wood.value(brought, "logs", "log_price")
	if storage.is_empty():
		money += roundi(Wood.value(brought, "logs", "log_price") * price_factor())
		money += _count_for_order(brought)
	else:
		count = mini(count, FactorySim.input_capacity(storage) - storage["input"])
		Wood.move(brought, "logs", storage, "input", count)
		worth -= Wood.value(brought, "logs", "log_price")
	if count > 0:
		_count_first_wood(worth)
		changed.emit()
	return count


func _count_first_wood(worth: int) -> void:
	if wages_started:
		return
	first_wood += worth
	wages_started = first_wood >= Crew.wages(Crew.count(buildings))


## Das Polter, in das die Elfen liefern, oder ein leeres Dictionary, solange es keins gibt.
func elf_storage() -> Dictionary:
	for building in buildings:
		if building["type"] == "storage":
			return building
	return {}


## Lässt die Lohnuhr weiterlaufen, sobald die Elfen den ersten Lohn verdient haben. Am Zahltag bekommen alle
## Elfen Geld oder, wenn es nicht reicht, keiner. Dann machen alle Pause, und die Uhr steht, bis der Betrag da ist.
func tick_wages(seconds: float) -> void:
	var elves := Crew.count(buildings)
	if elves == 0 or in_main_menu or not wages_started:
		return
	if not elves_paused:
		wage_left -= seconds
	while wage_left <= 0.0:
		var due := Crew.wages(elves)
		if money < due:
			wage_left = 0.0
			if not elves_paused:
				elves_paused = true
				changed.emit()
			return
		elves_paused = false
		money -= due
		wage_left += Balance.ELF["payday"]
		wages_paid.emit(due)
		changed.emit()


func has_truck() -> bool:
	return not truck.is_empty()


## Stellt das Schild für den Ladeplatz auf. Beim ersten Mal kauft das den Holz-LKW, danach ist es nur
## ein Umzug und kostet nichts. Ob der Platz frei ist, prüft vorher der Bau-Umriss.
func place_loading_spot(at: Vector3, turn: float) -> bool:
	if has_truck():
		truck["sign"] = at
		truck["turn"] = turn
		if truck["stop"] == TruckSim.Stop.SIGN:
			TruckSim.send_to(truck, TruckSim.Stop.SIGN)
		changed.emit()
		return true
	var item := Balance.TRUCK
	if money < item["cost"]:
		return false
	money -= item["cost"]
	truck = TruckSim.create(at, turn)
	bought.emit(item["name"])
	toast.emit(tr("TOAST_NEW_ITEM") % tr(item["name"]))
	changed.emit()
	return true


## Lässt den Holz-LKW weiterarbeiten und gibt zurück, was dabei passiert ist (siehe TruckSim.step).
func tick_truck(seconds: float, lying: int, blocked: bool, lying_kind := Wood.PLAIN) -> Array[TruckSim.Event]:
	if not has_truck():
		return []
	var events := TruckSim.step(truck, buildings, seconds, lying, blocked, lying_kind, wanted_wood())
	if events.has(TruckSim.Event.SELL):
		_sell_truck_load()
	if not events.is_empty():
		changed.emit()
	return events


## Stämme verkauft der LKW nur, wenn es kein Sägewerk gibt. Sonst bleiben sie für die nächste Runde drauf.
func _sell_truck_load() -> void:
	_sell(truck, Cargo.TRUCK, {} if TruckSim.sawmill(buildings).is_empty() else Wood.tally(truck, "logs"))


## Setzt alles auf Anfang und würfelt einen neuen Wald.
func new_game() -> void:
	money = 0
	tool_level = 0
	carry_level = 0
	carrying = 0
	hut_level = 0
	has_vehicle = false
	vehicle_load = 0
	vehicle_position = Balance.VEHICLE_START
	vehicle_rotation = 0.0
	driving = false
	near_vehicle = false
	sled_parked = false
	for key in WOOD_KEYS:
		set(key, 0)
		set(key + Wood.SUFFIX, {})
	near_sled = false
	buildings.clear()
	wage_left = Balance.ELF["payday"]
	wages_started = false
	first_wood = 0
	elves_paused = false
	elf_status.clear()
	truck = {}
	machines = {}
	lying.clear()
	order = {}
	orders_done = 0
	career = 0
	wood_sold = false
	houses_sold = 0
	trinkets.clear()
	trinket_trees = {}
	building_hint = ""
	build_mode = false
	felled.clear()
	player_position = START_POSITION
	world_seed = randi()
	changed.emit()


func has_save() -> bool:
	return FileAccess.file_exists(save_path)


func save_game() -> void:
	# Ein Spielstand, den diese Fassung nicht lesen kann (kaputt oder aus einer anderen Fassung),
	# wäre mit dem ersten Speichern für immer weg. Deshalb bleibt er als Kopie daneben liegen.
	if has_save() and not _is_readable(SaveFile.read(save_path)):
		var copy := SaveFile.keep_copy(save_path, UNREADABLE_LABEL)
		if copy != "":
			push_warning("Unlesbarer Spielstand aufgehoben als %s" % copy)
	var data := {
		"version": SAVE_VERSION,
		"money": money,
		"tool_level": tool_level,
		"carry_level": carry_level,
		"carrying": carrying,
		"world_seed": world_seed,
		"felled": felled,
		"player": [player_position.x, player_position.y, player_position.z],
		"hut_level": hut_level,
		"carrying_boards": carrying_boards,
		"vehicle_boards": vehicle_boards,
		"buildings": buildings,
		"wage_left": wage_left,
		"wages_started": wages_started,
		"first_wood": first_wood,
		"elves_paused": elves_paused,
		"truck": TruckSim.to_save(truck),
		"machines": Machines.to_save(machines),
		"lying": lying.map(func(piece: Dictionary) -> Array:
			var at: Vector3 = piece["position"]
			return [snappedf(at.x, 0.01), snappedf(at.y, 0.01), snappedf(at.z, 0.01), snappedf(piece["turn"], 0.01), piece["kind"]]),
		"order": order,
		"orders_done": orders_done,
		"career": career,
		"wood_sold": wood_sold,
		"houses_sold": houses_sold,
		"trinkets": trinkets,
		"has_vehicle": has_vehicle,
		"vehicle_load": vehicle_load,
		"vehicle": [vehicle_position.x, vehicle_position.y, vehicle_position.z, vehicle_rotation],
		"sled_parked": sled_parked,
		"sled_load": sled_load,
		"sled_boards": sled_boards,
		"carrying_furniture": carrying_furniture,
		"vehicle_furniture": vehicle_furniture,
		"sled_furniture": sled_furniture,
		"sled": [sled_position.x, sled_position.y, sled_position.z, sled_rotation],
	}
	for key in WOOD_KEYS:
		data[key + Wood.SUFFIX] = get(key + Wood.SUFFIX)
	SaveFile.write(save_path, data)


## Lädt den Spielstand. Gibt false zurück, wenn es keinen brauchbaren gibt.
func load_game() -> bool:
	if not has_save():
		return false
	var data := SaveFile.read(save_path)
	if not _is_readable(data):
		push_warning("Spielstand ist unlesbar oder veraltet und wird ignoriert.")
		return false
	money = int(data.get("money", 0))
	tool_level = clampi(int(data.get("tool_level", 0)), 0, Balance.TOOLS.size() - 1)
	carry_level = clampi(int(data.get("carry_level", 0)), 0, Balance.CARRY.size() - 1)
	# Steht vor "carrying", weil ein abgestellter Schlitten die Kapazität auf bloße Hände senkt.
	sled_parked = bool(data.get("sled_parked", false)) and has_sled()
	sled_load = clampi(int(data.get("sled_load", 0)), 0, sled_capacity()) if sled_parked else 0
	var board_room := (sled_capacity() - sled_load) * Balance.BOARDS_PER_SLOT
	sled_boards = clampi(int(data.get("sled_boards", 0)), 0, board_room) if sled_parked else 0
	sled_furniture = maxi(0, int(data.get("sled_furniture", 0))) if sled_parked else 0
	carrying_furniture = maxi(0, int(data.get("carrying_furniture", 0)))
	near_sled = false
	carrying = clampi(int(data.get("carrying", 0)), 0, capacity())
	world_seed = int(data.get("world_seed", 0))
	felled.clear()
	for index: Variant in data.get("felled", []):
		felled.append(int(index))
	var spot: Array = data.get("player", [])
	player_position = Vector3(spot[0], spot[1], spot[2]) if spot.size() == 3 else START_POSITION
	# Fehlt der Ort des abgestellten Schlittens, steht er beim Spieler, damit er nicht verloren geht.
	var stand: Array = data.get("sled", [])
	sled_position = Vector3(stand[0], stand[1], stand[2]) if stand.size() == 4 else Vector3(player_position.x, 0.0, player_position.z)
	sled_rotation = float(stand[3]) if stand.size() == 4 else 0.0
	has_vehicle = bool(data.get("has_vehicle", false))
	vehicle_load = clampi(int(data.get("vehicle_load", 0)), 0, Balance.VEHICLE["capacity"]) if has_vehicle else 0
	var parked: Array = data.get("vehicle", [])
	vehicle_position = Vector3(parked[0], parked[1], parked[2]) if parked.size() == 4 else Balance.VEHICLE_START
	vehicle_rotation = float(parked[3]) if parked.size() == 4 else 0.0
	driving = false
	near_vehicle = false
	hut_level = clampi(int(data.get("hut_level", 0)), 0, Balance.HUT_LEVELS.size() - 1)
	carrying_boards = maxi(0, int(data.get("carrying_boards", 0)))
	vehicle_boards = maxi(0, int(data.get("vehicle_boards", 0))) if has_vehicle else 0
	vehicle_furniture = maxi(0, int(data.get("vehicle_furniture", 0))) if has_vehicle else 0
	for key in WOOD_KEYS:
		set(key + Wood.SUFFIX, Wood.from_save(data.get(key + Wood.SUFFIX), get(key)))
	_load_buildings(data.get("buildings", []))
	elf_status.clear()
	elves_paused = bool(data.get("elves_paused", false))
	# Ältere Spielstände kennen den Wert nicht. Dort lief die Uhr ab dem ersten Elf, also läuft sie weiter.
	wages_started = bool(data.get("wages_started", Crew.count(buildings) > 0))
	first_wood = maxi(0, int(data.get("first_wood", 0)))
	# In der Pause steht die Uhr auf null, damit sofort bezahlt wird, wenn das Geld da ist.
	wage_left = 0.0 if elves_paused else clampf(float(data.get("wage_left", Balance.ELF["payday"])), 0.0, Balance.ELF["payday"])
	truck = TruckSim.from_save(data.get("truck", {}))
	machines = Machines.from_save(data.get("machines", {}), buildings)
	_load_lying(data.get("lying", []))
	orders_done = maxi(0, int(data.get("orders_done", 0)))
	order = Orders.from_save(data.get("order"))
	# Steht kein Baum der verlangten Art mehr, könnte den Auftrag niemand mehr erfüllen.
	if order.is_empty() or not ForestPlan.standing(world_seed, felled).has(order["kind"]):
		_new_order()
	houses_sold = maxi(0, int(data.get("houses_sold", 0)))
	# Ältere Spielstände kennen den Wert nicht. Wer Geld oder etwas Gekauftes hat, hat Holz verkauft.
	wood_sold = bool(data.get("wood_sold", money > 0 or tool_level > 0 or carry_level > 0))
	trinkets = Trinkets.from_save(data.get("trinkets", []))
	career = Career.from_save(data.get("career"), self)
	building_hint = ""
	build_mode = false
	changed.emit()
	return true


## Ob diese Fassung des Spiels mit dem Inhalt einer Spielstand-Datei etwas anfangen kann.
func _is_readable(data: Dictionary) -> bool:
	return int(data.get("version", 0)) == SAVE_VERSION


## Übernimmt Gebäude aus dem Spielstand. Kaputte Einträge werden gemeldet und übersprungen.
func _load_buildings(saved: Variant) -> void:
	buildings.clear()
	if not saved is Array:
		return
	for entry: Variant in saved:
		if not entry is Dictionary or not Balance.BUILDINGS.has(entry.get("type", "")):
			push_warning("Unbekanntes Gebäude im Spielstand wird übersprungen.")
			continue
		var recipe: Dictionary = Balance.BUILDINGS[entry["type"]]
		var spot: Variant = entry.get("position", [])
		if not spot is Array or spot.size() != 3:
			push_warning("Gebäude ohne Ort im Spielstand wird übersprungen.")
			continue
		var building := {
			"type": String(entry["type"]),
			"position": [float(spot[0]), float(spot[1]), float(spot[2])],
			"rotation": float(entry.get("rotation", 0.0)),
			"input": 0,
			"output": clampi(int(entry.get("output", 0)), 0, recipe["output_storage"]),
			"progress": clampf(float(entry.get("progress", 0.0)), 0.0, 1.0),
			"level": clampi(int(entry.get("level", 0)), 0, recipe["levels"].size()),
		}
		# Wie viel hineinpasst, hängt an der Stufe, deshalb erst danach.
		building["input"] = clampi(int(entry.get("input", 0)), 0, FactorySim.input_capacity(building))
		for key: String in ["input", "output"]:
			var kinds := Wood.from_save(entry.get(key + Wood.SUFFIX), building[key])
			if not kinds.is_empty():
				building[key + Wood.SUFFIX] = kinds
		if recipe.has("places"):
			building["elves"] = clampi(int(entry.get("elves", 0)), 0, recipe["places"])
			building["flag"] = _load_flag(entry.get("flag"), building)
		if building["type"] == HouseSim.WORKS:
			HouseSim.load_fields(building, entry)
		if entry.has("rope"):
			building["rope"] = RopewaySim.from_save(entry["rope"])
		buildings.append(building)
	_check_ropeways()


## Kaputte Seilbahnen und solche ohne Ziel fallen weg.
func _check_ropeways() -> void:
	for building in buildings:
		if not building.has("rope"):
			continue
		if building["rope"].is_empty():
			building.erase("rope")
		elif RopewaySim.target(building, buildings).is_empty():
			RopewaySim.take_down(building)
		else:
			continue
		push_warning("Seilbahn im Spielstand ist unlesbar oder hat kein Ziel und wird übersprungen.")


## Stämme am Boden. Kaputte Einträge fallen weg, unbekannte Arten zählen als Tanne.
func _load_lying(saved: Variant) -> void:
	lying.clear()
	if not saved is Array:
		return
	for entry: Variant in saved.slice(0, Balance.LYING_MOST):
		if not entry is Array or entry.size() != 5 or not Machines.is_place(entry.slice(0, 3)) or not entry[3] is float:
			continue
		var kind: Variant = entry[4]
		lying.append({
			"position": Vector3(entry[0], entry[1], entry[2]), "turn": entry[3],
			"kind": kind if Balance.TREE_KINDS.has(kind) else Wood.PLAIN,
		})


## Der Ort der Fahne. Fehlt er (älterer Spielstand) oder ist er kaputt, steht sie wie nach dem Bauen an der Hütte.
func _load_flag(saved: Variant, hut: Dictionary) -> Array:
	if saved is Array and saved.size() == 3 \
			and saved.all(func(part: Variant) -> bool: return part is float or part is int):
		return [float(saved[0]), float(saved[1]), float(saved[2])]
	var at := Territory.default_flag(Vector3(hut["position"][0], hut["position"][1], hut["position"][2]), hut["rotation"])
	return [at.x, at.y, at.z]
