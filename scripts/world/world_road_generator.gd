class_name WorldRoadGenerator
extends RefCounted

const SPAWN_ANCHOR_ID: String = "spawn"

## Builds an AStarGrid2D road network connecting spawn and all key points.
func generate_roads(map_data: WorldMapData) -> void:
	map_data.clear_roads()

	var connected_anchors: Array[WorldRoadAnchorData] = []
	var remaining_anchors := _collect_point_of_interest_anchors(map_data)
	var spawn_anchor := WorldRoadAnchorData.new()
	spawn_anchor.setup(SPAWN_ANCHOR_ID, map_data.spawn_cell)
	connected_anchors.append(spawn_anchor)

	_connect_village_first(map_data, connected_anchors, remaining_anchors)
	_connect_remaining_anchors(map_data, connected_anchors, remaining_anchors)

func _connect_village_first(
	map_data: WorldMapData,
	connected_anchors: Array[WorldRoadAnchorData],
	remaining_anchors: Array[WorldRoadAnchorData]
) -> void:
	for index in range(remaining_anchors.size()):
		var anchor := remaining_anchors[index]

		if not anchor.id.begins_with(WorldPointOfInterestType.VILLAGE):
			continue

		if _connect_anchors(map_data, connected_anchors[0], anchor):
			connected_anchors.append(anchor)
			remaining_anchors.remove_at(index)

		return

func _connect_remaining_anchors(
	map_data: WorldMapData,
	connected_anchors: Array[WorldRoadAnchorData],
	remaining_anchors: Array[WorldRoadAnchorData]
) -> void:
	while not remaining_anchors.is_empty():
		var best_connected_index := -1
		var best_remaining_index := -1
		var best_distance := INF

		for connected_index in range(connected_anchors.size()):
			var connected_anchor := connected_anchors[connected_index]

			for remaining_index in range(remaining_anchors.size()):
				var remaining_anchor := remaining_anchors[remaining_index]
				var distance := connected_anchor.cell_position.distance_to(remaining_anchor.cell_position)

				if distance >= best_distance:
					continue

				best_connected_index = connected_index
				best_remaining_index = remaining_index
				best_distance = distance

		if best_connected_index < 0 or best_remaining_index < 0:
			return

		var start_anchor := connected_anchors[best_connected_index]
		var end_anchor := remaining_anchors[best_remaining_index]

		if _connect_anchors(map_data, start_anchor, end_anchor):
			connected_anchors.append(end_anchor)

		remaining_anchors.remove_at(best_remaining_index)

func _collect_point_of_interest_anchors(map_data: WorldMapData) -> Array[WorldRoadAnchorData]:
	var anchors: Array[WorldRoadAnchorData] = []

	for point_of_interest in map_data.points_of_interest:
		var anchor := WorldRoadAnchorData.new()
		anchor.setup(point_of_interest.id, point_of_interest.cell_position)
		anchors.append(anchor)

	return anchors

func _connect_anchors(map_data: WorldMapData, start_anchor: WorldRoadAnchorData, end_anchor: WorldRoadAnchorData) -> bool:
	var path_cells := _find_path(map_data, start_anchor.cell_position, end_anchor.cell_position)

	if path_cells.is_empty():
		push_warning("Could not generate road path from %s to %s." % [start_anchor.id, end_anchor.id])
		return false

	var path := WorldRoadPathData.new()
	path.setup(
		"road_%02d" % map_data.road_paths.size(),
		start_anchor.id,
		end_anchor.id,
		start_anchor.cell_position,
		end_anchor.cell_position,
		path_cells
	)
	map_data.add_road_path(path)
	return true

func _find_path(map_data: WorldMapData, start_cell: Vector2i, end_cell: Vector2i) -> Array[Vector2i]:
	var astar_grid := AStarGrid2D.new()
	astar_grid.region = Rect2i(Vector2i.ZERO, Vector2i(map_data.width, map_data.height))
	astar_grid.cell_size = Vector2(1.0, 1.0)
	astar_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_NEVER
	astar_grid.update()

	for x in range(map_data.width):
		for y in range(map_data.height):
			var cell_position := Vector2i(x, y)
			var cell: WorldCellData = map_data.cells[x][y]

			astar_grid.set_point_solid(
				cell_position,
				_is_solid_for_road(cell, cell_position, start_cell, end_cell)
			)
			astar_grid.set_point_weight_scale(cell_position, _get_road_weight(cell))

	var raw_path: Array = astar_grid.get_id_path(start_cell, end_cell)
	var result: Array[Vector2i] = []

	for point in raw_path:
		result.append(point)

	return result

func _is_solid_for_road(
	cell: WorldCellData,
	cell_position: Vector2i,
	start_cell: Vector2i,
	end_cell: Vector2i
) -> bool:
	if cell_position == start_cell or cell_position == end_cell:
		return false

	if not cell.is_walkable or cell.has_water:
		return true

	if cell.has_structure or not cell.point_of_interest_id.is_empty():
		return true

	return false

func _get_road_weight(cell: WorldCellData) -> float:
	var base_weight := 1.0

	match cell.biome_id:
		BiomeType.Id.MORTAL_VALLEY:
			base_weight = 1.0
		BiomeType.Id.SPIRIT_BAMBOO_FOREST:
			base_weight = 2.0
		BiomeType.Id.CORRUPTED_WOOD_FOREST:
			base_weight = 4.0
		BiomeType.Id.YIN_MIST_SWAMP:
			base_weight = 8.0
		BiomeType.Id.SWORD_GRAVE_WASTELAND:
			base_weight = 5.0

	if not cell.resource_id.is_empty():
		base_weight += 8.0

	if cell.has_road:
		base_weight *= 0.45

	return base_weight
