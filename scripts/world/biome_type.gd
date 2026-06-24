class_name BiomeType
extends RefCounted

enum Id {
	MORTAL_VALLEY,
	SPIRIT_BAMBOO_FOREST,
	CORRUPTED_WOOD_FOREST,
	YIN_MIST_SWAMP,
	SWORD_GRAVE_WASTELAND,
}

## Returns every core biome id used by the current world generator stage.
static func get_all_ids() -> Array[int]:
	return [
		Id.MORTAL_VALLEY,
		Id.SPIRIT_BAMBOO_FOREST,
		Id.CORRUPTED_WOOD_FOREST,
		Id.YIN_MIST_SWAMP,
		Id.SWORD_GRAVE_WASTELAND,
	]

## Returns the player-facing name for a biome id.
static func get_display_name(biome_id: int) -> String:
	match biome_id:
		Id.MORTAL_VALLEY:
			return "凡人山谷"
		Id.SPIRIT_BAMBOO_FOREST:
			return "灵竹林"
		Id.CORRUPTED_WOOD_FOREST:
			return "腐木妖林"
		Id.YIN_MIST_SWAMP:
			return "阴雾沼泽"
		Id.SWORD_GRAVE_WASTELAND:
			return "剑冢荒原"
		_:
			return "未知地形"
