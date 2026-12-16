class_name Balance
## Alle Spielzahlen an einem Ort: Preise, Schaden, Tempo, Kapazitäten.
## Wer an der Balance dreht, ändert nur diese Datei. Der Balance-Test
## (tests/unit/test_balance.gd) prüft danach, ob die Zeitziele aus
## docs/specs/balance-anfang.md noch stimmen.

## Verkaufspreis eines Stamms in Euro.
const LOG_PRICE := 5
## So viele Stämme liefert ein gefällter Baum.
const LOGS_PER_TREE := 3
## Lebenspunkte eines Baums.
const TREE_HP := 60.0

## Wald: Anzahl der Bäume, Kantenlänge der Welt in Metern, freie Lichtung um die Zentrale
## und Mindestabstand zwischen zwei Bäumen. Gemessen läuft die Darstellung auch mit
## 2.000 Bäumen auf 340 Metern flüssig (siehe docs/PLAN.md, P2-10).
const TREE_COUNT := 380
const WORLD_SIZE := 150.0
const CLEARING_RADIUS := 13.0
const MIN_TREE_DISTANCE := 2.3

## Werkzeuge: Schaden pro Schlag und Schläge pro Sekunde.
## "name" ist ein Schlüssel aus data/texte.csv, angezeigt wird die Übersetzung.
## "style" bestimmt Aussehen, Animation und Ton (siehe tool_view.gd und sfx.gd).
const TOOLS: Array[Dictionary] = [
	{"name": "TOOL_FILE", "damage": 1.0, "rate": 4.0, "cost": 0, "style": "file"},
	{"name": "TOOL_SAW", "damage": 3.0, "rate": 3.0, "cost": 60, "style": "saw"},
	{"name": "TOOL_AXE", "damage": 10.0, "rate": 1.5, "cost": 350, "style": "axe"},
	{"name": "TOOL_CHAINSAW", "damage": 6.0, "rate": 10.0, "cost": 1500, "style": "chainsaw"},
]

## Tragekapazität: wie viele Stämme man gleichzeitig schleppen kann.
const CARRY: Array[Dictionary] = [
	{"name": "CARRY_HANDS", "capacity": 3, "cost": 0},
	{"name": "CARRY_SLED", "capacity": 10, "cost": 120},
	{"name": "CARRY_BIG_SLED", "capacity": 30, "cost": 700},
]

## Rückewagen, das erste Fahrzeug. Tempo in Metern pro Sekunde, zum Vergleich: Rennen sind 9,5.
## "turn" ist die Lenkung in Grad pro Sekunde bei voller Fahrt.
const VEHICLE := {
	"name": "VEHICLE_FORWARDER", "cost": 2500, "capacity": 60,
	"speed": 15.0, "reverse_speed": 4.0, "acceleration": 7.0, "brake": 16.0, "turn": 75.0,
}
## Hier steht der Rückewagen nach dem Kauf, links neben der Zentrale.
const VEHICLE_START := Vector3(-10.0, 0.0, 2.0)

## Verkaufspreis eines Bretts in Euro und wie viele Bretter so viel Platz brauchen wie ein Stamm.
const BOARD_PRICE := 3
const BOARDS_PER_SLOT := 4

## Gebäude als Rezepte: Stämme rein, Bretter raus, Dauer pro Durchgang in Sekunden.
## Ein Stamm (5 €) wird im Sägewerk zu 4 Brettern (12 €).
const BUILDINGS := {
	"sawmill": {
		"name": "BUILDING_SAWMILL", "cost": 800,
		"logs_in": 1, "boards_out": 4, "seconds": 4.0,
		"input_storage": 60, "output_storage": 240,
	},
}
## Mindestabstände eines Bauplatzes in Metern: zu stehenden Bäumen, zu anderen Gebäuden
## und zur Zentrale.
const BUILD_DISTANCE_TREE := 5.0
const BUILD_DISTANCE_BUILDING := 12.0
const BUILD_DISTANCE_HUT := 14.0

## Goldene Tanne: ein seltener Fund mit Sofort-Bonus. Bis GOLD_TREE_START_DISTANCE Meter um die
## Zentrale gibt es keine, zum Rand der Welt steigt die Chance bis GOLD_TREE_MAX_CHANCE.
## So lohnt es sich, tief in den Wald zu gehen. Im Schnitt stehen etwa zehn im Wald.
const GOLD_TREE_MAX_CHANCE := 0.08
const GOLD_TREE_START_DISTANCE := 25.0
const GOLD_TREE_BONUS := 50


## Chance, dass eine Tanne in dieser Entfernung zur Zentrale golden ist.
static func gold_chance(distance: float) -> float:
	var edge := WORLD_SIZE / 2.0
	var depth := clampf((distance - GOLD_TREE_START_DISTANCE) / (edge - GOLD_TREE_START_DISTANCE), 0.0, 1.0)
	return depth * GOLD_TREE_MAX_CHANCE


## Sekunden, die ein Werkzeug für einen Baum braucht.
static func seconds_per_tree(tool_level: int) -> float:
	var tool: Dictionary = TOOLS[tool_level]
	return TREE_HP / (tool["damage"] * tool["rate"])
