extends SceneTree

const PlayerSurvivalStatsScript := preload("res://scripts/player/player_survival_stats.gd")
const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")

const FLOAT_EPSILON: float = 0.001

func _init() -> void:
	if not _validate_default_values():
		quit(1)
		return

	if not _validate_time_changes():
		quit(1)
		return

	if not _validate_nonpositive_time_is_noop():
		quit(1)
		return

	if not _validate_actions():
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
	var values: Dictionary = stats.get_values()

	return (
		_expect_close("health starts full", stats.health, stats.max_health)
		and _expect_close("hunger starts full", stats.hunger, stats.max_hunger)
		and _expect_close("dao heart starts full", stats.dao_heart, stats.max_dao_heart)
		and _expect_true("values contain health", values.has("health"))
		and _expect_true("values contain hunger", values.has("hunger"))
		and _expect_true("values contain dao heart", values.has("dao_heart"))
		and _expect_true("values omit mind", not values.has("mind"))
		and _expect_true("values omit spirit", not values.has("spirit"))
		and _expect_true("player starts alive", stats.is_alive())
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
