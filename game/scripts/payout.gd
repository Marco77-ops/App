class_name Payout
## Zahltag (P3-10, docs/specs/belohnung.md): teilt den Erlös eines Verkaufs in Schritte, die
## nacheinander aufs Konto ticken. Rechnet nur, payout_view.gd zeigt an.


## Die Beträge der einzelnen Schritte. Zusammen ergeben sie genau amount, keiner ist 0.
## Ein Schritt je Stück, aber höchstens Balance.PAYOUT_MAX_STEPS, damit große Fuhren nicht ewig dauern.
static func steps(amount: int, items: int) -> Array[int]:
	var result: Array[int] = []
	if amount <= 0 or items <= 0:
		return result
	var count := mini(mini(items, Balance.PAYOUT_MAX_STEPS), amount)
	for i in count:
		@warning_ignore("integer_division")
		result.append(amount * (i + 1) / count - amount * i / count)
	return result


## Tonhöhe des Schritts mit dieser Nummer (ab 0). Steigt mit jedem Schritt bis zur Obergrenze.
static func pitch(index: int) -> float:
	return minf(1.0 + Balance.PAYOUT_PITCH_STEP * index, Balance.PAYOUT_PITCH_MAX)
