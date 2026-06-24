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

var hunger_decay_per_second: float = DEFAULT_HUNGER_DECAY_PER_SECOND
var rest_dao_heart_recovery_per_second: float = DEFAULT_REST_DAO_HEART_RECOVERY_PER_SECOND
var starvation_damage_per_second: float = DEFAULT_STARVATION_DAMAGE_PER_SECOND
var gather_hunger_cost: float = DEFAULT_GATHER_HUNGER_COST

## Restores survival maxima and current values to their playable defaults.
func reset_to_defaults() -> void:
	max_health = DEFAULT_MAX_HEALTH
	max_hunger = DEFAULT_MAX_HUNGER
	max_dao_heart = DEFAULT_MAX_DAO_HEART
	health = max_health
	hunger = max_hunger
	dao_heart = max_dao_heart

## Advances hunger, resting recovery, and starvation damage for the elapsed time.
func tick(delta: float, _is_moving: bool = false, is_resting: bool = false) -> void:
	if not _is_finite(delta) or delta <= 0.0 or not _has_valid_mutation_state():
		return
	if not _is_finite(hunger_decay_per_second):
		return
	if is_resting and not _is_finite(rest_dao_heart_recovery_per_second):
		return

	var projected_health: float = clampf(health, 0.0, max_health)
	var projected_hunger: float = clampf(hunger, 0.0, max_hunger)
	if projected_health > 0.0:
		projected_hunger = clampf(
			projected_hunger - hunger_decay_per_second * delta,
			0.0,
			max_hunger
		)
	if projected_health > 0.0 and projected_hunger <= 0.0 and not _is_finite(starvation_damage_per_second):
		return

	_clamp_all_stats()
	if not is_alive():
		return

	hunger -= hunger_decay_per_second * delta
	if is_resting:
		dao_heart += rest_dao_heart_recovery_per_second * delta

	_clamp_all_stats()
	_apply_survival_damage(delta)
	_clamp_all_stats()

## Applies one basic gathering action, consuming hunger only when the player is alive.
func apply_gather_action() -> bool:
	if not _has_valid_mutation_state() or not _is_finite(gather_hunger_cost) or not is_alive():
		return false

	hunger -= gather_hunger_cost
	_clamp_all_stats()
	return true

## Restores hunger from a positive food value while the player is alive.
func apply_food(food_value: float) -> void:
	if not _is_finite(food_value) or food_value <= 0.0:
		return
	if not _has_valid_mutation_state() or not is_alive():
		return

	hunger += food_value
	_clamp_all_stats()

## Applies a signed explicit change to Dao Heart while the player is alive.
func apply_dao_heart_change(amount: float) -> void:
	if not _is_finite(amount) or amount == 0.0:
		return
	if not _has_valid_mutation_state() or not is_alive():
		return

	dao_heart += amount
	_clamp_all_stats()

## Applies signed per-second Dao Heart and health changes from environmental systems.
func apply_environment_effects(
	delta: float,
	dao_heart_change_per_second: float,
	health_change_per_second: float
) -> void:
	if (
		not _is_finite(delta)
		or not _is_finite(dao_heart_change_per_second)
		or not _is_finite(health_change_per_second)
		or delta <= 0.0
	):
		return
	if not _has_valid_mutation_state() or not is_alive():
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
		health -= starvation_damage_per_second * delta

func _clamp_all_stats() -> void:
	health = clampf(health, 0.0, max_health)
	hunger = clampf(hunger, 0.0, max_hunger)
	dao_heart = clampf(dao_heart, 0.0, max_dao_heart)

func _has_valid_mutation_state() -> bool:
	return (
		_is_finite(max_health)
		and max_health >= 0.0
		and _is_finite(max_hunger)
		and max_hunger >= 0.0
		and _is_finite(max_dao_heart)
		and max_dao_heart >= 0.0
		and _is_finite(health)
		and _is_finite(hunger)
		and _is_finite(dao_heart)
	)

func _is_finite(value: float) -> bool:
	return not is_nan(value) and not is_inf(value)
