extends SceneTree

const WorldGeneratorScript := preload("res://scripts/world/world_generator.gd")
const DebugPlayerScript := preload("res://scripts/player/debug_player.gd")
const PlayerStatusHudScript := preload("res://scripts/ui/player_status_hud.gd")

func _init() -> void:
	call_deferred("_run_test")

func _run_test() -> void:
	var host := Node.new()
	var world_generator: WorldGenerator = WorldGeneratorScript.new()
	world_generator.name = "WorldGenerator"
	world_generator.auto_generate_on_ready = false
	host.add_child(world_generator)

	var player: DebugPlayer = DebugPlayerScript.new()
	player.name = "DebugPlayer"
	player.world_generator_path = NodePath("../WorldGenerator")
	player.survival_stats.max_health = 120.0
	player.survival_stats.health = 72.0
	player.survival_stats.max_hunger = 80.0
	player.survival_stats.hunger = 41.0
	player.survival_stats.max_dao_heart = 150.0
	player.survival_stats.dao_heart = 63.0
	player.survival_stats.hunger_decay_per_second = 0.0
	host.add_child(player)

	var hud: PlayerStatusHud = PlayerStatusHudScript.new()
	hud.name = "PlayerStatusHud"
	hud.player_path = NodePath("../DebugPlayer")
	host.add_child(hud)
	root.add_child(host)

	await process_frame

	var passed := (
		_expect_named_rows(hud)
		and _expect_row_value(hud, "HealthRow", "生命 072/120", 72.0, 120.0)
		and _expect_row_value(hud, "HungerRow", "饥饿 041/080", 41.0, 80.0)
		and _expect_row_value(hud, "DaoHeartRow", "道心 063/150", 63.0, 150.0)
	)

	host.queue_free()
	await process_frame
	if passed:
		print("Player status HUD three-stat test passed.")
		quit(0)
		return

	quit(1)

func _expect_named_rows(hud: PlayerStatusHud) -> bool:
	var status_rows: Array[Node] = hud.find_children("*Row", "VBoxContainer", true, false)
	return (
		_expect_true("HUD contains exactly three status rows", status_rows.size() == 3)
		and _expect_true("HUD contains HealthRow", hud.find_child("HealthRow", true, false) != null)
		and _expect_true("HUD contains HungerRow", hud.find_child("HungerRow", true, false) != null)
		and _expect_true("HUD contains DaoHeartRow", hud.find_child("DaoHeartRow", true, false) != null)
		and _expect_true("HUD omits MindRow", hud.find_child("MindRow", true, false) == null)
		and _expect_true("HUD omits SpiritRow", hud.find_child("SpiritRow", true, false) == null)
	)

func _expect_row_value(
	hud: PlayerStatusHud,
	row_name: String,
	expected_text: String,
	expected_value: float,
	expected_maximum: float
) -> bool:
	var row := hud.find_child(row_name, true, false) as VBoxContainer
	if not _expect_true("HUD contains %s for value verification" % row_name, row != null):
		return false

	var value_label := row.get_child(0) as Label
	var progress_bar := row.get_child(1) as ProgressBar
	return (
		_expect_true("%s displays the expected label and values" % row_name, value_label.text == expected_text)
		and _expect_true("%s progress value matches stats" % row_name, is_equal_approx(progress_bar.value, expected_value))
		and _expect_true("%s progress maximum matches stats" % row_name, is_equal_approx(progress_bar.max_value, expected_maximum))
	)

func _expect_true(label: String, condition: bool) -> bool:
	if condition:
		return true

	printerr("Failed: %s" % label)
	return false
