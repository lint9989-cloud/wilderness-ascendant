extends SceneTree

const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const ResourceNodeCatalogScript := preload("res://scripts/resources/resource_node_catalog.gd")
const WorldResourceLayerScript := preload("res://scripts/map/world_resource_instance_layer.gd")

func _init() -> void:
	var passed := true
	var first_map := _generate_map(1001)
	var repeat_map := _generate_map(1001)
	var second_map := _generate_map(1002)
	passed = _validate_required_materials_exist(first_map) and passed
	passed = _validate_marker_cells(first_map) and passed
	passed = _validate_fallback_instances_visible(first_map) and passed
	passed = _expect_true("same seed keeps ecology signature", first_map.build_reproduction_signature() == repeat_map.build_reproduction_signature()) and passed
	passed = _expect_true("different seed changes ecology signature", first_map.build_reproduction_signature() != second_map.build_reproduction_signature()) and passed
	if passed:
		print("Ecology resource generation test passed.")
		quit(0)
	else:
		quit(1)

func _generate_map(seed: int) -> WorldMapData:
	var generator := WorldGenerator.new()
	generator.world_seed = seed
	generator.use_random_seed = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	generator.generate_ecology_resources = true
	var map_data := generator.generate_world(seed)
	generator.free()
	return map_data

func _validate_required_materials_exist(map_data: WorldMapData) -> bool:
	var counts: Dictionary = {}
	for marker in map_data.resource_markers:
		counts[marker.resource_type] = int(counts.get(marker.resource_type, 0)) + 1
	var required := _get_expected_ecology_material_ids()
	for material_id in required:
		if int(counts.get(material_id, 0)) <= 0:
			return _fail("missing ecology material: %s counts=%s" % [material_id, counts])
	return true

func _validate_marker_cells(map_data: WorldMapData) -> bool:
	var expected_biomes_by_material := _get_expected_biomes_by_material()

	for marker in map_data.resource_markers:
		if not map_data.is_in_bounds(marker.cell_position):
			return _fail("marker outside map: %s" % marker.id)

		var cell: WorldCellData = map_data.get_cell(marker.cell_position)

		if cell.resource_id != marker.id:
			return _fail("marker does not reserve cell: %s" % marker.id)

		if not cell.is_walkable or cell.has_water or cell.has_structure or not cell.point_of_interest_id.is_empty():
			return _fail("marker placed on blocked cell: %s" % marker.id)

		if expected_biomes_by_material.has(marker.resource_type):
			var allowed_biomes: Array[int] = expected_biomes_by_material[marker.resource_type]

			if not allowed_biomes.has(cell.biome_id):
				return _fail("marker biome does not match ecology catalog: %s" % marker.id)

	return true

func _validate_fallback_instances_visible(_map_data: WorldMapData) -> bool:
	var synthetic_map := WorldMapData.new()
	synthetic_map.setup(77, 2, 2, 64)

	var marker := WorldResourceMarkerData.new()
	marker.setup(
		"spirit_herb_0000",
		MaterialCatalogScript.SPIRIT_HERB,
		Vector2i(0, 0),
		Vector2(3.0, 4.0),
		Vector2(35.0, 36.0),
		28.0,
		4
	)
	synthetic_map.add_resource_marker(marker)

	var resource_layer: WorldResourceInstanceLayer = WorldResourceLayerScript.new()
	resource_layer.set_map_data(synthetic_map)

	var expected_count := synthetic_map.resource_markers.size()
	var actual_count := resource_layer.count_available_resources()

	if actual_count != expected_count:
		resource_layer.free()
		return _fail("fallback resource instance count mismatch: %s != %s" % [actual_count, expected_count])

	var found_spirit_herb := false

	for child in resource_layer.get_children():
		var instance := child as WorldResourceInstance

		if instance == null:
			continue

		if instance.resource_type == MaterialCatalogScript.SPIRIT_HERB:
			found_spirit_herb = (
				instance.can_gather()
				and instance.gather_amount == 4
				and not instance.get_display_name().is_empty()
				and instance.get_display_name() != instance.resource_type
			)
			break

	resource_layer.free()
	return _expect_true("generic fallback can display and gather spirit herb", found_spirit_herb)

func _get_expected_ecology_material_ids() -> Array[String]:
	var ids: Array[String] = []

	for biome_id in BiomeType.get_all_ids():
		for definition in ResourceNodeCatalogScript.get_nodes_for_biome(biome_id):
			if not ids.has(definition.material_id):
				ids.append(definition.material_id)

	return ids

func _get_expected_biomes_by_material() -> Dictionary:
	var result: Dictionary = {}

	for biome_id in BiomeType.get_all_ids():
		for definition in ResourceNodeCatalogScript.get_nodes_for_biome(biome_id):
			if not result.has(definition.material_id):
				var empty_biomes: Array[int] = []
				result[definition.material_id] = empty_biomes

			var allowed_biomes: Array[int] = result[definition.material_id]

			if not allowed_biomes.has(biome_id):
				allowed_biomes.append(biome_id)

	return result

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value

func _fail(message: String) -> bool:
	printerr("Failed: %s" % message)
	return false
