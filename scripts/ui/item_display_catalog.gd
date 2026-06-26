class_name ItemDisplayCatalog
extends RefCounted

const CATEGORY_ALL: String = "all"
const CATEGORY_TOOLS: String = "tools"
const CATEGORY_LIGHT: String = "light"
const CATEGORY_CAMP: String = "camp"

## Returns every item shown in the full inventory menu.
static func get_inventory_item_ids() -> Array[String]:
	return [
		WorldResourceType.TREE,
		WorldResourceType.STONE,
		WorldResourceType.GRASS,
		WorldResourceType.FOOD,
		PlayerCraftingSystem.STONE_AXE,
		PlayerCraftingSystem.STONE_PICKAXE,
		PlayerCraftingSystem.CAMPFIRE,
		PlayerCraftingSystem.STRAW_MAT,
		PlayerCraftingSystem.SIMPLE_CHEST,
		PlayerCraftingSystem.MINOR_HEALING_PILL,
		PlayerCraftingSystem.DAO_HEART_PILL,
		PlayerCraftingSystem.BIGU_PILL,
		PlayerCraftingSystem.IRON_AXE,
		PlayerCraftingSystem.IRON_PICKAXE,
		PlayerCraftingSystem.SWORD_BLANK,
	]

## Returns the eight items kept visible on the bottom quick bar.
static func get_hotbar_item_ids() -> Array[String]:
	return get_inventory_item_ids().slice(0, 8)

## Returns the localized display name for a resource or crafted item.
static func get_display_name(item_id: String) -> String:
	if item_id in WorldResourceType.get_starting_resource_types():
		return WorldResourceType.get_display_name(item_id)

	return PlayerCraftingSystem.get_display_name(item_id)

## Returns a distinct interface swatch color for an item.
static func get_item_color(item_id: String) -> Color:
	match item_id:
		WorldResourceType.TREE:
			return Color(0.48, 0.29, 0.15)
		WorldResourceType.STONE:
			return Color(0.52, 0.55, 0.54)
		WorldResourceType.GRASS:
			return Color(0.42, 0.68, 0.22)
		WorldResourceType.FOOD:
			return Color(0.84, 0.28, 0.20)
		PlayerCraftingSystem.STONE_AXE:
			return Color(0.67, 0.54, 0.34)
		PlayerCraftingSystem.STONE_PICKAXE:
			return Color(0.48, 0.60, 0.68)
		PlayerCraftingSystem.CAMPFIRE:
			return Color(0.94, 0.48, 0.12)
		PlayerCraftingSystem.STRAW_MAT:
			return Color(0.78, 0.68, 0.30)
		PlayerCraftingSystem.SIMPLE_CHEST:
			return Color(0.45, 0.25, 0.12)
		PlayerCraftingSystem.MINOR_HEALING_PILL:
			return Color(0.86, 0.22, 0.22)
		PlayerCraftingSystem.DAO_HEART_PILL:
			return Color(0.42, 0.62, 0.95)
		PlayerCraftingSystem.BIGU_PILL:
			return Color(0.82, 0.72, 0.30)
		PlayerCraftingSystem.IRON_AXE:
			return Color(0.62, 0.58, 0.52)
		PlayerCraftingSystem.IRON_PICKAXE:
			return Color(0.50, 0.56, 0.62)
		PlayerCraftingSystem.SWORD_BLANK:
			return Color(0.66, 0.68, 0.76)
		_:
			return Color(0.60, 0.62, 0.62)

## Returns the ordered crafting categories shown in the persistent category rail.
static func get_category_ids() -> Array[String]:
	return [CATEGORY_ALL, CATEGORY_TOOLS, CATEGORY_LIGHT, CATEGORY_CAMP]

## Returns the player-facing name for a crafting category.
static func get_category_display_name(category_id: String) -> String:
	match category_id:
		CATEGORY_TOOLS:
			return "工具"
		CATEGORY_LIGHT:
			return "照明"
		CATEGORY_CAMP:
			return "营地"
		_:
			return "全部"

## Returns the category that owns a recipe.
static func get_recipe_category(recipe_id: String) -> String:
	match recipe_id:
		PlayerCraftingSystem.STONE_AXE, PlayerCraftingSystem.STONE_PICKAXE:
			return CATEGORY_TOOLS
		PlayerCraftingSystem.CAMPFIRE:
			return CATEGORY_LIGHT
		PlayerCraftingSystem.STRAW_MAT, PlayerCraftingSystem.SIMPLE_CHEST:
			return CATEGORY_CAMP
		_:
			return CATEGORY_ALL

## Returns recipes belonging to a category without duplicating recipe requirements.
static func get_recipe_ids_for_category(category_id: String) -> Array[String]:
	var result: Array[String] = []

	for recipe_id in PlayerCraftingSystem.get_recipe_ids():
		if category_id == CATEGORY_ALL or get_recipe_category(recipe_id) == category_id:
			result.append(recipe_id)

	return result

## Returns a short gameplay purpose for a crafted item.
static func get_recipe_description(recipe_id: String) -> String:
	match recipe_id:
		PlayerCraftingSystem.STONE_AXE:
			return "用于砍伐树木，获取木材。"
		PlayerCraftingSystem.STONE_PICKAXE:
			return "用于开采坚硬矿石。"
		PlayerCraftingSystem.CAMPFIRE:
			return "提供照明，并抵消夜晚附加压力。"
		PlayerCraftingSystem.STRAW_MAT:
			return "铺设后可以进行基础休息。"
		PlayerCraftingSystem.SIMPLE_CHEST:
			return "用于扩展营地的物资存放能力。"
		_:
			return ""
