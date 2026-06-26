extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingConstructionControllerScript := preload("res://scripts/buildings/building_construction_controller.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_construction_flow()
	passed = _validate_player_live_construction_path() and passed
	passed = _validate_legacy_campfire_uses_construction_controller() and passed
	if passed:
		print("Building construction flow test passed.")
		quit(0)
	else:
		quit(1)

func _validate_construction_flow() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)

	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	var building_layer := WorldBuildingLayerScript.new()
	building_layer.campfire_scene = CAMPFIRE_SCENE
	building_layer.generic_building_scene = GENERIC_BUILDING_SCENE
	host.add_child(building_layer)
	host.add_child(player)

	var controller := BuildingConstructionControllerScript.new()
	host.add_child(controller)
	controller.setup_for_tests(player, building_layer, map_data)

	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 99)
	inventory.add_item(MaterialCatalogScript.STONE, 99)
	inventory.add_item(MaterialCatalogScript.GRASS, 99)
	inventory.add_item(MaterialCatalogScript.VINE, 99)

	var campfire_ok: bool = controller.try_build_at_cell(BuildingCatalogScript.CAMPFIRE, map_data.spawn_cell)
	var duplicate_campfire_ok: bool = controller.try_build_at_cell(BuildingCatalogScript.CAMPFIRE, map_data.spawn_cell)
	var duplicate_campfire_error: String = controller.get_last_error()
	var chest_cell := _find_clear_cell_near_spawn(map_data, Vector2i(2, 0))
	var alchemy_cell := _find_clear_cell_near_spawn(map_data, Vector2i(4, 0))
	var chest_ok: bool = controller.try_build_at_cell(BuildingCatalogScript.SIMPLE_CHEST, chest_cell)
	var chest_error: String = controller.get_last_error()
	var alchemy_locked: bool = controller.try_build_at_cell(BuildingCatalogScript.ALCHEMY_FURNACE, alchemy_cell)
	var alchemy_error: String = controller.get_last_error()
	var missing_building_ok: bool = controller.try_build_at_cell("missing_building", map_data.spawn_cell)
	var missing_building_error: String = controller.get_last_error()

	var passed := (
		_expect_true("campfire can be built", campfire_ok)
		and _expect_true("campfire count changed", building_layer.count_campfires() == 1)
		and _expect_true("campfire consumes wood", inventory.get_count(MaterialCatalogScript.WOOD) == 96)
		and _expect_true("duplicate campfire on occupied logic cell fails", not duplicate_campfire_ok)
		and _expect_true("duplicate campfire failure is invalid placement", duplicate_campfire_error == "invalid_placement")
		and _expect_true("duplicate campfire does not consume wood", inventory.get_count(MaterialCatalogScript.WOOD) == 96)
		and _expect_true("chest fails because processed materials are missing", not chest_ok)
		and _expect_true("chest failure reason is missing materials", chest_error == "missing_materials")
		and _expect_true("alchemy furnace locked at mortal realm", not alchemy_locked)
		and _expect_true("alchemy failure reason is realm lock", alchemy_error == "realm_locked")
		and _expect_true("missing building id fails", not missing_building_ok)
		and _expect_true("missing building reason is unknown id", missing_building_error == "unknown_building")
	)

	host.free()
	return passed

func _validate_player_live_construction_path() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)

	var map_data := _generate_map()
	var generator := WorldGenerator.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	generator.last_map_data = map_data
	host.add_child(generator)
	var player := GamePlayerScript.new()
	player.name = "GamePlayer"
	player.world_generator_path = NodePath("../WorldGenerator")
	player.construction_controller_path = NodePath("../BuildingConstructionController")

	var building_layer := WorldBuildingLayerScript.new()
	building_layer.name = "BuildingLayer"
	building_layer.campfire_scene = CAMPFIRE_SCENE
	building_layer.generic_building_scene = GENERIC_BUILDING_SCENE

	var controller := BuildingConstructionControllerScript.new()
	controller.name = "BuildingConstructionController"

	host.add_child(building_layer)
	host.add_child(player)
	host.add_child(controller)
	controller.setup_for_tests(player, building_layer, map_data)
	player._ready()

	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)
	player.global_position = map_data.cell_to_world_center(map_data.spawn_cell)

	var built: bool = player.build_catalog_building(BuildingCatalogScript.CAMPFIRE)
	var spawn_cell := map_data.get_cell(map_data.spawn_cell)
	var passed := (
		_expect_true("player live construction path builds campfire", built)
		and _expect_true("player construction uses building layer", building_layer.count_campfires() == 1)
		and _expect_true("player construction reserves logic map", spawn_cell.has_structure)
	)

	host.free()
	return passed

func _validate_legacy_campfire_uses_construction_controller() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)

	var map_data := _generate_map()
	var generator := WorldGenerator.new()
	generator.name = "WorldGenerator"
	generator.auto_generate_on_ready = false
	generator.last_map_data = map_data
	host.add_child(generator)
	var player := GamePlayerScript.new()
	player.name = "GamePlayer"
	player.world_generator_path = NodePath("../WorldGenerator")
	player.construction_controller_path = NodePath("../BuildingConstructionController")

	var building_layer := WorldBuildingLayerScript.new()
	building_layer.name = "BuildingLayer"
	building_layer.campfire_scene = CAMPFIRE_SCENE
	building_layer.generic_building_scene = GENERIC_BUILDING_SCENE

	var controller := BuildingConstructionControllerScript.new()
	controller.name = "BuildingConstructionController"

	host.add_child(building_layer)
	host.add_child(player)
	host.add_child(controller)
	controller.setup_for_tests(player, building_layer, map_data)
	player._ready()
	player.global_position = map_data.cell_to_world_center(map_data.spawn_cell)

	var inventory := player.get_inventory()
	inventory.add_item(PlayerCraftingSystem.CAMPFIRE, 1)
	var placed := player.place_campfire()
	var spawn_cell := map_data.get_cell(map_data.spawn_cell)
	inventory.add_item(PlayerCraftingSystem.CAMPFIRE, 1)
	var duplicate_placed := player.place_campfire()

	var passed := (
		_expect_true("legacy campfire item places through controller", placed)
		and _expect_true("legacy campfire reserves logic map", spawn_cell.has_structure)
		and _expect_true("legacy duplicate campfire is rejected", not duplicate_placed)
		and _expect_true("legacy duplicate campfire refunds item", inventory.get_count(PlayerCraftingSystem.CAMPFIRE) == 1)
		and _expect_true("legacy duplicate does not add visible fire", building_layer.count_campfires() == 1)
	)

	host.free()
	return passed

func _generate_map() -> WorldMapData:
	var generator := WorldGenerator.new()
	generator.world_seed = 1001
	generator.use_random_seed = false
	generator.generate_points_of_interest = false
	generator.generate_roads = false
	generator.generate_ecology_resources = false
	var map_data := generator.generate_world(1001)
	generator.free()
	return map_data

func _find_clear_cell_near_spawn(map_data: WorldMapData, preferred_offset: Vector2i) -> Vector2i:
	var preferred_cell := map_data.spawn_cell + preferred_offset
	if _is_clear_build_cell(map_data, preferred_cell):
		return preferred_cell

	for radius in range(1, 10):
		for x in range(-radius, radius + 1):
			for y in range(-radius, radius + 1):
				var candidate := map_data.spawn_cell + preferred_offset + Vector2i(x, y)
				if _is_clear_build_cell(map_data, candidate):
					return candidate

	return map_data.spawn_cell

func _is_clear_build_cell(map_data: WorldMapData, cell_position: Vector2i) -> bool:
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
