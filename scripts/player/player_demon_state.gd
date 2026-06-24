class_name PlayerDemonState
extends RefCounted

enum Tier {
	DORMANT,
	STIRRING,
	CRAVING,
	UNCONTROLLED,
}

const MAX_DEMON_INTENT: float = 100.0
const STIRRING_THRESHOLD: float = 25.0
const CRAVING_THRESHOLD: float = 60.0
const UNCONTROLLED_THRESHOLD: float = 90.0
const CRAVING_FORCE_DAO_HEART_THRESHOLD: float = 25.0
const UNCONTROLLED_FORCE_DAO_HEART_THRESHOLD: float = 60.0

const STIRRING_DAO_HEART_PRESSURE_PER_SECOND: float = 0.01
const CRAVING_DAO_HEART_PRESSURE_PER_SECOND: float = 0.04
const UNCONTROLLED_DAO_HEART_PRESSURE_PER_SECOND: float = 0.12

var _demon_intent: float = 0.0:
	set(value):
		if is_nan(value) or is_inf(value):
			return
		_demon_intent = clampf(value, 0.0, MAX_DEMON_INTENT)

## Exposes hidden demon intent for read access while rejecting external mutation.
var demon_intent: float:
	get:
		return _demon_intent
	set(_value):
		pass

## Adds a positive amount of hidden demon intent within its valid range.
func add_demon_intent(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return

	_demon_intent = clampf(_demon_intent + amount, 0.0, MAX_DEMON_INTENT)

## Reduces hidden demon intent by a positive amount within its valid range.
func reduce_demon_intent(amount: float) -> void:
	if is_nan(amount) or is_inf(amount) or amount <= 0.0:
		return

	_demon_intent = clampf(_demon_intent - amount, 0.0, MAX_DEMON_INTENT)

## Returns the current demon-intent tier using inclusive thresholds.
func get_tier() -> Tier:
	if _demon_intent >= UNCONTROLLED_THRESHOLD:
		return Tier.UNCONTROLLED
	if _demon_intent >= CRAVING_THRESHOLD:
		return Tier.CRAVING
	if _demon_intent >= STIRRING_THRESHOLD:
		return Tier.STIRRING
	return Tier.DORMANT

## Returns nearby-human Dao Heart pressure for the current hidden tier.
func get_dao_heart_pressure_per_second(is_human_nearby: bool) -> float:
	if not is_human_nearby:
		return 0.0

	match get_tier():
		Tier.STIRRING:
			return STIRRING_DAO_HEART_PRESSURE_PER_SECOND
		Tier.CRAVING:
			return CRAVING_DAO_HEART_PRESSURE_PER_SECOND
		Tier.UNCONTROLLED:
			return UNCONTROLLED_DAO_HEART_PRESSURE_PER_SECOND
		_:
			return 0.0

## Returns whether nearby humans trigger forced refinement at the current Dao Heart.
func should_force_refinement(dao_heart_value: float, is_human_nearby: bool) -> bool:
	if not is_human_nearby:
		return false
	if is_nan(dao_heart_value) or is_inf(dao_heart_value):
		return false

	var clamped_dao_heart: float = maxf(dao_heart_value, 0.0)
	match get_tier():
		Tier.CRAVING:
			return clamped_dao_heart <= CRAVING_FORCE_DAO_HEART_THRESHOLD
		Tier.UNCONTROLLED:
			return clamped_dao_heart <= UNCONTROLLED_FORCE_DAO_HEART_THRESHOLD
		_:
			return false

## Returns hidden demon state for persistence and debugging, not normal HUD display.
func get_snapshot() -> Dictionary[String, Variant]:
	return {
		"demon_intent": _demon_intent,
		"tier": get_tier(),
	}
