extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingConstructionControllerScript := preload("res://scripts/buildings/building_construction_controller.gd")
const BuildingBlueprintPreviewScript := preload("res://scripts/buildings/building_blueprint_preview.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_confirm_and_cancel_flow()
	passed = _validate_invalid_confirm_preserves_materials() and passed
	if passed:
		print("Building blueprint mode test passed.")
		quit(0)
	else:
		quit(1)

func _validate_confirm_and_cancel_flow() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	var layer := WorldBuildingLayerScript.new()
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var preview := BuildingBlueprintPreviewScript.new()
	var controller := BuildingConstructionControllerScript.new()
	host.add_child(layer)
	host.add_child(preview)
	host.add_child(player)
	host.add_child(controller)
	controller.setup_for_tests(player, layer, map_data, preview)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)

	var started: bool = controller.start_blueprint(BuildingCatalogScript.CAMPFIRE)
	var updated: bool = controller.update_blueprint_cell(map_data.spawn_cell)
	var preview_cell_after_update: Vector2i = preview.get_preview_cell()
	var confirmed: bool = controller.confirm_blueprint()
	var occupied_cell := map_data.get_cell(map_data.spawn_cell)
	var restart: bool = controller.start_blueprint(BuildingCatalogScript.STRAW_MAT)
	controller.update_blueprint_cell(map_data.spawn_cell + Vector2i(3, 0))
	controller.cancel_blueprint()
	var passed := (
		_expect_true("blueprint starts", started)
		and _expect_true("blueprint is active after start", updated)
		and _expect_true("preview receives selected cell", preview_cell_after_update == map_data.spawn_cell)
		and _expect_true("confirm builds campfire", confirmed)
		and _expect_true("confirm exits blueprint mode", not controller.is_blueprint_active())
		and _expect_true("confirm hides preview", not preview.is_showing_blueprint())
		and _expect_true("confirm reserves map cell", occupied_cell.has_structure)
		and _expect_true("cancel can start a second blueprint", restart)
		and _expect_true("cancel exits blueprint mode", not controller.is_blueprint_active())
		and _expect_true("cancel hides preview", not preview.is_showing_blueprint())
	)
	host.free()
	return passed

func _validate_invalid_confirm_preserves_materials() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	var layer := WorldBuildingLayerScript.new()
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var preview := BuildingBlueprintPreviewScript.new()
	var controller := BuildingConstructionControllerScript.new()
	host.add_child(layer)
	host.add_child(preview)
	host.add_child(player)
	host.add_child(controller)
	controller.setup_for_tests(player, layer, map_data, preview)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)

	var started: bool = controller.start_blueprint(BuildingCatalogScript.CAMPFIRE)
	controller.update_blueprint_cell(Vector2i(-1, -1))
	var confirmed: bool = controller.confirm_blueprint()
	var passed := (
		_expect_true("invalid blueprint starts", started)
		and _expect_true("invalid confirm fails", not confirmed)
		and _expect_true("invalid confirm keeps blueprint active", controller.is_blueprint_active())
		and _expect_true("invalid confirm stores placement error", controller.get_last_error() == "invalid_placement")
		and _expect_true("invalid confirm preserves wood", inventory.get_count(MaterialCatalogScript.WOOD) == 3)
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

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
