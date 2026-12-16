extends GutTest
## Balance-Test: rechnet den Spielanfang nur mit Zahlen durch und prüft die Zeitziele
## aus docs/specs/balance-anfang.md. Schlägt er fehl, hat jemand an data/balance.gd gedreht
## und der Anfang ist schneller oder zäher geworden als vereinbart.

## Annahmen über das Spielen von Hand, gemessen wird hier nichts.
const PICKUP_SECONDS_PER_TREE := 5.0
const WALK_SECONDS_PER_TRIP := 7.0
## Reihenfolge, in der ein typischer Spieler kauft: [Art, Stufe].
const PURCHASES := [["tool", 1], ["carry", 1], ["tool", 2], ["carry", 2], ["tool", 3]]


## Spielt den Anfang durch. Gibt zu jedem Kauf zurück, nach wie vielen Minuten er möglich ist,
## und unter "trees", wie viele Bäume bis zum letzten Kauf gefällt wurden.
func _simulate() -> Dictionary:
	var result := {}
	var seconds := 0.0
	var money := 0
	var trees := 0
	var tool_level := 0
	var carry_level := 0
	for purchase: Array in PURCHASES:
		var is_tool: bool = purchase[0] == "tool"
		var item: Dictionary = Balance.TOOLS[purchase[1]] if is_tool else Balance.CARRY[purchase[1]]
		while money < item["cost"]:
			# Eine Runde: so viele Bäume fällen, wie man tragen kann, dann zur Zentrale.
			var trees_per_trip: int = maxi(1, Balance.CARRY[carry_level]["capacity"] / Balance.LOGS_PER_TREE)
			seconds += trees_per_trip * (Balance.seconds_per_tree(tool_level) + PICKUP_SECONDS_PER_TREE)
			seconds += WALK_SECONDS_PER_TRIP
			money += trees_per_trip * Balance.LOGS_PER_TREE * Balance.LOG_PRICE
			trees += trees_per_trip
		money -= item["cost"]
		if is_tool:
			tool_level = purchase[1]
		else:
			carry_level = purchase[1]
		result[item["name"]] = seconds / 60.0
	result["trees"] = trees
	return result


func test_nail_file_is_real_work() -> void:
	assert_between(Balance.seconds_per_tree(0), 12.0, 18.0, "Ein Baum mit der Nagelfeile dauert 12 bis 18 Sekunden")


func test_first_reward_comes_before_players_give_up() -> void:
	assert_between(_simulate()["TOOL_SAW"], 1.5, 3.0, "Handsäge nach 1,5 bis 3 Minuten")


func test_sled_follows_soon() -> void:
	assert_between(_simulate()["CARRY_SLED"], 3.0, 6.0, "Rodelschlitten nach 3 bis 6 Minuten")


func test_axe_within_about_ten_minutes() -> void:
	assert_between(_simulate()["TOOL_AXE"], 7.0, 11.0, "Axt nach 7 bis 11 Minuten")


func test_everything_bought_within_first_session() -> void:
	assert_between(_simulate()["TOOL_CHAINSAW"], 25.0, 45.0, "Kettensäge nach 25 bis 45 Minuten")


func test_forest_outlasts_the_shop() -> void:
	# Nach dem letzten Kauf soll mindestens ein Drittel des Waldes (380 Bäume) noch stehen.
	assert_lt(_simulate()["trees"], 250, "Alles gekauft, bevor der Wald weg ist")


func test_each_tool_is_faster_than_the_one_before() -> void:
	for i in range(1, Balance.TOOLS.size()):
		assert_lt(Balance.seconds_per_tree(i), Balance.seconds_per_tree(i - 1))
