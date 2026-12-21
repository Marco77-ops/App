class_name Waypoint
## Rechnet aus, wo der Pfeil zu einem Ort in der Welt auf dem Bildschirm steht (P4-05,
## docs/specs/uebersicht.md). Gemalt wird er in alert_view.gd.

## Abstand des Pfeils zum Rand. Unten und oben mehr, dort stehen Hinweise und Meldungen.
const MARGIN := Vector2(60.0, 110.0)


## "projected" ist der Ort auf dem Bildschirm laut Kamera, "side" seine Lage neben der Kamera (rechts ist
## positiv). "keep_clear" bleibt frei. Gibt "spot" und "direction" zurück, die Richtung, in die er zeigt.
static func place(projected: Vector2, behind: bool, side: float, view: Vector2, keep_clear: Rect2) -> Dictionary:
	var center := view / 2.0
	var offset := projected - center
	if behind:
		# Hinter der Kamera ist die Projektion gespiegelt. Wichtig ist nur, wohin man sich drehen muss.
		offset = Vector2(view.x if side >= 0.0 else -view.x, 0.0)
	# In einem sehr kleinen Fenster bliebe sonst neben dem Rand nichts übrig.
	var limit := (center - MARGIN).max(center * 0.25)
	var shrink := minf(1.0, minf(limit.x / maxf(absf(offset.x), 1.0), limit.y / maxf(absf(offset.y), 1.0)))
	var spot := center + offset * shrink
	if keep_clear.has_point(spot):
		spot.y = keep_clear.end.y
	elif shrink >= 1.0:
		return {"spot": spot, "direction": Vector2.DOWN}
	return {"spot": spot, "direction": (center + offset - spot).normalized()}
