class_name ProductionMenuHud
extends CanvasLayer

const ProductionCatalogScript := preload("res://scripts/production/production_catalog.gd")
const GameUiStyleFactoryScript := preload("res://scripts/ui/game_ui_style_factory.gd")
const ItemDisplayCatalogScript := preload("res://scripts/ui/item_display_catalog.gd")

const INPUT_LOCK_ID: String = "production_menu"

@export var player_path: NodePath
@export var production_controller_path: NodePath

var _player: GamePlayer
var _production_controller: Node
var _panel: PanelContainer
var _recipe_list: VBoxContainer
var _status_label: Label

func _ready() -> void:
	_player = get_node_or_null(player_path) as GamePlayer
	_production_controller = get_node_or_null(production_controller_path)
	_build_interface()
	set_menu_open(false)
	refresh_recipes()

func _input(event: InputEvent) -> void:
	var key_event := event as InputEventKey
	if key_event == null or not key_event.pressed or key_event.echo:
		return
	if key_event.keycode == KEY_P:
		set_menu_open(not is_menu_open())
		get_viewport().set_input_as_handled()
	elif key_event.keycode == KEY_ESCAPE and is_menu_open():
		set_menu_open(false)
		get_viewport().set_input_as_handled()

## Opens or closes the production menu and updates gameplay input lock.
func set_menu_open(is_open: bool) -> void:
	if _panel != null:
		_panel.visible = is_open
	if _player != null:
		_player.set_gameplay_input_lock(INPUT_LOCK_ID, is_open)

## Returns whether the production panel is visible.
func is_menu_open() -> bool:
	return _panel != null and _panel.visible

## Rebuilds recipe rows from the production catalog.
func refresh_recipes() -> void:
	if _recipe_list == null:
		return
	for child in _recipe_list.get_children():
		child.queue_free()
	for recipe in ProductionCatalogScript.get_all_recipes():
		var button := Button.new()
		button.text = "%s -> %s" % [recipe.display_name, ItemDisplayCatalogScript.get_display_name(recipe.output_item_id)]
		GameUiStyleFactoryScript.style_button(button, ItemDisplayCatalogScript.get_item_color(recipe.output_item_id))
		button.pressed.connect(_on_recipe_pressed.bind(recipe.id))
		_recipe_list.add_child(button)

func _build_interface() -> void:
	_panel = PanelContainer.new()
	_panel.name = "ProductionMenu"
	_panel.offset_left = 680.0
	_panel.offset_top = 96.0
	_panel.offset_right = 1010.0
	_panel.offset_bottom = 420.0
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

	var title := Label.new()
	title.text = "炼丹 / 锻造"
	title.add_theme_font_size_override("font_size", 18)
	layout.add_child(title)

	_recipe_list = VBoxContainer.new()
	_recipe_list.add_theme_constant_override("separation", 6)
	layout.add_child(_recipe_list)

	_status_label = Label.new()
	_status_label.text = "P 打开生产；需要先建造对应建筑。"
	_status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_status_label.add_theme_font_size_override("font_size", 12)
	layout.add_child(_status_label)

func _on_recipe_pressed(recipe_id: String) -> void:
	if _production_controller == null or _status_label == null:
		return
	if not _production_controller.has_method("produce_recipe"):
		_status_label.text = "生产失败：missing_controller"
		return
	var produced: bool = bool(_production_controller.call("produce_recipe", recipe_id))
	var error := ""
	if _production_controller.has_method("get_last_error"):
		error = String(_production_controller.call("get_last_error"))
	_status_label.text = "生产完成" if produced else "生产失败：%s" % error
