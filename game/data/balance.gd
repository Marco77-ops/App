class_name Balance
## Alle Spielzahlen an einem Ort: Preise, Schaden, Tempo, Kapazitäten.
## Wer an der Balance dreht, ändert nur diese Datei. Der Balance-Test
## (tests/unit/test_balance.gd) prüft danach, ob die Zeitziele aus
## docs/specs/balance-anfang.md noch stimmen.

## Verkaufspreis eines Tannenstamms in Euro. Die übrigen Arten stehen in TREE_KINDS.
const LOG_PRICE := 5
## So viele Stämme liefert eine gefällte Tanne.
const LOGS_PER_TREE := 3
## Lebenspunkte einer Tanne.
const TREE_HP := 60.0

## Verkaufspreis eines Tannenbretts in Euro und wie viele Bretter so viel Platz brauchen wie ein Stamm.
const BOARD_PRICE := 3
const BOARDS_PER_SLOT := 4
## So viel Platz braucht ein Möbelstück, gezählt in Stämmen. Seine acht Bretter brauchen genauso viel.
const SLOTS_PER_FURNITURE := 2

## Baumarten (docs/specs/baumarten.md), von der Mitte nach außen. Alle Zahlen dürfen sich ändern, Spielstände bleiben
## gültig. "hp" ist die Härte, "logs" die Stämme je Baum, die Preise gelten je Stamm und je Brett. "from" ist der Abstand
## zur Mitte in Metern, ab dem die Art die häufigste ist, "stray" ihr Gewicht unter den Bäumen, die überall stehen.
## Ab der Werkzeugstufe "order_from" darf ein Auftrag die Art verlangen. "furniture" ist, was die Schreinerei daraus baut,
## es bringt doppelt so viel wie die Bretter, die drinstecken.
const TREE_KINDS := {
	"fir": {
		"name": "TREE_FIR", "hp": TREE_HP, "logs": LOGS_PER_TREE, "log_price": LOG_PRICE, "board_price": BOARD_PRICE,
		"from": 0.0, "stray": 4.0, "order_from": 1,
		"furniture": "FURNITURE_HORSE", "furniture_price": 48,
	},
	"birch": {
		"name": "TREE_BIRCH", "hp": 90.0, "logs": 3, "log_price": 8, "board_price": 5, "from": 72.0, "stray": 4.0,
		"order_from": 1,
		"furniture": "FURNITURE_CHAIR", "furniture_price": 80,
	},
	"pine": {
		"name": "TREE_PINE", "hp": 150.0, "logs": 6, "log_price": 6, "board_price": 4, "from": 97.0, "stray": 3.0,
		"order_from": 1,
		"furniture": "FURNITURE_CUPBOARD", "furniture_price": 64,
	},
	"oak": {
		"name": "TREE_OAK", "hp": 480.0, "logs": 4, "log_price": 25, "board_price": 15, "from": 120.0, "stray": 1.0,
		"order_from": 2,
		"furniture": "FURNITURE_TABLE", "furniture_price": 240,
	},
}
## Wie weich die Gegenden ineinander übergehen: Um bis zu so viele Meter schlängelt sich die Grenze, um bis zu so viele
## verwischt sie von Baum zu Baum, und dieser Anteil der Bäume kümmert sich gar nicht um die Gegend.
const KIND_WOBBLE := 12.0
const KIND_BLUR := 9.0
const KIND_STRAYS := 0.2

## Aufträge an der Zentrale (docs/specs/auftraege.md): ab welcher Werkzeugstufe es sie gibt, wie viele Stämme der erste,
## zweite, dritte ... verlangt, wie hoch der Bonus ist (1.0 heißt: noch einmal der rohe Wert der Stämme) und wievielmal so
## viel von der Art noch im Wald stehen muss.
const ORDER_FROM_TOOL := 1
const ORDER_SIZES: Array[int] = [6, 12, 20, 30, 45, 60]
const ORDER_BONUS := 1.0
const ORDER_RESERVE := 2

## Beförderungen (docs/specs/befoerderungen.md). "bonus" ist die Prämie beim Antritt der Stelle, "tasks" sind die Aufgaben
## bis zur nächsten. "what" sagt, was gezählt wird (siehe sim/career.gd), "count", wie viel davon verlangt ist: bei Werkzeug
## und Schlitten die Stufe.
const CAREER: Array[Dictionary] = [
	{"name": "CAREER_INTERN", "bonus": 0, "tasks": [
		{"text": "CAREER_TASK_FIRST_TREE", "what": "felled", "count": 1},
		{"text": "CAREER_TASK_SELL", "what": "sold", "count": 1},
	]},
	{"name": "CAREER_HELPER", "bonus": 0, "tasks": [
		{"text": "CAREER_TASK_SAW", "what": "tool", "count": 1},
		{"text": "CAREER_TASK_SLED", "what": "carry", "count": 1},
		{"text": "CAREER_TASK_TREES", "what": "felled", "count": 25, "numbers": true},
	]},
	{"name": "CAREER_SKILLED", "bonus": 0, "tasks": [
		{"text": "CAREER_TASK_AXE", "what": "tool", "count": 2},
		{"text": "CAREER_TASK_CHAINSAW", "what": "tool", "count": 3},
		{"text": "CAREER_TASK_VEHICLE", "what": "vehicle", "count": 1},
	]},
	{"name": "CAREER_FOREMAN", "bonus": 250, "tasks": [
		{"text": "CAREER_TASK_SAWMILL", "what": "building", "type": "sawmill", "count": 1},
		{"text": "CAREER_TASK_STORAGE", "what": "building", "type": "storage", "count": 1},
		{"text": "CAREER_TASK_ELF", "what": "elf", "count": 1},
	]},
	{"name": "CAREER_LEAD", "bonus": 500, "tasks": [
		{"text": "CAREER_TASK_TRUCK", "what": "truck", "count": 1},
		{"text": "CAREER_TASK_TREES", "what": "felled", "count": 500, "numbers": true},
	]},
	{"name": "CAREER_MANAGER", "bonus": 1000, "tasks": [
		{"text": "CAREER_TASK_CARPENTRY", "what": "building", "type": "carpentry", "count": 1},
		{"text": "CAREER_TASK_HOUSE", "what": "house", "count": 1},
	]},
	{"name": "CAREER_BOARD", "bonus": 2000, "tasks": [
		{"text": "CAREER_TASK_ALL_TREES", "what": "felled", "count": TREE_COUNT, "numbers": true},
	]},
]
## So lange bleibt die Tafel einer Beförderung stehen, in Sekunden.
const PROMOTION_SECONDS := 4.0

## Wald: Anzahl der Bäume, Kantenlänge der Welt in Metern, freie Lichtung um die Zentrale
## und Mindestabstand zwischen zwei Bäumen (docs/specs/grosser-wald.md).
const TREE_COUNT := 2000
const WORLD_SIZE := 280.0
## Der innere Wald, so groß wie die ganze Welt vor P4-11. Alte Spielstände hängen daran, deshalb diese
## beiden Zahlen nicht ändern. Alle übrigen Bäume stehen außen herum.
const CORE_TREE_COUNT := 380
const CORE_SIZE := 150.0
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

## Belohnung für alle Sammelobjekte (docs/specs/sammelobjekte.md). Steht nicht bei TOOLS, weil man sie nicht kaufen kann.
const GOLD_FILE := {"name": "TOOL_GOLD_FILE", "damage": 1000.0, "rate": 3.0, "cost": 0, "style": "gold_file"}

## Sammelobjekte: "first" ist der Abstand des ersten Stücks zur Mitte, die übrigen hängen von "from" bis "to". Bis
## "sparkle_range" funkeln sie, ab "jingle_range" klingeln sie, ab "pickup" hebt man sie auf. Alles in Metern.
const TRINKETS := {
	"first": 19.0, "from": 40.0, "to": 130.0, "sparkle_range": 45.0, "jingle_range": 22.0, "pickup": 2.0,
	"panel_seconds": 3.0,
}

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
	# Kran: Umkreis in Metern, Sekunden je Stamm und bis zu welchem Tempo der Wagen als stehend gilt.
	"crane_reach": 7.0, "crane_seconds": 0.5, "crane_max_speed": 0.5,
}
## Hier steht der Rückewagen nach dem Kauf, links neben der Zentrale.
const VEHICLE_START := Vector3(-10.0, 0.0, 2.0)

## Harvester (docs/specs/maschinen.md). Fahrwerte wie beim Rückewagen. "reach" ist die Reichweite des Krans in Metern, "aim"
## der Winkel neben der Blickrichtung in Grad, in dem noch ein Baum gewählt wird.
const HARVESTER := {
	"name": "VEHICLE_HARVESTER", "cost": 12000, "start": Vector3(-7.5, 0.0, -6.0),
	"speed": 9.0, "reverse_speed": 4.0, "acceleration": 6.0, "brake": 16.0, "turn": 70.0,
	"reach": 10.0, "aim": 25.0,
	# Sekunden: greifen, eine Tanne durchsägen (hartes Holz dauert länger), kippen, entasten je Stamm.
	"grab_seconds": 0.4, "saw_seconds": 0.4, "tip_seconds": 0.6, "limb_seconds": 0.25,
	# So viele Stämme liegen auf einem Bündel.
	"bundle": 20,
	# Mit einem Elf am Steuer: Meter pro Sekunde, Sekunden Pause nach jedem Baum, und wie lange er auf jemanden im Weg wartet.
	"elf_speed": 3.0, "elf_pause": 4.0, "elf_patience": 3.0,
}
## Skidder. Was er kann und wofür er gut ist, hängt nur an diesen Zahlen (E34 ist vorläufig). "grab_reach" gilt ab dem
## Greifer am Heck, "storage_reach" ab der Mitte der Maschine bis zur Mitte des Polters.
const SKIDDER := {
	"name": "VEHICLE_SKIDDER", "cost": 5000, "start": Vector3(7.5, 0.0, -6.0), "capacity": 20,
	"speed": 10.0, "loaded_speed": 7.0, "reverse_speed": 4.0, "acceleration": 7.0, "brake": 16.0, "turn": 80.0,
	"grab_reach": 5.0, "grab_seconds": 2.0, "drop_seconds": 1.0, "storage_reach": 11.0,
}
## Alle Maschinen unter dem Namen, unter dem sie im Spielstand stehen.
const MACHINES := {"harvester": HARVESTER, "skidder": SKIDDER}
## So viele Stämme am Boden merkt sich der Spielstand höchstens.
const LYING_MOST := 600

## Holz-LKW mit festem Ladeplatz (docs/specs/holz-lkw.md). "logs", "boards" und "furniture" sind getrennte Plätze.
const TRUCK := {
	"name": "VEHICLE_TRUCK", "cost": 3500, "logs": 60, "boards": 240, "furniture": 12,
	# Meter pro Sekunde, Meter pro Sekunde im Quadrat, Grad pro Sekunde.
	"speed": 7.0, "acceleration": 3.0, "turn": 80.0,
	# Sekunden je Stamm beim Laden und beim Tausch am Sägewerk, Sekunden für den Verkauf, und wie
	# lange er am Ladeplatz auf den nächsten Stamm wartet, bevor er mit dem losfährt, was er hat.
	"load_seconds": 0.5, "trade_seconds": 0.25, "sell_seconds": 2.0, "patience": 10.0,
	# So lange wartet er auf jemanden, der ihm im Weg steht. Danach sucht er einen Weg um ihn herum.
	"detour_seconds": 3.0,
	# So weit vom Ladeplatz darf das Polter stehen und dürfen Stämme am Boden liegen, in Metern.
	"storage_reach": 18.0, "ground_reach": 8.0,
}
## Hier hält der LKW an der Zentrale, rechts neben dem gelben Ring.
const TRUCK_HUT_STOP := Vector3(11.0, 0.0, 2.0)
## Mindestabstand des Ladeplatzes zu Gebäuden und des Schilds zu Bäumen, in Metern.
const TRUCK_DISTANCE_BUILDING := 9.0
const TRUCK_SIGN_DISTANCE_TREE := 2.0

## Gebäude als Rezepte: Stämme rein, Bretter raus, Dauer pro Durchgang in Sekunden.
## Ein Stamm (5 €) wird im Sägewerk zu 4 Brettern (12 €).
## Ausbauen kostet neben Geld auch Stämme einer Art, "wood" und "wood_count" (docs/specs/ausbau-holz.md).
## Ohne "logs_in" ist es ein Lager: Stämme liegen nur darin (Polter, docs/specs/lager.md).
const BUILDINGS := {
	"sawmill": {
		"name": "BUILDING_SAWMILL", "cost": 800,
		"logs_in": 1, "boards_out": 4, "seconds": 4.0,
		"input_storage": 60, "output_storage": 240,
		# Ausbaustufen: Jede sägt schneller als die davor.
		"levels": [
			{"cost": 600, "wood": "pine", "wood_count": 30, "seconds": 2.5},
			{"cost": 2500, "wood": "oak", "wood_count": 30, "seconds": 1.5},
			# Damit sich die Seilbahnen lohnen. Ohne diese Stufe bremst ab etwa 40 Stämmen je Minute die Säge.
			{"cost": 6000, "wood": "birch", "wood_count": 30, "seconds": 0.75},
		],
	},
	"storage": {
		"name": "BUILDING_STORAGE", "cost": 600,
		"input_storage": 120, "output_storage": 0,
		# Ausbaustufen: Jede hat mehr Plätze als die davor.
		"levels": [
			{"cost": 400, "wood": "birch", "wood_count": 20, "input_storage": 240},
			{"cost": 1500, "wood": "pine", "wood_count": 30, "input_storage": 480},
		],
	},
	# Unterkunft für Elfen (docs/specs/elfenhuette.md): "places" Elfen je Hütte, höchstens "most" Hütten.
	"elf_hut": {
		"name": "BUILDING_ELF_HUT", "cost": 1000, "places": 4, "most": 3,
		"input_storage": 0, "output_storage": 0, "levels": [],
	},
	# Schreinerei (docs/specs/schreinerei.md): so viele Bretter einer Art werden ein Möbelstück.
	"carpentry": {
		"name": "BUILDING_CARPENTRY", "cost": 3000, "most": 1,
		"boards_in": 8, "furniture_out": 1, "seconds": 10.0,
		"input_storage": 64, "output_storage": 12, "levels": [],
	},
	# Fertighaus-Werk: Die Abschnitte kommen der Reihe nach dran, "good" ist, was darin verbaut wird. Ein fertiges Haus wird
	# nach "sell_seconds" verkauft, davon ist der Tieflader die letzten "pickup_seconds" da. Es bringt "value_factor" mal
	# so viel wie das, was drinsteckt. Es braucht mehr Platz als andere Gebäude: "spots" sind die Punkte vom Gebäude aus
	# (x, z), an denen frei sein muss, zwei an der Halle, zwei am Hof und einer an der Ausfahrt.
	"house_works": {
		"name": "BUILDING_HOUSE_WORKS", "cost": 10000, "most": 1,
		"stages": [
			{"good": "boards", "count": 15, "seconds": 15.0},
			{"good": "boards", "count": 21, "seconds": 20.0},
			{"good": "boards", "count": 24, "seconds": 15.0},
			{"good": "furniture", "count": 4, "seconds": 10.0},
		],
		"sell_seconds": 10.0, "pickup_seconds": 6.0, "value_factor": 2,
		"spots": [Vector2(-2.5, -3.4), Vector2(2.5, -3.4), Vector2(-2.5, 3.8), Vector2(2.5, 3.8), Vector2(0.0, 10.0)],
		"input_storage": 120, "furniture_storage": 8, "output_storage": 0, "levels": [],
	},
	# Ein behaltenes Fertighaus. Ohne "cost" gibt es das nicht zu kaufen.
	"elf_house": {
		"name": "BUILDING_ELF_HOUSE", "places": 4, "most": 3,
		"input_storage": 0, "output_storage": 0, "levels": [],
	},
}
## Seilbahn zwischen zwei Gebäuden (docs/specs/foerderstrecken.md). "cost" gilt je Meter. Meter pro Sekunde, Meter von Haken
## zu Haken und was an einem hängt: bis zu 90 Stämme, 360 Bretter oder 30 Möbelstücke in der Minute.
const ROPEWAY := {
	"name": "BUILDING_ROPEWAY", "cost": 50, "speed": 3.0, "spacing": 6.0,
	"load": {"logs": 3, "boards": 12, "furniture": 1},
	# So viele Bretter lässt der LKW im Sägewerk liegen, wenn dort eine Seilbahn wegführt.
	"reserve": 60,
	# So weit stehen Masten höchstens auseinander, und so weit bleiben neue Gebäude mit ihrer Mitte weg, in Metern.
	"mast_distance": 13.0, "building_distance": 8.0,
}
## Elfen: Preis fürs Einstellen, Lohn je Elf und Zahltag, Sekunden zwischen zwei Zahltagen.
const ELF := {"name": "CREW_ELF", "cost": 300, "wage": 10, "payday": 60.0}
## Arbeit der Elfen (docs/specs/elfen.md): Radius des Reviers um die Fahne in Metern, Gehen in Metern pro Sekunde,
## Stämme je Weg, Sekunden für eine Tanne (härtere Bäume dauern länger), für einen Schlag und zum Aufheben eines Stamms.
const ELF_WORK := {
	"radius": 20.0, "speed": 3.0, "carry": 3, "fell_seconds": 18.0, "hit_seconds": 1.2, "pick_seconds": 0.5,
	# So weit rollen Stämme über den Rand des Reviers, und so weit geht, wer schon Holz trägt, noch für einen mehr.
	"log_reach": 8.0,
}
## Mindestabstände eines Bauplatzes in Metern: zu stehenden Bäumen, zu anderen Gebäuden
## und zur Zentrale.
const BUILD_DISTANCE_TREE := 5.0
const BUILD_DISTANCE_BUILDING := 12.0
const BUILD_DISTANCE_HUT := 14.0

## Goldene Tanne: ein seltener Fund mit Sofort-Bonus. Jede Tanne im Wald ist mit dieser Chance
## golden, egal wo sie steht. Bei 2.000 Bäumen sind das im Schnitt etwa sechzig.
const GOLD_TREE_CHANCE := 0.03
const GOLD_TREE_BONUS := 50

## Zahltag: Beim Verkauf tickt der Erlös in Schritten aufs Konto (docs/specs/belohnung.md).
## Höchstens so viele Schritte je Verkauf, so viele Sekunden dazwischen, und je Schritt wird der
## Ton um diesen Anteil höher, bis zur Obergrenze. Mit PAYOUT_MAX_STEPS = 1 ist der Zahltag aus.
const PAYOUT_MAX_STEPS := 12
const PAYOUT_STEP_SECONDS := 0.1
const PAYOUT_PITCH_STEP := 0.06
const PAYOUT_PITCH_MAX := 2.0

## Übersicht (docs/specs/uebersicht.md): So viele Sekunden muss etwas stehen, bevor eine Meldung kommt, und
## näher als so viele Meter braucht es keinen Pfeil mehr.
const ALERT_DELAY := 3.0
const ALERT_NEAR := 8.0

## Ausbaustufen der Zentrale: Jede Stufe zahlt beim Verkauf mehr für Stämme und Bretter.
const HUT_LEVELS: Array[Dictionary] = [
	{"cost": 0, "price_factor": 1.0},
	{"cost": 500, "price_factor": 1.2},
	{"cost": 2000, "wood": "birch", "wood_count": 20, "price_factor": 1.5},
	{"cost": 6000, "wood": "oak", "wood_count": 30, "price_factor": 2.0},
]


## Sekunden, die ein Werkzeug für eine Tanne braucht.
static func seconds_per_tree(tool_level: int) -> float:
	var tool: Dictionary = TOOLS[tool_level]
	return TREE_HP / (tool["damage"] * tool["rate"])
