class_name PlayerSurvivalStats
extends RefCounted

const DEFAULT_MAX_HEALTH: float = 100.0
const DEFAULT_MAX_HUNGER: float = 100.0
const DEFAULT_MAX_DAO_HEART: float = 100.0

const DEFAULT_HUNGER_DECAY_PER_SECOND: float = 0.08
const DEFAULT_REST_DAO_HEART_RECOVERY_PER_SECOND: float = 0.8
const DEFAULT_STARVATION_DAMAGE_PER_SECOND: float = 1.0
const DEFAULT_GATHER_HUNGER_COST: float = 1.0

var max_health: float = DEFAULT_MAX_HEALTH
var max_hunger: float = DEFAULT_MAX_HUNGER
var max_dao_heart: float = DEFAULT_MAX_DAO_HEART

var health: float = DEFAULT_MAX_HEALTH
var hunger: float = DEFAULT_MAX_HUNGER
var dao_heart: float = DEFAULT_MAX_DAO_HEART

## Advances hunger, resting recovery, and starvation damage for the elapsed time.
func tick(delta: float, _is_moving: bool = false, is_resting: bool = false) -> void:
	if delta <= 0.0:
		return

	_clamp_all_stats()
	if not is_alive():
		return

	hunger -= DEFAULT_HUNGER_DECAY_PER_SECOND * delta
	if is_resting:
		dao_heart += DEFAULT_REST_DAO_HEART_RECOVERY_PER_SECOND * delta

	_clamp_all_stats()
	_apply_survival_damage(delta)
	_clamp_all_stats()

## Applies one basic gathering action, consuming hunger only when the player is alive.
func apply_gather_action() -> bool:
	if not is_alive():
		return false

	hunger -= DEFAULT_GATHER_HUNGER_COST
	_clamp_all_stats()
	return true

## Restores hunger from a positive food value while the player is alive.
func apply_food(food_value: float) -> void:
	if food_value <= 0.0 or not is_alive():
		return

	hunger += food_value
	_clamp_all_stats()

## Applies a signed explicit change to Dao Heart while the player is alive.
func apply_dao_heart_change(amount: float) -> void:
	if amount == 0.0 or not is_alive():
		return

	dao_heart += amount
	_clamp_all_stats()

## Applies signed per-second Dao Heart and health changes from environmental systems.
func apply_environment_effects(
	delta: float,
	dao_heart_change_per_second: float,
	health_change_per_second: float
) -> void:
	if delta <= 0.0 or not is_alive():
		return

	dao_heart += dao_heart_change_per_second * delta
	health += health_change_per_second * delta
	_clamp_all_stats()

## Simulates resting for a fixed duration.
func rest_for(seconds: float) -> void:
	tick(seconds, false, true)

## Returns true while the player has health remaining.
func is_alive() -> bool:
	return health > 0.0

## Returns the three visible survival values for UI and tests.
func get_values() -> Dictionary[String, float]:
	return {
		"health": health,
		"hunger": hunger,
		"dao_heart": dao_heart,
	}

func _apply_survival_damage(delta: float) -> void:
	if hunger <= 0.0:
		health -= DEFAULT_STARVATION_DAMAGE_PER_SECOND * delta

func _clamp_all_stats() -> void:
	health = clampf(health, 0.0, max_health)
	hunger = clampf(hunger, 0.0, max_hunger)
	dao_heart = clampf(dao_heart, 0.0, max_dao_heart)
