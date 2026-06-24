class_name WorldSpawnGenerator
extends RefCounted

const SPAWN_MARGIN_CELLS: int = 12
const RESOURCE_OFFSET_LIMIT: float = 22.0

var _rng := RandomNumberGenerator.new()

## Chooses a safe mortal-valley spawn cell and places basic starting resources.
func generate_spawn_and_starting_resources(map_data: WorldMapData, world_seed: int) -> void:
	_rng.seed = world_seed + 9001

	var spawn_cell := choose_spawn_position(map_data)
	map_data.set_spawn_cell(spawn_cell)
	guarantee_starting_resources(map_data, spawn_cell)

## Selects a deterministic spawn point in the mortal valley.
func choose_spawn_position(map_data: WorldMapData) -> Vector2i:
	var candidates: Array[Vector2i] = []

	for x in range(SPAWN_MARGIN_CELLS, map_data.width - SPAWN_MARGIN_CELLS):
		for y in range(SPAWN_MARGIN_CELLS, map_data.height - SPAWN_MARGIN_CELLS):
			var cell: WorldCellData = map_data.cells[x][y]

			if not _is_valid_spawn_cell(cell):
				continue

			candidates.append(Vector2i(x, y))

	if candidates.is_empty():
		push_warning("No ideal mortal-valley spawn cell found; falling back to map center search.")
		return _find_fallback_spawn_cell(map_data)

	var center := Vector2(float(map_data.width) * 0.5, float(map_data.height) * 0.5)
	var best_cell := candidates[0]
	var best_score := INF

	for candidate in candidates:
		var candidate_vector := Vector2(float(candidate.x), float(candidate.y))
		var center_distance := candidate_vector.distance_to(center)
		var random_bias := _rng.randf_range(0.0, 24.0)
		var score := center_distance + random_bias

		if score < best_score:
			best_score = score
			best_cell = candidate

	return best_cell

## Places deterministic starting resources near the chosen spawn cell.
func guarantee_starting_resources(map_data: WorldMapData, center: Vector2i) -> void:
	_place_resource_group(map_data, center, WorldResourceType.TREE, _rng.randi_range(6, 10), 4, 10, 50.0)
	_place_resource_group(map_data, center, WorldResourceType.STONE, _rng.randi_range(4, 8), 4, 10, 46.0)
	_place_resource_group(map_data, center, WorldResourceType.FOOD, _rng.randi_range(3, 6), 4, 10, 28.0)
	_place_resource_group(map_data, center, WorldResourceType.GRASS, _rng.randi_range(10, 12), 3, 12, 30.0)

func _is_valid_spawn_cell(cell: WorldCellData) -> bool:
	return (
		cell.biome_id == BiomeType.Id.MORTAL_VALLEY
		and cell.is_walkable
		and not cell.has_water
		and not cell.has_structure
	)

func _find_fallback_spawn_cell(map_data: WorldMapData) -> Vector2i:
	var center_cell := Vector2i(map_data.width / 2, map_data.height / 2)
	var best_cell := center_cell
	var best_distance := INF

	for x in range(map_data.width):
		for y in range(map_data.height):
			var cell: WorldCellData = map_data.cells[x][y]

			if not _is_valid_spawn_cell(cell):
				continue

			var distance := Vector2(float(x), float(y)).distance_to(Vector2(float(center_cell.x), float(center_cell.y)))

			if distance < best_distance:
				best_distance = distance
				best_cell = Vector2i(x, y)

	return best_cell

func _place_resource_group(
	map_data: WorldMapData,
	center: Vector2i,
	resource_type: String,
	count: int,
	min_radius: int,
	max_radius: int,
	placement_radius: float
) -> void:
	var placed_count := 0
	var attempts_left := count * 160

	while placed_count < count and attempts_left > 0:
		attempts_left -= 1

		var candidate := _pick_resource_cell(center, min_radius, max_radius)
		var candidate_distance := candidate.distance_to(center)

		if candidate_distance < float(min_radius) or candidate_distance > float(max_radius):
			continue

		if not _can_place_resource(map_data, candidate, 2):
			continue

		_add_resource_marker(map_data, candidate, resource_type, placement_radius)
		placed_count += 1

	if placed_count >= count:
		return

	attempts_left = (count - placed_count) * 160

	while placed_count < count and attempts_left > 0:
		attempts_left -= 1

		var relaxed_candidate := _pick_resource_cell(center, min_radius, max_radius)
		var relaxed_distance := relaxed_candidate.distance_to(center)

		if relaxed_distance < float(min_radius) or relaxed_distance > float(max_radius):
			continue

		if not _can_place_resource(map_data, relaxed_candidate, 1):
			continue

		_add_resource_marker(map_data, relaxed_candidate, resource_type, placement_radius)
		placed_count += 1

	if placed_count < count:
		for x in range(center.x - max_radius, center.x + max_radius + 1):
			if placed_count >= count:
				break

			for y in range(center.y - max_radius, center.y + max_radius + 1):
				if placed_count >= count:
					break

				var fallback_candidate := Vector2i(x, y)
				var fallback_distance := fallback_candidate.distance_to(center)

				if fallback_distance < float(min_radius) or fallback_distance > float(max_radius):
					continue

				if not _can_place_resource(map_data, fallback_candidate, 1):
					continue

				_add_resource_marker(map_data, fallback_candidate, resource_type, placement_radius)
				placed_count += 1

	if placed_count < count:
		push_warning(
			"Placed only %s/%s guaranteed %s resources near spawn."
			% [placed_count, count, resource_type]
		)

func _pick_resource_cell(center: Vector2i, min_radius: int, max_radius: int) -> Vector2i:
	var angle := _rng.randf_range(0.0, TAU)
	var distance := float(_rng.randi_range(min_radius, max_radius))
	var offset := Vector2(cos(angle), sin(angle)) * distance
	return center + Vector2i(int(round(offset.x)), int(round(offset.y)))

func _can_place_resource(map_data: WorldMapData, cell_position: Vector2i, minimum_distance_cells: int) -> bool:
	if not map_data.is_in_bounds(cell_position):
		return false

	var cell: WorldCellData = map_data.get_cell(cell_position)

	if not _is_valid_spawn_cell(cell):
		return false

	if not cell.resource_id.is_empty():
		return false

	for marker in map_data.resource_markers:
		if marker.cell_position.distance_to(cell_position) < float(minimum_distance_cells):
			return false

	return true

func _add_resource_marker(
	map_data: WorldMapData,
	cell_position: Vector2i,
	resource_type: String,
	placement_radius: float
) -> void:
	var marker_index := map_data.resource_markers.size()
	var marker_id := "%s_%03d" % [resource_type, marker_index]
	var display_offset := _create_display_offset()
	var world_position := map_data.cell_to_world_center(cell_position) + display_offset
	var marker := WorldResourceMarkerData.new()

	marker.setup(
		marker_id,
		resource_type,
		cell_position,
		display_offset,
		world_position,
		placement_radius
	)

	map_data.add_resource_marker(marker)

func _create_display_offset() -> Vector2:
	var offset := Vector2(
		_rng.randf_range(-RESOURCE_OFFSET_LIMIT, RESOURCE_OFFSET_LIMIT),
		_rng.randf_range(-RESOURCE_OFFSET_LIMIT, RESOURCE_OFFSET_LIMIT)
	)

	if offset.length() < 1.0:
		offset.x += 3.0

	return offset
