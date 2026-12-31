extends RefCounted
class_name WorldRules

const WATER_LEVELS: Array[float] = [0.20, 0.30, 0.40]

static func hex_distance(q: int, r: int) -> int:
	return maxi(absi(q), maxi(absi(r), absi(q + r)))

static func land_noise(q: int, r: int, seed_value: int) -> float:
	var s := float(seed_value)
	return sin(float(q) * 0.67 + s * 0.013) + cos(float(r) * 0.53 - s * 0.009) + sin(float(q + r) * 0.39 + s * 0.007)

static func detail_noise(q: int, r: int, seed_value: int) -> float:
	var s := float(seed_value)
	return sin(float(q) * 1.31 + s * 0.021) * 0.55 + cos(float(r) * 1.17 - s * 0.016) * 0.45

static func water_cutoff(radius: int, seed_value: int, water_index: int) -> float:
	var values: Array[float] = []
	for q in range(-radius, radius + 1):
		for r in range(-radius, radius + 1):
			if hex_distance(q, r) <= radius and hex_distance(q, r) > 2:
				values.append(land_noise(q, r, seed_value))
	values.sort()
	if values.is_empty():
		return -999.0
	var requested := clampi(water_index, 0, WATER_LEVELS.size() - 1)
	var total_hexes := 3 * radius * (radius + 1) + 1
	var water_count := clampi(roundi(float(total_hexes) * WATER_LEVELS[requested]), 0, values.size())
	if water_count == 0:
		return -999.0
	return values[water_count - 1] + 0.000001

static func is_water(q: int, r: int, seed_value: int, cutoff: float) -> bool:
	if hex_distance(q, r) <= 2:
		return false
	return land_noise(q, r, seed_value) < cutoff

static func tile_kind(q: int, r: int, seed_value: int, cutoff: float) -> String:
	if is_water(q, r, seed_value, cutoff):
		return "water"
	if hex_distance(q, r) <= 1:
		return "plain"
	var detail := detail_noise(q, r, seed_value)
	var land := land_noise(q, r, seed_value)
	if land > 1.25 and detail > 0.0:
		return "mountain"
	if land > 0.65:
		return "hill"
	if detail < -0.35:
		return "forest"
	return "plain"

static func tile_color(q: int, r: int, seed_value: int, cutoff: float) -> Color:
	match tile_kind(q, r, seed_value, cutoff):
		"water": return Color("17384a")
		"mountain": return Color("8d8a86")
		"hill": return Color("8a8a4e")
		"forest": return Color("2f5236")
		_: return Color("5f8a45")
