class_name Quality
extends RefCounted
## Pure scoring for the heat + rhythm forge minigame.

const KOTU := "kotu"
const NORMAL := "normal"
const IYI := "iyi"
const MUKEMMEL := "mukemmel"

const LABELS := {
	KOTU: "Kötü",
	NORMAL: "Normal",
	IYI: "İyi",
	MUKEMMEL: "Mükemmel",
}

const MULTIPLIERS := {
	KOTU: 0.5,
	NORMAL: 1.0,
	IYI: 1.25,
	MUKEMMEL: 1.6,
}

const ORDER := [KOTU, NORMAL, IYI, MUKEMMEL]


static func clamp_quality(quality: String, max_quality: String) -> String:
	var cap := ORDER.find(max_quality)
	var q := ORDER.find(quality)
	if cap < 0:
		cap = ORDER.find(IYI)
	if q < 0:
		return NORMAL
	if q > cap:
		return ORDER[cap]
	return quality


static func from_average(avg: float, max_quality: String = IYI) -> String:
	var raw := KOTU
	if avg >= 0.90:
		raw = MUKEMMEL
	elif avg >= 0.65:
		raw = IYI
	elif avg >= 0.35:
		raw = NORMAL
	return clamp_quality(raw, max_quality)


static func multiplier(quality: String) -> float:
	return float(MULTIPLIERS.get(quality, 1.0))


static func label(quality: String) -> String:
	return String(LABELS.get(quality, quality))


## timing_pos is 0..1 on the rhythm bar. Center of the window is 0.5.
## Returns a dictionary: {timing, heat, score, in_window, in_sweet, note}
static func score_hit(timing_pos: float, heat: float, window: float, sweet: Array) -> Dictionary:
	var half := maxf(window * 0.5, 0.001)
	var dist := absf(timing_pos - 0.5)
	var in_window := dist <= half
	var timing := 0.0
	if in_window:
		timing = 1.0 - (dist / half) * 0.55
	else:
		# Near miss still gives a little; far miss is close to zero.
		timing = clampf(1.0 - dist / (half + 0.22), 0.0, 0.45)

	var sweet_lo := 0.55
	var sweet_hi := 0.85
	if sweet.size() >= 2:
		sweet_lo = float(sweet[0])
		sweet_hi = float(sweet[1])
	var in_sweet := heat >= sweet_lo and heat <= sweet_hi
	var heat_factor := 0.0
	if in_sweet:
		heat_factor = 1.0
	elif heat < sweet_lo:
		# Too cold
		heat_factor = clampf(heat / maxf(sweet_lo, 0.001), 0.15, 0.85)
	else:
		# Overheated — falls off toward 1.0
		var over := (heat - sweet_hi) / maxf(1.0 - sweet_hi, 0.001)
		heat_factor = clampf(1.0 - over, 0.15, 0.85)

	var score := clampf(timing * heat_factor, 0.0, 1.0)
	var note := "İsabet"
	if not in_window and timing_pos < 0.5:
		note = "Erken"
	elif not in_window:
		note = "Geç"
	elif not in_sweet and heat < sweet_lo:
		note = "Soğuk"
	elif not in_sweet:
		note = "Fazla kızgın"
	elif score >= 0.9:
		note = "Tam isabet"
	return {
		"timing": timing,
		"heat": heat_factor,
		"score": score,
		"in_window": in_window,
		"in_sweet": in_sweet,
		"note": note,
	}
