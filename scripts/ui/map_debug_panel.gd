class_name MapDebugPanel
extends CanvasLayer

const PANEL_WIDTH: float = 330.0
const PANEL_MARGIN: float = 18.0

@export var world_generator_path: NodePath
@export var debug_renderer_path: NodePath
@export var camera_path: NodePath

var _world_generator: WorldGenerator
var _debug_renderer: WorldDebugRenderer
var _camera: WorldCameraController

var _seed_input: LineEdit
var _world_stats_label: Label
var _tile_checkbox: CheckBox
var _grid_checkbox: CheckBox
var _road_checkbox: CheckBox
var _resource_checkbox: CheckBox
var _poi_checkbox: CheckBox
var _spawn_checkbox: CheckBox
var _follow_checkbox: CheckBox

func _ready() -> void:
	_world_generator = get_node_or_null(world_generator_path) as WorldGenerator
	_debug_renderer = get_node_or_null(debug_renderer_path) as WorldDebugRenderer
	_camera = get_node_or_null(camera_path) as WorldCameraController
	_build_panel()
	_connect_world_generator()
	_sync_controls_from_nodes()

	if _world_generator != null and _world_generator.last_map_data != null:
		_update_world_stats(_world_generator.last_map_data)

## Refreshes the visible world statistics from the latest generated map.
func refresh_stats() -> void:
	if _world_generator == null or _world_generator.last_map_data == null:
		return

	_update_world_stats(_world_generator.last_map_data)

func _build_panel() -> void:
	var panel := PanelContainer.new()
	panel.name = "WorldDebugPanel"
	panel.anchor_left = 1.0
	panel.anchor_right = 1.0
	panel.offset_left = -PANEL_WIDTH - PANEL_MARGIN
	panel.offset_right = -PANEL_MARGIN
	panel.offset_top = PANEL_MARGIN
	panel.custom_minimum_size = Vector2(PANEL_WIDTH, 0.0)
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	add_child(panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_bottom", 10)
	panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 7)
	margin.add_child(layout)

	var title := Label.new()
	title.text = "世界调试"
	title.add_theme_font_size_override("font_size", 16)
	layout.add_child(title)
	layout.add_child(_create_seed_row())
	layout.add_child(_create_button_row())
	_add_checkboxes(layout)

	_world_stats_label = Label.new()
	_world_stats_label.text = "等待地图生成..."
	_world_stats_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_world_stats_label.add_theme_font_size_override("font_size", 12)
	layout.add_child(_world_stats_label)

func _create_seed_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var label := Label.new()
	label.text = "种子"
	row.add_child(label)

	_seed_input = LineEdit.new()
	_seed_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_seed_input.text_submitted.connect(_on_seed_submitted)
	row.add_child(_seed_input)
	return row

func _create_button_row() -> Control:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 6)

	var generate_button := Button.new()
	generate_button.text = "生成"
	generate_button.pressed.connect(_on_generate_pressed)
	row.add_child(generate_button)

	var random_button := Button.new()
	random_button.text = "随机"
	random_button.pressed.connect(_on_random_seed_pressed)
	row.add_child(random_button)
	return row

func _add_checkboxes(layout: VBoxContainer) -> void:
	_tile_checkbox = _create_checkbox("图块", _on_tile_toggled)
	_grid_checkbox = _create_checkbox("网格", _on_grid_toggled)
	_road_checkbox = _create_checkbox("道路", _on_road_toggled)
	_resource_checkbox = _create_checkbox("资源", _on_resource_toggled)
	_poi_checkbox = _create_checkbox("地点", _on_poi_toggled)
	_spawn_checkbox = _create_checkbox("出生", _on_spawn_toggled)
	_follow_checkbox = _create_checkbox("跟随", _on_follow_toggled)

	var first_row := HBoxContainer.new()
	first_row.add_theme_constant_override("separation", 4)
	first_row.add_child(_tile_checkbox)
	first_row.add_child(_grid_checkbox)
	first_row.add_child(_road_checkbox)
	first_row.add_child(_resource_checkbox)
	layout.add_child(first_row)

	var second_row := HBoxContainer.new()
	second_row.add_theme_constant_override("separation", 4)
	second_row.add_child(_poi_checkbox)
	second_row.add_child(_spawn_checkbox)
	second_row.add_child(_follow_checkbox)
	layout.add_child(second_row)

func _create_checkbox(label: String, callback: Callable) -> CheckBox:
	var checkbox := CheckBox.new()
	checkbox.text = label
	checkbox.toggled.connect(callback)
	return checkbox

func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.05, 0.055, 0.05, 0.74)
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

func _connect_world_generator() -> void:
	if _world_generator == null:
		push_warning("MapDebugPanel could not find a WorldGenerator node.")
		return

	_world_generator.world_generated.connect(_on_world_generated)

func _sync_controls_from_nodes() -> void:
	if _world_generator != null:
		_seed_input.text = str(_world_generator.world_seed)

	if _debug_renderer != null:
		_tile_checkbox.set_pressed_no_signal(_debug_renderer.use_tile_atlas)
		_grid_checkbox.set_pressed_no_signal(_debug_renderer.show_grid)
		_road_checkbox.set_pressed_no_signal(_debug_renderer.show_roads)
		_resource_checkbox.set_pressed_no_signal(_debug_renderer.show_resources)
		_poi_checkbox.set_pressed_no_signal(_debug_renderer.show_points_of_interest)
		_spawn_checkbox.set_pressed_no_signal(_debug_renderer.show_spawn)

	if _camera != null:
		_follow_checkbox.set_pressed_no_signal(_camera.follow_target)

func _on_seed_submitted(_text: String) -> void:
	_generate_from_seed_input()

func _on_generate_pressed() -> void:
	_generate_from_seed_input()

func _on_random_seed_pressed() -> void:
	if _world_generator == null:
		return

	var seed_value := _world_generator.create_random_seed()
	_seed_input.text = str(seed_value)
	_world_generator.generate_world(seed_value)

func _generate_from_seed_input() -> void:
	if _world_generator == null:
		return

	if not _seed_input.text.is_valid_int():
		_seed_input.text = str(_world_generator.world_seed)
		return

	_world_generator.generate_world(int(_seed_input.text))

func _on_tile_toggled(is_enabled: bool) -> void:
	if _debug_renderer == null:
		return

	_debug_renderer.use_tile_atlas = is_enabled
	_debug_renderer.refresh_display()

func _on_grid_toggled(is_enabled: bool) -> void:
	_set_renderer_flag("show_grid", is_enabled)

func _on_road_toggled(is_enabled: bool) -> void:
	_set_renderer_flag("show_roads", is_enabled)

func _on_resource_toggled(is_enabled: bool) -> void:
	_set_renderer_flag("show_resources", is_enabled)

func _on_poi_toggled(is_enabled: bool) -> void:
	_set_renderer_flag("show_points_of_interest", is_enabled)

func _on_spawn_toggled(is_enabled: bool) -> void:
	_set_renderer_flag("show_spawn", is_enabled)

func _on_follow_toggled(is_enabled: bool) -> void:
	if _camera != null:
		_camera.follow_target = is_enabled

func _set_renderer_flag(property_name: StringName, is_enabled: bool) -> void:
	if _debug_renderer == null:
		return

	_debug_renderer.set(property_name, is_enabled)
	_debug_renderer.queue_redraw()

func _on_world_generated(map_data: WorldMapData) -> void:
	_seed_input.text = str(map_data.seed)
	_update_world_stats(map_data)

func _update_world_stats(map_data: WorldMapData) -> void:
	var counts := map_data.get_biome_counts()
	var resource_counts := _count_all_resources(map_data)
	var total_cells := float(map_data.width * map_data.height)
	var lines: Array[String] = []
	lines.append("seed %s  spawn %s" % [map_data.seed, map_data.spawn_cell])
	lines.append("地形")

	for biome_id in BiomeType.get_all_ids():
		var count: int = counts.get(biome_id, 0)
		var ratio := float(count) / total_cells * 100.0
		lines.append("%s %.1f%%" % [BiomeType.get_display_name(biome_id), ratio])

	lines.append("资源 %s/%s/%s/%s" % [
		resource_counts.get(WorldResourceType.TREE, 0),
		resource_counts.get(WorldResourceType.STONE, 0),
		resource_counts.get(WorldResourceType.GRASS, 0),
		resource_counts.get(WorldResourceType.FOOD, 0),
	])
	lines.append("地点 %s  道路 %s" % [map_data.points_of_interest.size(), map_data.count_road_cells()])
	lines.append("signature %s" % map_data.build_reproduction_signature())
	_world_stats_label.text = "\n".join(lines)

func _count_all_resources(map_data: WorldMapData) -> Dictionary:
	var result: Dictionary = {}

	for resource_type in WorldResourceType.get_starting_resource_types():
		result[resource_type] = 0

	for marker in map_data.resource_markers:
		result[marker.resource_type] = result.get(marker.resource_type, 0) + 1

	return result
