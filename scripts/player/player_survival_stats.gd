class_name PlayerSurvivalStats
extends RefCounted

const DEFAULT_MAX_HEALTH: float = 100.0
const DEFAULT_MAX_HUNGER: float = 100.0
const DEFAULT_MAX_MIND: float = 100.0
const DEFAULT_MAX_SPIRIT: float = 100.0

const DEFAULT_HUNGER_DECAY_PER_SECOND: float = 0.08
const DEFAULT_MIND_DECAY_PER_SECOND: float = 0.02
const DEFAULT_SPIRIT_RECOVERY_PER_SECOND: float = 0.03
const DEFAULT_REST_MIND_RECOVERY_PER_SECOND: float = 0.8
const DEFAULT_STARVATION_DAMAGE_PER_SECOND: float = 1.0
const DEFAULT_GATHER_HUNGER_COST: float = 1.0
const DEFAULT_GATHER_MIND_COST: float = 0.2

var max_health: float = DEFAULT_MAX_HEALTH
var max_hunger: float = DEFAULT_MAX_HUNGER
var max_mind: float = DEFAULT_MAX_MIND
var max_spirit: float = DEFAULT_MAX_SPIRIT

var health: float = DEFAULT_MAX_HEALTH
var hunger: float = DEFAULT_MAX_HUNGER
var mind: float = DEFAULT_MAX_MIND
var spirit: float = 20.0

var hunger_decay_per_second: float = DEFAULT_HUNGER_DECAY_PER_SECOND
var mind_decay_per_second: float = DEFAULT_MIND_DECAY_PER_SECOND
var spirit_recovery_per_second: float = DEFAULT_SPIRIT_RECOVERY_PER_SECOND
var rest_mind_recovery_per_second: float = DEFAULT_REST_MIND_RECOVERY_PER_SECOND
var starvation_damage_per_second: float = DEFAULT_STARVATION_DAMAGE_PER_SECOND
var gather_hunger_cost: float = DEFAULT_GATHER_HUNGER_COST
var gather_mind_cost: float = DEFAULT_GATHER_MIND_COST

## Resets every survival stat to the first playable defaults.
func reset_to_defaults() -> void:
	max_health = DEFAULT_MAX_HEALTH
	max_hunger = DEFAULT_MAX_HUNGER
	max_mind = DEFAULT_MAX_MIND
	max_spirit = DEFAULT_MAX_SPIRIT
	health = max_health
	hunger = max_hunger
	mind = max_mind
	spirit = 20.0

## Advances passive survival changes for the given elapsed time.
func tick(delta: float, _is_moving: bool = false, is_resting: bool = false) -> void:
	if delta <= 0.0:
		return

	_clamp_all_stats()

	if not is_alive():
		return

	hunger -= hunger_decay_per_second * delta
	mind -= mind_decay_per_second * delta
	spirit += spirit_recovery_per_second * delta

	if is_resting:
		mind += rest_mind_recovery_per_second * delta

	_clamp_all_stats()
	_apply_survival_damage(delta)
	_clamp_all_stats()

## Applies the cost of one basic gathering action and returns whether it succeeded.
func apply_gather_action() -> bool:
	if not is_alive():
		return false

	hunger -= gather_hunger_cost
	mind -= gather_mind_cost
	_clamp_all_stats()
	return true

## Restores hunger from a consumed food item.
func apply_food(food_value: float) -> void:
	if food_value <= 0.0 or not is_alive():
		return

	hunger += food_value
	_clamp_all_stats()

## Applies signed per-second changes produced by time and biome pressure systems.
func apply_environment_effects(
	delta: float,
	mind_change_per_second: float,
	health_change_per_second: float,
	spirit_change_per_second: float
) -> void:
	if delta <= 0.0 or not is_alive():
		return

	mind += mind_change_per_second * delta
	health += health_change_per_second * delta
	spirit += spirit_change_per_second * delta
	_clamp_all_stats()

## Simulates resting for a fixed duration.
func rest_for(seconds: float) -> void:
	tick(seconds, false, true)

## Returns true while the player has health remaining.
func is_alive() -> bool:
	return health > 0.0

## Returns a copy of the current survival values for UI and tests.
func get_values() -> Dictionary:
	return {
		"health": health,
		"hunger": hunger,
		"mind": mind,
		"spirit": spirit,
	}

func _apply_survival_damage(delta: float) -> void:
	if hunger <= 0.0:
		health -= starvation_damage_per_second * delta

func _clamp_all_stats() -> void:
	health = clampf(health, 0.0, max_health)
	hunger = clampf(hunger, 0.0, max_hunger)
	mind = clampf(mind, 0.0, max_mind)
	spirit = clampf(spirit, 0.0, max_spirit)
