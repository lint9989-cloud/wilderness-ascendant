class_name WorldPointOfInterestGenerator
extends RefCounted

const EDGE_MARGIN_CELLS: int = 10
const MAX_PLACEMENT_ATTEMPTS: int = 500

var _rng := RandomNumberGenerator.new()

## Places stage-four points of interest into the logical map data.
func generate_points_of_interest(map_data: WorldMapData, world_seed: int) -> void:
	_rng.seed = world_seed + 12001

	_place_single_poi(
		map_data,
		WorldPointOfInterestType.VILLAGE,
		[BiomeType.Id.MORTAL_VALLEY],
		15,
		34,
		12
	)
	_place_single_poi(
		map_data,
		WorldPointOfInterestType.ABANDONED_SHRINE,
		[BiomeType.Id.MORTAL_VALLEY, BiomeType.Id.SPIRIT_BAMBOO_FOREST],
		20,
		50,
		14
	)
	_place_single_poi(
		map_data,
		WorldPointOfInterestType.CAVE_ENTRANCE,
		[
			BiomeType.Id.MORTAL_VALLEY,
			BiomeType.Id.SPIRIT_BAMBOO_FOREST,
			BiomeType.Id.CORRUPTED_WOOD_FOREST,
			BiomeType.Id.SWORD_GRAVE_WASTELAND,
		],
		25,
		140,
		16
	)
	_place_repeated_poi(
		map_data,
		WorldPointOfInterestType.SPIRIT_VEIN,
		[BiomeType.Id.SPIRIT_BAMBOO_FOREST, BiomeType.Id.SWORD_GRAVE_WASTELAND],
		3,
		25,
		160,
		16
	)
	_place_single_poi(
		map_data,
		WorldPointOfInterestType.BOSS_ALTAR,
		[BiomeType.Id.SWORD_GRAVE_WASTELAND],
		60,
		220,
		28
	)

func _place_single_poi(
	map_data: WorldMapData,
	poi_type: String,
	allowed_biomes: Array[int],
	min_distance_from_spawn: int,
	max_distance_from_spawn: int,
	min_distance_from_other_poi: int
) -> void:
	_place_repeated_poi(
		map_data,
		poi_type,
		allowed_biomes,
		1,
		min_distance_from_spawn,
		max_distance_from_spawn,
		min_distance_from_other_poi
	)

func _place_repeated_poi(
	map_data: WorldMapData,
	poi_type: String,
	allowed_biomes: Array[int],
	count: int,
	min_distance_from_spawn: int,
	max_distance_from_spawn: int,
	min_distance_from_other_poi: int
) -> void:
	for index in range(count):
		var cell_position := _find_poi_cell(
			map_data,
			allowed_biomes,
			min_distance_from_spawn,
			max_distance_from_spawn,
			min_distance_from_other_poi
		)

		if not map_data.is_in_bounds(cell_position):
			push_warning("Could not place POI %s index %s." % [poi_type, index])
			continue

		_add_poi_marker(
			map_data,
			poi_type,
			index,
			cell_position,
			min_distance_from_spawn,
			min_distance_from_other_poi
		)

func _find_poi_cell(
	map_data: WorldMapData,
	allowed_biomes: Array[int],
	min_distance_from_spawn: int,
	max_distance_from_spawn: int,
	min_distance_from_other_poi: int
) -> Vector2i:
	var candidates := _collect_poi_candidates(
		map_data,
		allowed_biomes,
		min_distance_from_spawn,
		max_distance_from_spawn,
		min_distance_from_other_poi
	)

	if candidates.is_empty():
		return Vector2i(-1, -1)

	var best_cell := candidates[0]
	var best_score := INF

	for attempt in range(min(MAX_PLACEMENT_ATTEMPTS, candidates.size())):
		var candidate: Vector2i = candidates[_rng.randi_range(0, candidates.size() - 1)]
		var score := _score_candidate(map_data, candidate, min_distance_from_spawn, max_distance_from_spawn)

		if score < best_score:
			best_score = score
			best_cell = candidate

	return best_cell

func _collect_poi_candidates(
	map_data: WorldMapData,
	allowed_biomes: Array[int],
	min_distance_from_spawn: int,
	max_distance_from_spawn: int,
	min_distance_from_other_poi: int
) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []

	for x in range(EDGE_MARGIN_CELLS, map_data.width - EDGE_MARGIN_CELLS):
		for y in range(EDGE_MARGIN_CELLS, map_data.height - EDGE_MARGIN_CELLS):
			var cell_position := Vector2i(x, y)

			if not _can_place_poi(
				map_data,
				cell_position,
				allowed_biomes,
				min_distance_from_spawn,
				max_distance_from_spawn,
				min_distance_from_other_poi
			):
				continue

			candidates.append(cell_position)

	return candidates

func _can_place_poi(
	map_data: WorldMapData,
	cell_position: Vector2i,
	allowed_biomes: Array[int],
	min_distance_from_spawn: int,
	max_distance_from_spawn: int,
	min_distance_from_other_poi: int
) -> bool:
	var cell: WorldCellData = map_data.get_cell(cell_position)

	if cell == null:
		return false

	if not allowed_biomes.has(cell.biome_id):
		return false

	if not cell.is_walkable or cell.has_water or cell.has_structure:
		return false

	if not cell.resource_id.is_empty() or not cell.point_of_interest_id.is_empty():
		return false

	var spawn_distance := int(round(cell_position.distance_to(map_data.spawn_cell)))

	if spawn_distance < min_distance_from_spawn or spawn_distance > max_distance_from_spawn:
		return false

	for poi in map_data.points_of_interest:
		if poi.cell_position.distance_to(cell_position) < float(min_distance_from_other_poi):
			return false

	return true

func _score_candidate(
	map_data: WorldMapData,
	cell_position: Vector2i,
	min_distance_from_spawn: int,
	max_distance_from_spawn: int
) -> float:
	var spawn_distance := cell_position.distance_to(map_data.spawn_cell)
	var target_distance := float(min_distance_from_spawn + max_distance_from_spawn) * 0.5
	var distance_score := absf(spawn_distance - target_distance)
	var noise_bias := _rng.randf_range(0.0, 6.0)
	return distance_score + noise_bias

func _add_poi_marker(
	map_data: WorldMapData,
	poi_type: String,
	index: int,
	cell_position: Vector2i,
	min_distance_from_spawn: int,
	min_distance_from_other_poi: int
) -> void:
	var marker_id := "%s_%02d" % [poi_type, index]
	var cell: WorldCellData = map_data.get_cell(cell_position)
	var marker := WorldPointOfInterestData.new()

	marker.setup(
		marker_id,
		poi_type,
		cell_position,
		map_data.cell_to_world_center(cell_position),
		cell.biome_id,
		min_distance_from_spawn,
		min_distance_from_other_poi
	)
	map_data.add_point_of_interest(marker)
