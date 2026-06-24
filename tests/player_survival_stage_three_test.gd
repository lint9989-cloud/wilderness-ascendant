extends SceneTree

const PlayerSurvivalStatsScript := preload("res://scripts/player/player_survival_stats.gd")
const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")

const FLOAT_EPSILON: float = 0.001

func _init() -> void:
	if not _validate_default_values():
		quit(1)
		return

	if not _validate_reset_to_defaults():
		quit(1)
		return

	if not _validate_time_changes():
		quit(1)
		return

	if not _validate_instance_tuning():
		quit(1)
		return

	if not _validate_nonpositive_time_is_noop():
		quit(1)
		return

	if not _validate_nonfinite_mutations_are_atomic():
		quit(1)
		return

	if not _validate_nonfinite_tunings_are_atomic():
		quit(1)
		return

	if not _validate_invalid_limits_are_atomic():
		quit(1)
		return

	if not _validate_actions():
		quit(1)
		return

	if not _validate_environment_effects():
		quit(1)
		return

	if not _validate_starvation_damage():
		quit(1)
		return

	if not _validate_debug_player_connection():
		quit(1)
		return

	if not _validate_game_player_connection():
		quit(1)
		return

	print("Stage three player survival test passed.")
	quit(0)

func _validate_default_values() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	var values: Dictionary[String, float] = stats.get_values()

	return (
		_expect_close("health starts full", stats.health, stats.max_health)
		and _expect_close("hunger starts full", stats.hunger, stats.max_hunger)
		and _expect_close("dao heart starts full", stats.dao_heart, stats.max_dao_heart)
		and _expect_true("values contain exactly three entries", values.size() == 3)
		and _expect_true("values contain health", values.has("health"))
		and _expect_true("values contain hunger", values.has("hunger"))
		and _expect_true("values contain dao heart", values.has("dao_heart"))
		and _expect_true("values omit mind", not values.has("mind"))
		and _expect_true("values omit spirit", not values.has("spirit"))
		and _expect_close("values return health", values["health"], stats.health)
		and _expect_close("values return hunger", values["hunger"], stats.hunger)
		and _expect_close("values return dao heart", values["dao_heart"], stats.dao_heart)
		and _expect_true("player starts alive", stats.is_alive())
	)

func _validate_reset_to_defaults() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	stats.max_health = NAN
	stats.max_hunger = INF
	stats.max_dao_heart = -INF
	stats.health = NAN
	stats.hunger = INF
	stats.dao_heart = -INF

	stats.reset_to_defaults()
	return (
		_expect_close("reset restores max health", stats.max_health, 100.0)
		and _expect_close("reset restores max hunger", stats.max_hunger, 100.0)
		and _expect_close("reset restores max dao heart", stats.max_dao_heart, 100.0)
		and _expect_close("reset fills health", stats.health, stats.max_health)
		and _expect_close("reset fills hunger", stats.hunger, stats.max_hunger)
		and _expect_close("reset fills dao heart", stats.dao_heart, stats.max_dao_heart)
	)

func _validate_time_changes() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	var initial_hunger: float = stats.hunger
	var initial_dao_heart: float = stats.dao_heart

	stats.tick(10.0)

	if not _expect_true("hunger decays over time", stats.hunger < initial_hunger):
		return false

	if not _expect_close("dao heart does not decay passively", stats.dao_heart, initial_dao_heart):
		return false

	stats.dao_heart = 50.0
	stats.rest_for(2.0)
	return _expect_true("rest restores dao heart", stats.dao_heart > 50.0)

func _validate_instance_tuning() -> bool:
	var hunger_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	hunger_stats.hunger_decay_per_second = 2.0
	hunger_stats.tick(3.0)
	if not _expect_close("custom hunger decay is honored", hunger_stats.hunger, 94.0):
		return false

	var rest_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	rest_stats.dao_heart = 40.0
	rest_stats.rest_dao_heart_recovery_per_second = 5.0
	rest_stats.rest_for(2.0)
	if not _expect_close("custom rest recovery is honored", rest_stats.dao_heart, 50.0):
		return false

	var starvation_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	starvation_stats.health = 100.0
	starvation_stats.hunger = 0.0
	starvation_stats.starvation_damage_per_second = 3.0
	starvation_stats.tick(2.0)
	if not _expect_close("custom starvation damage is honored", starvation_stats.health, 94.0):
		return false

	var gather_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	gather_stats.hunger = 10.0
	gather_stats.gather_hunger_cost = 4.0
	if not _expect_true("custom-cost gather succeeds", gather_stats.apply_gather_action()):
		return false

	return _expect_close("custom gather cost is honored", gather_stats.hunger, 6.0)

func _validate_nonpositive_time_is_noop() -> bool:
	var zero_delta_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	zero_delta_stats.health = 150.0
	zero_delta_stats.hunger = -10.0
	zero_delta_stats.dao_heart = 200.0
	zero_delta_stats.tick(0.0)

	if not (
		_expect_close("zero delta preserves health", zero_delta_stats.health, 150.0)
		and _expect_close("zero delta preserves hunger", zero_delta_stats.hunger, -10.0)
		and _expect_close("zero delta preserves dao heart", zero_delta_stats.dao_heart, 200.0)
	):
		return false
	var negative_delta_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	negative_delta_stats.health = 150.0
	negative_delta_stats.hunger = -10.0
	negative_delta_stats.dao_heart = 200.0
	negative_delta_stats.tick(-1.0)
	return (
		_expect_close("negative delta preserves health", negative_delta_stats.health, 150.0)
		and _expect_close("negative delta preserves hunger", negative_delta_stats.hunger, -10.0)
		and _expect_close("negative delta preserves dao heart", negative_delta_stats.dao_heart, 200.0)
	)

func _validate_nonfinite_mutations_are_atomic() -> bool:
	var nonfinite_values: Array[float] = [NAN, INF, -INF]
	var operations: Array[String] = ["tick", "food", "dao", "environment_delta"]
	for operation: String in operations:
		for value: float in nonfinite_values:
			var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
			stats.health = 80.0
			stats.hunger = 70.0
			stats.dao_heart = 60.0
			var before: Dictionary[String, float] = _capture_stats_state(stats)
			_invoke_public_operation(stats, operation, value)
			if not _expect_stats_state_unchanged("%s rejects %s" % [operation, value], stats, before):
				return false
	for rate_name: String in ["dao_rate", "health_rate"]:
		for value: float in nonfinite_values:
			var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
			stats.health = 80.0
			stats.dao_heart = 60.0
			var before: Dictionary[String, float] = _capture_stats_state(stats)
			if rate_name == "dao_rate":
				stats.apply_environment_effects(1.0, value, 1.0)
			else:
				stats.apply_environment_effects(1.0, 1.0, value)
			if not _expect_stats_state_unchanged("environment %s rejects %s" % [rate_name, value], stats, before):
				return false
	return true

func _validate_nonfinite_tunings_are_atomic() -> bool:
	var nonfinite_values: Array[float] = [NAN, INF, -INF]
	for value: float in nonfinite_values:
		for tuning_name: String in ["hunger_decay_per_second", "rest_dao_heart_recovery_per_second"]:
			var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
			stats.set(tuning_name, value)
			var before: Dictionary[String, float] = _capture_stats_state(stats)
			stats.tick(1.0, false, tuning_name == "rest_dao_heart_recovery_per_second")
			if not _expect_stats_state_unchanged("tick rejects %s=%s" % [tuning_name, value], stats, before):
				return false
		var starving_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
		starving_stats.hunger = 0.0
		starving_stats.starvation_damage_per_second = value
		var starving_before: Dictionary[String, float] = _capture_stats_state(starving_stats)
		starving_stats.tick(1.0)
		if not _expect_stats_state_unchanged("starvation rejects %s" % value, starving_stats, starving_before):
			return false
		var gather_stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
		gather_stats.gather_hunger_cost = value
		var gather_before: Dictionary[String, float] = _capture_stats_state(gather_stats)
		if not _expect_true("gather rejects nonfinite cost %s" % value, not gather_stats.apply_gather_action()):
			return false
		if not _expect_stats_state_unchanged("gather cost %s is atomic" % value, gather_stats, gather_before):
			return false
	return true

func _validate_invalid_limits_are_atomic() -> bool:
	var invalid_limits: Array[float] = [NAN, INF, -INF, -1.0]
	var operations: Array[String] = ["tick", "food", "dao", "environment", "gather"]
	for limit_name: String in ["max_health", "max_hunger", "max_dao_heart"]:
		for limit_value: float in invalid_limits:
			for operation: String in operations:
				var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
				stats.health = 80.0
				stats.hunger = 70.0
				stats.dao_heart = 60.0
				stats.set(limit_name, limit_value)
				var before: Dictionary[String, float] = _capture_stats_state(stats)
				var succeeded: bool = _invoke_public_operation(stats, operation)
				if operation == "gather" and not _expect_true("gather rejects invalid %s=%s" % [limit_name, limit_value], not succeeded):
					return false
				if not _expect_stats_state_unchanged("%s rejects %s=%s" % [operation, limit_name, limit_value], stats, before):
					return false
	return true

func _validate_actions() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	stats.hunger = 80.0
	stats.dao_heart = 80.0
	var hunger_before: float = stats.hunger
	var dao_heart_before: float = stats.dao_heart
	if not _expect_true("gather action succeeds while alive", stats.apply_gather_action()):
		return false
	if not _expect_true("gather costs hunger", stats.hunger < hunger_before):
		return false
	if not _expect_close("gather does not cost dao heart", stats.dao_heart, dao_heart_before):
		return false
	stats.apply_dao_heart_change(-15.0)
	if not _expect_close("explicit change affects dao heart", stats.dao_heart, dao_heart_before - 15.0):
		return false
	stats.hunger = 25.0
	stats.apply_food(20.0)
	if not _expect_close("food restores hunger", stats.hunger, 45.0):
		return false
	stats.apply_food(1000.0)
	return _expect_close("food clamps hunger", stats.hunger, stats.max_hunger)

func _validate_environment_effects() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	stats.dao_heart = 50.0
	stats.health = 80.0
	stats.apply_environment_effects(2.0, -3.0, 4.0)
	if not _expect_close("negative environment rate lowers dao heart", stats.dao_heart, 44.0):
		return false
	if not _expect_close("positive environment rate raises health", stats.health, 88.0):
		return false
	stats.apply_environment_effects(1.0, 2.0, -5.0)
	if not _expect_close("positive environment rate raises dao heart", stats.dao_heart, 46.0):
		return false
	if not _expect_close("negative environment rate lowers health", stats.health, 83.0):
		return false
	stats.apply_environment_effects(0.0, 100.0, 100.0)
	stats.apply_environment_effects(-2.0, 100.0, 100.0)
	return (
		_expect_close("nonpositive environment delta preserves dao heart", stats.dao_heart, 46.0)
		and _expect_close("nonpositive environment delta preserves health", stats.health, 83.0)
	)

func _validate_starvation_damage() -> bool:
	var stats: PlayerSurvivalStats = PlayerSurvivalStatsScript.new()
	stats.hunger = 0.0
	var health_before := stats.health
	stats.tick(2.0)

	if not _expect_true("starvation damages health", stats.health < health_before):
		return false

	stats.health = -10.0
	stats.hunger = -10.0
	stats.dao_heart = 200.0
	stats.tick(1.0)

	return (
		_expect_close("health clamps low", stats.health, 0.0)
		and _expect_close("hunger clamps low", stats.hunger, 0.0)
		and _expect_close("dao heart clamps high", stats.dao_heart, stats.max_dao_heart)
	)

func _validate_debug_player_connection() -> bool:
	var player: DebugPlayer = DebugPlayerScript.new()
	var stats := player.get_survival_stats()

	if not _expect_true("debug player exposes survival stats", stats != null):
		player.free()
		return false

	stats.hunger = 40.0
	var hunger_before := stats.hunger

	if not _expect_true("debug player gather affects stats", player.debug_gather()):
		player.free()
		return false

	if not _expect_true("debug player gather costs hunger", stats.hunger < hunger_before):
		player.free()
		return false

	stats.hunger = 20.0
	player.debug_eat()
	var is_food_applied := stats.hunger > 20.0
	player.free()
	return _expect_true("debug player eat restores hunger", is_food_applied)

func _validate_game_player_connection() -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	var stats := player.get_survival_stats()

	if not _expect_true("game player exposes survival stats", stats != null):
		player.free()
		return false

	stats.hunger = 40.0
	var hunger_before := stats.hunger

	if not _expect_true("game player gather affects stats", player.debug_gather()):
		player.free()
		return false

	if not _expect_true("game player gather costs hunger", stats.hunger < hunger_before):
		player.free()
		return false

	stats.hunger = 20.0
	player.debug_eat()
	var is_food_applied := stats.hunger > 20.0
	player.free()
	return _expect_true("game player eat restores hunger", is_food_applied)

func _invoke_public_operation(stats: PlayerSurvivalStats, operation: String, value: float = 1.0) -> bool:
	match operation:
		"tick":
			stats.tick(value)
		"food":
			stats.apply_food(value)
		"dao":
			stats.apply_dao_heart_change(value)
		"environment_delta":
			stats.apply_environment_effects(value, 1.0, 1.0)
		"environment":
			stats.apply_environment_effects(1.0, -1.0, -1.0)
		"gather":
			return stats.apply_gather_action()
	return true

func _capture_stats_state(stats: PlayerSurvivalStats) -> Dictionary[String, float]:
	return {"health": stats.health, "hunger": stats.hunger, "dao_heart": stats.dao_heart}

func _expect_stats_state_unchanged(label: String, stats: PlayerSurvivalStats, before: Dictionary[String, float]) -> bool:
	return (
		_expect_close("%s health" % label, stats.health, before["health"])
		and _expect_close("%s hunger" % label, stats.hunger, before["hunger"])
		and _expect_close("%s dao heart" % label, stats.dao_heart, before["dao_heart"])
	)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false

func _expect_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= FLOAT_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
