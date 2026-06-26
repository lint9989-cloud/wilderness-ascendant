extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")
const ProductionControllerScript := preload("res://scripts/production/production_controller.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")
const WorldBuildingLayerScript := preload("res://scripts/map/world_building_layer.gd")
const GENERIC_BUILDING_SCENE := preload("res://scenes/buildings/generic_building.tscn")

func _init() -> void:
	var passed := _validate_recipe_catalog()
	passed = _validate_production_controller() and passed
	if passed:
		print("Production catalog/controller test passed.")
		quit(0)
	else:
		quit(1)

func _validate_recipe_catalog() -> bool:
	var alchemy_recipes: Array = ProductionCatalogScript.get_recipes_for_building(BuildingCatalogScript.ALCHEMY_FURNACE)
	var forge_recipes: Array = ProductionCatalogScript.get_recipes_for_building(BuildingCatalogScript.FORGE)
	var healing_recipe := ProductionCatalogScript.get_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var iron_axe_recipe := ProductionCatalogScript.get_recipe(ProductionCatalogScript.IRON_AXE)
	return (
		_expect_true("alchemy furnace has three recipes", alchemy_recipes.size() == 3)
		and _expect_true("forge has three recipes", forge_recipes.size() == 3)
		and _expect_true("minor healing pill belongs to alchemy furnace", healing_recipe.station_building_id == BuildingCatalogScript.ALCHEMY_FURNACE)
		and _expect_true("minor healing pill consumes herb", int(healing_recipe.input_materials[MaterialCatalogScript.HERB]) == 2)
		and _expect_true("iron axe belongs to forge", iron_axe_recipe.station_building_id == BuildingCatalogScript.FORGE)
		and _expect_true("iron axe outputs item id", iron_axe_recipe.output_item_id == PlayerCraftingSystem.IRON_AXE)
	)

func _validate_production_controller() -> bool:
	var host := Node2D.new()
	get_root().add_child(host)
	var player := GamePlayerScript.new()
	var layer := WorldBuildingLayerScript.new()
	layer.generic_building_scene = GENERIC_BUILDING_SCENE
	var controller := ProductionControllerScript.new()
	host.add_child(player)
	host.add_child(layer)
	host.add_child(controller)
	controller.setup_for_tests(player, layer, PlayerCultivationState.Realm.QI_CONDENSATION)
	var inventory := player.get_inventory()
	inventory.add_item(MaterialCatalogScript.HERB, 2)
	inventory.add_item(MaterialCatalogScript.SPIRIT_DEW, 1)
	var no_station_ok := controller.produce_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var no_station_error := controller.get_last_error()
	layer.place_building(BuildingCatalogScript.ALCHEMY_FURNACE, Vector2.ZERO)
	var produced := controller.produce_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var duplicate := controller.produce_recipe(ProductionCatalogScript.MINOR_HEALING_PILL)
	var forge_locked := controller.produce_recipe(ProductionCatalogScript.IRON_AXE)
	var passed := (
		_expect_true("production fails without station", not no_station_ok)
		and _expect_true("missing station error is explicit", no_station_error == "missing_station")
		and _expect_true("alchemy production succeeds near station", produced)
		and _expect_true("alchemy consumes herb", inventory.get_count(MaterialCatalogScript.HERB) == 0)
		and _expect_true("alchemy adds pill", inventory.get_count(PlayerCraftingSystem.MINOR_HEALING_PILL) == 1)
		and _expect_true("duplicate production fails without materials", not duplicate)
		and _expect_true("duplicate production preserves pill", inventory.get_count(PlayerCraftingSystem.MINOR_HEALING_PILL) == 1)
		and _expect_true("forge recipe is realm locked", not forge_locked and controller.get_last_error() == "realm_locked")
	)
	host.free()
	return passed

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
