class_name Economy
extends RefCounted
## Prices, waste rolls, and starting balances. Data-driven values come from JSON.


static func starting_gold() -> int:
	return 50


static func sale_price(base_price: int, quality: String) -> int:
	var raw := float(base_price) * Quality.multiplier(quality)
	return maxi(1, int(round(raw)))


static func reputation_gain(quality: String) -> int:
	match quality:
		Quality.IYI:
			return 1
		Quality.MUKEMMEL:
			return 2
		Quality.KOTU:
			return 0
		_:
			return 0


## Kötü işte fire ihtimali. İyi/mükemmel işte fire yok.
static func rolled_waste(quality: String, waste_chance: float, rng: RandomNumberGenerator) -> bool:
	if quality != Quality.KOTU:
		return false
	return rng.randf() < waste_chance
