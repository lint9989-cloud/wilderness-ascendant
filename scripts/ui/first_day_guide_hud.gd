class_name FirstDayGuideHud
extends CanvasLayer

const FirstDayTutorialControllerScript := preload("res://scripts/gameplay/first_day_tutorial_controller.gd")

const GUIDE_WIDTH: float = 420.0
const GUIDE_HEIGHT: float = 66.0
const GUIDE_TOP: float = 18.0

@export var tutorial_path: NodePath

var _tutorial: FirstDayTutorialControllerScript
var _progress_label: Label
var _objective_label: Label

func _ready() -> void:
	_tutorial = get_node_or_null(tutorial_path) as FirstDayTutorialControllerScript
	_build_guide()
	_update_guide()

func _process(_delta: float) -> void:
	_update_guide()

func _build_guide() -> void:
	var panel := PanelContainer.new()
	panel.name = "FirstDayGuide"
	panel.anchor_left = 0.5
	panel.anchor_right = 0.5
	panel.offset_left = -GUIDE_WIDTH * 0.5
	panel.offset_top = GUIDE_TOP
	panel.offset_right = GUIDE_WIDTH * 0.5
	panel.offset_bottom = GUIDE_TOP + GUIDE_HEIGHT
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 14)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 14)
	margin.add_theme_constant_override("margin_bottom", 8)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 2)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "第一日"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 12)
	title.add_theme_color_override("font_color", Color(0.84, 0.78, 0.57))
	header.add_child(title)

	_progress_label = Label.new()
	_progress_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_progress_label.add_theme_font_size_override("font_size", 11)
	header.add_child(_progress_label)

	_objective_label = Label.new()
	_objective_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_objective_label.add_theme_font_size_override("font_size", 15)
	layout.add_child(_objective_label)

func _update_guide() -> void:
	if _objective_label == null:
		return

	if _tutorial == null:
		_progress_label.text = "--"
		_objective_label.text = "正在准备第一日目标"
		return

	_progress_label.text = _tutorial.get_progress_text()
	_objective_label.text = _tutorial.get_objective_text()

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.045, 0.05, 0.045, 0.88)
	style.corner_radius_top_left = 5
	style.corner_radius_top_right = 5
	style.corner_radius_bottom_left = 5
	style.corner_radius_bottom_right = 5
	style.border_width_left = 1
	style.border_width_top = 1
	style.border_width_right = 1
	style.border_width_bottom = 1
	style.border_color = Color(0.62, 0.55, 0.34, 0.58)
	return style
