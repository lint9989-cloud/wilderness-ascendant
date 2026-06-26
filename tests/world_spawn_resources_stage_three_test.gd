extends SceneTree

const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")

const EXPECTED_MAP_WIDTH: int = 256
const EXPECTED_MAP_HEIGHT: int = 256
const EXPECTED_CELL_SIZE: int = 64
const STARTING_RESOURCE_RADIUS: int = 12
const RESOURCE_OFFSET_LIMIT: float = 22.0
const MINIMUM_OFFSET_DISTANCE: float = 1.0
const REQUIRED_STARTING_COUNTS: Dictionary = {
	WorldResourceType.TREE: 6,
	WorldResourceType.STONE: 4,
	WorldResourceType.GRASS: 10,
	WorldResourceType.FOOD: 3,
}

func _init() -> void:
	var generator: WorldGenerator = _create_stage_three_generator()
	var first_map: WorldMapData = generator.generate_world(1001)
	var first_signature := first_map.build_reproduction_signature()
	var repeated_map: WorldMapData = generator.generate_world(1001)
	var repeated_signature := repeated_map.build_reproduction_signature()

	if first_signature != repeated_signature:
		printerr("Stage three seed reproduction failed: %s != %s" % [first_signature, repeated_signature])
		_finish(generator, 1)
		return

	var different_map: WorldMapData = generator.generate_world(1002)
	var different_signature := different_map.build_reproduction_signature()

	if first_signature == different_signature:
		printerr("Stage three different seeds produced the same signature: %s" % first_signature)
		_finish(generator, 1)
		return

	var test_maps: Array[WorldMapData] = [first_map, different_map, generator.generate_world(20240617)]

	for map_data in test_maps:
		if not _validate_stage_three_map(map_data):
			_finish(generator, 1)
			return

	print("Stage three spawn and starting resources test passed.")
	print("Seed 1001 signature: %s" % first_signature)
	print("Seed 1002 signature: %s" % different_signature)
	print("Seed 1001 spawn: %s" % first_map.spawn_cell)
	print(
		"Seed 1001 starting resources: %s"
		% [first_map.count_resource_markers_by_type_in_radius(first_map.spawn_cell, STARTING_RESOURCE_RADIUS)]
	)
	_finish(generator, 0)

func _create_stage_three_generator() -> WorldGenerator:
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.map_width = EXPECTED_MAP_WIDTH
	generator.map_height = EXPECTED_MAP_HEIGHT
	generator.cell_size = EXPECTED_CELL_SIZE
	generator.auto_generate_on_ready = false
	generator.generate_spawn_and_starting_resources = true
	generator.generate_ecology_resources = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	return generator

func _validate_stage_three_map(map_data: WorldMapData) -> bool:
	if map_data.width != EXPECTED_MAP_WIDTH or map_data.height != EXPECTED_MAP_HEIGHT:
		printerr("Unexpected stage three map size: %sx%s" % [map_data.width, map_data.height])
		return false

	if map_data.cell_size != EXPECTED_CELL_SIZE:
		printerr("Unexpected stage three cell size: %s" % map_data.cell_size)
		return false

	if not map_data.points_of_interest.is_empty() or not map_data.road_paths.is_empty():
		printerr("Stage three should not generate points of interest or roads.")
		return false

	if not _validate_spawn(map_data):
		return false

	if not _validate_starting_resource_counts(map_data):
		return false

	if not _validate_resource_markers(map_data):
		return false

	return true

func _validate_spawn(map_data: WorldMapData) -> bool:
	if not map_data.is_in_bounds(map_data.spawn_cell):
		printerr("Spawn cell is outside the map: %s" % map_data.spawn_cell)
		return false

	var spawn_cell_data: WorldCellData = map_data.get_cell(map_data.spawn_cell)

	if spawn_cell_data.biome_id != BiomeType.Id.MORTAL_VALLEY:
		printerr("Spawn cell is not mortal valley: %s" % map_data.spawn_cell)
		return false

	if not spawn_cell_data.is_walkable or spawn_cell_data.has_water:
		printerr("Spawn cell is not safely walkable: %s" % map_data.spawn_cell)
		return false

	if spawn_cell_data.has_structure or not spawn_cell_data.resource_id.is_empty():
		printerr("Spawn cell should not be occupied: %s" % map_data.spawn_cell)
		return false

	var expected_world_position := map_data.cell_to_world_center(map_data.spawn_cell)

	if map_data.spawn_world_position != expected_world_position:
		printerr(
			"Spawn world position mismatch: %s != %s"
			% [map_data.spawn_world_position, expected_world_position]
		)
		return false

	return true

func _validate_starting_resource_counts(map_data: WorldMapData) -> bool:
	var starting_counts := map_data.count_resource_markers_by_type_in_radius(
		map_data.spawn_cell,
		STARTING_RESOURCE_RADIUS
	)

	for resource_type in WorldResourceType.get_starting_resource_types():
		var required_count: int = REQUIRED_STARTING_COUNTS[resource_type]
		var actual_count: int = starting_counts.get(resource_type, 0)

		if actual_count < required_count:
			printerr(
				"Missing guaranteed %s near spawn: required=%s actual=%s counts=%s"
				% [resource_type, required_count, actual_count, starting_counts]
			)
			return false

	return true

func _validate_resource_markers(map_data: WorldMapData) -> bool:
	var marker_ids: Dictionary = {}

	for marker in map_data.resource_markers:
		if marker_ids.has(marker.id):
			printerr("Duplicate resource marker id: %s" % marker.id)
			return false

		marker_ids[marker.id] = true

		if not _validate_single_marker(map_data, marker):
			return false

	return not marker_ids.is_empty()

func _validate_single_marker(map_data: WorldMapData, marker: WorldResourceMarkerData) -> bool:
	if not WorldResourceType.get_starting_resource_types().has(marker.resource_type):
		printerr("Unknown starting resource type: %s" % marker.resource_type)
		return false

	if not map_data.is_in_bounds(marker.cell_position):
		printerr("Resource marker outside map: %s" % marker.id)
		return false

	var marker_cell: WorldCellData = map_data.get_cell(marker.cell_position)

	if marker_cell.resource_id != marker.id:
		printerr("Resource marker is not retained in logical cell data: %s" % marker.id)
		return false

	if marker_cell.biome_id != BiomeType.Id.MORTAL_VALLEY:
		printerr("Starting resource marker is not in mortal valley: %s" % marker.id)
		return false

	if not marker_cell.is_walkable or marker_cell.has_water or marker_cell.has_structure:
		printerr("Starting resource marker is on an invalid cell: %s" % marker.id)
		return false

	if absf(marker.display_offset.x) > RESOURCE_OFFSET_LIMIT or absf(marker.display_offset.y) > RESOURCE_OFFSET_LIMIT:
		printerr("Resource marker offset is outside allowed range: %s" % marker.id)
		return false

	if marker.display_offset.length() < MINIMUM_OFFSET_DISTANCE:
		printerr("Resource marker is too close to the cell center: %s" % marker.id)
		return false

	var expected_world_position := map_data.cell_to_world_center(marker.cell_position) + marker.display_offset

	if marker.world_position != expected_world_position:
		printerr("Resource marker world position mismatch: %s" % marker.id)
		return false

	return true

func _finish(generator: Node, exit_code: int) -> void:
	if is_instance_valid(generator):
		generator.free()

	quit(exit_code)
