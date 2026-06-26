class_name PlayerCraftingSystem
extends RefCounted

const STONE_AXE: String = "stone_axe"
const STONE_PICKAXE: String = "stone_pickaxe"
const CAMPFIRE: String = "campfire"
const STRAW_MAT: String = "straw_mat"
const SIMPLE_CHEST: String = "simple_chest"
const MINOR_HEALING_PILL: String = "minor_healing_pill"
const DAO_HEART_PILL: String = "dao_heart_pill"
const BIGU_PILL: String = "bigu_pill"
const IRON_AXE: String = "iron_axe"
const IRON_PICKAXE: String = "iron_pickaxe"
const SWORD_BLANK: String = "sword_blank"

const RECIPES: Dictionary = {
	STONE_AXE: {
		WorldResourceType.STONE: 2,
		WorldResourceType.GRASS: 1,
	},
	STONE_PICKAXE: {
		WorldResourceType.TREE: 1,
		WorldResourceType.STONE: 3,
	},
	CAMPFIRE: {
		WorldResourceType.TREE: 3,
		WorldResourceType.STONE: 1,
		WorldResourceType.GRASS: 2,
	},
	STRAW_MAT: {
		WorldResourceType.GRASS: 6,
	},
	SIMPLE_CHEST: {
		WorldResourceType.TREE: 8,
		WorldResourceType.STONE: 2,
	},
}

## Returns every item id that can be crafted in stage four.
static func get_recipe_ids() -> Array[String]:
	return [
		STONE_AXE,
		STONE_PICKAXE,
		CAMPFIRE,
		STRAW_MAT,
		SIMPLE_CHEST,
	]

## Returns the material requirements for a craftable item.
static func get_recipe_requirements(item_id: String) -> Dictionary:
	return RECIPES.get(item_id, {}).duplicate()

## Returns a player-facing item name.
static func get_display_name(item_id: String) -> String:
	match item_id:
		STONE_AXE:
			return "石斧"
		STONE_PICKAXE:
			return "石镐"
		CAMPFIRE:
			return "火堆"
		STRAW_MAT:
			return "草席"
		SIMPLE_CHEST:
			return "简易储物箱"
		MINOR_HEALING_PILL:
			return "小还丹"
		DAO_HEART_PILL:
			return "定心丹"
		BIGU_PILL:
			return "辟谷丹"
		IRON_AXE:
			return "铁斧"
		IRON_PICKAXE:
			return "铁镐"
		SWORD_BLANK:
			return "剑坯"
		_:
			return "未知物品"

## Returns true when the inventory has enough materials for the item.
func can_craft(inventory: PlayerInventory, item_id: String) -> bool:
	if inventory == null or not RECIPES.has(item_id):
		return false

	return inventory.has_items(get_recipe_requirements(item_id))

## Consumes recipe materials, adds the crafted item, and returns whether it succeeded.
func craft(inventory: PlayerInventory, item_id: String) -> bool:
	if inventory == null or not can_craft(inventory, item_id):
		return false

	inventory.remove_items(get_recipe_requirements(item_id))
	inventory.add_item(item_id, 1)
	return true
