extends SceneTree

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")

func _init() -> void:
	var passed := _validate_recipe_catalog()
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

func _expect_true(label: String, value: bool) -> bool:
	if not value:
		printerr("Failed: %s" % label)
	return value
