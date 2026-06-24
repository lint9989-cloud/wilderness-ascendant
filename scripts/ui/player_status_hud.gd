class_name PlayerStatusHud
extends CanvasLayer

const HUD_MARGIN: float = 18.0
const HUD_WIDTH: float = 320.0
const BAR_HEIGHT: float = 12.0

@export var player_path: NodePath
@export var environment_path: NodePath

var _player: Node
var _environment: SurvivalEnvironmentController
var _region_label: Label
var _pressure_label: Label
var _health_label: Label
var _hunger_label: Label
var _mind_label: Label
var _spirit_label: Label
var _message_label: Label
var _health_bar: ProgressBar
var _hunger_bar: ProgressBar
var _mind_bar: ProgressBar
var _spirit_bar: ProgressBar

func _ready() -> void:
	_player = get_node_or_null(player_path)
	_environment = get_node_or_null(environment_path) as SurvivalEnvironmentController
	_build_hud()
	_update_survival_stats()
	_update_environment_info()

func _process(_delta: float) -> void:
	_update_survival_stats()
	_update_interaction_info()
	_update_environment_info()

func _build_hud() -> void:
	var panel := PanelContainer.new()
	panel.name = "PlayerStatus"
	panel.offset_left = HUD_MARGIN
	panel.offset_top = HUD_MARGIN
	panel.custom_minimum_size = Vector2(HUD_WIDTH, 0.0)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 12)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "角色状态"
	title.add_theme_font_size_override("font_size", 17)
	layout.add_child(title)

	_region_label = Label.new()
	_region_label.add_theme_font_size_override("font_size", 13)
	layout.add_child(_region_label)

	_pressure_label = Label.new()
	_pressure_label.add_theme_font_size_override("font_size", 11)
	_pressure_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_pressure_label)

	_health_label = Label.new()
	_health_bar = _create_status_bar(Color(0.82, 0.18, 0.16))
	_add_status_row(layout, "生命", _health_label, _health_bar)

	_hunger_label = Label.new()
	_hunger_bar = _create_status_bar(Color(0.86, 0.55, 0.18))
	_add_status_row(layout, "饥饿", _hunger_label, _hunger_bar)

	_mind_label = Label.new()
	_mind_bar = _create_status_bar(Color(0.40, 0.62, 0.92))
	_add_status_row(layout, "心神", _mind_label, _mind_bar)

	_spirit_label = Label.new()
	_spirit_bar = _create_status_bar(Color(0.48, 0.86, 0.82))
	_add_status_row(layout, "灵力", _spirit_label, _spirit_bar)

	_message_label = Label.new()
	_message_label.add_theme_font_size_override("font_size", 12)
	_message_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	layout.add_child(_message_label)

func _add_status_row(layout: VBoxContainer, stat_name: String, value_label: Label, progress_bar: ProgressBar) -> void:
	var row := VBoxContainer.new()
	row.add_theme_constant_override("separation", 3)
	layout.add_child(row)

	value_label.text = "%s --/--" % stat_name
	value_label.add_theme_font_size_override("font_size", 13)
	row.add_child(value_label)
	row.add_child(progress_bar)

func _create_status_bar(fill_color: Color) -> ProgressBar:
	var progress_bar := ProgressBar.new()
	progress_bar.custom_minimum_size = Vector2(HUD_WIDTH - 24.0, BAR_HEIGHT)
	progress_bar.show_percentage = false
	progress_bar.max_value = 100.0
	progress_bar.value = 0.0
	progress_bar.add_theme_stylebox_override("background", _make_bar_style(Color(0.0, 0.0, 0.0, 0.46)))
	progress_bar.add_theme_stylebox_override("fill", _make_bar_style(fill_color))
	return progress_bar

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.06, 0.07, 0.06, 0.82)
	style.corner_radius_top_left = 6
	style.corner_radius_top_right = 6
	style.corner_radius_bottom_left = 6
	style.corner_radius_bottom_right = 6
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.72, 0.68, 0.48, 0.36)
	return style

func _make_bar_style(color: Color) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = color
	style.corner_radius_top_left = 3
	style.corner_radius_top_right = 3
	style.corner_radius_bottom_left = 3
	style.corner_radius_bottom_right = 3
	return style

func _update_survival_stats() -> void:
	if _health_label == null:
		return

	var stats := _get_player_stats()

	if stats == null:
		_set_survival_stat(_health_label, _health_bar, "生命", 0.0, 100.0)
		_set_survival_stat(_hunger_label, _hunger_bar, "饥饿", 0.0, 100.0)
		_set_survival_stat(_mind_label, _mind_bar, "心神", 0.0, 100.0)
		_set_survival_stat(_spirit_label, _spirit_bar, "灵力", 0.0, 100.0)
		return

	_set_survival_stat(_health_label, _health_bar, "生命", stats.health, stats.max_health)
	_set_survival_stat(_hunger_label, _hunger_bar, "饥饿", stats.hunger, stats.max_hunger)
	_set_survival_stat(_mind_label, _mind_bar, "心神", stats.mind, stats.max_mind)
	_set_survival_stat(_spirit_label, _spirit_bar, "灵力", stats.spirit, stats.max_spirit)

func _update_interaction_info() -> void:
	if _message_label == null:
		return

	_message_label.text = _get_player_message()

func _update_environment_info() -> void:
	if _region_label == null:
		return

	if _environment == null:
		_region_label.text = "区域：未知"
		_pressure_label.text = "环境压力：--"
		return

	var snapshot := _environment.get_status_snapshot()
	var biome_name := str(snapshot.get("biome_name", "未知"))
	var danger_level := int(snapshot.get("danger_level", 0))
	var mind_drain := float(snapshot.get("mind_drain_per_second", 0.0))
	var health_damage := float(snapshot.get("health_damage_per_second", 0.0))
	var spirit_gain := float(snapshot.get("spirit_gain_per_second", 0.0))
	var campfire_protected := bool(snapshot.get("campfire_protected", false))
	var protection_text := "  火堆庇护" if campfire_protected else ""

	_region_label.text = "区域：%s  危险等级：%d" % [biome_name, danger_level]
	_pressure_label.text = "心神 -%.2f/s  生命 -%.2f/s  灵力 +%.2f/s%s" % [
		mind_drain,
		health_damage,
		spirit_gain,
		protection_text,
	]

func _get_player_stats() -> PlayerSurvivalStats:
	if _player == null or not _player.has_method("get_survival_stats"):
		return null

	return _player.call("get_survival_stats") as PlayerSurvivalStats

func _get_player_message() -> String:
	if _player == null or not _player.has_method("get_last_interaction_message"):
		return ""

	return str(_player.call("get_last_interaction_message"))

func _set_survival_stat(value_label: Label, progress_bar: ProgressBar, stat_name: String, current_value: float, maximum_value: float) -> void:
	var safe_maximum := maxf(maximum_value, 1.0)
	var safe_value := clampf(current_value, 0.0, safe_maximum)
	value_label.text = "%s %03d/%03d" % [stat_name, int(round(safe_value)), int(round(safe_maximum))]
	progress_bar.max_value = safe_maximum
	progress_bar.value = safe_value
