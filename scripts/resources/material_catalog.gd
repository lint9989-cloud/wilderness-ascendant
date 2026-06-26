class_name MaterialCatalog
extends RefCounted

const MaterialDefinitionScript := preload("res://scripts/resources/material_definition.gd")

const WOOD: String = "tree"
const STONE: String = "stone"
const GRASS: String = "grass"
const VINE: String = "vine"
const BERRY: String = "food"
const RAW_MEAT: String = "raw_meat"
const HIDE: String = "hide"
const BONE: String = "bone"
const HERB: String = "herb"
const SPIRIT_HERB: String = "spirit_herb"
const SPIRIT_DEW: String = "spirit_dew"
const GHOSTLIGHT_GRASS: String = "ghostlight_grass"
const IRON_ORE: String = "iron_ore"
const BROKEN_SWORD_FRAGMENT: String = "broken_sword_fragment"
const SPIRIT_STONE_SHARD: String = "spirit_stone_shard"
const PLANK: String = "plank"
const STONE_BRICK: String = "stone_brick"
const GRASS_ROPE: String = "grass_rope"

const CATEGORY_NATURE: String = "nature"
const CATEGORY_ANIMAL: String = "animal"
const CATEGORY_SPIRIT: String = "spirit"
const CATEGORY_MINERAL: String = "mineral"
const CATEGORY_PROCESSED: String = "processed"

## Returns every first-version material definition used by resources and recipes.
static func get_all_materials() -> Array[MaterialDefinitionScript]:
	return [
		_create(WOOD, "木材", CATEGORY_NATURE),
		_create(STONE, "石头", CATEGORY_NATURE),
		_create(GRASS, "野草", CATEGORY_NATURE),
		_create(VINE, "藤蔓", CATEGORY_NATURE),
		_create(BERRY, "浆果", CATEGORY_ANIMAL),
		_create(RAW_MEAT, "生肉", CATEGORY_ANIMAL),
		_create(HIDE, "兽皮", CATEGORY_ANIMAL),
		_create(BONE, "骨头", CATEGORY_ANIMAL),
		_create(HERB, "草药", CATEGORY_SPIRIT),
		_create(SPIRIT_HERB, "灵草", CATEGORY_SPIRIT),
		_create(SPIRIT_DEW, "灵露", CATEGORY_SPIRIT),
		_create(GHOSTLIGHT_GRASS, "鬼火草", CATEGORY_SPIRIT),
		_create(IRON_ORE, "铁矿", CATEGORY_MINERAL),
		_create(BROKEN_SWORD_FRAGMENT, "残剑碎片", CATEGORY_MINERAL),
		_create(SPIRIT_STONE_SHARD, "灵石碎片", CATEGORY_MINERAL),
		_create(PLANK, "木板", CATEGORY_PROCESSED),
		_create(STONE_BRICK, "石砖", CATEGORY_PROCESSED),
		_create(GRASS_ROPE, "草绳", CATEGORY_PROCESSED),
	]

## Returns stable material ids for recipe validation and legacy resource mapping.
static func get_material_ids() -> Array[String]:
	var ids: Array[String] = []
	for material in get_all_materials():
		ids.append(material.id)
	return ids

## Returns true when a material id is present in the catalog.
static func has_material(material_id: String) -> bool:
	return get_material_ids().has(material_id)

## Returns the player-facing display name for one material id.
static func get_display_name(material_id: String) -> String:
	for material in get_all_materials():
		if material.id == material_id:
			return material.display_name
	return "未知材料"

static func _create(material_id: String, display_name: String, category: String) -> MaterialDefinitionScript:
	var definition: MaterialDefinitionScript = MaterialDefinitionScript.new()
	definition.setup(material_id, display_name, category)
	return definition
