class_name WorldResourceType
extends RefCounted

const TREE: String = "tree"
const STONE: String = "stone"
const GRASS: String = "grass"
const FOOD: String = "food"

## Returns every basic starting resource id used in stage three.
static func get_starting_resource_types() -> Array[String]:
	return [
		TREE,
		STONE,
		GRASS,
		FOOD,
	]

## Returns the player-facing name for a basic resource type.
static func get_display_name(resource_type: String) -> String:
	match resource_type:
		TREE:
			return "普通树木"
		STONE:
			return "普通石头"
		GRASS:
			return "野草"
		FOOD:
			return "食物资源"
		_:
			return "未知资源"
