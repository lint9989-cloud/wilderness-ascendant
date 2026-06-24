class_name WorldBiomeGenerator
extends RefCounted

const MINIMUM_BIOME_RATIOS: Dictionary = {
	BiomeType.Id.MORTAL_VALLEY: 0.30,
	BiomeType.Id.SPIRIT_BAMBOO_FOREST: 0.15,
	BiomeType.Id.CORRUPTED_WOOD_FOREST: 0.08,
	BiomeType.Id.YIN_MIST_SWAMP: 0.08,
	BiomeType.Id.SWORD_GRAVE_WASTELAND: 0.05,
}

var height_frequency: float = 0.012
var moisture_frequency: float = 0.015
var spirit_frequency: float = 0.018
var yin_frequency: float = 0.014

var smoothing_iterations: int = 2
var guarantee_regions: bool = true

var _height_noise := FastNoiseLite.new()
var _moisture_noise := FastNoiseLite.new()
var _spirit_noise := FastNoiseLite.new()
var _yin_noise := FastNoiseLite.new()
var _rng := RandomNumberGenerator.new()

## Generates the full stage-two biome map into the provided logical map data.
func generate_biomes(map_data: WorldMapData, world_seed: int) -> void:
	_rng.seed = world_seed + 7001
	_configure_noises(world_seed)
	_generate_base_biomes(map_data)
	_smooth_biomes(map_data, smoothing_iterations)

	if guarantee_regions:
		_guarantee_biome_regions(map_data)

## Chooses one of the five core biomes from the four low-frequency noise maps.
func choose_biome(
	height_value: float,
	moisture_value: float,
	spirit_value: float,
	yin_value: float
) -> int:
	if yin_value > 0.38 and moisture_value > 0.02:
		return BiomeType.Id.YIN_MIST_SWAMP

	if yin_value > 0.24 and moisture_value < 0.12:
		return BiomeType.Id.CORRUPTED_WOOD_FOREST

	if spirit_value > 0.30 and moisture_value > -0.18:
		return BiomeType.Id.SPIRIT_BAMBOO_FOREST

	if height_value > 0.34 and moisture_value < 0.08:
		return BiomeType.Id.SWORD_GRAVE_WASTELAND

	return BiomeType.Id.MORTAL_VALLEY

func _configure_noises(world_seed: int) -> void:
	_height_noise.seed = world_seed
	_moisture_noise.seed = world_seed + 101
	_spirit_noise.seed = world_seed + 202
	_yin_noise.seed = world_seed + 303

	_height_noise.frequency = height_frequency
	_moisture_noise.frequency = moisture_frequency
	_spirit_noise.frequency = spirit_frequency
	_yin_noise.frequency = yin_frequency

func _generate_base_biomes(map_data: WorldMapData) -> void:
	for x in range(map_data.width):
		for y in range(map_data.height):
			var height_value := _height_noise.get_noise_2d(float(x), float(y))
			var moisture_value := _moisture_noise.get_noise_2d(float(x), float(y))
			var spirit_value := _spirit_noise.get_noise_2d(float(x), float(y))
			var yin_value := _yin_noise.get_noise_2d(float(x), float(y))
			var biome_id := choose_biome(height_value, moisture_value, spirit_value, yin_value)

			map_data.set_biome(
				Vector2i(x, y),
				biome_id,
				height_value,
				moisture_value,
				spirit_value,
				yin_value
			)

func _smooth_biomes(map_data: WorldMapData, iterations: int) -> void:
	for iteration in range(iterations):
		var next_map := _duplicate_biome_map(map_data)

		for x in range(1, map_data.width - 1):
			for y in range(1, map_data.height - 1):
				next_map[x][y] = _get_majority_neighbor_biome(next_map, map_data, x, y)

		_apply_biome_map(map_data, next_map)

func _duplicate_biome_map(map_data: WorldMapData) -> Array:
	var result: Array = []

	for x in range(map_data.width):
		var column: Array[int] = []

		for y in range(map_data.height):
			var cell: WorldCellData = map_data.cells[x][y]
			column.append(cell.biome_id)

		result.append(column)

	return result

func _get_majority_neighbor_biome(source_map: Array, map_data: WorldMapData, x: int, y: int) -> int:
	var counts: Dictionary = {}
	var current_biome: int = source_map[x][y]

	for offset_x in range(-1, 2):
		for offset_y in range(-1, 2):
			if offset_x == 0 and offset_y == 0:
				continue

			var neighbor_biome: int = map_data.cells[x + offset_x][y + offset_y].biome_id
			counts[neighbor_biome] = counts.get(neighbor_biome, 0) + 1

	var best_biome := current_biome
	var best_count: int = counts.get(current_biome, 0)

	for biome_id in counts.keys():
		var count: int = counts[biome_id]

		if count > best_count:
			best_biome = biome_id
			best_count = count

	return best_biome

func _apply_biome_map(map_data: WorldMapData, biome_map: Array) -> void:
	for x in range(map_data.width):
		for y in range(map_data.height):
			var cell: WorldCellData = map_data.cells[x][y]
			cell.biome_id = biome_map[x][y]

func _guarantee_biome_regions(map_data: WorldMapData) -> void:
	var total_cells := map_data.width * map_data.height

	for biome_id in BiomeType.get_all_ids():
		var minimum_count := int(ceil(total_cells * float(MINIMUM_BIOME_RATIOS[biome_id])))
		var counts := map_data.get_biome_counts()
		var current_count: int = counts.get(biome_id, 0)

		if current_count >= minimum_count:
			continue

		_paint_biome_core(map_data, biome_id, minimum_count - current_count)

func _paint_biome_core(map_data: WorldMapData, biome_id: int, missing_count: int) -> void:
	var radius := _get_core_radius(biome_id, missing_count)
	var center := _get_core_center(map_data, biome_id, radius)

	for x in range(center.x - radius, center.x + radius + 1):
		for y in range(center.y - radius, center.y + radius + 1):
			if not map_data.is_in_bounds(Vector2i(x, y)):
				continue

			var distance := Vector2(float(x), float(y)).distance_to(Vector2(float(center.x), float(center.y)))
			var distance_ratio := distance / float(radius)
			var edge_noise := _height_noise.get_noise_2d(float(x + biome_id * 73), float(y - biome_id * 41))
			var edge_limit := 1.0 + edge_noise * 0.18

			if distance_ratio > edge_limit:
				continue

			var cell: WorldCellData = map_data.cells[x][y]
			cell.biome_id = biome_id

func _get_core_radius(biome_id: int, missing_count: int) -> int:
	var minimum_radius := 16

	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			minimum_radius = 34
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			minimum_radius = 28
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			minimum_radius = 24
		BiomeType.Id.YIN_MIST_SWAMP:
			minimum_radius = 24
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			minimum_radius = 20

	var needed_radius := int(ceil(sqrt(float(max(missing_count, 1)) / PI) * 1.25))
	return max(minimum_radius, needed_radius)

func _get_core_center(map_data: WorldMapData, biome_id: int, radius: int) -> Vector2i:
	var anchor: Vector2 = _get_core_anchor(biome_id)
	var jitter_x: int = max(2, int(map_data.width * 0.06))
	var jitter_y: int = max(2, int(map_data.height * 0.06))
	var center_x: int = int(round(anchor.x * float(map_data.width))) + _rng.randi_range(-jitter_x, jitter_x)
	var center_y: int = int(round(anchor.y * float(map_data.height))) + _rng.randi_range(-jitter_y, jitter_y)

	center_x = clampi(center_x, radius + 2, map_data.width - radius - 3)
	center_y = clampi(center_y, radius + 2, map_data.height - radius - 3)

	return Vector2i(center_x, center_y)

func _get_core_anchor(biome_id: int) -> Vector2:
	match biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			return Vector2(0.32, 0.52)
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			return Vector2(0.42, 0.28)
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			return Vector2(0.72, 0.35)
		BiomeType.Id.YIN_MIST_SWAMP:
			return Vector2(0.42, 0.76)
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			return Vector2(0.78, 0.74)
		_:
			return Vector2(0.5, 0.5)
