extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const BuildingMenuHudScript := preload("res://scripts/ui/building_menu_hud.gd")
const BuildingConstructionControllerScript := preload("res://scripts/buildings/building_construction_controller.gd")
const BuildingBlueprintPreviewScript := preload("res://scripts/buildings/building_blueprint_preview.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const CAMPFIRE_SCENE := preload("res://scenes/buildings/campfire.tscn")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_building_menu_selects_blueprint()
	if passed:
		print("Building menu blueprint UI test passed.")
		quit(0)
	else:
		quit(1)

func _validate_building_menu_selects_blueprint() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var map_data := _generate_map()
	var player := GamePlayerScript.new()
	player.name = "GamePlayer"
	var layer := WorldBuildingLayerScript.new()
	layer.name = "BuildingLayer"
	layer.campfire_scene = CAMPFIRE_SCENE
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var preview := BuildingBlueprintPreviewScript.new()
	preview.name = "BuildingBlueprintPreview"
	var controller := BuildingConstructionControllerScript.new()
	controller.name = "BuildingConstructionController"
	var hud := BuildingMenuHudScript.new()
	hud.name = "BuildingMenuHud"
	hud.player_path = NodePath("../GamePlayer")
	hud.construction_controller_path = NodePath("../BuildingConstructionController")
	host.add_child(player)
	host.add_child(layer)
	host.add_child(preview)
	host.add_child(controller)
	host.add_child(hud)
	controller.setup_for_tests(player, layer, map_data, preview)
	hud._ready()

	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.WOOD, 3)
	inventory.add_item(MaterialCatalogScript.STONE, 1)
	inventory.add_item(MaterialCatalogScript.GRASS, 2)

	var prompt_text: String = hud.get_visible_debug_text()
	var selected: bool = hud.select_building(BuildingCatalogScript.CAMPFIRE)
	var passed := (
		_expect_true("building menu does not mention numeric build keys", not prompt_text.contains("6") and not prompt_text.contains("7"))
		and _expect_true("building menu selection starts blueprint", selected)
		and _expect_true("controller has active blueprint", controller.is_blueprint_active())
		and _expect_true("selected building id is exposed", hud.get_selected_building_id() == BuildingCatalogScript.CAMPFIRE)
		and _expect_true("gameplay input is locked while building menu is open", player.is_gameplay_input_blocked())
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
