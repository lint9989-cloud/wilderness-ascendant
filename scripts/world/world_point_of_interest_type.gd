class_name WorldPointOfInterestType
extends RefCounted

const VILLAGE: String = "village"
const ABANDONED_SHRINE: String = "abandoned_shrine"
const CAVE_ENTRANCE: String = "cave_entrance"
const SPIRIT_VEIN: String = "spirit_vein"
const BOSS_ALTAR: String = "boss_altar"

## Returns every point-of-interest type generated in stage four.
static func get_all_types() -> Array[String]:
	return [
		VILLAGE,
		ABANDONED_SHRINE,
		CAVE_ENTRANCE,
		SPIRIT_VEIN,
		BOSS_ALTAR,
	]

## Returns the player-facing name for a point-of-interest type.
static func get_display_name(poi_type: String) -> String:
	match poi_type:
		VILLAGE:
			return "凡人村庄"
		ABANDONED_SHRINE:
			return "废弃道观"
		CAVE_ENTRANCE:
			return "洞穴入口"
		SPIRIT_VEIN:
			return "灵脉"
		BOSS_ALTAR:
			return "Boss祭坛"
		_:
			return "未知地点"
