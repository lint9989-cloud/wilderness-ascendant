extends SceneTree

const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")

func _init() -> void:
	var generator: WorldGenerator = WorldGeneratorScript.new()
	generator.map_width = 256
	generator.map_height = 256
	generator.cell_size = 64
	generator.auto_generate_on_ready = false

	var first_map := generator.generate_world(1001)
	var first_signature := first_map.build_reproduction_signature()

	var repeated_map := generator.generate_world(1001)
	var repeated_signature := repeated_map.build_reproduction_signature()

	if first_signature != repeated_signature:
		printerr("Seed reproduction failed: %s != %s" % [first_signature, repeated_signature])
		_finish(generator, 1)
		return

	var different_seed_map := generator.generate_world(1002)
	var different_signature := different_seed_map.build_reproduction_signature()

	if first_signature == different_signature:
		printerr("Different seeds produced the same signature: %s" % first_signature)
		_finish(generator, 1)
		return

	var counts := first_map.get_biome_counts()
	var mortal_count: int = counts.get(BiomeType.Id.MORTAL_VALLEY, 0)

	for biome_id in BiomeType.get_all_ids():
		var biome_count: int = counts.get(biome_id, 0)

		if biome_count <= 0:
			printerr("Expected every stage-two biome to appear. Counts=%s" % [counts])
			_finish(generator, 1)
			return

		if biome_id != BiomeType.Id.MORTAL_VALLEY and mortal_count <= biome_count:
			printerr("Expected mortal valley to remain the largest biome. Counts=%s" % [counts])
			_finish(generator, 1)
			return

	var isolated_count := first_map.count_isolated_biome_cells()
	var isolated_ratio := float(isolated_count) / float(first_map.width * first_map.height)

	if isolated_ratio > 0.01:
		printerr("Too many isolated biome cells: %s ratio=%s" % [isolated_count, isolated_ratio])
		_finish(generator, 1)
		return

	if not _validate_stage_three_map(first_map):
		_finish(generator, 1)
		return

	if not _validate_stage_three_map(different_seed_map):
		_finish(generator, 1)
		return

	if not _validate_stage_four_map(first_map):
		_finish(generator, 1)
		return

	if not _validate_stage_four_map(different_seed_map):
		_finish(generator, 1)
		return

	if not _validate_stage_five_map(first_map):
		_finish(generator, 1)
		return

	if not _validate_stage_five_map(different_seed_map):
		_finish(generator, 1)
		return

	print("World generation smoke test passed.")
	print("Seed 1001 signature: %s" % first_signature)
	print("Seed 1002 signature: %s" % different_signature)
	print("Seed 1001 counts: %s" % [counts])
	print("Seed 1001 isolated cells: %s" % isolated_count)
	print("Seed 1001 spawn: %s" % first_map.spawn_cell)
	print("Seed 1001 starting resources: %s" % [first_map.count_resource_markers_by_type_in_radius(first_map.spawn_cell, 12)])
	print("Seed 1001 points of interest: %s" % [first_map.count_points_of_interest_by_type()])
	print("Seed 1001 roads: paths=%s cells=%s" % [first_map.road_paths.size(), first_map.count_road_cells()])
	_finish(generator, 0)

func _validate_stage_three_map(map_data: WorldMapData) -> bool:
	if not map_data.is_in_bounds(map_data.spawn_cell):
		printerr("Spawn cell is outside the map: %s" % map_data.spawn_cell)
		return false

	var spawn_cell_data: WorldCellData = map_data.get_cell(map_data.spawn_cell)

	if spawn_cell_data.biome_id != BiomeType.Id.MORTAL_VALLEY:
		printerr("Spawn cell is not mortal valley: %s" % map_data.spawn_cell)
		return false

	if not spawn_cell_data.is_walkable:
		printerr("Spawn cell is not walkable: %s" % map_data.spawn_cell)
		return false

	var starting_counts := map_data.count_resource_markers_by_type_in_radius(map_data.spawn_cell, 12)

	if int(starting_counts.get(WorldResourceType.TREE, 0)) < 6:
		printerr("Missing guaranteed trees near spawn: %s" % [starting_counts])
		return false

	if int(starting_counts.get(WorldResourceType.STONE, 0)) < 4:
		printerr("Missing guaranteed stones near spawn: %s" % [starting_counts])
		return false

	if int(starting_counts.get(WorldResourceType.GRASS, 0)) < 10:
		printerr("Missing guaranteed grass near spawn: %s" % [starting_counts])
		return false

	if int(starting_counts.get(WorldResourceType.FOOD, 0)) < 3:
		printerr("Missing guaranteed food near spawn: %s" % [starting_counts])
		return false

	for marker in map_data.resource_markers:
		if not map_data.is_in_bounds(marker.cell_position):
			printerr("Resource marker outside the map: %s" % marker.id)
			return false

		var marker_cell: WorldCellData = map_data.get_cell(marker.cell_position)

		if marker_cell.resource_id != marker.id:
			printerr("Resource marker cell is not reserved: %s" % marker.id)
			return false

		if absf(marker.display_offset.x) > 22.0 or absf(marker.display_offset.y) > 22.0:
			printerr("Resource marker offset is outside the allowed range: %s" % marker.id)
			return false

		if marker.display_offset.length() < 1.0:
			printerr("Resource marker offset is too close to cell center: %s" % marker.id)
			return false

	return true

func _validate_stage_four_map(map_data: WorldMapData) -> bool:
	var poi_counts := map_data.count_points_of_interest_by_type()

	if int(poi_counts.get(WorldPointOfInterestType.VILLAGE, 0)) != 1:
		printerr("Expected exactly one village. Counts=%s" % [poi_counts])
		return false

	if int(poi_counts.get(WorldPointOfInterestType.ABANDONED_SHRINE, 0)) != 1:
		printerr("Expected exactly one abandoned shrine. Counts=%s" % [poi_counts])
		return false

	if int(poi_counts.get(WorldPointOfInterestType.CAVE_ENTRANCE, 0)) != 1:
		printerr("Expected exactly one cave entrance. Counts=%s" % [poi_counts])
		return false

	if int(poi_counts.get(WorldPointOfInterestType.SPIRIT_VEIN, 0)) != 3:
		printerr("Expected exactly three spirit veins. Counts=%s" % [poi_counts])
		return false

	if int(poi_counts.get(WorldPointOfInterestType.BOSS_ALTAR, 0)) != 1:
		printerr("Expected exactly one boss altar. Counts=%s" % [poi_counts])
		return false

	var occupied_cells: Dictionary = {}

	for marker in map_data.points_of_interest:
		if not _validate_point_of_interest_marker(map_data, marker):
			return false

		if occupied_cells.has(marker.cell_position):
			printerr("Overlapping points of interest at %s." % marker.cell_position)
			return false

		occupied_cells[marker.cell_position] = marker.id

	for outer_index in range(map_data.points_of_interest.size()):
		var outer_marker: WorldPointOfInterestData = map_data.points_of_interest[outer_index]

		for inner_index in range(outer_index + 1, map_data.points_of_interest.size()):
			var inner_marker: WorldPointOfInterestData = map_data.points_of_interest[inner_index]
			var minimum_distance: float = float(min(
				outer_marker.minimum_distance_from_other_poi,
				inner_marker.minimum_distance_from_other_poi
			))

			if outer_marker.cell_position.distance_to(inner_marker.cell_position) < minimum_distance:
				printerr("Points of interest are too close: %s and %s" % [outer_marker.id, inner_marker.id])
				return false

	return true

func _validate_point_of_interest_marker(map_data: WorldMapData, marker: WorldPointOfInterestData) -> bool:
	if not map_data.is_in_bounds(marker.cell_position):
		printerr("Point of interest outside map: %s" % marker.id)
		return false

	var cell: WorldCellData = map_data.get_cell(marker.cell_position)

	if cell.point_of_interest_id != marker.id:
		printerr("Point of interest cell is not reserved: %s" % marker.id)
		return false

	if not cell.has_structure:
		printerr("Point of interest cell is not marked as structure: %s" % marker.id)
		return false

	if not cell.resource_id.is_empty():
		printerr("Point of interest overlaps a resource: %s" % marker.id)
		return false

	if not _is_allowed_poi_biome(marker.poi_type, cell.biome_id):
		printerr(
			"Point of interest has invalid biome: %s biome=%s"
			% [marker.id, BiomeType.get_display_name(cell.biome_id)]
		)
		return false

	var spawn_distance := marker.cell_position.distance_to(map_data.spawn_cell)

	if spawn_distance < float(marker.minimum_distance_from_spawn):
		printerr("Point of interest too close to spawn: %s distance=%s" % [marker.id, spawn_distance])
		return false

	if spawn_distance > float(_get_poi_maximum_spawn_distance(marker.poi_type)):
		printerr("Point of interest too far from spawn: %s distance=%s" % [marker.id, spawn_distance])
		return false

	return true

func _is_allowed_poi_biome(poi_type: String, biome_id: int) -> bool:
	match poi_type:
		WorldPointOfInterestType.VILLAGE:
			return biome_id == BiomeType.Id.MORTAL_VALLEY
		WorldPointOfInterestType.ABANDONED_SHRINE:
			return biome_id == BiomeType.Id.MORTAL_VALLEY or biome_id == BiomeType.Id.SPIRIT_BAMBOO_FOREST
		WorldPointOfInterestType.CAVE_ENTRANCE:
			return biome_id != BiomeType.Id.YIN_MIST_SWAMP
		WorldPointOfInterestType.SPIRIT_VEIN:
			return biome_id == BiomeType.Id.SPIRIT_BAMBOO_FOREST or biome_id == BiomeType.Id.SWORD_GRAVE_WASTELAND
		WorldPointOfInterestType.BOSS_ALTAR:
			return biome_id == BiomeType.Id.SWORD_GRAVE_WASTELAND
		_:
			return false

func _get_poi_maximum_spawn_distance(poi_type: String) -> int:
	match poi_type:
		WorldPointOfInterestType.VILLAGE:
			return 34
		WorldPointOfInterestType.ABANDONED_SHRINE:
			return 50
		WorldPointOfInterestType.CAVE_ENTRANCE:
			return 140
		WorldPointOfInterestType.SPIRIT_VEIN:
			return 160
		WorldPointOfInterestType.BOSS_ALTAR:
			return 220
		_:
			return 0

func _validate_stage_five_map(map_data: WorldMapData) -> bool:
	if map_data.road_paths.size() < map_data.points_of_interest.size():
		printerr(
			"Expected at least one road path per point of interest. paths=%s poi=%s"
			% [map_data.road_paths.size(), map_data.points_of_interest.size()]
		)
		return false

	if map_data.count_road_cells() <= 0:
		printerr("Expected generated road cells.")
		return false

	var road_graph := _build_road_graph(map_data)

	if not road_graph.has("spawn"):
		printerr("Road graph does not include spawn.")
		return false

	var reachable_ids := _collect_reachable_road_ids(road_graph, "spawn")

	for point_of_interest in map_data.points_of_interest:
		if not reachable_ids.has(point_of_interest.id):
			printerr("Point of interest is not reachable by roads: %s" % point_of_interest.id)
			return false

	if not _has_direct_spawn_to_village_path(map_data):
		printerr("Expected a direct road path from spawn to village.")
		return false

	for path in map_data.road_paths:
		if not _validate_road_path_cells(map_data, path):
			return false

	return true

func _build_road_graph(map_data: WorldMapData) -> Dictionary:
	var graph: Dictionary = {}

	for path in map_data.road_paths:
		if not graph.has(path.start_id):
			graph[path.start_id] = []

		if not graph.has(path.end_id):
			graph[path.end_id] = []

		graph[path.start_id].append(path.end_id)
		graph[path.end_id].append(path.start_id)

	return graph

func _collect_reachable_road_ids(graph: Dictionary, start_id: String) -> Dictionary:
	var reachable: Dictionary = {}
	var queue: Array[String] = [start_id]
	reachable[start_id] = true

	while not queue.is_empty():
		var current_id: String = queue.pop_front()
		var neighbors: Array = graph.get(current_id, [])

		for neighbor in neighbors:
			if reachable.has(neighbor):
				continue

			reachable[neighbor] = true
			queue.append(neighbor)

	return reachable

func _has_direct_spawn_to_village_path(map_data: WorldMapData) -> bool:
	for path in map_data.road_paths:
		var connects_spawn_and_village := (
			path.start_id == "spawn"
			and path.end_id.begins_with(WorldPointOfInterestType.VILLAGE)
		) or (
			path.end_id == "spawn"
			and path.start_id.begins_with(WorldPointOfInterestType.VILLAGE)
		)

		if connects_spawn_and_village:
			return true

	return false

func _validate_road_path_cells(map_data: WorldMapData, path: WorldRoadPathData) -> bool:
	if path.cells.is_empty():
		printerr("Road path is empty: %s" % path.id)
		return false

	if path.cells.front() != path.start_cell:
		printerr("Road path does not start at its start cell: %s" % path.id)
		return false

	if path.cells.back() != path.end_cell:
		printerr("Road path does not end at its end cell: %s" % path.id)
		return false

	for index in range(path.cells.size()):
		var cell_position: Vector2i = path.cells[index]

		if not map_data.is_in_bounds(cell_position):
			printerr("Road path cell is outside the map: %s" % path.id)
			return false

		var cell: WorldCellData = map_data.get_cell(cell_position)

		if not cell.has_road:
			printerr("Road path cell is not marked as road: %s" % path.id)
			return false

		if cell.has_water or not cell.is_walkable:
			printerr("Road path crosses blocked terrain: %s at %s" % [path.id, cell_position])
			return false

		var is_endpoint := index == 0 or index == path.cells.size() - 1

		if not is_endpoint and cell.has_structure:
			printerr("Road path crosses a structure: %s at %s" % [path.id, cell_position])
			return false

	return true

func _finish(generator: Node, exit_code: int) -> void:
	if is_instance_valid(generator):
		generator.free()

	quit(exit_code)
