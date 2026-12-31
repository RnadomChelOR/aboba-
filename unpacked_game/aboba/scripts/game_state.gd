extends Node
## Temporary campaign setup state. Persistent gameplay systems are not connected yet.

var is_hot_seat: bool = false
var player_factions: Array[String] = ["reich"]
var faction_id: String = "reich"
var map_size_index: int = 1
var water_index: int = 1
var map_seed: int = 48271
var difficulty_index: int = 1

const MAP_RADII: Array[int] = [3, 5, 7]
const MAP_COUNTS: Array[int] = [37, 91, 169]
const WATER_LEVELS: Array[float] = [0.20, 0.30, 0.40]

func start_new_game(hot_seat: bool, factions: Array[String]) -> void:
	is_hot_seat = hot_seat
	player_factions = factions.duplicate()
	faction_id = factions[0] if not factions.is_empty() else "reich"

func configure_map(size_index: int, sea_index: int, seed_value: int) -> void:
	map_size_index = clampi(size_index, 0, MAP_RADII.size() - 1)
	water_index = clampi(sea_index, 0, WATER_LEVELS.size() - 1)
	map_seed = seed_value

func map_radius() -> int:
	return MAP_RADII[map_size_index]

func expected_hex_count() -> int:
	return MAP_COUNTS[map_size_index]

func water_ratio() -> float:
	return WATER_LEVELS[water_index]
