class_name BuildingCatalog
extends RefCounted

const BuildingDefinitionScript := preload("res://scripts/buildings/building_definition.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")

const CAMPFIRE: String = "campfire"
const STRAW_MAT: String = "straw_mat"
const SIMPLE_CHEST: String = "simple_chest"
const SIMPLE_WORKSHOP: String = "simple_workshop"
const DRYING_RACK: String = "drying_rack"
const HERB_GARDEN: String = "herb_garden"
const SPIRIT_CUSHION: String = "spirit_cushion"
const ALCHEMY_FURNACE: String = "alchemy_furnace"
const FORGE: String = "forge"
const WOODEN_FENCE: String = "wooden_fence"
const GHOST_LAMP: String = "ghost_lamp"
const ANIMAL_PEN: String = "animal_pen"

## Returns every first-version buildable definition with recipes and unlock realms.
static func get_all_buildings() -> Array[BuildingDefinitionScript]:
	return [
		_create(CAMPFIRE, "火堆", "生存", PlayerCultivationState.Realm.MORTAL, {MaterialCatalogScript.WOOD: 3, MaterialCatalogScript.STONE: 1, MaterialCatalogScript.GRASS: 2}, Vector2i.ONE, true, 160.0),
		_create(STRAW_MAT, "草席", "生存", PlayerCultivationState.Realm.MORTAL, {MaterialCatalogScript.GRASS: 6, MaterialCatalogScript.VINE: 2}),
		_create(SIMPLE_CHEST, "储物箱", "生存", PlayerCultivationState.Realm.MORTAL, {MaterialCatalogScript.PLANK: 4, MaterialCatalogScript.STONE: 2}),
		_create(SIMPLE_WORKSHOP, "简易工坊", "制造", PlayerCultivationState.Realm.MORTAL, {MaterialCatalogScript.WOOD: 8, MaterialCatalogScript.STONE: 4, MaterialCatalogScript.GRASS_ROPE: 2}, Vector2i(2, 1)),
		_create(DRYING_RACK, "晾晒架", "食物", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalogScript.WOOD: 4, MaterialCatalogScript.VINE: 3, MaterialCatalogScript.GRASS_ROPE: 2}, Vector2i(2, 1)),
		_create(HERB_GARDEN, "药圃", "修仙", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalogScript.WOOD: 4, MaterialCatalogScript.STONE: 4, MaterialCatalogScript.HERB: 2, MaterialCatalogScript.SPIRIT_DEW: 1}, Vector2i(2, 2), false),
		_create(SPIRIT_CUSHION, "聚灵蒲团", "修仙", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalogScript.GRASS: 8, MaterialCatalogScript.SPIRIT_HERB: 2, MaterialCatalogScript.SPIRIT_STONE_SHARD: 1}, Vector2i.ONE, false),
		_create(ALCHEMY_FURNACE, "炼丹炉", "修仙", PlayerCultivationState.Realm.QI_CONDENSATION, {MaterialCatalogScript.STONE_BRICK: 8, MaterialCatalogScript.STONE: 4, MaterialCatalogScript.SPIRIT_STONE_SHARD: 2, MaterialCatalogScript.WOOD: 4}),
		_create(FORGE, "锻造台", "制造", PlayerCultivationState.Realm.FOUNDATION, {MaterialCatalogScript.STONE_BRICK: 10, MaterialCatalogScript.IRON_ORE: 6, MaterialCatalogScript.WOOD: 6, MaterialCatalogScript.BROKEN_SWORD_FRAGMENT: 1}, Vector2i(2, 1)),
		_create(WOODEN_FENCE, "木栅栏", "防御", PlayerCultivationState.Realm.FOUNDATION, {MaterialCatalogScript.WOOD: 3, MaterialCatalogScript.VINE: 1}),
		_create(GHOST_LAMP, "驱鬼灯", "防御", PlayerCultivationState.Realm.FOUNDATION, {MaterialCatalogScript.WOOD: 2, MaterialCatalogScript.BONE: 2, MaterialCatalogScript.SPIRIT_STONE_SHARD: 1, MaterialCatalogScript.GHOSTLIGHT_GRASS: 1}, Vector2i.ONE, true, 120.0),
		_create(ANIMAL_PEN, "简易兽圈", "生产", PlayerCultivationState.Realm.GOLDEN_CORE, {MaterialCatalogScript.WOOD: 12, MaterialCatalogScript.GRASS_ROPE: 6, MaterialCatalogScript.HIDE: 2, MaterialCatalogScript.GRASS: 4}, Vector2i(3, 2)),
	]

## Returns one buildable definition by id, or null when the id is unknown.
static func get_building(building_id: String) -> BuildingDefinitionScript:
	for building in get_all_buildings():
		if building.id == building_id:
			return building
	return null

## Returns ids for buildings available at the provided cultivation realm.
static func get_unlocked_building_ids(realm: PlayerCultivationState.Realm) -> Array[String]:
	var ids: Array[String] = []
	for building in get_all_buildings():
		if realm >= building.unlock_realm:
			ids.append(building.id)
	return ids

## Returns true when the building id exists and is unlocked in the provided realm.
static func can_build_in_realm(building_id: String, realm: PlayerCultivationState.Realm) -> bool:
	var building: BuildingDefinitionScript = get_building(building_id)
	return building != null and realm >= building.unlock_realm

static func _create(
	building_id: String,
	display_name: String,
	category: String,
	realm: PlayerCultivationState.Realm,
	recipe: Dictionary,
	footprint: Vector2i = Vector2i.ONE,
	blocks_movement: bool = true,
	protection_radius: float = 0.0
) -> BuildingDefinitionScript:
	var definition: BuildingDefinitionScript = BuildingDefinitionScript.new()
	definition.setup(building_id, display_name, category, realm, recipe, footprint, blocks_movement, protection_radius)
	return definition
