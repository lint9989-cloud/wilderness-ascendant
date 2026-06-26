class_name BuildingMenuHud
extends CanvasLayer

const BuildingCatalogScript := preload("res://scripts/buildings/building_catalog.gd")
const MaterialCatalogScript := preload("res://scripts/resources/material_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")

const INPUT_LOCK_ID: String = "building_menu"

@export var player_path: NodePath
@export var construction_controller_path: NodePath
@export var cultivation_controller_path: NodePath

var _player: GamePlayer
var _construction_controller: Node
var _cultivation_controller: CultivationController
var _panel: PanelContainer
var _status_label: Label
var _list: VBoxContainer
var _selected_building_id: String = ""
var _refresh_elapsed: float = 0.0

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_construction_controller = get_node_or_null(construction_controller_path)
	_cultivation_controller = get_node_or_null(cultivation_controller_path) as CultivationController
	if _panel == null:
		_build_interface()
	set_menu_open(false)
	_refresh()

func _process(delta: float) -> void:
	_refresh_elapsed += delta
	if _refresh_elapsed < 0.25:
		return
	_refresh_elapsed = 0.0
	_refresh()

## Opens or closes the building menu while updating the player's gameplay input lock.
func set_menu_open(is_open: bool) -> void:
	if _panel != null:
		_panel.visible = is_open
	if _player != null:
		_player.set_gameplay_input_lock(INPUT_LOCK_ID, is_open)

## Returns whether the building menu panel is visible.
func is_menu_open() -> bool:
	return _panel != null and _panel.visible

## Selects a building and starts blueprint placement through the construction controller.
func select_building(building_id: String) -> bool:
	if _construction_controller == null or not _construction_controller.has_method("start_blueprint"):
		return false

	var started := bool(_construction_controller.call("start_blueprint", building_id))
	if started:
		_selected_building_id = building_id
		set_menu_open(true)
	_refresh()
	return started

## Returns the selected building id for tests and future state restoration.
func get_selected_building_id() -> String:
	return _selected_building_id

## Returns current visible guidance text for UI smoke tests.
func get_visible_debug_text() -> String:
	return _status_label.text if _status_label != null else ""

func _build_interface() -> void:
	_panel = PanelContainer.new()
	_panel.name = "BuildingMenu"
	_panel.offset_left = 680.0
	_panel.offset_top = 300.0
	_panel.offset_right = 1010.0
	_panel.offset_bottom = 620.0
	_panel.add_theme_stylebox_override("panel", GameUiStyleFactoryScript.make_panel_style())
	add_child(_panel)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 12)
	margin.add_theme_constant_override("margin_top", 10)
	margin.add_theme_constant_override("margin_right", 12)
	margin.add_theme_constant_override("margin_bottom", 10)
	_panel.add_child(margin)

	var layout := VBoxContainer.new()
	layout.add_theme_constant_override("separation", 8)
	margin.add_child(layout)

	var header := HBoxContainer.new()
	layout.add_child(header)

	var title := Label.new()
	title.text = "建造"
	title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title.add_theme_font_size_override("font_size", 18)
	header.add_child(title)

	var close_button := Button.new()
	close_button.text = "×"
	close_button.custom_minimum_size = Vector2(30.0, 30.0)
	GameUiStyleFactoryScript.style_button(close_button, Color(0.42, 0.31, 0.28))
	close_button.pressed.connect(set_menu_open.bind(false))
	header.add_child(close_button)

	_status_label = Label.new()
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 12)
	layout.add_child(_status_label)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	layout.add_child(scroll)

	_list = VBoxContainer.new()
	_list.add_theme_constant_override("separation", 6)
	scroll.add_child(_list)

	for building in BuildingCatalogScript.get_all_buildings():
		_add_building_button(building)

func _add_building_button(building: RefCounted) -> void:
	var button := Button.new()
	button.custom_minimum_size = Vector2(0.0, 42.0)
	button.text = _format_building_button_text(building)
	button.tooltip_text = _format_recipe_text(building.get("recipe"))
	GameUiStyleFactoryScript.style_button(button, _get_category_color(String(building.get("category"))))
	button.pressed.connect(select_building.bind(String(building.get("id"))))
	_list.add_child(button)

func _refresh() -> void:
	if _status_label == null:
		return

	_status_label.text = "选择建筑后进入蓝图模式。左键确认，右键或 Esc 取消。"
	if not is_menu_open() or _list == null:
		return

	var index := 0
	for building in BuildingCatalogScript.get_all_buildings():
		if index >= _list.get_child_count():
			return
		var button := _list.get_child(index) as Button
		if button != null:
			var unlocked := _is_unlocked(building)
			var affordable := _can_afford(building)
			button.text = _format_building_button_text(building)
			button.disabled = not unlocked or not affordable
		index += 1

func _format_building_button_text(building: RefCounted) -> String:
	var display_name := String(building.get("display_name"))
	var category := String(building.get("category"))
	var state := "可建造" if _is_unlocked(building) and _can_afford(building) else _get_unavailable_reason(building)
	return "%s｜%s｜%s" % [display_name, category, state]

func _format_recipe_text(recipe: Dictionary) -> String:
	var parts: Array[String] = []
	for material_id in recipe.keys():
		parts.append("%s x%d" % [MaterialCatalogScript.get_display_name(String(material_id)), int(recipe[material_id])])
	return "材料：" + "，".join(parts)

func _get_unavailable_reason(building: RefCounted) -> String:
	if not _is_unlocked(building):
		return "境界不足"
	if not _can_afford(building):
		return "材料不足"
	return "不可用"

func _can_afford(building: RefCounted) -> bool:
	if _player == null:
		return false
	var inventory := _player.get_inventory()
	return inventory != null and inventory.has_items(building.get("recipe"))

func _is_unlocked(building: RefCounted) -> bool:
	return _get_realm() >= int(building.get("unlock_realm"))

func _get_realm() -> PlayerCultivationState.Realm:
	if _cultivation_controller == null:
		return PlayerCultivationState.Realm.MORTAL
	return _cultivation_controller.get_cultivation_state().get_realm()

func _get_category_color(category: String) -> Color:
	match category:
		"生存":
			return Color(0.66, 0.50, 0.22)
		"制器":
			return Color(0.48, 0.58, 0.62)
		"修仙":
			return Color(0.46, 0.38, 0.78)
		"防御":
			return Color(0.42, 0.62, 0.72)
		"生产":
			return Color(0.42, 0.66, 0.36)
		_:
			return Color(0.56, 0.52, 0.42)
