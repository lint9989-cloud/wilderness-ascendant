extends SceneTree

const BuildingBlueprintDataScript := preload("res://scripts/buildings/building_blueprint_data.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const BuildingPlacementValidatorScript := preload("res://scripts/buildings/building_placement_validator.gd")

func _init() -> void:
	var passed := true
	passed = _validate_basic_placement_rules() and passed
	passed = _validate_multicell_resource_overlap() and passed
	passed = _validate_blueprint_progress() and passed

	if passed:
		print("Building placement validator test passed.")
		quit(0)
	else:
		quit(1)

func _generate_map() -> WorldMapData:
	var generator := WorldGenerator.new()
	generator.world_seed = 1001
	generator.use_random_seed = false
	generator.generate_points_of_interest = true
	generator.generate_roads = true
	generator.generate_ecology_resources = true
	var map_data := generator.generate_world(1001)
	generator.free()
	return map_data

func _validate_basic_placement_rules() -> bool:
	var map_data := _generate_map()
	var validator := BuildingPlacementValidatorScript.new()
	var passed := true
	passed = _expect_true(
		"campfire can be placed at spawn",
		validator.can_place_building(map_data, BuildingCatalogScript.CAMPFIRE, map_data.spawn_cell)
	) and passed
	passed = _expect_true(
		"outside map placement is rejected",
		not validator.can_place_building(map_data, BuildingCatalogScript.CAMPFIRE, Vector2i(-1, -1))
	) and passed
	passed = _expect_true(
		"unknown building placement is rejected",
		not validator.can_place_building(map_data, "missing_building", map_data.spawn_cell)
	) and passed
	passed = _expect_true(
		"null map placement is rejected",
		not validator.can_place_building(null, BuildingCatalogScript.CAMPFIRE, Vector2i.ZERO)
	) and passed

	var resource_cell := _find_resource_cell(map_data)
	if resource_cell == Vector2i(-1, -1):
		return _fail("generated map has no resource marker cells")

	passed = _expect_true(
		"placement on resource marker cell is rejected",
		not validator.can_place_building(map_data, BuildingCatalogScript.CAMPFIRE, resource_cell)
	) and passed
	return passed

func _validate_multicell_resource_overlap() -> bool:
	var map_data := _generate_map()
	var anchor_cell := _find_two_cell_clear_anchor(map_data)
	if anchor_cell == Vector2i(-1, -1):
		return _fail("could not find clear two-cell placement anchor")

	var resource_cell := anchor_cell + Vector2i(1, 0)
	var cell: WorldCellData = map_data.get_cell(resource_cell)
	cell.resource_id = "test_blocking_resource"

	var validator := BuildingPlacementValidatorScript.new()
	return _expect_true(
		"multi-cell building rejects resource overlap inside footprint",
		not validator.can_place_building(map_data, BuildingCatalogScript.SIMPLE_WORKSHOP, anchor_cell)
	)

func _validate_blueprint_progress() -> bool:
	var materials: Dictionary = {"tree": 3, "stone": 1}
	var blueprint := BuildingBlueprintDataScript.new()
	blueprint.setup(
		"blueprint_001",
		BuildingCatalogScript.CAMPFIRE,
		Vector2i(4, 5),
		Vector2(288.0, 352.0),
		materials,
		2.0
	)
	materials["tree"] = 99

	var passed := true
	passed = _expect_true("blueprint duplicates required materials", int(blueprint.required_materials["tree"]) == 3) and passed
	passed = _expect_true("blueprint starts with zero progress", blueprint.progress == 0.0) and passed
	passed = _expect_true("blueprint starts incomplete", not blueprint.is_complete()) and passed
	blueprint.add_work(0.75)
	passed = _expect_true("blueprint records partial work", is_equal_approx(blueprint.progress, 0.75)) and passed
	blueprint.add_work(-4.0)
	passed = _expect_true("blueprint progress clamps at zero", blueprint.progress == 0.0) and passed
	blueprint.add_work(5.0)
	passed = _expect_true("blueprint progress clamps at required work", blueprint.progress == blueprint.required_work) and passed
	passed = _expect_true("blueprint reports complete at required work", blueprint.is_complete()) and passed

	var tiny_blueprint := BuildingBlueprintDataScript.new()
	tiny_blueprint.setup("blueprint_002", BuildingCatalogScript.CAMPFIRE, Vector2i.ZERO, Vector2.ZERO, {}, -10.0)
	return _expect_true("blueprint required work clamps to minimum", is_equal_approx(tiny_blueprint.required_work, 0.01)) and passed

func _find_resource_cell(map_data: WorldMapData) -> Vector2i:
	for marker in map_data.resource_markers:
		if map_data.is_in_bounds(marker.cell_position):
			return marker.cell_position

	return Vector2i(-1, -1)

func _find_two_cell_clear_anchor(map_data: WorldMapData) -> Vector2i:
	var start_x: int = maxi(map_data.spawn_cell.x - 8, 0)
	var end_x: int = mini(map_data.spawn_cell.x + 8, map_data.width - 2)
	var start_y: int = maxi(map_data.spawn_cell.y - 8, 0)
	var end_y: int = mini(map_data.spawn_cell.y + 8, map_data.height - 1)

	for x in range(start_x, end_x + 1):
		for y in range(start_y, end_y + 1):
			var anchor_cell := Vector2i(x, y)
			var second_cell := anchor_cell + Vector2i(1, 0)
			if _is_cell_clear_for_test(map_data, anchor_cell) and _is_cell_clear_for_test(map_data, second_cell):
				return anchor_cell

	return Vector2i(-1, -1)

func _is_cell_clear_for_test(map_data: WorldMapData, cell_position: Vector2i) -> bool:
	if not map_data.is_in_bounds(cell_position):
		return false

	var cell: WorldCellData = map_data.get_cell(cell_position)
	return (
		cell.is_walkable
		and not cell.has_water
		and not cell.has_structure
		and cell.resource_id.is_empty()
		and cell.point_of_interest_id.is_empty()
	)

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value

func _fail(message: String) -> bool:
	printerr("Failed: %s" % message)
	return false
