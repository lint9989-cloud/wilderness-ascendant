class_name WorldMapData
extends RefCounted

var seed: int = 0
var width: int = 0
var height: int = 0
var cell_size: int = 64
var cells: Array = []
var spawn_cell: Vector2i = Vector2i(-1, -1)
var spawn_world_position: Vector2 = Vector2.ZERO
var resource_markers: Array[WorldResourceMarkerData] = []
var points_of_interest: Array[WorldPointOfInterestData] = []
var road_paths: Array[WorldRoadPathData] = []

## Initializes an empty logical map with the requested dimensions.
func setup(seed_value: int, map_width: int, map_height: int, map_cell_size: int) -> void:
	seed = seed_value
	width = map_width
	height = map_height
	cell_size = map_cell_size
	cells.clear()
	resource_markers.clear()
	points_of_interest.clear()
	road_paths.clear()
	spawn_cell = Vector2i(-1, -1)
	spawn_world_position = Vector2.ZERO

	for x in range(width):
		var column: Array[WorldCellData] = []

		for y in range(height):
			column.append(WorldCellData.new())

		cells.append(column)

## Returns true when the requested cell is inside the logical map.
func is_in_bounds(cell_position: Vector2i) -> bool:
	return (
		cell_position.x >= 0
		and cell_position.y >= 0
		and cell_position.x < width
		and cell_position.y < height
	)

## Returns the generated cell data at the requested logical cell.
func get_cell(cell_position: Vector2i) -> WorldCellData:
	if not is_in_bounds(cell_position):
		return null

	return cells[cell_position.x][cell_position.y]

## Converts a logical cell to its center position in world pixels.
func cell_to_world_center(cell_position: Vector2i) -> Vector2:
	return Vector2(
		float(cell_position.x * cell_size) + float(cell_size) * 0.5,
		float(cell_position.y * cell_size) + float(cell_size) * 0.5
	)

## Stores the chosen spawn cell and its world-space center.
func set_spawn_cell(cell_position: Vector2i) -> void:
	spawn_cell = cell_position
	spawn_world_position = cell_to_world_center(cell_position)

## Adds a resource marker and reserves the marker's logical cell.
func add_resource_marker(marker: WorldResourceMarkerData) -> void:
	resource_markers.append(marker)

	var cell := get_cell(marker.cell_position)

	if cell != null:
		cell.resource_id = marker.id

## Adds a point-of-interest marker and reserves the marker's logical cell.
func add_point_of_interest(marker: WorldPointOfInterestData) -> void:
	points_of_interest.append(marker)

	var cell := get_cell(marker.cell_position)

	if cell != null:
		cell.point_of_interest_id = marker.id
		cell.has_structure = true

## Marks every logical cell in a placed building footprint as structure-occupied.
func mark_structure_footprint(anchor_cell: Vector2i, footprint: Vector2i) -> void:
	var safe_footprint := Vector2i(maxi(footprint.x, 1), maxi(footprint.y, 1))

	for offset_x in range(safe_footprint.x):
		for offset_y in range(safe_footprint.y):
			var cell := get_cell(anchor_cell + Vector2i(offset_x, offset_y))
			if cell != null:
				cell.has_structure = true

## Adds a road path and marks every path cell as road data.
func add_road_path(path: WorldRoadPathData) -> void:
	road_paths.append(path)

	for cell_position in path.cells:
		var cell := get_cell(cell_position)

		if cell != null:
			cell.has_road = true

## Removes road paths and clears road flags from every cell.
func clear_roads() -> void:
	road_paths.clear()

	for x in range(width):
		for y in range(height):
			var cell: WorldCellData = cells[x][y]
			cell.has_road = false

## Counts cells currently marked as road.
func count_road_cells() -> int:
	var road_cell_count := 0

	for x in range(width):
		for y in range(height):
			var cell: WorldCellData = cells[x][y]

			if cell.has_road:
				road_cell_count += 1

	return road_cell_count

## Counts point-of-interest markers by type.
func count_points_of_interest_by_type() -> Dictionary:
	var result: Dictionary = {}

	for poi_type in WorldPointOfInterestType.get_all_types():
		result[poi_type] = 0

	for marker in points_of_interest:
		result[marker.poi_type] = result.get(marker.poi_type, 0) + 1

	return result

## Counts resource markers by type inside a logical radius from center.
func count_resource_markers_by_type_in_radius(center: Vector2i, radius: int) -> Dictionary:
	var result: Dictionary = {}

	for resource_type in WorldResourceType.get_starting_resource_types():
		result[resource_type] = 0

	for marker in resource_markers:
		if marker.cell_position.distance_to(center) > float(radius):
			continue

		result[marker.resource_type] = result.get(marker.resource_type, 0) + 1

	return result

## Writes the biome and source noise values for a logical cell.
func set_biome(
	cell_position: Vector2i,
	biome_id: int,
	height_value: float = 0.0,
	moisture_value: float = 0.0,
	spirit_value: float = 0.0,
	yin_value: float = 0.0
) -> void:
	var cell := get_cell(cell_position)

	if cell == null:
		return

	cell.biome_id = biome_id
	cell.terrain_noise_value = height_value
	cell.height_value = height_value
	cell.moisture_value = moisture_value
	cell.spirit_value = spirit_value
	cell.yin_value = yin_value

## Counts how many cells belong to each biome.
func get_biome_counts() -> Dictionary:
	var result: Dictionary = {}

	for biome_id in BiomeType.get_all_ids():
		result[biome_id] = 0

	for x in range(width):
		for y in range(height):
			var cell: WorldCellData = cells[x][y]
			result[cell.biome_id] = result.get(cell.biome_id, 0) + 1

	return result

## Builds a compact deterministic signature for seed reproduction tests.
func build_reproduction_signature() -> String:
	var hash_value: int = 17

	for x in range(width):
		for y in range(height):
			var cell: WorldCellData = cells[x][y]
			hash_value = _fold_hash_value(hash_value, cell.biome_id)
			hash_value = _fold_hash_value(hash_value, int((cell.height_value + 1.0) * 100000.0))
			hash_value = _fold_hash_value(hash_value, int((cell.moisture_value + 1.0) * 100000.0))
			hash_value = _fold_hash_value(hash_value, int((cell.spirit_value + 1.0) * 100000.0))
			hash_value = _fold_hash_value(hash_value, int((cell.yin_value + 1.0) * 100000.0))

	hash_value = _fold_hash_value(hash_value, spawn_cell.x)
	hash_value = _fold_hash_value(hash_value, spawn_cell.y)

	for marker in resource_markers:
		hash_value = _fold_string_hash(hash_value, marker.id)
		hash_value = _fold_string_hash(hash_value, marker.resource_type)
		hash_value = _fold_hash_value(hash_value, marker.cell_position.x)
		hash_value = _fold_hash_value(hash_value, marker.cell_position.y)
		hash_value = _fold_hash_value(hash_value, int(marker.display_offset.x * 100.0))
		hash_value = _fold_hash_value(hash_value, int(marker.display_offset.y * 100.0))

	for marker in points_of_interest:
		hash_value = _fold_string_hash(hash_value, marker.id)
		hash_value = _fold_string_hash(hash_value, marker.poi_type)
		hash_value = _fold_hash_value(hash_value, marker.cell_position.x)
		hash_value = _fold_hash_value(hash_value, marker.cell_position.y)
		hash_value = _fold_hash_value(hash_value, marker.biome_id)

	for path in road_paths:
		hash_value = _fold_string_hash(hash_value, path.id)
		hash_value = _fold_string_hash(hash_value, path.start_id)
		hash_value = _fold_string_hash(hash_value, path.end_id)
		hash_value = _fold_hash_value(hash_value, path.cells.size())

		for cell_position in path.cells:
			hash_value = _fold_hash_value(hash_value, cell_position.x)
			hash_value = _fold_hash_value(hash_value, cell_position.y)

	return "%s:%s:%s:%s" % [seed, width, height, hash_value]

## Counts cells whose eight neighbors all belong to other biomes.
func count_isolated_biome_cells() -> int:
	var isolated_count := 0

	for x in range(1, width - 1):
		for y in range(1, height - 1):
			var cell: WorldCellData = cells[x][y]
			var has_matching_neighbor := false

			for offset_x in range(-1, 2):
				for offset_y in range(-1, 2):
					if offset_x == 0 and offset_y == 0:
						continue

					var neighbor: WorldCellData = cells[x + offset_x][y + offset_y]

					if neighbor.biome_id == cell.biome_id:
						has_matching_neighbor = true
						break

				if has_matching_neighbor:
					break

			if not has_matching_neighbor:
				isolated_count += 1

	return isolated_count

func _fold_hash_value(current_hash: int, next_value: int) -> int:
	return (current_hash * 131 + next_value * 17) % 2147483647

func _fold_string_hash(current_hash: int, text: String) -> int:
	var result := current_hash

	for index in range(text.length()):
		result = _fold_hash_value(result, text.unicode_at(index))

	return result
