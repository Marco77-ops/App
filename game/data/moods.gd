class_name Moods
## Licht-Stimmungen der Welt: Sonne, Himmel, Umgebungslicht und Nebel.
## Angewendet werden sie von scripts/atmosphere.gd. Welche gilt, steht in DEFAULT.

const DEFAULT := &"abend"

## sun_height: Grad über dem Horizont. sun_turn: Himmelsrichtung der Sonne in Grad.
const PRESETS := {
	&"klar": {
		"name": "Klarer Wintertag",
		"sun_height": 40.0, "sun_turn": -30.0,
		"sun_color": Color(1.0, 0.95, 0.85), "sun_energy": 1.0,
		"sky_top": Color(0.33, 0.52, 0.78), "sky_horizon": Color(0.8, 0.87, 0.94),
		"ambient_color": Color(0.85, 0.9, 1.0), "ambient_energy": 0.6,
		"fog_color": Color(0.8, 0.87, 0.94), "fog_density": 0.006,
	},
	&"abend": {
		"name": "Goldene Abendsonne",
		"sun_height": 11.0, "sun_turn": -55.0,
		"sun_color": Color(1.0, 0.68, 0.42), "sun_energy": 1.5,
		"sky_top": Color(0.27, 0.36, 0.63), "sky_horizon": Color(1.0, 0.72, 0.52),
		"ambient_color": Color(0.72, 0.7, 0.95), "ambient_energy": 0.55,
		"fog_color": Color(0.98, 0.76, 0.62), "fog_density": 0.009,
	},
	&"daemmerung": {
		"name": "Blaue Stunde",
		"sun_height": 24.0, "sun_turn": 35.0,
		"sun_color": Color(0.62, 0.72, 1.0), "sun_energy": 0.55,
		"sky_top": Color(0.05, 0.08, 0.2), "sky_horizon": Color(0.3, 0.36, 0.56),
		"ambient_color": Color(0.42, 0.52, 0.85), "ambient_energy": 0.6,
		"fog_color": Color(0.22, 0.28, 0.45), "fog_density": 0.012,
	},
}
