class_name WorldClockHud
extends CanvasLayer

const CLOCK_WIDTH: float = 184.0
const CLOCK_HEIGHT: float = 64.0
const CLOCK_MARGIN: float = 18.0

@export var time_system_path: NodePath

var _time_system: WorldTimeSystem
var _panel_style: StyleBoxFlat
var _phase_swatch: ColorRect
var _day_label: Label
var _period_label: Label
var _clock_label: Label

func _ready() -> void:
	_time_system = get_node_or_null(time_system_path) as WorldTimeSystem
	_build_clock()
	_update_clock()

func _process(_delta: float) -> void:
	_update_clock()

func _build_clock() -> void:
	var panel := PanelContainer.new()
	panel.name = "WorldClock"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -CLOCK_WIDTH - CLOCK_MARGIN
	panel.offset_top = CLOCK_MARGIN
	panel.offset_right = -CLOCK_MARGIN
	panel.offset_bottom = CLOCK_MARGIN + CLOCK_HEIGHT
	_panel_style = _make_panel_style()
	panel.add_theme_stylebox_override("panel", _panel_style)
	add_child(panel)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 10)
	panel.add_child(row)

	_phase_swatch = ColorRect.new()
	_phase_swatch.custom_minimum_size = Vector2(5.0, 0.0)
	_phase_swatch.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_phase_swatch.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(_phase_swatch)

	var text_margin := MarginContainer.new()
	text_margin.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_margin.add_theme_constant_override("margin_top", 7)
	text_margin.add_theme_constant_override("margin_right", 10)
	text_margin.add_theme_constant_override("margin_bottom", 7)
	row.add_child(text_margin)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 8)
	text_margin.add_child(content)

	var period_column := VBoxContainer.new()
	period_column.custom_minimum_size = Vector2(58.0, 0.0)
	period_column.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	period_column.add_theme_constant_override("separation", 1)
	content.add_child(period_column)

	_day_label = Label.new()
	_day_label.add_theme_font_size_override("font_size", 11)
	period_column.add_child(_day_label)

	_period_label = Label.new()
	_period_label.add_theme_font_size_override("font_size", 13)
	period_column.add_child(_period_label)

	_clock_label = Label.new()
	_clock_label.custom_minimum_size = Vector2(84.0, 0.0)
	_clock_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_clock_label.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_clock_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_clock_label.add_theme_font_size_override("font_size", 24)
	content.add_child(_clock_label)

func _update_clock() -> void:
	if _day_label == null:
		return

	if _time_system == null:
		_day_label.text = "第 -- 天"
		_period_label.text = "未知"
		_clock_label.text = "--:--"
		_apply_period_color(Color(0.55, 0.57, 0.58), Color(0.82, 0.84, 0.85))
		return

	_day_label.text = "第 %d 天" % _time_system.day_number
	_period_label.text = _time_system.get_period_display_name()
	_clock_label.text = _time_system.get_clock_text()

	match _time_system.get_period():
		WorldTimeSystem.Period.DAWN:
			_apply_period_color(Color(0.94, 0.58, 0.30), Color(1.0, 0.84, 0.64))
		WorldTimeSystem.Period.DAY:
			_apply_period_color(Color(0.95, 0.76, 0.25), Color(1.0, 0.94, 0.72))
		WorldTimeSystem.Period.DUSK:
			_apply_period_color(Color(0.78, 0.43, 0.48), Color(0.96, 0.76, 0.76))
		WorldTimeSystem.Period.NIGHT:
			_apply_period_color(Color(0.38, 0.56, 0.86), Color(0.72, 0.82, 1.0))

func _apply_period_color(accent_color: Color, text_color: Color) -> void:
	_phase_swatch.color = accent_color
	_panel_style.border_color = Color(accent_color.r, accent_color.g, accent_color.b, 0.58)
	_period_label.add_theme_color_override("font_color", text_color)
	_clock_label.add_theme_color_override("font_color", text_color)

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.045, 0.055, 0.88)
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.95, 0.76, 0.25, 0.58)
	return style
