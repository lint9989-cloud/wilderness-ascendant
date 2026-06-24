class_name BiomePressureProfile
extends RefCounted

var biome_id: int = BiomeType.Id.MORTAL_VALLEY
var danger_level: int = 0
var day_mind_drain_per_second: float = 0.0
var night_mind_drain_bonus_per_second: float = 0.0
var day_health_damage_per_second: float = 0.0
var night_health_damage_bonus_per_second: float = 0.0
var spirit_gain_per_second: float = 0.0

func _init(
	profile_biome_id: int = BiomeType.Id.MORTAL_VALLEY,
	profile_danger_level: int = 0,
	day_mind_drain: float = 0.0,
	night_mind_drain_bonus: float = 0.0,
	day_health_damage: float = 0.0,
	night_health_damage_bonus: float = 0.0,
	spirit_gain: float = 0.0
) -> void:
	biome_id = profile_biome_id
	danger_level = profile_danger_level
	day_mind_drain_per_second = day_mind_drain
	night_mind_drain_bonus_per_second = night_mind_drain_bonus
	day_health_damage_per_second = day_health_damage
	night_health_damage_bonus_per_second = night_health_damage_bonus
	spirit_gain_per_second = spirit_gain

## Returns the total per-second mind drain for the current time period.
func get_mind_drain_per_second(is_night: bool) -> float:
	var result := day_mind_drain_per_second

	if is_night:
		result += night_mind_drain_bonus_per_second

	return result

## Returns the total per-second health damage for the current time period.
func get_health_damage_per_second(is_night: bool) -> float:
	var result := day_health_damage_per_second

	if is_night:
		result += night_health_damage_bonus_per_second

	return result

## Returns the effective danger level, including one extra level at night.
func get_danger_level(is_night: bool) -> int:
	return mini(danger_level + (1 if is_night else 0), 5)
