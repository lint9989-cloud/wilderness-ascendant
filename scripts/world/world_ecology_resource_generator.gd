class_name WorldEcologyResourceGenerator
extends RefCounted

const ResourceNodeCatalogScript := preload("res://scripts/resources/resource_node_catalog.gd")
const ResourceNodeDefinitionScript := preload("res://scripts/resources/resource_node_definition.gd")

const ECOLOGY_SEED_OFFSET: int = 12021
const CELLS_PER_RESOURCE: int = 160
const DISPLAY_OFFSET_LIMIT: float = 22.0
const MINIMUM_OFFSET_DISTANCE: float = 1.0

var _rng := RandomNumberGenerator.new()

## Adds deterministic biome ecology resource markers to generated logical map data.
func generate_ecology_resources(map_data: WorldMapData, world_seed: int) -> void:
	if map_data == null:
		return

	_rng.seed = world_seed + ECOLOGY_SEED_OFFSET

	for biome_id in BiomeType.get_all_ids():
		var definitions: Array[ResourceNodeDefinitionScript] = ResourceNodeCatalogScript.get_nodes_for_biome(biome_id)

		if definitions.is_empty():
			continue

		var candidates := _collect_candidate_cells(map_data, biome_id)

		if candidates.is_empty():
			continue

		_place_resources_for_biome(map_data, candidates, definitions)

func _place_resources_for_biome(
	map_data: WorldMapData,
	candidates: Array[Vector2i],
	definitions: Array[ResourceNodeDefinitionScript]
) -> void:
	var target_count := _get_target_count(candidates.size(), definitions.size())
	var placed_count := 0

	for definition in definitions:
		if candidates.is_empty():
			return

		var cell_position := _take_random_cell(candidates)

		if _add_resource_marker(map_data, cell_position, definition):
			placed_count += 1

	while placed_count < target_count and not candidates.is_empty():
		var definition := _choose_weighted_definition(definitions)
		var cell_position := _take_random_cell(candidates)

		if _add_resource_marker(map_data, cell_position, definition):
			placed_count += 1

func _collect_candidate_cells(map_data: WorldMapData, biome_id: int) -> Array[Vector2i]:
	var candidates: Array[Vector2i] = []

	for x in range(map_data.width):
		for y in range(map_data.height):
			var cell_position := Vector2i(x, y)

			if not _can_place_resource(map_data, cell_position, biome_id):
				continue

			candidates.append(cell_position)

	return candidates

func _can_place_resource(map_data: WorldMapData, cell_position: Vector2i, biome_id: int) -> bool:
	if not map_data.is_in_bounds(cell_position):
		return false

	var cell: WorldCellData = map_data.get_cell(cell_position)

	if cell == null:
		return false

	return (
		cell.biome_id == biome_id
		and cell.is_walkable
		and not cell.has_water
		and not cell.has_structure
		and cell.resource_id.is_empty()
		and cell.point_of_interest_id.is_empty()
	)

func _get_target_count(candidate_count: int, definition_count: int) -> int:
	var density_count := int(round(float(candidate_count) / float(CELLS_PER_RESOURCE)))
	return mini(candidate_count, maxi(definition_count, density_count))

func _choose_weighted_definition(definitions: Array[ResourceNodeDefinitionScript]) -> ResourceNodeDefinitionScript:
	var total_weight := 0.0

	for definition in definitions:
		total_weight += definition.weight

	if total_weight <= 0.0:
		return definitions[_rng.randi_range(0, definitions.size() - 1)]

	var roll := _rng.randf_range(0.0, total_weight)
	var cumulative_weight := 0.0

	for definition in definitions:
		cumulative_weight += definition.weight

		if roll <= cumulative_weight:
			return definition

	return definitions[definitions.size() - 1]

func _take_random_cell(candidates: Array[Vector2i]) -> Vector2i:
	var index := _rng.randi_range(0, candidates.size() - 1)
	var cell_position := candidates[index]
	candidates.remove_at(index)
	return cell_position

func _add_resource_marker(
	map_data: WorldMapData,
	cell_position: Vector2i,
	definition: ResourceNodeDefinitionScript
) -> bool:
	if not _can_place_resource(map_data, cell_position, definition.biome_id):
		return false

	var marker_index := map_data.resource_markers.size()
	var marker_id := "%s_%04d" % [definition.material_id, marker_index]
	var display_offset := _create_display_offset(definition.placement_radius)
	var world_position := map_data.cell_to_world_center(cell_position) + display_offset
	var marker := WorldResourceMarkerData.new()

	marker.setup(
		marker_id,
		definition.material_id,
		cell_position,
		display_offset,
		world_position,
		definition.placement_radius,
		definition.gather_amount
	)
	map_data.add_resource_marker(marker)
	return true

func _create_display_offset(placement_radius: float) -> Vector2:
	var offset_limit := minf(DISPLAY_OFFSET_LIMIT, placement_radius)
	var offset := Vector2(
		_rng.randf_range(-offset_limit, offset_limit),
		_rng.randf_range(-offset_limit, offset_limit)
	)

	if offset.length() < MINIMUM_OFFSET_DISTANCE:
		offset = Vector2(MINIMUM_OFFSET_DISTANCE + 2.0, 0.0).rotated(_rng.randf_range(0.0, TAU))

	return offset
