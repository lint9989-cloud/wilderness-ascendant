extends SceneTree

const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")
const GamePlayerScript := preload("res://scripts/player/game_player.gd")

const FLOAT_EPSILON: float = 0.000001

func _init() -> void:
	if not _validate_game_player_refinement():
		quit(1)
		return

	if not _validate_debug_player_refinement():
		quit(1)
		return

	if not _validate_capped_refinement_costs():
		quit(1)
		return

	if not _validate_dead_player_refinement_is_atomic():
		quit(1)
		return

	if not _validate_player_state_isolation():
		quit(1)
		return

	if not _validate_game_player_invalid_gains():
		quit(1)
		return

	if not _validate_debug_player_invalid_gains():
		quit(1)
		return

	print("Player demon integration test passed.")
	quit(0)

func _validate_game_player_refinement() -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	var initial_state: PlayerDemonState = player.get_demon_state()
	player.record_human_refinement(30.0)
	var values: Dictionary[String, float] = player.get_survival_stats().get_values()
	var passed := (
		_expect_close("game player gains demon intent", initial_state.demon_intent, 30.0)
		and _expect_close("game player loses half as much dao heart", values["dao_heart"], 85.0)
		and _expect_visible_values_only("game player visible values", values)
		and _expect_true(
			"game player demon getter returns a stable instance",
			initial_state == player.get_demon_state()
		)
	)
	player.free()
	return passed

func _validate_debug_player_refinement() -> bool:
	var player: DebugPlayer = DebugPlayerScript.new()
	var initial_state: PlayerDemonState = player.get_demon_state()
	player.record_human_refinement(30.0)
	var values: Dictionary[String, float] = player.get_survival_stats().get_values()
	var passed := (
		_expect_close("debug player gains demon intent", initial_state.demon_intent, 30.0)
		and _expect_close("debug player loses half as much dao heart", values["dao_heart"], 85.0)
		and _expect_visible_values_only("debug player visible values", values)
		and _expect_true(
			"debug player demon getter returns a stable instance",
			initial_state == player.get_demon_state()
		)
	)
	player.free()
	return passed

func _validate_capped_refinement_costs() -> bool:
	var game_player: GamePlayer = GamePlayerScript.new()
	var debug_player: DebugPlayer = DebugPlayerScript.new()
	var game_passed := _expect_capped_refinement_cost(
		"game player",
		game_player.get_demon_state(),
		game_player.get_survival_stats(),
		Callable(game_player, "record_human_refinement")
	)
	var debug_passed := _expect_capped_refinement_cost(
		"debug player",
		debug_player.get_demon_state(),
		debug_player.get_survival_stats(),
		Callable(debug_player, "record_human_refinement")
	)
	game_player.free()
	debug_player.free()
	return game_passed and debug_passed

func _validate_dead_player_refinement_is_atomic() -> bool:
	var game_player: GamePlayer = GamePlayerScript.new()
	var debug_player: DebugPlayer = DebugPlayerScript.new()
	var game_passed := _expect_dead_refinement_is_atomic(
		"game player",
		game_player.get_demon_state(),
		game_player.get_survival_stats(),
		Callable(game_player, "record_human_refinement")
	)
	var debug_passed := _expect_dead_refinement_is_atomic(
		"debug player",
		debug_player.get_demon_state(),
		debug_player.get_survival_stats(),
		Callable(debug_player, "record_human_refinement")
	)
	game_player.free()
	debug_player.free()
	return game_passed and debug_passed

func _validate_player_state_isolation() -> bool:
	var first_game_player: GamePlayer = GamePlayerScript.new()
	var second_game_player: GamePlayer = GamePlayerScript.new()
	var first_debug_player: DebugPlayer = DebugPlayerScript.new()
	var second_debug_player: DebugPlayer = DebugPlayerScript.new()
	var first_state: PlayerDemonState = first_game_player.get_demon_state()
	var second_state: PlayerDemonState = second_game_player.get_demon_state()
	var first_debug_state: PlayerDemonState = first_debug_player.get_demon_state()
	var second_debug_state: PlayerDemonState = second_debug_player.get_demon_state()

	first_game_player.record_human_refinement(12.0)
	first_debug_player.record_human_refinement(7.0)
	var passed := (
		_expect_true("game players own distinct demon states", first_state != second_state)
		and _expect_true("debug players own distinct demon states", first_debug_state != second_debug_state)
		and _expect_true("formal and debug players own distinct demon states", first_state != first_debug_state)
		and _expect_close("first player mutation is retained", first_state.demon_intent, 12.0)
		and _expect_close("second player is unaffected", second_state.demon_intent, 0.0)
		and _expect_close("first debug player mutation is retained", first_debug_state.demon_intent, 7.0)
		and _expect_close("second debug player is unaffected", second_debug_state.demon_intent, 0.0)
	)
	first_game_player.free()
	second_game_player.free()
	first_debug_player.free()
	second_debug_player.free()
	return passed

func _validate_game_player_invalid_gains() -> bool:
	var player: GamePlayer = GamePlayerScript.new()
	player.record_human_refinement(20.0)
	var passed := _expect_invalid_gains_are_noops(
		"game player",
		player.get_demon_state(),
		player.get_survival_stats(),
		Callable(player, "record_human_refinement")
	)
	player.free()
	return passed

func _validate_debug_player_invalid_gains() -> bool:
	var player: DebugPlayer = DebugPlayerScript.new()
	player.record_human_refinement(20.0)
	var passed := _expect_invalid_gains_are_noops(
		"debug player",
		player.get_demon_state(),
		player.get_survival_stats(),
		Callable(player, "record_human_refinement")
	)
	player.free()
	return passed

func _expect_invalid_gains_are_noops(
	label: String,
	demon_state: PlayerDemonState,
	survival_stats: PlayerSurvivalStats,
	record_refinement: Callable
) -> bool:
	var invalid_gains: Array[float] = [0.0, -10.0, NAN, INF, -INF]
	for invalid_gain: float in invalid_gains:
		record_refinement.call(invalid_gain)
		if not _expect_close(
			"%s ignores demon gain %s" % [label, invalid_gain],
			demon_state.demon_intent,
			20.0
		):
			return false
		if not _expect_close(
			"%s preserves dao heart for gain %s" % [label, invalid_gain],
			survival_stats.dao_heart,
			90.0
		):
			return false

	return true

func _expect_capped_refinement_cost(
	label: String,
	demon_state: PlayerDemonState,
	survival_stats: PlayerSurvivalStats,
	record_refinement: Callable
) -> bool:
	record_refinement.call(90.0)
	record_refinement.call(30.0)
	var passed := (
		_expect_close("%s caps demon intent" % label, demon_state.demon_intent, 100.0)
		and _expect_close(
			"%s charges only accepted intent near cap" % label,
			survival_stats.dao_heart,
			50.0
		)
	)

	record_refinement.call(30.0)
	return (
		_expect_close("%s remains at demon intent cap" % label, demon_state.demon_intent, 100.0)
		and _expect_close(
			"%s charges nothing when already capped" % label,
			survival_stats.dao_heart,
			50.0
		)
		and passed
	)

func _expect_dead_refinement_is_atomic(
	label: String,
	demon_state: PlayerDemonState,
	survival_stats: PlayerSurvivalStats,
	record_refinement: Callable
) -> bool:
	record_refinement.call(20.0)
	survival_stats.health = 0.0
	record_refinement.call(30.0)
	return (
		_expect_close("%s dead refinement preserves demon intent" % label, demon_state.demon_intent, 20.0)
		and _expect_close(
			"%s dead refinement preserves dao heart" % label,
			survival_stats.dao_heart,
			90.0
		)
	)

func _expect_visible_values_only(label: String, values: Dictionary[String, float]) -> bool:
	return (
		_expect_true("%s contain exactly three entries" % label, values.size() == 3)
		and _expect_true("%s contain health" % label, values.has("health"))
		and _expect_true("%s contain hunger" % label, values.has("hunger"))
		and _expect_true("%s contain dao heart" % label, values.has("dao_heart"))
		and _expect_true("%s omit demon intent" % label, not values.has("demon_intent"))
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
