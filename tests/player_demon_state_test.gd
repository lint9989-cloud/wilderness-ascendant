extends SceneTree

const PlayerDemonStateScript := preload("res://scripts/player/player_demon_state.gd")

const FLOAT_EPSILON: float = 0.000001

func _init() -> void:
	if not _validate_default_state():
		quit(1)
		return

	if not _validate_intent_changes():
		quit(1)
		return

	if not _validate_tier_boundaries():
		quit(1)
		return

	if not _validate_dao_heart_pressure():
		quit(1)
		return

	if not _validate_force_refinement():
		quit(1)
		return

	if not _validate_snapshot():
		quit(1)
		return

	print("Player demon state test passed.")
	quit(0)

func _validate_default_state() -> bool:
	var state := PlayerDemonStateScript.new()
	return (
		_expect_close("demon intent starts at zero", state.demon_intent, 0.0)
		and _expect_equal("default tier is dormant", state.get_tier(), PlayerDemonStateScript.Tier.DORMANT)
	)

func _validate_intent_changes() -> bool:
	var state := PlayerDemonStateScript.new()
	state.add_demon_intent(30.0)
	if not _expect_close("positive add increases intent", state.demon_intent, 30.0):
		return false

	state.add_demon_intent(1000.0)
	if not _expect_close("add clamps at maximum", state.demon_intent, 100.0):
		return false

	state.add_demon_intent(0.0)
	state.add_demon_intent(-20.0)
	if not _expect_close("nonpositive add is ignored", state.demon_intent, 100.0):
		return false

	state.reduce_demon_intent(35.0)
	if not _expect_close("positive reduction lowers intent", state.demon_intent, 65.0):
		return false

	state.reduce_demon_intent(1000.0)
	if not _expect_close("reduction clamps at zero", state.demon_intent, 0.0):
		return false

	state.reduce_demon_intent(0.0)
	state.reduce_demon_intent(-20.0)
	return _expect_close("nonpositive reduction is ignored", state.demon_intent, 0.0)

func _validate_tier_boundaries() -> bool:
	var cases: Array[Dictionary] = [
		{"intent": 0.0, "tier": PlayerDemonStateScript.Tier.DORMANT},
		{"intent": 24.999, "tier": PlayerDemonStateScript.Tier.DORMANT},
		{"intent": 25.0, "tier": PlayerDemonStateScript.Tier.STIRRING},
		{"intent": 25.001, "tier": PlayerDemonStateScript.Tier.STIRRING},
		{"intent": 59.999, "tier": PlayerDemonStateScript.Tier.STIRRING},
		{"intent": 60.0, "tier": PlayerDemonStateScript.Tier.CRAVING},
		{"intent": 60.001, "tier": PlayerDemonStateScript.Tier.CRAVING},
		{"intent": 89.999, "tier": PlayerDemonStateScript.Tier.CRAVING},
		{"intent": 90.0, "tier": PlayerDemonStateScript.Tier.UNCONTROLLED},
		{"intent": 90.001, "tier": PlayerDemonStateScript.Tier.UNCONTROLLED},
		{"intent": 100.0, "tier": PlayerDemonStateScript.Tier.UNCONTROLLED},
	]

	for case: Dictionary in cases:
		var state := PlayerDemonStateScript.new()
		state.add_demon_intent(case["intent"] as float)
		if not _expect_equal(
			"tier at intent %s" % case["intent"],
			state.get_tier(),
			case["tier"] as int
		):
			return false

	return true

func _validate_dao_heart_pressure() -> bool:
	var cases: Array[Dictionary] = [
		{"intent": 0.0, "expected": 0.0},
		{"intent": 25.0, "expected": 0.01},
		{"intent": 60.0, "expected": 0.04},
		{"intent": 90.0, "expected": 0.12},
	]

	for case: Dictionary in cases:
		var state := PlayerDemonStateScript.new()
		state.add_demon_intent(case["intent"] as float)
		if not _expect_close(
			"nearby-human pressure at intent %s" % case["intent"],
			state.get_dao_heart_pressure_per_second(true),
			case["expected"] as float
		):
			return false
		if not _expect_close(
			"no-human pressure at intent %s" % case["intent"],
			state.get_dao_heart_pressure_per_second(false),
			0.0
		):
			return false

	return true

func _validate_force_refinement() -> bool:
	var dormant := PlayerDemonStateScript.new()
	if not _expect_false("dormant never forces refinement", dormant.should_force_refinement(0.0, true)):
		return false

	var stirring := PlayerDemonStateScript.new()
	stirring.add_demon_intent(25.0)
	if not _expect_false("stirring never forces refinement", stirring.should_force_refinement(0.0, true)):
		return false

	var craving := PlayerDemonStateScript.new()
	craving.add_demon_intent(60.0)
	if not _expect_true("craving forces at threshold", craving.should_force_refinement(25.0, true)):
		return false
	if not _expect_true("craving clamps negative dao heart", craving.should_force_refinement(-10.0, true)):
		return false
	if not _expect_false("craving does not force above threshold", craving.should_force_refinement(25.001, true)):
		return false
	if not _expect_false("craving does not force without human", craving.should_force_refinement(0.0, false)):
		return false

	var uncontrolled := PlayerDemonStateScript.new()
	uncontrolled.add_demon_intent(90.0)
	if not _expect_true("uncontrolled forces at threshold", uncontrolled.should_force_refinement(60.0, true)):
		return false
	if not _expect_true("uncontrolled clamps negative dao heart", uncontrolled.should_force_refinement(-10.0, true)):
		return false
	if not _expect_false("uncontrolled does not force above threshold", uncontrolled.should_force_refinement(60.001, true)):
		return false
	return _expect_false(
		"uncontrolled does not force without human",
		uncontrolled.should_force_refinement(0.0, false)
	)

func _validate_snapshot() -> bool:
	var state := PlayerDemonStateScript.new()
	state.add_demon_intent(60.0)
	var snapshot: Dictionary = state.get_snapshot()
	return (
		_expect_equal("snapshot has exactly two entries", snapshot.size(), 2)
		and _expect_true("snapshot contains demon intent", snapshot.has("demon_intent"))
		and _expect_true("snapshot contains tier", snapshot.has("tier"))
		and _expect_close("snapshot returns demon intent", snapshot["demon_intent"] as float, 60.0)
		and _expect_equal("snapshot returns tier", snapshot["tier"] as int, PlayerDemonStateScript.Tier.CRAVING)
	)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false

func _expect_false(label: String, condition: bool) -> bool:
	return _expect_true(label, not condition)

func _expect_equal(label: String, actual: int, expected: int) -> bool:
	if actual == expected:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false

func _expect_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= FLOAT_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
