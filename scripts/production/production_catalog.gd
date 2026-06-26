class_name ProductionCatalog
extends RefCounted

const ProductionRecipeDefinitionScript := preload("res://scripts/production/production_recipe_definition.gd")
const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

const MINOR_HEALING_PILL: String = "minor_healing_pill"
const DAO_HEART_PILL: String = "dao_heart_pill"
const BIGU_PILL: String = "bigu_pill"
const IRON_AXE: String = "iron_axe"
const IRON_PICKAXE: String = "iron_pickaxe"
const SWORD_BLANK: String = "sword_blank"

const CATEGORY_ALCHEMY: String = "alchemy"
const CATEGORY_FORGE: String = "forge"

## Returns every first-version station production recipe.
static func get_all_recipes() -> Array[ProductionRecipeDefinitionScript]:
	return [
		_create(MINOR_HEALING_PILL, "小还丹", BuildingCatalogScript.ALCHEMY_FURNACE, CATEGORY_ALCHEMY, {MaterialCatalogScript.HERB: 2, MaterialCatalogScript.SPIRIT_DEW: 1}, PlayerCraftingSystem.MINOR_HEALING_PILL, 1, PlayerCultivationState.Realm.QI_CONDENSATION),
		_create(DAO_HEART_PILL, "定心丹", BuildingCatalogScript.ALCHEMY_FURNACE, CATEGORY_ALCHEMY, {MaterialCatalogScript.SPIRIT_HERB: 2, MaterialCatalogScript.GHOSTLIGHT_GRASS: 1, MaterialCatalogScript.SPIRIT_STONE_SHARD: 1}, PlayerCraftingSystem.DAO_HEART_PILL, 1, PlayerCultivationState.Realm.QI_CONDENSATION),
		_create(BIGU_PILL, "辟谷丹", BuildingCatalogScript.ALCHEMY_FURNACE, CATEGORY_ALCHEMY, {MaterialCatalogScript.SPIRIT_HERB: 2, MaterialCatalogScript.SPIRIT_DEW: 2, MaterialCatalogScript.BERRY: 2}, PlayerCraftingSystem.BIGU_PILL, 1, PlayerCultivationState.Realm.QI_CONDENSATION),
		_create(IRON_AXE, "铁斧", BuildingCatalogScript.FORGE, CATEGORY_FORGE, {MaterialCatalogScript.IRON_ORE: 3, MaterialCatalogScript.WOOD: 2, MaterialCatalogScript.GRASS_ROPE: 1}, PlayerCraftingSystem.IRON_AXE, 1, PlayerCultivationState.Realm.FOUNDATION),
		_create(IRON_PICKAXE, "铁镐", BuildingCatalogScript.FORGE, CATEGORY_FORGE, {MaterialCatalogScript.IRON_ORE: 4, MaterialCatalogScript.WOOD: 2, MaterialCatalogScript.GRASS_ROPE: 1}, PlayerCraftingSystem.IRON_PICKAXE, 1, PlayerCultivationState.Realm.FOUNDATION),
		_create(SWORD_BLANK, "剑坯", BuildingCatalogScript.FORGE, CATEGORY_FORGE, {MaterialCatalogScript.IRON_ORE: 6, MaterialCatalogScript.BROKEN_SWORD_FRAGMENT: 1, MaterialCatalogScript.SPIRIT_STONE_SHARD: 1}, PlayerCraftingSystem.SWORD_BLANK, 1, PlayerCultivationState.Realm.FOUNDATION),
	]

## Returns one production recipe by id, or null when unknown.
static func get_recipe(recipe_id: String) -> ProductionRecipeDefinitionScript:
	for recipe in get_all_recipes():
		if recipe.id == recipe_id:
			return recipe
	return null

## Returns recipes that require a specific station building.
static func get_recipes_for_building(building_id: String) -> Array[ProductionRecipeDefinitionScript]:
	var result: Array[ProductionRecipeDefinitionScript] = []
	for recipe in get_all_recipes():
		if recipe.station_building_id == building_id:
			result.append(recipe)
	return result

static func _create(
	recipe_id: String,
	display_name: String,
	station_building_id: String,
	category: String,
	input_materials: Dictionary,
	output_item_id: String,
	output_amount: int,
	unlock_realm: PlayerCultivationState.Realm
) -> ProductionRecipeDefinitionScript:
	var recipe: ProductionRecipeDefinitionScript = ProductionRecipeDefinitionScript.new()
	recipe.setup(recipe_id, display_name, station_building_id, category, input_materials, output_item_id, output_amount, unlock_realm)
	return recipe
