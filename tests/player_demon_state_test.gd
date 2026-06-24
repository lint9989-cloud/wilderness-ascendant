extends SceneTree

const PlayerDemonStateScript := preload("res://scripts/player/player_demon_state.gd")

const FLOAT_EPSILON: float = 0.000001

func _init() -> void:
	if not _validate_default_state():
		quit(1)
		return

	if not _validate_read_only_state():
		quit(1)
		return

	if not _validate_intent_changes():
		quit(1)
		return

	if not _validate_nonfinite_intent_changes():
		quit(1)
		return

	if not _validate_backing_intent_invariant():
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

func _validate_read_only_state() -> bool:
	var state := PlayerDemonStateScript.new()
	state.add_demon_intent(10.0)
	var external_values: Array[float] = [90.0, -1.0, 101.0, NAN, INF, -INF]
	for external_value: float in external_values:
		state.demon_intent = external_value
		if not _expect_close(
			"external assignment cannot mutate intent with %s" % external_value,
			state.demon_intent,
			10.0
		):
			return false
	return true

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

func _validate_nonfinite_intent_changes() -> bool:
	var state := PlayerDemonStateScript.new()
	state.add_demon_intent(40.0)

	state.add_demon_intent(NAN)
	if not _expect_close("NaN add is ignored", state.demon_intent, 40.0):
		return false
	state.reduce_demon_intent(NAN)
	if not _expect_close("NaN reduction is ignored", state.demon_intent, 40.0):
		return false

	state.add_demon_intent(-INF)
	state.reduce_demon_intent(-INF)
	if not _expect_close("negative infinity amounts are ignored", state.demon_intent, 40.0):
		return false

	state.add_demon_intent(INF)
	if not _expect_close("positive infinity add is ignored", state.demon_intent, 40.0):
		return false
	if not _expect_finite("positive infinity add stores a finite value", state.demon_intent):
		return false
	if not _expect_equal(
		"positive infinity add produces valid tier",
		state.get_tier(),
		PlayerDemonStateScript.Tier.STIRRING
	):
		return false

	var maximum_snapshot: Dictionary = state.get_snapshot()
	if not (
		_expect_close("infinite-add snapshot intent stays valid", maximum_snapshot["demon_intent"] as float, 40.0)
		and _expect_equal(
			"infinite-add snapshot tier stays valid",
			maximum_snapshot["tier"] as int,
			PlayerDemonStateScript.Tier.STIRRING
		)
	):
		return false

	state.reduce_demon_intent(INF)
	if not _expect_close("positive infinity reduction is ignored", state.demon_intent, 40.0):
		return false
	if not _expect_finite("positive infinity reduction stores a finite value", state.demon_intent):
		return false
	if not _expect_equal(
		"positive infinity reduction produces valid tier",
		state.get_tier(),
		PlayerDemonStateScript.Tier.STIRRING
	):
		return false

	var zero_snapshot: Dictionary = state.get_snapshot()
	return (
		_expect_close("infinite-reduction snapshot intent stays valid", zero_snapshot["demon_intent"] as float, 40.0)
		and _expect_equal(
			"infinite-reduction snapshot tier stays valid",
			zero_snapshot["tier"] as int,
			PlayerDemonStateScript.Tier.STIRRING
		)
	)

func _validate_backing_intent_invariant() -> bool:
	var cases: Array[Dictionary] = [
		{"value": NAN, "expected": 0.0, "tier": PlayerDemonStateScript.Tier.DORMANT},
		{"value": INF, "expected": 0.0, "tier": PlayerDemonStateScript.Tier.DORMANT},
		{"value": -INF, "expected": 0.0, "tier": PlayerDemonStateScript.Tier.DORMANT},
		{"value": -20.0, "expected": 0.0, "tier": PlayerDemonStateScript.Tier.DORMANT},
		{"value": 120.0, "expected": 100.0, "tier": PlayerDemonStateScript.Tier.UNCONTROLLED},
	]
	for case: Dictionary in cases:
		var state := PlayerDemonStateScript.new()
		state._demon_intent = case["value"] as float
		var snapshot: Dictionary[String, Variant] = state.get_snapshot()
		if not (
			_expect_finite("backing write stores finite intent", state.demon_intent)
			and _expect_true("backing write stores in-range intent", state.demon_intent >= 0.0 and state.demon_intent <= 100.0)
			and _expect_close("backing write clamps or rejects intent", state.demon_intent, case["expected"] as float)
			and _expect_equal("backing write produces valid tier", state.get_tier(), case["tier"] as int)
			and _expect_finite("backing snapshot intent is finite", snapshot["demon_intent"] as float)
			and _expect_close("backing snapshot intent is in range", snapshot["demon_intent"] as float, case["expected"] as float)
		):
			return false
	return true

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
	if not _expect_false(
		"uncontrolled does not force without human",
		uncontrolled.should_force_refinement(0.0, false)
	):
		return false

	var nonfinite_dao_heart_values: Array[float] = [NAN, INF, -INF]
	for dao_heart_value: float in nonfinite_dao_heart_values:
		if not _expect_false(
			"craving rejects non-finite dao heart %s" % dao_heart_value,
			craving.should_force_refinement(dao_heart_value, true)
		):
			return false
		if not _expect_false(
			"uncontrolled rejects non-finite dao heart %s" % dao_heart_value,
			uncontrolled.should_force_refinement(dao_heart_value, true)
		):
			return false

	return true

func _validate_snapshot() -> bool:
	var state := PlayerDemonStateScript.new()
	state.add_demon_intent(60.0)
	var snapshot: Dictionary = state.get_snapshot()
	if not (
		_expect_equal("snapshot has exactly two entries", snapshot.size(), 2)
		and _expect_true("snapshot contains demon intent", snapshot.has("demon_intent"))
		and _expect_true("snapshot contains tier", snapshot.has("tier"))
		and _expect_close("snapshot returns demon intent", snapshot["demon_intent"] as float, 60.0)
		and _expect_equal("snapshot returns tier", snapshot["tier"] as int, PlayerDemonStateScript.Tier.CRAVING)
	):
		return false

	snapshot["demon_intent"] = 0.0
	snapshot["tier"] = PlayerDemonStateScript.Tier.DORMANT
	snapshot["extra"] = true
	var fresh_snapshot: Dictionary = state.get_snapshot()
	return (
		_expect_close("mutating snapshot does not change model intent", state.demon_intent, 60.0)
		and _expect_equal(
			"mutating snapshot does not change model tier",
			state.get_tier(),
			PlayerDemonStateScript.Tier.CRAVING
		)
		and _expect_equal("fresh snapshot still has exactly two entries", fresh_snapshot.size(), 2)
		and _expect_close("fresh snapshot preserves intent", fresh_snapshot["demon_intent"] as float, 60.0)
		and _expect_equal(
			"fresh snapshot preserves tier",
			fresh_snapshot["tier"] as int,
			PlayerDemonStateScript.Tier.CRAVING
		)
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

func _expect_finite(label: String, actual: float) -> bool:
	return _expect_true(label, not is_nan(actual) and not is_inf(actual))

func _expect_close(label: String, actual: float, expected: float) -> bool:
	if absf(actual - expected) <= FLOAT_EPSILON:
		return true

	printerr("Failed: %s actual=%s expected=%s" % [label, actual, expected])
	return false
